--[[
  Starlight - Vanquish the Verasavir Ghosts
  ----------------------------------------------------------------------
    vv                   do the whole quest (you need a cow corpse first)
    vv <step>            start from a step: hunt, rynak, guardian, crystal,
                         jar, bag, finish
    vv check             what you're carrying and what's still missing
    vv stop              stop (stops Bloom too)

  1. hunt      Bloom walks every room in the valley (nothing skipped),
               then again if anything's still missing: 20 ghostly
               wolves, a grey wolf, a red fox and a large python
  2. rynak     greet Rynak, take the quest, then GIVE WOLF TO RYNAK until
               he says twenty (the grey and black fiend wolves he hands
               back are just ignored)
  3. guardian  kill the bestial guardian at the impasse (fills the crystal)
  4. crystal   give Rynak the RED crystal (never your heating crystal),
               say yes to helping further, take the jar
  5. jar       fox-hunter: jar, grey wolf, then fox -> jar of blood
  6. bag       leather-worker at the firepit: cow; then find him (firepit
               or his hut), wait until the bag is ready ("I await a python as
               payment"), and only then the python -> leather bag (picks up where it left
               off if the cow's already handed over)
  7. finish    Rynak: jar and bag, finish the ritual, then push the tree
               and put the package in the hole

  Bloom needs these monsters added (BLOOM ADD): ghostly wolf, grey wolf,
  black fiend wolf, red fox, large python and bestial guardian.
--]]

starlight = starlight or {}
starlight.vera = starlight.vera or {}
local V = starlight.vera
local K = starlight.qk

V.ROOM = { rynak = 9163, guardian = 9193, foxhunter = 9198, firepit = 9200, workshop = 9201, hole = 9172 }
V.STEPS = { "hunt", "rynak", "guardian", "crystal", "jar", "bag", "finish" }

-- (matches "the corpse of a ghostly wolf" and piles like "20 corpses of a ghostly wolf")
local GHOST, GREY, FOX = "of a ghostly wolf", "of a grey wolf", "of a red fox"
local PYTHON, COW = "of a large python", "of a cow"

local function need()
  local missing = {}
  if K.count(GHOST) < 20 then table.insert(missing, (20 - K.count(GHOST)) .. " ghostly wolves") end
  if K.count(GREY) < 1 then table.insert(missing, "a grey wolf") end
  if K.count(FOX) < 1 then table.insert(missing, "a red fox") end
  if K.count(PYTHON) < 1 then table.insert(missing, "a large python") end
  return missing
end

local function refresh()
  K.refreshInv()
end

function V.check()
  K.name = "vv"
  K.say(string.format("Carrying: %d ghostly wolves, %d grey wolves, %d foxes, %d pythons, %d cows",
    K.count(GHOST), K.count(GREY), K.count(FOX), K.count(PYTHON), K.count(COW)))
  local m = need()
  if K.count(COW) < 1 then table.insert(m, "a cow (from the highway)") end
  cecho("   " .. (#m > 0 and ("still need: " .. table.concat(m, ", ")) or "<green>ready to hand in!") .. "\n")
  -- Bloom needs to know these monsters
  if db and bldb and bldb.denizens then
    local missingDb = {}
    for _, n in ipairs({ "a ghostly wolf", "a grey wolf", "a black fiend wolf", "a red fox", "a large python", "a bestial guardian" }) do
      if not next(db:fetch(bldb.denizens, db:eq(bldb.denizens.name, n))) then table.insert(missingDb, n) end
    end
    if #missingDb > 0 then cecho("   <yellow>Bloom doesn't know: " .. table.concat(missingDb, ", ") .. " (BLOOM ADD them)<reset>\n") end
  end
end

-- The crystal turns red without the game renaming it in your inventory list,
-- so remember which one it was
if V.trig then killTrigger(V.trig) end
V.trig = tempRegexTrigger([[absorbs into the crystal you\s*(?:are carrying)?]], function()
  local id = K.find("small white crystal") or K.find("white crystal")
  if id then V.redId = id; K.inv[id] = "a red crystal" end
end)
local function redCrystal()
  if V.redId and K.inv[V.redId] then return V.redId end
  return K.find("red crystal") or K.find("white crystal")
end

----------------------------------------------------------------------
local step = {}

function step.hunt()
  for round = 1, 6 do
    local m = need()
    if #m == 0 then K.say("Got everything from the valley.") return true end
    K.say("Round " .. round .. ": still need " .. table.concat(m, ", ") .. ". Bloom's walking every room.")
    starlight.hunt.startSweep({ everywhere = true })
    -- let the walk go all the way round, even once you have enough
    if not K.waitFor("bloomwalker.finished", 1200) then K.say("<red>The sweep took too long.") return false end
    refresh()
  end
  local m = need()
  if #m > 0 then K.say("<red>Still missing " .. table.concat(m, ", ") .. " after 6 rounds.") end
  return #m == 0
end

function step.rynak()
  if bl and bl.active then expandAlias("bloom off") end
  if not K.go(V.ROOM.rynak) then return false end
  K.act("greet rynak")
  if K.wait({ [[^\s*\[1\] \(say\) Yes, I will help you with the ghost wolves\.]] }, 6) then
    send("1")
    K.wait({ [[^You have received a quest!]] }, 6)
  end
  -- Hand over "wolf" until he says twenty. He hands back the grey and
  -- black fiend wolves; those are ignored.
  local refused = 0
  for _ = 1, 60 do
    K.act("give wolf to rynak")
    local r, m = K.wait({ [[That is twenty]], [[That's (\d+) so far]], [[No, I don't want that]],
      [[^You hold no ]], [[^You detect nothing here]] }, 6)
    if r == 1 then
      K.wait({ [[gives you a small white crystal]] }, 4)
      K.say("<green>Twenty wolves handed in.")
      refresh()
      return true
    elseif r == 2 then
      refused = 0
      K.say("Rynak has " .. m[2] .. ".")
    elseif r == 3 then
      refused = refused + 1
      K.wait({ [[back to you\.]] }, 3)
      if refused >= 8 then K.say("<red>He keeps handing wolves back - no ghostly ones left?") return false end
    elseif r == 4 then
      K.say("<red>Out of wolf corpses before twenty.") return false
    elseif r == 5 then
      K.say("<red>Rynak isn't here.") return false
    else
      K.say("<red>No answer from Rynak.") return false
    end
  end
  return false
end

function step.guardian()
  if redCrystal() and V.redId then K.say("Crystal's already red.") return true end
  if not K.go(V.ROOM.guardian) then return false end
  expandAlias("bloom on")
  local ok = K.wait({ [[absorbs into the crystal]] }, 120)
  if not ok then
    expandAlias("bloom off")
    K.say("<red>The guardian didn't fall (is it in Bloom's list?).")
    return false
  end
  -- let Bloom scoop the corpse and get balance back before walking off
  K.wait({ [[^You suddenly scoop up]] }, 3)
  expandAlias("bloom off")
  return true
end

function step.crystal()
  if not K.go(V.ROOM.rynak) then return false end
  local id = redCrystal()
  if not id then K.say("<red>No red crystal - kill the guardian first.") return false end
  K.act("give " .. id .. " to rynak")
  local r = K.wait({ [[Do you wish to help us further\?]], [[No, I don't want that]], [[^You hold no ]] }, 12)
  if r == 2 then
    K.wait({ [[back to you\.]] }, 3)
    K.say("<red>That wasn't the red crystal. Try <white>give crystal to rynak<reset>, then <white>vv jar<reset>.")
    return false
  elseif r ~= 1 then
    K.say("<red>Rynak didn't take the crystal.") return false
  end
  V.redId = nil
  send("say yes")
  if not K.wait({ [[gives you a simple glass jar]] }, 8) then return false end
  refresh()
  return true
end

function step.jar()
  if not K.go(V.ROOM.foxhunter) then return false end
  if not K.give("glass jar", "hunter") then K.say("<red>No glass jar.") return false end
  K.wait({ [[Bring me the\s+corpse of a grey wolf|Bring me the$]] }, 6)
  if not K.give(GREY, "hunter") then K.say("<red>No grey wolf corpse.") return false end
  K.wait({ [[Bring me a dead fox]] }, 15)
  if not K.give(FOX, "hunter") then K.say("<red>No fox corpse.") return false end
  return K.wait({ [[hands you a jar of blood]] }, 8) ~= nil
end

-- give something to the leather-worker ("taurian" is the name that works)
local NOONE = [[^(?:Ahh, I am truly sorry, but I do not see anyone by that name here|You detect nothing here by that name|I do not recognize anything called that here)]]
local function giveWorker(text)
  local id = K.find(text)
  if not id then return false end
  for _, who in ipairs({ "taurian", "worker" }) do
    send("give " .. id .. " to " .. who)
    local r = K.wait({ [[^You give ]], NOONE }, 5)
    if r == 1 then return true end
  end
  return false
end

-- is the leather-worker in this room? (glance and watch for him)
local function workerHere()
  local seen = false
  local id = tempRegexTrigger([[taurian leather-worker]], function() seen = true end)
  send("glance", false)
  K.waitFor("starlight prompt", 3)
  killTrigger(id)
  return seen
end

-- go to wherever he is: the firepit first, then his hut
local function findWorker()
  for _, room in ipairs({ V.ROOM.firepit, V.ROOM.workshop }) do
    if K.go(room) and workerHere() then return room end
  end
  return nil
end

function step.bag()
  if K.find("leather bag") then K.say("Already have the bag.") return true end
  if K.count(COW) >= 1 then
    if not K.go(V.ROOM.firepit) then return false end
    send("say bag")
    K.wait({ [[make quite a bag from the hide of a cow]] }, 5)
    if not giveWorker(COW) then K.say("<red>Couldn't give the cow.") return false end
    -- he takes it to his hut, comes back and asks for a python
    K.wait({ [[Bring me a python|python in return]] }, 45)
  else
    K.say("No cow left - assuming you've already handed it over.")
  end
  if K.count(PYTHON) < 1 then K.say("<red>No python corpse.") return false end
  -- he goes back and forth between the firepit and his hut to the southwest,
  -- so look for him in both and talk to him wherever he is. The python only
  -- goes over once the bag is ready ("I await a python as payment for this
  -- bag"): given any earlier, he just pays you gold for it and keeps it.
  K.say("Waiting for the leather-worker to finish the bag...")
  local ready = false
  for _ = 1, 8 do
    local where = findWorker()
    if where then
      send("say bag")
      local r = K.wait({ [[I await a python as payment for this bag]],
                         [[make quite a bag from the hide of a cow]] }, 5)
      if r == 1 then ready = true break end
      if r == 2 then K.say("<red>He hasn't had the cow yet.") return false end
    end
    -- not ready: wait until he's cut up the cow (or a little while), then ask again
    K.wait({ [[he has diced the cow apart]], [[the skin hanging from the ceiling]] }, 20)
  end
  if not ready then K.say("<red>The bag never got made.") return false end
  if not giveWorker(PYTHON) then K.say("<red>Couldn't give the python.") return false end
  K.wait({ [[you can have this bag now|hands you a well crafted leather bag]] }, 6)
  refresh()
  return true
end

function step.finish()
  if not K.go(V.ROOM.rynak) then return false end
  if not K.give("jar of blood", "rynak") then K.give("glass jar", "rynak") end
  K.wait({ [[make me a small leather bag]] }, 8)
  if not K.give("leather bag", "rynak") then K.say("<red>No leather bag.") return false end
  if K.wait({ [[Are you willing to finish the ritual\?]] }, 12) then send("say yes") end
  K.wait({ [[gives you the leather bag]] }, 20)
  if not K.go(V.ROOM.hole) then return false end
  K.act("push tree")
  K.act("put package in hole")
  if K.wait({ [[You have completed the Vanquish the Verasavir Ghosts quest]] }, 20) then
    K.say("<green>Quest complete!")
  end
  return true
end

function V.start(from)
  K.run("vv", function()
    refresh()
    if K.count(COW) < 1 and not K.find("leather bag") and from ~= "finish" then
      K.say("<yellow>No cow corpse - fine if you've already given it to the leather-worker.")
    end
    local started = not from
    for _, name in ipairs(V.STEPS) do
      if name == from then started = true end
      if started then
        K.say("Step: <white>" .. name)
        if not step[name]() then
          K.say("Stopped at <white>" .. name .. "<reset>. Sort it out, then <white>vv " .. name .. "<reset>.")
          return
        end
      end
    end
  end)
end

function V.stop()
  K.name = "vv"
  local running = K.co ~= nil
  if running then K.stop() end
  local H = starlight.hunt
  if H and H.sweep and H.sweep.active then H.stopSweep() end
  if bl and bl.active then expandAlias("bloom off") end
  pcall(function() if mmp and mmp.stop then mmp.stop() end end)
  K.say(running and "Stopped." or "Nothing running (Bloom's off).")
end

----------------------------------------------------------------------
for _, id in ipairs(V.aliases or {}) do killAlias(id) end
if V.alias then killAlias(V.alias); V.alias = nil end
V.aliases = {
  tempAlias([[^vv(?:\s+(\w+))?$]], function()
    local a = matches[2]
    if a == "check" then return V.check() end
    if a == "stop" then return V.stop() end
    if a and not step[a] then
      K.name = "vv"
      K.say("Steps: " .. table.concat(V.STEPS, ", ") .. "  (or vv check, vv stop)")
      return
    end
    V.start(a)
  end),
  -- the old name still works
  tempAlias([[^verasavir(?:\s+(\w+))?$]], function() expandAlias("vv" .. (matches[2] and (" " .. matches[2]) or "")) end),
}
