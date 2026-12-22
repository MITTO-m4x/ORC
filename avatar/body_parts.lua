-- agent Neo studio | Update defaults: avatar/body_parts.lua
-- agent Neo studio | UI update: avatar/body_parts.lua
local BodySection = AvatarTab:Section({
  Title = "Custom Body Parts",
  Side = "Right",
  Collapsed = true,
  Opened = false,
})

local CustomBodyPartState = {
  Saved = {},
  HeadlessEnabled = false,
  HeadlessConn = nil,
  HeadlessCharConn = nil,
  SavedHeadLTM = {},
  SavedFaceTransparency = {},
}

local CustomBodyParts = {
  Korblox = {
    Property = "RightLeg",
    AssetId = 139607718,
  },
  Headless = {
    Property = "Head",
    AssetId = 15093053680,
  },
}

local function HideOneHead(head)
  if not head or not head:IsA("BasePart") then return end
  if CustomBodyPartState.SavedHeadLTM[head] == nil then
    CustomBodyPartState.SavedHeadLTM[head] = head.LocalTransparencyModifier
  end
  head.LocalTransparencyModifier = 1
  for _, child in ipairs(head:GetChildren()) do
    if child:IsA("Decal") or child:IsA("Texture") then
      if CustomBodyPartState.SavedFaceTransparency[child] == nil then
        CustomBodyPartState.SavedFaceTransparency[child] = child.Transparency
      end
      child.Transparency = 1
    end
  end
end

local function RestoreOneHead(head)
  if not head or not head:IsA("BasePart") then return end
  local saved = CustomBodyPartState.SavedHeadLTM[head]
  if saved ~= nil then
    head.LocalTransparencyModifier = saved
    CustomBodyPartState.SavedHeadLTM[head] = nil
  else
    head.LocalTransparencyModifier = 0
  end
  for _, child in ipairs(head:GetChildren()) do
    if child:IsA("Decal") or child:IsA("Texture") then
      local s = CustomBodyPartState.SavedFaceTransparency[child]
      if s ~= nil then
        child.Transparency = s
        CustomBodyPartState.SavedFaceTransparency[child] = nil
      end
    end
  end
end

local headCache, headResolvedAt = {}, -1
local function ResolveHeads()
  headCache = {}
  local seen = {}
  local function add(h)
    if h and h:IsA("BasePart") and not seen[h] then
      seen[h] = true
      headCache[#headCache + 1] = h
      if CustomBodyPartState.SavedHeadLTM[h] == nil then HideOneHead(h) end
    end
  end
  local visualRig = select(1, GetAvatarVisualHumanoid())
  if visualRig then add(visualRig:FindFirstChild("Head")) end
  local char = LP and LP.Character
  if char then add(char:FindFirstChild("Head")) end
  pcall(function()
    local rigs = workspace:FindFirstChild("Rigs")
    local myRig = rigs and rigs:FindFirstChild(LP.Name)
    if myRig then add(myRig:FindFirstChild("Head")) end
  end)
end
local function ApplyHeadlessToAllHeads()
  local now = os.clock()
  if now - headResolvedAt > 0.5 then
    headResolvedAt = now
    ResolveHeads()
  end
  for i = 1, #headCache do
    local h = headCache[i]
    if h.Parent and h.LocalTransparencyModifier ~= 1 then h.LocalTransparencyModifier = 1 end
  end
end

local function RestoreAllHeads()
  for head, _ in pairs(CustomBodyPartState.SavedHeadLTM) do
    pcall(RestoreOneHead, head)
  end
  CustomBodyPartState.SavedHeadLTM = {}
  CustomBodyPartState.SavedFaceTransparency = {}

  pcall(function()
    local visualRig = select(1, GetAvatarVisualHumanoid())
    if visualRig then
      local h = visualRig:FindFirstChild("Head")
      if h then h.LocalTransparencyModifier = 0 end
    end
    local char = LP and LP.Character
    if char then
      local h = char:FindFirstChild("Head")
      if h then h.LocalTransparencyModifier = 0 end
    end
  end)
end

local function StopHeadlessLoop()
  if CustomBodyPartState.HeadlessConn then
    pcall(function() CustomBodyPartState.HeadlessConn:Disconnect() end)
    CustomBodyPartState.HeadlessConn = nil
  end
  if CustomBodyPartState.HeadlessCharConn then
    pcall(function() CustomBodyPartState.HeadlessCharConn:Disconnect() end)
    CustomBodyPartState.HeadlessCharConn = nil
  end
end

local function StartHeadlessLoop()
  StopHeadlessLoop()
  headResolvedAt = -1
  CustomBodyPartState.HeadlessConn = RunService.RenderStepped:Connect(function()
    if not CustomBodyPartState.HeadlessEnabled then return end
    ApplyHeadlessToAllHeads()
  end)
  if LP then
    CustomBodyPartState.HeadlessCharConn = LP.CharacterAdded:Connect(function()
      task.wait(0.3)
      if CustomBodyPartState.HeadlessEnabled then ApplyHeadlessToAllHeads() end
    end)
  end
end

local function SetHeadlessEnabled(enabled)
  CustomBodyPartState.HeadlessEnabled = enabled and true or false
  if enabled then
    ApplyHeadlessToAllHeads()
    StartHeadlessLoop()
    SetAvatarStatus("Headless applied (local, first-person safe).")
    return true
  else
    StopHeadlessLoop()
    RestoreAllHeads()
    SetAvatarStatus("Headless restored.")
    return true
  end
end

local KORBLOX_MESH = "rbxassetid://902942096"
local KORBLOX_TEX = "rbxassetid://902843398"
local korbloxOn, korbloxTask = false, nil
local function ApplyKorbloxOnce()
  local rig = select(1, GetAvatarVisualHumanoid())
  local leg = rig and rig:FindFirstChild("Right Leg")
  if not (leg and leg:IsA("BasePart")) then return false end
  local m = leg:FindFirstChild("NeoKorblox")
  if not m then
    m = Instance.new("SpecialMesh")
    m.Name = "NeoKorblox"
    m.MeshType = Enum.MeshType.FileMesh
    m.Parent = leg
  end
  if m.MeshId ~= KORBLOX_MESH then m.MeshId = KORBLOX_MESH end
  if m.TextureId ~= KORBLOX_TEX then m.TextureId = KORBLOX_TEX end
  return true
end
local function RemoveKorblox()
  pcall(function()
    local rig = select(1, GetAvatarVisualHumanoid())
    local leg = rig and rig:FindFirstChild("Right Leg")
    local m = leg and leg:FindFirstChild("NeoKorblox")
    if m then m:Destroy() end
  end)
end
local function SetKorbloxEnabled(enabled)
  korbloxOn = enabled and true or false
  if korbloxTask then
    pcall(task.cancel, korbloxTask)
    korbloxTask = nil
  end
  if korbloxOn then
    if not ApplyKorbloxOnce() then
      korbloxOn = false
      SetAvatarStatus("Right Leg not found on the visual rig.")
      return false
    end
    korbloxTask = task.spawn(function()
      while korbloxOn do
        task.wait(1)
        pcall(ApplyKorbloxOnce)
      end
    end)
    SetAvatarStatus("Korblox Right Leg applied (local).")
  else
    RemoveKorblox()
    SetAvatarStatus("Korblox Right Leg restored.")
  end
  return true
end

local function ApplyCustomBodyPart(partInfo, enabled, displayName)
  local visualRig, visualHumanoid = GetAvatarVisualHumanoid()

  if not visualRig or not visualHumanoid then
    SetAvatarStatus("The visual R6 rig was not found.")
    return false
  end

  if visualHumanoid.RigType ~= Enum.HumanoidRigType.R6 then
    SetAvatarStatus("Custom parts require the visual R6 rig.")
    return false
  end

  if partInfo.Property == "Head" then return SetHeadlessEnabled(enabled) end

  return SetKorbloxEnabled(enabled)
end

local KorbloxRightLegToggle
KorbloxRightLegToggle = BodySection:Toggle({
  Title = "Korblox Right Leg",
  Value = false,
  Callback = function(enabled)
    local ok = ApplyCustomBodyPart(CustomBodyParts.Korblox, enabled, "Korblox Right Leg")

    if not ok and enabled then pcall(function() KorbloxRightLegToggle:SetValue(false) end) end
  end,
})

local HeadlessHeadToggle
HeadlessHeadToggle = BodySection:Toggle({
  Title = "Headless Invisible Head",
  Value = false,
  Callback = function(enabled)
    local ok = ApplyCustomBodyPart(CustomBodyParts.Headless, enabled, "Headless Invisible Head")

    if not ok and enabled then pcall(function() HeadlessHeadToggle:SetValue(false) end) end
  end,
})
BodySection:Open()
