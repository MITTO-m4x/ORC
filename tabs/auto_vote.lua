-- =============================================================================
-- [OP] AUTO VOTE (last section of OP)
-- Uses the game's own vote UI: reads the choices on screen and fires Events.Vote
-- exactly like a click does (map: Vote(index) / gamemode: Vote(index, true)).
-- =============================================================================
task.spawn(function()
    local G = getgenv()
    G.NeoWaitFlag("NeoOPReady", 40)
    G.NeoWaitFlag("NeoUnlockSecReady", 40)
    G.NeoWaitFlag("NeoMobileSecReady", 40)
    task.wait(0.3)
    local OPT = (G.Tabs and G.Tabs.OP)
    if not OPT then return end

    local cfg = G.NeoAutoVote or { Enabled = false, Mode = "Highest Reward", Prefer = "", Avoid = "", Delay = 1.5 }
    G.NeoAutoVote = cfg

    local function splitList(str)
        local out = {}
        for part in string.gmatch(string.lower(tostring(str or "")), "[^,]+") do
            part = part:gsub("^%s+", ""):gsub("%s+$", "")
            if part ~= "" then out[#out + 1] = part end
        end
        return out
    end

    local cachedLabel = nil
    local lastScan = 0
    local function findVoteLabel()
        if cachedLabel and cachedLabel.Parent then return cachedLabel end
        cachedLabel = nil
        if tick() - lastScan < 1.5 then return nil end
        lastScan = tick()
        local pg = LP:FindFirstChildOfClass("PlayerGui")
        if not pg then return nil end
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("TextLabel") and string.sub(d.Text, 1, 7) == "VOTE A " then
                cachedLabel = d
                return d
            end
        end
        return nil
    end

    local function readChoices(window)
        local choices = window:FindFirstChild("Choices")
        if not choices then return nil end
        local list = {}
        for _, frame in ipairs(choices:GetChildren()) do
            local idx = tonumber(frame.Name)
            local btn = frame:FindFirstChild("ImageButton")
            if idx and btn and frame:IsA("GuiObject") then
                local title = btn:FindFirstChild("Title")
                local diff = btn:FindFirstChild("Difficulty")
                list[#list + 1] = {
                    idx = idx,
                    name = title and title.Text or "",
                    diff = diff and diff.Text or "",
                }
            end
        end
        table.sort(list, function(a, b) return a.idx < b.idx end)
        return list
    end

    local function pick(list)
        local avoid = splitList(cfg.Avoid)
        local pool = {}
        for _, e in ipairs(list) do
            local bad = false
            local lname = string.lower(e.name)
            for _, a in ipairs(avoid) do
                if string.find(lname, a, 1, true) then bad = true break end
            end
            if not bad then pool[#pool + 1] = e end
        end
        if #pool == 0 then pool = list end
        -- preferred names win, in the order you wrote them
        for _, pref in ipairs(splitList(cfg.Prefer)) do
            for _, e in ipairs(pool) do
                if string.find(string.lower(e.name), pref, 1, true) then return e end
            end
        end
        if cfg.Mode == "First Option" then return pool[1] end
        if cfg.Mode == "Highest Reward" then
            local best, bestVal = nil, -1
            for _, e in ipairs(pool) do
                local v = tonumber(string.match(e.diff, "([%d%.]+)%s*x"))
                if v and v > bestVal then best, bestVal = e, v end
            end
            if best then return best end
        end
        return pool[math.random(1, #pool)]
    end

    local lastKey = nil
    task.spawn(function()
        while true do
            task.wait(0.4)
            if cfg.Enabled then
                pcall(function()
                    local label = findVoteLabel()
                    local window = label and label.Parent and label.Parent.Parent
                    if not (label and window and window:IsA("GuiObject") and window.Visible) then
                        lastKey = nil -- vote closed: ready for the next round
                        return
                    end
                    local stage = string.match(label.Text, "VOTE A (%a+)") or "Map"
                    local list = readChoices(window)
                    if not list or #list == 0 then return end
                    local names = {}
                    for _, e in ipairs(list) do names[#names + 1] = e.name end
                    local key = stage .. ":" .. table.concat(names, "|")
                    if key == lastKey then return end
                    lastKey = key
                    local chosen = pick(list)
                    if not chosen then return end
                    task.delay(tonumber(cfg.Delay) or 1.5, function()
                        -- still the same vote on screen?
                        if not cfg.Enabled or lastKey ~= key then return end
                        pcall(function()
                            local ev = getgenv().NeoEventsProxy.Vote
                            if stage == "Map" then ev:FireServer(chosen.idx) else ev:FireServer(chosen.idx, true) end
                        end)
                        pcall(function()
                            if WindUI and WindUI.Notify then
                                WindUI:Notify({ Title = "Auto Vote", Content = stage .. ": " .. tostring(chosen.name), Duration = 3 })
                            end
                        end)
                    end)
                end)
            end
        end
    end)

    local Sec = OPT:Section({ Title = "Auto Vote", Side = "Left", Collapsed = false })
    Sec:Paragraph({
        Title = "Auto Vote",
        Desc = "Votes for you when the map / gamemode vote opens. Your preferred names win; otherwise the mode below decides.",
    })
    Sec:Toggle({
        Title = "Auto Vote",
        Value = cfg.Enabled == true,
        Callback = function(state)
            cfg.Enabled = state == true
            lastKey = nil
        end,
    })
    Sec:Dropdown({
        Title = "Pick Mode",
        Values = { "Highest Reward", "Random", "First Option" },
        Default = cfg.Mode or "Highest Reward",
        Callback = function(value) cfg.Mode = value end,
    })
    Sec:Input({
        Title = "Preferred (comma separated)",
        Placeholder = "e.g. Hotel, Mall",
        ClearTextOnFocus = false,
        Callback = function(text) cfg.Prefer = text end,
    })
    Sec:Input({
        Title = "Avoid (comma separated)",
        Placeholder = "maps you never want",
        ClearTextOnFocus = false,
        Callback = function(text) cfg.Avoid = text end,
    })
    Sec:Slider({
        Title = "Vote Delay (seconds)",
        Value = { Min = 0, Max = 10, Default = tonumber(cfg.Delay) or 1.5 },
        Step = 0.5,
        Callback = function(value) cfg.Delay = tonumber(value) or 1.5 end,
    })
    pcall(function() Sec:Open() end)
end)
