--[[
  Starlight - Walk helpers (used by Gather and Planes)
  ----------------------------------------------------------------------
  One step at a time, so nothing is sent faster than the game allows.
  "Now now, don't be so hasty!" makes it wait a moment and retake the step.
  A step never goes out while you're off balance or equilibrium (say
  you've just killed a rockeater mid-gather): it waits, and goes the
  moment your prompt shows both back. A step that doesn't move you
  (bumping into a wandering cow, and so on) is retaken the same way.
--]]

starlight = starlight or {}
starlight.walk = starlight.walk or {}
local W = starlight.walk

function W.here()
  return tonumber(gmcp.Room and gmcp.Room.Info and gmcp.Room.Info.num)
end

function W.roomName()
  return (gmcp.Room and gmcp.Room.Info and gmcp.Room.Info.name or ""):gsub("%.$", "")
end

-- Balance and equilibrium, read from your prompt (the same as the queue)
local function ready()
  local H = starlight.hunt
  if H and H.ready then return H.ready() end
  return true
end

-- Send the waiting step now if you can; otherwise it goes on the next
-- prompt that shows balance and equilibrium back
local function go(p)
  if W.pending ~= p or W.here() ~= p.room then return end
  if not ready() then p.waiting = true; return end
  p.waiting = false
  W.last, W.at = p.dir, getEpoch()
  send(p.dir)
  W.watch()
end

function W.step(dir)
  if not (W.pending and W.pending.dir == dir and W.pending.room == W.here()) then
    W.pending = { dir = dir, room = W.here(), tries = 0 }
  end
  go(W.pending)
end

-- Retake the step if we're still in the same room (up to 4 times)
function W.retry(delay)
  local p = W.pending
  if not p then return end
  p.tries = p.tries + 1
  if p.tries > 4 then W.pending = nil return end
  if W.retryTimer then killTimer(W.retryTimer); W.retryTimer = nil end
  if delay and delay > 0 then
    -- only for the game's own "don't be so hasty" pause
    W.retryTimer = tempTimer(delay, function() W.retryTimer = nil; go(p) end)
  else
    go(p)
  end
end

if W.promptEvent then killAnonymousEventHandler(W.promptEvent) end
W.promptEvent = registerAnonymousEventHandler("starlight prompt", function()
  local p = W.pending
  if p and p.waiting then go(p) end
end)

-- Forget the step (when a run is stopped)
function W.cancel()
  W.pending = nil
  if W.retryTimer then killTimer(W.retryTimer); W.retryTimer = nil end
  if W.watchTimer then killTimer(W.watchTimer); W.watchTimer = nil end
end

-- If nothing happens for a while after a step, try it again
function W.watch()
  if W.watchTimer then killTimer(W.watchTimer) end
  local p = W.pending
  W.watchTimer = tempTimer(5, function()
    W.watchTimer = nil
    if W.pending == p and p and W.here() == p.room then W.retry(0) end
  end)
end

-- First step of the mapper's path to a room (nil if there's no path)
function W.firstStep(target)
  local here = W.here()
  if not here or not target then return nil end
  if here == tonumber(target) then return nil end
  local ok = getPath(here, tonumber(target))
  if ok and speedWalkDir and speedWalkDir[1] then return speedWalkDir[1] end
  return nil
end

function W.pathLength(target)
  local here = W.here()
  if not here then return nil end
  if here == tonumber(target) then return 0 end
  local ok, cost = getPath(here, tonumber(target))
  if ok then return cost or #(speedWalkDir or {}) end
end

-- Is Bloom busy fighting in this room?
function W.fighting()
  return bl and bl.active and bl.room and bl.room.targets and #bl.room.targets > 0
end

for _, id in ipairs(W.trigs or {}) do killTrigger(id) end
if W.roomEvent then killAnonymousEventHandler(W.roomEvent) end
W.roomEvent = registerAnonymousEventHandler("gmcp.Room.Info", function()
  if W.pending and W.here() ~= W.pending.room then
    W.pending = nil
    if W.watchTimer then killTimer(W.watchTimer); W.watchTimer = nil end
  end
end)
-- lines that mean the step didn't happen. The step goes again on the next
-- prompt that shows balance and equilibrium: never straight away, because
-- the prompt before this line may still say "ex" when you've just lost
-- balance (bumping into a sheep costs balance too)
W.trigs = {}
local function bounced(counts)
  local p = W.pending
  if not p or getEpoch() - (W.at or 0) >= 3 then return end
  if counts then
    p.tries = p.tries + 1
    if p.tries > 20 then W.pending = nil return end
  end
  p.waiting = true
  W.watch()
end
table.insert(W.trigs, tempRegexTrigger([[^You must regain (?:balance|equilibrium) first\.$]], function() bounced(false) end))
for _, pat in ipairs({
  [[^You bump into .+\.$]],
  [[^You are too (?:busy|tired) to move]],
}) do
  table.insert(W.trigs, tempRegexTrigger(pat, function() bounced(true) end))
end

if W.hastyTrig then killTrigger(W.hastyTrig) end
W.hastyTrig = tempRegexTrigger([[^Now now, don't be so hasty!$]], function()
  if W.pending and getEpoch() - (W.at or 0) < 3 then W.retry(1) end
end)
