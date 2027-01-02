--[[
  Starlight - Defence profiles
  ----------------------------------------------------------------------
  Lusternia raises defences for you on the server (AUTODEF). This script
  writes your AUTODEF profiles from the list below, so they can be set up
  again with one command (new character, a friend, a reset).

    defset scan           read DEFS LIST so Starlight knows which
                          defences you have and can raise
    defset plan           the profiles everyone should have, what goes
                          in each and why (start here)
    defset guide          how AutoDef works, step by step
    defset threats        what counters what (aeon -> quicksilver...)
    defset why <word>     why a defence is in, or how to stop a threat
    defset vs <threat|group> [more...]
                          make a PvP profile for that fight and switch
    defset group <name> = <threat>, <threat>
                          remember what a group or pathway hits with
    defset learn <threat> <defence> [why]
                          teach Starlight a new counter
    defset add <profile> <defence> keepup|defup|off
                          change a profile (here and in the game)
    defset                show Starlight's defence profiles
    defset setup          send every profile to the game
    defset <name>         switch to that profile and DEFUP
    defset show <name>    ask the game to show that profile
    defset link on|off    switch defences along with curing
                          (cure bash -> hunting, cure default -> default)
    defset rechant        what gets raised again when it fades: Fortuna
                          once you're not bashing; black tea straight
                          away, even mid-fight (it guards against blackout)
    defset rechant on|off

  KEEPUP re-raises a defence whenever it fades or is stripped (keepup only
  works while autocuring is on). DEFUP raises it once. Defences that cost
  power are DEFUP so a fight can't drain your power without you knowing.

  Profiles can include another profile, so "hunting" gets everything in
  your "default" profile plus the ones listed. Starlight never clears your
  default profile, it only adds to it.

  The game's names for defences aren't always the skill's name. If the
  game says it doesn't know one, look it up with DEFS LIST ALL <word> and
  fix the name below.
--]]

starlight = starlight or {}
starlight.defs = starlight.defs or {}
local D = starlight.defs

-- The ladder: each profile INCLUDES the one before it, so anything added
-- to default turns up everywhere. Names are the game's (check with
-- DEFS LIST ALL <word> if the game says it doesn't know one).
D.order = { "default", "hunting", "advhunt", "grimkeep", "pvp", "pvpgroup" }
D.profiles = {
  default = {
    note = "Everyday: walking about, influencing, crafting. Cheap, always-on things.",
    keepup = { }, defup = { },
    suggest = { "thirdeye", "nightsight", "deathsight", "insomnia", "mercy", "perfection",
                "kingdom", "waterwalk", "fortuna", "starleaper" },
  },
  hunting = {
    note = "Normal bashing. Default + protection against what denizens hit with.",
    include = "default",
    keepup = { "nimbus", "draconis" },
    defup  = { "numen", "halo", "geburah" },
  },
  advhunt = {
    note = "Hard areas and big hitters: hunting + speed, black tea and staying awake.",
    include = "hunting",
    keepup = { "quicksilver", "herbaltea", "insomnia" },
    defup  = { },
    tea = "blacktea",
  },
  grimkeep = {
    note = "The Grimkeep endzone with your group. Advanced hunting + whatever "
        .. "you learn hits there (defset add grimkeep DEFENCE keepup).",
    include = "advhunt",
    keepup = { }, defup = { },
  },
  pvp = {
    note = "Solo PvP: everything that stops afflictions sticking, kept up.",
    include = "default",
    keepup = { "quicksilver", "herbaltea", "insomnia", "metawake", "selfishness",
               "sixthsense", "nimbus", "draconis" },
    defup  = { "numen", "halo", "geburah", "tarotprincess" },
    tea = "greentea",
  },
  pvpgroup = {
    note = "Group PvP and raids: solo PvP. Carry protection scrolls for demesnes "
        .. "(AutoDef can't read them for you).",
    include = "pvp",
    keepup = { }, defup = { },
  },
}

-- Why each defence is worth having. Shown by defset plan / defset why.
-- One Starlight doesn't know: defset why asks the game (DEFS INFO).
D.why = {
  quicksilver = "Speed. Aeon strips it instead of landing, so keep it up in any fight "
             .. "with an aeon user. SIP QUICKSILVER, or ADRENALINE with Athletics.",
  herbaltea   = "Your tea. Only one stands at a time, so the tea you drink decides what "
             .. "it guards: green = paralysis, sickening, rigormortis; black = blackout, "
             .. "epilepsy, clumsiness; white = stupidity, recklessness, paranoia; "
             .. "oolong = fear, pacifism, lust. Each profile says which tea it wants.",
  insomnia    = "You can't be put to sleep. EAT MERBLOOM or INSOMNIA.",
  metawake    = "Helps you wake up if something does put you to sleep.",
  selfishness = "Stops others' tricks that make you give or drop your things.",
  sixthsense  = "Notice people who are hidden or invisible in the room.",
  fire        = "Fire potion: keeps you warm, against cold and freezing.",
  frost       = "Frost potion: keeps you cool, against fire and burning.",
  influenceoil = "Dragonsblood oil: stronger influencing.",
  charismaticaura = "Stronger influencing, but drains mana while it's up: DEFUP, and "
             .. "drop it when you're done (LOWERING).",
  origamicharm = "Kirigami: a little physical resistance, better critical hits, and "
             .. "refreshes health, mana and ego when its day-long blessing ends.",
  timeslip    = "Starlight never raises this for you. Use your tls shortcut.",
  nimbus      = "Celestine: protection from divinus and excorable damage. Free.",
  draconis    = "Ritual: magical resistance. Free.",
  numen       = "Aura of Numen: costs 2 power, so it's DEFUP (raised once, never drained).",
  halo        = "Celestine protection. DEFUP.",
  geburah     = "Highmagic protection. DEFUP.",
  thirdeye    = "From your goggles: lets you hear and see while deaf and blind.",
  nightsight  = "See in the dark.",
  deathsight  = "Know when and where people die across the land.",
  mercy       = "Enchantment: health regeneration.",
  perfection  = "Enchantment: mana regeneration.",
  kingdom     = "Enchantment: helps you clot bleeding.",
  waterwalk   = "Walk on water (boots, abjure or enchantment).",
  waterbreathe = "Breathe underwater. Needs equilibrium; Starlight waits for it.",
  fortuna     = "Your luck chant. Starlight chants it again when it fades.",
  starleaper  = "Tarot: if you're attacked unawares you fly to the next room. Good for "
             .. "travelling and idling; not while hunting or fighting on purpose.",
  tarotprincess = "Tarot (5 power): stores a rescue. BESEECH PRINCESS cures several "
             .. "afflictions and restores health, mana and ego. DEFUP.",
  tarotfool   = "Tarot attack set-up (3 power): hides your next 3 flings.",
  tarotenigma = "Tarot attack set-up (3 power): next 3 flings bring a random extra card.",
  tarotwarrior = "Tarot attack set-up: your next 3 attacking cards also hurt.",
  tarotworld  = "Tarot attack set-up (5 power): your flings shatter magical shields.",
  faeleaf     = "A faeleaf pipe: an aura that rebounds weapon attacks. Not in your "
             .. "DEFS LIST yet, so you'd need a pipe of it.",
}

-- What hits you -> what stops it. tea = which tea the profile wants.
D.threats = {
  aeon      = { keepup = { "quicksilver" }, note = "Slows every action. Keep your steam pipe lit: some aeon gets past quicksilver." },
  paralysis = { keepup = { "herbaltea" }, tea = "greentea", note = "Green tea. Also sickening and rigormortis." },
  blackout  = { keepup = { "herbaltea" }, tea = "blacktea", note = "Black tea. Also epilepsy and clumsiness." },
  mental    = { keepup = { "herbaltea" }, tea = "whitetea", note = "White tea. Stupidity, recklessness, paranoia (tarot Moon)." },
  charm     = { keepup = { "herbaltea" }, tea = "oolong", note = "Oolong tea. Fear, pacifism, lust (tarot Lust and Lovers)." },
  sleep     = { keepup = { "insomnia", "metawake" }, note = "Being put to sleep." },
  fire      = { keepup = { "frost" }, note = "Fire and burning: frost potion." },
  cold      = { keepup = { "fire" }, note = "Cold and freezing: fire potion." },
  hidden    = { keepup = { "sixthsense" }, note = "Hiders and invisible attackers." },
  weapons   = { keepup = { "faeleaf" }, note = "Weapon hitters. Needs a faeleaf pipe." },
  magic     = { keepup = { "draconis" }, note = "Magical damage." },
  ambush    = { keepup = { "starleaper" }, note = "Being jumped while travelling: Starleaper flings you out." },
}
-- groups every Starlight user starts with (defset group adds your own)
D.presetGroups = { tarot = { "aeon", "mental", "charm" } }
D.threatWords = { stupidity = "mental", recklessness = "mental", paranoia = "mental",
  fear = "charm", pacifism = "charm", lust = "charm", epilepsy = "blackout",
  clumsiness = "blackout", sickening = "paralysis", rigormortis = "paralysis",
  speed = "aeon", melee = "weapons", warrior = "weapons", monk = "weapons",
  asleep = "sleep", ablaze = "fire", burning = "fire", frozen = "cold", freezing = "cold",
  invisible = "hidden", green = "paralysis", black = "blackout", white = "mental" }
D.teaName = { greentea = "green", blacktea = "black", whitetea = "white", oolong = "oolong" }

-- Which defence profile goes with which curing profile (defset link)
D.link = { bash = "hunting", default = "default" }

----------------------------------------------------------------------
D.file = getMudletHomeDir() .. "/starlight_defs.lua"
if not D.S then
  D.S = { linked = true }
  if io.exists(D.file) then table.load(D.file, D.S) end
end
local S = D.S
local function save() table.save(D.file, S) end
local function say(msg)
  starlight.put("<white>[<gold>defs<white>]<reset> " .. msg)
  if getCurrentLine() ~= "" then cecho("\n") end   -- so the next line starts fresh
end

S.made, S.extra, S.learned, S.groups = S.made or {}, S.extra or {}, S.learned or {}, S.groups or {}

-- your own additions (defset add / learn / vs) on top of the lists above
local function addTo(list, def)
  for _, d in ipairs(list) do if d == def then return end end
  table.insert(list, def)
end
local function dropFrom(list, def)
  for i = #list, 1, -1 do if list[i] == def then table.remove(list, i) end end
end
function D.merge()
  for name, p in pairs(S.made) do D.profiles[name] = p end
  for name, x in pairs(S.extra) do
    local p = D.profiles[name]
    if p then
      for _, kind in ipairs({ "keepup", "defup", "off" }) do
        p[kind] = p[kind] or {}
        for _, d in ipairs(x[kind] or {}) do
          for _, other in ipairs({ "keepup", "defup", "off" }) do
            if other ~= kind and p[other] then dropFrom(p[other], d) end
          end
          addTo(p[kind], d)
        end
      end
    end
  end
  for t, x in pairs(S.learned) do
    D.threats[t] = D.threats[t] or { keepup = {}, note = "Learned." }
    D.threats[t].keepup = D.threats[t].keepup or {}
    for _, d in ipairs(x.defs or {}) do addTo(D.threats[t].keepup, d) end
    for d, why in pairs(x.why or {}) do D.why[d] = D.why[d] or why end
  end
end
D.merge()

local function names()
  local n, seen = {}, {}
  for _, k in ipairs(D.order) do
    if D.profiles[k] then table.insert(n, k); seen[k] = true end
  end
  local rest = {}
  for k in pairs(D.profiles) do if not seen[k] then table.insert(rest, k) end end
  table.sort(rest)
  for _, k in ipairs(rest) do table.insert(n, k) end
  return n
end

-- One profile -> the AUTODEF commands that build it
-- After defset scan, Starlight knows which defences you can raise.
-- Ones you can't are left out of what's sent (and listed).
S.known = S.known or {}
local function scanned() return next(S.known) ~= nil end
function D.canRaise(d)
  if not scanned() then return true end
  local k = S.known[d]
  return k ~= nil and (k.mark == "*" or k.mark == "+")
end
D.skipped = {}
local function usable(list)
  local out = {}
  for _, d in ipairs(list or {}) do
    if d == "timeslip" then
      -- never raised for you: tls only
    elseif D.canRaise(d) then table.insert(out, d)
    else D.skipped[d] = true end
  end
  return out
end

-- One profile -> the AUTODEF commands that build it
function D.commands(name)
  local p = D.profiles[name]
  if not p then return {} end
  local c = {}
  if name ~= "default" then table.insert(c, "autodef profile create " .. name) end
  local pre = "autodef profile " .. name .. " "
  if p.include then
    -- INCLUDE works on the current profile, so switch to it first
    table.insert(c, "autodef profile " .. name)
    table.insert(c, "autodef profile include " .. p.include)
  end
  local keep, up = usable(p.keepup), usable(p.defup)
  if #keep > 0 then table.insert(c, pre .. "set " .. table.concat(keep, ", ") .. " keepup") end
  if #up > 0 then table.insert(c, pre .. "set " .. table.concat(up, ", ") .. " defup") end
  if p.off and #p.off > 0 then
    table.insert(c, pre .. "set " .. table.concat(p.off, ", ") .. " off")
  end
  for def, opt in pairs(p.options or {}) do
    table.insert(c, pre .. "set " .. def .. " " .. opt)
  end
  return c
end

-- the tea a profile wants (its own, or the one it builds on)
function D.teaOf(name)
  local seen = {}
  while name and D.profiles[name] and not seen[name] do
    seen[name] = true
    if D.profiles[name].tea then return D.profiles[name].tea end
    name = D.profiles[name].include
  end
end
local function skippedNote()
  local n = {}
  for d in pairs(D.skipped) do table.insert(n, d) end
  D.skipped = {}
  if #n == 0 then return end
  table.sort(n)
  say("Left out (you can't raise these yet): <dim_grey>" .. table.concat(n, ", ") .. "<reset>")
end

----------------------------------------------------------------------
-- defset scan: read DEFS LIST and DEFS LIST INACTIVE (paging through
-- MORE) and remember every defence, its skill and how it's raised.
-- * = you can raise it now, + = you have it, blank = not yet.
local rank = { ["+"] = 3, ["*"] = 2, [" "] = 1 }
function D.scan()
  for _, id in ipairs(D.scanTrigs or {}) do killTrigger(id) end
  D.scanTrigs, D.scanSection, D.scanLeft, D.scanCount = {}, nil, 2, 0
  local fresh = {}
  local function finish()
    for _, id in ipairs(D.scanTrigs or {}) do killTrigger(id) end
    D.scanTrigs = {}
    if D.scanTimer then killTimer(D.scanTimer); D.scanTimer = nil end
    if next(fresh) then S.known = fresh; save() end
    local have, can = 0, 0
    for _, k in pairs(S.known) do
      if k.mark == "+" then have = have + 1 elseif k.mark == "*" then can = can + 1 end
    end
    say(string.format("Read %d defences: <green>%d up<reset>, <gold>%d you can raise<reset>. ", D.scanCount, have, can))
    cecho("  <dim_grey>See them in your plan: <reset>")
    fg("gold"); echoLink("defset plan", [[expandAlias("defset plan")]], "your defence plan", true); resetFormat(); echo("\n")
  end
  table.insert(D.scanTrigs, tempRegexTrigger([[^([*+ ]) (\S.*?) \((\w+)\)\s+(.+)$]], function()
    local mark, label, key, how = matches[2], matches[3], matches[4]:lower(), matches[5]
    D.scanCount = D.scanCount + 1
    local k = fresh[key] or { label = label, how = {}, skills = {} }
    if not k.mark or rank[mark] > rank[k.mark] then k.mark = mark end
    table.insert(k.how, how)
    if D.scanSection then table.insert(k.skills, D.scanSection) end
    fresh[key] = k
  end))
  table.insert(D.scanTrigs, tempRegexTrigger([[^([A-Z][A-Za-z' ]+?)(?: \(inactive\))?$]], function()
    D.scanSection = matches[2]
  end))
  table.insert(D.scanTrigs, tempRegexTrigger([[^Type MORE to continue reading\.]], function()
    send("more", false)
  end))
  table.insert(D.scanTrigs, tempRegexTrigger([[^\d+ defences\.]], function()
    D.scanLeft = D.scanLeft - 1
    if D.scanLeft <= 0 then finish() end
  end))
  if D.scanTimer then killTimer(D.scanTimer) end
  D.scanTimer = tempTimer(30, function() D.scanTimer = nil; finish() end)  -- safety net only
  say("Reading your defences...")
  send("defs list", false)
  send("defs list inactive", false)
end

-- Send a list one after another, as fast as the game allows: each goes
-- the moment the last one has been answered, and anything that needs
-- balance or equilibrium (waterbreathe...) waits until you have them back.
-- One that bounces ("You must regain equilibrium first") is tried again.
D.batch = D.batch or {}
local function ready()
  local H = starlight.hunt
  if H and H.ready then return H.ready() end
  return true
end
function D.pump()
  if D.inFlight then return end
  if #D.batch == 0 then
    if D.after then local a = D.after; D.after = nil; a() end
    return
  end
  -- a function in the list runs on the spot (progress notes and such)
  while type(D.batch[1]) == "function" do table.remove(D.batch, 1)() end
  if #D.batch == 0 then return D.pump() end
  if not ready() then return end
  D.lastCmd = table.remove(D.batch, 1)
  D.inFlight, D.sentAt = true, getEpoch()
  send(D.lastCmd, false)
end
local function sendAll(list, after)
  for _, cmd in ipairs(list) do table.insert(D.batch, cmd) end
  D.after = after
  D.pump()
end
-- other parts of Starlight use this too (tarot making...)
D.sendAll = sendAll

-- starlight.act: do something that needs balance and equilibrium. It goes
-- when your prompt shows both ("ex"), and again if the game bounces it
-- ("You must regain ... first"). nextPrompt = wait for a fresh prompt
-- first (at login, or right after something else used your balance).
function starlight.act(cmds, nextPrompt, after)
  if type(cmds) == "string" then cmds = { cmds } end
  if not nextPrompt then return sendAll(cmds, after) end
  local ev
  ev = registerAnonymousEventHandler("starlight prompt", function()
    killAnonymousEventHandler(ev)
    sendAll(cmds, after)
  end)
end
-- every prompt: the last command has been answered, go on
if D.pumpHandler then killAnonymousEventHandler(D.pumpHandler) end
-- The prompt line (not GMCP, which comes just before it) says whether
-- you have balance and equilibrium, so go on from the prompt.
D.pumpHandler = registerAnonymousEventHandler("starlight prompt", function()
  D.inFlight = false
  if #D.batch > 0 or D.after then D.pump() end
end)
if D.bounceTrig then killTrigger(D.bounceTrig) end
D.bounceTrig = tempRegexTrigger([[^You must regain (?:balance|equilibrium) first\.$]], function()
  -- the bounce can come after the next prompt (other scripts, like Bloom's
  -- login buff check, may have used your balance on the same prompt), so
  -- go by how recently it was sent, not by whether it's still "in flight"
  if D.lastCmd and D.sentAt and getEpoch() - D.sentAt < 3 then
    table.insert(D.batch, 1, D.lastCmd)
    D.sentAt = nil                 -- once per send
  end
end)

function D.setup()
  local all = { "autodef keepup on" }
  for _, n in ipairs(names()) do
    for _, c in ipairs(D.commands(n)) do table.insert(all, c) end
  end
  -- end on the profile you were using
  table.insert(all, "autodef profile " .. (S.current or "default"))
  say("Setting up " .. #names() .. " profiles (" .. #all .. " commands)...")
  sendAll(all, function()
    say("Done. Type <gold>defset hunting<reset> to raise the hunting set.")
    skippedNote()
  end)
end

function D.switch(name)
  if not D.profiles[name] then
    say("No profile called " .. name .. ". Profiles: " .. table.concat(names(), ", "))
    return
  end
  S.current = name; save()
  send("autodef profile " .. name, false)
  -- one tea at a time: drink the one this profile wants
  local tea = D.teaOf(name)
  if tea and tea ~= S.tea then
    send("sip " .. tea, false)
    S.tea = tea; save()
  end
  send("defup", false)
  say("Defences: <gold>" .. name .. "<reset>" ..
      (tea and "  <dim_grey>(tea: " .. (D.teaName[tea] or tea) .. ")<reset>" or ""))
end

function D.list()
  say("Defence profiles <dim_grey>(current: " .. (S.current or "default") ..
      ", follows curing: " .. (S.linked and "on" or "off") .. ")")
  for _, n in ipairs(names()) do
    local p = D.profiles[n]
    cecho(string.format("  <gold>%-10s<reset> %s\n", n, p.note or ""))
    if p.include then cecho("     <dim_grey>includes<reset> " .. p.include .. "\n") end
    if p.keepup and #p.keepup > 0 then cecho("     <dim_grey>keepup<reset>   " .. table.concat(p.keepup, ", ") .. "\n") end
    if p.defup and #p.defup > 0 then cecho("     <dim_grey>defup<reset>    " .. table.concat(p.defup, ", ") .. "\n") end
  end
  cecho("  <dim_grey>Which profiles, and why? <reset>")
  fg("gold"); echoLink("defset plan", [[expandAlias("defset plan")]], "your defence plan", true); resetFormat()
  cecho("<dim_grey>   Ready to send Starlight's profiles? <reset><gold>defset setup<reset>\n")
end


----------------------------------------------------------------------
-- The walkthrough (defset guide): the game's AUTODEF help, step by step,
-- with clickable commands. Gold ones run straight away (they only look
-- things up or switch something on); cyan ones go in your input line
-- for you to finish.
local function run(cmd, hint)
  fg("gold"); echoLink(cmd, string.format("send(%q)", cmd), hint or ("send: " .. cmd), true); resetFormat()
end
local function fill(cmd, hint)
  fg("cyan")
  -- <defence> becomes DEFENCE in your input line, ready to type over
  local text = cmd:gsub("<(.-)>", function(w) return w:upper() end)
  echoLink(cmd, string.format("clearCmdLine(); appendCmdLine(%q)", text),
    hint or "put it in your input line", true)
  resetFormat()
end
local function step(n, title)
  cecho(string.format("\n <gold>%s<reset>  <white>%s<reset>\n", n, title))
end
local function say2(text) cecho("     " .. text .. "\n") end
local function cmdLine(kind, cmd, note)
  echo("       ")
  if kind == "run" then run(cmd) else fill(cmd) end
  if note then cecho("  <dim_grey>" .. note .. "<reset>") end
  echo("\n")
end

function D.guide()
  cecho("\n<dim_grey>   ·  ˚  <gold>✦<dim_grey>  .   ˚   ·   <gold>✧<dim_grey>   .  ˚    ·   <gold>✦<dim_grey>  ˚  .<reset>\n")
  cecho("<gold>      ✦  S E T T I N G   U P   D E F E N C E S  ✦<reset>\n")
  cecho("<dim_grey>   The game raises and keeps up your defences for you (AUTODEF).\n")
  cecho("   Click <gold>gold<dim_grey> commands to run them, <cyan>cyan<dim_grey> ones to fill in and send.<reset>\n")

  step("1", "Switch it on")
  say2("Keepup only works while autocuring is on, and it starts switched off.")
  cmdLine("run", "autocuring on")
  cmdLine("run", "autodef keepup on")

  step("2", "Find your defences")
  say2("The game's names aren't always the skill's (CAST LEVITATE gives LEVITATION).")
  cmdLine("run", "defs list", "everything you can raise right now")
  cmdLine("fill", "defs list all <word>", "search by part of a name")
  cmdLine("fill", "defs info <defence>", "what it does, what it costs, how it's raised")

  step("3", "Add them to your default profile")
  say2("<white>KEEPUP<reset> raises it again whenever it fades or is stripped.")
  say2("<white>DEFUP<reset> raises it once. Use it for anything that costs power, uses up")
  say2("a potion or takes balance, so it can't fire at a bad moment.")
  cmdLine("fill", "autodef set <defence> keepup")
  cmdLine("fill", "autodef set <defence> defup")
  cmdLine("fill", "autodef set nightsight, waterwalk, mercy keepup", "several at once")

  step("4", "Check it, then raise everything")
  cmdLine("run", "autodef profile default show")
  cmdLine("run", "defup", "do this after you log in, and after a death")

  step("5", "Profiles for different jobs (optional)")
  say2("A profile can INCLUDE another: hunting = everything in default, plus more.")
  say2("Add something to default later and every profile that includes it gets it.")
  cmdLine("fill", "autodef profile create <name>")
  cmdLine("fill", "autodef profile <name>", "switch to it (then defup)")
  cmdLine("run", "autodef profile include default", "while in the new profile")
  cmdLine("fill", "autodef set <defence> off", "leave out something you included")
  cmdLine("run", "autodef profiles", "list them all")
  say2("<dim_grey>Starlight has a ready plan (everyday, hunting, PvP...): <gold>defset plan<dim_grey>.")
  say2("<gold>defset setup<dim_grey> builds them all, then")
  say2("<gold>defset hunting<dim_grey> switches and raises them. <gold>defset link on<dim_grey> switches")
  say2("defences along with your curing profile (cure bash -> hunting).<reset>")

  step("6", "Handy extras")
  cmdLine("run", "autodef pause", "stop re-raising for a moment (before a teleport)")
  cmdLine("run", "autodef resume")
  cmdLine("fill", "autodef now <defence>", "raise one right now, without adding it")
  cmdLine("fill", "autodef profile <name> set lowering=auto", "drop costly defences")
  say2("<dim_grey>  (like Charismatic Aura's mana drain) when you switch away<reset>")
  cmdLine("run", "autodef config", "e.g. CONTAINERS, where your origami and such are kept")
  cmdLine("fill", "autodef profile export <name> flat", "share a profile with a friend")
  cecho("\n     <dim_grey>The whole story: <reset>")
  run("help 13.14")
  cecho("\n\n")
end

----------------------------------------------------------------------
-- The plan: which profiles to have, what's in each and why
local function defLink(d)
  -- green = up now, gold = you can raise it, grey = you can't yet
  local k = S.known and S.known[d]
  if not next(S.known or {}) then fg("gold")
  elseif not k or k.mark == " " then fg("dim_grey")
  elseif k.mark == "+" then fg("green")
  else fg("gold") end
  echoLink(d, string.format("expandAlias(%q)", "defset why " .. d), D.why[d] or "defset why " .. d, true)
  resetFormat()
end
local function defRow(label, list)
  if not list or #list == 0 then return end
  cecho(string.format("       <dim_grey>%-7s<reset>", label))
  for i, d in ipairs(list) do
    if i > 1 then echo(", ") end
    defLink(d)
  end
  echo("\n")
end

function D.plan()
  cecho("\n<dim_grey>   ·  ˚  <gold>✦<dim_grey>  .   ˚   ·   <gold>✧<dim_grey>   .  ˚    ·   <gold>✦<dim_grey>  ˚  .<reset>\n")
  cecho("<gold>        ✦  Y O U R   D E F E N C E   P L A N  ✦<reset>\n")
  cecho("<dim_grey>   One profile for each kind of day. Each builds on the one above it,\n")
  cecho("   so whatever you add to default turns up everywhere. Click a defence\n")
  cecho("   to see why it's there, or a profile to switch to it.<reset>\n")
  if not next(S.known) then
    cecho("   <white>First: <reset>")
    fg("gold"); echoLink("defset scan", [[expandAlias("defset scan")]], "read DEFS LIST so Starlight knows what you have", true); resetFormat()
    cecho("  <dim_grey>so Starlight knows which defences you have<reset>\n")
  else
    cecho("   <green>green<dim_grey> = up now   <gold>gold<dim_grey> = you can raise it   grey = not yet<reset>\n")
  end
  local groups = {
    { "Everyday", { "default" } },
    { "Hunting", { "hunting", "advhunt", "grimkeep" } },
    { "PvP", { "pvp", "pvpgroup" } },
  }
  local shown = {}
  for _, g in ipairs(groups) do
    cecho("\n <white>" .. g[1] .. "<reset>\n")
    for _, n in ipairs(g[2]) do
      local p = D.profiles[n]
      if p then
        shown[n] = true
        echo("   ")
        fg("cyan"); echoLink(n, string.format("expandAlias(%q)", "defset " .. n), "switch to " .. n .. " and defup", true); resetFormat()
        cecho((n == S.current and " <green>(now)<reset>" or "") .. "  <dim_grey>" .. (p.note or "") .. "<reset>\n")
        if p.include then cecho("       <dim_grey>builds on<reset> " .. p.include .. "\n") end
        defRow("keepup", p.keepup); defRow("defup", p.defup); defRow("off", p.off)
        if p.suggest then defRow("ideas", p.suggest) end
        if p.tea then cecho("       <dim_grey>tea    <reset>" .. (D.teaName[p.tea] or p.tea) .. "\n") end
      end
    end
  end
  local mine = {}
  for _, n in ipairs(names()) do if not shown[n] then table.insert(mine, n) end end
  if #mine > 0 then
    cecho("\n <white>Fights you've planned for<reset>\n")
    for _, n in ipairs(mine) do
      local p = D.profiles[n]
      echo("   ")
      fg("cyan"); echoLink(n, string.format("expandAlias(%q)", "defset " .. n), "switch to " .. n, true); resetFormat()
      cecho("  <dim_grey>" .. (p.note or "") .. "<reset>\n")
      defRow("keepup", p.keepup); defRow("defup", p.defup); defRow("off", p.off)
    end
  end
  cecho("\n <white>Next<reset>\n")
  echo("   "); fg("gold"); echoLink("defset setup", [[expandAlias("defset setup")]], "build every profile in the game", true); resetFormat()
  cecho("  <dim_grey>build all of these in the game (safe to run again)<reset>\n")
  echo("   "); fg("gold"); echoLink("defset threats", [[expandAlias("defset threats")]], "what counters what", true); resetFormat()
  cecho("  <dim_grey>make PvP profiles for particular fights<reset>\n")
  echo("   "); fg("gold"); echoLink("defset guide", [[expandAlias("defset guide")]], "how AutoDef works", true); resetFormat()
  cecho("  <dim_grey>how the game's AutoDef works, step by step<reset>\n")
  cecho("   <dim_grey>Change one: <cyan>defset add PROFILE DEFENCE keepup|defup|off<reset>\n\n")
end

local function threatOf(word)
  word = word:lower()
  if D.threats[word] then return word end
  return D.threatWords[word]
end

function D.threatList()
  say("What counters what. Click one to make a PvP profile for it.")
  local keys = {}
  for k in pairs(D.threats) do table.insert(keys, k) end
  table.sort(keys)
  for _, k in ipairs(keys) do
    local t = D.threats[k]
    echo("  ")
    fg("cyan"); echoLink(string.format("%-10s", k), string.format("expandAlias(%q)", "defset vs " .. k), "make and switch to vs-" .. k, true); resetFormat()
    local list = {}
    for _, d in ipairs(t.keepup or {}) do table.insert(list, d) end
    for _, d in ipairs(t.defup or {}) do table.insert(list, d) end
    for i, d in ipairs(list) do if i > 1 then echo(", ") end; defLink(d) end
    cecho("  <dim_grey>" .. (t.note or "") .. "<reset>\n")
  end
  local g = {}
  for name, ts in pairs(D.presetGroups) do if not S.groups[name] then table.insert(g, name .. " = " .. table.concat(ts, ", ")) end end
  for name, ts in pairs(S.groups) do table.insert(g, name .. " = " .. table.concat(ts, ", ")) end
  table.sort(g)
  if #g > 0 then
    cecho("  <white>Groups and pathways<reset>\n")
    for _, line in ipairs(g) do
      local name = line:match("^(%S+)")
      echo("    "); fg("cyan"); echoLink(line, string.format("expandAlias(%q)", "defset vs " .. name), "make and switch to vs-" .. name, true); resetFormat(); echo("\n")
    end
  end
  cecho("  <dim_grey>Several at once: <gold>defset vs aeon mental<dim_grey>. Note a group or pathway:\n")
  cecho("  <gold>defset group NAME = aeon, paralysis<dim_grey>. Teach a new counter:\n")
  cecho("  <gold>defset learn THREAT DEFENCE WHY<reset>\n")
end

function D.explain(word)
  word = word:lower()
  local t = threatOf(word)
  if t then
    local x = D.threats[t]
    local list = {}
    for _, d in ipairs(x.keepup or {}) do table.insert(list, d) end
    for _, d in ipairs(x.defup or {}) do table.insert(list, d) end
    say("<white>" .. t .. "<reset>: " .. table.concat(list, ", ") .. ". " .. (x.note or ""))
    for _, d in ipairs(list) do if D.why[d] then cecho("   <gold>" .. d .. "<reset>  " .. D.why[d] .. "\n") end end
    return
  end
  local inside = {}
  for _, n in ipairs(names()) do
    local p = D.profiles[n]
    for _, kind in ipairs({ "keepup", "defup" }) do
      for _, d in ipairs(p[kind] or {}) do if d == word then table.insert(inside, n .. " (" .. kind .. ")") end end
    end
  end
  local k = S.known[word]
  if D.why[word] then
    say("<gold>" .. word .. "<reset>: " .. D.why[word])
  else
    say("<gold>" .. word .. "<reset>: asking the game...")
    send("defs info " .. word, false)
  end
  if k then
    cecho("   <dim_grey>" .. (k.mark == "+" and "up now" or k.mark == "*" and "you can raise it" or "you can't raise it yet") ..
          (k.how and k.how[1] and " - " .. table.concat(k.how, " / ") or "") .. "<reset>\n")
  end
  if #inside > 0 then cecho("   <dim_grey>in: " .. table.concat(inside, ", ") .. "<reset>\n") end
end

-- defset vs aeon mental  /  defset vs <group>
function D.vs(words)
  local threats, label = {}, {}
  for w in words:lower():gmatch("[%w_]+") do
    local grp = S.groups[w] or D.presetGroups[w]
    if grp then
      for _, t in ipairs(grp) do table.insert(threats, t) end
      table.insert(label, w)
    else
      local t = threatOf(w)
      if not t then
        say("Starlight doesn't know <white>" .. w .. "<reset>. " ..
            "See <gold>defset threats<reset>, or teach it: <gold>defset learn " .. w .. " <defence><reset>")
        return
      end
      table.insert(threats, t); table.insert(label, t)
    end
  end
  if #threats == 0 then D.threatList(); return end
  local name = "vs-" .. table.concat(label, "-")
  local base = D.profiles.pvp
  local p = { note = "PvP against " .. table.concat(label, " + ") .. ".", include = "pvp",
              keepup = {}, defup = {}, off = {} }
  local have = {}
  local function inBase(d)
    for _, kind in ipairs({ "keepup", "defup" }) do
      for _, x in ipairs(base[kind] or {}) do if x == d then return true end end
    end
  end
  for _, t in ipairs(threats) do
    local x = D.threats[t] or {}
    for _, d in ipairs(x.keepup or {}) do if not inBase(d) and not have[d] then have[d] = true; table.insert(p.keepup, d) end end
    for _, d in ipairs(x.defup or {}) do if not inBase(d) and not have[d] then have[d] = true; table.insert(p.defup, d) end end
    for _, d in ipairs(x.off or {}) do table.insert(p.off, d) end
    if x.tea then
      if p.tea and p.tea ~= x.tea then
        say("Only one tea stands at a time: " .. (D.teaName[p.tea] or p.tea) .. " or " ..
            (D.teaName[x.tea] or x.tea) .. ". Going with " .. (D.teaName[x.tea] or x.tea) ..
            " (the last one you named).")
      end
      p.tea = x.tea
    end
  end
  S.made[name] = p; save(); D.merge()
  local extra = {}
  for _, d in ipairs(p.keepup) do table.insert(extra, d) end
  for _, d in ipairs(p.defup) do table.insert(extra, d) end
  say("Made <cyan>" .. name .. "<reset>: solo PvP" ..
      (p.tea and " with " .. (D.teaName[p.tea] or p.tea) .. " tea" or "") ..
      (#extra > 0 and ", plus " .. table.concat(extra, ", ") or "") .. ".")
  local list = D.commands(name)
  sendAll(list, function() D.switch(name); skippedNote() end)
end

function D.add(profile, def, kind)
  if def == "timeslip" and kind ~= "off" then
    say("Timeslip is never raised for you. Use your <gold>tls<reset> shortcut."); return
  end
  if not D.profiles[profile] then
    say("No profile called " .. profile .. ". Profiles: " .. table.concat(names(), ", ")); return
  end
  S.extra[profile] = S.extra[profile] or {}
  local x = S.extra[profile]
  for _, k in ipairs({ "keepup", "defup", "off" }) do x[k] = x[k] or {}; dropFrom(x[k], def) end
  table.insert(x[kind], def)
  save(); D.merge()
  sendAll({ "autodef profile " .. profile .. " set " .. def .. " " .. kind })
  say("<cyan>" .. profile .. "<reset>: " .. def .. " " .. kind .. ". " ..
      (D.why[def] and "" or "Tell Starlight why with <gold>defset learn <threat> " .. def .. " <why><reset>"))
end

if D.alias then killAlias(D.alias) end
D.alias = tempAlias([[^defset(?:\s+(\S+)(?:\s+(.+?))?)?\s*$]], function()
  local a, rest = matches[2] and matches[2]:lower(), matches[3]
  local b = rest and rest:lower():match("^(%S+)")
  if not a then D.list()
  elseif a == "setup" then D.setup()
  elseif a == "guide" or a == "help" then D.guide()
  elseif a == "plan" then D.plan()
  elseif a == "scan" then D.scan()
  elseif a == "threats" or a == "threat" then D.threatList()
  elseif a == "why" then if b then D.explain(b) else D.plan() end
  elseif a == "vs" then D.vs(rest or "")
  elseif a == "add" then
    local prof, def, kind = (rest or ""):lower():match("^(%S+)%s+(%S+)%s+(%a+)$")
    if not (prof and (kind == "keepup" or kind == "defup" or kind == "off")) then
      say("Use: <gold>defset add PROFILE DEFENCE keepup|defup|off<reset>")
    else D.add(prof, def, kind) end
  elseif a == "group" then
    local name, list = (rest or ""):lower():match("^(%S+)%s*=?%s*(.*)$")
    if not name then say("Use: <gold>defset group NAME = aeon, paralysis<reset>"); return end
    local ts = {}
    for w in list:gmatch("[%w_]+") do
      local t = threatOf(w)
      if t then table.insert(ts, t) else say("Unknown threat <white>" .. w .. "<reset> (see defset threats)") end
    end
    if #ts == 0 then
      S.groups[name] = nil; save(); say("Forgot " .. name .. ".")
    else
      S.groups[name] = ts; save()
      say("<white>" .. name .. "<reset> hits with " .. table.concat(ts, ", ") .. ". " ..
          "Make the profile with <gold>defset vs " .. name .. "<reset>")
    end
  elseif a == "learn" then
    local t, def, why = (rest or ""):match("^(%S+)%s+(%S+)%s*(.*)$")
    if not t then say("Use: <gold>defset learn THREAT DEFENCE WHY<reset>"); return end
    t, def = t:lower(), def:lower()
    t = threatOf(t) or t
    S.learned[t] = S.learned[t] or { defs = {}, why = {} }
    addTo(S.learned[t].defs, def)
    if why ~= "" then S.learned[t].why[def] = why; D.why[def] = why end
    save(); D.merge()
    say("Learned: <gold>" .. def .. "<reset> helps against <white>" .. t .. "<reset>.")
  elseif a == "show" then send("autodef profile " .. (b or S.current or "default") .. " show")
  elseif a == "rechant" then return     -- handled below
  elseif a == "link" then
    S.linked = (b ~= "off"); save()
    say("Defences follow curing profiles: " .. (S.linked and "on" or "off"))
  else D.switch(a) end
end)

-- cure bash -> hunting defences
if D.handler then killAnonymousEventHandler(D.handler) end
D.handler = registerAnonymousEventHandler("starlight curing profile", function(_, cureName)
  local target = S.linked and D.link[cureName]
  if target and target ~= S.current then D.switch(target) end
end)

----------------------------------------------------------------------
-- Raise a defence again when it fades, but only when you're not bashing
-- (Bloom off, nothing to fight). While you're busy, it waits.
D.rechant = {
  { line = [[^You feel your fortune subside\.$]], cmd = "chant fortuna", name = "Fortuna" },
  -- used up when it saves you, so raise it again straight away, even mid-fight
  { line = [[^Your enhanced vivaciousness repels blackout\.$]], cmd = "drink blacktea", name = "Black tea", now = true },
}
if S.rechant == nil then S.rechant = true end

local function busy()
  local W = starlight.walk
  if bl and bl.active then return true end
  if W and W.fighting and W.fighting() then return true end
  return false
end

function D.raiseWhenFree(r)
  if not S.rechant then return end
  if busy() and not r.now then
    if D.waitTimer then killTimer(D.waitTimer) end
    D.waitTimer = tempTimer(5, function() D.waitTimer = nil; D.raiseWhenFree(r) end)
    return
  end
  local H = starlight.hunt
  if H and H.q and H.qTry then
    for _, c in ipairs(H.q) do if c == r.cmd then return end end
    table.insert(H.q, r.cmd); H.qTry()
  else
    send(r.cmd)
  end
  say(r.name .. (r.now and " used up, raising it again." or " faded, raising it again."))
end

for _, id in ipairs(D.rechantTrigs or {}) do killTrigger(id) end
D.rechantTrigs = {}
for _, r in ipairs(D.rechant) do
  local rr = r
  table.insert(D.rechantTrigs, tempRegexTrigger(rr.line, function() D.raiseWhenFree(rr) end))
end

if D.rechantAlias then killAlias(D.rechantAlias) end
D.rechantAlias = tempAlias([[^defset rechant(?:\s+(on|off))?$]], function()
  if matches[2] then S.rechant = (matches[2] == "on"); save() end
  local names = {}
  for _, r in ipairs(D.rechant) do table.insert(names, r.name) end
  say("Raise again when it fades (when you're not bashing): " .. table.concat(names, ", ") ..
      " - " .. (S.rechant and "<green>on" or "<red>off"))
end)
