--[[
  Starlight - Planes
  ----------------------------------------------------------------------
    trc / tre / tret / trp / tra
                             TRANSVERSE COSMIC / ELEMENTAL / ETHEREAL /
                             PRIME / ASTRAL (astral: from a cosmic nexus)
    tel                      TELEPORT NEXUS
    tel <name>               TELEPORT <name>
    teln                     TELEPORT NEXUS

    bash (on the elemental plane, from the Source of the Mystic River)
                             the dream circuit: down the Mystic River and
                             the falls, clear the Lake of Dreams, take the
                             whirlpool to the Great Starry Sea, clear the
                             starsuckers, then the whirlpool back to the
                             Source, where it stops. 'bash' again stops it.
                             (also: ebash)

  Light essence is yours to keep: Starlight never puts it in the pool
  by itself.
    essence pool [n]         put n (or all) of your light essence into the
                             Pool of Stars, one after another

  Pool of Stars links: each "You channel energy from your link" is
  counted on the line (link 7/20), and at the limit UNLINK POOL is sent
  for you. Below 15% power the pool feeds you dross instead: those links
  are just numbered, and the pool cuts you off itself at 15%.
    lp <n>                   LINK POOL, then unlink after n links
                             (lp alone: your usual limit)
    links                    how many so far
    links max <n>            the limit (default 20)
    links cmd <command>      send something else at the limit (default:
                             unlink pool) | links cmd off  (alert only)
    links reset              start the count again
--]]

starlight = starlight or {}
starlight.planes = starlight.planes or {}
local P = starlight.planes
local W = starlight.walk

P.SOURCE, P.FALLS = 4658, 4683
P.LAKE, P.SEA = 4677, 4684
P.COSMIC_POOL = 4555

P.file = getMudletHomeDir() .. "/starlight_planes.lua"
if not P.S then
  P.S = {}
  if io.exists(P.file) then table.load(P.file, P.S) end
end
local S = P.S
S.whirl = S.whirl or {}      -- area id -> room with a whirlpool (learned as you go)
local function save() table.save(P.file, S) end
local function say(msg) starlight.put("<white>[<cyan>planes<white>]<reset> " .. msg) end

local DREAM = {
  ["The Source of the Mystic River"] = true, ["The Mystic River"] = true,
  ["Before the Mystic Falls"] = true, ["Down the Mystic Falls"] = true,
  ["Under the Mystic Falls"] = true, ["The Lake of Dreams"] = true,
  ["The Great Starry Sea"] = true, ["A small island of silver sand"] = true,
}

function P.here() return DREAM[W.roomName()] or false end

local function areaOf(id) return id and roomExists(id) and getRoomArea(id) end

----------------------------------------------------------------------
-- The dream circuit
P.phase = P.phase or nil

function P.start()
  P.phase = "river"
  P.started = getEpoch()
  if bl and not bl.active then expandAlias("bloom on") end
  say("Heading down the Mystic River. <white>bash<reset> again to stop.")
  P.riverStep()
end

function P.stop(msg)
  starlight.walk.cancel()
  local wasSweeping = starlight.hunt and starlight.hunt.sweep and starlight.hunt.sweep.active
  P.phase = nil
  if wasSweeping then starlight.hunt.stopSweep() end
  say(msg or "Dream circuit stopped.")
end

-- Down the river: down, south, southwest, southeast. Never back up.
function P.riverStep()
  if P.phase ~= "river" then return end
  local name = W.roomName()
  if name == "Under the Mystic Falls" or W.here() == P.FALLS then
    P.phase = "lake"
    say("At the falls. Clearing the Lake of Dreams.")
    return starlight.hunt.startSweep()
  end
  if W.fighting() then return end            -- 'bloom room cleared' brings us back
  local exits = (gmcp.Room.Info and gmcp.Room.Info.exits) or {}
  for _, dir in ipairs({ "d", "down", "s", "south", "sw", "southwest", "se", "southeast" }) do
    if exits[dir] then return W.step(dir) end
  end
  P.stop("Lost on the river (no way down from here).")
end

-- Learn where the whirlpools are
function P.onItems()
  local d = gmcp.Char.Items.List
  if not (d and d.location == "room") then return end
  for _, it in ipairs(d.items or {}) do
    if (it.name or ""):lower():find("whirlpool", 1, true) then
      local area = areaOf(W.here())
      if area and S.whirl[area] ~= W.here() then S.whirl[area] = W.here(); save() end
    end
  end
end

local function whirlpoolFor(defaultRoom)
  local area = areaOf(W.here())
  return (area and S.whirl[area]) or defaultRoom
end

function P.goWhirl(defaultRoom, nextPhase)
  local room = whirlpoolFor(defaultRoom)
  P.phase = nextPhase
  P.whirlRoom = room
  say("Area clear. Off to the whirlpool.")
  if W.here() == room then send("enter whirlpool") else mmp.gotoRoom(room) end
end

-- A sweep just finished
function P.onSweepDone()
  if P.phase == "lake" then
    P.goWhirl(4673, "toSea")
  elseif P.phase == "sea" then
    P.goWhirl(4685, "out")
  end
end

function P.onRoom()
  local here, name = W.here(), W.roomName()

  -- essence into the cosmic pool
  -- (essence is never put in the pool by itself: only when you ask,
  -- with essence pool)

  if not P.phase then return end
  if P.phase == "river" then
    P.riverStep()
  elseif (P.phase == "toSea" or P.phase == "out") and here == P.whirlRoom then
    send("enter whirlpool")
    P.whirlRoom = nil
  elseif P.phase == "toSea" and (name == "The Great Starry Sea" or name == "A small island of silver sand")
         and here ~= P.whirlRoom then
    P.phase = "sea"
    say("In the Great Starry Sea. Clearing the starsuckers.")
    starlight.hunt.startSweep()
  elseif P.phase == "out" and (here == P.SOURCE or name == "The Source of the Mystic River") then
    P.phase = nil
    say(string.format("Dream circuit done in %d minutes. You're at the Source: <white>trc<reset> to drop your essence.",
      math.floor((getEpoch() - (P.started or getEpoch())) / 60)))
    if bl and bl.active then expandAlias("bloom off") end
  elseif (P.phase == "lake" or P.phase == "sea") and name == "The Source of the Mystic River" then
    -- thrown back up to the Source mid-circuit: walk down again
    say("Back at the Source. Walking down again.")
    if starlight.hunt.sweep.active then starlight.hunt.stopSweep() end
    P.phase = "river"
    P.riverStep()
  end
end

----------------------------------------------------------------------
-- Essence into the cosmic Pool of Stars
function P.essenceCount()
  local n = 0
  local inv = (bl and bl.inv and bl.inv.inventory) or {}
  for _, it in pairs(inv) do
    local name = (it.name or ""):lower()
    if name:find("essence", 1, true) then
      n = n + (tonumber(name:match("^(%d+) ")) or 1)
    end
  end
  return n
end

function P.depositEssence(want)
  if P.depositing then return end
  local n = P.essenceCount()
  if n == 0 then say("You aren't carrying any light essence."); return end
  if want and want < n then n = want end
  P.depositing = true
  say("Putting " .. n .. " essence in the pool.")
  local H = starlight.hunt
  for i = 1, math.min(n, 50) do
    if H and H.q then table.insert(H.q, "put essence in pool")
    else send("put essence in pool") end
  end
  if H and H.qTry then H.qTry() end
  tempTimer(10, function() P.depositing = false end)
end

----------------------------------------------------------------------
-- Pool of Stars links
S.linkMax = S.linkMax or 20
if S.linkCmd == nil then S.linkCmd = "unlink pool" end
P.links = P.links or 0

-- A new link starts with "You lay your hands upon the Pool of Stars". It's
-- a normal link unless the next line says you tapped the dross reservoir
-- (below 15% power the pool tops you up from dross, and cuts you off by
-- itself at 15%).
function P.onStart()
  P.links, P.reservoir, P.linked = 0, "pool", true
  P.target = P.nextTarget or S.linkMax
end

function P.onTap(reservoir)
  P.reservoir = (reservoir or ""):lower()
  if P.reservoir == "dross" then
    say("Drawing dross power until you're back to 15% - the pool cuts you off itself then." ..
      (P.nextTarget and (" Your " .. P.nextTarget .. "-link count starts on the next link.") or ""))
  end
end

function P.onSevered()
  P.linked = false
  say("Pool link closed after " .. P.links .. (P.reservoir == "dross" and " dross" or "") ..
    " link" .. (P.links == 1 and "" or "s") .. ".")
  P.links, P.reservoir = 0, nil
end

function P.onLink()
  P.links = P.links + 1
  if P.reservoir == "dross" then
    cecho(string.format("  <dim_grey>[dross link %d]<reset>", P.links))
    return
  end
  local n, max = P.links, P.target or S.linkMax
  local col = n >= max and "red" or (n >= max - 3 and "orange" or "dim_grey")
  cecho(string.format("  <%s>[link %d/%d]<reset>", col, n, max))
  if n == max then
    P.nextTarget = nil
    -- unlink straight away, then show the banner
    if S.linkCmd and P.linked then send(S.linkCmd, false); P.linked = false end
    tempTimer(0, function() cecho("\n<black:red> ✦ " .. max .. " LINKS - UNLINKED ✦ <reset>\n") end)
  elseif n > max then
    tempTimer(0, function() cecho("\n<white:red> STILL LINKED (" .. n .. ") - UNLINK POOL <reset>\n") end)
  end
end

----------------------------------------------------------------------
-- Register (safe to reload)
for _, id in ipairs(P.trigs or {}) do killTrigger(id) end
P.trigs = {
  tempRegexTrigger([[^You lay your hands upon the Pool of Stars and feel the latent power within]], function() P.onStart() end),
  tempRegexTrigger([[^You have tapped into the (.+) power reservoir\.$]], function() P.onTap(matches[2]) end),
  tempRegexTrigger([[^(?:Your link to the Pool of Stars is severed|You sever your link from the Pool of Stars)]], function() P.onSevered() end),
  tempRegexTrigger([[^You channel energy from your link with the Pool of Stars\.$]], function() P.onLink() end),
}
for _, id in ipairs(P.aliases or {}) do killAlias(id) end
for _, id in ipairs(P.handlers or {}) do killAnonymousEventHandler(id) end
P.aliases, P.handlers = {}, {}
local function alias(p, fn) table.insert(P.aliases, tempAlias(p, fn)) end
alias([[^essence pool(?: (\d+))?$]], function()
  P.depositing = false
  P.depositEssence(tonumber(matches[2]))
end)
local function on(e, fn) table.insert(P.handlers, registerAnonymousEventHandler(e, fn)) end

alias([[^trc$]],  function() send("transverse cosmic") end)
alias([[^tre$]],  function() send("transverse elemental") end)
alias([[^tret$]], function() send("transverse ethereal") end)
alias([[^trp$]],  function() send("transverse prime") end)
alias([[^tra$]],  function() send("transverse astral") end)
alias([[^links$]], function() say("Links: " .. P.links .. "/" .. (P.target or S.linkMax) ..
  (S.linkCmd and (" - at " .. S.linkMax .. " it sends: " .. S.linkCmd) or " - no disconnect command set (links cmd <command>)")) end)
alias([[^links max (\d+)$]], function() S.linkMax = tonumber(matches[2]); save(); say("Link limit: " .. S.linkMax) end)
alias([[^links cmd (.+)$]], function()
  if matches[2] == "off" then S.linkCmd = false else S.linkCmd = matches[2] end
  save(); say(S.linkCmd and ("At the limit it sends: " .. S.linkCmd) or "Alert only at the limit.")
end)
alias([[^links reset$]], function() P.links = 0; say("Link count reset.") end)
-- lp 20: link to the pool and unlink after 20 links (lp alone: your usual limit)
alias([[^lp(?:\s+(\d+))?$]], function()
  P.nextTarget = tonumber(matches[2]) or S.linkMax
  send("link pool")
  say("Linking - unlinking after " .. P.nextTarget .. " links.")
end)
alias([[^teln$]], function() send("teleport nexus") end)
alias([[^tel(?:\s+(\w+))?$]], function()
  send(matches[2] and ("teleport " .. matches[2]) or "teleport nexus")
end)
alias([[^ebash$]], function() if P.phase then P.stop() else P.start() end end)

on("gmcp.Room.Info", P.onRoom)
on("gmcp.Char.Items.List", P.onItems)
on("bloom room cleared", function() if P.phase == "river" then P.riverStep() end end)
on("bloomwalker.finished", function() tempTimer(1, P.onSweepDone) end)
