-- ============================================================================
-- [OP] Mobile Top Buttons (Reload / Leaderboard / Zoom) — OFF by default
-- ============================================================================
task.spawn(function()
    if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.55) else task.wait(0.55) end
    local Window = Window or getgenv().Window or _G.Window
    local WindUI = WindUI or getgenv().WindUI or _G.WindUI
    local Tabs = Tabs or getgenv().Tabs or _G.Tabs or {}
    if not Window then return end
    if not Tabs.OP then
        pcall(function()
            Tabs.OP = Window:Tab({ Title = "OP", Icon = "crown", Locked = false })
        end)
    end
    local OP = Tabs.OP
    if not OP then return end

    local StarterGui = game:GetService("StarterGui")

    local topbarRunning = false
    local topbarStop = false
    local createdButtons, currentMouseHold = {}, {}

    local function sendKey(key, down)
        pcall(function()
            RS:WaitForChild("Services", 5):WaitForChild("Client", 5)
                :WaitForChild("KeybindService", 5):WaitForChild("SendKeybindEvent", 5)
                :Fire({ Key = key, Down = down })
        end)
    end

    local keybindButtonsConfig = {
        { name = "NeoReloadButton",      layoutOrder = 997, icon = "rbxassetid://78648212535999",  label = "Camera Flip",  key = "Reload" },
        { name = "NeoLeaderboardButton", layoutOrder = 998, icon = "rbxassetid://5107166345",      label = "Leaderboard",  key = "Leaderboard" },
        { name = "NeoZoomButton",        layoutOrder = 999, icon = "rbxassetid://126943351764139", label = "Zoom",         key = "Secondary" },
    }

    local function findTargetParent()
        local PlayerGui = LP:FindFirstChildOfClass("PlayerGui") or LP:WaitForChild("PlayerGui", 5)
        if not PlayerGui then return nil end
        local topbar = PlayerGui:FindFirstChild("TopbarStandard")
        local main = topbar and topbar:FindFirstChild("Main")
        local holders = main and main:FindFirstChild("Holders")
        return holders and holders:FindFirstChild("Left") or nil
    end

    local function createFallbackParent()
        local PlayerGui = LP:FindFirstChildOfClass("PlayerGui")
        if not PlayerGui then return nil end
        local old = PlayerGui:FindFirstChild("NeoTopbarButtons")
        if old then old:Destroy() end
        local screenGui = Instance.new("ScreenGui")
        screenGui.Name = "NeoTopbarButtons"
        screenGui.IgnoreGuiInset = false
        pcall(function() screenGui.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets end)
        screenGui.DisplayOrder = 100
        screenGui.ResetOnSpawn = false
        screenGui.Parent = PlayerGui
        local holders = Instance.new("Frame")
        holders.Name = "Holders"
        holders.BackgroundTransparency = 1
        holders.BorderSizePixel = 0
        holders.Position = UDim2.new(0, 8, 0, 8)
        holders.Size = UDim2.new(0, 200, 0, 44)
        holders.Parent = screenGui
        local layout = Instance.new("UIListLayout")
        layout.FillDirection = Enum.FillDirection.Horizontal
        layout.Padding = UDim.new(0, 6)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = holders
        return holders
    end

    local function destroyButtons()
        topbarStop = true
        for _, data in pairs(createdButtons) do
            pcall(function()
                if data.Button then data.Button:Destroy() end
            end)
        end
        createdButtons = {}
        currentMouseHold = {}
        pcall(function()
            local pg = LP:FindFirstChildOfClass("PlayerGui")
            if pg then
                local n = pg:FindFirstChild("NeoTopbarButtons")
                if n then n:Destroy() end
            end
        end)
        topbarRunning = false
    end

    local function createKeybindButton(config, parent)
        local Button = Instance.new("Frame")
        Button.Name = config.name
        Button.BackgroundTransparency = 1
        Button.LayoutOrder = config.layoutOrder
        Button.Size = UDim2.fromOffset(44, 44)
        Button.Parent = parent

        local IconButton = Instance.new("Frame")
        IconButton.Name = "IconButton"
        IconButton.Parent = Button
        IconButton.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        IconButton.BackgroundTransparency = 0.3
        IconButton.BorderSizePixel = 0
        IconButton.ClipsDescendants = true
        IconButton.Size = UDim2.new(1, 0, 1, 0)
        IconButton.ZIndex = 2
        local UICorner = Instance.new("UICorner")
        UICorner.CornerRadius = UDim.new(1, 0)
        UICorner.Parent = IconButton

        local IconImage = Instance.new("ImageLabel")
        IconImage.Parent = IconButton
        IconImage.AnchorPoint = Vector2.new(0.5, 0.5)
        IconImage.BackgroundTransparency = 1
        IconImage.Position = UDim2.new(0.5, 0, 0.5, 0)
        IconImage.Size = UDim2.new(0.5, 0, 0.5, 0)
        IconImage.ZIndex = 15
        IconImage.Image = config.icon
        local IconImageRatio = Instance.new("UIAspectRatioConstraint")
        IconImageRatio.Parent = IconImage
        IconImageRatio.DominantAxis = Enum.DominantAxis.Height

        local ClickRegion = Instance.new("TextButton")
        ClickRegion.Parent = IconButton
        ClickRegion.BackgroundTransparency = 1
        ClickRegion.Size = UDim2.new(1, 0, 1, 0)
        ClickRegion.ZIndex = 20
        ClickRegion.Text = ""

        local IconOverlay = Instance.new("Frame")
        IconOverlay.Parent = IconButton
        IconOverlay.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        IconOverlay.BackgroundTransparency = 0.925
        IconOverlay.Size = UDim2.new(1, 0, 1, 0)
        IconOverlay.Visible = false
        IconOverlay.ZIndex = 6
        local UICorner_Overlay = Instance.new("UICorner")
        UICorner_Overlay.CornerRadius = UDim.new(1, 0)
        UICorner_Overlay.Parent = IconOverlay

        local function updateVisualState()
            IconOverlay.Visible = currentMouseHold[config.key] or false
        end

        ClickRegion.MouseButton1Down:Connect(function()
            currentMouseHold[config.key] = true
            sendKey(config.key, true)
            updateVisualState()
        end)
        ClickRegion.MouseButton1Up:Connect(function()
            if currentMouseHold[config.key] then
                currentMouseHold[config.key] = false
                sendKey(config.key, false)
                updateVisualState()
            end
        end)
        -- touch end safety
        ClickRegion.MouseLeave:Connect(function()
            if currentMouseHold[config.key] then
                currentMouseHold[config.key] = false
                sendKey(config.key, false)
                updateVisualState()
            end
        end)

        createdButtons[config.key] = { Button = Button, updateVisualState = updateVisualState }
    end

    local function ensureButtons(parent)
        for _, config in ipairs(keybindButtonsConfig) do
            local data = createdButtons[config.key]
            if not (data and data.Button and data.Button.Parent) then
                local stale = parent:FindFirstChild(config.name)
                if stale then stale:Destroy() end
                createKeybindButton(config, parent)
            end
        end
    end

    local function startTopbar()
        if topbarRunning then return end
        topbarRunning = true
        topbarStop = false
        task.spawn(function()
            pcall(function()
                for _, n in ipairs({"LookBack", "ADS"}) do
                    pcall(function()
                        require(RS.Objects.Game.Actions.ActionTypes[n]).Requirements.Mobile = nil
                    end)
                end
            end)
            local targetParent = findTargetParent()
            local waited = 0
            while not targetParent and waited < 12 and not topbarStop do
                task.wait(0.5)
                waited = waited + 0.5
                targetParent = findTargetParent()
            end
            if topbarStop then topbarRunning = false return end
            if targetParent then
                pcall(function() StarterGui:SetCore("TopbarEnabled", true) end)
            else
                targetParent = createFallbackParent()
            end
            if not targetParent then topbarRunning = false return end
            ensureButtons(targetParent)
            while not topbarStop do
                task.wait(2)
                local needs = false
                local pg = LP:FindFirstChildOfClass("PlayerGui")
                for _, config in ipairs(keybindButtonsConfig) do
                    local data = createdButtons[config.key]
                    if not (data and data.Button and data.Button.Parent and pg and data.Button:IsDescendantOf(pg)) then
                        needs = true
                        break
                    end
                end
                if needs then
                    local parent = findTargetParent() or createFallbackParent()
                    if parent then pcall(ensureButtons, parent) end
                end
            end
            topbarRunning = false
        end)
    end

    -- last section of OP: wait for Avatar Change, Custom Body Parts and Unlock All first
    getgenv().NeoWaitFlag("NeoOPReady", 25)
    getgenv().NeoWaitFlag("NeoUnlockSecReady", 25)
    local Sec = OP:Section({
        Title = "Mobile Top Buttons",
        Side = "Left",
        Collapsed = false,
    })
    getgenv().NeoMobileSecReady = true
    Sec:Paragraph({
        Title = "Top Buttons",
        Desc = "Three top buttons: camera flip, leaderboard, zoom. Off by default.",
    })
    Sec:Toggle({
        Title = "Enable Mobile Buttons",
        Default = false,
        Callback = function(state)
            if state then
                startTopbar()
                pcall(function()
                    if WindUI and WindUI.Notify then
                        WindUI:Notify({ Title = "Top Buttons", Content = "Enabled", Duration = 2 })
                    end
                end)
            else
                destroyButtons()
                pcall(function()
                    if WindUI and WindUI.Notify then
                        WindUI:Notify({ Title = "Top Buttons", Content = "Disabled", Duration = 2 })
                    end
                end)
            end
        end,
    })
end)
