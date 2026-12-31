--[[
  Starlight - Quest kit
  ----------------------------------------------------------------------
  Shared pieces for quest scripts: run steps in order, wait for a line or
  an event, walk with the mapper, and find items in your inventory by
  name, so the right thing is always handed over (by its number).
--]]

starlight = starlight or {}
starlight.qk = starlight.qk or {}
local K = starlight.qk
local W = starlight.walk

----------------------------------------------------------------------
-- Inventory, from the game data
K.inv = K.inv or {}

local function isInv(d) return d and d.location == "inv" end
function K.onInvList()
  local d = gmcp.Char.Items.List
  if not isInv(d) then return end
  K.inv = {}
  for _, it in ipairs(d.items or {}) do K.inv[tostring(it.id)] = (it.name or ""):lower() end
end
function K.onInvAdd()
  local d = gmcp.Char.Items.Add
  if isInv(d) and d.item then K.inv[tostring(d.item.id)] = (d.item.name or ""):lower() end
end
function K.onInvRemove()
  local d = gmcp.Char.Items.Remove
  if isInv(d) and d.item then K.inv[tostring(d.item.id)] = nil end
end
function K.onInvUpdate()
  local d = gmcp.Char.Items.Update
  if isInv(d) and d.item then K.inv[tostring(d.item.id)] = (d.item.name or ""):lower() end
end

-- First item whose name contains this text (and none of the 'not' words)
function K.find(text, notText)
  for id, name in pairs(K.inv) do
    if name:find(text, 1, true) and not (notText and name:find(notText, 1, true)) then return id end
  end
end

-- How many: a pile like "20 corpses of a ghostly wolf" counts as 20
function K.count(text)
  local n = 0
  for _, name in pairs(K.inv) do
    if name:find(text, 1, true) then n = n + (tonumber(name:match("^(%d+) ")) or 1) end
  end
  return n
end

----------------------------------------------------------------------
-- Running steps (a coroutine, so steps can wait)
function K.run(name, fn)
  if K.co then K.say("Already running " .. (K.name or "a quest") .. " - type <white>qstop<reset> first.") return end
  K.name = name
  -- (no pcall around the steps: Mudlet's Lua can't pause inside one)
  K.co = coroutine.create(function() fn(); return "done" end)
  K.resume()
end

function K.resume(...)
  local co = K.co
  if co and coroutine.status(co) == "suspended" then
    local ok, err = coroutine.resume(co, ...)
    if not ok then
      K.cleanup()
      if err ~= "stopped" then K.say("<red>Error: " .. tostring(err)) end
    end
    if coroutine.status(co) == "dead" and K.co == co then K.co = nil; K.cleanup() end
  end
end

function K.stop()
  if not K.co then return end
  K.stopping = true
  K.resume("stop")
end

function K.cleanup()
  for _, id in ipairs(K.waitTrigs or {}) do killTrigger(id) end
  if K.waitTimer then killTimer(K.waitTimer) end
  if K.waitEvent then killAnonymousEventHandler(K.waitEvent) end
  if K.failEvent then killAnonymousEventHandler(K.failEvent) end
  K.waitTrigs, K.waitTimer, K.waitEvent, K.failEvent, K.stopping = {}, nil, nil, nil, false
end

local function yield()
  local what, a, b = coroutine.yield()
  K.cleanup()
  if what == "stop" or K.stopping then error("stopped", 0) end
  return what, a, b
end

-- Wait for one of these lines (regex). Returns its number, or nil on timeout.
-- (only lines that arrive after the wait starts count: a trigger made while
-- the game's line is being read would otherwise match that same line again)
-- Every game line bumps K.seq (this trigger is made first, so it runs
-- before any wait trigger on the same line).
if K.seqTrig then killTrigger(K.seqTrig) end
K.seq = K.seq or 0
K.seqTrig = tempRegexTrigger("^", function() K.seq = K.seq + 1 end)

function K.wait(patterns, timeout)
  K.waitTrigs = {}
  local mark = K.seq
  for i, p in ipairs(patterns) do
    table.insert(K.waitTrigs, tempRegexTrigger(p, function()
      if K.seq == mark then return end   -- the line we were made on
      K.resume("line", i, matches)
    end))
  end
  K.waitTimer = tempTimer(timeout or 10, function() K.resume("timeout") end)
  local what, i, m = yield()
  if what == "line" then return i, m end
end

function K.sleep(sec)
  K.waitTimer = tempTimer(sec, function() K.resume("timeout") end)
  yield()
end

-- Wait for a Mudlet event (e.g. "bloomwalker.finished"); true if it came
function K.waitFor(event, timeout)
  K.waitEvent = registerAnonymousEventHandler(event, function() K.resume("event") end)
  K.waitTimer = tempTimer(timeout or 60, function() K.resume("timeout") end)
  return (yield()) == "event"
end

-- Wait until your prompt shows balance and equilibrium. If Starlight sent
-- something since the last prompt, that prompt is out of date, so wait for
-- the next one first.
function K.ready(timeout)
  local H = starlight.hunt
  if not (H and H.ready) then return true end
  if K.sentSeq and K.sentSeq == H.promptSeq then
    K.waitFor("starlight prompt", 3)
  end
  local t0 = os.time()
  while not H.ready() do
    if not K.waitFor("starlight prompt", timeout or 15) then return false end
    if os.time() - t0 > (timeout or 15) then return false end
  end
  return true
end

-- Do something that needs balance/equilibrium: wait for them, then send.
-- If the game bounces it ("You must regain ... first") before the next
-- prompt, it goes again the moment you're ready.
function K.act(cmd)
  K.ready()
  local H = starlight.hunt
  K.sentSeq = H and H.promptSeq
  K.lastAct, K.lastActSeq = cmd, K.sentSeq
  send(cmd)
  return true
end
if K.bounceTrig then killTrigger(K.bounceTrig) end
K.bounceTrig = tempRegexTrigger([[^You must regain (?:balance|equilibrium) first\.$]], function()
  local H = starlight.hunt
  if K.lastAct and H and H.promptSeq == K.lastActSeq and starlight.act then
    local cmd = K.lastAct
    K.lastAct = nil
    starlight.act(cmd, true)
  end
end)

-- Ask for your inventory and carry on the moment the list arrives
function K.refreshInv()
  pcall(sendGMCP, "Char.Items.Inv")
  return K.waitFor("gmcp.Char.Items.List", 3)
end

-- Walk to a room with the mapper; true when there
function K.go(room, timeout)
  if W.here() == room then return true end
  mmp.gotoRoom(room)
  local deadline = getEpoch() + (timeout or 120)
  while getEpoch() < deadline do
    K.waitEvent = registerAnonymousEventHandler("gmcp.Room.Info", function() K.resume("room") end)
    K.failEvent = registerAnonymousEventHandler("mmapper failed path", function() K.resume("failed") end)
    K.waitTimer = tempTimer(math.max(deadline - getEpoch(), 1), function() K.resume("timeout") end)
    local what = yield()
    if W.here() == room then return true end
    if what == "failed" then break end
  end
  K.say("<red>Couldn't get to room " .. room .. ".")
  return false
end

function K.say(msg)
  starlight.put("<white>[<violet>" .. (K.name or "quest") .. "<white>]<reset> " .. msg)
end

-- Give an item (found by name) to someone, by its number
function K.give(text, to, notText)
  local id = K.find(text, notText)
  if not id then return false end
  K.act("give " .. id .. " to " .. to)
  return true
end

----------------------------------------------------------------------
for _, id in ipairs(K.handlers or {}) do killAnonymousEventHandler(id) end
if K.alias then killAlias(K.alias) end
K.handlers = {
  registerAnonymousEventHandler("gmcp.Char.Items.List", K.onInvList),
  registerAnonymousEventHandler("gmcp.Char.Items.Add", K.onInvAdd),
  registerAnonymousEventHandler("gmcp.Char.Items.Remove", K.onInvRemove),
  registerAnonymousEventHandler("gmcp.Char.Items.Update", K.onInvUpdate),
}
K.alias = tempAlias([[^qstop$]], function()
  if K.co then K.stop(); K.say("Stopped.") else K.say("No quest running.") end
end)
pcall(sendGMCP, "Char.Items.Inv")
