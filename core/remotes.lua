-- remote compatibility: the game moved getgenv().NeoEventsProxy.* into ReplicatedStorage.Remotes.<Group>.*
-- NeoRemote finds a remote by name in Remotes (new) or Events (old); NeoEventsProxy keeps the old code style working.
getgenv().NeoRemoteCache = {}
getgenv().NeoRemote = function(name)
    local c = getgenv().NeoRemoteCache[name]
    if c and c.Parent then return c end
    local RSv = game:GetService("ReplicatedStorage")
    for _, rootName in ipairs({ "Remotes", "Events" }) do
        local root = RSv:FindFirstChild(rootName)
        if root then
            local r = root:FindFirstChild(name, true)
            if r then
                getgenv().NeoRemoteCache[name] = r
                return r
            end
        end
    end
    return nil
end
getgenv().NeoRemoteWait = function(name, timeout)
    local t0 = os.clock()
    repeat
        local r = getgenv().NeoRemote(name)
        if r then return r end
        task.wait(0.25)
    until os.clock() - t0 >= (timeout or 10)
    return nil
end
getgenv().NeoEventsProxy = setmetatable({}, {
    __index = function(_, k)
        if k == "FindFirstChild" then return function(_, n) return getgenv().NeoRemote(n) end end
        if k == "WaitForChild" then return function(_, n, to) return getgenv().NeoRemoteWait(n, to) end end
        return getgenv().NeoRemote(k)
    end
})
getgenv().NeoLoadReport = function()
    local L = getgenv().NeoLoadLog or {}
    table.sort(L, function(a, b) return a.work > b.work end)
    local parts = {}
    for i = 1, math.min(5, #L) do
        parts[#parts + 1] = string.format("line %s = %.2fs", tostring(L[i].line), L[i].work)
    end
    warn("[Neo load] slowest blocks: " .. (#parts > 0 and table.concat(parts, " | ") or "none"))
end
-- chunked iterator: hands out items 500 at a time and rests (calm-frame wait) between batches
getgenv().NeoIter = function(list, batch)
    batch = batch or 500
    local i = 0
    return function()
        i = i + 1
        local v = list[i]
        if v == nil then return nil end
        if i % batch == 0 then
            if getgenv().NeoLazyWait then getgenv().NeoLazyWait(0.03) else task.wait(0.1) end
        end
        return i, v
    end
end
do
    local _camHeld = false
    pcall(function() RunService:UnbindFromRenderStep("NeoCamGuard") end)
    RunService:BindToRenderStep("NeoCamGuard", Enum.RenderPriority.First.Value, function()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local sub = cam.CameraSubject
        local bad = false
        if sub ~= nil and sub:IsA("Humanoid") then
            bad = (sub.Parent == nil) or (sub.RootPart == nil)
        end
        if not bad then
            if _camHeld then
                _camHeld = false
                pcall(function() cam.CameraType = Enum.CameraType.Custom end)
            end
            return
        end
        local char = LP and LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Parent and hum.RootPart then
            pcall(function() cam.CameraSubject = hum end)
            return
        end
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            pcall(function() cam.CameraSubject = hrp end)
            return
        end
        -- nothing valid yet: park the camera for a moment so the default module has nothing to crash on
        if not _camHeld then
            _camHeld = true
            pcall(function() cam.CameraType = Enum.CameraType.Scriptable end)
        end
    end)
end
