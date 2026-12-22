-- agent Neo studio | Update theme colors: tools/cola_engine.lua
local sodaSec = T:Section({ Title = "Cola Engine", Side = "Right", Collapsed = false })
local colaInfo, colaReady = nil, false
pcall(function()
  local colaModule = require(RS.Tools.Cola)
  colaInfo = colaModule.Tasks[1].AutomaticFunctions[2].Methods[1].Info
  colaReady = type(colaInfo) == "table"
end)
local sodaDuration = tonumber(colaInfo and colaInfo.Duration) or 10
local sodaSpeed = tonumber(colaInfo and colaInfo.SpeedBoost) or 15
local sodaEndless, sodaBoost = false, false
local sodaHooked, sodaMeta, sodaOld = false, nil, nil

local function sodaVignette()
  if not colaInfo or type(firesignal) ~= "function" then return end
  local duration = sodaBoost and sodaDuration or colaInfo.Duration
  pcall(
    function()
      firesignal(getgenv().NeoEventsProxy.SharedUISetType.OnClientEvent, "Vignette", colaInfo.Color, duration, true)
    end
  )
end
local function sodaSpeedBoost(kind)
  local char = LP.Character
  if not char or type(firesignal) ~= "function" then return end
  local tag = char:GetAttribute("Tag")
  if not tag then return end
  local speed = sodaBoost and sodaSpeed or colaInfo.SpeedBoost
  local duration = sodaBoost and sodaDuration or colaInfo.Duration
  pcall(
    function()
      firesignal(getgenv().NeoEventsProxy.CharacterTask.OnClientEvent, tag, "Movement", {
        SpeedChange = { Value = speed, Duration = duration, Type = kind or "Cola" },
      })
    end
  )
end
local function sodaApplyHook()
  if sodaHooked then return end
  if type(getrawmetatable) ~= "function" or type(newcclosure) ~= "function" then return end
  sodaMeta = getrawmetatable(game)
  sodaOld = sodaMeta.__namecall
  local old = sodaOld
  pcall(setreadonly, sodaMeta, false)
  sodaMeta.__namecall = newcclosure(function(self, ...)
    local method = getnamecallmethod and getnamecallmethod() or ""
    if method == "FireServer" or method == "fireServer" then

    end

    return old(self, ...)
  end)
  pcall(setreadonly, sodaMeta, true)
  sodaHooked = true
end

local function sodaApplyHookReal()
  if sodaHooked then return true end
  if type(getrawmetatable) ~= "function" or type(newcclosure) ~= "function" then return false end
  local ok = pcall(function()
    sodaMeta = getrawmetatable(game)
    sodaOld = sodaMeta.__namecall
    local old = sodaOld
    setreadonly(sodaMeta, false)
    sodaMeta.__namecall = newcclosure(function(self, ...)
      local args = { ... }
      local method = (getnamecallmethod and getnamecallmethod()) or ""
      if tostring(method) == "FireServer" then

      end

      return old(self, ...)
    end)
    setreadonly(sodaMeta, true)
    sodaHooked = true
  end)
  return ok and sodaHooked
end

local sodaClientConn = nil
local function sodaWireClient()
  if sodaClientConn then return end
  pcall(function()
    local ev = getgenv().NeoEventsProxy and getgenv().NeoEventsProxy:FindFirstChild("SharedUISetType")

  end)

  pcall(function()
    if type(getrawmetatable) ~= "function" then return end
    sodaMeta = getrawmetatable(game)
    sodaOld = sodaMeta.__namecall
    local old = sodaOld
    setreadonly(sodaMeta, false)
    sodaMeta.__namecall = newcclosure(function(self, ...)
      local method = getnamecallmethod()
      if method == "FireServer" and sodaEndless then

      end
      local r = old(self, ...)
      return r
    end)
    setreadonly(sodaMeta, true)
    sodaHooked = true
  end)

  if sodaClientConn then sodaClientConn:Disconnect() end
  local lastBoost = 0
  sodaClientConn = RunService.Heartbeat:Connect(function()
    if not (sodaEndless or sodaBoost) then return end
    if tick() - lastBoost < 0.35 then return end
    local char = LP.Character
    if not char then return end
    local tool = char:FindFirstChildOfClass("Tool")
    if tool and (tool.Name == "Cola" or tool.Name:lower():find("cola")) then

    end
  end)

  pcall(function()
    if not (getrawmetatable and setreadonly and newcclosure and getnamecallmethod) then return end
    local meta = getrawmetatable(game)
    local old = meta.__namecall
    setreadonly(meta, false)
    meta.__namecall = newcclosure(function(self, ...)
      local args = { ... }
      local method = getnamecallmethod()
      if method == "FireServer" and #args >= 1 then
        local content = args[1]
        if type(content) == "string" and content == "\1\1\1" then
          if sodaEndless then
            task.defer(function()
              sodaSpeedBoost()
              sodaVignette()
            end)
          elseif sodaBoost then
            task.defer(function()
              sodaSpeedBoost("FakeCola")
              sodaVignette()
            end)
          end
        end
      end
      return old(self, ...)
    end)
    setreadonly(meta, true)
    sodaHooked = true
    sodaMeta = meta
    sodaOld = old
  end)
end

sodaSec:Toggle({
  Title = "Endless Cola",
  Default = false,
  Callback = function(on)
    if not colaReady then
      nfy("Endless Cola", "Cola module missing")
      return
    end
    sodaEndless = on == true
    sodaWireClient()
  end,
})
sodaSec:Toggle({
  Title = "Cola Boost",
  Default = false,
  Callback = function(on)
    if not colaReady then
      nfy("Cola Boost", "Cola module missing")
      return
    end
    sodaBoost = on == true
    sodaWireClient()
  end,
})
sodaSec:Slider({
  Title = "Cola Duration",
  Value = { Min = 0.5, Max = 60, Default = math.clamp(sodaDuration, 0.5, 60) },
  Callback = function(v) sodaDuration = tonumber(v) or sodaDuration end,
})
sodaSec:Slider({
  Title = "Cola Speed",
  Value = { Min = 0.1, Max = 40, Default = math.clamp(sodaSpeed, 0.1, 40) },
  Callback = function(v) sodaSpeed = tonumber(v) or sodaSpeed end,
})
