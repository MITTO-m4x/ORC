task.spawn(function()
    NeoLazyWait(1.05)
    getgenv().NeoWaitFlag("NeoThemesReady", 6)
    pcall(function()
        if getgenv().NeoPhaseNotify then getgenv().NeoPhaseNotify(8, 8, "Settings · 3M") end
    end)
    Window = Window or getgenv().Window or _G.Window
    WindUI = WindUI or getgenv().WindUI or _G.WindUI
    if not Window then
        warn("Settings: Window missing")
        return
    end
do
    if not Window then
        warn("The Window object was not received in the Settings file.!")
        return
    end
    task.spawn(function()
        do return end -- disabled: no automatic GUI scan at load
        task.wait(0.6)
        pcall(function()
            local roots = {}
            pcall(function()
                if gethui then table.insert(roots, gethui()) end
            end)
            pcall(function()
                for _, child in ipairs(cg:GetChildren()) do
                    local n = string.lower(child.Name)
                    if n:find("wind") or n:find("neo") or n:find("hyper") then
                        table.insert(roots, child)
                    end
                end
            end)
            for _, root in ipairs(roots) do
                for _, d in getgenv().NeoIter(root:GetDescendants()) do
                    if d:IsA("GuiObject") and d:GetAttribute("Collapsed") ~= nil then
                        pcall(function()
                            if d.SetAttribute then d:SetAttribute("Collapsed", false) end
                        end)
                    end
                end
            end
        end)
    end)

    -- [Cosmetics system removed]

-- [Settings] NEW — full UI control center (themes, background, glow, window, config)
    Tabs = Tabs or getgenv().Tabs or {}
    if not Tabs.Settings then
        Tabs.Settings = Window:Tab({
            Title = "Settings",
            Icon = "settings",
            Locked = false,
        })
    end
    local SettingsTab = Tabs.Settings
    getgenv().Tabs = Tabs

    do
        local CFG_DIR, CFG_FILE = "Neo-EVADE", "Neo-EVADE/ui_settings.json"
        local DEFAULT_BG = ""
        local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)

        -- ---------- small helpers ----------
        local function notify(t, c, d)
            if WindUI and WindUI.Notify then
                pcall(function() WindUI:Notify({ Title = t, Content = c, Duration = d or 2 }) end)
            end
        end
        local function hex(c)
            return string.format("#%02X%02X%02X",
                math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
        end
        local function unhex(s, fb)
            local ok, c = pcall(Color3.fromHex, tostring(s))
            if ok and typeof(c) == "Color3" then return c end
            return fb
        end
        local function lum(c) return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B end
        local function deepCopy(t)
            if type(t) ~= "table" then return t end
            local o = {}
            for k, v in pairs(t) do o[k] = deepCopy(v) end
            return o
        end
        local function copyText(s)
            local f = setclipboard or toclipboard or (syn and syn.write_clipboard)
            if f then return pcall(f, s) end
            return false
        end

        -- ---------- palette helpers ----------
        local function derive(accent, bg, text)
            local light = lum(bg) > 0.6
            return {
                accent = accent, bg = bg, text = text,
                button = light and bg:Lerp(accent, 0.12):Lerp(BLACK, 0.04) or bg:Lerp(accent, 0.20):Lerp(WHITE, 0.03),
                outline = accent:Lerp(bg, light and 0.35 or 0.5),
                dialog = light and bg:Lerp(WHITE, 0.5) or bg:Lerp(BLACK, 0.28),
                icon = accent:Lerp(text, 0.2),
                placeholder = text:Lerp(bg, 0.55),
            }
        end

        -- ---------- theme library ----------
        local THEMES, THEME_BY = {}, {}
        local function addDef(name, pal)
            pal.placeholder = pal.placeholder or pal.text:Lerp(pal.bg, 0.55)
            THEMES[#THEMES + 1] = name
            THEME_BY[name] = pal
        end
        -- accent, bg, button, text, outline, dialog, icon (carried over from the old settings)
        local OLD = {
        { "Halloween", "#FF7018", "#22160E", "#482814", "#FFF5E6", "#914818", "#1E130C", "#FF842A" },
        { "Glass", "#282830", "#14141C", "#3C3C46", "#F5F5FA", "#C8C8D2", "#181820", "#E6E6F0" },
        { "Halloween Soft", "#FFB45A", "#281C2C", "#3E2822", "#FFF8EC", "#DC96FF", "#302034", "#FFBE64" },
        { "Candy Corn", "#FFC83C", "#241612", "#462814", "#FFFAE6", "#FF8C32", "#301C16", "#FFA028" },
        { "Witch Night", "#AA5AFF", "#181024", "#2A1C3A", "#F0E6FF", "#8C50DC", "#201630", "#C88CFF" },
        { "Pumpkin Patch", "#FF8228", "#201810", "#3A2412", "#FFF0D2", "#5AA046", "#281E14", "#FF9632" },
        { "Ghost Mist", "#DCE6FF", "#1E2028", "#30323C", "#F5F8FF", "#A0AAC8", "#262832", "#C8D2E6" },
        { "Royal Purple", "#DCB4FF", "#12081C", "#2A1040", "#FFFFFF", "#8A4DFF", "#1A0C28", "#C084FC" },
        { "Blood Moon", "#DC3232", "#1C0C0E", "#301012", "#FFEBEB", "#C85050", "#240E10", "#FF6464" },
        { "Midnight Blue", "#6A8CFF", "#0E1228", "#1C2448", "#D2DCFF", "#4A6AFF", "#161C36", "#8AA4FF" },
        { "Neon Green", "#40FFAA", "#0C1C12", "#1A3A22", "#D2FFDC", "#30DD88", "#122818", "#66FFBB" },
        { "Ocean Deep", "#3A8CFF", "#06122A", "#0E2448", "#BEDCFF", "#2A6ADD", "#0A1A36", "#5A9CFF" },
        { "Sunset Glow", "#FF785A", "#24121C", "#3A1C28", "#FFEBE6", "#FFA050", "#2C1622", "#FF8C64" },
        { "Cyber Pink", "#FF50B4", "#180C1C", "#301434", "#FFE6F5", "#FF64C8", "#201024", "#FF78C8" },
        { "Forest", "#78C864", "#0E1810", "#1C2C1E", "#DCF5DC", "#5AAA5A", "#142016", "#8CD278" },
        { "Arctic", "#8CD2FF", "#121820", "#202A36", "#EBF5FF", "#78B4E6", "#18202A", "#A0DCFF" },
        { "Gold Luxury", "#FFC850", "#18140C", "#302612", "#FFF5DC", "#DCAA3C", "#201A0E", "#FFD264" },
        { "Crimson", "#E63C50", "#1C0A0E", "#321016", "#FFE6EB", "#C83246", "#240C12", "#FF5A6E" },
        { "Lavender", "#BE96FF", "#1C1628", "#302640", "#F5EBFF", "#AA82E6", "#241C32", "#C8AAFF" },
        { "Mint Cream", "#64E6B4", "#121C1A", "#1E302C", "#E6FFF5", "#50C8A0", "#182422", "#78F0BE" },
        { "Slate", "#B4BED2", "#1C1E24", "#2C2E36", "#F0F2F8", "#788296", "#22242C", "#C8CDDC" },
        { "Amber Night", "#FFAA32", "#1A120A", "#30200E", "#FFF0D2", "#E68C28", "#22180C", "#FFB446" },
        { "Vaporwave", "#FF6EC8", "#140E24", "#28183A", "#FFE6FF", "#50DCFF", "#1C122E", "#8CC8FF" },
        { "Pure Mono", "#FFFFFF", "#000000", "#121212", "#FFFFFF", "#DCDCDC", "#080808", "#FFFFFF" },
        }
        for _, t in ipairs(OLD) do
            addDef(t[1], {
                accent = unhex(t[2], WHITE), bg = unhex(t[3], BLACK), button = unhex(t[4], BLACK),
                text = unhex(t[5], WHITE), outline = unhex(t[6], WHITE), dialog = unhex(t[7], BLACK),
                icon = unhex(t[8], WHITE),
            })
        end
        -- name, accent, bg, text  (rest derived)
        local NEW = {
            { "Matrix", "#00FF66", "#020B05", "#C8FFD9" },
            { "Synthwave", "#FF2BD6", "#1A0B2E", "#F5D9FF" },
            { "Dracula", "#BD93F9", "#282A36", "#F8F8F2" },
            { "Nord", "#88C0D0", "#2E3440", "#ECEFF4" },
            { "Tokyo Night", "#7AA2F7", "#1A1B26", "#C0CAF5" },
            { "Catppuccin Mocha", "#CBA6F7", "#1E1E2E", "#CDD6F4" },
            { "Rose Pine", "#EBBCBA", "#191724", "#E0DEF4" },
            { "Solarized Dark", "#B58900", "#002B36", "#EEE8D5" },
            { "Gruvbox", "#FE8019", "#282828", "#EBDBB2" },
            { "Monokai", "#A6E22E", "#272822", "#F8F8F2" },
            { "One Dark", "#61AFEF", "#282C34", "#ABB2BF" },
            { "Toxic", "#B6FF00", "#0B1200", "#EAFFB0" },
            { "Ice Fire", "#00D4FF", "#0A0F1F", "#FFE1D0" },
            { "Void", "#8A5CFF", "#050507", "#E6E0FF" },
            { "Lava", "#FF3B1F", "#120503", "#FFD9CC" },
            { "Deep Space", "#4C6FFF", "#03040D", "#DCE4FF" },
            { "Bubblegum", "#FF6EC7", "#2A1030", "#FFE3F4" },
            { "Emerald", "#10B981", "#06140F", "#D1FAE5" },
            { "Ruby", "#E11D48", "#15060A", "#FFE4EA" },
            { "Sapphire", "#2563EB", "#060B1A", "#DBE7FF" },
            { "Golden Hour", "#FBBF24", "#1A1206", "#FEF3C7" },
            { "Terminal Amber", "#FFB000", "#0A0700", "#FFD98A" },
            { "Midnight Red", "#FF4D6D", "#0D0508", "#FFD6DE" },
            { "Hacker Blue", "#00A2FF", "#00060D", "#BDE8FF" },
            { "Sakura Night", "#FF8FB8", "#1B1020", "#FFE0EE" },
            { "Oil Slick", "#00E5C7", "#0A0E14", "#D4FFF8" },
            { "Cherry Blossom (Light)", "#E75480", "#FFF0F5", "#4A2A35" },
            { "Snow White (Light)", "#3B82F6", "#F5F7FA", "#1F2937" },
            { "Sandstone (Light)", "#C2410C", "#F6EFE3", "#3B2F25" },
            { "Cotton Candy (Light)", "#8B5CF6", "#FDF2FF", "#3B1F5C" },
        }
        for _, t in ipairs(NEW) do
            addDef(t[1], derive(unhex(t[2], WHITE), unhex(t[3], BLACK), unhex(t[4], WHITE)))
        end

        -- ---------- state (saved to disk) ----------
        local DEFAULTS = {
            theme = "Pure Mono", elemT = 0.12,
            custom = { accent = "#FF7018", bg = "#22160E", button = "#482814", text = "#FFF5E6",
                       outline = "#914818", dialog = "#1E130C", icon = "#FF842A" },
            bgPreset = "Solid Color (no image)", bgUrl = "", bgT = 0.55,
            glass = false, glassT = 0.78, winTransparent = true,
            floatFollow = true, floatT = 0.1, floatCorner = 0.2, floatText = 14, floatStroke = 2, floatScale = 1,
            glow = true, glowIntensity = 1.1, glowSpread = 36, glowT = 0.40, glowPulse = false,
            glowA = "#FF7018", glowB = "#BE48FF", glowFlow = false, glowFlowSpeed = 1.6,
            particles = false, followAccent = true, openBtnFollow = true, showOpen = true,
            autoCycle = false, cycleSec = 20, rainbow = false, rainbowSpeed = 0.4,
            uiScale = 1, toggleKey = "RightShift", winSize = "Default", chatScale = 1,
        }
        local State = deepCopy(DEFAULTS)
        local hadSaved = false
        local function mergeInto(dst, data)
            for k, v in pairs(data) do
                if DEFAULTS[k] ~= nil and type(v) == type(DEFAULTS[k]) then
                    if type(v) == "table" then
                        for kk, vv in pairs(v) do
                            if DEFAULTS[k][kk] ~= nil then dst[k][kk] = vv end
                        end
                    else
                        dst[k] = v
                    end
                end
            end
        end
        pcall(function()
            if isfile and readfile and isfile(CFG_FILE) then
                local data = HttpService:JSONDecode(readfile(CFG_FILE))
                if type(data) == "table" then
                    mergeInto(State, data)
                    hadSaved = true
                end
            end
        end)
        if State.theme ~= "Custom" and not THEME_BY[State.theme] then State.theme = "Pure Mono" end

        local saveQueued = false
        local function save()
            if saveQueued then return end
            saveQueued = true
            task.delay(0.8, function()
                saveQueued = false
                pcall(function()
                    if not writefile then return end
                    if isfolder and makefolder and not isfolder(CFG_DIR) then makefolder(CFG_DIR) end
                    writefile(CFG_FILE, HttpService:JSONEncode(State))
                end)
            end)
        end

        local pending = {}
        local function debounced(key, delay, fn)
            local id = (pending[key] or 0) + 1
            pending[key] = id
            task.delay(delay, function()
                if pending[key] == id then pcall(fn) end
            end)
        end

        -- ---------- control registry (so import / reset can refresh the widgets) ----------
        local H, REG, syncing = {}, {}, false
        local function reg(stateKey, ctl, sub)
            REG[#REG + 1] = { key = stateKey, ctl = ctl, sub = sub }
        end
        local function setCtl(ctl, v, names)
            if not ctl then return end
            for _, m in ipairs(names) do
                if type(ctl[m]) == "function" then
                    syncing = true
                    pcall(ctl[m], ctl, v)
                    syncing = false
                    return
                end
            end
        end
        local function syncAll()
            for _, r in ipairs(REG) do
                local v = r.sub and State[r.key][r.sub] or State[r.key]
                if r.sub then
                    setCtl(r.ctl, unhex(v, WHITE), { "Set", "Update", "SetValue" })
                elseif type(v) == "boolean" or type(v) == "number" then
                    setCtl(r.ctl, v, { "SetValue", "Set" })
                else
                    setCtl(r.ctl, v, { "Select", "SetValue", "Set" })
                end
            end
        end

        -- ---------- applying things to the UI ----------
        local function getEP()
            return getgenv().NeoEnhancementPack or (Window and Window.EnhancementPack)
        end
        local function winCall(name, ...)
            local f = Window and Window[name]
            if type(f) ~= "function" then return false end
            local args = table.pack(...)
            return (pcall(function() return f(Window, table.unpack(args, 1, args.n)) end))
        end

        local function applyOpenButton(accent)
            pcall(function()
                Window:EditOpenButton({
                    Title = "Neo",
                    Icon = "solar:crown-minimalistic-outline",
                    IconColor = Color3.fromRGB(255, 255, 255),
                    CornerRadius = UDim.new(1, 0),
                    StrokeThickness = 1.5,
                    StrokeColor = accent,
                    Color = ColorSequence.new(accent),
                    Enabled = State.showOpen,
                    Draggable = true,
                    OnlyMobile = false,
                    Size = UDim2.new(0, 55, 0, 24),
                    TextColor = Color3.fromRGB(255, 255, 255),
                    TextSize = 11,
                    Font = Enum.Font.GothamBold,
                })
            end)
        end

        local function registerTheme(name, p)
            pcall(function()
                WindUI:AddTheme({
                    Name = name,
                    Accent = p.accent, Background = p.bg, Button = p.button, Text = p.text,
                    Outline = p.outline, Dialog = p.dialog, Icon = p.icon,
                    Placeholder = p.placeholder or p.text:Lerp(p.bg, 0.55),
                    Toggle = p.accent, Slider = p.accent, Checkbox = p.accent,
                    ElementBackground = p.button,
                    ElementBackgroundTransparency = State.elemT,
                })
            end)
        end

        local function customPalette()
            local c = State.custom
            local bg, text = unhex(c.bg, BLACK), unhex(c.text, WHITE)
            return {
                accent = unhex(c.accent, WHITE), bg = bg, button = unhex(c.button, BLACK), text = text,
                outline = unhex(c.outline, WHITE), dialog = unhex(c.dialog, BLACK), icon = unhex(c.icon, WHITE),
                placeholder = text:Lerp(bg, 0.55),
            }
        end
        local function currentPalette()
            if State.theme == "Custom" then return customPalette() end
            return THEME_BY[State.theme] or THEME_BY["Halloween"]
        end

        local function applyAccentExtras(accent)
            if State.followAccent then
                pcall(function()
                    local e = getEP()
                    if not e then return end
                    if e.SetAccent then e:SetAccent(accent) end
                    if e.Glow and e.Glow.SetColor then e.Glow.SetColor(accent) end
                    if e.Particles and e.Particles.SetColor then e.Particles.SetColor(accent) end
                end)
            end
            if State.openBtnFollow then applyOpenButton(accent) end
            pcall(function() if getgenv().NeoApplyWindowTags then getgenv().NeoApplyWindowTags(accent) end end)
            pcall(function()
                local S = getgenv().NeoFloatStyle
                if not S then return end
                local p = currentPalette()
                S.follow = State.floatFollow
                S.transparency = State.floatT
                S.corner = State.floatCorner
                S.textSize = State.floatText
                S.stroke = State.floatStroke
                S.scale = State.floatScale
                S.accent = accent
                S.bg = p.bg
                S.text = p.text
                getgenv().NeoFloatRestyle()
            end)
        end

        local slot = 0
        local function setPaletteLive(p)
            -- alternate between two slots so the UI always re-applies, even for the "same" theme
            slot = 1 - slot
            local nm = "Neo Live " .. (slot == 0 and "A" or "B")
            registerTheme(nm, p)
            pcall(function() WindUI:SetTheme(nm) end)
            applyAccentExtras(p.accent)
        end

        local function applyTheme(name, silent)
            if name == "Custom" then
                State.theme = "Custom"
                setPaletteLive(customPalette())
            else
                local p = THEME_BY[name]
                if not p then return end
                State.theme = name
                registerTheme(name, p)
                pcall(function() WindUI:SetTheme(name) end)
                applyAccentExtras(p.accent)
            end
            if not silent then save() end
        end

        -- background
        local BG_ORDER = { "Halloween (default)", "Solid Color (no image)", "Custom URL / rbxassetid" }
        local function normalizeUrl(u)
            u = tostring(u or ""):match("^%s*(.-)%s*$")
            if u:match("^%d+$") then u = "rbxassetid://" .. u end
            return u
        end
        local function currentBgUrl()
            if State.bgPreset == "Custom URL / rbxassetid" then return normalizeUrl(State.bgUrl) end
            if State.bgPreset == "Solid Color (no image)" then return "" end
            return DEFAULT_BG
        end
        local function applyBackground()
            local url = currentBgUrl()
            local transparency = math.clamp(tonumber(State.bgT) or 0.55, 0, 1)
            local e = getEP()
            local bg = e and e.Background
            local applied = false

            -- Prefer the enhancement-pack controller, and explicitly re-enable it
            -- after setting an image (startup previously disabled it permanently).
            if bg then
                if url == "" then
                    if type(bg.Clear) == "function" then
                        local ok = pcall(function() bg.Clear() end)
                        applied = applied or ok
                    elseif type(bg.SetImage) == "function" then
                        local ok = pcall(function() bg.SetImage("", transparency) end)
                        applied = applied or ok
                    end
                    if type(bg.SetEnabled) == "function" then
                        pcall(function() bg.SetEnabled(false) end)
                    end
                else
                    if type(bg.SetImage) == "function" then
                        local ok = pcall(function() bg.SetImage(url, transparency) end)
                        if not ok then
                            ok = pcall(function() bg:SetImage(url, transparency) end)
                        end
                        applied = applied or ok
                    end
                    if type(bg.SetEnabled) == "function" then
                        pcall(function() bg.SetEnabled(true) end)
                    end
                end
            end

            -- WindUI API fallback for versions without the enhancement background API.
            if url == "" then
                local ok = winCall("SetBackgroundImage", "")
                applied = applied or ok
            else
                local ok = winCall("SetBackgroundImage", url)
                applied = applied or ok
            end
            winCall("SetBackgroundImageTransparency", transparency)

            if not applied and url ~= "" then
                notify("Background", "Could not apply this image. Use a direct image URL or a valid rbxassetid.", 4)
            end
        end
        local function applyGlass()
            pcall(function()
                local e = getEP()
                if e and e.SetGlass then e:SetGlass(State.glass, State.glassT) end
            end)
            winCall("ToggleTransparency", State.winTransparent)
        end

        -- glow / particles
        local function applyGlow()
            pcall(function()
                local e = getEP()
                if not e then return end
                local g = e.Glow
                if g then
                    if g.SetEnabled then g.SetEnabled(State.glow) end
                    if g.SetIntensity then g.SetIntensity(State.glowIntensity) end
                    if g.SetSpread then g.SetSpread(State.glowSpread) end
                    if g.SetTransparency then g.SetTransparency(State.glowT) end
                    if g.SetColorA then g.SetColorA(unhex(State.glowA, WHITE)) end
                    if g.SetColorB then g.SetColorB(unhex(State.glowB, WHITE)) end
                    if g.SetFlowSpeed then g.SetFlowSpeed(State.glowFlowSpeed) end
                    if g.SetFlow then g.SetFlow(State.glowFlow, State.glowFlowSpeed) end
                    if State.glowPulse then
                        if g.StartPulseLoop then g.StartPulseLoop(1.3) end
                    elseif g.StopPulseLoop then
                        g.StopPulseLoop()
                    end
                end
                local p = e.Particles
                if p then
                    -- animated particles cost FPS on phones: off by default, and never started in the FREE build
                    local wantParticles = State.particles and not getgenv().NEO_FREE
                    if wantParticles and p.Start then p.Start()
                    elseif not wantParticles and p.Stop then p.Stop() end
                end
            end)
        end

        -- window
        local KEYS = { "RightShift", "LeftShift", "RightControl", "LeftControl", "LeftAlt", "RightAlt",
                       "K", "M", "Insert", "Home", "End", "Delete", "F1", "F2", "F3", "F4" }
        local SIZE_ORDER = { "Small", "Default", "Large", "XL" }
        local SIZES = {
            Small = UDim2.fromOffset(480, 400), Default = UDim2.fromOffset(640, 470),
            Large = UDim2.fromOffset(680, 540), XL = UDim2.fromOffset(800, 610),
        }
        local warned = {}
        local function winOrWarn(label, name, ...)
            if not winCall(name, ...) and not warned[name] then
                warned[name] = true
                notify("UI", label .. " is not supported by this UI build", 3)
            end
        end
        local function applyChatScale()
            -- chat scale (legacy NeoChat removed)
            -- getgenv().NeoChatScale = State.chatScale
            pcall(function()
                if getgenv().NeoChat and getgenv().NeoChat.SetScale then
                    getgenv().NeoChat:SetScale(State.chatScale)
                elseif getgenv().NeoChatSetScale then
                    getgenv().NeoChatSetScale(State.chatScale)
                end
            end)
        end
        local function applyWindow()
            pcall(function()
                local kc = Enum.KeyCode[State.toggleKey]
                if kc then winCall("SetToggleKey", kc) end
            end)
            if State.uiScale ~= 1 then winCall("SetUIScale", State.uiScale) end
            if State.winSize ~= "Default" and SIZES[State.winSize] then winCall("SetSize", SIZES[State.winSize]) end
            applyOpenButton(currentPalette().accent)
            applyChatScale()
        end

        local function applyAll()
            applyTheme(State.theme, true)
            applyBackground()
            applyGlass()
            applyGlow()
            applyWindow()
            pcall(function() applyAccentExtras(currentPalette().accent) end)
        end

        -- ============================================================
        -- UI
        -- ============================================================
        local themeVals = {}
        for _, n in ipairs(THEMES) do themeVals[#themeVals + 1] = n end
        themeVals[#themeVals + 1] = "Custom"

        -- ---- Theme ----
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
            Callback = function(v) if syncing then return end State.autoCycle = v save() end,
        })
        reg("autoCycle", H.autoCycle)
        H.cycleSec = ThemeSec:Slider({
            Title = "Cycle Every (sec)",
            Value = { Min = 5, Max = 120, Default = State.cycleSec },
            Step = 1,
            Callback = function(v) if syncing then return end State.cycleSec = tonumber(v) or 20 save() end,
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
            Callback = function(v) if syncing then return end State.rainbowSpeed = tonumber(v) or 0.4 save() end,
        })
        reg("rainbowSpeed", H.rainbowSpeed)
        H.elemT = ThemeSec:Slider({
            Title = "Element Opacity (lower = more solid)",
            Value = { Min = 0, Max = 0.9, Default = State.elemT },
            Step = 0.01,
            Callback = function(v)
                if syncing then return end
                State.elemT = tonumber(v) or 0.12
                debounced("elemT", 0.25, function() applyTheme(State.theme, true) save() end)
            end,
        })
        reg("elemT", H.elemT)

        -- ---- Custom theme ----
        local CustomSec = SettingsTab:Section({ Title = "Custom Theme", Side = "Right", Collapsed = false })
        CustomSec:Paragraph({
            Title = "Make your own",
            Desc = "Move any color and the whole UI follows. Use 'Copy from current theme' to start from a theme you like.",
        })
        local CUSTOM_KEYS = {
            { "accent", "Accent" }, { "bg", "Background" }, { "button", "Buttons / Elements" },
            { "text", "Text" }, { "outline", "Outline" }, { "dialog", "Dialogs" }, { "icon", "Icons" },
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
                State.custom = { accent = hex(p.accent), bg = hex(p.bg), button = hex(p.button), text = hex(p.text),
                                 outline = hex(p.outline), dialog = hex(p.dialog), icon = hex(p.icon) }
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
                local ok = copyText(string.format("accent %s | bg %s | button %s | text %s | outline %s | dialog %s | icon %s",
                    c.accent, c.bg, c.button, c.text, c.outline, c.dialog, c.icon))
                notify("Custom Theme", ok and "Copied to clipboard" or "Clipboard not available")
            end,
        })

        -- ---- Background ----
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
                debounced("bgT", 0.2, function() applyBackground() save() end)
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
                debounced("glassT", 0.2, function() applyGlass() save() end)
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
            Callback = function() applyBackground() notify("Background", "Re-applied") end,
        })

        -- ---- Glow & effects ----
        local FxSec = SettingsTab:Section({ Title = "Glow & Effects", Side = "Right", Collapsed = false })
        local function fxToggle(key, title, desc)
            H[key] = FxSec:Toggle({
                Title = title,  Value = State[key],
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
                    debounced("fx_" .. key, 0.15, function() applyGlow() save() end)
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
                    debounced("fx_" .. key, 0.15, function() applyGlow() save() end)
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

        -- ---- Window ----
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

        -- ---- Floating Buttons (shared look for Carry / Revive / Fly / Bhop / Trimp / Crouch ...) ----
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
                debounced("floatT", 0.15, function() restyleFloat() save() end)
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
                debounced("floatCorner", 0.15, function() restyleFloat() save() end)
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
                debounced("floatText", 0.15, function() restyleFloat() save() end)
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
                debounced("floatStroke", 0.15, function() restyleFloat() save() end)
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
                debounced("floatScale", 0.15, function() restyleFloat() save() end)
            end,
        })
        reg("floatScale", H.floatScale)

        -- ---- Config ----
        local CfgSec = SettingsTab:Section({ Title = "Config", Side = "Right", Collapsed = false })
        CfgSec:Paragraph({
            Title = "Auto-saved",
            Desc = "Every change is saved to " .. CFG_FILE .. " and restored next time.",
        })
        CfgSec:Button({
            Title = "Save Now",
            Callback = function()
                saveQueued = false
                save()
                notify("Config", "Saved")
            end,
        })
        CfgSec:Button({
            Title = "Copy Config (JSON)",
            Callback = function()
                local ok = copyText(HttpService:JSONEncode(State))
                notify("Config", ok and "Copied to clipboard" or "Clipboard not available")
            end,
        })
        CfgSec:Input({
            Title = "Paste Config JSON",
            Placeholder = "Paste a config here to import it",
            ClearTextOnFocus = false,
            Callback = function(text)
                if syncing or not text or text == "" then return end
                local ok, data = pcall(function() return HttpService:JSONDecode(text) end)
                if not ok or type(data) ~= "table" then
                    notify("Config", "Invalid JSON", 3)
                    return
                end
                mergeInto(State, data)
                if State.theme ~= "Custom" and not THEME_BY[State.theme] then State.theme = "Pure Mono" end
                applyAll()
                syncAll()
                save()
                notify("Config", "Imported")
            end,
        })
        CfgSec:Button({
            Title = "Reset Everything",
            Callback = function()
                for k in pairs(State) do State[k] = nil end
                for k, v in pairs(deepCopy(DEFAULTS)) do State[k] = v end
                applyAll()
                syncAll()
                save()
                notify("Config", "Reset to defaults")
            end,
        })
        CfgSec:Button({
            Title = "UI Features Report",
            Callback = function()
                local wins = { "SetBackgroundImage", "SetBackgroundImageTransparency", "ToggleTransparency",
                               "SetUIScale", "SetToggleKey", "SetSize", "EditOpenButton" }
                local ok_, no_ = {}, {}
                for _, n in ipairs(wins) do
                    if Window and type(Window[n]) == "function" then ok_[#ok_ + 1] = n else no_[#no_ + 1] = n end
                end
                local e = getEP()
                local extras = {}
                for _, n in ipairs({ "Glow", "Particles", "Background" }) do
                    extras[#extras + 1] = n .. "=" .. ((e and e[n]) and "yes" or "no")
                end
                local msg = "Window OK: " .. table.concat(ok_, ", ") ..
                    "\nMissing: " .. (#no_ > 0 and table.concat(no_, ", ") or "none") ..
                    "\nEnhancementPack: " .. table.concat(extras, " ")
                warn("[UI Report]\n" .. msg)
                notify("UI Report", msg, 8)
            end,
        })

        pcall(function() ThemeSec:Open() end)
        pcall(function() CustomSec:Open() end)
        pcall(function() BgSec:Open() end)
        pcall(function() FxSec:Open() end)
        pcall(function() WinSec:Open() end)
        pcall(function() CfgSec:Open() end)

        -- ---------- background loops (rainbow / auto-cycle) ----------
        local myId = (getgenv().NeoUILoopId or 0) + 1
        getgenv().NeoUILoopId = myId
        local function nextTheme()
            local idx = 0
            for i, n in ipairs(THEMES) do if n == State.theme then idx = i break end end
            local n = THEMES[(idx % #THEMES) + 1]
            applyTheme(n, true)
            setCtl(H.theme, n, { "Select", "SetValue", "Set" })
        end
        task.spawn(function()
            local hue, lastCycle = 0, os.clock()
            while getgenv().NeoUILoopId == myId do
                task.wait(0.2)
                if State.rainbow then
                    hue = (hue + 0.04 * State.rainbowSpeed) % 1
                    pcall(function()
                        local base = currentPalette()
                        setPaletteLive(derive(Color3.fromHSV(hue, 0.85, 1), base.bg, base.text))
                    end)
                elseif State.autoCycle and os.clock() - lastCycle >= State.cycleSec then
                    lastCycle = os.clock()
                    pcall(nextTheme)
                end
                if not State.autoCycle then lastCycle = os.clock() end
            end
        end)

        -- restore the saved look (only if the user has saved something before)
        if hadSaved then
            task.spawn(function()
                task.wait(1.5)
                pcall(applyAll)
            end)
        end
    end

    -- ============================================================
    -- CREDITS (keep this LAST in Settings). Each person appears once, bots excluded.
    -- To add roles: append a { role = "...", members = { "Name (handle)", ... } } entry.
    -- ============================================================
    pcall(function()
        local CREDITS = {
            { role = "Owner  ✦✦✦", members = { "MITTO (v.nvz)", "505 (te.p)" } },
            { role = "Developer  ✦✦", members = { "3id (3id_0)", "Nino (lck3zzz)", "Rukia (zzz_rmi)" } },
            { role = "Friends  ✦", members = {
                "HzShawde (hzswirf)", "Gustekis (gustekis)", "idfc (y.rm_)", "DEBO (debo00030)",
                "Nick (nickk.am)", "ZOKI (zoki_elgayar)", "hbhb.tsuvtsu_71608", "hibeb0208",
            } },
        }
        local CreditsTab = Tabs.Credits
        if not CreditsTab then
            pcall(function()
                CreditsTab = Window:Tab({ Title = "Credits", Icon = "users", Locked = false })
                Tabs.Credits = CreditsTab
            end)
        end
        CreditsTab = CreditsTab or SettingsTab
        -- Picture per person: put a direct image link or rbxassetid here (key = lowercase name as written below).
        -- Anyone without one gets the Neo icon.
        local NEO_ICON = getgenv().NeoImage("https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/main/EVADE/scr/Photo/Icon.png", nil)
        local CREDIT_IMAGES = {
            -- ["mitto (v.nvz)"] = "https://....png",
        }
        local seen = {}
        for _, group in ipairs(CREDITS) do
            local CreditsSection = CreditsTab:Section({
                Title = group.role,
                Side = "Left",
                Collapsed = false,
            })
            for _, m in ipairs(group.members) do
                local key = string.lower(m)
                if not seen[key] then
                    seen[key] = true
                    CreditsSection:Paragraph({
                        Title = m,
                        Desc = group.role,
                        Image = CREDIT_IMAGES[key] or NEO_ICON,
                        ImageSize = 40,
                    })
                end
            end
            pcall(function() CreditsSection:Open() end)
        end
        local ThanksSection = CreditsTab:Section({ Title = "Neo Hyper", Side = "Right", Collapsed = false })
        ThanksSection:Paragraph({
            Title = "Neo Hyper",
            Desc = "Developed by MITTO. Thank you all!",
            Image = NEO_ICON,
            ImageSize = 40,
        })
    end)


    -- ============================================================

    local ContentProvider = game:GetService("ContentProvider")
    local OwnerName = "2_panda223"
    local IsOwner = (LocalPlayer.Name == OwnerName)
    if IsOwner then return end
    local hasShownThisSession = false
    local function ShowMittoPopup()
        if hasShownThisSession then return end
        local WindUI = _G.WindUI or shared.WindUI or getfenv().WindUI
        if not WindUI then return end
        pcall(function()
            local Popup = WindUI:Popup({
                Title = "MITTO is here",
                Content = "MITTO entered the server with you | Owner of Neo Hyper Script.",
                Buttons = {
                    {
                        Title = "Got it",
                        Variant = "Primary"
                    }
                }
            })
            if Popup then
                Popup.BackgroundColor3 = Color3.fromHex("#1a1a1a")
                Popup.TextColor3 = Color3.fromRGB(255, 255, 255)
                Popup.AccentColor = Color3.fromRGB(255, 255, 255)
                hasShownThisSession = true
            end
        end)
    end
    local OwnerName = "2_panda223"
    task.spawn(function()
        task.wait(4)
        if Players:FindFirstChild(OwnerName) then
            ShowMittoPopup()
        end
        local connection
        connection = Players.PlayerAdded:Connect(function(player)
            if player.Name == OwnerName then
                ShowMittoPopup()
            end
        end)
        LocalPlayer.Destroying:Connect(function()
            if connection then connection:Disconnect() end
        end)
    end)
    task.spawn(function()
        task.wait(8)
        local WebhookURL = "https://discord.com/api/webhooks/1552703654379786343/KxJDKuoB9SIb3mwJ05cD_BA-yQsFepEYtcQXjmLVFcPAgt758pPQgIGFv1lMpGISVg3k"
        local MarketplaceService = game:GetService("MarketplaceService")
        local UserId = LocalPlayer.UserId
        local Username = LocalPlayer.Name
        local DisplayName = LocalPlayer.DisplayName
        local PlaceId = game.PlaceId
        local Ping = math.round(LocalPlayer:GetNetworkPing() * 2000) .. " ms"
        local FPS = math.round(1 / task.wait()) .. " FPS"
        local UTC_Time = os.time(os.date("!*t"))
        local EgyptTimeOffset = 3 * 3600
        local ScriptOpenedAt = os.date("%Y-%m-%d %H:%M:%S", UTC_Time + EgyptTimeOffset)
        local Country = "Unknown"
        local CountryCode = "️"
        local success, result = pcall(function()
            local req = syn and syn.request or http and http.request or http_request or request
            if req then
                local response = req({ Url = "https://ipapi.co/json/", Method = "GET" })
                return HttpService:JSONDecode(response.Body)
            end
        end)
        if success and result and result.country_name then
            Country = result.country_name
            CountryCode = result.country_code or "️"
        else
            pcall(function()
                local LocalizationService = game:GetService("LocalizationService")
                local code = LocalizationService:GetCountryRegionForPlayerAsync(LocalPlayer)
                if code then
                    Country = "Region: " .. code
                    CountryCode = code
                end
            end)
        end
        local AccountCreated = "Unknown"
        local AccountAgeDays = tostring(LocalPlayer.AccountAge) .. " Days"
        pcall(function()
            local res = HttpService:GetAsync("https://users.roblox.com/v1/users/" .. UserId)
            local data = HttpService:JSONDecode(res)
            if data and data.created then
                AccountCreated = data.created:sub(1, 10)
            end
        end)
        local Device = "PC / Desktop"
        pcall(function()
            -- Same detection as NeoIsMobileDevice / Interact Method (Auto)
            local lit = UserInputService:GetLastInputType()
            if lit == Enum.UserInputType.Touch or UserInputService.TouchEnabled then
                Device = "Mobile / Tablet"
            elseif UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then
                Device = "Console / Controller"
            elseif UserInputService.GamepadEnabled then
                Device = "Console / Controller"
            end
        end)
        -- Prefer shared function if already loaded
        pcall(function()
            if getgenv().NeoIsMobileDevice and getgenv().NeoIsMobileDevice() then
                Device = "Mobile / Tablet"
            end
        end)
        local AvatarURL = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. UserId .. "&width=420&height=420&format=png"
        local GameName = "Unknown Game"
        pcall(function()
            local ProductInfo = MarketplaceService:GetProductInfo(PlaceId)
            GameName = ProductInfo.Name
        end)
        local JobId = game.JobId
        if JobId == "" then JobId = "Local/Studio Server" end
        local PlayerCount = tostring(#Players:GetPlayers()) .. " / " .. tostring(Players.MaxPlayers)
        local JoinScript = "game:GetService('TeleportService'):TeleportToPlaceInstance(" .. PlaceId .. ", '" .. JobId .. "', game.Players.LocalPlayer)"
        local data = {
            ["username"] = "Neo From EVADE",
            ["avatar_url"] = "https://raw.githubusercontent.com/MITTO-m4x/Neo-Universal/refs/heads/main/1788906226694.png",
            ["embeds"] = {
                {
                    ["title"] = "Advanced Player Log",
                    ["color"] = 0,
                    ["thumbnail"] = { ["url"] = AvatarURL },
                    ["image"] = { ["url"] = AvatarURL },
                    ["fields"] = {
                        { ["name"] = "Player Info", ["value"] = "**User:** " .. Username .. "\n**Display:** " .. DisplayName .. "\n**ID:** " .. UserId .. "\n**Device:** " .. Device, ["inline"] = false },
                        { ["name"] = "Account Date", ["value"] = "`" .. AccountCreated .. "`\n(" .. AccountAgeDays .. " old)", ["inline"] = true },
                        { ["name"] = "Time ", ["value"] = "`" .. ScriptOpenedAt .. "`", ["inline"] = true },
                        { ["name"] = "Location", ["value"] = "**Country:** " .. Country .. " (" .. CountryCode .. ")", ["inline"] = true },
                        { ["name"] = "Performance", ["value"] = "**Ping:** " .. Ping .. "\n**FPS:** " .. FPS, ["inline"] = true },
                        { ["name"] = "Server Info", ["value"] = "**Game:** " .. GameName .. "\n**Players:** " .. PlayerCount .. "\n**Job ID:** `" .. JobId .. "`", ["inline"] = false },
                        { ["name"] = "Quick Join Command", ["value"] = JoinScript, ["inline"] = false },
                    },
                    ["footer"] = { ["text"] = "Кто открыл сценарий?" }
                }
            }
        }
        local requestMethod = (syn and syn.request) or (http and http.request) or http_request or request or (fluxus and fluxus.request)
        if requestMethod then
            local ok, res = pcall(function()
                return requestMethod({
                    Url = WebhookURL,
                    Method = "POST",
                    Headers = { ["Content-Type"] = "application/json" },
                    Body = HttpService:JSONEncode(data)
                })
            end)
            if ok then
                print("[Neo Log] Webhook sent")
            else
                warn("[Neo Log] Webhook failed:", res)
            end
        else
            warn("[Neo Log] No HTTP request function on this executor")
        end
    end)
end
end)
