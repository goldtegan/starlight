--[[
  Starlight - Hunt
  ----------------------------------------------------------------------
  Laethis-style hunting on top of Bloom. Bloom still picks the attack
  (your cat and Symbol Strike), knows the monsters you added with
  BLOOM ADD, and tracks balance. Starlight adds:

    hunt                     fight everything here (toggles BLOOM ON/OFF)
    bash                     sweep this whole area, fighting as you go;
                             again to stop
    bash report              the last sweep: rooms, time, kills, gold

    huntgroup add <name>     a player who won't stop the hunt (your group)
    huntgroup remove <name>  | huntgroup clear | huntgroup
    huntignoreroom here      never hunt or walk to this room
    huntignoreroom add <n>   the same for room number n, from anywhere
    huntignoreroom remove [n]  put it back (this room, or room n)
    huntignoreroom           list them | huntignoreroom clear
    huntmax <n>              only start a room with n monsters or fewer
    huntstrength <n>         only start where the monsters' ratings add up
                             to n or less (0 = no limit). A rating is 1-20:
                             roughly how many of your attacks one takes to
                             kill, so 20 is godlike. Learned from your kills.
    huntrating               the ratings Starlight has learned so far
    catalogue                CONSIDER each new kind of monster here, so it
                             can be rated before you've fought it
    hunt force               start here anyway
    huntwhy                  Bloom not attacking? what it makes of
                             everything in the room
    huntprio                 this area's monsters and their priority
    huntprio <name> <n>      set a priority (higher is attacked first)
    huntfirst <name>         attack this one first in this area
    huntignore <name>        don't attack it | huntunignore <name>
    huntremove <name>        delete it from Bloom's list
                             (<name> can be part of a name: "sentinel")
    huntfar <n>              skip rooms whose path leaves the area for
                             n rooms or more (default 10)

    progress                 kills, gold and level per hour
    progress reset

    qin <command>            do it the moment you next have balance and
                             equilibrium (before Bloom's next attack)
    qshow                    what's waiting | qin clear  empty it
    n, s, w, sw, up, enter.. while fighting, a direction waits for your
                             balance and equilibrium, then goes before
                             Bloom's next attack
    hunt moves on|off        turn that off or on
    hunt chase add|remove <word>  follow monsters with this word when they
                             wander or run off (starts with: cow)

    gtfo                     get out now: stops hunting and steps back the
                             way you came (or the way you say: gtfo sw)
    gtfo at <percent>        flee by itself below this much health (30)
    gtfo on|off | gtfo status

    hunt deltas on|off       (+123h -45m) after your prompt
    hunt lines on|off        BALANCE / EQUILIBRIUM READY dividers
    hunt damage sum|all|hide|panel  with CONFIG DENIZENDAMAGE ON: hide the
                             damage lines and show one short total per
                             attack on your prompt (sum), on the left
                             panel only (panel), show them all, or hide
    hunt forget <name>|all   forget a monster's learned health (e.g. if it
                             was learned wrong)
    hunt health on|off       a monster's estimated health in your prompt.
                             With CONFIG DENIZENDAMAGE ON it learns each
                             monster's real health from your damage;
                             otherwise it counts how many attacks each
                             kind takes to kill.

  Needs Bloom (and the Bloom extras) and the Mudlet mapper.
--]]

starlight = starlight or {}
starlight.hunt = starlight.hunt or {}
local H = starlight.hunt

----------------------------------------------------------------------
-- Settings (saved)
H.file = getMudletHomeDir() .. "/starlight_hunt.lua"
if not H.S then
  H.S = {}
  if io.exists(H.file) then table.load(H.file, H.S) end
end
local S = H.S
S.huntgroup   = S.huntgroup or {}      -- lower-case name -> proper name
S.ignoreRooms = S.ignoreRooms or {}    -- room id (string) -> room name
S.farLimit    = S.farLimit or 10
S.huntMax      = S.huntMax or 0         -- 0 = no limit
S.huntStrength = S.huntStrength or 0    -- 0 = no limit
S.mobhits     = S.mobhits or {}        -- monster name -> {hits = avg attacks to kill, n = kills}
S.mobhp       = S.mobhp or {}          -- monster name -> {hp = avg health, n = kills} (needs CONFIG DENIZENDAMAGE ON)
S.dmgShow     = S.dmgShow or "sum"     -- damage lines: sum (one total on the prompt), all, or hide
S.consider    = S.consider or {}       -- monster name -> {phrase = "...", points = n}
if S.deltas == nil then S.deltas = true end
if S.lines  == nil then S.lines  = true end
if S.health == nil then S.health = true end
-- Asked for the health/mana changes and the health estimate to come
-- off the prompt (the left panel still shows the estimate)
if not S.promptTrimmed then S.deltas, S.health, S.promptTrimmed = false, false, true end
if S.gtfo   == nil then S.gtfo   = true end
if S.moveQueue == nil then S.moveQueue = true end
S.chase = S.chase or { "cow" }     -- monsters to follow when they wander or run off
S.gtfoAt = S.gtfoAt or 30

local function save() table.save(H.file, S) end
H.save = save
-- A line of our own: on a fresh line if we're already on one, otherwise
-- after the current line (no trailing newline, so no blank gap after it)
local function put(text)
  if getCurrentLine() == "" then cecho(text .. "\n") else cecho("\n" .. text) end
end
local function say(msg) starlight.put("<white>[<gold>starlight<white>]<reset> " .. msg) end
local function dim(msg) put("<dim_grey>[starlight] " .. msg .. "<reset>") end
local function lower(s) return (s or ""):lower() end
local function hasBloom() return bl and bl.walker and bl.walker.autowalker and bl.room end

local function stats()
  local st = bl and bl.x and bl.x.stats or {}
  return st.kills or 0, st.gold or 0
end

local function clock(sec)
  sec = math.max(0, math.floor(sec))
  local h, m, s = math.floor(sec / 3600), math.floor(sec % 3600 / 60), sec % 60
  if h > 0 then return string.format("%dh %02dm", h, m) end
  return string.format("%dm %02ds", m, s)
end

-- 3944 -> 3.9k, so the prompt stays on one line
local function short(n)
  n = math.floor(n or 0)
  local a = math.abs(n)
  if a >= 1000 then return string.format("%s%.1fk", n < 0 and "-" or "", a / 1000):gsub("%.0k", "k") end
  return tostring(n)
end
H.short = short

local function commas(n)
  local s = tostring(math.floor(n or 0))
  local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
  return (out:gsub("^,", ""))
end

----------------------------------------------------------------------
-- Who's here that isn't you or your huntgroup?
local function myName()
  return lower(gmcp.Char and gmcp.Char.Name and gmcp.Char.Name.name)
end

function H.otherPlayer()
  local me = myName()
  for _, p in pairs((gmcp.Room and gmcp.Room.Players) or {}) do
    local n = lower(p.name)
    if n ~= "" and n ~= me and not S.huntgroup[n] then return p.name end
  end
end

----------------------------------------------------------------------
-- Is this room too much? (nil = fine)
function H.tooMuch()
  local targets = (bl and bl.room and bl.room.targets) or {}
  if S.huntMax > 0 and #targets > S.huntMax then
    return #targets .. " monsters here (huntmax " .. S.huntMax .. ")"
  end
  if S.huntStrength > 0 then
    local total = 0
    for _, t in ipairs(targets) do total = total + (H.rating(t.mob.name) or 0) end
    if total > S.huntStrength then
      return "strength " .. total .. " here (huntstrength " .. S.huntStrength .. ")"
    end
  end
end

----------------------------------------------------------------------
-- Sweeps
H.sweep = H.sweep or {}

function H.startSweep(opts)
  opts = opts or {}
  if not hasBloom() then say("Bloom isn't loaded, so there's nothing to sweep with.") return end
  if not (mmp and mmp.currentroom and roomExists(mmp.currentroom)) then
    say("This room isn't on your map. Download the map (Settings, Mapper) or walk somewhere mapped.")
    return
  end
  local k, g = stats()
  H.sweep = {
    active = true, area = gmcp.Room.Info.area, started = getEpoch(),
    visited = 0, skipped = 0, courtesy = 0, total = 0, kills0 = k, gold0 = g,
    everywhere = opts.everywhere,   -- quests: visit every room, skip nothing
  }
  H.warned = {}
  if not bl.active then expandAlias("bloom on") end
  expandAlias("bloom run")
  tempTimer(0.2, function()
    local W = bl.walker.autowalker
    H.sweep.total = (W.remainingRooms and #W.remainingRooms or 0) + 1
    say(string.format("Sweeping <yellow>%s<reset>, %d rooms.", H.sweep.area or "this area", H.sweep.total))
  end)
end

function H.stopSweep(why)
  if not H.sweep.active then return end
  H.sweep.active = false
  H.sweep.ended = getEpoch()
  if why ~= "finished" and hasBloom() then expandAlias("bloom stop") end
  say(why == "finished" and "Sweep finished." or "Sweep stopped.")
  H.report()
end

function H.report()
  local sw = H.sweep
  if not sw.started then say("No sweep yet. Type <white>bash<reset> to start one.") return end
  local k, g = stats()
  local secs = (sw.ended or getEpoch()) - sw.started
  local perMin = secs > 0 and sw.visited / (secs / 60) or 0
  say(string.format("Sweep of <yellow>%s<reset>%s", sw.area or "?", sw.active and " (still going)" or ""))
  cecho(string.format("   rooms   %d of %d visited, %d skipped as too far, %d passed by (players or too much)\n",
    sw.visited, sw.total, sw.skipped, sw.courtesy))
  cecho(string.format("   time    %s  (%.1f rooms a minute)\n", clock(secs), perMin))
  cecho(string.format("   found   %d kills, %s gold\n", k - sw.kills0, commas(g - sw.gold0)))
end

-- Why skip this room? (nil = don't)
function H.skipReason(id)
  if S.ignoreRooms[tostring(id)] then return "on your ignore list" end
  if H.sweep.active and H.sweep.everywhere then return nil end
  local W = bl.walker.autowalker
  local ok = getPath(mmp.currentroom, id)
  if not ok then return nil end         -- let Bloom's own fallback try
  local outside = 0
  for _, r in ipairs(speedWalkPath or {}) do
    if getRoomArea(tonumber(r)) ~= W.area then outside = outside + 1 end
  end
  if outside >= S.farLimit then
    return "path leaves the area for " .. outside .. " rooms"
  end
end

-- Wrap Bloom's walker so it skips far-away and ignored rooms
function H.installWalker()
  if not hasBloom() then return end
  local W = bl.walker.autowalker
  H.origClosest = H.origClosest or W.closestRoom
  function W:closestRoom()
    for _ = 1, 500 do
      local id = H.origClosest(self)
      if not id or id == "" then return id end
      local reason = H.skipReason(id)
      if not reason then return id end
      bl.walker:findAndRemove(self.remainingRooms, id)
      if H.sweep.active then H.sweep.skipped = H.sweep.skipped + 1 end
      dim("skipping room " .. id .. " (" .. reason .. ")")
    end
    return ""
  end

  -- Queued commands go before Bloom's next attack
  H.origAct = H.origAct or bl.act
  function bl.act(...)
    if H.qBusy or H.qTry() then return end
    -- During a sweep, pass rooms that are too much (checked until the first
    -- attack here, since the monster list can arrive a moment after you do)
    local room = mmp and mmp.currentroom
    if H.sweep.active and not H.sweep.everywhere and H.engaged ~= room then
      local much = H.tooMuch()
      if much then
        if H.passed ~= room then
          H.passed = room
          H.sweep.courtesy = H.sweep.courtesy + 1
          dim("moving on: " .. much)
          bl.walker.walk()
        end
        return
      end
    end
    local r = H.origAct(...)
    if bl.room.targets[1] then H.engaged = room end
    return r
  end

  -- On arriving: count it, respect other players, then fight
  function bl.walker.arrived()
    tempTimer(0, function()
      bl.walker.moving = false
      if H.sweep.active then H.sweep.visited = H.sweep.visited + 1 end
      local other = H.otherPlayer()
      if other then
        local room = mmp.currentroom
        H.warned = H.warned or {}
        if H.warned[room] ~= other then
          H.warned[room] = other
          if H.sweep.active then H.sweep.courtesy = H.sweep.courtesy + 1 end
          say(other .. " is here: moving on. (<white>huntgroup add " .. other .. "<reset> if they're with you)")
        end
        bl.walker.walk()
        return
      end
      bl.act()
    end)
  end
end

----------------------------------------------------------------------
-- Monster health, learned from your kills
H.fight = H.fight or {}

local function currentTarget()
  local t = bl and bl.room and bl.room.targets and bl.room.targets[1]
  return t and t.mob
end

-- Lusternia doesn't show damage numbers, so Starlight counts your attacks
-- instead: how many it took to kill each kind of monster, averaged.
function H.onSwing(cmd)
  local mob = currentTarget()
  if not mob or not cmd then return end
  local id = tostring(mob.id)
  if not (cmd:find("%f[%d]" .. id .. "%f[%D]")) then return end   -- not aimed at it
  local f = H.fight
  if f.id ~= mob.id then
    H.fight = { id = mob.id, name = lower(mob.name), swings = 0 }
    f = H.fight
  end
  local now = getEpoch()
  if not f.lastHit or now - f.lastHit > 0.5 then f.swings = f.swings + 1 end
  f.lastHit = now
end

-- With CONFIG DENIZENDAMAGE ON the game shows "Denizen Damage Dealt: N
-- Total." for every hit. Starlight adds them up (real health!) and, unless
-- you ask for all of them, hides the lines and shows one total per attack.
H.dmgPrompt = 0
function H.onDamage(n)
  H.dmgPrompt = H.dmgPrompt + n
  if S.dmgShow ~= "all" then deleteLine() end
  local mob = currentTarget()
  if not mob then return end
  local f = H.fight
  if f.id ~= mob.id then
    H.fight = { id = mob.id, name = lower(mob.name), swings = 0 }
    f = H.fight
  end
  f.dealt = (f.dealt or 0) + n
  if H.othersHere() then f.shared = true end
  -- already past what we thought it had? then it has at least this much
  local rec = S.mobhp[f.name]
  if rec and f.dealt > rec.hp then rec.hp = f.dealt end
end

-- Anyone else in the room? Then the kill is shared and their damage
-- isn't counted, so it doesn't teach us the monster's health.
function H.othersHere()
  local me = lower(gmcp.Char and gmcp.Char.Name and gmcp.Char.Name.name or "")
  for _, p in pairs((gmcp.Room and gmcp.Room.Players) or {}) do
    if lower(p.name) ~= me then return true end
  end
  return false
end

function H.onSlain(name)
  local f = H.fight
  name = lower(name)
  if H.othersHere() then f.shared = true end
  if f.name == name and (f.dealt or 0) > 0 and not f.shared then
    local rec = S.mobhp[name] or { hp = f.dealt, n = 0 }
    local n = math.min(rec.n, 9)
    rec.hp = math.floor((rec.hp * n + f.dealt) / (n + 1))
    rec.n = rec.n + 1
    S.mobhp[name] = rec
    if (f.swings or 0) > 0 then
      local per = f.dealt / f.swings
      S.perAttack = S.perAttack and (S.perAttack * 0.9 + per * 0.1) or per
    end
  end
  if f.name == name and (f.swings or 0) > 0 and not f.shared then
    local rec = S.mobhits[name] or { hits = f.swings, n = 0 }
    local n = math.min(rec.n, 9)                 -- running average over ~10 kills
    rec.hits = (rec.hits * n + f.swings) / (n + 1)
    rec.n = rec.n + 1
    S.mobhits[name] = rec
    save()
  end
  H.fight = {}
end

-- "62% ~3 to go" for the current target, if we've killed its kind before
function H.estimate()
  local mob = currentTarget()
  if not mob then return nil end
  local mine = (H.fight.id == mob.id) and H.fight or {}
  -- real damage, when the game shows it
  local hp = S.mobhp[lower(mob.name)]
  if hp and hp.hp > 0 then
    local dealt = mine.dealt or 0
    local left = math.max(hp.hp - dealt, 0)
    local per = ((mine.swings or 0) > 0 and dealt > 0) and dealt / mine.swings or S.perAttack
    return math.floor(left / hp.hp * 100 + 0.5), per and math.max(1, math.ceil(left / per)) or nil
  end
  local rec = S.mobhits[lower(mob.name)]
  if not rec or rec.hits <= 0 then return nil end
  local done = mine.swings or 0
  local left = math.max(rec.hits - done, 0)
  local pct = math.floor(left / rec.hits * 100 + 0.5)
  return pct, math.max(1, math.ceil(left))
end

-- Rating 1-20: about how many of your attacks this monster takes to kill.
-- From your kills when we have them; otherwise estimated from CONSIDER's
-- challenge points, scaled by monsters you've both considered and killed.
local function learnedRating(name)
  local rec = S.mobhits[name]
  if not rec then return nil end
  return math.max(1, math.min(20, math.ceil(rec.hits - 0.01)))
end

function H.pointsScale()
  local sum, n = 0, 0
  for name, c in pairs(S.consider) do
    local r = learnedRating(name)
    if r and c.points and c.points > 0 then sum = sum + r / c.points; n = n + 1 end
  end
  if n == 0 then return nil end
  return sum / n, n
end

function H.rating(name)
  name = lower(name)
  local r = learnedRating(name)
  if r then return r, false end
  local c = S.consider[name]
  local scale = H.pointsScale()
  if c and c.points and scale then
    return math.max(1, math.min(20, math.floor(c.points * scale + 0.5))), true
  end
  return nil
end

-- CONSIDER results
-- The strength line is only kept if the points line follows it, so other
-- "... appears to be ..." text in the game is ignored.
function H.onConsiderPhrase(name, phrase)
  H.pendingPhrase = { name = lower(name), phrase = phrase, at = getEpoch() }
end

function H.onConsiderPoints(name, pts)
  name = lower(name)
  S.consider[name] = S.consider[name] or {}
  S.consider[name].points = tonumber(pts)
  local p = H.pendingPhrase
  if p and p.name == name and getEpoch() - p.at < 3 then S.consider[name].phrase = p.phrase end
  H.pendingPhrase = nil
  save()
end

function H.catalogue()
  local items = (bl and bl.room and bl.room.items) or {}
  local asked, seen = 0, {}
  for _, it in pairs(items) do
    local name = lower(it.name)
    if it.attrib and it.attrib:find("m") and not it.attrib:find("d")
       and not seen[name] and not (S.consider[name] and S.consider[name].points) then
      seen[name] = true
      send("consider " .. it.id, false)
      asked = asked + 1
    end
  end
  say(asked > 0 and ("Considering " .. asked .. " new kind" .. (asked > 1 and "s" or "") .. " of monster.")
               or "Nothing new to consider here.")
end

----------------------------------------------------------------------
-- Prompt: gains and losses, plus the health estimate
H.last = H.last or {}

function H.onPrompt(hp, mp, flags)
  hp, mp = tonumber(hp), tonumber(mp)
  H.flags = flags or ""
  -- the prompt means the game has answered the last queued command
  if H.qBusy then
    H.qBusy = false
    if bl and bl.active and bl.act then bl.act() end   -- let Bloom carry on
  end
  H.gtfoCheck(hp)
  H.qTry()
  -- balance and equilibrium are now known for this prompt: anything that
  -- waits for them (defences, tarot making) goes from here
  H.promptSeq = (H.promptSeq or 0) + 1   -- lets scripts tell a fresh prompt from an old one
  raiseEvent("starlight prompt")
  local bits = {}
  if S.deltas and H.last.hp then
    local dh, dm = hp - H.last.hp, mp - H.last.mp
    if dh ~= 0 then table.insert(bits, (dh > 0 and "<green>+" or "<red>") .. short(dh) .. "h") end
    if dm ~= 0 then table.insert(bits, (dm > 0 and "<cyan>+" or "<orange>") .. short(dm) .. "m") end
  end
  H.last.hp, H.last.mp = hp, mp
  if H.dmgPrompt > 0 then H.lastDmg = H.dmgPrompt end
  if S.dmgShow == "sum" and H.dmgPrompt > 0 then
    table.insert(bits, "<light_coral>" .. short(H.dmgPrompt) .. " dmg")
  end
  H.dmgPrompt = 0
  local text = ""
  if #bits > 0 then text = " " .. table.concat(bits, " ") end
  if S.health and bl and bl.active then
    local pct, swings = H.estimate()
    if pct then
      local col = pct > 60 and "<green>" or pct > 30 and "<yellow>" or "<red>"
      text = text .. " " .. col .. pct .. "%" .. (swings and ("<dim_grey>·" .. swings) or "")
    end
  end
  if text ~= "" then
    moveCursor(#getCurrentLine(), getLineNumber())
    cinsertText(text .. "<reset>")
  end
end

-- Ready dividers
function H.readyLine(what)
  if not S.lines then return end
  selectCurrentLine()
  replace("──  " .. what .. " READY  " .. string.rep("─", 24))
  setFgColor(90, 90, 110)
  deselect()
  resetFormat()
end

----------------------------------------------------------------------
-- Progress per hour
H.prog = H.prog or {}

local function levelNow()
  -- Lusternia sends level progress in GMCP; read it whichever way it comes
  local st = gmcp.Char and gmcp.Char.Status or {}
  local v  = gmcp.Char and gmcp.Char.Vitals or {}
  local lvl = tonumber((tostring(st.level or ""):match("^(%d+)")))
  local pct = tonumber((tostring(st.level or ""):match("%(([%d%.]+)%%%)")))
           or tonumber(v.nl) or tonumber(v.xp)
  if lvl and pct then return lvl + pct / 100 end
  return nil
end

function H.progressReset()
  local k, g = stats()
  H.prog = { started = getEpoch(), kills = k, gold = g, level = levelNow() }
end

function H.progress()
  if not H.prog.started then H.progressReset() end
  local k, g = stats()
  local secs = getEpoch() - H.prog.started
  local hours = math.max(secs / 3600, 1 / 60)
  local dk, dg = k - H.prog.kills, g - H.prog.gold
  say("Progress over " .. clock(secs))
  cecho(string.format("   kills   %d  (%d an hour)\n", dk, math.floor(dk / hours)))
  cecho(string.format("   gold    %s  (%s an hour)\n", commas(dg), commas(dg / hours)))
  local now = levelNow()
  if now and H.prog.level then
    local gained = (now - H.prog.level) * 100
    cecho(string.format("   level   +%.1f%%  (%.1f%% an hour)\n", gained, gained / hours))
  else
    cecho("   level   <dim_grey>not available from the game data<reset>\n")
  end
end

----------------------------------------------------------------------
-- Queue: qin <command> runs when you're next on balance and equilibrium
H.q = H.q or {}
H.flags = H.flags or ""

-- Tied up in some way: can't act even with balance and equilibrium
H.BOUND = { "entangled", "transfixed", "transfix", "webbed", "roped", "shackled", "impaled",
  "paralysis", "paralysed", "stun", "stunned", "asleep", "sleep", "frozen" }
function H.hindered()
  local SA = starlight.affs
  local bla = bl and bl.affs and bl.affs.affs
  for _, a in ipairs(H.BOUND) do
    if (SA and SA.has and SA.has(a)) or (bla and bla[a]) then return a end
  end
end

-- Free to act right now: balance, equilibrium, and nothing holding you
function H.ready()
  local v = gmcp.Char and gmcp.Char.Vitals
  local bal, eq
  if v and v.bal ~= nil then bal, eq = tostring(v.bal) == "1", tostring(v.eq) == "1"
  else bal, eq = H.flags:find("x", 1, true), H.flags:find("e", 1, true) end
  return bal and eq and not H.hindered()
end

-- Power each ability needs (from AB). Queued ones wait until you have it.
H.POWER = { holybeing = 5, numen = 2, holyhealing = 2, trueheal = 10, benediction = 3, fervor = 3,
  lustration = 2, ablution = 2, heretic = 3, hallowedground = 3, judgement = 5, honour = 5, infidel = 3,
  resurrect = 10, wrath = 5, empower = 1, righteousness = 1, holystrike = 3, celestialray = 6,
  hod = 3, gedulah = 3, geburah = 3, binah = 2, quickening = 3, quicken = 2 }
function H.costOf(cmd)
  for word in (cmd or ""):lower():gmatch("%a+") do
    if H.POWER[word] then return H.POWER[word], word end
  end
end
function H.power()
  local v = gmcp.Char and gmcp.Char.Vitals or {}
  return tonumber(v.pow)
end

-- GMCP vitals arrive with every prompt too: the answer has come, go on
if H.qVitals then killAnonymousEventHandler(H.qVitals) end
H.qVitals = registerAnonymousEventHandler("gmcp.Char.Vitals", function()
  -- GMCP arrives before the prompt line; only trust it if it carries
  -- balance itself (otherwise the prompt, just after, takes over)
  local v = gmcp.Char and gmcp.Char.Vitals
  if not (v and v.bal ~= nil) then return end
  if H.qBusy then
    H.qBusy = false
    if bl and bl.active and bl.act then bl.act() end
  end
  H.qTry()
end)

function H.qTry()
  if #H.q == 0 or H.qBusy or not H.ready() then return false end
  -- the first thing waiting needs more power than you have: wait for it
  local cost, name = H.costOf(H.q[1])
  local pow = H.power()
  if cost and pow and pow < cost then
    if H.powerWait ~= H.q[1] .. pow then
      H.powerWait = H.q[1] .. pow
      dim(string.format("%s waits for power (%d/%d)", name, pow, cost))
    end
    return false
  end
  local cmd = table.remove(H.q, 1)
  -- busy until the game answers (the next prompt), then straight on
  H.qBusy = true
  dim("queue > " .. cmd)
  -- moves go straight out (their alias would only queue them again);
  -- anything else goes through your aliases, so shortcuts like hb work
  if H.DIRS[cmd] or cmd:find("^enter") or cmd:find("^get ") then send(cmd)
  else expandAlias(cmd, false) end
  return true
end

function H.qShow()
  if #H.q == 0 then say("Queue is empty.") return end
  say("Queued (runs in this order):")
  for i, c in ipairs(H.q) do cecho(string.format("   %d. %s\n", i, c)) end
end

----------------------------------------------------------------------
-- GTFO: when health drops too low while hunting, stop and step out
H.room = H.room or {}

function H.onRoom()
  local num = gmcp.Room.Info.num
  if num ~= H.room.cur then
    H.room.prev, H.room.cur = H.room.cur, num
  end
end

-- Which exit leads back to the room we came from?
local function wayBack()
  local exits = (gmcp.Room and gmcp.Room.Info and gmcp.Room.Info.exits) or {}
  if H.room.prev then
    for dir, id in pairs(exits) do
      if tonumber(id) == tonumber(H.room.prev) then return dir end
    end
  end
  for dir in pairs(exits) do return dir end
end

function H.gtfo(dir, why)
  local now = getEpoch()
  if H.gtfoAt and now - H.gtfoAt < 8 and not dir then return end   -- once per scare
  H.gtfoAt = now
  if H.sweep.active then H.stopSweep() end
  if bl and bl.active then expandAlias("bloom off") end
  dir = dir or wayBack()
  cecho("\n<white:red>  !!  GTFO  !!  <reset><red> " .. (why or "getting out") ..
        (dir and (" - heading <white>" .. dir) or " - no exit found!") .. "<reset>\n")
  if dir then
    for i = #H.q, 1, -1 do if H.q[i] == H.gtfoDir then table.remove(H.q, i) end end
    H.gtfoDir = dir
    table.insert(H.q, 1, dir)      -- moves wait for balance, so queue it first
    H.qTry()
  end
end

function H.gtfoCheck(hp)
  if not S.gtfo then return end
  local hunting = (bl and bl.active) or H.sweep.active
  if not hunting then return end
  local max = tonumber(gmcp.Char and gmcp.Char.Vitals and gmcp.Char.Vitals.maxhp)
  if not max or max == 0 then return end
  local pct = hp / max * 100
  if pct < S.gtfoAt then
    H.gtfo(nil, string.format("health at %d%%", math.floor(pct)))
  end
end

----------------------------------------------------------------------
-- Bloom's monster list, by typing instead of clicking
local function areaName() return gmcp.Room and gmcp.Room.Info and gmcp.Room.Info.area or "" end

local function findMobs(part, areaOnly)
  if not (db and bldb and bldb.denizens) then return {} end
  part = lower(part)
  local area = areaName()
  local out = {}
  for _, e in ipairs(db:fetch(bldb.denizens)) do
    local inArea = (e.areas or ""):find("," .. area .. ",", 1, true)
    if (not areaOnly or inArea) and (part == "" or lower(e.name):find(part, 1, true)) then
      table.insert(out, e)
    end
  end
  table.sort(out, function(a, b) return (a.prio or 0) > (b.prio or 0) end)
  return out
end

local function pick(part)
  -- prefer monsters seen in this area; fall back to all of them
  local list = findMobs(part, true)
  if #list == 0 then list = findMobs(part, false) end
  if #list == 0 then say("No monster in Bloom's list matches \"" .. part .. "\".") end
  return list
end

local function refresh()
  if bl and bl.room and bl.room.rebuildTargets then bl.room.rebuildTargets() end
end

function H.prioList()
  local list = findMobs("", true)
  say("Priorities in <yellow>" .. areaName() .. "<reset> (higher is attacked first)")
  if #list == 0 then cecho("   no monsters from this area in Bloom's list yet\n") end
  for _, e in ipairs(list) do
    local off = e.active == "false"
    cecho(string.format("   %s%3d<reset>  %s%s\n", off and "<dim_grey>" or "<yellow>", e.prio or 0,
      off and "<dim_grey>" or "", e.name .. (off and "  (ignored)" or "")))
  end
end

function H.setPrio(part, n)
  for _, e in ipairs(pick(part)) do
    db:set(bldb.denizens.prio, n, db:eq(bldb.denizens.name, e.name))
    say(e.name .. " priority " .. n .. ".")
  end
  refresh()
end

function H.first(part)
  local top = 0
  for _, e in ipairs(findMobs("", true)) do top = math.max(top, e.prio or 0) end
  local list = pick(part)
  if #list > 0 then H.setPrio(part, top + 1) end
end

function H.setActive(part, on)
  for _, e in ipairs(pick(part)) do
    db:set(bldb.denizens.active, on and "true" or "false", db:eq(bldb.denizens.name, e.name))
    say(e.name .. (on and " will be attacked again." or " won't be attacked."))
  end
  refresh()
end

function H.remove(part)
  for _, e in ipairs(pick(part)) do
    db:delete(bldb.denizens, db:eq(bldb.denizens.name, e.name))
    say("Removed " .. e.name .. " from Bloom's list.")
  end
  refresh()
end

----------------------------------------------------------------------
-- Commands
local function onoff(key, v, label)
  S[key] = (v == "on"); save()
  say(label .. " " .. (S[key] and "<green>on" or "<red>off"))
end

function H.huntgroup(cmd, name)
  cmd = lower(cmd)
  if cmd == "add" and name ~= "" then
    S.huntgroup[lower(name)] = name:sub(1, 1):upper() .. name:sub(2):lower(); save()
    say("Added " .. S.huntgroup[lower(name)] .. " to your huntgroup.")
  elseif (cmd == "remove" or cmd == "del") and name ~= "" then
    S.huntgroup[lower(name)] = nil; save()
    say("Removed " .. name .. ".")
  elseif cmd == "clear" then
    S.huntgroup = {}; save(); say("Huntgroup cleared.")
  else
    local list = {}
    for _, n in pairs(S.huntgroup) do table.insert(list, n) end
    table.sort(list)
    say("Huntgroup: " .. (#list > 0 and table.concat(list, ", ") or "nobody") ..
        "  <dim_grey>(huntgroup add|remove <name>, huntgroup clear)")
  end
end

function H.ignoreRoom(cmd, arg)
  cmd = lower(cmd)
  if cmd:match("^%d+$") then cmd, arg = "add", cmd end   -- huntignoreroom 12976
  local here = mmp and mmp.currentroom and tostring(mmp.currentroom)
  local function nameOf(id)
    local n = (id == here and gmcp.Room and gmcp.Room.Info and gmcp.Room.Info.name)
    if not n and roomExists(tonumber(id)) then n = getRoomName(tonumber(id)) end
    return n or "?"
  end
  -- "add <id>" / "remove <id>", or just "here" / "remove" for this room
  local id = arg and arg:match("^%d+$") or ((cmd == "here" or cmd == "add" or cmd == "remove") and here)
  if cmd == "here" or cmd == "add" then
    if not id then say("Which room? <white>huntignoreroom add <number><reset> (or stand in it: huntignoreroom here)") return end
    if not roomExists(tonumber(id)) then say("<yellow>Room " .. id .. " isn't on your map, but it's ignored anyway.") end
    S.ignoreRooms[id] = nameOf(id); save()
    say("Won't hunt in or walk to room " .. id .. " (" .. S.ignoreRooms[id] .. ").")
  elseif cmd == "remove" then
    if not id then say("Which room? <white>huntignoreroom remove <number>") return end
    if not S.ignoreRooms[id] then say("Room " .. id .. " wasn't ignored.") return end
    S.ignoreRooms[id] = nil; save(); say("Room " .. id .. " is back on.")
  elseif cmd == "clear" then
    S.ignoreRooms = {}; save(); say("Ignored rooms cleared.")
  else
    say("Ignored rooms:")
    local any = false
    for rid, name in pairs(S.ignoreRooms) do any = true; cecho("   " .. rid .. "  " .. name .. "\n") end
    if not any then cecho("   none\n") end
  end
end

----------------------------------------------------------------------
-- Register (safe to reload)
for _, id in ipairs(H.trigs or {}) do killTrigger(id) end
for _, id in ipairs(H.aliases or {}) do killAlias(id) end
for _, id in ipairs(H.handlers or {}) do killAnonymousEventHandler(id) end
H.trigs, H.aliases, H.handlers = {}, {}, {}
local function trig(p, fn) table.insert(H.trigs, tempRegexTrigger(p, fn)) end
local function alias(p, fn) table.insert(H.aliases, tempAlias(p, fn)) end
local function on(e, fn) table.insert(H.handlers, registerAnonymousEventHandler(e, fn)) end

-- Why isn't Bloom attacking? For everything in the room: what the game
-- calls it, whether it counts as a monster, and what Bloom's list says.
function H.why(quiet)
  local A = agrab
  local rows = {}
  for _, it in pairs((A and A.room) or {}) do
    local at = it.attrib or ""
    local status
    if not at:find("m") then
      status = "not a monster to the game (attrib '" .. at .. "') - Bloom never attacks these"
    elseif at:find("d") then
      status = "dead"
    elseif not (db and bldb and bldb.denizens) then
      status = "can't read Bloom's list"
    else
      local _, e = next(db:fetch(bldb.denizens, db:eq(bldb.denizens.name, it.name)))
      if e then
        status = e.active == "false" and "<orange>on Bloom's list but IGNORED<reset> (huntunignore)" or "<green>on Bloom's list<reset>"
      else
        -- a near miss: same name in other capitals, or a shorter version
        local near
        for _, d in pairs(db:fetch(bldb.denizens) or {}) do
          local dn, inn = (d.name or ""):lower(), it.name:lower()
          if dn == inn or (#dn > 3 and inn:find(dn, 1, true)) then near = d.name break end
        end
        status = near and ("<orange>not on the list - Bloom has \"" .. near .. "\" instead<reset> (it needs the exact name)")
          or "<orange>not on Bloom's list<reset>"
      end
    end
    if at:find("m") or not quiet then table.insert(rows, "   " .. it.name .. "  <dim_grey>-<reset> " .. status) end
  end
  return rows
end

-- Bloom switched on but nothing to attack? Say why.
function H.unknownCheck()
  if not (bl and bl.active and bl.room) then return end
  if bl.room.targets and #bl.room.targets > 0 then return end
  local rows = H.why(true)
  if #rows == 0 then return end
  say("Bloom's on, but has nothing it will attack here:")
  for _, r in ipairs(rows) do cecho(r .. "\n") end
end

alias([[^huntwhy$]], function()
  local rows = H.why(false)
  say(#rows > 0 and "What's here, and what Bloom makes of it:" or "Nothing in the room.")
  for _, r in ipairs(rows) do cecho(r .. "\n") end
end)
trig([[^\[Bloom\]: Bashing active!]], function() tempTimer(1, H.unknownCheck) end)
trig([[^(.+) (?:appears|looks) to be (.+)\.$]], function() H.onConsiderPhrase(matches[2], matches[3]) end)
trig([[^(.+) is worth (\d+) points? in the death and harmony challenges\.$]], function() H.onConsiderPoints(matches[2], matches[3]) end)
trig([[^Denizen Damage Dealt: (\d+) Total\.$]], function() H.onDamage(tonumber(matches[2])) end)
trig([[^You have slain (.+?)(?:, retrieving the corpse)?\.$]], function() H.onSlain(matches[2]) end)
trig([[^(\d+)h, (\d+)m, \d+e, \d+p(?:, \d+em)? ?(\w*)-]], function() H.onPrompt(matches[2], matches[3], matches[4]) end)
trig([[^You have recovered equilibrium\.$]], function() H.readyLine("EQUILIBRIUM") end)
trig([[^You have recovered balance on all limbs\.$]], function() H.readyLine("BALANCE") end)
-- Not enough power (or an ability still recovering)
trig([[^You find that you are not yet ready to perform that feat\.$]], function()
  if not S.lines then return end
  local pow = H.power()
  local ask = H.lastAsk
  local text
  if ask and pow and pow < ask.cost then
    text = string.format("REGAINING POWER: need %d more for %s (%d/%d)", ask.cost - pow, ask.name, pow, ask.cost)
  else
    text = "NOT READY YET: still recovering"
  end
  selectCurrentLine()
  replace("──  " .. text .. "  " .. string.rep("─", 8))
  setFgColor(220, 160, 60)
  deselect()
  resetFormat()
end)

on("gmcp.Room.Info", function() H.onRoom() end)
on("sysDataSendRequest", function(_, cmd)
  H.onSwing(cmd)
  local cost, name = H.costOf(cmd)
  if cost then H.lastAsk = { cost = cost, name = name, at = getEpoch() } end
end)
on("bloomwalker.finished", function() if H.sweep.active then H.stopSweep("finished") end end)
on("sysLoadEvent", function() tempTimer(2, H.installWalker) end)

alias([[^hunt( force)?$]], function()
  if not hasBloom() then say("Bloom isn't loaded.") return end
  if not bl.active and matches[2] == "" then
    local much = H.tooMuch()
    if much then say("Not starting: " .. much .. ". <white>hunt force<reset> to go anyway.") return end
  end
  expandAlias(bl.active and "bloom off" or "bloom on")
end)
alias([[^huntmax (\d+)$]], function()
  S.huntMax = tonumber(matches[2]); save()
  say(S.huntMax > 0 and ("Only starting rooms with " .. S.huntMax .. " monsters or fewer.") or "No monster-count limit.")
end)
alias([[^huntstrength (\d+)$]], function()
  S.huntStrength = tonumber(matches[2]); save()
  say(S.huntStrength > 0 and ("Only starting rooms where the monsters' ratings add up to " .. S.huntStrength .. " or less.") or "No strength limit.")
end)
alias([[^catalogue$]], function() H.catalogue() end)
alias([[^huntprio$]], function() H.prioList() end)
alias([[^huntprio (.+) (-?\d+)$]], function() H.setPrio(matches[2], tonumber(matches[3])) end)
alias([[^huntfirst (.+)$]], function() H.first(matches[2]) end)
alias([[^huntignore (.+)$]], function() H.setActive(matches[2], false) end)
alias([[^huntunignore (.+)$]], function() H.setActive(matches[2], true) end)
alias([[^huntremove (.+)$]], function() H.remove(matches[2]) end)
alias([[^huntrating$]], function()
  local list, seen = {}, {}
  local function add(name)
    if seen[name] then return end
    seen[name] = true
    local r, est = H.rating(name)
    table.insert(list, { name = name, r = r or 0, est = est, rec = S.mobhits[name], c = S.consider[name] })
  end
  for name in pairs(S.mobhits) do add(name) end
  for name in pairs(S.consider) do add(name) end
  table.sort(list, function(a, b) return a.r > b.r end)
  say("Monster ratings (1-20, about how many of your attacks to kill)")
  if #list == 0 then cecho("   none yet: they're learned as you kill things\n") end
  for _, e in ipairs(list) do
    local col = e.r >= 15 and "<red>" or e.r >= 8 and "<yellow>" or "<green>"
    local info = {}
    if e.rec then table.insert(info, string.format("~%.1f attacks, %d kills", e.rec.hits, e.rec.n)) end
    if S.mobhp[e.name] then table.insert(info, "~" .. commas(S.mobhp[e.name].hp) .. " health") end
    if e.c and e.c.phrase then table.insert(info, e.c.phrase) end
    if e.c and e.c.points then table.insert(info, e.c.points .. " pts") end
    cecho(string.format("   %s%s<reset>  %s <dim_grey>(%s)%s\n", col,
      e.r > 0 and string.format("%2d", e.r) or " ?", e.name, table.concat(info, ", "),
      e.est and "  estimated" or ""))
  end
end)
alias([[^hunt forget (.+)$]], function()
  local what = lower(matches[2])
  if what == "all" then S.mobhp, S.mobhits = {}, {}
  else S.mobhp[what], S.mobhits[what] = nil, nil end
  save()
  say("Forgot what I'd learned about " .. (what == "all" and "every monster" or what) .. ".")
end)
alias([[^hunt damage (sum|all|hide|panel)$]], function()
  S.dmgShow = matches[2]; save()
  say("Damage lines: " .. ({ sum = "hidden, one short total (3.9k dmg) on your prompt", all = "all shown",
                             hide = "hidden", panel = "hidden, last hit shown on the left panel" })[S.dmgShow])
end)
alias([[^hunt (deltas|lines|health) (on|off)$]], function()
  local labels = { deltas = "Prompt gains and losses", lines = "Ready lines", health = "Health estimate" }
  onoff(matches[2], matches[3], labels[matches[2]])
end)
alias([[^bash$]], function()
  local P = starlight.planes
  if P and (P.phase or (not H.sweep.active and P.here())) then   -- the elemental dream circuit
    if P.phase then P.stop() else P.start() end
    return
  end
  if H.sweep.active then H.stopSweep() else H.startSweep() end
end)
alias([[^bash report$]], function() H.report() end)
alias([[^huntgroup(?:\s+(\w+))?(?:\s+(\w+))?$]], function() H.huntgroup(matches[2] or "", matches[3] or "") end)
alias([[^huntignoreroom(?:\s+(\w+))?(?:\s+(\d+))?$]], function() H.ignoreRoom(matches[2] or "", matches[3]) end)
alias([[^huntfar (\d+)$]], function()
  S.farLimit = tonumber(matches[2]); save()
  say("Skipping rooms whose path leaves the area for " .. S.farLimit .. " rooms or more.")
end)
alias([[^progress$]], function() H.progress() end)
-- While hunting, a direction you type waits for balance and equilibrium
-- (and goes before Bloom's next attack). Otherwise it goes straight out.
H.DIRS = { n=1, ne=1, e=1, se=1, s=1, sw=1, w=1, nw=1, u=1, d=1, ["in"]=1, out=1,
  north=1, northeast=1, east=1, southeast=1, south=1, southwest=1, west=1, northwest=1, up=1, down=1 }
alias([[^(?i)(n|ne|e|se|s|sw|w|nw|u|d|in|out|north|northeast|east|southeast|south|southwest|west|northwest|up|down|enter(?:\s+.+)?)$]], function()
  local dir = matches[2]:lower()
  -- only while actually fighting something in this room; otherwise just go
  local fighting = bl and bl.active and currentTarget() ~= nil
  if not (S.moveQueue and fighting) then send(dir) return end
  -- one move at a time: the newest direction replaces an older one
  for i = #H.q, 1, -1 do
    if H.DIRS[H.q[i]] or H.q[i]:find("^enter") then table.remove(H.q, i) end
  end
  table.insert(H.q, 1, dir)
  if not H.qTry() then dim("moving " .. dir .. " when you're ready") end
end)
-- Chasing: a monster on the chase list that you're fighting leaves the
-- room ("A cow aimlessly wanders off to the southeast.") -> follow it.
function H.onLeave(who, dir)
  if not (bl and bl.active) then return end
  who = lower(who)
  local wanted = false
  for _, w in ipairs(S.chase) do if who:find(w, 1, true) then wanted = true end end
  if not wanted then return end
  dir = lower(dir):gsub("^the ", "")
  if not H.DIRS[dir] then return end
  -- not while gathering: that would pull you off the route
  local G = starlight.gather
  if G and G.active then return end
  dim("chasing " .. who .. " " .. dir)
  -- first in the queue, so it goes the moment you have balance and
  -- equilibrium (sent straight away it just bounces off)
  for i = #H.q, 1, -1 do if H.DIRS[H.q[i]] then table.remove(H.q, i) end end
  table.insert(H.q, 1, dir)
  H.qTry()
end
trig([[^(.+?) (?:aimlessly |slowly |quickly )?(?:wanders|flees|runs|trots|lumbers|scurries|bolts|gallops|ambles) (?:off )?to (?:the )?(\w+)\.$]],
  function() H.onLeave(matches[2], matches[3]) end)
alias([[^hunt chase(?:\s+(add|remove)\s+(.+))?$]], function()
  local op, w = matches[2], matches[3] and lower(matches[3])
  if op == "add" then table.insert(S.chase, w); save()
  elseif op == "remove" then
    for i, x in ipairs(S.chase) do if x == w then table.remove(S.chase, i) end end
    save()
  end
  say("Following when they run off: " .. (#S.chase > 0 and table.concat(S.chase, ", ") or "nothing") ..
      "  <dim_grey>(hunt chase add|remove <word>)")
end)
alias([[^hunt moves (on|off)$]], function()
  onoff("moveQueue", matches[2], "Waiting for balance to move while hunting")
end)
alias([[^qin (.+)$]], function()
  local c = matches[2]
  if c == "clear" or c == "off" then H.q = {}; say("Queue cleared.") return end
  table.insert(H.q, c)
  say("Queued: <white>" .. c .. "<reset>" .. (H.ready() and "" or "  <dim_grey>(waiting for balance and equilibrium)"))
  H.qTry()
end)
alias([[^qshow$]], function() H.qShow() end)
alias([[^gtfo(?:\s+(\w+))?(?:\s+(\d+))?$]], function()
  local a, b = matches[2], matches[3]
  if not a or a == "" then H.gtfo(nil, "you said so")
  elseif a == "on" or a == "off" then onoff("gtfo", a, "Automatic GTFO")
  elseif a == "at" and b then
    S.gtfoAt = tonumber(b); save(); say("GTFO below " .. S.gtfoAt .. "% health while hunting.")
  elseif a == "status" then
    say("Automatic GTFO is " .. (S.gtfo and "<green>on" or "<red>off") ..
        "<reset>, below " .. S.gtfoAt .. "% health while hunting. Way back: " .. (wayBack() or "none"))
  else H.gtfo(a, "you said so") end
end)
alias([[^progress reset$]], function() H.progressReset(); say("Progress reset.") end)

H.installWalker()
if not H.prog.started then H.progressReset() end
