-- agent Neo studio | UI polish: survival/carry_and_revive.lua
local InteractionsSection = Tabs.Misc:Section({
  Title = "Interactions",
  Side = "Left",
  Collapsed = false,
})
getgenv().AutoCarryEnabled = false
getgenv().AutoReviveEnabled = false
getgenv().AutoInteractDelay = 0.05
getgenv().NeoCarryRange = 30
getgenv().NeoCarryInterval = 0.05
local carryFloatingGui = nil
local reviveFloatingGui = nil

do

  local LP = LocalPlayer or Players.LocalPlayer

  local InteractRemote = nil
  local lastChars, lastCharsAt = nil, 0

  local isHolding = false
  local holdConfirmedAt = 0
  local lastCarryFireAt = 0
  local lastReviveFireAt = 0
  local lastAttemptTag = nil
  local carryConn = nil

  getgenv().AutoCarryEnabled = getgenv().AutoCarryEnabled == true
  getgenv().AutoReviveEnabled = getgenv().AutoReviveEnabled == true
  getgenv().NeoCarryRange = tonumber(getgenv().NeoCarryRange) or 30
  getgenv().NeoCarryInterval = tonumber(getgenv().NeoCarryInterval) or 0.05

  local function isMobile()
    if getgenv().NeoIsMobileDevice then
      local ok, v = pcall(getgenv().NeoIsMobileDevice)
      if ok then return v == true end
    end
    local m = false
    pcall(function() m = game:GetService("UserInputService").TouchEnabled == true end)
    return m
  end

  local function FindCharService() return NeoCharService() end
  task.defer(FindCharService)

  local function GetInteract()
    if InteractRemote and InteractRemote.Parent then return InteractRemote end
    InteractRemote = nil
    pcall(function()
      local ev = getgenv().NeoEventsProxy
      local r = ev and ev:FindFirstChild("Interact")
      if r then InteractRemote = r end
    end)
    return InteractRemote
  end

  local function GetChars()
    local now = tick()
    if lastChars and (now - lastCharsAt) < 0.05 then return lastChars end
    local cs = FindCharService()
    if not cs then return lastChars end
    local ok, chars = pcall(function() return cs:GetCharacters() end)
    if ok and type(chars) == "table" then
      lastChars, lastCharsAt = chars, now
      return chars
    end
    return lastChars
  end

  local function localStateIsCarry(chars)
    if type(chars) ~= "table" then return false end
    for i = 1, #chars do
      local v = chars[i]
      if type(v) == "table" and v.Local and type(v.State) == "table" then
        local st
        pcall(function() st = v.State.State end)
        if st == "CarryIdle" or st == "CarryMove" then return true end
      end
    end
    return false
  end

  local function dataRegistryCarrying()

    local yes = false
    pcall(function()
      if getgenv().DataRegistry and type(getgenv().DataRegistry.Get) == "function" then
        local c = getgenv().DataRegistry:Get("Carrying")
        if c ~= nil and c ~= false and c ~= 0 then yes = true end
      end
    end)
    if yes then return true end
    pcall(function()
      local cs = FindCharService()
      if not cs then return end

      local chars = GetChars()
      if type(chars) ~= "table" then return end
      for i = 1, #chars do
        local v = chars[i]
        if type(v) == "table" and v.Local then
          if v.DataRegistry and type(v.DataRegistry.Get) == "function" then
            local c = v.DataRegistry:Get("Carrying")
            if c ~= nil and c ~= false and c ~= 0 then yes = true end
          end
          if v.Carrying ~= nil and v.Carrying ~= false and v.Carrying ~= 0 then yes = true end
          break
        end
      end
    end)
    return yes
  end

  local function uncarryIconVisible()
    local yes = false
    pcall(function()
      local pg = LP:FindFirstChild("PlayerGui")
      if not pg then return end
      local node = pg:FindFirstChild("Game")
      node = node and node:FindFirstChild("HUD")
      node = node and node:FindFirstChild("Mobile")
      node = node and node:FindFirstChild("Center")
      node = node and node:FindFirstChild("Interact")
      node = node and node:FindFirstChild("Interact")
      if not node then return end
      local icon = node:FindFirstChild("UncarryIcon")
      if icon and icon.Visible then yes = true end
    end)
    return yes
  end

  local function refreshHolding(chars)
    local a = localStateIsCarry(chars)
    local b = dataRegistryCarrying()
    local c = uncarryIconVisible()
    local nowHold = a or b or c
    if nowHold and not isHolding then holdConfirmedAt = tick() end
    isHolding = nowHold
    carryActive = nowHold
    return nowHold
  end

  getgenv().NeoIsCarrying = function() return refreshHolding(GetChars() or {}) end

  getgenv().NeoFireUncarry = function()
    local interact = GetInteract()
    if not interact then return end

    if isHolding and (tick() - holdConfirmedAt) < 0.6 then return false end
    pcall(function() interact:FireServer("Carry") end)
    return true
  end

  getgenv().NeoFireCarryTag = function(tag)
    local interact = GetInteract()
    if not interact or tag == nil then return end
    if isHolding then return end
    pcall(function() interact:FireServer("Carry", tag) end)
  end

  local carrySM = {
    phase = "idle",
    tag = nil,
    at = 0,
    coolUntil = 0,
  }

  local function mobileCarryButtonVisible()
    local yes = false
    pcall(function()
      local node = getgenv().NeoGetMobileInteractFrame and getgenv().NeoGetMobileInteractFrame()
      if not node then return end
      for _, name in ipairs({ "CarryIcon", "Carry", "ReviveIcon", "Revive", "UncarryIcon" }) do
        local b = node:FindFirstChild(name, true)
        if b and b:IsA("GuiObject") and b.Visible then
          yes = true
          break
        end
      end
    end)
    return yes
  end

  local function fireCarryOnce(tag, interact)
    if tag == nil then return end
    if type(tag) ~= "string" and type(tag) ~= "number" then return end
    lastCarryFireAt = tick()
    lastAttemptTag = tag
    getgenv().NeoCarryEntityId = tag
    if getgenv().NeoDoCarry then
      pcall(function() getgenv().NeoDoCarry(tag) end)
    elseif interact then
      pcall(function() interact:FireServer("Carry", tag) end)
    end
  end

  local function tryAutoCarry()
    if not getgenv().AutoCarryEnabled then
      isHolding = false
      carrySM.phase = "idle"
      carrySM.tag = nil
      return
    end
    if getgenv().CarrySlingBusy or getgenv().CarryArcBusy then return end

    local interact = GetInteract()
    if not interact then return end
    local char = LP.Character
    local myRoot = char and char:FindFirstChild("HumanoidRootPart")
    if not myRoot then return end
    local chars = GetChars()
    if not chars then return end

    if refreshHolding(chars) then
      carrySM.phase = "idle"
      carrySM.tag = nil
      return
    end

    local now = tick()
    if now < (carrySM.coolUntil or 0) then return end

    if carrySM.phase == "after1" then
      local waitConfirm = isMobile() and 0.25 or 0.40
      if (now - carrySM.at) < waitConfirm then return end
      if refreshHolding(chars) then
        carrySM.phase = "idle"
        carrySM.tag = nil
        return
      end

      if carrySM.tag then
        fireCarryOnce(carrySM.tag, interact)
        carrySM.phase = "after2"
        carrySM.at = now
      else
        carrySM.phase = "idle"
      end
      return
    end

    if carrySM.phase == "after2" then
      local waitConfirm = isMobile() and 0.30 or 0.45
      if (now - carrySM.at) < waitConfirm then return end
      if refreshHolding(chars) then
        carrySM.phase = "idle"
        carrySM.tag = nil
        return
      end

      carrySM.phase = "cool"
      carrySM.coolUntil = now + (isMobile() and 0.8 or 1.4)
      carrySM.tag = nil
      carrySM.phase = "idle"
      return
    end

    local detectRange = tonumber(getgenv().NeoCarryRange) or 30

    local fireRange = tonumber(getgenv().NeoCarryFireRange)
    if not fireRange then fireRange = math.clamp(detectRange * 0.4, 8, 14) end
    fireRange = math.min(fireRange, detectRange)

    local bestTag, bestDist = nil, detectRange
    for i = 1, #chars do
      local v = chars[i]
      if type(v) == "table" and v.Done and not v.Local and v.Tag and v.PrimaryPart then
        local downed = false
        pcall(function() downed = type(v.State) == "table" and v.State.State == "Downed" end)
        if downed then
          local d = 1e9
          pcall(function() d = (v.PrimaryPart.Position - myRoot.Position).Magnitude end)
          if d < bestDist then
            bestDist = d
            bestTag = v.Tag
          end
        end
      end
    end
    if not bestTag then
      carrySM.phase = "idle"
      carrySM.tag = nil
      return
    end

    if bestDist > fireRange then
      carrySM.phase = "waitClose"
      carrySM.tag = bestTag
      return
    end

    local method = "remote"
    pcall(function()
      if getgenv().NeoGetInteractMethod then method = getgenv().NeoGetInteractMethod() end
    end)
    if method == "ui" and not mobileCarryButtonVisible() then

      return
    end

    fireCarryOnce(bestTag, interact)
    carrySM.phase = "after1"
    carrySM.tag = bestTag
    carrySM.at = now
  end

  local reviveHold, reviveCooldownUntil = nil, 0
  local function GetReviveLength()
    local len = 1.5
    pcall(function()
      local svc = NeoCharService()
      local me = svc:GetLocalCharacter()
      local v = me and me.DataRegistry and me.DataRegistry:Get("ReviveLength")
      if type(v) == "number" and v > 0 and v < 10 then len = v end
    end)
    return len
  end
  getgenv().NeoReviveOpts = { teleport = false, returnBack = false, skipDanger = false, dangerRadius = 45 }
  local reviveTaskBusy = false

  local function charIsDowned(c)
    local d = false
    pcall(function() d = type(c.State) == "table" and c.State.State == "Downed" end)
    return d
  end
  local function nextbotNear(pos, radius)
    local pf = workspace:FindFirstChild("Players")
    if not pf then return false end
    for _, m in ipairs(pf:GetChildren()) do
      if m:GetAttribute("Team") == "Nextbot" then
        local part = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
        if part and (part.Position - pos).Magnitude <= radius then return true end
      end
    end
    return false
  end

  local function runRevive(c, tag, interact, optsIn)
    local opts = optsIn or getgenv().NeoReviveOpts
    local isActive = opts.active or function() return getgenv().AutoReviveEnabled end
    local char = LP.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local target = c.PrimaryPart
    if not (root and target) then return end
    local origin = root.CFrame
    local moved = false
    local dist0 = (root.Position - target.Position).Magnitude
    if dist0 > 6 then
      if not opts.teleport then
        if dist0 > 10 then return end
      else
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = target.CFrame * CFrame.new(0, 0, 2)
        moved = true
        task.wait(0.06)
      end
    end
    pcall(function()
      local IS = require(RS.Services.Asset.InteractionService)
      if IS and IS.Update then IS:Update() end
    end)
    pcall(function() interact:FireServer("Revive", tag, true) end)
    local len = GetReviveLength() + 0.08
    local t0 = os.clock()
    local completed = true
    while os.clock() - t0 < len do
      if not isActive() or not charIsDowned(c) then
        completed = false
        break
      end
      local r2 = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
      local tp = c.PrimaryPart
      if not (r2 and tp) then
        completed = false
        break
      end
      if opts.teleport and (r2.Position - tp.Position).Magnitude > 6 then
        r2.AssemblyLinearVelocity = Vector3.zero
        r2.CFrame = tp.CFrame * CFrame.new(0, 0, 2)
      end
      task.wait(0.05)
    end
    if completed then
      pcall(function() interact:FireServer("Revive", tag) end)
      local resend = 0
      local deadline = os.clock() + 0.6
      while os.clock() < deadline and charIsDowned(c) and resend < 2 do
        task.wait(0.2)
        if charIsDowned(c) then
          pcall(function() interact:FireServer("Revive", tag) end)
          resend = resend + 1
        end
      end
    end
    if moved and opts.returnBack then
      local r3 = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
      if r3 then
        r3.AssemblyLinearVelocity = Vector3.zero
        r3.CFrame = origin
      end
    end
  end

  getgenv().NeoRevive = {
    Run = runRevive,
    IsDowned = charIsDowned,
    NextbotNear = nextbotNear,
    GetChars = function() return GetChars() end,
    GetInteract = function() return GetInteract() end,
  }

  local function tryAutoRevive()
    if not getgenv().AutoReviveEnabled then return end
    if getgenv().CarrySlingBusy or getgenv().CarryArcBusy then return end
    if isHolding or reviveTaskBusy then return end

    local interact = GetInteract()
    if not interact then return end
    local char = LP.Character
    local myRoot = char and char:FindFirstChild("HumanoidRootPart")
    if not myRoot then return end
    local chars = GetChars()
    if not chars then return end
    local opts = getgenv().NeoReviveOpts

    local range = opts.teleport and 600 or 10
    local bestTag, bestChar, bestDist = nil, nil, range
    for i = 1, #chars do
      local v = chars[i]
      if type(v) == "table" and v.Done and not v.Local and v.Tag and v.PrimaryPart and charIsDowned(v) then
        local d = 1e9
        pcall(function() d = (v.PrimaryPart.Position - myRoot.Position).Magnitude end)
        if d < bestDist then
          local safe = true
          if opts.skipDanger then
            local okp, pos = pcall(function() return v.PrimaryPart.Position end)
            if okp and nextbotNear(pos, tonumber(opts.dangerRadius) or 45) then safe = false end
          end
          if safe then
            bestDist, bestTag, bestChar = d, v.Tag, v
          end
        end
      end
    end
    if not bestTag then return end

    local now = tick()
    local isUI = getgenv().NeoGetInteractMethod and getgenv().NeoGetInteractMethod() == "ui"
    if isUI and bestDist <= 8 then
      if (now - lastReviveFireAt) < 0.12 then return end
      lastReviveFireAt = now
      if getgenv().NeoDoRevive then pcall(function() getgenv().NeoDoRevive(bestTag) end) end
      return
    end
    if now < reviveCooldownUntil then return end
    reviveTaskBusy = true
    task.spawn(function()
      pcall(runRevive, bestChar, bestTag, interact)
      reviveTaskBusy = false
      reviveCooldownUntil = tick() + 0.25
    end)
  end

  local acc = 0
  if getgenv().InteractConnection then
    pcall(function() getgenv().InteractConnection:Disconnect() end)
    getgenv().InteractConnection = nil
  end
  getgenv().InteractConnection = RunService.Heartbeat:Connect(function(dt)
    if getgenv().CarrySlingBusy or getgenv().CarryArcBusy then return end
    local delay = tonumber(getgenv().NeoCarryInterval) or 0.05
    if not isMobile() and delay < 0.08 then delay = 0.08 end
    if delay < 0.04 then delay = 0.04 end
    acc = acc + (dt or 0.016)
    if acc < delay then return end
    acc = 0
    if getgenv().AutoCarryEnabled then
      pcall(tryAutoCarry)
    else
      isHolding = false
    end
    if getgenv().AutoReviveEnabled then pcall(tryAutoRevive) end
  end)

  local function applyAutoCarry() tryAutoCarry() end
  local function applyAutoRevive() tryAutoRevive() end
  getgenv().NeoTryAutoCarry = tryAutoCarry
  getgenv().NeoTryAutoRevive = tryAutoRevive
end

getgenv().NeoInteractMethod = getgenv().NeoInteractMethod or "Auto"

local function NeoIsMobileDevice()
  local mobile = false
  pcall(function()
    local lit = UIS:GetLastInputType()
    if lit == Enum.UserInputType.Touch then
      mobile = true
      return
    end

    if UIS.TouchEnabled then
      mobile = true
      return
    end
    if UIS.GyroscopeEnabled and not UIS.KeyboardEnabled then mobile = true end
  end)
  return mobile
end

local function NeoGetInteractMethod()
  local m = tostring(getgenv().NeoInteractMethod or "Auto")
  if m == "Remotes" or m == "Remote" then return "remote" end
  if m == "MobileUI" or m == "UI" or m == "Mobile" then return "ui" end
  return NeoIsMobileDevice() and "ui" or "remote"
end
getgenv().NeoGetInteractMethod = NeoGetInteractMethod
getgenv().NeoIsMobileDevice = NeoIsMobileDevice

local function NeoGetMobileInteractFrame()
  local pg = nil
  pcall(function() pg = LocalPlayer:FindFirstChild("PlayerGui") or LP:FindFirstChild("PlayerGui") end)
  if not pg then return nil end

  local path = nil
  pcall(
    function()
      path = pg:FindFirstChild("Game")
        and pg.Game:FindFirstChild("HUD")
        and pg.Game.HUD:FindFirstChild("Mobile")
        and pg.Game.HUD.Mobile:FindFirstChild("Center")
        and pg.Game.HUD.Mobile.Center:FindFirstChild("Interact")
        and pg.Game.HUD.Mobile.Center.Interact:FindFirstChild("Interact")
    end
  )
  if path then return path end

  local found = nil
  pcall(function()
    for _, d in ipairs(pg:GetDescendants()) do
      if d.Name == "UncarryIcon" or d.Name == "CarryIcon" then
        found = d.Parent
        break
      end
    end
  end)
  return found
end

local function NeoClickGuiButton(btn)
  if not btn then return false end
  local clicked = false
  pcall(function()
    if btn:IsA("GuiObject") and btn.Visible == false then return end

    if btn:IsA("GuiButton") then pcall(function() btn.Active = true end) end
    if firesignal then
      pcall(function() firesignal(btn.MouseButton1Down) end)
      pcall(function() firesignal(btn.MouseButton1Click) end)
      pcall(function() firesignal(btn.Activated) end)
      pcall(function() firesignal(btn.MouseButton1Up) end)
      clicked = true
    end
    local getevents = getconnections
    if getevents then
      for _, sigName in ipairs({ "MouseButton1Click", "Activated", "MouseButton1Down", "MouseButton1Up" }) do
        pcall(function()
          local sig = btn[sigName]
          if not sig then return end
          for _, conn in pairs(getevents(sig)) do
            if conn.Function then
              pcall(conn.Function)
              clicked = true
            end
            if conn.Fire then
              pcall(conn.Fire, conn)
              clicked = true
            end
          end
        end)
      end
    end
  end)
  return clicked
end

local function SmartClickMobileButton(buttonName)
  local frame = NeoGetMobileInteractFrame()
  if not frame then return false end
  local names = { buttonName }
  local lower = string.lower(tostring(buttonName or ""))

  if lower:find("carry", 1, true) and not lower:find("un", 1, true) then
    names = { "CarryIcon", "Carry", "CarryButton", "CarryBtn" }
  elseif lower:find("uncarry", 1, true) or lower:find("drop", 1, true) then
    names = { "UncarryIcon", "Uncarry", "DropIcon", "Drop" }
  elseif lower:find("revive", 1, true) then
    names = { "ReviveIcon", "Revive", "ReviveButton", "HelpIcon" }
  end
  for _, n in ipairs(names) do
    local btn = frame:FindFirstChild(n, true)
    if btn and NeoClickGuiButton(btn) then return true end
  end

  for _, d in ipairs(frame:GetDescendants()) do
    if d:IsA("GuiButton") or d:IsA("ImageButton") or d:IsA("TextButton") or d:IsA("ImageLabel") then
      local dn = string.lower(d.Name)
      for _, n in ipairs(names) do
        if dn == string.lower(n) or dn:find(string.lower(n), 1, true) then
          if NeoClickGuiButton(d) then return true end
        end
      end
    end
  end
  return false
end
getgenv().NeoSmartClickMobile = SmartClickMobileButton
getgenv().NeoGetMobileInteractFrame = NeoGetMobileInteractFrame

local function NeoValidateCarryTag(tag, force)
  if tag == nil then return false end
  local t = type(tag)
  if t ~= "string" and t ~= "number" then return false end
  if t == "string" and #tag < 1 then return false end
  if not force and getgenv().NeoIsCarrying then
    local ok, holding = pcall(getgenv().NeoIsCarrying)
    if ok and holding then return false end
  end
  return true
end

local function NeoHudPress(kind)

  local map = {
    carry = { "CarryIcon", "Carry", "CarryButton", "CarryBtn" },
    uncarry = { "UncarryIcon", "Uncarry", "DropIcon", "Drop", "ReleaseIcon" },
    revive = { "ReviveIcon", "Revive", "ReviveButton", "HelpIcon", "Help" },
  }
  local names = map[kind] or { kind }
  for _, n in ipairs(names) do
    if SmartClickMobileButton(n) then return true end
  end
  return false
end

local function NeoDoCarry(tag, force)
  local method = NeoGetInteractMethod()
  if method == "ui" then

    local ok = NeoHudPress("carry")
    if not ok and force then

      task.wait(0.05)
      ok = NeoHudPress("carry")
    end

    if not ok and tag ~= nil and NeoValidateCarryTag(tag, true) then
      pcall(function()
        local interact = getgenv().NeoEventsProxy.Interact
        interact:FireServer("Carry", tag)
      end)
      return true
    end
    return ok
  end
  if not NeoValidateCarryTag(tag, force) then return false end
  local interact = nil
  pcall(function() interact = getgenv().NeoEventsProxy and getgenv().NeoEventsProxy:FindFirstChild("Interact") end)
  if not interact then return false end
  local ok = pcall(function() interact:FireServer("Carry", tag) end)
  return ok == true
end

local function NeoDoUncarry()
  local method = NeoGetInteractMethod()
  if method == "ui" then

    local ok = NeoHudPress("uncarry")
    if not ok then
      task.wait(0.08)
      ok = NeoHudPress("uncarry")
    end

    if not ok then
      pcall(function()
        local interact = getgenv().NeoEventsProxy.Interact
        interact:FireServer("Carry")
      end)
    end
    return true
  end
  if getgenv().NeoFireUncarry then
    local ok = pcall(function() return getgenv().NeoFireUncarry() end)
    return ok
  end
  local ok = pcall(function()
    local interact = getgenv().NeoEventsProxy.Interact
    interact:FireServer("Carry")
  end)
  return ok == true
end

local function NeoDoRevive(tag)
  local method = NeoGetInteractMethod()
  if method == "ui" then

    return NeoHudPress("revive")
  end
  pcall(function()
    local interact = getgenv().NeoEventsProxy.Interact
    if not interact or tag == nil then return end
    interact:FireServer("Revive", tag, true)
    local holdLen = 1.5
    pcall(function()
      local svc = NeoCharService()
      local me = svc:GetLocalCharacter()
      local v = me and me.DataRegistry and me.DataRegistry:Get("ReviveLength")
      if type(v) == "number" and v > 0 and v < 10 then holdLen = v end
    end)
    task.delay(holdLen + 0.08, function()
      pcall(function() interact:FireServer("Revive", tag) end)
    end)
  end)
  return true
end
getgenv().NeoDoCarry = NeoDoCarry
getgenv().NeoDoUncarry = NeoDoUncarry
getgenv().NeoDoRevive = NeoDoRevive
getgenv().NeoHudPress = NeoHudPress

local function CreateCarryFloatingButton()
  if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
  return getgenv().NeoFloat.Create({
    Id = "Carry",
    Title = "CARRY",
    GetState = function() return getgenv().AutoCarryEnabled == true end,
    SetState = function(s) getgenv().AutoCarryEnabled = s == true end,
    SyncToggle = getgenv().CarryToggle,
  })
end
local function CreateReviveFloatingButton()
  if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
  return getgenv().NeoFloat.Create({
    Id = "Revive",
    Title = "REVIVE",
    GetState = function() return getgenv().AutoReviveEnabled == true end,
    SetState = function(s) getgenv().AutoReviveEnabled = s == true end,
    SyncToggle = getgenv().ReviveToggle,
  })
end
InteractionsSection:Divider({ Title = "Interaction Automation" })
pcall(function()
  InteractionsSection:Dropdown({
    Title = "Interact Method (Developer)",
    Values = { "Auto", "Remotes", "MobileUI" },
    Value = getgenv().NeoInteractMethod or "Auto",
    Callback = function(v) getgenv().NeoInteractMethod = v end,
  })
  InteractionsSection:Paragraph({
    Title = "Method help",
    Desc = "Auto = phone uses Carry/Uncarry/Revive HUD buttons (same smart close→press→retry). PC uses remotes. Remotes = always FireServer. MobileUI = force HUD buttons.",
  })
end)
getgenv().CarryToggle = InteractionsSection:Toggle({
  Title = "Auto Carry",
  Flag = "AutoCarryToggle",
  Value = false,
  Callback = function(state)
    getgenv().AutoCarryEnabled = state
    pcall(function() getgenv().NeoFloat.SetVisual("Carry") end)
  end,
})
InteractionsSection:Toggle({
  Title = "Show Carry Button",
  Flag = "CarryFloatingToggle",
  Value = false,
  Callback = function(state)
    if state then
      carryFloatingGui = CreateCarryFloatingButton()
      pcall(function() getgenv().NeoFloat.Bind("Carry", getgenv().CarryToggle) end)
    else
      if carryFloatingGui then
        pcall(function() carryFloatingGui:Destroy() end)
        carryFloatingGui = nil
      end
    end
  end,
})
AddFloatingLockToggle(InteractionsSection, " Lock Carry Floating Button", "CarryFloatingLock", "CarryFloatingButton")
pcall(function()
  if getgenv().NeoBuildNearbyCarry then getgenv().NeoBuildNearbyCarry(InteractionsSection) end
end)
getgenv().ReviveToggle = InteractionsSection:Toggle({
  Title = "Auto Revive",
  Flag = "AutoReviveToggle",
  Value = false,
  Callback = function(state)
    getgenv().AutoReviveEnabled = state
    pcall(function() getgenv().NeoFloat.SetVisual("Revive") end)
  end,
})
InteractionsSection:Toggle({
  Title = "Show Revive Button",
  Flag = "ReviveFloatingToggle",
  Value = false,
  Callback = function(state)
    if state then
      reviveFloatingGui = CreateReviveFloatingButton()
      pcall(function() getgenv().NeoFloat.Bind("Revive", getgenv().ReviveToggle) end)
    else
      if reviveFloatingGui then
        pcall(function() reviveFloatingGui:Destroy() end)
        reviveFloatingGui = nil
      end
    end
  end,
})
AddFloatingLockToggle(
  InteractionsSection,
  " Lock Revive Floating Button",
  "ReviveFloatingLock",
  "ReviveFloatingButton"
)

InteractionsSection:Input({
  Title = "Action Delay (s)",
  Flag = "ActionDelayInput",
  Placeholder = "0.0001",
  Value = tostring(getgenv().AutoInteractDelay),
  Callback = function(val)
    local n = tonumber(val)
    if n and n >= 0 then
      getgenv().AutoInteractDelay = n
      getgenv().NeoCarryInterval = n
    end
  end,
})
pcall(function()
  InteractionsSection:Slider({
    Title = "Detect Range",
    Flag = "NeoCarryRange",
    Value = 30,
    Min = 5,
    Max = 60,
    Callback = function(v) getgenv().NeoCarryRange = tonumber(v) or 30 end,
  })
  InteractionsSection:Slider({
    Title = "Fire Range (close press)",
    Flag = "NeoCarryFireRange",
    Value = 11,
    Min = 5,
    Max = 25,
    Callback = function(v) getgenv().NeoCarryFireRange = tonumber(v) or 11 end,
  })
end)

InteractionsSection:Keybind({
  Title = "Auto Carry Keybind",
  Flag = "Keybind_AutoCarry",
  Default = "",
  Mode = "Toggle",
  Callback = function()
    getgenv().AutoCarryEnabled = not getgenv().AutoCarryEnabled
    if getgenv().CarryToggle then getgenv().CarryToggle:SetValue(getgenv().AutoCarryEnabled) end
  end,
})
InteractionsSection:Keybind({
  Title = "Auto Revive Keybind",
  Flag = "Keybind_AutoRevive",
  Default = "",
  Mode = "Toggle",
  Callback = function()
    getgenv().AutoReviveEnabled = not getgenv().AutoReviveEnabled
    if getgenv().ReviveToggle then getgenv().ReviveToggle:SetValue(getgenv().AutoReviveEnabled) end
  end,
})
pcall(function()
  local MiscTab = Tabs.Misc
  if not MiscTab then
    if getgenv().NeoLazyWait then
      getgenv().NeoLazyWait(0.12)
    else
      task.wait(0.12)
    end

    print("[Self-Revive] Error: Misc tab not found")
    return
  end
  local autoReviveEnabled = false
  local isReviving = false
