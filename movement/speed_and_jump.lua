-- agent Neo studio | Update assets: movement/speed_and_jump.lua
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

      Tabs.Misc = Window:Tab({ Title = "Misc", Icon = "box", Locked = false })
    end
    getgenv().Tabs = Tabs
    local MiscTab = Tabs.Misc
    if getgenv().NeoLazyWait then
      getgenv().NeoLazyWait(0.15)
    else
      task.wait(0.15)
    end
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

        local ok, ms = pcall(
          function()
            return require(game:GetService("ReplicatedStorage").Objects.Game.Character.Client.Movement.MoveStats)
          end
        )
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
            if type(oldSpeedChange) == "function" then return oldSpeedChange(self, state, value) end
            return nil
          end)
        end)
        if ok and type(oldSpeedChange) == "function" then speedHooked = true end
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
        if jumpConn then
          pcall(function() jumpConn:Disconnect() end)
          jumpConn = nil
        end
        if not on then return end
        jumpConn = RunService.Heartbeat:Connect(function()
          if not PlayerCfg.jumpOn then return end
          local h = getHum()
          if h then pcall(function()
            h.UseJumpPower = true
            h.JumpPower = PlayerCfg.jumpPower
          end) end
        end)
      end
      local function setMultiJump(on)
        PlayerCfg.multiJumpOn = on
        if multiConn then
          pcall(function() multiConn:Disconnect() end)
          multiConn = nil
        end
        if not on then return end
        multiConn = UserInputService.JumpRequest:Connect(function()
          if not PlayerCfg.multiJumpOn then return end
          local h = getHum()
          if h then pcall(function() h:ChangeState(Enum.HumanoidStateType.Jumping) end) end
        end)
      end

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
        end,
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
        end,
      })
      sec:Toggle({
        Title = "Jump Power",
        Value = false,
        Callback = function(state) setJump(state) end,
      })
      sec:Input({
        Title = "Jump Power Value",
        Placeholder = "e.g. 30",
        Value = "30",
        Callback = function(v) PlayerCfg.jumpPower = tonumber(v) or PlayerCfg.jumpPower end,
      })
      sec:Toggle({
        Title = "Multi Jump",
        Value = false,
        Callback = function(state) setMultiJump(state) end,
      })

      local layerJumpOn = false
      local layerJumpCount = 3
      local layerJumpsInstance, originalJumpCap = nil, nil
      local layerJumpsRespawned = false
      local function FindMoveStatsInstance()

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
            if not originalJumpCap then originalJumpCap = (ms.JumpCap ~= layerJumpCount) and ms.JumpCap or 1 end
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
        end,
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

    local function IsFloatingLocked(guiOrName)
      if type(guiOrName) == "string" then return FloatingButtonLocks[guiOrName] == true end
      if typeof(guiOrName) == "Instance" then
        local logical = guiOrName:GetAttribute("NeoLogicalKey")
        if logical and FloatingButtonLocks[logical] == true then return true end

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

    do
      getgenv().NEO_FLOAT_URL = getgenv().NEO_FLOAT_URL
        or "https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/refs/heads/main/EVADE/scr/ui/NeoFloat.lua"
      local loading = false
      local function loadFloat()
        if getgenv().NeoFloatReady then return true end
        if loading then
          local t0 = os.clock()
          while loading and os.clock() - t0 < 20 do
            task.wait(0.05)
          end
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
              W:Notify({
                Title = "Floating buttons",
                Content = "Could not load NeoFloat.lua - check NEO_FLOAT_URL",
                Duration = 5,
              })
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

      stub.Destroy = function(...)
        if getgenv().NeoFloatReady and not getgenv().NeoFloat.IsStub then return getgenv().NeoFloat.Destroy(...) end
      end
      stub.SetVisual = function(...)
        if getgenv().NeoFloatReady and not getgenv().NeoFloat.IsStub then return getgenv().NeoFloat.SetVisual(...) end
      end
      stub.Get = function(...)
        if getgenv().NeoFloatReady and not getgenv().NeoFloat.IsStub then return getgenv().NeoFloat.Get(...) end
      end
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
        Callback = function(state) SetFloatingButtonLock(guiName, state) end,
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
