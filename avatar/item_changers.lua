-- agent Neo studio | Improve visuals: avatar/item_changers.lua
-- agent Neo studio | Minor fixes: avatar/item_changers.lua
getgenv().NeoBuildChanger = function(Tab, title, folderName, noun, side)
  local RS = game:GetService("ReplicatedStorage")
  local registry, originals, names = {}, {}, {}
  local selTarget, selDonor = nil, nil
  local function nfy(msg)
    pcall(function()
      local W = getgenv().WindUI or _G.WindUI
      if W and W.Notify then W:Notify({ Title = title, Content = tostring(msg), Duration = 3 }) end
    end)
  end
  local function scan()
    registry = {}
    local list = {}
    local function collect(parent)
      for _, c in ipairs(parent:GetChildren()) do
        if c:IsA("ModuleScript") then
          local key = c.Name
          if registry[key] then
            local i = 2
            while registry[key .. " (" .. i .. ")"] do
              i = i + 1
            end
            key = key .. " (" .. i .. ")"
          end
          registry[key] = c
          list[#list + 1] = key
        elseif c:IsA("Folder") then
          collect(c)
        end
      end
    end
    local function walk(parent, depth)
      if depth > 15 then return end
      for _, c in ipairs(parent:GetChildren()) do
        if c:IsA("Folder") then
          if c.Name == folderName then
            collect(c)
          else
            walk(c, depth + 1)
          end
        end
      end
    end
    local items = RS:FindFirstChild("Items")
    if items then
      for _, rn in ipairs({ "ItemPacks", "BaseItems" }) do
        local r = items:FindFirstChild(rn)
        if r then pcall(walk, r, 0) end
      end
    end
    table.sort(list)
    names = list
    return list
  end
  local function replace(tName, dName)
    local t, d = registry[tName], registry[dName]
    if not t or not d then return false, noun .. " not found - press Rescan" end
    if t == d then return false, "Target and donor are the same" end
    local donorKids = d:GetChildren()
    if #donorKids == 0 then return false, "Donor has no children" end
    if not originals[t] then
      local saved = {}
      for _, c in ipairs(t:GetChildren()) do
        saved[#saved + 1] = c:Clone()
      end
      originals[t] = saved
    end
    for _, c in ipairs(t:GetChildren()) do
      c:Destroy()
    end
    for _, c in ipairs(donorKids) do
      c:Clone().Parent = t
    end
    return true, string.format("%s -> %s (%d objects)", dName, tName, #donorKids)
  end
  local function restoreOne(t)
    local saved = originals[t]
    if not saved then return false end
    for _, c in ipairs(t:GetChildren()) do
      c:Destroy()
    end
    for _, c in ipairs(saved) do
      c:Clone().Parent = t
    end
    return true
  end
  scan()
  local Sec = Tab:Section({ Title = title, Side = side or "Left", Collapsed = true })
  Sec:Paragraph({
    Title = "Local only",
    Desc = "Swaps the "
      .. string.lower(noun)
      .. " data on your client. Pick a target, then the donor whose look you want.",
  })
  local function dvals()
    if #names > 0 then return names end
    return { "(none found)" }
  end
  local tDD, dDD
  local function dd(label, cb)
    local cfg = { Title = label, Values = dvals(), Callback = cb }
    if names[1] then cfg.Value = names[1] end
    return Sec:Dropdown(cfg)
  end
  local function pick(v)
    if type(v) == "table" then v = v[1] end
    if v == "(none found)" then return nil end
    return v
  end
  if names[1] then
    selTarget = names[1]
    selDonor = names[1]
  end
  tDD = dd("Target " .. noun, function(v) selTarget = pick(v) end)
  dDD = dd("Donor " .. noun, function(v) selDonor = pick(v) end)
  Sec:Button({
    Title = "Replace",
    Callback = function()
      if not selTarget or not selDonor then
        nfy("Pick target and donor first")
        return
      end
      local ok, a, b = pcall(replace, selTarget, selDonor)
      if ok and a then
        nfy(b)
      else
        nfy("Failed: " .. tostring(ok and b or a))
      end
    end,
  })
  Sec:Button({
    Title = "Restore Target",
    Callback = function()
      local t = selTarget and registry[selTarget]
      if t and restoreOne(t) then
        nfy("Restored " .. selTarget)
      else
        nfy("Nothing saved for this target")
      end
    end,
  })
  Sec:Button({
    Title = "Restore All",
    Callback = function()
      local n = 0
      for t in pairs(originals) do
        if t.Parent and restoreOne(t) then n = n + 1 end
      end
      nfy("Restored " .. n .. " " .. string.lower(noun) .. "(s)")
    end,
  })
  Sec:Button({
    Title = "Rescan",
    Callback = function()
      local l = scan()
      for _, w in ipairs({ tDD, dDD }) do
        if w and w.Refresh then pcall(function() w:Refresh(dvals()) end) end
      end
      nfy("Found " .. #l .. " " .. string.lower(noun) .. "(s)")
    end,
  })
  return Sec
end

pcall(function() getgenv().NeoBuildChanger(AvatarTab, "Skins Changer", "Skins", "Skin", "Right") end)
pcall(function() getgenv().NeoBuildChanger(AvatarTab, "Cosmetic Changer", "Cosmetics", "Cosmetic", "Right") end)
pcall(
  function() getgenv().NeoBuildChanger(AvatarTab, "Carry Animation Changer", "CarryAnimations", "Carry Animation", "Right") end
)

getgenv().NeoOPReady = true
print("[Avatar] OP tab loaded successfully.")
end)
