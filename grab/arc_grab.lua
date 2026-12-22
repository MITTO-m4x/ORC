-- agent Neo studio | Fix minor issue: grab/arc_grab.lua
local arcSec = SecretTab:Section({ Title = "Arc Curve Grab", Side = "Right", Collapsed = false })
arcSec:Paragraph({
  Title = "Curved arc path (not full circle)",
  Desc = "Drop -> flat curved arc (level height) -> grab again. Button: CURVE.",
})
arcSec:Toggle({
  Title = "Show Curve Button",
  Value = false,
  Callback = function(state)
    if state then
      arcGui = CreateArcButton()
    else
      if getgenv().NeoFloat and getgenv().NeoFloat.Destroy then getgenv().NeoFloat.Destroy("Arc") end
      if arcGui then pcall(function() arcGui:Destroy() end) end
      arcGui = nil
      arcLabel = nil
    end
  end,
})
pcall(function()
  if AddFloatingLockToggle then
    AddFloatingLockToggle(arcSec, "Lock Arc Floating Button", "ArcFloatingLock", "ArcFloatingButton")
  end
end)
arcSec:Dropdown({
  Title = "Curve Side",
  Values = { "Right", "Left" },
  Value = getgenv().CarryArcSide or "Right",
  Callback = function(v) getgenv().CarryArcSide = v end,
})
arcSec:Slider({
  Title = "Curve Radius",
  Value = { Min = 5, Max = 100, Default = tonumber(getgenv().CarryArcRadius) or 12 },
  Step = 1,
  Callback = function(v) getgenv().CarryArcRadius = tonumber(v) or 12 end,
})
arcSec:Input({
  Title = "Curve Radius Input",
  Placeholder = "12",
  Value = tostring(getgenv().CarryArcRadius or 12),
  Callback = function(v)
    local n = tonumber(v)
    if n and n > 0 then getgenv().CarryArcRadius = math.clamp(n, 5, 150) end
  end,
})
arcSec:Slider({
  Title = "Curve Degrees",
  Value = { Min = 60, Max = 270, Default = tonumber(getgenv().CarryArcDegrees) or 180 },
  Step = 10,
  Callback = function(v) getgenv().CarryArcDegrees = tonumber(v) or 180 end,
})
arcSec:Slider({
  Title = "Curve Speed",
  Value = { Min = 30, Max = 100, Default = tonumber(getgenv().CarryArcSpeed) or 50 },
  Step = 1,
  Callback = function(v) getgenv().CarryArcSpeed = tonumber(v) or 50 end,
})
arcSec:Slider({
  Title = "Curve Height",
  Value = { Min = 0, Max = 12, Default = tonumber(getgenv().CarryArcHeight) or 4 },
  Step = 0.5,
  Callback = function(v) getgenv().CarryArcHeight = tonumber(v) or 4 end,
})
arcSec:Toggle({
  Title = "Show Curve Path",
  Value = getgenv().CarryArcShowPath ~= false,
  Callback = function(s) getgenv().CarryArcShowPath = s end,
})
arcSec:Button({ Title = "Fire Curve Now", Callback = function() doCarryArc() end })
pcall(function() arcSec:Open() end)
print("[Secret] Arc Curve Grab loaded")
end
getgenv().NeoSecretReady = true

local AvatarTab = Tabs.OP or Window:Tab({
  Title = "OP",
  Icon = "crown",
  Locked = false,
})

Tabs.OP = AvatarTab
