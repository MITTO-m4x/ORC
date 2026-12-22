-- agent Neo studio | Update labels: extras/menus.lua
-- agent Neo studio | Fix typo: extras/menus.lua
local SM = Tabs.Misc:Section({ Title = "Speed Meter", Side = "Right", Collapsed = false })
SM:Toggle({
  Title = "Speed Meter HUD",
  Value = false,
  Callback = function(v)
    S.speed = v
    sync()
  end,
})
SM:Toggle({
  Title = "Bhop Trainer (landing timing)",
  Value = false,
  Callback = function(v)
    S.trainer = v
    sync()
  end,
})
SM:Button({
  Title = "Reset Peak and Streak",
  Callback = function()
    peak, streak, best = 0, 0, 0
    if ui.trainS then ui.trainS.Text = "STREAK 0  |  BEST 0" end
    notify("Speed Meter", "Reset", 2)
  end,
})
lazy(0.1)

local RA = Tabs.Misc:Section({ Title = "Revive Assist", Side = "Right", Collapsed = false })
RA:Toggle({
  Title = "Downed Teammates List",
  Value = false,
  Callback = function(v)
    S.downedList = v
    sync()
  end,
})
RA:Toggle({
  Title = "Arrow To Nearest Downed",
  Value = false,
  Callback = function(v)
    S.downedArrow = v
    sync()
  end,
})
lazy(0.1)

local RH = Tabs.ESP:Section({ Title = "Round HUD", Side = "Right", Collapsed = false })
RH:Toggle({
  Title = "Round HUD (alive, downed, nextbots, ping, fps)",
  Value = false,
  Callback = function(v)
    S.round = v
    sync()
  end,
})
lazy(0.1)

if PREMIUM then

  local RD = Tabs.ESP:Section({ Title = "Radar & Danger Alert", Side = "Right", Collapsed = false })
  RD:Toggle({
    Title = "Nextbot Radar (screen edge arrows)",
    Value = false,
    Callback = function(v)
      S.radar = v
      sync()
    end,
  })
  RD:Slider({
    Title = "Radar Range",
    Value = { Min = 50, Max = 600, Default = 250 },
    Step = 10,
    Callback = function(v) S.radarRange = tonumber(v) or 250 end,
  })
  RD:Toggle({
    Title = "Danger Alert (red flash + beep)",
    Value = false,
    Callback = function(v)
      S.alert = v
      sync()
    end,
  })
  RD:Slider({
    Title = "Alert Distance",
    Value = { Min = 20, Max = 150, Default = 60 },
    Step = 5,
    Callback = function(v) S.alertDist = tonumber(v) or 60 end,
  })
  lazy(0.1)

  if Tabs.OP then
    local FILE = "NeoHyper_UnlockPresets.json"
    local presets = {}
    pcall(function()
      if isfile and readfile and isfile(FILE) then
        presets = game:GetService("HttpService"):JSONDecode(readfile(FILE)) or {}
      end
    end)
    local function persist()
      pcall(function()
        if writefile then writefile(FILE, game:GetService("HttpService"):JSONEncode(presets)) end
      end)
    end
    local slot = "1"
    local UP = Tabs.OP:Section({ Title = "Unlock Presets", Side = "Left", Collapsed = false })
    UP:Dropdown({
      Title = "Preset slot",
      Values = { "1", "2", "3", "4", "5" },
      Value = "1",
      Callback = function(v) slot = tostring(type(v) == "table" and (v.Title or v[1]) or v) end,
    })
    local function api()
      local M = getgenv().Neo_UnlockAll
      if not (M and M.IsEnabled and M.IsEnabled() and M.GetLoadoutState) then
        notify("Unlock Presets", "Turn Unlock All on first", 3)
        return nil
      end
      return M
    end
    UP:Button({
      Title = "Save current loadout to slot",
      Callback = function()
        local M = api()
        if not M then return end
        presets[slot] = M.GetLoadoutState()
        persist()
        notify("Unlock Presets", "Saved to slot " .. slot, 3)
      end,
    })
    UP:Button({
      Title = "Load slot",
      Callback = function()
        local M = api()
        if not M then return end
        local p = presets[slot]
        if not p then
          notify("Unlock Presets", "Slot " .. slot .. " is empty", 3)
          return
        end
        task.spawn(function() pcall(M.ApplyLoadoutState, p, true) end)
        notify("Unlock Presets", "Loaded slot " .. slot, 3)
      end,
    })
    UP:Button({
      Title = "Clear slot",
      Callback = function()
        presets[slot] = nil
        persist()
        notify("Unlock Presets", "Cleared slot " .. slot, 3)
      end,
    })
  end
end
end)

task.spawn(function()
  NeoLazyWait(1.4)
  getgenv().NeoAllLoaded = true
  pcall(getgenv().NeoLoadReport)
  task.spawn(function()
    for _ = 1, 40 do
      task.wait(3)
      pcall(function()
        local T = getgenv().Tabs or Tabs
        if T and T.Misc then getgenv().NeoArrangeTab(T.Misc, getgenv().NeoMiscOrder) end
        for tabName, ord in pairs(getgenv().NeoTabOrders or {}) do
          if T and T[tabName] then pcall(getgenv().NeoArrangeTab, T[tabName], ord) end
        end
      end)
      pcall(function() getgenv().NeoArrangeTab(Main, getgenv().NeoHomeOrder) end)
    end
  end)
  pcall(function()
    local W = getgenv().WindUI or WindUI
    if W and W.Notify then W:Notify({
      Title = "Neo Hyper 2.6",
      Content = "All stages loaded",
      Duration = 3,
    }) end
  end)
end)
