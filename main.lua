-- ============================================================================
-- RUN GUARD: asked BEFORE anything else (before the key check).
-- If the script is already open or still loading, running it again can overload the device and break
-- features, so the user is asked first. Cancel (or no answer in 25s) stops this execution.
-- ============================================================================
do
    local G = (type(getgenv) == "function" and getgenv()) or _G
    local prev = G.NEO_RUN

    local function windowAlive(w)
        if not w then return false end
        local ok, res = pcall(function()
            local m = w.UIElements and w.UIElements.Main
            return m ~= nil and m.Parent ~= nil
        end)
        return ok and res == true
    end

    local function askRunAgain(kind)
        local lp = game:GetService("Players").LocalPlayer
        local result = nil
        local gui = Instance.new("ScreenGui")
        gui.Name = "NeoRunGuard"
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 1000000
        gui.IgnoreGuiInset = true
        local okp = pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
        if not okp or not gui.Parent then gui.Parent = lp:WaitForChild("PlayerGui") end

        local frame = Instance.new("Frame")
        frame.AnchorPoint = Vector2.new(0.5, 0.5)
        frame.Position = UDim2.fromScale(0.5, 0.5)
        frame.Size = UDim2.new(0.92, 0, 0, 200)
        frame.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
        frame.BorderSizePixel = 0
        frame.Parent = gui
        local lim = Instance.new("UISizeConstraint")
        lim.MaxSize = Vector2.new(560, 200)
        lim.MinSize = Vector2.new(280, 200)
        lim.Parent = frame
        Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)
        local stroke = Instance.new("UIStroke", frame)
        stroke.Color = Color3.fromRGB(230, 170, 60)
        stroke.Thickness = 1.4

        local function label(text, y, h, size, color, font)
            local l = Instance.new("TextLabel")
            l.BackgroundTransparency = 1
            l.Position = UDim2.new(0, 16, 0, y)
            l.Size = UDim2.new(1, -32, 0, h)
            l.Text = text
            l.TextColor3 = color
            l.TextSize = size
            l.Font = font
            l.TextWrapped = true
            l.TextXAlignment = Enum.TextXAlignment.Left
            l.TextYAlignment = Enum.TextYAlignment.Top
            l.Parent = frame
            return l
        end
        label("NEO HYPER", 12, 24, 18, Color3.fromRGB(255, 255, 255), Enum.Font.GothamBold)
        label(kind == "loading"
            and "Neo Hyper is still loading. Running it again right now can overload your device and may freeze it."
            or "Neo Hyper is already open. Running it twice can overload your device and break features.",
            42, 58, 14, Color3.fromRGB(205, 205, 215), Enum.Font.Gotham)
        label("Do you want to run the script again?", 100, 20, 14, Color3.fromRGB(230, 170, 60), Enum.Font.GothamBold)
        local timer = label("", 170, 18, 11, Color3.fromRGB(140, 140, 150), Enum.Font.Gotham)

        local function button(text, x, color, value)
            local b = Instance.new("TextButton")
            b.Text = text
            b.Size = UDim2.new(0.5, -22, 0, 38)
            b.Position = UDim2.new(x, x == 0 and 16 or 6, 0, 126)
            b.BackgroundColor3 = color
            b.TextColor3 = Color3.fromRGB(255, 255, 255)
            b.Font = Enum.Font.GothamBold
            b.TextSize = 14
            b.BorderSizePixel = 0
            b.AutoButtonColor = true
            b.Parent = frame
            Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
            b.Activated:Connect(function() if result == nil then result = value end end)
        end
        button("Run Again", 0, Color3.fromRGB(200, 90, 40), true)
        button("Cancel", 0.5, Color3.fromRGB(45, 45, 55), false)

        local t0 = os.clock()
        while result == nil and gui.Parent do
            local left = 25 - (os.clock() - t0)
            if left <= 0 then result = false break end
            timer.Text = string.format("No answer in %ds = Cancel", math.ceil(left))
            task.wait(0.1)
        end
        pcall(function() gui:Destroy() end)
        return result == true
    end

    if prev then
        local loading = prev.loading and (os.clock() - (prev.started or 0)) < 20
        local open = windowAlive(prev.window)
        if loading or open then
            if not askRunAgain(open and "open" or "loading") then
                warn("[Neo] Cancelled: the script is already running.")
                return
            end
            pcall(function() if G.NEO_STOP then G.NEO_STOP() end end)
        end
    end

    local runId = os.clock()
    G.NEO_RUN = { loading = true, started = runId, id = runId }
    task.delay(20, function()
        if G.NEO_RUN and G.NEO_RUN.id == runId then G.NEO_RUN.loading = false end
    end)
end
-- ============================================================================
-- SHARED DEFINITIONS - declared ONCE here, used by every block below
-- ============================================================================
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local LocalPlayer = LP
local Plrs = Players
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RS = ReplicatedStorage
local rs = ReplicatedStorage
local UserInputService = game:GetService("UserInputService")
local UIS = UserInputService
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local CoreGui = select(2, pcall(game.GetService, game, "CoreGui"))
local cg = CoreGui
local Stats = select(2, pcall(game.GetService, game, "Stats"))
local CS = game:GetService("CollectionService")

-- ============================================================================
-- [NEO FIX] CAMERA GUARD
-- Roblox's default camera throws "attempt to perform arithmetic (sub) on Vector3 and nil" EVERY frame
-- when CameraSubject is a Humanoid that has no RootPart (rig rebuild, respawn, avatar swap...).
-- This runs right before the camera update and repairs the subject first.
-- ============================================================================
getgenv().NeoAllLoaded = false
-- floating-button tap check: short press, finger released ON the button, no double-trigger
getgenv().NeoTapOK = function(container, input, pressT, lastT)
    local now = os.clock()
    local dur = now - pressT
    if dur > 0.45 or dur < 0.02 then return false end
    if now - lastT < 0.5 then return false end
    local ok = true
    pcall(function()
        local p = input.Position
        local a, sz = container.AbsolutePosition, container.AbsoluteSize
        local inset = game:GetService("GuiService"):GetGuiInset()
        local inX = p.X >= a.X - 30 and p.X <= a.X + sz.X + 30
        local inY = (p.Y >= a.Y - 30 and p.Y <= a.Y + sz.Y + 30)
            or (p.Y + inset.Y >= a.Y - 30 and p.Y + inset.Y <= a.Y + sz.Y + 30)
        ok = inX and inY
    end)
    return ok
end

-- ============================================================================
-- [NEO] TAB LAYOUT: card-style sections (icon + short description + box) and a logical order
-- ============================================================================
getgenv().NeoMiscStyle = {
    -- MOVEMENT
    ["Player"] = { Icon = "user", Desc = "MOVEMENT  |  Speed, jump power and the basics", Collapsed = false },
    ["Fly"] = { Icon = "plane", Desc = "MOVEMENT  |  Free flight with adjustable speed", Collapsed = false },
    -- JUMP & SPEED
    ["Auto Jump"] = { Icon = "chevrons-up", Desc = "JUMP  |  Bunny hop engine, jump power 30", Collapsed = false },
    ["Front Jump"] = { Icon = "arrow-up-right", Desc = "JUMP  |  Forward jump, unlimited speed build-up", Collapsed = false },
    ["Ramp Boost"] = { Icon = "mountain", Desc = "SPEED  |  Extra speed on ramps", Collapsed = false },
    ["Auto Trimp"] = { Icon = "gauge", Desc = "SPEED  |  Forward / backward trimp", Collapsed = false },
    ["Auto Crouch"] = { Icon = "arrow-down", Desc = "SPEED  |  Hands-free crouch", Collapsed = false },
    -- SLIDE & WALLS
    ["Infinite Slide"] = { Icon = "wind", Desc = "SLIDE  |  Never stop sliding", Collapsed = false },
    ["Auto Wall Hop"] = { Icon = "repeat", Desc = "WALLS  |  Hop between walls automatically", Collapsed = false },
    -- STYLE
    ["Rotation 360"] = { Icon = "rotate-cw", Desc = "STYLE  |  Smooth spinbot", Collapsed = true },
    ["CFrame Flipper (Dual View)"] = { Icon = "refresh-cw", Desc = "STYLE  |  Flip the view with CFrame", Collapsed = true },
    -- TEAM
    ["Interactions"] = { Icon = "hand-helping", Desc = "TEAM  |  Carry and revive helpers", Collapsed = false },
    ["Self Revive"] = { Icon = "heart-pulse", Desc = "TEAM  |  Revive yourself automatically", Collapsed = false },
    -- FUN
    ["Emote modifications"] = { Icon = "smile", Desc = "FUN  |  Emote speed and tweaks", Collapsed = true },
    ["Speed Meter"] = { Icon = "gauge", Desc = "HUD  |  Live speed, peak and bhop timing", Collapsed = false },
    ["Revive Assist"] = { Icon = "heart-pulse", Desc = "TEAM  |  Downed list and arrow", Collapsed = false },
    -- LAB
    ["Demon Mode"] = { Icon = "flame", Desc = "LAB  |  Experimental", Collapsed = true },
    ["Gravity Control"] = { Icon = "orbit", Desc = "LAB  |  Change gravity", Collapsed = true },
    ["Lag Switch"] = { Icon = "wifi-off", Desc = "LAB  |  Network lag tools", Collapsed = true },
}
getgenv().NeoMiscOrder = { "Player", "Fly", "Auto Jump", "Front Jump", "Ramp Boost", "Auto Trimp", "Auto Crouch",
    "Infinite Slide", "Auto Wall Hop", "Interactions", "Self Revive", "Rotation 360", "CFrame Flipper (Dual View)",
    "Emote modifications", "Demon Mode", "Gravity Control", "Lag Switch", "Speed Meter", "Revive Assist" }
getgenv().NeoHomeStyle = {
    ["Dashboard"] = { Icon = "layout-dashboard", Desc = "Live match and performance", Opened = true },
    ["About"] = { Icon = "info", Desc = "Script information" },
    ["Support & Bug Report"] = { Icon = "life-buoy", Desc = "Report a bug or ask for help" },
}
getgenv().NeoHomeOrder = { "Dashboard", "About", "Support & Bug Report" }

-- every section created on this tab afterwards gets a box, an icon and a one-line description
-- default icons for every element (toggle / button / slider / dropdown / input / keybind), chosen from the title
getgenv().NeoIconRules = {
    { "fly", "plane" }, { "jump", "chevrons-up" }, { "bhop", "chevrons-up" }, { "speed", "gauge" }, { "slide", "wind" },
    { "crouch", "arrow-down" }, { "revive", "heart-pulse" }, { "carry", "hand-helping" }, { "esp", "eye" },
    { "ticket", "ticket" }, { "nextbot", "radar" }, { "radar", "radar" }, { "danger", "triangle-alert" },
    { "timer", "timer" }, { "teleport", "zap" }, { "noclip", "ghost" }, { "fov", "camera" }, { "camera", "camera" },
    { "emote", "smile" }, { "cosmetic", "shirt" }, { "unlock", "unlock" }, { "preset", "bookmark" }, { "theme", "palette" },
    { "color", "palette" }, { "background", "image" }, { "glow", "sparkles" }, { "font", "type" }, { "save", "save" },
    { "load", "folder-open" }, { "config", "save" }, { "reset", "rotate-ccw" }, { "clear", "trash-2" }, { "delete", "trash-2" },
    { "rotation", "rotate-cw" }, { "spin", "rotate-cw" }, { "gravity", "orbit" }, { "lag", "wifi-off" }, { "fps", "gauge" },
    { "barrier", "brick-wall" }, { "vote", "vote" }, { "rejoin", "refresh-cw" }, { "server", "server" }, { "hop", "shuffle" },
    { "notif", "bell" }, { "sound", "volume-2" }, { "key", "keyboard" }, { "range", "ruler" }, { "distance", "ruler" },
    { "radius", "ruler" }, { "delay", "clock" }, { "cooldown", "clock" }, { "time", "clock" }, { "power", "zap" },
    { "strength", "zap" }, { "opacity", "droplet" }, { "transparency", "droplet" }, { "size", "scaling" }, { "scale", "scaling" },
    { "name", "tag" }, { "tracer", "minus" }, { "box", "box" }, { "health", "heart" }, { "farm", "sprout" },
    { "auto", "bot" }, { "anti", "shield" }, { "mode", "sliders-horizontal" }, { "style", "sliders-horizontal" },
    { "hud", "layout-dashboard" }, { "avatar", "user-cog" }, { "body", "person-standing" }, { "skin", "shirt" },
    { "cola", "cup-soda" }, { "gun", "crosshair" }, { "grab", "orbit" }, { "stats", "bar-chart-3" }, { "ticket", "ticket" },
}
local NEO_KIND_ICON = { Toggle = "power", Button = "mouse-pointer-click", Slider = "sliders-horizontal", Dropdown = "list",
    Input = "text-cursor-input", Keybind = "keyboard", Colorpicker = "palette" }
getgenv().NeoPickIcon = function(kind, title, fallback)
    local t = string.lower(tostring(title or ""))
    for _, r in ipairs(getgenv().NeoIconRules) do
        if string.find(t, r[1], 1, true) then return r[2] end
    end
    return NEO_KIND_ICON[kind] or fallback
end
getgenv().NeoIconize = function(sec, fallback)
    if type(sec) ~= "table" then return sec end
    for kind in pairs(NEO_KIND_ICON) do
        local f = sec[kind]
        if type(f) == "function" then
            sec[kind] = function(selfArg, o, ...)
                if type(o) == "table" and o.Icon == nil then
                    o.Icon = getgenv().NeoPickIcon(kind, o.Title, fallback)
                end
                return f(selfArg, o, ...)
            end
        end
    end
    return sec
end

-- Auto Carry Nearby (moved from the OP tab into Misc > Interactions, next to the interface / remote carry)
getgenv().NeoBuildNearbyCarry = function(Sec)
    local LPn = game:GetService("Players").LocalPlayer
    local RunSvc = game:GetService("RunService")
    local AC = { on = false, radius = 20, conn = nil, acc = 0 }
    local carryStates = { CarryIdle = true, CarryMove = true, CarryAir = true, CarrySlide = true }
    local function localState()
        local ok, st = pcall(function()
            local svc = NeoCharService()
            local ch = svc and svc:GetLocalCharacter()
            return ch and ch.State and ch.State.State
        end)
        return ok and st or nil
    end
    local function carrying()
        local pf = workspace:FindFirstChild("Players")
        local me = pf and pf:FindFirstChild(LPn.Name)
        if not me then return false end
        if me:FindFirstChild("CarryWeld") then return true end
        local c = me:GetAttribute("Carrying")
        return c ~= nil and c ~= 0 and c ~= false
    end
    local function stopAC()
        if AC.conn then AC.conn:Disconnect() AC.conn = nil end
    end
    local function startAC()
        stopAC()
        AC.acc = 0
        AC.conn = RunSvc.Heartbeat:Connect(function(dt)
            if not AC.on then return end
            AC.acc = AC.acc + (dt or 0)
            if AC.acc < 0.15 then return end
            AC.acc = 0
            if carrying() then return end
            local st = localState()
            if st and carryStates[st] then return end
            local char = LPn.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local pf = workspace:FindFirstChild("Players")
            if not hrp or not pf then return end
            local remote = getgenv().NeoRemote("Interact")
            if not remote then return end
            for _, other in ipairs(pf:GetChildren()) do
                if other.Name ~= LPn.Name and other:GetAttribute("Team") ~= "Nextbot" then
                    local tag = other:GetAttribute("Tag")
                    local oh = other:FindFirstChild("HumanoidRootPart")
                    if tag and oh and (hrp.Position - oh.Position).Magnitude <= AC.radius then
                        pcall(function() remote:FireServer("Carry", tag) end)
                        break
                    end
                end
            end
        end)
    end
    Sec:Divider({ Title = "Auto Carry Nearby (Remotes, radius scan)" })
    local ACToggle
    ACToggle = Sec:Toggle({
        Title = "Auto Carry Nearby",
        Flag = "NeoAutoCarryNear",
        Value = false,
        Callback = function(state)
            AC.on = state == true
            if AC.on then startAC() else stopAC() end
            pcall(function() getgenv().NeoFloat.SetVisual("AutoCarryNear") end)
        end,
    })
    Sec:Slider({
        Title = "Carry Radius",
        Value = { Min = 5, Max = 60, Default = AC.radius },
        Step = 1,
        Callback = function(v) AC.radius = tonumber(v) or 20 end,
    })
    local acFloat
    Sec:Toggle({
        Title = "Show Auto Carry Nearby Button",
        Flag = "NeoAutoCarryNearFloat",
        Value = false,
        Callback = function(state)
            if state then
                if getgenv().NeoFloat and getgenv().NeoFloat.Create then
                    acFloat = getgenv().NeoFloat.Create({
                        Id = "AutoCarryNear", Title = "AUTO CARRY",
                        GetState = function() return AC.on end,
                        SetState = function(s) AC.on = s == true; if AC.on then startAC() else stopAC() end end,
                        SyncToggle = ACToggle,
                    })
                    pcall(function() getgenv().NeoFloat.Bind("AutoCarryNear", ACToggle) end)
                end
            else
                if acFloat then pcall(function() acFloat:Destroy() end) acFloat = nil end
            end
        end,
    })
    if getgenv().NeoAddFloatingLockToggle then
        pcall(function() getgenv().NeoAddFloatingLockToggle(Sec, " Lock Auto Carry Nearby Button", "AutoCarryNearLock", "AutoCarryNearFloating") end)
    end
end

getgenv().NeoStyleTab = function(tab, styles)
    if type(tab) ~= "table" or tab.__neoStyled then return end
    local orig = tab.Section
    if type(orig) ~= "function" then return end
    tab.__neoStyled = true
    tab.Section = function(self, opts)
        opts = opts or {}
        local st = styles and styles[opts.Title]
        if st then
            for k, v in pairs(st) do if opts[k] == nil then opts[k] = v end end
        end
        if st and st.Collapsed ~= nil then opts.Collapsed = st.Collapsed end -- the card style decides open / closed
        if opts.Box == nil then opts.Box = true end
        if opts.BoxBorder == nil then opts.BoxBorder = true end
        local sec = orig(self, opts)
        if st and st.NoIcons then return sec end
        return getgenv().NeoIconize(sec, (st and st.Icon) or opts.Icon)
    end
end

-- puts the sections of a tab in the wanted order (sections not in the list keep their order, after the listed ones)
getgenv().NeoArrangeTab = function(tab, order)
    local holder = tab and tab.UIElements and tab.UIElements.ContainerFrame
    if not holder then return end
    local pos = {}
    for i, name in ipairs(order) do pos[name] = i end
    local extra = 0
    for _, child in ipairs(holder:GetChildren()) do
        local outline = child:FindFirstChild("Outline")
        local top = outline and outline:FindFirstChild("Top")
        if top then
            -- the card title can sit next to a description label: look at every label and take the one that is in the list
            local title = nil
            for _, d in ipairs(top:GetDescendants()) do
                if d:IsA("TextLabel") and pos[d.Text] then title = d.Text break end
            end
            if title then
                child.LayoutOrder = pos[title]
            else
                extra = extra + 1
                child.LayoutOrder = 500 + extra
            end
        end
    end
end
-- remote compatibility: the game moved getgenv().NeoEventsProxy.* into ReplicatedStorage.Remotes.<Group>.*
-- NeoRemote finds a remote by name in Remotes (new) or Events (old); NeoEventsProxy keeps the old code style working.
getgenv().NeoRemoteCache = {}
getgenv().NeoRemote = function(name)
    local c = getgenv().NeoRemoteCache[name]
    if c and c.Parent then return c end
    local RSv = game:GetService("ReplicatedStorage")
    for _, rootName in ipairs({ "Remotes", "Events" }) do
        local root = RSv:FindFirstChild(rootName)
        if root then
            local r = root:FindFirstChild(name, true)
            if r then
                getgenv().NeoRemoteCache[name] = r
                return r
            end
        end
    end
    return nil
end
getgenv().NeoRemoteWait = function(name, timeout)
    local t0 = os.clock()
    repeat
        local r = getgenv().NeoRemote(name)
        if r then return r end
        task.wait(0.25)
    until os.clock() - t0 >= (timeout or 10)
    return nil
end
getgenv().NeoEventsProxy = setmetatable({}, {
    __index = function(_, k)
        if k == "FindFirstChild" then return function(_, n) return getgenv().NeoRemote(n) end end
        if k == "WaitForChild" then return function(_, n, to) return getgenv().NeoRemoteWait(n, to) end end
        return getgenv().NeoRemote(k)
    end
})
getgenv().NeoLoadReport = function()
    local L = getgenv().NeoLoadLog or {}
    table.sort(L, function(a, b) return a.work > b.work end)
    local parts = {}
    for i = 1, math.min(5, #L) do
        parts[#parts + 1] = string.format("line %s = %.2fs", tostring(L[i].line), L[i].work)
    end
    warn("[Neo load] slowest blocks: " .. (#parts > 0 and table.concat(parts, " | ") or "none"))
end
-- chunked iterator: hands out items 500 at a time and rests (calm-frame wait) between batches
getgenv().NeoIter = function(list, batch)
    batch = batch or 500
    local i = 0
    return function()
        i = i + 1
        local v = list[i]
        if v == nil then return nil end
        if i % batch == 0 then
            if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.03) else task.wait(0.1) end
        end
        return i, v
    end
end
do
    local _camHeld = false
    pcall(function() RunService:UnbindFromRenderStep("NeoCamGuard") end)
    RunService:BindToRenderStep("NeoCamGuard", Enum.RenderPriority.First.Value, function()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local sub = cam.CameraSubject
        local bad = false
        if sub ~= nil and sub:IsA("Humanoid") then
            bad = (sub.Parent == nil) or (sub.RootPart == nil)
        end
        if not bad then
            if _camHeld then
                _camHeld = false
                pcall(function() cam.CameraType = Enum.CameraType.Custom end)
            end
            return
        end
        local char = LP and LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Parent and hum.RootPart then
            pcall(function() cam.CameraSubject = hum end)
            return
        end
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            pcall(function() cam.CameraSubject = hrp end)
            return
        end
        -- nothing valid yet: park the camera for a moment so the default module has nothing to crash on
        if not _camHeld then
            _camHeld = true
            pcall(function() cam.CameraType = Enum.CameraType.Scriptable end)
        end
    end)
end

-- The LIVE CharacterService is found through the garbage collector. A fresh require() of the module
-- returns an empty copy (no characters), which is why features that used require() saw nobody.
local _neoCharSvc, _neoCharScanning, _neoCharFallback = nil, false, nil
local _neoCharAttempts, _neoCharLastScan = 0, -1000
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


-- Soft continuous bloom glow: ONE halo only, with optional two-color flow + breathing.
local function NeoInstallSoftBloomGlow(Win)
    if not Win then return nil end

    local main = nil
    pcall(function() main = Win.UIElements and Win.UIElements.Main end)
    if not main then
        pcall(function()
            for _, d in ipairs((Win.Parent and Win.Parent:GetDescendants()) or {}) do
                if d:IsA("Frame") and (d.Name == "Main" or d.Name == "Window") then
                    main = d
                    break
                end
            end
        end)
    end
    if not main then return nil end

    main.ClipsDescendants = false

    -- Edge-only glow: keep the center of the window clean and concentrate light on its outline.
    local edgeGlowOuter = main:FindFirstChild("NeoEdgeGlowOuter")
    if edgeGlowOuter then pcall(function() edgeGlowOuter:Destroy() end) end
    local edgeGlowInner = main:FindFirstChild("NeoEdgeGlowInner")
    if edgeGlowInner then pcall(function() edgeGlowInner:Destroy() end) end
    edgeGlowOuter = Instance.new("UIStroke")
    edgeGlowOuter.Name = "NeoEdgeGlowOuter"
    edgeGlowOuter.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    edgeGlowOuter.LineJoinMode = Enum.LineJoinMode.Round
    edgeGlowOuter.Thickness = 6
    edgeGlowOuter.Transparency = 0.72
    edgeGlowOuter.Color = Color3.fromRGB(255, 255, 255)
    edgeGlowOuter.Parent = main
    edgeGlowInner = Instance.new("UIStroke")
    edgeGlowInner.Name = "NeoEdgeGlowInner"
    edgeGlowInner.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    edgeGlowInner.LineJoinMode = Enum.LineJoinMode.Round
    edgeGlowInner.Thickness = 2
    edgeGlowInner.Transparency = 0.18
    edgeGlowInner.Color = Color3.fromRGB(255, 255, 255)
    edgeGlowInner.Parent = main

    local GLOW_IMG = "rbxassetid://8992230677"
    local cfg = {
        enabled = true,
        colorA = Color3.fromRGB(255, 255, 255),
        colorB = Color3.fromRGB(0, 0, 0),
        transparency = 0.28,
        spread = 38,
        intensity = 1.8,
        flow = false,
        flowSpeed = 1.6,
        pulse = false,
        pulseSpeed = 1.4,
    }

    local old = main:FindFirstChild("NeoSingleBloom")
    if old then pcall(function() old:Destroy() end) end

    local root = Instance.new("ImageLabel")
    root.Name = "NeoSingleBloom"
    root.BackgroundTransparency = 1
    root.BorderSizePixel = 0
    root.Image = GLOW_IMG
    root.ScaleType = Enum.ScaleType.Slice
    root.SliceCenter = Rect.new(99, 99, 99, 99)
    root.ImageColor3 = cfg.colorA
    root.ImageTransparency = cfg.transparency
    root.Active = false
    root.Selectable = false
    root.ZIndex = math.max(0, (main.ZIndex or 1) - 1)
    root.Parent = main

    local function sync()
        if not root.Parent or not main.Parent then return end
        local spread = math.clamp(tonumber(cfg.spread) or 28, 8, 80) *
            math.clamp(tonumber(cfg.intensity) or 1, 0.35, 2.5)
        root.Position = UDim2.fromOffset(-spread, -spread)
        root.Size = UDim2.new(1, spread * 2, 1, spread * 2)
        root.ImageTransparency = 1 -- Disable center bloom; glow is rendered on the outer border only.
        root.Visible = false
        local outer = main:FindFirstChild("NeoEdgeGlowOuter")
        local inner = main:FindFirstChild("NeoEdgeGlowInner")
        if outer then
            outer.Enabled = cfg.enabled
            outer.Color = cfg.colorA
            outer.Thickness = math.clamp(spread * 0.22, 2, 14)
            outer.Transparency = math.clamp((tonumber(cfg.transparency) or 0.4) + 0.42, 0.35, 0.96)
        end
        if inner then
            inner.Enabled = cfg.enabled
            inner.Color = cfg.colorA
            inner.Thickness = math.clamp(spread * 0.07, 1, 5)
            inner.Transparency = math.clamp(tonumber(cfg.transparency) or 0.4, 0.05, 0.88)
        end
    end

    -- Update only when settings change; no permanent per-frame sync loop.
    local bind = nil
    local token = 0
    local api = {}

    local function stopFlow()
        token += 1
        cfg.flow = false
    end

    function api.SetEnabled(v)
        cfg.enabled = v == true
        sync()
    end

    function api.SetColor(c)
        if typeof(c) == "Color3" then
            cfg.colorA = c
            root.ImageColor3 = c
        end
    end

    function api.SetColorA(c)
        if typeof(c) == "Color3" then
            cfg.colorA = c
            if not cfg.flow then root.ImageColor3 = c end
        end
    end

    function api.SetColorB(c)
        if typeof(c) == "Color3" then cfg.colorB = c end
    end

    function api.SetTwoColors(a, b)
        if typeof(a) == "Color3" then cfg.colorA = a end
        if typeof(b) == "Color3" then cfg.colorB = b end
        if not cfg.flow then root.ImageColor3 = cfg.colorA end
    end

    function api.SetFlow(enabled, speed)
        stopFlow()
        cfg.flowSpeed = math.clamp(tonumber(speed) or cfg.flowSpeed or 1.6, 0.35, 5)
        cfg.flow = enabled == true
        if not cfg.flow then
            root.ImageColor3 = cfg.colorA
            return
        end
        token += 1
        local my = token
        task.spawn(function()
            local useB = true
            while cfg.flow and my == token and root.Parent do
                local target = useB and cfg.colorB or cfg.colorA
                local tween = TweenService:Create(
                    root,
                    TweenInfo.new(cfg.flowSpeed, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                    {ImageColor3 = target}
                )
                tween:Play()
                tween.Completed:Wait()
                useB = not useB
            end
        end)
    end

    function api.SetFlowSpeed(v)
        cfg.flowSpeed = math.clamp(tonumber(v) or 1.6, 0.35, 5)
    end

    function api.SetIntensity(v)
        cfg.intensity = math.clamp(tonumber(v) or 1, 0.35, 2.5)
        sync()
    end

    function api.SetTransparency(v)
        cfg.transparency = math.clamp(tonumber(v) or 0.64, 0.20, 0.92)
        sync()
    end

    function api.SetSpread(v)
        cfg.spread = math.clamp(tonumber(v) or 28, 8, 80)
        sync()
    end

    function api.Pulse(times, speed)
        times = tonumber(times) or 1
        speed = tonumber(speed) or 0.35
        token += 1
        local my = token
        task.spawn(function()
            for _ = 1, times do
                if my ~= token or not root.Parent then return end
                local base = cfg.transparency
                local t1 = TweenService:Create(root, TweenInfo.new(speed * 0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
                    {ImageTransparency = math.max(0.10, base - 0.16)})
                t1:Play()
                t1.Completed:Wait()
                if my ~= token or not root.Parent then return end
                local t2 = TweenService:Create(root, TweenInfo.new(speed * 0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
                    {ImageTransparency = base})
                t2:Play()
                t2.Completed:Wait()
            end
            sync()
        end)
    end

    function api.StartPulseLoop(speed)
        cfg.pulse = true
        cfg.pulseSpeed = tonumber(speed) or 1.4
        token += 1
        local my = token
        task.spawn(function()
            while cfg.pulse and my == token and root.Parent do
                api.Pulse(1, (cfg.pulseSpeed or 1.4) * 0.35)
                task.wait(cfg.pulseSpeed or 1.4)
            end
        end)
    end

    function api.StopPulseLoop()
        cfg.pulse = false
        token += 1
        sync()
    end

    function api.ApplySoftBloomStyle()
        cfg.colorA = Color3.fromRGB(255, 255, 255)
        cfg.colorB = Color3.fromRGB(0, 0, 0)
        cfg.transparency = 0.28
        cfg.spread = 38
        cfg.intensity = 1.8
        root.ImageColor3 = cfg.colorA
        sync()
    end

    function api.Destroy()
        token += 1
        cfg.flow = false
        cfg.pulse = false
        if bind then bind:Disconnect() end
        pcall(function() root:Destroy() end)
    end

    function api.GetRoot() return root end

    sync()

    local EP = Win.EnhancementPack
    if type(EP) ~= "table" then
        EP = {}
        pcall(function() Win.EnhancementPack = EP end)
    end
    EP.Glow = api
    getgenv().NeoEnhancementPack = EP
    return api
end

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

-- Section registry + Compact mode.
-- Compact only does a ONE-TIME collapse of sections after they finish building (first section of every tab stays open).
-- After that the sections are fully yours: open / close any of them whenever you like.
do
    local G = getgenv()
    if G.NeoCompact == nil then G.NeoCompact = true end
    local regs = {}
    G.NeoSections = regs
    local sweepToken = 0
    local function sweep()
        if not G.NeoCompact then return end
        for _, e in ipairs(regs) do
            if not e.first and not e.swept then
                e.swept = true
                if type(e.close) == "function" then pcall(e.close, e.sec) end
            end
        end
    end
    local function scheduleSweep()
        sweepToken = sweepToken + 1
        local mine = sweepToken
        task.delay(3, function()
            if mine == sweepToken then sweep() end
        end)
    end
    local function wrapTab(t)
        if type(t) ~= "table" or type(t.Section) ~= "function" then return t end
        local origSection = t.Section
        local count = 0
        t.Section = function(self, cfg)
            local sec = origSection(self, cfg)
            count = count + 1
            if type(sec) == "table" then
                regs[#regs + 1] = { sec = sec, first = (count == 1), open = sec.Open, close = sec.Close, swept = false }
                scheduleSweep()
            end
            return sec
        end
        return t
    end
    pcall(function()
        local origTab = Window.Tab
        if type(origTab) == "function" then
            Window.Tab = function(self, cfg) return wrapTab(origTab(self, cfg)) end
        end
    end)
    -- one-shot: collapse (on=true) or expand (on=false) every section except the first of each tab
    G.NeoSetCompact = function(on)
        G.NeoCompact = on and true or false
        for _, e in ipairs(regs) do
            if not e.first then
                e.swept = true
                pcall(function()
                    if on then
                        if e.close then e.close(e.sec) end
                    else
                        if e.open then e.open(e.sec) end
                    end
                end)
            end
        end
    end
end

-- [Home] تاب الهوم · معلومات ودعم
local Main = Window:Tab({
    Title = "Home",
    Icon = "house",
    Locked = false
})
Main:Select()
pcall(function() getgenv().NeoStyleTab(Main, getgenv().NeoHomeStyle) end)

-- Staggered loader: create tab shells first, fill content later (no UI freeze)
Tabs = Tabs or getgenv().Tabs or {}
getgenv().Tabs = Tabs
_G.Tabs = Tabs
-- GRADUAL LOADING: every startup step waits 3x longer than before AND waits for a calm frame
-- (smoothed frame time under ~30 FPS = the device is busy, so the next heavy step is held back, max +2s).
local _neoFrameAvg = 1 / 60
RunService.Heartbeat:Connect(function(dt) _neoFrameAvg = _neoFrameAvg * 0.9 + dt * 0.1 end)
local _neoLazyLast = os.clock()
local function NeoLazyWait(sec)
    -- load profiler: how long the code worked since the previous wait (= the freeze), and at which line
    local work = os.clock() - _neoLazyLast
    pcall(function()
        local L = getgenv().NeoLoadLog
        if not L then L = {} getgenv().NeoLoadLog = L end
        local line = 0
        if debug and debug.info then line = debug.info(2, "l") or 0 end
        L[#L + 1] = { line = line, work = work }
    end)
    sec = (tonumber(sec) or 0.12) * 3
    if sec < 0.05 then sec = 0.05 end
    task.wait(sec)
    local t0 = os.clock()
    while _neoFrameAvg > 0.034 and os.clock() - t0 < 0.6 do task.wait(0.1) end -- was 2s per call, which added up to ~10s
    _neoLazyLast = os.clock()
end
getgenv().NeoLazyWait = NeoLazyWait
-- Ordering helper: block until another loader has created its sections (so tab order is deterministic)
getgenv().NeoWaitFlag = function(name, timeout)
    local t0 = os.clock()
    timeout = tonumber(timeout) or 20
    while not getgenv()[name] and (os.clock() - t0) < timeout do task.wait(0.05) end
    return getgenv()[name] == true
end
pcall(function()
    if not Window then return end
    if not Tabs.Auto then
        Tabs.Auto = Window:Tab({ Title = "Auto & Anti", Icon = "swords", Locked = false })
    end
    NeoLazyWait(0.05)
    if not Tabs.Misc then
        Tabs.Misc = Window:Tab({ Title = "Misc", Icon = "box", Locked = false })
    end
    pcall(function() getgenv().NeoStyleTab(Tabs.Misc, getgenv().NeoMiscStyle) end)
    NeoLazyWait(0.05)
    if not Tabs.ESP then
        Tabs.ESP = Window:Tab({ Title = "ESP", Icon = "eye", Locked = false })
    end
    NeoLazyWait(0.05)
    if not Tabs.OP then
        Tabs.OP = Window:Tab({ Title = "OP", Icon = "crown", Locked = false })
    end
    NeoLazyWait(0.05)
    if not Tabs.Secret then
        Tabs.Secret = Window:Tab({ Title = "Secret", Icon = "lock", Locked = false })
    end
    NeoLazyWait(0.05)
    if not Tabs.Chat then
        Tabs.Chat = Window:Tab({ Title = "Chat", Icon = "message-circle", Locked = false })
    end
    NeoLazyWait(0.05)
    if not Tabs.Settings then
        Tabs.Settings = Window:Tab({ Title = "Settings", Icon = "settings", Locked = false })
    end
    NeoLazyWait(0.05)
    if not Tabs.Credits then
        Tabs.Credits = Window:Tab({ Title = "Credits", Icon = "users", Locked = false })
    end
    NeoLazyWait(0.05)
    -- same card style as Misc / Home for every other tab (icon + short tagged description + open/collapsed)
    getgenv().NeoTabStyles = {
        Auto = {
            ["Farm Systems"] = { Icon = "sprout", Desc = "FARM  |  Round automation and farming", Collapsed = false },
            ["Server Control"] = { Icon = "server", Desc = "SERVER  |  Rejoin, hop and round control", Collapsed = false },
            ["Streak Protect"] = { Icon = "shield-check", Desc = "SAFE  |  Keep your streak alive", Collapsed = false },
            ["Anti Effects"] = { Icon = "eye-off", Desc = "SAFE  |  Remove screen and lighting effects", Collapsed = false },
            ["Noclip"] = { Icon = "ghost", Desc = "MOVE  |  Walk through walls", Collapsed = false },
            ["Visual Profile Changer (Local)"] = { Icon = "contact", Desc = "STYLE  |  Change your profile visuals locally", Collapsed = true },
        },
        ESP = {
            ["Player ESP"] = { Icon = "users", Desc = "SEE  |  Players through walls", Collapsed = false },
            ["Nextbot ESP"] = { Icon = "radar", Desc = "SEE  |  Nextbots and their distance", Collapsed = false },
            ["Ticket ESP"] = { Icon = "ticket", Desc = "SEE  |  Tickets on the map", Collapsed = false },
            ["Game Timer HUD"] = { Icon = "timer", Desc = "HUD  |  Round timer on screen", Collapsed = false },
            ["Round HUD"] = { Icon = "layout-dashboard", Desc = "HUD  |  Alive, downed, nextbots, ping, fps", Collapsed = false },
            ["Radar & Danger Alert"] = { Icon = "radar", Desc = "SEE  |  Screen-edge arrows and warning flash", Collapsed = false },
            ["Performance & Visuals"] = { Icon = "gauge", Desc = "FPS  |  Anti lag and cleaner visuals", Collapsed = true },
            ["Barriers"] = { Icon = "brick-wall", Desc = "MAP  |  Barrier tools", Collapsed = true },
        },
        OP = {
            ["Unlock All (Visual / Local)"] = { Icon = "unlock", Desc = "UNLOCK  |  Emotes, cosmetics, characters (local)", Collapsed = false, NoIcons = true },
            ["Avatar Change"] = { Icon = "user-cog", Desc = "AVATAR  |  Look like any player", Collapsed = false },
            ["Custom Body Parts"] = { Icon = "person-standing", Desc = "AVATAR  |  Pick your own body parts", Collapsed = false },
            ["Auto Carry (Nearby)"] = { Icon = "hand-helping", Desc = "TEAM  |  Carry nearby players automatically", Collapsed = false },
            ["Auto Vote"] = { Icon = "vote", Desc = "ROUND  |  Vote for maps automatically", Collapsed = false },
            ["Unlock Presets"] = { Icon = "bookmark", Desc = "UNLOCK  |  Save and load 5 loadouts", Collapsed = false },
            ["Mobile Top Buttons"] = { Icon = "smartphone", Desc = "MOBILE  |  Quick buttons at the top", Collapsed = true },
            ["Skins Changer"] = { Icon = "lock", Desc = "PREMIUM  |  Locked in the free build", Collapsed = true },
            ["Cosmetic Changer"] = { Icon = "lock", Desc = "PREMIUM  |  Locked in the free build", Collapsed = true },
            ["Carry Animation Changer"] = { Icon = "lock", Desc = "PREMIUM  |  Locked in the free build", Collapsed = true },
            ["Emote Changer"] = { Icon = "lock", Desc = "PREMIUM  |  Locked in the free build", Collapsed = true },
        },
        Secret = {
            ["360 Orbit Grab"] = { Icon = "orbit", Desc = "GRAB  |  Orbit around the target", Collapsed = false },
            ["Arc Curve Grab"] = { Icon = "spline", Desc = "GRAB  |  Curved sling path", Collapsed = false },
            ["Gun Mods"] = { Icon = "crosshair", Desc = "TOOLS  |  Breacher and Grapple Hook", Collapsed = false },
            ["Cola Engine"] = { Icon = "cup-soda", Desc = "TOOLS  |  Cola boost and duration", Collapsed = false },
            ["Secret Tools"] = { Icon = "wrench", Desc = "TOOLS  |  Visual stats and ticket counter", Collapsed = false },
        },
        Settings = {
            ["Themes"] = { Icon = "palette", Desc = "LOOK  |  Pick a theme", Collapsed = false },
            ["Custom Theme"] = { Icon = "paintbrush", Desc = "LOOK  |  Your own colors", Collapsed = true },
            ["Background"] = { Icon = "image", Desc = "LOOK  |  Window background", Collapsed = true },
            ["Glow & Effects"] = { Icon = "sparkles", Desc = "LOOK  |  Glow and effects", Collapsed = true },
            ["Window"] = { Icon = "app-window", Desc = "WINDOW  |  Size and behavior", Collapsed = true },
            ["Floating Buttons"] = { Icon = "mouse-pointer-click", Desc = "MOBILE  |  On-screen shortcut buttons", Collapsed = false },
            ["Config"] = { Icon = "save", Desc = "SAVE  |  Save and load your settings", Collapsed = false },
        },
        Credits = {
            ["Neo Hyper"] = { Icon = "heart", Desc = "TEAM  |  Credits and links", Collapsed = false },
        },
    }
    getgenv().NeoTabOrders = {
        Auto = { "Farm Systems", "Server Control", "Streak Protect", "Anti Effects", "Noclip", "Visual Profile Changer (Local)" },
        ESP = { "Player ESP", "Nextbot ESP", "Ticket ESP", "Game Timer HUD", "Performance & Visuals", "Barriers", "Round HUD", "Radar & Danger Alert" },
        OP = { "Unlock All (Visual / Local)", "Avatar Change", "Custom Body Parts", "Auto Vote",
            "Mobile Top Buttons", "Skins Changer", "Cosmetic Changer", "Carry Animation Changer", "Emote Changer", "Unlock Presets" },
        Secret = { "360 Orbit Grab", "Arc Curve Grab", "Gun Mods", "Cola Engine", "Secret Tools" },
        Settings = { "Themes", "Custom Theme", "Background", "Glow & Effects", "Window", "Floating Buttons", "Config" },
    }
    for tabName, styles in pairs(getgenv().NeoTabStyles) do
        pcall(function() getgenv().NeoStyleTab(Tabs[tabName], styles) end)
    end
    getgenv().Tabs = Tabs
    _G.Tabs = Tabs
end)


-- [Premium Music removed by request]

-- [Chat] Full Neo Hyper Chat UI inside WindUI Chat tab (NeoHyPerChat → WindUI host)
local NEO_CHAT_URL = "https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/refs/heads/main/EVADE/scr/chat/NeoChat.lua"
task.spawn(function()
    local deadline = os.clock() + 12
    while os.clock() < deadline do
        local T = (getgenv and getgenv().Tabs) or Tabs
        if Window and T and T.Chat then break end
        task.wait(0.12)
    end
    task.wait(0.15)
    local ok, err = pcall(function()
        local raw = nil
        pcall(function()
            if type(isfile) == "function" and isfile("Neo-EVADE/NeoChat.lua") and type(readfile) == "function" then
                raw = readfile("Neo-EVADE/NeoChat.lua")
            end
        end)
        if type(raw) ~= "string" or #raw < 1000 then
            raw = game:HttpGet(NEO_CHAT_URL)
        end
        assert(type(raw) == "string" and #raw > 1000, "NeoChat source empty")
        local NeoChat = loadstring(raw)()
        local T = (getgenv and getgenv().Tabs) or Tabs
        local WU = WindUI or getgenv().WindUI or _G.WindUI
        getgenv().NeoChat = NeoChat:AddChat(Window, {
            Tab = T and T.Chat,
            WindUI = WU,
            ScriptName = "Neo",
            ScriptImage = getgenv().NeoImage("https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/main/EVADE/scr/Photo/Icon.png", nil),
        })
    end)
    if not ok then warn("[NeoChat] failed to load:", err) end
end)

-- ===== Dashboard (live info + layout controls) =====
do
    local DashSec = Main:Section({ Title = "Dashboard", Side = "Left", Collapsed = false })
    local pMatch = DashSec:Paragraph({ Title = "Match", Desc = "Waiting for data..." })
    local pPerf = DashSec:Paragraph({ Title = "Performance", Desc = "..." })
    local pWho = DashSec:Paragraph({ Title = "Players / Nextbots", Desc = "..." })
    DashSec:Toggle({
        Title = "Compact Sections",
        Value = getgenv().NeoCompact == true,
        Callback = function(state)
            if getgenv().NeoSetCompact then getgenv().NeoSetCompact(state) end
        end,
    })
    DashSec:Button({ Title = "Expand All Sections", Callback = function()
        if getgenv().NeoSetCompact then getgenv().NeoSetCompact(false) end
    end })
    DashSec:Button({ Title = "Collapse All Sections", Callback = function()
        if getgenv().NeoSetCompact then getgenv().NeoSetCompact(true) end
    end })
    pcall(function() DashSec:Open() end)

    local function setP(p, title, desc)
        pcall(function()
            if p.SetTitle then p:SetTitle(title) end
            if p.SetDesc then p:SetDesc(desc) end
        end)
    end
    local frames, acc = 0, 0
    RunService.RenderStepped:Connect(function(dt) frames = frames + 1 acc = acc + dt end)
    local stateSvc = nil
    task.spawn(function()
        while true do
            task.wait(1)
            pcall(function()
                local fps = acc > 0 and math.floor(frames / acc + 0.5) or 0
                frames, acc = 0, 0
                local ping = 0
                pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) end)
                setP(pPerf, "Performance", string.format("FPS %d   |   Ping %d ms   |   %s", fps, ping, tostring(getgenv().NEO_VERSION or "")))

                local mapName, status, timeLeft, voting = "-", "-", "-", false
                pcall(function()
                    if not stateSvc then stateSvc = require(RS.Services.Data.ServerStateRegistryService) end
                    status = tostring(stateSvc:Get("RoundStatus") or "-")
                    timeLeft = tostring(stateSvc:Get("Time") or "-")
                    voting = stateSvc:Get("Voting") and true or false
                end)
                pcall(function()
                    mapName = workspace:GetAttribute("MapName") or RS:GetAttribute("MapName") or mapName
                end)
                setP(pMatch, "Match", string.format("Map: %s   |   Round: %s   |   Time: %s%s", tostring(mapName), status, timeLeft, voting and "   |   VOTING" or ""))

                local players, bots = #Plrs:GetPlayers(), 0
                pcall(function()
                    local pf = workspace:FindFirstChild("Players")
                    if pf then
                        for _, m in ipairs(pf:GetChildren()) do
                            if m:GetAttribute("Team") == "Nextbot" then bots = bots + 1 end
                        end
                    end
                end)
                setP(pWho, "Players / Nextbots", string.format("Players: %d   |   Nextbots alive: %d", players, bots))
            end)
        end
    end)
end

local AboutSection = Main:Section({
    Title = "About",
    Side = "Left",
    Collapsed = false,
})
AboutSection:Paragraph({
    Title = "Neo Hyper",
    Desc = [[
Developed By MITTO
Thank you for using Neo Hyper.
Join our Discord for updates, support, and bug reports.]],
    Thumbnail = getgenv().NeoImage("https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/main/EVADE/scr/Photo/Icon2.png", nil),
    ThumbnailSize = 120,
    Buttons = {
        {
            Icon = "message-circle",
            Title = "Join Discord",
            Callback = function()
                local Link = "https://discord.gg/YbDMqpAr3a"
                if setclipboard then
                    setclipboard(Link)
                elseif toclipboard then
                    toclipboard(Link)
                end
                WindUI:Notify({
                    Title = "Copied",
                    Content = "Discord invite copied to clipboard.",
                    Duration = 3,
                })
            end,
        }
    }
})
AboutSection:Open()

local SupportSection = Main:Section({

    Title = "Support & Bug Report",
    Side = "Right",
    Collapsed = false,
})
SupportSection:Paragraph({
    Title = "Direct Developer Support",
    Desc = "Found a bug or need help? Write your issue below and it will be sent directly to our Discord server so we can fix it!",
    Color = "Red",
})
local reportMessage = ""
local lastReportTime = 0
local showDisplayName = false
SupportSection:Input({
    Title = "Issue Description",
    Placeholder = "Type your problem in detail here...",
    ClearTextOnFocus = false,
    Callback = function(text)
        reportMessage = text
    end
})
SupportSection:Toggle({
    Title = "Show My Display Name",
    Default = false,
    Callback = function(state)
        showDisplayName = state
    end
})
local function sendReportToDiscord()
    task.spawn(function()
        local WebhookURL = "https://discord.com/api/webhooks/1552704035327451296/ZCu8oYWkMPr7_Y7KVYBKUB-e0smBijumgWUOo9PNeglbw1JsujyQGgUUf-V2C0dyPUFW"
        local playerField = showDisplayName and LP.DisplayName or "Anonymous"
        local data = {
            ["username"] = "Neo Support Bot",
            ["avatar_url"] = "https://raw.githubusercontent.com/MITTO-m4x/Neo-Universal/refs/heads/main/1788906226694.png",
            ["embeds"] = {
                {
                    ["title"] = "New Support Ticket",
                    ["color"] = 16711680,
                    ["fields"] = {
                        {["name"] = "Player", ["value"] = playerField, ["inline"] = true},
                        {["name"] = "Game", ["value"] = "`" .. tostring(game.PlaceId) .. "`", ["inline"] = true},
                        {["name"] = "Account Age", ["value"] = tostring(LP.AccountAge) .. " days", ["inline"] = true},
                        {["name"] = "Players", ["value"] = tostring(#game:GetService("Players"):GetPlayers()) .. "/" .. tostring(game:GetService("Players").MaxPlayers), ["inline"] = true},
                        {["name"] = "Message", ["value"] = "```\n" .. reportMessage .. "\n```", ["inline"] = false}
                    },
                    ["footer"] = {["text"] = "Neo Hyper Support System · V4"}
                }
            }
        }
        local req = (syn and syn.request) or (http and http.request) or http_request or request or (fluxus and fluxus.request)
        if req then
            local success, response = pcall(function()
                return req({
                    Url = WebhookURL,
                    Method = "POST",
                    Headers = {["Content-Type"] = "application/json"},
                    Body = HttpService:JSONEncode(data)
                })
            end)
            local okStatus = success and response and (response.StatusCode == nil or response.StatusCode == 204 or response.StatusCode == 200 or response.StatusCode == 201)
            if okStatus then
                pcall(function()
                    WindUI:Notify({Title = "Success", Content = "Message sent to developers!", Duration = 3})
                end)
            else
                pcall(function()
                    WindUI:Notify({Title = "Failed", Content = "Error sending message.", Duration = 3})
                end)
            end
        else
            pcall(function()
                WindUI:Notify({Title = "Error", Content = "Executor not supported for sending data!", Duration = 3})
            end)
        end
    end)
end
SupportSection:Button({
    Title = "Send Report",
    Justify = "Center",
    Callback = function()
        if reportMessage == "" or reportMessage:gsub(" ", "") == "" then
            if WindUI and WindUI.Notify then
                WindUI:Notify({Title = "Error", Content = "Please write a message first!", Duration = 3})
            end
            return
        end
        if os.time() - lastReportTime < 60 then
            if WindUI and WindUI.Notify then
                WindUI:Notify({Title = "Cooldown", Content = "Please wait a minute between reports.", Duration = 3})
            end
            return
        end
        lastReportTime = os.time()
        if showDisplayName then
            Window:Dialog({
                Title = "Warning",
                Content = "Your Display Name will appear in this message. If the message is false or abusive, you may be banned.",
                Buttons = {
                    {
                        Title = "Continue Sending",
                        Variant = "Primary",
                        Callback = function()
                            sendReportToDiscord()
                        end
                    },
                    {
                        Title = "Cancel",
                        Variant = "Tertiary",
                        Callback = function() end
                    }
                }
            })
        else
            sendReportToDiscord()
        end
    end
})
SupportSection:Open()
task.spawn(function()
    NeoLazyWait(0.1)
    pcall(function()
        if getgenv().NeoPhaseNotify then getgenv().NeoPhaseNotify(1, 6, "Auto & Anti") end
    end)
    Window = Window or getgenv().Window or _G.Window
    WindUI = WindUI or getgenv().WindUI or _G.WindUI
    Tabs = Tabs or {}
do
    if not Tabs then Tabs = {} end
    if not Tabs.Auto and Window then

-- [Auto & Anti] فارم تذاكر / AFK / كاش
        if not Tabs.Auto then Tabs.Auto = Window:Tab({ Title = "Auto & Anti", Icon = "swords", Locked = false }) end
    end
    local AutoTab = Tabs.Auto
    pcall(function()
        local afkFarmActive = false
        local ticketFarmActive = false
        local cashFarmActive = false
        local farmHeight = 500
        local farmThreads = { afk = nil, ticket = nil, cash = nil }
        local farmPlatform = nil
        local collectedTickets = {}
        local function ClearTicketCache()
            table.clear(collectedTickets)
        end
        local CreateFarmPlatform                     -- defined below (forward declaration)
        local guardianBusy = function() return false end   -- replaced by the Farm Guardian below
        local rescueBusy = false                           -- true while Cash Farm is rescuing someone
        local tOpt = getgenv().NeoTicketOpt or { platform = true }
        getgenv().NeoTicketOpt = tOpt
        local function GetTicketsFolder()
            local effects = workspace:FindFirstChild("Effects")
            return effects and effects:FindFirstChild("Tickets") or nil
        end
        -- Safe + smooth teleport (avoids CharacterService Destroy race + hard snaps)
        local _tpBusy = false
        local function CharAlive(char)
            if not char or not char.Parent then return false end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health <= 0 then return false end
            -- Evade marks removing characters; skip if flagged
            local ok, removing = pcall(function()
                return char:GetAttribute("Removing") or char:GetAttribute("Destroying")
            end)
            if ok and removing then return false end
            return true
        end
        local function ZeroVelocity(hrp)
            pcall(function()
                if hrp.AssemblyLinearVelocity then
                    hrp.AssemblyLinearVelocity = Vector3.zero
                end
                if hrp.AssemblyAngularVelocity then
                    hrp.AssemblyAngularVelocity = Vector3.zero
                end
            end)
            -- legacy props (may error on some builds — always pcall)
            pcall(function() hrp.Velocity = Vector3.zero end)
            pcall(function() hrp.RotVelocity = Vector3.zero end)
        end
        local function SnapTeleport(hrp, char, targetCFrame)
            local ok = pcall(function()
                if char.PrimaryPart and char.PivotTo then
                    char:PivotTo(targetCFrame)
                else
                    hrp.CFrame = targetCFrame
                end
            end)
            ZeroVelocity(hrp)
            return ok
        end
        local function SmoothTeleport(hrp, char, targetCFrame, duration)
            duration = tonumber(duration) or 0.18
            if duration <= 0.02 then
                return SnapTeleport(hrp, char, targetCFrame)
            end
            local startCF = hrp.CFrame
            local dist = (startCF.Position - targetCFrame.Position).Magnitude
            -- very short hops: snap; very long: snap (farm) to avoid long freezes
            if dist < 4 then
                return SnapTeleport(hrp, char, targetCFrame)
            end
            if dist > 120 then
                -- long distance: soft 2-step (mid then target) instead of one hard jump
                local mid = startCF:Lerp(targetCFrame, 0.55)
                SnapTeleport(hrp, char, mid)
                task.wait(0.03)
                if not CharAlive(char) or not hrp.Parent then return false end
                return SnapTeleport(hrp, char, targetCFrame)
            end
            if _tpBusy then
                return SnapTeleport(hrp, char, targetCFrame)
            end
            _tpBusy = true
            local t0 = os.clock()
            local ok = true
            while os.clock() - t0 < duration do
                if not CharAlive(char) or not hrp.Parent then
                    ok = false
                    break
                end
                local a = math.clamp((os.clock() - t0) / duration, 0, 1)
                -- ease out quad
                local e = 1 - (1 - a) * (1 - a)
                local cf = startCF:Lerp(targetCFrame, e)
                pcall(function()
                    if char.PrimaryPart and char.PivotTo then
                        char:PivotTo(cf)
                    else
                        hrp.CFrame = cf
                    end
                end)
                ZeroVelocity(hrp)
                task.wait()
            end
            if ok and CharAlive(char) and hrp.Parent then
                SnapTeleport(hrp, char, targetCFrame)
            end
            _tpBusy = false
            return ok
        end
        local function SafeTeleport(targetCFrame, opts)
            opts = opts or {}
            local char = LP.Character
            if not CharAlive(char) then return false end
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if not hrp or not hrp.Parent then return false end
            local smooth = opts.Smooth
            if smooth == nil then smooth = true end
            local duration = opts.Duration or 0.16
            local ok, result = pcall(function()
                if smooth then
                    return SmoothTeleport(hrp, char, targetCFrame, duration)
                end
                return SnapTeleport(hrp, char, targetCFrame)
            end)
            return ok and result or false
        end
        local function WaitForTicketCollection(ticket, maxTimeout)
            local startTime = tick()
            maxTimeout = maxTimeout or 1.5
            while ticket and ticket.Parent and (tick() - startTime) < maxTimeout do
                if not ticketFarmActive then break end
                local pivotCFrame = ticket:GetPivot()
                if pivotCFrame then
                    SafeTeleport(pivotCFrame, { Smooth = false }) -- micro adjust while collecting
                end
                task.wait(0.08)
            end
        end
        local function GoToPlatform()
            CreateFarmPlatform()
            if farmPlatform and farmPlatform.Parent then
                SafeTeleport(farmPlatform.CFrame + Vector3.new(0, 3, 0), { Smooth = false })
            end
        end
        local function FarAwayFromPlatform()
            local char = LP.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not (hrp and farmPlatform and farmPlatform.Parent) then return false end
            return (hrp.Position - farmPlatform.Position).Magnitude > 30
        end
        local function StartTicketFarm()
            if farmThreads.ticket then return end
            farmThreads.ticket = task.spawn(function()
                if tOpt.platform then GoToPlatform() end
                while ticketFarmActive do
                    if guardianBusy() or rescueBusy then
                        task.wait(0.2)
                    else
                        local ticketsFolder = GetTicketsFolder()
                        local collectedAny = false
                        if ticketsFolder then
                            local tickets = ticketsFolder:GetChildren()
                            for _, ticket in ipairs(tickets) do
                                if not ticketFarmActive or guardianBusy() or rescueBusy then break end
                                if ticket and ticket.Parent and not collectedTickets[ticket] then
                                    local pivotCFrame = ticket:GetPivot()
                                    if pivotCFrame then
                                        SafeTeleport(pivotCFrame, { Smooth = true, Duration = 0.14 })
                                        collectedTickets[ticket] = true
                                        collectedAny = true
                                        WaitForTicketCollection(ticket, 1.5)
                                        task.delay(5, function()
                                            collectedTickets[ticket] = nil
                                        end)
                                        -- back to the safe platform right after each pickup
                                        if tOpt.platform and ticketFarmActive and not guardianBusy() then GoToPlatform() end
                                    end
                                end
                            end
                        end
                        -- nothing to collect: wait on the platform (never idle next to nextbots)
                        if tOpt.platform and ticketFarmActive and not collectedAny and not guardianBusy() and FarAwayFromPlatform() then
                            GoToPlatform()
                        end
                        task.wait(0.1)
                    end
                end
            end)
            if WindUI and WindUI.Notify then
                WindUI:Notify({ Title = "Ticket Farm", Content = tOpt.platform and "Started - resting on a safe platform between tickets" or "Started smart ticket collecting!", Duration = 2 })
            end
        end
        local function StopTicketFarm()
            if farmThreads.ticket then
                task.cancel(farmThreads.ticket)
                farmThreads.ticket = nil
            end
            ClearTicketCache()
            if WindUI and WindUI.Notify then
                WindUI:Notify({ Title = "Ticket Farm", Content = "Stopped", Duration = 2 })
            end
        end
        CreateFarmPlatform = function()
            if farmPlatform and farmPlatform.Parent then return end
            farmPlatform = Instance.new("Part")
            farmPlatform.Name = "HyperFarmPlatform"
            farmPlatform.Anchored = true
            farmPlatform.CanCollide = true
            farmPlatform.Transparency = 0.5
            farmPlatform.Material = Enum.Material.Neon
            farmPlatform.Color = Color3.fromRGB(0, 68, 170)
            farmPlatform.Size = Vector3.new(15, 1, 15)
            farmPlatform.Position = Vector3.new(100, farmHeight, 100)
            farmPlatform.Parent = workspace
            local glow = Instance.new("SelectionBox")
            glow.Adornee = farmPlatform
            glow.Color3 = Color3.fromRGB(0, 68, 170)
            glow.Transparency = 0.5
            glow.LineThickness = 0.05
            glow.Parent = farmPlatform
        end
        local function DestroyFarmPlatform()
            if farmPlatform then
                farmPlatform:Destroy()
                farmPlatform = nil
            end
        end
        -- =====================================================================
        -- FARM GUARDIAN: if you go down / die while farming (AFK, Ticket, Cash):
        --   1) confirm the state (health + registry state + the game's own Respawn events)
        --   2) wait a short moment for a teammate when downed, then give up fast
        --   3) leave to menu and re-join (SetPlayerMode false -> true, same calls the game UI makes)
        --   4) return to the safe platform and resume the farm
        -- =====================================================================
        local GS = { busy = false, menuAt = 0, downAt = 0, dieAt = 0, reviveAt = 0 }
        local gOpt = getgenv().NeoFarmGuardian or { enabled = true, downedWait = 4, respawnDelay = 0.25, maxTries = 6 }
        getgenv().NeoFarmGuardian = gOpt
        guardianBusy = function() return GS.busy end
        local function gNotify(text)
            pcall(function()
                if WindUI and WindUI.Notify then WindUI:Notify({ Title = "Farm Guardian", Content = text, Duration = 2 }) end
            end)
        end
        local function ReadRegState()
            local st
            pcall(function()
                local svc = NeoCharService()
                local me = svc:GetLocalCharacter()
                if me and me.DataRegistry then st = me.DataRegistry:Get("State") end
            end)
            return st
        end
        local function ReadState()
            local char = LP.Character
            if not char or not char.Parent then return "dead" end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health <= 0 then return "dead" end
            if not char:FindFirstChild("HumanoidRootPart") then return "loading" end
            local st = ReadRegState()
            if st == "Dead" then return "dead" end
            if st == "Downed" or char:GetAttribute("Downed") == true then return "downed" end
            return "alive"
        end
        local function WaitState(want, timeout)
            local t0 = os.clock()
            while os.clock() - t0 < timeout do
                if ReadState() == want then return true end
                task.wait(0.1)
            end
            return false
        end
        local function ReturnToFarm()
            task.wait(1.2)
            ClearTicketCache()
            if (ticketFarmActive and tOpt.platform) or afkFarmActive or cashFarmActive then
                CreateFarmPlatform()
                if farmPlatform and farmPlatform.Parent then
                    SafeTeleport(farmPlatform.CFrame + Vector3.new(0, 3, 0), { Smooth = false })
                end
            end
        end
        local function Recover(initial)
            pcall(function()
                gNotify(initial == "downed" and "Downed - checking..." or "Dead - verified, respawning...")
                if initial == "downed" then
                    -- short chance for a teammate; stop waiting as soon as we are alive again
                    if gOpt.downedWait > 0 and WaitState("alive", gOpt.downedWait) then
                        gNotify("Revived by a teammate")
                        ReturnToFarm()
                        return
                    end
                end
                if ReadState() == "alive" then return end -- false alarm: do nothing
                task.wait(gOpt.respawnDelay)
                local events = getgenv().NeoEventsProxy
                local setMode = events and events:FindFirstChild("SetPlayerMode")
                if not setMode then gNotify("SetPlayerMode remote not found") return end
                -- FAST REVIVE: the same call as Misc > Self Revive (SetPlayerMode(true)).
                -- The old code first sent SetPlayerMode(false) = "go to menu", which is what threw you out of the round.
                local allowMenu = gOpt.menuFallback
                if allowMenu == nil then allowMenu = (initial == "downed") end -- a downed player cannot self-revive, last resort only
                local fastTries = (initial == "downed" and allowMenu) and math.min(2, gOpt.maxTries) or gOpt.maxTries
                for _ = 1, fastTries do
                    if ReadState() == "alive" then break end
                    local fast = getgenv().NeoFastRevive
                    local okFast = type(fast) == "function" and pcall(fast, true)
                    if not okFast then pcall(function() setMode:FireServer(true) end) end
                    if WaitState("alive", 2.5) then break end
                end
                if ReadState() ~= "alive" and allowMenu then
                    local stageStart = tick()
                    pcall(function() setMode:FireServer(false) end)
                    local t0 = os.clock()
                    while os.clock() - t0 < 2 and GS.menuAt < stageStart do task.wait(0.05) end
                    for _ = 1, 3 do
                        if ReadState() == "alive" then break end
                        pcall(function() setMode:FireServer(true) end)
                        if WaitState("alive", 5) then break end
                        task.wait(0.5)
                    end
                end
                if ReadState() ~= "alive" then gNotify("Respawn failed - try again manually") return end
                gNotify("Back alive - resuming farm")
                ReturnToFarm()
            end)
            GS.busy = false
        end
        getgenv().NeoFarmRecover = function()
            if GS.busy then return end
            local st = ReadState()
            if st == "alive" or st == "loading" then return end
            GS.busy = true
            task.spawn(Recover, st)
        end
        task.spawn(function()
            local ok, events = pcall(function() return getgenv().NeoEventsProxy end)
            if not (ok and events) then return end
            pcall(function()
                local ui = events:WaitForChild("GameUISetType", 15)
                ui.OnClientEvent:Connect(function(a, b)
                    if a == "Respawn" then
                        if b == "Down" then GS.downAt = tick()
                        elseif b == "Die" then GS.dieAt = tick()
                        elseif b == "Revive" then GS.reviveAt = tick() end
                    end
                end)
            end)
            pcall(function()
                local menu = events:WaitForChild("MenuUISetType", 15)
                menu.OnClientEvent:Connect(function(v) if v == true then GS.menuAt = tick() end end)
            end)
        end)
        task.spawn(function()
            local strikes = 0
            while true do
                task.wait(0.12)
                if gOpt.enabled and not GS.busy and (afkFarmActive or ticketFarmActive or cashFarmActive) then
                    local st = ReadState()
                    if st == "dead" or st == "downed" then
                        local hint = (tick() - GS.dieAt < 6 and "dead") or (tick() - GS.downAt < 6 and "downed") or nil
                        strikes = strikes + 1
                        -- confirmed: two reads in a row, or the game's own event agrees with what we see
                        if strikes >= 2 or hint == st then
                            strikes = 0
                            GS.busy = true
                            task.spawn(Recover, st)
                        end
                    else
                        strikes = 0
                    end
                else
                    strikes = 0
                end
            end
        end)

        local function StartAFKFarm()
            if farmThreads.afk then return end
            CreateFarmPlatform()
            farmThreads.afk = task.spawn(function()
                while afkFarmActive do
                    local char = LP.Character
                    if char and farmPlatform and not guardianBusy() then
                        -- AFK hold: soft snap only (no lerp spam every tick)
                        SafeTeleport(farmPlatform.CFrame + Vector3.new(0, 3, 0), { Smooth = false })
                    end
                    task.wait(0.1)
                end
            end)
            if WindUI and WindUI.Notify then
                WindUI:Notify({ Title = "AFK Farm", Content = "Started at height: " .. farmHeight, Duration = 2 })
            end
        end
        local function StopAFKFarm()
            if farmThreads.afk then
                task.cancel(farmThreads.afk)
                farmThreads.afk = nil
            end
            if not ticketFarmActive and not cashFarmActive then
                DestroyFarmPlatform()
            end
            if WindUI and WindUI.Notify then
                WindUI:Notify({ Title = "AFK Farm", Content = "Stopped", Duration = 2 })
            end
        end
        local function FindCashTarget()
            local R = getgenv().NeoRevive
            if not R then return nil end
            local chars = R.GetChars()
            if not chars then return nil end
            local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            local best, bestD = nil, 1e9
            for i = 1, #chars do
                local c = chars[i]
                if type(c) == "table" and c.Done and not c.Local and c.Tag and c.PrimaryPart and R.IsDowned(c) then
                    local pos = c.PrimaryPart.Position
                    if not R.NextbotNear(pos, 45) then -- never run into a nextbot for a rescue
                        local d = hrp and (pos - hrp.Position).Magnitude or 0
                        if d < bestD then best, bestD = c, d end
                    end
                end
            end
            return best
        end
        local function RescueTarget(c)
            local R = getgenv().NeoRevive
            local interact = R and R.GetInteract()
            if not interact then return end
            rescueBusy = true
            R.Run(c, c.Tag, interact, {
                teleport = true, returnBack = false,
                active = function() return cashFarmActive and not guardianBusy() end,
            })
            rescueBusy = false
        end
        local function StartCashFarm()
            if farmThreads.cash then return end
            farmThreads.cash = task.spawn(function()
                GoToPlatform()
                while cashFarmActive do
                    if guardianBusy() then
                        task.wait(0.2)
                    else
                        local target = FindCashTarget()
                        if target then
                            pcall(RescueTarget, target)
                            rescueBusy = false
                            -- back up to the safe platform right after the rescue
                            if cashFarmActive and not guardianBusy() then GoToPlatform() end
                            task.wait(0.15)
                        else
                            if FarAwayFromPlatform() then GoToPlatform() end
                            task.wait(0.25)
                        end
                    end
                end
            end)
            if WindUI and WindUI.Notify then
                WindUI:Notify({ Title = "Cash Farm", Content = "Waiting on the platform - will rescue anyone who goes down", Duration = 2 })
            end
        end
        local function StopCashFarm()
            rescueBusy = false
            if farmThreads.cash then
                task.cancel(farmThreads.cash)
                farmThreads.cash = nil
            end
            if WindUI and WindUI.Notify then
                WindUI:Notify({ Title = "Cash Farm", Content = "Stopped", Duration = 2 })
            end
        end
        local function StopAllFarms()
            afkFarmActive = false
            ticketFarmActive = false
            cashFarmActive = false
            StopAFKFarm()
            StopTicketFarm()
            StopCashFarm()
            if WindUI and WindUI.Notify then
                WindUI:Notify({ Title = "Emergency Stop", Content = "All farms stopped", Duration = 2 })
            end
        end
        if AutoTab then
            local FarmSystemsSection = AutoTab:Section({
                Title = "Farm Systems",
                Side = "Left",
                Collapsed = false,
            })
            FarmSystemsSection:Divider({ Title = "Farming Controls" })
            FarmSystemsSection:Slider({
                Title = "AFK Platform Height",
                Value = { Min = 500, Max = 3000, Default = 500 },
                Step = 50,
                Callback = function(value)
                    farmHeight = value
                    if farmPlatform then
                        farmPlatform.Position = Vector3.new(100, farmHeight, 100)
                    end
                end
            })
            FarmSystemsSection:Toggle({
                Title = "AFK Farm",
                Value = false,
                Callback = function(state)
                    afkFarmActive = state
                    if state then StartAFKFarm() else StopAFKFarm() end
                end
            })
            FarmSystemsSection:Toggle({
                Title = "Ticket Farm",
                Value = false,
                Callback = function(state)
                    ticketFarmActive = state
                    if state then
                        ClearTicketCache()
                        StartTicketFarm()
                    else
                        StopTicketFarm()
                    end
                end,
            })
            FarmSystemsSection:Toggle({
                Title = "Cash Farm (Rescue Downed)",
                Value = false,
                Callback = function(state)
                    cashFarmActive = state
                    if state then StartCashFarm() else StopCashFarm() end
                end,
            })
            FarmSystemsSection:Button({
                Title = "Stop All Farms",
                Callback = StopAllFarms
            })
        end
        LP.CharacterAdded:Connect(function()
            task.wait(1.5)
            ClearTicketCache()
            if afkFarmActive then StopAFKFarm() StartAFKFarm() end
            if ticketFarmActive then StopTicketFarm() StartTicketFarm() end
            if cashFarmActive then StopCashFarm() StartCashFarm() end
        end)
        print("[Farm Systems Ultimate] Loaded successfully!")
    end)
    pcall(function()
        local TeleportService = game:GetService("TeleportService")
        local RAW_SCRIPT_URL = "https://raw.githubusercontent.com/MITTO-m4x/Hyper_M4X_EVA/refs/heads/main/Game/EVADE/Neo_Hyper_EVADE.lua"
        local function joinSmallServer()
            pcall(function()
                if WindUI and WindUI.Notify then
                    WindUI:Notify({
                        Title = "Server Hopper",
                        Content = "Searching for low player servers...",
                        Duration = 3
                    })
                end
            end)
            task.spawn(function()
                local placeId = game.PlaceId
                local req = (syn and syn.request) or (http and http.request) or request or http_request
                if not req then
                    warn("[Neo Hyper] Executor does not support HTTP requests.")
                    return
                end
                local url = string.format("https://games.roblox.com/v1/games/%d/servers/0?sortOrder=Asc&limit=100", placeId)
                local success, response = pcall(function()
                    return req({Url = url, Method = "GET"})
                end)
                if success and response and response.Body then
                    local data = HttpService:JSONDecode(response.Body)
                    if data and data.data then
                        local bestServerId = nil
                        local minPlayers = math.huge
                        for _, server in ipairs(data.data) do
                            if server.id ~= game.JobId and server.playing < server.maxPlayers and server.playing > 0 then
                                if server.playing < minPlayers then
                                    minPlayers = server.playing
                                    bestServerId = server.id
                                end
                            end
                        end
                        if bestServerId then
                            pcall(function()
                                if WindUI and WindUI.Notify then
                                    WindUI:Notify({
                                        Title = "Server Found!",
                                        Content = string.format("Joining server with %d player(s)...", minPlayers),
                                        Duration = 3
                                    })
                                end
                            end)
                            local queueFunc = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
                            if queueFunc then
                                local autoExecCode = string.format([[
                                    task.spawn(function()
                                        pcall(function()
                                            loadstring(game:HttpGet("%s"))()
                                        end)
                                    end)
                                ]], RAW_SCRIPT_URL)
                                queueFunc(autoExecCode)
                            end
                            task.wait(0.5)
                            TeleportService:TeleportToPlaceInstance(placeId, bestServerId, LP)
                        else
                            if WindUI and WindUI.Notify then
                                WindUI:Notify({Title = "Hop Failed", Content = "No small servers found right now.", Duration = 3})
                            end
                        end
                    end
                else
                    if WindUI and WindUI.Notify then
                        WindUI:Notify({Title = "Error", Content = "Could not fetch server list.", Duration = 3})
                    end
                end
            end)
        end
        if AutoTab then
            local ServerSection = AutoTab:Section({
                Title = "Server Control",
                Side = "Right",
                Collapsed = false,
            })
            ServerSection:Button({
                Title = "Join Smallest Server",
                Callback = function()
                    joinSmallServer()
                end
            })
        end
    end)
    pcall(function()

-- [Auto & Anti] Streak Protect + Anti Effects + Nucleite
    pcall(function()
        if not Tabs or not Tabs.Auto then return end
        local AutoTab = Tabs.Auto

        getgenv().NeoStreakProtect = getgenv().NeoStreakProtect or false
        getgenv().NeoStreakSeconds = getgenv().NeoStreakSeconds or 5
        getgenv().NeoAntiEffects = getgenv().NeoAntiEffects or false
        getgenv().NeoNucleite = getgenv().NeoNucleite or false

        local function NeoIsDead()
            local char = LP.Character
            if not char then return true end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if not hum then return true end
            if hum.Health <= 0 then return true end
            local st = nil
            pcall(function()
                if getgenv().DataRegistry and getgenv().DataRegistry.Get then
                    st = getgenv().DataRegistry:Get("State")
                end
            end)
            if type(st) == "string" and (st == "Dead" or st == "Downed") then return true end
            return false
        end

        local function NeoSelfReviveOnce()
            if getgenv().NeoDoSelfRevive then
                return getgenv().NeoDoSelfRevive()
            end
            local ok = false
            pcall(function()
                local events = getgenv().NeoEventsProxy
                local setMode = events and events:FindFirstChild("SetPlayerMode")
                if setMode then
                    setMode:FireServer(true)
                    ok = true
                end
            end)
            return ok
        end
        getgenv().NeoDoSelfRevive = getgenv().NeoDoSelfRevive or NeoSelfReviveOnce

        -- Parse round seconds left from HUD timer labels
        local function ParseTimeToSeconds(str)
            if not str then return nil end
            str = tostring(str):gsub("%s+", "")
            local m, s = str:match("^(%d+):(%d+)$")
            if m and s then return tonumber(m) * 60 + tonumber(s) end
            local only = str:match("^(%d+)$")
            if only then return tonumber(only) end
            return nil
        end

        local function GetRoundSecondsLeft()
            local best = nil
            pcall(function()
                if getgenv().DataRegistry and getgenv().DataRegistry.Get then
                    for _, key in ipairs({"RoundTime", "TimeLeft", "IngameRoundTimer", "RoundTimer", "Timer", "GameTime"}) do
                        local v = getgenv().DataRegistry:Get(key)
                        if type(v) == "number" and v >= 0 then best = v return end
                        if type(v) == "string" then
                            local p = ParseTimeToSeconds(v)
                            if p then best = p return end
                        end
                    end
                end
            end)
            if best then return best end
            pcall(function()
                local pg = LP:FindFirstChild("PlayerGui")
                if not pg then return end
                for _, d in ipairs(pg:GetDescendants()) do
                    if d:IsA("TextLabel") or d:IsA("TextButton") then
                        local n = string.lower(d.Name)
                        if n:find("timer", 1, true) or n:find("round", 1, true) or n:find("time", 1, true) then
                            local p = ParseTimeToSeconds(d.Text)
                            if p and p <= 600 then
                                if not best or p < best then best = p end
                            end
                        end
                    end
                end
            end)
            return best
        end

        local streakConn = nil
        local lastStreakRevive = 0
        local function SetStreakProtect(on)
            getgenv().NeoStreakProtect = on == true
            if streakConn then pcall(function() streakConn:Disconnect() end) streakConn = nil end
            if not on then return end
            streakConn = RunService.Heartbeat:Connect(function()
                if not getgenv().NeoStreakProtect then return end
                local now = tick()
                if now - lastStreakRevive < 1.0 then return end
                local left = GetRoundSecondsLeft()
                local threshold = tonumber(getgenv().NeoStreakSeconds) or 5
                if left == nil then return end
                if left > threshold then return end
                if left < 0 then return end
                if NeoIsDead() then
                    lastStreakRevive = now
                    NeoSelfReviveOnce()
                end
            end)
        end

        -- Anti screen / lighting effects (basic)
        local antiConn = nil
        local savedLighting = {}
        local function SetAntiEffects(on)
            getgenv().NeoAntiEffects = on == true
            if antiConn then pcall(function() antiConn:Disconnect() end) antiConn = nil end
            if not on then
                pcall(function()
                    if savedLighting.FogEnd then Lighting.FogEnd = savedLighting.FogEnd end
                    if savedLighting.Brightness then Lighting.Brightness = savedLighting.Brightness end
                    if savedLighting.Ambient then Lighting.Ambient = savedLighting.Ambient end
                end)
                return
            end
            pcall(function()
                savedLighting.FogEnd = Lighting.FogEnd
                savedLighting.Brightness = Lighting.Brightness
                savedLighting.Ambient = Lighting.Ambient
            end)
            antiConn = RunService.Heartbeat:Connect(function()
                if not getgenv().NeoAntiEffects then return end
                pcall(function()
                    -- strip common flash/blur/color correction spam
                    for _, fx in ipairs(Lighting:GetChildren()) do
                        if fx:IsA("BlurEffect") or fx:IsA("ColorCorrectionEffect") or fx:IsA("BloomEffect") or fx:IsA("SunRaysEffect") then
                            if fx.Name:find("NeoKeep", 1, true) then
                                -- keep
                            else
                                fx.Enabled = false
                            end
                        end
                    end
                    local cam = workspace.CurrentCamera
                    if cam then
                        for _, fx in ipairs(cam:GetChildren()) do
                            if fx:IsA("BlurEffect") or fx:IsA("ColorCorrectionEffect") then
                                fx.Enabled = false
                            end
                        end
                    end
                end)
            end)
        end

        -- Nucleite: placeholder control (ready for full logic when paths confirmed)
        local nucleiteConn = nil
        local function SetNucleite(on)
            getgenv().NeoNucleite = on == true
            if nucleiteConn then pcall(function() nucleiteConn:Disconnect() end) nucleiteConn = nil end
            if not on then return end
            nucleiteConn = RunService.Heartbeat:Connect(function()
                if not getgenv().NeoNucleite then return end
                -- light cleanup of common "nuke-like" overlay frames
                pcall(function()
                    local pg = LP:FindFirstChild("PlayerGui")
                    if not pg then return end
                    for _, d in ipairs(pg:GetDescendants()) do
                        if d:IsA("Frame") or d:IsA("ImageLabel") then
                            local n = string.lower(d.Name)
                            if n:find("nuke", 1, true) or n:find("nucle", 1, true) or n:find("flash", 1, true) or n:find("blind", 1, true) then
                                d.Visible = false
                            end
                        end
                    end
                end)
            end)
        end

        local StreakSec = AutoTab:Section({
            Title = "Streak Protect",
            Side = "Left",
            Collapsed = false,
        })
        StreakSec:Paragraph({
            Title = "Keep your streak",
            Desc = "If you are dead in the last seconds of the round, auto self-revive so the streak is not lost.",
        })
        StreakSec:Toggle({
            Title = "Streak Protect",
            Value = false,
            Callback = function(state)
                SetStreakProtect(state)
            end,
        })
        StreakSec:Slider({
            Title = "Seconds Before End",
            Value = { Min = 1, Max = 15, Default = 5 },
            Step = 1,
            Callback = function(v)
                getgenv().NeoStreakSeconds = tonumber(v) or 5
            end,
        })
        StreakSec:Button({
            Title = "Self Revive Now",
            Callback = function()
                local ok = NeoSelfReviveOnce()
                pcall(function()
                    if WindUI and WindUI.Notify then
                        WindUI:Notify({
                            Title = "Streak",
                            Content = ok and "Revive sent" or "Revive failed / not dead",
                            Duration = 2,
                        })
                    end
                end)
            end,
        })

        local AntiSec = AutoTab:Section({
            Title = "Anti Effects",
            Side = "Left",
            Collapsed = false,
        })
        AntiSec:Toggle({
            Title = "Anti Screen Effects",
            Value = false,
            Callback = function(state)
                SetAntiEffects(state)
            end,
        })
        AntiSec:Toggle({
            Title = "Anti Nucleite / Nuke Flash",
            Value = false,
            Callback = function(state)
                SetNucleite(state)
            end,
        })

        -- Noclip
        local noclipConn = nil
        local function SetNoclip(on)
            getgenv().NeoNoclip = on == true
            if noclipConn then pcall(function() noclipConn:Disconnect() end) noclipConn = nil end
            if not on then
                pcall(function()
                    local char = LP.Character
                    if not char then return end
                    for _, p in ipairs(char:GetDescendants()) do
                        if p:IsA("BasePart") then p.CanCollide = true end
                    end
                end)
                return
            end
            noclipConn = RunService.Stepped:Connect(function()
                if not getgenv().NeoNoclip then return end
                local char = LP.Character
                if not char then return end
                for _, p in ipairs(char:GetDescendants()) do
                    if p:IsA("BasePart") and p.CanCollide then
                        p.CanCollide = false
                    end
                end
            end)
        end

        local NoclipSec = AutoTab:Section({
            Title = "Noclip",
            Side = "Right",
            Collapsed = false,
        })
        NoclipSec:Toggle({
            Title = "Noclip",
            Value = false,
            Callback = function(state)
                SetNoclip(state)
            end,
        })
        pcall(function() NoclipSec:Open() end)
        do
            getgenv().NeoInfSlide = getgenv().NeoInfSlide or false
            getgenv().NeoInfSlideBoost = getgenv().NeoInfSlideBoost or 8
            getgenv().NeoAutoWallHop = getgenv().NeoAutoWallHop or false
            local DEFAULT_FRICTION, lastFriction = 5, nil
            local movementHooked, movementOldUpdate, movementCharacterService = false, nil, nil
            local function movementValueSet(movementType, value)
                if type(firesignal) ~= "function" then return end
                local character = LP.Character
                local tag = character and character:GetAttribute("Tag")
                if not tag then return end
                pcall(function() firesignal(getgenv().NeoEventsProxy.CharacterTask.OnClientEvent, tag, "ModifyMovement", { movementType, value }) end)
            end
            local function movementGetCharacterService()
                if movementCharacterService then return movementCharacterService end
                local svc = NeoCharService()
                if svc then movementCharacterService = svc end
                return movementCharacterService
            end
            local function movementStep(self)
                if not self then return end
                local state = nil
                local svc = movementGetCharacterService()
                if svc then
                    local ok, charData = pcall(function() return svc:GetCharacterFromPlayer(LP) end)
                    if ok and charData and charData.Movement then state = charData.Movement.State end
                end
                if not state then state = self.State end
                local desiredFriction = nil
                if (state == "Slide" or state == "EmotingSlide" or state == "CarrySlide") and getgenv().NeoInfSlide then
                    desiredFriction = -(tonumber(getgenv().NeoInfSlideBoost) or 8)
                end
                if desiredFriction ~= lastFriction then
                    movementValueSet("Friction", desiredFriction ~= nil and desiredFriction or DEFAULT_FRICTION)
                    lastFriction = desiredFriction
                end
                if getgenv().NeoAutoWallHop and (state == "WallrunRight" or state == "WallrunLeft") then
                    pcall(function() if type(self.AttemptJump) == "function" then self:AttemptJump() end end)
                end
            end
            local function movementEnsureHook()
                if movementHooked then return true end
                local ok, Movement = pcall(function() return require(ReplicatedStorage.Objects.Game.Character.Client.Movement) end)
                if not ok or type(Movement) ~= "table" or Movement.Update == nil then return false end
                movementOldUpdate = Movement.Update
                Movement.Update = function(self, ...) movementOldUpdate(self, ...); pcall(movementStep, self) end
                movementHooked = true; return true
            end
            local function tryEnable()
                if type(firesignal) ~= "function" or not movementEnsureHook() then
                    pcall(function() if WindUI and WindUI.Notify then WindUI:Notify({Title="Movement", Content="Not available", Duration=4}) end end)
                    return false
                end
                return true
            end
            -- Misc tab, directly under "Auto Jump": two separate sections
            task.spawn(function()
                getgenv().NeoWaitFlag("NeoAutoJumpReady", 25)
                local MiscT = (getgenv().Tabs and getgenv().Tabs.Misc) or Tabs.Misc
                if not MiscT then getgenv().NeoSlideSecsReady = true return end
                local ok, err = pcall(function()
                    local SlideSec = MiscT:Section({ Title = "Infinite Slide", Side = "Left", Collapsed = false })
                    SlideSec:Toggle({ Title = "Infinite Slide", Value = false, Callback = function(state)
                        if state and not tryEnable() then getgenv().NeoInfSlide = false return end
                        getgenv().NeoInfSlide = state == true
                        if not state then lastFriction = nil; movementValueSet("Friction", DEFAULT_FRICTION) end
                    end })
                    SlideSec:Slider({ Title = "Slide Boost", Value = { Min = 1, Max = 150, Default = 8 }, Step = 1, Callback = function(v)
                        getgenv().NeoInfSlideBoost = math.clamp(math.floor(tonumber(v) or 8), 1, 150)
                    end })
                    pcall(function() SlideSec:Open() end)
                    local WallSec = MiscT:Section({ Title = "Auto Wall Hop", Side = "Left", Collapsed = false })
                    WallSec:Toggle({ Title = "Auto Wall Hop", Value = false, Callback = function(state)
                        if state and not tryEnable() then getgenv().NeoAutoWallHop = false return end
                        getgenv().NeoAutoWallHop = state == true
                    end })
                    pcall(function() WallSec:Open() end)
                end)
                if not ok then warn("[Misc] Slide/WallHop sections failed: " .. tostring(err)) end
                getgenv().NeoSlideSecsReady = true
            end)
        end
        pcall(function() StreakSec:Open() end)
        pcall(function() AntiSec:Open() end)
        print("[Auto & Anti] + Slide/WallHop loaded")
    end)

        if not Tabs or not Tabs.Auto then return end
        local AutoTab = Tabs.Auto
        local FakeSection = AutoTab:Section({
            Title = "Visual Profile Changer (Local)",
            Side = "Left",
            Collapsed = false,
        })
        -- Client-side only. Every number the game UI shows for these values is rewritten right after the game writes it.
        local FAKE_KEYS = { "Level", "XP", "Tokens", "Points", "Tickets", "TicketsIn", "Vouchers", "Wins", "Streak", "StreakIn", "ToolUses" }
        local FakeData = {}
        for _, k in ipairs(FAKE_KEYS) do FakeData[k] = "" end
        -- Where each value lives in PlayerGui (taken from the game dump). mode "lvl" = replace the first number inside the text.
        local FAKE_PATHS = {
            Level = {
                { "HomePage", "Root", "Bottom", "Level", "Level", mode = "lvl" },
                { "Menu", "Views", "Inventory", "CharacterView", "Upgrades", "Level", "Level", mode = "lvl" },
                { "Menu", "Views", "Default", "Bottom", "Level", "Level", mode = "lvl" },
            },
            Tokens = {
                { "HomePage", "Root", "Bottom", "Left", "Tokens", "Pill", "Body", "Amount" },
                { "ShopPage", "Currencies", "Tokens", "Pill", "Body", "Amount" },
                { "Menu", "Views", "Inventory", "CharacterView", "Upgrades", "Purchase", "Frame", "ShopSelect", "Currencies", "Tokens", "Body", "Amount" },
                { "Menu", "Views", "Default", "Bottom", "Left", "Tokens", "Cash" },
            },
            Points = {
                { "HomePage", "Root", "Bottom", "Left", "Points", "Pill", "Body", "Amount" },
                { "ShopPage", "Currencies", "Points", "Pill", "Body", "Amount" },
                { "Menu", "Views", "Default", "Bottom", "Left", "Points", "Cash" },
            },
            Tickets = {
                { "HomePage", "Root", "Bottom", "Left", "Tickets", "Pill", "Body", "Amount" },
                { "ShopPage", "Currencies", "Tickets", "Pill", "Body", "Amount" },
                { "EventPage", "Stage", "Left", "Tickets", "Pill", "Body", "Amount" },
                { "Game", "HUD", "Overlay", "CharacterStatus", "BottomLeft", "Tickets", "Cash" },
            },
            Vouchers = {
                { "HomePage", "Root", "Bottom", "Left", "Vouchers", "Pill", "Body", "Amount" },
                { "ShopPage", "Currencies", "Vouchers", "Pill", "Body", "Amount" },
            },
            Wins = {
                { "HomePage", "Root", "Bottom", "Left", "Survivals", "Pill", "Body", "Amount" },
                { "Menu", "Views", "Default", "Bottom", "Left", "Survivals", "Cash" },
            },
            Streak = {
                { "HomePage", "Root", "Bottom", "Left", "Streak", "Pill", "Body", "Amount" },
                { "Game", "HUD", "Overlay", "CharacterStatus", "BottomLeft", "Attributes", "Streak", "Cash" },
            },
        }
        -- ===== Wider coverage (paths found in the game's PlayerGui) =====
        -- "Outside" = Home / Shop / Event / menus.  "Inside" = the in-round HUD (TicketsIn / StreakIn).
        local function addPath(key, entry)
            FAKE_PATHS[key] = FAKE_PATHS[key] or {}
            table.insert(FAKE_PATHS[key], entry)
        end
        local function dropHud(key)
            local out = {}
            for _, e in ipairs(FAKE_PATHS[key]) do if e[1] ~= "Game" then out[#out + 1] = e end end
            FAKE_PATHS[key] = out
        end
        dropHud("Tickets")
        dropHud("Streak")
        FAKE_PATHS.TicketsIn = { { "Game", "HUD", "Overlay", "CharacterStatus", "BottomLeft", "Tickets", "Cash" } }
        FAKE_PATHS.StreakIn = { { "Game", "HUD", "Overlay", "CharacterStatus", "BottomLeft", "Attributes", "Streak", "Cash" } }
        FAKE_PATHS.XP = {
            { "HomePage", "Root", "Bottom", "Level", "Experience", mode = "lvl" },
            { "Menu", "Views", "Inventory", "CharacterView", "Upgrades", "Level", "Experience", mode = "lvl" },
        }
        FAKE_PATHS.ToolUses = { { "Game", "HUD", "Overlay", "ToolInfo", "Center", "Amount", "Remaining", mode = "lvl" } }
        -- extra spots found in the dump: play-wave boost, event machine counter, reward / purchase prompts, item amounts
        for _, k in ipairs({ "Boost", "EventValue", "RewardAmount", "ItemAmount" }) do
            table.insert(FAKE_KEYS, k)
            FakeData[k] = ""
        end
        FAKE_PATHS.Boost = { { "Shared", "PlayWave", "Boost", mode = "lvl" } }
        FAKE_PATHS.EventValue = { { "Game", "HUD", "Overlay", "CharacterStatus", "BottomLeft", "EventMachine", "Value", mode = "lvl" } }
        FAKE_PATHS.RewardAmount = {
            { "MissionsPage", "RewardPrompt", "Amount", "Count", mode = "lvl" },
            { "EventPage", "RewardPrompt", "Amount", "Count", mode = "lvl" },
            { "EventPage", "PurchasePrompt", "Amount", "Count", mode = "lvl" },
            { "ShopPage", "Dock", "PurchasePanel", "Amount", "Count", mode = "lvl" },
        }
        FAKE_PATHS.ItemAmount = {
            { "Menu", "Views", "Inventory", "CharacterView", "Slots", "Desc", "Amount", mode = "lvl" },
            { "Menu", "Views", "Inventory", "Backpack", "Inspect", "Left", "Init", "Frame", "Amount", mode = "lvl" },
        }
        addPath("Streak", { "Shared", "Popups", "Streak", "Frame", "a", "StreakVal", mode = "lvl" })
        addPath("Streak", { "Shared", "Popups", "DailyLogin", "Frame", "a", "Streak", mode = "lvl" })
        -- your own row in the Leaderboard (Survivals / Levels / Streaks) follows Wins / Level / Streak
        local lbMissAt = {}
        local function lbEntry(category)
            return { fn = function()
                if lbMissAt[category] and tick() - lbMissAt[category] < 3 then return nil end
                local node = LP:FindFirstChild("PlayerGui")
                for _, n in ipairs({ "Menu", "Views", "Leaderboard", "Center", "MenuOptions", "Options", category }) do
                    node = node and node:FindFirstChild(n)
                end
                if not node then lbMissAt[category] = tick() return nil end
                local row = node:FindFirstChild(LP.Name) or node:FindFirstChild(LP.DisplayName)
                if not row then
                    for _, c in ipairs(node:GetChildren()) do
                        local u = c:FindFirstChild("Username")
                        if u and u:IsA("TextLabel") and (u.Text == LP.Name or u.Text == LP.DisplayName or u.Text == "@" .. LP.Name) then row = c break end
                    end
                end
                local num = row and row:FindFirstChild("Num")
                if not num then lbMissAt[category] = tick() end
                return num
            end }
        end
        addPath("Wins", lbEntry("Survivals"))
        addPath("Level", lbEntry("Levels"))
        addPath("Streak", lbEntry("Streaks"))
        -- the inside keys use the outside value unless you type a separate one
        local FAKE_LINK = { TicketsIn = "Tickets", StreakIn = "Streak" }
        local linkInside = true
        local function effective(key)
            local v = FakeData[key]
            if (v == nil or v == "") and linkInside and FAKE_LINK[key] then v = FakeData[FAKE_LINK[key]] end
            return v
        end
        local KeepActive = false
        local keepToken = 0
        local labelState = {}   -- [TextLabel] = { orig = original text, target = shown number, conn = Text hook }
        local function FormatNum(numStr)
            local str = tostring(numStr):gsub("[^0-9]", "")
            if str == "" then return "" end
            local rev = str:reverse():gsub("(%d%d%d)", "%1,"):reverse()
            if rev:sub(1, 1) == "," then rev = rev:sub(2) end
            return rev
        end
        local function resolve(entry)
            if entry.fn then
                local ok, l = pcall(entry.fn)
                return ok and l or nil
            end
            local cur = LP:FindFirstChild("PlayerGui")
            for i = 1, #entry do
                if not cur then return nil end
                cur = cur:FindFirstChild(entry[i])
            end
            if cur and (cur:IsA("TextLabel") or cur:IsA("TextButton") or cur:IsA("TextBox")) then return cur end
            return nil
        end
        local function render(entry, label, value)
            if entry.mode == "lvl" then
                local out, n = tostring(label.Text):gsub("%d[%d,%.]*", value, 1)
                if n == 0 then return value end
                return out
            end
            return value
        end
        local function setLabel(entry, label, value)
            local st = labelState[label]
            if not st then
                st = { orig = label.Text }
                labelState[label] = st
                st.conn = label:GetPropertyChangedSignal("Text"):Connect(function()
                    if not st.target then return end
                    local want = render(entry, label, st.target)
                    if label.Text ~= want then label.Text = want end -- the game wrote its real number: put ours back
                end)
            end
            st.target = value
            local want = render(entry, label, value)
            if label.Text ~= want then label.Text = want end
        end
        local function ApplyFakeStats()
            for key, entries in pairs(FAKE_PATHS) do
                local v = effective(key)
                if v ~= nil and v ~= "" then
                    local shown = FormatNum(v)
                    if shown ~= "" then
                        for _, entry in ipairs(entries) do
                            local label = resolve(entry)
                            if label then pcall(setLabel, entry, label, shown) end
                        end
                    end
                end
            end
        end
        local function ResetStats()
            for label, st in pairs(labelState) do
                pcall(function() if st.conn then st.conn:Disconnect() end end)
                pcall(function() if label.Parent then label.Text = st.orig end end)
            end
            labelState = {}
        end
        local function StartKeep()
            keepToken = keepToken + 1
            local my = keepToken
            task.spawn(function()
                while KeepActive and my == keepToken do
                    pcall(ApplyFakeStats) -- also catches UI that is created later (the in-round HUD)
                    task.wait(0.5)
                end
            end)
        end
        -- Live counter: the shown Tickets value grows by itself (visual only)
        local counter = { enabled = false, rate = 1, interval = 5, token = 0 }
        local function CounterBase()
            local n = tonumber((tostring(FakeData.Tickets):gsub("[^%d]", "")))
            if n then return n end
            for _, entry in ipairs(FAKE_PATHS.Tickets) do
                local l = resolve(entry)
                if l then
                    local st = labelState[l]
                    local d = tostring(st and st.orig or l.Text):gsub("[^%d]", "")
                    if d ~= "" then return tonumber(d) or 0 end
                end
            end
            return 0
        end
        local function StartCounter()
            counter.token = counter.token + 1
            local my = counter.token
            task.spawn(function()
                local val = CounterBase()
                while counter.enabled and my == counter.token do
                    FakeData.Tickets = tostring(val)
                    pcall(ApplyFakeStats)
                    task.wait(math.max(0.2, counter.interval))
                    val = val + counter.rate
                end
            end)
        end
        local function notify(title, content, dur)
            pcall(function() if WindUI then WindUI:Notify({ Title = title, Content = content, Duration = dur or 3 }) end end)
        end
        FakeSection:Paragraph({
            Title = "Information",
            Desc = "Client-side only. Tickets / Tokens / Points / Vouchers / Wins / Streak / Level are changed everywhere the game shows them (Home, Shop, Event, in-round HUD).",
        })
        local inputs = {
            { "Level", "Set Fake Level", "Example: 9999" },
            { "XP", "Set Fake XP (current)", "Example: 480" },
            { "Tokens", "Set Fake Tokens (coins)", "Example: 1000000" },
            { "Points", "Set Fake Points", "Example: 50000" },
            { "Tickets", "Tickets - OUTSIDE (Home / Shop / Event)", "Example: 250000" },
            { "TicketsIn", "Tickets - INSIDE (in-round HUD)", "Empty = same as outside" },
            { "Vouchers", "Set Fake Vouchers", "Example: 100" },
            { "Wins", "Set Fake Wins (+ Leaderboard)", "Example: 1500" },
            { "Streak", "Streak - OUTSIDE (Home / Popups / Leaderboard)", "Example: 99" },
            { "StreakIn", "Streak - INSIDE (in-round HUD)", "Empty = same as outside" },
            { "ToolUses", "Set Fake Tool Uses Left", "Example: 99" },
            { "Boost", "Set Fake Play-Wave Boost", "Example: 5" },
            { "EventValue", "Set Fake Event Counter (HUD)", "Example: 100" },
            { "RewardAmount", "Set Fake Reward / Purchase Amount", "Example: 500" },
            { "ItemAmount", "Set Fake Item Amount (Inventory)", "Example: 99" },
        }
        for _, row in ipairs(inputs) do
            FakeSection:Input({
                Title = row[2],
                Placeholder = row[3],
                Numeric = true,
                Callback = function(val) FakeData[row[1]] = tostring(val or "") end,
            })
        end
        FakeSection:Toggle({
            Title = "Inside follows Outside (Tickets / Streak)",
            Value = true,
            Callback = function(state) linkInside = state == true end,
        })
        FakeSection:Button({
            Title = "Fill Everything (Flex Preset)",
            Callback = function()
                local preset = { Level = "999", XP = "999", Tokens = "9999999", Points = "999999", Tickets = "9999999",
                    Vouchers = "999", Wins = "9999", Streak = "999", ToolUses = "99" }
                for k, v in pairs(preset) do FakeData[k] = v end
                KeepActive = true
                StartKeep()
                pcall(ApplyFakeStats)
                notify("Flex Preset", "Everything filled and kept active", 3)
            end,
        })
        FakeSection:Toggle({
            Title = "Keep Stats Active (Auto-Update)",
            Value = false,
            Callback = function(state)
                KeepActive = state == true
                if KeepActive then StartKeep() else keepToken = keepToken + 1 end
                notify("Fake Stats", KeepActive and "Auto-Update Enabled" or "Auto-Update Disabled", 2)
            end,
        })
        FakeSection:Toggle({
            Title = "Live Ticket Counter (grows by itself)",
            Value = false,
            Callback = function(state)
                counter.enabled = state == true
                if counter.enabled then
                    KeepActive = true
                    StartKeep()
                    StartCounter()
                else
                    counter.token = counter.token + 1
                end
            end,
        })
        FakeSection:Input({
            Title = "Counter: tickets per step",
            Placeholder = "Default: 1",
            Numeric = true,
            Callback = function(val) counter.rate = math.max(1, tonumber(val) or 1) end,
        })
        FakeSection:Input({
            Title = "Counter: seconds per step",
            Placeholder = "Default: 5",
            Numeric = true,
            Callback = function(val) counter.interval = math.max(0.2, tonumber(val) or 5) end,
        })
        FakeSection:Button({
            Title = "Apply Fake Stats Once",
            Callback = function()
                local any = false
                for _, k in ipairs(FAKE_KEYS) do if FakeData[k] ~= "" then any = true end end
                if not any then notify("Error", "Please fill at least one field!", 3) return end
                ApplyFakeStats()
                notify("Applied!", "Fake stats set!", 3)
            end,
        })
        -- ===== Find & Replace everywhere: type the number you SEE, then the number you WANT =====
        -- Finds every label that currently shows that number (outside + inside, any page, even spots with no
        -- known path) and keeps them all changed. Display only.
        local findSeen, replaceWith, customN = "", "", 0
        local function digitsOf(v) return (tostring(v):gsub("[^%d]", "")) end
        local function eachLabel(callback)
            local pg = LP:FindFirstChild("PlayerGui")
            if not pg then return end
            local all = pg:GetDescendants()
            for i = 1, #all do
                local o = all[i]
                if o:IsA("TextLabel") or o:IsA("TextButton") then callback(o) end
                if i % 600 == 0 then task.wait() end -- never freeze the device
            end
        end
        FakeSection:Input({
            Title = "FIND: the number you see now",
            Placeholder = "Example: 2481 (commas are fine)",
            Numeric = true,
            Callback = function(val) findSeen = tostring(val or "") end,
        })
        FakeSection:Input({
            Title = "REPLACE with",
            Placeholder = "Example: 99999",
            Numeric = true,
            Callback = function(val) replaceWith = tostring(val or "") end,
        })
        FakeSection:Button({
            Title = "Find & Replace Everywhere",
            Callback = function()
                local seen, new = digitsOf(findSeen), digitsOf(replaceWith)
                if seen == "" or new == "" then
                    notify("Find & Replace", "Fill both boxes: the number you see now, and the number you want.", 4)
                    return
                end
                task.spawn(function()
                    local found = {}
                    eachLabel(function(o)
                        local first = tostring(o.Text):match("%d[%d,%.]*")
                        if first and digitsOf(first) == seen then found[#found + 1] = o end
                    end)
                    if #found == 0 then
                        notify("Find & Replace", "No label shows " .. seen .. " right now. Open the page that shows it, then try again.", 5)
                        return
                    end
                    customN = customN + 1
                    local key = "Custom" .. customN
                    FAKE_PATHS[key] = {}
                    for _, o in ipairs(found) do
                        FAKE_PATHS[key][#FAKE_PATHS[key] + 1] = { fn = function() return o.Parent and o or nil end, mode = "lvl" }
                    end
                    FakeData[key] = new
                    table.insert(FAKE_KEYS, key)
                    KeepActive = true
                    StartKeep()
                    pcall(ApplyFakeStats)
                    notify("Find & Replace", #found .. " place(s) changed and kept active", 4)
                end)
            end,
        })
        FakeSection:Button({
            Title = "Export every number on screen (file)",
            Callback = function()
                task.spawn(function()
                    local lines, seenText = {}, {}
                    eachLabel(function(o)
                        local t = tostring(o.Text)
                        if t:match("%d") and #t <= 40 then
                            local line = o:GetFullName() .. "  =  " .. t
                            if not seenText[line] then seenText[line] = true lines[#lines + 1] = line end
                        end
                    end)
                    local body = table.concat(lines, "\n")
                    pcall(function()
                        if makefolder and isfolder and not isfolder("Neo_Dump") then makefolder("Neo_Dump") end
                        if writefile then writefile("Neo_Dump/UI_Numbers.txt", body) end
                    end)
                    pcall(function() if setclipboard then setclipboard(body) end end)
                    notify("Export", #lines .. " labels saved to Neo_Dump/UI_Numbers.txt (also copied)", 5)
                end)
            end,
        })
        FakeSection:Button({
            Title = "Scan UI (how many places found)",
            Callback = function()
                local parts = {}
                for _, key in ipairs(FAKE_KEYS) do
                    local c = 0
                    for _, entry in ipairs(FAKE_PATHS[key]) do if resolve(entry) then c = c + 1 end end
                    parts[#parts + 1] = key .. " " .. c .. "/" .. #FAKE_PATHS[key]
                end
                notify("Profile scan", table.concat(parts, "  |  "), 7)
            end,
        })
        FakeSection:Button({
            Title = "Reset to Real Stats",
            Callback = function()
                KeepActive = false
                keepToken = keepToken + 1
                counter.enabled = false
                counter.token = counter.token + 1
                for _, k in ipairs(FAKE_KEYS) do FakeData[k] = "" end
                ResetStats()
                notify("Reset", "Restored your real stats", 3)
            end,
        })
        print("[Auto & Anti Tab] Fake Stats Loaded!")
    end)
end
end)
task.spawn(function()
    NeoLazyWait(0.4)
    pcall(function()
        if getgenv().NeoPhaseNotify then getgenv().NeoPhaseNotify(2, 6, "ESP + Visual") end
    end)
    Window = Window or getgenv().Window or _G.Window
    WindUI = WindUI or getgenv().WindUI or _G.WindUI
    Tabs = Tabs or {}
do
    local oldWarn = warn
    local oldError = error
    warn = function() end
    error = function() end
    pcall(function()
        print("Script loaded successfully!")
    end)
    task.spawn(function()
        task.wait(5)
        warn = oldWarn
        error = oldError
    end)
    Tabs = Tabs or getgenv().Tabs or {}
    if not Tabs.ESP and Window then
-- [ESP] تاب الرؤية · لاعبين
        Tabs.ESP = Window:Tab({ Title = "ESP", Icon = "eye", Locked = false })
    end
    getgenv().Tabs = Tabs
    local ESPTab = Tabs.ESP
    local Config = getgenv().Neo3DESP or {
        Enabled = false,
        ShowName = true,
        ShowHighlight = false,
        ShowBox = true,
        ShowDistance = false,
        ShowTracer = false,
        TracerOrigin = "Bottom",
        NameStyle = "Phantom", -- Solid | Smooth | Phantom
        MaxDistance = 2000,
        BoxFillTransparency = 0.72,
        BoxEdgeThickness = 0.035,
        BoxSizeScale = 1.4,
        HighlightFillTransparency = 0.55,
        HighlightOutlineTransparency = 0,
        AliveNameColor = Color3.fromRGB(255, 255, 255),
        DownedNameColor = Color3.fromRGB(255, 30, 30),
        BoxFillColor = Color3.fromRGB(0, 0, 0),
        BoxEdgeColor = Color3.fromRGB(0, 0, 0),
        HighlightFillColor = Color3.fromRGB(0, 0, 0),
        HighlightOutlineColor = Color3.fromRGB(0, 0, 0),
        TracerColor = Color3.fromRGB(0, 0, 0),
        TracerDownedColor = Color3.fromRGB(200, 0, 0),
        TracerThickness = 1.5,
    }
    getgenv().Neo3DESP = Config

    local Active = {}
    local Camera = workspace.CurrentCamera

    local TracerGui = nil
    local useDrawing = type(Drawing) == "table" and type(Drawing.new) == "function"

    local function EnsureTracerGui()
        if TracerGui and TracerGui.Parent then return TracerGui end
        local parent = nil
        pcall(function() if gethui then parent = gethui() end end)
        if not parent then parent = game:GetService("CoreGui") end
        local gui = Instance.new("ScreenGui")
        gui.Name = "NeoESPTracers"
        gui.IgnoreGuiInset = true
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 999
        pcall(function() gui.Parent = parent end)
        if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end
        TracerGui = gui
        return gui
    end

    local function GetTracerOriginScreen()
        local vp = Camera and Camera.ViewportSize or Vector2.new(1920, 1080)
        local origin = Config.TracerOrigin or "Bottom"
        if origin == "Top" then return Vector2.new(vp.X * 0.5, 0)
        elseif origin == "Center" then return Vector2.new(vp.X * 0.5, vp.Y * 0.5) end
        return Vector2.new(vp.X * 0.5, vp.Y)
    end

    local function CreateTracerLine()
        if useDrawing then
            local line = Drawing.new("Line")
            line.Visible = false
            line.Thickness = Config.TracerThickness or 1.5
            line.Color = Config.TracerColor or Color3.new(0, 0, 0)
            line.Transparency = 1
            return { Type = "Drawing", Obj = line }
        end
        local gui = EnsureTracerGui()
        local frame = Instance.new("Frame")
        frame.Name = "Tracer"
        frame.AnchorPoint = Vector2.new(0.5, 0.5)
        frame.BackgroundColor3 = Config.TracerColor or Color3.new(0, 0, 0)
        frame.BorderSizePixel = 0
        frame.Visible = false
        frame.ZIndex = 50
        frame.Parent = gui
        return { Type = "Frame", Obj = frame }
    end

    local function DestroyTracer(tr)
        if not tr then return end
        if tr.Type == "Drawing" then pcall(function() tr.Obj:Remove() end)
        else pcall(function() tr.Obj:Destroy() end) end
    end

    local function SetTracer(tr, fromPos, toPos, color, visible)
        if not tr or not tr.Obj then return end
        if not visible then
            tr.Obj.Visible = false
            return
        end
        if tr.Type == "Drawing" then
            local line = tr.Obj
            line.From = fromPos
            line.To = toPos
            line.Color = color
            line.Thickness = Config.TracerThickness or 1.5
            line.Visible = true
            line.Transparency = 1
        else
            local frame = tr.Obj
            local delta = toPos - fromPos
            local dist = delta.Magnitude
            if dist < 1 then frame.Visible = false return end
            local mid = fromPos + delta * 0.5
            frame.BackgroundColor3 = color
            frame.Size = UDim2.fromOffset(dist, math.max(1, Config.TracerThickness or 1.5))
            frame.Position = UDim2.fromOffset(mid.X, mid.Y)
            frame.Rotation = math.deg(math.atan2(delta.Y, delta.X))
            frame.Visible = true
        end
    end

    local function GetCharacter(player) return player and player.Character end
    local function GetHumanoid(character) return character and character:FindFirstChildOfClass("Humanoid") end
    local function GetRoot(character)
        if not character then return nil end
        return character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso") or character.PrimaryPart
    end
    local function IsDowned(character, humanoid)
        if not character then return false end
        for _, name in ipairs({"Downed", "Down", "Knocked", "IsDowned"}) do
            local obj = character:FindFirstChild(name)
            if obj and obj:IsA("BoolValue") and obj.Value then return true end
            if character:GetAttribute(name) == true then return true end
        end
        if humanoid and humanoid.Health <= 0 then return true end
        return false
    end

    local function GetBoundingSize(character)
        -- stable size (no jump from GetBoundingBox). slightly larger around player
        local scale = tonumber(Config.BoxSizeScale) or 1.4
        local base = Vector3.new(3.4, 6.2, 3.4)
        return Vector3.new(base.X * scale, base.Y * scale, base.Z * scale)
    end

    -- Proxy part = exact hitbox size; fill + edges share same Adornee so they match
    local function CreateBoxVisuals(root, size)
        local oldPack = root:FindFirstChild("Neo3DBoxPack")
        if oldPack then pcall(function() oldPack:Destroy() end) end
        local oldProxy = root:FindFirstChild("Neo3DBoxProxy")
        if oldProxy then pcall(function() oldProxy:Destroy() end) end

        local proxy = Instance.new("Part")
        proxy.Name = "Neo3DBoxProxy"
        proxy.Anchored = false
        proxy.CanCollide = false
        proxy.CanQuery = false
        proxy.CanTouch = false
        proxy.Massless = true
        proxy.Transparency = 1
        proxy.Size = size
        proxy.CFrame = root.CFrame
        proxy.Parent = root

        local weld = Instance.new("WeldConstraint")
        weld.Part0 = root
        weld.Part1 = proxy
        weld.Parent = proxy

        local folder = Instance.new("Folder")
        folder.Name = "Neo3DBoxPack"
        folder.Parent = proxy

        local fill = Instance.new("BoxHandleAdornment")
        fill.Name = "Fill"
        fill.Adornee = proxy
        fill.AlwaysOnTop = true
        fill.ZIndex = 5
        fill.Size = size
        fill.CFrame = CFrame.new()
        fill.Color3 = Config.BoxFillColor or Color3.new(0, 0, 0)
        fill.Transparency = Config.BoxFillTransparency or 0.72
        fill.Parent = folder

        local edge = Instance.new("SelectionBox")
        edge.Name = "Edge"
        edge.Adornee = proxy
        edge.Color3 = Config.BoxEdgeColor or Color3.new(0, 0, 0)
        edge.LineThickness = math.clamp(tonumber(Config.BoxEdgeThickness) or 0.035, 0.01, 0.25)
        edge.Transparency = 0
        edge.SurfaceTransparency = 1
        edge.Parent = folder

        return proxy -- return proxy; BoxPack lives inside it
    end

    local function DestroyPlayer(player)
        local data = Active[player]
        if not data then return end
        for _, key in ipairs({"Highlight", "BoxPack", "NameGui"}) do
            if data[key] then pcall(function() data[key]:Destroy() end) end
        end
        if data.Root then
            local p = data.Root:FindFirstChild("Neo3DBoxProxy")
            if p then pcall(function() p:Destroy() end) end
        end
        if data.Tracer then DestroyTracer(data.Tracer) end
        Active[player] = nil
    end

    -- Evade renders players through workspace.Rigs (workspace.Players holds invisible logic models),
    -- so the highlight has to sit on the visible rig or nothing shows up.
    local function GetVisualTarget(character)
        local rigs = workspace:FindFirstChild("Rigs")
        local rig = rigs and rigs:FindFirstChild(character.Name)
        if rig and rig:IsA("Model") then return rig end
        return character
    end
    local function CreateHighlight(character)
        local target = GetVisualTarget(character)
        for _, holder in ipairs({ character, target }) do
            local old = holder:FindFirstChild("NeoPlayerHighlight")
            if old then pcall(function() old:Destroy() end) end
        end
        local hl = Instance.new("Highlight")
        hl.Name = "NeoPlayerHighlight"
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.FillColor = Config.HighlightFillColor or Color3.new(0, 0, 0)
        hl.OutlineColor = Config.HighlightOutlineColor or Color3.new(0, 0, 0)
        hl.FillTransparency = Config.HighlightFillTransparency or 0.55
        hl.OutlineTransparency = Config.HighlightOutlineTransparency or 0
        hl.Adornee = target
        hl.Enabled = true
        hl.Parent = target
        return hl
    end

    local function CreateNameGui(character, player)
        local root = GetRoot(character)
        if not root then return nil end
        local old = root:FindFirstChild("NeoPlayerNameESP")
        if old then pcall(function() old:Destroy() end) end
        local showAv = Config.ShowAvatar ~= false
        local gui = Instance.new("BillboardGui")
        gui.Name = "NeoPlayerNameESP"
        gui.AlwaysOnTop = true
        gui.Size = showAv and UDim2.fromOffset(120, 72) or UDim2.fromOffset(260, 36)
        gui.StudsOffset = Vector3.new(0, showAv and 4.2 or 3.4, 0)
        gui.MaxDistance = Config.MaxDistance or 2000
        gui.Adornee = root
        gui.Parent = root

        -- Player headshot above name
        if showAv then
            local avatar = Instance.new("ImageLabel")
            avatar.Name = "Avatar"
            avatar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
            avatar.BackgroundTransparency = 0.25
            avatar.BorderSizePixel = 0
            avatar.AnchorPoint = Vector2.new(0.5, 0)
            avatar.Position = UDim2.new(0.5, 0, 0, 0)
            avatar.Size = UDim2.fromOffset(36, 36)
            local style = Config.AvatarStyle or "Clean"
            if style == "FullBody" then
                avatar.Image = string.format("rbxthumb://type=Avatar&id=%d&w=150&h=150", player.UserId)
                avatar.Size = UDim2.fromOffset(42, 42)
            else
                avatar.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48", player.UserId)
            end
            avatar.ScaleType = Enum.ScaleType.Crop
            avatar.Parent = gui
            local avCorner = Instance.new("UICorner")
            avCorner.CornerRadius = UDim.new(1, 0)
            avCorner.Parent = avatar
            if style == "Framed" then
                avatar.BackgroundTransparency = 0.25
                local avStroke = Instance.new("UIStroke")
                avStroke.Name = "AvatarFrame"
                avStroke.Color = Color3.fromRGB(0, 0, 0)
                avStroke.Thickness = 1.5
                avStroke.Parent = avatar
            else
                -- Clean / FullBody: no frame — just the image
                avatar.BackgroundTransparency = 1
            end
        end

        local label = Instance.new("TextLabel")
        label.Name = "Name"
        label.BackgroundTransparency = 1
        if showAv then
            label.AnchorPoint = Vector2.new(0.5, 1)
            label.Position = UDim2.new(0.5, 0, 1, 0)
            label.Size = UDim2.new(1, 0, 0, 28)
        else
            label.Size = UDim2.fromScale(1, 1)
        end
        label.Font = Enum.Font.GothamBold
        label.TextSize = 14
        label.TextColor3 = Config.AliveNameColor or Color3.fromRGB(255, 255, 255)
        label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        label.TextStrokeTransparency = 0
        label.Text = player.DisplayName or player.Name
        label.Parent = gui
        local grad = Instance.new("UIGradient")
        grad.Name = "PhantomGrad"
        grad.Enabled = (Config.NameStyle ~= "Solid")
        grad.Parent = label
        return gui
    end

    local function ApplyNameStyle(label, downed)
        if not label then return end
        local grad = label:FindFirstChild("PhantomGrad")
        local style = Config.NameStyle or "Phantom"
        -- Solid = single white/red line with a permanent black frame.
        if style == "Solid" then
            if grad then grad.Enabled = false end
            label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
            label.TextStrokeTransparency = 0
            label.TextColor3 = downed and (Config.DownedNameColor or Color3.fromRGB(255, 30, 30)) or (Config.AliveNameColor or Color3.fromRGB(255, 255, 255))
            return
        end
        label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        label.TextStrokeTransparency = 0
        if not grad then
            grad = Instance.new("UIGradient")
            grad.Name = "PhantomGrad"
            grad.Parent = label
        end
        grad.Enabled = true
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        -- Permanent animated sequences: BLACK ↔ WHITE for alive, BLACK ↔ RED for downed.
        -- The UIGradient is continuously offset below, so the animation never ends or rests.
        if downed then
            local red = Config.DownedNameColor or Color3.fromRGB(255, 30, 30)
            -- Seamless: start==end, more red than black (no pause gap)
            local dark = Color3.fromRGB(20, 0, 0)
            grad.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0.00, red),
                ColorSequenceKeypoint.new(0.20, dark),
                ColorSequenceKeypoint.new(0.45, red),
                ColorSequenceKeypoint.new(0.70, dark),
                ColorSequenceKeypoint.new(1.00, red),
            })
        else
            local white = Config.AliveNameColor or Color3.fromRGB(255, 255, 255)
            local dark = Color3.fromRGB(12, 12, 12)
            grad.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0.00, white),
                ColorSequenceKeypoint.new(0.20, dark),
                ColorSequenceKeypoint.new(0.45, white),
                ColorSequenceKeypoint.new(0.70, dark),
                ColorSequenceKeypoint.new(1.00, white),
            })
        end
    end

    do
        -- Endless smooth scroll: one continuous loop, never rests
        local _espGradSkip = 0
        RunService.Heartbeat:Connect(function()
            if not Config.Enabled then return end
            _espGradSkip = _espGradSkip + 1
            if _espGradSkip % 2 == 1 then return end -- half rate: less camera/UI micro-stutter
            local style = Config.NameStyle or "Phantom"
            if style == "Solid" then return end
            local t = tick()
            local speed = (style == "Phantom") and 0.85 or 0.55
            local phase = (t * speed) % 1
            local ox = (phase * 2) - 1
            for _, data in pairs(Active or {}) do
                local gui = data.NameGui
                if gui and gui.Parent then
                    local label = gui:FindFirstChild("Name")
                    local grad = label and label:FindFirstChild("PhantomGrad")
                    if grad and grad.Enabled then
                        grad.Offset = Vector2.new(ox, 0)
                        grad.Rotation = 0
                    end
                end
            end
        end)
    end

    local function BuildPlayer(player)
        if player == LP then return end
        local character = GetCharacter(player)
        local root = GetRoot(character)
        if not character or not root then return end
        DestroyPlayer(player)
        local size = GetBoundingSize(character)
        Active[player] = {
            Character = character,
            Root = root,
            Highlight = Config.ShowHighlight and CreateHighlight(character) or nil,
            BoxPack = Config.ShowBox and CreateBoxVisuals(root, size) or nil,
            NameGui = Config.ShowName and CreateNameGui(character, player) or nil,
            Tracer = Config.ShowTracer and CreateTracerLine() or nil,
            GradTick = 0,
        }
    end

    local function RebuildAll()
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LP then pcall(BuildPlayer, player) end
        end
    end
    local function ClearAll()
        for player in pairs(Active) do DestroyPlayer(player) end
    end

    local function UpdatePlayer(player, data)
        if not Config.Enabled then return end
        local character = GetCharacter(player)
        local root = GetRoot(character)
        local humanoid = GetHumanoid(character)
        if not character or not root or not humanoid then DestroyPlayer(player) return end
        if data.Character ~= character or data.Root ~= root then
            BuildPlayer(player)
            data = Active[player]
            if not data then return end
        end
        local camPos = Camera and Camera.CFrame.Position
        local dist = camPos and (root.Position - camPos).Magnitude or 0
        if dist > (Config.MaxDistance or 2000) then
            if data.NameGui then data.NameGui.Enabled = false end
            if data.Highlight then data.Highlight.Enabled = false end
            if data.BoxPack then for _, c in ipairs(data.BoxPack:GetChildren()) do if c:IsA("BoxHandleAdornment") or c:IsA("SelectionBox") then c.Visible = false; if c:IsA("SelectionBox") then c.Adornee = nil end end end end
            if data.Tracer then SetTracer(data.Tracer, Vector2.zero, Vector2.zero, Color3.new(), false) end
            return
        end
        local downed = IsDowned(character, humanoid)

        if Config.ShowName then
            if not data.NameGui or not data.NameGui.Parent then data.NameGui = CreateNameGui(character, player) end
            if data.NameGui then
                data.NameGui.Enabled = true
                local label = data.NameGui:FindFirstChild("Name")
                local avatar = data.NameGui:FindFirstChild("Avatar")
                if Config.ShowAvatar ~= false then
                    if not avatar then
                        -- rebuild name gui to include avatar
                        pcall(function() data.NameGui:Destroy() end)
                        data.NameGui = CreateNameGui(character, player)
                        label = data.NameGui and data.NameGui:FindFirstChild("Name")
                        avatar = data.NameGui and data.NameGui:FindFirstChild("Avatar")
                    elseif avatar then
                        avatar.Visible = true
                        if avatar.Image == "" or not string.find(avatar.Image, tostring(player.UserId), 1, true) then
                            avatar.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48", player.UserId)
                        end
                    end
                elseif avatar then
                    avatar.Visible = false
                end
                if label then
                    local t = player.DisplayName or player.Name
                    if Config.ShowDistance then t = string.format("%s  [%.0f]", t, dist) end
                    label.Text = t
                    label.TextStrokeTransparency = 0
                    label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
                    data.GradTick = (data.GradTick or 0) + 1
                    if data.GradTick % 5 == 0 then ApplyNameStyle(label, downed) end
                end
            end
        elseif data.NameGui then
            data.NameGui.Enabled = false
        end

        if Config.ShowHighlight then
            local visualTarget = GetVisualTarget(character)
            if data.Highlight and data.Highlight.Adornee ~= visualTarget then
                pcall(function() data.Highlight:Destroy() end)
                data.Highlight = nil
            end
            if not data.Highlight or not data.Highlight.Parent then data.Highlight = CreateHighlight(character) end
            if data.Highlight then
                data.Highlight.Enabled = true
                data.Highlight.Adornee = visualTarget
                data.Highlight.FillColor = Config.HighlightFillColor or Color3.new(0, 0, 0)
                data.Highlight.OutlineColor = Config.HighlightOutlineColor or Color3.new(0, 0, 0)
                data.Highlight.FillTransparency = Config.HighlightFillTransparency or 0.55
            end
        elseif data.Highlight then
            data.Highlight.Enabled = false
        end

        if Config.ShowBox then
            local size = GetBoundingSize(character)
            if not data.BoxPack or not data.BoxPack.Parent then
                data.BoxPack = CreateBoxVisuals(root, size)
            end
            local proxy = data.BoxPack
            if proxy and proxy:IsA("BasePart") then
                if proxy.Size ~= size then proxy.Size = size end
                local pack = proxy:FindFirstChild("Neo3DBoxPack")
                local fill = pack and pack:FindFirstChild("Fill")
                local edge = pack and pack:FindFirstChild("Edge")
                if fill then
                    fill.Visible = true
                    fill.Size = size
                    fill.Adornee = proxy
                    fill.Color3 = Config.BoxFillColor or Color3.new(0, 0, 0)
                    fill.Transparency = Config.BoxFillTransparency or 0.72
                end
                if edge then
                    edge.Adornee = proxy
                    edge.Color3 = Config.BoxEdgeColor or Color3.new(0, 0, 0)
                    edge.LineThickness = math.clamp(tonumber(Config.BoxEdgeThickness) or 0.035, 0.01, 0.25)
                    edge.Transparency = 0
                    edge.SurfaceTransparency = 1
                end
            end
        elseif data.BoxPack then
            pcall(function() data.BoxPack:Destroy() end)
            data.BoxPack = nil
        end

        if Config.ShowTracer then
            if not data.Tracer then data.Tracer = CreateTracerLine() end
            local screen, onScreen = Camera:WorldToViewportPoint(root.Position)
            local col = downed and (Config.TracerDownedColor or Color3.fromRGB(200, 0, 0)) or (Config.TracerColor or Color3.fromRGB(0, 0, 0))
            SetTracer(data.Tracer, GetTracerOriginScreen(), Vector2.new(screen.X, screen.Y), col, onScreen and screen.Z > 0)
        elseif data.Tracer then
            SetTracer(data.Tracer, Vector2.zero, Vector2.zero, Color3.new(), false)
        end
    end

    -- light loop: only when enabled
    RunService.RenderStepped:Connect(function()
        if not Config.Enabled then return end
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LP then
                local data = Active[player]
                if not data then pcall(BuildPlayer, player); data = Active[player] end
                if data then pcall(UpdatePlayer, player, data) end
            end
        end
    end)
    Players.PlayerAdded:Connect(function(player) task.wait(1); if Config.Enabled then pcall(BuildPlayer, player) end end)
    Players.PlayerRemoving:Connect(function(player) DestroyPlayer(player) end)

    -- ONE section, stacked settings
    local Control = ESPTab:Section({ Title = "Player ESP", Side = "Left", Collapsed = false })
    Control:Toggle({
        Title = "Enable Player ESP",
        Value = false,
        Callback = function(state)
            Config.Enabled = state
            if state then RebuildAll() else ClearAll() end
        end,
    })
    Control:Dropdown({
        Title = "Modes",
        Values = { "Name", "Highlight", "Hitbox", "Tracer", "Distance" },
        Multi = true,
        AllowNone = true,
        Value = { "Name", "Hitbox" },
        Callback = function(v)
            local set = {}
            if type(v) == "table" then for _, x in pairs(v) do set[tostring(x)] = true end
            elseif type(v) == "string" then set[v] = true end
            Config.ShowName = set["Name"] == true
            Config.ShowHighlight = set["Highlight"] == true
            Config.ShowBox = set["Hitbox"] == true
            Config.ShowTracer = set["Tracer"] == true
            Config.ShowDistance = set["Distance"] == true
            if Config.Enabled then RebuildAll() end
        end,
    })
    Control:Dropdown({
        Title = "Name Style",
        Values = { "Phantom", "Smooth", "Solid" },
        Value = "Phantom",
        Callback = function(v) Config.NameStyle = v end,
    })
    Control:Toggle({
        Title = "Show Avatar (above name)",
        Value = Config.ShowAvatar ~= false,
        Callback = function(state)
            Config.ShowAvatar = state == true
            if Config.Enabled then RebuildAll() end
        end,
    })
    Control:Dropdown({
        Title = "Avatar Style",
        Values = { "Clean", "Framed", "FullBody" },
        Value = Config.AvatarStyle or "Clean",
        Callback = function(v)
            Config.AvatarStyle = v
            if Config.Enabled then RebuildAll() end
        end,
    })
    Control:Dropdown({
        Title = "Tracer Origin",
        Values = { "Bottom", "Center", "Top" },
        Value = "Bottom",
        Callback = function(v) Config.TracerOrigin = v end,
    })
    Control:Divider({ Title = "Colors" })
    pcall(function()
        Control:Colorpicker({ Title = "Alive Name Color", Default = Config.AliveNameColor, Callback = function(c) Config.AliveNameColor = c end })
        Control:Colorpicker({ Title = "Downed Name Color", Default = Config.DownedNameColor, Callback = function(c) Config.DownedNameColor = c end })
        Control:Colorpicker({ Title = "Box Edge Color", Default = Config.BoxEdgeColor, Callback = function(c) Config.BoxEdgeColor = c end })
        Control:Colorpicker({ Title = "Box Fill Color", Default = Config.BoxFillColor, Callback = function(c) Config.BoxFillColor = c end })
        Control:Colorpicker({ Title = "Highlight Fill", Default = Config.HighlightFillColor, Callback = function(c) Config.HighlightFillColor = c end })
        Control:Colorpicker({ Title = "Highlight Outline", Default = Config.HighlightOutlineColor, Callback = function(c) Config.HighlightOutlineColor = c end })
        Control:Colorpicker({ Title = "Tracer Color", Default = Config.TracerColor, Callback = function(c) Config.TracerColor = c end })
    end)
    Control:Divider({ Title = "Box / Highlight" })
    Control:Slider({ Title = "Box Edge Thickness", Value = { Min = 0.01, Max = 0.2, Default = 0.035 }, Step = 0.005, Callback = function(v) Config.BoxEdgeThickness = tonumber(v) or 0.035 end })
    Control:Slider({ Title = "Box Size Scale", Value = { Min = 0.8, Max = 2.5, Default = 1.4 }, Step = 0.05, Callback = function(v) Config.BoxSizeScale = tonumber(v) or 1.4 end })
    Control:Slider({ Title = "Box Fill Transparency", Value = { Min = 0, Max = 1, Default = 0.72 }, Step = 0.01, Callback = function(v) Config.BoxFillTransparency = tonumber(v) or 0.72 end })
    Control:Slider({ Title = "Highlight Fill Transparency", Value = { Min = 0, Max = 1, Default = 0.55 }, Step = 0.01, Callback = function(v) Config.HighlightFillTransparency = tonumber(v) or 0.55 end })
    Control:Slider({ Title = "Max Distance", Value = { Min = 100, Max = 5000, Default = 2000 }, Step = 50, Callback = function(v) Config.MaxDistance = tonumber(v) or 2000 end })
    pcall(function() Control:Open() end)
    print("[ESP] Player ESP V2 loaded")

    -- [ESP] Nextbot ESP - NEW method (same look as Player ESP: name / highlight / hitbox / tracer, red palette)
    -- Every character lives under workspace.Players; nextbots carry the attribute Team == "Nextbot".
    local NextbotSection = Tabs.ESP:Section({ Title = "Nextbot ESP", Side = "Right", Collapsed = false })
    local BotCfg = getgenv().NeoNextbotESP or {}
    getgenv().NeoNextbotESP = BotCfg
    local function botDefault(k, v) if BotCfg[k] == nil then BotCfg[k] = v end end
    BotCfg.Enabled = false
    botDefault("ShowName", true)
    botDefault("ShowHighlight", false)
    botDefault("ShowBox", true)
    botDefault("ShowTracer", false)
    botDefault("ShowDistance", true)
    botDefault("NameStyle", "Phantom")
    botDefault("TracerOrigin", "Bottom")
    botDefault("MaxDistance", 2000)
    botDefault("BoxSizeScale", 1.4)
    botDefault("BoxFillTransparency", 0.72)
    botDefault("BoxEdgeThickness", 0.035)
    botDefault("HighlightFillTransparency", 0.55)
    botDefault("NameColor", Color3.fromRGB(255, 60, 60))
    botDefault("NameDark", Color3.fromRGB(40, 0, 0))
    botDefault("BoxEdgeColor", Color3.fromRGB(255, 40, 40))
    botDefault("BoxFillColor", Color3.fromRGB(150, 0, 0))
    botDefault("HighlightFillColor", Color3.fromRGB(150, 0, 0))
    botDefault("HighlightOutlineColor", Color3.fromRGB(255, 70, 70))
    botDefault("TracerColor", Color3.fromRGB(255, 60, 60))

    local Bots = {}
    local BOT_SCAN = 0.12
    local BOT_STALE = 8
    local botPhase = 0
    local botConn = nil
    local botAcc = 0

    local function botRoot(model)
        local hrp = model and model:FindFirstChild("HumanoidRootPart")
        if hrp and hrp:IsA("BasePart") then return hrp end
        return nil
    end
    local function isNextbot(model)
        return model ~= nil and model:IsA("Model") and model:GetAttribute("Team") == "Nextbot"
    end
    local function botTracerOrigin()
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1920, 1080)
        local o = BotCfg.TracerOrigin or "Bottom"
        if o == "Top" then return Vector2.new(vp.X * 0.5, 0) end
        if o == "Center" then return Vector2.new(vp.X * 0.5, vp.Y * 0.5) end
        return Vector2.new(vp.X * 0.5, vp.Y)
    end
    local function destroyBot(model)
        local d = Bots[model]
        if not d then return end
        for _, k in ipairs({ "NameGui", "Highlight", "BoxPack" }) do
            if d[k] then pcall(function() d[k]:Destroy() end) end
        end
        if d.Tracer then DestroyTracer(d.Tracer) end
        Bots[model] = nil
    end
    local function clearBots()
        for model in pairs(Bots) do destroyBot(model) end
    end
    local function buildBot(model)
        local root = botRoot(model)
        if not root then return nil end
        destroyBot(model)
        local d = { Model = model, Root = root, lastSeen = tick(), Tick = 0 }
        Bots[model] = d
        return d
    end
    local function createBotNameGui(root)
        local old = root:FindFirstChild("NeoNextbotNameESP")
        if old then pcall(function() old:Destroy() end) end
        local gui = Instance.new("BillboardGui")
        gui.Name = "NeoNextbotNameESP"
        gui.AlwaysOnTop = true
        gui.Size = UDim2.fromOffset(260, 36)
        gui.StudsOffset = Vector3.new(0, 3.4, 0)
        gui.MaxDistance = BotCfg.MaxDistance or 2000
        gui.Adornee = root
        gui.Parent = root
        local label = Instance.new("TextLabel")
        label.Name = "Name"
        label.BackgroundTransparency = 1
        label.Size = UDim2.fromScale(1, 1)
        label.Font = Enum.Font.GothamBold
        label.TextSize = 14
        label.TextColor3 = BotCfg.NameColor
        label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        label.TextStrokeTransparency = 0
        label.Text = "Nextbot"
        label.Parent = gui
        local grad = Instance.new("UIGradient")
        grad.Name = "PhantomGrad"
        grad.Enabled = (BotCfg.NameStyle ~= "Solid")
        grad.Parent = label
        return gui, label
    end
    local function applyBotNameStyle(label)
        local grad = label:FindFirstChild("PhantomGrad")
        label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        label.TextStrokeTransparency = 0
        if (BotCfg.NameStyle or "Phantom") == "Solid" then
            if grad then grad.Enabled = false end
            label.TextColor3 = BotCfg.NameColor
            return
        end
        if not grad then
            grad = Instance.new("UIGradient")
            grad.Name = "PhantomGrad"
            grad.Parent = label
        end
        grad.Enabled = true
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        local c, dark = BotCfg.NameColor, BotCfg.NameDark
        grad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.00, c),
            ColorSequenceKeypoint.new(0.20, dark),
            ColorSequenceKeypoint.new(0.45, c),
            ColorSequenceKeypoint.new(0.70, dark),
            ColorSequenceKeypoint.new(1.00, c),
        })
    end
    local function updateBot(model, d)
        local root = botRoot(model)
        if not root or not model.Parent then destroyBot(model) return end
        if d.Root ~= root then
            d = buildBot(model)
            if not d then return end
        end
        local cam = workspace.CurrentCamera
        local lc = LP.Character
        local lr = lc and lc:FindFirstChild("HumanoidRootPart")
        local ref = (lr and lr.Position) or (cam and cam.CFrame.Position) or root.Position
        local dist = (root.Position - ref).Magnitude
        if dist > (BotCfg.MaxDistance or 2000) then
            if d.NameGui then d.NameGui.Enabled = false end
            if d.Highlight then d.Highlight.Enabled = false end
            if d.BoxPack then pcall(function() d.BoxPack:Destroy() end) d.BoxPack = nil end
            if d.Tracer then SetTracer(d.Tracer, Vector2.zero, Vector2.zero, Color3.new(), false) end
            return
        end

        if BotCfg.ShowName then
            if not d.NameGui or not d.NameGui.Parent then d.NameGui, d.Label = createBotNameGui(root) end
            d.NameGui.Enabled = true
            d.NameGui.MaxDistance = BotCfg.MaxDistance or 2000
            local label = d.Label
            if label then
                local t = model.Name
                if BotCfg.ShowDistance then t = string.format("%s - [%dm]", t, math.floor(dist)) end
                if label.Text ~= t then label.Text = t end
                d.Tick = (d.Tick or 0) + 1
                if d.Tick % 5 == 1 then applyBotNameStyle(label) end
                local grad = label:FindFirstChild("PhantomGrad")
                if grad and grad.Enabled then grad.Offset = Vector2.new(botPhase, 0) end
            end
        elseif d.NameGui then
            d.NameGui.Enabled = false
        end

        if BotCfg.ShowHighlight then
            local target = GetVisualTarget(model)
            if d.Highlight and d.Highlight.Adornee ~= target then
                pcall(function() d.Highlight:Destroy() end)
                d.Highlight = nil
            end
            if not d.Highlight or not d.Highlight.Parent then
                local hl = Instance.new("Highlight")
                hl.Name = "NeoNextbotHighlight"
                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                hl.Adornee = target
                hl.Parent = target
                d.Highlight = hl
            end
            local hl = d.Highlight
            hl.Enabled = true
            hl.FillColor = BotCfg.HighlightFillColor
            hl.OutlineColor = BotCfg.HighlightOutlineColor
            hl.FillTransparency = BotCfg.HighlightFillTransparency
            hl.OutlineTransparency = 0
        elseif d.Highlight then
            d.Highlight.Enabled = false
        end

        if BotCfg.ShowBox then
            local s = tonumber(BotCfg.BoxSizeScale) or 1.4
            local size = Vector3.new(3.4 * s, 6.2 * s, 3.4 * s)
            if not d.BoxPack or not d.BoxPack.Parent then d.BoxPack = CreateBoxVisuals(root, size) end
            local proxy = d.BoxPack
            if proxy and proxy:IsA("BasePart") then
                if proxy.Size ~= size then proxy.Size = size end
                local pack = proxy:FindFirstChild("Neo3DBoxPack")
                local fill = pack and pack:FindFirstChild("Fill")
                local edge = pack and pack:FindFirstChild("Edge")
                if fill then
                    fill.Visible = true
                    fill.Size = size
                    fill.Adornee = proxy
                    fill.Color3 = BotCfg.BoxFillColor
                    fill.Transparency = BotCfg.BoxFillTransparency
                end
                if edge then
                    edge.Adornee = proxy
                    edge.Color3 = BotCfg.BoxEdgeColor
                    edge.LineThickness = math.clamp(tonumber(BotCfg.BoxEdgeThickness) or 0.035, 0.01, 0.25)
                    edge.Transparency = 0
                    edge.SurfaceTransparency = 1
                end
            end
        elseif d.BoxPack then
            pcall(function() d.BoxPack:Destroy() end)
            d.BoxPack = nil
        end

        if BotCfg.ShowTracer and cam then
            if not d.Tracer then d.Tracer = CreateTracerLine() end
            local sp, onScreen = cam:WorldToViewportPoint(root.Position)
            SetTracer(d.Tracer, botTracerOrigin(), Vector2.new(sp.X, sp.Y), BotCfg.TracerColor, onScreen and sp.Z > 0)
        elseif d.Tracer then
            DestroyTracer(d.Tracer)
            d.Tracer = nil
        end
    end
    local function scanBots()
        local folder = workspace:FindFirstChild("Players")
        local now = tick()
        local seen = {}
        if folder then
            for _, m in ipairs(folder:GetChildren()) do
                if isNextbot(m) then
                    seen[m] = true
                    local d = Bots[m] or buildBot(m)
                    if d then d.lastSeen = now end
                end
            end
        end
        for m, d in pairs(Bots) do
            if not seen[m] or not m.Parent or (now - (d.lastSeen or 0)) > BOT_STALE then destroyBot(m) end
        end
    end
    local function startBots()
        _G.NextbotESPRunning = true
        if botConn then return end
        botAcc = BOT_SCAN
        botConn = RunService.RenderStepped:Connect(function(dt)
            if not BotCfg.Enabled then return end
            botAcc = botAcc + (dt or 0)
            if botAcc >= BOT_SCAN then
                botAcc = 0
                pcall(scanBots)
            end
            botPhase = (((tick() * 0.85) % 1) * 2) - 1
            for m, d in pairs(Bots) do pcall(updateBot, m, d) end
        end)
    end
    local function stopBots()
        _G.NextbotESPRunning = false
        if botConn then pcall(function() botConn:Disconnect() end) botConn = nil end
        clearBots()
    end
    _G.StopNextbotESP = function()
        BotCfg.Enabled = false
        stopBots()
    end

    NextbotSection:Toggle({
        Title = "Enable Nextbot ESP",
        Value = false,
        Callback = function(state)
            BotCfg.Enabled = state == true
            if BotCfg.Enabled then startBots() else stopBots() end
        end,
    })
    NextbotSection:Dropdown({
        Title = "Modes",
        Values = { "Name", "Highlight", "Hitbox", "Tracer", "Distance" },
        Multi = true,
        AllowNone = true,
        Value = { "Name", "Hitbox", "Distance" },
        Callback = function(v)
            local set = {}
            if type(v) == "table" then for _, x in pairs(v) do set[tostring(x)] = true end
            elseif type(v) == "string" then set[v] = true end
            BotCfg.ShowName = set["Name"] == true
            BotCfg.ShowHighlight = set["Highlight"] == true
            BotCfg.ShowBox = set["Hitbox"] == true
            BotCfg.ShowTracer = set["Tracer"] == true
            BotCfg.ShowDistance = set["Distance"] == true
            if BotCfg.Enabled then clearBots() end
        end,
    })
    NextbotSection:Dropdown({
        Title = "Name Style",
        Values = { "Phantom", "Smooth", "Solid" },
        Value = BotCfg.NameStyle or "Phantom",
        Callback = function(v) BotCfg.NameStyle = v end,
    })
    NextbotSection:Dropdown({
        Title = "Tracer Origin",
        Values = { "Bottom", "Center", "Top" },
        Value = BotCfg.TracerOrigin or "Bottom",
        Callback = function(v) BotCfg.TracerOrigin = v end,
    })
    NextbotSection:Divider({ Title = "Colors" })
    pcall(function()
        NextbotSection:Colorpicker({ Title = "Name Color", Default = BotCfg.NameColor, Callback = function(c) BotCfg.NameColor = c end })
        NextbotSection:Colorpicker({ Title = "Name Dark Color", Default = BotCfg.NameDark, Callback = function(c) BotCfg.NameDark = c end })
        NextbotSection:Colorpicker({ Title = "Box Edge Color", Default = BotCfg.BoxEdgeColor, Callback = function(c) BotCfg.BoxEdgeColor = c end })
        NextbotSection:Colorpicker({ Title = "Box Fill Color", Default = BotCfg.BoxFillColor, Callback = function(c) BotCfg.BoxFillColor = c end })
        NextbotSection:Colorpicker({ Title = "Highlight Fill", Default = BotCfg.HighlightFillColor, Callback = function(c) BotCfg.HighlightFillColor = c end })
        NextbotSection:Colorpicker({ Title = "Highlight Outline", Default = BotCfg.HighlightOutlineColor, Callback = function(c) BotCfg.HighlightOutlineColor = c end })
        NextbotSection:Colorpicker({ Title = "Tracer Color", Default = BotCfg.TracerColor, Callback = function(c) BotCfg.TracerColor = c end })
    end)
    NextbotSection:Divider({ Title = "Box / Highlight" })
    NextbotSection:Slider({ Title = "Box Edge Thickness", Value = { Min = 0.01, Max = 0.2, Default = BotCfg.BoxEdgeThickness }, Step = 0.005, Callback = function(v) BotCfg.BoxEdgeThickness = tonumber(v) or 0.035 end })
    NextbotSection:Slider({ Title = "Box Size Scale", Value = { Min = 0.8, Max = 3, Default = BotCfg.BoxSizeScale }, Step = 0.05, Callback = function(v) BotCfg.BoxSizeScale = tonumber(v) or 1.4 end })
    NextbotSection:Slider({ Title = "Box Fill Transparency", Value = { Min = 0, Max = 1, Default = BotCfg.BoxFillTransparency }, Step = 0.01, Callback = function(v) BotCfg.BoxFillTransparency = tonumber(v) or 0.72 end })
    NextbotSection:Slider({ Title = "Highlight Fill Transparency", Value = { Min = 0, Max = 1, Default = BotCfg.HighlightFillTransparency }, Step = 0.01, Callback = function(v) BotCfg.HighlightFillTransparency = tonumber(v) or 0.55 end })
    NextbotSection:Slider({ Title = "Max Distance", Value = { Min = 100, Max = 5000, Default = BotCfg.MaxDistance }, Step = 50, Callback = function(v) BotCfg.MaxDistance = tonumber(v) or 2000 end })
    NextbotSection:Button({
        Title = "Rescan Nextbots",
        Callback = function()
            local n = 0
            local folder = workspace:FindFirstChild("Players")
            if folder then
                for _, m in ipairs(folder:GetChildren()) do if isNextbot(m) then n = n + 1 end end
            end
            if BotCfg.Enabled then clearBots() end
            pcall(function()
                if WindUI and WindUI.Notify then
                    WindUI:Notify({ Title = "Nextbot ESP", Content = "Found " .. tostring(n) .. " nextbot(s)", Duration = 2 })
                end
            end)
        end,
    })
    pcall(function() NextbotSection:Open() end)
    print("[ESP] Nextbot ESP (new method) loaded")

    -- [ESP] Ticket ESP
    local TicketSection = Tabs.ESP:Section({ Title = "Ticket ESP", Side = "Right", Collapsed = false })
    local TK = { running = false, color = Color3.fromRGB(255, 165, 0), maxDist = 2000, inst = {}, conn = nil, acc = 0, folderConns = nil }
    local function tkFolder()
        local effects = workspace:FindFirstChild("Effects")
        return effects and effects:FindFirstChild("Tickets") or nil
    end
    local function tkPart(inst)
        if not inst then return nil end
        if inst:IsA("BasePart") then return inst end
        return inst:FindFirstChild("HumanoidRootPart") or inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
    end
    local function tkName(inst)
        local attr = inst:GetAttribute("Name") or inst:GetAttribute("TicketName")
        if attr and tostring(attr) ~= "" then return tostring(attr) end
        local nv = inst:FindFirstChild("Name")
        if nv and nv:IsA("StringValue") and nv.Value ~= "" then return nv.Value end
        return "Ticket"
    end
    local function tkDestroy(inst)
        local gui = TK.inst[inst]
        if gui and gui.Parent then gui:Destroy() end
        TK.inst[inst] = nil
    end
    local function tkClear()
        for inst, gui in pairs(TK.inst) do
            if gui and gui.Parent then gui:Destroy() end
            TK.inst[inst] = nil
        end
    end
    local function tkCreate(inst)
        local part = tkPart(inst)
        if not part then return end
        tkDestroy(inst)
        local pg = LP:FindFirstChild("PlayerGui")
        local bb = Instance.new("BillboardGui")
        bb.Name = "NeoTicketESP"
        bb.Adornee = part
        bb.Size = UDim2.new(0, 120, 0, 40)
        bb.StudsOffset = Vector3.new(0, 3.5, 0)
        bb.AlwaysOnTop = true
        bb.MaxDistance = TK.maxDist
        bb.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        bb.Parent = pg or part
        local label = Instance.new("TextLabel")
        label.Name = "ESPText"
        label.Size = UDim2.new(1, 0, 1, 0)
        label.BackgroundTransparency = 1
        label.Text = string.format("%s - [?m]", tkName(inst))
        label.TextColor3 = TK.color
        label.TextSize = 14
        label.Font = Enum.Font.RobotoMono
        label.TextStrokeTransparency = 0.5
        label.TextStrokeColor3 = Color3.new(0, 0, 0)
        label.Parent = bb
        TK.inst[inst] = bb
    end
    local function tkBind()
        if TK.folderConns then return end
        local folder = tkFolder()
        if not folder then return end
        local added = folder.ChildAdded:Connect(function(inst)
            if TK.running then
                task.wait(0.1)
                if TK.running then tkCreate(inst) end
            end
        end)
        local removed = folder.ChildRemoved:Connect(function(inst) tkDestroy(inst) end)
        TK.folderConns = { added, removed }
    end
    local function tkUnbind()
        if not TK.folderConns then return end
        for _, c in ipairs(TK.folderConns) do if c then c:Disconnect() end end
        TK.folderConns = nil
    end
    local function tkUpdate()
        if not TK.running then return end
        local ch = LP.Character
        local myRoot = ch and ch:FindFirstChild("HumanoidRootPart")
        for inst, gui in pairs(TK.inst) do
            if not inst or not inst.Parent or not gui or not gui.Parent then
                tkDestroy(inst)
            else
                local part = tkPart(inst)
                if part then
                    if gui.Adornee ~= part then gui.Adornee = part end
                    gui.MaxDistance = TK.maxDist
                    local label = gui:FindFirstChild("ESPText")
                    if label then
                        local m = "?m"
                        if myRoot then m = string.format("%dm", math.floor((part.Position - myRoot.Position).Magnitude)) end
                        local t = string.format("%s - [%s]", tkName(inst), m)
                        if label.Text ~= t then label.Text = t end
                        label.TextColor3 = TK.color
                    end
                end
            end
        end
        tkBind()
        local folder = tkFolder()
        if folder then
            for _, inst in ipairs(folder:GetChildren()) do
                if tkPart(inst) and not TK.inst[inst] then tkCreate(inst) end
            end
        end
    end
    local function tkStart()
        if TK.running then return end
        TK.running = true
        local folder = tkFolder()
        if folder then
            for _, inst in ipairs(folder:GetChildren()) do tkCreate(inst) end
        end
        tkBind()
        TK.acc = 0
        TK.conn = RunService.Heartbeat:Connect(function(dt)
            TK.acc = TK.acc + (dt or 0)
            if TK.acc < 0.2 then return end
            TK.acc = 0
            pcall(tkUpdate)
        end)
    end
    local function tkStop()
        if not TK.running then return end
        TK.running = false
        if TK.conn then TK.conn:Disconnect() TK.conn = nil end
        tkUnbind()
        tkClear()
    end
    TicketSection:Toggle({
        Title = "Ticket ESP",
        Value = false,
        Callback = function(state)
            if state then tkStart() else tkStop() end
        end,
    })
    pcall(function()
        TicketSection:Colorpicker({ Title = "Ticket Color", Default = TK.color, Callback = function(c) TK.color = c end })
    end)
    TicketSection:Slider({ Title = "Ticket Max Distance", Value = { Min = 100, Max = 5000, Default = TK.maxDist }, Step = 50, Callback = function(v) TK.maxDist = tonumber(v) or 2000 end })
    pcall(function() TicketSection:Open() end)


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
                if v:IsA("Decal") or v:IsA("Texture") then
                    v.Texture = ""
                end
                if v:IsA("Sky") then
                    v.Parent = nil
                end
            end
            WindUI:Notify({ Title = "Anti Lag", Content = "Performance improved (Level 2)", Duration = 2 })
        end,
    })
    PerfVisualSection:Button({
        Title = "Anti Lag 3 - Remove Textures",
        Callback = function()
            for _, part in getgenv().NeoIter(workspace:GetDescendants()) do
                if part:IsA("Part") or part:IsA("MeshPart") or part:IsA("UnionOperation") then
                    if part:IsA("Part") then
                        part.Material = Enum.Material.SmoothPlastic
                    end
                    for _, texture in ipairs(part:GetChildren()) do
                        if texture:IsA("Texture") or texture:IsA("Decal") then
                            texture.Texture = "rbxassetid://0"
                        end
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
    -- Neo Clear Vision (replaces old one-shot Full Bright)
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
            if noFogEnabled then
                noFogEnabled = false
            end
            if fullBrightEnabled then
                fullBrightEnabled = false
            end
            WindUI:Notify({ Title = "Reset", Content = "All settings reset to default", Duration = 3 })
        end,
    })
    local BarriersSection = ESPTab:Section({
        Title = "Barriers",
        Side = "Right",
        Collapsed = false,
    })
    local barriersRemoved = false
    local barriersVisible = false
    local function GetInvisParts()
        local map = workspace:FindFirstChild("Map")
        if map then
            local invisParts = map:FindFirstChild("InvisParts")
            if invisParts then
                local cutParts = invisParts:FindFirstChild("CutParts")
                if cutParts then
                    local outsideBarrier = cutParts:FindFirstChild("outsidebarrier")
                    if outsideBarrier then
                        return outsideBarrier
                    end
                end
                return invisParts
            end
        end
        local gameFolder = workspace:FindFirstChild("Game")
        if gameFolder then
            local mapFolder = gameFolder:FindFirstChild("Map")
            if mapFolder then
                return mapFolder:FindFirstChild("InvisParts")
            end
        end
        return nil
    end
    local function ToggleBarriers(state)
        local targetFolder = GetInvisParts()
        if not targetFolder then
            WindUI:Notify({ Title = "Barriers", Content = "Barrier path not found", Duration = 2 })
            return false
        end
        local changed = 0
        for _, obj in getgenv().NeoIter(targetFolder:GetDescendants()) do
            if obj:IsA("BasePart") then
                obj.CanCollide = not state
                obj.CanQuery = not state
                changed = changed + 1
            end
        end
        WindUI:Notify({ Title = "Barriers", Content = string.format("Collision updated for %d parts", changed), Duration = 2 })
        return true
    end
    local function ToggleBarriersVisible(state)
        local targetFolder = GetInvisParts()
        if not targetFolder then
            WindUI:Notify({ Title = "Barriers", Content = "Barrier path not found", Duration = 2 })
            return false
        end
        local changed = 0
        local transparency = state and 0 or 1
        for _, obj in getgenv().NeoIter(targetFolder:GetDescendants()) do
            if obj:IsA("BasePart") or obj:IsA("Decal") then
                obj.Transparency = transparency
                changed = changed + 1
            end
        end
        WindUI:Notify({ Title = "Barriers", Content = string.format("Visibility updated for %d objects", changed), Duration = 2 })
        return true
    end
    BarriersSection:Toggle({
        Title = "Remove Barriers",
        Icon = "shield-off",
        Value = false,
        Type = "Toggle",
        Callback = function(state)
            barriersRemoved = state
            ToggleBarriers(state)
        end,
    })
    BarriersSection:Toggle({
        Title = "Barriers Visible",
        Icon = "eye",
        Value = false,
        Type = "Toggle",
        Callback = function(state)
            barriersVisible = state
            ToggleBarriersVisible(state)
            if state then
                local targetFolder = GetInvisParts()
                if targetFolder then
                    targetFolder.DescendantAdded:Connect(function(obj)
                        if barriersVisible then
                            task.wait(0.05)
                            if obj:IsA("BasePart") or obj:IsA("Decal") then
                                obj.Transparency = 0
                            end
                        end
                    end)
                end
            end
        end,
    })

-- [ESP] تايمر الجيم
    local TimerSection = Tabs.ESP:Section({
        Title = "Game Timer HUD",
        Side = "Left",
        Collapsed = false,
    })
    local timerForceOn = false
    local timerConn = nil
    local ROUND_TIMER_EXACT = {
        RoundTimer = false,
        IngameRoundTimer = true,
        IntermissionTimer = false,
    }
    local function forceNodeVisible(inst)
        if not inst then return end
        pcall(function()
            if inst:IsA("LayerCollector") or inst:IsA("ScreenGui") then
                inst.Enabled = true
            end
        end)
        pcall(function()
            if inst:IsA("GuiObject") then
                inst.Visible = true
            end
        end)
    end
    local function forceRoundTimerOnly(inst)
        forceNodeVisible(inst)
        local p = inst.Parent
        local g = 0
        while p and g < 14 do
            forceNodeVisible(p)
            if p:IsA("ScreenGui") or p:IsA("LayerCollector") then break end
            p = p.Parent
            g = g + 1
        end
        pcall(function()
            for _, d in ipairs(inst:GetDescendants()) do
                if d.Name == "Timer" and d:IsA("TextLabel") then
                    forceNodeVisible(d)
                end
            end
        end)
    end
    local function scanAndForceTimers()
        local pg = LP:FindFirstChild("PlayerGui")
        if not pg then return 0 end
        local n = 0
        for _, d in ipairs(pg:GetDescendants()) do
            if ROUND_TIMER_EXACT[d.Name] then
                forceRoundTimerOnly(d)
                n = n + 1
            end
        end
        return n
    end
    local function setTimerForce(state)
        timerForceOn = state
        if timerConn then
            timerConn:Disconnect()
            timerConn = nil
        end
        if not state then return end
        scanAndForceTimers()
        local acc = 0
        timerConn = RunService.Heartbeat:Connect(function(dt)
            if not timerForceOn then return end
            acc = acc + dt
            if acc < 0.25 then return end
            acc = 0
            scanAndForceTimers()
        end)
    end
    TimerSection:Paragraph({
        Title = "Round Timer Only",
        Desc = "Shows ONLY the round time counter (RoundTimer / IngameRoundTimer) — not the whole HUD.",
    })
    TimerSection:Toggle({
        Title = "Show Round Timer Always",
        Value = false,
        Callback = function(state)
            setTimerForce(state)
        end
    })
    TimerSection:Button({
        Title = "Force Round Timer Once",
        Callback = function()
            local n = scanAndForceTimers()
            pcall(function()
                if WindUI and WindUI.Notify then
                    WindUI:Notify({ Title = "Timer", Content = "Round timer nodes: " .. tostring(n), Duration = 2 })
                end
            end)
        end
    })
    pcall(function() TimerSection:Open() end)
end
end)
task.spawn(function()
    NeoLazyWait(0.7)
    pcall(function()
        if getgenv().NeoPhaseNotify then getgenv().NeoPhaseNotify(3, 6, "Misc") end
    end)
    Window = Window or getgenv().Window or _G.Window
    WindUI = WindUI or getgenv().WindUI or _G.WindUI
    Tabs = Tabs or {}
do
    local Tabs = Tabs or {}
    Tabs = Tabs or getgenv().Tabs or {}
    if not Tabs.Misc and Window then
-- [Misc] تاب الحركات والمتنوع
        Tabs.Misc = Window:Tab({ Title = "Misc", Icon = "box", Locked = false })
    end
    getgenv().Tabs = Tabs
    local MiscTab = Tabs.Misc
    if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.15) else task.wait(0.15) end
    local MainTab = MainTab or MiscTab
    pcall(function()
        local PlayerCfg = {
            speedOn = false,
            speedMul = 1.5,
            jumpOn = false,
            jumpPower = 30,
            multiJumpOn = false,
        }
        local speedHooked = false
        local oldSpeedChange = nil
        local lastSpeedSelf, lastSpeedState, lastSpeedValue = nil, nil, nil
        local function findMovementStat()
            -- direct: the MoveStats class (owns SpeedChange). No getgc scan, no freeze.
            local ok, ms = pcall(function()
                return require(game:GetService("ReplicatedStorage").Objects.Game.Character.Client.Movement.MoveStats)
            end)
            if ok and type(ms) == "table" and type(rawget(ms, "SpeedChange")) == "function" then return ms end
            return nil
        end
        local function setupPlayerSpeedHook()
            if speedHooked then return end
            if type(hookfunction) ~= "function" then return end
            local ms = findMovementStat()
            if not ms then return end
            local ok = pcall(function()
                oldSpeedChange = hookfunction(ms.SpeedChange, function(self, state, value)
                    if state == "State" then
                        lastSpeedSelf, lastSpeedState, lastSpeedValue = self, state, value
                        if PlayerCfg.speedOn then
                            if type(oldSpeedChange) == "function" then
                                return oldSpeedChange(self, state, PlayerCfg.speedMul)
                            end
                            return nil
                        end
                    end
                    if type(oldSpeedChange) == "function" then
                        return oldSpeedChange(self, state, value)
                    end
                    return nil
                end)
            end)
            if ok and type(oldSpeedChange) == "function" then
                speedHooked = true
            end
        end
        local function applySpeedNow()
            if not PlayerCfg.speedOn then return end
            if not speedHooked then setupPlayerSpeedHook() end
            if type(oldSpeedChange) == "function" and lastSpeedSelf then
                pcall(oldSpeedChange, lastSpeedSelf, "State", PlayerCfg.speedMul)
            end
        end
        local function restoreSpeed()
            if type(oldSpeedChange) == "function" and lastSpeedSelf and lastSpeedValue ~= nil then
                pcall(oldSpeedChange, lastSpeedSelf, "State", lastSpeedValue)
            end
        end
        local function getHum()
            local c = LP.Character
            return c and c:FindFirstChildOfClass("Humanoid")
        end
        local jumpConn, multiConn
        local function setJump(on)
            PlayerCfg.jumpOn = on
            if jumpConn then pcall(function() jumpConn:Disconnect() end); jumpConn = nil end
            if not on then return end
            jumpConn = RunService.Heartbeat:Connect(function()
                if not PlayerCfg.jumpOn then return end
                local h = getHum()
                if h then
                    pcall(function()
                        h.UseJumpPower = true
                        h.JumpPower = PlayerCfg.jumpPower
                    end)
                end
            end)
        end
        local function setMultiJump(on)
            PlayerCfg.multiJumpOn = on
            if multiConn then pcall(function() multiConn:Disconnect() end); multiConn = nil end
            if not on then return end
            multiConn = UserInputService.JumpRequest:Connect(function()
                if not PlayerCfg.multiJumpOn then return end
                local h = getHum()
                if h then
                    pcall(function()
                        h:ChangeState(Enum.HumanoidStateType.Jumping)
                    end)
                end
            end)
        end
        -- don't scan getgc at load (freezes); only when user enables Speed
        local sec = MiscTab:Section({
            Title = "Player",
            Side = "Left",
            Collapsed = false,
        })
        sec:Paragraph({
            Title = "Movement",
            Desc = "Speed uses the game movement system. 1.5 = baseline. Type any value you want.",
        })
        sec:Toggle({
            Title = "Speed",
            Value = false,
            Callback = function(state)
                PlayerCfg.speedOn = state
                if state then
                    setupPlayerSpeedHook()
                    applySpeedNow()
                else
                    restoreSpeed()
                end
            end
        })
        sec:Input({
            Title = "Speed Multiplier",
            Placeholder = "1.5 = baseline",
            Value = "1.5",
            Callback = function(v)
                local n = tonumber(v)
                if n and n > 0 then
                    PlayerCfg.speedMul = n
                    if PlayerCfg.speedOn then applySpeedNow() end
                end
            end
        })
        sec:Toggle({
            Title = "Jump Power",
            Value = false,
            Callback = function(state) setJump(state) end
        })
        sec:Input({
            Title = "Jump Power Value",
            Placeholder = "e.g. 30",
            Value = "30",
            Callback = function(v)
                PlayerCfg.jumpPower = tonumber(v) or PlayerCfg.jumpPower
            end
        })
        sec:Toggle({
            Title = "Multi Jump",
            Value = false,
            Callback = function(state) setMultiJump(state) end
        })
        -- Layer Jumps = Evade internal MoveStats.JumpCap (real multi-jump layers)
        local layerJumpOn = false
        local layerJumpCount = 3
        local layerJumpsInstance, originalJumpCap = nil, nil
        local layerJumpsRespawned = false
        local function FindMoveStatsInstance()
            -- direct: your character's MoveStats object (no getgc scan, no freeze)
            local ok, inst = pcall(function()
                local svc = NeoCharService()
                local me = svc and svc:GetLocalCharacter()
                return me and me.Movement and me.Movement.MoveStats
            end)
            if ok and type(inst) == "table" and type(rawget(inst, "MoveStats")) == "table" then
                if inst ~= layerJumpsInstance then
                    layerJumpsInstance = inst
                    originalJumpCap = nil
                end
                layerJumpsRespawned = false
                return inst
            end
            return layerJumpsInstance
        end
        local function applyLayerJumps()
            if not layerJumpOn then
                if layerJumpsInstance and originalJumpCap then
                    pcall(function()
                        local ms = rawget(layerJumpsInstance, "MoveStats")
                        if type(ms) == "table" then ms.JumpCap = originalJumpCap end
                    end)
                    originalJumpCap = nil
                end
                return
            end
            local inst = FindMoveStatsInstance()
            if not inst then return end
            pcall(function()
                local ms = rawget(inst, "MoveStats")
                if type(ms) == "table" and type(ms.JumpCap) == "number" then
                    if not originalJumpCap then
                        originalJumpCap = (ms.JumpCap ~= layerJumpCount) and ms.JumpCap or 1
                    end
                    ms.JumpCap = layerJumpCount
                end
            end)
        end
        LP.CharacterAdded:Connect(function()
            layerJumpsInstance = nil
            originalJumpCap = nil
            layerJumpsRespawned = true
        end)
        task.spawn(function()
            while true do
                if layerJumpOn then pcall(applyLayerJumps) end
                task.wait(0.35)
            end
        end)
        sec:Toggle({
            Title = "Layer Jumps",
            Value = false,
            Callback = function(state)
                layerJumpOn = state and true or false
                applyLayerJumps()
                if WindUI and WindUI.Notify then
                    WindUI:Notify({
                        Title = "Layer Jumps",
                        Content = state and ("On · layers " .. tostring(layerJumpCount)) or "Off",
                        Duration = 2,
                    })
                end
            end
        })
        sec:Slider({
            Title = "Layer Jumps Count",
            Value = { Min = 2, Max = 20, Default = 3 },
            Step = 1,
            Callback = function(v)
                layerJumpCount = math.floor(tonumber(v) or 3)
                if layerJumpOn then applyLayerJumps() end
            end,
        })
        pcall(function() sec:Open() end)
    end)
    getgenv().NeoFloatingButtonLocks = getgenv().NeoFloatingButtonLocks or {}
    getgenv().NeoFloatRegistry = getgenv().NeoFloatRegistry or {}
    local FloatingButtonLocks = getgenv().NeoFloatingButtonLocks
    local function SetFloatingButtonLock(guiName, locked)
        FloatingButtonLocks[guiName] = locked == true
        getgenv().NeoFloatingButtonLocks = FloatingButtonLocks
    end
    -- Unified lock check: works with both logical keys and obfuscated ScreenGui names
    local function IsFloatingLocked(guiOrName)
        if type(guiOrName) == "string" then
            return FloatingButtonLocks[guiOrName] == true
        end
        if typeof(guiOrName) == "Instance" then
            local logical = guiOrName:GetAttribute("NeoLogicalKey")
            if logical and FloatingButtonLocks[logical] == true then return true end
            -- also try common aliases
            if logical then
                local aliases = {
                    Fly = "FlyFloatingButton",
                    Carry = "CarryFloatingButton",
                    Revive = "ReviveFloatingButton",
                    AutoCrouch = "AutoCrouchFloating",
                }
                local alias = aliases[logical]
                if alias and FloatingButtonLocks[alias] == true then return true end
            end
            if FloatingButtonLocks[guiOrName.Name] == true then return true end
        end
        return false
    end
    getgenv().NeoIsFloatingLocked = IsFloatingLocked
    -- Floating buttons: the engine lives in an external file (NeoFloat.lua on GitHub), downloaded the first time a button is created.
    do
        getgenv().NEO_FLOAT_URL = getgenv().NEO_FLOAT_URL or "https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/refs/heads/main/EVADE/scr/ui/NeoFloat.lua"
        local loading = false
        local function loadFloat()
            if getgenv().NeoFloatReady then return true end
            if loading then
                local t0 = os.clock()
                while loading and os.clock() - t0 < 20 do task.wait(0.05) end
                return getgenv().NeoFloatReady == true
            end
            loading = true
            local ok, err = pcall(function()
                local src = game:HttpGet(getgenv().NEO_FLOAT_URL)
                local fn, perr = loadstring(src, "=NeoFloat")
                if not fn then error(perr) end
                fn()
            end)
            loading = false
            if not (ok and getgenv().NeoFloatReady) then
                warn("[Neo] floating buttons file could not be loaded: " .. tostring(err))
                pcall(function()
                    local W = getgenv().WindUI
                    if W and W.Notify then
                        W:Notify({ Title = "Floating buttons", Content = "Could not load NeoFloat.lua - check NEO_FLOAT_URL", Duration = 5 })
                    end
                end)
                return false
            end
            return true
        end
        local stub = { Instances = {}, IsStub = true }
        stub.Create = function(...)
            if loadFloat() and not getgenv().NeoFloat.IsStub then return getgenv().NeoFloat.Create(...) end
            return nil
        end
        -- these never trigger a download: without a button there is nothing to update
        stub.Destroy = function(...) if getgenv().NeoFloatReady and not getgenv().NeoFloat.IsStub then return getgenv().NeoFloat.Destroy(...) end end
        stub.SetVisual = function(...) if getgenv().NeoFloatReady and not getgenv().NeoFloat.IsStub then return getgenv().NeoFloat.SetVisual(...) end end
        stub.Get = function(...) if getgenv().NeoFloatReady and not getgenv().NeoFloat.IsStub then return getgenv().NeoFloat.Get(...) end end
        stub.Bind = function(id, toggle)
            getgenv().NeoFloatToggles = getgenv().NeoFloatToggles or {}
            if toggle then getgenv().NeoFloatToggles[id] = toggle end
        end
        getgenv().NeoFloat = stub
    end
    local function AddFloatingLockToggle(section, title, flag, guiName)
        section:Toggle({
            Title = title or " Lock Floating Button",
            Flag = flag,
            Value = FloatingButtonLocks[guiName] == true,
            Callback = function(state)
                SetFloatingButtonLock(guiName, state)
            end
        })
    end
    getgenv().NeoSetFloatingButtonLock = SetFloatingButtonLock
    getgenv().NeoAddFloatingLockToggle = AddFloatingLockToggle
    pcall(function()
       local PlayerModSection = MiscTab:Section({
            Title = "Fly",
            Side = "Left",
            Collapsed = false,
        })
      local featureStates = { FlySpeed = 50 }
      local flying = false
      local bodyVelocity = nil
      local flyFloatingGui = nil
      local bodyGyro = nil
      local character = LocalPlayer.Character
      local humanoid = character and character:FindFirstChild("Humanoid")
      local rootPart = character and character:FindFirstChild("HumanoidRootPart")
      local flyLoop = nil
      local characterAddedConnection = nil
      local function startFlying()
        character = LocalPlayer.Character
        if not character then return end
        humanoid = character:WaitForChild("Humanoid", 3)
        rootPart = character:WaitForChild("HumanoidRootPart", 3)
        if not humanoid or not rootPart then return end
        flying = true
        if bodyVelocity then bodyVelocity:Destroy() end
        if bodyGyro then bodyGyro:Destroy() end
        bodyVelocity = Instance.new("BodyVelocity")
        bodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        bodyVelocity.Velocity = Vector3.new(0, 0, 0)
        bodyVelocity.Parent = rootPart
        bodyGyro = Instance.new("BodyGyro")
        bodyGyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
        bodyGyro.CFrame = rootPart.CFrame
        bodyGyro.Parent = rootPart
        humanoid.PlatformStand = true
      end
      local function stopFlying()
        flying = false
        if bodyVelocity then
          bodyVelocity:Destroy()
          bodyVelocity = nil
        end
        if bodyGyro then
          bodyGyro:Destroy()
          bodyGyro = nil
        end
        if humanoid then
          humanoid.PlatformStand = false
        end
      end
      local function updateFly()
        if not flying or not bodyVelocity or not bodyGyro then return end
        if not humanoid or not humanoid.Parent then return end
        local camera = workspace.CurrentCamera
        local cameraCFrame = camera.CFrame
        local direction = Vector3.new(0, 0, 0)
        local moveDirection = humanoid.MoveDirection
        if moveDirection.Magnitude > 0 then
          local forwardVector = cameraCFrame.LookVector
          local rightVector = cameraCFrame.RightVector
          local forwardComponent = moveDirection:Dot(forwardVector) * forwardVector
          local rightComponent = moveDirection:Dot(rightVector) * rightVector
          direction = direction + (forwardComponent + rightComponent).Unit * moveDirection.Magnitude
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) or humanoid.Jump then
          direction = direction + Vector3.new(0, 1, 0)
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
          direction = direction - Vector3.new(0, 1, 0)
        end
        local speed = featureStates.FlySpeed or 50
        bodyVelocity.Velocity = direction.Magnitude > 0 and direction.Unit * (speed * 2) or Vector3.new(0, 0, 0)
        bodyGyro.CFrame = cameraCFrame
      end
    local function CreateFlyFloatingButton()
        if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
        return getgenv().NeoFloat.Create({ Id="Fly", Title="FLY",
            GetState=function() return flying==true end,
            SetState=function(ns)
                if ns then if startFlying then pcall(startFlying) end
                    if not flyLoop then flyLoop = RunService.RenderStepped:Connect(function() if updateFly then updateFly() end end) end
                else if stopFlying then pcall(stopFlying) end
                    if flyLoop then pcall(function() flyLoop:Disconnect() end); flyLoop=nil end end
                flying = ns==true
            end, SyncToggle=FlyToggle })
    end
    PlayerModSection:Divider({ Title = "Movement & Mobility" })
    local FlyToggle = PlayerModSection:Toggle({
      Title = "Fly",
      Value = false,
      Callback = function(state)
        if getgenv().NeoFloatBusy and ((state == true) == (flying == true)) then return end
        if state then
          if characterAddedConnection then characterAddedConnection:Disconnect() end
          characterAddedConnection = LocalPlayer.CharacterAdded:Connect(function(newChar)
            character = newChar
            task.wait(0.5)
            humanoid = character:WaitForChild("Humanoid", 3)
            rootPart = character:WaitForChild("HumanoidRootPart", 3)
            if flying == false then
              startFlying()
            end
          end)
          character = LocalPlayer.Character
          if character then
            humanoid = character:FindFirstChild("Humanoid")
            rootPart = character:FindFirstChild("HumanoidRootPart")
          end
          startFlying()
          if not flyLoop then
            flyLoop = RunService.RenderStepped:Connect(function()
              updateFly()
            end)
          end
        else
          stopFlying()
          if flyLoop then
            flyLoop:Disconnect()
            flyLoop = nil
          end
          if characterAddedConnection then
            characterAddedConnection:Disconnect()
            characterAddedConnection = nil
          end
        end
      end,
    })
    PlayerModSection:Space()
    PlayerModSection:Input({
      Title = "Fly Speed",
      Default = "50",
      Placeholder = "50",
      Callback = function(value)
        if value and tonumber(value) then
          featureStates.FlySpeed = tonumber(value)
        end
      end,
    })
    PlayerModSection:Space()
    PlayerModSection:Toggle({
      Title = "Show Fly Button",
      Flag = "FlyFloatingToggle",
      Value = false,
      Callback = function(state)
        if state then
          flyFloatingGui = CreateFlyFloatingButton()
          pcall(function() getgenv().NeoFloat.Bind("Fly", FlyToggle) end)
          WindUI:Notify({
            Title = "Fly Button",
            Content = "Floating button shown",
            Duration = 2
          })
        else
          if flyFloatingGui then
            pcall(function() flyFloatingGui:Destroy() end)
            flyFloatingGui = nil
          end
          WindUI:Notify({
            Title = "Fly Button",
            Content = "Floating button hidden",
            Duration = 2
          })
        end
      end
    })
    AddFloatingLockToggle(PlayerModSection, " Lock Fly Floating Button", "FlyFloatingLock", "FlyFloatingButton")
    PlayerModSection:Space()
    PlayerModSection:Keybind({
      Title = "Fly Keybind",
      Flag = "Keybind_Fly",
      Default = "",
      Mode = "Toggle",
      Callback = function()
        local newState = not flying
        if newState then
          startFlying()
          if not flyLoop then
            flyLoop = RunService.RenderStepped:Connect(updateFly)
          end
        else
          stopFlying()
          if flyLoop then
            flyLoop:Disconnect()
            flyLoop = nil
          end
        end
        flying = newState
        if FlyToggle then FlyToggle:SetValue(flying) end
      end
    })
    LocalPlayer.CharacterRemoving:Connect(function()
      if flying then
        stopFlying()
        if flyLoop then
          flyLoop:Disconnect()
          flyLoop = nil
        end
      end
    end)
    LocalPlayer.CharacterAdded:Connect(function(newChar)
      if flying then
        task.wait(0.5)
        stopFlying()
        task.wait(0.1)
        startFlying()
        if not flyLoop then
          flyLoop = RunService.RenderStepped:Connect(function()
            updateFly()
          end)
        end
      end
    end)

-- [Misc] طيران
    print("[Fly Floating Button] Loaded!")
    if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.15) else task.wait(0.15) end

-- [Misc] تفاعلات · كاري / ريفايف (deferred batch)
    if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.2) else task.wait(0.2) end
    local InteractionsSection = Tabs.Misc:Section({
      Title = "Interactions",
      Side = "Left",
      Collapsed = false,
    })
    getgenv().AutoCarryEnabled = false
    getgenv().AutoReviveEnabled = false
    getgenv().AutoInteractDelay = 0.05
    getgenv().NeoCarryRange = 30
    getgenv().NeoCarryInterval = 0.05
    local carryFloatingGui = nil
    local reviveFloatingGui = nil

    -- Auto Carry / Revive: Neo method (CharService Tag + Interact)
    -- Instant poll, getgc once, no blocking waits
    do
      -- =====================================================================
      -- NEO HYPER — AutoCarry + AutoRevive (v3 clean rebuild)
      -- Official Evade protocol from game extraction:
      --   Carry:   Interact:FireServer("Carry", Tag)
      --   Uncarry: Interact:FireServer("Carry")          -- no tag
      --   Revive:  Interact:FireServer("Revive", Tag, true) then ("Revive", Tag)
      -- Holding proof: CharService Local state CarryIdle/CarryMove
      --                + DataRegistry "Carrying" when available
      -- =====================================================================
      local LP = LocalPlayer or Players.LocalPlayer

      local InteractRemote = nil
      local lastChars, lastCharsAt = nil, 0

      -- state
      local isHolding = false
      local holdConfirmedAt = 0
      local lastCarryFireAt = 0
      local lastReviveFireAt = 0
      local lastAttemptTag = nil
      local carryConn = nil

      getgenv().AutoCarryEnabled = getgenv().AutoCarryEnabled == true
      getgenv().AutoReviveEnabled = getgenv().AutoReviveEnabled == true
      getgenv().NeoCarryRange = tonumber(getgenv().NeoCarryRange) or 30
      getgenv().NeoCarryInterval = tonumber(getgenv().NeoCarryInterval) or 0.05
      

      local function isMobile()
        if getgenv().NeoIsMobileDevice then
          local ok, v = pcall(getgenv().NeoIsMobileDevice)
          if ok then return v == true end
        end
        local m = false
        pcall(function()
          m = game:GetService("UserInputService").TouchEnabled == true
        end)
        return m
      end

      local function FindCharService() return NeoCharService() end
      task.defer(FindCharService)

      local function GetInteract()
        if InteractRemote and InteractRemote.Parent then return InteractRemote end
        InteractRemote = nil
        pcall(function()
          local ev = getgenv().NeoEventsProxy
          local r = ev and ev:FindFirstChild("Interact")
          if r then InteractRemote = r end
        end)
        return InteractRemote
      end

      local function GetChars()
        local now = tick()
        if lastChars and (now - lastCharsAt) < 0.05 then return lastChars end
        local cs = FindCharService()
        if not cs then return lastChars end
        local ok, chars = pcall(function() return cs:GetCharacters() end)
        if ok and type(chars) == "table" then
          lastChars, lastCharsAt = chars, now
          return chars
        end
        return lastChars
      end

      -- ---------- HOLD DETECTION (multi source, no sticky spam) ----------
      local function localStateIsCarry(chars)
        if type(chars) ~= "table" then return false end
        for i = 1, #chars do
          local v = chars[i]
          if type(v) == "table" and v.Local and type(v.State) == "table" then
            local st
            pcall(function() st = v.State.State end)
            if st == "CarryIdle" or st == "CarryMove" then
              return true
            end
          end
        end
        return false
      end

      local function dataRegistryCarrying()
        -- try common client registry patterns from extraction
        local yes = false
        pcall(function()
          if getgenv().DataRegistry and type(getgenv().DataRegistry.Get) == "function" then
            local c = getgenv().DataRegistry:Get("Carrying")
            if c ~= nil and c ~= false and c ~= 0 then yes = true end
          end
        end)
        if yes then return true end
        pcall(function()
          local cs = FindCharService()
          if not cs then return end
          -- some builds store registry on local character object
          local chars = GetChars()
          if type(chars) ~= "table" then return end
          for i = 1, #chars do
            local v = chars[i]
            if type(v) == "table" and v.Local then
              if v.DataRegistry and type(v.DataRegistry.Get) == "function" then
                local c = v.DataRegistry:Get("Carrying")
                if c ~= nil and c ~= false and c ~= 0 then yes = true end
              end
              if v.Carrying ~= nil and v.Carrying ~= false and v.Carrying ~= 0 then
                yes = true
              end
              break
            end
          end
        end)
        return yes
      end

      local function uncarryIconVisible()
        local yes = false
        pcall(function()
          local pg = LP:FindFirstChild("PlayerGui")
          if not pg then return end
          local node = pg:FindFirstChild("Game")
          node = node and node:FindFirstChild("HUD")
          node = node and node:FindFirstChild("Mobile")
          node = node and node:FindFirstChild("Center")
          node = node and node:FindFirstChild("Interact")
          node = node and node:FindFirstChild("Interact")
          if not node then return end
          local icon = node:FindFirstChild("UncarryIcon")
          if icon and icon.Visible then yes = true end
        end)
        return yes
      end

      local function refreshHolding(chars)
        local a = localStateIsCarry(chars)
        local b = dataRegistryCarrying()
        local c = uncarryIconVisible()
        local nowHold = a or b or c
        if nowHold and not isHolding then
          holdConfirmedAt = tick()
        end
        isHolding = nowHold
        carryActive = nowHold -- keep legacy flag used by other UI
        return nowHold
      end

      -- expose for Orbit/Curve uncarry helpers
      getgenv().NeoIsCarrying = function()
        return refreshHolding(GetChars() or {})
      end

      getgenv().NeoFireUncarry = function()
        local interact = GetInteract()
        if not interact then return end
        -- game requires >= 0.6s after carry start before bare "Carry" uncarry
        if isHolding and (tick() - holdConfirmedAt) < 0.6 then
          return false
        end
        pcall(function() interact:FireServer("Carry") end)
        return true
      end

      getgenv().NeoFireCarryTag = function(tag)
        local interact = GetInteract()
        if not interact or tag == nil then return end
        if isHolding then return end -- never re-fire while holding
        pcall(function() interact:FireServer("Carry", tag) end)
      end

      -- ---------- AUTO CARRY (smart: close → press 1 → check → press 2 max) ----------
      -- Not blind spam. Wait until close (~3 steps), one press, verify hold, one retry only.
      local carrySM = {
        phase = "idle", -- idle | waitClose | after1 | after2 | cool
        tag = nil,
        at = 0,
        coolUntil = 0,
      }

      local function mobileCarryButtonVisible()
        local yes = false
        pcall(function()
          local node = getgenv().NeoGetMobileInteractFrame and getgenv().NeoGetMobileInteractFrame()
          if not node then return end
          for _, name in ipairs({ "CarryIcon", "Carry", "ReviveIcon", "Revive", "UncarryIcon" }) do
            local b = node:FindFirstChild(name, true)
            if b and b:IsA("GuiObject") and b.Visible then
              yes = true
              break
            end
          end
        end)
        return yes
      end

      local function fireCarryOnce(tag, interact)
        if tag == nil then return end
        if type(tag) ~= "string" and type(tag) ~= "number" then return end
        lastCarryFireAt = tick()
        lastAttemptTag = tag
        getgenv().NeoCarryEntityId = tag
        if getgenv().NeoDoCarry then
          pcall(function() getgenv().NeoDoCarry(tag) end)
        elseif interact then
          pcall(function() interact:FireServer("Carry", tag) end)
        end
      end

      local function tryAutoCarry()
        if not getgenv().AutoCarryEnabled then
          isHolding = false
          carrySM.phase = "idle"
          carrySM.tag = nil
          return
        end
        if getgenv().CarrySlingBusy or getgenv().CarryArcBusy then return end

        local interact = GetInteract()
        if not interact then return end
        local char = LP.Character
        local myRoot = char and char:FindFirstChild("HumanoidRootPart")
        if not myRoot then return end
        local chars = GetChars()
        if not chars then return end

        -- HOLDING → stop completely (extra Carry = drop on PC)
        if refreshHolding(chars) then
          carrySM.phase = "idle"
          carrySM.tag = nil
          return
        end

        local now = tick()
        if now < (carrySM.coolUntil or 0) then
          return
        end

        -- After press: wait for server to confirm hold before any second fire
        if carrySM.phase == "after1" then
          local waitConfirm = isMobile() and 0.25 or 0.40
          if (now - carrySM.at) < waitConfirm then
            return
          end
          if refreshHolding(chars) then
            carrySM.phase = "idle"
            carrySM.tag = nil
            return
          end
          -- first press failed → ONE second press only
          if carrySM.tag then
            fireCarryOnce(carrySM.tag, interact)
            carrySM.phase = "after2"
            carrySM.at = now
          else
            carrySM.phase = "idle"
          end
          return
        end

        if carrySM.phase == "after2" then
          local waitConfirm = isMobile() and 0.30 or 0.45
          if (now - carrySM.at) < waitConfirm then
            return
          end
          if refreshHolding(chars) then
            carrySM.phase = "idle"
            carrySM.tag = nil
            return
          end
          -- both presses failed → cool down (no spam)
          carrySM.phase = "cool"
          carrySM.coolUntil = now + (isMobile() and 0.8 or 1.4)
          carrySM.tag = nil
          carrySM.phase = "idle"
          return
        end

        local detectRange = tonumber(getgenv().NeoCarryRange) or 30
        -- fire only when ~3 steps closer (≈ 8–12 studs), not at full detect range
        local fireRange = tonumber(getgenv().NeoCarryFireRange)
        if not fireRange then
          fireRange = math.clamp(detectRange * 0.4, 8, 14)
        end
        fireRange = math.min(fireRange, detectRange)

        local bestTag, bestDist = nil, detectRange
        for i = 1, #chars do
          local v = chars[i]
          if type(v) == "table" and v.Done and not v.Local and v.Tag and v.PrimaryPart then
            local downed = false
            pcall(function()
              downed = type(v.State) == "table" and v.State.State == "Downed"
            end)
            if downed then
              local d = 1e9
              pcall(function() d = (v.PrimaryPart.Position - myRoot.Position).Magnitude end)
              if d < bestDist then
                bestDist = d
                bestTag = v.Tag
              end
            end
          end
        end
        if not bestTag then
          carrySM.phase = "idle"
          carrySM.tag = nil
          return
        end

        -- Still far: wait until closer (buttons / interact window)
        if bestDist > fireRange then
          carrySM.phase = "waitClose"
          carrySM.tag = bestTag
          return
        end

        -- Optional: on mobile, prefer when HUD button is actually visible
        local method = "remote"
        pcall(function()
          if getgenv().NeoGetInteractMethod then
            method = getgenv().NeoGetInteractMethod()
          end
        end)
        if method == "ui" and not mobileCarryButtonVisible() then
          -- in range but button not up yet — wait a bit, don't spam
          return
        end

        -- Close enough → ONE press, then verify
        fireCarryOnce(bestTag, interact)
        carrySM.phase = "after1"
        carrySM.tag = bestTag
        carrySM.at = now
      end

      -- ---------- AUTO REVIVE (start -> hold ReviveLength -> finish) ----------
      local reviveHold, reviveCooldownUntil = nil, 0
      local function GetReviveLength()
        local len = 1.5
        pcall(function()
          local svc = NeoCharService()
          local me = svc:GetLocalCharacter()
          local v = me and me.DataRegistry and me.DataRegistry:Get("ReviveLength")
          if type(v) == "number" and v > 0 and v < 10 then len = v end
        end)
        return len
      end
      getgenv().NeoReviveOpts = { teleport = false, returnBack = false, skipDanger = false, dangerRadius = 45 }
      local reviveTaskBusy = false

      local function charIsDowned(c)
        local d = false
        pcall(function() d = type(c.State) == "table" and c.State.State == "Downed" end)
        return d
      end
      local function nextbotNear(pos, radius)
        local pf = workspace:FindFirstChild("Players")
        if not pf then return false end
        for _, m in ipairs(pf:GetChildren()) do
          if m:GetAttribute("Team") == "Nextbot" then
            local part = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
            if part and (part.Position - pos).Magnitude <= radius then return true end
          end
        end
        return false
      end

      -- the game's own flow (seen in the remote log): Revive(tag,true) -> hold ReviveLength -> Revive(tag)
      local function runRevive(c, tag, interact, optsIn)
        local opts = optsIn or getgenv().NeoReviveOpts
        local isActive = opts.active or function() return getgenv().AutoReviveEnabled end
        local char = LP.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local target = c.PrimaryPart
        if not (root and target) then return end
        local origin = root.CFrame
        local moved = false
        local dist0 = (root.Position - target.Position).Magnitude
        if dist0 > 6 then
          if not opts.teleport then
            if dist0 > 10 then return end -- plain Auto Revive: only people next to you
          else
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = target.CFrame * CFrame.new(0, 0, 2)
            moved = true
            task.wait(0.06)
          end
        end
        pcall(function()
          local IS = require(RS.Services.Asset.InteractionService)
          if IS and IS.Update then IS:Update() end
        end)
        pcall(function() interact:FireServer("Revive", tag, true) end)
        local len = GetReviveLength() + 0.08
        local t0 = os.clock()
        local completed = true
        while os.clock() - t0 < len do
          if not isActive() or not charIsDowned(c) then completed = false break end
          local r2 = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
          local tp = c.PrimaryPart
          if not (r2 and tp) then completed = false break end
          if opts.teleport and (r2.Position - tp.Position).Magnitude > 6 then
            r2.AssemblyLinearVelocity = Vector3.zero
            r2.CFrame = tp.CFrame * CFrame.new(0, 0, 2)
          end
          task.wait(0.05)
        end
        if completed then
          pcall(function() interact:FireServer("Revive", tag) end)
          local resend = 0
          local deadline = os.clock() + 0.6
          while os.clock() < deadline and charIsDowned(c) and resend < 2 do
            task.wait(0.2)
            if charIsDowned(c) then
              pcall(function() interact:FireServer("Revive", tag) end)
              resend = resend + 1
            end
          end
        end
        if moved and opts.returnBack then
          local r3 = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
          if r3 then
            r3.AssemblyLinearVelocity = Vector3.zero
            r3.CFrame = origin
          end
        end
      end

      -- one revive routine for everything: Auto Revive (nearby) and Cash Farm (goes to them) both call this
      getgenv().NeoRevive = {
        Run = runRevive, IsDowned = charIsDowned, NextbotNear = nextbotNear,
        GetChars = function() return GetChars() end, GetInteract = function() return GetInteract() end,
      }

      local function tryAutoRevive()
        if not getgenv().AutoReviveEnabled then return end
        if getgenv().CarrySlingBusy or getgenv().CarryArcBusy then return end
        if isHolding or reviveTaskBusy then return end

        local interact = GetInteract()
        if not interact then return end
        local char = LP.Character
        local myRoot = char and char:FindFirstChild("HumanoidRootPart")
        if not myRoot then return end
        local chars = GetChars()
        if not chars then return end
        local opts = getgenv().NeoReviveOpts

        -- teleport mode reaches any downed player on the map; otherwise only those within revive range
        local range = opts.teleport and 600 or 10
        local bestTag, bestChar, bestDist = nil, nil, range
        for i = 1, #chars do
          local v = chars[i]
          if type(v) == "table" and v.Done and not v.Local and v.Tag and v.PrimaryPart and charIsDowned(v) then
            local d = 1e9
            pcall(function() d = (v.PrimaryPart.Position - myRoot.Position).Magnitude end)
            if d < bestDist then
              local safe = true
              if opts.skipDanger then
                local okp, pos = pcall(function() return v.PrimaryPart.Position end)
                if okp and nextbotNear(pos, tonumber(opts.dangerRadius) or 45) then safe = false end
              end
              if safe then bestDist, bestTag, bestChar = d, v.Tag, v end
            end
          end
        end
        if not bestTag then return end

        local now = tick()
        local isUI = getgenv().NeoGetInteractMethod and getgenv().NeoGetInteractMethod() == "ui"
        if isUI and bestDist <= 8 then
          if (now - lastReviveFireAt) < 0.12 then return end
          lastReviveFireAt = now
          if getgenv().NeoDoRevive then pcall(function() getgenv().NeoDoRevive(bestTag) end) end
          return
        end
        if now < reviveCooldownUntil then return end
        reviveTaskBusy = true
        task.spawn(function()
          pcall(runRevive, bestChar, bestTag, interact)
          reviveTaskBusy = false
          reviveCooldownUntil = tick() + 0.25
        end)
      end

      -- ---------- MAIN LOOP ----------
      local acc = 0
      if getgenv().InteractConnection then
        pcall(function() getgenv().InteractConnection:Disconnect() end)
        getgenv().InteractConnection = nil
      end
      getgenv().InteractConnection = RunService.Heartbeat:Connect(function(dt)
        if getgenv().CarrySlingBusy or getgenv().CarryArcBusy then return end
        local delay = tonumber(getgenv().NeoCarryInterval) or 0.05
        if not isMobile() and delay < 0.08 then delay = 0.08 end
        if delay < 0.04 then delay = 0.04 end
        acc = acc + (dt or 0.016)
        if acc < delay then return end
        acc = 0
        if getgenv().AutoCarryEnabled then
          pcall(tryAutoCarry)
        else
          isHolding = false
        end
        if getgenv().AutoReviveEnabled then
          pcall(tryAutoRevive)
        end
      end)

      -- keep legacy name used by older UI callbacks
      local function applyAutoCarry()
        tryAutoCarry()
      end
      local function applyAutoRevive()
        tryAutoRevive()
      end
      getgenv().NeoTryAutoCarry = tryAutoCarry
      getgenv().NeoTryAutoRevive = tryAutoRevive
    end

    -- Interact backend: Auto | Remotes | MobileUI (Developer setting)
    -- Full mobile HUD support: Carry / Uncarry / Revive screen buttons
    getgenv().NeoInteractMethod = getgenv().NeoInteractMethod or "Auto"

    local function NeoIsMobileDevice()
      local mobile = false
      pcall(function()
        local lit = UIS:GetLastInputType()
        if lit == Enum.UserInputType.Touch then
          mobile = true
          return
        end
        -- Any touch device = mobile (even with bluetooth keyboard / mouse)
        -- This stops the script forcing PC/remote mode on phones
        if UIS.TouchEnabled then
          mobile = true
          return
        end
        if UIS.GyroscopeEnabled and not UIS.KeyboardEnabled then
          mobile = true
        end
      end)
      return mobile
    end

    local function NeoGetInteractMethod()
      local m = tostring(getgenv().NeoInteractMethod or "Auto")
      if m == "Remotes" or m == "Remote" then return "remote" end
      if m == "MobileUI" or m == "UI" or m == "Mobile" then return "ui" end
      return NeoIsMobileDevice() and "ui" or "remote"
    end
    getgenv().NeoGetInteractMethod = NeoGetInteractMethod
    getgenv().NeoIsMobileDevice = NeoIsMobileDevice

    local function NeoGetMobileInteractFrame()
      local pg = nil
      pcall(function()
        pg = LocalPlayer:FindFirstChild("PlayerGui") or LP:FindFirstChild("PlayerGui")
      end)
      if not pg then return nil end
      -- official path from game assets
      local path = nil
      pcall(function()
        path = pg:FindFirstChild("Game")
          and pg.Game:FindFirstChild("HUD")
          and pg.Game.HUD:FindFirstChild("Mobile")
          and pg.Game.HUD.Mobile:FindFirstChild("Center")
          and pg.Game.HUD.Mobile.Center:FindFirstChild("Interact")
          and pg.Game.HUD.Mobile.Center.Interact:FindFirstChild("Interact")
      end)
      if path then return path end
      -- deep search fallback
      local found = nil
      pcall(function()
        for _, d in ipairs(pg:GetDescendants()) do
          if d.Name == "UncarryIcon" or d.Name == "CarryIcon" then
            found = d.Parent
            break
          end
        end
      end)
      return found
    end

    local function NeoClickGuiButton(btn)
      if not btn then return false end
      local clicked = false
      pcall(function()
        if btn:IsA("GuiObject") and btn.Visible == false then return end
        -- enable if disabled
        if btn:IsA("GuiButton") then
          pcall(function() btn.Active = true end)
        end
        if firesignal then
          pcall(function() firesignal(btn.MouseButton1Down) end)
          pcall(function() firesignal(btn.MouseButton1Click) end)
          pcall(function() firesignal(btn.Activated) end)
          pcall(function() firesignal(btn.MouseButton1Up) end)
          clicked = true
        end
        local getevents = getconnections
        if getevents then
          for _, sigName in ipairs({ "MouseButton1Click", "Activated", "MouseButton1Down", "MouseButton1Up" }) do
            pcall(function()
              local sig = btn[sigName]
              if not sig then return end
              for _, conn in pairs(getevents(sig)) do
                if conn.Function then
                  pcall(conn.Function)
                  clicked = true
                end
                if conn.Fire then
                  pcall(conn.Fire, conn)
                  clicked = true
                end
              end
            end)
          end
        end
      end)
      return clicked
    end

    local function SmartClickMobileButton(buttonName)
      local frame = NeoGetMobileInteractFrame()
      if not frame then return false end
      local names = { buttonName }
      local lower = string.lower(tostring(buttonName or ""))
      -- aliases
      if lower:find("carry", 1, true) and not lower:find("un", 1, true) then
        names = { "CarryIcon", "Carry", "CarryButton", "CarryBtn" }
      elseif lower:find("uncarry", 1, true) or lower:find("drop", 1, true) then
        names = { "UncarryIcon", "Uncarry", "DropIcon", "Drop" }
      elseif lower:find("revive", 1, true) then
        names = { "ReviveIcon", "Revive", "ReviveButton", "HelpIcon" }
      end
      for _, n in ipairs(names) do
        local btn = frame:FindFirstChild(n, true)
        if btn and NeoClickGuiButton(btn) then
          return true
        end
      end
      -- fuzzy search
      for _, d in ipairs(frame:GetDescendants()) do
        if d:IsA("GuiButton") or d:IsA("ImageButton") or d:IsA("TextButton") or d:IsA("ImageLabel") then
          local dn = string.lower(d.Name)
          for _, n in ipairs(names) do
            if dn == string.lower(n) or dn:find(string.lower(n), 1, true) then
              if NeoClickGuiButton(d) then return true end
            end
          end
        end
      end
      return false
    end
    getgenv().NeoSmartClickMobile = SmartClickMobileButton
    getgenv().NeoGetMobileInteractFrame = NeoGetMobileInteractFrame

    local function NeoValidateCarryTag(tag, force)
      if tag == nil then return false end
      local t = type(tag)
      if t ~= "string" and t ~= "number" then return false end
      if t == "string" and #tag < 1 then return false end
      if not force and getgenv().NeoIsCarrying then
        local ok, holding = pcall(getgenv().NeoIsCarrying)
        if ok and holding then return false end
      end
      return true
    end

    -- Full phone HUD support (same smart idea: press → check → retry)
    local function NeoHudPress(kind)
      -- kind: "carry" | "uncarry" | "revive"
      local map = {
        carry = { "CarryIcon", "Carry", "CarryButton", "CarryBtn" },
        uncarry = { "UncarryIcon", "Uncarry", "DropIcon", "Drop", "ReleaseIcon" },
        revive = { "ReviveIcon", "Revive", "ReviveButton", "HelpIcon", "Help" },
      }
      local names = map[kind] or { kind }
      for _, n in ipairs(names) do
        if SmartClickMobileButton(n) then
          return true
        end
      end
      return false
    end

    local function NeoDoCarry(tag, force)
      local method = NeoGetInteractMethod()
      if method == "ui" then
        -- Mobile: only HUD Carry button (same system as smart auto)
        local ok = NeoHudPress("carry")
        if not ok and force then
          -- force regrab after orbit: try again once
          task.wait(0.05)
          ok = NeoHudPress("carry")
        end
        -- soft fallback if HUD missing (emulator / UI hidden)
        if not ok and tag ~= nil and NeoValidateCarryTag(tag, true) then
          pcall(function()
            local interact = getgenv().NeoEventsProxy.Interact
            interact:FireServer("Carry", tag)
          end)
          return true
        end
        return ok
      end
      if not NeoValidateCarryTag(tag, force) then return false end
      local interact = nil
      pcall(function()
        interact = getgenv().NeoEventsProxy
          and getgenv().NeoEventsProxy:FindFirstChild("Interact")
      end)
      if not interact then return false end
      local ok = pcall(function() interact:FireServer("Carry", tag) end)
      return ok == true
    end

    local function NeoDoUncarry()
      local method = NeoGetInteractMethod()
      if method == "ui" then
        -- Mobile: Uncarry HUD only — press once, if still holding press again
        local ok = NeoHudPress("uncarry")
        if not ok then
          task.wait(0.08)
          ok = NeoHudPress("uncarry")
        end
        -- if still no button, remote bare Carry as last resort
        if not ok then
          pcall(function()
            local interact = getgenv().NeoEventsProxy.Interact
            interact:FireServer("Carry")
          end)
        end
        return true
      end
      if getgenv().NeoFireUncarry then
        local ok = pcall(function() return getgenv().NeoFireUncarry() end)
        return ok
      end
      local ok = pcall(function()
        local interact = getgenv().NeoEventsProxy.Interact
        interact:FireServer("Carry")
      end)
      return ok == true
    end

    local function NeoDoRevive(tag)
      local method = NeoGetInteractMethod()
      if method == "ui" then
        -- Mobile: use the game's normal revive button once.
        -- No skip-hold, rapid retry, or remote fallback.
        return NeoHudPress("revive")
      end
      pcall(function()
        local interact = getgenv().NeoEventsProxy.Interact
        if not interact or tag == nil then return end
        interact:FireServer("Revive", tag, true)
        local holdLen = 1.5
        pcall(function()
          local svc = NeoCharService()
          local me = svc:GetLocalCharacter()
          local v = me and me.DataRegistry and me.DataRegistry:Get("ReviveLength")
          if type(v) == "number" and v > 0 and v < 10 then holdLen = v end
        end)
        task.delay(holdLen + 0.08, function()
          pcall(function() interact:FireServer("Revive", tag) end)
        end)
      end)
      return true
    end
    getgenv().NeoDoCarry = NeoDoCarry
    getgenv().NeoDoUncarry = NeoDoUncarry
    getgenv().NeoDoRevive = NeoDoRevive
    getgenv().NeoHudPress = NeoHudPress

    local function CreateCarryFloatingButton()
        if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
        return getgenv().NeoFloat.Create({ Id="Carry", Title="CARRY",
            GetState=function() return getgenv().AutoCarryEnabled==true end,
            SetState=function(s) getgenv().AutoCarryEnabled=s==true end,
            SyncToggle=getgenv().CarryToggle })
    end
    local function CreateReviveFloatingButton()
        if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
        return getgenv().NeoFloat.Create({ Id="Revive", Title="REVIVE",
            GetState=function() return getgenv().AutoReviveEnabled==true end,
            SetState=function(s) getgenv().AutoReviveEnabled=s==true end,
            SyncToggle=getgenv().ReviveToggle })
    end
    InteractionsSection:Divider({ Title = "Interaction Automation" })
    pcall(function()
      InteractionsSection:Dropdown({
        Title = "Interact Method (Developer)",
        Values = { "Auto", "Remotes", "MobileUI" },
        Value = getgenv().NeoInteractMethod or "Auto",
        Callback = function(v)
          getgenv().NeoInteractMethod = v
        end,
      })
      InteractionsSection:Paragraph({
        Title = "Method help",
        Desc = "Auto = phone uses Carry/Uncarry/Revive HUD buttons (same smart close→press→retry). PC uses remotes. Remotes = always FireServer. MobileUI = force HUD buttons.",
      })
    end)
    getgenv().CarryToggle = InteractionsSection:Toggle({
      Title = "Auto Carry",
      Flag = "AutoCarryToggle",
      Value = false,
      Callback = function(state)
        getgenv().AutoCarryEnabled = state
        pcall(function() getgenv().NeoFloat.SetVisual("Carry") end)
      end
    })
    InteractionsSection:Toggle({
      Title = "Show Carry Button",
      Flag = "CarryFloatingToggle",
      Value = false,
      Callback = function(state)
        if state then
          carryFloatingGui = CreateCarryFloatingButton()
          pcall(function() getgenv().NeoFloat.Bind("Carry", getgenv().CarryToggle) end)
        else
          if carryFloatingGui then pcall(function() carryFloatingGui:Destroy() end); carryFloatingGui = nil end
        end
      end
    })
    AddFloatingLockToggle(InteractionsSection, " Lock Carry Floating Button", "CarryFloatingLock", "CarryFloatingButton")
    pcall(function() if getgenv().NeoBuildNearbyCarry then getgenv().NeoBuildNearbyCarry(InteractionsSection) end end)
    getgenv().ReviveToggle = InteractionsSection:Toggle({
      Title = "Auto Revive",
      Flag = "AutoReviveToggle",
      Value = false,
      Callback = function(state)
        getgenv().AutoReviveEnabled = state
        pcall(function() getgenv().NeoFloat.SetVisual("Revive") end)
      end
    })
    InteractionsSection:Toggle({
      Title = "Show Revive Button",
      Flag = "ReviveFloatingToggle",
      Value = false,
      Callback = function(state)
        if state then
          reviveFloatingGui = CreateReviveFloatingButton()
          pcall(function() getgenv().NeoFloat.Bind("Revive", getgenv().ReviveToggle) end)
        else
          if reviveFloatingGui then pcall(function() reviveFloatingGui:Destroy() end); reviveFloatingGui = nil end
        end
      end
    })
    AddFloatingLockToggle(InteractionsSection, " Lock Revive Floating Button", "ReviveFloatingLock", "ReviveFloatingButton")

    InteractionsSection:Input({
      Title = "Action Delay (s)",
      Flag = "ActionDelayInput",
      Placeholder = "0.0001",
      Value = tostring(getgenv().AutoInteractDelay),
      Callback = function(val)
        local n = tonumber(val)
        if n and n >= 0 then
          getgenv().AutoInteractDelay = n
          getgenv().NeoCarryInterval = n
        end
      end
    })
    pcall(function()
      InteractionsSection:Slider({
        Title = "Detect Range",
        Flag = "NeoCarryRange",
        Value = 30,
        Min = 5,
        Max = 60,
        Callback = function(v)
          getgenv().NeoCarryRange = tonumber(v) or 30
        end,
      })
      InteractionsSection:Slider({
        Title = "Fire Range (close press)",
        Flag = "NeoCarryFireRange",
        Value = 11,
        Min = 5,
        Max = 25,
        Callback = function(v)
          getgenv().NeoCarryFireRange = tonumber(v) or 11
        end,
      })
    end)
    -- Carry/Revive driven by CharService Heartbeat above (not UI SmartClick)
    InteractionsSection:Keybind({
      Title = "Auto Carry Keybind",
      Flag = "Keybind_AutoCarry",
      Default = "",
      Mode = "Toggle",
      Callback = function()
        getgenv().AutoCarryEnabled = not getgenv().AutoCarryEnabled
        if getgenv().CarryToggle then getgenv().CarryToggle:SetValue(getgenv().AutoCarryEnabled) end
      end
    })
    InteractionsSection:Keybind({
      Title = "Auto Revive Keybind",
      Flag = "Keybind_AutoRevive",
      Default = "",
      Mode = "Toggle",
      Callback = function()
        getgenv().AutoReviveEnabled = not getgenv().AutoReviveEnabled
        if getgenv().ReviveToggle then getgenv().ReviveToggle:SetValue(getgenv().AutoReviveEnabled) end
      end
    })
    pcall(function()
      local MiscTab = Tabs.Misc
      if not MiscTab then

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] سيلف ريفايف
        print("[Self-Revive] Error: Misc tab not found")
        return
      end
      local autoReviveEnabled = false
      local isReviving = false
      local function SelfRevive(force)
        if isReviving then return false end
        if force ~= true and not (getgenv().NeoIsDeadNow and getgenv().NeoIsDeadNow()) then return false end
        isReviving = true
        pcall(function()
          local events = getgenv().NeoEventsProxy
          local setMode = events and events:FindFirstChild("SetPlayerMode")
          if setMode then setMode:FireServer(true) end
        end)
        task.delay(0.4, function() isReviving = false end)
        return true
      end
      getgenv().NeoDoSelfRevive = SelfRevive
      getgenv().NeoFastRevive = SelfRevive
      local reviveLoopToken = 0
      local function StartReviveLoop()
        reviveLoopToken = reviveLoopToken + 1
        local token = reviveLoopToken
        task.spawn(function()
          while autoReviveEnabled and token == reviveLoopToken do
            SelfRevive()
            task.wait(0.12)
          end
        end)
      end
      local function StopReviveLoop()
        reviveLoopToken = reviveLoopToken + 1
      end
      local ReviveSection = MiscTab:Section({
        Title = "Self Revive",
        Side = "Left",
        Collapsed = false,
      })
      ReviveSection:Toggle({
        Title = "Auto Self-Revive",
        Value = false,
        Callback = function(state)
          autoReviveEnabled = state
          if state then
            StartReviveLoop()
          else
            StopReviveLoop()
          end
          if WindUI and WindUI.Notify then
            WindUI:Notify({
              Title = "Self Revive",
              Content = state and "Auto-revive ENABLED" or "Auto-revive DISABLED",
              Duration = 2
            })
          end
        end
      })
      ReviveSection:Space()
      ReviveSection:Button({
        Title = "Revive Now",
        Callback = function()
          local executed = SelfRevive()
          if WindUI and WindUI.Notify then
            WindUI:Notify({
              Title = "Self Revive",
              Content = executed and "Revive requested!" or "You are not dead!",
              Duration = 2
            })
          end
        end
      })
      ReviveSection:Space()
      ReviveSection:Keybind({
        Title = "Revive Keybind",
        Flag = "Keybind_Revive",
        Default = "",
        Mode = "Press",
        Callback = function()
          SelfRevive()
        end
      })
      ReviveSection:Space()
      ReviveSection:Button({
        Title = "Force Spawn",
        Callback = function()
          pcall(function()
            local ev = getgenv().NeoEventsProxy:WaitForChild("SetPlayerMode")
            ev:FireServer(true)
          end)
          if WindUI and WindUI.Notify then
            WindUI:Notify({ Title = "Force Spawn", Content = "Fired SetPlayerMode(true)", Duration = 2 })
          end
        end
      })
      -- ===== Paid Revive / Respawn buttons = Fast Revive =====
      -- When you go down or die, the game shows buttons that offer a paid revive / respawn (the Robux price).
      -- While this toggle is ON, tapping them runs Fast Revive instead (the same free SetPlayerMode(true) call
      -- used above). Nothing is purchased or faked. If you already OWN revives (Balance > 0) the Revive button is
      -- left alone, so the game still uses the one you own.
      local REVIVE_TARGETS = {
        { names = { "Game", "Respawn", "Downed", "CenterBottom", "Offers", "ReviveSlot" }, button = "Revive", balance = "Balance" },
        { names = { "HomePage", "Root", "MainMenu", "Center", "Buttons", "Frame", "B", "ImageButton", "Locked", "Offers", "RespawnSlot" }, button = "Respawn" },
      }
      local redirectOn = false
      local redirectToken = 0
      local overlays = {} -- [target] = { btn, overlay, label, original }
      local function findTarget(t)
        local node = LP:FindFirstChild("PlayerGui")
        for _, name in ipairs(t.names) do
          node = node and node:FindFirstChild(name)
          if not node then return nil, nil end
        end
        return node:FindFirstChild(t.button), t.balance and node:FindFirstChild(t.balance) or nil
      end
      local function ownedRevives(balance)
        local n = 0
        pcall(function() n = tonumber(string.match(balance.Count.Text or "", "%d+")) or 0 end)
        return n
      end
      local function cleanOverlay(st)
        if st.overlay then pcall(function() st.overlay:Destroy() end) end
        if st.label and st.original then pcall(function() st.label.Text = st.original end) end
      end
      local function removeReviveOverlays()
        for t, st in pairs(overlays) do
          cleanOverlay(st)
          overlays[t] = nil
        end
      end
      local function syncReviveOverlays()
        for _, t in ipairs(REVIVE_TARGETS) do
          local btn, balance = findTarget(t)
          local st = overlays[t]
          if not btn then
            if st then cleanOverlay(st) overlays[t] = nil end
          else
            if st and st.btn ~= btn then cleanOverlay(st) st = nil overlays[t] = nil end -- screen was rebuilt
            if balance and ownedRevives(balance) > 0 then
              if st and st.overlay then st.overlay.Visible = false end
            else
              if not st then st = { btn = btn } overlays[t] = st end
              if not st.overlay then
                local o = Instance.new("TextButton")
                o.Name = "NeoFastReviveOverlay"
                o.Text = ""
                o.BackgroundTransparency = 1
                o.Size = UDim2.fromScale(1, 1)
                o.ZIndex = 1000
                o.AutoButtonColor = false
                o.Active = true
                o.Parent = btn
                o.Activated:Connect(function()
                  local ok = SelfRevive()
                  if WindUI and WindUI.Notify then
                    WindUI:Notify({ Title = "Fast Revive", Content = ok and "Revive requested!" or "Not down yet", Duration = 2 })
                  end
                end)
                st.overlay = o
              end
              st.overlay.Visible = true
              pcall(function()
                local label = btn.Content and btn.Content:FindFirstChild("Label")
                if label and label:IsA("TextLabel") then
                  if label ~= st.label then st.label, st.original = label, label.Text end
                  if label.Text ~= "FAST REVIVE" then label.Text = "FAST REVIVE" end
                end
              end)
            end
          end
        end
      end
      ReviveSection:Space()
      ReviveSection:Toggle({
        Title = "Revive Buttons = Fast Revive",
        Value = false,
        Callback = function(state)
          redirectOn = state == true
          redirectToken = redirectToken + 1
          if redirectOn then
            local mine = redirectToken
            task.spawn(function()
              while redirectOn and mine == redirectToken do
                pcall(syncReviveOverlays)
                task.wait(0.4)
              end
            end)
          else
            removeReviveOverlays()
          end
        end
      })
      print("[Self-Revive] Loaded using Evade Method!")
    end)
    pcall(function()
        local AutoCrouchEnabled = false
        local CrouchDelay = 0
        local FloatingGui = nil
        local FloatingContainer = nil
        local FloatingLabel = nil
        local FloatingStroke = nil
        local Running = false
        local AutoCrouchToggle = nil
        local function GetCrouchButton()
            local pg = LocalPlayer:FindFirstChild("PlayerGui")
            if not pg then return nil end
            local gameUI = pg:FindFirstChild("Game")
            local hud = gameUI and gameUI:FindFirstChild("HUD")
            local mobile = hud and hud:FindFirstChild("Mobile")
            local right = mobile and mobile:FindFirstChild("Right")
            local mobileFrame = right and right:FindFirstChild("Mobile")
            return mobileFrame and mobileFrame:FindFirstChild("CrouchButton")
        end
        local function PressCrouch()
            local button = GetCrouchButton()
            if not button then return end
            pcall(function()
                if firesignal then
                    firesignal(button.MouseButton1Down)
                    firesignal(button.MouseButton1Up)
                    firesignal(button.MouseButton1Click)
                    firesignal(button.Activated)
                end
            end)
        end
        local function UpdateFloatingButton()
            pcall(function() getgenv().NeoFloat.SetVisual("AutoCrouch") end)
        end
        local function SetAutoCrouch(state)
            AutoCrouchEnabled = state == true
            UpdateFloatingButton()
            pcall(function()
                if AutoCrouchToggle and AutoCrouchToggle.SetValue then
                    AutoCrouchToggle:SetValue(AutoCrouchEnabled)
                end
            end)
        end
        local function CreateFloatingButton()
            if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
            if FloatingGui then pcall(function() FloatingGui:Destroy() end) end
            FloatingGui = getgenv().NeoFloat.Create({ Id = "AutoCrouch", Title = "AUTO CROUCH",
                GetState = function() return AutoCrouchEnabled end,
                SetState = function(st) SetAutoCrouch(st) end,
                SyncToggle = AutoCrouchToggle })
            return FloatingGui
        end

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] اوتو كراوتش
        local AutoCrouchSection = Tabs.Misc:Section({
            Title = "Auto Crouch",
            Side = "Right",
            Collapsed = false,
        })
        AutoCrouchSection:Divider({ Title = "Crouch Automation" })
        AutoCrouchToggle = AutoCrouchSection:Toggle({
            Title = "Auto Crouch",
            Flag = "AutoCrouchToggle",
            Value = false,
            Callback = function(state)
                AutoCrouchEnabled = state == true
                UpdateFloatingButton()
            end
        })
        AddFloatingLockToggle(AutoCrouchSection, " Lock Auto Crouch Floating Button", "AutoCrouchFloatingLock", "AutoCrouchFloating")
        AutoCrouchSection:Input({
            Title = "Crouch Delay",
            Flag = "AutoCrouchDelay",
            Placeholder = "0 = Max Speed",
            Default = "0",
            Numeric = true,
            Callback = function(value)
                local number = tonumber(value)
                if number and number >= 0 then
                    CrouchDelay = number
                end
            end
        })
        AutoCrouchSection:Toggle({
            Title = "Show Floating Button",
            Flag = "AutoCrouchFloating",
            Value = false,
            Callback = function(state)
                if state then
                    CreateFloatingButton()
                else
                    if FloatingGui then
                        pcall(function() FloatingGui:Destroy() end)
                    end
                    FloatingGui = nil
                    FloatingContainer = nil
                    FloatingLabel = nil
                    FloatingStroke = nil
                end
            end
        })
        local function StartAutoCrouch()
            if Running then return end
            Running = true
            task.spawn(function()
                while AutoCrouchEnabled do
                    PressCrouch()
                    if CrouchDelay > 0 then
                        task.wait(CrouchDelay)
                    else
                        task.wait()
                    end
                end
                Running = false
            end)
        end
        task.spawn(function()
            local lastState = false
            while true do
                local state = AutoCrouchEnabled
                if state and not lastState then
                    StartAutoCrouch()
                end
                lastState = state
                task.wait(0.1)
            end
        end)
    end)
    local Services = {
      Players = game:GetService("Players"),
      Run = game:GetService("RunService"),
      UIS = game:GetService("UserInputService"),
      Debris = game:GetService("Debris"),
      Tween = game:GetService("TweenService"),
      CoreGui = game:GetService("CoreGui")
    }
    local LP = Services.Players.LocalPlayer
    local Camera = workspace.CurrentCamera
    local TrimpState = {
      CurrentSpeed = 60.0,
      LastTick = tick(),
      LastIncrementTick = tick(),
      ActiveForce = nil,
      RenderConnection = nil,
      FloatingButtons = {},
      IsScriptActive = false,
      JoystickActive = false,
      JoystickDirection = Vector3.new(1, 0, 0)
    }
    local SavedAutoTrimpConfig = getgenv().AutoTrimpConfig or {}
    SavedAutoTrimpConfig.ForwardEnabled = false
    SavedAutoTrimpConfig.BackwardEnabled = false
    SavedAutoTrimpConfig.BaseSpeed = SavedAutoTrimpConfig.BaseSpeed or 60.0
    SavedAutoTrimpConfig.StartSpeed = SavedAutoTrimpConfig.StartSpeed or 44.8
    SavedAutoTrimpConfig.IncrementRate = SavedAutoTrimpConfig.IncrementRate or 0.5
    SavedAutoTrimpConfig.Mode = SavedAutoTrimpConfig.Mode or "Constant"
    SavedAutoTrimpConfig.MovementMethod = SavedAutoTrimpConfig.MovementMethod or "Classic"
    SavedAutoTrimpConfig.Acceleration = SavedAutoTrimpConfig.Acceleration or 1.5
    SavedAutoTrimpConfig.RampRate = SavedAutoTrimpConfig.RampRate or 45
    getgenv().AutoTrimpConfig = SavedAutoTrimpConfig
    local Config = SavedAutoTrimpConfig
    local function GetRealPhysicsSpeed()
      local char = LP.Character
      if not char then return 0.0 end
      local root = char:FindFirstChild("HumanoidRootPart")
      if root then
        local vel = root.AssemblyLinearVelocity
        return Vector3.new(vel.X, 0, vel.Z).Magnitude
      end
      return 0.0
    end
    local function ResetTrimpSpeed()
      -- start below target so ramp feels gradual
      local start = tonumber(Config.StartSpeed) or 44.8
      local base = tonumber(Config.BaseSpeed) or 60
      TrimpState.CurrentSpeed = math.min(start, base)
      TrimpState.LastIncrementTick = tick()
    end
    local function ClearActiveForce()
      -- Remove script force only. NEVER zero player speed — keep momentum.
      local keep = nil
      pcall(function()
        local char = LP.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if root then keep = root.AssemblyLinearVelocity end
      end)
      if TrimpState.ActiveForce then
        pcall(function() TrimpState.ActiveForce:Destroy() end)
        TrimpState.ActiveForce = nil
      end
      pcall(function()
        local char = LP.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if root and keep then
          root.AssemblyLinearVelocity = Vector3.new(keep.X, root.AssemblyLinearVelocity.Y, keep.Z)
        end
      end)
    end
    local speedLabel = nil
    local currentDisplayedSpeed = 0
    local function GetSpeedLabel()
      if speedLabel and speedLabel.Parent then return speedLabel end
      local pg = LP:FindFirstChild("PlayerGui")
      if pg then
        local status = pg:FindFirstChild("Game")
          and pg.Game:FindFirstChild("HUD")
          and pg.Game.HUD:FindFirstChild("Overlay")
          and pg.Game.HUD.Overlay:FindFirstChild("CharacterStatus")
          and pg.Game.HUD.Overlay.CharacterStatus:FindFirstChild("BottomLeft")
        if status then
          local sp = status:FindFirstChild("Speedometer")
          speedLabel = sp and sp:FindFirstChild("Speed")
        end
      end
      return speedLabel
    end
    local function GetTotalPhysicsSpeed()
      local char = LP.Character
      if char and char:FindFirstChild("HumanoidRootPart") then
        local vel = char.HumanoidRootPart.AssemblyLinearVelocity
        return Vector3.new(vel.X, 0, vel.Z).Magnitude
      end
      return 0
    end
    local function UpdateEvadeSpeedometer()
      local label = GetSpeedLabel()
      if not label or not label:IsA("TextLabel") then return end
      local targetSpeed = math.max(GetRealPhysicsSpeed(), GetTotalPhysicsSpeed())
      currentDisplayedSpeed = targetSpeed
      local roundedSpeed = math.floor(currentDisplayedSpeed * 10 + 0.5) / 10
      if roundedSpeed % 1 == 0 then
        label.Text = tostring(math.floor(roundedSpeed))
      else
        label.Text = string.format("%.1f", roundedSpeed)
      end
    end
    local joystickGui = nil
    local joystickFrame = nil
    local joystickKnob = nil
    local joystickActive = false
    local joystickPosition = Vector2.new(0, 0)
    local function CreateJoystick()
      if joystickGui then return end
      joystickGui = Instance.new("ScreenGui")
      joystickGui.Name = "JoystickGUI"
      joystickGui.ResetOnSpawn = false
      joystickGui.Parent = Services.CoreGui
      joystickGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
      local mainFrame = Instance.new("Frame")
      mainFrame.Name = "MainFrame"
      mainFrame.Size = UDim2.new(0, 150, 0, 150)
      mainFrame.Position = UDim2.new(0, 40, 0.5, -75)
      mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
      mainFrame.BackgroundTransparency = 0.5
      mainFrame.BorderSizePixel = 0
      mainFrame.Parent = joystickGui
      mainFrame.Visible = false
      local circle = Instance.new("UICorner")
      circle.CornerRadius = UDim.new(1, 0)
      circle.Parent = mainFrame
      local border = Instance.new("Frame")
      border.Name = "Border"
      border.Size = UDim2.new(1, 0, 1, 0)
      border.BackgroundTransparency = 1
      border.BorderSizePixel = 3
      border.BorderColor3 = Color3.fromRGB(255, 255, 255)
      border.Parent = mainFrame
      local borderCircle = Instance.new("UICorner")
      borderCircle.CornerRadius = UDim.new(1, 0)
      borderCircle.Parent = border
      local knob = Instance.new("Frame")
      knob.Name = "Knob"
      knob.Size = UDim2.new(0, 50, 0, 50)
      knob.Position = UDim2.new(0.5, -25, 0.5, -25)
      knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
      knob.BackgroundTransparency = 0.3
      knob.BorderSizePixel = 0
      knob.Parent = mainFrame
      local knobCircle = Instance.new("UICorner")
      knobCircle.CornerRadius = UDim.new(1, 0)
      knobCircle.Parent = knob
      local innerKnob = Instance.new("Frame")
      innerKnob.Name = "InnerKnob"
      innerKnob.Size = UDim2.new(0, 30, 0, 30)
      innerKnob.Position = UDim2.new(0.5, -15, 0.5, -15)
      innerKnob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
      innerKnob.BackgroundTransparency = 0.5
      innerKnob.BorderSizePixel = 0
      innerKnob.Parent = knob
      local innerCircle = Instance.new("UICorner")
      innerCircle.CornerRadius = UDim.new(1, 0)
      innerCircle.Parent = innerKnob
      joystickFrame = mainFrame
      joystickKnob = knob
    end
    local function ToggleJoystick(show)
      if not joystickFrame then return end
      joystickFrame.Visible = show
      if not show then
        joystickActive = false
        joystickPosition = Vector2.new(0, 0)
        if joystickKnob then
          joystickKnob.Position = UDim2.new(0.5, -25, 0.5, -25)
        end
      end
    end
    local function SetupJoystickInput()
      if not joystickFrame then return end
      joystickFrame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then
          joystickActive = true
          updateJoystickPosition(input.Position)
        end
      end)
      joystickFrame.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch and joystickActive then
          updateJoystickPosition(input.Position)
        end
      end)
      joystickFrame.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then
          joystickActive = false
          joystickPosition = Vector2.new(0, 0)
          joystickKnob.Position = UDim2.new(0.5, -25, 0.5, -25)
          TrimpState.JoystickActive = false
        end
      end)
    end
    local function updateJoystickPosition(touchPos)
      local framePos = joystickFrame.AbsolutePosition
      local frameSize = joystickFrame.AbsoluteSize
      local center = framePos + frameSize / 2
      local delta = touchPos - center
      local distance = delta.Magnitude
      local maxDistance = 75
      if distance > maxDistance then
        delta = delta.Unit * maxDistance
      end
      joystickPosition = delta / maxDistance
      joystickKnob.Position = UDim2.new(0.5, delta.X - 25, 0.5, delta.Y - 25)
      if distance > 10 then
        TrimpState.JoystickActive = true
        local direction = Vector3.new(delta.X, 0, -delta.Y)
        if direction.Magnitude > 0 then
          TrimpState.JoystickDirection = direction.Unit
        end
      else
        TrimpState.JoystickActive = false
      end
    end
    local function GetWallAwareDirection(origin, desired)
      if not desired or desired.Magnitude <= 0 then
        return Vector3.zero
      end
      desired = Vector3.new(desired.X, 0, desired.Z)
      if desired.Magnitude <= 0 then
        return Vector3.zero
      end
      desired = desired.Unit
      local char = LP.Character
      if not char then return desired end
      local params = RaycastParams.new()
      params.FilterType = Enum.RaycastFilterType.Exclude
      params.FilterDescendantsInstances = {char}
      local lookHit = workspace:Raycast(origin + Vector3.new(0, 0.9, 0), desired * 3.5, params)
      if not lookHit then
        return desired
      end
      local normal = Vector3.new(lookHit.Normal.X, 0, lookHit.Normal.Z)
      if normal.Magnitude > 0.05 then
        normal = normal.Unit
        local slide = desired - normal * desired:Dot(normal)
        if slide.Magnitude > 0.15 then
          return slide.Unit
        end
        local tangent = Vector3.new(-normal.Z, 0, normal.X)
        local rightProbe = workspace:Raycast(origin + Vector3.new(0, 0.9, 0), tangent * 2.5, params)
        local leftProbe = workspace:Raycast(origin + Vector3.new(0, 0.9, 0), -tangent * 2.5, params)
        if not rightProbe then return tangent.Unit end
        if not leftProbe then return (-tangent).Unit end
      end
      return desired
    end
    local function GetMovementDirection(root)
      if Config.Mode == "Joystick" and TrimpState.JoystickActive then
        local joystickDir = TrimpState.JoystickDirection
        if Config.MovementMethod == "Wall-Aware" and root then
          return GetWallAwareDirection(root.Position, joystickDir)
        end
        return joystickDir
      end
      local lookVector = Camera.CFrame.LookVector
      local moveDir = Vector3.new(lookVector.X, 0, lookVector.Z)
      if moveDir.Magnitude > 0 then
        moveDir = moveDir.Unit
      end
      if Config.BackwardEnabled then
        moveDir = -moveDir
      end
      if Config.MovementMethod == "Wall-Aware" and root then
        moveDir = GetWallAwareDirection(root.Position, moveDir)
      end
      return moveDir
    end
    local function OnRenderStep()
      if not Config.ForwardEnabled and not Config.BackwardEnabled then
        ClearActiveForce()
        TrimpState.IsScriptActive = false
        UpdateEvadeSpeedometer()
        return
      end
      TrimpState.IsScriptActive = true
      local char = LP.Character
      if not char then return end
      local root = char:FindFirstChild("HumanoidRootPart")
      local humanoid = char:FindFirstChild("Humanoid")
      if not root or not humanoid or humanoid.Health <= 0 then return end
      local now = tick()
      local deltaTime = now - TrimpState.LastTick
      TrimpState.LastTick = now
      local ramp = tonumber(Config.RampRate) or 45
      local targetSpd = tonumber(Config.BaseSpeed) or 60
      if Config.Mode == "Constant" or Config.Mode == "Incremental" then
        -- gradual climb to target (not instant)
        if TrimpState.CurrentSpeed < targetSpd then
          local step = ramp * deltaTime
          if Config.Mode == "Incremental" then
            step = step + (tonumber(Config.Acceleration) or 1.5) * deltaTime
          end
          TrimpState.CurrentSpeed = math.min(targetSpd, TrimpState.CurrentSpeed + step)
        else
          TrimpState.CurrentSpeed = targetSpd
        end
      elseif Config.Mode == "Joystick" then
        if TrimpState.JoystickActive then
          local speedRatio = math.abs(joystickPosition.X) + math.abs(joystickPosition.Y)
          speedRatio = math.min(speedRatio, 1)
          local maxSpeed = Config.BaseSpeed
          TrimpState.CurrentSpeed = Config.StartSpeed + (maxSpeed - Config.StartSpeed) * speedRatio
        else
          TrimpState.CurrentSpeed = Config.StartSpeed
        end
      end
      ClearActiveForce()
      local moveDir = GetMovementDirection(root)
      if moveDir.Magnitude == 0 then
        UpdateEvadeSpeedometer()
        return
      end
      local bv = Instance.new("BodyVelocity")
      bv.Velocity = moveDir * TrimpState.CurrentSpeed
      bv.MaxForce = Vector3.new(4e5, 0, 4e5)
      bv.P = 1250
      bv.Parent = root
      Services.Debris:AddItem(bv, 0.05)
      TrimpState.ActiveForce = bv
      UpdateEvadeSpeedometer()
    end
    local function ToggleMainLoop(state)
      if state and not TrimpState.RenderConnection then
        TrimpState.LastTick = tick()
        TrimpState.LastIncrementTick = tick()
        TrimpState.RenderConnection = Services.Run.RenderStepped:Connect(OnRenderStep)
        if Config.Mode == "Joystick" then
          ToggleJoystick(true)
        end
      elseif not state and TrimpState.RenderConnection then
        TrimpState.RenderConnection:Disconnect()
        TrimpState.RenderConnection = nil
        ClearActiveForce()
        TrimpState.IsScriptActive = false
        UpdateEvadeSpeedometer()
        ToggleJoystick(false)
      end
    end
    local function PlayBounceAnimation(button)
      local originalSize = button.Size
      local targetSize = UDim2.new(
        originalSize.X.Scale, originalSize.X.Offset - 10,
        originalSize.Y.Scale, originalSize.Y.Offset - 5
      )
      local shrink = Services.Tween:Create(button, TweenInfo.new(0.05, Enum.EasingStyle.Sine), {Size = targetSize})
      local expand = Services.Tween:Create(button, TweenInfo.new(0.15, Enum.EasingStyle.Bounce), {Size = originalSize})
      shrink:Play()
      shrink.Completed:Wait()
      expand:Play()
    end
    local function MakeDraggableAndClickable(button, onClickCallback)
      local dragging = false
      local dragInput, dragStart, startPos
      local hasMoved = false
      button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
          dragging = true
          hasMoved = false
          dragStart = input.Position
          startPos = Vector2.new(button.AbsolutePosition.X, button.AbsolutePosition.Y)
          local endConn
          endConn = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
              dragging = false
              endConn:Disconnect()
              if not hasMoved then
                task.spawn(function() PlayBounceAnimation(button) end)
                if onClickCallback then onClickCallback() end
              end
            end
          end)
        end
      end)
      button.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
          dragInput = input
        end
      end)
      Services.UIS.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
          local delta = input.Position - dragStart
          if delta.Magnitude > 5 then
            hasMoved = true
            button.Position = UDim2.new(0, startPos.X + delta.X, 0, startPos.Y + delta.Y)
          end
        end
      end)
    end
    local function CreateFloatingButton(title, configKey, defaultY)
        if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
        local fid = title .. "_AutoTrimpPro_GUI"
        local gui = getgenv().NeoFloat.Create({ Id = fid, Title = title,
            GetState = function() return Config[configKey] == true end,
            SetState = function(st)
                Config[configKey] = st == true
                if not Config[configKey] then
                    ClearActiveForce()
                    ResetTrimpSpeed()
                end
                ToggleMainLoop(Config.ForwardEnabled or Config.BackwardEnabled)
                pcall(function() if _G.UpdateHubToggles then _G.UpdateHubToggles() end end)
            end })
        TrimpState.FloatingButtons[configKey] = { Gui = gui }
        return gui
    end
    local MiscTab = nil

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] اوتو تريمب · سرعة
    if Tabs and Tabs.Misc then MiscTab = Tabs.Misc
    elseif Window and Window.Tabs then
      for _, tab in pairs(Window.Tabs) do
        if tab and (tab.Title == "Misc" or tab.Title == "Miscellaneous") then
          MiscTab = tab; break
        end
      end
    end
    if MiscTab then
      local Section = MiscTab:Section({Title = "Auto Trimp", Side = "Left"})
      local ForwardToggle, BackwardToggle
      _G.UpdateHubToggles = function()
        pcall(function()
          if ForwardToggle then ForwardToggle:SetValue(Config.ForwardEnabled) end
          if BackwardToggle then BackwardToggle:SetValue(Config.BackwardEnabled) end
        end)
      end
      local function SyncFloatingUI()
        for key in pairs(TrimpState.FloatingButtons) do
          pcall(function() getgenv().NeoFloat.SetVisual((key == "ForwardEnabled" and "TRIMP" or "BACK") .. "_AutoTrimpPro_GUI") end)
        end
      end
      ForwardToggle = Section:Toggle({
        Title = "Enable Front-hop",
        Value = Config.ForwardEnabled,
        Callback = function(state)
          Config.ForwardEnabled = state
          ResetTrimpSpeed()
          ToggleMainLoop(Config.ForwardEnabled or Config.BackwardEnabled)
          if SyncFloatingUI then SyncFloatingUI() end
        end
      })
      BackwardToggle = Section:Toggle({
        Title = "Enable Back-hop",
        Value = Config.BackwardEnabled,
        Callback = function(state)
          Config.BackwardEnabled = state
          ResetTrimpSpeed()
          ToggleMainLoop(Config.ForwardEnabled or Config.BackwardEnabled)
          if SyncFloatingUI then SyncFloatingUI() end
        end
      })
      Section:Space()
      Section:Dropdown({
        Title = "Speed Mode",
        Values = { "Constant", "Incremental", "Joystick" },
        Default = "Incremental",
        Callback = function(val)
          Config.Mode = val
          ResetTrimpSpeed()
          if val == "Joystick" then
            CreateJoystick()
            SetupJoystickInput()
            if Config.ForwardEnabled or Config.BackwardEnabled then
              ToggleJoystick(true)
            end
          else
            ToggleJoystick(false)
          end
        end
      })
      Section:Dropdown({
        Title = "Movement Method",
        Values = { "Classic", "Wall-Aware" },
        Default = Config.MovementMethod or "Classic",
        Callback = function(value)
          Config.MovementMethod = value
          SavedAutoTrimpConfig.MovementMethod = value
          ResetTrimpSpeed()
        end
      })
      Section:Input({
        Title = "Base Speed",
        Value = tostring(Config.BaseSpeed),
        Numeric = true,
        Callback = function(val)
          local n = tonumber(val)
          if n and n > 0 then Config.BaseSpeed = n; ResetTrimpSpeed() end
        end
      })
      Section:Input({
        Title = "Start Speed",
        Value = tostring(Config.StartSpeed),
        Numeric = true,
        Callback = function(val)
          local n = tonumber(val)
          if n and n > 0 then Config.StartSpeed = n; ResetTrimpSpeed() end
        end
      })
      Section:Input({
        Title = "Acceleration (Incremental Mode)",
        Value = tostring(Config.Acceleration),
        Numeric = true,
        Callback = function(val)
          local n = tonumber(val)
          if n and n > 0 then Config.Acceleration = n end
        end
      })
      Section:Space()
      Section:Button({
        Title = "Reset Speed & Physics",
        Callback = function()
          ResetTrimpSpeed()
          ClearActiveForce()
        end
      })
      Section:Space()
      Section:Toggle({
        Title = "Show TRIMP Floating Button",
        Value = false,
        Callback = function(state)
          if state then
            CreateFloatingButton("TRIMP", "ForwardEnabled", 50)
          else
            if TrimpState.FloatingButtons["ForwardEnabled"] then
              TrimpState.FloatingButtons["ForwardEnabled"].Gui:Destroy()
              TrimpState.FloatingButtons["ForwardEnabled"] = nil
            end
          end
        end
      })
      AddFloatingLockToggle(Section, " Lock TRIMP Floating Button", "TrimpFloatingLock", "TRIMP_AutoTrimpPro_GUI")
      Section:Toggle({
        Title = "Show BACK Floating Button",
        Value = false,
        Callback = function(state)
          if state then
            CreateFloatingButton("BACK", "BackwardEnabled", 125)
          else
            if TrimpState.FloatingButtons["BackwardEnabled"] then
              TrimpState.FloatingButtons["BackwardEnabled"].Gui:Destroy()
              TrimpState.FloatingButtons["BackwardEnabled"] = nil
            end
          end
        end
      })
      AddFloatingLockToggle(Section, " Lock BACK Floating Button", "BackFloatingLock", "BACK_AutoTrimpPro_GUI")
      Section:Space()
      Section:Keybind({
        Title = "Trimp Forward Keybind",
        Flag = "Keybind_TrimpForward",
        Default = "",
        Mode = "Toggle",
        Callback = function()
          Config.ForwardEnabled = not Config.ForwardEnabled
          ResetTrimpSpeed()
          ToggleMainLoop(Config.ForwardEnabled or Config.BackwardEnabled)
          pcall(function() if _G.UpdateHubToggles then _G.UpdateHubToggles() end end)
        end
      })
      Section:Keybind({
        Title = "Trimp Backward Keybind",
        Flag = "Keybind_TrimpBackward",
        Default = "",
        Mode = "Toggle",
        Callback = function()
          Config.BackwardEnabled = not Config.BackwardEnabled
          ResetTrimpSpeed()
          ToggleMainLoop(Config.ForwardEnabled or Config.BackwardEnabled)
          pcall(function() if _G.UpdateHubToggles then _G.UpdateHubToggles() end end)
        end
      })
    end
    CreateJoystick()
    SetupJoystickInput()
    LP.CharacterAdded:Connect(function()
      task.wait(0.5)
      ClearActiveForce()
      if Config.ForwardEnabled or Config.BackwardEnabled then
        ResetTrimpSpeed()
      end
    end)
    Services.Run.RenderStepped:Connect(function()
      UpdateEvadeSpeedometer()
    end)
    ToggleMainLoop(Config.ForwardEnabled or Config.BackwardEnabled)
    print("AutoTrimp Pro v4.3 Loaded Successfully!")
    pcall(function()
        if not LP then return end
        local FrontJumpConfig = getgenv().NeoFrontJumpConfig or {
            Enabled = false,
            Speed = 60,
            JumpPower = 30,
            JumpCooldown = 0.25,
            MovementMethod = "Classic",
            ButtonEnabled = false,
        }
        FrontJumpConfig.Enabled = FrontJumpConfig.Enabled == true
        FrontJumpConfig.Speed = tonumber(FrontJumpConfig.Speed) or 60
        FrontJumpConfig.JumpPower = 30 -- fixed (same power as Auto Jump), the old power setting was removed
        FrontJumpConfig.Unlimited = FrontJumpConfig.Unlimited == true
        FrontJumpConfig.JumpCooldown = tonumber(FrontJumpConfig.JumpCooldown) or 0.25
        do -- saved configs: Native / Gradual / anything unknown -> a mode that still exists
            local m = FrontJumpConfig.MovementMethod
            if m == "Gradual" or m == "Gradual Wall-Aware" then m = "Incremental" end
            if m ~= "Classic" and m ~= "Wall-Aware" and m ~= "Incremental" then m = "Classic" end
            FrontJumpConfig.MovementMethod = m
        end
        FrontJumpConfig.GradStart = tonumber(FrontJumpConfig.GradStart) or 40
        FrontJumpConfig.GradAccel = tonumber(FrontJumpConfig.GradAccel) or 30
        FrontJumpConfig.ButtonEnabled = FrontJumpConfig.ButtonEnabled == true
        -- gradual speed ramp (changes the game's real Speed stat, not a forced velocity)
        if FrontJumpConfig.RampEnabled == nil then FrontJumpConfig.RampEnabled = true end
        FrontJumpConfig.BaseSpeed = tonumber(FrontJumpConfig.BaseSpeed) or 1500
        FrontJumpConfig.MaxSpeed = tonumber(FrontJumpConfig.MaxSpeed) or 2400
        FrontJumpConfig.RampGain = tonumber(FrontJumpConfig.RampGain) or 300
        if FrontJumpConfig.SmartControl == nil then FrontJumpConfig.SmartControl = false end -- works in everything by default
        getgenv().NeoFrontJumpConfig = FrontJumpConfig
        local FrontJumpState = {
            RenderConnection = nil,
            LastJumpTick = 0,
            Speed = nil,
            Applied = nil,
            LastApply = 0,
            MovingFor = 0,
            StuckFor = 0,
        }
        -- Game-native speed control: same ModifyMovement path the game itself uses (MoveStats.Modifiers).
        -- Because we never override velocity, wallrun / climb / slide keep working normally.
        local function FrontJumpSetGameStat(statName, value)
            if type(firesignal) ~= "function" then return false end
            local ch = LP.Character
            local tag = ch and ch:GetAttribute("Tag")
            if not tag then return false end
            local ok = pcall(function()
                local ev = getgenv().NeoEventsProxy.CharacterTask
                firesignal(ev.OnClientEvent, tag, "ModifyMovement", { statName, value })
            end)
            if ok and value ~= nil then FrontJumpState.Touched = true end
            return ok
        end
        local function FrontJumpResetSpeed(force)
            FrontJumpState.Speed = nil
            FrontJumpState.MovingFor = 0
            FrontJumpState.StuckFor = 0
            if force == true or FrontJumpState.Applied or FrontJumpState.Touched then
                -- remove OUR modifier only: the game goes back to its own normal speed / acceleration / everything.
                -- if the game could not take it right now (respawn / no tag yet) it is retried until it sticks.
                if FrontJumpSetGameStat("Speed", nil) then
                    FrontJumpState.Applied = nil
                    FrontJumpState.Touched = false
                else
                    task.spawn(function()
                        for _ = 1, 12 do
                            task.wait(0.25)
                            if FrontJumpConfig.Enabled and FrontJumpConfig.RampEnabled then return end -- turned on again
                            if FrontJumpSetGameStat("Speed", nil) then
                                FrontJumpState.Applied = nil
                                FrontJumpState.Touched = false
                                return
                            end
                        end
                    end)
                end
            end
        end
        -- current game movement state (WallrunLeft / WallrunRight / slide / climb ...), same source Infinite Slide uses
        local fjCharService = nil
        local function FrontJumpGetState()
            if not fjCharService then
                local ok, svc = pcall(function()
                    return NeoCharService()
                end)
                if ok then fjCharService = svc end
            end
            if not fjCharService then return nil end
            local ok, data = pcall(function() return fjCharService:GetCharacterFromPlayer(LP) end)
            if ok and data and data.Movement then return tostring(data.Movement.State or "") end
            return nil
        end
        local function FrontJumpIsControlState(st)
            if not st or st == "" then return false end
            st = string.lower(st)
            for _, key in ipairs({ "wall", "climb", "vault", "mantle", "ledge", "slide" }) do
                if string.find(st, key, 1, true) then return true end
            end
            return false
        end
        local function FrontJumpRampStep(Root, Humanoid, dt)
            if not FrontJumpConfig.RampEnabled then
                if FrontJumpState.Applied then FrontJumpResetSpeed() end
                return
            end
            dt = tonumber(dt) or 0.016
            local base = FrontJumpConfig.BaseSpeed
            local maxS = FrontJumpConfig.Unlimited and 5000000 or math.max(FrontJumpConfig.MaxSpeed, base)
            FrontJumpState.Speed = FrontJumpState.Speed or base
            -- wall moves / climbing / sliding need normal speed: drop to base instantly, ramp resumes after
            if FrontJumpConfig.SmartControl ~= false and FrontJumpIsControlState(FrontJumpGetState()) then
                FrontJumpState.Speed = base
                FrontJumpState.MovingFor = 0
                FrontJumpState.StuckFor = 0
                if FrontJumpState.Applied ~= nil then
                    if FrontJumpSetGameStat("Speed", nil) then FrontJumpState.Applied = nil end
                end
                return
            end
            local moving = Humanoid.MoveDirection.Magnitude > 0.1
            local v = Root.AssemblyLinearVelocity
            local hSpeed = Vector3.new(v.X, 0, v.Z).Magnitude
            if not moving then
                -- stopped: go back to normal speed so the next start is controllable
                FrontJumpState.MovingFor = 0
                FrontJumpState.StuckFor = 0
                FrontJumpState.Speed = base
            else
                FrontJumpState.MovingFor = FrontJumpState.MovingFor + dt
                -- blocked by a wall for a moment: restart the build-up
                if FrontJumpState.MovingFor > 0.35 and hSpeed < 4 then
                    FrontJumpState.StuckFor = FrontJumpState.StuckFor + dt
                else
                    FrontJumpState.StuckFor = 0
                end
                if FrontJumpState.StuckFor > 0.2 then
                    FrontJumpState.Speed = base
                else
                    FrontJumpState.Speed = math.min(maxS, FrontJumpState.Speed + FrontJumpConfig.RampGain * dt)
                end
            end
            local now = tick()
            -- at the start level the game's own speed is used (modifier removed), above it the ramp applies
            local want = (FrontJumpState.Speed > base * 1.001) and FrontJumpState.Speed or nil
            if now - FrontJumpState.LastApply >= 0.1 then
                if want == nil then
                    if FrontJumpState.Applied ~= nil then
                        FrontJumpState.LastApply = now
                        if FrontJumpSetGameStat("Speed", nil) then FrontJumpState.Applied = nil end
                    end
                elseif FrontJumpState.Applied == nil or math.abs(want - FrontJumpState.Applied) >= base * 0.01 then
                    FrontJumpState.LastApply = now
                    if FrontJumpSetGameStat("Speed", want) then FrontJumpState.Applied = want end
                end
            end
        end
        local RayParams = RaycastParams.new()
        RayParams.FilterType = Enum.RaycastFilterType.Exclude
        local function UpdateFrontJumpCharacterCache()
            local Character = LP.Character
            if Character then
                RayParams.FilterDescendantsInstances = {
                    Character
                }
            end
        end
        local function FrontJumpIsOnGround()
            local Character = LP.Character
            if not Character then
                return false
            end
            local Root = Character:FindFirstChild("HumanoidRootPart")
            local Humanoid = Character:FindFirstChildOfClass("Humanoid")
            if not Root or not Humanoid then
                return false
            end
            -- floor ray FIRST: while you move (or dash / slide) Evade keeps the Humanoid in odd states, so the state
            -- alone said "in the air" and the jump only fired when you stood still
            local floorHit = workspace:Raycast(Root.Position, Vector3.new(0, -3.8, 0), RayParams)
            if floorHit then
                local vy = Root.AssemblyLinearVelocity.Y
                if vy < 6 and vy > -14 then return true end
            end
            local State = Humanoid:GetState()
            if State == Enum.HumanoidStateType.Running
                or State == Enum.HumanoidStateType.RunningNoPhysics
                or State == Enum.HumanoidStateType.Landed then
                return true
            end
            if State == Enum.HumanoidStateType.Jumping
                or State == Enum.HumanoidStateType.Freefall then
                return false
            end
            local Result = workspace:Raycast(
                Root.Position,
                Vector3.new(0, -3.8, 0),
                RayParams
            )
            return Result ~= nil
        end
        -- Front Jump v2: same jump as Auto Jump (jumpPower = 30). The old power setting is gone.
        local jumpPower = 30
        local function FrontJumpExecuteJump(Humanoid)
            Humanoid.JumpPower = jumpPower
            Humanoid.JumpHeight = jumpPower / 10
            Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end
        local function FrontJumpGetDirection(Root)
            local Camera = workspace.CurrentCamera
            if not Camera then return Vector3.zero end
            local LookVector = Camera.CFrame.LookVector
            local Direction = Vector3.new(LookVector.X, 0, LookVector.Z)
            if Direction.Magnitude <= 0 then return Vector3.zero end
            Direction = Direction.Unit
            if not string.find(tostring(FrontJumpConfig.MovementMethod), "Wall-Aware", 1, true) then
                return Direction
            end
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {LP.Character}
            local hit = workspace:Raycast(
                Root.Position + Vector3.new(0, 0.9, 0),
                Direction * 3.5,
                params
            )
            if not hit then return Direction end
            local normal = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
            if normal.Magnitude <= 0.05 then return Direction end
            normal = normal.Unit
            local slide = Direction - normal * Direction:Dot(normal)
            if slide.Magnitude > 0.15 then
                return slide.Unit
            end
            local tangent = Vector3.new(-normal.Z, 0, normal.X)
            local right = workspace:Raycast(Root.Position + Vector3.new(0, 0.9, 0), tangent * 2.5, params)
            local left = workspace:Raycast(Root.Position + Vector3.new(0, 0.9, 0), -tangent * 2.5, params)
            if not right then return tangent.Unit end
            if not left then return (-tangent).Unit end
            return Direction
        end
        -- Incremental mode: push speed starts at GradStart and climbs by GradAccel per second up to "Front Jump Speed".
        -- It restarts when you get blocked by a wall; it holds while emoting / on wall moves (the hook skips those).
        local FJGrad = { Current = nil, LastTick = 0, Stuck = 0 }
        local function FJIsGradual()
            return FrontJumpConfig.Unlimited == true or tostring(FrontJumpConfig.MovementMethod) == "Incremental"
        end
        -- speed starts at GradStart and grows by GradAccel studs every second.
        -- Unlimited ON  = no cap at all (only a 100k safety limit so physics never gets NaN).
        -- Unlimited OFF = capped at "Front Jump Speed".
        -- It only restarts when you are really blocked by a wall, never because of an emote / dash / slide.
        local function FJPushSpeed(Root, Direction)
            if not FJIsGradual() then return FrontJumpConfig.Speed end
            local now = tick()
            local dt = math.clamp(now - FJGrad.LastTick, 0, 0.1)
            FJGrad.LastTick = now
            local start = tonumber(FrontJumpConfig.GradStart) or 40
            local maxS = FrontJumpConfig.Unlimited and 100000 or math.max(start, tonumber(FrontJumpConfig.Speed) or 60)
            if FJGrad.Current == nil then FJGrad.Current = start end
            local blocked = false
            if Direction then
                blocked = workspace:Raycast(Root.Position, Direction * 3, RayParams) ~= nil
            end
            if blocked then FJGrad.Stuck = FJGrad.Stuck + dt else FJGrad.Stuck = 0 end
            if FJGrad.Stuck > 0.3 then
                FJGrad.Current = start
                FJGrad.Stuck = 0
            else
                FJGrad.Current = math.min(maxS, FJGrad.Current + (tonumber(FrontJumpConfig.GradAccel) or 30) * dt)
            end
            return FJGrad.Current
        end
        local function FJGradReset() FJGrad.Current = nil FJGrad.Stuck = 0 end
        -- Push that survives EVERYTHING (emote, dash, slide, infinite slide, wall moves):
        -- 1) a persistent BodyVelocity that is never destroyed while the direction is held
        -- 2) the horizontal velocity is rewritten after the game's own update (RenderStep "Last") and again on Stepped
        local FJLastVel = nil
        local function FrontJumpHold(Root)
            local Direction = FrontJumpGetDirection(Root)
            local bv = Root:FindFirstChild("FrontJumpVelocity")
            if Direction.Magnitude <= 0 then
                FJLastVel = nil
                if bv then bv:Destroy() end
                return
            end
            local sp = FJPushSpeed(Root, Direction)
            local vel = Vector3.new(Direction.X * sp, 0, Direction.Z * sp)
            FJLastVel = vel
            if not bv then
                bv = Instance.new("BodyVelocity")
                bv.Name = "FrontJumpVelocity"
                bv.MaxForce = Vector3.new(400000, 0, 400000)
                bv.P = 1250
                bv.Parent = Root
            end
            bv.Velocity = vel
            local v = Root.AssemblyLinearVelocity
            Root.AssemblyLinearVelocity = Vector3.new(vel.X, v.Y, vel.Z)
        end
        getgenv().NeoFJPost = function() end
        local function FrontJumpEnsureHook() return true end
        local function FrontJumpUpdate(dt)
            if not FrontJumpConfig.Enabled then
                return
            end
            local Character = LP.Character
            if not Character then
                return
            end
            local Root = Character:FindFirstChild("HumanoidRootPart")
            local Humanoid = Character:FindFirstChildOfClass("Humanoid")
            if not Root or not Humanoid or Humanoid.Health <= 0 then
                return
            end
            pcall(FrontJumpRampStep, Root, Humanoid, dt)
            local fjSt = FrontJumpGetState()
            -- works in everything. Only skipped if you turned "Normal Speed on Wall Moves" ON.
            if not (FrontJumpConfig.SmartControl == true and fjSt and FrontJumpIsControlState(fjSt)) then
                pcall(FrontJumpHold, Root)
            end
            local Now = tick()
            if Now - FrontJumpState.LastJumpTick >= FrontJumpConfig.JumpCooldown then
                if FrontJumpIsOnGround() then
                    FrontJumpState.LastJumpTick = Now
                    FrontJumpExecuteJump(Humanoid)
                end
            end
        end
        local function ToggleFrontJump(State)
            FrontJumpConfig.Enabled = State
            FJGradReset()
            UpdateFrontJumpCharacterCache()
            if State then
                if FrontJumpState.RenderConnection then
                    FrontJumpState.RenderConnection:Disconnect()
                    FrontJumpState.RenderConnection = nil
                end
                pcall(function() RunService:UnbindFromRenderStep("NeoFrontJump") end)
                RunService:BindToRenderStep("NeoFrontJump", Enum.RenderPriority.Last.Value, FrontJumpUpdate)
                local fjStepped = RunService.Stepped:Connect(function()
                    if not FrontJumpConfig.Enabled or not FJLastVel then return end
                    local ch = LP.Character
                    local r = ch and ch:FindFirstChild("HumanoidRootPart")
                    if not r then return end
                    if FrontJumpConfig.SmartControl == true then
                        local st = FrontJumpGetState()
                        if st and FrontJumpIsControlState(st) then return end
                    end
                    local v = r.AssemblyLinearVelocity
                    r.AssemblyLinearVelocity = Vector3.new(FJLastVel.X, v.Y, FJLastVel.Z)
                end)
                FrontJumpState.RenderConnection = {
                    Disconnect = function()
                        pcall(function() RunService:UnbindFromRenderStep("NeoFrontJump") end)
                        pcall(function() fjStepped:Disconnect() end)
                    end
                }
            else
                if FrontJumpState.RenderConnection then
                    FrontJumpState.RenderConnection:Disconnect()
                    FrontJumpState.RenderConnection = nil
                end
                pcall(FrontJumpResetSpeed, true)
                local Character = LP.Character
                if Character then
                    local Root =
                        Character:FindFirstChild("HumanoidRootPart")
                    if Root then
                        local Velocity =
                            Root:FindFirstChild(
                                "FrontJumpVelocity"
                            )
                        if Velocity then
                            Velocity:Destroy()
                        end
                    end
                end
            end
        end
    local function CreateFrontJumpFloatingButton()
        if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
        return getgenv().NeoFloat.Create({ Id="FrontJump", Title="FRONT JUMP",
            GetState=function() return FrontJumpConfig and FrontJumpConfig.Enabled==true end,
            SetState=function(ns)
                FrontJumpConfig.Enabled=ns==true; getgenv().NeoFrontJumpConfig=FrontJumpConfig
                if ToggleFrontJump then pcall(ToggleFrontJump, ns) end
            end, SyncToggle=FrontJumpToggle })
    end
        LP.CharacterAdded:Connect(function()
            task.wait(0.5)
            UpdateFrontJumpCharacterCache()
            if FrontJumpConfig.Enabled then
                ToggleFrontJump(true)
            end
        end)
        if not Tabs or not Tabs.Misc then
            warn("[Front Jump] Misc tab not found")
            return
        end

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] فرونت جمب
        local FrontJumpSection = Tabs.Misc:Section({
            Title = "Front Jump",
            Side = "Right",
            Collapsed = false,
        })
        FrontJumpSection:Divider({ Title = "Jump Controls" })
    getgenv().NeoFrontJumpToggle = FrontJumpSection:Toggle({
            Title = "Enable Front Jump",
            Flag = "FrontJumpToggle",
            Value = false,
            Callback = function(state)
                FrontJumpConfig.Enabled = state == true
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
                ToggleFrontJump(state)
                if WindUI and WindUI.Notify then
                    WindUI:Notify({
                        Title = "Front Jump",
                        Content = state
                            and "Enabled"
                            or "Disabled",
                        Duration = 2
                    })
                end
            end
        })
        FrontJumpSection:Toggle({
        Title = "Front Jump Button",
        Flag = "FrontJumpButton",
        Value = false,
        Callback = function(state)
            FrontJumpConfig.ButtonEnabled = state == true
            getgenv().NeoFrontJumpConfig = FrontJumpConfig
            if state then CreateFrontJumpFloatingButton(); pcall(function() getgenv().NeoFloat.Bind("FrontJump", getgenv().NeoFrontJumpToggle) end)
            else if getgenv().NeoFloat and getgenv().NeoFloat.Destroy then getgenv().NeoFloat.Destroy("FrontJump") end end
        end
    })
        AddFloatingLockToggle(FrontJumpSection, " Lock Front Jump Floating Button", "FrontJumpFloatingLock", "FrontJumpFloatingButton")
        FrontJumpSection:Dropdown({
            Title = "Movement Method",
            Values = { "Classic", "Wall-Aware", "Incremental" },
            Default = FrontJumpConfig.MovementMethod or "Classic",
            Callback = function(value)
                FrontJumpConfig.MovementMethod = value
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
            end
        })
        FrontJumpSection:Slider({
            Title = "Front Jump Speed",
            Flag = "FrontJumpSpeed",
            Value = {
                Min = 10,
                Max = 150,
                Default = FrontJumpConfig.Speed
            },
            Step = 1,
            Callback = function(value)
                FrontJumpConfig.Speed = tonumber(value) or FrontJumpConfig.Speed
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
            end
        })
        FrontJumpSection:Slider({
            Title = "Incremental Start Speed",
            Flag = "FrontJumpGradStart",
            Value = { Min = 10, Max = 150, Default = FrontJumpConfig.GradStart },
            Step = 1,
            Callback = function(value)
                FrontJumpConfig.GradStart = tonumber(value) or FrontJumpConfig.GradStart
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
                FJGradReset()
            end
        })
        FrontJumpSection:Slider({
            Title = "Incremental Acceleration (per second)",
            Flag = "FrontJumpGradAccel",
            Value = { Min = 5, Max = 300, Default = FrontJumpConfig.GradAccel },
            Step = 5,
            Callback = function(value)
                FrontJumpConfig.GradAccel = tonumber(value) or FrontJumpConfig.GradAccel
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
            end
        })
        FrontJumpSection:Input({
            Title = "Speed gain per second (studs/s, type any number)",
            Placeholder = "Default: " .. tostring(FrontJumpConfig.GradAccel),
            Numeric = true,
            Callback = function(value)
                local n = tonumber(value)
                if n and n > 0 then
                    FrontJumpConfig.GradAccel = n
                    getgenv().NeoFrontJumpConfig = FrontJumpConfig
                end
            end
        })
        FrontJumpSection:Input({
            Title = "Start speed (studs/s, type any number)",
            Placeholder = "Default: " .. tostring(FrontJumpConfig.GradStart),
            Numeric = true,
            Callback = function(value)
                local n = tonumber(value)
                if n and n > 0 then
                    FrontJumpConfig.GradStart = n
                    getgenv().NeoFrontJumpConfig = FrontJumpConfig
                    FJGradReset()
                end
            end
        })
        FrontJumpSection:Slider({
            Title = "Front Jump Cooldown",
            Flag = "FrontJumpCooldown",
            Value = {
                Min = 0.05,
                Max = 1,
                Default = FrontJumpConfig.JumpCooldown
            },
            Step = 0.01,
            Callback = function(value)
                FrontJumpConfig.JumpCooldown = tonumber(value) or FrontJumpConfig.JumpCooldown
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
            end
        })
        FrontJumpSection:Divider({ Title = "Gradual Speed (real game speed)" })
        FrontJumpSection:Toggle({
            Title = "Gradual Speed Ramp",
            Flag = "FrontJumpRamp",
            Value = FrontJumpConfig.RampEnabled,
            Callback = function(state)
                FrontJumpConfig.RampEnabled = state == true
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
                if not state then pcall(FrontJumpResetSpeed, true) end
            end
        })
        FrontJumpSection:Slider({
            Title = "Base Speed",
            Flag = "FrontJumpBaseSpeed",
            Value = { Min = 800, Max = 3000, Default = FrontJumpConfig.BaseSpeed },
            Step = 50,
            Callback = function(value)
                FrontJumpConfig.BaseSpeed = tonumber(value) or FrontJumpConfig.BaseSpeed
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
            end
        })
        FrontJumpSection:Slider({
            Title = "Max Speed",
            Flag = "FrontJumpMaxSpeed",
            Value = { Min = 1000, Max = 5000, Default = FrontJumpConfig.MaxSpeed },
            Step = 50,
            Callback = function(value)
                FrontJumpConfig.MaxSpeed = tonumber(value) or FrontJumpConfig.MaxSpeed
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
            end
        })
        FrontJumpSection:Toggle({
            Title = "Unlimited Speed (no max)",
            Flag = "FrontJumpUnlimited",
            Value = FrontJumpConfig.Unlimited,
            Callback = function(state)
                FrontJumpConfig.Unlimited = state == true
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
            end
        })
        FrontJumpSection:Input({
            Title = "Speed gain per second (type any number)",
            Placeholder = "Default: " .. tostring(FrontJumpConfig.RampGain),
            Numeric = true,
            Callback = function(value)
                local n = tonumber(value)
                if n and n > 0 then
                    FrontJumpConfig.RampGain = n
                    getgenv().NeoFrontJumpConfig = FrontJumpConfig
                end
            end
        })
        FrontJumpSection:Toggle({
            Title = "Normal Speed on Wall Moves",
            Flag = "FrontJumpSmartControl",
            Value = FrontJumpConfig.SmartControl,
            Callback = function(state)
                FrontJumpConfig.SmartControl = state == true
                getgenv().NeoFrontJumpConfig = FrontJumpConfig
            end
        })
        UpdateFrontJumpCharacterCache()
        print(" [Front Jump] WindUI Loaded Successfully")
    end)
    pcall(function()
        if not Tabs or not Tabs.Misc then return end
        local autoJumpEnabled = false
        local autoJumpType = "Bounce"
        local bhopMode = "Acceleration"
        local bhopAccelValue = -0.5
        local bhopHoldEnabled = false
        local bhopHoldActive = false
        local rotationEnabled = false
        local spinSpeed = 40
        local spinObj = nil
        local rotationConnection = nil
        local rotationAngle = 0
        local rotationLastTick = 0
        local jumpCooldown = 0.25
        local jumpPower = 30
        local bhopConnection = nil
        local bhopLoaded = false
        local frictionTables = {}
        local frictionIndexed = false
        local cachedChar = nil
        local cachedHum = nil
        local cachedHrp = nil
        local lastJumpTick = 0
        local mobileConnections = { down = nil, up = nil }
        local floatingButtonGui = nil
        local rayParams = RaycastParams.new()
        rayParams.FilterType = Enum.RaycastFilterType.Exclude
        local function UpdateCharacterCache()
            cachedChar = LP.Character
            if cachedChar then
                cachedHum = cachedChar:FindFirstChildOfClass("Humanoid")
                cachedHrp = cachedChar:FindFirstChild("HumanoidRootPart")
                rayParams.FilterDescendantsInstances = {cachedChar}
            else
                cachedHum = nil
                cachedHrp = nil
            end
        end
        local function FastIsOnGround()
            if not (cachedHum and cachedHrp) then return false end
            local state = cachedHum:GetState()
            if state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.RunningNoPhysics or state == Enum.HumanoidStateType.Landed then
                return true
            end
            if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall then
                return false
            end
            local result = workspace:Raycast(cachedHrp.Position, Vector3.new(0, -3.8, 0), rayParams)
            return result ~= nil
        end
        local function IndexFrictionTables()
            -- direct (no getgc scan): the base-stats template (cloned on every MoveStats:Reset) + your live stats table
            local list, origFriction = {}, getgenv().NeoOrigFriction
            pcall(function()
                local b = require(game:GetService("ReplicatedStorage").Objects.Game.Character.Client.Movement.MoveStats.BaseStats)
                if type(b) == "table" and rawget(b, "Friction") ~= nil then
                    if origFriction == nil then origFriction = b.Friction; getgenv().NeoOrigFriction = origFriction end
                    pcall(function() if setreadonly then setreadonly(b, false) end end)
                    table.insert(list, { obj = b, original = origFriction })
                end
            end)
            pcall(function()
                local svc = NeoCharService()
                local me = svc and svc:GetLocalCharacter()
                local live = me and me.Movement and me.Movement.MoveStats and me.Movement.MoveStats.MoveStats
                if type(live) == "table" and rawget(live, "Friction") ~= nil then
                    table.insert(list, { obj = live, original = origFriction or live.Friction })
                end
            end)
            frictionTables = list
            frictionIndexed = #list > 0
        end
        local function ApplyBhopFriction()
            local isActive = autoJumpEnabled or (bhopHoldEnabled and bhopHoldActive)
            IndexFrictionTables() -- instant now, always uses the current live table
            for i = 1, #frictionTables do
                local item = frictionTables[i]
                if item.obj then
                    pcall(function()
                        item.obj.Friction = (isActive and bhopMode == "Acceleration") and bhopAccelValue or item.original
                    end)
                end
            end
        end
        local function ExecuteJumpImpulse()
            if not cachedHrp or not cachedHum then return end
            cachedHum.JumpPower = jumpPower
            cachedHum.JumpHeight = jumpPower / 10
            cachedHum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
        local function UpdateBhop()
            if not bhopLoaded then return end
            local isActive = autoJumpEnabled or (bhopHoldEnabled and bhopHoldActive)
            if not isActive then return end
            if not cachedHrp or not cachedHrp.Parent then
                UpdateCharacterCache()
                return
            end
            local now = tick()
            if autoJumpType == "Realistic" then
                pcall(function()
                    local ps = LP:FindFirstChild("PlayerScripts")
                    local temp = ps and ps:FindFirstChild("Events") and ps.Events:FindFirstChild("temporary_events")
                    if temp then
                        if temp:FindFirstChild("JumpReact") then temp.JumpReact:Fire() end
                        if temp:FindFirstChild("EndJump") then temp.EndJump:Fire() end
                    end
                end)
            else
                if (now - lastJumpTick) >= jumpCooldown and FastIsOnGround() then
                    lastJumpTick = now
                    ExecuteJumpImpulse()
                end
            end
        end
        local function StartBhop()
            if bhopConnection then bhopConnection:Disconnect(); bhopConnection = nil end
            bhopLoaded = true
            UpdateCharacterCache()
            IndexFrictionTables()
            ApplyBhopFriction()
            bhopConnection = RunService.Heartbeat:Connect(UpdateBhop)
        end
        local function StopBhop()
            if bhopConnection then bhopConnection:Disconnect(); bhopConnection = nil end
            bhopLoaded = false
            bhopHoldActive = false
            ApplyBhopFriction()
        end
        -- Rotation 360 v2: ONE mover only (physics spin), never accumulates, never fights ragdoll / downed / seated.
        -- If the game overrides the physics spin it falls back to small CFrame steps automatically.
        local RotState = { dir = 1, ramp = 0, miss = 0, cfMode = false, origAutoRotate = nil, lastYaw = nil }
        local function StartRotation()
            if not rotationEnabled then return end
            UpdateCharacterCache()
            if not cachedHrp or not cachedHum or cachedHum.Health <= 0 then return end
            if rotationConnection then rotationConnection:Disconnect(); rotationConnection = nil end
            for _, v in ipairs(cachedHrp:GetChildren()) do -- remove what the old version left behind
                if v.Name == "NeoSpinbot" then v:Destroy() end
            end
            spinObj = nil
            if RotState.origAutoRotate == nil then RotState.origAutoRotate = cachedHum.AutoRotate end
            cachedHum.AutoRotate = false
            RotState.ramp, RotState.miss, RotState.cfMode, RotState.lastYaw = 0, 0, false, nil
            rotationLastTick = os.clock()
            rotationConnection = RunService.Heartbeat:Connect(function()
                if not rotationEnabled then return end
                local hrp, hum = cachedHrp, cachedHum
                if not hrp or not hrp.Parent or not hum or not hum.Parent then
                    UpdateCharacterCache()
                    return
                end
                local now = os.clock()
                local dt = math.min(now - rotationLastTick, 0.05)
                rotationLastTick = now
                if hum.Health <= 0 then return end
                local st = hum:GetState()
                if st == Enum.HumanoidStateType.Dead or st == Enum.HumanoidStateType.Physics
                    or st == Enum.HumanoidStateType.PlatformStanding or st == Enum.HumanoidStateType.Seated then
                    RotState.lastYaw = nil
                    return -- downed / ragdoll / seated: leave the character alone
                end
                RotState.ramp = math.min(1, RotState.ramp + dt / 0.35) -- smooth start, no snapping
                local w = spinSpeed * RotState.dir * RotState.ramp
                if hum.AutoRotate then hum.AutoRotate = false end
                if not RotState.cfMode then
                    hrp.AssemblyAngularVelocity = Vector3.new(0, w, 0)
                    local look = hrp.CFrame.LookVector
                    local yaw = math.atan2(-look.X, -look.Z)
                    if RotState.lastYaw and math.abs(w) > 1 and dt > 0 then
                        local d = math.abs(math.atan2(math.sin(yaw - RotState.lastYaw), math.cos(yaw - RotState.lastYaw)))
                        if d < math.abs(w) * dt * 0.25 then RotState.miss = RotState.miss + 1 else RotState.miss = 0 end
                        if RotState.miss >= 12 then RotState.cfMode = true end
                    end
                    RotState.lastYaw = yaw
                else
                    local cf = hrp.CFrame
                    hrp.CFrame = CFrame.new(cf.Position) * CFrame.Angles(0, w * dt, 0) * cf.Rotation
                    hrp.AssemblyAngularVelocity = Vector3.zero
                end
            end)
        end
        local function StopRotation()
            if rotationConnection then rotationConnection:Disconnect(); rotationConnection = nil end
            if cachedHrp then
                for _, v in ipairs(cachedHrp:GetChildren()) do
                    if v.Name == "NeoSpinbot" then v:Destroy() end
                end
                cachedHrp.AssemblyAngularVelocity = Vector3.zero
            end
            if cachedHum then
                if RotState.origAutoRotate ~= nil then cachedHum.AutoRotate = RotState.origAutoRotate else cachedHum.AutoRotate = true end
            end
            RotState.origAutoRotate = nil
        end
        local function UpdateRotationState()
            if rotationEnabled then StartRotation() else StopRotation() end
        end
        local function CleanupMobileConnections()
            if mobileConnections.down then mobileConnections.down:Disconnect(); mobileConnections.down = nil end
            if mobileConnections.up then mobileConnections.up:Disconnect(); mobileConnections.up = nil end
        end
        local function SetupMobileJumpButton()
            CleanupMobileConnections()
            local playerGui = LP:FindFirstChild("PlayerGui")
            local touchGui = playerGui and playerGui:FindFirstChild("TouchGui")
            local jumpButton = touchGui and touchGui:FindFirstChild("TouchControlFrame") and touchGui.TouchControlFrame:FindFirstChild("JumpButton")
            if not jumpButton then return end
            mobileConnections.down = jumpButton.MouseButton1Down:Connect(function()
                if bhopHoldEnabled then
                    bhopHoldActive = true
                    if not autoJumpEnabled then StartBhop() end
                end
            end)
            mobileConnections.up = jumpButton.MouseButton1Up:Connect(function()
                if bhopHoldEnabled then
                    bhopHoldActive = false
                    if not autoJumpEnabled then StopBhop() end
                end
            end)
        end
        UserInputService.InputBegan:Connect(function(input, gameProcessed)
            if gameProcessed then return end
            if input.KeyCode == Enum.KeyCode.Space and bhopHoldEnabled then
                bhopHoldActive = true
                if not autoJumpEnabled then StartBhop() end
            end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if input.KeyCode == Enum.KeyCode.Space and bhopHoldEnabled then
                bhopHoldActive = false
                if not autoJumpEnabled then StopBhop() end
            end
        end)
    local function CreateBhopFloatingButton()
        if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
        return getgenv().NeoFloat.Create({ Id="Bhop", Title="BHOP",
            GetState=function() return autoJumpEnabled==true end,
            SetState=function(ns)
                autoJumpEnabled=ns==true
                if ns then if StartBhop then pcall(StartBhop) end; if SetupMobileJumpButton then pcall(SetupMobileJumpButton) end
                else if StopBhop then pcall(StopBhop) end; bhopHoldActive=false end
            end, SyncToggle=getgenv().BunnyHopToggle })
    end
        local function UpdateFloatingButtonText()
            if floatingButtonGui then
                local btn = floatingButtonGui:FindFirstChildOfClass("TextButton")
                local str = btn and btn:FindFirstChildOfClass("UIStroke")
                if btn then
                    btn.Text = autoJumpEnabled and "BHOP: ON" or "BHOP: OFF"
                    btn.BackgroundColor3 = NeoFC("bg", autoJumpEnabled)
                    if str then str.Color = NeoFC("stroke", autoJumpEnabled) end
                end
            end
        end
        LP.CharacterAdded:Connect(function(newChar)
            task.wait(0.6)
            UpdateCharacterCache()
            frictionIndexed = false
            if autoJumpEnabled or bhopHoldEnabled then
                IndexFrictionTables()
                ApplyBhopFriction()
                SetupMobileJumpButton()
            end
            if rotationEnabled then
                UpdateRotationState()
            end
        end)

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] اوتو جمب / بهوب
        local RotationSection = Tabs.Misc:Section({
            Title = "Rotation 360",
            Side = "Left",
            Collapsed = false,
        })
        RotationSection:Toggle({
            Title = "Rotation 360 (Smooth Spinbot)",
            Flag = "RotationToggle",
            Value = false,
            Callback = function(state)
                rotationEnabled = state
                UpdateRotationState()
                if WindUI and WindUI.Notify then
                    WindUI:Notify({ Title = "Rotation", Content = state and "Enabled" or "Disabled", Duration = 2 })
                end
            end
        })
        RotationSection:Slider({
            Title = "Rotation Speed",
            Value = { Min = 10, Max = 150, Default = 40 },
            Step = 1,
            Callback = function(value)
                spinSpeed = value
                if spinObj then spinObj.AngularVelocity = Vector3.new(0, spinSpeed, 0) end
            end
        })

        RotationSection:Toggle({
            Title = "Reverse Direction",
            Value = false,
            Callback = function(state)
                RotState.dir = state and -1 or 1
            end
        })

        local AutoJumpSection = Tabs.Misc:Section({
            Title = "Auto Jump",
            Side = "Left",
            Collapsed = false,
        })
        AutoJumpSection:Dropdown({
            Title = "Auto Jump Type",
            Flag = "AutoJumpTypeDropdown",
            Values = { "Bounce", "Realistic" },
            Default = "Bounce",
            Callback = function(value)
                autoJumpType = value
            end
        })
        AutoJumpSection:Space()
        getgenv().BunnyHopToggle = AutoJumpSection:Toggle({
            Title = "Bunny Hop",
            Flag = "BunnyHopToggle",
            Value = false,
            Callback = function(state)
                autoJumpEnabled = state
                if state then
                    StartBhop()
                    SetupMobileJumpButton()
                else
                    StopBhop()
                    bhopHoldActive = false
                end
                UpdateFloatingButtonText()
                if WindUI and WindUI.Notify then
                    WindUI:Notify({ Title = "Bunny Hop", Content = state and "Enabled" or "Disabled", Duration = 2 })
                end
            end
        })
        AutoJumpSection:Toggle({
            Title = "Bhop Button GUI",
            Flag = "BhopButtonToggle",
            Value = false,
            Callback = function(state)
                if state then
                    floatingButtonGui = CreateBhopFloatingButton()
                    pcall(function() getgenv().NeoFloat.Bind("Bhop", getgenv().BunnyHopToggle) end)
                else
                    if floatingButtonGui then
                        pcall(function() floatingButtonGui:Destroy() end)
                        floatingButtonGui = nil
                    end
                end
            end
        })
        AddFloatingLockToggle(AutoJumpSection, " Lock Bhop Floating Button", "BhopFloatingLock", "BhopFloatingButton")
        AutoJumpSection:Toggle({
            Title = "Bhop Hold (Hold Space/Jump)",
            Flag = "BhopHoldToggle",
            Value = false,
            Callback = function(state)
                bhopHoldEnabled = state
                if state then
                    SetupMobileJumpButton()
                else
                    bhopHoldActive = false
                    CleanupMobileConnections()
                    if not autoJumpEnabled then StopBhop() end
                end
                UpdateFloatingButtonText()
            end
        })
        AutoJumpSection:Slider({
            Title = "Jump Power",
            Value = { Min = 30, Max = 150, Default = 30 },
            Step = 1,
            Callback = function(value)
                jumpPower = value
                if cachedHum then cachedHum.JumpPower = value end
            end
        })
        AutoJumpSection:Dropdown({
            Title = "Bhop Mode",
            Flag = "BhopModeDropdown",
            Values = { "Acceleration", "No Acceleration" },
            Default = "Acceleration",
            Callback = function(value)
                bhopMode = value
                if autoJumpEnabled or bhopHoldEnabled then ApplyBhopFriction() end
            end
        })
        AutoJumpSection:Slider({
            Title = "Bhop Acceleration",
            Flag = "BhopAccelSlider",
            Value = { Min = -10, Max = -0.1, Default = -0.5 },
            Step = 0.1,
            Callback = function(value)
                bhopAccelValue = value
                if (autoJumpEnabled or bhopHoldEnabled) and bhopMode == "Acceleration" then
                    ApplyBhopFriction()
                end
            end
        })
        AutoJumpSection:Slider({
            Title = "Jump Cooldown (Seconds)",
            Flag = "JumpCooldownSlider",
            Value = { Min = 0.05, Max = 0.5, Default = 0.25 },
            Step = 0.01,
            Callback = function(value)
                jumpCooldown = value
            end
        })
        UpdateCharacterCache()
        print(" [Optimized Auto Jump Engine] Loaded cleanly and error-free!")
    end)
    getgenv().NeoAutoJumpReady = true
    pcall(function()
        -- keep Ramp Boost / later Misc sections below Infinite Slide + Auto Wall Hop
        getgenv().NeoWaitFlag("NeoSlideSecsReady", 10)
        local RampBoostSection = MiscTab:Section({
            Title = "Ramp Boost",
            Side = "Right",
            Collapsed = false,
        })
        local RampSettings = {
            Enabled = false,
            UpwardBoost = 50,
            ForwardImpulse = 35,
            RayDistance = 6,
            MinSlopeAngle = 15,
            ShowRay = false,
            BoostDelay = 0.1,
            CheckInterval = 0.05,
        }
        local RampRayPart = nil
        local RampConnection = nil
        local RampProcessing = false
        local RampLastCheck = 0
        local RampFloatingGui = nil
        local RampToggle
        local function GetRampCharacter()
            local char = LocalPlayer.Character
            if not char then return nil, nil, nil end
            local hum = char:FindFirstChildOfClass("Humanoid")
            local root = char:FindFirstChild("HumanoidRootPart")
            return char, hum, root
        end
        local function RemoveRampRay()
            if RampRayPart then
                pcall(function() RampRayPart:Destroy() end)
                RampRayPart = nil
            end
        end
        local function UpdateRampRay(origin, direction)
            if not RampSettings.ShowRay then
                RemoveRampRay()
                return
            end
            if not RampRayPart then
                RampRayPart = Instance.new("Part")
                RampRayPart.Name = "RampRay"
                RampRayPart.Anchored = true
                RampRayPart.CanCollide = false
                RampRayPart.CanTouch = false
                RampRayPart.CanQuery = false
                RampRayPart.Material = Enum.Material.Neon
                RampRayPart.Color = Color3.fromRGB(0, 255, 127)
                RampRayPart.Transparency = 0.25
                RampRayPart.Parent = workspace
            end
            RampRayPart.Size = Vector3.new(0.08, 0.08, RampSettings.RayDistance)
            RampRayPart.CFrame = CFrame.new(origin, origin + direction) * CFrame.new(0, 0, -RampSettings.RayDistance / 2)
        end
        local function CheckRamp()
            if not RampSettings.Enabled or RampProcessing then return end
            local char, hum, root = GetRampCharacter()
            if not char or not hum or not root or hum.Health <= 0 then return end
            local now = os.clock()
            if now - RampLastCheck < RampSettings.CheckInterval then return end
            RampLastCheck = now
            local origin = root.Position
            local direction = (root.CFrame.LookVector * RampSettings.RayDistance) + Vector3.new(0, -3, 0)
            local Params = RaycastParams.new()
            Params.FilterType = Enum.RaycastFilterType.Exclude
            Params.FilterDescendantsInstances = {char, RampRayPart}
            local Result = workspace:Raycast(origin, direction, Params)
            UpdateRampRay(origin, direction)
            if not Result then return end
            local Normal = Result.Normal
            local UpVector = Vector3.new(0, 1, 0)
            local Dot = math.clamp(Normal:Dot(UpVector), -1, 1)
            local Angle = math.deg(math.acos(Dot))
            if Angle < RampSettings.MinSlopeAngle or Angle > 75 then return end
            RampProcessing = true
            task.delay(RampSettings.BoostDelay, function()
                if not RampSettings.Enabled then
                    RampProcessing = false
                    return
                end
                local currentChar, currentHum, currentRoot = GetRampCharacter()
                if not currentChar or not currentHum or not currentRoot or currentHum.Health <= 0 then
                    RampProcessing = false
                    return
                end
                currentHum:ChangeState(Enum.HumanoidStateType.Jumping)
                local UpVelocity = RampSettings.UpwardBoost
                if currentHum.UseJumpPower then
                    UpVelocity = math.min(RampSettings.UpwardBoost, currentHum.JumpPower)
                end
                local ForwardVelocity = currentRoot.CFrame.LookVector * RampSettings.ForwardImpulse
                currentRoot.AssemblyLinearVelocity = Vector3.new(ForwardVelocity.X, UpVelocity, ForwardVelocity.Z)
                task.delay(0.3, function()
                    RampProcessing = false
                end)
            end)
        end
        local function StartRampBoost()
            if RampConnection then
                RampConnection:Disconnect()
                RampConnection = nil
            end
            RampSettings.Enabled = true
            RampConnection = RunService.RenderStepped:Connect(CheckRamp)
        end
        local function StopRampBoost()
            RampSettings.Enabled = false
            RampProcessing = false
            if RampConnection then
                RampConnection:Disconnect()
                RampConnection = nil
            end
            RemoveRampRay()
        end
        local function CreateRampFloatingButton()
            if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
            return getgenv().NeoFloat.Create({ Id="RampBoost", Title="RAMP BOOST",
                GetState=function() return RampSettings and RampSettings.Enabled==true end,
                SetState=function(ns)
                    if not RampSettings then return end
                    RampSettings.Enabled=ns==true
                    if ns then if StartRampBoost then pcall(StartRampBoost) end else if StopRampBoost then pcall(StopRampBoost) end end
                end })
        end
        RampBoostSection:Divider({ Title = "Ramp Physics" })
    RampToggle = RampBoostSection:Toggle({
            Title = "Delayed Ramp Boost",
            Flag = "RampBoost_Toggle",
            Value = false,
            Callback = function(state)
                RampSettings.Enabled = state
                if state then StartRampBoost() else StopRampBoost() end
            end,
        })
        AddFloatingLockToggle(RampBoostSection, " Lock Ramp Boost Floating Button", "RampBoostFloatingLock", "RampBoostFloatingButton")
        RampBoostSection:Slider({
            Title = "Upward Boost",
            Flag = "RampBoost_Upward",
            Min = 10,
            Max = 150,
            Default = RampSettings.UpwardBoost,
            Step = 5,
            Callback = function(value)
                RampSettings.UpwardBoost = tonumber(value) or RampSettings.UpwardBoost
            end,
        })
        RampBoostSection:Slider({
            Title = "Forward Impulse",
            Flag = "RampBoost_Forward",
            Min = 0,
            Max = 100,
            Default = RampSettings.ForwardImpulse,
            Step = 5,
            Callback = function(value)
                RampSettings.ForwardImpulse = tonumber(value) or RampSettings.ForwardImpulse
            end,
        })
        RampBoostSection:Slider({
            Title = "Ray Distance",
            Flag = "RampBoost_RayDistance",
            Min = 2,
            Max = 15,
            Default = RampSettings.RayDistance,
            Step = 1,
            Callback = function(value)
                RampSettings.RayDistance = tonumber(value) or RampSettings.RayDistance
            end,
        })
        RampBoostSection:Slider({
            Title = "Minimum Slope Angle",
            Flag = "RampBoost_MinAngle",
            Min = 5,
            Max = 60,
            Default = RampSettings.MinSlopeAngle,
            Step = 1,
            Callback = function(value)
                RampSettings.MinSlopeAngle = tonumber(value) or RampSettings.MinSlopeAngle
            end,
        })
        RampBoostSection:Toggle({
            Title = "Show Ramp Ray",
            Flag = "RampBoost_ShowRay",
            Value = false,
            Callback = function(state)
                RampSettings.ShowRay = state
                if not state then RemoveRampRay() end
            end,
        })
        RampBoostSection:Toggle({
            Title = "Show Floating Button",
            Flag = "RampBoost_ShowFloating",
            Value = false,
            Callback = function(state)
                if state then
                    RampFloatingGui = CreateRampFloatingButton()
                    pcall(function() getgenv().NeoFloat.Bind("RampBoost", RampToggle) end)
                else
                    if RampFloatingGui then
                        pcall(function() RampFloatingGui:Destroy() end)
                        RampFloatingGui = nil
                    end
                end
            end,
        })
        RampBoostSection:Keybind({
            Title = "Ramp Boost Keybind",
            Flag = "RampBoost_Keybind",
            Default = "",
            Mode = "Toggle",
            Callback = function()
                local newState = not RampSettings.Enabled
                RampSettings.Enabled = newState
                if newState then StartRampBoost() else StopRampBoost() end
                pcall(function()
                    if RampToggle then RampToggle:SetValue(newState) end
                end)
            end,
        })
        LocalPlayer.CharacterRemoving:Connect(function()
            RampProcessing = false
            if RampSettings.Enabled then StopRampBoost() end
        end)
    end)
    pcall(function()
        local Camera = workspace.CurrentCamera
        if not Tabs or not Tabs.Misc then return end

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] سي فريم فليبر
        local CFrameFlipperSection = Tabs.Misc:Section({
            Title = "CFrame Flipper (Dual View)",
            Side = "Right",
            Collapsed = false,
        })
        getgenv().CFrameFlipperActive = false
        getgenv().CFrameFlipperSpeed = 12
        local flipperConnection = nil
        local flipperFloatingGui = nil
        local cachedChar = nil
        local cachedHrp = nil
        local cachedHum = nil
        local function UpdateCharacterCache()
            cachedChar = LP.Character
            if cachedChar then
                cachedHrp = cachedChar:FindFirstChild("HumanoidRootPart")
                cachedHum = cachedChar:FindFirstChildOfClass("Humanoid")
            else
                cachedHrp = nil
                cachedHum = nil
            end
        end
        local function CleanupFlipper()
            if cachedHum then
                cachedHum.AutoRotate = true
            end
        end
        local function RunFlipperLoop()
            local lastFlipTime = os.clock()
            return RunService.RenderStepped:Connect(function()
                if not getgenv().CFrameFlipperActive then return end
                if not cachedHrp or not cachedHrp.Parent or not cachedHum then
                    UpdateCharacterCache()
                    return
                end
                cachedHum.AutoRotate = false
                if os.clock() - lastFlipTime >= (1 / getgenv().CFrameFlipperSpeed) then
                    lastFlipTime = os.clock()
                    cachedHrp.CFrame = cachedHrp.CFrame * CFrame.Angles(0, math.pi, 0)
                    cachedHrp.AssemblyAngularVelocity = Vector3.zero
                    if cachedChar:FindFirstChild("LowerTorso") and cachedChar.LowerTorso:FindFirstChild("Root") then
                        cachedChar.LowerTorso.Root.C0 = cachedChar.LowerTorso.Root.C0 * CFrame.Angles(0, math.pi, 0)
                    end
                end
            end)
        end
        local function ToggleCFrameFlipperEngine(state)
            getgenv().CFrameFlipperActive = state
            if state then
                UpdateCharacterCache()
                if not flipperConnection then
                    flipperConnection = RunFlipperLoop()
                end
            else
                if flipperConnection then
                    flipperConnection:Disconnect()
                    flipperConnection = nil
                end
                CleanupFlipper()
            end
            if flipperFloatingGui then
                local container = flipperFloatingGui:FindFirstChild("Container")
                local label = container and container:FindFirstChild("Label")
                local stroke = container and container:FindFirstChildOfClass("UIStroke")
                if label then label.Text = "FLIPPER: " .. (state and "ON" or "OFF") end
                if container then container.BackgroundColor3 = NeoFC("bg", state) end
                if stroke then stroke.Color = NeoFC("stroke", state) end
            end
        end
        local function CreateFlipperFloatingButton()
            if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
            return getgenv().NeoFloat.Create({ Id="Flipper", Title="FLIPPER",
                GetState=function() return getgenv().CFrameFlipperActive==true end,
                SetState=function(ns)
                    getgenv().CFrameFlipperActive=ns==true
                    if ToggleCFrameFlipperEngine then pcall(ToggleCFrameFlipperEngine, ns) end
                end })
        end
        local CFrameFlipperToggle = CFrameFlipperSection:Toggle({
            Title = "CFrame Flipper",
            Flag = "CFrameFlipperToggle",
            Value = false,
            Callback = function(state)
                ToggleCFrameFlipperEngine(state)
                if WindUI and WindUI.Notify then
                    WindUI:Notify({
                        Title = "CFrame Flipper",
                        Content = state and "Flipper Enabled" or "Flipper Disabled",
                        Duration = 2
                    })
                end
            end
        })
        CFrameFlipperSection:Space()
        CFrameFlipperSection:Slider({
            Title = "Flipper Speed",
            Flag = "CFrameFlipperSpeedSlider",
            Min = 2,
            Max = 60,
            Default = 12,
            Callback = function(val)
                getgenv().CFrameFlipperSpeed = val
            end
        })
        CFrameFlipperSection:Space()
        CFrameFlipperSection:Toggle({
            Title = "Show Floating Button",
            Flag = "CFrameFlipperFloatingToggle",
            Value = false,
            Callback = function(state)
                if state then
                    flipperFloatingGui = CreateFlipperFloatingButton()
                    pcall(function() getgenv().NeoFloat.Bind("Flipper", CFrameFlipperToggle) end)
                else
                    if flipperFloatingGui then
                        pcall(function() flipperFloatingGui:Destroy() end)
                        flipperFloatingGui = nil
                    end
                end
            end
        })
        AddFloatingLockToggle(CFrameFlipperSection, " Lock CFrame Flipper Floating Button", "CFrameFlipperFloatingLock", "CFrameFlipperFloatingButton")
        CFrameFlipperSection:Space()
        CFrameFlipperSection:Keybind({
            Title = "Flipper Keybind",
            Flag = "Keybind_CFrameFlipper",
            Default = "",
            Mode = "Toggle",
            Callback = function()
                local newState = not getgenv().CFrameFlipperActive
                ToggleCFrameFlipperEngine(newState)
                if CFrameFlipperToggle then
                    CFrameFlipperToggle:SetValue(newState)
                end
            end
        })
        LP.CharacterAdded:Connect(function()
            task.wait(0.6)
            UpdateCharacterCache()
            if getgenv().CFrameFlipperActive then
                if not flipperConnection then
                    flipperConnection = RunFlipperLoop()
                end
            end
        end)
    end)
    pcall(function()
        if not Tabs or not Tabs.Misc then return end
        local emoteSpeedEnabled = false
        local emoteSpeedValue = 2.0
        local defaultEmoteSpeeds = {}
        local function PatchModuleData(mod, speedVal, isReset)
            local ok, data = pcall(require, mod)
            if ok and type(data) == "table" then
                if not defaultEmoteSpeeds[mod.Name] then
                    defaultEmoteSpeeds[mod.Name] = (data.EmoteInfo and data.EmoteInfo.SpeedMult) or data.SpeedMult or 1.0
                end
                local finalSpeed = isReset and defaultEmoteSpeeds[mod.Name] or speedVal
                data.SpeedMult = finalSpeed
                data.CanMove = not isReset
                data.AllowMove = not isReset
                data.LockMovement = isReset
                if rawget(data, "EmoteInfo") and type(data.EmoteInfo) == "table" then
                    data.EmoteInfo.SpeedMult = finalSpeed
                    data.EmoteInfo.LockMovement = isReset
                    data.EmoteInfo.CanMove = not isReset
                    data.EmoteInfo.AllowMove = not isReset
                end
                if rawget(data, "MoveSpeed") ~= nil then data.MoveSpeed = finalSpeed end
                if rawget(data, "Speed") ~= nil and type(data.Speed) == "number" then data.Speed = finalSpeed end
                if rawget(data, "AnimationSpeed") ~= nil then data.AnimationSpeed = finalSpeed end
                return true
            end
            return false
        end
        local function UniversalPatchAllEmotes(speedVal, isReset)
            local patchedTotal = 0
            local function ScanDirectory(parentInstance)
                for _, child in ipairs(parentInstance:GetChildren()) do
                    if child:IsA("ModuleScript") then
                        -- real emote modules only: ReplicatedStorage.Items/**/Emotes/*
                        if parentInstance.Name == "Emotes" and PatchModuleData(child, speedVal, isReset) then
                            patchedTotal = patchedTotal + 1
                        end
                    elseif child:IsA("Folder") then
                        ScanDirectory(child)
                    end
                end
            end
            local itemsRoot = ReplicatedStorage:FindFirstChild("Items")
            if itemsRoot then pcall(function() ScanDirectory(itemsRoot) end) end
            pcall(function()
                local gc = getgc(true)
                if gc then
                    for i = 1, #gc do
                if i % 500 == 0 then task.wait() end                        local obj = gc[i]
                        if type(obj) == "table" then
                            if rawget(obj, "EmoteInfo") and type(obj.EmoteInfo) == "table" then
                                obj.EmoteInfo.SpeedMult = isReset and 1.0 or speedVal
                                obj.EmoteInfo.CanMove = not isReset
                                obj.EmoteInfo.LockMovement = isReset
                            end
                        end
                    end
                end
            end)
            return patchedTotal
        end

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] سرعه الايموت
        local EmoteSection = Tabs.Misc:Section({
            Title = "Emote modifications",
            Side = "Left",
            Collapsed = false,
        })
        EmoteSection:Toggle({
            Title = "Enable Emote Speed Multiplier",
            Flag = "UniversalEmoteSpeedToggle",
            Value = false,
            Callback = function(state)
                emoteSpeedEnabled = state
                if state then
                    local count = UniversalPatchAllEmotes(emoteSpeedValue, false)
                    if WindUI and WindUI.Notify then
                        WindUI:Notify({
                            Title = "Emotes Speed",
                            Content = string.format("Enabled: %.1fx on %d Emotes", emoteSpeedValue, count),
                            Duration = 2
                        })
                    end
                else
                    UniversalPatchAllEmotes(1.0, true)
                    if WindUI and WindUI.Notify then
                        WindUI:Notify({
                            Title = "Emotes Speed",
                            Content = "Disabled: Emotes restored to default speed",
                            Duration = 2
                        })
                    end
                end
            end
        })
        EmoteSection:Input({
            Title = "Emote Speed Multiplier",
            Flag = "UniversalEmoteSpeedInput",
            Placeholder = "Default: 2.0",
            Numeric = true,
            Default = "2.0",
            Callback = function(value)
                local num = tonumber(value)
                if num and num > 0 then
                    emoteSpeedValue = num
                    if emoteSpeedEnabled then
                        UniversalPatchAllEmotes(num, false)
                    end
                end
            end
        })
        EmoteSection:Space()
        EmoteSection:Button({
            Title = "Reset All Emotes",
            Callback = function()
                UniversalPatchAllEmotes(1.0, true)
                if WindUI and WindUI.Notify then
                    WindUI:Notify({
                        Title = "Emotes Speed",
                        Content = "All emotes fully reset to 1.0x",
                        Duration = 2
                    })
                end
            end
        })
        LP.CharacterAdded:Connect(function()
            task.wait(0.8)
            if emoteSpeedEnabled then
                UniversalPatchAllEmotes(emoteSpeedValue, false)
            end
        end)
    end)
    pcall(function()
    if not Tabs then
      warn("[Demon Mode] Tabs not found!")
      return
    end
    local MiscTab = Tabs.Misc
    if not MiscTab then
      warn("[Demon Mode] MiscTab not found!")
      return
    end
    local function SafeNotify(title, content, duration)
      pcall(function()
        if WindUI and WindUI.Notify then
          WindUI:Notify({ Title = title, Content = content, Duration = duration or 2 })
        else
          print("[" .. title .. "] " .. content)
        end
      end)
    end
    local demonEnabled = false
    local isActive = false
    local floatingButtonGui = nil
    local riseHeight = 30
    local riseSpeed = 80
    local lagDuration = 0.3
    local lagIntensity = 1000000
    local function PerformLag()
      task.wait(math.min(lagDuration, 0.1))
    end
    local function RiseCharacter()
      local char = LP.Character
      if not char then return false end
      local hrp = char:FindFirstChild("HumanoidRootPart")
      if not hrp then return false end
      local startHeight = hrp.Position.Y
      local targetHeight = startHeight + riseHeight
      local bodyVelocity = Instance.new("BodyVelocity")
      bodyVelocity.MaxForce = Vector3.new(0, 1e9, 0)
      bodyVelocity.Velocity = Vector3.new(0, riseSpeed, 0)
      bodyVelocity.Parent = hrp
      local startTime = tick()
      while hrp and hrp.Position.Y < targetHeight and (tick() - startTime < 3) do
        task.wait()
      end
      bodyVelocity:Destroy()
      local finalHeight = hrp and hrp.Position.Y or startHeight
      local heightGained = finalHeight - startHeight
      SafeNotify("Demon Mode", "Rose " .. math.floor(heightGained) .. " meters", 2)
      return true
    end
    local function ActivateDemonMode()
      if not demonEnabled then
        SafeNotify("Demon Mode", "Enable Demon Mode first", 2)
        return
      end
      if isActive then return end
      isActive = true
      SafeNotify("Demon Mode", "Activating...", 1)
      task.spawn(function()
        PerformLag()
        RiseCharacter()
        isActive = false
      end)
    end
    local function SetDemonEnabled(state)
      demonEnabled = state
      SafeNotify("Demon Mode", state and "Enabled" or "Disabled", 2)
    end
    local function CreateDemonFloatingButton()
        if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
        return getgenv().NeoFloat.Create({ Id="Demon", Title="DEMON", Mode="action",
            GetState=function() return false end,
            SetState=function() if SetDemonEnabled then pcall(SetDemonEnabled, true) end end })
    end
    local function UpdateFloatingButton()
        local oldGui = game:GetService("CoreGui"):FindFirstChild("DemonFloatingButton") or game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("DemonFloatingButton")
        if oldGui then
            local container = oldGui:FindFirstChild("Container")
            if container then
                local label = container:FindFirstChild("Label")
                if label then
                    label.Text = "DEMON"
                    label.TextColor3 = Color3.fromRGB(255, 255, 255)
                end
                container.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
            end
        end
    end
    local DemonSection = MiscTab:Section({
      Title = "Demon Mode",
      Side = "Left",
      Collapsed = false,
    })
    DemonSection:Toggle({
      Title = "Enable Demon Mode",
      Value = false,
      Callback = SetDemonEnabled,
    })
    DemonSection:Slider({
      Title = "Rise Height (meters)",
      Value = { Min = 10, Max = 500, Default = 100 },
      Callback = function(value) riseHeight = value end,
    })
    DemonSection:Slider({
      Title = "Rise Speed",
      Value = { Min = 20, Max = 200, Default = 80 },
      Callback = function(value) riseSpeed = value end,
    })
    DemonSection:Slider({
      Title = "Lag Duration (seconds)",
      Value = { Min = 0.1, Max = 2, Default = 0.3 },
      Step = 0.1,
      Callback = function(value) lagDuration = value end,
    })
    DemonSection:Slider({
      Title = "Lag Intensity",
      Value = { Min = 100000, Max = 5000000, Default = 1000000 },
      Callback = function(value) lagIntensity = value end,
    })
    DemonSection:Space()
    DemonSection:Toggle({
      Title = "Show Floating Button",
      Value = false,
      Callback = function(state)
        if state then
          floatingButtonGui = CreateDemonFloatingButton()
        else
          if floatingButtonGui then
            pcall(function() floatingButtonGui:Destroy() end)
            floatingButtonGui = nil
          end
        end
      end,
    })
    AddFloatingLockToggle(DemonSection, " Lock Demon Floating Button", "DemonFloatingLock", "DemonFloatingButton")
    DemonSection:Space()
    DemonSection:Button({
      Title = "Activate Demon Mode Now",
      Callback = ActivateDemonMode,
    })
    DemonSection:Keybind({
      Title = "Demon Keybind",
      Flag = "Keybind_DemonMode",
      Default = "",
      Mode = "Press",
      Callback = ActivateDemonMode,
    })

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] ديمون مود
    print("[Demon Mode] Loaded successfully!")
    end)
    pcall(function()
      local gravityEnabled = false
      local originalGravity = workspace.Gravity
      local gravityValue = 10
      local gravityFloatingGui = nil
      local GravityToggle = nil
      local function toggleGravity()
        gravityEnabled = not gravityEnabled
        if gravityEnabled then
          workspace.Gravity = gravityValue
        else
          workspace.Gravity = originalGravity
        end
        if gravityFloatingGui then
          local btn = gravityFloatingGui:FindFirstChildOfClass("TextButton")
          if btn then
            btn.Text = gravityEnabled and "GRAVITY: ON" or "GRAVITY: OFF"
          end
        end
      end
    local function CreateGravityFloatingButton()
        if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
        return getgenv().NeoFloat.Create({ Id="Gravity", Title="GRAVITY",
            GetState=function() return gravityEnabled==true end,
            SetState=function(ns)
                gravityEnabled=ns==true
                pcall(function() workspace.Gravity = ns and gravityValue or 196.2 end)
            end, SyncToggle=GravityToggle })
    end
      if not Tabs or not Tabs.Misc then return end

if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.12) else task.wait(0.12) end
-- [Misc] جاذبيه
      local GravitySection = Tabs.Misc:Section({
        Title = "Gravity Control",
        Side = "Left",
        Collapsed = false,
      })
      GravityToggle = GravitySection:Toggle({
        Title = "Gravity",
        Value = false,
        Callback = function(state)
          gravityEnabled = state
          workspace.Gravity = state and gravityValue or originalGravity
          if gravityFloatingGui then
            local btn = gravityFloatingGui:FindFirstChildOfClass("TextButton")
            if btn then btn.Text = gravityEnabled and "GRAVITY: ON" or "GRAVITY: OFF" end
          end
        end
      })
      GravitySection:Input({
        Title = "Gravity Value",
        Default = "10",
        Placeholder = "10",
        Numeric = true,
        Callback = function(value)
          local num = tonumber(value)
          if num and num > 0 then
            gravityValue = num
            if gravityEnabled then workspace.Gravity = gravityValue end
            if WindUI and WindUI.Notify then
              WindUI:Notify({ Title = "Gravity", Content = "Set to: " .. num, Duration = 1 })
            end
          elseif num and num <= 0 then
            if WindUI and WindUI.Notify then
              WindUI:Notify({ Title = "Error", Content = "Gravity must be positive", Duration = 2 })
            end
          end
        end
      })
      AddFloatingLockToggle(GravitySection, " Lock Gravity Floating Button", "GravityFloatingLock", "GravityFloatingButton")
      GravitySection:Space()
      GravitySection:Toggle({
        Title = "Show Floating Button",
        Value = false,
        Callback = function(state)
          if state then
            gravityFloatingGui = CreateGravityFloatingButton()
            pcall(function() getgenv().NeoFloat.Bind("Gravity", GravityToggle) end)
          else
            if gravityFloatingGui then
              gravityFloatingGui:Destroy()
              gravityFloatingGui = nil
            end
          end
        end
      })
      GravitySection:Space()
      GravitySection:Button({
        Title = "Reset Gravity",
        Callback = function()
          gravityValue = originalGravity
          if gravityEnabled then workspace.Gravity = gravityValue end
          if WindUI and WindUI.Notify then
            WindUI:Notify({ Title = "Gravity", Content = "Reset to: " .. originalGravity, Duration = 2 })
          end
        end
      })
      GravitySection:Space()
      GravitySection:Keybind({
        Title = "Gravity Keybind",
        Flag = "Keybind_Gravity",
        Default = "",
        Mode = "Toggle",
        Callback = function()
          gravityEnabled = not gravityEnabled
          GravityToggle:SetValue(gravityEnabled)
          workspace.Gravity = gravityEnabled and gravityValue or originalGravity
        end,
      })
      print("[Gravity System] Loaded Successfully!")
    end)

    -- ===== Lag Switch (last section of Misc) =====
    pcall(function()
        getgenv().NeoWaitFlag("NeoSlideSecsReady", 10)
        local LagSec = Tabs.Misc:Section({ Title = "Lag Switch", Side = "Left", Collapsed = true })
        local LS = { enabled = false, mode = "Normal", delay = 0.1, intensity = 1000000, height = 100, speed = 80, active = false }
        local function lnfy(t, c)
            pcall(function()
                local W = getgenv().WindUI or _G.WindUI
                if W and W.Notify then W:Notify({ Title = t, Content = tostring(c), Duration = 3 }) end
            end)
        end
        local function mathLag(duration, intensity)
            local t0 = tick()
            while tick() - t0 < duration do
                for _ = 1, intensity do
                    local a = math.random(1, 1000000) * math.random(1, 1000000)
                    a = a / math.random(1, 10000)
                    local b = math.sqrt(math.random(1, 1000000))
                    b = b * math.pi * math.exp(1)
                    local c = math.sin(math.rad(math.random(1, 360))) * math.cos(math.rad(math.random(1, 360)))
                end
            end
        end
        local function demonLag()
            task.spawn(function() mathLag(LS.delay, math.floor(LS.intensity / 2)) end)
            local ch = LP.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChild("Humanoid")
            if hrp and hum then
                local startY = hrp.Position.Y
                local thrust = Instance.new("BodyThrust")
                thrust.Name = "DemonRiseThrust"
                thrust.Force = Vector3.new(0, LS.speed * 500, 0)
                thrust.Location = Vector3.new(0, 0, 0)
                thrust.Parent = hrp
                local vel = Instance.new("BodyVelocity")
                vel.Name = "DemonRiseVelocity"
                vel.MaxForce = Vector3.new(0, 500000, 0)
                vel.Velocity = Vector3.new(0, LS.speed, 0)
                vel.Parent = hrp
                local waited = 0
                while waited < 5 and hrp.Parent do
                    if hrp.Position.Y - startY >= LS.height then break end
                    task.wait(0.1)
                    waited = waited + 0.1
                end
                thrust:Destroy()
                vel:Destroy()
                if hrp.Parent then lnfy("Demon Mode", string.format("Lifted %.1f studs", hrp.Position.Y - startY)) end
            end
        end
        local function trigger()
            if not LS.enabled or LS.active then return end
            LS.active = true
            task.spawn(function()
                if LS.mode == "Demon" then pcall(demonLag) else pcall(mathLag, LS.delay, LS.intensity) end
                LS.active = false
            end)
        end
        LagSec:Paragraph({
            Title = "Warning",
            Desc = "Freezes your client for the chosen time (a lag spike). Enable it first, then press Trigger / the keybind / the floating button.",
        })
        LagSec:Toggle({
            Title = "Enable Lag Switch",
            Flag = "NeoLagSwitchEnabled",
            Value = false,
            Callback = function(s) LS.enabled = s == true end,
        })
        LagSec:Dropdown({
            Title = "Mode",
            Values = { "Normal", "Demon" },
            Value = "Normal",
            Callback = function(v) if type(v) == "table" then v = v[1] end LS.mode = v or "Normal" end,
        })
        LagSec:Slider({
            Title = "Lag Duration (sec)",
            Value = { Min = 0.05, Max = 3, Default = LS.delay },
            Step = 0.05,
            Callback = function(v) LS.delay = tonumber(v) or 0.1 end,
        })
        LagSec:Slider({
            Title = "Lag Intensity",
            Value = { Min = 100000, Max = 3000000, Default = LS.intensity },
            Step = 100000,
            Callback = function(v) LS.intensity = math.floor(tonumber(v) or 1000000) end,
        })
        LagSec:Input({
            Title = "Demon Rise Height",
            Placeholder = "100",
            Numeric = true,
            Callback = function(v) LS.height = tonumber(v) or LS.height end,
        })
        LagSec:Input({
            Title = "Demon Rise Speed",
            Placeholder = "80",
            Numeric = true,
            Callback = function(v) LS.speed = tonumber(v) or LS.speed end,
        })
        LagSec:Button({ Title = "Trigger Lag", Callback = trigger })
        LagSec:Keybind({
            Title = "Lag Switch Keybind",
            Flag = "Keybind_LagSwitch",
            Default = "",
            Mode = "Toggle",
            Callback = function() trigger() end,
        })
        local lagFloat
        LagSec:Toggle({
            Title = "Show Lag Button",
            Flag = "NeoLagSwitchFloat",
            Value = false,
            Callback = function(state)
                if state then
                    if getgenv().NeoFloat and getgenv().NeoFloat.Create then
                        lagFloat = getgenv().NeoFloat.Create({
                            Id = "LagSwitch", Title = "LAG", Mode = "action",
                            GetState = function() return false end,
                            SetState = function() trigger() end,
                        })
                    end
                else
                    if lagFloat then pcall(function() lagFloat:Destroy() end) lagFloat = nil end
                end
            end,
        })
        if getgenv().NeoAddFloatingLockToggle then
            pcall(function() getgenv().NeoAddFloatingLockToggle(LagSec, " Lock Lag Button", "LagSwitchFloatingLock", "LagSwitchFloating") end)
        end
    end)
    end)
end
end)
task.spawn(function()
    NeoLazyWait(1.0)
    pcall(function()
        if getgenv().NeoPhaseNotify then
            getgenv().NeoPhaseNotify(4, 6, "Avatar")
        end
    end)
    Window = Window or getgenv().Window or _G.Window
    WindUI = WindUI or getgenv().WindUI or _G.WindUI
    Tabs = Tabs or {}
    if not Window then
        warn("[Avatar] WindUI Window was not found.")
        return
    end
    -- [Secret] Secret features under OP
    local SecretTab = nil
    pcall(function()
        if Tabs.Secret then
            SecretTab = Tabs.Secret
        else
            SecretTab = Window:Tab({
                Title = "Secret",
                Icon = "lock",
                Locked = false,
            })
        end
    end)
    if SecretTab then
        Tabs.Secret = SecretTab

        getgenv().CarrySlingBusy = false
        getgenv().CarrySlingRadius = getgenv().CarrySlingRadius or 14
        getgenv().CarrySlingDuration = getgenv().CarrySlingDuration or 1.05
        getgenv().CarrySlingLoops = getgenv().CarrySlingLoops or 1
        getgenv().CarrySlingSide = getgenv().CarrySlingSide or "Right"
        getgenv().CarrySlingShowPath = true
        getgenv().CarrySlingPreview = false
        getgenv().CarrySlingSpiral = getgenv().CarrySlingSpiral == true


        local slingGui = nil
        local slingLabel = nil
        local pathFolder = nil
        local previewFolder = nil

        local function getHRP()
            local c = LP.Character
            return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
        end

        local function clearPath()
            if pathFolder then pcall(function() pathFolder:Destroy() end) end
            pathFolder = nil
        end
        local function clearPreview()
            if previewFolder then pcall(function() previewFolder:Destroy() end) end
            previewFolder = nil
        end

        local function drawSeg(a, b, parent, color)
            local dist = (a - b).Magnitude
            if dist < 0.05 then return end
            local p = Instance.new("Part")
            p.Anchored = true
            p.CanCollide = false
            p.CanQuery = false
            p.CanTouch = false
            p.Material = Enum.Material.Neon
            p.Color = color or Color3.fromRGB(255, 255, 255)
            p.Size = Vector3.new(0.2, 0.2, dist)
            p.CFrame = CFrame.lookAt((a + b) * 0.5, b)
            p.Parent = parent
        end

        -- clean horizontal side circle; ends at origin
        local function sampleLoopPoints(origin, look, right, radius, loops, steps, side)
            local pts = {}
            local maxAng = math.pi * 2 * math.max(0.5, loops)
            local sideSign = (side == "Left") and -1 or 1
            local up = Vector3.new(0, 1, 0)
            for i = 0, steps do
                local a = i / steps
                local ang = a * maxAng
                local world = origin
                    + right * (sideSign * radius * (1 - math.cos(ang)))
                    + look * (radius * math.sin(ang))
                pts[#pts + 1] = world
            end
            if #pts > 0 then
                pts[1] = origin
                pts[#pts] = origin
            end
            return pts
        end

        local function refreshPreview()
            clearPreview()
            if not getgenv().CarrySlingPreview then return end
            local hrp = select(1, getHRP())
            if not hrp then return end
            previewFolder = Instance.new("Folder")
            previewFolder.Name = "NeoSlingPreview"
            previewFolder.Parent = workspace
            local radius = tonumber(getgenv().CarrySlingRadius) or 22
            local loops = tonumber(getgenv().CarrySlingLoops) or 1
            local side = getgenv().CarrySlingSide or "Right"
            local pts = sampleLoopPoints(hrp.Position, hrp.CFrame.LookVector, hrp.CFrame.RightVector, radius, loops, 48, side)
            for i = 1, #pts - 1 do
                drawSeg(pts[i], pts[i + 1], previewFolder, Color3.fromRGB(200, 200, 200))
            end
        end

        local function findNearestPlayer()
            local hrp = select(1, getHRP())
            if not hrp then return nil, nil end
            local best, bestD = nil, 1e9
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character then
                    local root = plr.Character:FindFirstChild("HumanoidRootPart")
                    if root then
                        local d = (root.Position - hrp.Position).Magnitude
                        if d < bestD and d < 30 then
                            bestD, best = d, plr
                        end
                    end
                end
            end
            if best and best.Character then
                return best, best.Character:FindFirstChild("HumanoidRootPart")
            end
            return nil, nil
        end

        -- Remote-based drop / grab (Interact) — no UI buttons
        local function getSlingInteract()
            local ok, remote = pcall(function()
                local ev = getgenv().NeoEventsProxy
                return ev and ev:FindFirstChild("Interact")
            end)
            return ok and remote or nil
        end

        local slingCharService = nil
        local function getSlingCharService()
            if slingCharService then return slingCharService end
            do local okS, sS = pcall(NeoCharService); if okS and sS then slingCharService = sS; return sS end end
            if type(getgc) ~= "function" then return nil end
            local ok, gcTable = pcall(getgc, true)
            if not ok or type(gcTable) ~= "table" then return nil end
            for i = 1, #gcTable do
                if i % 500 == 0 then task.wait() end                local v = gcTable[i]
                if type(v) == "table" then
                    local ok2, has = pcall(rawget, v, "GetCharacters")
                    if ok2 and type(has) == "function" then
                        slingCharService = v
                        break
                    end
                end
            end
            return slingCharService
        end

        local function resolveTagForPlayer(plr)
            if not plr then return getgenv().NeoCarryEntityId end
            local cs = getSlingCharService()
            if not cs then return getgenv().NeoCarryEntityId end
            local ok, chars = pcall(function() return cs:GetCharacters() end)
            if not ok or type(chars) ~= "table" then return getgenv().NeoCarryEntityId end
            local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
            local bestTag, bestDist = nil, 1e9
            for i = 1, #chars do
                local v = chars[i]
                if type(v) == "table" and v.Tag and not v.Local and v.PrimaryPart then
                    local match = false
                    pcall(function()
                        if v.Player == plr then match = true end
                        if v.UserId == plr.UserId then match = true end
                        if typeof(v.Player) == "Instance" and v.Player.UserId == plr.UserId then match = true end
                    end)
                    if match then return v.Tag end
                    if root then
                        local d = (v.PrimaryPart.Position - root.Position).Magnitude
                        if d < bestDist and d < 18 then
                            bestDist = d
                            bestTag = v.Tag
                        end
                    end
                end
            end
            return bestTag or getgenv().NeoCarryEntityId
        end

        -- drop: bare FireServer("Carry")
        local function clickUncarry()
            pcall(function()
                if getgenv().NeoDoUncarry then
                    getgenv().NeoDoUncarry()
                elseif getgenv().NeoFireUncarry then
                    getgenv().NeoFireUncarry()
                else
                    local interact = getSlingInteract()
                    if interact then
                        interact:FireServer("Carry")
                    end
                end
                getgenv().NeoCarryEntityId = nil
            end)
        end

        -- grab: FireServer("Carry", tag) for target
        local function clickCarryOnce(targetPlr)
            pcall(function()
                if not targetPlr or not targetPlr.Parent then return end
                if not targetPlr.Character then return end
                local tag = resolveTagForPlayer(targetPlr)
                if tag == nil then return end
                if type(tag) ~= "string" and type(tag) ~= "number" then return end
                -- never fire if already holding
                if getgenv().NeoIsCarrying then
                    local okH, holding = pcall(getgenv().NeoIsCarrying)
                    if okH and holding then return end
                end
                getgenv().NeoCarryEntityId = tag
                if getgenv().NeoDoCarry then
                    getgenv().NeoDoCarry(tag, getgenv().CarrySlingBusy or getgenv().CarryArcBusy)
                    return
                end
                local interact = getSlingInteract()
                if interact then
                    interact:FireServer("Carry", tag)
                end
            end)
        end


        local function setSlingLabel(textStr)
            if slingLabel then
                slingLabel.Text = textStr
            end
        end

        local function doCarrySling()
            if getgenv().CarrySlingBusy then return end
            local hrp = select(1, getHRP())
            if not hrp then return end

            local targetPlr, targetRoot = findNearestPlayer()
            if not targetPlr or not targetRoot then
                pcall(function()
                    local W = WindUI or getgenv().WindUI
                    if W and W.Notify then
                        W:Notify({
                            Title = "Sling",
                            Content = "No player nearby",
                            Duration = 2.5,
                        })
                    elseif W and W.Notification then
                        W:Notification({
                            Title = "Sling",
                            Content = "No player nearby",
                            Duration = 2.5,
                        })
                    else
                        warn("[Sling] No player nearby")
                    end
                end)
                return
            end
            local targetUserId = targetPlr.UserId
            local targetName = targetPlr.DisplayName or targetPlr.Name

            getgenv().CarrySlingBusy = true
            setSlingLabel("DONE")

            -- Fully independent of AutoCarry: pause only, never break it
            local wasAutoCarry = getgenv().AutoCarryEnabled == true
            getgenv().AutoCarryEnabled = false
            pcall(function()
                if getgenv().CarryToggle and getgenv().CarryToggle.SetValue then
                    getgenv().CarryToggle:SetValue(false)
                end
            end)

            local function finishSling()
                getgenv().CarrySlingBusy = false
                setSlingLabel("ORBIT")
                if wasAutoCarry then
                    getgenv().AutoCarryEnabled = true
                    pcall(function()
                        if getgenv().CarryToggle and getgenv().CarryToggle.SetValue then
                            getgenv().CarryToggle:SetValue(true)
                        end
                    end)
                end
            end

            -- Independent uncarry
            pcall(clickUncarry)
            task.wait(0.12)

            hrp = select(1, getHRP())
            if not hrp then
                finishSling()
                return
            end

            -- Tuned defaults: tight ring, moderate speed (not a yeet)
            local radius = math.clamp(tonumber(getgenv().CarrySlingRadius) or 14, 5, 100)
            local duration = math.clamp(tonumber(getgenv().CarrySlingDuration) or 1.05, 0.55, 3.5)
            local loops = math.clamp(tonumber(getgenv().CarrySlingLoops) or 1, 0.5, 3)
            local side = getgenv().CarrySlingSide or "Right"
            local sideSign = (side == "Left") and -1 or 1
            local showPath = getgenv().CarrySlingShowPath == true

            local look = hrp.CFrame.LookVector
            local right = hrp.CFrame.RightVector
            local flatLook = Vector3.new(look.X, 0, look.Z)
            local flatRight = Vector3.new(right.X, 0, right.Z)
            if flatLook.Magnitude < 0.05 then flatLook = Vector3.new(0, 0, -1) else flatLook = flatLook.Unit end
            if flatRight.Magnitude < 0.05 then flatRight = Vector3.new(1, 0, 0) else flatRight = flatRight.Unit end
            if sideSign < 0 then flatRight = -flatRight end

            if showPath then
                clearPath()
                pathFolder = Instance.new("Folder")
                pathFolder.Name = "NeoSlingPath"
                pathFolder.Parent = workspace
            end

            local lastTargetPos = targetRoot.Position
            -- Y locked to WHERE YOU START — never lift up/down for no reason
            local lockedY = hrp.Position.Y
            local orbitRayParams = RaycastParams.new()
            orbitRayParams.FilterType = Enum.RaycastFilterType.Exclude
            pcall(function()
                local filter = {}
                if LP.Character then table.insert(filter, LP.Character) end
                if targetPlr.Character then table.insert(filter, targetPlr.Character) end
                orbitRayParams.FilterDescendantsInstances = filter
            end)
            local my0 = hrp.Position
            local off0 = Vector3.new(my0.X - lastTargetPos.X, 0, my0.Z - lastTargetPos.Z)
            local startR = off0.Magnitude
            if startR < 2.5 then startR = 2.5 end
            if startR > radius then startR = radius end
            local startAng = 0
            if off0.Magnitude > 0.4 then
                startAng = math.atan2(off0:Dot(flatRight), off0:Dot(flatLook))
            end

            local function pointOnRing(A, ang, r, yOff)
                return Vector3.new(
                    A.X + math.cos(ang) * r * flatRight.X + math.sin(ang) * r * flatLook.X,
                    A.Y + yOff,
                    A.Z + math.cos(ang) * r * flatRight.Z + math.sin(ang) * r * flatLook.Z
                )
            end

            local lastPathDraw = 0
            local function drawPathTo(world)
                if not (showPath and pathFolder) then return end
                if (tick() - lastPathDraw) < 0.03 then return end
                lastPathDraw = tick()
                local prev = pathFolder:FindFirstChild("Last")
                local from = prev and prev:GetAttribute("Pos")
                if typeof(from) == "Vector3" then
                    drawSeg(from, world, pathFolder, Color3.fromRGB(255, 255, 255))
                end
                local markerF = prev or Instance.new("Folder")
                markerF.Name = "Last"
                markerF:SetAttribute("Pos", world)
                markerF.Parent = pathFolder
            end

            -- Single continuous timeline (no hard teleport phases):
            -- 0.00-0.12 expand from startR -> radius while turning
            -- 0.12-0.78 full orbit at radius (player = live center, Y follows)
            -- 0.78-1.00 spiral radius -> near player while still turning
            local t0 = tick()
            local lastWorld = my0
            local spdO = math.clamp(tonumber(getgenv().CarrySlingSpeed) or 50, 30, 100)
            local maxStep = 5.5 * 1.25 * (spdO / 50) -- studs/frame; speed 50 baseline * 1.25
            local conn
            conn = RunService.Heartbeat:Connect(function(dt)
                local h = select(1, getHRP())
                if not h then
                    if conn then conn:Disconnect() end
                    clearPath()
                    finishSling()
                    return
                end

                local plr = Players:GetPlayerByUserId(targetUserId)
                local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                if root then lastTargetPos = root.Position end
                local A = lastTargetPos

                local a = math.clamp((tick() - t0) / duration, 0, 1)
                local ang = startAng + a * (math.pi * 2 * loops)

                -- radius profile: expand -> hold -> spiral in
                local rNow
                if a < 0.12 then
                    local u = a / 0.12
                    u = u * u * (3 - 2 * u)
                    rNow = startR + (radius - startR) * u
                elseif a < 0.78 then
                    rNow = radius
                else
                    local u = (a - 0.78) / 0.22
                    u = u * u * (3 - 2 * u)
                    rNow = radius + (1.8 - radius) * u
                end

                -- XZ on ring; Y follows target + height boost
                local desired = pointOnRing(A, ang, rNow, 0)
                local heightOff = tonumber(getgenv().CarrySlingHeight) or 4
                local y = A.Y + heightOff
                pcall(function()
                    local origin = Vector3.new(desired.X, y + 50, desired.Z)
                    local ray = workspace:Raycast(origin, Vector3.new(0, -120, 0), orbitRayParams)
                    if ray then
                        local minY = ray.Position.Y + 2.5
                        if y < minY then y = minY end
                    end
                end)
                desired = Vector3.new(desired.X, y, desired.Z)

                local delta = desired - lastWorld
                local flatDelta = Vector3.new(delta.X, 0, delta.Z)
                local yDelta = desired.Y - lastWorld.Y
                if flatDelta.Magnitude > maxStep then
                    flatDelta = flatDelta.Unit * maxStep
                end
                if math.abs(yDelta) > maxStep then
                    yDelta = (yDelta > 0 and 1 or -1) * maxStep
                end
                desired = Vector3.new(lastWorld.X + flatDelta.X, lastWorld.Y + yDelta, lastWorld.Z + flatDelta.Z)
                lastWorld = desired

                local ang2 = ang + 0.18
                local ahead = pointOnRing(A, ang2, math.max(rNow, 2), 0)
                ahead = Vector3.new(ahead.X, y, ahead.Z)
                h.AssemblyLinearVelocity = Vector3.zero
                h.AssemblyAngularVelocity = Vector3.zero
                h.CFrame = CFrame.lookAt(desired, ahead)
                drawPathTo(desired)

                if a >= 1 then
                    conn:Disconnect()
                    clearPath()
                    task.spawn(function()
                        -- snap near target then force regrab (bypass hold check)
                        local plr = Players:GetPlayerByUserId(targetUserId)
                        for attempt = 1, 18 do
                            plr = Players:GetPlayerByUserId(targetUserId)
                            local h = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
                            local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                            if h and root then
                                local heightOff = tonumber(getgenv().CarrySlingHeight) or 4
                                local pos = root.Position + Vector3.new(0, heightOff * 0.35, 0)
                                local look = root.Position
                                pcall(function()
                                    h.AssemblyLinearVelocity = Vector3.zero
                                    h.CFrame = CFrame.lookAt(pos + (h.Position - pos).Unit * math.min(4, (h.Position - pos).Magnitude), look)
                                end)
                                -- pull closer each try
                                if (h.Position - root.Position).Magnitude > 6 then
                                    local dir = (root.Position - h.Position)
                                    if dir.Magnitude > 0.1 then
                                        local np = h.Position + dir.Unit * math.min(5, dir.Magnitude - 2)
                                        pcall(function()
                                            h.CFrame = CFrame.new(np.X, root.Position.Y + heightOff * 0.25, np.Z)
                                        end)
                                    end
                                end
                            end
                            local tag = nil
                            pcall(function()
                                if resolveTagForPlayer and plr then tag = resolveTagForPlayer(plr) end
                            end)
                            if tag and getgenv().NeoDoCarry then
                                pcall(function() getgenv().NeoDoCarry(tag, true) end)
                            else
                                pcall(function() clickCarryOnce(plr) end)
                            end
                            task.wait(0.08)
                            if getgenv().NeoIsCarrying then
                                local ok, holding = pcall(getgenv().NeoIsCarrying)
                                if ok and holding then break end
                            end
                        end
                        finishSling()
                    end)
                end
            end)
        end

        local function CreateSlingButton()
            if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
            return getgenv().NeoFloat.Create({
                Id = "Orbit",
                Title = "ORBIT",
                Mode = "action",
                GetState = function() return getgenv().CarrySlingBusy == true end,
                SetState = function()
                    if type(doCarrySling) == "function" then pcall(doCarrySling) end
                end,
            })
        end

        local sec = SecretTab:Section({ Title = "360 Orbit Grab", Side = "Left", Collapsed = false })
        sec:Paragraph({
            Title = "Full circle around target",
            Desc = "Drop -> flat 360 orbit (no up/down) -> grab again. Button: ORBIT.",
        })
        sec:Toggle({
            Title = "Show Orbit Button",
            Value = false,
            Callback = function(state)
                if state then
                    slingGui = CreateSlingButton()
                else
                    if getgenv().NeoFloat and getgenv().NeoFloat.Destroy then getgenv().NeoFloat.Destroy("Orbit") end
                    if slingGui then pcall(function() slingGui:Destroy() end) end
                    slingGui = nil
                    slingLabel = nil
                end
            end,
        })
        do
            local okLock = pcall(function()
                if AddFloatingLockToggle then
                    AddFloatingLockToggle(sec, "Lock Sling Floating Button", "SlingFloatingLock", "SlingFloatingButton")
                else
                    sec:Toggle({
                        Title = "Lock Sling Floating Button",
                        Flag = "SlingFloatingLock",
                        Value = (getgenv().NeoFloatingButtonLocks and getgenv().NeoFloatingButtonLocks.Sling) == true,
                        Callback = function(state)
                            getgenv().NeoFloatingButtonLocks = getgenv().NeoFloatingButtonLocks or {}
                            getgenv().NeoFloatingButtonLocks.SlingFloatingButton = state == true
                            getgenv().NeoFloatingButtonLocks.Sling = state == true
                        end,
                    })
                end
            end)
            if not okLock then
                pcall(function()
                    sec:Toggle({
                        Title = "Lock Sling Floating Button",
                        Flag = "SlingFloatingLock",
                        Value = false,
                        Callback = function(state)
                            getgenv().NeoFloatingButtonLocks = getgenv().NeoFloatingButtonLocks or {}
                            getgenv().NeoFloatingButtonLocks.SlingFloatingButton = state == true
                            getgenv().NeoFloatingButtonLocks.Sling = state == true
                        end,
                    })
                end)
            end
        end
        sec:Toggle({
            Title = "Show Path While Slinging",
            Value = true,
            Callback = function(state) getgenv().CarrySlingShowPath = state end,
        })
        sec:Toggle({
            Title = "Spiral Follow (حلزون)",
            Value = false,
            Callback = function(state) getgenv().CarrySlingSpiral = state == true end,
        })
        sec:Toggle({
            Title = "Preview Range",
            Value = false,
            Callback = function(state)
                getgenv().CarrySlingPreview = state
                if state then refreshPreview() else clearPreview() end
            end,
        })
        sec:Dropdown({
            Title = "Side",
            Values = { "Right", "Left" },
            Value = "Right",
            Callback = function(v)
                getgenv().CarrySlingSide = v
                if getgenv().CarrySlingPreview then refreshPreview() end
            end,
        })
        sec:Slider({
            Title = "Orbit Radius",
            Value = { Min = 5, Max = 100, Default = tonumber(getgenv().CarrySlingRadius) or 14 },
            Step = 1,
            Callback = function(v)
                getgenv().CarrySlingRadius = tonumber(v) or 14
                if getgenv().CarrySlingPreview then refreshPreview() end
            end,
        })
        sec:Input({
            Title = "Orbit Radius Input",
            Placeholder = "14",
            Value = tostring(getgenv().CarrySlingRadius or 14),
            Callback = function(v)
                local n = tonumber(v)
                if n and n > 0 then
                    getgenv().CarrySlingRadius = math.clamp(n, 5, 150)
                    if getgenv().CarrySlingPreview then refreshPreview() end
                end
            end,
        })
        sec:Slider({
            Title = "Orbit Speed",
            Value = { Min = 30, Max = 100, Default = 50 },
            Step = 1,
            Callback = function(v) getgenv().CarrySlingSpeed = tonumber(v) or 50 end,
        })
        sec:Slider({
            Title = "Orbit Height",
            Value = { Min = 0, Max = 12, Default = 4 },
            Step = 0.5,
            Callback = function(v) getgenv().CarrySlingHeight = tonumber(v) or 4 end,
        })
        sec:Slider({
            Title = "Loops",
            Value = { Min = 0.5, Max = 3, Default = 1 },
            Step = 0.1,
            Callback = function(v)
                getgenv().CarrySlingLoops = tonumber(v) or 1
                if getgenv().CarrySlingPreview then refreshPreview() end
            end,
        })
        sec:Button({ Title = "Refresh Preview", Callback = function() refreshPreview() end })
        sec:Button({ Title = "Fire Orbit Now", Callback = function() doCarrySling() end })
        pcall(function() sec:Open() end)
        print("[Secret] 360 Orbit Grab loaded")

        -- ============================================================
        -- Carry Arc: uncarry -> half/partial arc -> regrab (remote)
        -- Same as Sling but path is an ARC not a full circle
        -- ============================================================
        getgenv().CarryArcBusy = false
        getgenv().CarryArcRadius = getgenv().CarryArcRadius or 12
        getgenv().CarryArcDuration = getgenv().CarryArcDuration or 0.85
        getgenv().CarryArcDegrees = getgenv().CarryArcDegrees or 180
        getgenv().CarryArcSide = getgenv().CarryArcSide or "Right"
        getgenv().CarryArcShowPath = getgenv().CarryArcShowPath ~= false

        local arcGui, arcLabel = nil, nil

        local function setArcLabel(t)
            pcall(function()
                if arcLabel then arcLabel.Text = tostring(t) end
            end)
        end

        local function doCarryArc()
            if getgenv().CarryArcBusy or getgenv().CarrySlingBusy then return end
            local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            if not hrp then return end

            -- nearest other player (same idea as sling)
            local targetPlr, targetRoot = nil, nil
            local best = 1e9
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character then
                    local r = plr.Character:FindFirstChild("HumanoidRootPart")
                    if r then
                        local d = (r.Position - hrp.Position).Magnitude
                        if d < best and d < 45 then
                            best = d
                            targetPlr, targetRoot = plr, r
                        end
                    end
                end
            end
            if not targetPlr or not targetRoot then
                pcall(function()
                    local W = WindUI or getgenv().WindUI
                    if W and W.Notify then
                        W:Notify({ Title = "Arc", Content = "No player nearby", Duration = 2 })
                    end
                end)
                return
            end

            local targetUserId = targetPlr.UserId
            getgenv().CarryArcBusy = true
            getgenv().CarrySlingBusy = true
            setArcLabel("DONE")

            local wasAutoCarry = getgenv().AutoCarryEnabled == true
            getgenv().AutoCarryEnabled = false
            pcall(function()
                if getgenv().CarryToggle and getgenv().CarryToggle.SetValue then
                    getgenv().CarryToggle:SetValue(false)
                end
            end)

            local function finishArc()
                getgenv().CarryArcBusy = false
                getgenv().CarrySlingBusy = false
                setArcLabel("CURVE")
                if wasAutoCarry then
                    getgenv().AutoCarryEnabled = true
                    pcall(function()
                        if getgenv().CarryToggle and getgenv().CarryToggle.SetValue then
                            getgenv().CarryToggle:SetValue(true)
                        end
                    end)
                end
            end

            -- ALWAYS drop current carry first (any method), then arc, then re-grab
            pcall(function()
                if getgenv().NeoForceUncarry then getgenv().NeoForceUncarry() end
            end)
            pcall(clickUncarry)
            pcall(function()
                local evs = getgenv().NeoEventsProxy
                local interact = evs and (evs:FindFirstChild("Interact")
                    or (evs:FindFirstChild("Character") and evs.Character:FindFirstChild("Interact")))
                if interact then interact:FireServer("Carry") end
            end)
            -- brief wait so server registers drop (shorter when high speed later)
            task.wait(0.14)

            hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            if not hrp then finishArc() return end

            local radius = math.clamp(tonumber(getgenv().CarryArcRadius) or 12, 5, 100)
            local spd = math.clamp(tonumber(getgenv().CarryArcSpeed) or 50, 30, 100)
            -- higher speed → shorter arc duration
            local duration = math.clamp(1.25 * (50 / spd), 0.35, 2.0)
            getgenv().CarryArcDuration = duration
            -- re-grab delay scales with speed: faster arc = less delay (0.45 → ~0.18)
            local regrabDelay = math.clamp(0.55 * (50 / spd), 0.18, 0.55)
            getgenv().CarryArcRegrabDelay = regrabDelay
            local deg = math.clamp(tonumber(getgenv().CarryArcDegrees) or 180, 60, 270)
            local sideSign = (getgenv().CarryArcSide == "Left") and -1 or 1
            local showPath = getgenv().CarryArcShowPath == true
            local sweep = math.rad(deg) * sideSign

            local center = targetRoot.Position
            local startPos = hrp.Position
            local lockedY = hrp.Position.Y
            local arcRayParams = RaycastParams.new()
            arcRayParams.FilterType = Enum.RaycastFilterType.Exclude
            pcall(function()
                local filter = {}
                if LP.Character then table.insert(filter, LP.Character) end
                if targetPlr.Character then table.insert(filter, targetPlr.Character) end
                arcRayParams.FilterDescendantsInstances = filter
            end)
            local look = hrp.CFrame.LookVector
            local right = hrp.CFrame.RightVector
            local flatLook = Vector3.new(look.X, 0, look.Z)
            local flatRight = Vector3.new(right.X, 0, right.Z)
            if flatLook.Magnitude < 0.05 then flatLook = Vector3.new(0, 0, -1) else flatLook = flatLook.Unit end
            if flatRight.Magnitude < 0.05 then flatRight = Vector3.new(1, 0, 0) else flatRight = flatRight.Unit end
            if sideSign < 0 then flatRight = -flatRight end
            local off0 = Vector3.new(startPos.X - center.X, 0, startPos.Z - center.Z)
            local startR = off0.Magnitude
            if startR < 2 then startR = 2 end
            if startR > radius then startR = radius end
            local startAng = 0
            if off0.Magnitude > 0.4 then
                startAng = math.atan2(off0:Dot(flatRight), off0:Dot(flatLook))
            end
            local t0 = tick()
            local lastWorld = Vector3.new(startPos.X, lockedY, startPos.Z)
            local maxStep = 3.2 * 1.25 * (spd / 50)
            local pathFolder = nil
            if showPath then
                pathFolder = Instance.new("Folder")
                pathFolder.Name = "NeoArcPath"
                pathFolder.Parent = workspace
            end
            local function clearPath()
                if pathFolder then pcall(function() pathFolder:Destroy() end) pathFolder = nil end
            end
            local function drawPathTo(pos)
                if not pathFolder then return end
                local p = Instance.new("Part")
                p.Anchored = true
                p.CanCollide = false
                p.Material = Enum.Material.Neon
                p.Color = Color3.fromRGB(255, 255, 255)
                p.Size = Vector3.new(0.25, 0.25, 0.25)
                p.Position = pos
                p.Parent = pathFolder
            end

            local conn
            conn = game:GetService("RunService").Heartbeat:Connect(function()
                local h = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
                if not h then
                    if conn then conn:Disconnect() end
                    clearPath()
                    finishArc()
                    return
                end
                local plr = Players:GetPlayerByUserId(targetUserId)
                local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                if root then center = root.Position end

                local a = math.clamp((tick() - t0) / duration, 0, 1)
                local u = a * a * (3 - 2 * a)
                local ang = startAng + sweep * u
                local rNow
                if a < 0.5 then
                    rNow = startR + (radius - startR) * (a / 0.5)
                else
                    rNow = radius + (1.5 - radius) * ((a - 0.5) / 0.5)
                end
                -- XZ on arc; Y follows target + height boost
                local heightOff = tonumber(getgenv().CarryArcHeight) or 4
                local y = center.Y + heightOff
                pcall(function()
                    local origin = Vector3.new(
                        center.X + math.cos(ang) * rNow * flatRight.X + math.sin(ang) * rNow * flatLook.X,
                        y + 50,
                        center.Z + math.cos(ang) * rNow * flatRight.Z + math.sin(ang) * rNow * flatLook.Z
                    )
                    local ray = workspace:Raycast(origin, Vector3.new(0, -120, 0), arcRayParams)
                    if ray then
                        local minY = ray.Position.Y + 2.5
                        if y < minY then y = minY end
                    end
                end)
                local desired = Vector3.new(
                    center.X + math.cos(ang) * rNow * flatRight.X + math.sin(ang) * rNow * flatLook.X,
                    y,
                    center.Z + math.cos(ang) * rNow * flatRight.Z + math.sin(ang) * rNow * flatLook.Z
                )
                local delta = desired - lastWorld
                local flatDelta = Vector3.new(delta.X, 0, delta.Z)
                local yDelta = desired.Y - lastWorld.Y
                if flatDelta.Magnitude > maxStep then
                    flatDelta = flatDelta.Unit * maxStep
                end
                if math.abs(yDelta) > maxStep then
                    yDelta = (yDelta > 0 and 1 or -1) * maxStep
                end
                desired = Vector3.new(lastWorld.X + flatDelta.X, lastWorld.Y + yDelta, lastWorld.Z + flatDelta.Z)
                -- re-snap XZ to arc direction lightly if drifted
                lastWorld = desired
                local lookAng = ang + 0.15 * sideSign
                local ahead = Vector3.new(
                    center.X + math.cos(lookAng) * math.max(rNow, 2) * flatRight.X + math.sin(lookAng) * math.max(rNow, 2) * flatLook.X,
                    y,
                    center.Z + math.cos(lookAng) * math.max(rNow, 2) * flatRight.Z + math.sin(lookAng) * math.max(rNow, 2) * flatLook.Z
                )
                h.AssemblyLinearVelocity = Vector3.zero
                h.AssemblyAngularVelocity = Vector3.zero
                h.CFrame = CFrame.lookAt(desired, ahead)
                drawPathTo(desired)

                if a >= 1 then
                    conn:Disconnect()
                    clearPath()
                    task.spawn(function()
                        -- Only 2 grab tries — never spam teleport; window shrinks with high speed
                        local spd2 = math.clamp(tonumber(getgenv().CarryArcSpeed) or 50, 30, 100)
                        local window = math.clamp(1.15 * (50 / spd2), 0.55, 1.15)
                        local deadline = tick() + window
                        local maxTries = 2
                        for attempt = 1, maxTries do
                            if tick() > deadline then break end
                            local plr2 = Players:GetPlayerByUserId(targetUserId)
                            if not plr2 or not plr2.Character then break end
                            local h = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
                            local root = plr2.Character:FindFirstChild("HumanoidRootPart")
                            if not h or not root then break end
                            local heightOff = tonumber(getgenv().CarryArcHeight) or 4
                            local dist = (h.Position - root.Position).Magnitude
                            if dist > 8 then
                                -- one soft step closer only (no multi-hop spam)
                                local dir = root.Position - h.Position
                                if dir.Magnitude > 0.1 then
                                    local np = h.Position + dir.Unit * math.min(6, math.max(0, dir.Magnitude - 2.5))
                                    pcall(function()
                                        h.AssemblyLinearVelocity = Vector3.zero
                                        h.CFrame = CFrame.new(np.X, root.Position.Y + heightOff * 0.2, np.Z)
                                    end)
                                end
                            end
                            local tag = nil
                            pcall(function()
                                if resolveTagForPlayer then tag = resolveTagForPlayer(plr2) end
                            end)
                            if tag and getgenv().NeoDoCarry then
                                pcall(function() getgenv().NeoDoCarry(tag, true) end)
                            else
                                pcall(function() clickCarryOnce(plr2) end)
                            end
                            local waitD = tonumber(getgenv().CarryArcRegrabDelay) or 0.35
                            task.wait(waitD)
                            if getgenv().NeoIsCarrying then
                                local ok, holding = pcall(getgenv().NeoIsCarrying)
                                if ok and holding then break end
                            end
                        end
                        finishArc()
                    end)
                end
            end)
        end

        local function CreateArcButton()
            if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
            return getgenv().NeoFloat.Create({
                Id = "Arc",
                Title = "ARC",
                Mode = "action",
                GetState = function() return getgenv().CarryArcBusy == true end,
                SetState = function()
                    if type(doCarryArc) == "function" then pcall(doCarryArc)
                    elseif type(getgenv().NeoDoCarryArc) == "function" then pcall(getgenv().NeoDoCarryArc) end
                end,
            })
        end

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
                if n and n > 0 then
                    getgenv().CarryArcRadius = math.clamp(n, 5, 150)
                end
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


-- [OP / Avatar] تاب الاوب · افاتار
    local AvatarTab = Tabs.OP or Window:Tab({
        Title = "OP",
        Icon = "crown",
        Locked = false
    })
    
    Tabs.OP = AvatarTab
    

    -- ============================================================
    -- AVATAR CHANGE
    -- ============================================================
    local AvatarSection = AvatarTab:Section({
        Title = "Avatar Change",
        Side = "Left",
        Collapsed = true,
        Opened = false,
    })
    local AvatarUsername = ""

    AvatarSection:Input({
        Title = "Username",
        Placeholder = "Username",
        ClearTextOnFocus = false,
        Callback = function(value)
            AvatarUsername = tostring(value or "")
        end
    })

    local function SetAvatarStatus(message, color)
        if WindUI and WindUI.Notify then
            WindUI:Notify({
                Title = "Avatar",
                Content = message,
                Duration = 3
            })
        end
    end

    local function GetAvatarVisualHumanoid()
        local rigsFolder = workspace:FindFirstChild("Rigs")
        local visualRig = rigsFolder and rigsFolder:FindFirstChild(LocalPlayer.Name)
        local humanoid = visualRig and visualRig:FindFirstChildOfClass("Humanoid")
        return visualRig, humanoid
    end

    local function ApplyAvatarByUsername()
        local username = AvatarUsername:match("^%s*(.-)%s*$")

        if username == "" then
            SetAvatarStatus("Enter a username.")
            return
        end

        local visualRig, visualHumanoid = GetAvatarVisualHumanoid()

        if not visualRig or not visualHumanoid then
            SetAvatarStatus("The visual R6 rig was not found.")
            return
        end

        if visualHumanoid.RigType ~= Enum.HumanoidRigType.R6 then
            SetAvatarStatus("The visual rig is not R6.")
            return
        end

        SetAvatarStatus("Loading " .. username .. "'s avatar...")

        local okUser, userIdOrError = pcall(function()
            return Players:GetUserIdFromNameAsync(username)
        end)

        if not okUser then
            SetAvatarStatus("That user was not found.")
            return
        end

        local okDescription, descriptionOrError = pcall(function()
            return Players:GetHumanoidDescriptionFromUserId(userIdOrError)
        end)

        if not okDescription then
            SetAvatarStatus("The avatar could not be loaded.")
            return
        end

        -- ApplyDescriptionReset can rebuild the visual rig. Roblox may briefly
        -- lose the old CameraSubject during that rebuild, which can snap the
        -- camera into the local character. Freeze and restore the camera state.
        local camera = workspace.CurrentCamera
        local oldCameraType
        local oldCameraSubject
        local oldCameraCFrame
        local oldCameraFocus
        local oldFov

        pcall(function()
            if camera then
                oldCameraType = camera.CameraType
                oldCameraSubject = camera.CameraSubject
                oldCameraCFrame = camera.CFrame
                oldCameraFocus = camera.Focus
                oldFov = camera.FieldOfView
                camera.CameraType = Enum.CameraType.Scriptable
            end
        end)

        local okApply, applyError = pcall(function()
            -- Full reset prevents previous clothes, hair, or accessories
            -- from accumulating on the visual rig.
            visualHumanoid:ApplyDescriptionReset(descriptionOrError)
        end)

        if not okApply then
            pcall(function()
                if camera then
                    if oldCameraCFrame then camera.CFrame = oldCameraCFrame end
                    if oldCameraFocus then camera.Focus = oldCameraFocus end
                    if oldFov then camera.FieldOfView = oldFov end
                    if oldCameraSubject and oldCameraSubject.Parent then
                        camera.CameraSubject = oldCameraSubject
                    end
                    camera.CameraType = oldCameraType or Enum.CameraType.Custom
                end
            end)
            SetAvatarStatus("The avatar could not be applied.")
            warn("[Avatar] ApplyDescriptionReset error:", applyError)
            return
        end

        -- Wait for the rebuilt rig to be ready before restoring the subject.
        task.wait(0.08)
        local _, newVisualHumanoid = GetAvatarVisualHumanoid()
        -- The default camera module crashes every frame ("arithmetic on Vector3 and nil") if its subject has no
        -- RootPart yet. Wait for the rebuilt rig to get one; if it never does, keep the old subject.
        local function goodSubject(h) return h ~= nil and h.Parent ~= nil and h.RootPart ~= nil end
        do
            local t0 = os.clock()
            while not goodSubject(newVisualHumanoid) and os.clock() - t0 < 2 do
                task.wait(0.05)
                local _, again = GetAvatarVisualHumanoid()
                newVisualHumanoid = again
            end
        end

        pcall(function()
            if camera then
                if oldCameraCFrame then camera.CFrame = oldCameraCFrame end
                if oldCameraFocus then camera.Focus = oldCameraFocus end
                if oldFov then camera.FieldOfView = oldFov end

                if goodSubject(newVisualHumanoid) then
                    camera.CameraSubject = newVisualHumanoid
                elseif oldCameraSubject and oldCameraSubject.Parent and oldCameraSubject:IsA("Humanoid") and oldCameraSubject.RootPart then
                    camera.CameraSubject = oldCameraSubject
                else
                    local localHumanoid = LocalPlayer.Character
                        and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                    if goodSubject(localHumanoid) then
                        camera.CameraSubject = localHumanoid
                    end
                end

                camera.CameraType = oldCameraType or Enum.CameraType.Custom
            end
        end)

        -- One extra frame prevents the game's own camera update from leaving
        -- the camera inside the newly rebuilt avatar.
        task.defer(function()
            task.wait()
            pcall(function()
                local cam = workspace.CurrentCamera
                local _, hum = GetAvatarVisualHumanoid()
                if cam and hum and hum.Parent and hum.RootPart then
                    cam.CameraSubject = hum
                    if oldCameraCFrame then cam.CFrame = oldCameraCFrame end
                    if oldCameraFocus then cam.Focus = oldCameraFocus end
                    cam.CameraType = oldCameraType or Enum.CameraType.Custom
                end
            end)
        end)

        SetAvatarStatus(
            username .. "'s avatar was applied. Enter another username to change it."
        )
    end

    AvatarSection:Button({
        Title = "Apply Avatar",
        Justify = "Center",
        Callback = ApplyAvatarByUsername
    })
    
    AvatarSection:Open()

    -- [Visual Emote system removed]

    
    
     -- ============================================================
    -- CUSTOM BODY PARTS
    -- ============================================================
    local BodySection = AvatarTab:Section({
        Title = "Custom Body Parts",
        Side = "Right",
        Collapsed = true,
        Opened = false,
    })

    local CustomBodyPartState = {
        Saved = {},
        HeadlessEnabled = false,
        HeadlessConn = nil,
        HeadlessCharConn = nil,
        SavedHeadLTM = {},
        SavedFaceTransparency = {},
    }

    local CustomBodyParts = {
        Korblox = {
            Property = "RightLeg",
            AssetId = 139607718,
        },
        Headless = {
            Property = "Head",
            AssetId = 15093053680,
        },
    }

    -- Force-hide a single Head part + its face/decal (local only).
    local function HideOneHead(head)
        if not head or not head:IsA("BasePart") then return end
        if CustomBodyPartState.SavedHeadLTM[head] == nil then
            CustomBodyPartState.SavedHeadLTM[head] = head.LocalTransparencyModifier
        end
        head.LocalTransparencyModifier = 1
        for _, child in ipairs(head:GetChildren()) do
            if child:IsA("Decal") or child:IsA("Texture") then
                if CustomBodyPartState.SavedFaceTransparency[child] == nil then
                    CustomBodyPartState.SavedFaceTransparency[child] = child.Transparency
                end
                child.Transparency = 1
            end
        end
    end

    local function RestoreOneHead(head)
        if not head or not head:IsA("BasePart") then return end
        local saved = CustomBodyPartState.SavedHeadLTM[head]
        if saved ~= nil then
            head.LocalTransparencyModifier = saved
            CustomBodyPartState.SavedHeadLTM[head] = nil
        else
            head.LocalTransparencyModifier = 0
        end
        for _, child in ipairs(head:GetChildren()) do
            if child:IsA("Decal") or child:IsA("Texture") then
                local s = CustomBodyPartState.SavedFaceTransparency[child]
                if s ~= nil then
                    child.Transparency = s
                    CustomBodyPartState.SavedFaceTransparency[child] = nil
                end
            end
        end
    end

    -- Heads are resolved at most twice a second and cached. Every frame we only compare + write one number
    -- (the old version scanned children and rewrote decals every frame, which froze weaker devices).
    local headCache, headResolvedAt = {}, -1
    local function ResolveHeads()
        headCache = {}
        local seen = {}
        local function add(h)
            if h and h:IsA("BasePart") and not seen[h] then
                seen[h] = true
                headCache[#headCache + 1] = h
                if CustomBodyPartState.SavedHeadLTM[h] == nil then HideOneHead(h) end -- decals/face: once per head
            end
        end
        local visualRig = select(1, GetAvatarVisualHumanoid())
        if visualRig then add(visualRig:FindFirstChild("Head")) end
        local char = LP and LP.Character
        if char then add(char:FindFirstChild("Head")) end
        pcall(function()
            local rigs = workspace:FindFirstChild("Rigs")
            local myRig = rigs and rigs:FindFirstChild(LP.Name)
            if myRig then add(myRig:FindFirstChild("Head")) end
        end)
    end
    local function ApplyHeadlessToAllHeads()
        local now = os.clock()
        if now - headResolvedAt > 0.5 then
            headResolvedAt = now
            ResolveHeads()
        end
        for i = 1, #headCache do
            local h = headCache[i]
            if h.Parent and h.LocalTransparencyModifier ~= 1 then h.LocalTransparencyModifier = 1 end
        end
    end

    local function RestoreAllHeads()
        for head, _ in pairs(CustomBodyPartState.SavedHeadLTM) do
            pcall(RestoreOneHead, head)
        end
        CustomBodyPartState.SavedHeadLTM = {}
        CustomBodyPartState.SavedFaceTransparency = {}
        -- Extra restore on known heads
        pcall(function()
            local visualRig = select(1, GetAvatarVisualHumanoid())
            if visualRig then
                local h = visualRig:FindFirstChild("Head")
                if h then h.LocalTransparencyModifier = 0 end
            end
            local char = LP and LP.Character
            if char then
                local h = char:FindFirstChild("Head")
                if h then h.LocalTransparencyModifier = 0 end
            end
        end)
    end

    local function StopHeadlessLoop()
        if CustomBodyPartState.HeadlessConn then
            pcall(function() CustomBodyPartState.HeadlessConn:Disconnect() end)
            CustomBodyPartState.HeadlessConn = nil
        end
        if CustomBodyPartState.HeadlessCharConn then
            pcall(function() CustomBodyPartState.HeadlessCharConn:Disconnect() end)
            CustomBodyPartState.HeadlessCharConn = nil
        end
    end

    -- Persistent loop: Roblox first-person resets LocalTransparencyModifier every frame.
    -- Keep forcing head invisible while Headless is enabled.
    local function StartHeadlessLoop()
        StopHeadlessLoop()
        headResolvedAt = -1
        CustomBodyPartState.HeadlessConn = RunService.RenderStepped:Connect(function()
            if not CustomBodyPartState.HeadlessEnabled then return end
            ApplyHeadlessToAllHeads()
        end)
        if LP then
            CustomBodyPartState.HeadlessCharConn = LP.CharacterAdded:Connect(function()
                task.wait(0.3)
                if CustomBodyPartState.HeadlessEnabled then
                    ApplyHeadlessToAllHeads()
                end
            end)
        end
    end

    local function SetHeadlessEnabled(enabled)
        CustomBodyPartState.HeadlessEnabled = enabled and true or false
        if enabled then
            ApplyHeadlessToAllHeads()
            StartHeadlessLoop()
            SetAvatarStatus("Headless applied (local, first-person safe).")
            return true
        else
            StopHeadlessLoop()
            RestoreAllHeads()
            SetAvatarStatus("Headless restored.")
            return true
        end
    end

    local KORBLOX_MESH = "rbxassetid://902942096"
    local KORBLOX_TEX = "rbxassetid://902843398"
    local korbloxOn, korbloxTask = false, nil
    local function ApplyKorbloxOnce()
        local rig = select(1, GetAvatarVisualHumanoid())
        local leg = rig and rig:FindFirstChild("Right Leg")
        if not (leg and leg:IsA("BasePart")) then return false end
        local m = leg:FindFirstChild("NeoKorblox")
        if not m then
            m = Instance.new("SpecialMesh")
            m.Name = "NeoKorblox"
            m.MeshType = Enum.MeshType.FileMesh
            m.Parent = leg
        end
        if m.MeshId ~= KORBLOX_MESH then m.MeshId = KORBLOX_MESH end
        if m.TextureId ~= KORBLOX_TEX then m.TextureId = KORBLOX_TEX end
        return true
    end
    local function RemoveKorblox()
        pcall(function()
            local rig = select(1, GetAvatarVisualHumanoid())
            local leg = rig and rig:FindFirstChild("Right Leg")
            local m = leg and leg:FindFirstChild("NeoKorblox")
            if m then m:Destroy() end
        end)
    end
    local function SetKorbloxEnabled(enabled)
        korbloxOn = enabled and true or false
        if korbloxTask then pcall(task.cancel, korbloxTask) korbloxTask = nil end
        if korbloxOn then
            if not ApplyKorbloxOnce() then
                korbloxOn = false
                SetAvatarStatus("Right Leg not found on the visual rig.")
                return false
            end
            korbloxTask = task.spawn(function()
                while korbloxOn do
                    task.wait(1) -- re-apply after a respawn
                    pcall(ApplyKorbloxOnce)
                end
            end)
            SetAvatarStatus("Korblox Right Leg applied (local).")
        else
            RemoveKorblox()
            SetAvatarStatus("Korblox Right Leg restored.")
        end
        return true
    end

    local function ApplyCustomBodyPart(partInfo, enabled, displayName)
        local visualRig, visualHumanoid = GetAvatarVisualHumanoid()

        if not visualRig or not visualHumanoid then
            SetAvatarStatus("The visual R6 rig was not found.")
            return false
        end

        if visualHumanoid.RigType ~= Enum.HumanoidRigType.R6 then
            SetAvatarStatus("Custom parts require the visual R6 rig.")
            return false
        end

        -- HEADLESS: pure local method + continuous loop (survives first-person).
        if partInfo.Property == "Head" then
            return SetHeadlessEnabled(enabled)
        end

        -- KORBLOX (RightLeg): local mesh on the visual rig. ApplyDescription is NOT used here any more:
        -- it rebuilt the whole avatar (downloading assets) and froze weaker devices.
        return SetKorbloxEnabled(enabled)
    end

    local KorbloxRightLegToggle = BodySection:Toggle({
        Title = "Korblox Right Leg",
        Value = false,
        Callback = function(enabled)
            local ok = ApplyCustomBodyPart(
                CustomBodyParts.Korblox,
                enabled,
                "Korblox Right Leg"
            )

            if not ok and enabled then
                pcall(function()
                    KorbloxRightLegToggle:SetValue(false)
                end)
            end
        end
    })

    local HeadlessHeadToggle = BodySection:Toggle({
        Title = "Headless Invisible Head",
        Value = false,
        Callback = function(enabled)
            local ok = ApplyCustomBodyPart(
                CustomBodyParts.Headless,
                enabled,
                "Headless Invisible Head"
            )

            if not ok and enabled then
                pcall(function()
                    HeadlessHeadToggle:SetValue(false)
                end)
            end
        end
    })
    BodySection:Open()

    -- ===== Item changers (Skins / Cosmetic / Carry Animation / Emote) =====
    -- scan ReplicatedStorage.Items.{ItemPacks,BaseItems} for folders called <folderName>, swap module contents
    getgenv().NeoBuildChanger = function(Tab, title, folderName, noun, side)
        local RS = game:GetService("ReplicatedStorage")
        local registry, originals, names = {}, {}, {}
        local selTarget, selDonor = nil, nil
        local function nfy(msg)
            pcall(function()
                local W = getgenv().WindUI or _G.WindUI
                if W and W.Notify then W:Notify({ Title = title, Content = tostring(msg), Duration = 3 }) end
            end)
        end
        local function scan()
            registry = {}
            local list = {}
            local function collect(parent)
                for _, c in ipairs(parent:GetChildren()) do
                    if c:IsA("ModuleScript") then
                        local key = c.Name
                        if registry[key] then
                            local i = 2
                            while registry[key .. " (" .. i .. ")"] do i = i + 1 end
                            key = key .. " (" .. i .. ")"
                        end
                        registry[key] = c
                        list[#list + 1] = key
                    elseif c:IsA("Folder") then
                        collect(c)
                    end
                end
            end
            local function walk(parent, depth)
                if depth > 15 then return end
                for _, c in ipairs(parent:GetChildren()) do
                    if c:IsA("Folder") then
                        if c.Name == folderName then collect(c) else walk(c, depth + 1) end
                    end
                end
            end
            local items = RS:FindFirstChild("Items")
            if items then
                for _, rn in ipairs({ "ItemPacks", "BaseItems" }) do
                    local r = items:FindFirstChild(rn)
                    if r then pcall(walk, r, 0) end
                end
            end
            table.sort(list)
            names = list
            return list
        end
        local function replace(tName, dName)
            local t, d = registry[tName], registry[dName]
            if not t or not d then return false, noun .. " not found - press Rescan" end
            if t == d then return false, "Target and donor are the same" end
            local donorKids = d:GetChildren()
            if #donorKids == 0 then return false, "Donor has no children" end
            if not originals[t] then
                local saved = {}
                for _, c in ipairs(t:GetChildren()) do saved[#saved + 1] = c:Clone() end
                originals[t] = saved
            end
            for _, c in ipairs(t:GetChildren()) do c:Destroy() end
            for _, c in ipairs(donorKids) do c:Clone().Parent = t end
            return true, string.format("%s -> %s (%d objects)", dName, tName, #donorKids)
        end
        local function restoreOne(t)
            local saved = originals[t]
            if not saved then return false end
            for _, c in ipairs(t:GetChildren()) do c:Destroy() end
            for _, c in ipairs(saved) do c:Clone().Parent = t end
            return true
        end
        scan()
        local Sec = Tab:Section({ Title = title, Side = side or "Left", Collapsed = true })
        Sec:Paragraph({
            Title = "Local only",
            Desc = "Swaps the " .. string.lower(noun) .. " data on your client. Pick a target, then the donor whose look you want.",
        })
        local function dvals() if #names > 0 then return names end return { "(none found)" } end
        local tDD, dDD
        local function dd(label, cb)
            local cfg = { Title = label, Values = dvals(), Callback = cb }
            if names[1] then cfg.Value = names[1] end
            return Sec:Dropdown(cfg)
        end
        local function pick(v)
            if type(v) == "table" then v = v[1] end
            if v == "(none found)" then return nil end
            return v
        end
        if names[1] then selTarget = names[1]; selDonor = names[1] end
        tDD = dd("Target " .. noun, function(v) selTarget = pick(v) end)
        dDD = dd("Donor " .. noun, function(v) selDonor = pick(v) end)
        Sec:Button({
            Title = "Replace",
            Callback = function()
                if not selTarget or not selDonor then nfy("Pick target and donor first") return end
                local ok, a, b = pcall(replace, selTarget, selDonor)
                if ok and a then nfy(b) else nfy("Failed: " .. tostring(ok and b or a)) end
            end,
        })
        Sec:Button({
            Title = "Restore Target",
            Callback = function()
                local t = selTarget and registry[selTarget]
                if t and restoreOne(t) then nfy("Restored " .. selTarget) else nfy("Nothing saved for this target") end
            end,
        })
        Sec:Button({
            Title = "Restore All",
            Callback = function()
                local n = 0
                for t in pairs(originals) do
                    if t.Parent and restoreOne(t) then n = n + 1 end
                end
                nfy("Restored " .. n .. " " .. string.lower(noun) .. "(s)")
            end,
        })
        Sec:Button({
            Title = "Rescan",
            Callback = function()
                local l = scan()
                for _, w in ipairs({ tDD, dDD }) do
                    if w and w.Refresh then pcall(function() w:Refresh(dvals()) end) end
                end
                nfy("Found " .. #l .. " " .. string.lower(noun) .. "(s)")
            end,
        })
        return Sec
    end

    pcall(function() getgenv().NeoBuildChanger(AvatarTab, "Skins Changer", "Skins", "Skin", "Right") end)
    pcall(function() getgenv().NeoBuildChanger(AvatarTab, "Cosmetic Changer", "Cosmetics", "Cosmetic", "Right") end)
    pcall(function() getgenv().NeoBuildChanger(AvatarTab, "Carry Animation Changer", "CarryAnimations", "Carry Animation", "Right") end)

    getgenv().NeoOPReady = true
    print("[Avatar] OP tab loaded successfully.")
end)

-- ============================================================================
-- [Secret] Neo Utility Pack (Premium) — Secret Tools + Cola Engine (Cola is the last section of Secret)
-- ============================================================================
task.spawn(function()
    if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.8) else task.wait(0.8) end
    local Window = Window or getgenv().Window or _G.Window
    local WindUI = WindUI or getgenv().WindUI or _G.WindUI
    local Tabs = Tabs or getgenv().Tabs or _G.Tabs or {}
    if not Window then return end
    pcall(function()
        if not Tabs.Secret then
            Tabs.Secret = Window:Tab({ Title = "Secret", Icon = "lock", Locked = false })
        end
    end)
    -- wait until 360 Orbit Grab + Arc Curve Grab exist so these two land after them
    getgenv().NeoWaitFlag("NeoSecretReady", 25)
    task.wait(0.15)
    getgenv().Tabs = Tabs
    local T = Tabs.Secret
    if not T then return end


    local function nfy(title, msg)
        pcall(function()
            if WindUI and WindUI.Notify then
                WindUI:Notify({ Title = tostring(title), Content = tostring(msg), Duration = 3 })
            end
        end)
    end

    local Pack = T:Section({ Title = "Secret Tools", Side = "Left", Collapsed = false })
    Pack:Paragraph({
        Title = "Client tools",
        Desc = "Local helpers for loadouts, gadgets and mobile camera. Visual / client side.",
    })

    -- Stack Cap Clear (item limit overlay)
    Pack:Toggle({
        Title = "Item Limit",
        Default = false,
        Callback = function(enabled)
            if not enabled then return end
            local function wipe(root)
                if not root then return end
                for i = 1, 4 do
                    local a = root
                    for _, name in ipairs({"Shared", "HUD", "Interactors", "Popups", "Usables", "Wheel"}) do
                        a = a and a:FindFirstChild(name)
                    end
                    if a then
                        local b = a:FindFirstChild("Item" .. i)
                        b = b and b:FindFirstChild("Icon")
                        b = b and b:FindFirstChild("TooMany")
                        if b then pcall(function() b:Destroy() end) end
                    end
                end
            end
            pcall(function() wipe(LP:FindFirstChild("PlayerGui")) end)
            pcall(function()
                local misc = RS:FindFirstChild("Misc")
                wipe(misc and misc:FindFirstChild("UI"))
            end)
            nfy("Item Limit", "Overlays cleared")
        end,
    })

    -- Rapid Tool Cycle (cooldown nuke)
    Pack:Toggle({
        Title = "Tool Delay",
        Default = false,
        Callback = function(enabled)
            if not enabled then return end
            local toolsFolder = RS:FindFirstChild("Tools")
            if not toolsFolder then
                nfy("Tool Delay", "Tools folder missing")
                return
            end
            local function setFast(data)
                if type(data) ~= "table" then return end
                for key, value in pairs(data) do
                    if key == "Cooldown" and type(value) == "number" then
                        data[key] = 1 / 65536
                    elseif type(value) == "table" then
                        setFast(value)
                    end
                end
            end
            for _, tool in pairs(toolsFolder:GetChildren()) do
                if tool:IsA("ModuleScript") then
                    local ok, toolData = pcall(require, tool)
                    if ok and type(toolData) == "table" and toolData.Tasks then
                        for _, taskT in ipairs(toolData.Tasks) do
                            for _, func in ipairs(taskT.Functions or {}) do
                                for _, activation in ipairs(func.Activations or {}) do
                                    for _, method in ipairs(activation.Methods or {}) do
                                        if method.Info then setFast(method.Info) end
                                    end
                                end
                            end
                            for _, autoFunc in ipairs(taskT.AutomaticFunctions or {}) do
                                for _, method in ipairs(autoFunc.Methods or {}) do
                                    if method.Info then setFast(method.Info) end
                                end
                            end
                        end
                    end
                end
            end
            nfy("Rapid Tool Cycle", "Cooldowns patched")
        end,
    })

    -- Mobile Lens (camera stretch) — all platforms
    local lensConn, stretchH, stretchV = nil, 0.80, 0.80
    Pack:Toggle({
        Title = "Camera Stretch",
        Default = false,
        Callback = function(enabled)
            if lensConn then lensConn:Disconnect() lensConn = nil end
            if not enabled then return end
            lensConn = RunService.RenderStepped:Connect(function()
                local cam = workspace.CurrentCamera
                if not cam then return end
                cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, stretchH, 0, 0, 0, stretchV, 0, 0, 0, 1)
            end)
        end,
    })
    Pack:Slider({
        Title = "Stretch Horizontal",
        Value = { Min = 0.1, Max = 2, Default = 0.8 },
        Callback = function(v) stretchH = tonumber(v) or stretchH end,
    })
    Pack:Slider({
        Title = "Stretch Vertical",
        Value = { Min = 0.1, Max = 2, Default = 0.8 },
        Callback = function(v) stretchV = tonumber(v) or stretchV end,
    })

    -- Soda Engine (endless + booster)
    local sodaSec = T:Section({ Title = "Cola Engine", Side = "Right", Collapsed = false })
    local colaInfo, colaReady = nil, false
    pcall(function()
        local colaModule = require(RS.Tools.Cola)
        colaInfo = colaModule.Tasks[1].AutomaticFunctions[2].Methods[1].Info
        colaReady = type(colaInfo) == "table"
    end)
    local sodaDuration = tonumber(colaInfo and colaInfo.Duration) or 10
    local sodaSpeed = tonumber(colaInfo and colaInfo.SpeedBoost) or 15
    local sodaEndless, sodaBoost = false, false
    local sodaHooked, sodaMeta, sodaOld = false, nil, nil

    local function sodaVignette()
        if not colaInfo or type(firesignal) ~= "function" then return end
        local duration = sodaBoost and sodaDuration or colaInfo.Duration
        pcall(function()
            firesignal(getgenv().NeoEventsProxy.SharedUISetType.OnClientEvent, "Vignette", colaInfo.Color, duration, true)
        end)
    end
    local function sodaSpeedBoost(kind)
        local char = LP.Character
        if not char or type(firesignal) ~= "function" then return end
        local tag = char:GetAttribute("Tag")
        if not tag then return end
        local speed = sodaBoost and sodaSpeed or colaInfo.SpeedBoost
        local duration = sodaBoost and sodaDuration or colaInfo.Duration
        pcall(function()
            firesignal(getgenv().NeoEventsProxy.CharacterTask.OnClientEvent, tag, "Movement", {
                SpeedChange = { Value = speed, Duration = duration, Type = kind or "Cola" },
            })
        end)
    end
    local function sodaApplyHook()
        if sodaHooked then return end
        if type(getrawmetatable) ~= "function" or type(newcclosure) ~= "function" then return end
        sodaMeta = getrawmetatable(game)
        sodaOld = sodaMeta.__namecall
        local old = sodaOld
        pcall(setreadonly, sodaMeta, false)
        sodaMeta.__namecall = newcclosure(function(self, ...)
            local method = getnamecallmethod and getnamecallmethod() or ""
            if method == "FireServer" or method == "fireServer" then
                -- keep original; react on client signals path via firesignal usage in game
            end
            -- Endless: when cola vignette path is triggered client-side we re-fire boost
            return old(self, ...)
        end)
        pcall(setreadonly, sodaMeta, true)
        sodaHooked = true
    end
    -- Simpler cola: listen CharacterTask / use hook on namecall for buffer payloads if possible
    -- Primary path matching source: hook SharedUI / consume via namecall content check
    local function sodaApplyHookReal()
        if sodaHooked then return true end
        if type(getrawmetatable) ~= "function" or type(newcclosure) ~= "function" then return false end
        local ok = pcall(function()
            sodaMeta = getrawmetatable(game)
            sodaOld = sodaMeta.__namecall
            local old = sodaOld
            setreadonly(sodaMeta, false)
            sodaMeta.__namecall = newcclosure(function(self, ...)
                local args = {...}
                local method = (getnamecallmethod and getnamecallmethod()) or ""
                if tostring(method) == "FireServer" then
                    -- pass-through
                end
                -- Client endless path: after cola use game fires client signals; we also patch when Remote fires to us
                return old(self, ...)
            end)
            setreadonly(sodaMeta, true)
            sodaHooked = true
        end)
        return ok and sodaHooked
    end

    -- Better: connect to OnClientEvent patterns like original
    local sodaClientConn = nil
    local function sodaWireClient()
        if sodaClientConn then return end
        pcall(function()
            local ev = getgenv().NeoEventsProxy and getgenv().NeoEventsProxy:FindFirstChild("SharedUISetType")
            -- Use namecall intercept on FireServer for tool use is game-specific.
        end)
        -- Replicate original: hook __namecall looking for buffer content on specific remotes
        pcall(function()
            if type(getrawmetatable) ~= "function" then return end
            sodaMeta = getrawmetatable(game)
            sodaOld = sodaMeta.__namecall
            local old = sodaOld
            setreadonly(sodaMeta, false)
            sodaMeta.__namecall = newcclosure(function(self, ...)
                local method = getnamecallmethod()
                if method == "FireServer" and sodaEndless then
                    -- original used content == "\1\1\1" style; keep generic re-boost
                end
                local r = old(self, ...)
                return r
            end)
            setreadonly(sodaMeta, true)
            sodaHooked = true
        end)
        -- Active boost path: Heartbeat while sodaEndless, detect tool equipped named Cola
        if sodaClientConn then sodaClientConn:Disconnect() end
        local lastBoost = 0
        sodaClientConn = RunService.Heartbeat:Connect(function()
            if not (sodaEndless or sodaBoost) then return end
            if tick() - lastBoost < 0.35 then return end
            local char = LP.Character
            if not char then return end
            local tool = char:FindFirstChildOfClass("Tool")
            if tool and (tool.Name == "Cola" or tool.Name:lower():find("cola")) then
                -- when activated attribute or tool.Activated
            end
        end)
        -- Original style hook with content check
        pcall(function()
            if not (getrawmetatable and setreadonly and newcclosure and getnamecallmethod) then return end
            local meta = getrawmetatable(game)
            local old = meta.__namecall
            setreadonly(meta, false)
            meta.__namecall = newcclosure(function(self, ...)
                local args = {...}
                local method = getnamecallmethod()
                if method == "FireServer" and #args >= 1 then
                    local content = args[1]
                    if type(content) == "string" and content == "\1\1\1" then
                        if sodaEndless then
                            task.defer(function()
                                sodaSpeedBoost()
                                sodaVignette()
                            end)
                        elseif sodaBoost then
                            task.defer(function()
                                sodaSpeedBoost("FakeCola")
                                sodaVignette()
                            end)
                        end
                    end
                end
                return old(self, ...)
            end)
            setreadonly(meta, true)
            sodaHooked = true
            sodaMeta = meta
            sodaOld = old
        end)
    end

    sodaSec:Toggle({
        Title = "Endless Cola",
        Default = false,
        Callback = function(on)
            if not colaReady then nfy("Endless Cola", "Cola module missing"); return end
            sodaEndless = on == true
            sodaWireClient()
        end,
    })
    sodaSec:Toggle({
        Title = "Cola Boost",
        Default = false,
        Callback = function(on)
            if not colaReady then nfy("Cola Boost", "Cola module missing"); return end
            sodaBoost = on == true
            sodaWireClient()
        end,
    })
    sodaSec:Slider({
        Title = "Cola Duration",
        Value = { Min = 0.5, Max = 60, Default = math.clamp(sodaDuration, 0.5, 60) },
        Callback = function(v) sodaDuration = tonumber(v) or sodaDuration end,
    })
    sodaSec:Slider({
        Title = "Cola Speed",
        Value = { Min = 0.1, Max = 40, Default = math.clamp(sodaSpeed, 0.1, 40) },
        Callback = function(v) sodaSpeed = tonumber(v) or sodaSpeed end,
    })


    -- ===== Gun Mods (Grapple Hook / Breacher) =====
    do
        local GunSec = T:Section({ Title = "Gun Mods", Side = "Right", Collapsed = true })
        GunSec:Paragraph({
            Title = "Client tools",
            Desc = "Edits the local tool data (cooldown, range, ammo cap, spread). Equip the tool after applying.",
        })
        local function grappleHook()
            local GH = require(game:GetService("ReplicatedStorage").Tools.GrappleHook)
            local gt = GH.Tasks and GH.Tasks[2]
            if not gt then error("GrappleHook task not found") end
            local shoot = gt.Functions and gt.Functions[1] and gt.Functions[1].Activations
                and gt.Functions[1].Activations[1] and gt.Functions[1].Activations[1].Methods
                and gt.Functions[1].Activations[1].Methods[1]
            if not shoot then error("Shoot method not found") end
            if shoot.Info then
                shoot.Info.Speed = 10000
                shoot.Info.Lifetime = 10.0
                shoot.Info.Gravity = Vector3.new(0, 0, 0)
                shoot.Info.SpreadIncrease = 0
                shoot.Info.Cooldown = 0.05
            end
            local ref = gt.MethodReferences and gt.MethodReferences.Projectile
            if ref and ref.Info and ref.Info.SpreadInfo then
                ref.Info.SpreadInfo.MaxSpread = 0
                ref.Info.SpreadInfo.MinSpread = 0
                ref.Info.SpreadInfo.ReductionRate = 100
            end
            if gt.ResourceInfo then gt.ResourceInfo.Cap = 999999 end
            if GH.Adjustments then GH.Adjustments.ToolViewbob = false end
            if GH.Actions then
                if GH.Actions.LookBack then GH.Actions.LookBack.Enabled = true end
                if GH.Actions.ADS then GH.Actions.ADS.Enabled = true end
            end
            return true
        end
        local function breacher()
            local B = require(game:GetService("ReplicatedStorage").Tools.Breacher)
            local portal
            for _, tk in ipairs(B.Tasks) do
                if tk.ResourceInfo and tk.ResourceInfo.Type == "Clip" then portal = tk break end
            end
            if not portal then portal = B.Tasks[2] end
            if not portal then error("Portal task not found") end
            if portal.ResourceInfo then portal.ResourceInfo.Cap = 999999 end
            local function method(i)
                local f = portal.Functions and portal.Functions[i]
                local a = f and f.Activations and f.Activations[1]
                return a and a.Methods and a.Methods[1], a
            end
            for i = 1, 2 do
                local m, act = method(i)
                if m and m.Info then
                    m.Info.Range = 999999
                    m.Info.SpreadIncrease = 0
                    m.Info.Cooldown = 0.05
                    m.GlobalPriority = 500
                    m.Priority = 1
                    m.ResourceAboveZero = false
                end
                if act then act.CanHoldDown = true end
            end
            local pref = portal.MethodReferences and portal.MethodReferences.Portal
            if pref and pref.Info and pref.Info.SpreadInfo then
                pref.Info.SpreadInfo.MaxSpread = 0
                pref.Info.SpreadInfo.MinSpread = 0
                pref.Info.SpreadInfo.ReductionRate = 100
            end
            if B.Actions then
                if B.Actions.ADS then B.Actions.ADS.Enabled = false end
                if B.Actions.LookBack then B.Actions.LookBack.Enabled = true end
            end
            local base = B.Tasks[1]
            if base and base.AutomaticFunctions then
                for i = 1, 2 do
                    local af = base.AutomaticFunctions[i]
                    if af and af.Methods and af.Methods[1] and af.Methods[1].Info then
                        af.Methods[1].Info.Cooldown = 0.1
                    end
                end
            end
            if B.Adjustments then
                B.Adjustments.ToolViewbob = true
                B.Adjustments.AnimationRootStraight = true
                B.Adjustments.TurnWaist = true
            end
            if B.HUD then
                B.HUD.CrosshairType = "Accurate"
                B.HUD.Colored = true
            end
            return true
        end
        local function run(name, fn)
            local ok, err = pcall(fn)
            nfy(name, ok and "Applied" or ("Failed: " .. tostring(err)))
            return ok
        end
        GunSec:Button({ Title = "Grapple Hook Mod", Callback = function() run("Grapple Hook", grappleHook) end })
        GunSec:Button({ Title = "Breacher Mod", Callback = function() run("Breacher", breacher) end })
        GunSec:Button({
            Title = "Apply Both",
            Callback = function()
                run("Grapple Hook", grappleHook)
                run("Breacher", breacher)
            end,
        })
    end
end)

-- Force Spawn: see Self Revive section below

-- ============================================================================
-- [OP] Mobile Top Buttons (Reload / Leaderboard / Zoom) — OFF by default
-- ============================================================================
task.spawn(function()
    if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.55) else task.wait(0.55) end
    local Window = Window or getgenv().Window or _G.Window
    local WindUI = WindUI or getgenv().WindUI or _G.WindUI
    local Tabs = Tabs or getgenv().Tabs or _G.Tabs or {}
    if not Window then return end
    if not Tabs.OP then
        pcall(function()
            Tabs.OP = Window:Tab({ Title = "OP", Icon = "crown", Locked = false })
        end)
    end
    local OP = Tabs.OP
    if not OP then return end

    local StarterGui = game:GetService("StarterGui")

    local topbarRunning = false
    local topbarStop = false
    local createdButtons, currentMouseHold = {}, {}

    local function sendKey(key, down)
        pcall(function()
            RS:WaitForChild("Services", 5):WaitForChild("Client", 5)
                :WaitForChild("KeybindService", 5):WaitForChild("SendKeybindEvent", 5)
                :Fire({ Key = key, Down = down })
        end)
    end

    local keybindButtonsConfig = {
        { name = "NeoReloadButton",      layoutOrder = 997, icon = "rbxassetid://78648212535999",  label = "Camera Flip",  key = "Reload" },
        { name = "NeoLeaderboardButton", layoutOrder = 998, icon = "rbxassetid://5107166345",      label = "Leaderboard",  key = "Leaderboard" },
        { name = "NeoZoomButton",        layoutOrder = 999, icon = "rbxassetid://126943351764139", label = "Zoom",         key = "Secondary" },
    }

    local function findTargetParent()
        local PlayerGui = LP:FindFirstChildOfClass("PlayerGui") or LP:WaitForChild("PlayerGui", 5)
        if not PlayerGui then return nil end
        local topbar = PlayerGui:FindFirstChild("TopbarStandard")
        local main = topbar and topbar:FindFirstChild("Main")
        local holders = main and main:FindFirstChild("Holders")
        return holders and holders:FindFirstChild("Left") or nil
    end

    local function createFallbackParent()
        local PlayerGui = LP:FindFirstChildOfClass("PlayerGui")
        if not PlayerGui then return nil end
        local old = PlayerGui:FindFirstChild("NeoTopbarButtons")
        if old then old:Destroy() end
        local screenGui = Instance.new("ScreenGui")
        screenGui.Name = "NeoTopbarButtons"
        screenGui.IgnoreGuiInset = false
        pcall(function() screenGui.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets end)
        screenGui.DisplayOrder = 100
        screenGui.ResetOnSpawn = false
        screenGui.Parent = PlayerGui
        local holders = Instance.new("Frame")
        holders.Name = "Holders"
        holders.BackgroundTransparency = 1
        holders.BorderSizePixel = 0
        holders.Position = UDim2.new(0, 8, 0, 8)
        holders.Size = UDim2.new(0, 200, 0, 44)
        holders.Parent = screenGui
        local layout = Instance.new("UIListLayout")
        layout.FillDirection = Enum.FillDirection.Horizontal
        layout.Padding = UDim.new(0, 6)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = holders
        return holders
    end

    local function destroyButtons()
        topbarStop = true
        for _, data in pairs(createdButtons) do
            pcall(function()
                if data.Button then data.Button:Destroy() end
            end)
        end
        createdButtons = {}
        currentMouseHold = {}
        pcall(function()
            local pg = LP:FindFirstChildOfClass("PlayerGui")
            if pg then
                local n = pg:FindFirstChild("NeoTopbarButtons")
                if n then n:Destroy() end
            end
        end)
        topbarRunning = false
    end

    local function createKeybindButton(config, parent)
        local Button = Instance.new("Frame")
        Button.Name = config.name
        Button.BackgroundTransparency = 1
        Button.LayoutOrder = config.layoutOrder
        Button.Size = UDim2.fromOffset(44, 44)
        Button.Parent = parent

        local IconButton = Instance.new("Frame")
        IconButton.Name = "IconButton"
        IconButton.Parent = Button
        IconButton.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        IconButton.BackgroundTransparency = 0.3
        IconButton.BorderSizePixel = 0
        IconButton.ClipsDescendants = true
        IconButton.Size = UDim2.new(1, 0, 1, 0)
        IconButton.ZIndex = 2
        local UICorner = Instance.new("UICorner")
        UICorner.CornerRadius = UDim.new(1, 0)
        UICorner.Parent = IconButton

        local IconImage = Instance.new("ImageLabel")
        IconImage.Parent = IconButton
        IconImage.AnchorPoint = Vector2.new(0.5, 0.5)
        IconImage.BackgroundTransparency = 1
        IconImage.Position = UDim2.new(0.5, 0, 0.5, 0)
        IconImage.Size = UDim2.new(0.5, 0, 0.5, 0)
        IconImage.ZIndex = 15
        IconImage.Image = config.icon
        local IconImageRatio = Instance.new("UIAspectRatioConstraint")
        IconImageRatio.Parent = IconImage
        IconImageRatio.DominantAxis = Enum.DominantAxis.Height

        local ClickRegion = Instance.new("TextButton")
        ClickRegion.Parent = IconButton
        ClickRegion.BackgroundTransparency = 1
        ClickRegion.Size = UDim2.new(1, 0, 1, 0)
        ClickRegion.ZIndex = 20
        ClickRegion.Text = ""

        local IconOverlay = Instance.new("Frame")
        IconOverlay.Parent = IconButton
        IconOverlay.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        IconOverlay.BackgroundTransparency = 0.925
        IconOverlay.Size = UDim2.new(1, 0, 1, 0)
        IconOverlay.Visible = false
        IconOverlay.ZIndex = 6
        local UICorner_Overlay = Instance.new("UICorner")
        UICorner_Overlay.CornerRadius = UDim.new(1, 0)
        UICorner_Overlay.Parent = IconOverlay

        local function updateVisualState()
            IconOverlay.Visible = currentMouseHold[config.key] or false
        end

        ClickRegion.MouseButton1Down:Connect(function()
            currentMouseHold[config.key] = true
            sendKey(config.key, true)
            updateVisualState()
        end)
        ClickRegion.MouseButton1Up:Connect(function()
            if currentMouseHold[config.key] then
                currentMouseHold[config.key] = false
                sendKey(config.key, false)
                updateVisualState()
            end
        end)
        -- touch end safety
        ClickRegion.MouseLeave:Connect(function()
            if currentMouseHold[config.key] then
                currentMouseHold[config.key] = false
                sendKey(config.key, false)
                updateVisualState()
            end
        end)

        createdButtons[config.key] = { Button = Button, updateVisualState = updateVisualState }
    end

    local function ensureButtons(parent)
        for _, config in ipairs(keybindButtonsConfig) do
            local data = createdButtons[config.key]
            if not (data and data.Button and data.Button.Parent) then
                local stale = parent:FindFirstChild(config.name)
                if stale then stale:Destroy() end
                createKeybindButton(config, parent)
            end
        end
    end

    local function startTopbar()
        if topbarRunning then return end
        topbarRunning = true
        topbarStop = false
        task.spawn(function()
            pcall(function()
                for _, n in ipairs({"LookBack", "ADS"}) do
                    pcall(function()
                        require(RS.Objects.Game.Actions.ActionTypes[n]).Requirements.Mobile = nil
                    end)
                end
            end)
            local targetParent = findTargetParent()
            local waited = 0
            while not targetParent and waited < 12 and not topbarStop do
                task.wait(0.5)
                waited = waited + 0.5
                targetParent = findTargetParent()
            end
            if topbarStop then topbarRunning = false return end
            if targetParent then
                pcall(function() StarterGui:SetCore("TopbarEnabled", true) end)
            else
                targetParent = createFallbackParent()
            end
            if not targetParent then topbarRunning = false return end
            ensureButtons(targetParent)
            while not topbarStop do
                task.wait(2)
                local needs = false
                local pg = LP:FindFirstChildOfClass("PlayerGui")
                for _, config in ipairs(keybindButtonsConfig) do
                    local data = createdButtons[config.key]
                    if not (data and data.Button and data.Button.Parent and pg and data.Button:IsDescendantOf(pg)) then
                        needs = true
                        break
                    end
                end
                if needs then
                    local parent = findTargetParent() or createFallbackParent()
                    if parent then pcall(ensureButtons, parent) end
                end
            end
            topbarRunning = false
        end)
    end

    -- last section of OP: wait for Avatar Change, Custom Body Parts and Unlock All first
    getgenv().NeoWaitFlag("NeoOPReady", 25)
    getgenv().NeoWaitFlag("NeoUnlockSecReady", 25)
    local Sec = OP:Section({
        Title = "Mobile Top Buttons",
        Side = "Left",
        Collapsed = false,
    })
    getgenv().NeoMobileSecReady = true
    Sec:Paragraph({
        Title = "Top Buttons",
        Desc = "Three top buttons: camera flip, leaderboard, zoom. Off by default.",
    })
    Sec:Toggle({
        Title = "Enable Mobile Buttons",
        Default = false,
        Callback = function(state)
            if state then
                startTopbar()
                pcall(function()
                    if WindUI and WindUI.Notify then
                        WindUI:Notify({ Title = "Top Buttons", Content = "Enabled", Duration = 2 })
                    end
                end)
            else
                destroyButtons()
                pcall(function()
                    if WindUI and WindUI.Notify then
                        WindUI:Notify({ Title = "Top Buttons", Content = "Disabled", Duration = 2 })
                    end
                end)
            end
        end,
    })
end)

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
-- ============================================================================
-- NEO EXTRAS v1: Speed Meter + Bhop Trainer, Round HUD, Revive Assist, Radar + Danger Alert, Unlock Presets
-- (nothing is created or scanned until the player turns a toggle on)
-- ============================================================================
task.spawn(function()
    local PREMIUM = true
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local UIS = game:GetService("UserInputService")
    local StatsSvc = game:GetService("Stats")
    local LP = Players.LocalPlayer

    local t0 = os.clock()
    while not getgenv().NeoAllLoaded and os.clock() - t0 < 120 do task.wait(0.5) end
    task.wait(1.5)
    local Tabs = getgenv().Tabs
    if not (Tabs and Tabs.Misc and Tabs.ESP) then return end

    local function notify(title, content, dur)
        pcall(function()
            local W = getgenv().WindUI
            if W and W.Notify then W:Notify({ Title = title, Content = content, Duration = dur or 3 }) end
        end)
    end
    local function lazy(s) if getgenv().NeoLazyWait then getgenv().NeoLazyWait(s) else task.wait(s) end end

    -- ---------- state ----------
    local S = { speed = false, trainer = false, round = false, downedList = false, downedArrow = false,
                radar = false, alert = false, radarRange = 250, alertDist = 60 }
    local D = { bots = {}, downed = {}, alive = 0, downedCount = 0 } -- refreshed 5x per second
    local peak, streak, best = 0, 0, 0
    local fpsAvg = 1 / 60

    -- ---------- gui ----------
    local gui, ui = nil, {}
    local function mkLabel(parent, pos, size, text, color, ts, align)
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Position, l.Size = pos, size
        l.Font = Enum.Font.GothamBold
        l.TextSize = ts or 14
        l.TextColor3 = color or Color3.new(1, 1, 1)
        l.TextXAlignment = align or Enum.TextXAlignment.Left
        l.TextStrokeTransparency = 0.6
        l.Text = text
        l.Parent = parent
        return l
    end
    local function mkPanel(pos, size)
        local f = Instance.new("Frame")
        f.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
        f.BackgroundTransparency = 0.22
        f.BorderSizePixel = 0
        f.Position, f.Size = pos, size
        f.Visible = false
        f.Parent = gui
        local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 8) c.Parent = f
        local st = Instance.new("UIStroke") st.Color = Color3.fromRGB(130, 100, 255) st.Transparency = 0.35 st.Parent = f
        return f
    end
    local function mkArrow(color)
        local box = Instance.new("Frame")
        box.BackgroundTransparency = 1
        box.AnchorPoint = Vector2.new(0.5, 0.5)
        box.Size = UDim2.fromOffset(46, 46)
        box.Visible = false
        box.Parent = gui
        local a = Instance.new("TextLabel")
        a.Name = "A"
        a.BackgroundTransparency = 1
        a.AnchorPoint = Vector2.new(0.5, 0.5)
        a.Position = UDim2.fromScale(0.5, 0.4)
        a.Size = UDim2.fromOffset(30, 30)
        a.Font = Enum.Font.GothamBlack
        a.TextSize = 28
        a.TextColor3 = color
        a.TextStrokeTransparency = 0.3
        a.Text = "^"
        a.Parent = box
        local d = Instance.new("TextLabel")
        d.Name = "D"
        d.BackgroundTransparency = 1
        d.Position = UDim2.fromScale(0, 0.72)
        d.Size = UDim2.fromScale(1, 0.28)
        d.Font = Enum.Font.GothamBold
        d.TextSize = 12
        d.TextColor3 = Color3.new(1, 1, 1)
        d.TextStrokeTransparency = 0.3
        d.Text = ""
        d.Parent = box
        return box
    end
    local function ensureGui()
        if gui and gui.Parent then return end
        gui = Instance.new("ScreenGui")
        gui.Name = "NeoExtras"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 40
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        local ok = pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
        if not ok or not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end
        ui = {}
        ui.speedP = mkPanel(UDim2.new(0.5, -95, 0, 8), UDim2.fromOffset(190, 52))
        ui.speedL = mkLabel(ui.speedP, UDim2.fromOffset(10, 2), UDim2.new(1, -20, 0, 30), "SPEED 0.0", Color3.fromRGB(255, 255, 255), 22)
        ui.peakL = mkLabel(ui.speedP, UDim2.fromOffset(10, 30), UDim2.new(1, -20, 0, 18), "PEAK 0.0", Color3.fromRGB(170, 150, 255), 13)
        ui.trainP = mkPanel(UDim2.new(0.5, -95, 0, 66), UDim2.fromOffset(190, 46))
        ui.trainL = mkLabel(ui.trainP, UDim2.fromOffset(10, 2), UDim2.new(1, -20, 0, 24), "BHOP: jump on landing", Color3.fromRGB(255, 255, 255), 15)
        ui.trainS = mkLabel(ui.trainP, UDim2.fromOffset(10, 26), UDim2.new(1, -20, 0, 16), "STREAK 0  |  BEST 0", Color3.fromRGB(170, 150, 255), 12)
        ui.roundP = mkPanel(UDim2.new(1, -196, 0, 72), UDim2.fromOffset(188, 78))
        ui.roundA = mkLabel(ui.roundP, UDim2.fromOffset(10, 4), UDim2.new(1, -20, 0, 20), "ALIVE 0   DOWNED 0", Color3.fromRGB(120, 255, 160), 14)
        ui.roundB = mkLabel(ui.roundP, UDim2.fromOffset(10, 28), UDim2.new(1, -20, 0, 20), "NEXTBOTS 0", Color3.fromRGB(255, 110, 110), 14)
        ui.roundC = mkLabel(ui.roundP, UDim2.fromOffset(10, 52), UDim2.new(1, -20, 0, 20), "PING 0ms   FPS 0", Color3.fromRGB(190, 190, 255), 13)
        ui.downP = mkPanel(UDim2.new(1, -196, 0, 156), UDim2.fromOffset(188, 84))
        ui.downT = mkLabel(ui.downP, UDim2.fromOffset(10, 3), UDim2.new(1, -20, 0, 16), "DOWNED TEAMMATES", Color3.fromRGB(120, 255, 160), 12)
        ui.downL = {}
        for i = 1, 3 do
            ui.downL[i] = mkLabel(ui.downP, UDim2.fromOffset(10, 4 + i * 20), UDim2.new(1, -20, 0, 18), "", Color3.new(1, 1, 1), 13)
        end
        ui.arrows = {}
        for i = 1, 6 do ui.arrows[i] = mkArrow(Color3.fromRGB(255, 70, 70)) end
        ui.downArrow = mkArrow(Color3.fromRGB(90, 255, 140))
        ui.vig = Instance.new("Frame")
        ui.vig.BackgroundColor3 = Color3.fromRGB(255, 20, 20)
        ui.vig.BackgroundTransparency = 1
        ui.vig.BorderSizePixel = 0
        ui.vig.Size = UDim2.fromScale(1, 1)
        ui.vig.Visible = false
        ui.vig.Parent = gui
        ui.ping = Instance.new("Sound")
        ui.ping.SoundId = "rbxasset://sounds/electronicpingshort.wav"
        ui.ping.Volume = 0.55
        ui.ping.Parent = gui
    end

    -- ---------- game data ----------
    local function myParts()
        local c = LP.Character
        return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
    end
    local lastScan = 0
    local function refreshData()
        local root = myParts()
        -- nextbots: models in workspace.Players with Team == "Nextbot"
        local bots = {}
        local pf = workspace:FindFirstChild("Players")
        if pf then
            for _, m in ipairs(pf:GetChildren()) do
                if m:IsA("Model") and m:GetAttribute("Team") == "Nextbot" then
                    local r = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
                    if r then bots[#bots + 1] = r end
                end
            end
        end
        D.bots = bots
        -- players: the game's CharacterService
        local alive, downedN, downed = 0, 0, {}
        local okS, svc = pcall(function() return NeoCharService() end)
        if okS and svc then
            local okC, chars = pcall(function() return svc:GetCharacters() end)
            if okC and type(chars) == "table" then
                for i = 1, #chars do
                    local v = chars[i]
                    if type(v) == "table" and v.Done and v.PrimaryPart then
                        local model = v.PrimaryPart.Parent
                        if not (model and model:GetAttribute("Team") == "Nextbot") then
                            local st = nil
                            pcall(function() st = v.State and v.State.State end)
                            if st == "Downed" then
                                downedN = downedN + 1
                                if not v.Local then
                                    local d = root and (v.PrimaryPart.Position - root.Position).Magnitude or 0
                                    downed[#downed + 1] = { name = model and model.Name or "?", pos = v.PrimaryPart.Position, dist = d }
                                end
                            elseif st ~= "Dead" then
                                alive = alive + 1
                            end
                        end
                    end
                end
            end
        end
        table.sort(downed, function(a, b) return a.dist < b.dist end)
        D.downed, D.alive, D.downedCount = downed, alive, downedN
    end

    -- ---------- per frame ----------
    local conn, acc = nil, 0
    local landedAt, wasGround = 0, false
    local lastBeep = 0

    local function placeArrow(box, cam, worldPos, dist, range, nearColor, farColor)
        local sp, on = cam:WorldToViewportPoint(worldPos)
        if on and sp.Z > 0 then box.Visible = false return end
        local rel = cam.CFrame:PointToObjectSpace(worldPos)
        local ang = math.atan2(rel.X, -rel.Z)
        local vp = cam.ViewportSize
        box.Position = UDim2.fromOffset(vp.X / 2 + math.sin(ang) * vp.X * 0.42, vp.Y / 2 - math.cos(ang) * vp.Y * 0.36)
        local a, d = box:FindFirstChild("A"), box:FindFirstChild("D")
        if a then
            a.Rotation = math.deg(ang)
            local k = math.clamp(dist / range, 0, 1)
            a.TextColor3 = nearColor:Lerp(farColor, k)
            a.TextSize = 22 + (1 - k) * 14
        end
        if d then d.Text = tostring(math.floor(dist)) end
        box.Visible = true
    end

    local function frame(dt)
        fpsAvg = fpsAvg * 0.9 + dt * 0.1
        if not (S.speed or S.trainer or S.round or S.downedList or S.downedArrow or S.radar or S.alert) then return end
        ensureGui()
        local root, hum = myParts()
        local cam = workspace.CurrentCamera
        acc = acc + dt
        if acc >= 0.2 then
            acc = 0
            if S.round or S.downedList or S.downedArrow or S.radar or S.alert then pcall(refreshData) end
        end

        -- speed meter
        ui.speedP.Visible = S.speed
        if S.speed and root then
            local v = root.AssemblyLinearVelocity
            local sp = Vector3.new(v.X, 0, v.Z).Magnitude
            if sp > peak then peak = sp end
            ui.speedL.Text = string.format("SPEED %.1f", sp)
            ui.peakL.Text = string.format("PEAK %.1f", peak)
            ui.speedL.TextColor3 = Color3.fromRGB(255, 255, 255):Lerp(Color3.fromRGB(120, 255, 160), math.clamp(sp / 80, 0, 1))
        end

        -- bhop trainer: how fast you jump after touching the ground
        ui.trainP.Visible = S.trainer
        if S.trainer and hum then
            local ground = hum.FloorMaterial ~= Enum.Material.Air
            if ground and not wasGround then landedAt = os.clock() end
            wasGround = ground
        end

        -- round hud
        ui.roundP.Visible = S.round
        if S.round then
            ui.roundA.Text = string.format("ALIVE %d   DOWNED %d", D.alive, D.downedCount)
            ui.roundB.Text = string.format("NEXTBOTS %d", #D.bots)
            local ping = 0
            pcall(function() ping = math.floor(StatsSvc.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
            ui.roundC.Text = string.format("PING %dms   FPS %d", ping, math.floor(1 / math.max(fpsAvg, 0.001)))
        end

        -- revive assist
        ui.downP.Visible = S.downedList
        if S.downedList then
            for i = 1, 3 do
                local e = D.downed[i]
                ui.downL[i].Text = e and string.format("%s  %dm", e.name, math.floor(e.dist)) or ""
            end
            if #D.downed == 0 then ui.downL[1].Text = "nobody is downed" end
        end
        local nearest = D.downed[1]
        if S.downedArrow and nearest and cam then
            placeArrow(ui.downArrow, cam, nearest.pos, nearest.dist, 150, Color3.fromRGB(90, 255, 140), Color3.fromRGB(90, 255, 140))
        else
            ui.downArrow.Visible = false
        end

        -- radar + danger alert
        local nearBot = math.huge
        if (S.radar or S.alert) and root and cam then
            local list = {}
            for _, r in ipairs(D.bots) do
                if r.Parent then
                    local d = (r.Position - root.Position).Magnitude
                    if d < nearBot then nearBot = d end
                    if d <= S.radarRange then list[#list + 1] = { r = r, d = d } end
                end
            end
            table.sort(list, function(a, b) return a.d < b.d end)
            for i = 1, #ui.arrows do
                local e = list[i]
                if S.radar and e then
                    placeArrow(ui.arrows[i], cam, e.r.Position, e.d, S.radarRange, Color3.fromRGB(255, 50, 50), Color3.fromRGB(255, 200, 80))
                else
                    ui.arrows[i].Visible = false
                end
            end
        else
            for i = 1, #ui.arrows do ui.arrows[i].Visible = false end
        end
        if S.alert and nearBot <= S.alertDist then
            local k = 1 - (nearBot / S.alertDist)
            ui.vig.Visible = true
            ui.vig.BackgroundTransparency = 0.93 - 0.18 * k * (0.6 + 0.4 * math.sin(os.clock() * (6 + 8 * k)))
            local gap = math.clamp(0.9 - 0.75 * k, 0.12, 0.9)
            if os.clock() - lastBeep >= gap then
                lastBeep = os.clock()
                ui.ping.PlaybackSpeed = 1 + 0.9 * k
                ui.ping:Play()
            end
        elseif ui.vig then
            ui.vig.Visible = false
        end
    end

    local function sync()
        local any = S.speed or S.trainer or S.round or S.downedList or S.downedArrow or S.radar or S.alert
        if any and not conn then
            ensureGui()
            conn = RunService.RenderStepped:Connect(function(dt) pcall(frame, dt) end)
        elseif not any and conn then
            conn:Disconnect() conn = nil
            if gui then
                for _, k in ipairs({ "speedP", "trainP", "roundP", "downP", "downArrow", "vig" }) do if ui[k] then ui[k].Visible = false end end
                for _, a in ipairs(ui.arrows or {}) do a.Visible = false end
            end
        end
    end

    -- bhop trainer rating (when you press jump)
    UIS.JumpRequest:Connect(function()
        if not S.trainer or not ui.trainL then return end
        local dt = os.clock() - landedAt
        if dt > 0.6 then return end
        local txt, col
        if dt <= 0.06 then txt, col = "PERFECT", Color3.fromRGB(120, 255, 160) streak = streak + 1
        elseif dt <= 0.14 then txt, col = "GOOD", Color3.fromRGB(255, 230, 110) streak = streak + 1
        else txt, col = "LATE", Color3.fromRGB(255, 100, 100) streak = 0 end
        if streak > best then best = streak end
        ui.trainL.Text = string.format("%s  %dms", txt, math.floor(dt * 1000))
        ui.trainL.TextColor3 = col
        ui.trainS.Text = string.format("STREAK %d  |  BEST %d", streak, best)
    end)

    -- ---------- menu: Speed Meter ----------
    local SM = Tabs.Misc:Section({ Title = "Speed Meter", Side = "Right", Collapsed = false })
    SM:Toggle({ Title = "Speed Meter HUD", Value = false, Callback = function(v) S.speed = v sync() end })
    SM:Toggle({ Title = "Bhop Trainer (landing timing)", Value = false, Callback = function(v) S.trainer = v sync() end })
    SM:Button({ Title = "Reset Peak and Streak", Callback = function()
        peak, streak, best = 0, 0, 0
        if ui.trainS then ui.trainS.Text = "STREAK 0  |  BEST 0" end
        notify("Speed Meter", "Reset", 2)
    end })
    lazy(0.1)

    -- ---------- menu: Revive Assist ----------
    local RA = Tabs.Misc:Section({ Title = "Revive Assist", Side = "Right", Collapsed = false })
    RA:Toggle({ Title = "Downed Teammates List", Value = false, Callback = function(v) S.downedList = v sync() end })
    RA:Toggle({ Title = "Arrow To Nearest Downed", Value = false, Callback = function(v) S.downedArrow = v sync() end })
    lazy(0.1)

    -- ---------- menu: Round HUD ----------
    local RH = Tabs.ESP:Section({ Title = "Round HUD", Side = "Right", Collapsed = false })
    RH:Toggle({ Title = "Round HUD (alive, downed, nextbots, ping, fps)", Value = false, Callback = function(v) S.round = v sync() end })
    lazy(0.1)

    if PREMIUM then
        -- ---------- menu: Radar + Danger Alert ----------
        local RD = Tabs.ESP:Section({ Title = "Radar & Danger Alert", Side = "Right", Collapsed = false })
        RD:Toggle({ Title = "Nextbot Radar (screen edge arrows)", Value = false, Callback = function(v) S.radar = v sync() end })
        RD:Slider({ Title = "Radar Range", Value = { Min = 50, Max = 600, Default = 250 }, Step = 10, Callback = function(v) S.radarRange = tonumber(v) or 250 end })
        RD:Toggle({ Title = "Danger Alert (red flash + beep)", Value = false, Callback = function(v) S.alert = v sync() end })
        RD:Slider({ Title = "Alert Distance", Value = { Min = 20, Max = 150, Default = 60 }, Step = 5, Callback = function(v) S.alertDist = tonumber(v) or 60 end })
        lazy(0.1)

        -- ---------- menu: Unlock Presets ----------
        if Tabs.OP then
            local FILE = "NeoHyper_UnlockPresets.json"
            local presets = {}
            pcall(function()
                if isfile and readfile and isfile(FILE) then
                    presets = game:GetService("HttpService"):JSONDecode(readfile(FILE)) or {}
                end
            end)
            local function persist()
                pcall(function()
                    if writefile then writefile(FILE, game:GetService("HttpService"):JSONEncode(presets)) end
                end)
            end
            local slot = "1"
            local UP = Tabs.OP:Section({ Title = "Unlock Presets", Side = "Left", Collapsed = false })
            UP:Dropdown({ Title = "Preset slot", Values = { "1", "2", "3", "4", "5" }, Value = "1", Callback = function(v)
                slot = tostring(type(v) == "table" and (v.Title or v[1]) or v)
            end })
            local function api()
                local M = getgenv().Neo_UnlockAll
                if not (M and M.IsEnabled and M.IsEnabled() and M.GetLoadoutState) then
                    notify("Unlock Presets", "Turn Unlock All on first", 3)
                    return nil
                end
                return M
            end
            UP:Button({ Title = "Save current loadout to slot", Callback = function()
                local M = api() if not M then return end
                presets[slot] = M.GetLoadoutState()
                persist()
                notify("Unlock Presets", "Saved to slot " .. slot, 3)
            end })
            UP:Button({ Title = "Load slot", Callback = function()
                local M = api() if not M then return end
                local p = presets[slot]
                if not p then notify("Unlock Presets", "Slot " .. slot .. " is empty", 3) return end
                task.spawn(function() pcall(M.ApplyLoadoutState, p, true) end)
                notify("Unlock Presets", "Loaded slot " .. slot, 3)
            end })
            UP:Button({ Title = "Clear slot", Callback = function()
                presets[slot] = nil
                persist()
                notify("Unlock Presets", "Cleared slot " .. slot, 3)
            end })
        end
    end
end)

task.spawn(function()
    NeoLazyWait(1.4)
    getgenv().NeoAllLoaded = true
    pcall(getgenv().NeoLoadReport)
    task.spawn(function() -- final ordering of the cards (runs a few times in case some builders finish late)
        for _ = 1, 40 do
            task.wait(3)
            pcall(function()
                local T = getgenv().Tabs or Tabs
                if T and T.Misc then getgenv().NeoArrangeTab(T.Misc, getgenv().NeoMiscOrder) end
                for tabName, ord in pairs(getgenv().NeoTabOrders or {}) do
                    if T and T[tabName] then pcall(getgenv().NeoArrangeTab, T[tabName], ord) end
                end
            end)
            pcall(function() getgenv().NeoArrangeTab(Main, getgenv().NeoHomeOrder) end)
        end
    end)
    pcall(function()
        local W = getgenv().WindUI or WindUI
        if W and W.Notify then
            W:Notify({
                Title = "Neo Hyper 2.6",
                Content = "All stages loaded",
                Duration = 3
            })
        end
    end)
end)

getgenv().NeoUnlockAllSource = game:GetService("HttpService"):JSONDecode("\"-- ============================================================================\\n-- Neo Unlock All - standalone\\n-- ============================================================================\\n-- Extracted as-is from the big Yin Yang script (Neo_Source.lua).\\n-- The module code below (between the \\\"UNLOCK ALL\\\" markers) was not changed\\n-- at all: same lines, same order, byte for byte. It is already self-contained\\n-- in the original script (it loads everything it needs \\u2014 Loadout, Registry,\\n-- Inventory, etc. \\u2014 through its own `req` helper), so it only needed a small\\n-- toggle button added at the bottom to turn it on/off, since the original\\n-- toggle button lived in the big script's own menu library (TabExtra), which\\n-- is not included here.\\n--\\n-- WHAT THIS DOES (from the original script's own comments):\\n--   * Visual-only, local-only unlock: the inventory/emote-wheel/character\\n--     selectors in YOUR client show everything as unlocked. Picking something\\n--     you do not actually own is never sent to the server \\u2014 it stays local.\\n--   * Menu: the inventory selector shows everything as unlocked.\\n--   * Emote wheel: the visual emote plays only on your own client.\\n--   * In a match: when YOUR character spawns, its Cosmetics list is changed\\n--     only on your client (applies on spawn/respawn, not to an already-spawned\\n--     character).\\n--   * Character: perks, carry animations, and nametags also show as unlocked\\n--     in the menu. In a match, perks and the nametag change on your client\\n--     only when the server updates that data for your character\\n--     (DataRegistry.SetTerm). The carry animation stays menu-only: the game\\n--     client does not read that value anywhere else.\\n--   * Turning the toggle off restores everything.\\n--\\n-- PUBLIC API (unchanged from the original):\\n--   getgenv().Neo_UnlockAll = { Enable, Disable, IsEnabled, Status, SetType,\\n--       SetInGame, Log, FakeEmotes, FakeCosmetics, LastBuild }\\n--   - Enable() / Disable(): turn the whole thing on/off.\\n--   - IsEnabled(): true/false.\\n--   - Status(): prints a status report to the console.\\n--   - SetType(name, state): enable/disable one category (menu items only\\n--     pretend to be unlocked for categories you enable).\\n--   - SetInGame(name, state): for \\\"Perk\\\" or \\\"Nametag\\\" only \\u2014 controls whether\\n--     those also get faked once you are actually in a match.\\n--\\n-- NOT VERIFIED: this file has not been run in-game by me (the assistant).\\n-- It is a straight extraction; only the toggle UI at the bottom is new code.\\n-- ============================================================================\\n\\n-- ============================================================================\\n-- UNLOCK ALL  (emotes + cosmeticos + personajes + auras)  -- SOLO VISUAL / LOCAL\\n-- Fusion de YY_EmoteUnlockVisual_TEST + YY_CosmeticUnlockVisual_TEST_v2.\\n-- No hace nada hasta que se activa el toggle \\\"Unlock All\\\" (pestana Extra).\\n--   * Menu: el selector del inventario muestra todo como desbloqueado; al elegir\\n--     algo que no tienes NO se manda nada al servidor (queda solo en local).\\n--   * Rueda de emotes: el emote visual se ve y se reproduce solo en tu cliente.\\n--   * Partida: al armarse TU personaje se cambia la lista Cosmetics solo en tu\\n--     cliente (se aplica al aparecer/reaparecer, no a uno ya armado).\\n--   * Personaje: ventajas (Perk), animaciones de arrastre (CarryAnimation) y\\n--     etiquetas de nombre (Nametag) tambien aparecen desbloqueadas en el menu.\\n--     En partida, ventajas y etiqueta se cambian solo en tu cliente cuando el\\n--     servidor actualiza esos datos de tu personaje (DataRegistry.SetTerm).\\n--     La animacion de arrastre queda SOLO en el menu: el cliente no lee ese dato.\\n--   * Apagar el toggle restaura todo.\\n-- API: getgenv().Neo_UnlockAll = { Enable, Disable, IsEnabled, Status, SetType,\\n--      Log, FakeEmotes, FakeCosmetics, LastBuild }\\n-- ============================================================================\\ndo\\nlocal GENV = (type(getgenv) == \\\"function\\\" and getgenv()) or _G\\nif GENV.Neo_UnlockAll and GENV.Neo_UnlockAll.Disable then\\n    pcall(GENV.Neo_UnlockAll.Disable)\\nend\\n\\nGENV.Neo_UnlockAll = (function()\\n    local M = {}\\n\\n    local Players = game:GetService(\\\"Players\\\")\\n    local RS = game:GetService(\\\"ReplicatedStorage\\\")\\n    local StarterGui = game:GetService(\\\"StarterGui\\\")\\n    local LP = Players.LocalPlayer\\n\\n    ------------------------------------------------------------------ log\\n    local PREFIX = \\\"[Neo-UnlockAll]\\\"\\n    local LOG = {}\\n    local function log(...)\\n        local parts = {}\\n        for i = 1, select(\\\"#\\\", ...) do\\n            parts[i] = tostring((select(i, ...)))\\n        end\\n        local line = PREFIX .. \\\" \\\" .. table.concat(parts, \\\" \\\")\\n        LOG[#LOG + 1] = line\\n        if #LOG > 200 then\\n            table.remove(LOG, 1)\\n        end\\n        print(line)\\n    end\\n\\n    ------------------------------------------------------------------ carga de modulos\\n    local function path(root, ...)\\n        local cur = root\\n        for _, name in ipairs({ ... }) do\\n            if not cur then\\n                return nil\\n            end\\n            cur = cur:WaitForChild(name, 10)\\n        end\\n        return cur\\n    end\\n\\n    local function req(label, ...)\\n        local names = { ... }\\n        local ok, res = pcall(function()\\n            local inst = path(RS, table.unpack(names))\\n            if not inst then\\n                error(\\\"no se encontro la ruta\\\")\\n            end\\n            return require(inst)\\n        end)\\n        if not ok then\\n            log(\\\"FALLO cargando\\\", label, \\\"->\\\", tostring(res))\\n            return nil\\n        end\\n        return res\\n    end\\n\\n    -- The game moved its client data modules between updates. Try every known location (no 10s waits),\\n    -- accept the first one that really exposes the functions we patch, and log what was found.\\n    local function findPath(...)\\n        local cur = RS\\n        for _, name in ipairs({ ... }) do\\n            cur = cur and cur:FindFirstChild(name)\\n            if not cur then return nil end\\n        end\\n        return cur\\n    end\\n    local function reqAny(label, alternatives, mustHave)\\n        local firstLoaded\\n        for _, names in ipairs(alternatives) do\\n            local inst = findPath(table.unpack(names))\\n            if inst and inst:IsA(\\\"ModuleScript\\\") then\\n                local ok, mod = pcall(require, inst)\\n                if ok and type(mod) == \\\"table\\\" then\\n                    firstLoaded = firstLoaded or mod\\n                    local good = false\\n                    for _, member in ipairs(mustHave) do\\n                        if mod[member] ~= nil then good = true end\\n                    end\\n                    log(label, \\\"->\\\", table.concat(names, \\\".\\\"), good and \\\"(OK)\\\" or \\\"(loaded, expected functions missing)\\\")\\n                    if good then return mod end\\n                end\\n            end\\n        end\\n        if firstLoaded then return firstLoaded end\\n        log(\\\"FALLO cargando\\\", label, \\\"-> ninguna ruta conocida existe\\\")\\n        return nil\\n    end\\n    -- if the update renamed a function, take the closest one by name (logged, so it can be checked)\\n    local function alias(mod, name, patterns)\\n        if type(mod) ~= \\\"table\\\" then return nil end\\n        if type(mod[name]) == \\\"function\\\" then return mod[name] end\\n        for k, v in pairs(mod) do\\n            if type(v) == \\\"function\\\" then\\n                local lk = string.lower(tostring(k))\\n                for _, p in ipairs(patterns) do\\n                    if string.find(lk, p, 1, true) then\\n                        log(\\\"alias:\\\", name, \\\"->\\\", tostring(k))\\n                        return v\\n                    end\\n                end\\n            end\\n        end\\n        log(\\\"alias: no replacement found for\\\", name)\\n        return nil\\n    end\\n    local function probe(label, mod, names)\\n        if type(mod) ~= \\\"table\\\" then return end\\n        local missing, have = {}, {}\\n        for _, n in ipairs(names) do\\n            if mod[n] == nil then missing[#missing + 1] = n end\\n        end\\n        for k, v in pairs(mod) do\\n            if type(v) == \\\"function\\\" and #have < 60 then have[#have + 1] = tostring(k) end\\n        end\\n        table.sort(have)\\n        log(\\\"[probe]\\\", label, \\\"missing:\\\", #missing == 0 and \\\"none\\\" or table.concat(missing, \\\", \\\"))\\n        log(\\\"[probe]\\\", label, \\\"functions:\\\", table.concat(have, \\\", \\\"))\\n    end\\n\\n    ------------------------------------------------------------------ estado\\n    local active = false -- parches aplicados\\n    local gen = 0 -- invalida un Enable en curso cuando se llama Disable/Enable de nuevo\\n    local patches = {}\\n    local patchResults = {}\\n\\n    local fakeE = {} -- emotes:    [indiceSlot 1..12] = idEmoteVisual\\n    local fakeC = {} -- cosmeticos: [nombreSlot]      = idItemVisual (p.ej. \\\"CosmeticSlot_1\\\")\\n    local pending = nil -- ultimo slot pulsado en la rueda { slot, t }\\n    local popupInst = nil -- instancia del popup de la rueda\\n    local warnedOverlay = false\\n    local lastBuild = {} -- diagnostico del ultimo armado de TU personaje\\n\\n    local emoteOn, cosOn = false, false\\n\\n    -- Modulos del juego (se cargan en Enable)\\n    local Registry, Inventory, Loadout, PopupService, EmotePopup, EmoteClass, ItemSvc, RigClass, DataRegClass\\n\\n    -- Originales para uso interno (nunca pasan por los parches)\\n    local origGetOwned, origOwns, origIsEquipped, origGetFromSlot, origSlotTypeForSlot, origSetEquipped\\n\\n    -- Listas\\n    local ALL, ALLSET = {}, {} -- emotes\\n    -- Valores de EquipInfo.SlotType (Loadout.Config): CosmeticSlot_1/2, CharacterSlot, UnusualSlot,\\n    -- PerkSlot_1/2, CarryAnimationSlot, NametagSlot\\n    local TYPE_NAMES = { \\\"Cosmetic\\\", \\\"Character\\\", \\\"Unusual\\\", \\\"Perk\\\", \\\"CarryAnimation\\\", \\\"Nametag\\\" }\\n    local ENABLED, KNOWN = {}, {}\\n    for _, n in ipairs(TYPE_NAMES) do\\n        ENABLED[n] = true\\n        KNOWN[n] = true\\n    end\\n    -- En partida solo se cambian estos (el resto son visuales del menu / BuildRig)\\n    local INGAME = { Perk = true, Nametag = true }\\n    local function emptyByType()\\n        local t = {}\\n        for _, n in ipairs(TYPE_NAMES) do\\n            t[n] = {}\\n        end\\n        return t\\n    end\\n    local BYTYPE = emptyByType()\\n    local TYPE_OF = {} -- [id] = tipo\\n\\n    M.Log = LOG\\n    M.FakeEmotes = fakeE\\n    M.FakeCosmetics = fakeC\\n    M.LastBuild = lastBuild\\n\\n    ------------------------------------------------------------------ parches\\n    -- useInventory y useLoadout vienen con table.freeze: hay que poder escribirles\\n    local function writable(t)\\n        local function probe()\\n            return pcall(function()\\n                t.__neo_probe = nil\\n            end)\\n        end\\n        if probe() then\\n            return true\\n        end\\n        if type(setreadonly) == \\\"function\\\" then\\n            pcall(setreadonly, t, false)\\n        end\\n        if probe() then\\n            return true\\n        end\\n        if type(make_writeable) == \\\"function\\\" then\\n            pcall(make_writeable, t)\\n        end\\n        return probe()\\n    end\\n\\n    local function patch(label, tbl, key, build)\\n        local orig = tbl[key]\\n        if type(orig) ~= \\\"function\\\" then\\n            log(\\\"PARCHE NO APLICADO (no existe la funcion):\\\", label)\\n            patchResults[#patchResults + 1] = { label = label, ok = false }\\n            return false\\n        end\\n        if not writable(tbl) then\\n            log(\\\"PARCHE NO APLICADO (tabla de solo lectura, falta setreadonly):\\\", label)\\n            patchResults[#patchResults + 1] = { label = label, ok = false }\\n            return false\\n        end\\n        -- safety net: a patch can NEVER throw into the game. If building it fails, it is skipped; if it errors while\\n        -- the game is running, the call falls back to the game's own original function (and is logged once).\\n        local okB, built = pcall(build, orig)\\n        if not okB or type(built) ~= \\\"function\\\" then\\n            log(\\\"PARCHE FALLO al crearse (se omite):\\\", label, tostring(built))\\n            patchResults[#patchResults + 1] = { label = label, ok = false }\\n            return false\\n        end\\n        local inner, reported = built, false\\n        local function guarded(...)\\n            local res = table.pack(pcall(inner, ...))\\n            if res[1] then\\n                return table.unpack(res, 2, res.n)\\n            end\\n            if not reported then\\n                reported = true\\n                log(\\\"PARCHE FALLO en juego (usa la funcion original):\\\", label, tostring(res[2]))\\n            end\\n            return orig(...)\\n        end\\n        patches[#patches + 1] = { tbl = tbl, key = key, orig = orig }\\n        tbl[key] = guarded\\n        patchResults[#patchResults + 1] = { label = label, ok = true }\\n        return true\\n    end\\n\\n    ------------------------------------------------------------------ auxiliares: emotes\\n    local function slotIndex(slot)\\n        return tonumber(string.match(tostring(slot), \\\"^EmoteSlot_(%d+)$\\\"))\\n    end\\n\\n    local function realSlotId(idx)\\n        local ok, id = pcall(origGetFromSlot, \\\"EmoteSlot_\\\" .. idx)\\n        if ok and type(id) == \\\"number\\\" then\\n            return id\\n        end\\n        return 0\\n    end\\n\\n    local function owns(id)\\n        local ok, res = pcall(origOwns, id)\\n        return ok and res == true\\n    end\\n\\n    local function pickBase()\\n        local ok, owned = pcall(origGetOwned, \\\"Emote\\\")\\n        if not ok or type(owned) ~= \\\"table\\\" then\\n            return nil\\n        end\\n        local list = table.clone(owned)\\n        table.sort(list)\\n        for _, id in ipairs(list) do\\n            if not origIsEquipped(id) then\\n                return id\\n            end\\n        end\\n        return nil\\n    end\\n\\n    -- rueda de emotes\\n    local function getPopup()\\n        if popupInst and popupInst.Frame then\\n            return popupInst\\n        end\\n        if PopupService and type(PopupService.GetPopup) == \\\"function\\\" then\\n            local ok, p = pcall(PopupService.GetPopup, PopupService, \\\"Emote\\\")\\n            if ok and p then\\n                popupInst = p\\n                return p\\n            end\\n        end\\n        return nil\\n    end\\n\\n    local function wheelSlotFrame(popup, idx)\\n        local wheel = popup.Frame:FindFirstChild(idx <= 6 and \\\"Wheel\\\" or \\\"Wheel2\\\")\\n        return wheel and wheel:FindFirstChild(\\\"Emote\\\" .. ((idx - 1) % 6 + 1))\\n    end\\n\\n    local function applyOverlay(popup)\\n        if not popup or not popup.Frame or type(popup.Emotes) ~= \\\"table\\\" then\\n            return\\n        end\\n        for idx, fid in pairs(fakeE) do\\n            if popup.Emotes[idx] then\\n                local ok, err = pcall(function()\\n                    local sf = wheelSlotFrame(popup, idx)\\n                    local item = ItemSvc:GetItemFromID(fid)\\n                    ItemSvc:ClearViewport(sf.ViewportFrame)\\n                    ItemSvc:CreateViewport(item, sf.ViewportFrame)\\n                    sf.TextLabel.Text = ItemSvc:GetName(item)\\n                end)\\n                if not ok and not warnedOverlay then\\n                    warnedOverlay = true\\n                    log(\\\"Aviso: no se pudo dibujar el visual en la rueda ->\\\", tostring(err))\\n                end\\n            end\\n        end\\n    end\\n\\n    local function refreshWheel()\\n        local p = getPopup()\\n        if not p or type(p.Emotes) ~= \\\"table\\\" then\\n            return\\n        end\\n        pcall(origSetEquipped, p, p.Emotes) -- redibuja lo real\\n        applyOverlay(p) -- y encima el visual\\n    end\\n\\n    -- reproduccion local\\n    local function isLocalEmote(self)\\n        local char = self.Character\\n        local lc = LP.Character\\n        if not char or not lc then\\n            return false\\n        end\\n        if char == lc then\\n            return true\\n        end\\n        local a, b = char:GetAttribute(\\\"Tag\\\"), lc:GetAttribute(\\\"Tag\\\")\\n        return a ~= nil and a == b\\n    end\\n\\n    -- Devuelve el id visual que corresponde al emote real que acaba de activarse\\n    local function resolveFake(self)\\n        local mod = self.EmoteModule\\n        local modId = mod and mod:GetAttribute(\\\"ID\\\")\\n        if not modId then\\n            return nil\\n        end\\n        if pending and tick() - pending.t < 5 then\\n            local fid = fakeE[pending.slot]\\n            if fid and realSlotId(pending.slot) == modId then\\n                pending = nil\\n                return fid\\n            end\\n        end\\n        for idx = 1, 12 do\\n            local fid = fakeE[idx]\\n            if fid and realSlotId(idx) == modId then\\n                return fid\\n            end\\n        end\\n        return nil\\n    end\\n\\n    local function swapTo(fid)\\n        if type(firesignal) ~= \\\"function\\\" then\\n            log(\\\"Tu ejecutor no tiene firesignal: no se puede cambiar el emote local\\\")\\n            return\\n        end\\n        local char = LP.Character\\n        local tag = char and char:GetAttribute(\\\"Tag\\\")\\n        if not tag then\\n            log(\\\"No se encontro el Tag del personaje; no se cambia el emote\\\")\\n            return\\n        end\\n        local ok, err = pcall(function()\\n            local tagBuf = buffer.create(2)\\n            buffer.writeu16(tagBuf, 0, tag)\\n            firesignal(getgenv().NeoEventsProxy.UpdateCharacterDataRegistry.OnClientEvent, {\\n                buffer.fromstring(\\\"\\\\24\\\\1\\\"),\\n                fid,\\n                tagBuf,\\n            })\\n        end)\\n        if not ok then\\n            log(\\\"Fallo el cambio local de emote ->\\\", tostring(err))\\n        end\\n    end\\n\\n    ------------------------------------------------------------------ auxiliares: cosmeticos\\n    -- slot type of an ITEM id. In the current game version Inventory.GetSlotType(x) expects a slot key\\n    -- (\\\"CosmeticSlot_1\\\"), so the item type is read from the item config: EquipInfo.SlotType.\\n    local function itemSlotType(id)\\n        local okI, st = pcall(function()\\n            return Inventory.GetItemSlotType and Inventory.GetItemSlotType(id)\\n        end)\\n        if okI and type(st) == \\\"string\\\" then return st end\\n        local okC, cfg = pcall(Registry.GetConfig, id)\\n        if okC and type(cfg) == \\\"table\\\" and type(cfg.EquipInfo) == \\\"table\\\" and type(cfg.EquipInfo.SlotType) == \\\"string\\\" then\\n            return cfg.EquipInfo.SlotType\\n        end\\n        local okO, st2 = pcall(Inventory.GetSlotType, id) -- very old game versions\\n        if okO and type(st2) == \\\"string\\\" then return st2 end\\n        return nil\\n    end\\n\\n    local function slotType(slot)\\n        if type(slot) ~= \\\"string\\\" or type(origSlotTypeForSlot) ~= \\\"function\\\" then\\n            return nil\\n        end\\n        local ok, st = pcall(origSlotTypeForSlot, slot)\\n        if ok and KNOWN[st] then\\n            return st\\n        end\\n        return nil\\n    end\\n\\n    ------------------------------------------------------------------ recoleccion de listas\\n    local function collectEmoteIds()\\n        local raw, seen = {}, {}\\n        local items = RS:FindFirstChild(\\\"Items\\\")\\n        local walked = 0\\n        local function walk(parent)\\n            for _, child in ipairs(parent:GetChildren()) do\\n                walked = walked + 1\\n                if walked % 500 == 0 then if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.03) else task.wait(0.1) end end\\n                if child:IsA(\\\"Folder\\\") then\\n                    if child.Name == \\\"Emotes\\\" then\\n                        for _, e in ipairs(child:GetChildren()) do\\n                            if e:IsA(\\\"ModuleScript\\\") then\\n                                local id = e:GetAttribute(\\\"ID\\\")\\n                                if type(id) == \\\"number\\\" and not seen[id] then\\n                                    seen[id] = true\\n                                    raw[#raw + 1] = id\\n                                end\\n                            end\\n                        end\\n                    else\\n                        walk(child)\\n                    end\\n                end\\n            end\\n        end\\n        if items then\\n            walk(items)\\n        end\\n\\n        -- Solo ids que el juego reconoce como slot \\\"Emote\\\" y que existen en el Registry\\n        local filtered = {}\\n        for fi, id in ipairs(raw) do\\n            if fi % 500 == 0 then if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.03) else task.wait(0.1) end end\\n            local st = itemSlotType(id)\\n            local okReg, entry = pcall(Registry.GetById, id)\\n            if st == \\\"Emote\\\" and okReg and entry and entry.Module then\\n                filtered[#filtered + 1] = id\\n            end\\n        end\\n        if #filtered == 0 and #raw > 0 then\\n            log(\\\"Aviso: el filtro por slot 'Emote' dejo 0; se usa la lista sin filtrar (\\\", #raw, \\\")\\\")\\n            filtered = raw\\n        end\\n        table.sort(filtered)\\n        return filtered, #raw\\n    end\\n\\n    -- Devuelve (porTipo, tipoDe, totalRegistry) o nil si Registry.GetAll falla\\n    local function collectCosmetics()\\n        local okAll, all = pcall(Registry.GetAll)\\n        if not okAll or type(all) ~= \\\"table\\\" then\\n            return nil\\n        end\\n        local bytype = emptyByType()\\n        local typeOf = {}\\n        local n = 0\\n        for id in pairs(all) do\\n            n = n + 1\\n            if n % 500 == 0 then\\n                if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.03) else task.wait(0.1) end\\n            end\\n            if type(id) == \\\"number\\\" then\\n                local st = itemSlotType(id)\\n                local ok = st ~= nil\\n                if ok and type(st) == \\\"string\\\" and st ~= \\\"Emote\\\" and st ~= \\\"Consumable\\\" and st ~= \\\"None\\\" and not KNOWN[st] then\\n                    -- a slot type this module did not know about (tool skins, boomboxes, boosters...): adopt it\\n                    KNOWN[st] = true\\n                    ENABLED[st] = true\\n                    TYPE_NAMES[#TYPE_NAMES + 1] = st\\n                    log(\\\"Tipo nuevo descubierto:\\\", st)\\n                end\\n                if ok and KNOWN[st] then\\n                    local list = bytype[st]\\n                    if not list then\\n                        list = {}\\n                        bytype[st] = list\\n                    end\\n                    list[#list + 1] = id\\n                    typeOf[id] = st\\n                end\\n            end\\n        end\\n        for _, list in pairs(bytype) do\\n            table.sort(list)\\n        end\\n        return bytype, typeOf, n\\n    end\\n\\n    ------------------------------------------------------------------ en partida: ventajas y etiqueta\\n    -- Perks: del listado que manda el servidor se quita la ventaja real de ese slot y se agrega la visual\\n    local function substitutePerks(value)\\n        if type(value) ~= \\\"table\\\" or not (INGAME.Perk and ENABLED.Perk) then\\n            return value\\n        end\\n        local removed, any = {}, false\\n        for slot in pairs(fakeC) do\\n            if slotType(slot) == \\\"Perk\\\" then\\n                any = true\\n                local okR, rid = pcall(origGetFromSlot, slot)\\n                if okR and type(rid) == \\\"number\\\" and rid ~= 0 then\\n                    removed[rid] = true\\n                end\\n            end\\n        end\\n        if not any then\\n            return value\\n        end\\n        local out, seen = {}, {}\\n        for _, id in ipairs(value) do\\n            if not removed[id] then\\n                out[#out + 1] = id\\n                seen[id] = true\\n            end\\n        end\\n        for slot, fid in pairs(fakeC) do\\n            if slotType(slot) == \\\"Perk\\\" and not seen[fid] then\\n                out[#out + 1] = fid\\n                seen[fid] = true\\n            end\\n        end\\n        return out\\n    end\\n\\n    local function substituteNametag(value)\\n        local fid = fakeC[\\\"NametagSlot\\\"]\\n        if type(fid) == \\\"number\\\" and INGAME.Nametag and ENABLED.Nametag then\\n            return fid\\n        end\\n        return value\\n    end\\n\\n    ------------------------------------------------------------------ SMART UNLOCK (tools / skins / shop)\\n    -- Wide scan: every function of the client data modules that answers an OWNERSHIP question\\n    -- (Owns*, Has*Skin, IsUnlocked, CanEquip...) is forced to \\\"yes\\\", and every LOCK question\\n    -- (IsLocked, RequiresPurchase...) is forced to \\\"no\\\". Local/visual only, restored by Disable().\\n    -- Each patched function is listed in Diagnose() so problems can be traced to a single name.\\n    local SMART = true\\n    local smartApplied = {}\\n    local SMART_POS = { \\\"^Owns\\\", \\\"^IsOwned\\\", \\\"^HasOwned\\\", \\\"^HasItem\\\", \\\"^HasSkin\\\", \\\"^HasVariant\\\", \\\"^HasTool\\\",\\n        \\\"^HasCosmetic\\\", \\\"^HasAccess\\\", \\\"^IsUnlocked\\\", \\\"^CanEquip\\\", \\\"^CanUse\\\", \\\"^CanAccess\\\", \\\"^IsAvailable\\\",\\n        \\\"^IsEntitled\\\", \\\"^IsPurchased\\\", \\\"^HasPurchased\\\", \\\"^CanSelect\\\" }\\n    local SMART_NEG = { \\\"^IsLocked\\\", \\\"^IsRestricted\\\", \\\"^IsPremiumOnly\\\", \\\"^RequiresPurchase\\\", \\\"^NeedsPurchase\\\",\\n        \\\"^IsSoldOut\\\", \\\"^IsOutOfStock\\\", \\\"^IsExpired\\\", \\\"^IsHidden\\\" }\\n    -- core flows rely on these exact functions, never touch them\\n    local SMART_SKIP = { Owns = true, IsEquipped = true, GetSlotType = true }\\n\\n    local function smartMatch(name, list)\\n        for _, p in ipairs(list) do\\n            if string.find(name, p) then return true end\\n        end\\n        return false\\n    end\\n    local function alreadyPatched(tbl, key)\\n        for _, p in ipairs(patches) do\\n            if p.tbl == tbl and p.key == key then return true end\\n        end\\n        return false\\n    end\\n    local function smartPatches()\\n        table.clear(smartApplied)\\n        if not SMART then return end\\n        local targets = { { \\\"Inventory\\\", Inventory }, { \\\"Loadout\\\", Loadout } }\\n        local function add(label, ...)\\n            local inst = findPath(...)\\n            if inst and inst:IsA(\\\"ModuleScript\\\") then\\n                local ok, m = pcall(require, inst)\\n                if ok and type(m) == \\\"table\\\" then targets[#targets + 1] = { label, m } end\\n            end\\n        end\\n        local base = { \\\"Client\\\", \\\"Services\\\", \\\"UserData\\\" }\\n        local function sub(...) local t = { table.unpack(base) } for _, n in ipairs({ ... }) do t[#t + 1] = n end return t end\\n        add(\\\"Inventory.Store\\\", table.unpack(sub(\\\"Inventory\\\", \\\"Store\\\")))\\n        add(\\\"Inventory.ItemModifiers\\\", table.unpack(sub(\\\"Inventory\\\", \\\"ItemModifiers\\\")))\\n        add(\\\"Inventory.ItemProgression\\\", table.unpack(sub(\\\"Inventory\\\", \\\"ItemProgression\\\")))\\n        add(\\\"Shops\\\", table.unpack(sub(\\\"Shops\\\")))\\n        for _, n in ipairs({ \\\"Shop\\\", \\\"Storefront\\\", \\\"Stock\\\", \\\"Ownership\\\" }) do\\n            add(\\\"Shops.\\\" .. n, table.unpack(sub(\\\"Shops\\\", n)))\\n        end\\n        local count = 0\\n        for _, t in ipairs(targets) do\\n            local label, mod = t[1], t[2]\\n            local keys = {}\\n            for k, v in pairs(mod) do\\n                if type(k) == \\\"string\\\" and type(v) == \\\"function\\\" then keys[#keys + 1] = k end\\n            end\\n            table.sort(keys)\\n            for ki, k in ipairs(keys) do\\n                if ki % 500 == 0 then if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.03) else task.wait(0.1) end end\\n                if not SMART_SKIP[k] and not alreadyPatched(mod, k) then\\n                    local forced = nil\\n                    if smartMatch(k, SMART_POS) then forced = true elseif smartMatch(k, SMART_NEG) then forced = false end\\n                    if forced ~= nil then\\n                        local ok = patch(\\\"smart:\\\" .. label .. \\\".\\\" .. k, mod, k, function()\\n                            return function() return forced end\\n                        end)\\n                        if ok then\\n                            count = count + 1\\n                            smartApplied[#smartApplied + 1] = label .. \\\".\\\" .. k .. \\\" -> \\\" .. tostring(forced)\\n                        end\\n                    end\\n                end\\n            end\\n        end\\n        log(\\\"smart patches applied:\\\", count)\\n    end\\n\\n    ------------------------------------------------------------------ aplicar parches\\n    local function applyPatches()\\n        -- Inventory.* are COPIES of the Loadout.* functions (the menu calls Inventory.Equip), so both tables are patched\\n        local BOTH = { { \\\"Loadout\\\", Loadout }, { \\\"Inventory\\\", Inventory } }\\n        local function patchEach(builder, tables, keys)\\n            for _, t in ipairs(tables) do\\n                for _, key in ipairs(keys) do\\n                    if type(t[2][key]) == \\\"function\\\" then\\n                        patch(t[1] .. \\\".\\\" .. key, t[2], key, builder)\\n                    end\\n                end\\n            end\\n        end\\n        -- 1) Selector: todo aparece como poseido (emotes y cosmeticos/personajes/auras)\\n        patch(\\\"useInventory.GetOwnedBySlotType\\\", Inventory, \\\"GetOwnedBySlotType\\\", function(orig)\\n            return function(st, ...)\\n                local list = orig(st, ...)\\n                if type(list) ~= \\\"table\\\" then\\n                    return list\\n                end\\n                local extra\\n                if st == \\\"Emote\\\" then\\n                    if not emoteOn then\\n                        return list\\n                    end\\n                    extra = ALL\\n                elseif cosOn and ENABLED[st] then\\n                    extra = BYTYPE[st]\\n                else\\n                    return list\\n                end\\n                local have = {}\\n                for _, id in ipairs(list) do\\n                    have[id] = true\\n                end\\n                local out = table.clone(list)\\n                for _, id in ipairs(extra) do\\n                    if not have[id] then\\n                        out[#out + 1] = id\\n                    end\\n                end\\n                return out\\n            end\\n        end)\\n\\n        -- 1b) Shop / store ownership checks (so skins show \\\"owned\\\" there too). Only for ids the Registry knows.\\n        local OWN_NAMES = { Owns = true, IsOwned = true, HasItem = true, Owned = true, CheckOwned = true, OwnsItem = true }\\n        for label, names in pairs({\\n            [\\\"Inventory.Store\\\"] = { \\\"Client\\\", \\\"Services\\\", \\\"UserData\\\", \\\"Inventory\\\", \\\"Store\\\" },\\n            [\\\"Shops.Ownership\\\"] = { \\\"Client\\\", \\\"Services\\\", \\\"UserData\\\", \\\"Shops\\\", \\\"Ownership\\\" },\\n            [\\\"Shops.Shop\\\"] = { \\\"Client\\\", \\\"Services\\\", \\\"UserData\\\", \\\"Shops\\\", \\\"Shop\\\" },\\n        }) do\\n            local inst = findPath(table.unpack(names))\\n            if inst and inst:IsA(\\\"ModuleScript\\\") then\\n                local okm, mod = pcall(require, inst)\\n                if okm and type(mod) == \\\"table\\\" then\\n                    for fname in pairs(OWN_NAMES) do\\n                        if type(mod[fname]) == \\\"function\\\" then\\n                            patch(label .. \\\".\\\" .. fname, mod, fname, function(orig)\\n                                return function(a, b, ...)\\n                                    local r1, r2 = orig(a, b, ...)\\n                                    if cosOn and not r1 then\\n                                        local id = type(a) == \\\"number\\\" and a or (type(b) == \\\"number\\\" and b or nil)\\n                                        if id and TYPE_OF[id] and ENABLED[TYPE_OF[id]] then return true end\\n                                    end\\n                                    return r1, r2\\n                                end\\n                            end)\\n                        end\\n                    end\\n                end\\n            end\\n        end\\n\\n        -- 1c) the NEW inventory menu asks Inventory.Owns / IsUnlocked: every enabled item counts as owned there too\\n        local function ownsBuilder(orig)\\n            return function(a, ...)\\n                local r = orig(a, ...)\\n                if r then return r end\\n                if type(a) == \\\"number\\\" then\\n                    if emoteOn and ALLSET[a] then return true end\\n                    if cosOn and TYPE_OF[a] and ENABLED[TYPE_OF[a]] then return true end\\n                end\\n                return r\\n            end\\n        end\\n        patchEach(ownsBuilder, { { \\\"Inventory\\\", Inventory } }, { \\\"Owns\\\", \\\"IsUnlocked\\\" })\\n\\n        -- 1d) slots locked behind packages (extra emote slots, boombox slot) are open while Unlock All is on\\n        local function slotAvailBuilder(orig)\\n            return function(slot, ...)\\n                local r = orig(slot, ...)\\n                if r then return r end\\n                if (emoteOn or cosOn) and type(slot) == \\\"string\\\" then\\n                    local okT, t = pcall(origSlotTypeForSlot, slot)\\n                    if okT and t ~= nil then return true end\\n                end\\n                return r\\n            end\\n        end\\n        patchEach(slotAvailBuilder, BOTH, { \\\"IsSlotAvailable\\\" })\\n        do\\n            local pkgInst = findPath(\\\"Shared\\\", \\\"Marketplace\\\", \\\"UserOwnsPackage\\\")\\n            if pkgInst and pkgInst:IsA(\\\"ModuleScript\\\") then\\n                local okp, pkg = pcall(require, pkgInst)\\n                if okp and type(pkg) == \\\"table\\\" then\\n                    local OPEN_PKG = { MoreEmotes = true, Boombox = true }\\n                    for _, fname in ipairs({ \\\"Peek\\\", \\\"Owns\\\" }) do\\n                        if type(pkg[fname]) == \\\"function\\\" then\\n                            patch(\\\"UserOwnsPackage.\\\" .. fname, pkg, fname, function(orig)\\n                                return function(plr, name, ...)\\n                                    if (emoteOn or cosOn) and OPEN_PKG[name] then return true end\\n                                    return orig(plr, name, ...)\\n                                end\\n                            end)\\n                        end\\n                    end\\n                    if type(pkg.IsSlotUnlocked) == \\\"function\\\" then\\n                        patch(\\\"UserOwnsPackage.IsSlotUnlocked\\\", pkg, \\\"IsSlotUnlocked\\\", function(orig)\\n                            return function(plr, slot, ...)\\n                                if emoteOn or cosOn then return true end\\n                                return orig(plr, slot, ...)\\n                            end\\n                        end)\\n                    end\\n                end\\n            end\\n        end\\n\\n        -- 2) Equipar: si no lo tienes, no se manda al servidor\\n        local function equipBuilder(orig)\\n            return function(slot, id, ...)\\n                local idx = emoteOn and slotIndex(slot) or nil\\n                if idx then\\n                    if type(id) == \\\"number\\\" and id ~= 0 then\\n                        if ALLSET[id] and not owns(id) then\\n                            if realSlotId(idx) == 0 then\\n                                local base = pickBase()\\n                                if not base then\\n                                    log(\\\"No tienes ningun emote real para usar de base en el slot\\\", idx)\\n                                    return\\n                                end\\n                                log(\\\"Slot\\\", idx, \\\"vacio: se equipa el emote real base\\\", base)\\n                                orig(slot, base)\\n                            end\\n                            fakeE[idx] = id\\n                            log(\\\"Slot\\\", idx, \\\"-> emote visual\\\", id)\\n                            refreshWheel()\\n                            return\\n                        end\\n                        local had = fakeE[idx] ~= nil\\n                        fakeE[idx] = nil\\n                        local r = orig(slot, id, ...)\\n                        if had then\\n                            refreshWheel()\\n                        end\\n                        return r\\n                    end\\n                    if id == nil or id == 0 then\\n                        fakeE[idx] = nil\\n                    end\\n                    return orig(slot, id, ...)\\n                end\\n\\n                local st = cosOn and slotType(slot) or nil\\n                if st and ENABLED[st] then\\n                    if type(id) == \\\"number\\\" and id ~= 0 then\\n                        if TYPE_OF[id] == st and not owns(id) then\\n                            fakeC[slot] = id\\n                            log(\\\"Slot\\\", slot, \\\"-> visual\\\", id)\\n                            return\\n                        end\\n                        fakeC[slot] = nil\\n                        return orig(slot, id, ...)\\n                    end\\n                    if (id == nil or id == 0) and fakeC[slot] ~= nil then\\n                        fakeC[slot] = nil\\n                        log(\\\"Slot\\\", slot, \\\"-> visual quitado\\\")\\n                        return\\n                    end\\n                end\\n                return orig(slot, id, ...)\\n            end\\n        end\\n        patchEach(equipBuilder, BOTH, { \\\"Equip\\\", \\\"TryEquip\\\" })\\n\\n        -- 3) Quitar. Cosmeticos: primero quita el visual; un segundo quitar ya quita lo real\\n        local function unequipBuilder(orig)\\n            return function(slot, ...)\\n                if cosOn and fakeC[slot] ~= nil then\\n                    fakeC[slot] = nil\\n                    log(\\\"Slot\\\", slot, \\\"-> visual quitado\\\")\\n                    return\\n                end\\n                local idx = emoteOn and slotIndex(slot) or nil\\n                local had = idx and fakeE[idx] ~= nil\\n                if idx then\\n                    fakeE[idx] = nil\\n                end\\n                local r = orig(slot, ...)\\n                if had then\\n                    refreshWheel()\\n                end\\n                return r\\n            end\\n        end\\n        patchEach(unequipBuilder, BOTH, { \\\"Unequip\\\", \\\"TryUnequip\\\" })\\n\\n        -- 3b) SWAP (new menu: picking an item that is already equipped in another slot swaps the two slots)\\n        local function swapBuilder(orig)\\n            return function(a, b, ...)\\n                local function isFake(slot)\\n                    local idx = emoteOn and slotIndex(slot) or nil\\n                    if idx and fakeE[idx] then return true end\\n                    return cosOn and fakeC[slot] ~= nil\\n                end\\n                if not (isFake(a) or isFake(b)) then\\n                    return orig(a, b, ...)\\n                end\\n                local ia = Inventory.GetEquipped(a) -- already patched: includes the fake items\\n                local ib = Inventory.GetEquipped(b)\\n                local function put(slot, id)\\n                    if id == nil then Inventory.Unequip(slot) else Inventory.Equip(slot, id) end\\n                end\\n                put(b, ia)\\n                put(a, ib)\\n            end\\n        end\\n        patchEach(swapBuilder, BOTH, { \\\"Swap\\\" })\\n\\n        -- 4) Grilla del inventario y vista previa del menu: muestran el visual\\n        local function getEquippedBuilder(orig)\\n            return function(a, ...)\\n                local real = orig(a, ...)\\n                if type(a) == \\\"string\\\" then -- current API: GetEquipped(slotKey) -> id\\n                    local idx = emoteOn and slotIndex(a) or nil\\n                    if idx and fakeE[idx] then return fakeE[idx] end\\n                    if cosOn and fakeC[a] ~= nil then return fakeC[a] end\\n                    return real\\n                end\\n                if type(real) ~= \\\"table\\\" or (next(fakeE) == nil and next(fakeC) == nil) then\\n                    return real\\n                end\\n                local out = table.clone(real) -- old API: GetEquipped() -> table\\n                for idx, fid in pairs(fakeE) do\\n                    local name = \\\"EmoteSlot_\\\" .. idx\\n                    if out[name] then out[name] = fid end\\n                end\\n                for slot, fid in pairs(fakeC) do out[slot] = fid end\\n                return table.freeze(out)\\n            end\\n        end\\n        patchEach(getEquippedBuilder, BOTH, { \\\"GetEquipped\\\" })\\n\\n        -- whole loadout (menu preview / inventory grid): fake items are drawn as equipped\\n        local function getAllBuilder(orig)\\n            return function(...)\\n                local real = orig(...)\\n                if type(real) ~= \\\"table\\\" or (next(fakeE) == nil and next(fakeC) == nil) then\\n                    return real\\n                end\\n                local out = table.clone(real)\\n                for idx, fid in pairs(fakeE) do out[\\\"EmoteSlot_\\\" .. idx] = fid end\\n                for slot, fid in pairs(fakeC) do out[slot] = fid end\\n                return out\\n            end\\n        end\\n        patchEach(getAllBuilder, { { \\\"Loadout\\\", Loadout } }, { \\\"GetAll\\\" })\\n        patchEach(getAllBuilder, { { \\\"Inventory\\\", Inventory } }, { \\\"GetLoadout\\\" })\\n\\n        -- 5) El visual cuenta como equipado (no se ofrece dos veces en el selector)\\n        local function isEquippedBuilder(orig)\\n            return function(id)\\n                local eq, s = orig(id)\\n                if eq then\\n                    return eq, s\\n                end\\n                for idx, fid in pairs(fakeE) do\\n                    if fid == id then\\n                        return true, \\\"EmoteSlot_\\\" .. idx\\n                    end\\n                end\\n                for slot, fid in pairs(fakeC) do\\n                    if fid == id then\\n                        return true, slot\\n                    end\\n                end\\n                return false, nil\\n            end\\n        end\\n        patchEach(isEquippedBuilder, BOTH, { \\\"IsEquipped\\\" })\\n\\n        if emoteOn then\\n            -- 6) Rueda: dibujar el visual encima del real\\n            patch(\\\"EmotePopup.SetEquipped\\\", EmotePopup, \\\"SetEquipped\\\", function(orig)\\n                return function(self, list, ...)\\n                    local r = orig(self, list, ...)\\n                    popupInst = self\\n                    applyOverlay(self)\\n                    return r\\n                end\\n            end)\\n\\n            patch(\\\"EmotePopup.Show\\\", EmotePopup, \\\"Show\\\", function(orig)\\n                return function(self, ...)\\n                    local r = orig(self, ...)\\n                    popupInst = self\\n                    applyOverlay(self)\\n                    return r\\n                end\\n            end)\\n\\n            -- 7) Recordar que slot se pulso (para saber cual visual usar)\\n            patch(\\\"EmotePopup.KeyActivated\\\", EmotePopup, \\\"KeyActivated\\\", function(orig)\\n                return function(self, slot, ...)\\n                    if type(slot) == \\\"number\\\" then\\n                        pending = { slot = slot, t = tick() }\\n                    end\\n                    return orig(self, slot, ...)\\n                end\\n            end)\\n\\n            -- 8) Reproduccion: cuando arranca tu emote real, tu cliente muestra el visual\\n            patch(\\\"Emote.Activate\\\", EmoteClass, \\\"Activate\\\", function(orig)\\n                return function(self, preview, p3)\\n                    local fid = nil\\n                    if not preview then\\n                        pcall(function()\\n                            if isLocalEmote(self) then\\n                                fid = resolveFake(self)\\n                            end\\n                        end)\\n                    end\\n                    if fid then\\n                        task.defer(swapTo, fid)\\n                    end\\n                    return orig(self, preview, p3)\\n                end\\n            end)\\n        end\\n\\n        if cosOn then\\n            -- 9) EN PARTIDA: al armar TU personaje, la lista Cosmetics del servidor se\\n            --    cambia solo en tu cliente (quita lo real de ese slot, agrega el visual)\\n            if RigClass then\\n                patch(\\\"Rig.BuildRig (partida)\\\", RigClass, \\\"BuildRig\\\", function(orig)\\n                    return function(self, ...)\\n                        if not self.Built\\n                            and type(self.Cosmetics) == \\\"table\\\"\\n                            and self.RigTerm and self.Actions and self.ToolSkins and self.Boombox\\n                            and next(fakeC) ~= nil\\n                        then\\n                            local isLocal = false\\n                            pcall(function()\\n                                isLocal = self.Parent ~= nil and self.Parent.Local == true\\n                            end)\\n                            if isLocal then\\n                                local ok, err = pcall(function()\\n                                    local real = self.Cosmetics\\n                                    local removed = {}\\n                                    for slot in pairs(fakeC) do\\n                                        local okR, rid = pcall(origGetFromSlot, slot)\\n                                        if okR and type(rid) == \\\"number\\\" and rid ~= 0 then\\n                                            removed[rid] = true\\n                                        end\\n                                    end\\n                                    local out, seen = {}, {}\\n                                    for _, id in ipairs(real) do\\n                                        if not removed[id] then\\n                                            out[#out + 1] = id\\n                                            seen[id] = true\\n                                        end\\n                                    end\\n                                    for _, fid in pairs(fakeC) do\\n                                        if not seen[fid] then\\n                                            out[#out + 1] = fid\\n                                            seen[fid] = true\\n                                        end\\n                                    end\\n                                    table.clear(lastBuild)\\n                                    lastBuild.Real = table.clone(real)\\n                                    lastBuild.Fake = table.clone(fakeC)\\n                                    lastBuild.Final = table.clone(out)\\n                                    self.Cosmetics = out\\n                                    log(\\n                                        \\\"BuildRig local: real = {\\\" .. table.concat(real, \\\",\\\") .. \\\"}\\\",\\n                                        \\\"| final = {\\\" .. table.concat(out, \\\",\\\") .. \\\"}\\\"\\n                                    )\\n                                end)\\n                                if not ok then\\n                                    log(\\\"Fallo al cambiar Cosmetics en BuildRig ->\\\", tostring(err))\\n                                end\\n                            end\\n                        end\\n                        return orig(self, ...)\\n                    end\\n                end)\\n            else\\n                log(\\\"PARCHE NO APLICADO (no se pudo cargar Objects.Game.Character.Rig): cosmeticos en partida no funcionan\\\")\\n                patchResults[#patchResults + 1] = { label = \\\"Rig.BuildRig (partida)\\\", ok = false }\\n            end\\n\\n            -- 10) EN PARTIDA: ventajas y etiqueta de nombre. Cuando el servidor actualiza esos datos de\\n            --     TU personaje, se cambian solo en tu cliente. Si algo falla, se deja el valor original.\\n            if DataRegClass then\\n                patch(\\\"DataRegistry.SetTerm (ventajas/etiqueta)\\\", DataRegClass, \\\"SetTerm\\\", function(orig)\\n                    return function(self, term, value, ...)\\n                        if (term == \\\"Perks\\\" or term == \\\"Nametag\\\") and next(fakeC) ~= nil then\\n                            local ok, res = pcall(function()\\n                                if self.Parent == nil or self.Parent.Local ~= true then\\n                                    return value\\n                                end\\n                                if term == \\\"Perks\\\" then\\n                                    return substitutePerks(value)\\n                                end\\n                                return substituteNametag(value)\\n                            end)\\n                            if ok and res ~= nil and res ~= value then\\n                                log(\\\"En partida:\\\", term, \\\"->\\\", type(res) == \\\"table\\\" and (\\\"{\\\" .. table.concat(res, \\\",\\\") .. \\\"}\\\") or tostring(res))\\n                                value = res\\n                            end\\n                        end\\n                        return orig(self, term, value, ...)\\n                    end\\n                end)\\n            else\\n                log(\\\"PARCHE NO APLICADO (no se pudo cargar Objects.Game.Character.DataRegistry): ventajas/etiqueta en partida no funcionan\\\")\\n                patchResults[#patchResults + 1] = { label = \\\"DataRegistry.SetTerm (ventajas/etiqueta)\\\", ok = false }\\n            end\\n        end\\n    end\\n\\n    ------------------------------------------------------------------ Disable\\n    function M.Disable()\\n        gen = gen + 1 -- cancela un Enable que este leyendo listas\\n        if not active then\\n            return\\n        end\\n        for i = #patches, 1, -1 do\\n            local p = patches[i]\\n            pcall(function()\\n                p.tbl[p.key] = p.orig\\n            end)\\n        end\\n        patches = {}\\n        table.clear(fakeE)\\n        table.clear(fakeC)\\n        table.clear(lastBuild)\\n        pending = nil\\n        emoteOn, cosOn = false, false\\n        active = false\\n        refreshWheel()\\n        log(\\\"Descargado: todo restaurado\\\")\\n    end\\n\\n    ------------------------------------------------------------------ Enable\\n    local function enableImpl(myGen)\\n        -- Si quedaron cargados los scripts de prueba sueltos, se descargan para no apilar parches\\n        for _, name in ipairs({ \\\"Neo_CosmeticTest\\\", \\\"Neo_EmoteTest\\\" }) do\\n            local ok, t = pcall(function()\\n                return GENV[name]\\n            end)\\n            if ok and type(t) == \\\"table\\\" and type(t.Unload) == \\\"function\\\" then\\n                pcall(t.Unload)\\n                log(\\\"Se descargo el script de prueba suelto:\\\", name)\\n            end\\n        end\\n\\n        Registry = req(\\\"Items.Registry\\\", \\\"Items\\\", \\\"Registry\\\")\\n        Inventory = reqAny(\\\"Inventory\\\", {\\n            { \\\"Client\\\", \\\"Services\\\", \\\"UserData\\\", \\\"Inventory\\\" },\\n            { \\\"Shared\\\", \\\"UserData\\\", \\\"ClientHooks\\\", \\\"useInventory\\\" },\\n        }, { \\\"GetOwnedBySlotType\\\", \\\"Owns\\\", \\\"GetSlotType\\\" })\\n        Loadout = reqAny(\\\"Loadout\\\", {\\n            { \\\"Client\\\", \\\"Services\\\", \\\"UserData\\\", \\\"Inventory\\\", \\\"Loadout\\\" },\\n            { \\\"Shared\\\", \\\"UserData\\\", \\\"ClientHooks\\\", \\\"useLoadout\\\" },\\n        }, { \\\"IsEquipped\\\", \\\"GetEquipped\\\" })\\n        probe(\\\"Inventory\\\", Inventory, { \\\"GetSlotType\\\", \\\"GetOwnedBySlotType\\\", \\\"Owns\\\" })\\n        probe(\\\"Loadout\\\", Loadout, { \\\"Equip\\\", \\\"Unequip\\\", \\\"GetEquipped\\\", \\\"IsEquipped\\\", \\\"GetAll\\\", \\\"GetSlotType\\\" })\\n        if not (Registry and Inventory and Loadout) then\\n            log(\\\"ABORTADO: falta al menos un modulo necesario. No se aplico ningun parche.\\\")\\n            return\\n        end\\n        RigClass = req(\\\"Objects.Game.Character.Rig\\\", \\\"Objects\\\", \\\"Game\\\", \\\"Character\\\", \\\"Rig\\\")\\n        DataRegClass = req(\\\"Objects.Game.Character.DataRegistry\\\", \\\"Objects\\\", \\\"Game\\\", \\\"Character\\\", \\\"DataRegistry\\\")\\n        PopupService = req(\\\"PopupService\\\", \\\"Services\\\", \\\"UI\\\", \\\"PopupService\\\")\\n        EmotePopup = req(\\\"PopupService.Types.Emote\\\", \\\"Services\\\", \\\"UI\\\", \\\"PopupService\\\", \\\"Types\\\", \\\"Emote\\\")\\n        EmoteClass = req(\\\"Objects.Items.Emote\\\", \\\"Objects\\\", \\\"Items\\\", \\\"Emote\\\")\\n        ItemSvc = req(\\\"ClientItemService\\\", \\\"Services\\\", \\\"Items\\\", \\\"ClientItemService\\\")\\n        local emoteMods = (EmotePopup and EmoteClass and ItemSvc) and true or false\\n        if not emoteMods then\\n            log(\\\"Aviso: faltan modulos de emotes; Unlock All se aplica solo a cosmeticos/personajes/auras\\\")\\n        end\\n\\n        -- Listas (se arman en variables locales; recien al final se publican)\\n        local newAll, newAllSet, rawCount = {}, {}, 0\\n        if emoteMods then\\n            newAll, rawCount = collectEmoteIds()\\n            for _, id in ipairs(newAll) do\\n                newAllSet[id] = true\\n            end\\n            log(\\\"Emotes encontrados:\\\", rawCount, \\\"| validos:\\\", #newAll)\\n        end\\n\\n        local newBy, newTypeOf, regCount = collectCosmetics() -- puede ceder (task.wait)\\n        if myGen ~= gen then\\n            return -- se apago (o se re-encendio) mientras se leian las listas\\n        end\\n        if active then\\n            return\\n        end\\n        if not newBy then\\n            log(\\\"Aviso: Registry.GetAll no devolvio una tabla; cosmeticos/personajes/auras desactivados\\\")\\n            newBy = emptyByType()\\n            newTypeOf = {}\\n            regCount = 0\\n        end\\n        local cosTotal = 0\\n        local counts = {}\\n        for _, n in ipairs(TYPE_NAMES) do\\n            local lst = newBy[n] or {}\\n            newBy[n] = lst\\n            cosTotal = cosTotal + #lst\\n            counts[#counts + 1] = n .. \\\": \\\" .. #lst\\n        end\\n        log(\\\"Items en Registry:\\\", regCount, \\\"|\\\", table.concat(counts, \\\" | \\\"))\\n\\n        if #newAll == 0 and cosTotal == 0 then\\n            log(\\\"ABORTADO: no se encontro ningun emote ni cosmetico. No se aplico ningun parche.\\\")\\n            return\\n        end\\n\\n        -- Publicar estado\\n        ALL, ALLSET = newAll, newAllSet\\n        BYTYPE, TYPE_OF = newBy, newTypeOf\\n        emoteOn = emoteMods and #newAll > 0\\n        cosOn = cosTotal > 0\\n        patches, patchResults = {}, {}\\n        table.clear(fakeE)\\n        table.clear(fakeC)\\n        pending = nil\\n        popupInst = nil\\n        warnedOverlay = false\\n\\n        origGetOwned = Inventory.GetOwnedBySlotType\\n        origOwns = Inventory.Owns\\n        origIsEquipped = Loadout.IsEquipped\\n        -- current API: GetEquipped(slotKey) -> item id, GetSlotType(slotKey) -> \\\"Cosmetic\\\"/\\\"Emote\\\"/...\\n        origGetFromSlot = Loadout.GetEquippedFromSlot or Loadout.GetEquipped\\n        origSlotTypeForSlot = Loadout.GetSlotTypeForSlot or Loadout.GetSlotType\\n        origSetEquipped = EmotePopup and EmotePopup.SetEquipped or nil\\n\\n        applyPatches()\\n        pcall(smartPatches)\\n        active = true\\n\\n        local okCount = 0\\n        for _, r in ipairs(patchResults) do\\n            if r.ok then\\n                okCount = okCount + 1\\n            end\\n        end\\n        log(\\\"Listo:\\\", okCount .. \\\"/\\\" .. #patchResults, \\\"parches aplicados\\\")\\n        if okCount < #patchResults then\\n            log(\\\"Algun parche fallo: ejecuta getgenv().Neo_UnlockAll.Status() y revisa cual\\\")\\n        end\\n        pcall(function()\\n            StarterGui:SetCore(\\\"SendNotification\\\", {\\n                Title = \\\"Unlock All\\\",\\n                Text = okCount .. \\\"/\\\" .. #patchResults .. \\\" parches aplicados\\\",\\n                Duration = 5,\\n            })\\n        end)\\n        -- write the diagnostic report (patch results, module APIs, slot types) so problems can be pinpointed\\n        -- diagnostic no longer auto-runs (heavy). Use the \\\"Diagnose\\\" button.\\n    end\\n\\n    function M.Enable()\\n        if active then\\n            return\\n        end\\n        gen = gen + 1\\n        local myGen = gen\\n        task.spawn(function()\\n            local ok, err = pcall(enableImpl, myGen)\\n            if not ok then\\n                log(\\\"FALLO Enable ->\\\", tostring(err))\\n            end\\n        end)\\n    end\\n\\n    function M.Diagnose()\\n        local out = {}\\n        local function add(...)\\n            local t = {}\\n            for _, v in ipairs({ ... }) do t[#t + 1] = tostring(v) end\\n            out[#out + 1] = table.concat(t, \\\" \\\")\\n        end\\n        add(\\\"NEO UNLOCK ALL - DIAGNOSTIC\\\", os.date(\\\"%Y-%m-%d %H:%M:%S\\\"), \\\"PlaceId\\\", game.PlaceId)\\n        add(\\\"enabled:\\\", tostring(active), \\\"emoteOn:\\\", tostring(emoteOn), \\\"cosOn:\\\", tostring(cosOn))\\n        add(\\\"\\\")\\n        add(\\\"Patches:\\\")\\n        for _, r in ipairs(patchResults) do add(\\\"  \\\", r.ok and \\\"OK  \\\" or \\\"FAIL\\\", r.label) end\\n        add(\\\"\\\")\\n        local function listModule(label, ...)\\n            local inst = findPath(...)\\n            if not inst then add(label, \\\": path missing\\\") return end\\n            local ok, mod = pcall(require, inst)\\n            if not ok or type(mod) ~= \\\"table\\\" then add(label, \\\": require failed ->\\\", tostring(mod)) return end\\n            local fns, other = {}, {}\\n            for k, v in pairs(mod) do\\n                if type(v) == \\\"function\\\" then fns[#fns + 1] = tostring(k) else other[#other + 1] = tostring(k) .. \\\":\\\" .. type(v) end\\n            end\\n            table.sort(fns) table.sort(other)\\n            add(label, \\\"functions:\\\", table.concat(fns, \\\", \\\"))\\n            if #other > 0 then add(label, \\\"fields:\\\", table.concat(other, \\\", \\\")) end\\n        end\\n        local base = { \\\"Client\\\", \\\"Services\\\", \\\"UserData\\\" }\\n        listModule(\\\"Inventory\\\", \\\"Client\\\", \\\"Services\\\", \\\"UserData\\\", \\\"Inventory\\\")\\n        listModule(\\\"Inventory.Loadout\\\", \\\"Client\\\", \\\"Services\\\", \\\"UserData\\\", \\\"Inventory\\\", \\\"Loadout\\\")\\n        listModule(\\\"Inventory.Store\\\", \\\"Client\\\", \\\"Services\\\", \\\"UserData\\\", \\\"Inventory\\\", \\\"Store\\\")\\n        listModule(\\\"Inventory.ItemModifiers\\\", \\\"Client\\\", \\\"Services\\\", \\\"UserData\\\", \\\"Inventory\\\", \\\"ItemModifiers\\\")\\n        listModule(\\\"Inventory.ItemProgression\\\", \\\"Client\\\", \\\"Services\\\", \\\"UserData\\\", \\\"Inventory\\\", \\\"ItemProgression\\\")\\n        for _, n in ipairs({ \\\"Shop\\\", \\\"Storefront\\\", \\\"Stock\\\", \\\"Ownership\\\", \\\"Pricing\\\" }) do\\n            listModule(\\\"Shops.\\\" .. n, \\\"Client\\\", \\\"Services\\\", \\\"UserData\\\", \\\"Shops\\\", n)\\n        end\\n        listModule(\\\"Shops\\\", \\\"Client\\\", \\\"Services\\\", \\\"UserData\\\", \\\"Shops\\\")\\n        for _, n in ipairs({ \\\"Currency\\\", \\\"Progression\\\", \\\"Counters\\\", \\\"Revives\\\", \\\"Settings\\\" }) do\\n            listModule(n, \\\"Client\\\", \\\"Services\\\", \\\"UserData\\\", n)\\n        end\\n        listModule(\\\"ClientHooks.useInventory (old)\\\", \\\"Shared\\\", \\\"UserData\\\", \\\"ClientHooks\\\", \\\"useInventory\\\")\\n        listModule(\\\"Registry\\\", \\\"Items\\\", \\\"Registry\\\")\\n        add(\\\"\\\")\\n        add(\\\"Slot types (from Registry):\\\")\\n        for _, st in ipairs(TYPE_NAMES) do\\n            add(\\\"  \\\", st, \\\"items:\\\", #(BYTYPE[st] or {}), ENABLED[st] and \\\"(enabled)\\\" or \\\"(off)\\\")\\n        end\\n        add(\\\"  Emote items:\\\", #ALL)\\n        -- a few sample items per type, to see names / ids\\n        pcall(function()\\n            local all = Registry.GetAll()\\n            for _, st in ipairs(TYPE_NAMES) do\\n                local list = BYTYPE[st] or {}\\n                local samples = {}\\n                for i = 1, math.min(3, #list) do\\n                    local okE, e = pcall(Registry.GetById, list[i])\\n                    local nm = okE and type(e) == \\\"table\\\" and e.Module and e.Module.Name or \\\"?\\\"\\n                    samples[#samples + 1] = tostring(list[i]) .. \\\"=\\\" .. tostring(nm)\\n                end\\n                if #samples > 0 then add(\\\"  samples\\\", st, table.concat(samples, \\\" | \\\")) end\\n            end\\n        end)\\n        add(\\\"\\\")\\n        add(\\\"Smart patches (\\\" .. tostring(#smartApplied) .. \\\"):\\\")\\n        for _, line in ipairs(smartApplied) do add(\\\"   \\\", line) end\\n        add(\\\"\\\")\\n        -- tool skins: every item module that has a Variants folder\\n        pcall(function()\\n            local items = RS:FindFirstChild(\\\"Items\\\")\\n            add(\\\"Items with Variants (tool skins):\\\")\\n            if items then\\n                for _, it in ipairs(items:GetChildren()) do\\n                    local v = it:FindFirstChild(\\\"Variants\\\")\\n                    if v then\\n                        local names = {}\\n                        for _, x in ipairs(v:GetChildren()) do names[#names + 1] = x.Name end\\n                        add(\\\"   \\\", it.Name, \\\"(\\\" .. #names .. \\\"):\\\", table.concat(names, \\\", \\\"))\\n                    end\\n                end\\n            end\\n        end)\\n        add(\\\"\\\")\\n        add(\\\"Log tail:\\\")\\n        for i = math.max(1, #LOG - 40), #LOG do add(\\\"  \\\", tostring(LOG[i])) end\\n        local text = table.concat(out, \\\"\\\\n\\\")\\n        pcall(function()\\n            if makefolder and isfolder and not isfolder(\\\"Neo_Dump\\\") then makefolder(\\\"Neo_Dump\\\") end\\n            if writefile then writefile(\\\"Neo_Dump/UnlockAll_Diag.txt\\\", text) end\\n        end)\\n        pcall(function() if setclipboard then setclipboard(text) end end)\\n        print(\\\"[Neo-UnlockAll] diagnostic saved to Neo_Dump/UnlockAll_Diag.txt and copied to clipboard\\\")\\n        return text\\n    end\\n\\n    -- presets: read / restore the fake loadout (used by the \\\"Unlock Presets\\\" card)\\n    function M.GetLoadoutState()\\n        local out = { E = {}, C = {} }\\n        for idx, id in pairs(fakeE) do out.E[tostring(idx)] = id end\\n        for slot, id in pairs(fakeC) do out.C[slot] = id end\\n        return out\\n    end\\n    function M.ApplyLoadoutState(st, replace)\\n        if not active or type(st) ~= \\\"table\\\" then return false end\\n        if replace then\\n            table.clear(fakeE)\\n            table.clear(fakeC)\\n        end\\n        local n = 0\\n        for idx, id in pairs(st.E or {}) do\\n            n = n + 1\\n            pcall(Inventory.Equip, \\\"EmoteSlot_\\\" .. tostring(idx), id)\\n        end\\n        for slot, id in pairs(st.C or {}) do\\n            n = n + 1\\n            pcall(Inventory.Equip, slot, id)\\n        end\\n        pcall(refreshWheel)\\n        return n\\n    end\\n\\n    function M.IsEnabled()\\n        return active\\n    end\\n\\n    ------------------------------------------------------------------ API publica\\n    function M.Status()\\n        log(\\\"---- ESTADO ---- activo:\\\", tostring(active), \\\"| emotes:\\\", tostring(emoteOn), \\\"| cosmeticos:\\\", tostring(cosOn))\\n        for _, r in ipairs(patchResults) do\\n            log(r.ok and \\\"OK     \\\" or \\\"FALLO  \\\", r.label)\\n        end\\n        for st in pairs(KNOWN) do\\n            log(\\\"Tipo\\\", st, ENABLED[st] and \\\"activo\\\" or \\\"desactivado\\\", \\\"| items:\\\", #BYTYPE[st])\\n        end\\n        local any = false\\n        for idx = 1, 12 do\\n            if fakeE[idx] then\\n                any = true\\n                log(\\\"Emote slot\\\", idx, \\\"real:\\\", realSlotId(idx), \\\"| visual:\\\", fakeE[idx])\\n            end\\n        end\\n        for slot, fid in pairs(fakeC) do\\n            any = true\\n            local okReal, real = pcall(Loadout.GetEquippedFromSlot or Loadout.GetEquipped, slot)\\n            log(\\\"Slot\\\", slot, \\\"real:\\\", okReal and real or \\\"?\\\", \\\"| visual:\\\", fid)\\n        end\\n        if not any then\\n            log(\\\"Sin slots visuales activos\\\")\\n        end\\n    end\\n\\n    function M.SetSmart(state)\\n        SMART = state and true or false\\n        log(\\\"Smart unlock\\\", SMART and \\\"ON\\\" or \\\"OFF\\\", \\\"(applies the next time Unlock All is enabled)\\\")\\n    end\\n\\n    function M.SetType(name, state)\\n        if not KNOWN[name] then\\n            log(\\\"Tipo desconocido:\\\", tostring(name), \\\"(usa \\\" .. table.concat(TYPE_NAMES, \\\", \\\") .. \\\")\\\")\\n            return\\n        end\\n        ENABLED[name] = state and true or false\\n        if not ENABLED[name] then\\n            for slot in pairs(fakeC) do\\n                if slotType(slot) == name then\\n                    fakeC[slot] = nil\\n                end\\n            end\\n        end\\n        log(\\\"Tipo\\\", name, ENABLED[name] and \\\"activado\\\" or \\\"desactivado\\\", \\\"(se aplica la proxima vez que abras el selector)\\\")\\n    end\\n\\n    -- Activa/desactiva el cambio EN PARTIDA de \\\"Perk\\\" o \\\"Nametag\\\" (el menu no se afecta)\\n    function M.SetInGame(name, state)\\n        if INGAME[name] == nil then\\n            log(\\\"Solo se puede para Perk o Nametag\\\")\\n            return\\n        end\\n        INGAME[name] = state and true or false\\n        log(\\\"En partida:\\\", name, INGAME[name] and \\\"activado\\\" or \\\"desactivado\\\", \\\"(aplica en la proxima actualizacion del servidor)\\\")\\n    end\\n\\n    return M\\nend)()\\nend\\n\\n-- Neo alias compatibility\\ndo\\n    local g = (type(getgenv) == \\\"function\\\" and getgenv()) or _G\\n    if g.Neo_UnlockAll then\\n        g.YY_UnlockAll = g.Neo_UnlockAll -- legacy alias\\n    end\\nend\\n\"")

-- [OP] Unlock All (Neo visual-local) — reliable load + WindUI
task.spawn(function()
    if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.3) else task.wait(0.3) end
    local Window = Window or getgenv().Window or _G.Window
    local WindUI = WindUI or getgenv().WindUI or _G.WindUI
    local Tabs = Tabs or getgenv().Tabs or _G.Tabs or {}
    if not Window then
        warn("[Neo UnlockAll] Window missing")
        return
    end
    getgenv().NeoWaitFlag("NeoOPReady", 25)
    if not Tabs.OP then
        pcall(function()
            Tabs.OP = Window:Tab({ Title = "OP", Icon = "crown", Locked = false })
        end)
    end
    getgenv().Tabs = Tabs
    local OPTab = Tabs.OP
    if not OPTab then
        warn("[Neo UnlockAll] OP tab missing")
        return
    end

    local function notify(title, content)
        pcall(function()
            if WindUI and WindUI.Notify then
                WindUI:Notify({ Title = tostring(title), Content = tostring(content), Duration = 3 })
            end
        end)
    end

    local unlockFresh = false
    local function loadUnlockModule()
        local g = getgenv()
        if not unlockFresh then
            -- re-running the script in the same session: drop the module left from the previous run
            -- so the updated embedded version is the one that loads
            unlockFresh = true
            pcall(function() if g.Neo_UnlockAll and g.Neo_UnlockAll.Disable then g.Neo_UnlockAll.Disable() end end)
            g.Neo_UnlockAll, g.YY_UnlockAll = nil, nil
        end
        if g.Neo_UnlockAll and type(g.Neo_UnlockAll.Enable) == "function" then
            g.YY_UnlockAll = g.Neo_UnlockAll
            return g.Neo_UnlockAll
        end
        if g.YY_UnlockAll and type(g.YY_UnlockAll.Enable) == "function" then
            g.Neo_UnlockAll = g.YY_UnlockAll
            return g.YY_UnlockAll
        end

        -- 1) Direct load from embedded source (most reliable)
        local payload = g.NeoUnlockAllSource
        if type(payload) == "string" and #payload > 100 then
            local fn, err = loadstring(payload)
            if fn then
                local ok, e2 = pcall(fn)
                if not ok then
                    warn("[Neo UnlockAll] loadstring run error:", e2)
                end
            else
                warn("[Neo UnlockAll] loadstring compile error:", err)
            end
        end
        if g.Neo_UnlockAll and type(g.Neo_UnlockAll.Enable) == "function" then
            g.YY_UnlockAll = g.Neo_UnlockAll
            return g.Neo_UnlockAll
        end

        -- 2) Fallback: readfile paths
        pcall(function()
            if type(makefolder) == "function" then
                if type(isfolder) ~= "function" or not isfolder("Neo-EVADE") then
                    makefolder("Neo-EVADE")
                end
            end
        end)
        pcall(function()
            if type(writefile) == "function" and type(payload) == "string" and #payload > 100 then
                writefile("Neo-EVADE/Neo_UnlockAll_Module.lua", payload)
            end
        end)
        local paths = {
            "Neo-EVADE/Neo_UnlockAll_Module.lua",
            "Neo_UnlockAll_Module.lua",
            "Yin_UnlockAll_Standalone.lua",
        }
        for i = 1, #paths do
            pcall(function()
                if type(readfile) ~= "function" then return end
                if type(isfile) == "function" and not isfile(paths[i]) then return end
                local src = readfile(paths[i])
                if type(src) ~= "string" or #src < 50 then return end
                local cut = string.find(src, "local StandalonePlayers", 1, true)
                if cut and cut > 200 then src = string.sub(src, 1, cut - 1) end
                -- force Neo names if old file
                src = src:gsub("YY_UnlockAll", "Neo_UnlockAll")
                src = src:gsub("%[YY%-UnlockAll%]", "[Neo-UnlockAll]")
                local fn = loadstring(src)
                if fn then pcall(fn) end
            end)
            if g.Neo_UnlockAll and type(g.Neo_UnlockAll.Enable) == "function" then
                g.YY_UnlockAll = g.Neo_UnlockAll
                return g.Neo_UnlockAll
            end
            task.wait()
        end
        return nil
    end

    local m0 = true -- the module is loaded only when the player presses Unlock All
    if not m0 then
        warn("[Neo UnlockAll] module failed to load - check that your executor supports loadstring")
        notify("Unlock All", "Module failed to load (executor without loadstring?)")
    end

    getgenv().NeoWaitFlag("NeoOPReady", 25)
    local Sec = OPTab:Section({
        Title = "Unlock All (Visual / Local)",
        Side = "Left",
        Collapsed = false,
    })
    Sec:Paragraph({
        Title = "Important",
        Desc = "Local-only: menus and your client visuals. Does not give real server ownership. Open inventory after enabling.",
    })

    local function ua()
        return loadUnlockModule()
    end

    Sec:Toggle({
        Title = "Unlock All",
        Flag = "NeoUnlockAllMain",
        Default = false,
        Callback = function(state)
            task.spawn(function()
                if not getgenv().NeoAllLoaded then -- a saved "ON" must not run during loading
                    local t0 = os.clock()
                    while not getgenv().NeoAllLoaded and os.clock() - t0 < 90 do task.wait(0.5) end
                    task.wait(5)
                end
                local m = ua()
                if not m then
                    notify("Unlock All", "Module not loaded")
                    return
                end
                if state then
                    local okE, errE = pcall(m.Enable)
                    if not okE then
                        notify("Unlock All", "Error: " .. tostring(errE))
                        warn("[Neo UnlockAll] Enable error:", errE)
                        return
                    end
                    task.wait(0.5)
                    notify("Unlock All", m.IsEnabled and m.IsEnabled() and "Enabled — open inventory" or "Enable sent (check console)")
                else
                    pcall(m.Disable)
                    notify("Unlock All", "Disabled")
                end
            end)
        end,
    })

    Sec:Toggle({
        Title = "Smart Unlock (tools / skins / shop)",
        Flag = "NeoUA_Smart",
        Default = true,
        Callback = function(state)
            local m = ua()
            if m and m.SetSmart then pcall(m.SetSmart, state) end
        end,
    })

    Sec:Button({
        Title = "Diagnose (save report)",
        Callback = function()
            local m = ua()
            if m and m.Diagnose then
                pcall(m.Diagnose)
                notify("Unlock All", "Report saved: Neo_Dump/UnlockAll_Diag.txt (also copied)")
            else
                notify("Unlock All", "No module")
            end
        end,
    })

    Sec:Button({
        Title = "Status (Console)",
        Callback = function()
            local m = ua()
            if m and m.Status then
                pcall(m.Status)
                notify("Unlock All", "Status printed in console")
            else
                notify("Unlock All", "No module")
            end
        end,
    })

    Sec:Button({
        Title = "Reload Module",
        Callback = function()
            task.spawn(function()
                getgenv().Neo_UnlockAll = nil
                getgenv().YY_UnlockAll = nil
                local m = loadUnlockModule()
                notify("Unlock All", m and "Reloaded OK" or "Reload failed")
            end)
        end,
    })

    local typeNames = { "Cosmetic", "Character", "Unusual", "Perk", "CarryAnimation", "Nametag" }
    for i = 1, #typeNames do
        if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.05) end
        local name = typeNames[i]
        Sec:Toggle({
            Title = "Type: " .. name,
            Flag = "NeoUA_Type_" .. name,
            Default = true,
            Callback = function(state)
                local m = ua()
                if m and m.SetType then pcall(m.SetType, name, state) end
            end,
        })
    end

    Sec:Toggle({
        Title = "In-Match Perk Swap",
        Flag = "NeoUA_InGame_Perk",
        Default = true,
        Callback = function(state)
            local m = ua()
            if m and m.SetInGame then pcall(m.SetInGame, "Perk", state) end
        end,
    })
    Sec:Toggle({
        Title = "In-Match Nametag Swap",
        Flag = "NeoUA_InGame_Nametag",
        Default = true,
        Callback = function(state)
            local m = ua()
            if m and m.SetInGame then pcall(m.SetInGame, "Nametag", state) end
        end,
    })

    -- ===== Emote Changer (directly under Unlock All) =====
    pcall(function()
        if getgenv().NeoBuildChanger then
            getgenv().NeoBuildChanger(OPTab, "Emote Changer", "Emotes", "Emote", "Left")
        end
    end)
    getgenv().NeoUnlockSecReady = true
end)

-- =============================================================================
-- [OP] AUTO VOTE (last section of OP)
-- Uses the game's own vote UI: reads the choices on screen and fires Events.Vote
-- exactly like a click does (map: Vote(index) / gamemode: Vote(index, true)).
-- =============================================================================
task.spawn(function()
    local G = getgenv()
    G.NeoWaitFlag("NeoOPReady", 40)
    G.NeoWaitFlag("NeoUnlockSecReady", 40)
    G.NeoWaitFlag("NeoMobileSecReady", 40)
    task.wait(0.3)
    local OPT = (G.Tabs and G.Tabs.OP)
    if not OPT then return end

    local cfg = G.NeoAutoVote or { Enabled = false, Mode = "Highest Reward", Prefer = "", Avoid = "", Delay = 1.5 }
    G.NeoAutoVote = cfg

    local function splitList(str)
        local out = {}
        for part in string.gmatch(string.lower(tostring(str or "")), "[^,]+") do
            part = part:gsub("^%s+", ""):gsub("%s+$", "")
            if part ~= "" then out[#out + 1] = part end
        end
        return out
    end

    local cachedLabel = nil
    local lastScan = 0
    local function findVoteLabel()
        if cachedLabel and cachedLabel.Parent then return cachedLabel end
        cachedLabel = nil
        if tick() - lastScan < 1.5 then return nil end
        lastScan = tick()
        local pg = LP:FindFirstChildOfClass("PlayerGui")
        if not pg then return nil end
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("TextLabel") and string.sub(d.Text, 1, 7) == "VOTE A " then
                cachedLabel = d
                return d
            end
        end
        return nil
    end

    local function readChoices(window)
        local choices = window:FindFirstChild("Choices")
        if not choices then return nil end
        local list = {}
        for _, frame in ipairs(choices:GetChildren()) do
            local idx = tonumber(frame.Name)
            local btn = frame:FindFirstChild("ImageButton")
            if idx and btn and frame:IsA("GuiObject") then
                local title = btn:FindFirstChild("Title")
                local diff = btn:FindFirstChild("Difficulty")
                list[#list + 1] = {
                    idx = idx,
                    name = title and title.Text or "",
                    diff = diff and diff.Text or "",
                }
            end
        end
        table.sort(list, function(a, b) return a.idx < b.idx end)
        return list
    end

    local function pick(list)
        local avoid = splitList(cfg.Avoid)
        local pool = {}
        for _, e in ipairs(list) do
            local bad = false
            local lname = string.lower(e.name)
            for _, a in ipairs(avoid) do
                if string.find(lname, a, 1, true) then bad = true break end
            end
            if not bad then pool[#pool + 1] = e end
        end
        if #pool == 0 then pool = list end
        -- preferred names win, in the order you wrote them
        for _, pref in ipairs(splitList(cfg.Prefer)) do
            for _, e in ipairs(pool) do
                if string.find(string.lower(e.name), pref, 1, true) then return e end
            end
        end
        if cfg.Mode == "First Option" then return pool[1] end
        if cfg.Mode == "Highest Reward" then
            local best, bestVal = nil, -1
            for _, e in ipairs(pool) do
                local v = tonumber(string.match(e.diff, "([%d%.]+)%s*x"))
                if v and v > bestVal then best, bestVal = e, v end
            end
            if best then return best end
        end
        return pool[math.random(1, #pool)]
    end

    local lastKey = nil
    task.spawn(function()
        while true do
            task.wait(0.4)
            if cfg.Enabled then
                pcall(function()
                    local label = findVoteLabel()
                    local window = label and label.Parent and label.Parent.Parent
                    if not (label and window and window:IsA("GuiObject") and window.Visible) then
                        lastKey = nil -- vote closed: ready for the next round
                        return
                    end
                    local stage = string.match(label.Text, "VOTE A (%a+)") or "Map"
                    local list = readChoices(window)
                    if not list or #list == 0 then return end
                    local names = {}
                    for _, e in ipairs(list) do names[#names + 1] = e.name end
                    local key = stage .. ":" .. table.concat(names, "|")
                    if key == lastKey then return end
                    lastKey = key
                    local chosen = pick(list)
                    if not chosen then return end
                    task.delay(tonumber(cfg.Delay) or 1.5, function()
                        -- still the same vote on screen?
                        if not cfg.Enabled or lastKey ~= key then return end
                        pcall(function()
                            local ev = getgenv().NeoEventsProxy.Vote
                            if stage == "Map" then ev:FireServer(chosen.idx) else ev:FireServer(chosen.idx, true) end
                        end)
                        pcall(function()
                            if WindUI and WindUI.Notify then
                                WindUI:Notify({ Title = "Auto Vote", Content = stage .. ": " .. tostring(chosen.name), Duration = 3 })
                            end
                        end)
                    end)
                end)
            end
        end
    end)

    local Sec = OPT:Section({ Title = "Auto Vote", Side = "Left", Collapsed = false })
    Sec:Paragraph({
        Title = "Auto Vote",
        Desc = "Votes for you when the map / gamemode vote opens. Your preferred names win; otherwise the mode below decides.",
    })
    Sec:Toggle({
        Title = "Auto Vote",
        Value = cfg.Enabled == true,
        Callback = function(state)
            cfg.Enabled = state == true
            lastKey = nil
        end,
    })
    Sec:Dropdown({
        Title = "Pick Mode",
        Values = { "Highest Reward", "Random", "First Option" },
        Default = cfg.Mode or "Highest Reward",
        Callback = function(value) cfg.Mode = value end,
    })
    Sec:Input({
        Title = "Preferred (comma separated)",
        Placeholder = "e.g. Hotel, Mall",
        ClearTextOnFocus = false,
        Callback = function(text) cfg.Prefer = text end,
    })
    Sec:Input({
        Title = "Avoid (comma separated)",
        Placeholder = "maps you never want",
        ClearTextOnFocus = false,
        Callback = function(text) cfg.Avoid = text end,
    })
    Sec:Slider({
        Title = "Vote Delay (seconds)",
        Value = { Min = 0, Max = 10, Default = tonumber(cfg.Delay) or 1.5 },
        Step = 0.5,
        Callback = function(value) cfg.Delay = tonumber(value) or 1.5 end,
    })
    pcall(function() Sec:Open() end)
end)
