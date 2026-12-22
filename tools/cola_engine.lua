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
local function sodaWireClient()
  if not sodaHooked then
    pcall(function()
      if not (getrawmetatable and setreadonly and newcclosure and getnamecallmethod) then return end
      local meta = getrawmetatable(game)
      local old = meta.__namecall
      setreadonly(meta, false)
      meta.__namecall = newcclosure(function(self, ...)
        local method = getnamecallmethod()
        if method == "FireServer" then
          local content = ...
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
