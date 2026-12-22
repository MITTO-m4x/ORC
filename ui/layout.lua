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
NEO_KIND_ICON = { Toggle = "power", Button = "mouse-pointer-click", Slider = "sliders-horizontal", Dropdown = "list",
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
