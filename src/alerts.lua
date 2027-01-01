--[[
  Starlight - Portal alerts and teleport colours
  ----------------------------------------------------------------------
  Someone opening a portal into your room:
    "A piercing shriek ... a shimmering portal appears."  -> big warning
    "A shimmering portal glows brightly as X emerges"     -> who came through
    "A shimmering portal collapses on itself..."          -> portal closed

  Your shield (EVOKE PENTAGRAM, shortcut: ts) coming down gets a big
  SHIELD DOWN warning.

  Your critical hits glow, brighter the bigger they are.
  Levelling up fades through starry colours, with your new level and
  title in bright gold.
  A monster or player putting up a shield gets an orange SHIELDED tag.
  Someone teleporting to you (INCOMING, then who ARRIVED), your teleport
  being stopped, timeslip going off (ATTACKED), and someone looking
  upon you from afar (WATCHED, name in their city colour) get warnings too.
  Your divine spark flaring back lights up, with a big CAN NOW PHOENIX.
  Your own teleport and ascending messages fade gold -> white -> purple.

  Your own teleport ("You tug upon the aether strands...") fades through
  violet, silver and gold, with where you're going in gold.

    alerts                 show what's on
    alerts portals on|off
    alerts teleport on|off
--]]

starlight = starlight or {}
starlight.alerts = starlight.alerts or {}
local AL = starlight.alerts

AL.file = getMudletHomeDir() .. "/starlight_alerts.lua"
if not AL.S then
  AL.S = { portals = true, teleport = true }
  if io.exists(AL.file) then table.load(AL.file, AL.S) end
end
local S = AL.S
local function save() table.save(AL.file, S) end
-- Banners are printed just after the game's line has been fully handled,
-- so other scripts' highlights (like Bloom's pink) stay on the game's line.
function AL.later(text) tempTimer(0, function() cecho(text) end) end
local function say(msg) starlight.put("<white>[<gold>alerts<white>]<reset> " .. msg) end

-- Pool of Stars colours {r, g, b}
local VIOLET   = {110, 60, 200}
local LAVENDER = {175, 150, 240}
local SILVER   = {214, 216, 230}
local GOLD     = {232, 199, 102}
local BRIGHT   = {255, 215, 90}

local function colourAt(stops, t)
  local segs = #stops - 1
  local pos = t * segs
  local k = math.min(math.floor(pos), segs - 1)
  local f = pos - k
  local a, b = stops[k + 1], stops[k + 2]
  return math.floor(a[1] + (b[1] - a[1]) * f + 0.5),
         math.floor(a[2] + (b[2] - a[2]) * f + 0.5),
         math.floor(a[3] + (b[3] - a[3]) * f + 0.5)
end

local function paint(first, last, stops)
  local span = math.max(last - first, 1)
  for i = first, last do
    selectSection(i, 1)
    setFgColor(colourAt(stops, (i - first) / span))
  end
end

----------------------------------------------------------------------
-- Portals
local function portalOpen()
  if not S.portals then return end
  selectCurrentLine(); setFgColor(255, 140, 60); setBold(true); deselect(); resetFormat()
  AL.later("\n<black:orange_red> ⚠  PORTAL OPENING  ⚠ <reset> <orange>someone is coming through<reset>\n")
end

local function portalClosed()
  if not S.portals then return end
  selectCurrentLine(); setFgColor(120, 120, 150); deselect(); resetFormat()
  AL.later("\n<slate_grey>   ✧ the portal has closed ✧<reset>\n")
end

local function portalEmerge(name)
  if not S.portals then return end
  local P = starlight.people
  local col = (P and P.colorFor and P.colorFor(name)) or "white"
  AL.later(string.format("\n<black:gold> ✦ PORTAL ✦ <reset> <%s>%s<reset> <gold>came through the portal<reset>\n", col, name))
end

----------------------------------------------------------------------
-- Your teleport: violet -> silver -> gold, destination bright gold
local function teleportLine()
  if not S.teleport then return end
  local line = getCurrentLine()
  local s, e = line:find("connects to ", 1, true)
  if s then
    paint(0, e - 1, { VIOLET, LAVENDER, SILVER, GOLD })
    selectSection(e, #line - e)
    setFgColor(BRIGHT[1], BRIGHT[2], BRIGHT[3]); setBold(true)
  else
    paint(0, #line - 1, { VIOLET, LAVENDER, SILVER, GOLD })
  end
  deselect(); resetFormat()
end

----------------------------------------------------------------------
for _, id in ipairs(AL.trigs or {}) do killTrigger(id) end
AL.trigs = {}
local function trig(p, fn) table.insert(AL.trigs, tempRegexTrigger(p, fn)) end

trig([[^A piercing shriek fills the air momentarily as a shimmering portal appears\.$]], portalOpen)
trig([[^A shimmering portal collapses on itself]], portalClosed)
trig([[^A shimmering portal glows brightly as (\w+) emerges from within\.$]], function() portalEmerge(matches[2]) end)
-- Shield down (more lines can go in this list)
AL.shieldDown = {
  [[^Your movement causes your magical shield to dissipate\.$]],
  [[your magical shield (?:dissipates|shatters|is destroyed|crumbles|fades)]],   -- broken by someone
}
local function setShield(up)
  AL.shield = up
  raiseEvent("starlight shield", up)
end

local function shieldDown()
  setShield(false)
  if not S.portals then return end
  selectCurrentLine(); setFgColor(200, 160, 255); deselect(); resetFormat()
  local who = line:match("^(%u%l+) ") or ""
  if who == "Your" then who = "" end
  AL.later("\n<black:medium_purple> ✦ SHIELD DOWN ✦ <reset> " ..
        (who ~= "" and ("<orange>" .. who .. "<reset> broke it. ") or "") .. "<medium_purple>ts to raise it again<reset>\n")
end
for _, p in ipairs(AL.shieldDown) do trig(p, shieldDown) end
trig([[^Muttering words of power, you trace a cobalt blue pentagram in the air]], function()
  setShield(true)
  selectCurrentLine(); setFgColor(120, 150, 255); deselect(); resetFormat()
end)

-- A monster (or anyone) putting up a shield
AL.enemyShield = {
  [[^(.+?) mutters and traces a cobalt blue pentagram in the air]],
  [[^(.+?) bellows and a shield of protection flickers into view around]],
  [[^Eyes glowing red, (.+?) bellows and a shield of protection flickers into view]],
}
local function enemyShield(who)
  -- one tag per line (two of the patterns can match the same line)
  local here = getLineNumber()
  if AL.shieldLine == here then return end
  AL.shieldLine = here
  who = who:gsub("^Eyes glowing red, ", "")
  selectCurrentLine(); setFgColor(255, 170, 60); deselect(); resetFormat()
  AL.later(string.format("\n<black:dark_orange> ⛨ SHIELDED ⛨ <reset> <orange>%s<reset> <dim_grey>put up a shield<reset>\n", who))
end
for _, p in ipairs(AL.enemyShield) do trig(p, function() enemyShield(matches[2]) end) end

-- Someone teleporting to you, and who it was
local function banner(bg, fg, title, text)
  AL.later(string.format("\n<black:%s> %s <reset> <%s>%s<reset>\n", bg, title, fg, text))
end
trig([[^You feel a slight tug within your chest and the air around you sparkles]], function()
  selectCurrentLine(); setFgColor(255, 140, 60); setBold(true); deselect(); resetFormat()
  banner("orange_red", "orange", "⚠  INCOMING  ⚠", "someone is teleporting to you")
  AL.incomingAt = getEpoch()
end)
-- for a little while after the tug, the first name that arrives
trig([[\b([A-Z][a-z]+) (?:emerges|appears|arrives|steps (?:out|forth))]], function()
  if not AL.incomingAt or getEpoch() - AL.incomingAt > 15 then return end
  AL.incomingAt = nil
  local P = starlight.people
  local col = (P and P.colorFor and P.colorFor(matches[2])) or "white"
  AL.later(string.format("\n<black:orange_red> ⚠ ARRIVED ⚠ <reset> <%s>%s<reset> <orange>teleported in<reset>\n", col, matches[2]))
end)

-- Your own teleports (to the Pool of Stars, to a person, ascending) fade
-- in one smooth ombre across the whole message: gold, to starlight white,
-- to purple. Only the game's plain grey is recoloured, so a name in white
-- or in a city colour stays as it is.
AL.OMBRE = { { 255, 200, 40 }, { 255, 225, 130 }, { 255, 245, 215 }, { 255, 255, 255 },
             { 220, 210, 255 }, { 190, 160, 255 }, { 160, 110, 245 } }
local function ombreAt(t)
  local st = AL.OMBRE
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  local n = #st - 1
  local k = math.min(math.floor(t * n), n - 1)
  local f = t * n - k
  local a, b = st[k + 1], st[k + 2]
  return math.floor(a[1] + (b[1] - a[1]) * f + 0.5), math.floor(a[2] + (b[2] - a[2]) * f + 0.5),
         math.floor(a[3] + (b[3] - a[3]) * f + 0.5)
end
function AL.shimmerLine()
  local text = getCurrentLine()
  for i = 1, #text do
    AL.ombrePos = AL.ombrePos + 1
    if text:sub(i, i) ~= " " then
      selectSection(i - 1, 1)
      local r, g, b = getFgColor()
      if r == 192 and g == 192 and b == 192 then
        setFgColor(ombreAt(AL.ombrePos / AL.ombreTotal))
      end
    end
  end
  AL.ombrePos = AL.ombrePos + 1            -- the line break counts as a space
  deselect(); resetFormat()
  return text:find("%.%s*$") ~= nil      -- the sentence has ended
end
-- total = roughly how long the whole message is, so the fade ends on its last letter
function AL.shimmer(total)
  AL.ombrePos, AL.ombreTotal = 0, total
  if AL.shimmerLine() then return end
  -- the game wraps long lines: carry on over the next few until the full stop
  AL.shimmering = true
  tempLineTrigger(1, 3, function()
    if AL.shimmering and AL.shimmerLine() then AL.shimmering = false end
  end)
end
trig([[^Effervescent motes of light conduct a graceful dance about your form]], function() AL.shimmer(160) end)
trig([[^The motes swirl rapidly about your figure as you languidly stretch a hand]], function() AL.shimmer(207) end)
trig([[^You spread your arms wide, and the air between your hands begins to warp]], function() AL.shimmer(177) end)
trig([[^You fold space and a swirling gateway of brilliant light pierces the air]], function() AL.shimmer(254) end)

-- Someone is watching you from afar. The line itself is left alone, so
-- their name keeps its city colour; the banner says who, in that colour.
trig([[^You sense the sweeping gaze of (\w+) looking upon you\.$]], function()
  local P = starlight.people
  local col = (P and P.colorFor and P.colorFor(matches[2])) or "white"
  AL.later(string.format("\n<white:dark_violet> 👁  WATCHED  👁 <reset> <%s>%s<reset> <violet>is looking upon you from afar<reset>\n",
    col, matches[2]))
end)

-- Your divine spark is back: phoenix is ready again
local function phoenixLine()
  selectCurrentLine(); setFgColor(255, 170, 50); setBold(true); deselect(); resetFormat()
end
trig([[^You feel your barely-glowing divine spark suddenly flare back to full strength]], function()
  phoenixLine()
  -- the message wraps onto a second line: light that up too
  if not getCurrentLine():match("phoenix%.%s*$") then tempLineTrigger(1, 1, phoenixLine) end
  local bar = "<black:orange_red>" .. string.rep(" ", 41) .. "<reset>"
  AL.later("\n" .. bar ..
    "\n<black:orange_red>   ✦  C A N   N O W   P H O E N I X  ✦   <reset>" ..
    "\n" .. bar .. "\n")
end)

-- Your own teleport was stopped
trig([[^You cease concentrating on traveling the planar paths\.$]], function()
  selectCurrentLine(); setFgColor(255, 200, 80); setBold(true); deselect(); resetFormat()
  banner("gold", "gold", "✧ TELEPORT STOPPED ✧", "you moved or were interrupted")
end)

-- Timeslip went off: a player is coming at you
trig([[^You blur and slip through time as (\w+) approaches you\.$]], function()
  selectCurrentLine(); setFgColor(255, 60, 60); setBold(true); deselect(); resetFormat()
  local P = starlight.people
  local col = (P and P.colorFor and P.colorFor(matches[2])) or "white"
  AL.later(string.format("\n<white:red> ⚠ ATTACKED ⚠ <reset> <%s>%s<reset> <red>is coming for you (timeslip saved you, tls to raise it again)<reset>\n", col, matches[2]))
end)

-- Icewynd: an arm bursting out of a mound of snow drags someone down into
-- the icedigger pit (10 icediggers and their queen). Starlight remembers
-- that room so your own bash sweeps stay out of it.
trig([[a corpse-blue arm bursts through the mound of snow]], function()
  local info = gmcp.Room and gmcp.Room.Info or {}
  local who = line:match("^(%u%l+) offers") or "Someone"
  if line:find("^You ") then who = "You" end
  local H = starlight.hunt
  local id = info.num and tostring(info.num)
  local marked = ""
  if H and H.S and id and not H.S.ignoreRooms[id] then
    H.S.ignoreRooms[id] = "icedigger pit (above)"
    if H.save then H.save() else table.save(getMudletHomeDir() .. "/starlight_hunt.lua", H.S) end
    marked = " <dim_grey>(room " .. id .. " added to huntignoreroom)"
  end
  AL.later(string.format("\n<white:dark_slate_blue> ⚠ PIT ⚠ <reset> <light_steel_blue>%s pulled into the icedigger pit: 10 icediggers and a queen<reset>%s\n",
    who == "You" and "You're being" or (who .. " is being"), marked))
end)

-- Your critical hits, brighter the bigger they are
AL.crits = {
  [""]                        = { stops = { {150, 140, 210}, {200, 190, 240} } },                              -- CRITICAL
  ["CRUSHING"]                = { stops = { {120, 80, 220}, {210, 110, 230} } },                               -- violet -> orchid
  ["OBLITERATING"]            = { stops = { {200, 80, 220}, {255, 120, 170}, {255, 200, 90} }, bold = true },  -- orchid -> rose -> gold
  ["ANNIHILATINGLY POWERFUL"] = { stops = { {255, 190, 60}, {255, 235, 150}, {255, 255, 255} }, bold = true }, -- gold -> white
  ["WORLD-SHATTERING"]        = { stops = { {110, 60, 200}, {230, 80, 200}, {255, 120, 120}, {255, 205, 0},
                                            {140, 230, 255}, {255, 255, 255} }, bold = true, banner = true },  -- the whole sky
}
trig([[^You have scored an? (?:(.+) )?CRITICAL (?:hit|HIT)!*$]], function()
  local kind = (matches[2] or ""):upper()
  local c = AL.crits[kind] or AL.crits[""]
  paint(0, #getCurrentLine() - 1, c.stops)
  if c.bold then selectCurrentLine(); setBold(true) end
  deselect(); resetFormat()
  if c.banner then AL.later("\n<black:gold> ✦ ✧ ✦ WORLD-SHATTERING ✦ ✧ ✦ <reset>\n") end
end)

-- Levelling up: a starry fade, the level and the new title in bright gold
local PINKV = {230, 120, 220}
local function goldWord(word)
  local cur = getCurrentLine()
  local st, en = cur:find(word, 1, true)
  if st then selectSection(st - 1, en - st + 1); setFgColor(BRIGHT[1], BRIGHT[2], BRIGHT[3]); setBold(true) end
end
trig([[You have advanced to level (\d+)\.]], function()
  local cur = getCurrentLine()
  paint(0, #cur - 1, { VIOLET, PINKV, LAVENDER, SILVER, GOLD })
  goldWord("level " .. matches[2])
  deselect(); resetFormat()
  AL.later(string.format("\n<black:gold> ✦ ✧ LEVEL %s ✧ ✦ <reset> <gold>starlight shines upon you<reset>\n", matches[2]))
end)
trig([[^You have reached the illustrious level of (.+)\.$]], function()
  local cur = getCurrentLine()
  paint(0, #cur - 1, { LAVENDER, SILVER, GOLD })
  goldWord(matches[2])
  deselect(); resetFormat()
end)

trig([[^You tug upon the aether strands around you, searching for one that connects to ]], teleportLine)

if AL.alias then killAlias(AL.alias) end
AL.alias = tempAlias([[^alerts(?:\s+(portals|teleport)\s+(on|off))?$]], function()
  if matches[2] then
    S[matches[2]] = (matches[3] == "on"); save()
  end
  say("portals " .. (S.portals and "<green>on" or "<red>off") .. "<reset>, teleport colours " ..
      (S.teleport and "<green>on" or "<red>off"))
end)
