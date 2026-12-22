-- agent Neo studio | Update panel: vision/nextbot_esp.lua
local NextbotSection = Tabs.ESP:Section({ Title = "Nextbot ESP", Side = "Right", Collapsed = false })
local BotCfg = getgenv().NeoNextbotESP or {}
getgenv().NeoNextbotESP = BotCfg
local function botDefault(k, v)
  if BotCfg[k] == nil then BotCfg[k] = v end
end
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
local function isNextbot(model) return model ~= nil and model:IsA("Model") and model:GetAttribute("Team") == "Nextbot" end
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
  for model in pairs(Bots) do
    destroyBot(model)
  end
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
  if not root or not model.Parent then
    destroyBot(model)
    return
  end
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
    if d.BoxPack then
      pcall(function() d.BoxPack:Destroy() end)
      d.BoxPack = nil
    end
    if d.Tracer then SetTracer(d.Tracer, Vector2.zero, Vector2.zero, Color3.new(), false) end
    return
  end

  if BotCfg.ShowName then
    if not d.NameGui or not d.NameGui.Parent then
      d.NameGui, d.Label = createBotNameGui(root)
    end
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
  local updAcc = 0
  botConn = RunService.RenderStepped:Connect(function(dt)
    if not BotCfg.Enabled then return end
    dt = dt or 0.016
    botAcc = botAcc + dt
    if botAcc >= BOT_SCAN then
      botAcc = 0
      pcall(scanBots)
    end
    updAcc = updAcc + dt
    if updAcc < 0.033 then return end
    updAcc = 0
    botPhase = (((tick() * 0.85) % 1) * 2) - 1
    for m, d in pairs(Bots) do
      pcall(updateBot, m, d)
    end
  end)
end
local function stopBots()
  _G.NextbotESPRunning = false
  if botConn then
    pcall(function() botConn:Disconnect() end)
    botConn = nil
  end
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
    if BotCfg.Enabled then
      startBots()
    else
      stopBots()
    end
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
    if type(v) == "table" then
      for _, x in pairs(v) do
        set[tostring(x)] = true
      end
    elseif type(v) == "string" then
      set[v] = true
    end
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
  NextbotSection:Colorpicker({
    Title = "Name Color",
    Default = BotCfg.NameColor,
    Callback = function(c) BotCfg.NameColor = c end,
  })
  NextbotSection:Colorpicker({
    Title = "Name Dark Color",
    Default = BotCfg.NameDark,
    Callback = function(c) BotCfg.NameDark = c end,
  })
  NextbotSection:Colorpicker({
    Title = "Box Edge Color",
    Default = BotCfg.BoxEdgeColor,
    Callback = function(c) BotCfg.BoxEdgeColor = c end,
  })
  NextbotSection:Colorpicker({
    Title = "Box Fill Color",
    Default = BotCfg.BoxFillColor,
    Callback = function(c) BotCfg.BoxFillColor = c end,
  })
  NextbotSection:Colorpicker({
    Title = "Highlight Fill",
    Default = BotCfg.HighlightFillColor,
    Callback = function(c) BotCfg.HighlightFillColor = c end,
  })
  NextbotSection:Colorpicker({
    Title = "Highlight Outline",
    Default = BotCfg.HighlightOutlineColor,
    Callback = function(c) BotCfg.HighlightOutlineColor = c end,
  })
  NextbotSection:Colorpicker({
    Title = "Tracer Color",
    Default = BotCfg.TracerColor,
    Callback = function(c) BotCfg.TracerColor = c end,
  })
end)
NextbotSection:Divider({ Title = "Box / Highlight" })
NextbotSection:Slider({
  Title = "Box Edge Thickness",
  Value = { Min = 0.01, Max = 0.2, Default = BotCfg.BoxEdgeThickness },
  Step = 0.005,
  Callback = function(v) BotCfg.BoxEdgeThickness = tonumber(v) or 0.035 end,
})
NextbotSection:Slider({
  Title = "Box Size Scale",
  Value = { Min = 0.8, Max = 3, Default = BotCfg.BoxSizeScale },
  Step = 0.05,
  Callback = function(v) BotCfg.BoxSizeScale = tonumber(v) or 1.4 end,
})
NextbotSection:Slider({
  Title = "Box Fill Transparency",
  Value = { Min = 0, Max = 1, Default = BotCfg.BoxFillTransparency },
  Step = 0.01,
  Callback = function(v) BotCfg.BoxFillTransparency = tonumber(v) or 0.72 end,
})
NextbotSection:Slider({
  Title = "Highlight Fill Transparency",
  Value = { Min = 0, Max = 1, Default = BotCfg.HighlightFillTransparency },
  Step = 0.01,
  Callback = function(v) BotCfg.HighlightFillTransparency = tonumber(v) or 0.55 end,
})
NextbotSection:Slider({
  Title = "Max Distance",
  Value = { Min = 100, Max = 5000, Default = BotCfg.MaxDistance },
  Step = 50,
  Callback = function(v) BotCfg.MaxDistance = tonumber(v) or 2000 end,
})
NextbotSection:Button({
  Title = "Rescan Nextbots",
  Callback = function()
    local n = 0
    local folder = workspace:FindFirstChild("Players")
    if folder then
      for _, m in ipairs(folder:GetChildren()) do
        if isNextbot(m) then n = n + 1 end
      end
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
