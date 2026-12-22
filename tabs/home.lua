-- [Home] تاب الهوم · معلومات ودعم
Main = Window:Tab({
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
_neoFrameAvg = 1 / 60
RunService.Heartbeat:Connect(function(dt) _neoFrameAvg = _neoFrameAvg * 0.9 + dt * 0.1 end)
_neoLazyLast = os.clock()
function NeoLazyWait(sec)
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
