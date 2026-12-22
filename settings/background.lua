-- agent Neo studio | Improve accuracy: settings/background.lua
local BgSec = SettingsTab:Section({ Title = "Background", Side = "Left", Collapsed = false })
H.bgPreset = BgSec:Dropdown({
  Title = "Background",
  Values = BG_ORDER,
  Value = State.bgPreset,
  Callback = function(v)
    if syncing then return end
    State.bgPreset = v
    applyBackground()
    save()
  end,
})
reg("bgPreset", H.bgPreset)
BgSec:Input({
  Title = "Image URL / rbxassetid",
  Placeholder = "https://... or rbxassetid://123 or just 123",
  ClearTextOnFocus = false,
  Callback = function(text)
    if syncing then return end
    text = normalizeUrl(text)
    if text == "" then return end
    State.bgUrl = text
    State.bgPreset = "Custom URL / rbxassetid"
    setCtl(H.bgPreset, State.bgPreset, { "Select", "SetValue", "Set" })
    applyBackground()
    save()
    notify("Background", "Custom background applied")
  end,
})
H.bgT = BgSec:Slider({
  Title = "Image Transparency (0 = full image)",
  Value = { Min = 0, Max = 1, Default = State.bgT },
  Step = 0.01,
  Callback = function(v)
    if syncing then return end
    State.bgT = tonumber(v) or 0.55
    debounced("bgT", 0.2, function()
      applyBackground()
      save()
    end)
  end,
})
reg("bgT", H.bgT)
H.glass = BgSec:Toggle({
  Title = "Glass Mode",
  Value = State.glass,
  Callback = function(v)
    if syncing then return end
    State.glass = v
    applyGlass()
    save()
  end,
})
reg("glass", H.glass)
H.glassT = BgSec:Slider({
  Title = "Glass Transparency",
  Value = { Min = 0, Max = 1, Default = State.glassT },
  Step = 0.01,
  Callback = function(v)
    if syncing then return end
    State.glassT = tonumber(v) or 0.78
    debounced("glassT", 0.2, function()
      applyGlass()
      save()
    end)
  end,
})
reg("glassT", H.glassT)
H.winTransparent = BgSec:Toggle({
  Title = "Window Transparency",
  Value = State.winTransparent,
  Callback = function(v)
    if syncing then return end
    State.winTransparent = v
    winOrWarn("Window Transparency", "ToggleTransparency", v)
    save()
  end,
})
reg("winTransparent", H.winTransparent)
BgSec:Button({
  Title = "Re-apply Background",
  Callback = function()
    applyBackground()
    notify("Background", "Re-applied")
  end,
})
