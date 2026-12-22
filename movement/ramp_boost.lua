-- agent Neo studio | Performance tune: movement/ramp_boost.lua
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
  Params.FilterDescendantsInstances = { char, RampRayPart }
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
    if currentHum.UseJumpPower then UpVelocity = math.min(RampSettings.UpwardBoost, currentHum.JumpPower) end
    local ForwardVelocity = currentRoot.CFrame.LookVector * RampSettings.ForwardImpulse
    currentRoot.AssemblyLinearVelocity = Vector3.new(ForwardVelocity.X, UpVelocity, ForwardVelocity.Z)
    task.delay(0.3, function() RampProcessing = false end)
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
  return getgenv().NeoFloat.Create({
    Id = "RampBoost",
    Title = "RAMP BOOST",
    GetState = function() return RampSettings and RampSettings.Enabled == true end,
    SetState = function(ns)
      if not RampSettings then return end
      RampSettings.Enabled = ns == true
      if ns then
        if StartRampBoost then pcall(StartRampBoost) end
      else
        if StopRampBoost then pcall(StopRampBoost) end
      end
    end,
  })
end
RampBoostSection:Divider({ Title = "Ramp Physics" })
RampToggle = RampBoostSection:Toggle({
  Title = "Delayed Ramp Boost",
  Flag = "RampBoost_Toggle",
  Value = false,
  Callback = function(state)
    RampSettings.Enabled = state
    if state then
      StartRampBoost()
    else
      StopRampBoost()
    end
  end,
})
AddFloatingLockToggle(
  RampBoostSection,
  " Lock Ramp Boost Floating Button",
  "RampBoostFloatingLock",
  "RampBoostFloatingButton"
)
RampBoostSection:Slider({
  Title = "Upward Boost",
  Flag = "RampBoost_Upward",
  Min = 10,
  Max = 150,
  Default = RampSettings.UpwardBoost,
  Step = 5,
  Callback = function(value) RampSettings.UpwardBoost = tonumber(value) or RampSettings.UpwardBoost end,
})
RampBoostSection:Slider({
  Title = "Forward Impulse",
  Flag = "RampBoost_Forward",
  Min = 0,
  Max = 100,
  Default = RampSettings.ForwardImpulse,
  Step = 5,
  Callback = function(value) RampSettings.ForwardImpulse = tonumber(value) or RampSettings.ForwardImpulse end,
})
RampBoostSection:Slider({
  Title = "Ray Distance",
  Flag = "RampBoost_RayDistance",
  Min = 2,
  Max = 15,
  Default = RampSettings.RayDistance,
  Step = 1,
  Callback = function(value) RampSettings.RayDistance = tonumber(value) or RampSettings.RayDistance end,
})
RampBoostSection:Slider({
  Title = "Minimum Slope Angle",
  Flag = "RampBoost_MinAngle",
  Min = 5,
  Max = 60,
  Default = RampSettings.MinSlopeAngle,
  Step = 1,
  Callback = function(value) RampSettings.MinSlopeAngle = tonumber(value) or RampSettings.MinSlopeAngle end,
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
    if newState then
      StartRampBoost()
    else
      StopRampBoost()
    end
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

  if getgenv().NeoLazyWait then
    getgenv().NeoLazyWait(0.12)
  else
    task.wait(0.12)
  end
