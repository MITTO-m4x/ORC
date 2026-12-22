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
