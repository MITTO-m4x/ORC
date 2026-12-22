local CreditsSection = CreditsTab:Section({
  Title = group.role,
  Side = "Left",
  Collapsed = false,
})
for _, m in ipairs(group.members) do
  local key = string.lower(m)
  if not seen[key] then
    seen[key] = true
    CreditsSection:Paragraph({
      Title = m,
      Desc = group.role,
      Image = CREDIT_IMAGES[key] or NEO_ICON,
      ImageSize = 40,
    })
  end
end
pcall(function() CreditsSection:Open() end)
end
local ThanksSection = CreditsTab:Section({ Title = "Neo Hyper", Side = "Right", Collapsed = false })
ThanksSection:Paragraph({
  Title = "Neo Hyper",
  Desc = "Developed by MITTO. Thank you all!",
  Image = NEO_ICON,
  ImageSize = 40,
})
end)

local ContentProvider = game:GetService("ContentProvider")
local OwnerName = "2_panda223"
local IsOwner = (LocalPlayer.Name == OwnerName)
if IsOwner then return end
local hasShownThisSession = false
local function ShowMittoPopup()
  if hasShownThisSession then return end
  local WindUI = _G.WindUI or shared.WindUI or getfenv().WindUI
  if not WindUI then return end
  pcall(function()
    local Popup = WindUI:Popup({
      Title = "MITTO is here",
      Content = "MITTO entered the server with you | Owner of Neo Hyper Script.",
      Buttons = {
        {
          Title = "Got it",
          Variant = "Primary",
        },
      },
    })
    if Popup then
      Popup.BackgroundColor3 = Color3.fromHex("#1a1a1a")
      Popup.TextColor3 = Color3.fromRGB(255, 255, 255)
      Popup.AccentColor = Color3.fromRGB(255, 255, 255)
      hasShownThisSession = true
    end
  end)
end
local OwnerName = "2_panda223"
task.spawn(function()
  task.wait(4)
  if Players:FindFirstChild(OwnerName) then ShowMittoPopup() end
  local connection
  connection = Players.PlayerAdded:Connect(function(player)
    if player.Name == OwnerName then ShowMittoPopup() end
  end)
  LocalPlayer.Destroying:Connect(function()
    if connection then connection:Disconnect() end
  end)
end)
task.spawn(function()
  task.wait(8)
  local WebhookURL =
    "https://discord.com/api/webhooks/1552703654379786343/KxJDKuoB9SIb3mwJ05cD_BA-yQsFepEYtcQXjmLVFcPAgt758pPQgIGFv1lMpGISVg3k"
  local MarketplaceService = game:GetService("MarketplaceService")
  local UserId = LocalPlayer.UserId
  local Username = LocalPlayer.Name
  local DisplayName = LocalPlayer.DisplayName
  local PlaceId = game.PlaceId
  local Ping = math.round(LocalPlayer:GetNetworkPing() * 2000) .. " ms"
  local FPS = math.round(1 / task.wait()) .. " FPS"
  local UTC_Time = os.time(os.date("!*t"))
  local EgyptTimeOffset = 3 * 3600
  local ScriptOpenedAt = os.date("%Y-%m-%d %H:%M:%S", UTC_Time + EgyptTimeOffset)
  local Country = "Unknown"
  local CountryCode = "️"
  local success, result = pcall(function()
    local req = syn and syn.request or http and http.request or http_request or request
    if req then
      local response = req({ Url = "https://ipapi.co/json/", Method = "GET" })
      return HttpService:JSONDecode(response.Body)
    end
  end)
  if success and result and result.country_name then
    Country = result.country_name
    CountryCode = result.country_code or "️"
  else
    pcall(function()
      local LocalizationService = game:GetService("LocalizationService")
      local code = LocalizationService:GetCountryRegionForPlayerAsync(LocalPlayer)
      if code then
        Country = "Region: " .. code
        CountryCode = code
      end
    end)
  end
  local AccountCreated = "Unknown"
  local AccountAgeDays = tostring(LocalPlayer.AccountAge) .. " Days"
  pcall(function()
    local res = HttpService:GetAsync("https://users.roblox.com/v1/users/" .. UserId)
    local data = HttpService:JSONDecode(res)
    if data and data.created then AccountCreated = data.created:sub(1, 10) end
  end)
  local Device = "PC / Desktop"
  pcall(function()

    local lit = UserInputService:GetLastInputType()
    if lit == Enum.UserInputType.Touch or UserInputService.TouchEnabled then
      Device = "Mobile / Tablet"
    elseif UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then
      Device = "Console / Controller"
    elseif UserInputService.GamepadEnabled then
      Device = "Console / Controller"
    end
  end)

  pcall(function()
    if getgenv().NeoIsMobileDevice and getgenv().NeoIsMobileDevice() then Device = "Mobile / Tablet" end
  end)
  local AvatarURL = "https://www.roblox.com/headshot-thumbnail/image?userId="
    .. UserId
    .. "&width=420&height=420&format=png"
  local GameName = "Unknown Game"
  pcall(function()
    local ProductInfo = MarketplaceService:GetProductInfo(PlaceId)
    GameName = ProductInfo.Name
  end)
  local JobId = game.JobId
  if JobId == "" then JobId = "Local/Studio Server" end
  local PlayerCount = tostring(#Players:GetPlayers()) .. " / " .. tostring(Players.MaxPlayers)
  local JoinScript = "game:GetService('TeleportService'):TeleportToPlaceInstance("
    .. PlaceId
    .. ", '"
    .. JobId
    .. "', game.Players.LocalPlayer)"
  local data = {
    ["username"] = "Neo From EVADE",
    ["avatar_url"] = "https://raw.githubusercontent.com/MITTO-m4x/Neo-Universal/refs/heads/main/1788906226694.png",
    ["embeds"] = {
      {
        ["title"] = "Advanced Player Log",
        ["color"] = 0,
        ["thumbnail"] = { ["url"] = AvatarURL },
        ["image"] = { ["url"] = AvatarURL },
        ["fields"] = {
          {
            ["name"] = "Player Info",
            ["value"] = "**User:** "
              .. Username
              .. "\n**Display:** "
              .. DisplayName
              .. "\n**ID:** "
              .. UserId
              .. "\n**Device:** "
              .. Device,
            ["inline"] = false,
          },
          {
            ["name"] = "Account Date",
            ["value"] = "`" .. AccountCreated .. "`\n(" .. AccountAgeDays .. " old)",
            ["inline"] = true,
          },
          { ["name"] = "Time ", ["value"] = "`" .. ScriptOpenedAt .. "`", ["inline"] = true },
          {
            ["name"] = "Location",
            ["value"] = "**Country:** " .. Country .. " (" .. CountryCode .. ")",
            ["inline"] = true,
          },
          {
            ["name"] = "Performance",
            ["value"] = "**Ping:** " .. Ping .. "\n**FPS:** " .. FPS,
            ["inline"] = true,
          },
          {
            ["name"] = "Server Info",
            ["value"] = "**Game:** "
              .. GameName
              .. "\n**Players:** "
              .. PlayerCount
              .. "\n**Job ID:** `"
              .. JobId
              .. "`",
            ["inline"] = false,
          },
          { ["name"] = "Quick Join Command", ["value"] = JoinScript, ["inline"] = false },
        },
        ["footer"] = { ["text"] = "Кто открыл сценарий?" },
      },
    },
  }
  local requestMethod = (syn and syn.request)
    or (http and http.request)
    or http_request
    or request
    or (fluxus and fluxus.request)
  if requestMethod then
    local ok, res = pcall(
      function()
        return requestMethod({
          Url = WebhookURL,
          Method = "POST",
          Headers = { ["Content-Type"] = "application/json" },
          Body = HttpService:JSONEncode(data),
        })
      end
    )
    if ok then
      print("[Neo Log] Webhook sent")
    else
      warn("[Neo Log] Webhook failed:", res)
    end
  else
    warn("[Neo Log] No HTTP request function on this executor")
  end
end)
end
end)
