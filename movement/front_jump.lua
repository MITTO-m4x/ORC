-- agent Neo studio | Fix visual bug: movement/front_jump.lua
local FrontJumpConfig = getgenv().NeoFrontJumpConfig
  or {
    Enabled = false,
    Speed = 60,
    JumpPower = 30,
    JumpCooldown = 0.25,
    MovementMethod = "Classic",
    ButtonEnabled = false,
  }
FrontJumpConfig.Enabled = FrontJumpConfig.Enabled == true
FrontJumpConfig.Speed = tonumber(FrontJumpConfig.Speed) or 60
FrontJumpConfig.JumpPower = 30
FrontJumpConfig.Unlimited = FrontJumpConfig.Unlimited == true
FrontJumpConfig.JumpCooldown = tonumber(FrontJumpConfig.JumpCooldown) or 0.25
do
  local m = FrontJumpConfig.MovementMethod
  if m == "Gradual" or m == "Gradual Wall-Aware" then m = "Incremental" end
  if m ~= "Classic" and m ~= "Wall-Aware" and m ~= "Incremental" then m = "Classic" end
  FrontJumpConfig.MovementMethod = m
end
FrontJumpConfig.GradStart = tonumber(FrontJumpConfig.GradStart) or 40
FrontJumpConfig.GradAccel = tonumber(FrontJumpConfig.GradAccel) or 30
FrontJumpConfig.ButtonEnabled = FrontJumpConfig.ButtonEnabled == true

if FrontJumpConfig.RampEnabled == nil then FrontJumpConfig.RampEnabled = true end
FrontJumpConfig.BaseSpeed = tonumber(FrontJumpConfig.BaseSpeed) or 1500
FrontJumpConfig.MaxSpeed = tonumber(FrontJumpConfig.MaxSpeed) or 2400
FrontJumpConfig.RampGain = tonumber(FrontJumpConfig.RampGain) or 300
if FrontJumpConfig.SmartControl == nil then FrontJumpConfig.SmartControl = false end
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

    if FrontJumpSetGameStat("Speed", nil) then
      FrontJumpState.Applied = nil
      FrontJumpState.Touched = false
    else
      task.spawn(function()
        for _ = 1, 12 do
          task.wait(0.25)
          if FrontJumpConfig.Enabled and FrontJumpConfig.RampEnabled then return end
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

local fjCharService = nil
local function FrontJumpGetState()
  if not fjCharService then
    local ok, svc = pcall(function() return NeoCharService() end)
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

    FrontJumpState.MovingFor = 0
    FrontJumpState.StuckFor = 0
    FrontJumpState.Speed = base
  else
    FrontJumpState.MovingFor = FrontJumpState.MovingFor + dt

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
  if Character then RayParams.FilterDescendantsInstances = {
    Character,
  } end
end
local function FrontJumpIsOnGround()
  local Character = LP.Character
  if not Character then return false end
  local Root = Character:FindFirstChild("HumanoidRootPart")
  local Humanoid = Character:FindFirstChildOfClass("Humanoid")
  if not Root or not Humanoid then return false end

  local floorHit = workspace:Raycast(Root.Position, Vector3.new(0, -3.8, 0), RayParams)
  if floorHit then
    local vy = Root.AssemblyLinearVelocity.Y
    if vy < 6 and vy > -14 then return true end
  end
  local State = Humanoid:GetState()
  if
    State == Enum.HumanoidStateType.Running
    or State == Enum.HumanoidStateType.RunningNoPhysics
    or State == Enum.HumanoidStateType.Landed
  then
    return true
  end
  if State == Enum.HumanoidStateType.Jumping or State == Enum.HumanoidStateType.Freefall then return false end
  local Result = workspace:Raycast(Root.Position, Vector3.new(0, -3.8, 0), RayParams)
  return Result ~= nil
end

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
  if not string.find(tostring(FrontJumpConfig.MovementMethod), "Wall-Aware", 1, true) then return Direction end
  local params = RaycastParams.new()
  params.FilterType = Enum.RaycastFilterType.Exclude
  params.FilterDescendantsInstances = { LP.Character }
  local hit = workspace:Raycast(Root.Position + Vector3.new(0, 0.9, 0), Direction * 3.5, params)
  if not hit then return Direction end
  local normal = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
  if normal.Magnitude <= 0.05 then return Direction end
  normal = normal.Unit
  local slide = Direction - normal * Direction:Dot(normal)
  if slide.Magnitude > 0.15 then return slide.Unit end
  local tangent = Vector3.new(-normal.Z, 0, normal.X)
  local right = workspace:Raycast(Root.Position + Vector3.new(0, 0.9, 0), tangent * 2.5, params)
  local left = workspace:Raycast(Root.Position + Vector3.new(0, 0.9, 0), -tangent * 2.5, params)
  if not right then return tangent.Unit end
  if not left then return (-tangent).Unit end
  return Direction
end

local FJGrad = { Current = nil, LastTick = 0, Stuck = 0 }
local function FJIsGradual()
  return FrontJumpConfig.Unlimited == true or tostring(FrontJumpConfig.MovementMethod) == "Incremental"
end

local function FJPushSpeed(Root, Direction)
  if not FJIsGradual() then return FrontJumpConfig.Speed end
  local now = tick()
  local dt = math.clamp(now - FJGrad.LastTick, 0, 0.1)
  FJGrad.LastTick = now
  local start = tonumber(FrontJumpConfig.GradStart) or 40
  local maxS = FrontJumpConfig.Unlimited and 100000 or math.max(start, tonumber(FrontJumpConfig.Speed) or 60)
  if FJGrad.Current == nil then FJGrad.Current = start end
  local blocked = false
  if Direction then blocked = workspace:Raycast(Root.Position, Direction * 3, RayParams) ~= nil end
  if blocked then
    FJGrad.Stuck = FJGrad.Stuck + dt
  else
    FJGrad.Stuck = 0
  end
  if FJGrad.Stuck > 0.3 then
    FJGrad.Current = start
    FJGrad.Stuck = 0
  else
    FJGrad.Current = math.min(maxS, FJGrad.Current + (tonumber(FrontJumpConfig.GradAccel) or 30) * dt)
  end
  return FJGrad.Current
end
local function FJGradReset()
  FJGrad.Current = nil
  FJGrad.Stuck = 0
end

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
  if not FrontJumpConfig.Enabled then return end
  local Character = LP.Character
  if not Character then return end
  local Root = Character:FindFirstChild("HumanoidRootPart")
  local Humanoid = Character:FindFirstChildOfClass("Humanoid")
  if not Root or not Humanoid or Humanoid.Health <= 0 then return end
  pcall(FrontJumpRampStep, Root, Humanoid, dt)
  local fjSt = FrontJumpGetState()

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
      end,
    }
  else
    if FrontJumpState.RenderConnection then
      FrontJumpState.RenderConnection:Disconnect()
      FrontJumpState.RenderConnection = nil
    end
    pcall(FrontJumpResetSpeed, true)
    local Character = LP.Character
    if Character then
      local Root = Character:FindFirstChild("HumanoidRootPart")
      if Root then
        local Velocity = Root:FindFirstChild("FrontJumpVelocity")
        if Velocity then Velocity:Destroy() end
      end
    end
  end
end
local function CreateFrontJumpFloatingButton()
  if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
  return getgenv().NeoFloat.Create({
    Id = "FrontJump",
    Title = "FRONT JUMP",
    GetState = function() return FrontJumpConfig and FrontJumpConfig.Enabled == true end,
    SetState = function(ns)
      FrontJumpConfig.Enabled = ns == true
      getgenv().NeoFrontJumpConfig = FrontJumpConfig
      if ToggleFrontJump then pcall(ToggleFrontJump, ns) end
    end,
    SyncToggle = getgenv().NeoFrontJumpToggle,
  })
end
LP.CharacterAdded:Connect(function()
  task.wait(0.5)
  UpdateFrontJumpCharacterCache()
  if FrontJumpConfig.Enabled then ToggleFrontJump(true) end
end)
if not Tabs or not Tabs.Misc then
  warn("[Front Jump] Misc tab not found")
  return
end

if getgenv().NeoLazyWait then
  getgenv().NeoLazyWait(0.12)
else
  task.wait(0.12)
end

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
        Content = state and "Enabled" or "Disabled",
        Duration = 2,
      })
    end
  end,
})
FrontJumpSection:Toggle({
  Title = "Front Jump Button",
  Flag = "FrontJumpButton",
  Value = false,
  Callback = function(state)
    FrontJumpConfig.ButtonEnabled = state == true
    getgenv().NeoFrontJumpConfig = FrontJumpConfig
    if state then
      CreateFrontJumpFloatingButton()
      pcall(function() getgenv().NeoFloat.Bind("FrontJump", getgenv().NeoFrontJumpToggle) end)
    else
      if getgenv().NeoFloat and getgenv().NeoFloat.Destroy then getgenv().NeoFloat.Destroy("FrontJump") end
    end
  end,
})
AddFloatingLockToggle(
  FrontJumpSection,
  " Lock Front Jump Floating Button",
  "FrontJumpFloatingLock",
  "FrontJumpFloatingButton"
)
FrontJumpSection:Dropdown({
  Title = "Movement Method",
  Values = { "Classic", "Wall-Aware", "Incremental" },
  Default = FrontJumpConfig.MovementMethod or "Classic",
  Callback = function(value)
    FrontJumpConfig.MovementMethod = value
    getgenv().NeoFrontJumpConfig = FrontJumpConfig
  end,
})
FrontJumpSection:Slider({
  Title = "Front Jump Speed",
  Flag = "FrontJumpSpeed",
  Value = {
    Min = 10,
    Max = 150,
    Default = FrontJumpConfig.Speed,
  },
  Step = 1,
  Callback = function(value)
    FrontJumpConfig.Speed = tonumber(value) or FrontJumpConfig.Speed
    getgenv().NeoFrontJumpConfig = FrontJumpConfig
  end,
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
  end,
})
FrontJumpSection:Slider({
  Title = "Incremental Acceleration (per second)",
  Flag = "FrontJumpGradAccel",
  Value = { Min = 5, Max = 300, Default = FrontJumpConfig.GradAccel },
  Step = 5,
  Callback = function(value)
    FrontJumpConfig.GradAccel = tonumber(value) or FrontJumpConfig.GradAccel
    getgenv().NeoFrontJumpConfig = FrontJumpConfig
  end,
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
  end,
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
  end,
})
FrontJumpSection:Slider({
  Title = "Front Jump Cooldown",
  Flag = "FrontJumpCooldown",
  Value = {
    Min = 0.05,
    Max = 1,
    Default = FrontJumpConfig.JumpCooldown,
  },
  Step = 0.01,
  Callback = function(value)
    FrontJumpConfig.JumpCooldown = tonumber(value) or FrontJumpConfig.JumpCooldown
    getgenv().NeoFrontJumpConfig = FrontJumpConfig
  end,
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
  end,
})
FrontJumpSection:Slider({
  Title = "Base Speed",
  Flag = "FrontJumpBaseSpeed",
  Value = { Min = 800, Max = 3000, Default = FrontJumpConfig.BaseSpeed },
  Step = 50,
  Callback = function(value)
    FrontJumpConfig.BaseSpeed = tonumber(value) or FrontJumpConfig.BaseSpeed
    getgenv().NeoFrontJumpConfig = FrontJumpConfig
  end,
})
FrontJumpSection:Slider({
  Title = "Max Speed",
  Flag = "FrontJumpMaxSpeed",
  Value = { Min = 1000, Max = 5000, Default = FrontJumpConfig.MaxSpeed },
  Step = 50,
  Callback = function(value)
    FrontJumpConfig.MaxSpeed = tonumber(value) or FrontJumpConfig.MaxSpeed
    getgenv().NeoFrontJumpConfig = FrontJumpConfig
  end,
})
FrontJumpSection:Toggle({
  Title = "Unlimited Speed (no max)",
  Flag = "FrontJumpUnlimited",
  Value = FrontJumpConfig.Unlimited,
  Callback = function(state)
    FrontJumpConfig.Unlimited = state == true
    getgenv().NeoFrontJumpConfig = FrontJumpConfig
  end,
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
  end,
})
FrontJumpSection:Toggle({
  Title = "Normal Speed on Wall Moves",
  Flag = "FrontJumpSmartControl",
  Value = FrontJumpConfig.SmartControl,
  Callback = function(state)
    FrontJumpConfig.SmartControl = state == true
    getgenv().NeoFrontJumpConfig = FrontJumpConfig
  end,
})
UpdateFrontJumpCharacterCache()
print(" [Front Jump] WindUI Loaded Successfully")
end)
pcall(function()
  if not Tabs or not Tabs.Misc then return end
