-- agent Neo studio | Update buttons: unlock/module.lua
do
  local GENV = (type(getgenv) == "function" and getgenv()) or _G
  if GENV.Neo_UnlockAll and GENV.Neo_UnlockAll.Disable then pcall(GENV.Neo_UnlockAll.Disable) end

  GENV.Neo_UnlockAll = (function()
    local M = {}

    local Players = game:GetService("Players")
    local RS = game:GetService("ReplicatedStorage")
    local StarterGui = game:GetService("StarterGui")
    local LP = Players.LocalPlayer

    local PREFIX = "[Neo-UnlockAll]"
    local LOG = {}
    local function log(...)
      local parts = {}
      for i = 1, select("#", ...) do
        parts[i] = tostring((select(i, ...)))
      end
      local line = PREFIX .. " " .. table.concat(parts, " ")
      LOG[#LOG + 1] = line
      if #LOG > 200 then table.remove(LOG, 1) end
      print(line)
    end

    local function path(root, ...)
      local cur = root
      for _, name in ipairs({ ... }) do
        if not cur then return nil end
        cur = cur:WaitForChild(name, 10)
      end
      return cur
    end

    local function req(label, ...)
      local names = { ... }
      local ok, res = pcall(function()
        local inst = path(RS, table.unpack(names))
        if not inst then error("no se encontro la ruta") end
        return require(inst)
      end)
      if not ok then
        log("FALLO cargando", label, "->", tostring(res))
        return nil
      end
      return res
    end

    local function findPath(...)
      local cur = RS
      for _, name in ipairs({ ... }) do
        cur = cur and cur:FindFirstChild(name)
        if not cur then return nil end
      end
      return cur
    end
    local function reqAny(label, alternatives, mustHave)
      local firstLoaded
      for _, names in ipairs(alternatives) do
        local inst = findPath(table.unpack(names))
        if inst and inst:IsA("ModuleScript") then
          local ok, mod = pcall(require, inst)
          if ok and type(mod) == "table" then
            firstLoaded = firstLoaded or mod
            local good = false
            for _, member in ipairs(mustHave) do
              if mod[member] ~= nil then good = true end
            end
            log(label, "->", table.concat(names, "."), good and "(OK)" or "(loaded, expected functions missing)")
            if good then return mod end
          end
        end
      end
      if firstLoaded then return firstLoaded end
      log("FALLO cargando", label, "-> ninguna ruta conocida existe")
      return nil
    end

    local function alias(mod, name, patterns)
      if type(mod) ~= "table" then return nil end
      if type(mod[name]) == "function" then return mod[name] end
      for k, v in pairs(mod) do
        if type(v) == "function" then
          local lk = string.lower(tostring(k))
          for _, p in ipairs(patterns) do
            if string.find(lk, p, 1, true) then
              log("alias:", name, "->", tostring(k))
              return v
            end
          end
        end
      end
      log("alias: no replacement found for", name)
      return nil
    end
    local function probe(label, mod, names)
      if type(mod) ~= "table" then return end
      local missing, have = {}, {}
      for _, n in ipairs(names) do
        if mod[n] == nil then missing[#missing + 1] = n end
      end
      for k, v in pairs(mod) do
        if type(v) == "function" and #have < 60 then have[#have + 1] = tostring(k) end
      end
      table.sort(have)
      log("[probe]", label, "missing:", #missing == 0 and "none" or table.concat(missing, ", "))
      log("[probe]", label, "functions:", table.concat(have, ", "))
    end

    local active = false
    local gen = 0
    local patches = {}
    local patchResults = {}

    local fakeE = {}
    local fakeC = {}
    local pending = nil
    local popupInst = nil
    local warnedOverlay = false
    local lastBuild = {}

    local emoteOn, cosOn = false, false

    local Registry, Inventory, Loadout, PopupService, EmotePopup, EmoteClass, ItemSvc, RigClass, DataRegClass

    local origGetOwned, origOwns, origIsEquipped, origGetFromSlot, origSlotTypeForSlot, origSetEquipped

    local ALL, ALLSET = {}, {}

    local TYPE_NAMES = { "Cosmetic", "Character", "Unusual", "Perk", "CarryAnimation", "Nametag" }
    local ENABLED, KNOWN = {}, {}
    for _, n in ipairs(TYPE_NAMES) do
      ENABLED[n] = true
      KNOWN[n] = true
    end

    local INGAME = { Perk = true, Nametag = true }
    local function emptyByType()
      local t = {}
      for _, n in ipairs(TYPE_NAMES) do
        t[n] = {}
      end
      return t
    end
    local BYTYPE = emptyByType()
    local TYPE_OF = {}

    M.Log = LOG
    M.FakeEmotes = fakeE
    M.FakeCosmetics = fakeC
    M.LastBuild = lastBuild

    local function writable(t)
      local function probe()
        return pcall(function() t.__neo_probe = nil end)
      end
      if probe() then return true end
      if type(setreadonly) == "function" then pcall(setreadonly, t, false) end
      if probe() then return true end
      if type(make_writeable) == "function" then pcall(make_writeable, t) end
      return probe()
    end

    local function patch(label, tbl, key, build)
      local orig = tbl[key]
      if type(orig) ~= "function" then
        log("PARCHE NO APLICADO (no existe la funcion):", label)
        patchResults[#patchResults + 1] = { label = label, ok = false }
        return false
      end
      if not writable(tbl) then
        log("PARCHE NO APLICADO (tabla de solo lectura, falta setreadonly):", label)
        patchResults[#patchResults + 1] = { label = label, ok = false }
        return false
      end

      local okB, built = pcall(build, orig)
      if not okB or type(built) ~= "function" then
        log("PARCHE FALLO al crearse (se omite):", label, tostring(built))
        patchResults[#patchResults + 1] = { label = label, ok = false }
        return false
      end
      local inner, reported = built, false
      local function guarded(...)
        local res = table.pack(pcall(inner, ...))
        if res[1] then return table.unpack(res, 2, res.n) end
        if not reported then
          reported = true
          log("PARCHE FALLO en juego (usa la funcion original):", label, tostring(res[2]))
        end
        return orig(...)
      end
      patches[#patches + 1] = { tbl = tbl, key = key, orig = orig }
      tbl[key] = guarded
      patchResults[#patchResults + 1] = { label = label, ok = true }
      return true
    end

    local function slotIndex(slot) return tonumber(string.match(tostring(slot), "^EmoteSlot_(%d+)$")) end

    local function realSlotId(idx)
      local ok, id = pcall(origGetFromSlot, "EmoteSlot_" .. idx)
      if ok and type(id) == "number" then return id end
      return 0
    end

    local function owns(id)
      local ok, res = pcall(origOwns, id)
      return ok and res == true
    end

    local function pickBase()
      local ok, owned = pcall(origGetOwned, "Emote")
      if not ok or type(owned) ~= "table" then return nil end
      local list = table.clone(owned)
      table.sort(list)
      for _, id in ipairs(list) do
        if not origIsEquipped(id) then return id end
      end
      return nil
    end

    local function getPopup()
      if popupInst and popupInst.Frame then return popupInst end
      if PopupService and type(PopupService.GetPopup) == "function" then
        local ok, p = pcall(PopupService.GetPopup, PopupService, "Emote")
        if ok and p then
          popupInst = p
          return p
        end
      end
      return nil
    end

    local function wheelSlotFrame(popup, idx)
      local wheel = popup.Frame:FindFirstChild(idx <= 6 and "Wheel" or "Wheel2")
      return wheel and wheel:FindFirstChild("Emote" .. ((idx - 1) % 6 + 1))
    end

    local function applyOverlay(popup)
      if not popup or not popup.Frame or type(popup.Emotes) ~= "table" then return end
      for idx, fid in pairs(fakeE) do
        if popup.Emotes[idx] then
          local ok, err = pcall(function()
            local sf = wheelSlotFrame(popup, idx)
            local item = ItemSvc:GetItemFromID(fid)
            ItemSvc:ClearViewport(sf.ViewportFrame)
            ItemSvc:CreateViewport(item, sf.ViewportFrame)
            sf.TextLabel.Text = ItemSvc:GetName(item)
          end)
          if not ok and not warnedOverlay then
            warnedOverlay = true
            log("Aviso: no se pudo dibujar el visual en la rueda ->", tostring(err))
          end
        end
      end
    end

    local function refreshWheel()
      local p = getPopup()
      if not p or type(p.Emotes) ~= "table" then return end
      pcall(origSetEquipped, p, p.Emotes)
      applyOverlay(p)
    end

    local function isLocalEmote(self)
      local char = self.Character
      local lc = LP.Character
      if not char or not lc then return false end
      if char == lc then return true end
      local a, b = char:GetAttribute("Tag"), lc:GetAttribute("Tag")
      return a ~= nil and a == b
    end

    local function resolveFake(self)
      local mod = self.EmoteModule
      local modId = mod and mod:GetAttribute("ID")
      if not modId then return nil end
      if pending and tick() - pending.t < 5 then
        local fid = fakeE[pending.slot]
        if fid and realSlotId(pending.slot) == modId then
          pending = nil
          return fid
        end
      end
      for idx = 1, 12 do
        local fid = fakeE[idx]
        if fid and realSlotId(idx) == modId then return fid end
      end
      return nil
    end

    local function swapTo(fid)
      if type(firesignal) ~= "function" then
        log("Tu ejecutor no tiene firesignal: no se puede cambiar el emote local")
        return
      end
      local char = LP.Character
      local tag = char and char:GetAttribute("Tag")
      if not tag then
        log("No se encontro el Tag del personaje; no se cambia el emote")
        return
      end
      local ok, err = pcall(function()
        local tagBuf = buffer.create(2)
        buffer.writeu16(tagBuf, 0, tag)
        firesignal(getgenv().NeoEventsProxy.UpdateCharacterDataRegistry.OnClientEvent, {
          buffer.fromstring("\24\1"),
          fid,
          tagBuf,
        })
      end)
      if not ok then log("Fallo el cambio local de emote ->", tostring(err)) end
    end

    local function itemSlotType(id)
      local okI, st = pcall(function() return Inventory.GetItemSlotType and Inventory.GetItemSlotType(id) end)
      if okI and type(st) == "string" then return st end
      local okC, cfg = pcall(Registry.GetConfig, id)
      if okC and type(cfg) == "table" and type(cfg.EquipInfo) == "table" and type(cfg.EquipInfo.SlotType) == "string" then
        return cfg.EquipInfo.SlotType
      end
      local okO, st2 = pcall(Inventory.GetSlotType, id)
      if okO and type(st2) == "string" then return st2 end
      return nil
    end

    local function slotType(slot)
      if type(slot) ~= "string" or type(origSlotTypeForSlot) ~= "function" then return nil end
      local ok, st = pcall(origSlotTypeForSlot, slot)
      if ok and KNOWN[st] then return st end
      return nil
    end

    local function collectEmoteIds()
      local raw, seen = {}, {}
      local items = RS:FindFirstChild("Items")
      local walked = 0
      local function walk(parent)
        for _, child in ipairs(parent:GetChildren()) do
          walked = walked + 1
          if walked % 500 == 0 then
            if getgenv().NeoLazyWait then
              getgenv().NeoLazyWait(0.03)
            else
              task.wait(0.1)
            end
          end
          if child:IsA("Folder") then
            if child.Name == "Emotes" then
              for _, e in ipairs(child:GetChildren()) do
                if e:IsA("ModuleScript") then
                  local id = e:GetAttribute("ID")
                  if type(id) == "number" and not seen[id] then
                    seen[id] = true
                    raw[#raw + 1] = id
                  end
                end
              end
            else
              walk(child)
            end
          end
        end
      end
      if items then walk(items) end

      local filtered = {}
      for fi, id in ipairs(raw) do
        if fi % 500 == 0 then
          if getgenv().NeoLazyWait then
            getgenv().NeoLazyWait(0.03)
          else
            task.wait(0.1)
          end
        end
        local st = itemSlotType(id)
        local okReg, entry = pcall(Registry.GetById, id)
        if st == "Emote" and okReg and entry and entry.Module then filtered[#filtered + 1] = id end
      end
      if #filtered == 0 and #raw > 0 then
        log("Aviso: el filtro por slot 'Emote' dejo 0; se usa la lista sin filtrar (", #raw, ")")
        filtered = raw
      end
      table.sort(filtered)
      return filtered, #raw
    end

    local function collectCosmetics()
      local okAll, all = pcall(Registry.GetAll)
      if not okAll or type(all) ~= "table" then return nil end
      local bytype = emptyByType()
      local typeOf = {}
      local n = 0
      for id in pairs(all) do
        n = n + 1
        if n % 500 == 0 then
          if getgenv().NeoLazyWait then
            getgenv().NeoLazyWait(0.03)
          else
            task.wait(0.1)
          end
        end
        if type(id) == "number" then
          local st = itemSlotType(id)
          local ok = st ~= nil
          if
            ok
            and type(st) == "string"
            and st ~= "Emote"
            and st ~= "Consumable"
            and st ~= "None"
            and not KNOWN[st]
          then

            KNOWN[st] = true
            ENABLED[st] = true
            TYPE_NAMES[#TYPE_NAMES + 1] = st
            log("Tipo nuevo descubierto:", st)
          end
          if ok and KNOWN[st] then
            local list = bytype[st]
            if not list then
              list = {}
              bytype[st] = list
            end
            list[#list + 1] = id
            typeOf[id] = st
          end
        end
      end
      for _, list in pairs(bytype) do
        table.sort(list)
      end
      return bytype, typeOf, n
    end

    local function substitutePerks(value)
      if type(value) ~= "table" or not (INGAME.Perk and ENABLED.Perk) then return value end
      local removed, any = {}, false
      for slot in pairs(fakeC) do
        if slotType(slot) == "Perk" then
          any = true
          local okR, rid = pcall(origGetFromSlot, slot)
          if okR and type(rid) == "number" and rid ~= 0 then removed[rid] = true end
        end
      end
      if not any then return value end
      local out, seen = {}, {}
      for _, id in ipairs(value) do
        if not removed[id] then
          out[#out + 1] = id
          seen[id] = true
        end
      end
      for slot, fid in pairs(fakeC) do
        if slotType(slot) == "Perk" and not seen[fid] then
          out[#out + 1] = fid
          seen[fid] = true
        end
      end
      return out
    end

    local function substituteNametag(value)
      local fid = fakeC["NametagSlot"]
      if type(fid) == "number" and INGAME.Nametag and ENABLED.Nametag then return fid end
      return value
    end

    local SMART = true
    local smartApplied = {}
    local SMART_POS = {
      "^Owns",
      "^IsOwned",
      "^HasOwned",
      "^HasItem",
      "^HasSkin",
      "^HasVariant",
      "^HasTool",
      "^HasCosmetic",
      "^HasAccess",
      "^IsUnlocked",
      "^CanEquip",
      "^CanUse",
      "^CanAccess",
      "^IsAvailable",
      "^IsEntitled",
      "^IsPurchased",
      "^HasPurchased",
      "^CanSelect",
    }
    local SMART_NEG = {
      "^IsLocked",
      "^IsRestricted",
      "^IsPremiumOnly",
      "^RequiresPurchase",
      "^NeedsPurchase",
      "^IsSoldOut",
      "^IsOutOfStock",
      "^IsExpired",
      "^IsHidden",
    }

    local SMART_SKIP = { Owns = true, IsEquipped = true, GetSlotType = true }

    local function smartMatch(name, list)
      for _, p in ipairs(list) do
        if string.find(name, p) then return true end
      end
      return false
    end
    local function alreadyPatched(tbl, key)
      for _, p in ipairs(patches) do
        if p.tbl == tbl and p.key == key then return true end
      end
      return false
    end
    local function smartPatches()
      table.clear(smartApplied)
      if not SMART then return end
      local targets = { { "Inventory", Inventory }, { "Loadout", Loadout } }
      local function add(label, ...)
        local inst = findPath(...)
        if inst and inst:IsA("ModuleScript") then
          local ok, m = pcall(require, inst)
          if ok and type(m) == "table" then targets[#targets + 1] = { label, m } end
        end
      end
      local base = { "Client", "Services", "UserData" }
      local function sub(...)
        local t = { table.unpack(base) }
        for _, n in ipairs({ ... }) do
          t[#t + 1] = n
        end
        return t
      end
      add("Inventory.Store", table.unpack(sub("Inventory", "Store")))
      add("Inventory.ItemModifiers", table.unpack(sub("Inventory", "ItemModifiers")))
      add("Inventory.ItemProgression", table.unpack(sub("Inventory", "ItemProgression")))
      add("Shops", table.unpack(sub("Shops")))
      for _, n in ipairs({ "Shop", "Storefront", "Stock", "Ownership" }) do
        add("Shops." .. n, table.unpack(sub("Shops", n)))
      end
      local count = 0
      for _, t in ipairs(targets) do
        local label, mod = t[1], t[2]
        local keys = {}
        for k, v in pairs(mod) do
          if type(k) == "string" and type(v) == "function" then keys[#keys + 1] = k end
        end
        table.sort(keys)
        for ki, k in ipairs(keys) do
          if ki % 500 == 0 then
            if getgenv().NeoLazyWait then
              getgenv().NeoLazyWait(0.03)
            else
              task.wait(0.1)
            end
          end
          if not SMART_SKIP[k] and not alreadyPatched(mod, k) then
            local forced = nil
            if smartMatch(k, SMART_POS) then
              forced = true
            elseif smartMatch(k, SMART_NEG) then
              forced = false
            end
            if forced ~= nil then
              local ok = patch("smart:" .. label .. "." .. k, mod, k, function()
                return function() return forced end
              end)
              if ok then
                count = count + 1
                smartApplied[#smartApplied + 1] = label .. "." .. k .. " -> " .. tostring(forced)
              end
            end
          end
        end
      end
      log("smart patches applied:", count)
    end

    local function applyPatches()

      local BOTH = { { "Loadout", Loadout }, { "Inventory", Inventory } }
      local function patchEach(builder, tables, keys)
        for _, t in ipairs(tables) do
          for _, key in ipairs(keys) do
            if type(t[2][key]) == "function" then patch(t[1] .. "." .. key, t[2], key, builder) end
          end
        end
      end

      patch("useInventory.GetOwnedBySlotType", Inventory, "GetOwnedBySlotType", function(orig)
        return function(st, ...)
          local list = orig(st, ...)
          if type(list) ~= "table" then return list end
          local extra
          if st == "Emote" then
            if not emoteOn then return list end
            extra = ALL
          elseif cosOn and ENABLED[st] then
            extra = BYTYPE[st]
          else
            return list
          end
          local have = {}
          for _, id in ipairs(list) do
            have[id] = true
          end
          local out = table.clone(list)
          for _, id in ipairs(extra) do
            if not have[id] then out[#out + 1] = id end
          end
          return out
        end
      end)

      local OWN_NAMES = { Owns = true, IsOwned = true, HasItem = true, Owned = true, CheckOwned = true, OwnsItem = true }
      for label, names in pairs({
        ["Inventory.Store"] = { "Client", "Services", "UserData", "Inventory", "Store" },
        ["Shops.Ownership"] = { "Client", "Services", "UserData", "Shops", "Ownership" },
        ["Shops.Shop"] = { "Client", "Services", "UserData", "Shops", "Shop" },
      }) do
        local inst = findPath(table.unpack(names))
        if inst and inst:IsA("ModuleScript") then
          local okm, mod = pcall(require, inst)
          if okm and type(mod) == "table" then
            for fname in pairs(OWN_NAMES) do
              if type(mod[fname]) == "function" then
                patch(label .. "." .. fname, mod, fname, function(orig)
                  return function(a, b, ...)
                    local r1, r2 = orig(a, b, ...)
                    if cosOn and not r1 then
                      local id = type(a) == "number" and a or (type(b) == "number" and b or nil)
                      if id and TYPE_OF[id] and ENABLED[TYPE_OF[id]] then return true end
                    end
                    return r1, r2
                  end
                end)
              end
            end
          end
        end
      end

      local function ownsBuilder(orig)
        return function(a, ...)
          local r = orig(a, ...)
          if r then return r end
          if type(a) == "number" then
            if emoteOn and ALLSET[a] then return true end
            if cosOn and TYPE_OF[a] and ENABLED[TYPE_OF[a]] then return true end
          end
          return r
        end
      end
      patchEach(ownsBuilder, { { "Inventory", Inventory } }, { "Owns", "IsUnlocked" })

      local function slotAvailBuilder(orig)
        return function(slot, ...)
          local r = orig(slot, ...)
          if r then return r end
          if (emoteOn or cosOn) and type(slot) == "string" then
            local okT, t = pcall(origSlotTypeForSlot, slot)
            if okT and t ~= nil then return true end
          end
          return r
        end
      end
      patchEach(slotAvailBuilder, BOTH, { "IsSlotAvailable" })
      do
        local pkgInst = findPath("Shared", "Marketplace", "UserOwnsPackage")
        if pkgInst and pkgInst:IsA("ModuleScript") then
          local okp, pkg = pcall(require, pkgInst)
          if okp and type(pkg) == "table" then
            local OPEN_PKG = { MoreEmotes = true, Boombox = true }
            for _, fname in ipairs({ "Peek", "Owns" }) do
              if type(pkg[fname]) == "function" then
                patch("UserOwnsPackage." .. fname, pkg, fname, function(orig)
                  return function(plr, name, ...)
                    if (emoteOn or cosOn) and OPEN_PKG[name] then return true end
                    return orig(plr, name, ...)
                  end
                end)
              end
            end
            if type(pkg.IsSlotUnlocked) == "function" then
              patch("UserOwnsPackage.IsSlotUnlocked", pkg, "IsSlotUnlocked", function(orig)
                return function(plr, slot, ...)
                  if emoteOn or cosOn then return true end
                  return orig(plr, slot, ...)
                end
              end)
            end
          end
        end
      end

      local function equipBuilder(orig)
        return function(slot, id, ...)
          local idx = emoteOn and slotIndex(slot) or nil
          if idx then
            if type(id) == "number" and id ~= 0 then
              if ALLSET[id] and not owns(id) then
                if realSlotId(idx) == 0 then
                  local base = pickBase()
                  if not base then
                    log("No tienes ningun emote real para usar de base en el slot", idx)
                    return
                  end
                  log("Slot", idx, "vacio: se equipa el emote real base", base)
                  orig(slot, base)
                end
                fakeE[idx] = id
                log("Slot", idx, "-> emote visual", id)
                refreshWheel()
                return
              end
              local had = fakeE[idx] ~= nil
              fakeE[idx] = nil
              local r = orig(slot, id, ...)
              if had then refreshWheel() end
              return r
            end
            if id == nil or id == 0 then fakeE[idx] = nil end
            return orig(slot, id, ...)
          end

          local st = cosOn and slotType(slot) or nil
          if st and ENABLED[st] then
            if type(id) == "number" and id ~= 0 then
              if TYPE_OF[id] == st and not owns(id) then
                fakeC[slot] = id
                log("Slot", slot, "-> visual", id)
                return
              end
              fakeC[slot] = nil
              return orig(slot, id, ...)
            end
            if (id == nil or id == 0) and fakeC[slot] ~= nil then
              fakeC[slot] = nil
              log("Slot", slot, "-> visual quitado")
              return
            end
          end
          return orig(slot, id, ...)
        end
      end
      patchEach(equipBuilder, BOTH, { "Equip", "TryEquip" })

      local function unequipBuilder(orig)
        return function(slot, ...)
          if cosOn and fakeC[slot] ~= nil then
            fakeC[slot] = nil
            log("Slot", slot, "-> visual quitado")
            return
          end
          local idx = emoteOn and slotIndex(slot) or nil
          local had = idx and fakeE[idx] ~= nil
          if idx then fakeE[idx] = nil end
          local r = orig(slot, ...)
          if had then refreshWheel() end
          return r
        end
      end
      patchEach(unequipBuilder, BOTH, { "Unequip", "TryUnequip" })

      local function swapBuilder(orig)
        return function(a, b, ...)
          local function isFake(slot)
            local idx = emoteOn and slotIndex(slot) or nil
            if idx and fakeE[idx] then return true end
            return cosOn and fakeC[slot] ~= nil
          end
          if not (isFake(a) or isFake(b)) then return orig(a, b, ...) end
          local ia = Inventory.GetEquipped(a)
          local ib = Inventory.GetEquipped(b)
          local function put(slot, id)
            if id == nil then
              Inventory.Unequip(slot)
            else
              Inventory.Equip(slot, id)
            end
          end
          put(b, ia)
          put(a, ib)
        end
      end
      patchEach(swapBuilder, BOTH, { "Swap" })

      local function getEquippedBuilder(orig)
        return function(a, ...)
          local real = orig(a, ...)
          if type(a) == "string" then
            local idx = emoteOn and slotIndex(a) or nil
            if idx and fakeE[idx] then return fakeE[idx] end
            if cosOn and fakeC[a] ~= nil then return fakeC[a] end
            return real
          end
          if type(real) ~= "table" or (next(fakeE) == nil and next(fakeC) == nil) then return real end
          local out = table.clone(real)
          for idx, fid in pairs(fakeE) do
            local name = "EmoteSlot_" .. idx
            if out[name] then out[name] = fid end
          end
          for slot, fid in pairs(fakeC) do
            out[slot] = fid
          end
          return table.freeze(out)
        end
      end
      patchEach(getEquippedBuilder, BOTH, { "GetEquipped" })

      local function getAllBuilder(orig)
        return function(...)
          local real = orig(...)
          if type(real) ~= "table" or (next(fakeE) == nil and next(fakeC) == nil) then return real end
          local out = table.clone(real)
          for idx, fid in pairs(fakeE) do
            out["EmoteSlot_" .. idx] = fid
          end
          for slot, fid in pairs(fakeC) do
            out[slot] = fid
          end
          return out
        end
      end
      patchEach(getAllBuilder, { { "Loadout", Loadout } }, { "GetAll" })
      patchEach(getAllBuilder, { { "Inventory", Inventory } }, { "GetLoadout" })

      local function isEquippedBuilder(orig)
        return function(id)
          local eq, s = orig(id)
          if eq then return eq, s end
          for idx, fid in pairs(fakeE) do
            if fid == id then return true, "EmoteSlot_" .. idx end
          end
          for slot, fid in pairs(fakeC) do
            if fid == id then return true, slot end
          end
          return false, nil
        end
      end
      patchEach(isEquippedBuilder, BOTH, { "IsEquipped" })

      if emoteOn then

        patch("EmotePopup.SetEquipped", EmotePopup, "SetEquipped", function(orig)
          return function(self, list, ...)
            local r = orig(self, list, ...)
            popupInst = self
            applyOverlay(self)
            return r
          end
        end)

        patch("EmotePopup.Show", EmotePopup, "Show", function(orig)
          return function(self, ...)
            local r = orig(self, ...)
            popupInst = self
            applyOverlay(self)
            return r
          end
        end)

        patch("EmotePopup.KeyActivated", EmotePopup, "KeyActivated", function(orig)
          return function(self, slot, ...)
            if type(slot) == "number" then pending = { slot = slot, t = tick() } end
            return orig(self, slot, ...)
          end
        end)

        patch("Emote.Activate", EmoteClass, "Activate", function(orig)
          return function(self, preview, p3)
            local fid = nil
            if not preview then
              pcall(function()
                if isLocalEmote(self) then fid = resolveFake(self) end
              end)
            end
            if fid then task.defer(swapTo, fid) end
            return orig(self, preview, p3)
          end
        end)
      end

      if cosOn then

        if RigClass then
          patch("Rig.BuildRig (partida)", RigClass, "BuildRig", function(orig)
            return function(self, ...)
              if
                not self.Built
                and type(self.Cosmetics) == "table"
                and self.RigTerm
                and self.Actions
                and self.ToolSkins
                and self.Boombox
                and next(fakeC) ~= nil
              then
                local isLocal = false
                pcall(function() isLocal = self.Parent ~= nil and self.Parent.Local == true end)
                if isLocal then
                  local ok, err = pcall(function()
                    local real = self.Cosmetics
                    local removed = {}
                    for slot in pairs(fakeC) do
                      local okR, rid = pcall(origGetFromSlot, slot)
                      if okR and type(rid) == "number" and rid ~= 0 then removed[rid] = true end
                    end
                    local out, seen = {}, {}
                    for _, id in ipairs(real) do
                      if not removed[id] then
                        out[#out + 1] = id
                        seen[id] = true
                      end
                    end
                    for _, fid in pairs(fakeC) do
                      if not seen[fid] then
                        out[#out + 1] = fid
                        seen[fid] = true
                      end
                    end
                    table.clear(lastBuild)
                    lastBuild.Real = table.clone(real)
                    lastBuild.Fake = table.clone(fakeC)
                    lastBuild.Final = table.clone(out)
                    self.Cosmetics = out
                    log(
                      "BuildRig local: real = {" .. table.concat(real, ",") .. "}",
                      "| final = {" .. table.concat(out, ",") .. "}"
                    )
                  end)
                  if not ok then log("Fallo al cambiar Cosmetics en BuildRig ->", tostring(err)) end
                end
              end
              return orig(self, ...)
            end
          end)
        else
          log("PARCHE NO APLICADO (no se pudo cargar Objects.Game.Character.Rig): cosmeticos en partida no funcionan")
          patchResults[#patchResults + 1] = { label = "Rig.BuildRig (partida)", ok = false }
        end

        if DataRegClass then
          patch("DataRegistry.SetTerm (ventajas/etiqueta)", DataRegClass, "SetTerm", function(orig)
            return function(self, term, value, ...)
              if (term == "Perks" or term == "Nametag") and next(fakeC) ~= nil then
                local ok, res = pcall(function()
                  if self.Parent == nil or self.Parent.Local ~= true then return value end
                  if term == "Perks" then return substitutePerks(value) end
                  return substituteNametag(value)
                end)
                if ok and res ~= nil and res ~= value then
                  log(
                    "En partida:",
                    term,
                    "->",
                    type(res) == "table" and ("{" .. table.concat(res, ",") .. "}") or tostring(res)
                  )
                  value = res
                end
              end
              return orig(self, term, value, ...)
            end
          end)
        else
          log(
            "PARCHE NO APLICADO (no se pudo cargar Objects.Game.Character.DataRegistry): ventajas/etiqueta en partida no funcionan"
          )
          patchResults[#patchResults + 1] = { label = "DataRegistry.SetTerm (ventajas/etiqueta)", ok = false }
        end
      end
    end

    function M.Disable()
      gen = gen + 1
      if not active then return end
      for i = #patches, 1, -1 do
        local p = patches[i]
        pcall(function() p.tbl[p.key] = p.orig end)
      end
      patches = {}
      table.clear(fakeE)
      table.clear(fakeC)
      table.clear(lastBuild)
      pending = nil
      emoteOn, cosOn = false, false
      active = false
      refreshWheel()
      log("Descargado: todo restaurado")
    end

    local function enableImpl(myGen)

      for _, name in ipairs({ "Neo_CosmeticTest", "Neo_EmoteTest" }) do
        local ok, t = pcall(function() return GENV[name] end)
        if ok and type(t) == "table" and type(t.Unload) == "function" then
          pcall(t.Unload)
          log("Se descargo el script de prueba suelto:", name)
        end
      end

      Registry = req("Items.Registry", "Items", "Registry")
      Inventory = reqAny("Inventory", {
        { "Client", "Services", "UserData", "Inventory" },
        { "Shared", "UserData", "ClientHooks", "useInventory" },
      }, { "GetOwnedBySlotType", "Owns", "GetSlotType" })
      Loadout = reqAny("Loadout", {
        { "Client", "Services", "UserData", "Inventory", "Loadout" },
        { "Shared", "UserData", "ClientHooks", "useLoadout" },
      }, { "IsEquipped", "GetEquipped" })
      probe("Inventory", Inventory, { "GetSlotType", "GetOwnedBySlotType", "Owns" })
      probe("Loadout", Loadout, { "Equip", "Unequip", "GetEquipped", "IsEquipped", "GetAll", "GetSlotType" })
      if not (Registry and Inventory and Loadout) then
        log("ABORTADO: falta al menos un modulo necesario. No se aplico ningun parche.")
        return
      end
      RigClass = req("Objects.Game.Character.Rig", "Objects", "Game", "Character", "Rig")
      DataRegClass = req("Objects.Game.Character.DataRegistry", "Objects", "Game", "Character", "DataRegistry")
      PopupService = req("PopupService", "Services", "UI", "PopupService")
      EmotePopup = req("PopupService.Types.Emote", "Services", "UI", "PopupService", "Types", "Emote")
      EmoteClass = req("Objects.Items.Emote", "Objects", "Items", "Emote")
      ItemSvc = req("ClientItemService", "Services", "Items", "ClientItemService")
      local emoteMods = (EmotePopup and EmoteClass and ItemSvc) and true or false
      if not emoteMods then
        log("Aviso: faltan modulos de emotes; Unlock All se aplica solo a cosmeticos/personajes/auras")
      end

      local newAll, newAllSet, rawCount = {}, {}, 0
      if emoteMods then
        newAll, rawCount = collectEmoteIds()
        for _, id in ipairs(newAll) do
          newAllSet[id] = true
        end
        log("Emotes encontrados:", rawCount, "| validos:", #newAll)
      end

      local newBy, newTypeOf, regCount = collectCosmetics()
      if myGen ~= gen then
        return
      end
      if active then return end
      if not newBy then
        log("Aviso: Registry.GetAll no devolvio una tabla; cosmeticos/personajes/auras desactivados")
        newBy = emptyByType()
        newTypeOf = {}
        regCount = 0
      end
      local cosTotal = 0
      local counts = {}
      for _, n in ipairs(TYPE_NAMES) do
        local lst = newBy[n] or {}
        newBy[n] = lst
        cosTotal = cosTotal + #lst
        counts[#counts + 1] = n .. ": " .. #lst
      end
      log("Items en Registry:", regCount, "|", table.concat(counts, " | "))

      if #newAll == 0 and cosTotal == 0 then
        log("ABORTADO: no se encontro ningun emote ni cosmetico. No se aplico ningun parche.")
        return
      end

      ALL, ALLSET = newAll, newAllSet
      BYTYPE, TYPE_OF = newBy, newTypeOf
      emoteOn = emoteMods and #newAll > 0
      cosOn = cosTotal > 0
      patches, patchResults = {}, {}
      table.clear(fakeE)
      table.clear(fakeC)
      pending = nil
      popupInst = nil
      warnedOverlay = false

      origGetOwned = Inventory.GetOwnedBySlotType
      origOwns = Inventory.Owns
      origIsEquipped = Loadout.IsEquipped

      origGetFromSlot = Loadout.GetEquippedFromSlot or Loadout.GetEquipped
      origSlotTypeForSlot = Loadout.GetSlotTypeForSlot or Loadout.GetSlotType
      origSetEquipped = EmotePopup and EmotePopup.SetEquipped or nil

      applyPatches()
      pcall(smartPatches)
      active = true

      local okCount = 0
      for _, r in ipairs(patchResults) do
        if r.ok then okCount = okCount + 1 end
      end
      log("Listo:", okCount .. "/" .. #patchResults, "parches aplicados")
      if okCount < #patchResults then log("Algun parche fallo: ejecuta getgenv().Neo_UnlockAll.Status() y revisa cual") end
      pcall(
        function()
          StarterGui:SetCore("SendNotification", {
            Title = "Unlock All",
            Text = okCount .. "/" .. #patchResults .. " parches aplicados",
            Duration = 5,
          })
        end
      )

    end

    function M.Enable()
      if active then return end
      gen = gen + 1
      local myGen = gen
      task.spawn(function()
        local ok, err = pcall(enableImpl, myGen)
        if not ok then log("FALLO Enable ->", tostring(err)) end
      end)
    end

    function M.Diagnose()
      local out = {}
      local function add(...)
        local t = {}
        for _, v in ipairs({ ... }) do
          t[#t + 1] = tostring(v)
        end
        out[#out + 1] = table.concat(t, " ")
      end
      add("NEO UNLOCK ALL - DIAGNOSTIC", os.date("%Y-%m-%d %H:%M:%S"), "PlaceId", game.PlaceId)
      add("enabled:", tostring(active), "emoteOn:", tostring(emoteOn), "cosOn:", tostring(cosOn))
      add("")
      add("Patches:")
      for _, r in ipairs(patchResults) do
        add("  ", r.ok and "OK  " or "FAIL", r.label)
      end
      add("")
      local function listModule(label, ...)
        local inst = findPath(...)
        if not inst then
          add(label, ": path missing")
          return
        end
        local ok, mod = pcall(require, inst)
        if not ok or type(mod) ~= "table" then
          add(label, ": require failed ->", tostring(mod))
          return
        end
        local fns, other = {}, {}
        for k, v in pairs(mod) do
          if type(v) == "function" then
            fns[#fns + 1] = tostring(k)
          else
            other[#other + 1] = tostring(k) .. ":" .. type(v)
          end
        end
        table.sort(fns)
        table.sort(other)
        add(label, "functions:", table.concat(fns, ", "))
        if #other > 0 then add(label, "fields:", table.concat(other, ", ")) end
      end
      local base = { "Client", "Services", "UserData" }
      listModule("Inventory", "Client", "Services", "UserData", "Inventory")
      listModule("Inventory.Loadout", "Client", "Services", "UserData", "Inventory", "Loadout")
      listModule("Inventory.Store", "Client", "Services", "UserData", "Inventory", "Store")
      listModule("Inventory.ItemModifiers", "Client", "Services", "UserData", "Inventory", "ItemModifiers")
      listModule("Inventory.ItemProgression", "Client", "Services", "UserData", "Inventory", "ItemProgression")
      for _, n in ipairs({ "Shop", "Storefront", "Stock", "Ownership", "Pricing" }) do
        listModule("Shops." .. n, "Client", "Services", "UserData", "Shops", n)
      end
      listModule("Shops", "Client", "Services", "UserData", "Shops")
      for _, n in ipairs({ "Currency", "Progression", "Counters", "Revives", "Settings" }) do
        listModule(n, "Client", "Services", "UserData", n)
      end
      listModule("ClientHooks.useInventory (old)", "Shared", "UserData", "ClientHooks", "useInventory")
      listModule("Registry", "Items", "Registry")
      add("")
      add("Slot types (from Registry):")
      for _, st in ipairs(TYPE_NAMES) do
        add("  ", st, "items:", #(BYTYPE[st] or {}), ENABLED[st] and "(enabled)" or "(off)")
      end
      add("  Emote items:", #ALL)

      pcall(function()
        local all = Registry.GetAll()
        for _, st in ipairs(TYPE_NAMES) do
          local list = BYTYPE[st] or {}
          local samples = {}
          for i = 1, math.min(3, #list) do
            local okE, e = pcall(Registry.GetById, list[i])
            local nm = okE and type(e) == "table" and e.Module and e.Module.Name or "?"
            samples[#samples + 1] = tostring(list[i]) .. "=" .. tostring(nm)
          end
          if #samples > 0 then add("  samples", st, table.concat(samples, " | ")) end
        end
      end)
      add("")
      add("Smart patches (" .. tostring(#smartApplied) .. "):")
      for _, line in ipairs(smartApplied) do
        add("   ", line)
      end
      add("")

      pcall(function()
        local items = RS:FindFirstChild("Items")
        add("Items with Variants (tool skins):")
        if items then
          for _, it in ipairs(items:GetChildren()) do
            local v = it:FindFirstChild("Variants")
            if v then
              local names = {}
              for _, x in ipairs(v:GetChildren()) do
                names[#names + 1] = x.Name
              end
              add("   ", it.Name, "(" .. #names .. "):", table.concat(names, ", "))
            end
          end
        end
      end)
      add("")
      add("Log tail:")
      for i = math.max(1, #LOG - 40), #LOG do
        add("  ", tostring(LOG[i]))
      end
      local text = table.concat(out, "\n")
      pcall(function()
        if makefolder and isfolder and not isfolder("Neo_Dump") then makefolder("Neo_Dump") end
        if writefile then writefile("Neo_Dump/UnlockAll_Diag.txt", text) end
      end)
      pcall(function()
        if setclipboard then setclipboard(text) end
      end)
      print("[Neo-UnlockAll] diagnostic saved to Neo_Dump/UnlockAll_Diag.txt and copied to clipboard")
      return text
    end

    function M.GetLoadoutState()
      local out = { E = {}, C = {} }
      for idx, id in pairs(fakeE) do
        out.E[tostring(idx)] = id
      end
      for slot, id in pairs(fakeC) do
        out.C[slot] = id
      end
      return out
    end
    function M.ApplyLoadoutState(st, replace)
      if not active or type(st) ~= "table" then return false end
      if replace then
        table.clear(fakeE)
        table.clear(fakeC)
      end
      local n = 0
      for idx, id in pairs(st.E or {}) do
        n = n + 1
        pcall(Inventory.Equip, "EmoteSlot_" .. tostring(idx), id)
      end
      for slot, id in pairs(st.C or {}) do
        n = n + 1
        pcall(Inventory.Equip, slot, id)
      end
      pcall(refreshWheel)
      return n
    end

    function M.IsEnabled() return active end

    function M.Status()
      log("---- ESTADO ---- activo:", tostring(active), "| emotes:", tostring(emoteOn), "| cosmeticos:", tostring(cosOn))
      for _, r in ipairs(patchResults) do
        log(r.ok and "OK     " or "FALLO  ", r.label)
      end
      for st in pairs(KNOWN) do
        log("Tipo", st, ENABLED[st] and "activo" or "desactivado", "| items:", #BYTYPE[st])
      end
      local any = false
      for idx = 1, 12 do
        if fakeE[idx] then
          any = true
          log("Emote slot", idx, "real:", realSlotId(idx), "| visual:", fakeE[idx])
        end
      end
      for slot, fid in pairs(fakeC) do
        any = true
        local okReal, real = pcall(Loadout.GetEquippedFromSlot or Loadout.GetEquipped, slot)
        log("Slot", slot, "real:", okReal and real or "?", "| visual:", fid)
      end
      if not any then log("Sin slots visuales activos") end
    end

    function M.SetSmart(state)
      SMART = state and true or false
      log("Smart unlock", SMART and "ON" or "OFF", "(applies the next time Unlock All is enabled)")
    end

    function M.SetType(name, state)
      if not KNOWN[name] then
        log("Tipo desconocido:", tostring(name), "(usa " .. table.concat(TYPE_NAMES, ", ") .. ")")
        return
      end
      ENABLED[name] = state and true or false
      if not ENABLED[name] then
        for slot in pairs(fakeC) do
          if slotType(slot) == name then fakeC[slot] = nil end
        end
      end
      log("Tipo", name, ENABLED[name] and "activado" or "desactivado", "(se aplica la proxima vez que abras el selector)")
    end

    function M.SetInGame(name, state)
      if INGAME[name] == nil then
        log("Solo se puede para Perk o Nametag")
        return
      end
      INGAME[name] = state and true or false
      log(
        "En partida:",
        name,
        INGAME[name] and "activado" or "desactivado",
        "(aplica en la proxima actualizacion del servidor)"
      )
    end

    return M
  end)()
end

do
  local g = (type(getgenv) == "function" and getgenv()) or _G
  if g.Neo_UnlockAll then
    g.YY_UnlockAll = g.Neo_UnlockAll
  end
end
