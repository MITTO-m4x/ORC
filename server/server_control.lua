-- agent Neo studio | Update handlers: server/server_control.lua
local ServerSection = AutoTab:Section({
  Title = "Server Control",
  Side = "Right",
  Collapsed = false,
})
ServerSection:Button({
  Title = "Join Smallest Server",
  Callback = function() joinSmallServer() end,
})
end
end)
pcall(function()
