-- agent Neo studio | Fix tooltip: survival/self_revive.lua
local function SelfRevive(force)
  if isReviving then return false end
  if force ~= true and not (getgenv().NeoIsDeadNow and getgenv().NeoIsDeadNow()) then return false end
  isReviving = true
  pcall(function()
    local events = getgenv().NeoEventsProxy
    local setMode = events and events:FindFirstChild("SetPlayerMode")
    if setMode then setMode:FireServer(true) end
  end)
  task.delay(0.4, function() isReviving = false end)
  return true
end
getgenv().NeoDoSelfRevive = SelfRevive
getgenv().NeoFastRevive = SelfRevive
local reviveLoopToken = 0
local function StartReviveLoop()
  reviveLoopToken = reviveLoopToken + 1
  local token = reviveLoopToken
  task.spawn(function()
    while autoReviveEnabled and token == reviveLoopToken do
      SelfRevive()
      task.wait(0.12)
    end
  end)
end
local function StopReviveLoop() reviveLoopToken = reviveLoopToken + 1 end
local ReviveSection = MiscTab:Section({
  Title = "Self Revive",
  Side = "Left",
  Collapsed = false,
})
ReviveSection:Toggle({
  Title = "Auto Self-Revive",
  Value = false,
  Callback = function(state)
    autoReviveEnabled = state
    if state then
      StartReviveLoop()
    else
      StopReviveLoop()
    end
    if WindUI and WindUI.Notify then
      WindUI:Notify({
        Title = "Self Revive",
        Content = state and "Auto-revive ENABLED" or "Auto-revive DISABLED",
        Duration = 2,
      })
    end
  end,
})
ReviveSection:Space()
ReviveSection:Button({
  Title = "Revive Now",
  Callback = function()
    local executed = SelfRevive()
    if WindUI and WindUI.Notify then
      WindUI:Notify({
        Title = "Self Revive",
        Content = executed and "Revive requested!" or "You are not dead!",
        Duration = 2,
      })
    end
  end,
})
ReviveSection:Space()
ReviveSection:Keybind({
  Title = "Revive Keybind",
  Flag = "Keybind_Revive",
  Default = "",
  Mode = "Press",
  Callback = function() SelfRevive() end,
})
ReviveSection:Space()
ReviveSection:Button({
  Title = "Force Spawn",
  Callback = function()
    pcall(function()
      local ev = getgenv().NeoEventsProxy:WaitForChild("SetPlayerMode")
      ev:FireServer(true)
    end)
    if WindUI and WindUI.Notify then
      WindUI:Notify({ Title = "Force Spawn", Content = "Fired SetPlayerMode(true)", Duration = 2 })
    end
  end,
})

local REVIVE_TARGETS = {
  {
    names = { "Game", "Respawn", "Downed", "CenterBottom", "Offers", "ReviveSlot" },
    button = "Revive",
    balance = "Balance",
  },
  {
    names = {
      "HomePage",
      "Root",
      "MainMenu",
      "Center",
      "Buttons",
      "Frame",
      "B",
      "ImageButton",
      "Locked",
      "Offers",
      "RespawnSlot",
    },
    button = "Respawn",
  },
}
local redirectOn = false
local redirectToken = 0
local overlays = {}
local function findTarget(t)
  local node = LP:FindFirstChild("PlayerGui")
  for _, name in ipairs(t.names) do
    node = node and node:FindFirstChild(name)
    if not node then return nil, nil end
  end
  return node:FindFirstChild(t.button), t.balance and node:FindFirstChild(t.balance) or nil
end
local function ownedRevives(balance)
  local n = 0
  pcall(function() n = tonumber(string.match(balance.Count.Text or "", "%d+")) or 0 end)
  return n
end
local function cleanOverlay(st)
  if st.overlay then pcall(function() st.overlay:Destroy() end) end
  if st.label and st.original then pcall(function() st.label.Text = st.original end) end
end
local function removeReviveOverlays()
  for t, st in pairs(overlays) do
    cleanOverlay(st)
    overlays[t] = nil
  end
end
local function syncReviveOverlays()
  for _, t in ipairs(REVIVE_TARGETS) do
    local btn, balance = findTarget(t)
    local st = overlays[t]
    if not btn then
      if st then
        cleanOverlay(st)
        overlays[t] = nil
      end
    else
      if st and st.btn ~= btn then
        cleanOverlay(st)
        st = nil
        overlays[t] = nil
      end
      if balance and ownedRevives(balance) > 0 then
        if st and st.overlay then st.overlay.Visible = false end
      else
        if not st then
          st = { btn = btn }
          overlays[t] = st
        end
        if not st.overlay then
          local o = Instance.new("TextButton")
          o.Name = "NeoFastReviveOverlay"
          o.Text = ""
          o.BackgroundTransparency = 1
          o.Size = UDim2.fromScale(1, 1)
          o.ZIndex = 1000
          o.AutoButtonColor = false
          o.Active = true
          o.Parent = btn
          o.Activated:Connect(function()
            local ok = SelfRevive()
            if WindUI and WindUI.Notify then
              WindUI:Notify({
                Title = "Fast Revive",
                Content = ok and "Revive requested!" or "Not down yet",
                Duration = 2,
              })
            end
          end)
          st.overlay = o
        end
        st.overlay.Visible = true
        pcall(function()
          local label = btn.Content and btn.Content:FindFirstChild("Label")
          if label and label:IsA("TextLabel") then
            if label ~= st.label then
              st.label, st.original = label, label.Text
            end
            if label.Text ~= "FAST REVIVE" then label.Text = "FAST REVIVE" end
          end
        end)
      end
    end
  end
end
ReviveSection:Space()
ReviveSection:Toggle({
  Title = "Revive Buttons = Fast Revive",
  Value = false,
  Callback = function(state)
    redirectOn = state == true
    redirectToken = redirectToken + 1
    if redirectOn then
      local mine = redirectToken
      task.spawn(function()
        while redirectOn and mine == redirectToken do
          pcall(syncReviveOverlays)
          task.wait(0.4)
        end
      end)
    else
      removeReviveOverlays()
    end
  end,
})
print("[Self-Revive] Loaded using Evade Method!")
end)
pcall(function()
