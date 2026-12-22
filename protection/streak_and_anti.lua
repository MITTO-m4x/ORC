-- agent Neo studio | Improve transitions: protection/streak_and_anti.lua
pcall(function()
  if not Tabs or not Tabs.Auto then return end
  local AutoTab = Tabs.Auto

  getgenv().NeoStreakProtect = getgenv().NeoStreakProtect or false
  getgenv().NeoStreakSeconds = getgenv().NeoStreakSeconds or 5
  getgenv().NeoAntiEffects = getgenv().NeoAntiEffects or false
  getgenv().NeoNucleite = getgenv().NeoNucleite or false

  local function NeoIsDead()
    local char = LP.Character
    if not char then return true end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return true end
    if hum.Health <= 0 then return true end
    local st = nil
    pcall(function()
      if getgenv().DataRegistry and getgenv().DataRegistry.Get then st = getgenv().DataRegistry:Get("State") end
    end)
    if type(st) == "string" and (st == "Dead" or st == "Downed") then return true end
    return false
  end

  local function NeoSelfReviveOnce()
    if getgenv().NeoDoSelfRevive then return getgenv().NeoDoSelfRevive() end
    local ok = false
    pcall(function()
      local events = getgenv().NeoEventsProxy
      local setMode = events and events:FindFirstChild("SetPlayerMode")
      if setMode then
        setMode:FireServer(true)
        ok = true
      end
    end)
    return ok
  end
  getgenv().NeoDoSelfRevive = getgenv().NeoDoSelfRevive or NeoSelfReviveOnce

  local function ParseTimeToSeconds(str)
    if not str then return nil end
    str = tostring(str):gsub("%s+", "")
    local m, s = str:match("^(%d+):(%d+)$")
    if m and s then return tonumber(m) * 60 + tonumber(s) end
    local only = str:match("^(%d+)$")
    if only then return tonumber(only) end
    return nil
  end

  local function GetRoundSecondsLeft()
    local best = nil
    pcall(function()
      if getgenv().DataRegistry and getgenv().DataRegistry.Get then
        for _, key in ipairs({
          "RoundTime",
          "TimeLeft",
          "IngameRoundTimer",
          "RoundTimer",
          "Timer",
          "GameTime",
        }) do
          local v = getgenv().DataRegistry:Get(key)
          if type(v) == "number" and v >= 0 then
            best = v
            return
          end
          if type(v) == "string" then
            local p = ParseTimeToSeconds(v)
            if p then
              best = p
              return
            end
          end
        end
      end
    end)
    if best then return best end
    pcall(function()
      local pg = LP:FindFirstChild("PlayerGui")
      if not pg then return end
      for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("TextLabel") or d:IsA("TextButton") then
          local n = string.lower(d.Name)
          if n:find("timer", 1, true) or n:find("round", 1, true) or n:find("time", 1, true) then
            local p = ParseTimeToSeconds(d.Text)
            if p and p <= 600 then
              if not best or p < best then best = p end
            end
          end
        end
      end
    end)
    return best
  end

  local streakConn = nil
  local lastStreakRevive = 0
  local function SetStreakProtect(on)
    getgenv().NeoStreakProtect = on == true
    if streakConn then
      pcall(function() streakConn:Disconnect() end)
      streakConn = nil
    end
    if not on then return end
    streakConn = RunService.Heartbeat:Connect(function()
      if not getgenv().NeoStreakProtect then return end
      local now = tick()
      if now - lastStreakRevive < 1.0 then return end
      local left = GetRoundSecondsLeft()
      local threshold = tonumber(getgenv().NeoStreakSeconds) or 5
      if left == nil then return end
      if left > threshold then return end
      if left < 0 then return end
      if NeoIsDead() then
        lastStreakRevive = now
        NeoSelfReviveOnce()
      end
    end)
  end

  local antiConn = nil
  local savedLighting = {}
  local function SetAntiEffects(on)
    getgenv().NeoAntiEffects = on == true
    if antiConn then
      pcall(function() antiConn:Disconnect() end)
      antiConn = nil
    end
    if not on then
      pcall(function()
        if savedLighting.FogEnd then Lighting.FogEnd = savedLighting.FogEnd end
        if savedLighting.Brightness then Lighting.Brightness = savedLighting.Brightness end
        if savedLighting.Ambient then Lighting.Ambient = savedLighting.Ambient end
      end)
      return
    end
    pcall(function()
      savedLighting.FogEnd = Lighting.FogEnd
      savedLighting.Brightness = Lighting.Brightness
      savedLighting.Ambient = Lighting.Ambient
    end)
    local antiAcc = 0
    antiConn = RunService.Heartbeat:Connect(function(dt)
      if not getgenv().NeoAntiEffects then return end
      antiAcc = antiAcc + (dt or 0.016)
      if antiAcc < 0.25 then return end
      antiAcc = 0
      pcall(function()

        for _, fx in ipairs(Lighting:GetChildren()) do
          if
            fx:IsA("BlurEffect")
            or fx:IsA("ColorCorrectionEffect")
            or fx:IsA("BloomEffect")
            or fx:IsA("SunRaysEffect")
          then
            if fx.Name:find("NeoKeep", 1, true) then

            else
              fx.Enabled = false
            end
          end
        end
        local cam = workspace.CurrentCamera
        if cam then
          for _, fx in ipairs(cam:GetChildren()) do
            if fx:IsA("BlurEffect") or fx:IsA("ColorCorrectionEffect") then fx.Enabled = false end
          end
        end
      end)
    end)
  end

  local nucleiteConn = nil
  local function SetNucleite(on)
    getgenv().NeoNucleite = on == true
    if nucleiteConn then
      pcall(function() nucleiteConn:Disconnect() end)
      nucleiteConn = nil
    end
    if not on then return end
    local nucleiteAcc = 0
    nucleiteConn = RunService.Heartbeat:Connect(function(dt)
      if not getgenv().NeoNucleite then return end
      nucleiteAcc = nucleiteAcc + (dt or 0.016)
      if nucleiteAcc < 0.5 then return end
      nucleiteAcc = 0
      pcall(function()
        local pg = LP:FindFirstChild("PlayerGui")
        if not pg then return end
        for _, d in ipairs(pg:GetDescendants()) do
          if d:IsA("Frame") or d:IsA("ImageLabel") then
            local n = string.lower(d.Name)
            if
              n:find("nuke", 1, true)
              or n:find("nucle", 1, true)
              or n:find("flash", 1, true)
              or n:find("blind", 1, true)
            then
              d.Visible = false
            end
          end
        end
      end)
    end)
  end

  local StreakSec = AutoTab:Section({
    Title = "Streak Protect",
    Side = "Left",
    Collapsed = false,
  })
  StreakSec:Paragraph({
    Title = "Keep your streak",
    Desc = "If you are dead in the last seconds of the round, auto self-revive so the streak is not lost.",
  })
  StreakSec:Toggle({
    Title = "Streak Protect",
    Value = false,
    Callback = function(state) SetStreakProtect(state) end,
  })
  StreakSec:Slider({
    Title = "Seconds Before End",
    Value = { Min = 1, Max = 15, Default = 5 },
    Step = 1,
    Callback = function(v) getgenv().NeoStreakSeconds = tonumber(v) or 5 end,
  })
  StreakSec:Button({
    Title = "Self Revive Now",
    Callback = function()
      local ok = NeoSelfReviveOnce()
      pcall(function()
        if WindUI and WindUI.Notify then
          WindUI:Notify({
            Title = "Streak",
            Content = ok and "Revive sent" or "Revive failed / not dead",
            Duration = 2,
          })
        end
      end)
    end,
  })

  local AntiSec = AutoTab:Section({
    Title = "Anti Effects",
    Side = "Left",
    Collapsed = false,
  })
  AntiSec:Toggle({
    Title = "Anti Screen Effects",
    Value = false,
    Callback = function(state) SetAntiEffects(state) end,
  })
  AntiSec:Toggle({
    Title = "Anti Nucleite / Nuke Flash",
    Value = false,
    Callback = function(state) SetNucleite(state) end,
  })

  local noclipConn = nil
  local function SetNoclip(on)
    getgenv().NeoNoclip = on == true
    if noclipConn then
      pcall(function() noclipConn:Disconnect() end)
      noclipConn = nil
    end
    if not on then
      pcall(function()
        local char = LP.Character
        if not char then return end
        for _, p in ipairs(char:GetDescendants()) do
          if p:IsA("BasePart") then p.CanCollide = true end
        end
      end)
      return
    end
    noclipConn = RunService.Stepped:Connect(function()
      if not getgenv().NeoNoclip then return end
      local char = LP.Character
      if not char then return end
      for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
      end
    end)
  end
