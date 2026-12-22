task.spawn(function()
    NeoLazyWait(0.1)
    pcall(function()
        if getgenv().NeoPhaseNotify then getgenv().NeoPhaseNotify(1, 6, "Auto & Anti") end
    end)
    Window = Window or getgenv().Window or _G.Window
    WindUI = WindUI or getgenv().WindUI or _G.WindUI
    Tabs = Tabs or {}
do
    if not Tabs then Tabs = {} end
    if not Tabs.Auto and Window then

-- [Auto & Anti] فارم تذاكر / AFK / كاش
        if not Tabs.Auto then Tabs.Auto = Window:Tab({ Title = "Auto & Anti", Icon = "swords", Locked = false }) end
    end
    local AutoTab = Tabs.Auto
    pcall(function()
        local afkFarmActive = false
        local ticketFarmActive = false
        local cashFarmActive = false
        local farmHeight = 500
        local farmThreads = { afk = nil, ticket = nil, cash = nil }
        local farmPlatform = nil
        local collectedTickets = {}
        local function ClearTicketCache()
            table.clear(collectedTickets)
        end
        local CreateFarmPlatform                     -- defined below (forward declaration)
        local guardianBusy = function() return false end   -- replaced by the Farm Guardian below
        local rescueBusy = false                           -- true while Cash Farm is rescuing someone
        local tOpt = getgenv().NeoTicketOpt or { platform = true }
        getgenv().NeoTicketOpt = tOpt
        local function GetTicketsFolder()
            local effects = workspace:FindFirstChild("Effects")
            return effects and effects:FindFirstChild("Tickets") or nil
        end
        -- Safe + smooth teleport (avoids CharacterService Destroy race + hard snaps)
        local _tpBusy = false
        local function CharAlive(char)
            if not char or not char.Parent then return false end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health <= 0 then return false end
            -- Evade marks removing characters; skip if flagged
            local ok, removing = pcall(function()
                return char:GetAttribute("Removing") or char:GetAttribute("Destroying")
            end)
            if ok and removing then return false end
            return true
        end
        local function ZeroVelocity(hrp)
            pcall(function()
                if hrp.AssemblyLinearVelocity then
                    hrp.AssemblyLinearVelocity = Vector3.zero
                end
                if hrp.AssemblyAngularVelocity then
                    hrp.AssemblyAngularVelocity = Vector3.zero
                end
            end)
            -- legacy props (may error on some builds — always pcall)
            pcall(function() hrp.Velocity = Vector3.zero end)
            pcall(function() hrp.RotVelocity = Vector3.zero end)
        end
        local function SnapTeleport(hrp, char, targetCFrame)
            local ok = pcall(function()
                if char.PrimaryPart and char.PivotTo then
                    char:PivotTo(targetCFrame)
                else
                    hrp.CFrame = targetCFrame
                end
            end)
            ZeroVelocity(hrp)
            return ok
        end
        local function SmoothTeleport(hrp, char, targetCFrame, duration)
            duration = tonumber(duration) or 0.18
            if duration <= 0.02 then
                return SnapTeleport(hrp, char, targetCFrame)
            end
            local startCF = hrp.CFrame
            local dist = (startCF.Position - targetCFrame.Position).Magnitude
            -- very short hops: snap; very long: snap (farm) to avoid long freezes
            if dist < 4 then
                return SnapTeleport(hrp, char, targetCFrame)
            end
            if dist > 120 then
                -- long distance: soft 2-step (mid then target) instead of one hard jump
                local mid = startCF:Lerp(targetCFrame, 0.55)
                SnapTeleport(hrp, char, mid)
                task.wait(0.03)
                if not CharAlive(char) or not hrp.Parent then return false end
                return SnapTeleport(hrp, char, targetCFrame)
            end
            if _tpBusy then
                return SnapTeleport(hrp, char, targetCFrame)
            end
            _tpBusy = true
            local t0 = os.clock()
            local ok = true
            while os.clock() - t0 < duration do
                if not CharAlive(char) or not hrp.Parent then
                    ok = false
                    break
                end
                local a = math.clamp((os.clock() - t0) / duration, 0, 1)
                -- ease out quad
                local e = 1 - (1 - a) * (1 - a)
                local cf = startCF:Lerp(targetCFrame, e)
                pcall(function()
                    if char.PrimaryPart and char.PivotTo then
                        char:PivotTo(cf)
                    else
                        hrp.CFrame = cf
                    end
                end)
                ZeroVelocity(hrp)
                task.wait()
            end
            if ok and CharAlive(char) and hrp.Parent then
                SnapTeleport(hrp, char, targetCFrame)
            end
            _tpBusy = false
            return ok
        end
        local function SafeTeleport(targetCFrame, opts)
            opts = opts or {}
            local char = LP.Character
            if not CharAlive(char) then return false end
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if not hrp or not hrp.Parent then return false end
            local smooth = opts.Smooth
            if smooth == nil then smooth = true end
            local duration = opts.Duration or 0.16
            local ok, result = pcall(function()
                if smooth then
                    return SmoothTeleport(hrp, char, targetCFrame, duration)
                end
                return SnapTeleport(hrp, char, targetCFrame)
            end)
            return ok and result or false
        end
        local function WaitForTicketCollection(ticket, maxTimeout)
            local startTime = tick()
            maxTimeout = maxTimeout or 1.5
            while ticket and ticket.Parent and (tick() - startTime) < maxTimeout do
                if not ticketFarmActive then break end
                local pivotCFrame = ticket:GetPivot()
                if pivotCFrame then
                    SafeTeleport(pivotCFrame, { Smooth = false }) -- micro adjust while collecting
                end
                task.wait(0.08)
            end
        end
        local function GoToPlatform()
            CreateFarmPlatform()
            if farmPlatform and farmPlatform.Parent then
                SafeTeleport(farmPlatform.CFrame + Vector3.new(0, 3, 0), { Smooth = false })
            end
        end
        local function FarAwayFromPlatform()
            local char = LP.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not (hrp and farmPlatform and farmPlatform.Parent) then return false end
            return (hrp.Position - farmPlatform.Position).Magnitude > 30
        end
        local function StartTicketFarm()
            if farmThreads.ticket then return end
            farmThreads.ticket = task.spawn(function()
                if tOpt.platform then GoToPlatform() end
                while ticketFarmActive do
                    if guardianBusy() or rescueBusy then
                        task.wait(0.2)
                    else
                        local ticketsFolder = GetTicketsFolder()
                        local collectedAny = false
                        if ticketsFolder then
                            local tickets = ticketsFolder:GetChildren()
                            for _, ticket in ipairs(tickets) do
                                if not ticketFarmActive or guardianBusy() or rescueBusy then break end
                                if ticket and ticket.Parent and not collectedTickets[ticket] then
                                    local pivotCFrame = ticket:GetPivot()
                                    if pivotCFrame then
                                        SafeTeleport(pivotCFrame, { Smooth = true, Duration = 0.14 })
                                        collectedTickets[ticket] = true
                                        collectedAny = true
                                        WaitForTicketCollection(ticket, 1.5)
                                        task.delay(5, function()
                                            collectedTickets[ticket] = nil
                                        end)
                                        -- back to the safe platform right after each pickup
                                        if tOpt.platform and ticketFarmActive and not guardianBusy() then GoToPlatform() end
                                    end
                                end
                            end
                        end
                        -- nothing to collect: wait on the platform (never idle next to nextbots)
                        if tOpt.platform and ticketFarmActive and not collectedAny and not guardianBusy() and FarAwayFromPlatform() then
                            GoToPlatform()
                        end
                        task.wait(0.1)
                    end
                end
            end)
            if WindUI and WindUI.Notify then
                WindUI:Notify({ Title = "Ticket Farm", Content = tOpt.platform and "Started - resting on a safe platform between tickets" or "Started smart ticket collecting!", Duration = 2 })
            end
        end
        local function StopTicketFarm()
            if farmThreads.ticket then
                task.cancel(farmThreads.ticket)
                farmThreads.ticket = nil
            end
            ClearTicketCache()
            if WindUI and WindUI.Notify then
                WindUI:Notify({ Title = "Ticket Farm", Content = "Stopped", Duration = 2 })
            end
        end
        CreateFarmPlatform = function()
            if farmPlatform and farmPlatform.Parent then return end
            farmPlatform = Instance.new("Part")
            farmPlatform.Name = "HyperFarmPlatform"
            farmPlatform.Anchored = true
            farmPlatform.CanCollide = true
            farmPlatform.Transparency = 0.5
            farmPlatform.Material = Enum.Material.Neon
            farmPlatform.Color = Color3.fromRGB(0, 68, 170)
            farmPlatform.Size = Vector3.new(15, 1, 15)
            farmPlatform.Position = Vector3.new(100, farmHeight, 100)
            farmPlatform.Parent = workspace
            local glow = Instance.new("SelectionBox")
            glow.Adornee = farmPlatform
            glow.Color3 = Color3.fromRGB(0, 68, 170)
            glow.Transparency = 0.5
            glow.LineThickness = 0.05
            glow.Parent = farmPlatform
        end
        local function DestroyFarmPlatform()
            if farmPlatform then
                farmPlatform:Destroy()
                farmPlatform = nil
            end
        end
        -- =====================================================================
        -- FARM GUARDIAN: if you go down / die while farming (AFK, Ticket, Cash):
        --   1) confirm the state (health + registry state + the game's own Respawn events)
        --   2) wait a short moment for a teammate when downed, then give up fast
        --   3) leave to menu and re-join (SetPlayerMode false -> true, same calls the game UI makes)
        --   4) return to the safe platform and resume the farm
        -- =====================================================================
        local GS = { busy = false, menuAt = 0, downAt = 0, dieAt = 0, reviveAt = 0 }
        local gOpt = getgenv().NeoFarmGuardian or { enabled = true, downedWait = 4, respawnDelay = 0.25, maxTries = 6 }
        getgenv().NeoFarmGuardian = gOpt
        guardianBusy = function() return GS.busy end
        local function gNotify(text)
            pcall(function()
                if WindUI and WindUI.Notify then WindUI:Notify({ Title = "Farm Guardian", Content = text, Duration = 2 }) end
            end)
        end
        local function ReadRegState()
            local st
            pcall(function()
                local svc = NeoCharService()
                local me = svc:GetLocalCharacter()
                if me and me.DataRegistry then st = me.DataRegistry:Get("State") end
            end)
            return st
        end
        local function ReadState()
            local char = LP.Character
            if not char or not char.Parent then return "dead" end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health <= 0 then return "dead" end
            if not char:FindFirstChild("HumanoidRootPart") then return "loading" end
            local st = ReadRegState()
            if st == "Dead" then return "dead" end
            if st == "Downed" or char:GetAttribute("Downed") == true then return "downed" end
            return "alive"
        end
        local function WaitState(want, timeout)
            local t0 = os.clock()
            while os.clock() - t0 < timeout do
                if ReadState() == want then return true end
                task.wait(0.1)
            end
            return false
        end
        local function ReturnToFarm()
            task.wait(1.2)
            ClearTicketCache()
            if (ticketFarmActive and tOpt.platform) or afkFarmActive or cashFarmActive then
                CreateFarmPlatform()
                if farmPlatform and farmPlatform.Parent then
                    SafeTeleport(farmPlatform.CFrame + Vector3.new(0, 3, 0), { Smooth = false })
                end
            end
        end
        local function Recover(initial)
            pcall(function()
                gNotify(initial == "downed" and "Downed - checking..." or "Dead - verified, respawning...")
                if initial == "downed" then
                    -- short chance for a teammate; stop waiting as soon as we are alive again
                    if gOpt.downedWait > 0 and WaitState("alive", gOpt.downedWait) then
                        gNotify("Revived by a teammate")
                        ReturnToFarm()
                        return
                    end
                end
                if ReadState() == "alive" then return end -- false alarm: do nothing
                task.wait(gOpt.respawnDelay)
                local events = getgenv().NeoEventsProxy
                local setMode = events and events:FindFirstChild("SetPlayerMode")
                if not setMode then gNotify("SetPlayerMode remote not found") return end
                -- FAST REVIVE: the same call as Misc > Self Revive (SetPlayerMode(true)).
                -- The old code first sent SetPlayerMode(false) = "go to menu", which is what threw you out of the round.
                local allowMenu = gOpt.menuFallback
                if allowMenu == nil then allowMenu = (initial == "downed") end -- a downed player cannot self-revive, last resort only
                local fastTries = (initial == "downed" and allowMenu) and math.min(2, gOpt.maxTries) or gOpt.maxTries
                for _ = 1, fastTries do
                    if ReadState() == "alive" then break end
                    local fast = getgenv().NeoFastRevive
                    local okFast = type(fast) == "function" and pcall(fast, true)
                    if not okFast then pcall(function() setMode:FireServer(true) end) end
                    if WaitState("alive", 2.5) then break end
                end
                if ReadState() ~= "alive" and allowMenu then
                    local stageStart = tick()
                    pcall(function() setMode:FireServer(false) end)
                    local t0 = os.clock()
                    while os.clock() - t0 < 2 and GS.menuAt < stageStart do task.wait(0.05) end
                    for _ = 1, 3 do
                        if ReadState() == "alive" then break end
                        pcall(function() setMode:FireServer(true) end)
                        if WaitState("alive", 5) then break end
                        task.wait(0.5)
                    end
                end
                if ReadState() ~= "alive" then gNotify("Respawn failed - try again manually") return end
                gNotify("Back alive - resuming farm")
                ReturnToFarm()
            end)
            GS.busy = false
        end
        getgenv().NeoFarmRecover = function()
            if GS.busy then return end
            local st = ReadState()
            if st == "alive" or st == "loading" then return end
            GS.busy = true
            task.spawn(Recover, st)
        end
        task.spawn(function()
            local ok, events = pcall(function() return getgenv().NeoEventsProxy end)
            if not (ok and events) then return end
            pcall(function()
                local ui = events:WaitForChild("GameUISetType", 15)
                ui.OnClientEvent:Connect(function(a, b)
                    if a == "Respawn" then
                        if b == "Down" then GS.downAt = tick()
                        elseif b == "Die" then GS.dieAt = tick()
                        elseif b == "Revive" then GS.reviveAt = tick() end
                    end
                end)
            end)
            pcall(function()
                local menu = events:WaitForChild("MenuUISetType", 15)
                menu.OnClientEvent:Connect(function(v) if v == true then GS.menuAt = tick() end end)
            end)
        end)
        task.spawn(function()
            local strikes = 0
            while true do
                task.wait(0.12)
                if gOpt.enabled and not GS.busy and (afkFarmActive or ticketFarmActive or cashFarmActive) then
                    local st = ReadState()
                    if st == "dead" or st == "downed" then
                        local hint = (tick() - GS.dieAt < 6 and "dead") or (tick() - GS.downAt < 6 and "downed") or nil
                        strikes = strikes + 1
                        -- confirmed: two reads in a row, or the game's own event agrees with what we see
                        if strikes >= 2 or hint == st then
                            strikes = 0
                            GS.busy = true
                            task.spawn(Recover, st)
                        end
                    else
                        strikes = 0
                    end
                else
                    strikes = 0
                end
            end
        end)

        local function StartAFKFarm()
            if farmThreads.afk then return end
            CreateFarmPlatform()
            farmThreads.afk = task.spawn(function()
                while afkFarmActive do
                    local char = LP.Character
                    if char and farmPlatform and not guardianBusy() then
                        -- AFK hold: soft snap only (no lerp spam every tick)
                        SafeTeleport(farmPlatform.CFrame + Vector3.new(0, 3, 0), { Smooth = false })
                    end
                    task.wait(0.1)
                end
            end)
            if WindUI and WindUI.Notify then
                WindUI:Notify({ Title = "AFK Farm", Content = "Started at height: " .. farmHeight, Duration = 2 })
            end
        end
        local function StopAFKFarm()
            if farmThreads.afk then
                task.cancel(farmThreads.afk)
                farmThreads.afk = nil
            end
            if not ticketFarmActive and not cashFarmActive then
                DestroyFarmPlatform()
            end
            if WindUI and WindUI.Notify then
                WindUI:Notify({ Title = "AFK Farm", Content = "Stopped", Duration = 2 })
            end
        end
        local function FindCashTarget()
            local R = getgenv().NeoRevive
            if not R then return nil end
            local chars = R.GetChars()
            if not chars then return nil end
            local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            local best, bestD = nil, 1e9
            for i = 1, #chars do
                local c = chars[i]
                if type(c) == "table" and c.Done and not c.Local and c.Tag and c.PrimaryPart and R.IsDowned(c) then
                    local pos = c.PrimaryPart.Position
                    if not R.NextbotNear(pos, 45) then -- never run into a nextbot for a rescue
                        local d = hrp and (pos - hrp.Position).Magnitude or 0
                        if d < bestD then best, bestD = c, d end
                    end
                end
            end
            return best
        end
        local function RescueTarget(c)
            local R = getgenv().NeoRevive
            local interact = R and R.GetInteract()
            if not interact then return end
            rescueBusy = true
            R.Run(c, c.Tag, interact, {
                teleport = true, returnBack = false,
                active = function() return cashFarmActive and not guardianBusy() end,
            })
            rescueBusy = false
        end
        local function StartCashFarm()
            if farmThreads.cash then return end
            farmThreads.cash = task.spawn(function()
                GoToPlatform()
                while cashFarmActive do
                    if guardianBusy() then
                        task.wait(0.2)
                    else
                        local target = FindCashTarget()
                        if target then
                            pcall(RescueTarget, target)
                            rescueBusy = false
                            -- back up to the safe platform right after the rescue
                            if cashFarmActive and not guardianBusy() then GoToPlatform() end
                            task.wait(0.15)
                        else
                            if FarAwayFromPlatform() then GoToPlatform() end
                            task.wait(0.25)
                        end
                    end
                end
            end)
            if WindUI and WindUI.Notify then
                WindUI:Notify({ Title = "Cash Farm", Content = "Waiting on the platform - will rescue anyone who goes down", Duration = 2 })
            end
        end
        local function StopCashFarm()
            rescueBusy = false
            if farmThreads.cash then
                task.cancel(farmThreads.cash)
                farmThreads.cash = nil
            end
            if WindUI and WindUI.Notify then
                WindUI:Notify({ Title = "Cash Farm", Content = "Stopped", Duration = 2 })
            end
        end
        local function StopAllFarms()
            afkFarmActive = false
            ticketFarmActive = false
            cashFarmActive = false
            StopAFKFarm()
            StopTicketFarm()
            StopCashFarm()
            if WindUI and WindUI.Notify then
                WindUI:Notify({ Title = "Emergency Stop", Content = "All farms stopped", Duration = 2 })
            end
        end
        if AutoTab then
            local FarmSystemsSection = AutoTab:Section({
                Title = "Farm Systems",
                Side = "Left",
                Collapsed = false,
            })
            FarmSystemsSection:Divider({ Title = "Farming Controls" })
            FarmSystemsSection:Slider({
                Title = "AFK Platform Height",
                Value = { Min = 500, Max = 3000, Default = 500 },
                Step = 50,
                Callback = function(value)
                    farmHeight = value
                    if farmPlatform then
                        farmPlatform.Position = Vector3.new(100, farmHeight, 100)
                    end
                end
            })
            FarmSystemsSection:Toggle({
                Title = "AFK Farm",
                Value = false,
                Callback = function(state)
                    afkFarmActive = state
                    if state then StartAFKFarm() else StopAFKFarm() end
                end
            })
            FarmSystemsSection:Toggle({
                Title = "Ticket Farm",
                Value = false,
                Callback = function(state)
                    ticketFarmActive = state
                    if state then
                        ClearTicketCache()
                        StartTicketFarm()
                    else
                        StopTicketFarm()
                    end
                end,
            })
            FarmSystemsSection:Toggle({
                Title = "Cash Farm (Rescue Downed)",
                Value = false,
                Callback = function(state)
                    cashFarmActive = state
                    if state then StartCashFarm() else StopCashFarm() end
                end,
            })
            FarmSystemsSection:Button({
                Title = "Stop All Farms",
                Callback = StopAllFarms
            })
        end
        LP.CharacterAdded:Connect(function()
            task.wait(1.5)
            ClearTicketCache()
            if afkFarmActive then StopAFKFarm() StartAFKFarm() end
            if ticketFarmActive then StopTicketFarm() StartTicketFarm() end
            if cashFarmActive then StopCashFarm() StartCashFarm() end
        end)
        print("[Farm Systems Ultimate] Loaded successfully!")
    end)
    pcall(function()
        local TeleportService = game:GetService("TeleportService")
        local RAW_SCRIPT_URL = NEO_BASE_URL .. "main.lua"
        local function joinSmallServer()
            pcall(function()
                if WindUI and WindUI.Notify then
                    WindUI:Notify({
                        Title = "Server Hopper",
                        Content = "Searching for low player servers...",
                        Duration = 3
                    })
                end
            end)
            task.spawn(function()
                local placeId = game.PlaceId
                local req = (syn and syn.request) or (http and http.request) or request or http_request
                if not req then
                    warn("[Neo Hyper] Executor does not support HTTP requests.")
                    return
                end
                local url = string.format("https://games.roblox.com/v1/games/%d/servers/0?sortOrder=Asc&limit=100", placeId)
                local success, response = pcall(function()
                    return req({Url = url, Method = "GET"})
                end)
                if success and response and response.Body then
                    local data = HttpService:JSONDecode(response.Body)
                    if data and data.data then
                        local bestServerId = nil
                        local minPlayers = math.huge
                        for _, server in ipairs(data.data) do
                            if server.id ~= game.JobId and server.playing < server.maxPlayers and server.playing > 0 then
                                if server.playing < minPlayers then
                                    minPlayers = server.playing
                                    bestServerId = server.id
                                end
                            end
                        end
                        if bestServerId then
                            pcall(function()
                                if WindUI and WindUI.Notify then
                                    WindUI:Notify({
                                        Title = "Server Found!",
                                        Content = string.format("Joining server with %d player(s)...", minPlayers),
                                        Duration = 3
                                    })
                                end
                            end)
                            local queueFunc = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
                            if queueFunc then
                                local autoExecCode = string.format([[
                                    task.spawn(function()
                                        pcall(function()
                                            loadstring(game:HttpGet("%s"))()
                                        end)
                                    end)
                                ]], RAW_SCRIPT_URL)
                                queueFunc(autoExecCode)
                            end
                            task.wait(0.5)
                            TeleportService:TeleportToPlaceInstance(placeId, bestServerId, LP)
                        else
                            if WindUI and WindUI.Notify then
                                WindUI:Notify({Title = "Hop Failed", Content = "No small servers found right now.", Duration = 3})
                            end
                        end
                    end
                else
                    if WindUI and WindUI.Notify then
                        WindUI:Notify({Title = "Error", Content = "Could not fetch server list.", Duration = 3})
                    end
                end
            end)
        end
        if AutoTab then
            local ServerSection = AutoTab:Section({
                Title = "Server Control",
                Side = "Right",
                Collapsed = false,
            })
            ServerSection:Button({
                Title = "Join Smallest Server",
                Callback = function()
                    joinSmallServer()
                end
            })
        end
    end)
    pcall(function()

-- [Auto & Anti] Streak Protect + Anti Effects + Nucleite
    pcall(function()
        if not Tabs or not Tabs.Auto then return end
        local AutoTab = Tabs.Auto

        getgenv().NeoStreakProtect = getgenv().NeoStreakProtect or false
        getgenv().NeoStreakSeconds = getgenv().NeoStreakSeconds or 5
        getgenv().NeoAntiEffects = getgenv().NeoAntiEffects or false
        getgenv().NeoNucleite = getgenv().NeoNucleite or false

        local function NeoIsDead()
            local char = LP.Character
            if not char then return true end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if not hum then return true end
            if hum.Health <= 0 then return true end
            local st = nil
            pcall(function()
                if getgenv().DataRegistry and getgenv().DataRegistry.Get then
                    st = getgenv().DataRegistry:Get("State")
                end
            end)
            if type(st) == "string" and (st == "Dead" or st == "Downed") then return true end
            return false
        end

        local function NeoSelfReviveOnce()
            if getgenv().NeoDoSelfRevive then
                return getgenv().NeoDoSelfRevive()
            end
            local ok = false
            pcall(function()
                local events = getgenv().NeoEventsProxy
                local setMode = events and events:FindFirstChild("SetPlayerMode")
                if setMode then
                    setMode:FireServer(true)
                    ok = true
                end
            end)
            return ok
        end
        getgenv().NeoDoSelfRevive = getgenv().NeoDoSelfRevive or NeoSelfReviveOnce

        -- Parse round seconds left from HUD timer labels
        local function ParseTimeToSeconds(str)
            if not str then return nil end
            str = tostring(str):gsub("%s+", "")
            local m, s = str:match("^(%d+):(%d+)$")
            if m and s then return tonumber(m) * 60 + tonumber(s) end
            local only = str:match("^(%d+)$")
            if only then return tonumber(only) end
            return nil
        end

        local function GetRoundSecondsLeft()
            local best = nil
            pcall(function()
                if getgenv().DataRegistry and getgenv().DataRegistry.Get then
                    for _, key in ipairs({"RoundTime", "TimeLeft", "IngameRoundTimer", "RoundTimer", "Timer", "GameTime"}) do
                        local v = getgenv().DataRegistry:Get(key)
                        if type(v) == "number" and v >= 0 then best = v return end
                        if type(v) == "string" then
                            local p = ParseTimeToSeconds(v)
                            if p then best = p return end
                        end
                    end
                end
            end)
            if best then return best end
            pcall(function()
                local pg = LP:FindFirstChild("PlayerGui")
                if not pg then return end
                for _, d in ipairs(pg:GetDescendants()) do
                    if d:IsA("TextLabel") or d:IsA("TextButton") then
                        local n = string.lower(d.Name)
                        if n:find("timer", 1, true) or n:find("round", 1, true) or n:find("time", 1, true) then
                            local p = ParseTimeToSeconds(d.Text)
                            if p and p <= 600 then
                                if not best or p < best then best = p end
                            end
                        end
                    end
                end
            end)
            return best
        end

        local streakConn = nil
        local lastStreakRevive = 0
        local function SetStreakProtect(on)
            getgenv().NeoStreakProtect = on == true
            if streakConn then pcall(function() streakConn:Disconnect() end) streakConn = nil end
            if not on then return end
            streakConn = RunService.Heartbeat:Connect(function()
                if not getgenv().NeoStreakProtect then return end
                local now = tick()
                if now - lastStreakRevive < 1.0 then return end
                local left = GetRoundSecondsLeft()
                local threshold = tonumber(getgenv().NeoStreakSeconds) or 5
                if left == nil then return end
                if left > threshold then return end
                if left < 0 then return end
                if NeoIsDead() then
                    lastStreakRevive = now
                    NeoSelfReviveOnce()
                end
            end)
        end

        -- Anti screen / lighting effects (basic)
        local antiConn = nil
        local savedLighting = {}
        local function SetAntiEffects(on)
            getgenv().NeoAntiEffects = on == true
            if antiConn then pcall(function() antiConn:Disconnect() end) antiConn = nil end
            if not on then
                pcall(function()
                    if savedLighting.FogEnd then Lighting.FogEnd = savedLighting.FogEnd end
                    if savedLighting.Brightness then Lighting.Brightness = savedLighting.Brightness end
                    if savedLighting.Ambient then Lighting.Ambient = savedLighting.Ambient end
                end)
                return
            end
            pcall(function()
                savedLighting.FogEnd = Lighting.FogEnd
                savedLighting.Brightness = Lighting.Brightness
                savedLighting.Ambient = Lighting.Ambient
            end)
            antiConn = RunService.Heartbeat:Connect(function()
                if not getgenv().NeoAntiEffects then return end
                pcall(function()
                    -- strip common flash/blur/color correction spam
                    for _, fx in ipairs(Lighting:GetChildren()) do
                        if fx:IsA("BlurEffect") or fx:IsA("ColorCorrectionEffect") or fx:IsA("BloomEffect") or fx:IsA("SunRaysEffect") then
                            if fx.Name:find("NeoKeep", 1, true) then
                                -- keep
                            else
                                fx.Enabled = false
                            end
                        end
                    end
                    local cam = workspace.CurrentCamera
                    if cam then
                        for _, fx in ipairs(cam:GetChildren()) do
                            if fx:IsA("BlurEffect") or fx:IsA("ColorCorrectionEffect") then
                                fx.Enabled = false
                            end
                        end
                    end
                end)
            end)
        end

        -- Nucleite: placeholder control (ready for full logic when paths confirmed)
        local nucleiteConn = nil
        local function SetNucleite(on)
            getgenv().NeoNucleite = on == true
            if nucleiteConn then pcall(function() nucleiteConn:Disconnect() end) nucleiteConn = nil end
            if not on then return end
            nucleiteConn = RunService.Heartbeat:Connect(function()
                if not getgenv().NeoNucleite then return end
                -- light cleanup of common "nuke-like" overlay frames
                pcall(function()
                    local pg = LP:FindFirstChild("PlayerGui")
                    if not pg then return end
                    for _, d in ipairs(pg:GetDescendants()) do
                        if d:IsA("Frame") or d:IsA("ImageLabel") then
                            local n = string.lower(d.Name)
                            if n:find("nuke", 1, true) or n:find("nucle", 1, true) or n:find("flash", 1, true) or n:find("blind", 1, true) then
                                d.Visible = false
                            end
                        end
                    end
                end)
            end)
        end

        local StreakSec = AutoTab:Section({
            Title = "Streak Protect",
            Side = "Left",
            Collapsed = false,
        })
        StreakSec:Paragraph({
            Title = "Keep your streak",
            Desc = "If you are dead in the last seconds of the round, auto self-revive so the streak is not lost.",
        })
        StreakSec:Toggle({
            Title = "Streak Protect",
            Value = false,
            Callback = function(state)
                SetStreakProtect(state)
            end,
        })
        StreakSec:Slider({
            Title = "Seconds Before End",
            Value = { Min = 1, Max = 15, Default = 5 },
            Step = 1,
            Callback = function(v)
                getgenv().NeoStreakSeconds = tonumber(v) or 5
            end,
        })
        StreakSec:Button({
            Title = "Self Revive Now",
            Callback = function()
                local ok = NeoSelfReviveOnce()
                pcall(function()
                    if WindUI and WindUI.Notify then
                        WindUI:Notify({
                            Title = "Streak",
                            Content = ok and "Revive sent" or "Revive failed / not dead",
                            Duration = 2,
                        })
                    end
                end)
            end,
        })

        local AntiSec = AutoTab:Section({
            Title = "Anti Effects",
            Side = "Left",
            Collapsed = false,
        })
        AntiSec:Toggle({
            Title = "Anti Screen Effects",
            Value = false,
            Callback = function(state)
                SetAntiEffects(state)
            end,
        })
        AntiSec:Toggle({
            Title = "Anti Nucleite / Nuke Flash",
            Value = false,
            Callback = function(state)
                SetNucleite(state)
            end,
        })

        -- Noclip
        local noclipConn = nil
        local function SetNoclip(on)
            getgenv().NeoNoclip = on == true
            if noclipConn then pcall(function() noclipConn:Disconnect() end) noclipConn = nil end
            if not on then
                pcall(function()
                    local char = LP.Character
                    if not char then return end
                    for _, p in ipairs(char:GetDescendants()) do
                        if p:IsA("BasePart") then p.CanCollide = true end
                    end
                end)
                return
            end
            noclipConn = RunService.Stepped:Connect(function()
                if not getgenv().NeoNoclip then return end
                local char = LP.Character
                if not char then return end
                for _, p in ipairs(char:GetDescendants()) do
                    if p:IsA("BasePart") and p.CanCollide then
                        p.CanCollide = false
                    end
                end
            end)
        end

        local NoclipSec = AutoTab:Section({
            Title = "Noclip",
            Side = "Right",
            Collapsed = false,
        })
        NoclipSec:Toggle({
            Title = "Noclip",
            Value = false,
            Callback = function(state)
                SetNoclip(state)
            end,
        })
        pcall(function() NoclipSec:Open() end)
        do
            getgenv().NeoInfSlide = getgenv().NeoInfSlide or false
            getgenv().NeoInfSlideBoost = getgenv().NeoInfSlideBoost or 8
            getgenv().NeoAutoWallHop = getgenv().NeoAutoWallHop or false
            local DEFAULT_FRICTION, lastFriction = 5, nil
            local movementHooked, movementOldUpdate, movementCharacterService = false, nil, nil
            local function movementValueSet(movementType, value)
                if type(firesignal) ~= "function" then return end
                local character = LP.Character
                local tag = character and character:GetAttribute("Tag")
                if not tag then return end
                pcall(function() firesignal(getgenv().NeoEventsProxy.CharacterTask.OnClientEvent, tag, "ModifyMovement", { movementType, value }) end)
            end
            local function movementGetCharacterService()
                if movementCharacterService then return movementCharacterService end
                local svc = NeoCharService()
                if svc then movementCharacterService = svc end
                return movementCharacterService
            end
            local function movementStep(self)
                if not self then return end
                local state = nil
                local svc = movementGetCharacterService()
                if svc then
                    local ok, charData = pcall(function() return svc:GetCharacterFromPlayer(LP) end)
                    if ok and charData and charData.Movement then state = charData.Movement.State end
                end
                if not state then state = self.State end
                local desiredFriction = nil
                if (state == "Slide" or state == "EmotingSlide" or state == "CarrySlide") and getgenv().NeoInfSlide then
                    desiredFriction = -(tonumber(getgenv().NeoInfSlideBoost) or 8)
                end
                if desiredFriction ~= lastFriction then
                    movementValueSet("Friction", desiredFriction ~= nil and desiredFriction or DEFAULT_FRICTION)
                    lastFriction = desiredFriction
                end
                if getgenv().NeoAutoWallHop and (state == "WallrunRight" or state == "WallrunLeft") then
                    pcall(function() if type(self.AttemptJump) == "function" then self:AttemptJump() end end)
                end
            end
            local function movementEnsureHook()
                if movementHooked then return true end
                local ok, Movement = pcall(function() return require(ReplicatedStorage.Objects.Game.Character.Client.Movement) end)
                if not ok or type(Movement) ~= "table" or Movement.Update == nil then return false end
                movementOldUpdate = Movement.Update
                Movement.Update = function(self, ...) movementOldUpdate(self, ...); pcall(movementStep, self) end
                movementHooked = true; return true
            end
            local function tryEnable()
                if type(firesignal) ~= "function" or not movementEnsureHook() then
                    pcall(function() if WindUI and WindUI.Notify then WindUI:Notify({Title="Movement", Content="Not available", Duration=4}) end end)
                    return false
                end
                return true
            end
            -- Misc tab, directly under "Auto Jump": two separate sections
            task.spawn(function()
                getgenv().NeoWaitFlag("NeoAutoJumpReady", 25)
                local MiscT = (getgenv().Tabs and getgenv().Tabs.Misc) or Tabs.Misc
                if not MiscT then getgenv().NeoSlideSecsReady = true return end
                local ok, err = pcall(function()
                    local SlideSec = MiscT:Section({ Title = "Infinite Slide", Side = "Left", Collapsed = false })
                    SlideSec:Toggle({ Title = "Infinite Slide", Value = false, Callback = function(state)
                        if state and not tryEnable() then getgenv().NeoInfSlide = false return end
                        getgenv().NeoInfSlide = state == true
                        if not state then lastFriction = nil; movementValueSet("Friction", DEFAULT_FRICTION) end
                    end })
                    SlideSec:Slider({ Title = "Slide Boost", Value = { Min = 1, Max = 150, Default = 8 }, Step = 1, Callback = function(v)
                        getgenv().NeoInfSlideBoost = math.clamp(math.floor(tonumber(v) or 8), 1, 150)
                    end })
                    pcall(function() SlideSec:Open() end)
                    local WallSec = MiscT:Section({ Title = "Auto Wall Hop", Side = "Left", Collapsed = false })
                    WallSec:Toggle({ Title = "Auto Wall Hop", Value = false, Callback = function(state)
                        if state and not tryEnable() then getgenv().NeoAutoWallHop = false return end
                        getgenv().NeoAutoWallHop = state == true
                    end })
                    pcall(function() WallSec:Open() end)
                end)
                if not ok then warn("[Misc] Slide/WallHop sections failed: " .. tostring(err)) end
                getgenv().NeoSlideSecsReady = true
            end)
        end
        pcall(function() StreakSec:Open() end)
        pcall(function() AntiSec:Open() end)
        print("[Auto & Anti] + Slide/WallHop loaded")
    end)

        if not Tabs or not Tabs.Auto then return end
        local AutoTab = Tabs.Auto
        local FakeSection = AutoTab:Section({
            Title = "Visual Profile Changer (Local)",
            Side = "Left",
            Collapsed = false,
        })
        -- Client-side only. Every number the game UI shows for these values is rewritten right after the game writes it.
        local FAKE_KEYS = { "Level", "XP", "Tokens", "Points", "Tickets", "TicketsIn", "Vouchers", "Wins", "Streak", "StreakIn", "ToolUses" }
        local FakeData = {}
        for _, k in ipairs(FAKE_KEYS) do FakeData[k] = "" end
        -- Where each value lives in PlayerGui (taken from the game dump). mode "lvl" = replace the first number inside the text.
        local FAKE_PATHS = {
            Level = {
                { "HomePage", "Root", "Bottom", "Level", "Level", mode = "lvl" },
                { "Menu", "Views", "Inventory", "CharacterView", "Upgrades", "Level", "Level", mode = "lvl" },
                { "Menu", "Views", "Default", "Bottom", "Level", "Level", mode = "lvl" },
            },
            Tokens = {
                { "HomePage", "Root", "Bottom", "Left", "Tokens", "Pill", "Body", "Amount" },
                { "ShopPage", "Currencies", "Tokens", "Pill", "Body", "Amount" },
                { "Menu", "Views", "Inventory", "CharacterView", "Upgrades", "Purchase", "Frame", "ShopSelect", "Currencies", "Tokens", "Body", "Amount" },
                { "Menu", "Views", "Default", "Bottom", "Left", "Tokens", "Cash" },
            },
            Points = {
                { "HomePage", "Root", "Bottom", "Left", "Points", "Pill", "Body", "Amount" },
                { "ShopPage", "Currencies", "Points", "Pill", "Body", "Amount" },
                { "Menu", "Views", "Default", "Bottom", "Left", "Points", "Cash" },
            },
            Tickets = {
                { "HomePage", "Root", "Bottom", "Left", "Tickets", "Pill", "Body", "Amount" },
                { "ShopPage", "Currencies", "Tickets", "Pill", "Body", "Amount" },
                { "EventPage", "Stage", "Left", "Tickets", "Pill", "Body", "Amount" },
                { "Game", "HUD", "Overlay", "CharacterStatus", "BottomLeft", "Tickets", "Cash" },
            },
            Vouchers = {
                { "HomePage", "Root", "Bottom", "Left", "Vouchers", "Pill", "Body", "Amount" },
                { "ShopPage", "Currencies", "Vouchers", "Pill", "Body", "Amount" },
            },
            Wins = {
                { "HomePage", "Root", "Bottom", "Left", "Survivals", "Pill", "Body", "Amount" },
                { "Menu", "Views", "Default", "Bottom", "Left", "Survivals", "Cash" },
            },
            Streak = {
                { "HomePage", "Root", "Bottom", "Left", "Streak", "Pill", "Body", "Amount" },
                { "Game", "HUD", "Overlay", "CharacterStatus", "BottomLeft", "Attributes", "Streak", "Cash" },
            },
        }
        -- ===== Wider coverage (paths found in the game's PlayerGui) =====
        -- "Outside" = Home / Shop / Event / menus.  "Inside" = the in-round HUD (TicketsIn / StreakIn).
        local function addPath(key, entry)
            FAKE_PATHS[key] = FAKE_PATHS[key] or {}
            table.insert(FAKE_PATHS[key], entry)
        end
        local function dropHud(key)
            local out = {}
            for _, e in ipairs(FAKE_PATHS[key]) do if e[1] ~= "Game" then out[#out + 1] = e end end
            FAKE_PATHS[key] = out
        end
        dropHud("Tickets")
        dropHud("Streak")
        FAKE_PATHS.TicketsIn = { { "Game", "HUD", "Overlay", "CharacterStatus", "BottomLeft", "Tickets", "Cash" } }
        FAKE_PATHS.StreakIn = { { "Game", "HUD", "Overlay", "CharacterStatus", "BottomLeft", "Attributes", "Streak", "Cash" } }
        FAKE_PATHS.XP = {
            { "HomePage", "Root", "Bottom", "Level", "Experience", mode = "lvl" },
            { "Menu", "Views", "Inventory", "CharacterView", "Upgrades", "Level", "Experience", mode = "lvl" },
        }
        FAKE_PATHS.ToolUses = { { "Game", "HUD", "Overlay", "ToolInfo", "Center", "Amount", "Remaining", mode = "lvl" } }
        -- extra spots found in the dump: play-wave boost, event machine counter, reward / purchase prompts, item amounts
        for _, k in ipairs({ "Boost", "EventValue", "RewardAmount", "ItemAmount" }) do
            table.insert(FAKE_KEYS, k)
            FakeData[k] = ""
        end
        FAKE_PATHS.Boost = { { "Shared", "PlayWave", "Boost", mode = "lvl" } }
        FAKE_PATHS.EventValue = { { "Game", "HUD", "Overlay", "CharacterStatus", "BottomLeft", "EventMachine", "Value", mode = "lvl" } }
        FAKE_PATHS.RewardAmount = {
            { "MissionsPage", "RewardPrompt", "Amount", "Count", mode = "lvl" },
            { "EventPage", "RewardPrompt", "Amount", "Count", mode = "lvl" },
            { "EventPage", "PurchasePrompt", "Amount", "Count", mode = "lvl" },
            { "ShopPage", "Dock", "PurchasePanel", "Amount", "Count", mode = "lvl" },
        }
        FAKE_PATHS.ItemAmount = {
            { "Menu", "Views", "Inventory", "CharacterView", "Slots", "Desc", "Amount", mode = "lvl" },
            { "Menu", "Views", "Inventory", "Backpack", "Inspect", "Left", "Init", "Frame", "Amount", mode = "lvl" },
        }
        addPath("Streak", { "Shared", "Popups", "Streak", "Frame", "a", "StreakVal", mode = "lvl" })
        addPath("Streak", { "Shared", "Popups", "DailyLogin", "Frame", "a", "Streak", mode = "lvl" })
        -- your own row in the Leaderboard (Survivals / Levels / Streaks) follows Wins / Level / Streak
        local lbMissAt = {}
        local function lbEntry(category)
            return { fn = function()
                if lbMissAt[category] and tick() - lbMissAt[category] < 3 then return nil end
                local node = LP:FindFirstChild("PlayerGui")
                for _, n in ipairs({ "Menu", "Views", "Leaderboard", "Center", "MenuOptions", "Options", category }) do
                    node = node and node:FindFirstChild(n)
                end
                if not node then lbMissAt[category] = tick() return nil end
                local row = node:FindFirstChild(LP.Name) or node:FindFirstChild(LP.DisplayName)
                if not row then
                    for _, c in ipairs(node:GetChildren()) do
                        local u = c:FindFirstChild("Username")
                        if u and u:IsA("TextLabel") and (u.Text == LP.Name or u.Text == LP.DisplayName or u.Text == "@" .. LP.Name) then row = c break end
                    end
                end
                local num = row and row:FindFirstChild("Num")
                if not num then lbMissAt[category] = tick() end
                return num
            end }
        end
        addPath("Wins", lbEntry("Survivals"))
        addPath("Level", lbEntry("Levels"))
        addPath("Streak", lbEntry("Streaks"))
        -- the inside keys use the outside value unless you type a separate one
        local FAKE_LINK = { TicketsIn = "Tickets", StreakIn = "Streak" }
        local linkInside = true
        local function effective(key)
            local v = FakeData[key]
            if (v == nil or v == "") and linkInside and FAKE_LINK[key] then v = FakeData[FAKE_LINK[key]] end
            return v
        end
        local KeepActive = false
        local keepToken = 0
        local labelState = {}   -- [TextLabel] = { orig = original text, target = shown number, conn = Text hook }
        local function FormatNum(numStr)
            local str = tostring(numStr):gsub("[^0-9]", "")
            if str == "" then return "" end
            local rev = str:reverse():gsub("(%d%d%d)", "%1,"):reverse()
            if rev:sub(1, 1) == "," then rev = rev:sub(2) end
            return rev
        end
        local function resolve(entry)
            if entry.fn then
                local ok, l = pcall(entry.fn)
                return ok and l or nil
            end
            local cur = LP:FindFirstChild("PlayerGui")
            for i = 1, #entry do
                if not cur then return nil end
                cur = cur:FindFirstChild(entry[i])
            end
            if cur and (cur:IsA("TextLabel") or cur:IsA("TextButton") or cur:IsA("TextBox")) then return cur end
            return nil
        end
        local function render(entry, label, value)
            if entry.mode == "lvl" then
                local out, n = tostring(label.Text):gsub("%d[%d,%.]*", value, 1)
                if n == 0 then return value end
                return out
            end
            return value
        end
        local function setLabel(entry, label, value)
            local st = labelState[label]
            if not st then
                st = { orig = label.Text }
                labelState[label] = st
                st.conn = label:GetPropertyChangedSignal("Text"):Connect(function()
                    if not st.target then return end
                    local want = render(entry, label, st.target)
                    if label.Text ~= want then label.Text = want end -- the game wrote its real number: put ours back
                end)
            end
            st.target = value
            local want = render(entry, label, value)
            if label.Text ~= want then label.Text = want end
        end
        local function ApplyFakeStats()
            for key, entries in pairs(FAKE_PATHS) do
                local v = effective(key)
                if v ~= nil and v ~= "" then
                    local shown = FormatNum(v)
                    if shown ~= "" then
                        for _, entry in ipairs(entries) do
                            local label = resolve(entry)
                            if label then pcall(setLabel, entry, label, shown) end
                        end
                    end
                end
            end
        end
        local function ResetStats()
            for label, st in pairs(labelState) do
                pcall(function() if st.conn then st.conn:Disconnect() end end)
                pcall(function() if label.Parent then label.Text = st.orig end end)
            end
            labelState = {}
        end
        local function StartKeep()
            keepToken = keepToken + 1
            local my = keepToken
            task.spawn(function()
                while KeepActive and my == keepToken do
                    pcall(ApplyFakeStats) -- also catches UI that is created later (the in-round HUD)
                    task.wait(0.5)
                end
            end)
        end
        -- Live counter: the shown Tickets value grows by itself (visual only)
        local counter = { enabled = false, rate = 1, interval = 5, token = 0 }
        local function CounterBase()
            local n = tonumber((tostring(FakeData.Tickets):gsub("[^%d]", "")))
            if n then return n end
            for _, entry in ipairs(FAKE_PATHS.Tickets) do
                local l = resolve(entry)
                if l then
                    local st = labelState[l]
                    local d = tostring(st and st.orig or l.Text):gsub("[^%d]", "")
                    if d ~= "" then return tonumber(d) or 0 end
                end
            end
            return 0
        end
        local function StartCounter()
            counter.token = counter.token + 1
            local my = counter.token
            task.spawn(function()
                local val = CounterBase()
                while counter.enabled and my == counter.token do
                    FakeData.Tickets = tostring(val)
                    pcall(ApplyFakeStats)
                    task.wait(math.max(0.2, counter.interval))
                    val = val + counter.rate
                end
            end)
        end
        local function notify(title, content, dur)
            pcall(function() if WindUI then WindUI:Notify({ Title = title, Content = content, Duration = dur or 3 }) end end)
        end
        FakeSection:Paragraph({
            Title = "Information",
            Desc = "Client-side only. Tickets / Tokens / Points / Vouchers / Wins / Streak / Level are changed everywhere the game shows them (Home, Shop, Event, in-round HUD).",
        })
        local inputs = {
            { "Level", "Set Fake Level", "Example: 9999" },
            { "XP", "Set Fake XP (current)", "Example: 480" },
            { "Tokens", "Set Fake Tokens (coins)", "Example: 1000000" },
            { "Points", "Set Fake Points", "Example: 50000" },
            { "Tickets", "Tickets - OUTSIDE (Home / Shop / Event)", "Example: 250000" },
            { "TicketsIn", "Tickets - INSIDE (in-round HUD)", "Empty = same as outside" },
            { "Vouchers", "Set Fake Vouchers", "Example: 100" },
            { "Wins", "Set Fake Wins (+ Leaderboard)", "Example: 1500" },
            { "Streak", "Streak - OUTSIDE (Home / Popups / Leaderboard)", "Example: 99" },
            { "StreakIn", "Streak - INSIDE (in-round HUD)", "Empty = same as outside" },
            { "ToolUses", "Set Fake Tool Uses Left", "Example: 99" },
            { "Boost", "Set Fake Play-Wave Boost", "Example: 5" },
            { "EventValue", "Set Fake Event Counter (HUD)", "Example: 100" },
            { "RewardAmount", "Set Fake Reward / Purchase Amount", "Example: 500" },
            { "ItemAmount", "Set Fake Item Amount (Inventory)", "Example: 99" },
        }
        for _, row in ipairs(inputs) do
            FakeSection:Input({
                Title = row[2],
                Placeholder = row[3],
                Numeric = true,
                Callback = function(val) FakeData[row[1]] = tostring(val or "") end,
            })
        end
        FakeSection:Toggle({
            Title = "Inside follows Outside (Tickets / Streak)",
            Value = true,
            Callback = function(state) linkInside = state == true end,
        })
        FakeSection:Button({
            Title = "Fill Everything (Flex Preset)",
            Callback = function()
                local preset = { Level = "999", XP = "999", Tokens = "9999999", Points = "999999", Tickets = "9999999",
                    Vouchers = "999", Wins = "9999", Streak = "999", ToolUses = "99" }
                for k, v in pairs(preset) do FakeData[k] = v end
                KeepActive = true
                StartKeep()
                pcall(ApplyFakeStats)
                notify("Flex Preset", "Everything filled and kept active", 3)
            end,
        })
        FakeSection:Toggle({
            Title = "Keep Stats Active (Auto-Update)",
            Value = false,
            Callback = function(state)
                KeepActive = state == true
                if KeepActive then StartKeep() else keepToken = keepToken + 1 end
                notify("Fake Stats", KeepActive and "Auto-Update Enabled" or "Auto-Update Disabled", 2)
            end,
        })
        FakeSection:Toggle({
            Title = "Live Ticket Counter (grows by itself)",
            Value = false,
            Callback = function(state)
                counter.enabled = state == true
                if counter.enabled then
                    KeepActive = true
                    StartKeep()
                    StartCounter()
                else
                    counter.token = counter.token + 1
                end
            end,
        })
        FakeSection:Input({
            Title = "Counter: tickets per step",
            Placeholder = "Default: 1",
            Numeric = true,
            Callback = function(val) counter.rate = math.max(1, tonumber(val) or 1) end,
        })
        FakeSection:Input({
            Title = "Counter: seconds per step",
            Placeholder = "Default: 5",
            Numeric = true,
            Callback = function(val) counter.interval = math.max(0.2, tonumber(val) or 5) end,
        })
        FakeSection:Button({
            Title = "Apply Fake Stats Once",
            Callback = function()
                local any = false
                for _, k in ipairs(FAKE_KEYS) do if FakeData[k] ~= "" then any = true end end
                if not any then notify("Error", "Please fill at least one field!", 3) return end
                ApplyFakeStats()
                notify("Applied!", "Fake stats set!", 3)
            end,
        })
        -- ===== Find & Replace everywhere: type the number you SEE, then the number you WANT =====
        -- Finds every label that currently shows that number (outside + inside, any page, even spots with no
        -- known path) and keeps them all changed. Display only.
        local findSeen, replaceWith, customN = "", "", 0
        local function digitsOf(v) return (tostring(v):gsub("[^%d]", "")) end
        local function eachLabel(callback)
            local pg = LP:FindFirstChild("PlayerGui")
            if not pg then return end
            local all = pg:GetDescendants()
            for i = 1, #all do
                local o = all[i]
                if o:IsA("TextLabel") or o:IsA("TextButton") then callback(o) end
                if i % 600 == 0 then task.wait() end -- never freeze the device
            end
        end
        FakeSection:Input({
            Title = "FIND: the number you see now",
            Placeholder = "Example: 2481 (commas are fine)",
            Numeric = true,
            Callback = function(val) findSeen = tostring(val or "") end,
        })
        FakeSection:Input({
            Title = "REPLACE with",
            Placeholder = "Example: 99999",
            Numeric = true,
            Callback = function(val) replaceWith = tostring(val or "") end,
        })
        FakeSection:Button({
            Title = "Find & Replace Everywhere",
            Callback = function()
                local seen, new = digitsOf(findSeen), digitsOf(replaceWith)
                if seen == "" or new == "" then
                    notify("Find & Replace", "Fill both boxes: the number you see now, and the number you want.", 4)
                    return
                end
                task.spawn(function()
                    local found = {}
                    eachLabel(function(o)
                        local first = tostring(o.Text):match("%d[%d,%.]*")
                        if first and digitsOf(first) == seen then found[#found + 1] = o end
                    end)
                    if #found == 0 then
                        notify("Find & Replace", "No label shows " .. seen .. " right now. Open the page that shows it, then try again.", 5)
                        return
                    end
                    customN = customN + 1
                    local key = "Custom" .. customN
                    FAKE_PATHS[key] = {}
                    for _, o in ipairs(found) do
                        FAKE_PATHS[key][#FAKE_PATHS[key] + 1] = { fn = function() return o.Parent and o or nil end, mode = "lvl" }
                    end
                    FakeData[key] = new
                    table.insert(FAKE_KEYS, key)
                    KeepActive = true
                    StartKeep()
                    pcall(ApplyFakeStats)
                    notify("Find & Replace", #found .. " place(s) changed and kept active", 4)
                end)
            end,
        })
        FakeSection:Button({
            Title = "Export every number on screen (file)",
            Callback = function()
                task.spawn(function()
                    local lines, seenText = {}, {}
                    eachLabel(function(o)
                        local t = tostring(o.Text)
                        if t:match("%d") and #t <= 40 then
                            local line = o:GetFullName() .. "  =  " .. t
                            if not seenText[line] then seenText[line] = true lines[#lines + 1] = line end
                        end
                    end)
                    local body = table.concat(lines, "\n")
                    pcall(function()
                        if makefolder and isfolder and not isfolder("Neo_Dump") then makefolder("Neo_Dump") end
                        if writefile then writefile("Neo_Dump/UI_Numbers.txt", body) end
                    end)
                    pcall(function() if setclipboard then setclipboard(body) end end)
                    notify("Export", #lines .. " labels saved to Neo_Dump/UI_Numbers.txt (also copied)", 5)
                end)
            end,
        })
        FakeSection:Button({
            Title = "Scan UI (how many places found)",
            Callback = function()
                local parts = {}
                for _, key in ipairs(FAKE_KEYS) do
                    local c = 0
                    for _, entry in ipairs(FAKE_PATHS[key]) do if resolve(entry) then c = c + 1 end end
                    parts[#parts + 1] = key .. " " .. c .. "/" .. #FAKE_PATHS[key]
                end
                notify("Profile scan", table.concat(parts, "  |  "), 7)
            end,
        })
        FakeSection:Button({
            Title = "Reset to Real Stats",
            Callback = function()
                KeepActive = false
                keepToken = keepToken + 1
                counter.enabled = false
                counter.token = counter.token + 1
                for _, k in ipairs(FAKE_KEYS) do FakeData[k] = "" end
                ResetStats()
                notify("Reset", "Restored your real stats", 3)
            end,
        })
        print("[Auto & Anti Tab] Fake Stats Loaded!")
    end)
end
end)
