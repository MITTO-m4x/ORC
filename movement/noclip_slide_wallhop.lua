-- agent Neo studio | Code refinement: movement/noclip_slide_wallhop.lua
local NoclipSec = AutoTab:Section({
  Title = "Noclip",
  Side = "Right",
  Collapsed = false,
})
NoclipSec:Toggle({
  Title = "Noclip",
  Value = false,
  Callback = function(state) SetNoclip(state) end,
})
pcall(function() NoclipSec:Open() end)
do
  getgenv().NeoInfSlide = getgenv().NeoInfSlide or false
  getgenv().NeoInfSlideBoost = getgenv().NeoInfSlideBoost or 8
  getgenv().NeoAutoWallHop = getgenv().NeoAutoWallHop or false
  local DEFAULT_FRICTION, lastFriction = 5, nil
  local movementHooked, movementOldUpdate, movementCharacterService = false, nil, nil
  local function movementValueSet(movementType, value)
    if type(firesignal) ~= "function" then return end
    local character = LP.Character
    local tag = character and character:GetAttribute("Tag")
    if not tag then return end
    pcall(
      function()
        firesignal(
          getgenv().NeoEventsProxy.CharacterTask.OnClientEvent,
          tag,
          "ModifyMovement",
          { movementType, value }
        )
      end
    )
  end
  local function movementGetCharacterService()
    if movementCharacterService then return movementCharacterService end
    local svc = NeoCharService()
    if svc then movementCharacterService = svc end
    return movementCharacterService
  end
  local function movementStep(self)
    if not self then return end
    local state = nil
    local svc = movementGetCharacterService()
    if svc then
      local ok, charData = pcall(function() return svc:GetCharacterFromPlayer(LP) end)
      if ok and charData and charData.Movement then state = charData.Movement.State end
    end
    if not state then state = self.State end
    local desiredFriction = nil
    if (state == "Slide" or state == "EmotingSlide" or state == "CarrySlide") and getgenv().NeoInfSlide then
      desiredFriction = -(tonumber(getgenv().NeoInfSlideBoost) or 8)
    end
    if desiredFriction ~= lastFriction then
      movementValueSet("Friction", desiredFriction ~= nil and desiredFriction or DEFAULT_FRICTION)
      lastFriction = desiredFriction
    end
    if getgenv().NeoAutoWallHop and (state == "WallrunRight" or state == "WallrunLeft") then
      pcall(function()
        if type(self.AttemptJump) == "function" then self:AttemptJump() end
      end)
    end
  end
  local function movementEnsureHook()
    if movementHooked then return true end
    local ok, Movement = pcall(
      function() return require(ReplicatedStorage.Objects.Game.Character.Client.Movement) end
    )
    if not ok or type(Movement) ~= "table" or Movement.Update == nil then return false end
    movementOldUpdate = Movement.Update
    Movement.Update = function(self, ...)
      movementOldUpdate(self, ...)
      pcall(movementStep, self)
    end
    movementHooked = true
    return true
  end
  local function tryEnable()
    if type(firesignal) ~= "function" or not movementEnsureHook() then
      pcall(function()
        if WindUI and WindUI.Notify then
          WindUI:Notify({ Title = "Movement", Content = "Not available", Duration = 4 })
        end
      end)
      return false
    end
    return true
  end

  task.spawn(function()
    getgenv().NeoWaitFlag("NeoAutoJumpReady", 25)
    local MiscT = (getgenv().Tabs and getgenv().Tabs.Misc) or Tabs.Misc
    if not MiscT then
      getgenv().NeoSlideSecsReady = true
      return
    end
    local ok, err = pcall(function()
      local SlideSec = MiscT:Section({ Title = "Infinite Slide", Side = "Left", Collapsed = false })
      SlideSec:Toggle({
        Title = "Infinite Slide",
        Value = false,
        Callback = function(state)
          if state and not tryEnable() then
            getgenv().NeoInfSlide = false
            return
          end
          getgenv().NeoInfSlide = state == true
          if not state then
            lastFriction = nil
            movementValueSet("Friction", DEFAULT_FRICTION)
          end
        end,
      })
      SlideSec:Slider({
        Title = "Slide Boost",
        Value = { Min = 1, Max = 150, Default = 8 },
        Step = 1,
        Callback = function(v)
          getgenv().NeoInfSlideBoost = math.clamp(math.floor(tonumber(v) or 8), 1, 150)
        end,
      })
      pcall(function() SlideSec:Open() end)
      local WallSec = MiscT:Section({ Title = "Auto Wall Hop", Side = "Left", Collapsed = false })
      WallSec:Toggle({
        Title = "Auto Wall Hop",
        Value = false,
        Callback = function(state)
          if state and not tryEnable() then
            getgenv().NeoAutoWallHop = false
            return
          end
          getgenv().NeoAutoWallHop = state == true
        end,
      })
      pcall(function() WallSec:Open() end)
    end)
    if not ok then warn("[Misc] Slide/WallHop sections failed: " .. tostring(err)) end
    getgenv().NeoSlideSecsReady = true
  end)
end
pcall(function() StreakSec:Open() end)
pcall(function() AntiSec:Open() end)
print("[Auto & Anti] + Slide/WallHop loaded")
end)

if not Tabs or not Tabs.Auto then return end
local AutoTab = Tabs.Auto
