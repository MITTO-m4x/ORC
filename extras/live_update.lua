-- agent Neo studio | Refine animations: extras/live_update.lua
-- agent Neo studio | Update layout: extras/live_update.lua
local conn, acc = nil, 0
local landedAt, wasGround = 0, false
local lastBeep = 0

local function placeArrow(box, cam, worldPos, dist, range, nearColor, farColor)
  local sp, on = cam:WorldToViewportPoint(worldPos)
  if on and sp.Z > 0 then
    box.Visible = false
    return
  end
  local rel = cam.CFrame:PointToObjectSpace(worldPos)
  local ang = math.atan2(rel.X, -rel.Z)
  local vp = cam.ViewportSize
  box.Position = UDim2.fromOffset(vp.X / 2 + math.sin(ang) * vp.X * 0.42, vp.Y / 2 - math.cos(ang) * vp.Y * 0.36)
  local a, d = box:FindFirstChild("A"), box:FindFirstChild("D")
  if a then
    a.Rotation = math.deg(ang)
    local k = math.clamp(dist / range, 0, 1)
    a.TextColor3 = nearColor:Lerp(farColor, k)
    a.TextSize = 22 + (1 - k) * 14
  end
  if d then d.Text = tostring(math.floor(dist)) end
  box.Visible = true
end

local _hudAcc = 0
local function frame(dt)
  fpsAvg = fpsAvg * 0.9 + dt * 0.1
  if not (S.speed or S.trainer or S.round or S.downedList or S.downedArrow or S.radar or S.alert) then return end
  _hudAcc = _hudAcc + (dt or 0.016)
  if _hudAcc < 0.066 then return end
  dt = _hudAcc
  _hudAcc = 0
  ensureGui()
  local root, hum = myParts()
  local cam = workspace.CurrentCamera
  acc = acc + dt
  if acc >= 0.5 then
    acc = 0
    if S.round or S.downedList or S.downedArrow or S.radar or S.alert then pcall(refreshData) end
  end

  ui.speedP.Visible = S.speed
  if S.speed and root then
    local v = root.AssemblyLinearVelocity
    local sp = Vector3.new(v.X, 0, v.Z).Magnitude
    if sp > peak then peak = sp end
    ui.speedL.Text = string.format("SPEED %.1f", sp)
    ui.peakL.Text = string.format("PEAK %.1f", peak)
    ui.speedL.TextColor3 = Color3.fromRGB(255, 255, 255):Lerp(Color3.fromRGB(120, 255, 160), math.clamp(sp / 80, 0, 1))
  end

  ui.trainP.Visible = S.trainer
  if S.trainer and hum then
    local ground = hum.FloorMaterial ~= Enum.Material.Air
    if ground and not wasGround then landedAt = os.clock() end
    wasGround = ground
  end

  ui.roundP.Visible = S.round
  if S.round then
    ui.roundA.Text = string.format("ALIVE %d   DOWNED %d", D.alive, D.downedCount)
    ui.roundB.Text = string.format("NEXTBOTS %d", #D.bots)
    local ping = 0
    pcall(function() ping = math.floor(StatsSvc.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
    ui.roundC.Text = string.format("PING %dms   FPS %d", ping, math.floor(1 / math.max(fpsAvg, 0.001)))
  end

  ui.downP.Visible = S.downedList
  if S.downedList then
    for i = 1, 3 do
      local e = D.downed[i]
      ui.downL[i].Text = e and string.format("%s  %dm", e.name, math.floor(e.dist)) or ""
    end
    if #D.downed == 0 then ui.downL[1].Text = "nobody is downed" end
  end
  local nearest = D.downed[1]
  if S.downedArrow and nearest and cam then
    placeArrow(
      ui.downArrow,
      cam,
      nearest.pos,
      nearest.dist,
      150,
      Color3.fromRGB(90, 255, 140),
      Color3.fromRGB(90, 255, 140)
    )
  else
    ui.downArrow.Visible = false
  end

  local nearBot = math.huge
  if (S.radar or S.alert) and root and cam then
    local list = {}
    for _, r in ipairs(D.bots) do
      if r.Parent then
        local d = (r.Position - root.Position).Magnitude
        if d < nearBot then nearBot = d end
        if d <= S.radarRange then list[#list + 1] = { r = r, d = d } end
      end
    end
    table.sort(list, function(a, b) return a.d < b.d end)
    for i = 1, #ui.arrows do
      local e = list[i]
      if S.radar and e then
        placeArrow(
          ui.arrows[i],
          cam,
          e.r.Position,
          e.d,
          S.radarRange,
          Color3.fromRGB(255, 50, 50),
          Color3.fromRGB(255, 200, 80)
        )
      else
        ui.arrows[i].Visible = false
      end
    end
  else
    for i = 1, #ui.arrows do
      ui.arrows[i].Visible = false
    end
  end
  if S.alert and nearBot <= S.alertDist then
    local k = 1 - (nearBot / S.alertDist)
    ui.vig.Visible = true
    ui.vig.BackgroundTransparency = 0.93 - 0.18 * k * (0.6 + 0.4 * math.sin(os.clock() * (6 + 8 * k)))
    local gap = math.clamp(0.9 - 0.75 * k, 0.12, 0.9)
    if os.clock() - lastBeep >= gap then
      lastBeep = os.clock()
      ui.ping.PlaybackSpeed = 1 + 0.9 * k
      ui.ping:Play()
    end
  elseif ui.vig then
    ui.vig.Visible = false
  end
end

local function sync()
  local any = S.speed or S.trainer or S.round or S.downedList or S.downedArrow or S.radar or S.alert
  if any and not conn then
    ensureGui()
    conn = RunService.RenderStepped:Connect(function(dt) pcall(frame, dt) end)
  elseif not any and conn then
    conn:Disconnect()
    conn = nil
    if gui then
      for _, k in ipairs({ "speedP", "trainP", "roundP", "downP", "downArrow", "vig" }) do
        if ui[k] then ui[k].Visible = false end
      end
      for _, a in ipairs(ui.arrows or {}) do
        a.Visible = false
      end
    end
  end
end

UIS.JumpRequest:Connect(function()
  if not S.trainer or not ui.trainL then return end
  local dt = os.clock() - landedAt
  if dt > 0.6 then return end
  local txt, col
  if dt <= 0.06 then
    txt, col = "PERFECT", Color3.fromRGB(120, 255, 160)
    streak = streak + 1
  elseif dt <= 0.14 then
    txt, col = "GOOD", Color3.fromRGB(255, 230, 110)
    streak = streak + 1
  else
    txt, col = "LATE", Color3.fromRGB(255, 100, 100)
    streak = 0
  end
  if streak > best then best = streak end
  ui.trainL.Text = string.format("%s  %dms", txt, math.floor(dt * 1000))
  ui.trainL.TextColor3 = col
  ui.trainS.Text = string.format("STREAK %d  |  BEST %d", streak, best)
end)
