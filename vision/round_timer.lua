-- agent Neo studio | Refine layout: vision/round_timer.lua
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
    if inst:IsA("LayerCollector") or inst:IsA("ScreenGui") then inst.Enabled = true end
  end)
  pcall(function()
    if inst:IsA("GuiObject") then inst.Visible = true end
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
      if d.Name == "Timer" and d:IsA("TextLabel") then forceNodeVisible(d) end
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
  Callback = function(state) setTimerForce(state) end,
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
  end,
})
pcall(function() TimerSection:Open() end)
end
end)
