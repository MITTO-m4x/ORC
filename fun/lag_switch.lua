-- agent Neo studio | Update settings: fun/lag_switch.lua
pcall(function()
  getgenv().NeoWaitFlag("NeoSlideSecsReady", 10)
  local LagSec = Tabs.Misc:Section({ Title = "Lag Switch", Side = "Left", Collapsed = true })
  local LS = {
    enabled = false,
    mode = "Normal",
    delay = 0.1,
    intensity = 1000000,
    height = 100,
    speed = 80,
    active = false,
  }
  local function lnfy(t, c)
    pcall(function()
      local W = getgenv().WindUI or _G.WindUI
      if W and W.Notify then W:Notify({ Title = t, Content = tostring(c), Duration = 3 }) end
    end)
  end
  local function mathLag(duration, intensity)
    local t0 = tick()
    while tick() - t0 < duration do
      for _ = 1, intensity do
        local a = math.random(1, 1000000) * math.random(1, 1000000)
        a = a / math.random(1, 10000)
        local b = math.sqrt(math.random(1, 1000000))
        b = b * math.pi * math.exp(1)
        local c = math.sin(math.rad(math.random(1, 360))) * math.cos(math.rad(math.random(1, 360)))
      end
    end
  end
  local function demonLag()
    task.spawn(function() mathLag(LS.delay, math.floor(LS.intensity / 2)) end)
    local ch = LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    local hum = ch and ch:FindFirstChild("Humanoid")
    if hrp and hum then
      local startY = hrp.Position.Y
      local thrust = Instance.new("BodyThrust")
      thrust.Name = "DemonRiseThrust"
      thrust.Force = Vector3.new(0, LS.speed * 500, 0)
      thrust.Location = Vector3.new(0, 0, 0)
      thrust.Parent = hrp
      local vel = Instance.new("BodyVelocity")
      vel.Name = "DemonRiseVelocity"
      vel.MaxForce = Vector3.new(0, 500000, 0)
      vel.Velocity = Vector3.new(0, LS.speed, 0)
      vel.Parent = hrp
      local waited = 0
      while waited < 5 and hrp.Parent do
        if hrp.Position.Y - startY >= LS.height then break end
        task.wait(0.1)
        waited = waited + 0.1
      end
      thrust:Destroy()
      vel:Destroy()
      if hrp.Parent then lnfy("Demon Mode", string.format("Lifted %.1f studs", hrp.Position.Y - startY)) end
    end
  end
  local function trigger()
    if not LS.enabled or LS.active then return end
    LS.active = true
    task.spawn(function()
      if LS.mode == "Demon" then
        pcall(demonLag)
      else
        pcall(mathLag, LS.delay, LS.intensity)
      end
      LS.active = false
    end)
  end
  LagSec:Paragraph({
    Title = "Warning",
    Desc = "Freezes your client for the chosen time (a lag spike). Enable it first, then press Trigger / the keybind / the floating button.",
  })
  LagSec:Toggle({
    Title = "Enable Lag Switch",
    Flag = "NeoLagSwitchEnabled",
    Value = false,
    Callback = function(s) LS.enabled = s == true end,
  })
  LagSec:Dropdown({
    Title = "Mode",
    Values = { "Normal", "Demon" },
    Value = "Normal",
    Callback = function(v)
      if type(v) == "table" then v = v[1] end
      LS.mode = v or "Normal"
    end,
  })
  LagSec:Slider({
    Title = "Lag Duration (sec)",
    Value = { Min = 0.05, Max = 3, Default = LS.delay },
    Step = 0.05,
    Callback = function(v) LS.delay = tonumber(v) or 0.1 end,
  })
  LagSec:Slider({
    Title = "Lag Intensity",
    Value = { Min = 100000, Max = 3000000, Default = LS.intensity },
    Step = 100000,
    Callback = function(v) LS.intensity = math.floor(tonumber(v) or 1000000) end,
  })
  LagSec:Input({
    Title = "Demon Rise Height",
    Placeholder = "100",
    Numeric = true,
    Callback = function(v) LS.height = tonumber(v) or LS.height end,
  })
  LagSec:Input({
    Title = "Demon Rise Speed",
    Placeholder = "80",
    Numeric = true,
    Callback = function(v) LS.speed = tonumber(v) or LS.speed end,
  })
  LagSec:Button({ Title = "Trigger Lag", Callback = trigger })
  LagSec:Keybind({
    Title = "Lag Switch Keybind",
    Flag = "Keybind_LagSwitch",
    Default = "",
    Mode = "Toggle",
    Callback = function() trigger() end,
  })
  local lagFloat
  LagSec:Toggle({
    Title = "Show Lag Button",
    Flag = "NeoLagSwitchFloat",
    Value = false,
    Callback = function(state)
      if state then
        if getgenv().NeoFloat and getgenv().NeoFloat.Create then
          lagFloat = getgenv().NeoFloat.Create({
            Id = "LagSwitch",
            Title = "LAG",
            Mode = "action",
            GetState = function() return false end,
            SetState = function() trigger() end,
          })
        end
      else
        if lagFloat then
          pcall(function() lagFloat:Destroy() end)
          lagFloat = nil
        end
      end
    end,
  })
  if getgenv().NeoAddFloatingLockToggle then
    pcall(
      function()
        getgenv().NeoAddFloatingLockToggle(
          LagSec,
          " Lock Lag Button",
          "LagSwitchFloatingLock",
          "LagSwitchFloating"
        )
      end
    )
  end
end)
end)
end
end)
