-- agent Neo studio | Fix edge case: movement/auto_jump_bhop.lua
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
    rayParams.FilterDescendantsInstances = { cachedChar }
  else
    cachedHum = nil
    cachedHrp = nil
  end
end
local function FastIsOnGround()
  if not (cachedHum and cachedHrp) then return false end
  local state = cachedHum:GetState()
  if
    state == Enum.HumanoidStateType.Running
    or state == Enum.HumanoidStateType.RunningNoPhysics
    or state == Enum.HumanoidStateType.Landed
  then
    return true
  end
  if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall then return false end
  local result = workspace:Raycast(cachedHrp.Position, Vector3.new(0, -3.8, 0), rayParams)
  return result ~= nil
end
local function IndexFrictionTables()

  local list, origFriction = {}, getgenv().NeoOrigFriction
  pcall(function()
    local b = require(
      game:GetService("ReplicatedStorage").Objects.Game.Character.Client.Movement.MoveStats.BaseStats
    )
    if type(b) == "table" and rawget(b, "Friction") ~= nil then
      if origFriction == nil then
        origFriction = b.Friction
        getgenv().NeoOrigFriction = origFriction
      end
      pcall(function()
        if setreadonly then setreadonly(b, false) end
      end)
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
  IndexFrictionTables()
  for i = 1, #frictionTables do
    local item = frictionTables[i]
    if item.obj then
      pcall(
        function()
          item.obj.Friction = (isActive and bhopMode == "Acceleration") and bhopAccelValue
            or item.original
        end
      )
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
  if bhopConnection then
    bhopConnection:Disconnect()
    bhopConnection = nil
  end
  bhopLoaded = true
  UpdateCharacterCache()
  IndexFrictionTables()
  ApplyBhopFriction()
  bhopConnection = RunService.Heartbeat:Connect(UpdateBhop)
end
local function StopBhop()
  if bhopConnection then
    bhopConnection:Disconnect()
    bhopConnection = nil
  end
  bhopLoaded = false
  bhopHoldActive = false
  ApplyBhopFriction()
end

local RotState = { dir = 1, ramp = 0, miss = 0, cfMode = false, origAutoRotate = nil, lastYaw = nil }
local function StartRotation()
  if not rotationEnabled then return end
  UpdateCharacterCache()
  if not cachedHrp or not cachedHum or cachedHum.Health <= 0 then return end
  if rotationConnection then
    rotationConnection:Disconnect()
    rotationConnection = nil
  end
  for _, v in ipairs(cachedHrp:GetChildren()) do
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
    if
      st == Enum.HumanoidStateType.Dead
      or st == Enum.HumanoidStateType.Physics
      or st == Enum.HumanoidStateType.PlatformStanding
      or st == Enum.HumanoidStateType.Seated
    then
      RotState.lastYaw = nil
      return
    end
    RotState.ramp = math.min(1, RotState.ramp + dt / 0.35)
    local w = spinSpeed * RotState.dir * RotState.ramp
    if hum.AutoRotate then hum.AutoRotate = false end
    if not RotState.cfMode then
      hrp.AssemblyAngularVelocity = Vector3.new(0, w, 0)
      local look = hrp.CFrame.LookVector
      local yaw = math.atan2(-look.X, -look.Z)
      if RotState.lastYaw and math.abs(w) > 1 and dt > 0 then
        local d = math.abs(math.atan2(math.sin(yaw - RotState.lastYaw), math.cos(yaw - RotState.lastYaw)))
        if d < math.abs(w) * dt * 0.25 then
          RotState.miss = RotState.miss + 1
        else
          RotState.miss = 0
        end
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
  if rotationConnection then
    rotationConnection:Disconnect()
    rotationConnection = nil
  end
  if cachedHrp then
    for _, v in ipairs(cachedHrp:GetChildren()) do
      if v.Name == "NeoSpinbot" then v:Destroy() end
    end
    cachedHrp.AssemblyAngularVelocity = Vector3.zero
  end
  if cachedHum then
    if RotState.origAutoRotate ~= nil then
      cachedHum.AutoRotate = RotState.origAutoRotate
    else
      cachedHum.AutoRotate = true
    end
  end
  RotState.origAutoRotate = nil
end
local function UpdateRotationState()
  if rotationEnabled then
    StartRotation()
  else
    StopRotation()
  end
end
local function CleanupMobileConnections()
  if mobileConnections.down then
    mobileConnections.down:Disconnect()
    mobileConnections.down = nil
  end
  if mobileConnections.up then
    mobileConnections.up:Disconnect()
    mobileConnections.up = nil
  end
end
local function SetupMobileJumpButton()
  CleanupMobileConnections()
  local playerGui = LP:FindFirstChild("PlayerGui")
  local touchGui = playerGui and playerGui:FindFirstChild("TouchGui")
  local jumpButton = touchGui
    and touchGui:FindFirstChild("TouchControlFrame")
    and touchGui.TouchControlFrame:FindFirstChild("JumpButton")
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
  return getgenv().NeoFloat.Create({
    Id = "Bhop",
    Title = "BHOP",
    GetState = function() return autoJumpEnabled == true end,
    SetState = function(ns)
      autoJumpEnabled = ns == true
      if ns then
        if StartBhop then pcall(StartBhop) end
        if SetupMobileJumpButton then pcall(SetupMobileJumpButton) end
      else
        if StopBhop then pcall(StopBhop) end
        bhopHoldActive = false
      end
    end,
    SyncToggle = getgenv().BunnyHopToggle,
  })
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
  if rotationEnabled then UpdateRotationState() end
end)

if getgenv().NeoLazyWait then
  getgenv().NeoLazyWait(0.12)
else
  task.wait(0.12)
end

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
  end,
})
RotationSection:Slider({
  Title = "Rotation Speed",
  Value = { Min = 10, Max = 150, Default = 40 },
  Step = 1,
  Callback = function(value)
    spinSpeed = value
    if spinObj then spinObj.AngularVelocity = Vector3.new(0, spinSpeed, 0) end
  end,
})

RotationSection:Toggle({
  Title = "Reverse Direction",
  Value = false,
  Callback = function(state) RotState.dir = state and -1 or 1 end,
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
  Callback = function(value) autoJumpType = value end,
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
  end,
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
  end,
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
  end,
})
AutoJumpSection:Slider({
  Title = "Jump Power",
  Value = { Min = 30, Max = 150, Default = 30 },
  Step = 1,
  Callback = function(value)
    jumpPower = value
    if cachedHum then cachedHum.JumpPower = value end
  end,
})
AutoJumpSection:Dropdown({
  Title = "Bhop Mode",
  Flag = "BhopModeDropdown",
  Values = { "Acceleration", "No Acceleration" },
  Default = "Acceleration",
  Callback = function(value)
    bhopMode = value
    if autoJumpEnabled or bhopHoldEnabled then ApplyBhopFriction() end
  end,
})
AutoJumpSection:Slider({
  Title = "Bhop Acceleration",
  Flag = "BhopAccelSlider",
  Value = { Min = -10, Max = -0.1, Default = -0.5 },
  Step = 0.1,
  Callback = function(value)
    bhopAccelValue = value
    if (autoJumpEnabled or bhopHoldEnabled) and bhopMode == "Acceleration" then ApplyBhopFriction() end
  end,
})
AutoJumpSection:Slider({
  Title = "Jump Cooldown (Seconds)",
  Flag = "JumpCooldownSlider",
  Value = { Min = 0.05, Max = 0.5, Default = 0.25 },
  Step = 0.01,
  Callback = function(value) jumpCooldown = value end,
})
UpdateCharacterCache()
print(" [Optimized Auto Jump Engine] Loaded cleanly and error-free!")
end)
getgenv().NeoAutoJumpReady = true
pcall(function()

  getgenv().NeoWaitFlag("NeoSlideSecsReady", 10)
  local RampBoostSection = MiscTab:Section({
    Title = "Ramp Boost",
    Side = "Right",
    Collapsed = false,
  })
