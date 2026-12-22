-- agent Neo studio | Improve layout flow: extras/state_and_gui.lua
-- agent Neo studio | Improve responsiveness: extras/state_and_gui.lua
task.spawn(function()
  local PREMIUM = true
  local Players = game:GetService("Players")
  local RunService = game:GetService("RunService")
  local UIS = game:GetService("UserInputService")
  local StatsSvc = game:GetService("Stats")
  local LP = Players.LocalPlayer

  local t0 = os.clock()
  while not getgenv().NeoAllLoaded and os.clock() - t0 < 120 do
    task.wait(0.5)
  end
  task.wait(1.5)
  local Tabs = getgenv().Tabs
  if not (Tabs and Tabs.Misc and Tabs.ESP) then return end

  local function notify(title, content, dur)
    pcall(function()
      local W = getgenv().WindUI
      if W and W.Notify then W:Notify({ Title = title, Content = content, Duration = dur or 3 }) end
    end)
  end
  local function lazy(s)
    if getgenv().NeoLazyWait then
      getgenv().NeoLazyWait(s)
    else
      task.wait(s)
    end
  end

  local S = {
    speed = false,
    trainer = false,
    round = false,
    downedList = false,
    downedArrow = false,
    radar = false,
    alert = false,
    radarRange = 250,
    alertDist = 60,
  }
  local D = { bots = {}, downed = {}, alive = 0, downedCount = 0 }
  local peak, streak, best = 0, 0, 0
  local fpsAvg = 1 / 60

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
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 8)
    c.Parent = f
    local st = Instance.new("UIStroke")
    st.Color = Color3.fromRGB(130, 100, 255)
    st.Transparency = 0.35
    st.Parent = f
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
    ui.speedL =
      mkLabel(ui.speedP, UDim2.fromOffset(10, 2), UDim2.new(1, -20, 0, 30), "SPEED 0.0", Color3.fromRGB(255, 255, 255), 22)
    ui.peakL =
      mkLabel(ui.speedP, UDim2.fromOffset(10, 30), UDim2.new(1, -20, 0, 18), "PEAK 0.0", Color3.fromRGB(170, 150, 255), 13)
    ui.trainP = mkPanel(UDim2.new(0.5, -95, 0, 66), UDim2.fromOffset(190, 46))
    ui.trainL = mkLabel(
      ui.trainP,
      UDim2.fromOffset(10, 2),
      UDim2.new(1, -20, 0, 24),
      "BHOP: jump on landing",
      Color3.fromRGB(255, 255, 255),
      15
    )
    ui.trainS = mkLabel(
      ui.trainP,
      UDim2.fromOffset(10, 26),
      UDim2.new(1, -20, 0, 16),
      "STREAK 0  |  BEST 0",
      Color3.fromRGB(170, 150, 255),
      12
    )
    ui.roundP = mkPanel(UDim2.new(1, -196, 0, 72), UDim2.fromOffset(188, 78))
    ui.roundA = mkLabel(
      ui.roundP,
      UDim2.fromOffset(10, 4),
      UDim2.new(1, -20, 0, 20),
      "ALIVE 0   DOWNED 0",
      Color3.fromRGB(120, 255, 160),
      14
    )
    ui.roundB = mkLabel(
      ui.roundP,
      UDim2.fromOffset(10, 28),
      UDim2.new(1, -20, 0, 20),
      "NEXTBOTS 0",
      Color3.fromRGB(255, 110, 110),
      14
    )
    ui.roundC = mkLabel(
      ui.roundP,
      UDim2.fromOffset(10, 52),
      UDim2.new(1, -20, 0, 20),
      "PING 0ms   FPS 0",
      Color3.fromRGB(190, 190, 255),
      13
    )
    ui.downP = mkPanel(UDim2.new(1, -196, 0, 156), UDim2.fromOffset(188, 84))
    ui.downT = mkLabel(
      ui.downP,
      UDim2.fromOffset(10, 3),
      UDim2.new(1, -20, 0, 16),
      "DOWNED TEAMMATES",
      Color3.fromRGB(120, 255, 160),
      12
    )
    ui.downL = {}
    for i = 1, 3 do
      ui.downL[i] =
        mkLabel(ui.downP, UDim2.fromOffset(10, 4 + i * 20), UDim2.new(1, -20, 0, 18), "", Color3.new(1, 1, 1), 13)
    end
    ui.arrows = {}
    for i = 1, 6 do
      ui.arrows[i] = mkArrow(Color3.fromRGB(255, 70, 70))
    end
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
