-- agent Neo studio | Update dependencies: vision/ticket_esp.lua
local TicketSection = Tabs.ESP:Section({ Title = "Ticket ESP", Side = "Right", Collapsed = false })
local TK = {
  running = false,
  color = Color3.fromRGB(255, 165, 0),
  maxDist = 2000,
  inst = {},
  conn = nil,
  acc = 0,
  folderConns = nil,
}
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
  for _, c in ipairs(TK.folderConns) do
    if c then c:Disconnect() end
  end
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
    for _, inst in ipairs(folder:GetChildren()) do
      tkCreate(inst)
    end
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
  if TK.conn then
    TK.conn:Disconnect()
    TK.conn = nil
  end
  tkUnbind()
  tkClear()
end
TicketSection:Toggle({
  Title = "Ticket ESP",
  Value = false,
  Callback = function(state)
    if state then
      tkStart()
    else
      tkStop()
    end
  end,
})
pcall(function()
  TicketSection:Colorpicker({ Title = "Ticket Color", Default = TK.color, Callback = function(c) TK.color = c end })
end)
TicketSection:Slider({
  Title = "Ticket Max Distance",
  Value = { Min = 100, Max = 5000, Default = TK.maxDist },
  Step = 50,
  Callback = function(v) TK.maxDist = tonumber(v) or 2000 end,
})
pcall(function() TicketSection:Open() end)
