-- agent Neo studio | Optimize rendering: core/images.lua
-- agent Neo studio | Stability improvements: core/images.lua
do
  local G = getgenv()
  local function isImageBytes(b)
    if type(b) ~= "string" or #b < 64 then return false end
    local h4 = string.sub(b, 1, 4)
    return string.sub(b, 2, 4) == "PNG"
      or string.sub(b, 1, 2) == "\255\216"
      or h4 == "GIF8"
      or (h4 == "RIFF" and string.sub(b, 9, 12) == "WEBP")
  end
  task.spawn(pcall, function()
    task.wait(2.5)
    if not (listfiles and isfolder and readfile and delfile) then return end
    local function walk(dir, inAssets)
      local ok, list = pcall(listfiles, dir)
      if not ok or type(list) ~= "table" then return end
      for _, f in ipairs(list) do
        local isDir = false
        pcall(function() isDir = isfolder(f) end)
        if isDir then
          walk(f, inAssets or string.find(string.lower(f), "asset", 1, true) ~= nil)
        else
          local l = string.lower(f)
          if inAssets or l:match("%.png$") or l:match("%.jpe?g$") or l:match("%.webp$") or l:match("%.gif$") then
            task.wait()
            local okr, data = pcall(readfile, f)
            if okr and not isImageBytes(data) then pcall(delfile, f) end
          end
        end
      end
    end
    for _, d in ipairs({ "Neo-EVADE", "WindUI" }) do
      local okf, yes = pcall(isfolder, d)
      if okf and yes then walk(d, false) end
    end
  end)
  local cache = G.NeoImageCache or {}
  G.NeoImageCache = cache
  local BASES = {
    "https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/main/EVADE/scr/Photo/",
    "https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/refs/heads/main/EVADE/scr/Photo/",
  }
  G.NeoImage = function(url, fallback)
    if cache[url] ~= nil then return cache[url] or fallback end
    local file = string.match(tostring(url), "([^/]+)$")
    local candidates = { url }
    for _, b in ipairs(BASES) do
      candidates[#candidates + 1] = b .. tostring(file)
    end
    for _, u in ipairs(candidates) do
      local ok, body = pcall(function() return game:HttpGet(u) end)
      if ok and isImageBytes(body) then
        cache[url] = u
        return u
      end
    end
    warn("[Neo] image failed to download: " .. tostring(url))
    cache[url] = false
    return fallback
  end
end
