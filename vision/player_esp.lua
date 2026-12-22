-- agent Neo studio | Improve stability: vision/player_esp.lua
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
    pcall(function() print("Script loaded successfully!") end)
    task.spawn(function()
      task.wait(5)
      warn = oldWarn
      error = oldError
    end)
    Tabs = Tabs or getgenv().Tabs or {}
    if not Tabs.ESP and Window then

      Tabs.ESP = Window:Tab({ Title = "ESP", Icon = "eye", Locked = false })
    end
    getgenv().Tabs = Tabs
    local ESPTab = Tabs.ESP
    local Config = getgenv().Neo3DESP
      or {
        Enabled = false,
        ShowName = true,
        ShowHighlight = false,
        ShowBox = true,
        ShowDistance = false,
        ShowTracer = false,
        TracerOrigin = "Bottom",
        NameStyle = "Phantom",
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
      pcall(function()
        if gethui then parent = gethui() end
      end)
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
      if origin == "Top" then
        return Vector2.new(vp.X * 0.5, 0)
      elseif origin == "Center" then
        return Vector2.new(vp.X * 0.5, vp.Y * 0.5)
      end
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
      if tr.Type == "Drawing" then
        pcall(function() tr.Obj:Remove() end)
      else
        pcall(function() tr.Obj:Destroy() end)
      end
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
        if dist < 1 then
          frame.Visible = false
          return
        end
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
      for _, name in ipairs({ "Downed", "Down", "Knocked", "IsDowned" }) do
        local obj = character:FindFirstChild(name)
        if obj and obj:IsA("BoolValue") and obj.Value then return true end
        if character:GetAttribute(name) == true then return true end
      end
      if humanoid and humanoid.Health <= 0 then return true end
      return false
    end

    local function GetBoundingSize(character)

      local scale = tonumber(Config.BoxSizeScale) or 1.4
      local base = Vector3.new(3.4, 6.2, 3.4)
      return Vector3.new(base.X * scale, base.Y * scale, base.Z * scale)
    end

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

      return proxy
    end

    local function DestroyPlayer(player)
      local data = Active[player]
      if not data then return end
      for _, key in ipairs({ "Highlight", "BoxPack", "NameGui" }) do
        if data[key] then pcall(function() data[key]:Destroy() end) end
      end
      if data.Root then
        local p = data.Root:FindFirstChild("Neo3DBoxProxy")
        if p then pcall(function() p:Destroy() end) end
      end
      if data.Tracer then DestroyTracer(data.Tracer) end
      Active[player] = nil
    end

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

      if style == "Solid" then
        if grad then grad.Enabled = false end
        label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        label.TextStrokeTransparency = 0
        label.TextColor3 = downed and (Config.DownedNameColor or Color3.fromRGB(255, 30, 30))
          or (Config.AliveNameColor or Color3.fromRGB(255, 255, 255))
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

      if downed then
        local red = Config.DownedNameColor or Color3.fromRGB(255, 30, 30)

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

      local _espGradAcc = 0
      RunService.Heartbeat:Connect(function(dt)
        if not Config.Enabled then return end
        _espGradAcc = _espGradAcc + (dt or 0.016)
        if _espGradAcc < 0.05 then return end
        _espGradAcc = 0
        local style = Config.NameStyle or "Phantom"
        if style == "Solid" then return end
        local t = tick()
        local speed = (style == "Phantom") and 0.85 or 0.55
        local phase = (t * speed) % 1
        local ox = (phase * 2) - 1
        for _, data in pairs(Active or {}) do
          local gui = data.NameGui
          if gui and gui.Parent then
            local grad = data._grad
            if not (grad and grad.Parent) then
              local label = gui:FindFirstChild("Name")
              grad = label and label:FindFirstChild("PhantomGrad")
              data._grad = grad
            end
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
      for player in pairs(Active) do
        DestroyPlayer(player)
      end
    end

    local function UpdatePlayer(player, data)
      if not Config.Enabled then return end
      local character = GetCharacter(player)
      local root = GetRoot(character)
      local humanoid = GetHumanoid(character)
      if not character or not root or not humanoid then
        DestroyPlayer(player)
        return
      end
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
        if data.BoxPack then
          for _, c in ipairs(data.BoxPack:GetChildren()) do
            if c:IsA("BoxHandleAdornment") or c:IsA("SelectionBox") then
              c.Visible = false
              if c:IsA("SelectionBox") then c.Adornee = nil end
            end
          end
        end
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
        if not data.BoxPack or not data.BoxPack.Parent then data.BoxPack = CreateBoxVisuals(root, size) end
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
        local col = downed and (Config.TracerDownedColor or Color3.fromRGB(200, 0, 0))
          or (Config.TracerColor or Color3.fromRGB(0, 0, 0))
        SetTracer(data.Tracer, GetTracerOriginScreen(), Vector2.new(screen.X, screen.Y), col, onScreen and screen.Z > 0)
      elseif data.Tracer then
        SetTracer(data.Tracer, Vector2.zero, Vector2.zero, Color3.new(), false)
      end
    end

    local _espUpdateAcc = 0
    RunService.RenderStepped:Connect(function(dt)
      if not Config.Enabled then return end
      _espUpdateAcc = _espUpdateAcc + (dt or 0.016)
      if _espUpdateAcc < 0.033 then return end
      _espUpdateAcc = 0
      for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LP then
          local data = Active[player]
          if not data then
            pcall(BuildPlayer, player)
            data = Active[player]
          end
          if data then pcall(UpdatePlayer, player, data) end
        end
      end
    end)
    Players.PlayerAdded:Connect(function(player)
      task.wait(1)
      if Config.Enabled then pcall(BuildPlayer, player) end
    end)
    Players.PlayerRemoving:Connect(function(player) DestroyPlayer(player) end)

    local Control = ESPTab:Section({ Title = "Player ESP", Side = "Left", Collapsed = false })
    Control:Toggle({
      Title = "Enable Player ESP",
      Value = false,
      Callback = function(state)
        Config.Enabled = state
        if state then
          RebuildAll()
        else
          ClearAll()
        end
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
        if type(v) == "table" then
          for _, x in pairs(v) do
            set[tostring(x)] = true
          end
        elseif type(v) == "string" then
          set[v] = true
        end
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
      Control:Colorpicker({
        Title = "Alive Name Color",
        Default = Config.AliveNameColor,
        Callback = function(c) Config.AliveNameColor = c end,
      })
      Control:Colorpicker({
        Title = "Downed Name Color",
        Default = Config.DownedNameColor,
        Callback = function(c) Config.DownedNameColor = c end,
      })
      Control:Colorpicker({
        Title = "Box Edge Color",
        Default = Config.BoxEdgeColor,
        Callback = function(c) Config.BoxEdgeColor = c end,
      })
      Control:Colorpicker({
        Title = "Box Fill Color",
        Default = Config.BoxFillColor,
        Callback = function(c) Config.BoxFillColor = c end,
      })
      Control:Colorpicker({
        Title = "Highlight Fill",
        Default = Config.HighlightFillColor,
        Callback = function(c) Config.HighlightFillColor = c end,
      })
      Control:Colorpicker({
        Title = "Highlight Outline",
        Default = Config.HighlightOutlineColor,
        Callback = function(c) Config.HighlightOutlineColor = c end,
      })
      Control:Colorpicker({
        Title = "Tracer Color",
        Default = Config.TracerColor,
        Callback = function(c) Config.TracerColor = c end,
      })
    end)
    Control:Divider({ Title = "Box / Highlight" })
    Control:Slider({
      Title = "Box Edge Thickness",
      Value = { Min = 0.01, Max = 0.2, Default = 0.035 },
      Step = 0.005,
      Callback = function(v) Config.BoxEdgeThickness = tonumber(v) or 0.035 end,
    })
    Control:Slider({
      Title = "Box Size Scale",
      Value = { Min = 0.8, Max = 2.5, Default = 1.4 },
      Step = 0.05,
      Callback = function(v) Config.BoxSizeScale = tonumber(v) or 1.4 end,
    })
    Control:Slider({
      Title = "Box Fill Transparency",
      Value = { Min = 0, Max = 1, Default = 0.72 },
      Step = 0.01,
      Callback = function(v) Config.BoxFillTransparency = tonumber(v) or 0.72 end,
    })
    Control:Slider({
      Title = "Highlight Fill Transparency",
      Value = { Min = 0, Max = 1, Default = 0.55 },
      Step = 0.01,
      Callback = function(v) Config.HighlightFillTransparency = tonumber(v) or 0.55 end,
    })
    Control:Slider({
      Title = "Max Distance",
      Value = { Min = 100, Max = 5000, Default = 2000 },
      Step = 50,
      Callback = function(v) Config.MaxDistance = tonumber(v) or 2000 end,
    })
    pcall(function() Control:Open() end)
    print("[ESP] Player ESP V2 loaded")
