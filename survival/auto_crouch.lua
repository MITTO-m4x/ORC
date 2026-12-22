-- agent Neo studio | General fixes: survival/auto_crouch.lua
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
    if AutoCrouchToggle and AutoCrouchToggle.SetValue then AutoCrouchToggle:SetValue(AutoCrouchEnabled) end
  end)
end
local function CreateFloatingButton()
  if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
  if FloatingGui then pcall(function() FloatingGui:Destroy() end) end
  FloatingGui = getgenv().NeoFloat.Create({
    Id = "AutoCrouch",
    Title = "AUTO CROUCH",
    GetState = function() return AutoCrouchEnabled end,
    SetState = function(st) SetAutoCrouch(st) end,
    SyncToggle = AutoCrouchToggle,
  })
  return FloatingGui
end

if getgenv().NeoLazyWait then
  getgenv().NeoLazyWait(0.12)
else
  task.wait(0.12)
end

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
  end,
})
AddFloatingLockToggle(
  AutoCrouchSection,
  " Lock Auto Crouch Floating Button",
  "AutoCrouchFloatingLock",
  "AutoCrouchFloating"
)
AutoCrouchSection:Input({
  Title = "Crouch Delay",
  Flag = "AutoCrouchDelay",
  Placeholder = "0 = Max Speed",
  Default = "0",
  Numeric = true,
  Callback = function(value)
    local number = tonumber(value)
    if number and number >= 0 then CrouchDelay = number end
  end,
})
AutoCrouchSection:Toggle({
  Title = "Show Floating Button",
  Flag = "AutoCrouchFloating",
  Value = false,
  Callback = function(state)
    if state then
      CreateFloatingButton()
    else
      if FloatingGui then pcall(function() FloatingGui:Destroy() end) end
      FloatingGui = nil
      FloatingContainer = nil
      FloatingLabel = nil
      FloatingStroke = nil
    end
  end,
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
    if state and not lastState then StartAutoCrouch() end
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
  CoreGui = game:GetService("CoreGui"),
}
local LP = Services.Players.LocalPlayer
local Camera = workspace.CurrentCamera
