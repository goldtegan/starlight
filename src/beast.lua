--[[
  Starlight - Your beast
  ----------------------------------------------------------------------
  The left panel shows your beast: its name, level (out of 12), how it's
  doing, and whether it's ready to act. The details come from BEAST INFO,
  so type that now and then to refresh them.

    beast name <name>     what you named it (the game doesn't show it)
    beast panel on|off    show or hide it on the left panel
    qq                    quitting: DISMOUNT (if you're riding her), then
                          BEAST DISMISS FEED so she feeds from her feedbag
                          in the stable, then QQ
    beast warn <percent>  after a BEAST INFO, warn if her health is under
                          this (default 40)

  Her feedbag: PROBE her now and then ("Her feedbag is brimming with food
  and she is looking well-fed.") and the panel keeps that reading, with
  how long ago it was. Green is fine, gold means take a look (or it's
  been 2 hours), red means feed her. Filling the feedbag counts too.

  Summoning on login (you can have a beast for each job):
    beast autofeed on|off when she "desperately needs food", OUTR FEED, BEAST
                          FILL FEEDBAG WITH FEED, INR FEED (on by default)
    beast feedevery <min>|off  while she's out, top up her feedbag every
                          60 minutes (or what you set)
    beast login last      when you log in, summon the beast you had out last (default)
    beast login ask       when you log in, offer each beast to summon
    beast login <word>    summon that one every time (BEAST SUMMON <word>)
    beast login off       don't offer anything
  Starlight learns your beasts from your own BEAST SUMMON commands.

  Fighting (once it's trained for BATTLE: BEAST TRAIN BATTLE, 20 trains):
    beast attack on|off   while Bloom is hunting, send it at your target
                          each time it's ready (BEAST ORDER ATTACK)
    beast breathe <type>  breathe instead (fire, cold, lightning, gas,
                          psionicblast; needs MinorBreath trained and 500
                          beast mana). beast breathe off to stop.
--]]

starlight = starlight or {}
starlight.beast = starlight.beast or {}
local B = starlight.beast

B.MAXLEVEL = 12
B.file = getMudletHomeDir() .. "/starlight_beast.lua"
if not B.S then
  B.S = { show = true, info = {} }
  if io.exists(B.file) then table.load(B.file, B.S) end
end
local S = B.S
S.info = S.info or {}
local function save() table.save(B.file, S) end
local function say(msg) starlight.put("<white>[<gold>beast<white>]<reset> " .. msg) end
local function changed() save(); raiseEvent("starlight beast") end
S.warnAt = S.warnAt or 40

function B.ready()
  local v = gmcp.Char and gmcp.Char.Vitals or {}
  return v.beastbal == "1"
end

for _, id in ipairs(B.trigs or {}) do killTrigger(id) end
B.trigs = {}
local function trig(p, fn) table.insert(B.trigs, tempRegexTrigger(p, fn)) end

-- Feeding. PROBE her and the game says how full her feedbag is and how
-- she's doing: "Her feedbag is brimming with food and she is looking
-- well-fed." Starlight keeps the last reading for the panel, with how long
-- ago it was. (Lusternians on the forums say a beast eats one feed each
-- Lusternian day, about an hour, and a full feedbag lasts about 5.)
-- PROBE her: the feedbag line has five steps, each one feed apart:
--   brimming with food      / looking well-fed         -> well-fed
--   nearly full             / looking quite nourished  -> nourished
--   could use replenishing  / the first signs of hunger -> hungry
--   getting low             / signs of malnourishment  -> malnourished
--   nearly empty!           / emaciated, looks unhealthy -> emaciated
B.FEEDSTEPS = {
  { "brimming",   "well-fed",     "#7fd68a" },
  { "nearly full", "nourished",   "#7fd68a" },
  { "replenish",  "hungry",       "#e8c766" },
  { "getting low", "malnourished", "#ff9f43" },
  { "empty",      "emaciated",    "#ff6b6b" },
}
trig([[^(?:Her|His|Its) feedbag ]], function()
  local text = getCurrentLine():lower()
  for i, st in ipairs(B.FEEDSTEPS) do
    if text:find(st[1], 1, true) then
      S.feed = { step = i, state = st[2], at = os.time() }; changed()
      return
    end
  end
  -- a wording Starlight hasn't seen: keep it as it is
  local state = text:match("[%.!,] ?%a+ is (.-)[%.!]") or text:match("[%.!,] ?%a+ shows (.-)[%.!]")
             or text:match(" and %a+ is (.-)[%.!]")
  S.feed = { state = state or "?", at = os.time() }; changed()
end)


-- filling the feedbag (BEAST FILL FEEDBAG WITH FEED): either it goes in,
-- or "The feedbag is already completely full. No more may be added."
-- each feed you add moves her up one step; a full bag is the top
local function bagNow(full)
  local step = S.feed and S.feed.step
  step = full and 1 or math.max(1, (step or 2) - 1)
  S.feed = { step = step, state = B.FEEDSTEPS[step][2], at = os.time() }; changed()
end
trig([[^The feedbag is already completely full]], function() bagNow(true) end)
if B.fillEv then killAnonymousEventHandler(B.fillEv) end
B.fillEv = registerAnonymousEventHandler("sysDataSendRequest", function(_, cmd)
  if cmd and cmd:lower():match("^%s*beast%s+fill%s+feedbag") then B.fillAt = os.time() end
end)
trig([[feedbag]], function()
  -- the game's answer to your fill (anything but "already full") = topped up
  local line = getCurrentLine()
  if B.fillAt and os.time() - B.fillAt <= 3 and not line:find("already")
     and not line:find("^%a+ feedbag ") then
    B.fillAt = nil
    bagNow(false)
  end
end)

-- "A gilded-winter she-bear desperately needs food!" -> feed her from the
-- rift straight away, the same as your own alias: OUTR FEED, BEAST FILL
-- FEEDBAG WITH FEED, INR FEED (waits for balance and equilibrium)
trig([[^(.+) desperately needs food!$]], function()
  if S.autofeed == false then return end
  if B.autoFedAt and os.time() - B.autoFedAt < 60 then return end
  S.feed = { step = 5, state = "emaciated", at = os.time() }; changed()
  B.feedNow("Mount needs food!")
end)

-- Feeding on a clock: while your beast is out, top up her feedbag every
-- S.feedEvery minutes (60 unless you change it), so she never starves.
function B.feedNow(why)
  B.autoFedAt = os.time()
  say(why or "Mount needs food!")
  starlight.act({ "outr feed", "beast fill feedbag with feed", "inr feed" })
end
function B.feedClock(on)
  if B.feedTimer then killTimer(B.feedTimer); B.feedTimer = nil end
  B.out = on
  local every = S.feedEvery == nil and 60 or S.feedEvery
  if not on or every == false or S.autofeed == false then return end
  B.feedTimer = tempTimer(every * 60, function()
    if B.out then B.feedNow("Feeding time: topping up her feedbag.") end
  end, true)
end
-- she's out: summoned, or arrived
trig([[^You reach out through your bond with .+ and summon ]], function()
  B.feedClock(true)
  -- not fed for a while: top her up as she arrives (a full bag takes nothing)
  local every = S.feedEvery == nil and 60 or S.feedEvery
  if every and S.autofeed ~= false and os.time() - (B.autoFedAt or 0) > every * 60 then
    B.feedNow("Topping up her feedbag as she arrives.")
  end
end)
trig([[^.+ trots in with head high]], function() if not B.feedTimer then B.feedClock(true) end end)
-- she's gone: sent home, or starved off to the stables
trig([[^.+ (?:shimmers and fades away from sight|has no food in its feedbag and is starving)]], function() B.feedClock(false) end)
trig([[^You (?:dismiss|send) .+ (?:home|back to the stables|away)]], function() B.feedClock(false) end)

-- "You have no feed stored in the rift." -> a big OUT OF FEED banner
trig([[^You have no feed stored in the rift\.$]], function()
  selectCurrentLine(); setFgColor(255, 107, 107); setBold(true); deselect(); resetFormat()
  local bar = "<white:red>" .. string.rep(" ", 33) .. "<reset>"
  tempTimer(0, function()
    cecho("\n" .. bar ..
      "\n<white:red>   ✦  O U T   O F   F E E D  ✦   <reset>" ..
      "\n" .. bar .. "\n")
  end)
end)

-- for the panel: the feedbag, how she is, how long ago you looked; and a
-- colour: green fine, gold worth a look, red feed her now
function B.feedText()
  local f = S.feed
  if not f then return "probe her", "#e8c766" end
  local mins = math.floor((os.time() - (f.at or os.time())) / 60)
  local step = f.step and B.FEEDSTEPS[f.step]
  local label = step and step[2] or (f.state or "?")
  local col = step and step[3] or "#e8c766"
  -- a full bag lasts her about 2-3 hours: past 2 hours, take a look
  if mins >= 120 and col == "#7fd68a" then col = "#e8c766" end
  return label, col
end
-- BEAST INFO lines
trig([[^\| (.+?) -{3,} #(\d+)\|$]], function()
  S.info.species, S.info.id = matches[2], matches[3]; changed()
end)
trig([[^\| Status : (.+?)\s{2,}Age\s*: (.+?)\s*\|$]], function()
  S.info.status, S.info.age = matches[2], matches[3]; changed()
end)
trig([[^\| (Health|Mana|Ego)\s*: (\d+)/(\d+)]], function()
  local k = matches[2]:lower()
  S.info[k], S.info["max" .. k] = tonumber(matches[3]), tonumber(matches[4]); changed()
end)
trig([[(Body|Mind|Spirit) Trains\s*: (\d+)/(\d+)]], function()
  local k = matches[2]:lower()
  S.info[k .. "Trains"] = matches[3] .. "/" .. matches[4]; changed()
end)
trig([[^\| Level\s*: (\d+)\s*\(\s*(\d+)%\)]], function()
  S.info.level, S.info.pct = tonumber(matches[2]), tonumber(matches[3]); changed()
end)

-- Sending it in
function B.attack()
  if not (S.attack and bl and bl.active and B.ready()) then return end
  local t = bl.room and bl.room.targets and bl.room.targets[1]
  local mob = t and t.mob
  if not mob then return end
  local now = getEpoch()
  if B.lastOrder and now - B.lastOrder < 1.5 then return end
  B.lastOrder = now
  local useBreath = S.breath and (S.info.mana or 500) >= 500
  send(useBreath and ("beast order breathe " .. S.breath .. " " .. mob.id)
                 or ("beast order attack " .. mob.id), false)
end

-- QQ: send your beast home to feed first, then quit
if B.qqAlias then killAlias(B.qqAlias) end
B.qqAlias = tempAlias([[^(?i)qq$]], function()
  -- you can't dismiss a beast you're riding, so step down first (if you
  -- aren't mounted the game just says so)
  send("dismount", false)
  send("beast dismiss feed", false)
  send("qq", false)
end)

----------------------------------------------------------------------
-- Summoning: learn your beasts, offer them when you log in
S.beasts = S.beasts or {}         -- word you summon with -> what it is
if S.login == nil or S.login == "ask" and not S.askChosen then S.login = "last" end
for _, id in ipairs(B.sumTrigs or {}) do killTrigger(id) end
if B.sumSend then killAnonymousEventHandler(B.sumSend) end
if B.loginEv then killAnonymousEventHandler(B.loginEv) end
B.sumSend = registerAnonymousEventHandler("sysDataSendRequest", function(_, cmd)
  local w = cmd and cmd:lower():match("^%s*beast%s+summon%s+(%S+)")
  if w then B.trySummon = w end
end)
B.sumTrigs = {
  -- "You reach out through your bond with a gilded-winter she-bear and summon her from the stables."
  tempRegexTrigger([[^You reach out through your bond with (.+?) and summon \w+ from the stables]], function()
    if B.trySummon then
      if S.beasts[B.trySummon] ~= matches[2] then S.beasts[B.trySummon] = matches[2] end
      S.out = B.trySummon                -- the beast you have out now
      changed()
      B.trySummon = nil
    else
      -- summoned some other way: work out which one from her description
      for w, what in pairs(S.beasts) do
        if what == matches[2] then S.out = w; changed() end
      end
    end
  end),
  -- "A gilded-winter she-bear trots in with head high, butting you gently..."
  tempRegexTrigger([[^(.+?) trots in with head high]], function()
    local who = matches[2]:lower()
    for w, what in pairs(S.beasts) do
      if what:lower() == who then S.out = w; changed() end
    end
  end),
}
function B.offer()
  local words = {}
  for w in pairs(S.beasts) do table.insert(words, w) end
  table.sort(words)
  if #words == 0 then
    starlight.put("<white>[<gold>beast<white>]<reset> Summon a beast once (e.g. <gold>beast summon bear<reset>) " ..
      "and Starlight will offer it here every time you log in.")
    return
  end
  starlight.put("<white>[<gold>beast<white>]<reset> Summon a beast?")
  for _, w in ipairs(words) do
    echo("   ")
    fg("gold"); echoLink(w, string.format("starlight.act(%q)", "beast summon " .. w), "BEAST SUMMON " .. w:upper(), true); resetFormat()
    cecho("  <dim_grey>" .. S.beasts[w] .. "<reset>\n")
  end
end
-- log in: "Password correct. Welcome to Lusternia." (or GMCP sending your
-- name, whichever comes first; only once per login)
function B.onLogin()
  if B.loginAt and getEpoch() - B.loginAt < 60 then return end
  B.loginAt = getEpoch()
  local mode = S.login or "last"
  if mode == "off" then return end
  if mode == "ask" then return B.offer() end
  local w = (mode == "last") and S.out or mode
  if not w then return B.offer() end
  say("Summoning your <gold>" .. w .. "<reset> as soon as you have balance and equilibrium.")
  -- waits for a prompt showing balance and equilibrium (logging in, other
  -- things like Bloom's buff check may have just used them)
  starlight.act("beast summon " .. w, true)
end
B.loginEv = registerAnonymousEventHandler("gmcp.Char.Name", function() B.onLogin() end)
table.insert(B.sumTrigs, tempRegexTrigger([[^Password correct\. Welcome to Lusternia\.]], function() B.onLogin() end))

if B.alias then killAlias(B.alias) end
B.alias = tempAlias([[^beast (name|panel|attack|breathe|warn|login|autofeed|feedevery) (.+)$]], function()
  if matches[2] == "login" then
    local w = matches[3]:lower()
    S.login = w; S.askChosen = (w == "ask"); changed()
    if w == "last" then say("When you log in, Starlight summons whichever beast you had out last.")
    elseif w == "ask" then say("When you log in, Starlight offers your beasts to summon.")
    elseif w == "off" then say("Nothing is summoned or offered when you log in.")
    else say("When you log in, Starlight summons <gold>" .. w .. "<reset> (BEAST SUMMON " .. w:upper() .. ").") end
    return
  end
  if matches[2] == "feedevery" then
    local n = tonumber(matches[3])
    S.feedEvery = n or false; changed()
    B.feedClock(B.out)
    say(n and ("Topping up her feedbag every <white>" .. n .. "<reset> minutes while she's out.")
          or "No feeding on a clock (she's still fed when she desperately needs food).")
    return
  end
  if matches[2] == "autofeed" then
    S.autofeed = (matches[3] ~= "off"); changed()
    say("Feeding her from your rift when she desperately needs food: " .. (S.autofeed and "<green>on" or "<red>off"))
    return
  end
  if matches[2] == "warn" then
    S.warnAt = tonumber(matches[3]) or S.warnAt; changed()
    say("Warning when her health is under " .. S.warnAt .. "%.")
    return
  elseif matches[2] == "attack" then
    S.attack = (matches[3] == "on"); changed()
    say("Sending your beast at Bloom's target: " .. (S.attack and "<green>on" or "<red>off") ..
        "<reset>" .. (S.attack and "  <dim_grey>(it needs BEAST TRAIN BATTLE first)" or ""))
    return
  elseif matches[2] == "breathe" then
    local t = matches[3]:lower()
    S.breath = (t ~= "off") and t or nil; changed()
    say(S.breath and ("Your beast will breathe <gold>" .. S.breath .. "<reset> (when it has 500 mana).")
                 or "Your beast will use a plain attack.")
    return
  end
  if matches[2] == "name" then
    S.name = matches[3]; changed(); say("Your beast is called <gold>" .. S.name .. "<reset>.")
  else
    S.show = (matches[3] == "on"); changed()
    say("Beast on the panel: " .. (S.show and "on" or "off"))
  end
end)

if B.handler then killAnonymousEventHandler(B.handler) end
B.handler = registerAnonymousEventHandler("gmcp.Char.Vitals", function()
  local r = B.ready()
  if r ~= B.lastReady then B.lastReady = r; raiseEvent("starlight beast") end
  if r then B.attack() end
end)

-- a new target: send it straight away if it's ready
if B.targetHandler then killAnonymousEventHandler(B.targetHandler) end
B.targetHandler = registerAnonymousEventHandler("bloom targets updated", function() B.attack() end)

----------------------------------------------------------------------
-- (the quiet once-a-minute BEAST INFO is gone: she's fully grown)
if B.timer then killTimer(B.timer); B.timer = nil end
if B.gag then killTrigger(B.gag); B.gag = nil end

-- after any BEAST INFO, warn if she's hurt
function B.checkHealth()
  local i = S.info
  if not (i.health and i.maxhealth and i.maxhealth > 0) then return end
  local p = math.floor(i.health / i.maxhealth * 100 + 0.5)
  if p < S.warnAt then
    if not B.warned then
      B.warned = true
      local name = S.name or "Your beast"
      tempTimer(0, function()
        cecho(string.format("\n<white:dark_orange> ⚠ %s IS HURT: %d%% ⚠ <reset> <orange>beast dismiss sends her home to rest<reset>\n",
          name:upper(), p))
      end)
    end
  elseif p >= S.warnAt + 10 then
    B.warned = false
  end
end
if B.healthHandler then killAnonymousEventHandler(B.healthHandler) end
B.healthHandler = registerAnonymousEventHandler("starlight beast", function() B.checkHealth() end)
