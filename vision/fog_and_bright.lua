-- agent Neo studio | Fix overlap: vision/fog_and_bright.lua
local PerfVisualSection = ESPTab:Section({
  Title = "Performance & Visuals",
  Side = "Left",
  Collapsed = false,
})
local noFogEnabled = false
local originalFogEnd = nil
local fullBrightEnabled = false
local originalBrightness = nil
local originalAmbient = nil
PerfVisualSection:Button({
  Title = "Anti Lag 1 - Basic Clean",
  Callback = function()
    local Terrain = workspace:FindFirstChildOfClass("Terrain")
    Lighting.GlobalShadows = false
    Lighting.FogEnd = 1000000
    Lighting.Brightness = 1
    if Terrain then
      Terrain.WaterWaveSize = 0
      Terrain.WaterWaveSpeed = 0
      Terrain.WaterReflectance = 0
      Terrain.WaterTransparency = 1
    end
    for _, obj in getgenv().NeoIter(workspace:GetDescendants()) do
      if obj:IsA("BasePart") then
        obj.Material = Enum.Material.Plastic
        obj.Reflectance = 0
      elseif obj:IsA("Decal") or obj:IsA("Texture") then
        obj:Destroy()
      elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") then
        obj:Destroy()
      elseif obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
        obj:Destroy()
      end
    end
    WindUI:Notify({ Title = "Anti Lag", Content = "Performance improved (Level 1)", Duration = 2 })
  end,
})
PerfVisualSection:Button({
  Title = "Anti Lag 2 - Medium Clean",
  Callback = function()
    for _, v in getgenv().NeoIter(game:GetDescendants()) do
      if v:IsA("Part") or v:IsA("UnionOperation") or v:IsA("BasePart") then
        v.Material = Enum.Material.SmoothPlastic
      end
      if v:IsA("ParticleEmitter") or v:IsA("Smoke") or v:IsA("Explosion") or v:IsA("Sparkles") or v:IsA("Fire") then
        v.Enabled = false
      end
      if v:IsA("BloomEffect") or v:IsA("BlurEffect") or v:IsA("DepthOfFieldEffect") or v:IsA("SunRaysEffect") then
        v.Enabled = false
      end
      if v:IsA("Decal") or v:IsA("Texture") then v.Texture = "" end
      if v:IsA("Sky") then v.Parent = nil end
    end
    WindUI:Notify({ Title = "Anti Lag", Content = "Performance improved (Level 2)", Duration = 2 })
  end,
})
PerfVisualSection:Button({
  Title = "Anti Lag 3 - Remove Textures",
  Callback = function()
    for _, part in getgenv().NeoIter(workspace:GetDescendants()) do
      if part:IsA("Part") or part:IsA("MeshPart") or part:IsA("UnionOperation") then
        if part:IsA("Part") then part.Material = Enum.Material.SmoothPlastic end
        for _, texture in ipairs(part:GetChildren()) do
          if texture:IsA("Texture") or texture:IsA("Decal") then texture.Texture = "rbxassetid://0" end
        end
      end
    end
    WindUI:Notify({ Title = "Anti Lag", Content = "Textures removed", Duration = 2 })
  end,
})
PerfVisualSection:Toggle({
  Title = "No Fog",
  Icon = "cloud",
  Value = false,
  Type = "Toggle",
  Callback = function(state)
    if state then
      originalFogEnd = Lighting.FogEnd
      Lighting.FogEnd = 1000000
      WindUI:Notify({ Title = "No Fog", Content = "Fog removed", Duration = 2 })
    else
      Lighting.FogEnd = originalFogEnd or 100000
      WindUI:Notify({ Title = "No Fog", Content = "Fog restored", Duration = 2 })
    end
    noFogEnabled = state
  end,
})

local neoClearVisionConn = nil
local neoClearVisionSnap = nil
local function neoClearVisionCapture()
  neoClearVisionSnap = {
    Brightness = Lighting.Brightness,
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    FogEnd = Lighting.FogEnd,
    GlobalShadows = Lighting.GlobalShadows,
    ClockTime = Lighting.ClockTime,
  }
end
local function neoClearVisionApply()
  pcall(function()
    Lighting.Brightness = 1
    Lighting.Ambient = Color3.fromRGB(255, 255, 255)
    Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
    Lighting.FogEnd = 1e6
    Lighting.GlobalShadows = false
  end)
end
local function neoClearVisionRestore()
  local s = neoClearVisionSnap
  if not s then return end
  pcall(function()
    Lighting.Brightness = s.Brightness
    Lighting.Ambient = s.Ambient
    Lighting.OutdoorAmbient = s.OutdoorAmbient
    Lighting.FogEnd = s.FogEnd
    Lighting.GlobalShadows = s.GlobalShadows
  end)
end
PerfVisualSection:Toggle({
  Title = "Full Bright",
  Icon = "sun",
  Value = false,
  Type = "Toggle",
  Callback = function(state)
    if neoClearVisionConn then
      neoClearVisionConn:Disconnect()
      neoClearVisionConn = nil
    end
    if state then
      if not neoClearVisionSnap then neoClearVisionCapture() end
      neoClearVisionApply()
      neoClearVisionConn = RunService.RenderStepped:Connect(neoClearVisionApply)
      fullBrightEnabled = true
      pcall(function() WindUI:Notify({ Title = "Full Bright", Content = "Enabled", Duration = 2 }) end)
    else
      neoClearVisionRestore()
      fullBrightEnabled = false
      pcall(function() WindUI:Notify({ Title = "Full Bright", Content = "Disabled", Duration = 2 }) end)
    end
  end,
})
PerfVisualSection:Button({
  Title = "Reset All Performance Settings",
  Callback = function()
    Lighting.GlobalShadows = true
    Lighting.Brightness = 0.5
    Lighting.Ambient = Color3.fromRGB(127, 127, 127)
    Lighting.OutdoorAmbient = Color3.fromRGB(127, 127, 127)
    Lighting.FogEnd = 100000
    if noFogEnabled then noFogEnabled = false end
    if fullBrightEnabled then fullBrightEnabled = false end
    WindUI:Notify({ Title = "Reset", Content = "All settings reset to default", Duration = 3 })
  end,
})
