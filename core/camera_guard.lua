-- ============================================================================
-- [NEO FIX] CAMERA GUARD
-- Roblox's default camera throws "attempt to perform arithmetic (sub) on Vector3 and nil" EVERY frame
-- when CameraSubject is a Humanoid that has no RootPart (rig rebuild, respawn, avatar swap...).
-- This runs right before the camera update and repairs the subject first.
-- ============================================================================
getgenv().NeoAllLoaded = false
-- floating-button tap check: short press, finger released ON the button, no double-trigger
getgenv().NeoTapOK = function(container, input, pressT, lastT)
    local now = os.clock()
    local dur = now - pressT
    if dur > 0.45 or dur < 0.02 then return false end
    if now - lastT < 0.5 then return false end
    local ok = true
    pcall(function()
        local p = input.Position
        local a, sz = container.AbsolutePosition, container.AbsoluteSize
        local inset = game:GetService("GuiService"):GetGuiInset()
        local inX = p.X >= a.X - 30 and p.X <= a.X + sz.X + 30
        local inY = (p.Y >= a.Y - 30 and p.Y <= a.Y + sz.Y + 30)
            or (p.Y + inset.Y >= a.Y - 30 and p.Y + inset.Y <= a.Y + sz.Y + 30)
        ok = inX and inY
    end)
    return ok
end
