task.spawn(function()
    NeoLazyWait(0.7)
    pcall(function()
        if getgenv().NeoPhaseNotify then getgenv().NeoPhaseNotify(3, 6, "Misc") end
    end)
    Window = Window or getgenv().Window or _G.Window
    WindUI = WindUI or getgenv().WindUI or _G.WindUI
    Tabs = Tabs or {}
do
    local Tabs = Tabs or {}
    Tabs = Tabs or getgenv().Tabs or {}
    if not Tabs.Misc and Window then
-- [Misc] تاب الحركات والمتنوع
        Tabs.Misc = Window:Tab({ Title = "Misc", Icon = "box", Locked = false })
    end
    getgenv().Tabs = Tabs
    local MiscTab = Tabs.Misc
    if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.15) else task.wait(0.15) end
    local MainTab = MainTab or MiscTab
    pcall(function()
        local PlayerCfg = {
            speedOn = false,
            speedMul = 1.5,
            jumpOn = false,
            jumpPower = 30,
            multiJumpOn = false,
        }
        local speedHooked = false
        local oldSpeedChange = nil
        local lastSpeedSelf, lastSpeedState, lastSpeedValue = nil, nil, nil
        local function findMovementStat()
            -- direct: the MoveStats class (owns SpeedChange). No getgc scan, no freeze.
            local ok, ms = pcall(function()
                return require(game:GetService("ReplicatedStorage").Objects.Game.Character.Client.Movement.MoveStats)
            end)
            if ok and type(ms) == "table" and type(rawget(ms, "SpeedChange")) == "function" then return ms end
            return nil
        end
        local function setupPlayerSpeedHook()
            if speedHooked then return end
            if type(hookfunction) ~= "function" then return end
            local ms = findMovementStat()
            if not ms then return end
            local ok = pcall(function()
                oldSpeedChange = hookfunction(ms.SpeedChange, function(self, state, value)
                    if state == "State" then
                        lastSpeedSelf, lastSpeedState, lastSpeedValue = self, state, value
                        if PlayerCfg.speedOn then
                            if type(oldSpeedChange) == "function" then
                                return oldSpeedChange(self, state, PlayerCfg.speedMul)
                            end
                            return nil
                        end
                    end
                    if type(oldSpeedChange) == "function" then
                        return oldSpeedChange(self, state, value)
                    end
                    return nil
                end)
            end)
            if ok and type(oldSpeedChange) == "function" then
                speedHooked = true
            end
        end
        local function applySpeedNow()
            if not PlayerCfg.speedOn then return end
            if not speedHooked then setupPlayerSpeedHook() end
            if type(oldSpeedChange) == "function" and lastSpeedSelf then
                pcall(oldSpeedChange, lastSpeedSelf, "State", PlayerCfg.speedMul)
            end
        end
        local function restoreSpeed()
            if type(oldSpeedChange) == "function" and lastSpeedSelf and lastSpeedValue ~= nil then
                pcall(oldSpeedChange, lastSpeedSelf, "State", lastSpeedValue)
            end
        end
        local function getHum()
            local c = LP.Character
            return c and c:FindFirstChildOfClass("Humanoid")
        end
        local jumpConn, multiConn
        local function setJump(on)
            PlayerCfg.jumpOn = on
            if jumpConn then pcall(function() jumpConn:Disconnect() end); jumpConn = nil end
            if not on then return end
            jumpConn = RunService.Heartbeat:Connect(function()
                if not PlayerCfg.jumpOn then return end
                local h = getHum()
                if h then
                    pcall(function()
                        h.UseJumpPower = true
                        h.JumpPower = PlayerCfg.jumpPower
                    end)
                end
            end)
        end
        local function setMultiJump(on)
            PlayerCfg.multiJumpOn = on
            if multiConn then pcall(function() multiConn:Disconnect() end); multiConn = nil end
            if not on then return end
            multiConn = UserInputService.JumpRequest:Connect(function()
                if not PlayerCfg.multiJumpOn then return end
                local h = getHum()
                if h then
                    pcall(function()
                        h:ChangeState(Enum.HumanoidStateType.Jumping)
                    end)
                end
            end)
        end
        -- don't scan getgc at load (freezes); only when user enables Speed
        local sec = MiscTab:Section({
            Title = "Player",
            Side = "Left",
            Collapsed = false,
        })
        sec:Paragraph({
            Title = "Movement",
            Desc = "Speed uses the game movement system. 1.5 = baseline. Type any value you want.",
        })
        sec:Toggle({
            Title = "Speed",
            Value = false,
            Callback = function(state)
                PlayerCfg.speedOn = state
                if state then
                    setupPlayerSpeedHook()
                    applySpeedNow()
                else
                    restoreSpeed()
                end
            end
        })
        sec:Input({
            Title = "Speed Multiplier",
            Placeholder = "1.5 = baseline",
            Value = "1.5",
            Callback = function(v)
                local n = tonumber(v)
                if n and n > 0 then
                    PlayerCfg.speedMul = n
                    if PlayerCfg.speedOn then applySpeedNow() end
                end
            end
        })
        sec:Toggle({
            Title = "Jump Power",
            Value = false,
            Callback = function(state) setJump(state) end
        })
        sec:Input({
            Title = "Jump Power Value",
            Placeholder = "e.g. 30",
            Value = "30",
            Callback = function(v)
                PlayerCfg.jumpPower = tonumber(v) or PlayerCfg.jumpPower
            end
        })
        sec:Toggle({
            Title = "Multi Jump",
            Value = false,
            Callback = function(state) setMultiJump(state) end
        })
        -- Layer Jumps = Evade internal MoveStats.JumpCap (real multi-jump layers)
        local layerJumpOn = false
        local layerJumpCount = 3
        local layerJumpsInstance, originalJumpCap = nil, nil
        local layerJumpsRespawned = false
        local function FindMoveStatsInstance()
            -- direct: your character's MoveStats object (no getgc scan, no freeze)
            local ok, inst = pcall(function()
                local svc = NeoCharService()
                local me = svc and svc:GetLocalCharacter()
                return me and me.Movement and me.Movement.MoveStats
            end)
            if ok and type(inst) == "table" and type(rawget(inst, "MoveStats")) == "table" then
                if inst ~= layerJumpsInstance then
                    layerJumpsInstance = inst
                    originalJumpCap = nil
                end
                layerJumpsRespawned = false
                return inst
            end
            return layerJumpsInstance
        end
        local function applyLayerJumps()
            if not layerJumpOn then
                if layerJumpsInstance and originalJumpCap then
                    pcall(function()
                        local ms = rawget(layerJumpsInstance, "MoveStats")
                        if type(ms) == "table" then ms.JumpCap = originalJumpCap end
                    end)
                    originalJumpCap = nil
                end
                return
            end
            local inst = FindMoveStatsInstance()
            if not inst then return end
            pcall(function()
                local ms = rawget(inst, "MoveStats")
                if type(ms) == "table" and type(ms.JumpCap) == "number" then
                    if not originalJumpCap then
                        originalJumpCap = (ms.JumpCap ~= layerJumpCount) and ms.JumpCap or 1
                    end
                    ms.JumpCap = layerJumpCount
                end
            end)
        end
        LP.CharacterAdded:Connect(function()
            layerJumpsInstance = nil
            originalJumpCap = nil
            layerJumpsRespawned = true
        end)
        task.spawn(function()
            while true do
                if layerJumpOn then pcall(applyLayerJumps) end
                task.wait(0.35)
            end
        end)
        sec:Toggle({
            Title = "Layer Jumps",
            Value = false,
            Callback = function(state)
                layerJumpOn = state and true or false
                applyLayerJumps()
                if WindUI and WindUI.Notify then
                    WindUI:Notify({
                        Title = "Layer Jumps",
                        Content = state and ("On · layers " .. tostring(layerJumpCount)) or "Off",
                        Duration = 2,
                    })
                end
            end
        })
        sec:Slider({
            Title = "Layer Jumps Count",
            Value = { Min = 2, Max = 20, Default = 3 },
            Step = 1,
            Callback = function(v)
                layerJumpCount = math.floor(tonumber(v) or 3)
                if layerJumpOn then applyLayerJumps() end
            end,
        })
        pcall(function() sec:Open() end)
    end)
    getgenv().NeoFloatingButtonLocks = getgenv().NeoFloatingButtonLocks or {}
    getgenv().NeoFloatRegistry = getgenv().NeoFloatRegistry or {}
    local FloatingButtonLocks = getgenv().NeoFloatingButtonLocks
    local function SetFloatingButtonLock(guiName, locked)
        FloatingButtonLocks[guiName] = locked == true
        getgenv().NeoFloatingButtonLocks = FloatingButtonLocks
    end
    -- Unified lock check: works with both logical keys and obfuscated ScreenGui names
    local function IsFloatingLocked(guiOrName)
        if type(guiOrName) == "string" then
            return FloatingButtonLocks[guiOrName] == true
        end
        if typeof(guiOrName) == "Instance" then
            local logical = guiOrName:GetAttribute("NeoLogicalKey")
            if logical and FloatingButtonLocks[logical] == true then return true end
            -- also try common aliases
            if logical then
                local aliases = {
                    Fly = "FlyFloatingButton",
                    Carry = "CarryFloatingButton",
                    Revive = "ReviveFloatingButton",
                    AutoCrouch = "AutoCrouchFloating",
                }
                local alias = aliases[logical]
                if alias and FloatingButtonLocks[alias] == true then return true end
            end
            if FloatingButtonLocks[guiOrName.Name] == true then return true end
        end
        return false
    end
    getgenv().NeoIsFloatingLocked = IsFloatingLocked
    -- Floating buttons: the engine lives in an external file (NeoFloat.lua on GitHub), downloaded the first time a button is created.
    do
        getgenv().NEO_FLOAT_URL = getgenv().NEO_FLOAT_URL or "https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/refs/heads/main/EVADE/scr/ui/NeoFloat.lua"
        local loading = false
        local function loadFloat()
            if getgenv().NeoFloatReady then return true end
            if loading then
                local t0 = os.clock()
                while loading and os.clock() - t0 < 20 do task.wait(0.05) end
                return getgenv().NeoFloatReady == true
            end
            loading = true
            local ok, err = pcall(function()
                local src = game:HttpGet(getgenv().NEO_FLOAT_URL)
                local fn, perr = loadstring(src, "=NeoFloat")
                if not fn then error(perr) end
                fn()
            end)
            loading = false
            if not (ok and getgenv().NeoFloatReady) then
                warn("[Neo] floating buttons file could not be loaded: " .. tostring(err))
                pcall(function()
                    local W = getgenv().WindUI
                    if W and W.Notify then
                        W:Notify({ Title = "Floating buttons", Content = "Could not load NeoFloat.lua - check NEO_FLOAT_URL", Duration = 5 })
                    end
                end)
                return false
            end
            return true
        end
        local stub = { Instances = {}, IsStub = true }
        stub.Create = function(...)
            if loadFloat() and not getgenv().NeoFloat.IsStub then return getgenv().NeoFloat.Create(...) end
            return nil
        end
        -- these never trigger a download: without a button there is nothing to update
        stub.Destroy = function(...) if getgenv().NeoFloatReady and not getgenv().NeoFloat.IsStub then return getgenv().NeoFloat.Destroy(...) end end
        stub.SetVisual = function(...) if getgenv().NeoFloatReady and not getgenv().NeoFloat.IsStub then return getgenv().NeoFloat.SetVisual(...) end end
        stub.Get = function(...) if getgenv().NeoFloatReady and not getgenv().NeoFloat.IsStub then return getgenv().NeoFloat.Get(...) end end
        stub.Bind = function(id, toggle)
            getgenv().NeoFloatToggles = getgenv().NeoFloatToggles or {}
            if toggle then getgenv().NeoFloatToggles[id] = toggle end
        end
        getgenv().NeoFloat = stub
    end
    local function AddFloatingLockToggle(section, title, flag, guiName)
        section:Toggle({
            Title = title or " Lock Floating Button",
            Flag = flag,
            Value = FloatingButtonLocks[guiName] == true,
            Callback = function(state)
                SetFloatingButtonLock(guiName, state)
            end
        })
    end
    getgenv().NeoSetFloatingButtonLock = SetFloatingButtonLock
    getgenv().NeoAddFloatingLockToggle = AddFloatingLockToggle
    pcall(function()
       local PlayerModSection = MiscTab:Section({
            Title = "Fly",
            Side = "Left",
            Collapsed = false,
        })
      local featureStates = { FlySpeed = 50 }
      local flying = false
      local bodyVelocity = nil
      local flyFloatingGui = nil
      local bodyGyro = nil
      local character = LocalPlayer.Character
      local humanoid = character and character:FindFirstChild("Humanoid")
      local rootPart = character and character:FindFirstChild("HumanoidRootPart")
      local flyLoop = nil
      local characterAddedConnection = nil
      local function startFlying()
        character = LocalPlayer.Character
        if not character then return end
        humanoid = character:WaitForChild("Humanoid", 3)
        rootPart = character:WaitForChild("HumanoidRootPart", 3)
        if not humanoid or not rootPart then return end
        flying = true
        if bodyVelocity then bodyVelocity:Destroy() end
        if bodyGyro then bodyGyro:Destroy() end
        bodyVelocity = Instance.new("BodyVelocity")
        bodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        bodyVelocity.Velocity = Vector3.new(0, 0, 0)
        bodyVelocity.Parent = rootPart
        bodyGyro = Instance.new("BodyGyro")
        bodyGyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
        bodyGyro.CFrame = rootPart.CFrame
        bodyGyro.Parent = rootPart
        humanoid.PlatformStand = true
      end
      local function stopFlying()
        flying = false
        if bodyVelocity then
          bodyVelocity:Destroy()
          bodyVelocity = nil
        end
        if bodyGyro then
          bodyGyro:Destroy()
          bodyGyro = nil
        end
        if humanoid then
          humanoid.PlatformStand = false
        end
      end
      local function updateFly()
        if not flying or not bodyVelocity or not bodyGyro then return end
        if not humanoid or not humanoid.Parent then return end
        local camera = workspace.CurrentCamera
        local cameraCFrame = camera.CFrame
        local direction = Vector3.new(0, 0, 0)
        local moveDirection = humanoid.MoveDirection
        if moveDirection.Magnitude > 0 then
          local forwardVector = cameraCFrame.LookVector
          local rightVector = cameraCFrame.RightVector
          local forwardComponent = moveDirection:Dot(forwardVector) * forwardVector
          local rightComponent = moveDirection:Dot(rightVector) * rightVector
          direction = direction + (forwardComponent + rightComponent).Unit * moveDirection.Magnitude
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) or humanoid.Jump then
          direction = direction + Vector3.new(0, 1, 0)
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
          direction = direction - Vector3.new(0, 1, 0)
        end
        local speed = featureStates.FlySpeed or 50
        bodyVelocity.Velocity = direction.Magnitude > 0 and direction.Unit * (speed * 2) or Vector3.new(0, 0, 0)
        bodyGyro.CFrame = cameraCFrame
      end
    local FlyToggle
    local function CreateFlyFloatingButton()
        if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
        return getgenv().NeoFloat.Create({ Id="Fly", Title="FLY",
            GetState=function() return flying==true end,
            SetState=function(ns)
                if ns then if startFlying then pcall(startFlying) end
                    if not flyLoop then flyLoop = RunService.RenderStepped:Connect(function() if updateFly then updateFly() end end) end
                else if stopFlying then pcall(stopFlying) end
                    if flyLoop then pcall(function() flyLoop:Disconnect() end); flyLoop=nil end end
                flying = ns==true
            end, SyncToggle=FlyToggle })
    end
    PlayerModSection:Divider({ Title = "Movement & Mobility" })
    FlyToggle = PlayerModSection:Toggle({
      Title = "Fly",
      Value = false,
      Callback = function(state)
        if getgenv().NeoFloatBusy and ((state == true) == (flying == true)) then return end
        if state then
          if characterAddedConnection then characterAddedConnection:Disconnect() end
          characterAddedConnection = LocalPlayer.CharacterAdded:Connect(function(newChar)
            character = newChar
            task.wait(0.5)
            humanoid = character:WaitForChild("Humanoid", 3)
            rootPart = character:WaitForChild("HumanoidRootPart", 3)
            if flying == false then
              startFlying()
            end
          end)
          character = LocalPlayer.Character
          if character then
            humanoid = character:FindFirstChild("Humanoid")
            rootPart = character:FindFirstChild("HumanoidRootPart")
          end
          startFlying()
          if not flyLoop then
            flyLoop = RunService.RenderStepped:Connect(function()
              updateFly()
            end)
          end
        else
          stopFlying()
          if flyLoop then
            flyLoop:Disconnect()
            flyLoop = nil
          end
          if characterAddedConnection then
            characterAddedConnection:Disconnect()
            characterAddedConnection = nil
          end
        end
      end,
    })
    PlayerModSection:Space()
    PlayerModSection:Input({
      Title = "Fly Speed",
      Default = "50",
      Placeholder = "50",
      Callback = function(value)
        if value and tonumber(value) then
          featureStates.FlySpeed = tonumber(value)
        end
      end,
    })
    PlayerModSection:Space()
    PlayerModSection:Toggle({
      Title = "Show Fly Button",
      Flag = "FlyFloatingToggle",
      Value = false,
      Callback = function(state)
        if state then
          flyFloatingGui = CreateFlyFloatingButton()
          pcall(function() getgenv().NeoFloat.Bind("Fly", FlyToggle) end)
          WindUI:Notify({
            Title = "Fly Button",
            Content = "Floating button shown",
            Duration = 2
          })
        else
          if flyFloatingGui then
            pcall(function() flyFloatingGui:Destroy() end)
            flyFloatingGui = nil
          end
          WindUI:Notify({
            Title = "Fly Button",
            Content = "Floating button hidden",
            Duration = 2
          })
        end
      end
    })
    AddFloatingLockToggle(PlayerModSection, " Lock Fly Floating Button", "FlyFloatingLock", "FlyFloatingButton")
    PlayerModSection:Space()
    PlayerModSection:Keybind({
      Title = "Fly Keybind",
      Flag = "Keybind_Fly",
      Default = "",
      Mode = "Toggle",
      Callback = function()
        local newState = not flying
        if newState then
          startFlying()
          if not flyLoop then
            flyLoop = RunService.RenderStepped:Connect(updateFly)
          end
        else
          stopFlying()
          if flyLoop then
            flyLoop:Disconnect()
            flyLoop = nil
          end
        end
        flying = newState
        if FlyToggle then FlyToggle:SetValue(flying) end
      end
    })
    LocalPlayer.CharacterRemoving:Connect(function()
      if flying then
        stopFlying()
        if flyLoop then
          flyLoop:Disconnect()
          flyLoop = nil
        end
      end
    end)
    LocalPlayer.CharacterAdded:Connect(function(newChar)
      if flying then
        task.wait(0.5)
        stopFlying()
        task.wait(0.1)
        startFlying()
        if not flyLoop then
          flyLoop = RunService.RenderStepped:Connect(function()
            updateFly()
          end)
        end
      end
    end)

-- [Misc] طيران
    print("[Fly Floating Button] Loaded!")
    if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.15) else task.wait(0.15) end

-- [Misc] تفاعلات · كاري / ريفايف (deferred batch)
    if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.2) else task.wait(0.2) end
    local InteractionsSection = Tabs.Misc:Section({
      Title = "Interactions",
      Side = "Left",
      Collapsed = false,
    })
    getgenv().AutoCarryEnabled = false
    getgenv().AutoReviveEnabled = false
    getgenv().AutoInteractDelay = 0.05
    getgenv().NeoCarryRange = 30
    getgenv().NeoCarryInterval = 0.05
    local carryFloatingGui = nil
    local reviveFloatingGui = nil

    -- Auto Carry / Revive: Neo method (CharService Tag + Interact)
    -- Instant poll, getgc once, no blocking waits
    do
      -- =====================================================================
      -- NEO HYPER — AutoCarry + AutoRevive (v3 clean rebuild)
      -- Official Evade protocol from game extraction:
      --   Carry:   Interact:FireServer("Carry", Tag)
      --   Uncarry: Interact:FireServer("Carry")          -- no tag
      --   Revive:  Interact:FireServer("Revive", Tag, true) then ("Revive", Tag)
      -- Holding proof: CharService Local state CarryIdle/CarryMove
      --                + DataRegistry "Carrying" when available
      -- =====================================================================
      local LP = LocalPlayer or Players.LocalPlayer

      local InteractRemote = nil
      local lastChars, lastCharsAt = nil, 0

      -- state
      local isHolding = false
      local holdConfirmedAt = 0
      local lastCarryFireAt = 0
      local lastReviveFireAt = 0
      local lastAttemptTag = nil
      local carryConn = nil

      getgenv().AutoCarryEnabled = getgenv().AutoCarryEnabled == true
      getgenv().AutoReviveEnabled = getgenv().AutoReviveEnabled == true
      getgenv().NeoCarryRange = tonumber(getgenv().NeoCarryRange) or 30
      getgenv().NeoCarryInterval = tonumber(getgenv().NeoCarryInterval) or 0.05
      

      local function isMobile()
        if getgenv().NeoIsMobileDevice then
          local ok, v = pcall(getgenv().NeoIsMobileDevice)
          if ok then return v == true end
        end
        local m = false
        pcall(function()
          m = game:GetService("UserInputService").TouchEnabled == true
        end)
        return m
      end

      local function FindCharService() return NeoCharService() end
      task.defer(FindCharService)

      local function GetInteract()
        if InteractRemote and InteractRemote.Parent then return InteractRemote end
        InteractRemote = nil
        pcall(function()
          local ev = getgenv().NeoEventsProxy
          local r = ev and ev:FindFirstChild("Interact")
          if r then InteractRemote = r end
        end)
        return InteractRemote
      end

      local function GetChars()
        local now = tick()
        if lastChars and (now - lastCharsAt) < 0.05 then return lastChars end
        local cs = FindCharService()
        if not cs then return lastChars end
        local ok, chars = pcall(function() return cs:GetCharacters() end)
        if ok and type(chars) == "table" then
          lastChars, lastCharsAt = chars, now
          return chars
        end
        return lastChars
      end

      -- ---------- HOLD DETECTION (multi source, no sticky spam) ----------
      local function localStateIsCarry(chars)
        if type(chars) ~= "table" then return false end
        for i = 1, #chars do
          local v = chars[i]
          if type(v) == "table" and v.Local and type(v.State) == "table" then
            local st
            pcall(function() st = v.State.State end)
            if st == "CarryIdle" or st == "CarryMove" then
              return true
            end
          end
        end
        return false
      end

      local function dataRegistryCarrying()
        -- try common client registry patterns from extraction
        local yes = false
        pcall(function()
          if getgenv().DataRegistry and type(getgenv().DataRegistry.Get) == "function" then
            local c = getgenv().DataRegistry:Get("Carrying")
            if c ~= nil and c ~= false and c ~= 0 then yes = true end
          end
        end)
        if yes then return true end
        pcall(function()
          local cs = FindCharService()
          if not cs then return end
          -- some builds store registry on local character object
          local chars = GetChars()
          if type(chars) ~= "table" then return end
          for i = 1, #chars do
            local v = chars[i]
            if type(v) == "table" and v.Local then
              if v.DataRegistry and type(v.DataRegistry.Get) == "function" then
                local c = v.DataRegistry:Get("Carrying")
                if c ~= nil and c ~= false and c ~= 0 then yes = true end
              end
              if v.Carrying ~= nil and v.Carrying ~= false and v.Carrying ~= 0 then
                yes = true
              end
              break
            end
          end
        end)
        return yes
      end

      local function uncarryIconVisible()
        local yes = false
        pcall(function()
          local pg = LP:FindFirstChild("PlayerGui")
          if not pg then return end
          local node = pg:FindFirstChild("Game")
          node = node and node:FindFirstChild("HUD")
          node = node and node:FindFirstChild("Mobile")
          node = node and node:FindFirstChild("Center")
          node = node and node:FindFirstChild("Interact")
          node = node and node:FindFirstChild("Interact")
          if not node then return end
          local icon = node:FindFirstChild("UncarryIcon")
          if icon and icon.Visible then yes = true end
        end)
        return yes
      end

      local function refreshHolding(chars)
        local a = localStateIsCarry(chars)
        local b = dataRegistryCarrying()
        local c = uncarryIconVisible()
        local nowHold = a or b or c
        if nowHold and not isHolding then
          holdConfirmedAt = tick()
        end
        isHolding = nowHold
        carryActive = nowHold -- keep legacy flag used by other UI
        return nowHold
      end

      -- expose for Orbit/Curve uncarry helpers
      getgenv().NeoIsCarrying = function()
        return refreshHolding(GetChars() or {})
      end

      getgenv().NeoFireUncarry = function()
        local interact = GetInteract()
        if not interact then return end
        -- game requires >= 0.6s after carry start before bare "Carry" uncarry
        if isHolding and (tick() - holdConfirmedAt) < 0.6 then
          return false
        end
        pcall(function() interact:FireServer("Carry") end)
        return true
      end

      getgenv().NeoFireCarryTag = function(tag)
        local interact = GetInteract()
        if not interact or tag == nil then return end
        if isHolding then return end -- never re-fire while holding
        pcall(function() interact:FireServer("Carry", tag) end)
      end

      -- ---------- AUTO CARRY (smart: close → press 1 → check → press 2 max) ----------
      -- Not blind spam. Wait until close (~3 steps), one press, verify hold, one retry only.
      local carrySM = {
        phase = "idle", -- idle | waitClose | after1 | after2 | cool
        tag = nil,
        at = 0,
        coolUntil = 0,
      }

      local function mobileCarryButtonVisible()
        local yes = false
        pcall(function()
          local node = getgenv().NeoGetMobileInteractFrame and getgenv().NeoGetMobileInteractFrame()
          if not node then return end
          for _, name in ipairs({ "CarryIcon", "Carry", "ReviveIcon", "Revive", "UncarryIcon" }) do
            local b = node:FindFirstChild(name, true)
            if b and b:IsA("GuiObject") and b.Visible then
              yes = true
              break
            end
          end
        end)
        return yes
      end

      local function fireCarryOnce(tag, interact)
        if tag == nil then return end
        if type(tag) ~= "string" and type(tag) ~= "number" then return end
        lastCarryFireAt = tick()
        lastAttemptTag = tag
        getgenv().NeoCarryEntityId = tag
        if getgenv().NeoDoCarry then
          pcall(function() getgenv().NeoDoCarry(tag) end)
        elseif interact then
          pcall(function() interact:FireServer("Carry", tag) end)
        end
      end

      local function tryAutoCarry()
        if not getgenv().AutoCarryEnabled then
          isHolding = false
          carrySM.phase = "idle"
          carrySM.tag = nil
          return
        end
        if getgenv().CarrySlingBusy or getgenv().CarryArcBusy then return end

        local interact = GetInteract()
        if not interact then return end
        local char = LP.Character
        local myRoot = char and char:FindFirstChild("HumanoidRootPart")
        if not myRoot then return end
        local chars = GetChars()
        if not chars then return end

        -- HOLDING → stop completely (extra Carry = drop on PC)
        if refreshHolding(chars) then
          carrySM.phase = "idle"
          carrySM.tag = nil
          return
        end

        local now = tick()
        if now < (carrySM.coolUntil or 0) then
          return
        end

        -- After press: wait for server to confirm hold before any second fire
        if carrySM.phase == "after1" then
          local waitConfirm = isMobile() and 0.25 or 0.40
          if (now - carrySM.at) < waitConfirm then
            return
          end
          if refreshHolding(chars) then
            carrySM.phase = "idle"
            carrySM.tag = nil
            return
          end
          -- first press failed → ONE second press only
          if carrySM.tag then
            fireCarryOnce(carrySM.tag, interact)
            carrySM.phase = "after2"
            carrySM.at = now
          else
            carrySM.phase = "idle"
          end
          return
        end

        if carrySM.phase == "after2" then
          local waitConfirm = isMobile() and 0.30 or 0.45
          if (now - carrySM.at) < waitConfirm then
            return
          end
          if refreshHolding(chars) then
            carrySM.phase = "idle"
            carrySM.tag = nil
            return
          end
          -- both presses failed → cool down (no spam)
          carrySM.phase = "cool"
          carrySM.coolUntil = now + (isMobile() and 0.8 or 1.4)
          carrySM.tag = nil
          carrySM.phase = "idle"
          return
        end

        local detectRange = tonumber(getgenv().NeoCarryRange) or 30
        -- fire only when ~3 steps closer (≈ 8–12 studs), not at full detect range
        local fireRange = tonumber(getgenv().NeoCarryFireRange)
        if not fireRange then
          fireRange = math.clamp(detectRange * 0.4, 8, 14)
        end
        fireRange = math.min(fireRange, detectRange)

        local bestTag, bestDist = nil, detectRange
        for i = 1, #chars do
          local v = chars[i]
          if type(v) == "table" and v.Done and not v.Local and v.Tag and v.PrimaryPart then
            local downed = false
            pcall(function()
              downed = type(v.State) == "table" and v.State.State == "Downed"
            end)
            if downed then
              local d = 1e9
              pcall(function() d = (v.PrimaryPart.Position - myRoot.Position).Magnitude end)
              if d < bestDist then
                bestDist = d
                bestTag = v.Tag
              end
            end
          end
        end
        if not bestTag then
          carrySM.phase = "idle"
          carrySM.tag = nil
          return
        end

        -- Still far: wait until closer (buttons / interact window)
        if bestDist > fireRange then
          carrySM.phase = "waitClose"
          carrySM.tag = bestTag
          return
        end

        -- Optional: on mobile, prefer when HUD button is actually visible
        local method = "remote"
        pcall(function()
          if getgenv().NeoGetInteractMethod then
            method = getgenv().NeoGetInteractMethod()
          end
        end)
        if method == "ui" and not mobileCarryButtonVisible() then
          -- in range but button not up yet — wait a bit, don't spam
          return
        end

        -- Close enough → ONE press, then verify
        fireCarryOnce(bestTag, interact)
        carrySM.phase = "after1"
        carrySM.tag = bestTag
        carrySM.at = now
      end

      -- ---------- AUTO REVIVE (start -> hold ReviveLength -> finish) ----------
      local reviveHold, reviveCooldownUntil = nil, 0
      local function GetReviveLength()
        local len = 1.5
        pcall(function()
          local svc = NeoCharService()
          local me = svc:GetLocalCharacter()
          local v = me and me.DataRegistry and me.DataRegistry:Get("ReviveLength")
          if type(v) == "number" and v > 0 and v < 10 then len = v end
        end)
        return len
      end
      getgenv().NeoReviveOpts = { teleport = false, returnBack = false, skipDanger = false, dangerRadius = 45 }
      local reviveTaskBusy = false

      local function charIsDowned(c)
        local d = false
        pcall(function() d = type(c.State) == "table" and c.State.State == "Downed" end)
        return d
      end
      local function nextbotNear(pos, radius)
        local pf = workspace:FindFirstChild("Players")
        if not pf then return false end
        for _, m in ipairs(pf:GetChildren()) do
          if m:GetAttribute("Team") == "Nextbot" then
            local part = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
            if part and (part.Position - pos).Magnitude <= radius then return true end
          end
        end
        return false
      end

      -- the game's own flow (seen in the remote log): Revive(tag,true) -> hold ReviveLength -> Revive(tag)
      local function runRevive(c, tag, interact, optsIn)
        local opts = optsIn or getgenv().NeoReviveOpts
        local isActive = opts.active or function() return getgenv().AutoReviveEnabled end
        local char = LP.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local target = c.PrimaryPart
        if not (root and target) then return end
        local origin = root.CFrame
        local moved = false
        local dist0 = (root.Position - target.Position).Magnitude
        if dist0 > 6 then
          if not opts.teleport then
            if dist0 > 10 then return end -- plain Auto Revive: only people next to you
          else
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = target.CFrame * CFrame.new(0, 0, 2)
            moved = true
            task.wait(0.06)
          end
        end
        pcall(function()
          local IS = require(RS.Services.Asset.InteractionService)
          if IS and IS.Update then IS:Update() end
        end)
        pcall(function() interact:FireServer("Revive", tag, true) end)
        local len = GetReviveLength() + 0.08
        local t0 = os.clock()
        local completed = true
        while os.clock() - t0 < len do
          if not isActive() or not charIsDowned(c) then completed = false break end
          local r2 = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
          local tp = c.PrimaryPart
          if not (r2 and tp) then completed = false break end
          if opts.teleport and (r2.Position - tp.Position).Magnitude > 6 then
            r2.AssemblyLinearVelocity = Vector3.zero
            r2.CFrame = tp.CFrame * CFrame.new(0, 0, 2)
          end
          task.wait(0.05)
        end
        if completed then
          pcall(function() interact:FireServer("Revive", tag) end)
          local resend = 0
          local deadline = os.clock() + 0.6
          while os.clock() < deadline and charIsDowned(c) and resend < 2 do
            task.wait(0.2)
            if charIsDowned(c) then
              pcall(function() interact:FireServer("Revive", tag) end)
              resend = resend + 1
            end
          end
        end
        if moved and opts.returnBack then
          local r3 = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
          if r3 then
            r3.AssemblyLinearVelocity = Vector3.zero
            r3.CFrame = origin
          end
        end
      end

      -- one revive routine for everything: Auto Revive (nearby) and Cash Farm (goes to them) both call this
      getgenv().NeoRevive = {
        Run = runRevive, IsDowned = charIsDowned, NextbotNear = nextbotNear,
        GetChars = function() return GetChars() end, GetInteract = function() return GetInteract() end,
      }

      local function tryAutoRevive()
        if not getgenv().AutoReviveEnabled then return end
        if getgenv().CarrySlingBusy or getgenv().CarryArcBusy then return end
        if isHolding or reviveTaskBusy then return end

        local interact = GetInteract()
        if not interact then return end
        local char = LP.Character
        local myRoot = char and char:FindFirstChild("HumanoidRootPart")
        if not myRoot then return end
        local chars = GetChars()
        if not chars then return end
        local opts = getgenv().NeoReviveOpts

        -- teleport mode reaches any downed player on the map; otherwise only those within revive range
        local range = opts.teleport and 600 or 10
        local bestTag, bestChar, bestDist = nil, nil, range
        for i = 1, #chars do
          local v = chars[i]
          if type(v) == "table" and v.Done and not v.Local and v.Tag and v.PrimaryPart and charIsDowned(v) then
            local d = 1e9
            pcall(function() d = (v.PrimaryPart.Position - myRoot.Position).Magnitude end)
            if d < bestDist then
              local safe = true
              if opts.skipDanger then
                local okp, pos = pcall(function() return v.PrimaryPart.Position end)
                if okp and nextbotNear(pos, tonumber(opts.dangerRadius) or 45) then safe = false end
              end
              if safe then bestDist, bestTag, bestChar = d, v.Tag, v end
            end
          end
        end
        if not bestTag then return end

        local now = tick()
        local isUI = getgenv().NeoGetInteractMethod and getgenv().NeoGetInteractMethod() == "ui"
        if isUI and bestDist <= 8 then
          if (now - lastReviveFireAt) < 0.12 then return end
          lastReviveFireAt = now
          if getgenv().NeoDoRevive then pcall(function() getgenv().NeoDoRevive(bestTag) end) end
          return
        end
        if now < reviveCooldownUntil then return end
        reviveTaskBusy = true
        task.spawn(function()
          pcall(runRevive, bestChar, bestTag, interact)
          reviveTaskBusy = false
          reviveCooldownUntil = tick() + 0.25
        end)
      end

      -- ---------- MAIN LOOP ----------
      local acc = 0
      if getgenv().InteractConnection then
        pcall(function() getgenv().InteractConnection:Disconnect() end)
        getgenv().InteractConnection = nil
      end
      getgenv().InteractConnection = RunService.Heartbeat:Connect(function(dt)
        if getgenv().CarrySlingBusy or getgenv().CarryArcBusy then return end
        local delay = tonumber(getgenv().NeoCarryInterval) or 0.05
        if not isMobile() and delay < 0.08 then delay = 0.08 end
        if delay < 0.04 then delay = 0.04 end
        acc = acc + (dt or 0.016)
        if acc < delay then return end
        acc = 0
        if getgenv().AutoCarryEnabled then
          pcall(tryAutoCarry)
        else
          isHolding = false
        end
        if getgenv().AutoReviveEnabled then
          pcall(tryAutoRevive)
        end
      end)

      -- keep legacy name used by older UI callbacks
      local function applyAutoCarry()
        tryAutoCarry()
      end
      local function applyAutoRevive()
        tryAutoRevive()
      end
      getgenv().NeoTryAutoCarry = tryAutoCarry
      getgenv().NeoTryAutoRevive = tryAutoRevive
    end

    -- Interact backend: Auto | Remotes | MobileUI (Developer setting)
    -- Full mobile HUD support: Carry / Uncarry / Revive screen buttons
    getgenv().NeoInteractMethod = getgenv().NeoInteractMethod or "Auto"

    local function NeoIsMobileDevice()
      local mobile = false
      pcall(function()
        local lit = UIS:GetLastInputType()
        if lit == Enum.UserInputType.Touch then
          mobile = true
          return
        end
        -- Any touch device = mobile (even with bluetooth keyboard / mouse)
        -- This stops the script forcing PC/remote mode on phones
        if UIS.TouchEnabled then
          mobile = true
          return
        end
        if UIS.GyroscopeEnabled and not UIS.KeyboardEnabled then
          mobile = true
        end
      end)
      return mobile
    end

    local function NeoGetInteractMethod()
      local m = tostring(getgenv().NeoInteractMethod or "Auto")
      if m == "Remotes" or m == "Remote" then return "remote" end
      if m == "MobileUI" or m == "UI" or m == "Mobile" then return "ui" end
      return NeoIsMobileDevice() and "ui" or "remote"
    end
    getgenv().NeoGetInteractMethod = NeoGetInteractMethod
    getgenv().NeoIsMobileDevice = NeoIsMobileDevice

    local function NeoGetMobileInteractFrame()
      local pg = nil
      pcall(function()
        pg = LocalPlayer:FindFirstChild("PlayerGui") or LP:FindFirstChild("PlayerGui")
      end)
      if not pg then return nil end
      -- official path from game assets
      local path = nil
      pcall(function()
        path = pg:FindFirstChild("Game")
          and pg.Game:FindFirstChild("HUD")
          and pg.Game.HUD:FindFirstChild("Mobile")
          and pg.Game.HUD.Mobile:FindFirstChild("Center")
          and pg.Game.HUD.Mobile.Center:FindFirstChild("Interact")
          and pg.Game.HUD.Mobile.Center.Interact:FindFirstChild("Interact")
      end)
      if path then return path end
      -- deep search fallback
      local found = nil
      pcall(function()
        for _, d in ipairs(pg:GetDescendants()) do
          if d.Name == "UncarryIcon" or d.Name == "CarryIcon" then
            found = d.Parent
            break
          end
        end
      end)
      return found
    end

    local function NeoClickGuiButton(btn)
      if not btn then return false end
      local clicked = false
      pcall(function()
        if btn:IsA("GuiObject") and btn.Visible == false then return end
        -- enable if disabled
        if btn:IsA("GuiButton") then
          pcall(function() btn.Active = true end)
        end
        if firesignal then
          pcall(function() firesignal(btn.MouseButton1Down) end)
          pcall(function() firesignal(btn.MouseButton1Click) end)
          pcall(function() firesignal(btn.Activated) end)
          pcall(function() firesignal(btn.MouseButton1Up) end)
          clicked = true
        end
        local getevents = getconnections
        if getevents then
          for _, sigName in ipairs({ "MouseButton1Click", "Activated", "MouseButton1Down", "MouseButton1Up" }) do
            pcall(function()
              local sig = btn[sigName]
              if not sig then return end
              for _, conn in pairs(getevents(sig)) do
                if conn.Function then
                  pcall(conn.Function)
                  clicked = true
                end
                if conn.Fire then
                  pcall(conn.Fire, conn)
                  clicked = true
                end
              end
            end)
          end
        end
      end)
      return clicked
    end

    local function SmartClickMobileButton(buttonName)
      local frame = NeoGetMobileInteractFrame()
      if not frame then return false end
      local names = { buttonName }
      local lower = string.lower(tostring(buttonName or ""))
      -- aliases
      if lower:find("carry", 1, true) and not lower:find("un", 1, true) then
        names = { "CarryIcon", "Carry", "CarryButton", "CarryBtn" }
      elseif lower:find("uncarry", 1, true) or lower:find("drop", 1, true) then
        names = { "UncarryIcon", "Uncarry", "DropIcon", "Drop" }
      elseif lower:find("revive", 1, true) then
        names = { "ReviveIcon", "Revive", "ReviveButton", "HelpIcon" }
      end
      for _, n in ipairs(names) do
        local btn = frame:FindFirstChild(n, true)
        if btn and NeoClickGuiButton(btn) then
          return true
        end
      end
      -- fuzzy search
      for _, d in ipairs(frame:GetDescendants()) do
        if d:IsA("GuiButton") or d:IsA("ImageButton") or d:IsA("TextButton") or d:IsA("ImageLabel") then
          local dn = string.lower(d.Name)
          for _, n in ipairs(names) do
            if dn == string.lower(n) or dn:find(string.lower(n), 1, true) then
              if NeoClickGuiButton(d) then return true end
            end
          end
        end
      end
      return false
    end
    getgenv().NeoSmartClickMobile = SmartClickMobileButton
    getgenv().NeoGetMobileInteractFrame = NeoGetMobileInteractFrame

    local function NeoValidateCarryTag(tag, force)
      if tag == nil then return false end
      local t = type(tag)
      if t ~= "string" and t ~= "number" then return false end
      if t == "string" and #tag < 1 then return false end
      if not force and getgenv().NeoIsCarrying then
        local ok, holding = pcall(getgenv().NeoIsCarrying)
        if ok and holding then return false end
      end
      return true
    end

    -- Full phone HUD support (same smart idea: press → check → retry)
    local function NeoHudPress(kind)
      -- kind: "carry" | "uncarry" | "revive"
      local map = {
        carry = { "CarryIcon", "Carry", "CarryButton", "CarryBtn" },
        uncarry = { "UncarryIcon", "Uncarry", "DropIcon", "Drop", "ReleaseIcon" },
        revive = { "ReviveIcon", "Revive", "ReviveButton", "HelpIcon", "Help" },
      }
      local names = map[kind] or { kind }
      for _, n in ipairs(names) do
        if SmartClickMobileButton(n) then
          return true
        end
      end
      return false
    end

    local function NeoDoCarry(tag, force)
      local method = NeoGetInteractMethod()
      if method == "ui" then
        -- Mobile: only HUD Carry button (same system as smart auto)
        local ok = NeoHudPress("carry")
        if not ok and force then
          -- force regrab after orbit: try again once
          task.wait(0.05)
          ok = NeoHudPress("carry")
        end
        -- soft fallback if HUD missing (emulator / UI hidden)
        if not ok and tag ~= nil and NeoValidateCarryTag(tag, true) then
          pcall(function()
            local interact = getgenv().NeoEventsProxy.Interact
            interact:FireServer("Carry", tag)
          end)
          return true
        end
        return ok
      end
      if not NeoValidateCarryTag(tag, force) then return false end
      local interact = nil
      pcall(function()
        interact = getgenv().NeoEventsProxy
          and getgenv().NeoEventsProxy:FindFirstChild("Interact")
      end)
      if not interact then return false end
      local ok = pcall(function() interact:FireServer("Carry", tag) end)
      return ok == true
    end

    local function NeoDoUncarry()
      local method = NeoGetInteractMethod()
      if method == "ui" then
        -- Mobile: Uncarry HUD only — press once, if still holding press again
        local ok = NeoHudPress("uncarry")
        if not ok then
          task.wait(0.08)
          ok = NeoHudPress("uncarry")
        end
        -- if still no button, remote bare Carry as last resort
        if not ok then
          pcall(function()
            local interact = getgenv().NeoEventsProxy.Interact
            interact:FireServer("Carry")
          end)
        end
        return true
      end
      if getgenv().NeoFireUncarry then
        local ok = pcall(function() return getgenv().NeoFireUncarry() end)
        return ok
      end
      local ok = pcall(function()
        local interact = getgenv().NeoEventsProxy.Interact
        interact:FireServer("Carry")
      end)
      return ok == true
    end

    local function NeoDoRevive(tag)
      local method = NeoGetInteractMethod()
      if method == "ui" then
        -- Mobile: use the game's normal revive button once.
        -- No skip-hold, rapid retry, or remote fallback.
        return NeoHudPress("revive")
      end
      pcall(function()
        local interact = getgenv().NeoEventsProxy.Interact
        if not interact or tag == nil then return end
        interact:FireServer("Revive", tag, true)
        local holdLen = 1.5
        pcall(function()
          local svc = NeoCharService()
          local me = svc:GetLocalCharacter()
          local v = me and me.DataRegistry and me.DataRegistry:Get("ReviveLength")
          if type(v) == "number" and v > 0 and v < 10 then holdLen = v end
        end)
        task.delay(holdLen + 0.08, function()
          pcall(function() interact:FireServer("Revive", tag) end)
        end)
      end)
      return true
    end
    getgenv().NeoDoCarry = NeoDoCarry
    getgenv().NeoDoUncarry = NeoDoUncarry
    getgenv().NeoDoRevive = NeoDoRevive
    getgenv().NeoHudPress = NeoHudPress

    local function CreateCarryFloatingButton()
        if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
        return getgenv().NeoFloat.Create({ Id="Carry", Title="CARRY",
            GetState=function() return getgenv().AutoCarryEnabled==true end,
            SetState=function(s) getgenv().AutoCarryEnabled=s==true end,
            SyncToggle=getgenv().CarryToggle })
    end
    local function CreateReviveFloatingButton()
        if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
        return getgenv().NeoFloat.Create({ Id="Revive", Title="REVIVE",
            GetState=function() return getgenv().AutoReviveEnabled==true end,
            SetState=function(s) getgenv().AutoReviveEnabled=s==true end,
            SyncToggle=getgenv().ReviveToggle })
    end
    InteractionsSection:Divider({ Title = "Interaction Automation" })
    pcall(function()
      InteractionsSection:Dropdown({
        Title = "Interact Method (Developer)",
        Values = { "Auto", "Remotes", "MobileUI" },
        Value = getgenv().NeoInteractMethod or "Auto",
        Callback = function(v)
          getgenv().NeoInteractMethod = v
        end,
      })
      InteractionsSection:Paragraph({
        Title = "Method help",
        Desc = "Auto = phone uses Carry/Uncarry/Revive HUD buttons (same smart close→press→retry). PC uses remotes. Remotes = always FireServer. MobileUI = force HUD buttons.",
      })
    end)
    getgenv().CarryToggle = InteractionsSection:Toggle({
      Title = "Auto Carry",
      Flag = "AutoCarryToggle",
      Value = false,
      Callback = function(state)
        getgenv().AutoCarryEnabled = state
        pcall(function() getgenv().NeoFloat.SetVisual("Carry") end)
      end
    })
    InteractionsSection:Toggle({
      Title = "Show Carry Button",
      Flag = "CarryFloatingToggle",
      Value = false,
      Callback = function(state)
        if state then
          carryFloatingGui = CreateCarryFloatingButton()
          pcall(function() getgenv().NeoFloat.Bind("Carry", getgenv().CarryToggle) end)
        else
          if carryFloatingGui then pcall(function() carryFloatingGui:Destroy() end); carryFloatingGui = nil end
        end
      end
    })
    AddFloatingLockToggle(InteractionsSection, " Lock Carry Floating Button", "CarryFloatingLock", "CarryFloatingButton")
    pcall(function() if getgenv().NeoBuildNearbyCarry then getgenv().NeoBuildNearbyCarry(InteractionsSection) end end)
    getgenv().ReviveToggle = InteractionsSection:Toggle({
      Title = "Auto Revive",
      Flag = "AutoReviveToggle",
      Value = false,
      Callback = function(state)
        getgenv().AutoReviveEnabled = state
        pcall(function() getgenv().NeoFloat.SetVisual("Revive") end)
      end
    })
    InteractionsSection:Toggle({
      Title = "Show Revive Button",
      Flag = "ReviveFloatingToggle",
      Value = false,
      Callback = function(state)
        if state then
          reviveFloatingGui = CreateReviveFloatingButton()
          pcall(function() getgenv().NeoFloat.Bind("Revive", getgenv().ReviveToggle) end)
        else
          if reviveFloatingGui then pcall(function() reviveFloatingGui:Destroy() end); reviveFloatingGui = nil end
        end
      end
    })
    AddFloatingLockToggle(InteractionsSection, " Lock Revive Floating Button", "ReviveFloatingLock", "ReviveFloatingButton")

    InteractionsSection:Input({
      Title = "Action Delay (s)",
      Flag = "ActionDelayInput",
      Placeholder = "0.0001",
      Value = tostring(getgenv().AutoInteractDelay),
      Callback = function(val)
        local n = tonumber(val)
        if n and n >= 0 then
          getgenv().AutoInteractDelay = n
          getgenv().NeoCarryInterval = n
        end
      end
    })
    pcall(function()
      InteractionsSection:Slider({
        Title = "Detect Range",
        Flag = "NeoCarryRange",
        Value = 30,
        Min = 5,
        Max = 60,
        Callback = function(v)
          getgenv().NeoCarryRange = tonumber(v) or 30
        end,
      })
      InteractionsSection:Slider({
        Title = "Fire Range (close press)",
        Flag = "NeoCarryFireRange",
        Value = 11,
        Min = 5,
        Max = 25,
        Callback = function(v)
          getgenv().NeoCarryFireRange = tonumber(v) or 11
        end,
      })
    end)
    -- Carry/Revive driven by CharService Heartbeat above (not UI SmartClick)
    InteractionsSection:Keybind({
      Title = "Auto Carry Keybind",
      Flag = "Keybind_AutoCarry",
      Default = "",
      Mode = "Toggle",
      Callback = function()
        getgenv().AutoCarryEnabled = not getgenv().AutoCarryEnabled
        if getgenv().CarryToggle then getgenv().CarryToggle:SetValue(getgenv().AutoCarryEnabled) end
      end
    })
    InteractionsSection:Keybind({
      Title = "Auto Revive Keybind",
      Flag = "Keybind_AutoRevive",
      Default = "",
      Mode = "Toggle",
      Callback = function()
        getgenv().AutoReviveEnabled = not getgenv().AutoReviveEnabled
        if getgenv().ReviveToggle then getgenv().ReviveToggle:SetValue(getgenv().AutoReviveEnabled) end
      end
    })
    pcall(function()
      local MiscTab = Tabs.Misc
      if not MiscTab then

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] سيلف ريفايف
        print("[Self-Revive] Error: Misc tab not found")
        return
      end
      local autoReviveEnabled = false
      local isReviving = false
      local function SelfRevive(force)
        if isReviving then return false end
        if force ~= true and not (getgenv().NeoIsDeadNow and getgenv().NeoIsDeadNow()) then return false end
        isReviving = true
        pcall(function()
          local events = getgenv().NeoEventsProxy
          local setMode = events and events:FindFirstChild("SetPlayerMode")
          if setMode then setMode:FireServer(true) end
        end)
        task.delay(0.4, function() isReviving = false end)
        return true
      end
      getgenv().NeoDoSelfRevive = SelfRevive
      getgenv().NeoFastRevive = SelfRevive
      local reviveLoopToken = 0
      local function StartReviveLoop()
        reviveLoopToken = reviveLoopToken + 1
        local token = reviveLoopToken
        task.spawn(function()
          while autoReviveEnabled and token == reviveLoopToken do
            SelfRevive()
            task.wait(0.12)
          end
        end)
      end
      local function StopReviveLoop()
        reviveLoopToken = reviveLoopToken + 1
      end
      local ReviveSection = MiscTab:Section({
        Title = "Self Revive",
        Side = "Left",
        Collapsed = false,
      })
      ReviveSection:Toggle({
        Title = "Auto Self-Revive",
        Value = false,
        Callback = function(state)
          autoReviveEnabled = state
          if state then
            StartReviveLoop()
          else
            StopReviveLoop()
          end
          if WindUI and WindUI.Notify then
            WindUI:Notify({
              Title = "Self Revive",
              Content = state and "Auto-revive ENABLED" or "Auto-revive DISABLED",
              Duration = 2
            })
          end
        end
      })
      ReviveSection:Space()
      ReviveSection:Button({
        Title = "Revive Now",
        Callback = function()
          local executed = SelfRevive()
          if WindUI and WindUI.Notify then
            WindUI:Notify({
              Title = "Self Revive",
              Content = executed and "Revive requested!" or "You are not dead!",
              Duration = 2
            })
          end
        end
      })
      ReviveSection:Space()
      ReviveSection:Keybind({
        Title = "Revive Keybind",
        Flag = "Keybind_Revive",
        Default = "",
        Mode = "Press",
        Callback = function()
          SelfRevive()
        end
      })
      ReviveSection:Space()
      ReviveSection:Button({
        Title = "Force Spawn",
        Callback = function()
          pcall(function()
            local ev = getgenv().NeoEventsProxy:WaitForChild("SetPlayerMode")
            ev:FireServer(true)
          end)
          if WindUI and WindUI.Notify then
            WindUI:Notify({ Title = "Force Spawn", Content = "Fired SetPlayerMode(true)", Duration = 2 })
          end
        end
      })
      -- ===== Paid Revive / Respawn buttons = Fast Revive =====
      -- When you go down or die, the game shows buttons that offer a paid revive / respawn (the Robux price).
      -- While this toggle is ON, tapping them runs Fast Revive instead (the same free SetPlayerMode(true) call
      -- used above). Nothing is purchased or faked. If you already OWN revives (Balance > 0) the Revive button is
      -- left alone, so the game still uses the one you own.
      local REVIVE_TARGETS = {
        { names = { "Game", "Respawn", "Downed", "CenterBottom", "Offers", "ReviveSlot" }, button = "Revive", balance = "Balance" },
        { names = { "HomePage", "Root", "MainMenu", "Center", "Buttons", "Frame", "B", "ImageButton", "Locked", "Offers", "RespawnSlot" }, button = "Respawn" },
      }
      local redirectOn = false
      local redirectToken = 0
      local overlays = {} -- [target] = { btn, overlay, label, original }
      local function findTarget(t)
        local node = LP:FindFirstChild("PlayerGui")
        for _, name in ipairs(t.names) do
          node = node and node:FindFirstChild(name)
          if not node then return nil, nil end
        end
        return node:FindFirstChild(t.button), t.balance and node:FindFirstChild(t.balance) or nil
      end
      local function ownedRevives(balance)
        local n = 0
        pcall(function() n = tonumber(string.match(balance.Count.Text or "", "%d+")) or 0 end)
        return n
      end
      local function cleanOverlay(st)
        if st.overlay then pcall(function() st.overlay:Destroy() end) end
        if st.label and st.original then pcall(function() st.label.Text = st.original end) end
      end
      local function removeReviveOverlays()
        for t, st in pairs(overlays) do
          cleanOverlay(st)
          overlays[t] = nil
        end
      end
      local function syncReviveOverlays()
        for _, t in ipairs(REVIVE_TARGETS) do
          local btn, balance = findTarget(t)
          local st = overlays[t]
          if not btn then
            if st then cleanOverlay(st) overlays[t] = nil end
          else
            if st and st.btn ~= btn then cleanOverlay(st) st = nil overlays[t] = nil end -- screen was rebuilt
            if balance and ownedRevives(balance) > 0 then
              if st and st.overlay then st.overlay.Visible = false end
            else
              if not st then st = { btn = btn } overlays[t] = st end
              if not st.overlay then
                local o = Instance.new("TextButton")
                o.Name = "NeoFastReviveOverlay"
                o.Text = ""
                o.BackgroundTransparency = 1
                o.Size = UDim2.fromScale(1, 1)
                o.ZIndex = 1000
                o.AutoButtonColor = false
                o.Active = true
                o.Parent = btn
                o.Activated:Connect(function()
                  local ok = SelfRevive()
                  if WindUI and WindUI.Notify then
                    WindUI:Notify({ Title = "Fast Revive", Content = ok and "Revive requested!" or "Not down yet", Duration = 2 })
                  end
                end)
                st.overlay = o
              end
              st.overlay.Visible = true
              pcall(function()
                local label = btn.Content and btn.Content:FindFirstChild("Label")
                if label and label:IsA("TextLabel") then
                  if label ~= st.label then st.label, st.original = label, label.Text end
                  if label.Text ~= "FAST REVIVE" then label.Text = "FAST REVIVE" end
                end
              end)
            end
          end
        end
      end
      ReviveSection:Space()
      ReviveSection:Toggle({
        Title = "Revive Buttons = Fast Revive",
        Value = false,
        Callback = function(state)
          redirectOn = state == true
          redirectToken = redirectToken + 1
          if redirectOn then
            local mine = redirectToken
            task.spawn(function()
              while redirectOn and mine == redirectToken do
                pcall(syncReviveOverlays)
                task.wait(0.4)
              end
            end)
          else
            removeReviveOverlays()
          end
        end
      })
      print("[Self-Revive] Loaded using Evade Method!")
    end)
    pcall(function()
        local AutoCrouchEnabled = false
        local CrouchDelay = 0
        local FloatingGui = nil
        local FloatingContainer = nil
        local FloatingLabel = nil
        local FloatingStroke = nil
        local Running = false
        local AutoCrouchToggle = nil
        local function GetCrouchButton()
            local pg = LocalPlayer:FindFirstChild("PlayerGui")
            if not pg then return nil end
            local gameUI = pg:FindFirstChild("Game")
            local hud = gameUI and gameUI:FindFirstChild("HUD")
            local mobile = hud and hud:FindFirstChild("Mobile")
            local right = mobile and mobile:FindFirstChild("Right")
            local mobileFrame = right and right:FindFirstChild("Mobile")
            return mobileFrame and mobileFrame:FindFirstChild("CrouchButton")
        end
        local function PressCrouch()
            local button = GetCrouchButton()
            if not button then return end
            pcall(function()
                if firesignal then
                    firesignal(button.MouseButton1Down)
                    firesignal(button.MouseButton1Up)
                    firesignal(button.MouseButton1Click)
                    firesignal(button.Activated)
                end
            end)
        end
        local function UpdateFloatingButton()
            pcall(function() getgenv().NeoFloat.SetVisual("AutoCrouch") end)
        end
        local function SetAutoCrouch(state)
            AutoCrouchEnabled = state == true
            UpdateFloatingButton()
            pcall(function()
                if AutoCrouchToggle and AutoCrouchToggle.SetValue then
                    AutoCrouchToggle:SetValue(AutoCrouchEnabled)
                end
            end)
        end
        local function CreateFloatingButton()
            if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
            if FloatingGui then pcall(function() FloatingGui:Destroy() end) end
            FloatingGui = getgenv().NeoFloat.Create({ Id = "AutoCrouch", Title = "AUTO CROUCH",
                GetState = function() return AutoCrouchEnabled end,
                SetState = function(st) SetAutoCrouch(st) end,
                SyncToggle = AutoCrouchToggle })
            return FloatingGui
        end

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] اوتو كراوتش
        local AutoCrouchSection = Tabs.Misc:Section({
            Title = "Auto Crouch",
            Side = "Right",
            Collapsed = false,
        })
        AutoCrouchSection:Divider({ Title = "Crouch Automation" })
        AutoCrouchToggle = AutoCrouchSection:Toggle({
            Title = "Auto Crouch",
            Flag = "AutoCrouchToggle",
            Value = false,
            Callback = function(state)
                AutoCrouchEnabled = state == true
                UpdateFloatingButton()
            end
        })
        AddFloatingLockToggle(AutoCrouchSection, " Lock Auto Crouch Floating Button", "AutoCrouchFloatingLock", "AutoCrouchFloating")
        AutoCrouchSection:Input({
            Title = "Crouch Delay",
            Flag = "AutoCrouchDelay",
            Placeholder = "0 = Max Speed",
            Default = "0",
            Numeric = true,
            Callback = function(value)
                local number = tonumber(value)
                if number and number >= 0 then
                    CrouchDelay = number
                end
            end
        })
        AutoCrouchSection:Toggle({
            Title = "Show Floating Button",
            Flag = "AutoCrouchFloating",
            Value = false,
            Callback = function(state)
                if state then
                    CreateFloatingButton()
                else
                    if FloatingGui then
                        pcall(function() FloatingGui:Destroy() end)
                    end
                    FloatingGui = nil
                    FloatingContainer = nil
                    FloatingLabel = nil
                    FloatingStroke = nil
                end
            end
        })
        local function StartAutoCrouch()
            if Running then return end
            Running = true
            task.spawn(function()
                while AutoCrouchEnabled do
                    PressCrouch()
                    if CrouchDelay > 0 then
                        task.wait(CrouchDelay)
                    else
                        task.wait()
                    end
                end
                Running = false
            end)
        end
        task.spawn(function()
            local lastState = false
            while true do
                local state = AutoCrouchEnabled
                if state and not lastState then
                    StartAutoCrouch()
                end
                lastState = state
                task.wait(0.1)
            end
        end)
    end)
    local Services = {
      Players = game:GetService("Players"),
      Run = game:GetService("RunService"),
      UIS = game:GetService("UserInputService"),
      Debris = game:GetService("Debris"),
      Tween = game:GetService("TweenService"),
      CoreGui = game:GetService("CoreGui")
    }
    local LP = Services.Players.LocalPlayer
    local Camera = workspace.CurrentCamera
    local TrimpState = {
      CurrentSpeed = 60.0,
      LastTick = tick(),
      LastIncrementTick = tick(),
      ActiveForce = nil,
      RenderConnection = nil,
      FloatingButtons = {},
      IsScriptActive = false,
      JoystickActive = false,
      JoystickDirection = Vector3.new(1, 0, 0)
    }
    local SavedAutoTrimpConfig = getgenv().AutoTrimpConfig or {}
    SavedAutoTrimpConfig.ForwardEnabled = false
    SavedAutoTrimpConfig.BackwardEnabled = false
    SavedAutoTrimpConfig.BaseSpeed = SavedAutoTrimpConfig.BaseSpeed or 60.0
    SavedAutoTrimpConfig.StartSpeed = SavedAutoTrimpConfig.StartSpeed or 44.8
    SavedAutoTrimpConfig.IncrementRate = SavedAutoTrimpConfig.IncrementRate or 0.5
    SavedAutoTrimpConfig.Mode = SavedAutoTrimpConfig.Mode or "Constant"
    SavedAutoTrimpConfig.MovementMethod = SavedAutoTrimpConfig.MovementMethod or "Classic"
    SavedAutoTrimpConfig.Acceleration = SavedAutoTrimpConfig.Acceleration or 1.5
    SavedAutoTrimpConfig.RampRate = SavedAutoTrimpConfig.RampRate or 45
    getgenv().AutoTrimpConfig = SavedAutoTrimpConfig
    local Config = SavedAutoTrimpConfig
    local function GetRealPhysicsSpeed()
      local char = LP.Character
      if not char then return 0.0 end
      local root = char:FindFirstChild("HumanoidRootPart")
      if root then
        local vel = root.AssemblyLinearVelocity
        return Vector3.new(vel.X, 0, vel.Z).Magnitude
      end
      return 0.0
    end
    local function ResetTrimpSpeed()
      -- start below target so ramp feels gradual
      local start = tonumber(Config.StartSpeed) or 44.8
      local base = tonumber(Config.BaseSpeed) or 60
      TrimpState.CurrentSpeed = math.min(start, base)
      TrimpState.LastIncrementTick = tick()
    end
    local function ClearActiveForce()
      -- Remove script force only. NEVER zero player speed — keep momentum.
      local keep = nil
      pcall(function()
        local char = LP.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if root then keep = root.AssemblyLinearVelocity end
      end)
      if TrimpState.ActiveForce then
        pcall(function() TrimpState.ActiveForce:Destroy() end)
        TrimpState.ActiveForce = nil
      end
      pcall(function()
        local char = LP.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if root and keep then
          root.AssemblyLinearVelocity = Vector3.new(keep.X, root.AssemblyLinearVelocity.Y, keep.Z)
        end
      end)
    end
    local speedLabel = nil
    local currentDisplayedSpeed = 0
    local function GetSpeedLabel()
      if speedLabel and speedLabel.Parent then return speedLabel end
      local pg = LP:FindFirstChild("PlayerGui")
      if pg then
        local status = pg:FindFirstChild("Game")
          and pg.Game:FindFirstChild("HUD")
          and pg.Game.HUD:FindFirstChild("Overlay")
          and pg.Game.HUD.Overlay:FindFirstChild("CharacterStatus")
          and pg.Game.HUD.Overlay.CharacterStatus:FindFirstChild("BottomLeft")
        if status then
          local sp = status:FindFirstChild("Speedometer")
          speedLabel = sp and sp:FindFirstChild("Speed")
        end
      end
      return speedLabel
    end
    local function GetTotalPhysicsSpeed()
      local char = LP.Character
      if char and char:FindFirstChild("HumanoidRootPart") then
        local vel = char.HumanoidRootPart.AssemblyLinearVelocity
        return Vector3.new(vel.X, 0, vel.Z).Magnitude
      end
      return 0
    end
    local function UpdateEvadeSpeedometer()
      local label = GetSpeedLabel()
      if not label or not label:IsA("TextLabel") then return end
      local targetSpeed = math.max(GetRealPhysicsSpeed(), GetTotalPhysicsSpeed())
      currentDisplayedSpeed = targetSpeed
      local roundedSpeed = math.floor(currentDisplayedSpeed * 10 + 0.5) / 10
      if roundedSpeed % 1 == 0 then
        label.Text = tostring(math.floor(roundedSpeed))
      else
        label.Text = string.format("%.1f", roundedSpeed)
      end
    end
    local joystickGui = nil
    local joystickFrame = nil
    local joystickKnob = nil
    local joystickActive = false
    local joystickPosition = Vector2.new(0, 0)
    local function CreateJoystick()
      if joystickGui then return end
      joystickGui = Instance.new("ScreenGui")
      joystickGui.Name = "JoystickGUI"
      joystickGui.ResetOnSpawn = false
      joystickGui.Parent = Services.CoreGui
      joystickGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
      local mainFrame = Instance.new("Frame")
      mainFrame.Name = "MainFrame"
      mainFrame.Size = UDim2.new(0, 150, 0, 150)
      mainFrame.Position = UDim2.new(0, 40, 0.5, -75)
      mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
      mainFrame.BackgroundTransparency = 0.5
      mainFrame.BorderSizePixel = 0
      mainFrame.Parent = joystickGui
      mainFrame.Visible = false
      local circle = Instance.new("UICorner")
      circle.CornerRadius = UDim.new(1, 0)
      circle.Parent = mainFrame
      local border = Instance.new("Frame")
      border.Name = "Border"
      border.Size = UDim2.new(1, 0, 1, 0)
      border.BackgroundTransparency = 1
      border.BorderSizePixel = 3
      border.BorderColor3 = Color3.fromRGB(255, 255, 255)
      border.Parent = mainFrame
      local borderCircle = Instance.new("UICorner")
      borderCircle.CornerRadius = UDim.new(1, 0)
      borderCircle.Parent = border
      local knob = Instance.new("Frame")
      knob.Name = "Knob"
      knob.Size = UDim2.new(0, 50, 0, 50)
      knob.Position = UDim2.new(0.5, -25, 0.5, -25)
      knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
      knob.BackgroundTransparency = 0.3
      knob.BorderSizePixel = 0
      knob.Parent = mainFrame
      local knobCircle = Instance.new("UICorner")
      knobCircle.CornerRadius = UDim.new(1, 0)
      knobCircle.Parent = knob
      local innerKnob = Instance.new("Frame")
      innerKnob.Name = "InnerKnob"
      innerKnob.Size = UDim2.new(0, 30, 0, 30)
      innerKnob.Position = UDim2.new(0.5, -15, 0.5, -15)
      innerKnob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
      innerKnob.BackgroundTransparency = 0.5
      innerKnob.BorderSizePixel = 0
      innerKnob.Parent = knob
      local innerCircle = Instance.new("UICorner")
      innerCircle.CornerRadius = UDim.new(1, 0)
      innerCircle.Parent = innerKnob
      joystickFrame = mainFrame
      joystickKnob = knob
    end
    local function ToggleJoystick(show)
      if not joystickFrame then return end
      joystickFrame.Visible = show
      if not show then
        joystickActive = false
        joystickPosition = Vector2.new(0, 0)
        if joystickKnob then
          joystickKnob.Position = UDim2.new(0.5, -25, 0.5, -25)
        end
      end
    end
    local updateJoystickPosition
    local function SetupJoystickInput()
      if not joystickFrame then return end
      joystickFrame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then
          joystickActive = true
          updateJoystickPosition(input.Position)
        end
      end)
      joystickFrame.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch and joystickActive then
          updateJoystickPosition(input.Position)
        end
      end)
      joystickFrame.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then
          joystickActive = false
          joystickPosition = Vector2.new(0, 0)
          joystickKnob.Position = UDim2.new(0.5, -25, 0.5, -25)
          TrimpState.JoystickActive = false
        end
      end)
    end
    updateJoystickPosition = function(touchPos)
      local framePos = joystickFrame.AbsolutePosition
      local frameSize = joystickFrame.AbsoluteSize
      local center = framePos + frameSize / 2
      local delta = touchPos - center
      local distance = delta.Magnitude
      local maxDistance = 75
      if distance > maxDistance then
        delta = delta.Unit * maxDistance
      end
      joystickPosition = delta / maxDistance
      joystickKnob.Position = UDim2.new(0.5, delta.X - 25, 0.5, delta.Y - 25)
      if distance > 10 then
        TrimpState.JoystickActive = true
        local direction = Vector3.new(delta.X, 0, -delta.Y)
        if direction.Magnitude > 0 then
          TrimpState.JoystickDirection = direction.Unit
        end
      else
        TrimpState.JoystickActive = false
      end
    end
    local function GetWallAwareDirection(origin, desired)
      if not desired or desired.Magnitude <= 0 then
        return Vector3.zero
      end
      desired = Vector3.new(desired.X, 0, desired.Z)
      if desired.Magnitude <= 0 then
        return Vector3.zero
      end
      desired = desired.Unit
      local char = LP.Character
      if not char then return desired end
      local params = RaycastParams.new()
      params.FilterType = Enum.RaycastFilterType.Exclude
      params.FilterDescendantsInstances = {char}
      local lookHit = workspace:Raycast(origin + Vector3.new(0, 0.9, 0), desired * 3.5, params)
      if not lookHit then
        return desired
      end
      local normal = Vector3.new(lookHit.Normal.X, 0, lookHit.Normal.Z)
      if normal.Magnitude > 0.05 then
        normal = normal.Unit
        local slide = desired - normal * desired:Dot(normal)
        if slide.Magnitude > 0.15 then
          return slide.Unit
        end
        local tangent = Vector3.new(-normal.Z, 0, normal.X)
        local rightProbe = workspace:Raycast(origin + Vector3.new(0, 0.9, 0), tangent * 2.5, params)
        local leftProbe = workspace:Raycast(origin + Vector3.new(0, 0.9, 0), -tangent * 2.5, params)
        if not rightProbe then return tangent.Unit end
        if not leftProbe then return (-tangent).Unit end
      end
      return desired
    end
    local function GetMovementDirection(root)
      if Config.Mode == "Joystick" and TrimpState.JoystickActive then
        local joystickDir = TrimpState.JoystickDirection
        if Config.MovementMethod == "Wall-Aware" and root then
          return GetWallAwareDirection(root.Position, joystickDir)
        end
        return joystickDir
      end
      local lookVector = Camera.CFrame.LookVector
      local moveDir = Vector3.new(lookVector.X, 0, lookVector.Z)
      if moveDir.Magnitude > 0 then
        moveDir = moveDir.Unit
      end
      if Config.BackwardEnabled then
        moveDir = -moveDir
      end
      if Config.MovementMethod == "Wall-Aware" and root then
        moveDir = GetWallAwareDirection(root.Position, moveDir)
      end
      return moveDir
    end
    local function OnRenderStep()
      if not Config.ForwardEnabled and not Config.BackwardEnabled then
        ClearActiveForce()
        TrimpState.IsScriptActive = false
        UpdateEvadeSpeedometer()
        return
      end
      TrimpState.IsScriptActive = true
      local char = LP.Character
      if not char then return end
      local root = char:FindFirstChild("HumanoidRootPart")
      local humanoid = char:FindFirstChild("Humanoid")
      if not root or not humanoid or humanoid.Health <= 0 then return end
      local now = tick()
      local deltaTime = now - TrimpState.LastTick
      TrimpState.LastTick = now
      local ramp = tonumber(Config.RampRate) or 45
      local targetSpd = tonumber(Config.BaseSpeed) or 60
      if Config.Mode == "Constant" or Config.Mode == "Incremental" then
        -- gradual climb to target (not instant)
        if TrimpState.CurrentSpeed < targetSpd then
          local step = ramp * deltaTime
          if Config.Mode == "Incremental" then
            step = step + (tonumber(Config.Acceleration) or 1.5) * deltaTime
          end
          TrimpState.CurrentSpeed = math.min(targetSpd, TrimpState.CurrentSpeed + step)
        else
          TrimpState.CurrentSpeed = targetSpd
        end
      elseif Config.Mode == "Joystick" then
        if TrimpState.JoystickActive then
          local speedRatio = math.abs(joystickPosition.X) + math.abs(joystickPosition.Y)
          speedRatio = math.min(speedRatio, 1)
          local maxSpeed = Config.BaseSpeed
          TrimpState.CurrentSpeed = Config.StartSpeed + (maxSpeed - Config.StartSpeed) * speedRatio
        else
          TrimpState.CurrentSpeed = Config.StartSpeed
        end
      end
      ClearActiveForce()
      local moveDir = GetMovementDirection(root)
      if moveDir.Magnitude == 0 then
        UpdateEvadeSpeedometer()
        return
      end
      local bv = Instance.new("BodyVelocity")
      bv.Velocity = moveDir * TrimpState.CurrentSpeed
      bv.MaxForce = Vector3.new(4e5, 0, 4e5)
      bv.P = 1250
      bv.Parent = root
      Services.Debris:AddItem(bv, 0.05)
      TrimpState.ActiveForce = bv
      UpdateEvadeSpeedometer()
    end
    local function ToggleMainLoop(state)
      if state and not TrimpState.RenderConnection then
        TrimpState.LastTick = tick()
        TrimpState.LastIncrementTick = tick()
        TrimpState.RenderConnection = Services.Run.RenderStepped:Connect(OnRenderStep)
        if Config.Mode == "Joystick" then
          ToggleJoystick(true)
        end
      elseif not state and TrimpState.RenderConnection then
        TrimpState.RenderConnection:Disconnect()
        TrimpState.RenderConnection = nil
        ClearActiveForce()
        TrimpState.IsScriptActive = false
        UpdateEvadeSpeedometer()
        ToggleJoystick(false)
      end
    end
    local function PlayBounceAnimation(button)
      local originalSize = button.Size
      local targetSize = UDim2.new(
        originalSize.X.Scale, originalSize.X.Offset - 10,
        originalSize.Y.Scale, originalSize.Y.Offset - 5
      )
      local shrink = Services.Tween:Create(button, TweenInfo.new(0.05, Enum.EasingStyle.Sine), {Size = targetSize})
      local expand = Services.Tween:Create(button, TweenInfo.new(0.15, Enum.EasingStyle.Bounce), {Size = originalSize})
      shrink:Play()
      shrink.Completed:Wait()
      expand:Play()
    end
    local function MakeDraggableAndClickable(button, onClickCallback)
      local dragging = false
      local dragInput, dragStart, startPos
      local hasMoved = false
      button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
          dragging = true
          hasMoved = false
          dragStart = input.Position
          startPos = Vector2.new(button.AbsolutePosition.X, button.AbsolutePosition.Y)
          local endConn
          endConn = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
              dragging = false
              endConn:Disconnect()
              if not hasMoved then
                task.spawn(function() PlayBounceAnimation(button) end)
                if onClickCallback then onClickCallback() end
              end
            end
          end)
        end
      end)
      button.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
          dragInput = input
        end
      end)
      Services.UIS.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
          local delta = input.Position - dragStart
          if delta.Magnitude > 5 then
            hasMoved = true
            button.Position = UDim2.new(0, startPos.X + delta.X, 0, startPos.Y + delta.Y)
          end
        end
      end)
    end
    local function CreateFloatingButton(title, configKey, defaultY)
        if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
        local fid = title .. "_AutoTrimpPro_GUI"
        local gui = getgenv().NeoFloat.Create({ Id = fid, Title = title,
            GetState = function() return Config[configKey] == true end,
            SetState = function(st)
                Config[configKey] = st == true
                if not Config[configKey] then
                    ClearActiveForce()
                    ResetTrimpSpeed()
                end
                ToggleMainLoop(Config.ForwardEnabled or Config.BackwardEnabled)
                pcall(function() if _G.UpdateHubToggles then _G.UpdateHubToggles() end end)
            end })
        TrimpState.FloatingButtons[configKey] = { Gui = gui }
        return gui
    end
    local MiscTab = nil

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] اوتو تريمب · سرعة
    if Tabs and Tabs.Misc then MiscTab = Tabs.Misc
    elseif Window and Window.Tabs then
      for _, tab in pairs(Window.Tabs) do
        if tab and (tab.Title == "Misc" or tab.Title == "Miscellaneous") then
          MiscTab = tab; break
        end
      end
    end
    if MiscTab then
      local Section = MiscTab:Section({Title = "Auto Trimp", Side = "Left"})
      local ForwardToggle, BackwardToggle
      _G.UpdateHubToggles = function()
        pcall(function()
          if ForwardToggle then ForwardToggle:SetValue(Config.ForwardEnabled) end
          if BackwardToggle then BackwardToggle:SetValue(Config.BackwardEnabled) end
        end)
      end
      local function SyncFloatingUI()
        for key in pairs(TrimpState.FloatingButtons) do
          pcall(function() getgenv().NeoFloat.SetVisual((key == "ForwardEnabled" and "TRIMP" or "BACK") .. "_AutoTrimpPro_GUI") end)
        end
      end
      ForwardToggle = Section:Toggle({
        Title = "Enable Front-hop",
        Value = Config.ForwardEnabled,
        Callback = function(state)
          Config.ForwardEnabled = state
          ResetTrimpSpeed()
          ToggleMainLoop(Config.ForwardEnabled or Config.BackwardEnabled)
          if SyncFloatingUI then SyncFloatingUI() end
        end
      })
      BackwardToggle = Section:Toggle({
        Title = "Enable Back-hop",
        Value = Config.BackwardEnabled,
        Callback = function(state)
          Config.BackwardEnabled = state
          ResetTrimpSpeed()
          ToggleMainLoop(Config.ForwardEnabled or Config.BackwardEnabled)
          if SyncFloatingUI then SyncFloatingUI() end
        end
      })
      Section:Space()
      Section:Dropdown({
        Title = "Speed Mode",
        Values = { "Constant", "Incremental", "Joystick" },
        Default = "Incremental",
        Callback = function(val)
          Config.Mode = val
          ResetTrimpSpeed()
          if val == "Joystick" then
            CreateJoystick()
            SetupJoystickInput()
            if Config.ForwardEnabled or Config.BackwardEnabled then
              ToggleJoystick(true)
            end
          else
            ToggleJoystick(false)
          end
        end
      })
      Section:Dropdown({
        Title = "Movement Method",
        Values = { "Classic", "Wall-Aware" },
        Default = Config.MovementMethod or "Classic",
        Callback = function(value)
          Config.MovementMethod = value
          SavedAutoTrimpConfig.MovementMethod = value
          ResetTrimpSpeed()
        end
      })
      Section:Input({
        Title = "Base Speed",
        Value = tostring(Config.BaseSpeed),
        Numeric = true,
        Callback = function(val)
          local n = tonumber(val)
          if n and n > 0 then Config.BaseSpeed = n; ResetTrimpSpeed() end
        end
      })
      Section:Input({
        Title = "Start Speed",
        Value = tostring(Config.StartSpeed),
        Numeric = true,
        Callback = function(val)
          local n = tonumber(val)
          if n and n > 0 then Config.StartSpeed = n; ResetTrimpSpeed() end
        end
      })
      Section:Input({
        Title = "Acceleration (Incremental Mode)",
        Value = tostring(Config.Acceleration),
        Numeric = true,
        Callback = function(val)
          local n = tonumber(val)
          if n and n > 0 then Config.Acceleration = n end
        end
      })
      Section:Space()
      Section:Button({
        Title = "Reset Speed & Physics",
        Callback = function()
          ResetTrimpSpeed()
          ClearActiveForce()
        end
      })
      Section:Space()
      Section:Toggle({
        Title = "Show TRIMP Floating Button",
        Value = false,
        Callback = function(state)
          if state then
            CreateFloatingButton("TRIMP", "ForwardEnabled", 50)
          else
            if TrimpState.FloatingButtons["ForwardEnabled"] then
              TrimpState.FloatingButtons["ForwardEnabled"].Gui:Destroy()
              TrimpState.FloatingButtons["ForwardEnabled"] = nil
            end
          end
        end
      })
      AddFloatingLockToggle(Section, " Lock TRIMP Floating Button", "TrimpFloatingLock", "TRIMP_AutoTrimpPro_GUI")
      Section:Toggle({
        Title = "Show BACK Floating Button",
        Value = false,
        Callback = function(state)
          if state then
            CreateFloatingButton("BACK", "BackwardEnabled", 125)
          else
            if TrimpState.FloatingButtons["BackwardEnabled"] then
              TrimpState.FloatingButtons["BackwardEnabled"].Gui:Destroy()
              TrimpState.FloatingButtons["BackwardEnabled"] = nil
            end
          end
        end
      })
      AddFloatingLockToggle(Section, " Lock BACK Floating Button", "BackFloatingLock", "BACK_AutoTrimpPro_GUI")
      Section:Space()
      Section:Keybind({
        Title = "Trimp Forward Keybind",
        Flag = "Keybind_TrimpForward",
        Default = "",
        Mode = "Toggle",
        Callback = function()
          Config.ForwardEnabled = not Config.ForwardEnabled
          ResetTrimpSpeed()
          ToggleMainLoop(Config.ForwardEnabled or Config.BackwardEnabled)
          pcall(function() if _G.UpdateHubToggles then _G.UpdateHubToggles() end end)
        end
      })
      Section:Keybind({
        Title = "Trimp Backward Keybind",
        Flag = "Keybind_TrimpBackward",
        Default = "",
        Mode = "Toggle",
        Callback = function()
          Config.BackwardEnabled = not Config.BackwardEnabled
          ResetTrimpSpeed()
          ToggleMainLoop(Config.ForwardEnabled or Config.BackwardEnabled)
          pcall(function() if _G.UpdateHubToggles then _G.UpdateHubToggles() end end)
        end
      })
    end
    CreateJoystick()
    SetupJoystickInput()
    LP.CharacterAdded:Connect(function()
      task.wait(0.5)
      ClearActiveForce()
      if Config.ForwardEnabled or Config.BackwardEnabled then
        ResetTrimpSpeed()
      end
    end)
    Services.Run.RenderStepped:Connect(function()
      UpdateEvadeSpeedometer()
    end)
    ToggleMainLoop(Config.ForwardEnabled or Config.BackwardEnabled)
    print("AutoTrimp Pro v4.3 Loaded Successfully!")
    pcall(function()
        if not LP then return end
        local FrontJumpConfig = getgenv().NeoFrontJumpConfig or {
            Enabled = false,
            Speed = 60,
            JumpPower = 30,
            JumpCooldown = 0.25,
            MovementMethod = "Classic",
            ButtonEnabled = false,
        }
        FrontJumpConfig.Enabled = FrontJumpConfig.Enabled == true
        FrontJumpConfig.Speed = tonumber(FrontJumpConfig.Speed) or 60
        FrontJumpConfig.JumpPower = 30 -- fixed (same power as Auto Jump), the old power setting was removed
        FrontJumpConfig.Unlimited = FrontJumpConfig.Unlimited == true
        FrontJumpConfig.JumpCooldown = tonumber(FrontJumpConfig.JumpCooldown) or 0.25
        do -- saved configs: Native / Gradual / anything unknown -> a mode that still exists
            local m = FrontJumpConfig.MovementMethod
            if m == "Gradual" or m == "Gradual Wall-Aware" then m = "Incremental" end
            if m ~= "Classic" and m ~= "Wall-Aware" and m ~= "Incremental" then m = "Classic" end
            FrontJumpConfig.MovementMethod = m
        end
        FrontJumpConfig.GradStart = tonumber(FrontJumpConfig.GradStart) or 40
        FrontJumpConfig.GradAccel = tonumber(FrontJumpConfig.GradAccel) or 30
        FrontJumpConfig.ButtonEnabled = FrontJumpConfig.ButtonEnabled == true
        -- gradual speed ramp (changes the game's real Speed stat, not a forced velocity)
        if FrontJumpConfig.RampEnabled == nil then FrontJumpConfig.RampEnabled = true end
        FrontJumpConfig.BaseSpeed = tonumber(FrontJumpConfig.BaseSpeed) or 1500
        FrontJumpConfig.MaxSpeed = tonumber(FrontJumpConfig.MaxSpeed) or 2400
        FrontJumpConfig.RampGain = tonumber(FrontJumpConfig.RampGain) or 300
        if FrontJumpConfig.SmartControl == nil then FrontJumpConfig.SmartControl = false end -- works in everything by default
        getgenv().NeoFrontJumpConfig = FrontJumpConfig
        local FrontJumpState = {
            RenderConnection = nil,
            LastJumpTick = 0,
            Speed = nil,
            Applied = nil,
            LastApply = 0,
            MovingFor = 0,
            StuckFor = 0,
        }
        -- Game-native speed control: same ModifyMovement path the game itself uses (MoveStats.Modifiers).
        -- Because we never override velocity, wallrun / climb / slide keep working normally.
        local function FrontJumpSetGameStat(statName, value)
            if type(firesignal) ~= "function" then return false end
            local ch = LP.Character
            local tag = ch and ch:GetAttribute("Tag")
            if not tag then return false end
            local ok = pcall(function()
                local ev = getgenv().NeoEventsProxy.CharacterTask
                firesignal(ev.OnClientEvent, tag, "ModifyMovement", { statName, value })
            end)
            if ok and value ~= nil then FrontJumpState.Touched = true end
            return ok
        end
        local function FrontJumpResetSpeed(force)
            FrontJumpState.Speed = nil
            FrontJumpState.MovingFor = 0
            FrontJumpState.StuckFor = 0
            if force == true or FrontJumpState.Applied or FrontJumpState.Touched then
                -- remove OUR modifier only: the game goes back to its own normal speed / acceleration / everything.
                -- if the game could not take it right now (respawn / no tag yet) it is retried until it sticks.
                if FrontJumpSetGameStat("Speed", nil) then
                    FrontJumpState.Applied = nil
                    FrontJumpState.Touched = false
                else
                    task.spawn(function()
                        for _ = 1, 12 do
                            task.wait(0.25)
                            if FrontJumpConfig.Enabled and FrontJumpConfig.RampEnabled then return end -- turned on again
                            if FrontJumpSetGameStat("Speed", nil) then
                                FrontJumpState.Applied = nil
                                FrontJumpState.Touched = false
                                return
                            end
                        end
                    end)
                end
            end
        end
        -- current game movement state (WallrunLeft / WallrunRight / slide / climb ...), same source Infinite Slide uses
        local fjCharService = nil
        local function FrontJumpGetState()
            if not fjCharService then
                local ok, svc = pcall(function()
                    return NeoCharService()
                end)
                if ok then fjCharService = svc end
            end
            if not fjCharService then return nil end
            local ok, data = pcall(function() return fjCharService:GetCharacterFromPlayer(LP) end)
            if ok and data and data.Movement then return tostring(data.Movement.State or "") end
            return nil
        end
        local function FrontJumpIsControlState(st)
            if not st or st == "" then return false end
            st = string.lower(st)
            for _, key in ipairs({ "wall", "climb", "vault", "mantle", "ledge", "slide" }) do
                if string.find(st, key, 1, true) then return true end
            end
            return false
        end
        local function FrontJumpRampStep(Root, Humanoid, dt)
            if not FrontJumpConfig.RampEnabled then
                if FrontJumpState.Applied then FrontJumpResetSpeed() end
                return
            end
            dt = tonumber(dt) or 0.016
            local base = FrontJumpConfig.BaseSpeed
            local maxS = FrontJumpConfig.Unlimited and 5000000 or math.max(FrontJumpConfig.MaxSpeed, base)
            FrontJumpState.Speed = FrontJumpState.Speed or base
            -- wall moves / climbing / sliding need normal speed: drop to base instantly, ramp resumes after
            if FrontJumpConfig.SmartControl ~= false and FrontJumpIsControlState(FrontJumpGetState()) then
                FrontJumpState.Speed = base
                FrontJumpState.MovingFor = 0
                FrontJumpState.StuckFor = 0
                if FrontJumpState.Applied ~= nil then
                    if FrontJumpSetGameStat("Speed", nil) then FrontJumpState.Applied = nil end
                end
                return
            end
            local moving = Humanoid.MoveDirection.Magnitude > 0.1
            local v = Root.AssemblyLinearVelocity
            local hSpeed = Vector3.new(v.X, 0, v.Z).Magnitude
            if not moving then
                -- stopped: go back to normal speed so the next start is controllable
                FrontJumpState.MovingFor = 0
                FrontJumpState.StuckFor = 0
                FrontJumpState.Speed = base
            else
                FrontJumpState.MovingFor = FrontJumpState.MovingFor + dt
                -- blocked by a wall for a moment: restart the build-up
                if FrontJumpState.MovingFor > 0.35 and hSpeed < 4 then
                    FrontJumpState.StuckFor = FrontJumpState.StuckFor + dt
                else
                    FrontJumpState.StuckFor = 0
                end
                if FrontJumpState.StuckFor > 0.2 then
                    FrontJumpState.Speed = base
                else
                    FrontJumpState.Speed = math.min(maxS, FrontJumpState.Speed + FrontJumpConfig.RampGain * dt)
                end
            end
            local now = tick()
            -- at the start level the game's own speed is used (modifier removed), above it the ramp applies
            local want = (FrontJumpState.Speed > base * 1.001) and FrontJumpState.Speed or nil
            if now - FrontJumpState.LastApply >= 0.1 then
                if want == nil then
                    if FrontJumpState.Applied ~= nil then
                        FrontJumpState.LastApply = now
                        if FrontJumpSetGameStat("Speed", nil) then FrontJumpState.Applied = nil end
                    end
                elseif FrontJumpState.Applied == nil or math.abs(want - FrontJumpState.Applied) >= base * 0.01 then
                    FrontJumpState.LastApply = now
                    if FrontJumpSetGameStat("Speed", want) then FrontJumpState.Applied = want end
                end
            end
        end
        local RayParams = RaycastParams.new()
        RayParams.FilterType = Enum.RaycastFilterType.Exclude
        local function UpdateFrontJumpCharacterCache()
            local Character = LP.Character
            if Character then
                RayParams.FilterDescendantsInstances = {
                    Character
                }
            end
        end
        local function FrontJumpIsOnGround()
            local Character = LP.Character
            if not Character then
                return false
            end
            local Root = Character:FindFirstChild("HumanoidRootPart")
            local Humanoid = Character:FindFirstChildOfClass("Humanoid")
            if not Root or not Humanoid then
                return false
            end
            -- floor ray FIRST: while you move (or dash / slide) Evade keeps the Humanoid in odd states, so the state
            -- alone said "in the air" and the jump only fired when you stood still
            local floorHit = workspace:Raycast(Root.Position, Vector3.new(0, -3.8, 0), RayParams)
            if floorHit then
                local vy = Root.AssemblyLinearVelocity.Y
                if vy < 6 and vy > -14 then return true end
            end
            local State = Humanoid:GetState()
            if State == Enum.HumanoidStateType.Running
                or State == Enum.HumanoidStateType.RunningNoPhysics
                or State == Enum.HumanoidStateType.Landed then
                return true
            end
            if State == Enum.HumanoidStateType.Jumping
                or State == Enum.HumanoidStateType.Freefall then
                return false
            end
            local Result = workspace:Raycast(
                Root.Position,
                Vector3.new(0, -3.8, 0),
                RayParams
            )
            return Result ~= nil
        end
        -- Front Jump v2: same jump as Auto Jump (jumpPower = 30). The old power setting is gone.
        local jumpPower = 30
        local function FrontJumpExecuteJump(Humanoid)
            Humanoid.JumpPower = jumpPower
            Humanoid.JumpHeight = jumpPower / 10
            Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end
        local function FrontJumpGetDirection(Root)
            local Camera = workspace.CurrentCamera
            if not Camera then return Vector3.zero end
            local LookVector = Camera.CFrame.LookVector
            local Direction = Vector3.new(LookVector.X, 0, LookVector.Z)
            if Direction.Magnitude <= 0 then return Vector3.zero end
            Direction = Direction.Unit
            if not string.find(tostring(FrontJumpConfig.MovementMethod), "Wall-Aware", 1, true) then
                return Direction
            end
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {LP.Character}
            local hit = workspace:Raycast(
                Root.Position + Vector3.new(0, 0.9, 0),
                Direction * 3.5,
                params
            )
            if not hit then return Direction end
            local normal = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
            if normal.Magnitude <= 0.05 then return Direction end
            normal = normal.Unit
            local slide = Direction - normal * Direction:Dot(normal)
            if slide.Magnitude > 0.15 then
                return slide.Unit
            end
            local tangent = Vector3.new(-normal.Z, 0, normal.X)
            local right = workspace:Raycast(Root.Position + Vector3.new(0, 0.9, 0), tangent * 2.5, params)
            local left = workspace:Raycast(Root.Position + Vector3.new(0, 0.9, 0), -tangent * 2.5, params)
            if not right then return tangent.Unit end
            if not left then return (-tangent).Unit end
            return Direction
        end
        -- Incremental mode: push speed starts at GradStart and climbs by GradAccel per second up to "Front Jump Speed".
        -- It restarts when you get blocked by a wall; it holds while emoting / on wall moves (the hook skips those).
        local FJGrad = { Current = nil, LastTick = 0, Stuck = 0 }
        local function FJIsGradual()
            return FrontJumpConfig.Unlimited == true or tostring(FrontJumpConfig.MovementMethod) == "Incremental"
        end
        -- speed starts at GradStart and grows by GradAccel studs every second.
        -- Unlimited ON  = no cap at all (only a 100k safety limit so physics never gets NaN).
        -- Unlimited OFF = capped at "Front Jump Speed".
        -- It only restarts when you are really blocked by a wall, never because of an emote / dash / slide.
        local function FJPushSpeed(Root, Direction)
            if not FJIsGradual() then return FrontJumpConfig.Speed end
            local now = tick()
            local dt = math.clamp(now - FJGrad.LastTick, 0, 0.1)
            FJGrad.LastTick = now
            local start = tonumber(FrontJumpConfig.GradStart) or 40
            local maxS = FrontJumpConfig.Unlimited and 100000 or math.max(start, tonumber(FrontJumpConfig.Speed) or 60)
            if FJGrad.Current == nil then FJGrad.Current = start end
            local blocked = false
            if Direction then
                blocked = workspace:Raycast(Root.Position, Direction * 3, RayParams) ~= nil
            end
            if blocked then FJGrad.Stuck = FJGrad.Stuck + dt else FJGrad.Stuck = 0 end
            if FJGrad.Stuck > 0.3 then
                FJGrad.Current = start
                FJGrad.Stuck = 0
            else
                FJGrad.Current = math.min(maxS, FJGrad.Current + (tonumber(FrontJumpConfig.GradAccel) or 30) * dt)
            end
            return FJGrad.Current
        end
        local function FJGradReset() FJGrad.Current = nil FJGrad.Stuck = 0 end
        -- Push that survives EVERYTHING (emote, dash, slide, infinite slide, wall moves):
        -- 1) a persistent BodyVelocity that is never destroyed while the direction is held
        -- 2) the horizontal velocity is rewritten after the game's own update (RenderStep "Last") and again on Stepped
        local FJLastVel = nil
        local function FrontJumpHold(Root)
            local Direction = FrontJumpGetDirection(Root)
            local bv = Root:FindFirstChild("FrontJumpVelocity")
            if Direction.Magnitude <= 0 then
                FJLastVel = nil
                if bv then bv:Destroy() end
                return
            end
            local sp = FJPushSpeed(Root, Direction)
            local vel = Vector3.new(Direction.X * sp, 0, Direction.Z * sp)
            FJLastVel = vel
            if not bv then
                bv = Instance.new("BodyVelocity")
                bv.Name = "FrontJumpVelocity"
                bv.MaxForce = Vector3.new(400000, 0, 400000)
                bv.P = 1250
                bv.Parent = Root
            end
            bv.Velocity = vel
            local v = Root.AssemblyLinearVelocity
            Root.AssemblyLinearVelocity = Vector3.new(vel.X, v.Y, vel.Z)
        end
        getgenv().NeoFJPost = function() end
        local function FrontJumpEnsureHook() return true end
        local function FrontJumpUpdate(dt)
            if not FrontJumpConfig.Enabled then
                return
            end
            local Character = LP.Character
            if not Character then
                return
            end
            local Root = Character:FindFirstChild("HumanoidRootPart")
            local Humanoid = Character:FindFirstChildOfClass("Humanoid")
            if not Root or not Humanoid or Humanoid.Health <= 0 then
                return
            end
            pcall(FrontJumpRampStep, Root, Humanoid, dt)
            local fjSt = FrontJumpGetState()
            -- works in everything. Only skipped if you turned "Normal Speed on Wall Moves" ON.
            if not (FrontJumpConfig.SmartControl == true and fjSt and FrontJumpIsControlState(fjSt)) then
                pcall(FrontJumpHold, Root)
            end
            local Now = tick()
            if Now - FrontJumpState.LastJumpTick >= FrontJumpConfig.JumpCooldown then
                if FrontJumpIsOnGround() then
                    FrontJumpState.LastJumpTick = Now
                    FrontJumpExecuteJump(Humanoid)
                end
            end
        end
        local function ToggleFrontJump(State)
            FrontJumpConfig.Enabled = State
            FJGradReset()
            UpdateFrontJumpCharacterCache()
            if State then
                if FrontJumpState.RenderConnection then
                    FrontJumpState.RenderConnection:Disconnect()
                    FrontJumpState.RenderConnection = nil
                end
                pcall(function() RunService:UnbindFromRenderStep("NeoFrontJump") end)
                RunService:BindToRenderStep("NeoFrontJump", Enum.RenderPriority.Last.Value, FrontJumpUpdate)
                local fjStepped = RunService.Stepped:Connect(function()
                    if not FrontJumpConfig.Enabled or not FJLastVel then return end
                    local ch = LP.Character
                    local r = ch and ch:FindFirstChild("HumanoidRootPart")
                    if not r then return end
                    if FrontJumpConfig.SmartControl == true then
                        local st = FrontJumpGetState()
                        if st and FrontJumpIsControlState(st) then return end
                    end
                    local v = r.AssemblyLinearVelocity
                    r.AssemblyLinearVelocity = Vector3.new(FJLastVel.X, v.Y, FJLastVel.Z)
                end)
                FrontJumpState.RenderConnection = {
                    Disconnect = function()
                        pcall(function() RunService:UnbindFromRenderStep("NeoFrontJump") end)
                        pcall(function() fjStepped:Disconnect() end)
                    end
                }
            else
                if FrontJumpState.RenderConnection then
                    FrontJumpState.RenderConnection:Disconnect()
                    FrontJumpState.RenderConnection = nil
                end
                pcall(FrontJumpResetSpeed, true)
                local Character = LP.Character
                if Character then
                    local Root =
                        Character:FindFirstChild("HumanoidRootPart")
                    if Root then
                        local Velocity =
                            Root:FindFirstChild(
                                "FrontJumpVelocity"
                            )
                        if Velocity then
                            Velocity:Destroy()
                        end
                    end
                end
            end
        end
    local function CreateFrontJumpFloatingButton()
        if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
        return getgenv().NeoFloat.Create({ Id="FrontJump", Title="FRONT JUMP",
            GetState=function() return FrontJumpConfig and FrontJumpConfig.Enabled==true end,
            SetState=function(ns)
                FrontJumpConfig.Enabled=ns==true; getgenv().NeoFrontJumpConfig=FrontJumpConfig
                if ToggleFrontJump then pcall(ToggleFrontJump, ns) end
            end, SyncToggle=getgenv().NeoFrontJumpToggle })
    end
        LP.CharacterAdded:Connect(function()
            task.wait(0.5)
            UpdateFrontJumpCharacterCache()
            if FrontJumpConfig.Enabled then
                ToggleFrontJump(true)
            end
        end)
        if not Tabs or not Tabs.Misc then
            warn("[Front Jump] Misc tab not found")
            return
        end

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] فرونت جمب
        local FrontJumpSection = Tabs.Misc:Section({
            Title = "Front Jump",
            Side = "Right",
            Collapsed = false,
        })
        FrontJumpSection:Divider({ Title = "Jump Controls" })
    getgenv().NeoFrontJumpToggle = FrontJumpSection:Toggle({
            Title = "Enable Front Jump",
            Flag = "FrontJumpToggle",
            Value = false,
            Callback = function(state)
                FrontJumpConfig.Enabled = state == true
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
                ToggleFrontJump(state)
                if WindUI and WindUI.Notify then
                    WindUI:Notify({
                        Title = "Front Jump",
                        Content = state
                            and "Enabled"
                            or "Disabled",
                        Duration = 2
                    })
                end
            end
        })
        FrontJumpSection:Toggle({
        Title = "Front Jump Button",
        Flag = "FrontJumpButton",
        Value = false,
        Callback = function(state)
            FrontJumpConfig.ButtonEnabled = state == true
            getgenv().NeoFrontJumpConfig = FrontJumpConfig
            if state then CreateFrontJumpFloatingButton(); pcall(function() getgenv().NeoFloat.Bind("FrontJump", getgenv().NeoFrontJumpToggle) end)
            else if getgenv().NeoFloat and getgenv().NeoFloat.Destroy then getgenv().NeoFloat.Destroy("FrontJump") end end
        end
    })
        AddFloatingLockToggle(FrontJumpSection, " Lock Front Jump Floating Button", "FrontJumpFloatingLock", "FrontJumpFloatingButton")
        FrontJumpSection:Dropdown({
            Title = "Movement Method",
            Values = { "Classic", "Wall-Aware", "Incremental" },
            Default = FrontJumpConfig.MovementMethod or "Classic",
            Callback = function(value)
                FrontJumpConfig.MovementMethod = value
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
            end
        })
        FrontJumpSection:Slider({
            Title = "Front Jump Speed",
            Flag = "FrontJumpSpeed",
            Value = {
                Min = 10,
                Max = 150,
                Default = FrontJumpConfig.Speed
            },
            Step = 1,
            Callback = function(value)
                FrontJumpConfig.Speed = tonumber(value) or FrontJumpConfig.Speed
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
            end
        })
        FrontJumpSection:Slider({
            Title = "Incremental Start Speed",
            Flag = "FrontJumpGradStart",
            Value = { Min = 10, Max = 150, Default = FrontJumpConfig.GradStart },
            Step = 1,
            Callback = function(value)
                FrontJumpConfig.GradStart = tonumber(value) or FrontJumpConfig.GradStart
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
                FJGradReset()
            end
        })
        FrontJumpSection:Slider({
            Title = "Incremental Acceleration (per second)",
            Flag = "FrontJumpGradAccel",
            Value = { Min = 5, Max = 300, Default = FrontJumpConfig.GradAccel },
            Step = 5,
            Callback = function(value)
                FrontJumpConfig.GradAccel = tonumber(value) or FrontJumpConfig.GradAccel
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
            end
        })
        FrontJumpSection:Input({
            Title = "Speed gain per second (studs/s, type any number)",
            Placeholder = "Default: " .. tostring(FrontJumpConfig.GradAccel),
            Numeric = true,
            Callback = function(value)
                local n = tonumber(value)
                if n and n > 0 then
                    FrontJumpConfig.GradAccel = n
                    getgenv().NeoFrontJumpConfig = FrontJumpConfig
                end
            end
        })
        FrontJumpSection:Input({
            Title = "Start speed (studs/s, type any number)",
            Placeholder = "Default: " .. tostring(FrontJumpConfig.GradStart),
            Numeric = true,
            Callback = function(value)
                local n = tonumber(value)
                if n and n > 0 then
                    FrontJumpConfig.GradStart = n
                    getgenv().NeoFrontJumpConfig = FrontJumpConfig
                    FJGradReset()
                end
            end
        })
        FrontJumpSection:Slider({
            Title = "Front Jump Cooldown",
            Flag = "FrontJumpCooldown",
            Value = {
                Min = 0.05,
                Max = 1,
                Default = FrontJumpConfig.JumpCooldown
            },
            Step = 0.01,
            Callback = function(value)
                FrontJumpConfig.JumpCooldown = tonumber(value) or FrontJumpConfig.JumpCooldown
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
            end
        })
        FrontJumpSection:Divider({ Title = "Gradual Speed (real game speed)" })
        FrontJumpSection:Toggle({
            Title = "Gradual Speed Ramp",
            Flag = "FrontJumpRamp",
            Value = FrontJumpConfig.RampEnabled,
            Callback = function(state)
                FrontJumpConfig.RampEnabled = state == true
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
                if not state then pcall(FrontJumpResetSpeed, true) end
            end
        })
        FrontJumpSection:Slider({
            Title = "Base Speed",
            Flag = "FrontJumpBaseSpeed",
            Value = { Min = 800, Max = 3000, Default = FrontJumpConfig.BaseSpeed },
            Step = 50,
            Callback = function(value)
                FrontJumpConfig.BaseSpeed = tonumber(value) or FrontJumpConfig.BaseSpeed
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
            end
        })
        FrontJumpSection:Slider({
            Title = "Max Speed",
            Flag = "FrontJumpMaxSpeed",
            Value = { Min = 1000, Max = 5000, Default = FrontJumpConfig.MaxSpeed },
            Step = 50,
            Callback = function(value)
                FrontJumpConfig.MaxSpeed = tonumber(value) or FrontJumpConfig.MaxSpeed
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
            end
        })
        FrontJumpSection:Toggle({
            Title = "Unlimited Speed (no max)",
            Flag = "FrontJumpUnlimited",
            Value = FrontJumpConfig.Unlimited,
            Callback = function(state)
                FrontJumpConfig.Unlimited = state == true
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
            end
        })
        FrontJumpSection:Input({
            Title = "Speed gain per second (type any number)",
            Placeholder = "Default: " .. tostring(FrontJumpConfig.RampGain),
            Numeric = true,
            Callback = function(value)
                local n = tonumber(value)
                if n and n > 0 then
                    FrontJumpConfig.RampGain = n
                    getgenv().NeoFrontJumpConfig = FrontJumpConfig
                end
            end
        })
        FrontJumpSection:Toggle({
            Title = "Normal Speed on Wall Moves",
            Flag = "FrontJumpSmartControl",
            Value = FrontJumpConfig.SmartControl,
            Callback = function(state)
                FrontJumpConfig.SmartControl = state == true
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
            end
        })
        UpdateFrontJumpCharacterCache()
        print(" [Front Jump] WindUI Loaded Successfully")
    end)
    pcall(function()
        if not Tabs or not Tabs.Misc then return end
        local autoJumpEnabled = false
        local autoJumpType = "Bounce"
        local bhopMode = "Acceleration"
        local bhopAccelValue = -0.5
        local bhopHoldEnabled = false
        local bhopHoldActive = false
        local rotationEnabled = false
        local spinSpeed = 40
        local spinObj = nil
        local rotationConnection = nil
        local rotationAngle = 0
        local rotationLastTick = 0
        local jumpCooldown = 0.25
        local jumpPower = 30
        local bhopConnection = nil
        local bhopLoaded = false
        local frictionTables = {}
        local frictionIndexed = false
        local cachedChar = nil
        local cachedHum = nil
        local cachedHrp = nil
        local lastJumpTick = 0
        local mobileConnections = { down = nil, up = nil }
        local floatingButtonGui = nil
        local rayParams = RaycastParams.new()
        rayParams.FilterType = Enum.RaycastFilterType.Exclude
        local function UpdateCharacterCache()
            cachedChar = LP.Character
            if cachedChar then
                cachedHum = cachedChar:FindFirstChildOfClass("Humanoid")
                cachedHrp = cachedChar:FindFirstChild("HumanoidRootPart")
                rayParams.FilterDescendantsInstances = {cachedChar}
            else
                cachedHum = nil
                cachedHrp = nil
            end
        end
        local function FastIsOnGround()
            if not (cachedHum and cachedHrp) then return false end
            local state = cachedHum:GetState()
            if state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.RunningNoPhysics or state == Enum.HumanoidStateType.Landed then
                return true
            end
            if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall then
                return false
            end
            local result = workspace:Raycast(cachedHrp.Position, Vector3.new(0, -3.8, 0), rayParams)
            return result ~= nil
        end
        local function IndexFrictionTables()
            -- direct (no getgc scan): the base-stats template (cloned on every MoveStats:Reset) + your live stats table
            local list, origFriction = {}, getgenv().NeoOrigFriction
            pcall(function()
                local b = require(game:GetService("ReplicatedStorage").Objects.Game.Character.Client.Movement.MoveStats.BaseStats)
                if type(b) == "table" and rawget(b, "Friction") ~= nil then
                    if origFriction == nil then origFriction = b.Friction; getgenv().NeoOrigFriction = origFriction end
                    pcall(function() if setreadonly then setreadonly(b, false) end end)
                    table.insert(list, { obj = b, original = origFriction })
                end
            end)
            pcall(function()
                local svc = NeoCharService()
                local me = svc and svc:GetLocalCharacter()
                local live = me and me.Movement and me.Movement.MoveStats and me.Movement.MoveStats.MoveStats
                if type(live) == "table" and rawget(live, "Friction") ~= nil then
                    table.insert(list, { obj = live, original = origFriction or live.Friction })
                end
            end)
            frictionTables = list
            frictionIndexed = #list > 0
        end
        local function ApplyBhopFriction()
            local isActive = autoJumpEnabled or (bhopHoldEnabled and bhopHoldActive)
            IndexFrictionTables() -- instant now, always uses the current live table
            for i = 1, #frictionTables do
                local item = frictionTables[i]
                if item.obj then
                    pcall(function()
                        item.obj.Friction = (isActive and bhopMode == "Acceleration") and bhopAccelValue or item.original
                    end)
                end
            end
        end
        local function ExecuteJumpImpulse()
            if not cachedHrp or not cachedHum then return end
            cachedHum.JumpPower = jumpPower
            cachedHum.JumpHeight = jumpPower / 10
            cachedHum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
        local function UpdateBhop()
            if not bhopLoaded then return end
            local isActive = autoJumpEnabled or (bhopHoldEnabled and bhopHoldActive)
            if not isActive then return end
            if not cachedHrp or not cachedHrp.Parent then
                UpdateCharacterCache()
                return
            end
            local now = tick()
            if autoJumpType == "Realistic" then
                pcall(function()
                    local ps = LP:FindFirstChild("PlayerScripts")
                    local temp = ps and ps:FindFirstChild("Events") and ps.Events:FindFirstChild("temporary_events")
                    if temp then
                        if temp:FindFirstChild("JumpReact") then temp.JumpReact:Fire() end
                        if temp:FindFirstChild("EndJump") then temp.EndJump:Fire() end
                    end
                end)
            else
                if (now - lastJumpTick) >= jumpCooldown and FastIsOnGround() then
                    lastJumpTick = now
                    ExecuteJumpImpulse()
                end
            end
        end
        local function StartBhop()
            if bhopConnection then bhopConnection:Disconnect(); bhopConnection = nil end
            bhopLoaded = true
            UpdateCharacterCache()
            IndexFrictionTables()
            ApplyBhopFriction()
            bhopConnection = RunService.Heartbeat:Connect(UpdateBhop)
        end
        local function StopBhop()
            if bhopConnection then bhopConnection:Disconnect(); bhopConnection = nil end
            bhopLoaded = false
            bhopHoldActive = false
            ApplyBhopFriction()
        end
        -- Rotation 360 v2: ONE mover only (physics spin), never accumulates, never fights ragdoll / downed / seated.
        -- If the game overrides the physics spin it falls back to small CFrame steps automatically.
        local RotState = { dir = 1, ramp = 0, miss = 0, cfMode = false, origAutoRotate = nil, lastYaw = nil }
        local function StartRotation()
            if not rotationEnabled then return end
            UpdateCharacterCache()
            if not cachedHrp or not cachedHum or cachedHum.Health <= 0 then return end
            if rotationConnection then rotationConnection:Disconnect(); rotationConnection = nil end
            for _, v in ipairs(cachedHrp:GetChildren()) do -- remove what the old version left behind
                if v.Name == "NeoSpinbot" then v:Destroy() end
            end
            spinObj = nil
            if RotState.origAutoRotate == nil then RotState.origAutoRotate = cachedHum.AutoRotate end
            cachedHum.AutoRotate = false
            RotState.ramp, RotState.miss, RotState.cfMode, RotState.lastYaw = 0, 0, false, nil
            rotationLastTick = os.clock()
            rotationConnection = RunService.Heartbeat:Connect(function()
                if not rotationEnabled then return end
                local hrp, hum = cachedHrp, cachedHum
                if not hrp or not hrp.Parent or not hum or not hum.Parent then
                    UpdateCharacterCache()
                    return
                end
                local now = os.clock()
                local dt = math.min(now - rotationLastTick, 0.05)
                rotationLastTick = now
                if hum.Health <= 0 then return end
                local st = hum:GetState()
                if st == Enum.HumanoidStateType.Dead or st == Enum.HumanoidStateType.Physics
                    or st == Enum.HumanoidStateType.PlatformStanding or st == Enum.HumanoidStateType.Seated then
                    RotState.lastYaw = nil
                    return -- downed / ragdoll / seated: leave the character alone
                end
                RotState.ramp = math.min(1, RotState.ramp + dt / 0.35) -- smooth start, no snapping
                local w = spinSpeed * RotState.dir * RotState.ramp
                if hum.AutoRotate then hum.AutoRotate = false end
                if not RotState.cfMode then
                    hrp.AssemblyAngularVelocity = Vector3.new(0, w, 0)
                    local look = hrp.CFrame.LookVector
                    local yaw = math.atan2(-look.X, -look.Z)
                    if RotState.lastYaw and math.abs(w) > 1 and dt > 0 then
                        local d = math.abs(math.atan2(math.sin(yaw - RotState.lastYaw), math.cos(yaw - RotState.lastYaw)))
                        if d < math.abs(w) * dt * 0.25 then RotState.miss = RotState.miss + 1 else RotState.miss = 0 end
                        if RotState.miss >= 12 then RotState.cfMode = true end
                    end
                    RotState.lastYaw = yaw
                else
                    local cf = hrp.CFrame
                    hrp.CFrame = CFrame.new(cf.Position) * CFrame.Angles(0, w * dt, 0) * cf.Rotation
                    hrp.AssemblyAngularVelocity = Vector3.zero
                end
            end)
        end
        local function StopRotation()
            if rotationConnection then rotationConnection:Disconnect(); rotationConnection = nil end
            if cachedHrp then
                for _, v in ipairs(cachedHrp:GetChildren()) do
                    if v.Name == "NeoSpinbot" then v:Destroy() end
                end
                cachedHrp.AssemblyAngularVelocity = Vector3.zero
            end
            if cachedHum then
                if RotState.origAutoRotate ~= nil then cachedHum.AutoRotate = RotState.origAutoRotate else cachedHum.AutoRotate = true end
            end
            RotState.origAutoRotate = nil
        end
        local function UpdateRotationState()
            if rotationEnabled then StartRotation() else StopRotation() end
        end
        local function CleanupMobileConnections()
            if mobileConnections.down then mobileConnections.down:Disconnect(); mobileConnections.down = nil end
            if mobileConnections.up then mobileConnections.up:Disconnect(); mobileConnections.up = nil end
        end
        local function SetupMobileJumpButton()
            CleanupMobileConnections()
            local playerGui = LP:FindFirstChild("PlayerGui")
            local touchGui = playerGui and playerGui:FindFirstChild("TouchGui")
            local jumpButton = touchGui and touchGui:FindFirstChild("TouchControlFrame") and touchGui.TouchControlFrame:FindFirstChild("JumpButton")
            if not jumpButton then return end
            mobileConnections.down = jumpButton.MouseButton1Down:Connect(function()
                if bhopHoldEnabled then
                    bhopHoldActive = true
                    if not autoJumpEnabled then StartBhop() end
                end
            end)
            mobileConnections.up = jumpButton.MouseButton1Up:Connect(function()
                if bhopHoldEnabled then
                    bhopHoldActive = false
                    if not autoJumpEnabled then StopBhop() end
                end
            end)
        end
        UserInputService.InputBegan:Connect(function(input, gameProcessed)
            if gameProcessed then return end
            if input.KeyCode == Enum.KeyCode.Space and bhopHoldEnabled then
                bhopHoldActive = true
                if not autoJumpEnabled then StartBhop() end
            end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if input.KeyCode == Enum.KeyCode.Space and bhopHoldEnabled then
                bhopHoldActive = false
                if not autoJumpEnabled then StopBhop() end
            end
        end)
    local function CreateBhopFloatingButton()
        if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
        return getgenv().NeoFloat.Create({ Id="Bhop", Title="BHOP",
            GetState=function() return autoJumpEnabled==true end,
            SetState=function(ns)
                autoJumpEnabled=ns==true
                if ns then if StartBhop then pcall(StartBhop) end; if SetupMobileJumpButton then pcall(SetupMobileJumpButton) end
                else if StopBhop then pcall(StopBhop) end; bhopHoldActive=false end
            end, SyncToggle=getgenv().BunnyHopToggle })
    end
        local function UpdateFloatingButtonText()
            if floatingButtonGui then
                local btn = floatingButtonGui:FindFirstChildOfClass("TextButton")
                local str = btn and btn:FindFirstChildOfClass("UIStroke")
                if btn then
                    btn.Text = autoJumpEnabled and "BHOP: ON" or "BHOP: OFF"
                    btn.BackgroundColor3 = NeoFC("bg", autoJumpEnabled)
                    if str then str.Color = NeoFC("stroke", autoJumpEnabled) end
                end
            end
        end
        LP.CharacterAdded:Connect(function(newChar)
            task.wait(0.6)
            UpdateCharacterCache()
            frictionIndexed = false
            if autoJumpEnabled or bhopHoldEnabled then
                IndexFrictionTables()
                ApplyBhopFriction()
                SetupMobileJumpButton()
            end
            if rotationEnabled then
                UpdateRotationState()
            end
        end)

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] اوتو جمب / بهوب
        local RotationSection = Tabs.Misc:Section({
            Title = "Rotation 360",
            Side = "Left",
            Collapsed = false,
        })
        RotationSection:Toggle({
            Title = "Rotation 360 (Smooth Spinbot)",
            Flag = "RotationToggle",
            Value = false,
            Callback = function(state)
                rotationEnabled = state
                UpdateRotationState()
                if WindUI and WindUI.Notify then
                    WindUI:Notify({ Title = "Rotation", Content = state and "Enabled" or "Disabled", Duration = 2 })
                end
            end
        })
        RotationSection:Slider({
            Title = "Rotation Speed",
            Value = { Min = 10, Max = 150, Default = 40 },
            Step = 1,
            Callback = function(value)
                spinSpeed = value
                if spinObj then spinObj.AngularVelocity = Vector3.new(0, spinSpeed, 0) end
            end
        })

        RotationSection:Toggle({
            Title = "Reverse Direction",
            Value = false,
            Callback = function(state)
                RotState.dir = state and -1 or 1
            end
        })

        local AutoJumpSection = Tabs.Misc:Section({
            Title = "Auto Jump",
            Side = "Left",
            Collapsed = false,
        })
        AutoJumpSection:Dropdown({
            Title = "Auto Jump Type",
            Flag = "AutoJumpTypeDropdown",
            Values = { "Bounce", "Realistic" },
            Default = "Bounce",
            Callback = function(value)
                autoJumpType = value
            end
        })
        AutoJumpSection:Space()
        getgenv().BunnyHopToggle = AutoJumpSection:Toggle({
            Title = "Bunny Hop",
            Flag = "BunnyHopToggle",
            Value = false,
            Callback = function(state)
                autoJumpEnabled = state
                if state then
                    StartBhop()
                    SetupMobileJumpButton()
                else
                    StopBhop()
                    bhopHoldActive = false
                end
                UpdateFloatingButtonText()
                if WindUI and WindUI.Notify then
                    WindUI:Notify({ Title = "Bunny Hop", Content = state and "Enabled" or "Disabled", Duration = 2 })
                end
            end
        })
        AutoJumpSection:Toggle({
            Title = "Bhop Button GUI",
            Flag = "BhopButtonToggle",
            Value = false,
            Callback = function(state)
                if state then
                    floatingButtonGui = CreateBhopFloatingButton()
                    pcall(function() getgenv().NeoFloat.Bind("Bhop", getgenv().BunnyHopToggle) end)
                else
                    if floatingButtonGui then
                        pcall(function() floatingButtonGui:Destroy() end)
                        floatingButtonGui = nil
                    end
                end
            end
        })
        AddFloatingLockToggle(AutoJumpSection, " Lock Bhop Floating Button", "BhopFloatingLock", "BhopFloatingButton")
        AutoJumpSection:Toggle({
            Title = "Bhop Hold (Hold Space/Jump)",
            Flag = "BhopHoldToggle",
            Value = false,
            Callback = function(state)
                bhopHoldEnabled = state
                if state then
                    SetupMobileJumpButton()
                else
                    bhopHoldActive = false
                    CleanupMobileConnections()
                    if not autoJumpEnabled then StopBhop() end
                end
                UpdateFloatingButtonText()
            end
        })
        AutoJumpSection:Slider({
            Title = "Jump Power",
            Value = { Min = 30, Max = 150, Default = 30 },
            Step = 1,
            Callback = function(value)
                jumpPower = value
                if cachedHum then cachedHum.JumpPower = value end
            end
        })
        AutoJumpSection:Dropdown({
            Title = "Bhop Mode",
            Flag = "BhopModeDropdown",
            Values = { "Acceleration", "No Acceleration" },
            Default = "Acceleration",
            Callback = function(value)
                bhopMode = value
                if autoJumpEnabled or bhopHoldEnabled then ApplyBhopFriction() end
            end
        })
        AutoJumpSection:Slider({
            Title = "Bhop Acceleration",
            Flag = "BhopAccelSlider",
            Value = { Min = -10, Max = -0.1, Default = -0.5 },
            Step = 0.1,
            Callback = function(value)
                bhopAccelValue = value
                if (autoJumpEnabled or bhopHoldEnabled) and bhopMode == "Acceleration" then
                    ApplyBhopFriction()
                end
            end
        })
        AutoJumpSection:Slider({
            Title = "Jump Cooldown (Seconds)",
            Flag = "JumpCooldownSlider",
            Value = { Min = 0.05, Max = 0.5, Default = 0.25 },
            Step = 0.01,
            Callback = function(value)
                jumpCooldown = value
            end
        })
        UpdateCharacterCache()
        print(" [Optimized Auto Jump Engine] Loaded cleanly and error-free!")
    end)
    getgenv().NeoAutoJumpReady = true
    pcall(function()
        -- keep Ramp Boost / later Misc sections below Infinite Slide + Auto Wall Hop
        getgenv().NeoWaitFlag("NeoSlideSecsReady", 10)
        local RampBoostSection = MiscTab:Section({
            Title = "Ramp Boost",
            Side = "Right",
            Collapsed = false,
        })
        local RampSettings = {
            Enabled = false,
            UpwardBoost = 50,
            ForwardImpulse = 35,
            RayDistance = 6,
            MinSlopeAngle = 15,
            ShowRay = false,
            BoostDelay = 0.1,
            CheckInterval = 0.05,
        }
        local RampRayPart = nil
        local RampConnection = nil
        local RampProcessing = false
        local RampLastCheck = 0
        local RampFloatingGui = nil
        local RampToggle
        local function GetRampCharacter()
            local char = LocalPlayer.Character
            if not char then return nil, nil, nil end
            local hum = char:FindFirstChildOfClass("Humanoid")
            local root = char:FindFirstChild("HumanoidRootPart")
            return char, hum, root
        end
        local function RemoveRampRay()
            if RampRayPart then
                pcall(function() RampRayPart:Destroy() end)
                RampRayPart = nil
            end
        end
        local function UpdateRampRay(origin, direction)
            if not RampSettings.ShowRay then
                RemoveRampRay()
                return
            end
            if not RampRayPart then
                RampRayPart = Instance.new("Part")
                RampRayPart.Name = "RampRay"
                RampRayPart.Anchored = true
                RampRayPart.CanCollide = false
                RampRayPart.CanTouch = false
                RampRayPart.CanQuery = false
                RampRayPart.Material = Enum.Material.Neon
                RampRayPart.Color = Color3.fromRGB(0, 255, 127)
                RampRayPart.Transparency = 0.25
                RampRayPart.Parent = workspace
            end
            RampRayPart.Size = Vector3.new(0.08, 0.08, RampSettings.RayDistance)
            RampRayPart.CFrame = CFrame.new(origin, origin + direction) * CFrame.new(0, 0, -RampSettings.RayDistance / 2)
        end
        local function CheckRamp()
            if not RampSettings.Enabled or RampProcessing then return end
            local char, hum, root = GetRampCharacter()
            if not char or not hum or not root or hum.Health <= 0 then return end
            local now = os.clock()
            if now - RampLastCheck < RampSettings.CheckInterval then return end
            RampLastCheck = now
            local origin = root.Position
            local direction = (root.CFrame.LookVector * RampSettings.RayDistance) + Vector3.new(0, -3, 0)
            local Params = RaycastParams.new()
            Params.FilterType = Enum.RaycastFilterType.Exclude
            Params.FilterDescendantsInstances = {char, RampRayPart}
            local Result = workspace:Raycast(origin, direction, Params)
            UpdateRampRay(origin, direction)
            if not Result then return end
            local Normal = Result.Normal
            local UpVector = Vector3.new(0, 1, 0)
            local Dot = math.clamp(Normal:Dot(UpVector), -1, 1)
            local Angle = math.deg(math.acos(Dot))
            if Angle < RampSettings.MinSlopeAngle or Angle > 75 then return end
            RampProcessing = true
            task.delay(RampSettings.BoostDelay, function()
                if not RampSettings.Enabled then
                    RampProcessing = false
                    return
                end
                local currentChar, currentHum, currentRoot = GetRampCharacter()
                if not currentChar or not currentHum or not currentRoot or currentHum.Health <= 0 then
                    RampProcessing = false
                    return
                end
                currentHum:ChangeState(Enum.HumanoidStateType.Jumping)
                local UpVelocity = RampSettings.UpwardBoost
                if currentHum.UseJumpPower then
                    UpVelocity = math.min(RampSettings.UpwardBoost, currentHum.JumpPower)
                end
                local ForwardVelocity = currentRoot.CFrame.LookVector * RampSettings.ForwardImpulse
                currentRoot.AssemblyLinearVelocity = Vector3.new(ForwardVelocity.X, UpVelocity, ForwardVelocity.Z)
                task.delay(0.3, function()
                    RampProcessing = false
                end)
            end)
        end
        local function StartRampBoost()
            if RampConnection then
                RampConnection:Disconnect()
                RampConnection = nil
            end
            RampSettings.Enabled = true
            RampConnection = RunService.RenderStepped:Connect(CheckRamp)
        end
        local function StopRampBoost()
            RampSettings.Enabled = false
            RampProcessing = false
            if RampConnection then
                RampConnection:Disconnect()
                RampConnection = nil
            end
            RemoveRampRay()
        end
        local function CreateRampFloatingButton()
            if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
            return getgenv().NeoFloat.Create({ Id="RampBoost", Title="RAMP BOOST",
                GetState=function() return RampSettings and RampSettings.Enabled==true end,
                SetState=function(ns)
                    if not RampSettings then return end
                    RampSettings.Enabled=ns==true
                    if ns then if StartRampBoost then pcall(StartRampBoost) end else if StopRampBoost then pcall(StopRampBoost) end end
                end })
        end
        RampBoostSection:Divider({ Title = "Ramp Physics" })
    RampToggle = RampBoostSection:Toggle({
            Title = "Delayed Ramp Boost",
            Flag = "RampBoost_Toggle",
            Value = false,
            Callback = function(state)
                RampSettings.Enabled = state
                if state then StartRampBoost() else StopRampBoost() end
            end,
        })
        AddFloatingLockToggle(RampBoostSection, " Lock Ramp Boost Floating Button", "RampBoostFloatingLock", "RampBoostFloatingButton")
        RampBoostSection:Slider({
            Title = "Upward Boost",
            Flag = "RampBoost_Upward",
            Min = 10,
            Max = 150,
            Default = RampSettings.UpwardBoost,
            Step = 5,
            Callback = function(value)
                RampSettings.UpwardBoost = tonumber(value) or RampSettings.UpwardBoost
            end,
        })
        RampBoostSection:Slider({
            Title = "Forward Impulse",
            Flag = "RampBoost_Forward",
            Min = 0,
            Max = 100,
            Default = RampSettings.ForwardImpulse,
            Step = 5,
            Callback = function(value)
                RampSettings.ForwardImpulse = tonumber(value) or RampSettings.ForwardImpulse
            end,
        })
        RampBoostSection:Slider({
            Title = "Ray Distance",
            Flag = "RampBoost_RayDistance",
            Min = 2,
            Max = 15,
            Default = RampSettings.RayDistance,
            Step = 1,
            Callback = function(value)
                RampSettings.RayDistance = tonumber(value) or RampSettings.RayDistance
            end,
        })
        RampBoostSection:Slider({
            Title = "Minimum Slope Angle",
            Flag = "RampBoost_MinAngle",
            Min = 5,
            Max = 60,
            Default = RampSettings.MinSlopeAngle,
            Step = 1,
            Callback = function(value)
                RampSettings.MinSlopeAngle = tonumber(value) or RampSettings.MinSlopeAngle
            end,
        })
        RampBoostSection:Toggle({
            Title = "Show Ramp Ray",
            Flag = "RampBoost_ShowRay",
            Value = false,
            Callback = function(state)
                RampSettings.ShowRay = state
                if not state then RemoveRampRay() end
            end,
        })
        RampBoostSection:Toggle({
            Title = "Show Floating Button",
            Flag = "RampBoost_ShowFloating",
            Value = false,
            Callback = function(state)
                if state then
                    RampFloatingGui = CreateRampFloatingButton()
                    pcall(function() getgenv().NeoFloat.Bind("RampBoost", RampToggle) end)
                else
                    if RampFloatingGui then
                        pcall(function() RampFloatingGui:Destroy() end)
                        RampFloatingGui = nil
                    end
                end
            end,
        })
        RampBoostSection:Keybind({
            Title = "Ramp Boost Keybind",
            Flag = "RampBoost_Keybind",
            Default = "",
            Mode = "Toggle",
            Callback = function()
                local newState = not RampSettings.Enabled
                RampSettings.Enabled = newState
                if newState then StartRampBoost() else StopRampBoost() end
                pcall(function()
                    if RampToggle then RampToggle:SetValue(newState) end
                end)
            end,
        })
        LocalPlayer.CharacterRemoving:Connect(function()
            RampProcessing = false
            if RampSettings.Enabled then StopRampBoost() end
        end)
    end)
    pcall(function()
        local Camera = workspace.CurrentCamera
        if not Tabs or not Tabs.Misc then return end

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] سي فريم فليبر
        local CFrameFlipperSection = Tabs.Misc:Section({
            Title = "CFrame Flipper (Dual View)",
            Side = "Right",
            Collapsed = false,
        })
        getgenv().CFrameFlipperActive = false
        getgenv().CFrameFlipperSpeed = 12
        local flipperConnection = nil
        local flipperFloatingGui = nil
        local cachedChar = nil
        local cachedHrp = nil
        local cachedHum = nil
        local function UpdateCharacterCache()
            cachedChar = LP.Character
            if cachedChar then
                cachedHrp = cachedChar:FindFirstChild("HumanoidRootPart")
                cachedHum = cachedChar:FindFirstChildOfClass("Humanoid")
            else
                cachedHrp = nil
                cachedHum = nil
            end
        end
        local function CleanupFlipper()
            if cachedHum then
                cachedHum.AutoRotate = true
            end
        end
        local function RunFlipperLoop()
            local lastFlipTime = os.clock()
            return RunService.RenderStepped:Connect(function()
                if not getgenv().CFrameFlipperActive then return end
                if not cachedHrp or not cachedHrp.Parent or not cachedHum then
                    UpdateCharacterCache()
                    return
                end
                cachedHum.AutoRotate = false
                if os.clock() - lastFlipTime >= (1 / getgenv().CFrameFlipperSpeed) then
                    lastFlipTime = os.clock()
                    cachedHrp.CFrame = cachedHrp.CFrame * CFrame.Angles(0, math.pi, 0)
                    cachedHrp.AssemblyAngularVelocity = Vector3.zero
                    if cachedChar:FindFirstChild("LowerTorso") and cachedChar.LowerTorso:FindFirstChild("Root") then
                        cachedChar.LowerTorso.Root.C0 = cachedChar.LowerTorso.Root.C0 * CFrame.Angles(0, math.pi, 0)
                    end
                end
            end)
        end
        local function ToggleCFrameFlipperEngine(state)
            getgenv().CFrameFlipperActive = state
            if state then
                UpdateCharacterCache()
                if not flipperConnection then
                    flipperConnection = RunFlipperLoop()
                end
            else
                if flipperConnection then
                    flipperConnection:Disconnect()
                    flipperConnection = nil
                end
                CleanupFlipper()
            end
            if flipperFloatingGui then
                local container = flipperFloatingGui:FindFirstChild("Container")
                local label = container and container:FindFirstChild("Label")
                local stroke = container and container:FindFirstChildOfClass("UIStroke")
                if label then label.Text = "FLIPPER: " .. (state and "ON" or "OFF") end
                if container then container.BackgroundColor3 = NeoFC("bg", state) end
                if stroke then stroke.Color = NeoFC("stroke", state) end
            end
        end
        local function CreateFlipperFloatingButton()
            if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
            return getgenv().NeoFloat.Create({ Id="Flipper", Title="FLIPPER",
                GetState=function() return getgenv().CFrameFlipperActive==true end,
                SetState=function(ns)
                    getgenv().CFrameFlipperActive=ns==true
                    if ToggleCFrameFlipperEngine then pcall(ToggleCFrameFlipperEngine, ns) end
                end })
        end
        local CFrameFlipperToggle = CFrameFlipperSection:Toggle({
            Title = "CFrame Flipper",
            Flag = "CFrameFlipperToggle",
            Value = false,
            Callback = function(state)
                ToggleCFrameFlipperEngine(state)
                if WindUI and WindUI.Notify then
                    WindUI:Notify({
                        Title = "CFrame Flipper",
                        Content = state and "Flipper Enabled" or "Flipper Disabled",
                        Duration = 2
                    })
                end
            end
        })
        CFrameFlipperSection:Space()
        CFrameFlipperSection:Slider({
            Title = "Flipper Speed",
            Flag = "CFrameFlipperSpeedSlider",
            Min = 2,
            Max = 60,
            Default = 12,
            Callback = function(val)
                getgenv().CFrameFlipperSpeed = val
            end
        })
        CFrameFlipperSection:Space()
        CFrameFlipperSection:Toggle({
            Title = "Show Floating Button",
            Flag = "CFrameFlipperFloatingToggle",
            Value = false,
            Callback = function(state)
                if state then
                    flipperFloatingGui = CreateFlipperFloatingButton()
                    pcall(function() getgenv().NeoFloat.Bind("Flipper", CFrameFlipperToggle) end)
                else
                    if flipperFloatingGui then
                        pcall(function() flipperFloatingGui:Destroy() end)
                        flipperFloatingGui = nil
                    end
                end
            end
        })
        AddFloatingLockToggle(CFrameFlipperSection, " Lock CFrame Flipper Floating Button", "CFrameFlipperFloatingLock", "CFrameFlipperFloatingButton")
        CFrameFlipperSection:Space()
        CFrameFlipperSection:Keybind({
            Title = "Flipper Keybind",
            Flag = "Keybind_CFrameFlipper",
            Default = "",
            Mode = "Toggle",
            Callback = function()
                local newState = not getgenv().CFrameFlipperActive
                ToggleCFrameFlipperEngine(newState)
                if CFrameFlipperToggle then
                    CFrameFlipperToggle:SetValue(newState)
                end
            end
        })
        LP.CharacterAdded:Connect(function()
            task.wait(0.6)
            UpdateCharacterCache()
            if getgenv().CFrameFlipperActive then
                if not flipperConnection then
                    flipperConnection = RunFlipperLoop()
                end
            end
        end)
    end)
    pcall(function()
        if not Tabs or not Tabs.Misc then return end
        local emoteSpeedEnabled = false
        local emoteSpeedValue = 2.0
        local defaultEmoteSpeeds = {}
        local function PatchModuleData(mod, speedVal, isReset)
            local ok, data = pcall(require, mod)
            if ok and type(data) == "table" then
                if not defaultEmoteSpeeds[mod.Name] then
                    defaultEmoteSpeeds[mod.Name] = (data.EmoteInfo and data.EmoteInfo.SpeedMult) or data.SpeedMult or 1.0
                end
                local finalSpeed = isReset and defaultEmoteSpeeds[mod.Name] or speedVal
                data.SpeedMult = finalSpeed
                data.CanMove = not isReset
                data.AllowMove = not isReset
                data.LockMovement = isReset
                if rawget(data, "EmoteInfo") and type(data.EmoteInfo) == "table" then
                    data.EmoteInfo.SpeedMult = finalSpeed
                    data.EmoteInfo.LockMovement = isReset
                    data.EmoteInfo.CanMove = not isReset
                    data.EmoteInfo.AllowMove = not isReset
                end
                if rawget(data, "MoveSpeed") ~= nil then data.MoveSpeed = finalSpeed end
                if rawget(data, "Speed") ~= nil and type(data.Speed) == "number" then data.Speed = finalSpeed end
                if rawget(data, "AnimationSpeed") ~= nil then data.AnimationSpeed = finalSpeed end
                return true
            end
            return false
        end
        local function UniversalPatchAllEmotes(speedVal, isReset)
            local patchedTotal = 0
            local function ScanDirectory(parentInstance)
                for _, child in ipairs(parentInstance:GetChildren()) do
                    if child:IsA("ModuleScript") then
                        -- real emote modules only: ReplicatedStorage.Items/**/Emotes/*
                        if parentInstance.Name == "Emotes" and PatchModuleData(child, speedVal, isReset) then
                            patchedTotal = patchedTotal + 1
                        end
                    elseif child:IsA("Folder") then
                        ScanDirectory(child)
                    end
                end
            end
            local itemsRoot = ReplicatedStorage:FindFirstChild("Items")
            if itemsRoot then pcall(function() ScanDirectory(itemsRoot) end) end
            pcall(function()
                local gc = getgc(true)
                if gc then
                    for i = 1, #gc do
                if i % 500 == 0 then task.wait() end                        local obj = gc[i]
                        if type(obj) == "table" then
                            if rawget(obj, "EmoteInfo") and type(obj.EmoteInfo) == "table" then
                                obj.EmoteInfo.SpeedMult = isReset and 1.0 or speedVal
                                obj.EmoteInfo.CanMove = not isReset
                                obj.EmoteInfo.LockMovement = isReset
                            end
                        end
                    end
                end
            end)
            return patchedTotal
        end

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] سرعه الايموت
        local EmoteSection = Tabs.Misc:Section({
            Title = "Emote modifications",
            Side = "Left",
            Collapsed = false,
        })
        EmoteSection:Toggle({
            Title = "Enable Emote Speed Multiplier",
            Flag = "UniversalEmoteSpeedToggle",
            Value = false,
            Callback = function(state)
                emoteSpeedEnabled = state
                if state then
                    local count = UniversalPatchAllEmotes(emoteSpeedValue, false)
                    if WindUI and WindUI.Notify then
                        WindUI:Notify({
                            Title = "Emotes Speed",
                            Content = string.format("Enabled: %.1fx on %d Emotes", emoteSpeedValue, count),
                            Duration = 2
                        })
                    end
                else
                    UniversalPatchAllEmotes(1.0, true)
                    if WindUI and WindUI.Notify then
                        WindUI:Notify({
                            Title = "Emotes Speed",
                            Content = "Disabled: Emotes restored to default speed",
                            Duration = 2
                        })
                    end
                end
            end
        })
        EmoteSection:Input({
            Title = "Emote Speed Multiplier",
            Flag = "UniversalEmoteSpeedInput",
            Placeholder = "Default: 2.0",
            Numeric = true,
            Default = "2.0",
            Callback = function(value)
                local num = tonumber(value)
                if num and num > 0 then
                    emoteSpeedValue = num
                    if emoteSpeedEnabled then
                        UniversalPatchAllEmotes(num, false)
                    end
                end
            end
        })
        EmoteSection:Space()
        EmoteSection:Button({
            Title = "Reset All Emotes",
            Callback = function()
                UniversalPatchAllEmotes(1.0, true)
                if WindUI and WindUI.Notify then
                    WindUI:Notify({
                        Title = "Emotes Speed",
                        Content = "All emotes fully reset to 1.0x",
                        Duration = 2
                    })
                end
            end
        })
        LP.CharacterAdded:Connect(function()
            task.wait(0.8)
            if emoteSpeedEnabled then
                UniversalPatchAllEmotes(emoteSpeedValue, false)
            end
        end)
    end)
    pcall(function()
    if not Tabs then
      warn("[Demon Mode] Tabs not found!")
      return
    end
    local MiscTab = Tabs.Misc
    if not MiscTab then
      warn("[Demon Mode] MiscTab not found!")
      return
    end
    local function SafeNotify(title, content, duration)
      pcall(function()
        if WindUI and WindUI.Notify then
          WindUI:Notify({ Title = title, Content = content, Duration = duration or 2 })
        else
          print("[" .. title .. "] " .. content)
        end
      end)
    end
    local demonEnabled = false
    local isActive = false
    local floatingButtonGui = nil
    local riseHeight = 30
    local riseSpeed = 80
    local lagDuration = 0.3
    local lagIntensity = 1000000
    local function PerformLag()
      task.wait(math.min(lagDuration, 0.1))
    end
    local function RiseCharacter()
      local char = LP.Character
      if not char then return false end
      local hrp = char:FindFirstChild("HumanoidRootPart")
      if not hrp then return false end
      local startHeight = hrp.Position.Y
      local targetHeight = startHeight + riseHeight
      local bodyVelocity = Instance.new("BodyVelocity")
      bodyVelocity.MaxForce = Vector3.new(0, 1e9, 0)
      bodyVelocity.Velocity = Vector3.new(0, riseSpeed, 0)
      bodyVelocity.Parent = hrp
      local startTime = tick()
      while hrp and hrp.Position.Y < targetHeight and (tick() - startTime < 3) do
        task.wait()
      end
      bodyVelocity:Destroy()
      local finalHeight = hrp and hrp.Position.Y or startHeight
      local heightGained = finalHeight - startHeight
      SafeNotify("Demon Mode", "Rose " .. math.floor(heightGained) .. " meters", 2)
      return true
    end
    local function ActivateDemonMode()
      if not demonEnabled then
        SafeNotify("Demon Mode", "Enable Demon Mode first", 2)
        return
      end
      if isActive then return end
      isActive = true
      SafeNotify("Demon Mode", "Activating...", 1)
      task.spawn(function()
        PerformLag()
        RiseCharacter()
        isActive = false
      end)
    end
    local function SetDemonEnabled(state)
      demonEnabled = state
      SafeNotify("Demon Mode", state and "Enabled" or "Disabled", 2)
    end
    local function CreateDemonFloatingButton()
        if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
        return getgenv().NeoFloat.Create({ Id="Demon", Title="DEMON", Mode="action",
            GetState=function() return false end,
            SetState=function() if SetDemonEnabled then pcall(SetDemonEnabled, true) end end })
    end
    local function UpdateFloatingButton()
        local oldGui = game:GetService("CoreGui"):FindFirstChild("DemonFloatingButton") or game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("DemonFloatingButton")
        if oldGui then
            local container = oldGui:FindFirstChild("Container")
            if container then
                local label = container:FindFirstChild("Label")
                if label then
                    label.Text = "DEMON"
                    label.TextColor3 = Color3.fromRGB(255, 255, 255)
                end
                container.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
            end
        end
    end
    local DemonSection = MiscTab:Section({
      Title = "Demon Mode",
      Side = "Left",
      Collapsed = false,
    })
    DemonSection:Toggle({
      Title = "Enable Demon Mode",
      Value = false,
      Callback = SetDemonEnabled,
    })
    DemonSection:Slider({
      Title = "Rise Height (meters)",
      Value = { Min = 10, Max = 500, Default = 100 },
      Callback = function(value) riseHeight = value end,
    })
    DemonSection:Slider({
      Title = "Rise Speed",
      Value = { Min = 20, Max = 200, Default = 80 },
      Callback = function(value) riseSpeed = value end,
    })
    DemonSection:Slider({
      Title = "Lag Duration (seconds)",
      Value = { Min = 0.1, Max = 2, Default = 0.3 },
      Step = 0.1,
      Callback = function(value) lagDuration = value end,
    })
    DemonSection:Slider({
      Title = "Lag Intensity",
      Value = { Min = 100000, Max = 5000000, Default = 1000000 },
      Callback = function(value) lagIntensity = value end,
    })
    DemonSection:Space()
    DemonSection:Toggle({
      Title = "Show Floating Button",
      Value = false,
      Callback = function(state)
        if state then
          floatingButtonGui = CreateDemonFloatingButton()
        else
          if floatingButtonGui then
            pcall(function() floatingButtonGui:Destroy() end)
            floatingButtonGui = nil
          end
        end
      end,
    })
    AddFloatingLockToggle(DemonSection, " Lock Demon Floating Button", "DemonFloatingLock", "DemonFloatingButton")
    DemonSection:Space()
    DemonSection:Button({
      Title = "Activate Demon Mode Now",
      Callback = ActivateDemonMode,
    })
    DemonSection:Keybind({
      Title = "Demon Keybind",
      Flag = "Keybind_DemonMode",
      Default = "",
      Mode = "Press",
      Callback = ActivateDemonMode,
    })

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] ديمون مود
    print("[Demon Mode] Loaded successfully!")
    end)
    pcall(function()
      local gravityEnabled = false
      local originalGravity = workspace.Gravity
      local gravityValue = 10
      local gravityFloatingGui = nil
      local GravityToggle = nil
      local function toggleGravity()
        gravityEnabled = not gravityEnabled
        if gravityEnabled then
          workspace.Gravity = gravityValue
        else
          workspace.Gravity = originalGravity
        end
        if gravityFloatingGui then
          local btn = gravityFloatingGui:FindFirstChildOfClass("TextButton")
          if btn then
            btn.Text = gravityEnabled and "GRAVITY: ON" or "GRAVITY: OFF"
          end
        end
      end
    local function CreateGravityFloatingButton()
        if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
        return getgenv().NeoFloat.Create({ Id="Gravity", Title="GRAVITY",
            GetState=function() return gravityEnabled==true end,
            SetState=function(ns)
                gravityEnabled=ns==true
                pcall(function() workspace.Gravity = ns and gravityValue or 196.2 end)
            end, SyncToggle=GravityToggle })
    end
      if not Tabs or not Tabs.Misc then return end

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] جاذبيه
      local GravitySection = Tabs.Misc:Section({
        Title = "Gravity Control",
        Side = "Left",
        Collapsed = false,
      })
      GravityToggle = GravitySection:Toggle({
        Title = "Gravity",
        Value = false,
        Callback = function(state)
          gravityEnabled = state
          workspace.Gravity = state and gravityValue or originalGravity
          if gravityFloatingGui then
            local btn = gravityFloatingGui:FindFirstChildOfClass("TextButton")
            if btn then btn.Text = gravityEnabled and "GRAVITY: ON" or "GRAVITY: OFF" end
          end
        end
      })
      GravitySection:Input({
        Title = "Gravity Value",
        Default = "10",
        Placeholder = "10",
        Numeric = true,
        Callback = function(value)
          local num = tonumber(value)
          if num and num > 0 then
            gravityValue = num
            if gravityEnabled then workspace.Gravity = gravityValue end
            if WindUI and WindUI.Notify then
              WindUI:Notify({ Title = "Gravity", Content = "Set to: " .. num, Duration = 1 })
            end
          elseif num and num <= 0 then
            if WindUI and WindUI.Notify then
              WindUI:Notify({ Title = "Error", Content = "Gravity must be positive", Duration = 2 })
            end
          end
        end
      })
      AddFloatingLockToggle(GravitySection, " Lock Gravity Floating Button", "GravityFloatingLock", "GravityFloatingButton")
      GravitySection:Space()
      GravitySection:Toggle({
        Title = "Show Floating Button",
        Value = false,
        Callback = function(state)
          if state then
            gravityFloatingGui = CreateGravityFloatingButton()
            pcall(function() getgenv().NeoFloat.Bind("Gravity", GravityToggle) end)
          else
            if gravityFloatingGui then
              gravityFloatingGui:Destroy()
              gravityFloatingGui = nil
            end
          end
        end
      })
      GravitySection:Space()
      GravitySection:Button({
        Title = "Reset Gravity",
        Callback = function()
          gravityValue = originalGravity
          if gravityEnabled then workspace.Gravity = gravityValue end
          if WindUI and WindUI.Notify then
            WindUI:Notify({ Title = "Gravity", Content = "Reset to: " .. originalGravity, Duration = 2 })
          end
        end
      })
      GravitySection:Space()
      GravitySection:Keybind({
        Title = "Gravity Keybind",
        Flag = "Keybind_Gravity",
        Default = "",
        Mode = "Toggle",
        Callback = function()
          gravityEnabled = not gravityEnabled
          GravityToggle:SetValue(gravityEnabled)
          workspace.Gravity = gravityEnabled and gravityValue or originalGravity
        end,
      })
      print("[Gravity System] Loaded Successfully!")
    end)

    -- ===== Lag Switch (last section of Misc) =====
    pcall(function()
        getgenv().NeoWaitFlag("NeoSlideSecsReady", 10)
        local LagSec = Tabs.Misc:Section({ Title = "Lag Switch", Side = "Left", Collapsed = true })
        local LS = { enabled = false, mode = "Normal", delay = 0.1, intensity = 1000000, height = 100, speed = 80, active = false }
        local function lnfy(t, c)
            pcall(function()
                local W = getgenv().WindUI or _G.WindUI
                if W and W.Notify then W:Notify({ Title = t, Content = tostring(c), Duration = 3 }) end
            end)
        end
        local function mathLag(duration, intensity)
            local t0 = tick()
            while tick() - t0 < duration do
                for _ = 1, intensity do
                    local a = math.random(1, 1000000) * math.random(1, 1000000)
                    a = a / math.random(1, 10000)
                    local b = math.sqrt(math.random(1, 1000000))
                    b = b * math.pi * math.exp(1)
                    local c = math.sin(math.rad(math.random(1, 360))) * math.cos(math.rad(math.random(1, 360)))
                end
            end
        end
        local function demonLag()
            task.spawn(function() mathLag(LS.delay, math.floor(LS.intensity / 2)) end)
            local ch = LP.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChild("Humanoid")
            if hrp and hum then
                local startY = hrp.Position.Y
                local thrust = Instance.new("BodyThrust")
                thrust.Name = "DemonRiseThrust"
                thrust.Force = Vector3.new(0, LS.speed * 500, 0)
                thrust.Location = Vector3.new(0, 0, 0)
                thrust.Parent = hrp
                local vel = Instance.new("BodyVelocity")
                vel.Name = "DemonRiseVelocity"
                vel.MaxForce = Vector3.new(0, 500000, 0)
                vel.Velocity = Vector3.new(0, LS.speed, 0)
                vel.Parent = hrp
                local waited = 0
                while waited < 5 and hrp.Parent do
                    if hrp.Position.Y - startY >= LS.height then break end
                    task.wait(0.1)
                    waited = waited + 0.1
                end
                thrust:Destroy()
                vel:Destroy()
                if hrp.Parent then lnfy("Demon Mode", string.format("Lifted %.1f studs", hrp.Position.Y - startY)) end
            end
        end
        local function trigger()
            if not LS.enabled or LS.active then return end
            LS.active = true
            task.spawn(function()
                if LS.mode == "Demon" then pcall(demonLag) else pcall(mathLag, LS.delay, LS.intensity) end
                LS.active = false
            end)
        end
        LagSec:Paragraph({
            Title = "Warning",
            Desc = "Freezes your client for the chosen time (a lag spike). Enable it first, then press Trigger / the keybind / the floating button.",
        })
        LagSec:Toggle({
            Title = "Enable Lag Switch",
            Flag = "NeoLagSwitchEnabled",
            Value = false,
            Callback = function(s) LS.enabled = s == true end,
        })
        LagSec:Dropdown({
            Title = "Mode",
            Values = { "Normal", "Demon" },
            Value = "Normal",
            Callback = function(v) if type(v) == "table" then v = v[1] end LS.mode = v or "Normal" end,
        })
        LagSec:Slider({
            Title = "Lag Duration (sec)",
            Value = { Min = 0.05, Max = 3, Default = LS.delay },
            Step = 0.05,
            Callback = function(v) LS.delay = tonumber(v) or 0.1 end,
        })
        LagSec:Slider({
            Title = "Lag Intensity",
            Value = { Min = 100000, Max = 3000000, Default = LS.intensity },
            Step = 100000,
            Callback = function(v) LS.intensity = math.floor(tonumber(v) or 1000000) end,
        })
        LagSec:Input({
            Title = "Demon Rise Height",
            Placeholder = "100",
            Numeric = true,
            Callback = function(v) LS.height = tonumber(v) or LS.height end,
        })
        LagSec:Input({
            Title = "Demon Rise Speed",
            Placeholder = "80",
            Numeric = true,
            Callback = function(v) LS.speed = tonumber(v) or LS.speed end,
        })
        LagSec:Button({ Title = "Trigger Lag", Callback = trigger })
        LagSec:Keybind({
            Title = "Lag Switch Keybind",
            Flag = "Keybind_LagSwitch",
            Default = "",
            Mode = "Toggle",
            Callback = function() trigger() end,
        })
        local lagFloat
        LagSec:Toggle({
            Title = "Show Lag Button",
            Flag = "NeoLagSwitchFloat",
            Value = false,
            Callback = function(state)
                if state then
                    if getgenv().NeoFloat and getgenv().NeoFloat.Create then
                        lagFloat = getgenv().NeoFloat.Create({
                            Id = "LagSwitch", Title = "LAG", Mode = "action",
                            GetState = function() return false end,
                            SetState = function() trigger() end,
                        })
                    end
                else
                    if lagFloat then pcall(function() lagFloat:Destroy() end) lagFloat = nil end
                end
            end,
        })
        if getgenv().NeoAddFloatingLockToggle then
            pcall(function() getgenv().NeoAddFloatingLockToggle(LagSec, " Lock Lag Button", "LagSwitchFloatingLock", "LagSwitchFloating") end)
        end
    end)
    end)
end
end)
