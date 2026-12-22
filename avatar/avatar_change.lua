-- agent Neo studio | Minor cleanup: avatar/avatar_change.lua
-- agent Neo studio | Update: avatar/avatar_change.lua
local AvatarSection = AvatarTab:Section({
  Title = "Avatar Change",
  Side = "Left",
  Collapsed = true,
  Opened = false,
})
local AvatarUsername = ""

AvatarSection:Input({
  Title = "Username",
  Placeholder = "Username",
  ClearTextOnFocus = false,
  Callback = function(value) AvatarUsername = tostring(value or "") end,
})

local function SetAvatarStatus(message, color)
  if WindUI and WindUI.Notify then WindUI:Notify({
    Title = "Avatar",
    Content = message,
    Duration = 3,
  }) end
end

local function GetAvatarVisualHumanoid()
  local rigsFolder = workspace:FindFirstChild("Rigs")
  local visualRig = rigsFolder and rigsFolder:FindFirstChild(LocalPlayer.Name)
  local humanoid = visualRig and visualRig:FindFirstChildOfClass("Humanoid")
  return visualRig, humanoid
end

local function ApplyAvatarByUsername()
  local username = AvatarUsername:match("^%s*(.-)%s*$")

  if username == "" then
    SetAvatarStatus("Enter a username.")
    return
  end

  local visualRig, visualHumanoid = GetAvatarVisualHumanoid()

  if not visualRig or not visualHumanoid then
    SetAvatarStatus("The visual R6 rig was not found.")
    return
  end

  if visualHumanoid.RigType ~= Enum.HumanoidRigType.R6 then
    SetAvatarStatus("The visual rig is not R6.")
    return
  end

  SetAvatarStatus("Loading " .. username .. "'s avatar...")

  local okUser, userIdOrError = pcall(function() return Players:GetUserIdFromNameAsync(username) end)

  if not okUser then
    SetAvatarStatus("That user was not found.")
    return
  end

  local okDescription, descriptionOrError = pcall(
    function() return Players:GetHumanoidDescriptionFromUserId(userIdOrError) end
  )

  if not okDescription then
    SetAvatarStatus("The avatar could not be loaded.")
    return
  end

  local camera = workspace.CurrentCamera
  local oldCameraType
  local oldCameraSubject
  local oldCameraCFrame
  local oldCameraFocus
  local oldFov

  pcall(function()
    if camera then
      oldCameraType = camera.CameraType
      oldCameraSubject = camera.CameraSubject
      oldCameraCFrame = camera.CFrame
      oldCameraFocus = camera.Focus
      oldFov = camera.FieldOfView
      camera.CameraType = Enum.CameraType.Scriptable
    end
  end)

  local okApply, applyError = pcall(function()

    visualHumanoid:ApplyDescriptionReset(descriptionOrError)
  end)

  if not okApply then
    pcall(function()
      if camera then
        if oldCameraCFrame then camera.CFrame = oldCameraCFrame end
        if oldCameraFocus then camera.Focus = oldCameraFocus end
        if oldFov then camera.FieldOfView = oldFov end
        if oldCameraSubject and oldCameraSubject.Parent then camera.CameraSubject = oldCameraSubject end
        camera.CameraType = oldCameraType or Enum.CameraType.Custom
      end
    end)
    SetAvatarStatus("The avatar could not be applied.")
    warn("[Avatar] ApplyDescriptionReset error:", applyError)
    return
  end

  task.wait(0.08)
  local _, newVisualHumanoid = GetAvatarVisualHumanoid()

  local function goodSubject(h) return h ~= nil and h.Parent ~= nil and h.RootPart ~= nil end
  do
    local t0 = os.clock()
    while not goodSubject(newVisualHumanoid) and os.clock() - t0 < 2 do
      task.wait(0.05)
      local _, again = GetAvatarVisualHumanoid()
      newVisualHumanoid = again
    end
  end

  pcall(function()
    if camera then
      if oldCameraCFrame then camera.CFrame = oldCameraCFrame end
      if oldCameraFocus then camera.Focus = oldCameraFocus end
      if oldFov then camera.FieldOfView = oldFov end

      if goodSubject(newVisualHumanoid) then
        camera.CameraSubject = newVisualHumanoid
      elseif
        oldCameraSubject
        and oldCameraSubject.Parent
        and oldCameraSubject:IsA("Humanoid")
        and oldCameraSubject.RootPart
      then
        camera.CameraSubject = oldCameraSubject
      else
        local localHumanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if goodSubject(localHumanoid) then camera.CameraSubject = localHumanoid end
      end

      camera.CameraType = oldCameraType or Enum.CameraType.Custom
    end
  end)

  task.defer(function()
    task.wait()
    pcall(function()
      local cam = workspace.CurrentCamera
      local _, hum = GetAvatarVisualHumanoid()
      if cam and hum and hum.Parent and hum.RootPart then
        cam.CameraSubject = hum
        if oldCameraCFrame then cam.CFrame = oldCameraCFrame end
        if oldCameraFocus then cam.Focus = oldCameraFocus end
        cam.CameraType = oldCameraType or Enum.CameraType.Custom
      end
    end)
  end)

  SetAvatarStatus(username .. "'s avatar was applied. Enter another username to change it.")
end

AvatarSection:Button({
  Title = "Apply Avatar",
  Justify = "Center",
  Callback = ApplyAvatarByUsername,
})

AvatarSection:Open()
