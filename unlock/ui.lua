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
