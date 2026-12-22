-- agent Neo studio | Fix input bug: farm/farm_logic.lua
-- agent Neo studio | Refine styles: farm/farm_logic.lua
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
      local function ClearTicketCache() table.clear(collectedTickets) end
      local CreateFarmPlatform
      local guardianBusy = function() return false end
      local rescueBusy = false
      local tOpt = getgenv().NeoTicketOpt or { platform = true }
      getgenv().NeoTicketOpt = tOpt
      local function GetTicketsFolder()
        local effects = workspace:FindFirstChild("Effects")
        return effects and effects:FindFirstChild("Tickets") or nil
      end

      local _tpBusy = false
      local function CharAlive(char)
        if not char or not char.Parent then return false end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health <= 0 then return false end

        local ok, removing = pcall(function() return char:GetAttribute("Removing") or char:GetAttribute("Destroying") end)
        if ok and removing then return false end
        return true
      end
      local function ZeroVelocity(hrp)
        pcall(function()
          if hrp.AssemblyLinearVelocity then hrp.AssemblyLinearVelocity = Vector3.zero end
          if hrp.AssemblyAngularVelocity then hrp.AssemblyAngularVelocity = Vector3.zero end
        end)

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
        if duration <= 0.02 then return SnapTeleport(hrp, char, targetCFrame) end
        local startCF = hrp.CFrame
        local dist = (startCF.Position - targetCFrame.Position).Magnitude

        if dist < 4 then return SnapTeleport(hrp, char, targetCFrame) end
        if dist > 120 then

          local mid = startCF:Lerp(targetCFrame, 0.55)
          SnapTeleport(hrp, char, mid)
          task.wait(0.03)
          if not CharAlive(char) or not hrp.Parent then return false end
          return SnapTeleport(hrp, char, targetCFrame)
        end
        if _tpBusy then return SnapTeleport(hrp, char, targetCFrame) end
        _tpBusy = true
        local t0 = os.clock()
        local ok = true
        while os.clock() - t0 < duration do
          if not CharAlive(char) or not hrp.Parent then
            ok = false
            break
          end
          local a = math.clamp((os.clock() - t0) / duration, 0, 1)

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
        if ok and CharAlive(char) and hrp.Parent then SnapTeleport(hrp, char, targetCFrame) end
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
          if smooth then return SmoothTeleport(hrp, char, targetCFrame, duration) end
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
            SafeTeleport(pivotCFrame, { Smooth = false })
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
                      task.delay(5, function() collectedTickets[ticket] = nil end)

                      if tOpt.platform and ticketFarmActive and not guardianBusy() then GoToPlatform() end
                    end
                  end
                end
              end

              if
                tOpt.platform
                and ticketFarmActive
                and not collectedAny
                and not guardianBusy()
                and FarAwayFromPlatform()
              then
                GoToPlatform()
              end
              task.wait(0.1)
            end
          end
        end)
        if WindUI and WindUI.Notify then
          WindUI:Notify({
            Title = "Ticket Farm",
            Content = tOpt.platform and "Started - resting on a safe platform between tickets"
              or "Started smart ticket collecting!",
            Duration = 2,
          })
        end
      end
      local function StopTicketFarm()
        if farmThreads.ticket then
          task.cancel(farmThreads.ticket)
          farmThreads.ticket = nil
        end
        ClearTicketCache()
        if WindUI and WindUI.Notify then WindUI:Notify({ Title = "Ticket Farm", Content = "Stopped", Duration = 2 }) end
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

            if gOpt.downedWait > 0 and WaitState("alive", gOpt.downedWait) then
              gNotify("Revived by a teammate")
              ReturnToFarm()
              return
            end
          end
          if ReadState() == "alive" then return end
          task.wait(gOpt.respawnDelay)
          local events = getgenv().NeoEventsProxy
          local setMode = events and events:FindFirstChild("SetPlayerMode")
          if not setMode then
            gNotify("SetPlayerMode remote not found")
            return
          end

          local allowMenu = gOpt.menuFallback
          if allowMenu == nil then allowMenu = (initial == "downed") end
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
            while os.clock() - t0 < 2 and GS.menuAt < stageStart do
              task.wait(0.05)
            end
            for _ = 1, 3 do
              if ReadState() == "alive" then break end
              pcall(function() setMode:FireServer(true) end)
              if WaitState("alive", 5) then break end
              task.wait(0.5)
            end
          end
          if ReadState() ~= "alive" then
            gNotify("Respawn failed - try again manually")
            return
          end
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
              if b == "Down" then
                GS.downAt = tick()
              elseif b == "Die" then
                GS.dieAt = tick()
              elseif b == "Revive" then
                GS.reviveAt = tick()
              end
            end
          end)
        end)
        pcall(function()
          local menu = events:WaitForChild("MenuUISetType", 15)
          menu.OnClientEvent:Connect(function(v)
            if v == true then GS.menuAt = tick() end
          end)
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
        if not ticketFarmActive and not cashFarmActive then DestroyFarmPlatform() end
        if WindUI and WindUI.Notify then WindUI:Notify({ Title = "AFK Farm", Content = "Stopped", Duration = 2 }) end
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
            if not R.NextbotNear(pos, 45) then
              local d = hrp and (pos - hrp.Position).Magnitude or 0
              if d < bestD then
                best, bestD = c, d
              end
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
          teleport = true,
          returnBack = false,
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
          WindUI:Notify({
            Title = "Cash Farm",
            Content = "Waiting on the platform - will rescue anyone who goes down",
            Duration = 2,
          })
        end
      end
      local function StopCashFarm()
        rescueBusy = false
        if farmThreads.cash then
          task.cancel(farmThreads.cash)
          farmThreads.cash = nil
        end
        if WindUI and WindUI.Notify then WindUI:Notify({ Title = "Cash Farm", Content = "Stopped", Duration = 2 }) end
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
