-- agent Neo studio | Update components: movement/cframe_flipper.lua
local CFrameFlipperSection = Tabs.Misc:Section({
  Title = "CFrame Flipper (Dual View)",
  Side = "Right",
  Collapsed = false,
})
getgenv().CFrameFlipperActive = false
getgenv().CFrameFlipperSpeed = 12
local flipperConnection = nil
local flipperFloatingGui = nil
local cachedChar = nil
local cachedHrp = nil
local cachedHum = nil
local function UpdateCharacterCache()
  cachedChar = LP.Character
  if cachedChar then
    cachedHrp = cachedChar:FindFirstChild("HumanoidRootPart")
    cachedHum = cachedChar:FindFirstChildOfClass("Humanoid")
  else
    cachedHrp = nil
    cachedHum = nil
  end
end
local function CleanupFlipper()
  if cachedHum then cachedHum.AutoRotate = true end
end
local function RunFlipperLoop()
  local lastFlipTime = os.clock()
  return RunService.RenderStepped:Connect(function()
    if not getgenv().CFrameFlipperActive then return end
    if not cachedHrp or not cachedHrp.Parent or not cachedHum then
      UpdateCharacterCache()
      return
    end
    cachedHum.AutoRotate = false
    if os.clock() - lastFlipTime >= (1 / getgenv().CFrameFlipperSpeed) then
      lastFlipTime = os.clock()
      cachedHrp.CFrame = cachedHrp.CFrame * CFrame.Angles(0, math.pi, 0)
      cachedHrp.AssemblyAngularVelocity = Vector3.zero
      if cachedChar:FindFirstChild("LowerTorso") and cachedChar.LowerTorso:FindFirstChild("Root") then
        cachedChar.LowerTorso.Root.C0 = cachedChar.LowerTorso.Root.C0 * CFrame.Angles(0, math.pi, 0)
      end
    end
  end)
end
local function ToggleCFrameFlipperEngine(state)
  getgenv().CFrameFlipperActive = state
  if state then
    UpdateCharacterCache()
    if not flipperConnection then flipperConnection = RunFlipperLoop() end
  else
    if flipperConnection then
      flipperConnection:Disconnect()
      flipperConnection = nil
    end
    CleanupFlipper()
  end
  if flipperFloatingGui then
    local container = flipperFloatingGui:FindFirstChild("Container")
    local label = container and container:FindFirstChild("Label")
    local stroke = container and container:FindFirstChildOfClass("UIStroke")
    if label then label.Text = "FLIPPER: " .. (state and "ON" or "OFF") end
    if container then container.BackgroundColor3 = NeoFC("bg", state) end
    if stroke then stroke.Color = NeoFC("stroke", state) end
  end
end
local function CreateFlipperFloatingButton()
  if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
  return getgenv().NeoFloat.Create({
    Id = "Flipper",
    Title = "FLIPPER",
    GetState = function() return getgenv().CFrameFlipperActive == true end,
    SetState = function(ns)
      getgenv().CFrameFlipperActive = ns == true
      if ToggleCFrameFlipperEngine then pcall(ToggleCFrameFlipperEngine, ns) end
    end,
  })
end
local CFrameFlipperToggle = CFrameFlipperSection:Toggle({
  Title = "CFrame Flipper",
  Flag = "CFrameFlipperToggle",
  Value = false,
  Callback = function(state)
    ToggleCFrameFlipperEngine(state)
    if WindUI and WindUI.Notify then
      WindUI:Notify({
        Title = "CFrame Flipper",
        Content = state and "Flipper Enabled" or "Flipper Disabled",
        Duration = 2,
      })
    end
  end,
})
CFrameFlipperSection:Space()
CFrameFlipperSection:Slider({
  Title = "Flipper Speed",
  Flag = "CFrameFlipperSpeedSlider",
  Min = 2,
  Max = 60,
  Default = 12,
  Callback = function(val) getgenv().CFrameFlipperSpeed = val end,
})
CFrameFlipperSection:Space()
CFrameFlipperSection:Toggle({
  Title = "Show Floating Button",
  Flag = "CFrameFlipperFloatingToggle",
  Value = false,
  Callback = function(state)
    if state then
      flipperFloatingGui = CreateFlipperFloatingButton()
      pcall(function() getgenv().NeoFloat.Bind("Flipper", CFrameFlipperToggle) end)
    else
      if flipperFloatingGui then
        pcall(function() flipperFloatingGui:Destroy() end)
        flipperFloatingGui = nil
      end
    end
  end,
})
AddFloatingLockToggle(
  CFrameFlipperSection,
  " Lock CFrame Flipper Floating Button",
  "CFrameFlipperFloatingLock",
  "CFrameFlipperFloatingButton"
)
CFrameFlipperSection:Space()
CFrameFlipperSection:Keybind({
  Title = "Flipper Keybind",
  Flag = "Keybind_CFrameFlipper",
  Default = "",
  Mode = "Toggle",
  Callback = function()
    local newState = not getgenv().CFrameFlipperActive
    ToggleCFrameFlipperEngine(newState)
    if CFrameFlipperToggle then CFrameFlipperToggle:SetValue(newState) end
  end,
})
LP.CharacterAdded:Connect(function()
  task.wait(0.6)
  UpdateCharacterCache()
  if getgenv().CFrameFlipperActive then
    if not flipperConnection then flipperConnection = RunFlipperLoop() end
  end
end)
end)
pcall(function()
  if not Tabs or not Tabs.Misc then return end
  local emoteSpeedEnabled = false
  local emoteSpeedValue = 2.0
  local defaultEmoteSpeeds = {}
  local function PatchModuleData(mod, speedVal, isReset)
    local ok, data = pcall(require, mod)
    if ok and type(data) == "table" then
      if not defaultEmoteSpeeds[mod.Name] then
        defaultEmoteSpeeds[mod.Name] = (data.EmoteInfo and data.EmoteInfo.SpeedMult) or data.SpeedMult or 1.0
      end
      local finalSpeed = isReset and defaultEmoteSpeeds[mod.Name] or speedVal
      data.SpeedMult = finalSpeed
      data.CanMove = not isReset
      data.AllowMove = not isReset
      data.LockMovement = isReset
      if rawget(data, "EmoteInfo") and type(data.EmoteInfo) == "table" then
        data.EmoteInfo.SpeedMult = finalSpeed
        data.EmoteInfo.LockMovement = isReset
        data.EmoteInfo.CanMove = not isReset
        data.EmoteInfo.AllowMove = not isReset
      end
      if rawget(data, "MoveSpeed") ~= nil then data.MoveSpeed = finalSpeed end
      if rawget(data, "Speed") ~= nil and type(data.Speed) == "number" then data.Speed = finalSpeed end
      if rawget(data, "AnimationSpeed") ~= nil then data.AnimationSpeed = finalSpeed end
      return true
    end
    return false
  end
  local function UniversalPatchAllEmotes(speedVal, isReset)
    local patchedTotal = 0
    local function ScanDirectory(parentInstance)
      for _, child in ipairs(parentInstance:GetChildren()) do
        if child:IsA("ModuleScript") then

          if parentInstance.Name == "Emotes" and PatchModuleData(child, speedVal, isReset) then
            patchedTotal = patchedTotal + 1
          end
        elseif child:IsA("Folder") then
          ScanDirectory(child)
        end
      end
    end
    local itemsRoot = ReplicatedStorage:FindFirstChild("Items")
    if itemsRoot then pcall(function() ScanDirectory(itemsRoot) end) end
    pcall(function()
      local gc = getgc(true)
      if gc then
        for i = 1, #gc do
          if i % 500 == 0 then task.wait() end
          local obj = gc[i]
          if type(obj) == "table" then
            if rawget(obj, "EmoteInfo") and type(obj.EmoteInfo) == "table" then
              obj.EmoteInfo.SpeedMult = isReset and 1.0 or speedVal
              obj.EmoteInfo.CanMove = not isReset
              obj.EmoteInfo.LockMovement = isReset
            end
          end
        end
      end
    end)
    return patchedTotal
  end

  if getgenv().NeoLazyWait then
    getgenv().NeoLazyWait(0.12)
  else
    task.wait(0.12)
  end
