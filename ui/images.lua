-- ===== IMAGE DOCTOR =====
-- 1) deletes cached images that are really HTML/404 text (a failed download stays cached forever and never loads)
-- 2) NeoImage(url, fallback): returns the first URL variant that really serves an image, else the fallback.
do
    local G = getgenv()
    local function isImageBytes(b)
        if type(b) ~= "string" or #b < 64 then return false end
        local h4 = string.sub(b, 1, 4)
        return string.sub(b, 2, 4) == "PNG" or string.sub(b, 1, 2) == "\255\216" or h4 == "GIF8" or (h4 == "RIFF" and string.sub(b, 9, 12) == "WEBP")
    end
    task.spawn(pcall, function()
        task.wait(2.5) -- background: the window must not wait for this
        if not (listfiles and isfolder and readfile and delfile) then return end
        local function walk(dir, inAssets)
            local ok, list = pcall(listfiles, dir)
            if not ok or type(list) ~= "table" then return end
            for _, f in ipairs(list) do
                local isDir = false
                pcall(function() isDir = isfolder(f) end)
                if isDir then
                    walk(f, inAssets or string.find(string.lower(f), "asset", 1, true) ~= nil)
                else
                    local l = string.lower(f)
                    if inAssets or l:match("%.png$") or l:match("%.jpe?g$") or l:match("%.webp$") or l:match("%.gif$") then
                        task.wait() -- never hold a frame while scanning cached images
                        local okr, data = pcall(readfile, f)
                        if okr and not isImageBytes(data) then pcall(delfile, f) end
                    end
                end
            end
        end
        for _, d in ipairs({ "Neo-EVADE", "WindUI" }) do
            local okf, yes = pcall(isfolder, d)
            if okf and yes then walk(d, false) end
        end
    end)
    local cache = G.NeoImageCache or {}
    G.NeoImageCache = cache
    local BASES = {
        "https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/main/EVADE/scr/Photo/",
        "https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/refs/heads/main/EVADE/scr/Photo/",
    }
    G.NeoImage = function(url, fallback)
        if cache[url] ~= nil then return cache[url] or fallback end
        local file = string.match(tostring(url), "([^/]+)$")
        local candidates = { url }
        for _, b in ipairs(BASES) do candidates[#candidates + 1] = b .. tostring(file) end
        for _, u in ipairs(candidates) do
            local ok, body = pcall(function() return game:HttpGet(u) end)
            if ok and isImageBytes(body) then
                cache[url] = u
                return u
            end
        end
        warn("[Neo] image failed to download: " .. tostring(url))
        cache[url] = false
        return fallback
    end
end

Window = WindUI:CreateWindow({
    Title = "Neo paid | EVADE",
    Icon = getgenv().NeoImage("https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/main/EVADE/scr/Photo/Icon.png", "zap"),
    Author = "By MITTO",
    HideSearchBar = false,
    Theme = "Pure Mono",
    Folder = "Neo-EVADE",
    Size = UDim2.fromOffset(640, 470),
    Transparent = true,
    Acrylic = false,
    BackgroundImageTransparency = 1,
    Background = "",
    NeoIsland = false, -- disable remote Dynamic Island; use classic OpenButton
    EnhancementPack = {
        Enabled = true,
        AccentColor = Color3.fromRGB(255, 255, 255),
        BackgroundColor = Color3.fromRGB(0, 0, 0),
        CardColor = Color3.fromRGB(18, 18, 18),
        TextColor = Color3.fromRGB(255, 255, 255),
        SubTextColor = Color3.fromRGB(180, 180, 180),
        Glass = false,
        GlassTransparency = 1,
        Glow = true,
        GlowEnabled = true,
        SoftBloom = true,
        GlowColor = Color3.fromRGB(255, 255, 255),
        GlowTransparency = 0.26,
        GlowSpread = 40,
        GlowIntensity = 1.8,
        GlowPulse = false,
    },
})


    -- ========================================================================
    -- NEO FLOAT STYLE: one shared look for every floating button.
    -- Follows the active theme and is controlled from Settings > Floating Buttons.
    -- ========================================================================
    do
        local G = getgenv()
        local S = G.NeoFloatStyle or {}
        G.NeoFloatStyle = S
        if S.follow == nil then S.follow = true end
        S.transparency = S.transparency or 0.1
        S.corner = S.corner or 0.2
        S.textSize = S.textSize or 14
        S.stroke = S.stroke or 2
        S.scale = S.scale or 1
        S.accent = S.accent or Color3.fromRGB(255, 255, 255)
        S.bg = S.bg or Color3.fromRGB(0, 0, 0)
        S.text = S.text or Color3.fromRGB(255, 255, 255)
        local reg = {}
        local function col(kind, on)
            if not S.follow then
                if kind == "bg" then return on and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(12, 12, 12) end
                if kind == "stroke" then return on and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(180, 180, 180) end
                return Color3.fromRGB(255, 255, 255)
            end
            local a, b, t = S.accent, S.bg, S.text
            if kind == "bg" then
                return on and b:Lerp(a, 0.22) or b:Lerp(Color3.new(0, 0, 0), 0.25)
            elseif kind == "stroke" then
                return on and a or a:Lerp(b, 0.55)
            end
            return t
        end
        G.NeoFC = col
        NeoFC = col
        local function applyOne(e)
            local c = e.container
            if not (c and c.Parent) then return false end
            local on = false
            pcall(function() on = (e.getOn and e.getOn()) and true or false end)
            c.BackgroundColor3 = col("bg", on)
            c.BackgroundTransparency = S.transparency
            if e.stroke then
                e.stroke.Color = col("stroke", on)
                e.stroke.Thickness = S.stroke
            end
            if e.label then
                e.label.TextColor3 = col("text", on)
                e.label.TextSize = S.textSize
            end
            local uc = c:FindFirstChildOfClass("UICorner")
            if uc then uc.CornerRadius = UDim.new(S.corner, 0) end
            local us = c:FindFirstChildOfClass("UIScale")
            if not us then
                us = Instance.new("UIScale")
                us.Parent = c
            end
            us.Scale = S.scale
            return true
        end
        G.NeoFloatRegister = function(container, stroke, label, getOn)
            local e = { container = container, stroke = stroke, label = label, getOn = getOn }
            reg[#reg + 1] = e
            applyOne(e)
        end
        G.NeoFloatRestyle = function()
            for i = #reg, 1, -1 do
                if not applyOne(reg[i]) then table.remove(reg, i) end
            end
        end
    end

    -- Window tags (Dev / Premium): black text, fill follows the theme.
    -- Dark theme -> white fill + black frame. Light/colored theme -> accent fill + dark frame.
    local function ApplyWindowTags(accent)
        accent = (typeof(accent) == "Color3") and accent or Color3.fromRGB(255, 255, 255)
        local lum = 0.299 * accent.R + 0.587 * accent.G + 0.114 * accent.B
        local fillCol, lineCol
        if lum < 0.28 then
            fillCol = Color3.fromRGB(255, 255, 255)
            lineCol = Color3.fromRGB(0, 0, 0)
        else
            fillCol = accent
            lineCol = accent:Lerp(Color3.new(0, 0, 0), 0.8)
        end
        local textCol = Color3.fromRGB(0, 0, 0)
        local function styleTag(label)
            label.TextColor3 = textCol
            local node = label
            for _ = 1, 3 do
                node = node.Parent
                if not node or not node:IsA("GuiObject") then break end
                local stroke = node:FindFirstChildWhichIsA("UIStroke")
                if node.BackgroundTransparency < 0.99 or stroke then
                    node.BackgroundColor3 = fillCol
                    if stroke then stroke.Color = lineCol end
                    for _, d in ipairs(node:GetDescendants()) do
                        if d:IsA("ImageLabel") or d:IsA("ImageButton") then d.ImageColor3 = textCol end
                        if d:IsA("TextLabel") then d.TextColor3 = textCol end
                    end
                    break
                end
            end
        end
        local function tryRestyle()
            local main = nil
            pcall(function() main = Window.UIElements and Window.UIElements.Main end)
            if not main then return false end
            local found = 0
            for _, d in getgenv().NeoIter(main:GetDescendants()) do
                if d:IsA("TextLabel") or d:IsA("TextButton") then
                    local t = tostring(d.Text or "")
                    if t == "Dev: MITTO" or t == "Premium" then
                        pcall(styleTag, d)
                        found = found + 1
                    end
                end
            end
            return found > 0
        end
        if not tryRestyle() then
            pcall(function()
                Window:Tag({ Title = "Dev: MITTO", Icon = "solar:crown-bold", Color = fillCol, Outline = { Enabled = true, Color = lineCol, Thickness = 1.5 } })
                Window:Tag({ Title = "Premium", Icon = "solar:crown-bold", Color = fillCol, Outline = { Enabled = true, Color = lineCol, Thickness = 1.5 } })
            end)
            task.defer(tryRestyle)
            task.delay(0.4, tryRestyle)
        end
    end
    getgenv().NeoApplyWindowTags = ApplyWindowTags
    ApplyWindowTags(Color3.fromRGB(255, 255, 255))
    local function GetThemeAccent(themeName)
        local fallback = Color3.fromRGB(255, 255, 255)
        local ok, themes = pcall(function() return WindUI:GetThemes() end)
        if ok and type(themes) == "table" and themes[themeName] then
            local a = themes[themeName].Accent
            if typeof(a) == "Color3" then return a end
        end
        return fallback
    end

    local function ApplyOpenButtonTheme(themeName)
        local accent = GetThemeAccent(themeName or "Pure Mono")
        pcall(function()
            Window:EditOpenButton({
                Title = "Neo",
                Icon = "solar:crown-minimalistic-outline",
                IconColor = Color3.fromRGB(255, 255, 255),
                CornerRadius = UDim.new(1, 0),
                StrokeThickness = 1.5,
                StrokeColor = accent,
                Color = ColorSequence.new(accent),
                Enabled = true,
                Draggable = true,
                OnlyMobile = false,
                Size = UDim2.new(0, 55, 0, 24),
                TextColor = Color3.fromRGB(255, 255, 255),
                TextSize = 11,
                Font = Enum.Font.GothamBold,
            })
        end)
    end

    ApplyOpenButtonTheme("Pure Mono")
    pcall(function()
        if Window.ShowOpenButton then Window:ShowOpenButton() end
    end)

    getgenv().Window = Window
    getgenv().WindUI = WindUI

    -- EnhancementPack — Pure Mono (no Halloween force)
    pcall(function()
        local EP = Window and Window.EnhancementPack
        if EP then
            if EP.SetAccent then EP:SetAccent(Color3.fromRGB(255, 255, 255)) end
            if EP.Glow and EP.Glow.ApplySoftBloomStyle then EP.Glow.ApplySoftBloomStyle() end
            if EP.Glow and EP.Glow.SetColor then EP.Glow.SetColor(Color3.fromRGB(255, 255, 255)) end
            if EP.Glow and EP.Glow.SetSpread then EP.Glow.SetSpread(30) end
            if EP.Glow and EP.Glow.SetTransparency then EP.Glow.SetTransparency(0.40) end
            if EP.Glow and EP.Glow.SetIntensity then EP.Glow.SetIntensity(1.2) end
            if EP.Glow and EP.Glow.SetEnabled then EP.Glow.SetEnabled(true) end
            -- Keep the background controller available. The Settings tab manages
            -- its enabled state; disabling it here made custom backgrounds appear broken.
            if EP.Background and EP.Background.Clear then
                pcall(function() EP.Background.Clear() end)
            end
            if EP.Particles and EP.Particles.SetColor then
                EP.Particles.SetColor(Color3.fromRGB(255, 150, 50))
            end
            getgenv().NeoEnhancementPack = EP
        end
    end)
    _G.Window = Window
    _G.WindUI = WindUI
    Window = Window
    WindUI = WindUI
    getgenv().NeoPhaseNotify = function(step, total, name)
        print(string.format("[NeoPhase] %s/%s %s", tostring(step), tostring(total), tostring(name)))
    end

-- Remember this run's window: a second execution can detect it and close it if the user agrees.
do
    local G = getgenv()
    G.NEO_RUN = G.NEO_RUN or {}
    G.NEO_RUN.window = Window
    G.NEO_STOP = function() pcall(function() Window:Destroy() end) end
end
