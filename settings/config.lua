-- agent Neo studio | Minor update: settings/config.lua
local CfgSec = SettingsTab:Section({ Title = "Config", Side = "Right", Collapsed = false })
CfgSec:Paragraph({
  Title = "Auto-saved",
  Desc = "Every change is saved to " .. CFG_FILE .. " and restored next time.",
})
CfgSec:Button({
  Title = "Save Now",
  Callback = function()
    saveQueued = false
    save()
    notify("Config", "Saved")
  end,
})
CfgSec:Button({
  Title = "Copy Config (JSON)",
  Callback = function()
    local ok = copyText(HttpService:JSONEncode(State))
    notify("Config", ok and "Copied to clipboard" or "Clipboard not available")
  end,
})
CfgSec:Input({
  Title = "Paste Config JSON",
  Placeholder = "Paste a config here to import it",
  ClearTextOnFocus = false,
  Callback = function(text)
    if syncing or not text or text == "" then return end
    local ok, data = pcall(function() return HttpService:JSONDecode(text) end)
    if not ok or type(data) ~= "table" then
      notify("Config", "Invalid JSON", 3)
      return
    end
    mergeInto(State, data)
    if State.theme ~= "Custom" and not THEME_BY[State.theme] then State.theme = "Pure Mono" end
    applyAll()
    syncAll()
    save()
    notify("Config", "Imported")
  end,
})
CfgSec:Button({
  Title = "Reset Everything",
  Callback = function()
    for k in pairs(State) do
      State[k] = nil
    end
    for k, v in pairs(deepCopy(DEFAULTS)) do
      State[k] = v
    end
    applyAll()
    syncAll()
    save()
    notify("Config", "Reset to defaults")
  end,
})
CfgSec:Button({
  Title = "UI Features Report",
  Callback = function()
    local wins = {
      "SetBackgroundImage",
      "SetBackgroundImageTransparency",
      "ToggleTransparency",
      "SetUIScale",
      "SetToggleKey",
      "SetSize",
      "EditOpenButton",
    }
    local ok_, no_ = {}, {}
    for _, n in ipairs(wins) do
      if Window and type(Window[n]) == "function" then
        ok_[#ok_ + 1] = n
      else
        no_[#no_ + 1] = n
      end
    end
    local e = getEP()
    local extras = {}
    for _, n in ipairs({ "Glow", "Particles", "Background" }) do
      extras[#extras + 1] = n .. "=" .. ((e and e[n]) and "yes" or "no")
    end
    local msg = "Window OK: "
      .. table.concat(ok_, ", ")
      .. "\nMissing: "
      .. (#no_ > 0 and table.concat(no_, ", ") or "none")
      .. "\nEnhancementPack: "
      .. table.concat(extras, " ")
    warn("[UI Report]\n" .. msg)
    notify("UI Report", msg, 8)
  end,
})

pcall(function() ThemeSec:Open() end)
pcall(function() CustomSec:Open() end)
pcall(function() BgSec:Open() end)
pcall(function() FxSec:Open() end)
pcall(function() WinSec:Open() end)
pcall(function() CfgSec:Open() end)

local myId = (getgenv().NeoUILoopId or 0) + 1
getgenv().NeoUILoopId = myId
local function nextTheme()
  local idx = 0
  for i, n in ipairs(THEMES) do
    if n == State.theme then
      idx = i
      break
    end
  end
  local n = THEMES[(idx % #THEMES) + 1]
  applyTheme(n, true)
  setCtl(H.theme, n, { "Select", "SetValue", "Set" })
end
task.spawn(function()
  local hue, lastCycle = 0, os.clock()
  while getgenv().NeoUILoopId == myId do
    task.wait(0.2)
    if State.rainbow then
      hue = (hue + 0.04 * State.rainbowSpeed) % 1
      pcall(function()
        local base = currentPalette()
        setPaletteLive(derive(Color3.fromHSV(hue, 0.85, 1), base.bg, base.text))
      end)
    elseif State.autoCycle and os.clock() - lastCycle >= State.cycleSec then
      lastCycle = os.clock()
      pcall(nextTheme)
    end
    if not State.autoCycle then lastCycle = os.clock() end
  end
end)

if hadSaved then task.spawn(function()
  task.wait(1.5)
  pcall(applyAll)
end) end
end

pcall(function()
  local CREDITS = {
    { role = "Owner  ✦✦✦", members = { "MITTO (v.nvz)", "505 (te.p)" } },
    { role = "Developer  ✦✦", members = { "3id (3id_0)", "Nino (lck3zzz)", "Rukia (zzz_rmi)" } },
    {
      role = "Friends  ✦",
      members = {
        "HzShawde (hzswirf)",
        "Gustekis (gustekis)",
        "idfc (y.rm_)",
        "DEBO (debo00030)",
        "Nick (nickk.am)",
        "ZOKI (zoki_elgayar)",
        "hbhb.tsuvtsu_71608",
        "hibeb0208",
      },
    },
  }
  local CreditsTab = Tabs.Credits
  if not CreditsTab then
    pcall(function()
      CreditsTab = Window:Tab({ Title = "Credits", Icon = "users", Locked = false })
      Tabs.Credits = CreditsTab
    end)
  end
  CreditsTab = CreditsTab or SettingsTab

  local NEO_ICON =
    getgenv().NeoImage("https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/main/EVADE/scr/Photo/Icon.png", nil)
  local CREDIT_IMAGES = {

  }
  local seen = {}
  for _, group in ipairs(CREDITS) do
