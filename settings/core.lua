-- agent Neo studio | Update helpers: settings/core.lua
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
      do
        return
      end
      task.wait(0.6)
      pcall(function()
        local roots = {}
        pcall(function()
          if gethui then table.insert(roots, gethui()) end
        end)
        pcall(function()
          for _, child in ipairs(cg:GetChildren()) do
            local n = string.lower(child.Name)
            if n:find("wind") or n:find("neo") or n:find("hyper") then table.insert(roots, child) end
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

      local function notify(t, c, d)
        if WindUI and WindUI.Notify then
          pcall(function() WindUI:Notify({ Title = t, Content = c, Duration = d or 2 }) end)
        end
      end
      local function hex(c)
        return string.format(
          "#%02X%02X%02X",
          math.floor(c.R * 255 + 0.5),
          math.floor(c.G * 255 + 0.5),
          math.floor(c.B * 255 + 0.5)
        )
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
        for k, v in pairs(t) do
          o[k] = deepCopy(v)
        end
        return o
      end
      local function copyText(s)
        local f = setclipboard or toclipboard or (syn and syn.write_clipboard)
        if f then return pcall(f, s) end
        return false
      end

      local function derive(accent, bg, text)
        local light = lum(bg) > 0.6
        return {
          accent = accent,
          bg = bg,
          text = text,
          button = light and bg:Lerp(accent, 0.12):Lerp(BLACK, 0.04) or bg:Lerp(accent, 0.20):Lerp(WHITE, 0.03),
          outline = accent:Lerp(bg, light and 0.35 or 0.5),
          dialog = light and bg:Lerp(WHITE, 0.5) or bg:Lerp(BLACK, 0.28),
          icon = accent:Lerp(text, 0.2),
          placeholder = text:Lerp(bg, 0.55),
        }
      end

      local THEMES, THEME_BY = {}, {}
      local function addDef(name, pal)
        pal.placeholder = pal.placeholder or pal.text:Lerp(pal.bg, 0.55)
        THEMES[#THEMES + 1] = name
        THEME_BY[name] = pal
      end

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
          accent = unhex(t[2], WHITE),
          bg = unhex(t[3], BLACK),
          button = unhex(t[4], BLACK),
          text = unhex(t[5], WHITE),
          outline = unhex(t[6], WHITE),
          dialog = unhex(t[7], BLACK),
          icon = unhex(t[8], WHITE),
        })
      end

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

      local DEFAULTS = {
        theme = "Pure Mono",
        elemT = 0.12,
        custom = {
          accent = "#FF7018",
          bg = "#22160E",
          button = "#482814",
          text = "#FFF5E6",
          outline = "#914818",
          dialog = "#1E130C",
          icon = "#FF842A",
        },
        bgPreset = "Solid Color (no image)",
        bgUrl = "",
        bgT = 0.55,
        glass = false,
        glassT = 0.78,
        winTransparent = true,
        floatFollow = true,
        floatT = 0.1,
        floatCorner = 0.2,
        floatText = 14,
        floatStroke = 2,
        floatScale = 1,
        glow = true,
        glowIntensity = 1.1,
        glowSpread = 36,
        glowT = 0.40,
        glowPulse = false,
        glowA = "#FF7018",
        glowB = "#BE48FF",
        glowFlow = false,
        glowFlowSpeed = 1.6,
        particles = false,
        followAccent = true,
        openBtnFollow = true,
        showOpen = true,
        autoCycle = false,
        cycleSec = 20,
        rainbow = false,
        rainbowSpeed = 0.4,
        uiScale = 1,
        toggleKey = "RightShift",
        winSize = "Default",
        chatScale = 1,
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

      local H, REG, syncing = {}, {}, false
      local function reg(stateKey, ctl, sub) REG[#REG + 1] = { key = stateKey, ctl = ctl, sub = sub } end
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

      local function getEP() return getgenv().NeoEnhancementPack or (Window and Window.EnhancementPack) end
      local function winCall(name, ...)
        local f = Window and Window[name]
        if type(f) ~= "function" then return false end
        local args = table.pack(...)
        return (pcall(function() return f(Window, table.unpack(args, 1, args.n)) end))
      end

      local function applyOpenButton(accent)
        pcall(
          function()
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
          end
        )
      end

      local function registerTheme(name, p)
        pcall(
          function()
            WindUI:AddTheme({
              Name = name,
              Accent = p.accent,
              Background = p.bg,
              Button = p.button,
              Text = p.text,
              Outline = p.outline,
              Dialog = p.dialog,
              Icon = p.icon,
              Placeholder = p.placeholder or p.text:Lerp(p.bg, 0.55),
              Toggle = p.accent,
              Slider = p.accent,
              Checkbox = p.accent,
              ElementBackground = p.button,
              ElementBackgroundTransparency = State.elemT,
            })
          end
        )
      end

      local function customPalette()
        local c = State.custom
        local bg, text = unhex(c.bg, BLACK), unhex(c.text, WHITE)
        return {
          accent = unhex(c.accent, WHITE),
          bg = bg,
          button = unhex(c.button, BLACK),
          text = text,
          outline = unhex(c.outline, WHITE),
          dialog = unhex(c.dialog, BLACK),
          icon = unhex(c.icon, WHITE),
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
        pcall(function()
          if getgenv().NeoApplyWindowTags then getgenv().NeoApplyWindowTags(accent) end
        end)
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

        if bg then
          if url == "" then
            if type(bg.Clear) == "function" then
              local ok = pcall(function() bg.Clear() end)
              applied = applied or ok
            elseif type(bg.SetImage) == "function" then
              local ok = pcall(function() bg.SetImage("", transparency) end)
              applied = applied or ok
            end
            if type(bg.SetEnabled) == "function" then pcall(function() bg.SetEnabled(false) end) end
          else
            if type(bg.SetImage) == "function" then
              local ok = pcall(function() bg.SetImage(url, transparency) end)
              if not ok then ok = pcall(function() bg:SetImage(url, transparency) end) end
              applied = applied or ok
            end
            if type(bg.SetEnabled) == "function" then pcall(function() bg.SetEnabled(true) end) end
          end
        end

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

            local wantParticles = State.particles and not getgenv().NEO_FREE
            if wantParticles and p.Start then
              p.Start()
            elseif not wantParticles and p.Stop then
              p.Stop()
            end
          end
        end)
      end

      local KEYS = {
        "RightShift",
        "LeftShift",
        "RightControl",
        "LeftControl",
        "LeftAlt",
        "RightAlt",
        "K",
        "M",
        "Insert",
        "Home",
        "End",
        "Delete",
        "F1",
        "F2",
        "F3",
        "F4",
      }
      local SIZE_ORDER = { "Small", "Default", "Large", "XL" }
      local SIZES = {
        Small = UDim2.fromOffset(480, 400),
        Default = UDim2.fromOffset(640, 470),
        Large = UDim2.fromOffset(680, 540),
        XL = UDim2.fromOffset(800, 610),
      }
      local warned = {}
      local function winOrWarn(label, name, ...)
        if not winCall(name, ...) and not warned[name] then
          warned[name] = true
          notify("UI", label .. " is not supported by this UI build", 3)
        end
      end
      local function applyChatScale()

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

      local themeVals = {}
      for _, n in ipairs(THEMES) do
        themeVals[#themeVals + 1] = n
      end
      themeVals[#themeVals + 1] = "Custom"
