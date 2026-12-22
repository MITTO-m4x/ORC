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
