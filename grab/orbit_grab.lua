-- agent Neo studio | Polish UI: grab/orbit_grab.lua
task.spawn(function()
  NeoLazyWait(1.0)
  pcall(function()
    if getgenv().NeoPhaseNotify then getgenv().NeoPhaseNotify(4, 6, "Avatar") end
  end)
  Window = Window or getgenv().Window or _G.Window
  WindUI = WindUI or getgenv().WindUI or _G.WindUI
  Tabs = Tabs or {}
  if not Window then
    warn("[Avatar] WindUI Window was not found.")
    return
  end

  local SecretTab = nil
  pcall(function()
    if Tabs.Secret then
      SecretTab = Tabs.Secret
    else
      SecretTab = Window:Tab({
        Title = "Secret",
        Icon = "lock",
        Locked = false,
      })
    end
  end)
  if SecretTab then
    Tabs.Secret = SecretTab

    getgenv().CarrySlingBusy = false
    getgenv().CarrySlingRadius = getgenv().CarrySlingRadius or 14
    getgenv().CarrySlingDuration = getgenv().CarrySlingDuration or 1.05
    getgenv().CarrySlingLoops = getgenv().CarrySlingLoops or 1
    getgenv().CarrySlingSide = getgenv().CarrySlingSide or "Right"
    getgenv().CarrySlingShowPath = true
    getgenv().CarrySlingPreview = false
    getgenv().CarrySlingSpiral = getgenv().CarrySlingSpiral == true

    local slingGui = nil
    local slingLabel = nil
    local pathFolder = nil
    local previewFolder = nil

    local function getHRP()
      local c = LP.Character
      return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
    end

    local function clearPath()
      if pathFolder then pcall(function() pathFolder:Destroy() end) end
      pathFolder = nil
    end
    local function clearPreview()
      if previewFolder then pcall(function() previewFolder:Destroy() end) end
      previewFolder = nil
    end

    local function drawSeg(a, b, parent, color)
      local dist = (a - b).Magnitude
      if dist < 0.05 then return end
      local p = Instance.new("Part")
      p.Anchored = true
      p.CanCollide = false
      p.CanQuery = false
      p.CanTouch = false
      p.Material = Enum.Material.Neon
      p.Color = color or Color3.fromRGB(255, 255, 255)
      p.Size = Vector3.new(0.2, 0.2, dist)
      p.CFrame = CFrame.lookAt((a + b) * 0.5, b)
      p.Parent = parent
    end

    local function sampleLoopPoints(origin, look, right, radius, loops, steps, side)
      local pts = {}
      local maxAng = math.pi * 2 * math.max(0.5, loops)
      local sideSign = (side == "Left") and -1 or 1
      local up = Vector3.new(0, 1, 0)
      for i = 0, steps do
        local a = i / steps
        local ang = a * maxAng
        local world = origin + right * (sideSign * radius * (1 - math.cos(ang))) + look * (radius * math.sin(ang))
        pts[#pts + 1] = world
      end
      if #pts > 0 then
        pts[1] = origin
        pts[#pts] = origin
      end
      return pts
    end

    local function refreshPreview()
      clearPreview()
      if not getgenv().CarrySlingPreview then return end
      local hrp = select(1, getHRP())
      if not hrp then return end
      previewFolder = Instance.new("Folder")
      previewFolder.Name = "NeoSlingPreview"
      previewFolder.Parent = workspace
      local radius = tonumber(getgenv().CarrySlingRadius) or 22
      local loops = tonumber(getgenv().CarrySlingLoops) or 1
      local side = getgenv().CarrySlingSide or "Right"
      local pts = sampleLoopPoints(hrp.Position, hrp.CFrame.LookVector, hrp.CFrame.RightVector, radius, loops, 48, side)
      for i = 1, #pts - 1 do
        drawSeg(pts[i], pts[i + 1], previewFolder, Color3.fromRGB(200, 200, 200))
      end
    end

    local function findNearestPlayer()
      local hrp = select(1, getHRP())
      if not hrp then return nil, nil end
      local best, bestD = nil, 1e9
      for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
          local root = plr.Character:FindFirstChild("HumanoidRootPart")
          if root then
            local d = (root.Position - hrp.Position).Magnitude
            if d < bestD and d < 30 then
              bestD, best = d, plr
            end
          end
        end
      end
      if best and best.Character then return best, best.Character:FindFirstChild("HumanoidRootPart") end
      return nil, nil
    end

    local function getSlingInteract()
      local ok, remote = pcall(function()
        local ev = getgenv().NeoEventsProxy
        return ev and ev:FindFirstChild("Interact")
      end)
      return ok and remote or nil
    end

    local slingCharService = nil
    local function getSlingCharService()
      if slingCharService then return slingCharService end
      do
        local okS, sS = pcall(NeoCharService)
        if okS and sS then
          slingCharService = sS
          return sS
        end
      end
      if type(getgc) ~= "function" then return nil end
      local ok, gcTable = pcall(getgc, true)
      if not ok or type(gcTable) ~= "table" then return nil end
      for i = 1, #gcTable do
        if i % 500 == 0 then task.wait() end
        local v = gcTable[i]
        if type(v) == "table" then
          local ok2, has = pcall(rawget, v, "GetCharacters")
          if ok2 and type(has) == "function" then
            slingCharService = v
            break
          end
        end
      end
      return slingCharService
    end

    local function resolveTagForPlayer(plr)
      if not plr then return getgenv().NeoCarryEntityId end
      local cs = getSlingCharService()
      if not cs then return getgenv().NeoCarryEntityId end
      local ok, chars = pcall(function() return cs:GetCharacters() end)
      if not ok or type(chars) ~= "table" then return getgenv().NeoCarryEntityId end
      local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
      local bestTag, bestDist = nil, 1e9
      for i = 1, #chars do
        local v = chars[i]
        if type(v) == "table" and v.Tag and not v.Local and v.PrimaryPart then
          local match = false
          pcall(function()
            if v.Player == plr then match = true end
            if v.UserId == plr.UserId then match = true end
            if typeof(v.Player) == "Instance" and v.Player.UserId == plr.UserId then match = true end
          end)
          if match then return v.Tag end
          if root then
            local d = (v.PrimaryPart.Position - root.Position).Magnitude
            if d < bestDist and d < 18 then
              bestDist = d
              bestTag = v.Tag
            end
          end
        end
      end
      return bestTag or getgenv().NeoCarryEntityId
    end

    local function clickUncarry()
      pcall(function()
        if getgenv().NeoDoUncarry then
          getgenv().NeoDoUncarry()
        elseif getgenv().NeoFireUncarry then
          getgenv().NeoFireUncarry()
        else
          local interact = getSlingInteract()
          if interact then interact:FireServer("Carry") end
        end
        getgenv().NeoCarryEntityId = nil
      end)
    end

    local function clickCarryOnce(targetPlr)
      pcall(function()
        if not targetPlr or not targetPlr.Parent then return end
        if not targetPlr.Character then return end
        local tag = resolveTagForPlayer(targetPlr)
        if tag == nil then return end
        if type(tag) ~= "string" and type(tag) ~= "number" then return end

        if getgenv().NeoIsCarrying then
          local okH, holding = pcall(getgenv().NeoIsCarrying)
          if okH and holding then return end
        end
        getgenv().NeoCarryEntityId = tag
        if getgenv().NeoDoCarry then
          getgenv().NeoDoCarry(tag, getgenv().CarrySlingBusy or getgenv().CarryArcBusy)
          return
        end
        local interact = getSlingInteract()
        if interact then interact:FireServer("Carry", tag) end
      end)
    end

    local function setSlingLabel(textStr)
      if slingLabel then slingLabel.Text = textStr end
    end

    local function doCarrySling()
      if getgenv().CarrySlingBusy then return end
      local hrp = select(1, getHRP())
      if not hrp then return end

      local targetPlr, targetRoot = findNearestPlayer()
      if not targetPlr or not targetRoot then
        pcall(function()
          local W = WindUI or getgenv().WindUI
          if W and W.Notify then
            W:Notify({
              Title = "Sling",
              Content = "No player nearby",
              Duration = 2.5,
            })
          elseif W and W.Notification then
            W:Notification({
              Title = "Sling",
              Content = "No player nearby",
              Duration = 2.5,
            })
          else
            warn("[Sling] No player nearby")
          end
        end)
        return
      end
      local targetUserId = targetPlr.UserId
      local targetName = targetPlr.DisplayName or targetPlr.Name

      getgenv().CarrySlingBusy = true
      setSlingLabel("DONE")

      local wasAutoCarry = getgenv().AutoCarryEnabled == true
      getgenv().AutoCarryEnabled = false
      pcall(function()
        if getgenv().CarryToggle and getgenv().CarryToggle.SetValue then getgenv().CarryToggle:SetValue(false) end
      end)

      local function finishSling()
        getgenv().CarrySlingBusy = false
        setSlingLabel("ORBIT")
        if wasAutoCarry then
          getgenv().AutoCarryEnabled = true
          pcall(function()
            if getgenv().CarryToggle and getgenv().CarryToggle.SetValue then getgenv().CarryToggle:SetValue(true) end
          end)
        end
      end

      pcall(clickUncarry)
      task.wait(0.12)

      hrp = select(1, getHRP())
      if not hrp then
        finishSling()
        return
      end

      local radius = math.clamp(tonumber(getgenv().CarrySlingRadius) or 14, 5, 100)
      local duration = math.clamp(tonumber(getgenv().CarrySlingDuration) or 1.05, 0.55, 3.5)
      local loops = math.clamp(tonumber(getgenv().CarrySlingLoops) or 1, 0.5, 3)
      local side = getgenv().CarrySlingSide or "Right"
      local sideSign = (side == "Left") and -1 or 1
      local showPath = getgenv().CarrySlingShowPath == true

      local look = hrp.CFrame.LookVector
      local right = hrp.CFrame.RightVector
      local flatLook = Vector3.new(look.X, 0, look.Z)
      local flatRight = Vector3.new(right.X, 0, right.Z)
      if flatLook.Magnitude < 0.05 then
        flatLook = Vector3.new(0, 0, -1)
      else
        flatLook = flatLook.Unit
      end
      if flatRight.Magnitude < 0.05 then
        flatRight = Vector3.new(1, 0, 0)
      else
        flatRight = flatRight.Unit
      end
      if sideSign < 0 then flatRight = -flatRight end

      if showPath then
        clearPath()
        pathFolder = Instance.new("Folder")
        pathFolder.Name = "NeoSlingPath"
        pathFolder.Parent = workspace
      end

      local lastTargetPos = targetRoot.Position

      local lockedY = hrp.Position.Y
      local orbitRayParams = RaycastParams.new()
      orbitRayParams.FilterType = Enum.RaycastFilterType.Exclude
      pcall(function()
        local filter = {}
        if LP.Character then table.insert(filter, LP.Character) end
        if targetPlr.Character then table.insert(filter, targetPlr.Character) end
        orbitRayParams.FilterDescendantsInstances = filter
      end)
      local my0 = hrp.Position
      local off0 = Vector3.new(my0.X - lastTargetPos.X, 0, my0.Z - lastTargetPos.Z)
      local startR = off0.Magnitude
      if startR < 2.5 then startR = 2.5 end
      if startR > radius then startR = radius end
      local startAng = 0
      if off0.Magnitude > 0.4 then startAng = math.atan2(off0:Dot(flatRight), off0:Dot(flatLook)) end

      local function pointOnRing(A, ang, r, yOff)
        return Vector3.new(
          A.X + math.cos(ang) * r * flatRight.X + math.sin(ang) * r * flatLook.X,
          A.Y + yOff,
          A.Z + math.cos(ang) * r * flatRight.Z + math.sin(ang) * r * flatLook.Z
        )
      end

      local lastPathDraw = 0
      local function drawPathTo(world)
        if not (showPath and pathFolder) then return end
        if (tick() - lastPathDraw) < 0.03 then return end
        lastPathDraw = tick()
        local prev = pathFolder:FindFirstChild("Last")
        local from = prev and prev:GetAttribute("Pos")
        if typeof(from) == "Vector3" then drawSeg(from, world, pathFolder, Color3.fromRGB(255, 255, 255)) end
        local markerF = prev or Instance.new("Folder")
        markerF.Name = "Last"
        markerF:SetAttribute("Pos", world)
        markerF.Parent = pathFolder
      end

      local t0 = tick()
      local lastWorld = my0
      local spdO = math.clamp(tonumber(getgenv().CarrySlingSpeed) or 50, 30, 100)
      local maxStep = 5.5 * 1.25 * (spdO / 50)
      local conn
      conn = RunService.Heartbeat:Connect(function(dt)
        local h = select(1, getHRP())
        if not h then
          if conn then conn:Disconnect() end
          clearPath()
          finishSling()
          return
        end

        local plr = Players:GetPlayerByUserId(targetUserId)
        local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if root then lastTargetPos = root.Position end
        local A = lastTargetPos

        local a = math.clamp((tick() - t0) / duration, 0, 1)
        local ang = startAng + a * (math.pi * 2 * loops)

        local rNow
        if a < 0.12 then
          local u = a / 0.12
          u = u * u * (3 - 2 * u)
          rNow = startR + (radius - startR) * u
        elseif a < 0.78 then
          rNow = radius
        else
          local u = (a - 0.78) / 0.22
          u = u * u * (3 - 2 * u)
          rNow = radius + (1.8 - radius) * u
        end

        local desired = pointOnRing(A, ang, rNow, 0)
        local heightOff = tonumber(getgenv().CarrySlingHeight) or 4
        local y = A.Y + heightOff
        pcall(function()
          local origin = Vector3.new(desired.X, y + 50, desired.Z)
          local ray = workspace:Raycast(origin, Vector3.new(0, -120, 0), orbitRayParams)
          if ray then
            local minY = ray.Position.Y + 2.5
            if y < minY then y = minY end
          end
        end)
        desired = Vector3.new(desired.X, y, desired.Z)

        local delta = desired - lastWorld
        local flatDelta = Vector3.new(delta.X, 0, delta.Z)
        local yDelta = desired.Y - lastWorld.Y
        if flatDelta.Magnitude > maxStep then flatDelta = flatDelta.Unit * maxStep end
        if math.abs(yDelta) > maxStep then yDelta = (yDelta > 0 and 1 or -1) * maxStep end
        desired = Vector3.new(lastWorld.X + flatDelta.X, lastWorld.Y + yDelta, lastWorld.Z + flatDelta.Z)
        lastWorld = desired

        local ang2 = ang + 0.18
        local ahead = pointOnRing(A, ang2, math.max(rNow, 2), 0)
        ahead = Vector3.new(ahead.X, y, ahead.Z)
        h.AssemblyLinearVelocity = Vector3.zero
        h.AssemblyAngularVelocity = Vector3.zero
        h.CFrame = CFrame.lookAt(desired, ahead)
        drawPathTo(desired)

        if a >= 1 then
          conn:Disconnect()
          clearPath()
          task.spawn(function()

            local plr = Players:GetPlayerByUserId(targetUserId)
            for attempt = 1, 18 do
              plr = Players:GetPlayerByUserId(targetUserId)
              local h = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
              local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
              if h and root then
                local heightOff = tonumber(getgenv().CarrySlingHeight) or 4
                local pos = root.Position + Vector3.new(0, heightOff * 0.35, 0)
                local look = root.Position
                pcall(function()
                  h.AssemblyLinearVelocity = Vector3.zero
                  h.CFrame = CFrame.lookAt(
                    pos + (h.Position - pos).Unit * math.min(4, (h.Position - pos).Magnitude),
                    look
                  )
                end)

                if (h.Position - root.Position).Magnitude > 6 then
                  local dir = (root.Position - h.Position)
                  if dir.Magnitude > 0.1 then
                    local np = h.Position + dir.Unit * math.min(5, dir.Magnitude - 2)
                    pcall(
                      function() h.CFrame = CFrame.new(np.X, root.Position.Y + heightOff * 0.25, np.Z) end
                    )
                  end
                end
              end
              local tag = nil
              pcall(function()
                if resolveTagForPlayer and plr then tag = resolveTagForPlayer(plr) end
              end)
              if tag and getgenv().NeoDoCarry then
                pcall(function() getgenv().NeoDoCarry(tag, true) end)
              else
                pcall(function() clickCarryOnce(plr) end)
              end
              task.wait(0.08)
              if getgenv().NeoIsCarrying then
                local ok, holding = pcall(getgenv().NeoIsCarrying)
                if ok and holding then break end
              end
            end
            finishSling()
          end)
        end
      end)
    end

    local function CreateSlingButton()
      if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
      return getgenv().NeoFloat.Create({
        Id = "Orbit",
        Title = "ORBIT",
        Mode = "action",
        GetState = function() return getgenv().CarrySlingBusy == true end,
        SetState = function()
          if type(doCarrySling) == "function" then pcall(doCarrySling) end
        end,
      })
    end

    local sec = SecretTab:Section({ Title = "360 Orbit Grab", Side = "Left", Collapsed = false })
    sec:Paragraph({
      Title = "Full circle around target",
      Desc = "Drop -> flat 360 orbit (no up/down) -> grab again. Button: ORBIT.",
    })
    sec:Toggle({
      Title = "Show Orbit Button",
      Value = false,
      Callback = function(state)
        if state then
          slingGui = CreateSlingButton()
        else
          if getgenv().NeoFloat and getgenv().NeoFloat.Destroy then getgenv().NeoFloat.Destroy("Orbit") end
          if slingGui then pcall(function() slingGui:Destroy() end) end
          slingGui = nil
          slingLabel = nil
        end
      end,
    })
    do
      local okLock = pcall(function()
        if AddFloatingLockToggle then
          AddFloatingLockToggle(sec, "Lock Sling Floating Button", "SlingFloatingLock", "SlingFloatingButton")
        else
          sec:Toggle({
            Title = "Lock Sling Floating Button",
            Flag = "SlingFloatingLock",
            Value = (getgenv().NeoFloatingButtonLocks and getgenv().NeoFloatingButtonLocks.Sling) == true,
            Callback = function(state)
              getgenv().NeoFloatingButtonLocks = getgenv().NeoFloatingButtonLocks or {}
              getgenv().NeoFloatingButtonLocks.SlingFloatingButton = state == true
              getgenv().NeoFloatingButtonLocks.Sling = state == true
            end,
          })
        end
      end)
      if not okLock then
        pcall(function()
          sec:Toggle({
            Title = "Lock Sling Floating Button",
            Flag = "SlingFloatingLock",
            Value = false,
            Callback = function(state)
              getgenv().NeoFloatingButtonLocks = getgenv().NeoFloatingButtonLocks or {}
              getgenv().NeoFloatingButtonLocks.SlingFloatingButton = state == true
              getgenv().NeoFloatingButtonLocks.Sling = state == true
            end,
          })
        end)
      end
    end
    sec:Toggle({
      Title = "Show Path While Slinging",
      Value = true,
      Callback = function(state) getgenv().CarrySlingShowPath = state end,
    })
    sec:Toggle({
      Title = "Spiral Follow (حلزون)",
      Value = false,
      Callback = function(state) getgenv().CarrySlingSpiral = state == true end,
    })
    sec:Toggle({
      Title = "Preview Range",
      Value = false,
      Callback = function(state)
        getgenv().CarrySlingPreview = state
        if state then
          refreshPreview()
        else
          clearPreview()
        end
      end,
    })
    sec:Dropdown({
      Title = "Side",
      Values = { "Right", "Left" },
      Value = "Right",
      Callback = function(v)
        getgenv().CarrySlingSide = v
        if getgenv().CarrySlingPreview then refreshPreview() end
      end,
    })
    sec:Slider({
      Title = "Orbit Radius",
      Value = { Min = 5, Max = 100, Default = tonumber(getgenv().CarrySlingRadius) or 14 },
      Step = 1,
      Callback = function(v)
        getgenv().CarrySlingRadius = tonumber(v) or 14
        if getgenv().CarrySlingPreview then refreshPreview() end
      end,
    })
    sec:Input({
      Title = "Orbit Radius Input",
      Placeholder = "14",
      Value = tostring(getgenv().CarrySlingRadius or 14),
      Callback = function(v)
        local n = tonumber(v)
        if n and n > 0 then
          getgenv().CarrySlingRadius = math.clamp(n, 5, 150)
          if getgenv().CarrySlingPreview then refreshPreview() end
        end
      end,
    })
    sec:Slider({
      Title = "Orbit Speed",
      Value = { Min = 30, Max = 100, Default = 50 },
      Step = 1,
      Callback = function(v) getgenv().CarrySlingSpeed = tonumber(v) or 50 end,
    })
    sec:Slider({
      Title = "Orbit Height",
      Value = { Min = 0, Max = 12, Default = 4 },
      Step = 0.5,
      Callback = function(v) getgenv().CarrySlingHeight = tonumber(v) or 4 end,
    })
    sec:Slider({
      Title = "Loops",
      Value = { Min = 0.5, Max = 3, Default = 1 },
      Step = 0.1,
      Callback = function(v)
        getgenv().CarrySlingLoops = tonumber(v) or 1
        if getgenv().CarrySlingPreview then refreshPreview() end
      end,
    })
    sec:Button({ Title = "Refresh Preview", Callback = function() refreshPreview() end })
    sec:Button({ Title = "Fire Orbit Now", Callback = function() doCarrySling() end })
    pcall(function() sec:Open() end)
    print("[Secret] 360 Orbit Grab loaded")

    getgenv().CarryArcBusy = false
    getgenv().CarryArcRadius = getgenv().CarryArcRadius or 12
    getgenv().CarryArcDuration = getgenv().CarryArcDuration or 0.85
    getgenv().CarryArcDegrees = getgenv().CarryArcDegrees or 180
    getgenv().CarryArcSide = getgenv().CarryArcSide or "Right"
    getgenv().CarryArcShowPath = getgenv().CarryArcShowPath ~= false

    local arcGui, arcLabel = nil, nil

    local function setArcLabel(t)
      pcall(function()
        if arcLabel then arcLabel.Text = tostring(t) end
      end)
    end

    local function doCarryArc()
      if getgenv().CarryArcBusy or getgenv().CarrySlingBusy then return end
      local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
      if not hrp then return end

      local targetPlr, targetRoot = nil, nil
      local best = 1e9
      for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
          local r = plr.Character:FindFirstChild("HumanoidRootPart")
          if r then
            local d = (r.Position - hrp.Position).Magnitude
            if d < best and d < 45 then
              best = d
              targetPlr, targetRoot = plr, r
            end
          end
        end
      end
      if not targetPlr or not targetRoot then
        pcall(function()
          local W = WindUI or getgenv().WindUI
          if W and W.Notify then W:Notify({ Title = "Arc", Content = "No player nearby", Duration = 2 }) end
        end)
        return
      end

      local targetUserId = targetPlr.UserId
      getgenv().CarryArcBusy = true
      getgenv().CarrySlingBusy = true
      setArcLabel("DONE")

      local wasAutoCarry = getgenv().AutoCarryEnabled == true
      getgenv().AutoCarryEnabled = false
      pcall(function()
        if getgenv().CarryToggle and getgenv().CarryToggle.SetValue then getgenv().CarryToggle:SetValue(false) end
      end)

      local function finishArc()
        getgenv().CarryArcBusy = false
        getgenv().CarrySlingBusy = false
        setArcLabel("CURVE")
        if wasAutoCarry then
          getgenv().AutoCarryEnabled = true
          pcall(function()
            if getgenv().CarryToggle and getgenv().CarryToggle.SetValue then getgenv().CarryToggle:SetValue(true) end
          end)
        end
      end

      pcall(function()
        if getgenv().NeoForceUncarry then getgenv().NeoForceUncarry() end
      end)
      pcall(clickUncarry)
      pcall(function()
        local evs = getgenv().NeoEventsProxy
        local interact = evs
          and (
            evs:FindFirstChild("Interact")
            or (evs:FindFirstChild("Character") and evs.Character:FindFirstChild("Interact"))
          )
        if interact then interact:FireServer("Carry") end
      end)

      task.wait(0.14)

      hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
      if not hrp then
        finishArc()
        return
      end

      local radius = math.clamp(tonumber(getgenv().CarryArcRadius) or 12, 5, 100)
      local spd = math.clamp(tonumber(getgenv().CarryArcSpeed) or 50, 30, 100)

      local duration = math.clamp(1.25 * (50 / spd), 0.35, 2.0)
      getgenv().CarryArcDuration = duration

      local regrabDelay = math.clamp(0.55 * (50 / spd), 0.18, 0.55)
      getgenv().CarryArcRegrabDelay = regrabDelay
      local deg = math.clamp(tonumber(getgenv().CarryArcDegrees) or 180, 60, 270)
      local sideSign = (getgenv().CarryArcSide == "Left") and -1 or 1
      local showPath = getgenv().CarryArcShowPath == true
      local sweep = math.rad(deg) * sideSign

      local center = targetRoot.Position
      local startPos = hrp.Position
      local lockedY = hrp.Position.Y
      local arcRayParams = RaycastParams.new()
      arcRayParams.FilterType = Enum.RaycastFilterType.Exclude
      pcall(function()
        local filter = {}
        if LP.Character then table.insert(filter, LP.Character) end
        if targetPlr.Character then table.insert(filter, targetPlr.Character) end
        arcRayParams.FilterDescendantsInstances = filter
      end)
      local look = hrp.CFrame.LookVector
      local right = hrp.CFrame.RightVector
      local flatLook = Vector3.new(look.X, 0, look.Z)
      local flatRight = Vector3.new(right.X, 0, right.Z)
      if flatLook.Magnitude < 0.05 then
        flatLook = Vector3.new(0, 0, -1)
      else
        flatLook = flatLook.Unit
      end
      if flatRight.Magnitude < 0.05 then
        flatRight = Vector3.new(1, 0, 0)
      else
        flatRight = flatRight.Unit
      end
      if sideSign < 0 then flatRight = -flatRight end
      local off0 = Vector3.new(startPos.X - center.X, 0, startPos.Z - center.Z)
      local startR = off0.Magnitude
      if startR < 2 then startR = 2 end
      if startR > radius then startR = radius end
      local startAng = 0
      if off0.Magnitude > 0.4 then startAng = math.atan2(off0:Dot(flatRight), off0:Dot(flatLook)) end
      local t0 = tick()
      local lastWorld = Vector3.new(startPos.X, lockedY, startPos.Z)
      local maxStep = 3.2 * 1.25 * (spd / 50)
      local pathFolder = nil
      if showPath then
        pathFolder = Instance.new("Folder")
        pathFolder.Name = "NeoArcPath"
        pathFolder.Parent = workspace
      end
      local function clearPath()
        if pathFolder then
          pcall(function() pathFolder:Destroy() end)
          pathFolder = nil
        end
      end
      local function drawPathTo(pos)
        if not pathFolder then return end
        local p = Instance.new("Part")
        p.Anchored = true
        p.CanCollide = false
        p.Material = Enum.Material.Neon
        p.Color = Color3.fromRGB(255, 255, 255)
        p.Size = Vector3.new(0.25, 0.25, 0.25)
        p.Position = pos
        p.Parent = pathFolder
      end

      local conn
      conn = game:GetService("RunService").Heartbeat:Connect(function()
        local h = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
        if not h then
          if conn then conn:Disconnect() end
          clearPath()
          finishArc()
          return
        end
        local plr = Players:GetPlayerByUserId(targetUserId)
        local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if root then center = root.Position end

        local a = math.clamp((tick() - t0) / duration, 0, 1)
        local u = a * a * (3 - 2 * a)
        local ang = startAng + sweep * u
        local rNow
        if a < 0.5 then
          rNow = startR + (radius - startR) * (a / 0.5)
        else
          rNow = radius + (1.5 - radius) * ((a - 0.5) / 0.5)
        end

        local heightOff = tonumber(getgenv().CarryArcHeight) or 4
        local y = center.Y + heightOff
        pcall(function()
          local origin = Vector3.new(
            center.X + math.cos(ang) * rNow * flatRight.X + math.sin(ang) * rNow * flatLook.X,
            y + 50,
            center.Z + math.cos(ang) * rNow * flatRight.Z + math.sin(ang) * rNow * flatLook.Z
          )
          local ray = workspace:Raycast(origin, Vector3.new(0, -120, 0), arcRayParams)
          if ray then
            local minY = ray.Position.Y + 2.5
            if y < minY then y = minY end
          end
        end)
        local desired = Vector3.new(
          center.X + math.cos(ang) * rNow * flatRight.X + math.sin(ang) * rNow * flatLook.X,
          y,
          center.Z + math.cos(ang) * rNow * flatRight.Z + math.sin(ang) * rNow * flatLook.Z
        )
        local delta = desired - lastWorld
        local flatDelta = Vector3.new(delta.X, 0, delta.Z)
        local yDelta = desired.Y - lastWorld.Y
        if flatDelta.Magnitude > maxStep then flatDelta = flatDelta.Unit * maxStep end
        if math.abs(yDelta) > maxStep then yDelta = (yDelta > 0 and 1 or -1) * maxStep end
        desired = Vector3.new(lastWorld.X + flatDelta.X, lastWorld.Y + yDelta, lastWorld.Z + flatDelta.Z)

        lastWorld = desired
        local lookAng = ang + 0.15 * sideSign
        local ahead = Vector3.new(
          center.X
            + math.cos(lookAng) * math.max(rNow, 2) * flatRight.X
            + math.sin(lookAng) * math.max(rNow, 2) * flatLook.X,
          y,
          center.Z
            + math.cos(lookAng) * math.max(rNow, 2) * flatRight.Z
            + math.sin(lookAng) * math.max(rNow, 2) * flatLook.Z
        )
        h.AssemblyLinearVelocity = Vector3.zero
        h.AssemblyAngularVelocity = Vector3.zero
        h.CFrame = CFrame.lookAt(desired, ahead)
        drawPathTo(desired)

        if a >= 1 then
          conn:Disconnect()
          clearPath()
          task.spawn(function()

            local spd2 = math.clamp(tonumber(getgenv().CarryArcSpeed) or 50, 30, 100)
            local window = math.clamp(1.15 * (50 / spd2), 0.55, 1.15)
            local deadline = tick() + window
            local maxTries = 2
            for attempt = 1, maxTries do
              if tick() > deadline then break end
              local plr2 = Players:GetPlayerByUserId(targetUserId)
              if not plr2 or not plr2.Character then break end
              local h = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
              local root = plr2.Character:FindFirstChild("HumanoidRootPart")
              if not h or not root then break end
              local heightOff = tonumber(getgenv().CarryArcHeight) or 4
              local dist = (h.Position - root.Position).Magnitude
              if dist > 8 then

                local dir = root.Position - h.Position
                if dir.Magnitude > 0.1 then
                  local np = h.Position + dir.Unit * math.min(6, math.max(0, dir.Magnitude - 2.5))
                  pcall(function()
                    h.AssemblyLinearVelocity = Vector3.zero
                    h.CFrame = CFrame.new(np.X, root.Position.Y + heightOff * 0.2, np.Z)
                  end)
                end
              end
              local tag = nil
              pcall(function()
                if resolveTagForPlayer then tag = resolveTagForPlayer(plr2) end
              end)
              if tag and getgenv().NeoDoCarry then
                pcall(function() getgenv().NeoDoCarry(tag, true) end)
              else
                pcall(function() clickCarryOnce(plr2) end)
              end
              local waitD = tonumber(getgenv().CarryArcRegrabDelay) or 0.35
              task.wait(waitD)
              if getgenv().NeoIsCarrying then
                local ok, holding = pcall(getgenv().NeoIsCarrying)
                if ok and holding then break end
              end
            end
            finishArc()
          end)
        end
      end)
    end

    local function CreateArcButton()
      if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
      return getgenv().NeoFloat.Create({
        Id = "Arc",
        Title = "ARC",
        Mode = "action",
        GetState = function() return getgenv().CarryArcBusy == true end,
        SetState = function()
          if type(doCarryArc) == "function" then
            pcall(doCarryArc)
          elseif type(getgenv().NeoDoCarryArc) == "function" then
            pcall(getgenv().NeoDoCarryArc)
          end
        end,
      })
    end
