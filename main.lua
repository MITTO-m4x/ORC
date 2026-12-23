-- agent Neo studio | Update config: main.lua
local BASE_URL = "https://raw.githubusercontent.com/MITTO-m4x/ORC/main/"

local GROUPS = {
  { name = "run_guard", critical = true, files = { "core/run_guard.lua" } },
  { name = "services", critical = true, files = { "core/services.lua" } },
  { name = "camera", critical = true, files = { "core/camera_guard.lua" } },
  { name = "layout", critical = true, files = { "interface/tab_layout.lua" } },
  { name = "remotes", critical = true, files = { "core/remotes.lua" } },
  { name = "character", critical = true, files = { "core/characters.lua", "interface/library_and_themes.lua" } },
  { name = "glow", critical = true, files = { "interface/glow.lua" } },
  { name = "window", critical = true, files = { "core/images.lua", "interface/window.lua" } },
  { name = "sections", critical = true, files = { "interface/sections.lua" } },
  { name = "home", critical = true, files = { "home/home.lua" } },
  { name = "dashboard", files = { "home/chat_dashboard.lua" } },
  { name = "farm", files = { "farm/farm_logic.lua", "farm/farm_menu.lua", "server/server_control.lua", "protection/streak_and_anti.lua", "movement/noclip_slide_wallhop.lua", "visual/profile_changer.lua" } },
  { name = "esp", files = { "vision/player_esp.lua", "vision/nextbot_esp.lua", "vision/ticket_esp.lua", "vision/fog_and_bright.lua", "vision/barriers.lua", "vision/round_timer.lua" } },
  { name = "misc", files = { "movement/speed_and_jump.lua", "movement/fly.lua", "survival/carry_and_revive.lua", "survival/self_revive.lua", "survival/auto_crouch.lua", "movement/auto_trimp.lua", "movement/front_jump.lua", "movement/auto_jump_bhop.lua", "movement/ramp_boost.lua", "movement/cframe_flipper.lua", "fun/emote_speed.lua", "fun/demon_mode.lua", "movement/gravity.lua", "fun/lag_switch.lua" } },
  { name = "avatar", files = { "grab/orbit_grab.lua", "grab/arc_grab.lua", "avatar/avatar_change.lua", "avatar/body_parts.lua", "avatar/item_changers.lua" } },
  { name = "secret", files = { "tools/secret_tools.lua", "tools/cola_engine.lua", "tools/gun_mods.lua" } },
  { name = "mobile", files = { "interface/mobile_buttons.lua" } },
  { name = "settings", files = { "settings/core.lua", "settings/themes.lua", "settings/background.lua", "settings/effects.lua", "settings/window.lua", "settings/floating_buttons.lua", "settings/config.lua", "settings/credits.lua" } },
  { name = "extras", files = { "extras/state_and_gui.lua", "extras/game_data.lua", "extras/live_update.lua", "extras/menus.lua" } },
  { name = "unlock", files = { "unlock/menu.lua" } },
  { name = "vote", files = { "server/auto_vote.lua" } },
}

local env = setmetatable({ NEO_BASE_URL = BASE_URL }, { __index = getfenv() })
local lineMaps = {}

local function report(message)
  warn("[Neo] " .. message)
  pcall(function()
    game:GetService("StarterGui"):SetCore("SendNotification", {
      Title = "Neo Error",
      Text = message,
      Duration = 8,
    })
  end)
end

local function locate(message)
  for group, map in pairs(lineMaps) do
    local line = tonumber(string.match(message, "%f[%w_]" .. group .. ":(%d+)"))
    if line then
      for index = #map, 1, -1 do
        local part = map[index]
        if line >= part.first then
          return part.file .. " line " .. (line - part.first + 1)
        end
      end
    end
  end
end

local downloadCache = {}
local downloadState = {}

local function downloadNow(path)
  local cacheKey = BASE_URL .. path
  local lastError
  for attempt = 1, 2 do
    local ok, result = pcall(game.HttpGet, game, cacheKey)
    if ok and type(result) == "string" and #result > 0 and result ~= "404: Not Found" then
      return result
    end
    lastError = result
    task.wait(attempt * 0.25)
  end
  error("download failed: " .. path .. " (" .. tostring(lastError) .. ")", 0)
end

local function download(path)
  if downloadCache[path] ~= nil then
    if downloadCache[path] == false then
      error("download failed: " .. path, 0)
    end
    return downloadCache[path]
  end

  local state = downloadState[path]
  if not state then
    state = { done = false, source = nil, error = nil }
    downloadState[path] = state
  else
    local waitDeadline = os.clock() + 15
    while not state.done and os.clock() < waitDeadline do
      task.wait(0.05)
    end
    if not state.done then
      local ok, source = pcall(downloadNow, path)
      state.done = true
      state.source = ok and source or nil
      state.error = ok and nil or tostring(source)
      downloadCache[path] = ok and source or false
    end
    if state.error then
      error(state.error, 0)
    end
    return state.source
  end

  if not state.done then
    local ok, source = pcall(downloadNow, path)
    state.done = true
    state.source = ok and source or nil
    state.error = ok and nil or tostring(source)
    downloadCache[path] = ok and source or false
  end

  if state.error then
    error(state.error, 0)
  end
  return state.source
end

do
  local queue = {}
  local queued = {}
  for _, group in ipairs(GROUPS) do
    for _, path in ipairs(group.files) do
      if not queued[path] then
        queued[path] = true
        queue[#queue + 1] = path
      end
    end
  end

  local nextIndex = 1
  local function prefetchWorker()
    while true do
      local index = nextIndex
      nextIndex = nextIndex + 1
      local path = queue[index]
      if not path then return end
      pcall(download, path)
      task.wait()
    end
  end

  for _ = 1, math.min(6, #queue) do
    task.spawn(prefetchWorker)
  end
end

pcall(function()
  game:GetService("LogService").MessageOut:Connect(function(message, messageType)
    if messageType == Enum.MessageType.MessageError then
      local where = locate(message)
      if where then
        warn("[Neo] error is in " .. where)
      end
    end
  end)
end)

local function runGroup(group)
  local sources, map, line = {}, {}, 1
  for _, file in ipairs(group.files) do
    local source = download(file)
    local _, count = string.gsub(source, "\n", "")
    table.insert(sources, source)
    table.insert(map, { file = file, first = line })
    line = line + count
  end
  lineMaps[group.name] = map

  local chunk, compileError = loadstring(table.concat(sources), "=" .. group.name)
  if not chunk then
    error(compileError, 0)
  end
  return setfenv(chunk, env)()
end

for _, group in ipairs(GROUPS) do
  local ok, result = pcall(function()
    if group.name == "unlock" then
      getgenv().NeoUnlockAllSource = download("unlock/module.lua")
    end
    return runGroup(group)
  end)

  if not ok then
    local message = tostring(result)
    report(locate(message) and (locate(message) .. " - " .. message) or message)
    if group.critical then
      return
    end
  elseif result == false then
    return
  end
end
