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

  Summoning on login (you can have a beast for each job):
    beast login ask       when you log in, offer each beast to summon (default)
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
S.login = S.login or "ask"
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
      if S.beasts[B.trySummon] ~= matches[2] then S.beasts[B.trySummon] = matches[2]; changed() end
      B.trySummon = nil
    end
  end),
}
function B.offer()
  local words = {}
  for w in pairs(S.beasts) do table.insert(words, w) end
  table.sort(words)
  if #words == 0 then return end
  starlight.put("<white>[<gold>beast<white>]<reset> Summon a beast?")
  for _, w in ipairs(words) do
    echo("   ")
    fg("gold"); echoLink(w, string.format("send(%q)", "beast summon " .. w), "BEAST SUMMON " .. w:upper(), true); resetFormat()
    cecho("  <dim_grey>" .. S.beasts[w] .. "<reset>\n")
  end
end
-- log in: GMCP sends your name once, as you arrive
B.loginEv = registerAnonymousEventHandler("gmcp.Char.Name", function()
  if S.login == "off" then return end
  if S.login == "ask" or not S.login then B.offer()
  else send("beast summon " .. S.login, false) end
end)

if B.alias then killAlias(B.alias) end
B.alias = tempAlias([[^beast (name|panel|attack|breathe|warn|login) (.+)$]], function()
  if matches[2] == "login" then
    local w = matches[3]:lower()
    S.login = w; changed()
    if w == "ask" then say("When you log in, Starlight offers your beasts to summon.")
    elseif w == "off" then say("Nothing is summoned or offered when you log in.")
    else say("When you log in, Starlight summons <gold>" .. w .. "<reset> (BEAST SUMMON " .. w:upper() .. ").") end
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
