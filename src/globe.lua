--[[
  Globe Run - sand, globes and supplicants for New Celest
  ------------------------------------------------------------------
    startglobe [dir]         run the whole thing (dir: n ne se sw nw)
    startglobe [dir] <part>  start partway: sand, jethri, fill, give, deliver, trash
    stopglobe                stop right away
    globe                    show progress

  Finding supplicants: it explores every street room in New Celest,
  starting outside the cathedral, and learns the layout as it goes.
    globe record / globe record stop   use your own route instead
    globe route clear                  go back to exploring every room

  Directions: n Elohora, ne Methrenton, se Shakiniel, sw Japhiel, nw Raziela.
  It stops on anything unexpected, so stay at the keyboard while it runs.
--]]

globe = globe or {}
local G = globe

----------------------------------------------------------------------
-- Rooms and settings
----------------------------------------------------------------------
G.sandRooms  = { 3576, 3579, 3578, 3577, 3580 }
G.jethri     = 1968
G.cathedral  = 4645
G.neran      = 1991
G.pool       = 1964     -- the Pool of Stars, where you end up after Neran
G.tabernacle = { n = 1969, ne = 1970, se = 1971, sw = 1972, nw = 1973 }
G.supernal   = { n = "Elohora", ne = "Methrenton", se = "Shakiniel", sw = "Japhiel", nw = "Raziela" }
G.goal       = 10
G.targets    = { "kinswoman", "kinsman", "child" }
G.parts      = { "sand", "jethri", "fill", "give", "deliver", "trash" }

-- (The city is explored room by room - no route needed.)

G.saveFile = getMudletHomeDir() .. "/globe_settings.lua"
if not G.settings then
  G.settings = {}
  if io.exists(G.saveFile) then table.load(G.saveFile, G.settings) end
end
local S = G.settings
S.dir   = S.dir or "se"
S.route = S.route or {}
S.map   = S.map or {}          -- city layout, learned while exploring

local function save() table.save(G.saveFile, S) end
local function say(msg) cecho("\n<gold>[globe]<reset> " .. msg) end
local function here()
  return gmcp and gmcp.Room and gmcp.Room.Info and tonumber(gmcp.Room.Info.num) or nil
end

G.room = G.room or {}
G.c = G.c or {}            -- counters for the current run

----------------------------------------------------------------------
-- Waiting (the run is a coroutine that pauses until a line, a room
-- change or a timer wakes it up)
----------------------------------------------------------------------
G.token = G.token or 0

local function clearWait()
  if G.readyEvent then killAnonymousEventHandler(G.readyEvent); G.readyEvent = nil end
  for _, id in ipairs(G.waitTriggers or {}) do killTrigger(id) end
  if G.waitTimer then killTimer(G.waitTimer) end
  G.waitTriggers, G.waitTimer, G.waitRoom = {}, nil, nil
end

function G.resume(token, ...)
  if token ~= G.token then return end
  if not G.co or coroutine.status(G.co) ~= "suspended" then return end
  G.token = G.token + 1
  clearWait()
  local ok, err = coroutine.resume(G.co, ...)
  if not ok then
    say("<red>Stopped by an error: " .. tostring(err))
    G.co = nil
  elseif coroutine.status(G.co) == "dead" then
    G.co = nil
  end
end

-- Wait for one of the regex patterns, a room change (if room = true), or the timeout.
-- Returns "line", index, matches  |  "room"  |  "timeout"
local function waitFor(patterns, timeout, room)
  local tok = G.token
  G.waitTriggers = {}
  for i, p in ipairs(patterns or {}) do
    table.insert(G.waitTriggers, tempRegexTrigger(p, function()
      local m = {}
      for k, v in pairs(matches) do m[k] = v end
      tempTimer(0, function() G.resume(tok, "line", i, m) end)
    end))
  end
  if timeout then G.waitTimer = tempTimer(timeout, function() G.resume(tok, "timeout") end) end
  G.waitRoom = room and tok or nil
  return coroutine.yield()
end

local function sleep(sec) waitFor(nil, sec) end

----------------------------------------------------------------------
-- Building blocks
----------------------------------------------------------------------
local WAVE     = [[^You are dragged off against your will by the rolling wave]]
local COOLDOWN = [[^You cannot find a new path so soon\.$]]

local function exits()
  local e = gmcp and gmcp.Room and gmcp.Room.Info and gmcp.Room.Info.exits
  return type(e) == "table" and e or {}
end

-- Take one step; true if we ended up in a different room.
local function step(dir)
  local before = here()
  send(dir)
  local ev = waitFor({ [[^There is no exit in that direction\.$]], [[^You cannot (?:move|go|swim|walk|leave)]], [[is closed\.$]] }, 4, true)
  if ev == "room" and here() ~= before then return true end
  if ev == "room" then sleep(0.3) return here() ~= before end
  return false
end

local function walkTo(target)
  if here() == target then return true end
  G.status = "walking to room " .. target
  -- right next door: just step there
  for dir, id in pairs(exits()) do
    if tonumber(id) == target and step(dir) and here() == target then return true end
  end
  local tries = 0
  while tries < 15 do
    tries = tries + 1
    send("path track " .. target)
    while true do
      local ev, i = waitFor({ WAVE, COOLDOWN }, 6, true)
      if here() == target then sleep(0.5) return true end
      if ev == "timeout" then break end                -- stopped moving: go again
      if ev == "line" and i == 1 then sleep(1.5) break end           -- a wave got us
      if ev == "line" and i == 2 then tries = tries - 1; sleep(3) break end  -- cooldown: wait, retry
    end
  end
  say("<red>Couldn't reach room " .. target .. ".")
  return false
end

-- Wait for the next prompt (so the balance it shows is up to date)
local function waitPrompt(timeout)
  local tok = G.token
  G.readyEvent = registerAnonymousEventHandler("starlight prompt", function()
    tempTimer(0, function() G.resume(tok, "prompt") end)
  end)
  G.waitTimer = tempTimer(timeout or 3, function() G.resume(tok, "timeout") end)
  coroutine.yield()
end

-- Wait until your prompt shows balance and equilibrium ("ex"). Goes on
-- straight away if you already have them.
local function waitBalance(timeout)
  local H = starlight.hunt
  if not (H and H.ready) then
    waitFor({ [[^You have recovered balance on all limbs\.$]] }, timeout or 12)
    return
  end
  if H.ready() then return end
  local tok = G.token
  G.readyEvent = registerAnonymousEventHandler("starlight prompt", function()
    if H.ready() then tempTimer(0, function() G.resume(tok, "ready") end) end
  end)
  G.waitTimer = tempTimer(timeout or 12, function() G.resume(tok, "timeout") end)
  coroutine.yield()
end

local function lower(s) return (s or ""):lower() end

-- Returns the matching word ("kinsman", ...) for a supplicant, or nil.
-- Statues ("a statue of a kinswoman of New Celest") don't count.
local function isTarget(it)
  local n = lower(it.name)
  if n:find("statue", 1, true) then return nil end
  for _, w in ipairs(G.targets) do
    if n:find(w, 1, true) then return w end
  end
  return nil
end

----------------------------------------------------------------------
-- The parts of the run
----------------------------------------------------------------------
local part = {}

-- How many of something we're carrying, from the game's inventory list.
local function held(word)
  local n = 0
  for _, it in pairs(G.inv or {}) do
    if lower(it.name):find(word, 1, true) then n = n + (tonumber(it.quantity) or 1) end
  end
  return n
end

local function refreshInv()
  pcall(sendGMCP, "Char.Items.Inv")
  sleep(1)
end

local DUG    = [[^You unearth a handful of golden sand!$]]
local EMPTY  = [[^You set to work, digging furiously, but unfortunately, your effort is for naught\.$]]
local BROKEN = [[the handle suddenly cracks, leaving the shovel useless\.$]]
-- "You scoop up a handful of golden sand." (or Starlight's grab got there
-- first: "You suddenly scoop up a handful of golden sand.")
local TOOK   = [[^You (?:suddenly )?(?:scoop|pick) up (?:a|\d+) handfuls? of golden sand\.$]]

function part.sand()
  G.status = "digging sand"
  refreshInv()
  G.c.sand = math.max(G.c.sand, held("golden sand"))  -- count sand you already have
  for _ = 1, 3 do                                   -- up to 3 laps of the beach
    for _, r in ipairs(G.sandRooms) do
      if G.c.sand >= G.goal then return true end
      if not walkTo(r) then return false end
      G.status = "digging sand in " .. r
      -- always dig a room out (both handfuls) once you're there, even if
      -- the first one makes the goal
      for _ = 1, 2 do
        send("dig")
        local ev, i = waitFor({ DUG, EMPTY, BROKEN }, 10)
        waitPrompt()                                -- the prompt after the dig: now off balance
        if ev == "line" and i == 3 then
          say(string.format("<red>Your shovel broke!<reset> You have %d sand. Get a new shovel, then <white>startglobe %s sand<reset> to carry on.", G.c.sand, S.dir))
          return false
        end
        local waited = false
        if ev == "line" and i == 1 then
          -- pick it up straight away, before anyone else can
          for _ = 1, 3 do
            waitBalance(); waited = true           -- taking needs balance too
            send("take sand")
            local tev, ti = waitFor({ TOOK, [[^I see no "sand"]], [[^You must regain balance first\.$]] }, 4)
            if tev == "line" and ti == 1 then break end   -- counted by the TOOK counter below
            if tev == "line" and ti == 3 then waitBalance(); waited = true
            else break end                          -- gone, or no answer
          end
          -- if Starlight's grab picked it up first, the inventory says so
          G.c.sand = math.max(G.c.sand, held("golden sand"))
        end
        if not waited then waitBalance() end        -- digging uses balance either way
        if ev == "line" and i == 2 then break end   -- no sand left here: next room
      end
      G.c.sand = math.max(G.c.sand, held("golden sand"))
      say(string.format("Sand: <white>%d<reset> of %d.", G.c.sand, G.goal))
    end
  end
  if G.c.sand < G.goal then say("<yellow>Only got " .. G.c.sand .. " sand - carrying on with that.") end
  return G.c.sand > 0
end

function part.jethri()
  refreshInv()
  if held("golden sand") > 0 then G.c.sand = held("golden sand") end
  if not walkTo(G.jethri) then return false end
  G.status = "making globes"
  local tries = 0
  while G.c.sand > 0 and tries < 40 do
    tries = tries + 1
    send("give sand to jethri")
    -- Wait for this globe to be finished before giving the next handful.
    local ev, i = waitFor({
      [[^Jethri, the Glassblower hands you a glass globe\.$]],
      [[^Jethri, the Glassblower passes a handful of golden sand back to you\.$]],
      [[^You hold no "sand"]],
      [[^I see no "jethri"|^You cannot see that being here]],
    }, 30)
    if ev == "line" and i == 2 then sleep(3) end         -- busy: try again shortly
    if ev == "line" and (i == 3 or i == 4) then break end
  end
  say(string.format("Jethri made %d globes.", G.c.globes))
  return G.c.globes > 0
end

function part.fill()
  refreshInv()
  if held("glass globe") > 0 then G.c.globes = held("glass globe") end
  if not walkTo(G.cathedral) then return false end
  G.status = "filling globes at " .. G.supernal[S.dir]
  send(S.dir)
  waitFor(nil, 5, true)
  for _ = 1, G.goal + 3 do
    send("put globe in hand")
    local ev, i = waitFor({
      [[fills a glass globe with .+\.$]],
      [[^You put a glass globe filled with .+ into the hand]],
      [[^(?:You hold no|I see no) "(?:globe|hand)"]],
    }, 6)
    if ev == "line" and i == 3 then break end
    send("take globe from hand")
    waitFor({ [[^You take a glass globe]] }, 5)
    if ev == "line" and i == 2 then break end      -- everything is full
  end
  say(string.format("Filled %d globes.", G.c.filled))
  return true
end

-- In the current room: pick up trash, then hand globes to anyone waiting.
local function workRoom()
  sleep(0.6)                                         -- let the room list arrive
  for id, it in pairs(G.room) do
    if lower(it.name):find("trash") and not (it.attrib or ""):find("m") then
      for _ = 1, 6 do
        local sentAt = getEpoch()
        send("take trash")
        local ev, i = waitFor({ [[^You pick up a clump of trash\.$]], [[^I see no "trash"]] }, 3)
        if ev ~= "line" or i == 2 then break end
        sleep(0.5)                                   -- the slip line comes right after the pickup
        if not (G.slipAt and G.slipAt >= sentAt) then break end   -- it stayed in our hands
      end
      break
    end
  end
  while G.c.globes > 0 do
    local pick, word
    for id, it in pairs(G.room) do
      local w = isTarget(it)
      if w and not G.given[id] and not G.skip[id] then pick, word = id, w break end
    end
    if not pick then return end
    -- Give by item number so we never pick someone already following us.
    -- If the game won't take numbers, fall back to the name.
    send("give globe to " .. (G.useNames and word or pick))
    local ev, i = waitFor({ [[^You give a glass globe filled with .+ to ]], [[^You cannot see that being here|^You hold no "globe"]] }, 4)
    if ev == "line" and i == 1 then
      G.given[pick] = true
    elseif not G.useNames then
      G.useNames = true                              -- try names from now on
    else
      G.skip[pick] = true
    end
  end
end

----------------------------------------------------------------------
-- Explorer: visit every street room in the city by stepping through
-- exits. It remembers the layout (S.map) so later runs plan better.
----------------------------------------------------------------------
G.compass = { n = true, ne = true, e = true, se = true, s = true, sw = true, w = true, nw = true }
G.crawlStart = 1643        -- outside the Deep Blue Cathedral

local function learnRoom()
  local id = here()
  if not id then return end
  local info = gmcp.Room.Info
  local node = S.map[id] or {}
  node.area = info.area
  node.exits = {}
  for dir, to in pairs(exits()) do
    if G.compass[dir] then node.exits[dir] = tonumber(to) end
  end
  S.map[id] = node
end

local function inside(id)
  local n = S.map[id]
  return n ~= nil and n.area == G.area
end

-- Breadth-first search over the rooms we know. isGoal decides where to go,
-- canPass decides which rooms we're willing to walk through.
local function search(isGoal, canPass)
  local start = here()
  local queue, head = { start }, 1
  local came = { [start] = false }
  while queue[head] do
    local cur = queue[head]; head = head + 1
    if cur ~= start and isGoal(cur) then
      local steps, at = {}, cur
      while came[at] do table.insert(steps, 1, came[at].dir); at = came[at].from end
      return steps
    end
    local node = S.map[cur]
    if node and (cur == start or canPass(cur)) then
      for dir, to in pairs(node.exits or {}) do
        if came[to] == nil and not G.blockedEdge[cur .. dir] then
          came[to] = { from = cur, dir = dir }
          table.insert(queue, to)
        end
      end
    end
  end
  return nil
end

-- Nearest room we haven't checked this lap, walking only through the city.
local function pathToNew(visited)
  return search(function(id) return not visited[id] and (S.map[id] == nil or inside(id)) end, inside)
end

-- Back to the city streets from somewhere outside them.
local function pathBack()
  return search(inside, function(id) return S.map[id] ~= nil end)
end

local function walkSteps(steps)
  for _, dir in ipairs(steps) do
    local from = here()
    if not step(dir) then G.blockedEdge[from .. dir] = true return false end
    learnRoom()
  end
  return true
end

local function explore()
  if not walkTo(G.crawlStart) then return false end
  G.area = gmcp.Room.Info.area
  G.blockedEdge = {}
  for lap = 1, 3 do
    local visited, count = {}, 0
    G.status = "exploring the city, lap " .. lap
    while G.c.globes > 0 and count < 400 do
      while not here() do sleep(1) end
      local id = here()
      learnRoom()
      if not inside(id) then
        -- stepped out of the city (gardens, a gate...): go straight back
        visited[id] = true
        local back = pathBack()
        if not back then say("<red>Lost outside the city.") return false end
        walkSteps(back)
      else
        if not visited[id] then
          visited[id] = true
          count = count + 1
          workRoom()
        end
        if G.c.globes <= 0 then break end
        local steps = pathToNew(visited)
        if not steps then break end                -- every street checked this lap
        walkSteps(steps)
      end
    end
    save()
    if G.c.globes <= 0 then return true end
    say(string.format("Lap %d: checked %d rooms, %d globes left.", lap, count, G.c.globes))
  end
  if G.c.globes > 0 then say("<yellow>Still have " .. G.c.globes .. " globes - delivering who we have.") end
  return true
end

function part.give()
  refreshInv()
  if held("glass globe") > 0 then G.c.globes = held("glass globe") end
  if #S.route < 5 then
    G.status = "looking for supplicants"
    return explore()
  end
  -- (only if you recorded your own route with "globe record")
  local route = S.route
  G.status = "looking for supplicants"
  for lap = 1, 6 do
    for _, r in ipairs(route) do
      if G.c.globes <= 0 then return true end
      if not walkTo(r) then return false end
      workRoom()
    end
    if G.c.globes > 0 then say(string.format("Lap %d done, %d globes left.", lap, G.c.globes)) end
  end
  if G.c.globes > 0 then say("<yellow>Still have " .. G.c.globes .. " globes - delivering who we have.") end
  return true
end

function part.deliver()
  local tab = G.tabernacle[S.dir]
  G.status = "leading supplicants to " .. G.supernal[S.dir]
  if not walkTo(tab) then return false end
  sleep(8)                                           -- let them all kneel and pay
  say(string.format("%d supplicants delivered to %s.", G.c.gold or 0, G.supernal[S.dir]))
  return true
end

function part.trash()
  refreshInv()
  local n = math.max(held("trash"), G.c.trash or 0)
  if n <= 0 and not G.forceTrash then return true end
  if not walkTo(G.neran) then return false end
  G.status = "giving trash to Neran"
  for _ = 1, 40 do                                  -- until "You hold no "trash""
    send("give trash to neran")
    local ev, i = waitFor({ [[^You give a clump of trash to Neran]], [[^You hold no "trash"|^I see no "neran"]] }, 4)
    if ev ~= "line" or i == 2 then break end
  end
  sleep(math.random(80, 100) / 10)                -- 8 to 10 seconds with Neran, then home
  G.status = "walking back to the Pool of Stars"
  walkTo(G.pool)
  return true
end

----------------------------------------------------------------------
-- Running it
----------------------------------------------------------------------
local function resetCounts()
  G.c = { sand = 0, globes = 0, filled = 0, gold = 0, trash = 0 }
  G.given, G.skip = {}, {}
end

local function run(startAt)
  local started = false
  for _, name in ipairs(G.parts) do
    if name == startAt then started = true end
    if started then
      G.part = name
      if not part[name]() then
        say("<red>Stopped during " .. name .. ".<reset> Fix it, then <white>startglobe " .. S.dir .. " " .. name .. "<reset> to carry on.")
        return
      end
    end
  end
  say(string.format("<green>Done!<reset> %d supplicants for %s, %d trash handed in.", G.c.gold or 0, G.supernal[S.dir], G.c.trashGiven or 0))
end

function G.start(dir, startAt)
  if G.co then say("Already running - type stopglobe first.") return end
  if G.recording then
    G.recording = false
    say("<yellow>Stopped recording first (route has " .. #S.route .. " rooms).")
  end
  if dir then
    if not G.tabernacle[dir] then say("Direction must be n, ne, se, sw or nw.") return end
    S.dir = dir; save()
  end
  startAt = startAt or "sand"
  local ok = false
  for _, p in ipairs(G.parts) do if p == startAt then ok = true end end
  if not ok then say("Parts: sand, jethri, fill, give, deliver, trash") return end

  if startAt == "sand" then resetCounts() end
  -- make sure every counter exists, even when starting partway after a reinstall
  for _, k in ipairs({ "sand", "globes", "filled", "gold", "trash", "trashGiven" }) do G.c[k] = G.c[k] or 0 end
  G.forceTrash = (startAt == "trash")              -- asked for it: go to Neran regardless
  G.c.trashGiven = 0
  -- starting partway: assume a full set of whatever we're carrying
  if startAt == "jethri" then G.c.sand = G.goal end
  if startAt == "fill" or startAt == "give" then G.c.globes = G.goal end
  G.given, G.skip = G.given or {}, G.skip or {}
  if lbash and lbash.on then say("<yellow>Turning bash off so it doesn't attack anyone.") lbash.stop() end

  say(string.format("Starting at <white>%s<reset> for <white>%s<reset>.", startAt, G.supernal[S.dir]))
  G.token = G.token + 1
  G.co = coroutine.create(function() run(startAt) end)
  local tok = G.token
  tempTimer(0, function() G.resume(tok) end)
end

function G.stop()
  G.token = G.token + 1
  clearWait()
  if G.co then say("Stopped.") end
  G.co = nil
end

function G.show()
  say(G.co and ("Running - " .. (G.status or "")) or "Not running.")
  cecho(string.format("\n  supernal: %s (%s)   sand: %d   globes: %d   filled: %d   delivered: %d   trash: %d",
    G.supernal[S.dir], S.dir, G.c.sand or 0, G.c.globes or 0, G.c.filled or 0, G.c.gold or 0, G.c.trash or 0))
  local known = 0
  for _ in pairs(S.map) do known = known + 1 end
  cecho(string.format("\n  search: %s   rooms known: %d%s", #S.route >= 5 and (#S.route .. "-room route (yours)") or "explore every room",
    known, G.recording and " - recording" or ""))
end

----------------------------------------------------------------------
-- Register everything (safe to reload)
----------------------------------------------------------------------
for _, id in ipairs(G.trigs or {}) do killTrigger(id) end
for _, id in ipairs(G.aliases or {}) do killAlias(id) end
for _, id in ipairs(G.handlers or {}) do killAnonymousEventHandler(id) end
G.trigs, G.aliases, G.handlers = {}, {}, {}

local function count(p, fn) table.insert(G.trigs, tempRegexTrigger(p, fn)) end
local function alias(p, fn) table.insert(G.aliases, tempAlias(p, fn)) end
local function on(e, fn) table.insert(G.handlers, registerAnonymousEventHandler(e, fn)) end

-- Counters (only while running)
local function c(key, n) if G.co then G.c[key] = (G.c[key] or 0) + n end end
-- picking sand up (on foot "pick up", mounted "scoop up", grab "suddenly"):
-- counted here only, once per handful
count(TOOK, function()
  local n = tonumber(getCurrentLine():match("up (%d+) handfuls")) or 1
  c("sand", n)
end)
count([[^You give a handful of golden sand to Jethri]],                   function() c("sand", -1) end)
count([[^Jethri, the Glassblower passes a handful of golden sand back]],  function() c("sand", 1) end)
count([[^Jethri, the Glassblower hands you a glass globe\.$]],            function() c("globes", 1) end)
count([[fills a glass globe with .+\.$]],                          function() c("filled", 1) end)
count([[^You give a glass globe filled with .+ to ]],              function() c("globes", -1) end)
count([[^You pick up a clump of trash\.$]],                               function() c("trash", 1) end)
count([[slips from your hands and plops on the floor!$]],                 function() G.slipAt = getEpoch(); c("trash", -1) end)
count([[^You give a clump of trash to Neran]],                            function() c("trash", -1); c("trashGiven", 1) end)
count([[^Neran, the Imperial Caretaker hands you a small bag of gold\.$]], function() end)
count([[^(?:A|An) .+ hands you a small bag of gold\.$]],                  function() c("gold", 1) end)

-- Room contents from GMCP
local function isRoom(d) return d and d.location == "room" end
on("gmcp.Char.Items.List", function()
  local d = gmcp.Char.Items.List
  if not isRoom(d) then return end
  G.room = {}
  for _, it in ipairs(d.items or {}) do G.room[tostring(it.id)] = it end
end)
on("gmcp.Char.Items.Add", function()
  local d = gmcp.Char.Items.Add
  if isRoom(d) and d.item then G.room[tostring(d.item.id)] = d.item end
end)
on("gmcp.Char.Items.Remove", function()
  local d = gmcp.Char.Items.Remove
  if isRoom(d) and d.item then G.room[tostring(d.item.id)] = nil end
end)
on("gmcp.Char.Items.List", function()
  local d = gmcp.Char.Items.List
  if d and d.location == "inv" then
    G.inv = {}
    for _, it in ipairs(d.items or {}) do G.inv[tostring(it.id)] = it end
  end
end)
on("gmcp.Char.Items.Add", function()
  local d = gmcp.Char.Items.Add
  if d and d.location == "inv" and d.item then G.inv = G.inv or {}; G.inv[tostring(d.item.id)] = d.item end
end)
on("gmcp.Char.Items.Remove", function()
  local d = gmcp.Char.Items.Remove
  if d and d.location == "inv" and d.item and G.inv then G.inv[tostring(d.item.id)] = nil end
end)
on("gmcp.Room.Info", function()
  G.room = {}
  pcall(sendGMCP, "Char.Items.Room")
  local num = here()
  if G.recording and num and S.route[#S.route] ~= num then
    table.insert(S.route, num)                   -- every step, so it can be walked back exactly
  end
  if G.waitRoom then local tok = G.waitRoom; tempTimer(0, function() G.resume(tok, "room") end) end
end)
on("sysUninstallPackage", function(_, pkg)
  if pkg ~= "Starlight" then return end
  G.stop()
  for _, id in ipairs(G.trigs) do killTrigger(id) end
  for _, id in ipairs(G.aliases) do killAlias(id) end
  for _, id in ipairs(G.handlers) do killAnonymousEventHandler(id) end
  globe = nil
end)

-- Commands
alias([[^startglobe(?:\s+(n|ne|se|sw|nw))?(?:\s+(\w+))?$]], function()
  G.start(matches[2] ~= "" and matches[2] or nil, matches[3] ~= "" and matches[3] or nil)
end)
alias([[^stopglobe$]], function() G.stop() end)
alias([[^globe$]], function() G.show() end)
alias([[^globe record$]], function()
  S.route = {}
  G.recording = true
  say("Recording - walk the streets where supplicants wander. <white>globe record stop<reset> when done.")
  local num = here()
  if num then table.insert(S.route, num) end
end)
alias([[^globe record stop$]], function()
  G.recording = false
  save()
  say(string.format("Saved. The route has %d rooms.", #S.route))
end)
alias([[^globe route$]], function()
  if #S.route >= 5 then say("Your route (" .. #S.route .. " rooms): " .. table.concat(S.route, ", ") .. " - globe route clear to explore every room instead.")
  else say("No fixed route - it explores every street room in the city.") end
end)
alias([[^globe route clear$]], function()
  S.route = {}; save()
  say("Route cleared - it'll explore every room.")
end)

pcall(sendGMCP, [[Core.Supports.Add ["Char.Items 1"] ]])
say("Loaded. <white>startglobe ne<reset> to run for Methrenton, <white>globe<reset> for status.")
