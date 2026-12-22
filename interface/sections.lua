-- agent Neo studio | Clean up code: interface/sections.lua
do
  local G = getgenv()
  if G.NeoCompact == nil then G.NeoCompact = true end
  local regs = {}
  G.NeoSections = regs
  local sweepToken = 0
  local function sweep()
    if not G.NeoCompact then return end
    for _, e in ipairs(regs) do
      if not e.first and not e.swept then
        e.swept = true
        if type(e.close) == "function" then pcall(e.close, e.sec) end
      end
    end
  end
  local function scheduleSweep()
    sweepToken = sweepToken + 1
    local mine = sweepToken
    task.delay(3, function()
      if mine == sweepToken then sweep() end
    end)
  end
  local function wrapTab(t)
    if type(t) ~= "table" or type(t.Section) ~= "function" then return t end
    local origSection = t.Section
    local count = 0
    t.Section = function(self, cfg)
      local sec = origSection(self, cfg)
      count = count + 1
      if type(sec) == "table" then
        regs[#regs + 1] = { sec = sec, first = (count == 1), open = sec.Open, close = sec.Close, swept = false }
        scheduleSweep()
      end
      return sec
    end
    return t
  end
  pcall(function()
    local origTab = Window.Tab
    if type(origTab) == "function" then Window.Tab = function(self, cfg) return wrapTab(origTab(self, cfg)) end end
  end)

  G.NeoSetCompact = function(on)
    G.NeoCompact = on and true or false
    for _, e in ipairs(regs) do
      if not e.first then
        e.swept = true
        pcall(function()
          if on then
            if e.close then e.close(e.sec) end
          else
            if e.open then e.open(e.sec) end
          end
        end)
      end
    end
  end
end
