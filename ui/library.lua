-- Soft continuous bloom glow: ONE halo only, with optional two-color flow + breathing.
function NeoInstallSoftBloomGlow(Win)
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
