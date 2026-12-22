-- agent Neo studio | Small improvements: movement/auto_trimp.lua
local TrimpState = {
  CurrentSpeed = 60.0,
  LastTick = tick(),
  LastIncrementTick = tick(),
  ActiveForce = nil,
  RenderConnection = nil,
  FloatingButtons = {},
  IsScriptActive = false,
  JoystickActive = false,
  JoystickDirection = Vector3.new(1, 0, 0),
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

  local start = tonumber(Config.StartSpeed) or 44.8
  local base = tonumber(Config.BaseSpeed) or 60
  TrimpState.CurrentSpeed = math.min(start, base)
  TrimpState.LastIncrementTick = tick()
end
local function ClearActiveForce()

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
    if joystickKnob then joystickKnob.Position = UDim2.new(0.5, -25, 0.5, -25) end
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
  if distance > maxDistance then delta = delta.Unit * maxDistance end
  joystickPosition = delta / maxDistance
  joystickKnob.Position = UDim2.new(0.5, delta.X - 25, 0.5, delta.Y - 25)
  if distance > 10 then
    TrimpState.JoystickActive = true
    local direction = Vector3.new(delta.X, 0, -delta.Y)
    if direction.Magnitude > 0 then TrimpState.JoystickDirection = direction.Unit end
  else
    TrimpState.JoystickActive = false
  end
end
local function GetWallAwareDirection(origin, desired)
  if not desired or desired.Magnitude <= 0 then return Vector3.zero end
  desired = Vector3.new(desired.X, 0, desired.Z)
  if desired.Magnitude <= 0 then return Vector3.zero end
  desired = desired.Unit
  local char = LP.Character
  if not char then return desired end
  local params = RaycastParams.new()
  params.FilterType = Enum.RaycastFilterType.Exclude
  params.FilterDescendantsInstances = { char }
  local lookHit = workspace:Raycast(origin + Vector3.new(0, 0.9, 0), desired * 3.5, params)
  if not lookHit then return desired end
  local normal = Vector3.new(lookHit.Normal.X, 0, lookHit.Normal.Z)
  if normal.Magnitude > 0.05 then
    normal = normal.Unit
    local slide = desired - normal * desired:Dot(normal)
    if slide.Magnitude > 0.15 then return slide.Unit end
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
  if moveDir.Magnitude > 0 then moveDir = moveDir.Unit end
  if Config.BackwardEnabled then moveDir = -moveDir end
  if Config.MovementMethod == "Wall-Aware" and root then moveDir = GetWallAwareDirection(root.Position, moveDir) end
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

    if TrimpState.CurrentSpeed < targetSpd then
      local step = ramp * deltaTime
      if Config.Mode == "Incremental" then step = step + (tonumber(Config.Acceleration) or 1.5) * deltaTime end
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
    if Config.Mode == "Joystick" then ToggleJoystick(true) end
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
  local targetSize =
    UDim2.new(originalSize.X.Scale, originalSize.X.Offset - 10, originalSize.Y.Scale, originalSize.Y.Offset - 5)
  local shrink = Services.Tween:Create(button, TweenInfo.new(0.05, Enum.EasingStyle.Sine), { Size = targetSize })
  local expand =
    Services.Tween:Create(button, TweenInfo.new(0.15, Enum.EasingStyle.Bounce), { Size = originalSize })
  shrink:Play()
  shrink.Completed:Wait()
  expand:Play()
end
local function MakeDraggableAndClickable(button, onClickCallback)
  local dragging = false
  local dragInput, dragStart, startPos
  local hasMoved = false
  button.InputBegan:Connect(function(input)
    if
      input.UserInputType == Enum.UserInputType.MouseButton1
      or input.UserInputType == Enum.UserInputType.Touch
    then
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
    if
      input.UserInputType == Enum.UserInputType.MouseMovement
      or input.UserInputType == Enum.UserInputType.Touch
    then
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
  local gui = getgenv().NeoFloat.Create({
    Id = fid,
    Title = title,
    GetState = function() return Config[configKey] == true end,
    SetState = function(st)
      Config[configKey] = st == true
      if not Config[configKey] then
        ClearActiveForce()
        ResetTrimpSpeed()
      end
      ToggleMainLoop(Config.ForwardEnabled or Config.BackwardEnabled)
      pcall(function()
        if _G.UpdateHubToggles then _G.UpdateHubToggles() end
      end)
    end,
  })
  TrimpState.FloatingButtons[configKey] = { Gui = gui }
  return gui
end
local MiscTab = nil

if getgenv().NeoLazyWait then
  getgenv().NeoLazyWait(0.12)
else
  task.wait(0.12)
end

if Tabs and Tabs.Misc then
  MiscTab = Tabs.Misc
elseif Window and Window.Tabs then
  for _, tab in pairs(Window.Tabs) do
    if tab and (tab.Title == "Misc" or tab.Title == "Miscellaneous") then
      MiscTab = tab
      break
    end
  end
end
if MiscTab then
  local Section = MiscTab:Section({ Title = "Auto Trimp", Side = "Left" })
  local ForwardToggle, BackwardToggle
  _G.UpdateHubToggles = function()
    pcall(function()
      if ForwardToggle then ForwardToggle:SetValue(Config.ForwardEnabled) end
      if BackwardToggle then BackwardToggle:SetValue(Config.BackwardEnabled) end
    end)
  end
  local function SyncFloatingUI()
    for key in pairs(TrimpState.FloatingButtons) do
      pcall(
        function()
          getgenv().NeoFloat.SetVisual(
            (key == "ForwardEnabled" and "TRIMP" or "BACK") .. "_AutoTrimpPro_GUI"
          )
        end
      )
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
    end,
  })
  BackwardToggle = Section:Toggle({
    Title = "Enable Back-hop",
    Value = Config.BackwardEnabled,
    Callback = function(state)
      Config.BackwardEnabled = state
      ResetTrimpSpeed()
      ToggleMainLoop(Config.ForwardEnabled or Config.BackwardEnabled)
      if SyncFloatingUI then SyncFloatingUI() end
    end,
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
        if Config.ForwardEnabled or Config.BackwardEnabled then ToggleJoystick(true) end
      else
        ToggleJoystick(false)
      end
    end,
  })
  Section:Dropdown({
    Title = "Movement Method",
    Values = { "Classic", "Wall-Aware" },
    Default = Config.MovementMethod or "Classic",
    Callback = function(value)
      Config.MovementMethod = value
      SavedAutoTrimpConfig.MovementMethod = value
      ResetTrimpSpeed()
    end,
  })
  Section:Input({
    Title = "Base Speed",
    Value = tostring(Config.BaseSpeed),
    Numeric = true,
    Callback = function(val)
      local n = tonumber(val)
      if n and n > 0 then
        Config.BaseSpeed = n
        ResetTrimpSpeed()
      end
    end,
  })
  Section:Input({
    Title = "Start Speed",
    Value = tostring(Config.StartSpeed),
    Numeric = true,
    Callback = function(val)
      local n = tonumber(val)
      if n and n > 0 then
        Config.StartSpeed = n
        ResetTrimpSpeed()
      end
    end,
  })
  Section:Input({
    Title = "Acceleration (Incremental Mode)",
    Value = tostring(Config.Acceleration),
    Numeric = true,
    Callback = function(val)
      local n = tonumber(val)
      if n and n > 0 then Config.Acceleration = n end
    end,
  })
  Section:Space()
  Section:Button({
    Title = "Reset Speed & Physics",
    Callback = function()
      ResetTrimpSpeed()
      ClearActiveForce()
    end,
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
    end,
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
    end,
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
      pcall(function()
        if _G.UpdateHubToggles then _G.UpdateHubToggles() end
      end)
    end,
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
      pcall(function()
        if _G.UpdateHubToggles then _G.UpdateHubToggles() end
      end)
    end,
  })
end
CreateJoystick()
SetupJoystickInput()
LP.CharacterAdded:Connect(function()
  task.wait(0.5)
  ClearActiveForce()
  if Config.ForwardEnabled or Config.BackwardEnabled then ResetTrimpSpeed() end
end)
local _trimpSpeedAcc = 0
local _trimpSpeedNextFind = 0
Services.Run.RenderStepped:Connect(function(dt)
  _trimpSpeedAcc = _trimpSpeedAcc + (dt or 0.016)
  if _trimpSpeedAcc < 0.1 then return end
  _trimpSpeedAcc = 0
  if not speedLabel or not speedLabel.Parent then
    local now = os.clock()
    if now < _trimpSpeedNextFind then return end
    _trimpSpeedNextFind = now + 1
  end
  UpdateEvadeSpeedometer()
end)
ToggleMainLoop(Config.ForwardEnabled or Config.BackwardEnabled)
print("AutoTrimp Pro v4.3 Loaded Successfully!")
pcall(function()
  if not LP then return end
