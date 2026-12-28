--[[
  Starlight - Tarot
  ----------------------------------------------------------------------
  Every card you know, ready to fling. Cards you throw at someone go in
  your input line with your target filled in; cards you fling at the
  ground (Fool, Warrior, Enigma...) can be clicked to send straight away.

    tarot                 all your cards, what they do, and their cost
    tarot <card>          the game's own page for it (AB TAROT <card>)
    tarot combo           a simple order for a tarot fight

  Making cards, start to finish:
    tarot 100 hermit      plan it: reads your DECKLIST first, uses the
                          blankcards you have, then wood for the rest,
                          herbs and palettes, then [go]
    tarot go              do the plan: OUTD your blanks, OUTR wood, mix
                          only the tints your rift is short of, OUTR one
                          of each tint per palette, prepare palettes,
                          PAPERCRAFT CARDS,
                          inscribe every card, IND them into your deck,
                          then INR EVERYTHING to put leftovers back
    tarot stop            stop part way
    tarot set palette <n> applications one palette paints (15)
    tarot set tints buy   you buy your tints: never mix, just say if
                          your rift is short
    tarot set tints make  mix whatever your rift is short of (default)
  Each card takes "applications" of paint (AB TAROT shows them: hermit 1,
  aeon 2, world 10). A palette holds 15, so Starlight inscribes a
  palette's worth at a time (INSCRIBE 15 CARD WITH HERMIT, INSCRIBE 7
  CARD WITH AEON...) and works out how many palettes you need.

  One step at a time:
    tarot make            the steps, and what you're short of
    tarot cards <n>       PAPERCRAFT CARDS n times (1 wood = 20 blank cards)
    tarot paint <n>       mix one of each tincture and PREPARE PALETTE, n times
                          (rosehips, pennyroyal, arnica, myrtle, galingale,
                          yarrow, juniper, sparkleberry, gold and faeleaf)
  Each goes the moment the game is ready (waits for balance/equilibrium
  if a step needs it, and tries again if it bounced).

  Six of these are defences the game's AutoDef knows (DEFS LIST):
  starleaper, tarotprincess, tarotfool, tarotenigma, tarotwarrior and
  tarotworld. Starleaper (an idea for everyday) and Princess (solo PvP)
  are in your defence plan (defset plan). The others are attacks you set
  up just before a fight, so they're left to you.

  When someone flings tarot at YOU: aeon -> quicksilver, moon ->
  white tea, lust and lovers -> oolong tea. Only one tea at a time, so
  defset vs tarot goes with oolong; defset vs aeon mental for a Moon
  user. World shatters magical shields, so don't lean on yours.
--]]

starlight = starlight or {}
starlight.tarot = starlight.tarot or {}
local T = starlight.tarot
local function say(msg)
  starlight.put("<white>[<gold>tarot<white>]<reset> " .. msg)
  if getCurrentLine() ~= "" then cecho("\n") end   -- so the next line starts fresh
end

-- at = "target" (goes in your input line), "ground" (sent), "player", or
-- a full command. power = power it costs.
T.cards = {
  { "aeon",      "target", "Slows them through time (curse of the Aeon)." },
  { "moon",      "target", "Stupidity, confusion and paranoia.", power = 2 },
  { "hangedman", "target", "Ties them up in ropes." },
  { "lovers",    "target", "They fall in love with the world: pacified, can't harm anyone." },
  { "lust",      "target", "They lust after you and count you as an ally." },
  { "judge",     "target", "Manabarbs (add EGO for egovice)." },
  { "dreamer",   "target", "Drains their ego and mana." },
  { "emperor",   "target", "Makes them follow you." },
  { "soulless",  "target", "Rub it on them 7 times, then fling. You can't act while it works. 1 power empowers a rub (2 charges)." },
  { "warrior",   "ground", "Your next 3 attacking cards also hurt (unblockable)." },
  { "enigma",    "ground", "Your next 3 flings bring a random extra card.", power = 3 },
  { "fool",      "ground", "Hides your next 3 flings behind a jester.", power = 3 },
  { "world",     "ground", "Your flings shatter magical shields (first 5 that do).", power = 5 },
  { "princess",  "ground", "Stores a rescue: BESEECH PRINCESS later cures afflictions and restores you.", power = 5 },
  { "starleaper","ground", "If you're attacked unawares, you fly to the next room." },
  { "fall",      "ground", "A tower collapses here, blocking some exits." },
  { "healer",    "target", "Heals you or someone else." },
  { "magician",  "player", "Refills a player's mana." },
  { "empress",   "player", "Summons an ally to you (anywhere on the continent if you've lusted them)." },
  { "teacher",   "target", "Teaches them a skill for a day (once a month each)." },
  { "hermit",    "fling hermit at ground", "Takes you where you activated it (if nobody's there). ACTIVATE HERMIT to set it." },
  { "catacombs", "fling catacombs at ground", "The Catacombs of the Dead, to many villages." },
}

local function target()
  -- whoever you've set as target (a global "target", as most systems use)
  if type(_G.target) == "string" and _G.target ~= "" then return _G.target end
  return nil
end

function T.list()
  cecho("\n<dim_grey>   ·  ˚  <gold>✦<dim_grey>  .   ˚   ·   <gold>✧<dim_grey>   .  ˚    ·   <gold>✦<dim_grey>  ˚  .<reset>\n")
  cecho("<gold>                ✦  T A R O T  ✦<reset>\n")
  cecho("<dim_grey>   Gold cards go at once. Cyan ones go in your input line to aim.\n")
  cecho("   Click the ? for the game's own page.<reset>\n")
  local groups = {
    { "At your foe", "target" }, { "On yourself", "ground" },
    { "Helping others", "player" }, { "Travel", "travel" },
  }
  for _, g in ipairs(groups) do
    cecho("\n <white>" .. g[1] .. "<reset>\n")
    for _, c in ipairs(T.cards) do
      local name, at, what = c[1], c[2], c[3]
      local kind = (at == "target" or at == "ground" or at == "player") and at or "travel"
      if name == "healer" or name == "teacher" then kind = "player" end
      if kind == g[2] then
        echo("   ")
        if at == "ground" or kind == "travel" then
          local cmd = (at == "ground") and ("fling " .. name .. " at ground") or at
          fg("gold"); echoLink(string.format("%-10s", name), string.format("send(%q)", cmd), cmd, true)
        else
          local cmd = "fling " .. name .. " at "
          fg("cyan")
          echoLink(string.format("%-10s", name),
            string.format("clearCmdLine(); appendCmdLine(%q .. ((starlight.tarot.target and starlight.tarot.target()) or ''))", cmd),
            cmd .. "...", true)
        end
        resetFormat()
        fg("dim_grey"); echoLink(" ? ", string.format("send(%q)", "ab tarot " .. name), "AB TAROT " .. name:upper(), true); resetFormat()
        cecho(what .. (c.power and " <dim_grey>(" .. c.power .. " power)<reset>" or "") ..
              (T.deck[name] and " <cyan>x" .. T.deck[name] .. "<reset>" or "") .. "\n")
      end
    end
  end
  cecho("\n   <dim_grey>Your deck: <reset>")
  fg("gold"); echoLink("decklist", [[send("decklist")]], "what's in your tarot rift", true); resetFormat()
  cecho("   <dim_grey>Take cards out: <cyan>outd 10 aeon<dim_grey>   Put back: <cyan>ind 10 aeon<reset>\n")
  cecho("   <dim_grey>Make more: <reset>")
  fg("gold"); echoLink("tarot make", [[expandAlias("tarot make")]], "cards, tinctures, palette", true); resetFormat()
  cecho("   <dim_grey>Setting up a fight: <reset>")
  fg("gold"); echoLink("tarot combo", [[expandAlias("tarot combo")]], "", true); resetFormat()
  echo("\n\n")
end
T.target = target

function T.combo()
  say("Setting up a tarot fight:")
  cecho("   <white>Before<reset>  fling warrior at the ground: your next 3 attacking cards also hurt.\n")
  cecho("          enigma (3 power) for a random extra card, or fool (3) to hide them.\n")
  cecho("          world (5) if they hide behind magical shields.\n")
  cecho("          princess (5) so you can BESEECH PRINCESS when it goes badly.\n")
  cecho("   <white>Aeon<reset>    if they have quicksilver up, the first aeon only strips it.\n")
  cecho("   <dim_grey>Your own defences against tarot users: <gold>defset vs tarot<reset>\n")
end

----------------------------------------------------------------------
-- Making cards: blank cards (papercraft) + a palette (six tinctures)
T.tinctures = {
  { "red",    { rosehips = 2 } },
  { "blue",   { pennyroyal = 2 } },
  { "yellow", { arnica = 2 } },
  { "green",  { myrtle = 1, galingale = 1, yarrow = 1 } },
  { "purple", { juniper = 2, sparkleberry = 1 } },
  { "gold",   { gold = 2, faeleaf = 1 } },
}

local function shopping(n)
  local need, order = {}, {}
  for _, t in ipairs(T.tinctures) do
    for herb, k in pairs(t[2]) do
      if not need[herb] then table.insert(order, herb) end
      need[herb] = (need[herb] or 0) + k * n
    end
  end
  local parts = {}
  for _, herb in ipairs(order) do table.insert(parts, need[herb] .. " " .. (herb == "gold" and "gold coins" or herb)) end
  return table.concat(parts, ", ")
end

local function run(list, done)
  local D = starlight.defs
  if D and D.sendAll then D.sendAll(list, done)
  else for _, c in ipairs(list) do if type(c) == "string" then send(c, false) end end; if done then done() end end
end

-- Paint each card takes (Applications, from AB TAROT)
T.apps = { healer = 1, emperor = 1, magician = 1, hangedman = 1, fool = 1, hermit = 1,
  empress = 1, teacher = 4, lovers = 1, warrior = 2, fall = 1, moon = 2, dreamer = 1,
  judge = 1, starleaper = 3, catacombs = 2, princess = 5, aeon = 2, lust = 1, enigma = 5,
  soulless = 10, world = 10 }

T.file = getMudletHomeDir() .. "/starlight_tarot.lua"
if not T.S then
  T.S = {}
  if io.exists(T.file) then table.load(T.file, T.S) end
end
local S = T.S
local function save() table.save(T.file, S) end
S.palette = S.palette or 15   -- one palette paints 15 applications

-- Your deck, read whenever DECKLIST shows it:
-- |  blankcard:         30   dreamer:           10   emperor:   10   |
T.deck = T.deck or {}
T.rift = T.rift or {}
-- Boxed lists (DECKLIST and IR) look like:
-- +------------- Tarot Cards +      +------------- Tinctures +
-- |  blankcard:   30   dreamer:  10 |  bluetint:  12   goldtint:  12 |
for _, id in ipairs(T.boxTrigs or {}) do killTrigger(id) end
T.boxTrigs = {
  tempRegexTrigger([[^Glancing into your rift, you see:$]], function() T.rift = {}; T.box = "rift" end),
  tempRegexTrigger([[^\+-+ (.+?) \+$]], function()
    if matches[2] == "Tarot Cards" then T.deck = {}; T.box = "deck"
    elseif T.box ~= "rift" then T.box = nil end
  end),
  tempRegexTrigger([[^\|\s+\w+:\s+\d+.*$]], function()
    local into = (T.box == "deck" and T.deck) or (T.box == "rift" and T.rift)
    if not into then return end
    -- the pattern runs to the end of the line, so the match is the whole
    -- row (all three items on it), whatever else is going on in Mudlet
    for name, k in matches[1]:gmatch("(%a+):%s+(%d+)") do into[name:lower()] = tonumber(k) end
  end),
  -- a long rift comes in pages: keep reading while Starlight is planning
  tempRegexTrigger([[^Type MORE to continue reading\.]], function()
    if T.reading then send("more", false) end
  end),
  tempRegexTrigger([[^\+-+\+$]], function()
    if T.box and T.reading then T.reading[T.box] = true; T.readCheck() end
    T.box = nil
  end),
}

-- tarot 100 hermit: look at your deck and rift first, then plan
function T.plan(n, card)
  if not T.apps[card] then
    say("I don't know a card called <white>" .. card .. "<reset>. Type <gold>tarot<reset> for the list.")
    return
  end
  -- plan once both lists have been read to the end (DECKLIST, then IR)
  T.reading = { deck = false, rift = false, n = n, card = card }
  send("decklist", false)
  send("ir", false)
  if T.readTimer then killTimer(T.readTimer) end
  -- safety net only, in case a list never shows (an empty deck)
  T.readTimer = tempTimer(5, function() T.readTimer = nil; T.readCheck(true) end)
end

function T.readCheck(force)
  local r = T.reading
  if not r then return end
  if not force and not (r.deck and r.rift) then return end
  T.reading = nil
  if T.readTimer then killTimer(T.readTimer); T.readTimer = nil end
  T.planNow(r.n, r.card)
end

-- tarot 100 hermit -> the plan (nothing sent until tarot go)
function T.planNow(n, card)
  if not T.apps[card] then
    say("I don't know a card called <white>" .. card .. "<reset>. Type <gold>tarot<reset> for the list.")
    return
  end
  local apps = T.apps[card] * n
  local blanks = T.deck.blankcard or 0
  local useBlanks = math.min(blanks, n)
  local wood = math.ceil((n - useBlanks) / 20)
  local p = { n = n, card = card, wood = wood, apps = apps, blanks = useBlanks }
  local have = T.deck[card]
  say(string.format("<white>%d %s<reset>%s: %d applications of paint.", n, card,
      have and string.format(" <dim_grey>(you have %d already)<reset>", have) or "", apps))
  cecho(string.format("   Cards: %d blankcard%s from your deck%s\n", useBlanks, useBlanks == 1 and "" or "s",
      wood > 0 and string.format(", %d more from %d wood", n - useBlanks, wood) or " (no wood needed)"))
  local missing = false
  if not S.palette then
    cecho("   <white>How much does one palette paint?<reset> Make one and PROBE it, then\n")
    cecho("   <cyan>tarot set palette N<reset>  <dim_grey>(N = applications it holds)<reset>\n")
    missing = true
  else
    p.per = math.max(1, math.floor(S.palette / T.apps[card]))   -- cards per palette
    p.palettes = math.ceil(n / p.per)
    -- tints you already have in your rift count first
    p.mix, p.short = {}, {}
    local tintLine, herbNeed = {}, {}
    for _, t in ipairs(T.tinctures) do
      local have = T.rift[t[1] .. "tint"] or 0
      local want = math.max(0, p.palettes - have)
      table.insert(tintLine, string.format("%s %d", t[1], have))
      if want > 0 then
        if S.tints == "buy" then table.insert(p.short, want .. " " .. t[1] .. "tint")
        else
          p.mix[t[1]] = want
          for herb, k in pairs(t[2]) do herbNeed[herb] = (herbNeed[herb] or 0) + k * want end
        end
      end
    end
    cecho(string.format("   %d palette%s <dim_grey>(%d %s each)<reset>: one of each tint per palette.\n",
      p.palettes, p.palettes > 1 and "s" or "", p.per, card))
    if next(T.rift) then cecho("   <dim_grey>Tints in your rift: " .. table.concat(tintLine, ", ") .. "<reset>\n") end
    if #p.short > 0 then
      cecho("   <red>Short of tints:<reset> " .. table.concat(p.short, ", ") ..
            " <dim_grey>(buy them, or tarot set tints make)<reset>\n")
      missing = true
    end
    local herbs, low = {}, {}
    for herb, k in pairs(herbNeed) do
      local label = herb == "gold" and "gold coins" or herb
      table.insert(herbs, k .. " " .. label)
      if herb ~= "gold" and next(T.rift) and (T.rift[herb] or 0) < k then
        table.insert(low, string.format("%s (need %d, have %d)", herb, k, T.rift[herb] or 0))
      end
    end
    table.sort(herbs)
    if #herbs > 0 then
      local mixes = {}
      for _, t in ipairs(T.tinctures) do if p.mix[t[1]] then table.insert(mixes, p.mix[t[1]] .. " " .. t[1]) end end
      cecho("   Mixing " .. table.concat(mixes, ", ") .. ". Herbs: " .. table.concat(herbs, ", ") .. "\n")
    elseif S.tints ~= "buy" then
      cecho("   <dim_grey>No mixing needed: your rift has enough tints.<reset>\n")
    end
    if #low > 0 then
      cecho("   <red>Short of herbs:<reset> " .. table.concat(low, ", ") .. "\n")
      missing = true
    end
    if p.wood > 0 and next(T.rift) and (T.rift.wood or 0) < p.wood then
      cecho(string.format("   <red>Short of wood:<reset> need %d, have %d\n", p.wood, T.rift.wood or 0))
      missing = true
    end
    if S.tints ~= "buy" and #herbs > 0 then cecho("   <dim_grey>Buying tints instead? <cyan>tarot set tints buy<reset>\n") end
  end
  T.pending = p
  if missing then
    p.blocked = true
    cecho("   <dim_grey>Once that's sorted, type <gold>tarot " .. n .. " " .. card .. "<dim_grey> again.<reset>\n")
    return
  end
  echo("   ")
  fg("gold"); echoLink("[ go ]", [[expandAlias("tarot go")]], "make them", true); resetFormat()
  cecho("  <dim_grey>or type <gold>tarot go<dim_grey>. <gold>tarot stop<dim_grey> stops part way.<reset>\n")
end

function T.go()
  local p = T.pending
  if not p or not p.palettes then say("Plan it first, e.g. <gold>tarot 100 hermit<reset>"); return end
  if p.blocked then say("Something's short (see the plan). Sort it, then plan again."); return end
  T.pending = nil
  local list, need, order = {}, {}, {}
  local function note(msg) table.insert(list, function() say(msg) end) end
  -- 1. wood and blanks out (herbs and tints stay in the rift: MIX and
  --    PREPARE PALETTE take them from there)
  if p.wood > 0 then table.insert(list, "outr " .. p.wood .. " wood") end
  local b = p.blanks or 0
  while b > 0 do
    local k = math.min(50, b)
    table.insert(list, "outd " .. k .. " blankcard")
    b = b - k
  end
  -- 2. tinctures, then palettes
  if next(p.mix or {}) then
    note("Mixing tinctures...")
    for _, t in ipairs(T.tinctures) do
      if p.mix[t[1]] then table.insert(list, "mix " .. p.mix[t[1]] .. " " .. t[1]) end
    end
  end
  -- PREPARE PALETTE uses tints from your inventory, so take out just enough
  note("Preparing palettes...")
  for _, t in ipairs(T.tinctures) do table.insert(list, "outr " .. p.palettes .. " " .. t[1] .. "tint") end
  for i = 1, p.palettes do table.insert(list, "prepare palette") end
  -- 3. blank cards
  if p.wood > 0 then
    note("Making blank cards...")
    for _ = 1, p.wood do table.insert(list, "papercraft cards") end
  end
  -- 4. inscribe, with a note every 10
  note("Inscribing " .. p.n .. " " .. p.card .. "...")
  local done = 0
  while done < p.n do
    local k = math.min(p.per, p.n - done)
    table.insert(list, "inscribe " .. k .. " card with " .. p.card)
    done = done + k
    if done < p.n then
      local d = done
      table.insert(list, function() starlight.put("<dim_grey>[tarot] " .. d .. "/" .. p.n .. " " .. p.card .. "<reset>") end)
    end
  end
  -- 5. into your deck, 50 at a time (and any spare blanks back too)
  local spare = p.blanks + p.wood * 20 - p.n
  if spare > 0 then table.insert(list, "ind " .. math.min(spare, 50) .. " blankcard") end
  local left = p.n
  while left > 0 do
    local k = math.min(50, left)
    table.insert(list, "ind " .. k .. " " .. p.card)
    left = left - k
  end
  -- anything left over (tints, herbs, wood) back in the rift
  table.insert(list, "inr everything")
  T.running = true
  say(string.format("Making %d %s: %d steps. <gold>tarot stop<reset> to stop.", p.n, p.card, #list))
  run(list, function()
    T.running = false
    say("<white>Done:<reset> " .. p.n .. " " .. p.card .. " in your deck.")
    send("decklist", false)
  end)
end

-- if the game says you've run out of something, stop rather than send
-- the same failing command a hundred times
if T.failTrig then killTrigger(T.failTrig) end
T.failTrig = tempRegexTrigger([[^(?:You (?:don't|do not) have|You need|You have no|You lack|You must have|There (?:is|are) no) .*$]], function()
  if T.running then
    say("The game said: <white>" .. matches[1] .. "<reset>")
    T.stop()
  end
end)

function T.stop()
  local D = starlight.defs
  if D then D.batch = {}; D.after = nil end
  T.running = false
  say("Stopped. Whatever was already made is in your inventory (<gold>inr everything<reset> tidies up).")
end

function T.make()
  say("Making tarot cards, start to finish:")
  cecho("   <white>1<reset>  Blank cards: <gold>papercraft cards<reset>  <dim_grey>(1 wood = 20 cards)<reset>\n")
  cecho("   <white>2<reset>  Six tinctures, one of each colour:\n")
  for _, t in ipairs(T.tinctures) do
    local parts = {}
    for herb, k in pairs(t[2]) do table.insert(parts, k .. " " .. herb) end
    table.sort(parts)
    cecho(string.format("        <gold>mix %-7s<reset> <dim_grey>%s<reset>\n", t[1], table.concat(parts, ", ")))
  end
  cecho("   <white>3<reset>  <gold>prepare palette<reset>  <dim_grey>(uses one of each tincture)<reset>\n")
  cecho("   <white>4<reset>  Paint the cards: <gold>inscribe 15 card with hermit<reset>  <dim_grey>(a palette paints 15 applications)<reset>\n")
  cecho("   <dim_grey>For one palette you need: " .. shopping(1) .. "<reset>\n")
  cecho("   <dim_grey>Do it all: <cyan>tarot cards 1<dim_grey>, then <cyan>tarot paint 1<reset>\n")
end

function T.cards(n)
  local list = {}
  for _ = 1, n do table.insert(list, "papercraft cards") end
  say("Making " .. (n * 20) .. " blank cards from " .. n .. " wood...")
  run(list, function() say("Done: about " .. (n * 20) .. " blank cards.") end)
end

function T.paint(n)
  say("Paint for " .. n .. " palette" .. (n > 1 and "s" or "") .. ". You'll need " .. shopping(n) .. ".")
  local list = {}
  for _, t in ipairs(T.tinctures) do table.insert(list, "mix " .. n .. " " .. t[1]) end
  for _ = 1, n do table.insert(list, "prepare palette") end
  run(list, function() say("Done. " .. n .. " palette" .. (n > 1 and "s" or "") .. " ready.") end)
end

if T.alias then killAlias(T.alias) end
-- tarot 100 hermit / tarot set ...
if T.planAlias then killAlias(T.planAlias) end
T.planAlias = tempAlias([[^tarot\s+(\d+)\s+(\w+)$]], function()
  T.plan(tonumber(matches[2]), matches[3]:lower())
end)
if T.setAlias then killAlias(T.setAlias) end
T.setAlias = tempAlias([[^tarot set (palette|tints?)\s+(.+)$]], function()
  local what, val = matches[2], matches[3]
  if what:find("^tint") then
    val = val:lower()
    if val ~= "buy" and val ~= "make" then say("Use: <gold>tarot set tints buy<reset> or <gold>make<reset>"); return end
    S.tints = val; save()
    say(val == "buy" and "Tinctures: you buy them. Starlight skips the herbs and mixing."
                      or "Tinctures: Starlight mixes them from herbs.")
    if T.pending then T.planNow(T.pending.n, T.pending.card) end
    return
  elseif what == "palette" then
    local n = tonumber(val)
    if not n or n < 1 then say("Use: <gold>tarot set palette N<reset>"); return end
    S.palette = n
  end
  save()
  say("Saved: " .. what .. " = <white>" .. tostring(S[what]) .. "<reset>")
  if T.pending then T.planNow(T.pending.n, T.pending.card) end
end)

T.alias = tempAlias([[^tarot(?:\s+(\w+)(?:\s+(\d+))?)?$]], function()
  local w = matches[2] and matches[2]:lower()
  local n = tonumber(matches[3] or "1") or 1
  if n < 1 then n = 1 end
  if not w then T.list()
  elseif w == "go" then T.go()
  elseif w == "stop" then T.stop()
  elseif w == "combo" then T.combo()
  elseif w == "make" then T.make()
  elseif w == "cards" then T.cards(n)
  elseif w == "paint" or w == "palette" then T.paint(n)
  else send("ab tarot " .. w) end
end)
