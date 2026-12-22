-- NEO HYPER EVADE PREMIUM - loader
-- Change MITTO-m4x/Hyper_M4X_EVA to your GitHub repo, then run only this file.
local BASE_URL = "https://raw.githubusercontent.com/MITTO-m4x/Hyper_M4X_EVA/main/"

local FILES = {
    "core/run_guard.lua",
    "core/services.lua",
    "core/camera_guard.lua",
    "ui/layout.lua",
    "core/remotes.lua",
    "game/character.lua",
    "ui/library.lua",
    "ui/images.lua",
    "ui/sections.lua",
    "tabs/home.lua",
    "tabs/chat_dashboard.lua",
    "tabs/about_support.lua",
    "tabs/auto_anti.lua",
    "tabs/esp.lua",
    "tabs/misc.lua",
    "tabs/avatar.lua",
    "tabs/secret.lua",
    "tabs/mobile_buttons.lua",
    "tabs/settings.lua",
    "tabs/extras.lua",
    "unlock/ui.lua",
    "tabs/auto_vote.lua",
}

-- all files share one environment, so definitions in one are visible to the next
local env = setmetatable({ NEO_BASE_URL = BASE_URL }, { __index = getfenv() })

local function fetch(path)
    local ok, src = pcall(game.HttpGet, game, BASE_URL .. path)
    if not ok then error("[Neo] download failed: " .. path .. " - " .. tostring(src), 0) end
    return src
end

local function compile(path, src)
    local fn, err = loadstring(src, "=" .. path)
    if not fn then error("[Neo] compile error in " .. path .. ": " .. tostring(err), 0) end
    return setfenv(fn, env)
end

for _, path in ipairs(FILES) do
    if path == "unlock/ui.lua" then
        getgenv().NeoUnlockAllSource = fetch("unlock/module.lua")
    end
    if compile(path, fetch(path))() == false then return end
end
