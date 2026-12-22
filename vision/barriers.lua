-- agent Neo studio | Better performance: vision/barriers.lua
local BarriersSection = ESPTab:Section({
  Title = "Barriers",
  Side = "Right",
  Collapsed = false,
})
local barriersRemoved = false
local barriersVisible = false
local function GetInvisParts()
  local map = workspace:FindFirstChild("Map")
  if map then
    local invisParts = map:FindFirstChild("InvisParts")
    if invisParts then
      local cutParts = invisParts:FindFirstChild("CutParts")
      if cutParts then
        local outsideBarrier = cutParts:FindFirstChild("outsidebarrier")
        if outsideBarrier then return outsideBarrier end
      end
      return invisParts
    end
  end
  local gameFolder = workspace:FindFirstChild("Game")
  if gameFolder then
    local mapFolder = gameFolder:FindFirstChild("Map")
    if mapFolder then return mapFolder:FindFirstChild("InvisParts") end
  end
  return nil
end
local function ToggleBarriers(state)
  local targetFolder = GetInvisParts()
  if not targetFolder then
    WindUI:Notify({ Title = "Barriers", Content = "Barrier path not found", Duration = 2 })
    return false
  end
  local changed = 0
  for _, obj in getgenv().NeoIter(targetFolder:GetDescendants()) do
    if obj:IsA("BasePart") then
      obj.CanCollide = not state
      obj.CanQuery = not state
      changed = changed + 1
    end
  end
  WindUI:Notify({ Title = "Barriers", Content = string.format("Collision updated for %d parts", changed), Duration = 2 })
  return true
end
local function ToggleBarriersVisible(state)
  local targetFolder = GetInvisParts()
  if not targetFolder then
    WindUI:Notify({ Title = "Barriers", Content = "Barrier path not found", Duration = 2 })
    return false
  end
  local changed = 0
  local transparency = state and 0 or 1
  for _, obj in getgenv().NeoIter(targetFolder:GetDescendants()) do
    if obj:IsA("BasePart") or obj:IsA("Decal") then
      obj.Transparency = transparency
      changed = changed + 1
    end
  end
  WindUI:Notify({
    Title = "Barriers",
    Content = string.format("Visibility updated for %d objects", changed),
    Duration = 2,
  })
  return true
end
BarriersSection:Toggle({
  Title = "Remove Barriers",
  Icon = "shield-off",
  Value = false,
  Type = "Toggle",
  Callback = function(state)
    barriersRemoved = state
    ToggleBarriers(state)
  end,
})
BarriersSection:Toggle({
  Title = "Barriers Visible",
  Icon = "eye",
  Value = false,
  Type = "Toggle",
  Callback = function(state)
    barriersVisible = state
    ToggleBarriersVisible(state)
    if state then
      local targetFolder = GetInvisParts()
      if targetFolder then
        targetFolder.DescendantAdded:Connect(function(obj)
          if barriersVisible then
            task.wait(0.05)
            if obj:IsA("BasePart") or obj:IsA("Decal") then obj.Transparency = 0 end
          end
        end)
      end
    end
  end,
})
