-- agent Neo studio | Update UI elements: core/characters.lua
-- agent Neo studio | Bug fixes: core/characters.lua
_neoCharSvc, _neoCharScanning, _neoCharFallback = nil, false, nil
_neoCharAttempts, _neoCharLastScan = 0, -1000
NeoCharService = function()
  if _neoCharSvc then return _neoCharSvc end
  do
    local okR, svcR = pcall(
      function() return require(game:GetService("ReplicatedStorage").Services.Asset.CharacterService) end
    )
    if okR and type(svcR) == "table" and type(svcR.GetCharacters) == "function" then
      _neoCharSvc = svcR
      return svcR
    end
  end
  if not getgenv().NeoAllLoaded then return _neoCharFallback or nil end

  if not _neoCharScanning and type(getgc) == "function" and _neoCharAttempts < 4 and os.clock() - _neoCharLastScan > 20 then
    _neoCharScanning = true
    _neoCharAttempts = _neoCharAttempts + 1
    _neoCharLastScan = os.clock()
    task.spawn(function()
      local ok, gcTable = pcall(getgc, true)
      if ok and type(gcTable) == "table" then
        for i = 1, #gcTable do
          if i % 500 == 0 then task.wait() end
          local v = gcTable[i]
          if type(v) == "table" then
            local ok2, fn = pcall(rawget, v, "GetCharacters")
            if ok2 and type(fn) == "function" then
              _neoCharSvc = v
              break
            end
          end
          if i % 500 == 0 then task.wait() end
        end
      end
      _neoCharScanning = false
    end)
  end
  if _neoCharSvc then return _neoCharSvc end
  if _neoCharFallback == nil then
    local ok, m = pcall(function() return require(ReplicatedStorage.Services.Asset.CharacterService) end)
    _neoCharFallback = (ok and m) or false
  end
  return _neoCharFallback or nil
end

getgenv().NeoIsDeadNow = function()
  local char = LP.Character
  if not char or not char.Parent then return true end
  local hum = char:FindFirstChildOfClass("Humanoid")
  if hum and hum.Health <= 0 then return true end
  local st = nil
  pcall(function()
    local svc = NeoCharService()
    local me = svc and svc:GetLocalCharacter()
    if me and me.DataRegistry then st = me.DataRegistry:Get("State") end
  end)
  return st == "Dead" or st == "Downed"
end
