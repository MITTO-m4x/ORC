-- agent Neo studio | Update modules: movement/gravity.lua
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
    if btn then btn.Text = gravityEnabled and "GRAVITY: ON" or "GRAVITY: OFF" end
  end
end
local function CreateGravityFloatingButton()
  if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
  return getgenv().NeoFloat.Create({
    Id = "Gravity",
    Title = "GRAVITY",
    GetState = function() return gravityEnabled == true end,
    SetState = function(ns)
      gravityEnabled = ns == true
      pcall(function() workspace.Gravity = ns and gravityValue or 196.2 end)
    end,
    SyncToggle = GravityToggle,
  })
end
if not Tabs or not Tabs.Misc then return end

if getgenv().NeoLazyWait then
  getgenv().NeoLazyWait(0.12)
else
  task.wait(0.12)
end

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
  end,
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
  end,
})
AddFloatingLockToggle(
  GravitySection,
  " Lock Gravity Floating Button",
  "GravityFloatingLock",
  "GravityFloatingButton"
)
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
  end,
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
  end,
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
