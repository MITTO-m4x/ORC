-- The LIVE CharacterService is found through the garbage collector. A fresh require() of the module
-- returns an empty copy (no characters), which is why features that used require() saw nobody.
_neoCharSvc, _neoCharScanning, _neoCharFallback = nil, false, nil
_neoCharAttempts, _neoCharLastScan = 0, -1000
NeoCharService = function()
    if _neoCharSvc then return _neoCharSvc end
    do -- direct: the game's CharacterService module (instant, no getgc scan)
        local okR, svcR = pcall(function()
            return require(game:GetService("ReplicatedStorage").Services.Asset.CharacterService)
        end)
        if okR and type(svcR) == "table" and type(svcR.GetCharacters) == "function" then
            _neoCharSvc = svcR
            return svcR
        end
    end
    if not getgenv().NeoAllLoaded then return _neoCharFallback or nil end -- never scan while the script is still loading
    -- getgc(true) is HEAVY: at most 4 scans, at least 20s apart (never one per call / per frame)
    if not _neoCharScanning and type(getgc) == "function" and _neoCharAttempts < 4
        and os.clock() - _neoCharLastScan > 20 then
        _neoCharScanning = true
        _neoCharAttempts = _neoCharAttempts + 1
        _neoCharLastScan = os.clock()
        task.spawn(function()
            local ok, gcTable = pcall(getgc, true)
            if ok and type(gcTable) == "table" then
                for i = 1, #gcTable do
                if i % 500 == 0 then task.wait() end                    local v = gcTable[i]
                    if type(v) == "table" then
                        local ok2, fn = pcall(rawget, v, "GetCharacters")
                        if ok2 and type(fn) == "function" then
                            _neoCharSvc = v
                            break
                        end
                    end
                    if i % 500 == 0 then task.wait() end -- never hold a frame while scanning
                end
            end
            _neoCharScanning = false
        end)
    end
    if _neoCharSvc then return _neoCharSvc end
    if _neoCharFallback == nil then
        local ok, m = pcall(function() return require(ReplicatedStorage.Services.Asset.CharacterService) end)
        _neoCharFallback = (ok and m) or false
    end
    return _neoCharFallback or nil
end
-- NO automatic getgc scan any more: it only runs when a feature the player enabled asks for the character service.
getgenv().NeoIsDeadNow = function()
    local char = LP.Character
    if not char or not char.Parent then return true end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health <= 0 then return true end
    local st = nil
    pcall(function()
        local svc = NeoCharService()
        local me = svc and svc:GetLocalCharacter()
        if me and me.DataRegistry then st = me.DataRegistry:Get("State") end
    end)
    return st == "Dead" or st == "Downed"
end


print = function() end
WindUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/refs/heads/main/EVADE/scr/ui/Neo_ui.lua"))()
if not WindUI then
    -- fallback official WindUI if custom UI fails
    WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
end

pcall(function()
    -- Primary seasonal theme
    -- Full WindUI keys so buttons / sections / toggles / dialogs all match
    WindUI:AddTheme({
        Name = "Halloween",
        Accent = Color3.fromRGB(255, 112, 24),
        Background = Color3.fromRGB(34, 22, 14),      -- dark Halloween brown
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
    -- keep classic available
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
-- External theme library
task.spawn(function()
    pcall(function()
        local NeoThemes = loadstring(game:HttpGet("https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/refs/heads/main/EVADE/scr/ui/Neo_Themes.lua"))()
        if type(NeoThemes) == "table" and NeoThemes.RegisterAll then
            NeoThemes.RegisterAll(WindUI)
            getgenv().NeoThemes = NeoThemes
        end
    end)
    getgenv().NeoThemesReady = true
end)
pcall(function() WindUI:SetTheme("Pure Mono") end)
