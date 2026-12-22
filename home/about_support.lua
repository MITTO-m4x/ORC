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
local function NeoDecodeSupportHook(hex, key)
  local out = {}
  local function bx(a, b)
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
  for i = 1, #hex, 2 do
    local b = tonumber(string.sub(hex, i, i + 1), 16)
    local idx = (i - 1) / 2
    out[#out + 1] = string.char(bx(b, (key + idx * 7) % 256))
  end
  return table.concat(out)
end
function sendReportToDiscord()
  task.spawn(function()
    local WebhookURL = NeoDecodeSupportHook(
      "c5c0cfb2baeaf8f1818580996e7a6b387e4b461d58302e61223901021e1714f5a2a5ae979b87878af5ffe6e9d3dfdbc3cc363224367a645b0d531a1d3a150f145a2b22b5c2c6cedceef9f197a4f8bcbb9f8d81879467505b5a731a7a7f5d582a2f236a281a051d07d4cbf4cff4ce82e08f87fbb6a0b0b2a8a2",
      173
    )
    local playerField = showDisplayName and LP.DisplayName or "Anonymous"
    local data = {
      ["username"] = "Neo Support Bot",
      ["avatar_url"] = "https://raw.githubusercontent.com/MITTO-m4x/Neo-Universal/refs/heads/main/1788906226694.png",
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
