-- agent Neo studio | Fix scaling: tools/secret_tools.lua
task.spawn(function()
  if getgenv().NeoLazyWait then
    getgenv().NeoLazyWait(0.8)
  else
    task.wait(0.8)
  end
  local Window = Window or getgenv().Window or _G.Window
  local WindUI = WindUI or getgenv().WindUI or _G.WindUI
  local Tabs = Tabs or getgenv().Tabs or _G.Tabs or {}
  if not Window then return end
  pcall(function()
    if not Tabs.Secret then Tabs.Secret = Window:Tab({ Title = "Secret", Icon = "lock", Locked = false }) end
  end)

  getgenv().NeoWaitFlag("NeoSecretReady", 25)
  task.wait(0.15)
  getgenv().Tabs = Tabs
  local T = Tabs.Secret
  if not T then return end

  local function nfy(title, msg)
    pcall(function()
      if WindUI and WindUI.Notify then WindUI:Notify({ Title = tostring(title), Content = tostring(msg), Duration = 3 }) end
    end)
  end

  local Pack = T:Section({ Title = "Secret Tools", Side = "Left", Collapsed = false })
  Pack:Paragraph({
    Title = "Client tools",
    Desc = "Local helpers for loadouts, gadgets and mobile camera. Visual / client side.",
  })

  Pack:Toggle({
    Title = "Item Limit",
    Default = false,
    Callback = function(enabled)
      if not enabled then return end
      local function wipe(root)
        if not root then return end
        for i = 1, 4 do
          local a = root
          for _, name in ipairs({ "Shared", "HUD", "Interactors", "Popups", "Usables", "Wheel" }) do
            a = a and a:FindFirstChild(name)
          end
          if a then
            local b = a:FindFirstChild("Item" .. i)
            b = b and b:FindFirstChild("Icon")
            b = b and b:FindFirstChild("TooMany")
            if b then pcall(function() b:Destroy() end) end
          end
        end
      end
      pcall(function() wipe(LP:FindFirstChild("PlayerGui")) end)
      pcall(function()
        local misc = RS:FindFirstChild("Misc")
        wipe(misc and misc:FindFirstChild("UI"))
      end)
      nfy("Item Limit", "Overlays cleared")
    end,
  })

  Pack:Toggle({
    Title = "Tool Delay",
    Default = false,
    Callback = function(enabled)
      if not enabled then return end
      local toolsFolder = RS:FindFirstChild("Tools")
      if not toolsFolder then
        nfy("Tool Delay", "Tools folder missing")
        return
      end
      local function setFast(data)
        if type(data) ~= "table" then return end
        for key, value in pairs(data) do
          if key == "Cooldown" and type(value) == "number" then
            data[key] = 1 / 65536
          elseif type(value) == "table" then
            setFast(value)
          end
        end
      end
      for _, tool in pairs(toolsFolder:GetChildren()) do
        if tool:IsA("ModuleScript") then
          local ok, toolData = pcall(require, tool)
          if ok and type(toolData) == "table" and toolData.Tasks then
            for _, taskT in ipairs(toolData.Tasks) do
              for _, func in ipairs(taskT.Functions or {}) do
                for _, activation in ipairs(func.Activations or {}) do
                  for _, method in ipairs(activation.Methods or {}) do
                    if method.Info then setFast(method.Info) end
                  end
                end
              end
              for _, autoFunc in ipairs(taskT.AutomaticFunctions or {}) do
                for _, method in ipairs(autoFunc.Methods or {}) do
                  if method.Info then setFast(method.Info) end
                end
              end
            end
          end
        end
      end
      nfy("Rapid Tool Cycle", "Cooldowns patched")
    end,
  })

  local lensConn, stretchH, stretchV = nil, 0.80, 0.80
  Pack:Toggle({
    Title = "Camera Stretch",
    Default = false,
    Callback = function(enabled)
      if lensConn then
        lensConn:Disconnect()
        lensConn = nil
      end
      if not enabled then return end
      lensConn = RunService.RenderStepped:Connect(function()
        local cam = workspace.CurrentCamera
        if not cam then return end
        cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, stretchH, 0, 0, 0, stretchV, 0, 0, 0, 1)
      end)
    end,
  })
  Pack:Slider({
    Title = "Stretch Horizontal",
    Value = { Min = 0.1, Max = 2, Default = 0.8 },
    Callback = function(v) stretchH = tonumber(v) or stretchH end,
  })
  Pack:Slider({
    Title = "Stretch Vertical",
    Value = { Min = 0.1, Max = 2, Default = 0.8 },
    Callback = function(v) stretchV = tonumber(v) or stretchV end,
  })
