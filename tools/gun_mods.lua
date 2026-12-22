-- agent Neo studio | Smooth animations: tools/gun_mods.lua
do
  local GunSec = T:Section({ Title = "Gun Mods", Side = "Right", Collapsed = true })
  GunSec:Paragraph({
    Title = "Client tools",
    Desc = "Edits the local tool data (cooldown, range, ammo cap, spread). Equip the tool after applying.",
  })
  local function grappleHook()
    local GH = require(game:GetService("ReplicatedStorage").Tools.GrappleHook)
    local gt = GH.Tasks and GH.Tasks[2]
    if not gt then error("GrappleHook task not found") end
    local shoot = gt.Functions
      and gt.Functions[1]
      and gt.Functions[1].Activations
      and gt.Functions[1].Activations[1]
      and gt.Functions[1].Activations[1].Methods
      and gt.Functions[1].Activations[1].Methods[1]
    if not shoot then error("Shoot method not found") end
    if shoot.Info then
      shoot.Info.Speed = 10000
      shoot.Info.Lifetime = 10.0
      shoot.Info.Gravity = Vector3.new(0, 0, 0)
      shoot.Info.SpreadIncrease = 0
      shoot.Info.Cooldown = 0.05
    end
    local ref = gt.MethodReferences and gt.MethodReferences.Projectile
    if ref and ref.Info and ref.Info.SpreadInfo then
      ref.Info.SpreadInfo.MaxSpread = 0
      ref.Info.SpreadInfo.MinSpread = 0
      ref.Info.SpreadInfo.ReductionRate = 100
    end
    if gt.ResourceInfo then gt.ResourceInfo.Cap = 999999 end
    if GH.Adjustments then GH.Adjustments.ToolViewbob = false end
    if GH.Actions then
      if GH.Actions.LookBack then GH.Actions.LookBack.Enabled = true end
      if GH.Actions.ADS then GH.Actions.ADS.Enabled = true end
    end
    return true
  end
  local function breacher()
    local B = require(game:GetService("ReplicatedStorage").Tools.Breacher)
    local portal
    for _, tk in ipairs(B.Tasks) do
      if tk.ResourceInfo and tk.ResourceInfo.Type == "Clip" then
        portal = tk
        break
      end
    end
    if not portal then portal = B.Tasks[2] end
    if not portal then error("Portal task not found") end
    if portal.ResourceInfo then portal.ResourceInfo.Cap = 999999 end
    local function method(i)
      local f = portal.Functions and portal.Functions[i]
      local a = f and f.Activations and f.Activations[1]
      return a and a.Methods and a.Methods[1], a
    end
    for i = 1, 2 do
      local m, act = method(i)
      if m and m.Info then
        m.Info.Range = 999999
        m.Info.SpreadIncrease = 0
        m.Info.Cooldown = 0.05
        m.GlobalPriority = 500
        m.Priority = 1
        m.ResourceAboveZero = false
      end
      if act then act.CanHoldDown = true end
    end
    local pref = portal.MethodReferences and portal.MethodReferences.Portal
    if pref and pref.Info and pref.Info.SpreadInfo then
      pref.Info.SpreadInfo.MaxSpread = 0
      pref.Info.SpreadInfo.MinSpread = 0
      pref.Info.SpreadInfo.ReductionRate = 100
    end
    if B.Actions then
      if B.Actions.ADS then B.Actions.ADS.Enabled = false end
      if B.Actions.LookBack then B.Actions.LookBack.Enabled = true end
    end
    local base = B.Tasks[1]
    if base and base.AutomaticFunctions then
      for i = 1, 2 do
        local af = base.AutomaticFunctions[i]
        if af and af.Methods and af.Methods[1] and af.Methods[1].Info then af.Methods[1].Info.Cooldown = 0.1 end
      end
    end
    if B.Adjustments then
      B.Adjustments.ToolViewbob = true
      B.Adjustments.AnimationRootStraight = true
      B.Adjustments.TurnWaist = true
    end
    if B.HUD then
      B.HUD.CrosshairType = "Accurate"
      B.HUD.Colored = true
    end
    return true
  end
  local function run(name, fn)
    local ok, err = pcall(fn)
    nfy(name, ok and "Applied" or ("Failed: " .. tostring(err)))
    return ok
  end
  GunSec:Button({ Title = "Grapple Hook Mod", Callback = function() run("Grapple Hook", grappleHook) end })
  GunSec:Button({ Title = "Breacher Mod", Callback = function() run("Breacher", breacher) end })
  GunSec:Button({
    Title = "Apply Both",
    Callback = function()
      run("Grapple Hook", grappleHook)
      run("Breacher", breacher)
    end,
  })
end
end)
