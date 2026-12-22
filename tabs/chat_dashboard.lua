-- [Chat] Full Neo Hyper Chat UI inside WindUI Chat tab (NeoHyPerChat → WindUI host)
NEO_CHAT_URL = "https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/refs/heads/main/EVADE/scr/chat/NeoChat.lua"
task.spawn(function()
    local deadline = os.clock() + 12
    while os.clock() < deadline do
        local T = (getgenv and getgenv().Tabs) or Tabs
        if Window and T and T.Chat then break end
        task.wait(0.12)
    end
    task.wait(0.15)
    local ok, err = pcall(function()
        local raw = nil
        pcall(function()
            if type(isfile) == "function" and isfile("Neo-EVADE/NeoChat.lua") and type(readfile) == "function" then
                raw = readfile("Neo-EVADE/NeoChat.lua")
            end
        end)
        if type(raw) ~= "string" or #raw < 1000 then
            raw = game:HttpGet(NEO_CHAT_URL)
        end
        assert(type(raw) == "string" and #raw > 1000, "NeoChat source empty")
        local NeoChat = loadstring(raw)()
        local T = (getgenv and getgenv().Tabs) or Tabs
        local WU = WindUI or getgenv().WindUI or _G.WindUI
        getgenv().NeoChat = NeoChat:AddChat(Window, {
            Tab = T and T.Chat,
            WindUI = WU,
            ScriptName = "Neo",
            ScriptImage = getgenv().NeoImage("https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/main/EVADE/scr/Photo/Icon.png", nil),
        })
    end)
    if not ok then warn("[NeoChat] failed to load:", err) end
end)

-- ===== Dashboard (live info + layout controls) =====
do
    local DashSec = Main:Section({ Title = "Dashboard", Side = "Left", Collapsed = false })
    local pMatch = DashSec:Paragraph({ Title = "Match", Desc = "Waiting for data..." })
    local pPerf = DashSec:Paragraph({ Title = "Performance", Desc = "..." })
    local pWho = DashSec:Paragraph({ Title = "Players / Nextbots", Desc = "..." })
    DashSec:Toggle({
        Title = "Compact Sections",
        Value = getgenv().NeoCompact == true,
        Callback = function(state)
            if getgenv().NeoSetCompact then getgenv().NeoSetCompact(state) end
        end,
    })
    DashSec:Button({ Title = "Expand All Sections", Callback = function()
        if getgenv().NeoSetCompact then getgenv().NeoSetCompact(false) end
    end })
    DashSec:Button({ Title = "Collapse All Sections", Callback = function()
        if getgenv().NeoSetCompact then getgenv().NeoSetCompact(true) end
    end })
    pcall(function() DashSec:Open() end)

    local function setP(p, title, desc)
        pcall(function()
            if p.SetTitle then p:SetTitle(title) end
            if p.SetDesc then p:SetDesc(desc) end
        end)
    end
    local frames, acc = 0, 0
    RunService.RenderStepped:Connect(function(dt) frames = frames + 1 acc = acc + dt end)
    local stateSvc = nil
    task.spawn(function()
        while true do
            task.wait(1)
            pcall(function()
                local fps = acc > 0 and math.floor(frames / acc + 0.5) or 0
                frames, acc = 0, 0
                local ping = 0
                pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) end)
                setP(pPerf, "Performance", string.format("FPS %d   |   Ping %d ms   |   %s", fps, ping, tostring(getgenv().NEO_VERSION or "")))

                local mapName, status, timeLeft, voting = "-", "-", "-", false
                pcall(function()
                    if not stateSvc then stateSvc = require(RS.Services.Data.ServerStateRegistryService) end
                    status = tostring(stateSvc:Get("RoundStatus") or "-")
                    timeLeft = tostring(stateSvc:Get("Time") or "-")
                    voting = stateSvc:Get("Voting") and true or false
                end)
                pcall(function()
                    mapName = workspace:GetAttribute("MapName") or RS:GetAttribute("MapName") or mapName
                end)
                setP(pMatch, "Match", string.format("Map: %s   |   Round: %s   |   Time: %s%s", tostring(mapName), status, timeLeft, voting and "   |   VOTING" or ""))

                local players, bots = #Plrs:GetPlayers(), 0
                pcall(function()
                    local pf = workspace:FindFirstChild("Players")
                    if pf then
                        for _, m in ipairs(pf:GetChildren()) do
                            if m:GetAttribute("Team") == "Nextbot" then bots = bots + 1 end
                        end
                    end
                end)
                setP(pWho, "Players / Nextbots", string.format("Players: %d   |   Nextbots alive: %d", players, bots))
            end)
        end
    end)
end
