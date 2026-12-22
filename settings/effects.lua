-- agent Neo studio | Update styles: settings/effects.lua
local FxSec = SettingsTab:Section({ Title = "Glow & Effects", Side = "Right", Collapsed = false })
local function fxToggle(key, title, desc)
  H[key] = FxSec:Toggle({
    Title = title,
    Value = State[key],
    Callback = function(v)
      if syncing then return end
      State[key] = v
      applyGlow()
      save()
    end,
  })
  reg(key, H[key])
end
local function fxSlider(key, title, min, max, step)
  H[key] = FxSec:Slider({
    Title = title,
    Value = { Min = min, Max = max, Default = State[key] },
    Step = step,
    Callback = function(v)
      if syncing then return end
      State[key] = tonumber(v) or State[key]
      debounced("fx_" .. key, 0.15, function()
        applyGlow()
        save()
      end)
    end,
  })
  reg(key, H[key])
end
local function fxColor(key, title)
  H[key] = FxSec:Colorpicker({
    Title = title,
    Default = unhex(State[key], WHITE),
    Callback = function(c)
      if syncing then return end
      State[key] = hex(c)
      debounced("fx_" .. key, 0.15, function()
        applyGlow()
        save()
      end)
    end,
  })
  reg(key, H[key])
end
fxToggle("followAccent", "Follow Theme Accent", "Glow and particles take the theme's accent color.")
fxToggle("glow", "Glow")
fxSlider("glowIntensity", "Glow Intensity", 0.3, 2.0, 0.05)
fxSlider("glowSpread", "Glow Spread", 10, 80, 1)
fxSlider("glowT", "Glow Transparency", 0, 1, 0.01)
fxToggle("glowPulse", "Glow Pulse")
fxColor("glowA", "Glow Color A")
fxColor("glowB", "Glow Color B")
fxToggle("glowFlow", "Glow Two-Color Flow", "Moves the glow between Color A and Color B.")
fxSlider("glowFlowSpeed", "Glow Flow Speed", 0.35, 5, 0.05)
fxToggle("particles", "Ambient Particles")
FxSec:Button({
  Title = "Pulse Glow Once",
  Callback = function()
    pcall(function()
      local e = getEP()
      if e and e.Glow and e.Glow.Pulse then e.Glow.Pulse(2, 0.35) end
    end)
  end,
})
FxSec:Button({
  Title = "Soft Bloom Style",
  Callback = function()
    pcall(function()
      local e = getEP()
      if e and e.Glow and e.Glow.ApplySoftBloomStyle then e.Glow.ApplySoftBloomStyle() end
    end)
  end,
})
