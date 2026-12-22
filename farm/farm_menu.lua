-- agent Neo studio | Update core: farm/farm_menu.lua
-- agent Neo studio | Update themes: farm/farm_menu.lua
local FarmSystemsSection = AutoTab:Section({
  Title = "Farm Systems",
  Side = "Left",
  Collapsed = false,
})
FarmSystemsSection:Divider({ Title = "Farming Controls" })
FarmSystemsSection:Slider({
  Title = "AFK Platform Height",
  Value = { Min = 500, Max = 3000, Default = 500 },
  Step = 50,
  Callback = function(value)
    farmHeight = value
    if farmPlatform then farmPlatform.Position = Vector3.new(100, farmHeight, 100) end
  end,
})
FarmSystemsSection:Toggle({
  Title = "AFK Farm",
  Value = false,
  Callback = function(state)
    afkFarmActive = state
    if state then
      StartAFKFarm()
    else
      StopAFKFarm()
    end
  end,
})
FarmSystemsSection:Toggle({
  Title = "Ticket Farm",
  Value = false,
  Callback = function(state)
    ticketFarmActive = state
    if state then
      ClearTicketCache()
      StartTicketFarm()
    else
      StopTicketFarm()
    end
  end,
})
FarmSystemsSection:Toggle({
  Title = "Cash Farm (Rescue Downed)",
  Value = false,
  Callback = function(state)
    cashFarmActive = state
    if state then
      StartCashFarm()
    else
      StopCashFarm()
    end
  end,
})
FarmSystemsSection:Button({
  Title = "Stop All Farms",
  Callback = StopAllFarms,
})
end
LP.CharacterAdded:Connect(function()
  task.wait(1.5)
  ClearTicketCache()
  if afkFarmActive then
    StopAFKFarm()
    StartAFKFarm()
  end
  if ticketFarmActive then
    StopTicketFarm()
    StartTicketFarm()
  end
  if cashFarmActive then
    StopCashFarm()
    StartCashFarm()
  end
end)
print("[Farm Systems Ultimate] Loaded successfully!")
end)
pcall(function()
  local TeleportService = game:GetService("TeleportService")
  local RAW_SCRIPT_URL = NEO_BASE_URL .. "main.lua"
  local function joinSmallServer()
    pcall(function()
      if WindUI and WindUI.Notify then
        WindUI:Notify({
          Title = "Server Hopper",
          Content = "Searching for low player servers...",
          Duration = 3,
        })
      end
    end)
    task.spawn(function()
      local placeId = game.PlaceId
      local req = (syn and syn.request) or (http and http.request) or request or http_request
      if not req then
        warn("[Neo Hyper] Executor does not support HTTP requests.")
        return
      end
      local url = string.format("https://games.roblox.com/v1/games/%d/servers/0?sortOrder=Asc&limit=100", placeId)
      local success, response = pcall(function() return req({ Url = url, Method = "GET" }) end)
      if success and response and response.Body then
        local data = HttpService:JSONDecode(response.Body)
        if data and data.data then
          local bestServerId = nil
          local minPlayers = math.huge
          for _, server in ipairs(data.data) do
            if server.id ~= game.JobId and server.playing < server.maxPlayers and server.playing > 0 then
              if server.playing < minPlayers then
                minPlayers = server.playing
                bestServerId = server.id
              end
            end
          end
          if bestServerId then
            pcall(function()
              if WindUI and WindUI.Notify then
                WindUI:Notify({
                  Title = "Server Found!",
                  Content = string.format("Joining server with %d player(s)...", minPlayers),
                  Duration = 3,
                })
              end
            end)
            local queueFunc = queue_on_teleport
              or queueonteleport
              or (syn and syn.queue_on_teleport)
              or (fluxus and fluxus.queue_on_teleport)
            if queueFunc then
              local autoExecCode = string.format(
                [[
                                    task.spawn(function()
                                        pcall(function()
                                            loadstring(game:HttpGet("%s"))()
                                        end)
                                    end)
                                ]],
                RAW_SCRIPT_URL
              )
              queueFunc(autoExecCode)
            end
            task.wait(0.5)
            TeleportService:TeleportToPlaceInstance(placeId, bestServerId, LP)
          else
            if WindUI and WindUI.Notify then
              WindUI:Notify({
                Title = "Hop Failed",
                Content = "No small servers found right now.",
                Duration = 3,
              })
            end
          end
        end
      else
        if WindUI and WindUI.Notify then
          WindUI:Notify({ Title = "Error", Content = "Could not fetch server list.", Duration = 3 })
        end
      end
    end)
  end
  if AutoTab then
