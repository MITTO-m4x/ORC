-- ============================================================================
-- RUN GUARD: asked BEFORE anything else (before the key check).
-- If the script is already open or still loading, running it again can overload the device and break
-- features, so the user is asked first. Cancel (or no answer in 25s) stops this execution.
-- ============================================================================
do
    local G = (type(getgenv) == "function" and getgenv()) or _G
    local prev = G.NEO_RUN

    local function windowAlive(w)
        if not w then return false end
        local ok, res = pcall(function()
            local m = w.UIElements and w.UIElements.Main
            return m ~= nil and m.Parent ~= nil
        end)
        return ok and res == true
    end

    local function askRunAgain(kind)
        local lp = game:GetService("Players").LocalPlayer
        local result = nil
        local gui = Instance.new("ScreenGui")
        gui.Name = "NeoRunGuard"
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 1000000
        gui.IgnoreGuiInset = true
        local okp = pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
        if not okp or not gui.Parent then gui.Parent = lp:WaitForChild("PlayerGui") end

        local frame = Instance.new("Frame")
        frame.AnchorPoint = Vector2.new(0.5, 0.5)
        frame.Position = UDim2.fromScale(0.5, 0.5)
        frame.Size = UDim2.new(0.92, 0, 0, 200)
        frame.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
        frame.BorderSizePixel = 0
        frame.Parent = gui
        local lim = Instance.new("UISizeConstraint")
        lim.MaxSize = Vector2.new(560, 200)
        lim.MinSize = Vector2.new(280, 200)
        lim.Parent = frame
        Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)
        local stroke = Instance.new("UIStroke", frame)
        stroke.Color = Color3.fromRGB(230, 170, 60)
        stroke.Thickness = 1.4

        local function label(text, y, h, size, color, font)
            local l = Instance.new("TextLabel")
            l.BackgroundTransparency = 1
            l.Position = UDim2.new(0, 16, 0, y)
            l.Size = UDim2.new(1, -32, 0, h)
            l.Text = text
            l.TextColor3 = color
            l.TextSize = size
            l.Font = font
            l.TextWrapped = true
            l.TextXAlignment = Enum.TextXAlignment.Left
            l.TextYAlignment = Enum.TextYAlignment.Top
            l.Parent = frame
            return l
        end
        label("NEO HYPER", 12, 24, 18, Color3.fromRGB(255, 255, 255), Enum.Font.GothamBold)
        label(kind == "loading"
            and "Neo Hyper is still loading. Running it again right now can overload your device and may freeze it."
            or "Neo Hyper is already open. Running it twice can overload your device and break features.",
            42, 58, 14, Color3.fromRGB(205, 205, 215), Enum.Font.Gotham)
        label("Do you want to run the script again?", 100, 20, 14, Color3.fromRGB(230, 170, 60), Enum.Font.GothamBold)
        local timer = label("", 170, 18, 11, Color3.fromRGB(140, 140, 150), Enum.Font.Gotham)

        local function button(text, x, color, value)
            local b = Instance.new("TextButton")
            b.Text = text
            b.Size = UDim2.new(0.5, -22, 0, 38)
            b.Position = UDim2.new(x, x == 0 and 16 or 6, 0, 126)
            b.BackgroundColor3 = color
            b.TextColor3 = Color3.fromRGB(255, 255, 255)
            b.Font = Enum.Font.GothamBold
            b.TextSize = 14
            b.BorderSizePixel = 0
            b.AutoButtonColor = true
            b.Parent = frame
            Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
            b.Activated:Connect(function() if result == nil then result = value end end)
        end
        button("Run Again", 0, Color3.fromRGB(200, 90, 40), true)
        button("Cancel", 0.5, Color3.fromRGB(45, 45, 55), false)

        local t0 = os.clock()
        while result == nil and gui.Parent do
            local left = 25 - (os.clock() - t0)
            if left <= 0 then result = false break end
            timer.Text = string.format("No answer in %ds = Cancel", math.ceil(left))
            task.wait(0.1)
        end
        pcall(function() gui:Destroy() end)
        return result == true
    end

    if prev then
        local loading = prev.loading and (os.clock() - (prev.started or 0)) < 20
        local open = windowAlive(prev.window)
        if loading or open then
            if not askRunAgain(open and "open" or "loading") then
                warn("[Neo] Cancelled: the script is already running.")
                return false
            end
            pcall(function() if G.NEO_STOP then G.NEO_STOP() end end)
        end
    end

    local runId = os.clock()
    G.NEO_RUN = { loading = true, started = runId, id = runId }
    task.delay(20, function()
        if G.NEO_RUN and G.NEO_RUN.id == runId then G.NEO_RUN.loading = false end
    end)
end
