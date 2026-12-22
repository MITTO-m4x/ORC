-- agent Neo studio | General polish: fun/demon_mode.lua
-- agent Neo studio | Fix alignment: fun/demon_mode.lua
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

if getgenv().NeoLazyWait then
  getgenv().NeoLazyWait(0.12)
else
  task.wait(0.12)
end

print("[Demon Mode] Loaded successfully!")
end)
pcall(function()
