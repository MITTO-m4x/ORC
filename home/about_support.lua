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
  local _p = {
    "IUkULGYcXc4jmCGngT+f9PACPHqcH",
    0,
    "b2UWiQtCx4f52Xy6Z+k",
    13,
    "KVIkWFxIocgFE83b7ZmnKX6pzWMhN9RrPZ/1y",
    7,
    "aUArIljcNZzsYuOjtCc0jpD",
    0,
    "SFHTYcdd/oo5Q/6ayS/a1rs3JJnUBq8",
    255,
    "aj7lm90d1fGFt+kbF",
    5,
    "SmqsOL",
  }
  local _a = "KUMfy3T4rtAVBQIWL21qYdShecx9soRwm7+nOHkzujvP5abFCNg6lXGi0ED/ZJ8p"
  local _k1 = (314159 + 271828)
  local _k2 = (161803 + 271828)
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
  local joined = {}
  for i = 1, #_p do
    local part = _p[i]
    if type(part) == "string" then joined[#joined + 1] = part end
  end
  local str = table.concat(joined)
  local raw, buf, bits = {}, 0, 0
  for i = 1, #str do
    local v = string.find(_a, string.sub(str, i, i), 1, true)
    if v then
      buf = buf * 64 + (v - 1)
      bits = bits + 6
      if bits >= 8 then
        bits = bits - 8
        local d = 2 ^ bits
        raw[#raw + 1] = math.floor(buf / d) % 256
        buf = buf % d
      end
    end
  end
  local n = #raw
  local st = _k1
  for i = 1, n do
    st = (st * 214013 + 2531011) % 1048576
    local k = _x(math.floor(st / 256) % 256, ((i - 1) * 31 + 7) % 256)
    raw[i] = _x(raw[i], k)
  end
  for i = 1, n do
    raw[i] = (raw[i] - ((i - 1) * 17 + 43)) % 256
  end
  for i = 1, n do
    local r = ((i - 1) % 7) + 1
    local b = raw[i]
    raw[i] = ((b * (2 ^ (8 - r))) % 256) + math.floor(b / (2 ^ r))
  end
  local seq = {}
  for i = n, 1, -1 do seq[#seq + 1] = raw[i] end
  st = _k2
  for i = 1, n do
    st = (st * 1664525 + 1013904223) % 1048576
    local k = _x(math.floor(st / 1024) % 256, ((i - 1) * 53 + 19) % 256)
    seq[i] = _x(seq[i], k)
  end
  for i = 1, n do
    local b = seq[i]
    local sw = ((b % 16) * 16) + math.floor(b / 16)
    seq[i] = 255 - sw
  end
  local out = {}
  for i = 1, n do out[i] = string.char(seq[i]) end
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
