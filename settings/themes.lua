-- agent Neo studio | Improve speed: settings/themes.lua
local ThemeSec = SettingsTab:Section({ Title = "Themes", Side = "Left", Collapsed = false })
ThemeSec:Paragraph({
  Title = string.format("%d themes", #themeVals),
  Desc = "Every theme repaints the whole window, buttons, toggles, sliders and dialogs.",
})
H.theme = ThemeSec:Dropdown({
  Title = "Theme",
  Values = themeVals,
  Value = State.theme,
  SearchBarEnabled = true,
  Callback = function(v)
    if syncing then return end
    applyTheme(v)
  end,
})
reg("theme", H.theme)
ThemeSec:Button({
  Title = "Random Theme",
  Callback = function()
    local n = THEMES[math.random(1, #THEMES)]
    applyTheme(n)
    setCtl(H.theme, n, { "Select", "SetValue", "Set" })
  end,
})
H.autoCycle = ThemeSec:Toggle({
  Title = "Auto Cycle Themes",
  Value = State.autoCycle,
  Callback = function(v)
    if syncing then return end
    State.autoCycle = v
    save()
  end,
})
reg("autoCycle", H.autoCycle)
H.cycleSec = ThemeSec:Slider({
  Title = "Cycle Every (sec)",
  Value = { Min = 5, Max = 120, Default = State.cycleSec },
  Step = 1,
  Callback = function(v)
    if syncing then return end
    State.cycleSec = tonumber(v) or 20
    save()
  end,
})
reg("cycleSec", H.cycleSec)
H.rainbow = ThemeSec:Toggle({
  Title = "Rainbow Accent",
  Value = State.rainbow,
  Callback = function(v)
    if syncing then return end
    State.rainbow = v
    if not v then applyTheme(State.theme, true) end
    save()
  end,
})
reg("rainbow", H.rainbow)
H.rainbowSpeed = ThemeSec:Slider({
  Title = "Rainbow Speed",
  Value = { Min = 0.1, Max = 2, Default = State.rainbowSpeed },
  Step = 0.05,
  Callback = function(v)
    if syncing then return end
    State.rainbowSpeed = tonumber(v) or 0.4
    save()
  end,
})
reg("rainbowSpeed", H.rainbowSpeed)
H.elemT = ThemeSec:Slider({
  Title = "Element Opacity (lower = more solid)",
  Value = { Min = 0, Max = 0.9, Default = State.elemT },
  Step = 0.01,
  Callback = function(v)
    if syncing then return end
    State.elemT = tonumber(v) or 0.12
    debounced("elemT", 0.25, function()
      applyTheme(State.theme, true)
      save()
    end)
  end,
})
reg("elemT", H.elemT)

local CustomSec = SettingsTab:Section({ Title = "Custom Theme", Side = "Right", Collapsed = false })
CustomSec:Paragraph({
  Title = "Make your own",
  Desc = "Move any color and the whole UI follows. Use 'Copy from current theme' to start from a theme you like.",
})
local CUSTOM_KEYS = {
  { "accent", "Accent" },
  { "bg", "Background" },
  { "button", "Buttons / Elements" },
  { "text", "Text" },
  { "outline", "Outline" },
  { "dialog", "Dialogs" },
  { "icon", "Icons" },
}
H.custom = {}
for _, ck in ipairs(CUSTOM_KEYS) do
  local k = ck[1]
  H.custom[k] = CustomSec:Colorpicker({
    Title = ck[2],
    Default = unhex(State.custom[k], WHITE),
    Callback = function(c)
      if syncing then return end
      State.custom[k] = hex(c)
      debounced("custom", 0.2, function()
        applyTheme("Custom", true)
        setCtl(H.theme, "Custom", { "Select", "SetValue", "Set" })
        save()
      end)
    end,
  })
  reg("custom", H.custom[k], k)
end
CustomSec:Button({
  Title = "Copy from current theme",
  Callback = function()
    local p = currentPalette()
    State.custom = {
      accent = hex(p.accent),
      bg = hex(p.bg),
      button = hex(p.button),
      text = hex(p.text),
      outline = hex(p.outline),
      dialog = hex(p.dialog),
      icon = hex(p.icon),
    }
    syncAll()
    save()
    notify("Custom Theme", "Colors copied from " .. tostring(State.theme))
  end,
})
CustomSec:Button({
  Title = "Apply Custom Theme",
  Callback = function()
    applyTheme("Custom")
    setCtl(H.theme, "Custom", { "Select", "SetValue", "Set" })
  end,
})
CustomSec:Button({
  Title = "Copy Theme Colors (text)",
  Callback = function()
    local c = State.custom
    local ok = copyText(
      string.format(
        "accent %s | bg %s | button %s | text %s | outline %s | dialog %s | icon %s",
        c.accent,
        c.bg,
        c.button,
        c.text,
        c.outline,
        c.dialog,
        c.icon
      )
    )
    notify("Custom Theme", ok and "Copied to clipboard" or "Clipboard not available")
  end,
})
