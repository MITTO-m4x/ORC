-- agent Neo studio | Fix spacing: interface/library_and_themes.lua
print = function() end
local function NeoLoadWindUI()
  local urls = {
    -- Custom Neo UI build (same one the original working version loaded)
    "https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/refs/heads/main/EVADE/scr/ui/Neo_ui.lua",
    -- Fallback to the official WindUI release if the custom build fails
    "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
  }
  for _, url in ipairs(urls) do
    local ok, lib = pcall(function()
      local src = game:HttpGet(url)
      if type(src) ~= "string" or #src < 1000 then return nil end
      return loadstring(src)()
    end)
    if ok and type(lib) == "table" then return lib end
  end
  return nil
end
WindUI = NeoLoadWindUI()
if not WindUI then
  error("[Neo] failed to load WindUI")
end

pcall(function()

  WindUI:AddTheme({
    Name = "Halloween",
    Accent = Color3.fromRGB(255, 112, 24),
    Background = Color3.fromRGB(34, 22, 14),
    Button = Color3.fromRGB(72, 40, 20),
    Text = Color3.fromRGB(255, 245, 230),
    Placeholder = Color3.fromRGB(185, 150, 120),
    Outline = Color3.fromRGB(145, 72, 24),
    Dialog = Color3.fromRGB(30, 19, 12),
    Icon = Color3.fromRGB(255, 132, 42),
    Toggle = Color3.fromRGB(255, 112, 24),
    Slider = Color3.fromRGB(255, 112, 24),
    Checkbox = Color3.fromRGB(255, 112, 24),
    ElementBackground = Color3.fromRGB(44, 27, 16),
    ElementBackgroundTransparency = 0.08,
  })
  WindUI:AddTheme({
    Name = "Glass",
    Accent = Color3.fromRGB(40, 40, 48),
    Background = Color3.fromRGB(20, 20, 28),
    BackgroundTransparency = 0.35,
    Button = Color3.fromRGB(255, 255, 255),
    Text = Color3.fromRGB(245, 245, 250),
    Placeholder = Color3.fromRGB(160, 160, 175),
    Outline = Color3.fromRGB(255, 255, 255),
    Dialog = Color3.fromRGB(24, 24, 32),
    DialogBackgroundTransparency = 0.25,
    Icon = Color3.fromRGB(230, 230, 240),
    Toggle = Color3.fromRGB(100, 200, 255),
    Slider = Color3.fromRGB(100, 200, 255),
    Checkbox = Color3.fromRGB(100, 200, 255),
    ElementBackground = Color3.fromRGB(50, 50, 60),
    ElementBackgroundTransparency = 0.45,
  })

  WindUI:AddTheme({
    Name = "Pure Mono",
    Accent = Color3.fromRGB(255, 255, 255),
    Background = Color3.fromRGB(0, 0, 0),
    Button = Color3.fromRGB(18, 18, 18),
    Text = Color3.fromRGB(255, 255, 255),
    Outline = Color3.fromRGB(220, 220, 220),
    Dialog = Color3.fromRGB(8, 8, 8),
    Icon = Color3.fromRGB(255, 255, 255),
  })
  WindUI:SetTheme("Pure Mono")
end)

task.spawn(function()
  pcall(function()
    local NeoThemes = loadstring(
      game:HttpGet("https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/refs/heads/main/EVADE/scr/ui/Neo_Themes.lua")
    )()
    if type(NeoThemes) == "table" and NeoThemes.RegisterAll then
      NeoThemes.RegisterAll(WindUI)
      getgenv().NeoThemes = NeoThemes
    end
  end)
  getgenv().NeoThemesReady = true
end)
pcall(function() WindUI:SetTheme("Pure Mono") end)
