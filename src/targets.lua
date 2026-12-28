--[[
  Starlight - Targets (by word)
  ----------------------------------------------------------------------
  Add monsters by a word instead of one exact name at a time.

    hunt add <word>          every monster whose name has this word is a
                             target: "hunt add krokani" covers the krokani
                             elder, the guard, and any krokani you meet
                             later (they're added to Bloom by themselves)
    hunt add <word> <n>      the same, with priority n (higher goes first)
    hunt words               your words, and the names each has added
    hunt drop <word>         stop adding new ones for that word (the ones
                             already added stay - huntremove <name> for those)

    hunt compare             who Bloom is about to attack, and who
                             Starlight would pick - they should agree
    hunt import              copy Bloom's monster and influence lists
                             into Starlight (done by itself the first
                             time, and before every hunt compare)

  This is the first step of Starlight doing its own bashing: for now
  Bloom still does the attacking, and Starlight's own choice is only shown
  by hunt compare so the two can be checked against each other.
--]]

starlight = starlight or {}
starlight.targets = starlight.targets or {}
local T = starlight.targets

T.file = getMudletHomeDir() .. "/starlight_targets.lua"
if not T.S then
  T.S = {}
  if io.exists(T.file) then table.load(T.file, T.S) end
end
local S = T.S
S.words = S.words or {}        -- word -> { prio = n, names = { [name] = true } }
S.list = S.list or {}          -- Starlight's own copy: name -> { prio, active, areas }
S.inf = S.inf or {}            -- copy of Bloom's influence list: name -> { preferred, mindset, ecology, active, areas }
local function save() table.save(T.file, S) end
local function say(msg) starlight.put("<white>[<gold>targets<white>]<reset> " .. msg) end

local function bloomDb() return db and bldb and bldb.denizens end
local function area() return gmcp.Room and gmcp.Room.Info and gmcp.Room.Info.area or "" end

-- Does this name contain the word (as a whole word, any capitals)?
local function hasWord(name, word)
  return (" " .. name:lower() .. " "):find("[^%a]" .. word:lower():gsub("%p", "%%%0") .. "[^%a]") ~= nil
end
function T.wordFor(name)
  for w, rule in pairs(S.words) do
    if hasWord(name, w) then return w, rule end
  end
end

-- Live monsters in the room, from the game's item list
function T.roomMonsters()
  local out = {}
  for _, it in pairs((agrab and agrab.room) or {}) do
    local at = it.attrib or ""
    if at:find("m") and not at:find("d") then table.insert(out, it) end
  end
  return out
end

----------------------------------------------------------------------
-- Import from Bloom (once, and on hunt import)
function T.import(quiet)
  if not bloomDb() then
    if not quiet then say("Bloom isn't loaded, so there's nothing to import.") end
    return
  end
  local n, m = 0, 0
  for _, e in ipairs(db:fetch(bldb.denizens) or {}) do
    S.list[e.name] = { prio = tonumber(e.prio) or 1, active = e.active ~= "false", areas = e.areas or "," }
    n = n + 1
  end
  if bldb.influence then
    for _, e in ipairs(db:fetch(bldb.influence) or {}) do
      S.inf[e.name] = { preferred = e.preferred, mindset = e.mindset, ecology = e.ecology,
        active = e.active ~= "false", areas = e.areas or "," }
      m = m + 1
    end
  end
  S.imported = os.time()
  save()
  if not quiet then say("Copied " .. n .. " monsters and " .. m .. " influence entries from Bloom.") end
end

-- Put a monster in Bloom's list (and Starlight's copy)
function T.addToBloom(name, prio)
  local _, e = next(db:fetch(bldb.denizens, db:eq(bldb.denizens.name, name)))
  if e then return false end
  local last = name:lower():match("(%a+)%s*$") or name:lower()
  db:add(bldb.denizens, { name = name, prio = prio or 1, active = "true",
    areas = "," .. area() .. ",", aliases = "," .. last .. "," })
  S.list[name] = { prio = prio or 1, active = true, areas = "," .. area() .. "," }
  return true
end

-- Any monster here matching one of your words that Bloom doesn't know yet?
function T.scan()
  if not bloomDb() or not next(S.words) then return end
  local added = {}
  for _, it in ipairs(T.roomMonsters()) do
    local w, rule = T.wordFor(it.name)
    if w and T.addToBloom(it.name, rule.prio) then
      rule.names = rule.names or {}
      rule.names[it.name] = true
      table.insert(added, it.name .. " <dim_grey>(" .. w .. ")<reset>")
    end
  end
  if #added > 0 then
    save()
    say("Added to Bloom: " .. table.concat(added, ", "))
    if bl and bl.room and bl.room.rebuildTargets then pcall(bl.room.rebuildTargets) end
  end
end

----------------------------------------------------------------------
-- Starlight's own pick: the highest-priority live monster that's on the
-- list (or matches a word) and not ignored. Ties: the one listed first.
function T.pick()
  local best, bestPrio
  for _, it in ipairs(T.roomMonsters()) do
    local entry = S.list[it.name]
    local prio
    if entry then
      if entry.active then prio = entry.prio or 1 end
    else
      local _, rule = T.wordFor(it.name)
      if rule then prio = rule.prio or 1 end
    end
    if prio and (not bestPrio or prio > bestPrio) then best, bestPrio = it, prio end
  end
  return best
end

function T.compare()
  T.import(true)          -- keep the copy in step with Bloom's list
  local b = bl and bl.room and bl.room.targets and bl.room.targets[1]
  local bname = b and b.mob and b.mob.name
  local mine = T.pick()
  local sname = mine and mine.name
  say("Bloom: <white>" .. (bname or "nothing") .. "<reset>   Starlight: <white>" .. (sname or "nothing") .. "<reset>   " ..
    ((bname == sname) and "<green>agree" or "<orange>differ") .. "<reset>")
  if bname ~= sname then
    cecho("<dim_grey>   (two monsters with the same priority can be picked in a different order - that's fine)<reset>\n")
  end
end

----------------------------------------------------------------------
for _, id in ipairs(T.aliases or {}) do killAlias(id) end
for _, id in ipairs(T.handlers or {}) do killAnonymousEventHandler(id) end
T.aliases, T.handlers = {}, {}
local function alias(p, fn) table.insert(T.aliases, tempAlias(p, fn)) end

alias([[^(?i)hunt add (.+?)(?:\s+(-?\d+))?$]], function()
  local w = matches[2]:lower():gsub("^%s+", ""):gsub("%s+$", "")
  S.words[w] = S.words[w] or { names = {} }
  if matches[3] then S.words[w].prio = tonumber(matches[3]) end
  S.words[w].prio = S.words[w].prio or 1
  save()
  say("Any monster with \"" .. w .. "\" in its name is a target (priority " .. S.words[w].prio .. ").")
  T.scan()
end)
alias([[^(?i)hunt drop (.+)$]], function()
  local w = matches[2]:lower()
  if not S.words[w] then say("No word \"" .. w .. "\".") return end
  S.words[w] = nil; save()
  say("Not adding new \"" .. w .. "\" monsters any more.")
end)
alias([[^(?i)hunt words$]], function()
  if not next(S.words) then say("No words yet. <white>hunt add <word><reset>") return end
  say("Your words:")
  for w, rule in pairs(S.words) do
    local names = {}
    for n in pairs(rule.names or {}) do table.insert(names, n) end
    table.sort(names)
    cecho(string.format("   <gold>%-12s<reset> prio %d  <dim_grey>%s<reset>\n", w, rule.prio or 1,
      #names > 0 and table.concat(names, ", ") or "(none met yet)"))
  end
end)
alias([[^(?i)hunt compare$]], function()
  local ok, err = pcall(T.compare)
  if not ok then say("<red>hunt compare hit a snag:<reset> " .. tostring(err) .. " <dim_grey>(please send this line)") end
end)
alias([[^(?i)hunt import$]], function() T.import() end)

-- new room contents: look for word matches
local function later() tempTimer(0.2, T.scan) end
for _, ev in ipairs({ "gmcp.Char.Items.List", "gmcp.Char.Items.Add" }) do
  table.insert(T.handlers, registerAnonymousEventHandler(ev, later))
end

-- first time: copy Bloom's lists
if not S.imported then tempTimer(3, function() T.import(true) end) end
