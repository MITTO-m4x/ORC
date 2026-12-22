-- ============================================================================
-- NEO EXTRAS v1: Speed Meter + Bhop Trainer, Round HUD, Revive Assist, Radar + Danger Alert, Unlock Presets
-- (nothing is created or scanned until the player turns a toggle on)
-- ============================================================================
task.spawn(function()
    local PREMIUM = true
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local UIS = game:GetService("UserInputService")
    local StatsSvc = game:GetService("Stats")
    local LP = Players.LocalPlayer

    local t0 = os.clock()
    while not getgenv().NeoAllLoaded and os.clock() - t0 < 120 do task.wait(0.5) end
    task.wait(1.5)
    local Tabs = getgenv().Tabs
    if not (Tabs and Tabs.Misc and Tabs.ESP) then return end

    local function notify(title, content, dur)
        pcall(function()
            local W = getgenv().WindUI
            if W and W.Notify then W:Notify({ Title = title, Content = content, Duration = dur or 3 }) end
        end)
    end
    local function lazy(s) if getgenv().NeoLazyWait then getgenv().NeoLazyWait(s) else task.wait(s) end end

    -- ---------- state ----------
    local S = { speed = false, trainer = false, round = false, downedList = false, downedArrow = false,
                radar = false, alert = false, radarRange = 250, alertDist = 60 }
    local D = { bots = {}, downed = {}, alive = 0, downedCount = 0 } -- refreshed 5x per second
    local peak, streak, best = 0, 0, 0
    local fpsAvg = 1 / 60

    -- ---------- gui ----------
    local gui, ui = nil, {}
    local function mkLabel(parent, pos, size, text, color, ts, align)
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Position, l.Size = pos, size
        l.Font = Enum.Font.GothamBold
        l.TextSize = ts or 14
        l.TextColor3 = color or Color3.new(1, 1, 1)
        l.TextXAlignment = align or Enum.TextXAlignment.Left
        l.TextStrokeTransparency = 0.6
        l.Text = text
        l.Parent = parent
        return l
    end
    local function mkPanel(pos, size)
        local f = Instance.new("Frame")
        f.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
        f.BackgroundTransparency = 0.22
        f.BorderSizePixel = 0
        f.Position, f.Size = pos, size
        f.Visible = false
        f.Parent = gui
        local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 8) c.Parent = f
        local st = Instance.new("UIStroke") st.Color = Color3.fromRGB(130, 100, 255) st.Transparency = 0.35 st.Parent = f
        return f
    end
    local function mkArrow(color)
        local box = Instance.new("Frame")
        box.BackgroundTransparency = 1
        box.AnchorPoint = Vector2.new(0.5, 0.5)
        box.Size = UDim2.fromOffset(46, 46)
        box.Visible = false
        box.Parent = gui
        local a = Instance.new("TextLabel")
        a.Name = "A"
        a.BackgroundTransparency = 1
        a.AnchorPoint = Vector2.new(0.5, 0.5)
        a.Position = UDim2.fromScale(0.5, 0.4)
        a.Size = UDim2.fromOffset(30, 30)
        a.Font = Enum.Font.GothamBlack
        a.TextSize = 28
        a.TextColor3 = color
        a.TextStrokeTransparency = 0.3
        a.Text = "^"
        a.Parent = box
        local d = Instance.new("TextLabel")
        d.Name = "D"
        d.BackgroundTransparency = 1
        d.Position = UDim2.fromScale(0, 0.72)
        d.Size = UDim2.fromScale(1, 0.28)
        d.Font = Enum.Font.GothamBold
        d.TextSize = 12
        d.TextColor3 = Color3.new(1, 1, 1)
        d.TextStrokeTransparency = 0.3
        d.Text = ""
        d.Parent = box
        return box
    end
    local function ensureGui()
        if gui and gui.Parent then return end
        gui = Instance.new("ScreenGui")
        gui.Name = "NeoExtras"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 40
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        local ok = pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
        if not ok or not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end
        ui = {}
        ui.speedP = mkPanel(UDim2.new(0.5, -95, 0, 8), UDim2.fromOffset(190, 52))
        ui.speedL = mkLabel(ui.speedP, UDim2.fromOffset(10, 2), UDim2.new(1, -20, 0, 30), "SPEED 0.0", Color3.fromRGB(255, 255, 255), 22)
        ui.peakL = mkLabel(ui.speedP, UDim2.fromOffset(10, 30), UDim2.new(1, -20, 0, 18), "PEAK 0.0", Color3.fromRGB(170, 150, 255), 13)
        ui.trainP = mkPanel(UDim2.new(0.5, -95, 0, 66), UDim2.fromOffset(190, 46))
        ui.trainL = mkLabel(ui.trainP, UDim2.fromOffset(10, 2), UDim2.new(1, -20, 0, 24), "BHOP: jump on landing", Color3.fromRGB(255, 255, 255), 15)
        ui.trainS = mkLabel(ui.trainP, UDim2.fromOffset(10, 26), UDim2.new(1, -20, 0, 16), "STREAK 0  |  BEST 0", Color3.fromRGB(170, 150, 255), 12)
        ui.roundP = mkPanel(UDim2.new(1, -196, 0, 72), UDim2.fromOffset(188, 78))
        ui.roundA = mkLabel(ui.roundP, UDim2.fromOffset(10, 4), UDim2.new(1, -20, 0, 20), "ALIVE 0   DOWNED 0", Color3.fromRGB(120, 255, 160), 14)
        ui.roundB = mkLabel(ui.roundP, UDim2.fromOffset(10, 28), UDim2.new(1, -20, 0, 20), "NEXTBOTS 0", Color3.fromRGB(255, 110, 110), 14)
        ui.roundC = mkLabel(ui.roundP, UDim2.fromOffset(10, 52), UDim2.new(1, -20, 0, 20), "PING 0ms   FPS 0", Color3.fromRGB(190, 190, 255), 13)
        ui.downP = mkPanel(UDim2.new(1, -196, 0, 156), UDim2.fromOffset(188, 84))
        ui.downT = mkLabel(ui.downP, UDim2.fromOffset(10, 3), UDim2.new(1, -20, 0, 16), "DOWNED TEAMMATES", Color3.fromRGB(120, 255, 160), 12)
        ui.downL = {}
        for i = 1, 3 do
            ui.downL[i] = mkLabel(ui.downP, UDim2.fromOffset(10, 4 + i * 20), UDim2.new(1, -20, 0, 18), "", Color3.new(1, 1, 1), 13)
        end
        ui.arrows = {}
        for i = 1, 6 do ui.arrows[i] = mkArrow(Color3.fromRGB(255, 70, 70)) end
        ui.downArrow = mkArrow(Color3.fromRGB(90, 255, 140))
        ui.vig = Instance.new("Frame")
        ui.vig.BackgroundColor3 = Color3.fromRGB(255, 20, 20)
        ui.vig.BackgroundTransparency = 1
        ui.vig.BorderSizePixel = 0
        ui.vig.Size = UDim2.fromScale(1, 1)
        ui.vig.Visible = false
        ui.vig.Parent = gui
        ui.ping = Instance.new("Sound")
        ui.ping.SoundId = "rbxasset://sounds/electronicpingshort.wav"
        ui.ping.Volume = 0.55
        ui.ping.Parent = gui
    end

    -- ---------- game data ----------
    local function myParts()
        local c = LP.Character
        return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
    end
    local lastScan = 0
    local function refreshData()
        local root = myParts()
        -- nextbots: models in workspace.Players with Team == "Nextbot"
        local bots = {}
        local pf = workspace:FindFirstChild("Players")
        if pf then
            for _, m in ipairs(pf:GetChildren()) do
                if m:IsA("Model") and m:GetAttribute("Team") == "Nextbot" then
                    local r = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
                    if r then bots[#bots + 1] = r end
                end
            end
        end
        D.bots = bots
        -- players: the game's CharacterService
        local alive, downedN, downed = 0, 0, {}
        local okS, svc = pcall(function() return NeoCharService() end)
        if okS and svc then
            local okC, chars = pcall(function() return svc:GetCharacters() end)
            if okC and type(chars) == "table" then
                for i = 1, #chars do
                    local v = chars[i]
                    if type(v) == "table" and v.Done and v.PrimaryPart then
                        local model = v.PrimaryPart.Parent
                        if not (model and model:GetAttribute("Team") == "Nextbot") then
                            local st = nil
                            pcall(function() st = v.State and v.State.State end)
                            if st == "Downed" then
                                downedN = downedN + 1
                                if not v.Local then
                                    local d = root and (v.PrimaryPart.Position - root.Position).Magnitude or 0
                                    downed[#downed + 1] = { name = model and model.Name or "?", pos = v.PrimaryPart.Position, dist = d }
                                end
                            elseif st ~= "Dead" then
                                alive = alive + 1
                            end
                        end
                    end
                end
            end
        end
        table.sort(downed, function(a, b) return a.dist < b.dist end)
        D.downed, D.alive, D.downedCount = downed, alive, downedN
    end

    -- ---------- per frame ----------
    local conn, acc = nil, 0
    local landedAt, wasGround = 0, false
    local lastBeep = 0

    local function placeArrow(box, cam, worldPos, dist, range, nearColor, farColor)
        local sp, on = cam:WorldToViewportPoint(worldPos)
        if on and sp.Z > 0 then box.Visible = false return end
        local rel = cam.CFrame:PointToObjectSpace(worldPos)
        local ang = math.atan2(rel.X, -rel.Z)
        local vp = cam.ViewportSize
        box.Position = UDim2.fromOffset(vp.X / 2 + math.sin(ang) * vp.X * 0.42, vp.Y / 2 - math.cos(ang) * vp.Y * 0.36)
        local a, d = box:FindFirstChild("A"), box:FindFirstChild("D")
        if a then
            a.Rotation = math.deg(ang)
            local k = math.clamp(dist / range, 0, 1)
            a.TextColor3 = nearColor:Lerp(farColor, k)
            a.TextSize = 22 + (1 - k) * 14
        end
        if d then d.Text = tostring(math.floor(dist)) end
        box.Visible = true
    end

    local function frame(dt)
        fpsAvg = fpsAvg * 0.9 + dt * 0.1
        if not (S.speed or S.trainer or S.round or S.downedList or S.downedArrow or S.radar or S.alert) then return end
        ensureGui()
        local root, hum = myParts()
        local cam = workspace.CurrentCamera
        acc = acc + dt
        if acc >= 0.2 then
            acc = 0
            if S.round or S.downedList or S.downedArrow or S.radar or S.alert then pcall(refreshData) end
        end

        -- speed meter
        ui.speedP.Visible = S.speed
        if S.speed and root then
            local v = root.AssemblyLinearVelocity
            local sp = Vector3.new(v.X, 0, v.Z).Magnitude
            if sp > peak then peak = sp end
            ui.speedL.Text = string.format("SPEED %.1f", sp)
            ui.peakL.Text = string.format("PEAK %.1f", peak)
            ui.speedL.TextColor3 = Color3.fromRGB(255, 255, 255):Lerp(Color3.fromRGB(120, 255, 160), math.clamp(sp / 80, 0, 1))
        end

        -- bhop trainer: how fast you jump after touching the ground
        ui.trainP.Visible = S.trainer
        if S.trainer and hum then
            local ground = hum.FloorMaterial ~= Enum.Material.Air
            if ground and not wasGround then landedAt = os.clock() end
            wasGround = ground
        end

        -- round hud
        ui.roundP.Visible = S.round
        if S.round then
            ui.roundA.Text = string.format("ALIVE %d   DOWNED %d", D.alive, D.downedCount)
            ui.roundB.Text = string.format("NEXTBOTS %d", #D.bots)
            local ping = 0
            pcall(function() ping = math.floor(StatsSvc.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
            ui.roundC.Text = string.format("PING %dms   FPS %d", ping, math.floor(1 / math.max(fpsAvg, 0.001)))
        end

        -- revive assist
        ui.downP.Visible = S.downedList
        if S.downedList then
            for i = 1, 3 do
                local e = D.downed[i]
                ui.downL[i].Text = e and string.format("%s  %dm", e.name, math.floor(e.dist)) or ""
            end
            if #D.downed == 0 then ui.downL[1].Text = "nobody is downed" end
        end
        local nearest = D.downed[1]
        if S.downedArrow and nearest and cam then
            placeArrow(ui.downArrow, cam, nearest.pos, nearest.dist, 150, Color3.fromRGB(90, 255, 140), Color3.fromRGB(90, 255, 140))
        else
            ui.downArrow.Visible = false
        end

        -- radar + danger alert
        local nearBot = math.huge
        if (S.radar or S.alert) and root and cam then
            local list = {}
            for _, r in ipairs(D.bots) do
                if r.Parent then
                    local d = (r.Position - root.Position).Magnitude
                    if d < nearBot then nearBot = d end
                    if d <= S.radarRange then list[#list + 1] = { r = r, d = d } end
                end
            end
            table.sort(list, function(a, b) return a.d < b.d end)
            for i = 1, #ui.arrows do
                local e = list[i]
                if S.radar and e then
                    placeArrow(ui.arrows[i], cam, e.r.Position, e.d, S.radarRange, Color3.fromRGB(255, 50, 50), Color3.fromRGB(255, 200, 80))
                else
                    ui.arrows[i].Visible = false
                end
            end
        else
            for i = 1, #ui.arrows do ui.arrows[i].Visible = false end
        end
        if S.alert and nearBot <= S.alertDist then
            local k = 1 - (nearBot / S.alertDist)
            ui.vig.Visible = true
            ui.vig.BackgroundTransparency = 0.93 - 0.18 * k * (0.6 + 0.4 * math.sin(os.clock() * (6 + 8 * k)))
            local gap = math.clamp(0.9 - 0.75 * k, 0.12, 0.9)
            if os.clock() - lastBeep >= gap then
                lastBeep = os.clock()
                ui.ping.PlaybackSpeed = 1 + 0.9 * k
                ui.ping:Play()
            end
        elseif ui.vig then
            ui.vig.Visible = false
        end
    end

    local function sync()
        local any = S.speed or S.trainer or S.round or S.downedList or S.downedArrow or S.radar or S.alert
        if any and not conn then
            ensureGui()
            conn = RunService.RenderStepped:Connect(function(dt) pcall(frame, dt) end)
        elseif not any and conn then
            conn:Disconnect() conn = nil
            if gui then
                for _, k in ipairs({ "speedP", "trainP", "roundP", "downP", "downArrow", "vig" }) do if ui[k] then ui[k].Visible = false end end
                for _, a in ipairs(ui.arrows or {}) do a.Visible = false end
            end
        end
    end

    -- bhop trainer rating (when you press jump)
    UIS.JumpRequest:Connect(function()
        if not S.trainer or not ui.trainL then return end
        local dt = os.clock() - landedAt
        if dt > 0.6 then return end
        local txt, col
        if dt <= 0.06 then txt, col = "PERFECT", Color3.fromRGB(120, 255, 160) streak = streak + 1
        elseif dt <= 0.14 then txt, col = "GOOD", Color3.fromRGB(255, 230, 110) streak = streak + 1
        else txt, col = "LATE", Color3.fromRGB(255, 100, 100) streak = 0 end
        if streak > best then best = streak end
        ui.trainL.Text = string.format("%s  %dms", txt, math.floor(dt * 1000))
        ui.trainL.TextColor3 = col
        ui.trainS.Text = string.format("STREAK %d  |  BEST %d", streak, best)
    end)

    -- ---------- menu: Speed Meter ----------
    local SM = Tabs.Misc:Section({ Title = "Speed Meter", Side = "Right", Collapsed = false })
    SM:Toggle({ Title = "Speed Meter HUD", Value = false, Callback = function(v) S.speed = v sync() end })
    SM:Toggle({ Title = "Bhop Trainer (landing timing)", Value = false, Callback = function(v) S.trainer = v sync() end })
    SM:Button({ Title = "Reset Peak and Streak", Callback = function()
        peak, streak, best = 0, 0, 0
        if ui.trainS then ui.trainS.Text = "STREAK 0  |  BEST 0" end
        notify("Speed Meter", "Reset", 2)
    end })
    lazy(0.1)

    -- ---------- menu: Revive Assist ----------
    local RA = Tabs.Misc:Section({ Title = "Revive Assist", Side = "Right", Collapsed = false })
    RA:Toggle({ Title = "Downed Teammates List", Value = false, Callback = function(v) S.downedList = v sync() end })
    RA:Toggle({ Title = "Arrow To Nearest Downed", Value = false, Callback = function(v) S.downedArrow = v sync() end })
    lazy(0.1)

    -- ---------- menu: Round HUD ----------
    local RH = Tabs.ESP:Section({ Title = "Round HUD", Side = "Right", Collapsed = false })
    RH:Toggle({ Title = "Round HUD (alive, downed, nextbots, ping, fps)", Value = false, Callback = function(v) S.round = v sync() end })
    lazy(0.1)

    if PREMIUM then
        -- ---------- menu: Radar + Danger Alert ----------
        local RD = Tabs.ESP:Section({ Title = "Radar & Danger Alert", Side = "Right", Collapsed = false })
        RD:Toggle({ Title = "Nextbot Radar (screen edge arrows)", Value = false, Callback = function(v) S.radar = v sync() end })
        RD:Slider({ Title = "Radar Range", Value = { Min = 50, Max = 600, Default = 250 }, Step = 10, Callback = function(v) S.radarRange = tonumber(v) or 250 end })
        RD:Toggle({ Title = "Danger Alert (red flash + beep)", Value = false, Callback = function(v) S.alert = v sync() end })
        RD:Slider({ Title = "Alert Distance", Value = { Min = 20, Max = 150, Default = 60 }, Step = 5, Callback = function(v) S.alertDist = tonumber(v) or 60 end })
        lazy(0.1)

        -- ---------- menu: Unlock Presets ----------
        if Tabs.OP then
            local FILE = "NeoHyper_UnlockPresets.json"
            local presets = {}
            pcall(function()
                if isfile and readfile and isfile(FILE) then
                    presets = game:GetService("HttpService"):JSONDecode(readfile(FILE)) or {}
                end
            end)
            local function persist()
                pcall(function()
                    if writefile then writefile(FILE, game:GetService("HttpService"):JSONEncode(presets)) end
                end)
            end
            local slot = "1"
            local UP = Tabs.OP:Section({ Title = "Unlock Presets", Side = "Left", Collapsed = false })
            UP:Dropdown({ Title = "Preset slot", Values = { "1", "2", "3", "4", "5" }, Value = "1", Callback = function(v)
                slot = tostring(type(v) == "table" and (v.Title or v[1]) or v)
            end })
            local function api()
                local M = getgenv().Neo_UnlockAll
                if not (M and M.IsEnabled and M.IsEnabled() and M.GetLoadoutState) then
                    notify("Unlock Presets", "Turn Unlock All on first", 3)
                    return nil
                end
                return M
            end
            UP:Button({ Title = "Save current loadout to slot", Callback = function()
                local M = api() if not M then return end
                presets[slot] = M.GetLoadoutState()
                persist()
                notify("Unlock Presets", "Saved to slot " .. slot, 3)
            end })
            UP:Button({ Title = "Load slot", Callback = function()
                local M = api() if not M then return end
                local p = presets[slot]
                if not p then notify("Unlock Presets", "Slot " .. slot .. " is empty", 3) return end
                task.spawn(function() pcall(M.ApplyLoadoutState, p, true) end)
                notify("Unlock Presets", "Loaded slot " .. slot, 3)
            end })
            UP:Button({ Title = "Clear slot", Callback = function()
                presets[slot] = nil
                persist()
                notify("Unlock Presets", "Cleared slot " .. slot, 3)
            end })
        end
    end
end)

task.spawn(function()
    NeoLazyWait(1.4)
    getgenv().NeoAllLoaded = true
    pcall(getgenv().NeoLoadReport)
    task.spawn(function() -- final ordering of the cards (runs a few times in case some builders finish late)
        for _ = 1, 40 do
            task.wait(3)
            pcall(function()
                local T = getgenv().Tabs or Tabs
                if T and T.Misc then getgenv().NeoArrangeTab(T.Misc, getgenv().NeoMiscOrder) end
                for tabName, ord in pairs(getgenv().NeoTabOrders or {}) do
                    if T and T[tabName] then pcall(getgenv().NeoArrangeTab, T[tabName], ord) end
                end
            end)
            pcall(function() getgenv().NeoArrangeTab(Main, getgenv().NeoHomeOrder) end)
        end
    end)
    pcall(function()
        local W = getgenv().WindUI or WindUI
        if W and W.Notify then
            W:Notify({
                Title = "Neo Hyper 2.6",
                Content = "All stages loaded",
                Duration = 3
            })
        end
    end)
end)
