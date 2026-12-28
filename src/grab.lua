--[[
  AutoGrab - pick things up automatically when they're in your room
  ------------------------------------------------------------------
    grab                  turn it on or off
    grab add <word>       pick up anything with this word in its name
    grab del <word>       stop picking it up
    grab list             show your words and whether it's on
    grab catch add <word> creatures you can pick up (e.g. firefly squid)
    grab catch del <word>
    grab follow           follow a creature on the catch list when it
                          leaves the room, and grab it there (on/off)

  Starts with: trash, hay.  Handles piles too ("There are 2 bits of
  light essence here.") and picks up every one, plus fresh drops
  ("...coalesce into a bit of light essence.").  It only picks up items lying in the room,
  never monsters or people, and retries when something slips out of
  your hands ("With a sickeningly wet feeling...").
--]]

agrab = agrab or {}
local A = agrab

A.saveFile = getMudletHomeDir() .. "/autograb_settings.lua"
if not A.settings then
  A.settings = {}
  if io.exists(A.saveFile) then table.load(A.saveFile, A.settings) end
end
local S = A.settings
S.words = S.words or { "trash", "hay" }
if S.on == nil then S.on = false end
S.catch = S.catch or { "firefly squid" }   -- creatures you can pick up
if S.follow == nil then S.follow = false end
-- other names a catchable creature shows up as
A.aka = { ["ball of light"] = "firefly squid" }

local function save() table.save(A.saveFile, S) end
local function say(msg) cecho("\n<orange>[grab]<reset> " .. msg) end
local function lower(s) return (s or ""):lower() end

-- Picking things up is instant, so it goes straight out when you're free.
-- If you're off balance or equilibrium, or entangled and the like, it goes
-- in Starlight's queue and runs the moment you're free again.
A.pending = A.pending or {}
A.flags = A.flags or "ex"

local function ready()
  local H = starlight and starlight.hunt
  if H and H.ready then return H.ready() end
  local v = gmcp.Char and gmcp.Char.Vitals
  if v and v.bal ~= nil then return tostring(v.bal) == "1" and tostring(v.eq) == "1" end
  return A.flags:find("e", 1, true) and A.flags:find("x", 1, true)
end

A.sentAt = A.sentAt or {}      -- command -> when it last went out
function A.sendGet(what)
  local cmd = "get " .. what
  -- the same thing a moment ago? skip
  if A.sentAt[cmd] and getEpoch() - A.sentAt[cmd] < 1 then return end
  local H = starlight and starlight.hunt
  local q = (H and H.q) or A.pending
  for _, c in ipairs(q) do if c == cmd then return end end   -- already waiting
  if ready() then
    A.sentAt[cmd] = getEpoch()
    send(cmd, false)
  elseif H and H.q and H.qTry then
    table.insert(H.q, cmd)
  else
    table.insert(A.pending, cmd)
  end
end

if A.vitalsHandler then killAnonymousEventHandler(A.vitalsHandler); A.vitalsHandler = nil end

-- New room: drop pick-ups still waiting from the last one
function A.dropWaiting()
  A.pending = {}
  local H = starlight and starlight.hunt
  if H and H.q then
    for i = #H.q, 1, -1 do if H.q[i]:find("^get ") then table.remove(H.q, i) end end
  end
end

-- (only used without Starlight's hunt queue)
function A.onPrompt(flags)
  A.flags = flags or ""
  while ready() and #A.pending > 0 do send(table.remove(A.pending, 1), false) end
end

A.room  = A.room or {}
A.tries = A.tries or {}        -- item id -> attempts

-- Which of your words does this item match? (nil if none, or if it's a creature)
local function catchWord(text)
  local n = lower(text)
  for _, w in ipairs(S.catch) do if n:find(w, 1, true) then return w end end
  for alt, w in pairs(A.aka) do if n:find(alt, 1, true) then return w end end
end
A.catchWord = catchWord

local function match(it)
  if not it then return nil end
  local n = lower(it.name)
  if (it.attrib or ""):find("m") then
    if (it.attrib or ""):find("d") then return nil end   -- dead
    return catchWord(n)                                   -- only creatures on the catch list
  end
  for _, w in ipairs(S.words) do
    if n:find(w, 1, true) then return w end
  end
  return nil
end

-- The room we're in, so a delayed grab never goes off after you've walked on
local function roomNow() return gmcp.Room and gmcp.Room.Info and gmcp.Room.Info.num end
-- (was: run after a short delay; now everything goes straight away)
local function soon(_, fn) fn() end
A.soon = soon

-- Pick up one matching item, a little after it shows up.
function A.try(id)
  if not S.on then return end
  local it = A.room[id]
  local word = match(it)
  if not word then return end
  -- the room text just sent "get <word>" for this? don't send a second one
  if A.last and A.last.id == word and getEpoch() - A.last.at < 2 then return end
  -- a creature: one grab at a time (the item data can announce it twice)
  if (it.attrib or ""):find("m") then
    if A.catchAt and getEpoch() - A.catchAt < 2.5 then return end
    A.catchAt = getEpoch()
  end
  A.tries[id] = (A.tries[id] or 0) + 1
  if A.tries[id] > 6 then return end            -- give up on this one
  A.last = { id = id, word = word, at = getEpoch() }
  -- by-name mode only lasts a couple of minutes, then numbers again
  if A.useWords and getEpoch() > (A.useWordsUntil or 0) then A.useWords = false end
  if A.useWords then
    -- the same "get <word>" already waiting? don't send it twice
    local H = starlight and starlight.hunt
    for _, c in ipairs((H and H.q) or A.pending) do if c == "get " .. word then return end end
  end
  A.sendGet(A.useWords and word or id)
end

function A.scan()
  if not S.on then return end
  for id, it in pairs(A.room) do
    if match(it) then
      soon(0, function() A.try(id) end)
    end
  end
end

-- Room contents from GMCP
local function isRoom(d) return d and d.location == "room" end

function A.onList()
  local d = gmcp.Char.Items.List
  if not isRoom(d) then return end
  A.room = {}
  for _, it in ipairs(d.items or {}) do A.room[tostring(it.id)] = it end
  A.scan()
end

function A.onAdd()
  local d = gmcp.Char.Items.Add
  if not (isRoom(d) and d.item) then return end
  local id = tostring(d.item.id)
  A.room[id] = d.item
  if match(d.item) then soon(0.3, function() A.try(id) end) end
end

function A.onUpdate()
  local d = gmcp.Char.Items.Update
  if not (isRoom(d) and d.item) then return end
  local id = tostring(d.item.id)
  local old = A.room[id]
  A.room[id] = d.item
  -- a pile changed size: give it a fresh set of tries
  if old and old.name ~= d.item.name then A.tries[id] = 0 end
  if match(d.item) then soon(0.3, function() A.try(id) end) end
end

function A.onRemove()
  local d = gmcp.Char.Items.Remove
  if isRoom(d) and d.item then
    local id = tostring(d.item.id)
    A.room[id] = nil
    A.tries[id] = nil
  end
end

-- Backup: spot it in the game text and get it by name. Catches lines like
--   "A bundle of hay lies here."  "A bit of light essence floats in the air here."
--   "There are 2 bits of light essence here."  (gets all 2)
--   "...several droplets of water coalesce into a bit of light essence."  (a fresh drop)
local DROP_VERBS = "(?:coalesces?|forms?|appears?|materiali[sz]es?|falls?|tumbles?|spills?|rolls?|lands?)"

local function textGrab(word, count)
  if not S.on then return end
  -- one grab per line, even if two patterns match it
  local line = getLineNumber()
  A.textLine = A.textLine or {}
  if A.textLine[word] == line then return end
  A.textLine[word] = line
  count = math.min(tonumber(count) or 1, 20)
  soon(0.4, function()
    -- skip if the item data already handled it, or we just went for one
    for _, it in pairs(A.room) do if match(it) == word then return end end
    if A.last and A.last.word == word and getEpoch() - A.last.at < 3 then return end
    A.last = { id = word, word = word, at = getEpoch() }
    for i = 1, count do
      soon((i - 1) * 0.3, function() A.sendGet(word) end)
    end
  end)
end

function A.rebuildTextTriggers()
  for _, id in ipairs(A.textTrigs or {}) do killTrigger(id) end
  A.textTrigs = {}
  for _, w in ipairs(S.words) do
    local word = w
    -- lying in the room: "...<word>... here"
    table.insert(A.textTrigs, tempRegexTrigger(
      "(?i)(?:\\b(\\d+)\\b[^.]*?)?\\b" .. word .. "\\b[^.]*\\bhere\\b",
      function() textGrab(word, matches[2]) end))
    -- just dropped: "...coalesce into a bit of <word>."  (not "You drop...", so it
    -- never grabs back something you put down on purpose)
    table.insert(A.textTrigs, tempRegexTrigger(
      "(?i)^(?!you\\b).*?\\b" .. DROP_VERBS .. "\\b[^.]*?(?:\\b(\\d+)\\b[^.]*?)?\\b" .. word .. "\\b",
      function() textGrab(word, matches[2]) end))
  end
end

-- What the game says back
function A.onSlip()                 -- dropped it again: try once more
  local l = A.last
  if not l or getEpoch() - l.at > 3 then return end
  -- the item data puts it back in the room; try again (only if you're still here)
  soon(0.6, function() A.scan() end)
end

function A.onNoSee()                -- "get <number>" didn't work: switch to names
  local l = A.last
  if not l or getEpoch() - l.at > 3 then return end
  A.useWordsUntil = getEpoch() + 120
  if not A.useWords then
    A.useWords = true
    soon(0.3, function() A.try(l.id) end)
  end
end

function A.onBalance()              -- off balance: it waits in the queue for balance
  local l = A.last
  if not l or getEpoch() - l.at > 3 then return end
  A.sentAt = {}
  A.scan()
end

-- Commands
function A.command(cmd, arg)
  cmd, arg = lower(cmd), lower(arg)
  if cmd == "" then
    S.on = not S.on; save()
    say(S.on and ("<green>ON<reset> - picking up: " .. table.concat(S.words, ", ")) or "<red>OFF")
    if S.on then A.scan() end
  elseif cmd == "add" and arg ~= "" then
    for _, w in ipairs(S.words) do if w == arg then say(arg .. " is already on the list.") return end end
    table.insert(S.words, arg); save()
    A.rebuildTextTriggers()
    say("Will pick up anything with \"" .. arg .. "\" in its name."
        .. (S.on and "" or "  <yellow>AutoGrab is OFF - type grab to turn it on."))
    A.scan()
  elseif cmd == "del" and arg ~= "" then
    for i, w in ipairs(S.words) do
      if w == arg then table.remove(S.words, i); save(); A.rebuildTextTriggers(); say("Removed " .. arg .. ".") return end
    end
    say(arg .. " isn't on the list.")
  elseif cmd == "catch" then
    local op, w = arg:match("^(%a+)%s+(.+)$")
    if op == "add" then
      table.insert(S.catch, w); save(); say("Will catch creatures called \"" .. w .. "\"."); A.scan()
    elseif op == "del" then
      for i, x in ipairs(S.catch) do if x == w then table.remove(S.catch, i) end end
      save(); say("Stopped catching " .. w .. ".")
    else
      say("Catching: " .. (#S.catch > 0 and table.concat(S.catch, ", ") or "nothing") ..
          "  <dim_grey>(grab catch add|del <word>)")
    end
  elseif cmd == "follow" then
    S.follow = not S.follow; save()
    say("Follow creatures you're catching: " .. (S.follow and "<green>ON" or "<red>OFF"))
  elseif cmd == "list" then
    say((S.on and "<green>ON" or "<red>OFF") .. "<reset> - picking up: " .. (#S.words > 0 and table.concat(S.words, ", ") or "nothing")
        .. "\n   catching: " .. (#S.catch > 0 and table.concat(S.catch, ", ") or "nothing")
        .. "  <dim_grey>follow " .. (S.follow and "on" or "off"))
  else
    say("grab | grab add <word> | grab del <word> | grab list | grab catch add|del <word> | grab follow")
  end
end

-- Register (safe to reload)
for _, id in ipairs(A.trigs or {}) do killTrigger(id) end
for _, id in ipairs(A.handlers or {}) do killAnonymousEventHandler(id) end
if A.alias then killAlias(A.alias) end
A.trigs, A.handlers = {}, {}
local function trig(p, fn) table.insert(A.trigs, tempRegexTrigger(p, fn)) end
local function on(e, fn) table.insert(A.handlers, registerAnonymousEventHandler(e, fn)) end

-- A creature on the catch list comes in: grab it (backup to the item data)
local DIRS = { n="north", s="south", e="east", w="west", ne="northeast", nw="northwest",
  se="southeast", sw="southwest", u="up", d="down", ["in"]="in", out="out" }
trig([[^(.+?) \w+ in from (?:the )?(\w+)\.$]], function()
  local w = S.on and catchWord(matches[2])
  if not w then return end
  tempTimer(0.6, function()
    for _, it in pairs(A.room) do if match(it) then A.scan() return end end
    if A.catchAt and getEpoch() - A.catchAt < 2.5 then return end   -- already grabbing it
    A.catchAt = getEpoch()
    A.last = { id = w, word = w, at = getEpoch() }
    A.sendGet(w:match("(%a+)$"))
  end)
end)
-- ...and leaves: follow it if "grab follow" is on
trig([[^(.+?) \w+ (?:off )?to (?:the )?(\w+)\.$]], function()
  if not (S.on and S.follow and catchWord(matches[2])) then return end
  local dir = matches[3]:lower()
  local valid = false
  for _, full in pairs(DIRS) do if full == dir then valid = true end end
  if not valid then return end
  say("Following it " .. dir .. "...")
  send(dir)
end)

trig([[slips from your hands and plops on the floor!$]], function() A.onSlip() end)
trig([[^You cannot see that being here|^I see no "\d+"]], function() A.onNoSee() end)
trig([[^You must regain (?:balance|equilibrium) first\.$]], function() A.onBalance() end)
trig([[^\d+h, \d+m, \d+e, \d+p(?:, \d+em)? ?(\w*)-]], function() A.onPrompt(matches[2]) end)

on("gmcp.Char.Items.List",   function() A.onList() end)
on("gmcp.Char.Items.Add",    function() A.onAdd() end)
on("gmcp.Char.Items.Update", function() A.onUpdate() end)
on("gmcp.Char.Items.Remove", function() A.onRemove() end)
on("gmcp.Room.Info",         function() A.room, A.tries = {}, {}; A.dropWaiting(); pcall(sendGMCP, "Char.Items.Room") end)
on("sysUninstallPackage",    function(_, pkg)
  if pkg ~= "Starlight" then return end
  for _, id in ipairs(A.trigs) do killTrigger(id) end
  for _, id in ipairs(A.textTrigs or {}) do killTrigger(id) end
  for _, id in ipairs(A.handlers) do killAnonymousEventHandler(id) end
  killAlias(A.alias)
  agrab = nil
end)

A.alias = tempAlias([[^grab(?:\s+(\w+))?(?:\s+(.+))?$]], function()
  A.command(matches[2] or "", matches[3] or "")
end)
pcall(sendGMCP, [[Core.Supports.Add ["Char.Items 1"] ]])

A.rebuildTextTriggers()
say("Loaded - " .. (S.on and "<green>ON" or "<red>OFF") .. "<reset>. Type <white>grab<reset> to turn it on or off, <white>grab list<reset> for your words.")
