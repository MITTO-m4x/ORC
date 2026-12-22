-- agent Neo studio | Improve UX: movement/fly.lua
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
  if humanoid then humanoid.PlatformStand = false end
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
  if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then direction = direction - Vector3.new(0, 1, 0) end
  local speed = featureStates.FlySpeed or 50
  bodyVelocity.Velocity = direction.Magnitude > 0 and direction.Unit * (speed * 2) or Vector3.new(0, 0, 0)
  bodyGyro.CFrame = cameraCFrame
end
local FlyToggle
local function CreateFlyFloatingButton()
  if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
  return getgenv().NeoFloat.Create({
    Id = "Fly",
    Title = "FLY",
    GetState = function() return flying == true end,
    SetState = function(ns)
      if ns then
        if startFlying then pcall(startFlying) end
        if not flyLoop then
          flyLoop = RunService.RenderStepped:Connect(function()
            if updateFly then updateFly() end
          end)
        end
      else
        if stopFlying then pcall(stopFlying) end
        if flyLoop then
          pcall(function() flyLoop:Disconnect() end)
          flyLoop = nil
        end
      end
      flying = ns == true
    end,
    SyncToggle = FlyToggle,
  })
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
        if flying == false then startFlying() end
      end)
      character = LocalPlayer.Character
      if character then
        humanoid = character:FindFirstChild("Humanoid")
        rootPart = character:FindFirstChild("HumanoidRootPart")
      end
      startFlying()
      if not flyLoop then flyLoop = RunService.RenderStepped:Connect(function() updateFly() end) end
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
    if value and tonumber(value) then featureStates.FlySpeed = tonumber(value) end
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
        Duration = 2,
      })
    else
      if flyFloatingGui then
        pcall(function() flyFloatingGui:Destroy() end)
        flyFloatingGui = nil
      end
      WindUI:Notify({
        Title = "Fly Button",
        Content = "Floating button hidden",
        Duration = 2,
      })
    end
  end,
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
      if not flyLoop then flyLoop = RunService.RenderStepped:Connect(updateFly) end
    else
      stopFlying()
      if flyLoop then
        flyLoop:Disconnect()
        flyLoop = nil
      end
    end
    flying = newState
    if FlyToggle then FlyToggle:SetValue(flying) end
  end,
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
    if not flyLoop then flyLoop = RunService.RenderStepped:Connect(function() updateFly() end) end
  end
end)

print("[Fly Floating Button] Loaded!")
if getgenv().NeoLazyWait then
  getgenv().NeoLazyWait(0.15)
else
  task.wait(0.15)
end

if getgenv().NeoLazyWait then
  getgenv().NeoLazyWait(0.2)
else
  task.wait(0.2)
end
