-- agent Neo studio | Fix layout issue: settings/floating_buttons.lua
local FloatSec = SettingsTab:Section({ Title = "Floating Buttons", Side = "Right", Collapsed = false })
local function restyleFloat()
  pcall(function() applyAccentExtras(currentPalette().accent) end)
end
H.floatFollow = FloatSec:Toggle({
  Title = "Follow Theme",
  Value = State.floatFollow,
  Callback = function(v)
    if syncing then return end
    State.floatFollow = v
    restyleFloat()
    save()
  end,
})
reg("floatFollow", H.floatFollow)
H.floatT = FloatSec:Slider({
  Title = "Button Transparency",
  Value = { Min = 0, Max = 0.9, Default = State.floatT },
  Step = 0.01,
  Callback = function(v)
    if syncing then return end
    State.floatT = tonumber(v) or 0.1
    debounced("floatT", 0.15, function()
      restyleFloat()
      save()
    end)
  end,
})
reg("floatT", H.floatT)
H.floatCorner = FloatSec:Slider({
  Title = "Roundness",
  Value = { Min = 0, Max = 0.5, Default = State.floatCorner },
  Step = 0.01,
  Callback = function(v)
    if syncing then return end
    State.floatCorner = tonumber(v) or 0.2
    debounced("floatCorner", 0.15, function()
      restyleFloat()
      save()
    end)
  end,
})
reg("floatCorner", H.floatCorner)
H.floatText = FloatSec:Slider({
  Title = "Text Size",
  Value = { Min = 10, Max = 24, Default = State.floatText },
  Step = 1,
  Callback = function(v)
    if syncing then return end
    State.floatText = tonumber(v) or 14
    debounced("floatText", 0.15, function()
      restyleFloat()
      save()
    end)
  end,
})
reg("floatText", H.floatText)
H.floatStroke = FloatSec:Slider({
  Title = "Border Thickness",
  Value = { Min = 0, Max = 5, Default = State.floatStroke },
  Step = 0.5,
  Callback = function(v)
    if syncing then return end
    State.floatStroke = tonumber(v) or 2
    debounced("floatStroke", 0.15, function()
      restyleFloat()
      save()
    end)
  end,
})
reg("floatStroke", H.floatStroke)
H.floatScale = FloatSec:Slider({
  Title = "Button Size",
  Value = { Min = 0.6, Max = 1.6, Default = State.floatScale },
  Step = 0.05,
  Callback = function(v)
    if syncing then return end
    State.floatScale = tonumber(v) or 1
    debounced("floatScale", 0.15, function()
      restyleFloat()
      save()
    end)
  end,
})
reg("floatScale", H.floatScale)
