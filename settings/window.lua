-- agent Neo studio | Update version: settings/window.lua
local WinSec = SettingsTab:Section({ Title = "Window", Side = "Left", Collapsed = false })
H.toggleKey = WinSec:Dropdown({
  Title = "Toggle UI Key",
  Values = KEYS,
  Value = State.toggleKey,
  Callback = function(v)
    if syncing then return end
    State.toggleKey = v
    local kc = Enum.KeyCode[v]
    if kc then winOrWarn("Toggle key", "SetToggleKey", kc) end
    save()
  end,
})
reg("toggleKey", H.toggleKey)
H.winSize = WinSec:Dropdown({
  Title = "Window Size",
  Values = SIZE_ORDER,
  Value = State.winSize,
  Callback = function(v)
    if syncing then return end
    State.winSize = v
    if SIZES[v] then winOrWarn("Window Size", "SetSize", SIZES[v]) end
    save()
  end,
})
reg("winSize", H.winSize)
H.uiScale = WinSec:Slider({
  Title = "UI Scale",
  Value = { Min = 0.6, Max = 1.5, Default = State.uiScale },
  Step = 0.05,
  Callback = function(v)
    if syncing then return end
    State.uiScale = tonumber(v) or 1
    debounced("uiScale", 0.25, function()
      winOrWarn("UI Scale", "SetUIScale", State.uiScale)
      save()
    end)
  end,
})
reg("uiScale", H.uiScale)
H.showOpen = WinSec:Toggle({
  Title = "Show Open Button",
  Value = State.showOpen,
  Callback = function(v)
    if syncing then return end
    State.showOpen = v
    applyOpenButton(currentPalette().accent)
    save()
  end,
})
reg("showOpen", H.showOpen)
H.openBtnFollow = WinSec:Toggle({
  Title = "Open Button Follows Theme",
  Value = State.openBtnFollow,
  Callback = function(v)
    if syncing then return end
    State.openBtnFollow = v
    if v then applyOpenButton(currentPalette().accent) end
    save()
  end,
})
reg("openBtnFollow", H.openBtnFollow)
H.chatScale = WinSec:Slider({
  Title = "Chat Scale",
  Value = { Min = 0.75, Max = 1.45, Default = State.chatScale },
  Step = 0.01,
  Callback = function(v)
    if syncing then return end
    State.chatScale = tonumber(v) or 1
    applyChatScale()
    save()
  end,
})
reg("chatScale", H.chatScale)
