-- agent Neo studio | Fix state sync: visual/profile_changer.lua
local FakeSection = AutoTab:Section({
  Title = "Visual Profile Changer (Local)",
  Side = "Left",
  Collapsed = false,
})

local FAKE_KEYS = {
  "Level",
  "XP",
  "Tokens",
  "Points",
  "Tickets",
  "TicketsIn",
  "Vouchers",
  "Wins",
  "Streak",
  "StreakIn",
  "ToolUses",
}
local FakeData = {}
for _, k in ipairs(FAKE_KEYS) do
  FakeData[k] = ""
end

local FAKE_PATHS = {
  Level = {
    { "HomePage", "Root", "Bottom", "Level", "Level", mode = "lvl" },
    { "Menu", "Views", "Inventory", "CharacterView", "Upgrades", "Level", "Level", mode = "lvl" },
    { "Menu", "Views", "Default", "Bottom", "Level", "Level", mode = "lvl" },
  },
  Tokens = {
    { "HomePage", "Root", "Bottom", "Left", "Tokens", "Pill", "Body", "Amount" },
    { "ShopPage", "Currencies", "Tokens", "Pill", "Body", "Amount" },
    {
      "Menu",
      "Views",
      "Inventory",
      "CharacterView",
      "Upgrades",
      "Purchase",
      "Frame",
      "ShopSelect",
      "Currencies",
      "Tokens",
      "Body",
      "Amount",
    },
    { "Menu", "Views", "Default", "Bottom", "Left", "Tokens", "Cash" },
  },
  Points = {
    { "HomePage", "Root", "Bottom", "Left", "Points", "Pill", "Body", "Amount" },
    { "ShopPage", "Currencies", "Points", "Pill", "Body", "Amount" },
    { "Menu", "Views", "Default", "Bottom", "Left", "Points", "Cash" },
  },
  Tickets = {
    { "HomePage", "Root", "Bottom", "Left", "Tickets", "Pill", "Body", "Amount" },
    { "ShopPage", "Currencies", "Tickets", "Pill", "Body", "Amount" },
    { "EventPage", "Stage", "Left", "Tickets", "Pill", "Body", "Amount" },
    { "Game", "HUD", "Overlay", "CharacterStatus", "BottomLeft", "Tickets", "Cash" },
  },
  Vouchers = {
    { "HomePage", "Root", "Bottom", "Left", "Vouchers", "Pill", "Body", "Amount" },
    { "ShopPage", "Currencies", "Vouchers", "Pill", "Body", "Amount" },
  },
  Wins = {
    { "HomePage", "Root", "Bottom", "Left", "Survivals", "Pill", "Body", "Amount" },
    { "Menu", "Views", "Default", "Bottom", "Left", "Survivals", "Cash" },
  },
  Streak = {
    { "HomePage", "Root", "Bottom", "Left", "Streak", "Pill", "Body", "Amount" },
    { "Game", "HUD", "Overlay", "CharacterStatus", "BottomLeft", "Attributes", "Streak", "Cash" },
  },
}

local function addPath(key, entry)
  FAKE_PATHS[key] = FAKE_PATHS[key] or {}
  table.insert(FAKE_PATHS[key], entry)
end
local function dropHud(key)
  local out = {}
  for _, e in ipairs(FAKE_PATHS[key]) do
    if e[1] ~= "Game" then out[#out + 1] = e end
  end
  FAKE_PATHS[key] = out
end
dropHud("Tickets")
dropHud("Streak")
FAKE_PATHS.TicketsIn = { { "Game", "HUD", "Overlay", "CharacterStatus", "BottomLeft", "Tickets", "Cash" } }
FAKE_PATHS.StreakIn =
  { { "Game", "HUD", "Overlay", "CharacterStatus", "BottomLeft", "Attributes", "Streak", "Cash" } }
FAKE_PATHS.XP = {
  { "HomePage", "Root", "Bottom", "Level", "Experience", mode = "lvl" },
  { "Menu", "Views", "Inventory", "CharacterView", "Upgrades", "Level", "Experience", mode = "lvl" },
}
FAKE_PATHS.ToolUses = { { "Game", "HUD", "Overlay", "ToolInfo", "Center", "Amount", "Remaining", mode = "lvl" } }

for _, k in ipairs({ "Boost", "EventValue", "RewardAmount", "ItemAmount" }) do
  table.insert(FAKE_KEYS, k)
  FakeData[k] = ""
end
FAKE_PATHS.Boost = { { "Shared", "PlayWave", "Boost", mode = "lvl" } }
FAKE_PATHS.EventValue =
  { { "Game", "HUD", "Overlay", "CharacterStatus", "BottomLeft", "EventMachine", "Value", mode = "lvl" } }
FAKE_PATHS.RewardAmount = {
  { "MissionsPage", "RewardPrompt", "Amount", "Count", mode = "lvl" },
  { "EventPage", "RewardPrompt", "Amount", "Count", mode = "lvl" },
  { "EventPage", "PurchasePrompt", "Amount", "Count", mode = "lvl" },
  { "ShopPage", "Dock", "PurchasePanel", "Amount", "Count", mode = "lvl" },
}
FAKE_PATHS.ItemAmount = {
  { "Menu", "Views", "Inventory", "CharacterView", "Slots", "Desc", "Amount", mode = "lvl" },
  { "Menu", "Views", "Inventory", "Backpack", "Inspect", "Left", "Init", "Frame", "Amount", mode = "lvl" },
}
addPath("Streak", { "Shared", "Popups", "Streak", "Frame", "a", "StreakVal", mode = "lvl" })
addPath("Streak", { "Shared", "Popups", "DailyLogin", "Frame", "a", "Streak", mode = "lvl" })

local lbMissAt = {}
local function lbEntry(category)
  return {
    fn = function()
      if lbMissAt[category] and tick() - lbMissAt[category] < 3 then return nil end
      local node = LP:FindFirstChild("PlayerGui")
      for _, n in ipairs({ "Menu", "Views", "Leaderboard", "Center", "MenuOptions", "Options", category }) do
        node = node and node:FindFirstChild(n)
      end
      if not node then
        lbMissAt[category] = tick()
        return nil
      end
      local row = node:FindFirstChild(LP.Name) or node:FindFirstChild(LP.DisplayName)
      if not row then
        for _, c in ipairs(node:GetChildren()) do
          local u = c:FindFirstChild("Username")
          if
            u
            and u:IsA("TextLabel")
            and (u.Text == LP.Name or u.Text == LP.DisplayName or u.Text == "@" .. LP.Name)
          then
            row = c
            break
          end
        end
      end
      local num = row and row:FindFirstChild("Num")
      if not num then lbMissAt[category] = tick() end
      return num
    end,
  }
end
addPath("Wins", lbEntry("Survivals"))
addPath("Level", lbEntry("Levels"))
addPath("Streak", lbEntry("Streaks"))

local FAKE_LINK = { TicketsIn = "Tickets", StreakIn = "Streak" }
local linkInside = true
local function effective(key)
  local v = FakeData[key]
  if (v == nil or v == "") and linkInside and FAKE_LINK[key] then v = FakeData[FAKE_LINK[key]] end
  return v
end
local KeepActive = false
local keepToken = 0
local labelState = {}
local function FormatNum(numStr)
  local str = tostring(numStr):gsub("[^0-9]", "")
  if str == "" then return "" end
  local rev = str:reverse():gsub("(%d%d%d)", "%1,"):reverse()
  if rev:sub(1, 1) == "," then rev = rev:sub(2) end
  return rev
end
local function resolve(entry)
  if entry.fn then
    local ok, l = pcall(entry.fn)
    return ok and l or nil
  end
  local cur = LP:FindFirstChild("PlayerGui")
  for i = 1, #entry do
    if not cur then return nil end
    cur = cur:FindFirstChild(entry[i])
  end
  if cur and (cur:IsA("TextLabel") or cur:IsA("TextButton") or cur:IsA("TextBox")) then return cur end
  return nil
end
local function render(entry, label, value)
  if entry.mode == "lvl" then
    local out, n = tostring(label.Text):gsub("%d[%d,%.]*", value, 1)
    if n == 0 then return value end
    return out
  end
  return value
end
local function setLabel(entry, label, value)
  local st = labelState[label]
  if not st then
    st = { orig = label.Text }
    labelState[label] = st
    st.conn = label:GetPropertyChangedSignal("Text"):Connect(function()
      if not st.target then return end
      local want = render(entry, label, st.target)
      if label.Text ~= want then label.Text = want end
    end)
  end
  st.target = value
  local want = render(entry, label, value)
  if label.Text ~= want then label.Text = want end
end
local function ApplyFakeStats()
  for key, entries in pairs(FAKE_PATHS) do
    local v = effective(key)
    if v ~= nil and v ~= "" then
      local shown = FormatNum(v)
      if shown ~= "" then
        for _, entry in ipairs(entries) do
          local label = resolve(entry)
          if label then pcall(setLabel, entry, label, shown) end
        end
      end
    end
  end
end
local function ResetStats()
  for label, st in pairs(labelState) do
    pcall(function()
      if st.conn then st.conn:Disconnect() end
    end)
    pcall(function()
      if label.Parent then label.Text = st.orig end
    end)
  end
  labelState = {}
end
local function StartKeep()
  keepToken = keepToken + 1
  local my = keepToken
  task.spawn(function()
    while KeepActive and my == keepToken do
      pcall(ApplyFakeStats)
      task.wait(0.5)
    end
  end)
end

local counter = { enabled = false, rate = 1, interval = 5, token = 0 }
local function CounterBase()
  local n = tonumber((tostring(FakeData.Tickets):gsub("[^%d]", "")))
  if n then return n end
  for _, entry in ipairs(FAKE_PATHS.Tickets) do
    local l = resolve(entry)
    if l then
      local st = labelState[l]
      local d = tostring(st and st.orig or l.Text):gsub("[^%d]", "")
      if d ~= "" then return tonumber(d) or 0 end
    end
  end
  return 0
end
local function StartCounter()
  counter.token = counter.token + 1
  local my = counter.token
  task.spawn(function()
    local val = CounterBase()
    while counter.enabled and my == counter.token do
      FakeData.Tickets = tostring(val)
      pcall(ApplyFakeStats)
      task.wait(math.max(0.2, counter.interval))
      val = val + counter.rate
    end
  end)
end
local function notify(title, content, dur)
  pcall(function()
    if WindUI then WindUI:Notify({ Title = title, Content = content, Duration = dur or 3 }) end
  end)
end
FakeSection:Paragraph({
  Title = "Information",
  Desc = "Client-side only. Tickets / Tokens / Points / Vouchers / Wins / Streak / Level are changed everywhere the game shows them (Home, Shop, Event, in-round HUD).",
})
local inputs = {
  { "Level", "Set Fake Level", "Example: 9999" },
  { "XP", "Set Fake XP (current)", "Example: 480" },
  { "Tokens", "Set Fake Tokens (coins)", "Example: 1000000" },
  { "Points", "Set Fake Points", "Example: 50000" },
  { "Tickets", "Tickets - OUTSIDE (Home / Shop / Event)", "Example: 250000" },
  { "TicketsIn", "Tickets - INSIDE (in-round HUD)", "Empty = same as outside" },
  { "Vouchers", "Set Fake Vouchers", "Example: 100" },
  { "Wins", "Set Fake Wins (+ Leaderboard)", "Example: 1500" },
  { "Streak", "Streak - OUTSIDE (Home / Popups / Leaderboard)", "Example: 99" },
  { "StreakIn", "Streak - INSIDE (in-round HUD)", "Empty = same as outside" },
  { "ToolUses", "Set Fake Tool Uses Left", "Example: 99" },
  { "Boost", "Set Fake Play-Wave Boost", "Example: 5" },
  { "EventValue", "Set Fake Event Counter (HUD)", "Example: 100" },
  { "RewardAmount", "Set Fake Reward / Purchase Amount", "Example: 500" },
  { "ItemAmount", "Set Fake Item Amount (Inventory)", "Example: 99" },
}
for _, row in ipairs(inputs) do
  FakeSection:Input({
    Title = row[2],
    Placeholder = row[3],
    Numeric = true,
    Callback = function(val) FakeData[row[1]] = tostring(val or "") end,
  })
end
FakeSection:Toggle({
  Title = "Inside follows Outside (Tickets / Streak)",
  Value = true,
  Callback = function(state) linkInside = state == true end,
})
FakeSection:Button({
  Title = "Fill Everything (Flex Preset)",
  Callback = function()
    local preset = {
      Level = "999",
      XP = "999",
      Tokens = "9999999",
      Points = "999999",
      Tickets = "9999999",
      Vouchers = "999",
      Wins = "9999",
      Streak = "999",
      ToolUses = "99",
    }
    for k, v in pairs(preset) do
      FakeData[k] = v
    end
    KeepActive = true
    StartKeep()
    pcall(ApplyFakeStats)
    notify("Flex Preset", "Everything filled and kept active", 3)
  end,
})
FakeSection:Toggle({
  Title = "Keep Stats Active (Auto-Update)",
  Value = false,
  Callback = function(state)
    KeepActive = state == true
    if KeepActive then
      StartKeep()
    else
      keepToken = keepToken + 1
    end
    notify("Fake Stats", KeepActive and "Auto-Update Enabled" or "Auto-Update Disabled", 2)
  end,
})
FakeSection:Toggle({
  Title = "Live Ticket Counter (grows by itself)",
  Value = false,
  Callback = function(state)
    counter.enabled = state == true
    if counter.enabled then
      KeepActive = true
      StartKeep()
      StartCounter()
    else
      counter.token = counter.token + 1
    end
  end,
})
FakeSection:Input({
  Title = "Counter: tickets per step",
  Placeholder = "Default: 1",
  Numeric = true,
  Callback = function(val) counter.rate = math.max(1, tonumber(val) or 1) end,
})
FakeSection:Input({
  Title = "Counter: seconds per step",
  Placeholder = "Default: 5",
  Numeric = true,
  Callback = function(val) counter.interval = math.max(0.2, tonumber(val) or 5) end,
})
FakeSection:Button({
  Title = "Apply Fake Stats Once",
  Callback = function()
    local any = false
    for _, k in ipairs(FAKE_KEYS) do
      if FakeData[k] ~= "" then any = true end
    end
    if not any then
      notify("Error", "Please fill at least one field!", 3)
      return
    end
    ApplyFakeStats()
    notify("Applied!", "Fake stats set!", 3)
  end,
})

local findSeen, replaceWith, customN = "", "", 0
local function digitsOf(v) return (tostring(v):gsub("[^%d]", "")) end
local function eachLabel(callback)
  local pg = LP:FindFirstChild("PlayerGui")
  if not pg then return end
  local all = pg:GetDescendants()
  for i = 1, #all do
    local o = all[i]
    if o:IsA("TextLabel") or o:IsA("TextButton") then callback(o) end
    if i % 600 == 0 then task.wait() end
  end
end
FakeSection:Input({
  Title = "FIND: the number you see now",
  Placeholder = "Example: 2481 (commas are fine)",
  Numeric = true,
  Callback = function(val) findSeen = tostring(val or "") end,
})
FakeSection:Input({
  Title = "REPLACE with",
  Placeholder = "Example: 99999",
  Numeric = true,
  Callback = function(val) replaceWith = tostring(val or "") end,
})
FakeSection:Button({
  Title = "Find & Replace Everywhere",
  Callback = function()
    local seen, new = digitsOf(findSeen), digitsOf(replaceWith)
    if seen == "" or new == "" then
      notify("Find & Replace", "Fill both boxes: the number you see now, and the number you want.", 4)
      return
    end
    task.spawn(function()
      local found = {}
      eachLabel(function(o)
        local first = tostring(o.Text):match("%d[%d,%.]*")
        if first and digitsOf(first) == seen then found[#found + 1] = o end
      end)
      if #found == 0 then
        notify(
          "Find & Replace",
          "No label shows " .. seen .. " right now. Open the page that shows it, then try again.",
          5
        )
        return
      end
      customN = customN + 1
      local key = "Custom" .. customN
      FAKE_PATHS[key] = {}
      for _, o in ipairs(found) do
        FAKE_PATHS[key][#FAKE_PATHS[key] + 1] =
          { fn = function() return o.Parent and o or nil end, mode = "lvl" }
      end
      FakeData[key] = new
      table.insert(FAKE_KEYS, key)
      KeepActive = true
      StartKeep()
      pcall(ApplyFakeStats)
      notify("Find & Replace", #found .. " place(s) changed and kept active", 4)
    end)
  end,
})
FakeSection:Button({
  Title = "Export every number on screen (file)",
  Callback = function()
    task.spawn(function()
      local lines, seenText = {}, {}
      eachLabel(function(o)
        local t = tostring(o.Text)
        if t:match("%d") and #t <= 40 then
          local line = o:GetFullName() .. "  =  " .. t
          if not seenText[line] then
            seenText[line] = true
            lines[#lines + 1] = line
          end
        end
      end)
      local body = table.concat(lines, "\n")
      pcall(function()
        if makefolder and isfolder and not isfolder("Neo_Dump") then makefolder("Neo_Dump") end
        if writefile then writefile("Neo_Dump/UI_Numbers.txt", body) end
      end)
      pcall(function()
        if setclipboard then setclipboard(body) end
      end)
      notify("Export", #lines .. " labels saved to Neo_Dump/UI_Numbers.txt (also copied)", 5)
    end)
  end,
})
FakeSection:Button({
  Title = "Scan UI (how many places found)",
  Callback = function()
    local parts = {}
    for _, key in ipairs(FAKE_KEYS) do
      local c = 0
      for _, entry in ipairs(FAKE_PATHS[key]) do
        if resolve(entry) then c = c + 1 end
      end
      parts[#parts + 1] = key .. " " .. c .. "/" .. #FAKE_PATHS[key]
    end
    notify("Profile scan", table.concat(parts, "  |  "), 7)
  end,
})
FakeSection:Button({
  Title = "Reset to Real Stats",
  Callback = function()
    KeepActive = false
    keepToken = keepToken + 1
    counter.enabled = false
    counter.token = counter.token + 1
    for _, k in ipairs(FAKE_KEYS) do
      FakeData[k] = ""
    end
    ResetStats()
    notify("Reset", "Restored your real stats", 3)
  end,
})
print("[Auto & Anti Tab] Fake Stats Loaded!")
end)
end
end)
