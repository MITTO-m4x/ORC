-- agent Neo studio | Small patch: extras/game_data.lua
-- agent Neo studio | General improvements: extras/game_data.lua
local function myParts()
  local c = LP.Character
  return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
end
local lastScan = 0
local function refreshData()
  local root = myParts()

  local bots = {}
  local pf = workspace:FindFirstChild("Players")
  if pf then
    for _, m in ipairs(pf:GetChildren()) do
      if m:IsA("Model") and m:GetAttribute("Team") == "Nextbot" then
        local r = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
        if r then bots[#bots + 1] = r end
      end
    end
  end
  D.bots = bots

  local alive, downedN, downed = 0, 0, {}
  local okS, svc = pcall(function() return NeoCharService() end)
  if okS and svc then
    local okC, chars = pcall(function() return svc:GetCharacters() end)
    if okC and type(chars) == "table" then
      for i = 1, #chars do
        local v = chars[i]
        if type(v) == "table" and v.Done and v.PrimaryPart then
          local model = v.PrimaryPart.Parent
          if not (model and model:GetAttribute("Team") == "Nextbot") then
            local st = nil
            pcall(function() st = v.State and v.State.State end)
            if st == "Downed" then
              downedN = downedN + 1
              if not v.Local then
                local d = root and (v.PrimaryPart.Position - root.Position).Magnitude or 0
                downed[#downed + 1] =
                  { name = model and model.Name or "?", pos = v.PrimaryPart.Position, dist = d }
              end
            elseif st ~= "Dead" then
              alive = alive + 1
            end
          end
        end
      end
    end
  end
  table.sort(downed, function(a, b) return a.dist < b.dist end)
  D.downed, D.alive, D.downedCount = downed, alive, downedN
end
