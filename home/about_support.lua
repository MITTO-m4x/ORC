-- agent Neo studio | Update assets: home/about_support.lua
-- agent Neo studio | Enhance stability: home/about_support.lua
AboutSection = Main:Section({
  Title = "About",
  Side = "Left",
  Collapsed = false,
})
AboutSection:Paragraph({
  Title = "Neo Hyper",
  Desc = [[
Developed By MITTO
Thank you for using Neo Hyper.
Join our Discord for updates, support, and bug reports.]],
  Thumbnail = getgenv().NeoImage("https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/main/EVADE/scr/Photo/Icon2.png", nil),
  ThumbnailSize = 120,
  Buttons = {
    {
      Icon = "message-circle",
      Title = "Join Discord",
      Callback = function()
        local Link = "https://discord.gg/YbDMqpAr3a"
        if setclipboard then
          setclipboard(Link)
        elseif toclipboard then
          toclipboard(Link)
        end
        WindUI:Notify({
          Title = "Copied",
          Content = "Discord invite copied to clipboard.",
          Duration = 3,
        })
      end,
    },
  },
})
AboutSection:Open()

SupportSection = Main:Section({

  Title = "Support & Bug Report",
  Side = "Right",
  Collapsed = false,
})
SupportSection:Paragraph({
  Title = "Direct Developer Support",
  Desc = "Found a bug or need help? Write your issue below and it will be sent directly to our Discord server so we can fix it!",
  Color = "Red",
})
reportMessage = ""
lastReportTime = 0
showDisplayName = false
SupportSection:Input({
  Title = "Issue Description",
  Placeholder = "Type your problem in detail here...",
  ClearTextOnFocus = false,
  Callback = function(text) reportMessage = text end,
})
SupportSection:Toggle({
  Title = "Show My Display Name",
  Default = false,
  Callback = function(state) showDisplayName = state end,
})
local function NeoSupportEndpoint()
  -- Multi-layer encrypted payload (layer 5: hex, split into chunks)
  local _p = {
    "2ddae349e14d8e96bd612ce50dbbbb2a2b152d76a0ce74242da148cac285",
    "3819c867d6d76620b922dd5bfb72a95ff5df9ea9d74c4400128260b41468",
    "c89e1e3c1401115b111900db63bc26adf44a6bcf6639b922e87716d4859f",
    "ee5c0d82208b4bf6652940b4c754960381a23bebbaf82104a66dc778399d",
    "dc",
  }
  -- Obfuscated keys
  local _s1 = (200 + 10 + 7) -- 217
  local _s2 = (50 + 30 + 9) -- 89
  local function _x(a, b)
    local r, p = 0, 1
    while a > 0 or b > 0 do
      local x, y = a % 2, b % 2
      if x ~= y then r = r + p end
      a = (a - x) / 2
      b = (b - y) / 2
      p = p * 2
    end
    return r
  end
  -- Layer 5 undo: hex -> bytes
  local hex = table.concat(_p)
  local raw = {}
  for i = 1, #hex, 2 do
    raw[#raw + 1] = tonumber(string.sub(hex, i, i + 1), 16)
  end
  -- Layer 4 undo: XOR with seed2
  for i = 1, #raw do
    local k = (_s2 + i * 7) % 256
    raw[i] = _x(raw[i], k)
  end
  -- Layer 3 undo: reverse
  local rev = {}
  for i = #raw, 1, -1 do
    rev[#rev + 1] = raw[i]
  end
  -- Layer 2 undo: rotate right by 3
  for i = 1, #rev do
    local b = rev[i]
    rev[i] = ((b * 32) % 256 + math.floor(b / 8)) % 256
  end
  -- Layer 1 undo: XOR with seed1
  for i = 1, #rev do
    local k = (_s1 + i * 13) % 256
    rev[i] = _x(rev[i], k)
  end
  local out = {}
  for i = 1, #rev do
    out[i] = string.char(rev[i])
  end
  return table.concat(out)
end
function sendReportToDiscord()
  task.spawn(function()
    local WebhookURL = NeoSupportEndpoint()
    local playerField = showDisplayName and LP.DisplayName or "Anonymous"
    local data = {
      ["username"] = "Neo Support Bot",
      ["avatar_url"] = "https://raw.githubusercontent.com/MITTO-m4x/Neo_EVADE/main/EVADE/scr/Photo/Icon.png",
      ["embeds"] = {
        {
          ["title"] = "New Support Ticket",
          ["color"] = 16711680,
          ["fields"] = {
            { ["name"] = "Player", ["value"] = playerField, ["inline"] = true },
            { ["name"] = "Game", ["value"] = "`" .. tostring(game.PlaceId) .. "`", ["inline"] = true },
            { ["name"] = "Account Age", ["value"] = tostring(LP.AccountAge) .. " days", ["inline"] = true },
            {
              ["name"] = "Players",
              ["value"] = tostring(#game:GetService("Players"):GetPlayers()) .. "/" .. tostring(
                game:GetService("Players").MaxPlayers
              ),
              ["inline"] = true,
            },
            { ["name"] = "Message", ["value"] = "```\n" .. reportMessage .. "\n```", ["inline"] = false },
          },
          ["footer"] = { ["text"] = "Neo Hyper Support System · V4" },
        },
      },
    }
    local req = (syn and syn.request) or (http and http.request) or http_request or request or (fluxus and fluxus.request)
    if req then
      local success, response = pcall(
        function()
          return req({
            Url = WebhookURL,
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = HttpService:JSONEncode(data),
          })
        end
      )
      local okStatus = success
        and response
        and (
          response.StatusCode == nil
          or response.StatusCode == 204
          or response.StatusCode == 200
          or response.StatusCode == 201
        )
      if okStatus then
        pcall(function() WindUI:Notify({ Title = "Success", Content = "Message sent to developers!", Duration = 3 }) end)
      else
        pcall(function() WindUI:Notify({ Title = "Failed", Content = "Error sending message.", Duration = 3 }) end)
      end
    else
      pcall(
        function() WindUI:Notify({ Title = "Error", Content = "Executor not supported for sending data!", Duration = 3 }) end
      )
    end
  end)
end
SupportSection:Button({
  Title = "Send Report",
  Justify = "Center",
  Callback = function()
    if reportMessage == "" or reportMessage:gsub(" ", "") == "" then
      if WindUI and WindUI.Notify then
        WindUI:Notify({ Title = "Error", Content = "Please write a message first!", Duration = 3 })
      end
      return
    end
    if os.time() - lastReportTime < 60 then
      if WindUI and WindUI.Notify then
        WindUI:Notify({ Title = "Cooldown", Content = "Please wait a minute between reports.", Duration = 3 })
      end
      return
    end
    lastReportTime = os.time()
    if showDisplayName then
      Window:Dialog({
        Title = "Warning",
        Content = "Your Display Name will appear in this message. If the message is false or abusive, you may be banned.",
        Buttons = {
          {
            Title = "Continue Sending",
            Variant = "Primary",
            Callback = function() sendReportToDiscord() end,
          },
          {
            Title = "Cancel",
            Variant = "Tertiary",
            Callback = function() end,
          },
        },
      })
    else
      sendReportToDiscord()
    end
  end,
})
SupportSection:Open()
