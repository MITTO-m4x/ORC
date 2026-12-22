-- agent Neo studio | Final touches: fun/emote_speed.lua
-- agent Neo studio | Improve performance: fun/emote_speed.lua
local EmoteSection = Tabs.Misc:Section({
  Title = "Emote modifications",
  Side = "Left",
  Collapsed = false,
})
EmoteSection:Toggle({
  Title = "Enable Emote Speed Multiplier",
  Flag = "UniversalEmoteSpeedToggle",
  Value = false,
  Callback = function(state)
    emoteSpeedEnabled = state
    if state then
      local count = UniversalPatchAllEmotes(emoteSpeedValue, false)
      if WindUI and WindUI.Notify then
        WindUI:Notify({
          Title = "Emotes Speed",
          Content = string.format("Enabled: %.1fx on %d Emotes", emoteSpeedValue, count),
          Duration = 2,
        })
      end
    else
      UniversalPatchAllEmotes(1.0, true)
      if WindUI and WindUI.Notify then
        WindUI:Notify({
          Title = "Emotes Speed",
          Content = "Disabled: Emotes restored to default speed",
          Duration = 2,
        })
      end
    end
  end,
})
EmoteSection:Input({
  Title = "Emote Speed Multiplier",
  Flag = "UniversalEmoteSpeedInput",
  Placeholder = "Default: 2.0",
  Numeric = true,
  Default = "2.0",
  Callback = function(value)
    local num = tonumber(value)
    if num and num > 0 then
      emoteSpeedValue = num
      if emoteSpeedEnabled then UniversalPatchAllEmotes(num, false) end
    end
  end,
})
EmoteSection:Space()
EmoteSection:Button({
  Title = "Reset All Emotes",
  Callback = function()
    UniversalPatchAllEmotes(1.0, true)
    if WindUI and WindUI.Notify then
      WindUI:Notify({
        Title = "Emotes Speed",
        Content = "All emotes fully reset to 1.0x",
        Duration = 2,
      })
    end
  end,
})
LP.CharacterAdded:Connect(function()
  task.wait(0.8)
  if emoteSpeedEnabled then UniversalPatchAllEmotes(emoteSpeedValue, false) end
end)
end)
pcall(function()
  if not Tabs then
    warn("[Demon Mode] Tabs not found!")
    return
  end
  local MiscTab = Tabs.Misc
  if not MiscTab then
    warn("[Demon Mode] MiscTab not found!")
    return
  end
  local function SafeNotify(title, content, duration)
    pcall(function()
      if WindUI and WindUI.Notify then
        WindUI:Notify({ Title = title, Content = content, Duration = duration or 2 })
      else
        print("[" .. title .. "] " .. content)
      end
    end)
  end
  local demonEnabled = false
  local isActive = false
  local floatingButtonGui = nil
  local riseHeight = 30
  local riseSpeed = 80
  local lagDuration = 0.3
  local lagIntensity = 1000000
  local function PerformLag() task.wait(math.min(lagDuration, 0.1)) end
  local function RiseCharacter()
    local char = LP.Character
    if not char then return false end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    local startHeight = hrp.Position.Y
    local targetHeight = startHeight + riseHeight
    local bodyVelocity = Instance.new("BodyVelocity")
    bodyVelocity.MaxForce = Vector3.new(0, 1e9, 0)
    bodyVelocity.Velocity = Vector3.new(0, riseSpeed, 0)
    bodyVelocity.Parent = hrp
    local startTime = tick()
    while hrp and hrp.Position.Y < targetHeight and (tick() - startTime < 3) do
      task.wait()
    end
    bodyVelocity:Destroy()
    local finalHeight = hrp and hrp.Position.Y or startHeight
    local heightGained = finalHeight - startHeight
    SafeNotify("Demon Mode", "Rose " .. math.floor(heightGained) .. " meters", 2)
    return true
  end
  local function ActivateDemonMode()
    if not demonEnabled then
      SafeNotify("Demon Mode", "Enable Demon Mode first", 2)
      return
    end
    if isActive then return end
    isActive = true
    SafeNotify("Demon Mode", "Activating...", 1)
    task.spawn(function()
      PerformLag()
      RiseCharacter()
      isActive = false
    end)
  end
  local function SetDemonEnabled(state)
    demonEnabled = state
    SafeNotify("Demon Mode", state and "Enabled" or "Disabled", 2)
  end
  local function CreateDemonFloatingButton()
    if not (getgenv().NeoFloat and getgenv().NeoFloat.Create) then return nil end
    return getgenv().NeoFloat.Create({
      Id = "Demon",
      Title = "DEMON",
      Mode = "action",
      GetState = function() return false end,
      SetState = function()
        if SetDemonEnabled then pcall(SetDemonEnabled, true) end
      end,
    })
  end
  local function UpdateFloatingButton()
    local oldGui = game:GetService("CoreGui"):FindFirstChild("DemonFloatingButton")
      or game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("DemonFloatingButton")
    if oldGui then
      local container = oldGui:FindFirstChild("Container")
      if container then
        local label = container:FindFirstChild("Label")
        if label then
          label.Text = "DEMON"
          label.TextColor3 = Color3.fromRGB(255, 255, 255)
        end
        container.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
      end
    end
  end
