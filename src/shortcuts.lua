--[[
  Starlight - Shortcuts (and class sets)
  ----------------------------------------------------------------------
  Short words for long commands. Anything you type after a shortcut is
  added on the end (or put where %s is).

    short                         list your shortcuts
    short add <word> <command>    e.g. short add hb starchant holybeing
                                       short add hh starchant holyhealing for %s
    short add <word> <command> in <category>
                                  file it under a help menu category
                                  (survival, hunting, influencing, people,
                                  quests, classes, travel, power, shopping,
                                  setup, mine)
    short remove <word>
  Several commands in one: join them with ;; as usual, e.g.
    short add bfg outr feed;;beast fill feedbag with feed;;inr feed

  Your shortcuts show up in the help menu (sthelp) under the category
  that fits: Starlight guesses from the command (starchant -> classes,
  say/tell -> people, buy -> shopping, directions -> travel...), or puts
  them under Mine.

  Your class's set is switched on by itself when you log in (Starlight
  reads your class from the game). Your own shortcuts always win over the
  class set, so you can change any of them.
--]]

starlight = starlight or {}
starlight.short = starlight.short or {}
local SH = starlight.short

-- Class sets. Celestine to start with; more classes can be added here.
SH.classSets = {
  celestine = {
    -- the skill words themselves
    sc   = "starchant %s",               -- Sacraments
    scl  = "starcall %s",                -- Celestialism
    ev   = "evoke %s",                   -- Highmagic
    abj  = "abjure %s",                  -- Cosmic
    -- favourites
    hb   = "starchant holybeing",
    hh   = "starchant holyhealing for %s",
    th   = "starchant trueheal",
    num  = "starchant numen",
    ben  = "starchant benediction %s",
    rez  = "starchant resurrect %s",
    rad  = "starcall radiance %s",
    wings = "starcall wings",
    halo = "starcall halo",
    ts   = "evoke pentagram",            -- your shield
    tls  = "abjure timeslip",
    stn  = "starcall link node %s",      -- stn 5, stn 10, or just stn (forever)
    fse  = "abjure farscout enemies",
    fsa  = "abjure farscout allies",
    win  = "abjure window %s",
    succ = "succor %s",
    fh   = "farheal %s",
  },
}

SH.file = getMudletHomeDir() .. "/starlight_shortcuts.lua"
if not SH.S then
  SH.S = {}
  if io.exists(SH.file) then table.load(SH.file, SH.S) end
end
local S = SH.S
S.mine = S.mine or {}          -- your own (and your changes)
S.removed = S.removed or {}    -- class shortcuts you switched off
S.cat = S.cat or {}            -- word -> help menu category you chose
-- your old "stn" (always 5) is replaced by the class one, which takes a number
if S.mine.stn == "starcall link node 5" then S.mine.stn = nil end
local function save() table.save(SH.file, S) end
local function say(msg) starlight.put("<white>[<gold>short<white>]<reset> " .. msg) end

-- Help menu categories
SH.CATS = { "survival", "hunting", "influencing", "people", "quests", "classes",
  "travel", "power", "shopping", "setup", "mine" }
local GUESS = {
  classes = { "starchant", "starcall", "evoke", "abjure", "succor", "farheal", "starlink" },
  people = { "say", "tell", "reply", "emote", "hug", "wave", "cheer", "clt%d*", "ct", "gt", "cgt", "ot",
    "ht", "nt", "sht", "msg", "message", "who", "honours", "qw" },
  shopping = { "buy", "order", "wares", "menu", "sell" },
  travel = { "n", "s", "e", "w", "ne", "nw", "se", "sw", "u", "d", "up", "down", "in", "out", "north",
    "south", "east", "west", "path", "transverse", "ascend", "enter", "walk", "goto", "trc", "tre",
    "tret", "trp", "tra" },
  hunting = { "fire", "kill", "attack", "bloom", "hunt", "bash", "beast", "punch", "kick" },
  influencing = { "influence", "inf", "charismaticaura" },
  survival = { "drink", "eat", "apply", "sip", "smoke", "touch", "outr", "inr", "focus", "def",
    "defs", "defset", "cure", "rub", "stand", "wake" },
  power = { "link", "unlink", "lp", "gather", "put" },
}
function SH.guess(cmd)
  local first = (cmd or ""):lower():match("^(%S+)") or ""
  for cat, words in pairs(GUESS) do
    for _, w in ipairs(words) do
      if first:match("^" .. w .. "$") then return cat end
    end
  end
  return "mine"
end
function SH.categoryOf(word)
  if S.cat[word] then return S.cat[word] end
  if not S.mine[word] then return "classes" end    -- from the class set
  return SH.guess(S.mine[word])
end
-- Shortcuts (yours and your class set's) filed under one category
function SH.inCategory(cat)
  local out = {}
  for word, cmd in pairs(SH.all()) do
    if SH.categoryOf(word) == cat then table.insert(out, { word = word, cmd = cmd, mine = S.mine[word] ~= nil }) end
  end
  table.sort(out, function(a, b) return a.word < b.word end)
  return out
end

function SH.class()
  local c = gmcp.Char and gmcp.Char.Status and gmcp.Char.Status.class
  return c and c:lower():match("^(%a+)") or nil
end

-- All shortcuts in effect right now
function SH.all()
  local all = {}
  local set = SH.classSets[SH.class() or ""] or {}
  for k, v in pairs(set) do if not S.removed[k] then all[k] = v end end
  for k, v in pairs(S.mine) do all[k] = v end
  return all
end

local function expand(cmd, rest)
  rest = rest or ""
  if cmd:find("%%s") then
    if rest == "" then
      -- nothing given: drop the "for %s" / " %s" part
      cmd = cmd:gsub("%s+for%s+%%s", ""):gsub("%s*%%s", "")
      return cmd
    end
    return (cmd:gsub("%%s", (rest:gsub("%%", "%%%%"))))
  end
  return rest ~= "" and (cmd .. " " .. rest) or cmd
end

-- While hunting and off balance or equilibrium, a shortcut waits in the
-- queue (and goes first when you're ready) instead of being refused.
function SH.run(cmd)
  local H = starlight.hunt
  local hunting = (bl and bl.active) or (H and H.sweep and H.sweep.active)
  if H and H.q and H.ready and hunting and not H.ready() then
    for _, c in ipairs(H.q) do if c == cmd then return end end
    table.insert(H.q, 1, cmd)
    cecho("\n<dim_grey>[starlight] " .. cmd .. " when you're ready<reset>\n")
    return
  end
  -- several commands joined with ;; go one after the other (each can be
  -- one of your aliases too)
  for part in (cmd .. ";;"):gmatch("(.-);;") do
    part = part:match("^%s*(.-)%s*$")
    if part ~= "" then expandAlias(part, false) end
  end
end

function SH.rebuild()
  for _, id in ipairs(SH.aliases or {}) do killAlias(id) end
  SH.aliases = {}
  for word, cmd in pairs(SH.all()) do
    local c = cmd
    table.insert(SH.aliases, tempAlias("^(?i)" .. word .. "(?: (.+))?$", function()
      SH.run(expand(c, matches[2]))
    end))
  end
end

local TITLES = { survival = "Survival", hunting = "Hunting", influencing = "Influencing",
  people = "People", quests = "Quests", classes = "Classes", travel = "Travel", power = "Power",
  shopping = "Shopping & items", setup = "Setup", mine = "Mine" }

function SH.list()
  local all = SH.all()
  local width = 4
  for k in pairs(all) do width = math.max(width, #k) end
  cecho("\n")
  cecho("<dim_grey>   ·  ˚  <gold>✦<dim_grey>  .   ˚   ·   <gold>✧<dim_grey>   .  ˚    ·   <gold>✦<dim_grey>  ˚  .<reset>\n")
  cecho("<gold>      ✦  S T A R L I G H T   S H O R T C U T S  ✦<reset>\n")
  cecho("<dim_grey>   .  ˚   ·  <gold>✧<dim_grey>   ˚   .   ·   <gold>✦<dim_grey>  ˚   .   ·  <gold>✧<dim_grey>   ˚<reset>\n\n")
  local cls = SH.class() and (SH.class():sub(1, 1):upper() .. SH.class():sub(2))
  cecho("<dim_grey>   " .. (cls and (cls .. " set + yours") or "Yours") ..
    ". Anything you type after the word goes on the end.<reset>\n")
  for _, cat in ipairs(SH.CATS) do
    local list = SH.inCategory(cat)
    if #list > 0 then
      cecho("\n   <white>" .. TITLES[cat] .. "<reset>\n")
      for _, sc in ipairs(list) do
        cecho(string.format("     <gold>%-" .. width .. "s<reset>  ", sc.word))
        echo((sc.cmd:gsub("%%s", "<name>")))
        cecho((sc.mine and "  <dim_grey>(yours)<reset>" or "") .. "\n")
      end
    end
  end
  -- how to make one
  cecho("\n   <white>Make your own:<reset>\n")
  local function ex(word, sends, extra, note)
    local plain = "short add " .. word .. " " .. sends .. (extra and (" " .. extra) or "")
    cecho("     <gold>short add <cyan>" .. word .. " <white>" .. sends ..
      (extra and (" <gold>" .. extra) or "") .. "<reset>" .. string.rep(" ", math.max(2, 46 - #plain)) ..
      "<dim_grey>" .. note .. "<reset>\n")
  end
  ex("bfg", "beast fill feedbag with feed", nil, "type bfg, it sends the rest")
  ex("hh", "starchant holyhealing for %s", nil, "%s = what you type after: hh lorn")
  ex("fl", "fire cat %s", "in hunting", "file it under a menu category")
  cecho("     <gold>short remove <cyan>bfg<reset>" .. string.rep(" ", 46 - 16) .. "<dim_grey>take it away again<reset>\n\n")
end

-- Mudlet splits what you type at ;; before Starlight sees it, so
-- "short add bfg outr feed;;beast fill feedbag with feed;;inr feed" comes
-- in as "short add bfg outr feed", then "beast fill...", then "inr feed".
-- Catch the pieces that follow straight after (holding them back from the
-- game) and put the shortcut back together.
function SH.collectStart(word)
  SH.collect = word
  if SH.collectTimer then killTimer(SH.collectTimer) end
  SH.collectTimer = tempTimer(0.3, function()
    SH.collectTimer, SH.collect = nil, nil
    say("<gold>" .. word .. "<reset> -> " .. S.mine[word] .. "  <dim_grey>(" .. SH.categoryOf(word) .. ")")
  end)
end
if SH.collectEv then killAnonymousEventHandler(SH.collectEv) end
SH.collectEv = registerAnonymousEventHandler("sysDataSendRequest", function(_, piece)
  local word = SH.collect
  if not word or not S.mine[word] then return end
  denyCurrentSend()
  local body, cat = piece:match("^(.-)%s+in%s+(%a+)$")
  if cat and table.contains(SH.CATS, cat:lower()) then piece = body; S.cat[word] = cat:lower() end
  S.mine[word] = S.mine[word] .. ";;" .. piece
  save(); SH.rebuild()
end)

if SH.cmd then killAlias(SH.cmd) end
SH.cmd = tempAlias([[^(?i)short(?:cuts?)?(?:\s+(add|remove)\s+(\w+)(?:\s+(.+))?)?$]], function()
  local op, word, cmd = matches[2] and matches[2]:lower(), matches[3] and matches[3]:lower(), matches[4]
  if op == "add" and word and cmd then
    -- "... in hunting" files it under a category
    local body, cat = cmd:match("^(.-)%s+in%s+(%a+)$")
    if cat and table.contains(SH.CATS, cat:lower()) then cmd = body; S.cat[word] = cat:lower()
    else S.cat[word] = nil end
    S.mine[word] = cmd; S.removed[word] = nil; save(); SH.rebuild()
    SH.collectStart(word)
  elseif op == "remove" and word then
    S.mine[word] = nil; S.removed[word] = true; S.cat[word] = nil; save(); SH.rebuild()
    say("Removed " .. word .. ".")
  elseif op then
    say("short add <word> <command> [in <category>] | short remove <word>")
  else
    SH.list()
  end
end)

-- Class arrives with the game data at login
for _, id in ipairs(SH.handlers or {}) do killAnonymousEventHandler(id) end
SH.handlers = { registerAnonymousEventHandler("gmcp.Char.Status", function()
  local c = SH.class()
  if c ~= SH.lastClass then SH.lastClass = c; SH.rebuild() end
end) }
SH.rebuild()

----------------------------------------------------------------------
-- Celestine: linking to a power node. Each tic shows how many are left.
SH.link = SH.link or {}
local function linkNote(text)
  tempTimer(0, function() cecho("<cornflower_blue>  ✦ " .. text .. "<reset>\n") end)
end
if SH.linkSend then killAnonymousEventHandler(SH.linkSend) end
SH.linkSend = registerAnonymousEventHandler("sysDataSendRequest", function(_, cmd)
  local n = (cmd or ""):lower():match("^starcall link node%s*(%d*)%s*$")
  if n then SH.link = { left = tonumber(n), tics = 0, pending = true } end
end)
for _, id in ipairs(SH.linkTrigs or {}) do killTrigger(id) end
SH.linkTrigs = {
  tempRegexTrigger([[^You lay your hands upon a power node and feel the latent power within]], function()
    SH.link.pending = nil
    SH.link.on = true
    SH.link.tics = 0
    linkNote(SH.link.left and ("linked: " .. SH.link.left .. " tics") or "linked until you stop")
  end),
  tempRegexTrigger([[^Tendrils of astral light from (?:a|the) [^.]*?node reach out and wrap around you\.]], function()
    local L = SH.link
    L.tics = (L.tics or 0) + 1
    if L.left then
      local left = L.left - L.tics
      if left <= 0 then linkNote("link done (" .. L.tics .. " tics)"); L.on = false
      else linkNote("link: " .. left .. " left") end
    else
      linkNote("link: tic " .. L.tics)
    end
  end),
}
