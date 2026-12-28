--[[
  Starlight - Rings (enchanted jewellery for your defences)
  ----------------------------------------------------------------------
    rings               probe every ring you're wearing and show a table:
                        its enchantment, charges left, and months until it
                        crumbles. Empty ones and ones about to decay are
                        flagged.
    rings recharge      in a shop that sells energy cubes: picks the cube
                        with the most stock and recharges every ring that
                        isn't full (about 3 gold a charge)
    rings warn <n>      flag rings with n months or less left (default 3)
    II RING             (the game's own list) now shows each ring's
                        enchantment and charges at the end of its line
    rings cube <id>     your own energy cube (once you have one): rings are
                        then topped up from it by themselves when low
    rings cube off      stop doing that

  Every time a ring is rubbed it counts down; at 2 charges left you get a
  warning. If DEFUP skips enchantments, those rings are flagged empty.

  Your DEFUP rubs these rings, so an empty ring means a missing defence.
--]]

starlight = starlight or {}
starlight.rings = starlight.rings or {}
local R = starlight.rings
local K = starlight.qk

R.file = getMudletHomeDir() .. "/starlight_rings.lua"
if not R.S then
  R.S = {}
  if io.exists(R.file) then table.load(R.file, R.S) end
end
local S = R.S
S.rings = S.rings or {}          -- id -> { name, spell, charges, max, months, at }
S.warnMonths = S.warnMonths or 3
S.lowAt = S.lowAt or 2
local function save() table.save(R.file, S) end
local function say(msg) starlight.put("<white>[<gold>rings<white>]<reset> " .. msg) end

-- Rings you're wearing, from the game data (attrib "w" = worn)
R.inv = R.inv or {}
function R.onInv()
  local d = gmcp.Char.Items.List
  if not (d and d.location == "inv") then return end
  R.inv = {}
  for _, it in ipairs(d.items or {}) do
    local name = (it.name or ""):lower()
    if (it.attrib or ""):find("w", 1, true) and (name:find("ring", 1, true) or name:find("band", 1, true)) then
      table.insert(R.inv, { id = tostring(it.id), name = it.name })
    end
  end
end

----------------------------------------------------------------------
-- Probe each ring
local function probeOne(ring)
  local rec = { name = ring.name, at = os.time() }
  local trigs = {}
  table.insert(trigs, tempRegexTrigger([[^It is enchanted with the (\w+) spell, holding (\d+) charges out of (\d+)\.$]],
    function() rec.spell, rec.charges, rec.max = matches[2], tonumber(matches[3]), tonumber(matches[4]) end))
  table.insert(trigs, tempRegexTrigger([[^It has (\d+) months? of usefulness left\.$]],
    function() rec.months = tonumber(matches[2]) end))
  send("probe " .. ring.id, false)
  K.wait({ [[^It has the following aliases:]] }, 5)
  for _, id in ipairs(trigs) do killTrigger(id) end
  S.rings[ring.id] = rec
end

function R.show()
  local list = {}
  for id, r in pairs(S.rings) do table.insert(list, { id = id, r = r }) end
  table.sort(list, function(a, b) return (a.r.months or 999) < (b.r.months or 999) end)
  say("Your rings  <dim_grey>(soonest to crumble first)")
  for _, e in ipairs(list) do
    local r = e.r
    local charges = r.spell and string.format("%2d/%d", r.charges or 0, r.max or 10) or "  - "
    local ccol = not r.spell and "<dim_grey>" or (r.charges == 0 and "<red>") or (r.charges < (r.max or 10) and "<yellow>") or "<green>"
    local months = r.months and (r.months .. " mo") or "lasts"
    local mcol = (r.months and r.months <= S.warnMonths) and "<red>" or "<grey>"
    local flags = {}
    if r.spell and r.charges == 0 then table.insert(flags, "<red>EMPTY") end
    if r.months and r.months <= S.warnMonths then table.insert(flags, "<red>replace soon") end
    cecho(string.format("   %-8s %s%-6s<reset> %-13s %s%-7s<reset> %s  %s\n", e.id, ccol, charges,
      r.spell or "(no spell)", mcol, months, r.name or "", table.concat(flags, " ")))
  end
  if #list == 0 then cecho("   nothing yet - type <white>rings<reset>\n") end
end

function R.check(andThen)
  K.run("rings", function()
    K.refreshInv()
    if #R.inv == 0 then say("You don't seem to be wearing any rings.") return end
    S.rings = {}
    for _, ring in ipairs(R.inv) do probeOne(ring) end
    save()
    R.show()
    if andThen then andThen() end
  end)
end

----------------------------------------------------------------------
-- Recharge from the shop's energy cubes
function R.recharge()
  K.run("rings", function()
    -- which rings need it?
    local todo = {}
    for id, r in pairs(S.rings) do
      if r.spell and (r.charges or 0) < (r.max or 10) then table.insert(todo, id) end
    end
    if #todo == 0 then say("Every ring is full. (Type <white>rings<reset> to re-check.)") return end
    -- find the cube with the most stock
    local cubes = {}
    local t = tempRegexTrigger([[^\s*(cube\d+): Enchantment Recharges\s+(\d+)\s+(\d+)gp]], function()
      table.insert(cubes, { id = matches[2], stock = tonumber(matches[3]) })
    end)
    send("wares cube", false)
    K.waitFor("gmcp.Char.Vitals", 3)   -- the prompt after the list
    killTrigger(t)
    table.sort(cubes, function(a, b) return a.stock > b.stock end)
    local cube = cubes[1]
    if not cube then say("No energy cubes for sale here - find a shop that sells them.") return end
    say("Using " .. cube.id .. " (" .. cube.stock .. " charges in stock).")
    -- one command does them all (no balance or equilibrium needed)
    send("recharge all from " .. cube.id, false)
    K.wait({ [[^You pay (\d+) gold to recharge]], [[may not be charged any further]],
             [[nothing to recharge|not enough energy]] }, 6)
    for _, id in ipairs(todo) do S.rings[id].charges = S.rings[id].max or 10 end
    save()
    say("Done. Your next <white>defup<reset> will use the fresh charges.")
    R.show()
  end)
end

----------------------------------------------------------------------
-- Counting down as rings are used
local SPELL_NAMES = { ["water breathing"] = "waterbreathe" }

local function spellKey(name)
  name = name:lower():gsub(" enchantment$", "")
  return SPELL_NAMES[name] or name
end

-- The ring that a RUB of this spell uses (the first with charges)
local function ringFor(spell)
  local fallback
  for id, r in pairs(S.rings) do
    if r.spell == spell then
      if (r.charges or 0) > 0 then return id, r end
      fallback = fallback or id
    end
  end
  return fallback, fallback and S.rings[fallback]
end

function R.topUp(id)
  if not S.cube then return end
  local cmd = "recharge " .. id .. " from " .. S.cube
  local H = starlight.hunt
  if H and H.q then table.insert(H.q, cmd); H.qTry() else send(cmd) end
end

function R.onRub(spell)
  spell = spellKey(spell)
  local id, r = ringFor(spell)
  if not r then return end                         -- not a ring we've checked yet
  r.charges = math.max((r.charges or 1) - 1, 0)
  save()
  if r.charges <= S.lowAt then
    cecho(string.format("\n<white:dark_orange> RING <reset><orange> %s ring is down to %d charge%s%s<reset>\n",
      spell, r.charges, r.charges == 1 and "" or "s",
      S.cube and " - topping it up from your cube" or " - time to rings recharge"))
    if S.cube then R.topUp(id) end
  else
    cecho(string.format("\n<dim_grey>[rings] %s: %d left<reset>", spell, r.charges))
  end
end

-- DEFUP: "Skipped 5 you can't raise right now: Kingdom Enchantment, ... and Beauty Enchantment."
function R.onSkipped(list)
  local empty = {}
  list = list:gsub(", and ", ", "):gsub(" and ", ", ")
  for name in list:gmatch("[^,]+") do
    name = name:match("^%s*(.-)%s*$")
    local spell = spellKey(name)
    local id = ringFor(spell)
    if id or name:lower():find("enchantment", 1, true) or SPELL_NAMES[name:lower()] then
      table.insert(empty, spell)
      if id then S.rings[id].charges = 0 end
      if id and S.cube then R.topUp(id) end
    end
  end
  if #empty > 0 then
    save()
    cecho("\n<white:dark_orange> RINGS EMPTY <reset><orange> " .. table.concat(empty, ", ") ..
      (S.cube and " - recharging from your cube, then DEFUP again" or " - find a cube shop and type rings recharge") .. "<reset>\n")
  end
end

if R.trigs then for _, id in ipairs(R.trigs) do killTrigger(id) end end
R.trigs = {
  tempRegexTrigger([[with 'RUB (\w+)'\.?$]], function() R.onRub(matches[2]) end),
  tempRegexTrigger([[Skipped \d+ you can't raise right now: (.+)\.$]], function() R.onSkipped(matches[2]) end),
  tempRegexTrigger([[^You pay \d+ gold to recharge .+ with (\d+) charges]], function() end),
  -- II RING (or II, INV...): add the enchantment of each ring to the end of its line
  tempRegexTrigger([[^"(?:ring|band)(\d+)"\s]], function()
    local r = S.rings[matches[2]]
    if not r then return end
    local tag
    if r.spell then
      local col = (r.charges or 0) == 0 and "<red>" or (r.charges or 0) <= S.lowAt and "<orange>" or "<orchid>"
      tag = string.format("  %s%s %d/%d<reset>", col, r.spell, r.charges or 0, r.max or 10)
    else
      tag = "  <dim_grey>no spell<reset>"
    end
    if r.months and r.months <= S.warnMonths then tag = tag .. " <red>(" .. r.months .. " mo)<reset>" end
    moveCursor(#getCurrentLine(), getLineNumber())
    cinsertText(tag)
  end),
}

----------------------------------------------------------------------
for _, id in ipairs(R.handlers or {}) do killAnonymousEventHandler(id) end
for _, id in ipairs(R.aliases or {}) do killAlias(id) end
R.handlers = { registerAnonymousEventHandler("gmcp.Char.Items.List", R.onInv) }
R.aliases = {}
table.insert(R.aliases, tempAlias([[^rings$]], function() R.check() end))
table.insert(R.aliases, tempAlias([[^rings recharge$]], function()
  if next(S.rings) then R.recharge() else R.check(R.recharge) end
end))
table.insert(R.aliases, tempAlias([[^rings cube (\S+)$]], function()
  local c = matches[2]
  if c == "off" then S.cube = nil; save(); say("No more automatic top-ups.") return end
  if not c:match("^cube") then c = "cube" .. c end
  S.cube = c; save()
  say("Rings will top themselves up from <white>" .. c .. "<reset> when they get low.")
end))
table.insert(R.aliases, tempAlias([[^rings warn (\d+)$]], function()
  S.warnMonths = tonumber(matches[2]); save()
  say("Flagging rings with " .. S.warnMonths .. " months or less left.")
end))
