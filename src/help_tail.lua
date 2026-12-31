SH.topics["howto"] = { title = [==[Making your own shortcuts]==], text = [==[  Starlight's shortcuts are the easy way to make your own aliases.

    short add hb starchant holybeing
                             type hb, and it sends the whole thing
    short add hh starchant holyhealing for %s
                             %s is where the rest goes: hh lorn heals Lorn
    short add fl fire cat %s in hunting
                             "in <category>" files it under that menu
                             category (otherwise Starlight guesses)
    short remove <word>      take one away (or switch off a class one)
    short                    list them all

  Yours always win over your class's set, so short add with a word you
  already have just replaces it. They show up in this menu under the
  category that fits, or under Mine.

  For things that need several commands or some logic, Mudlet's own alias
  editor (the Aliases button) is the place - but Starlight can't sort
  those into this menu.]==] }
table.insert(SH.order, "howto")
SH.words["howto"] = "howto"
SH.topics["influencing"] = { title = [==[Influencing]==], text = [==[  Coming soon: Starlight's own influencing, replacing Bloom's.
  You'll add monsters by a word (inf add krokani covers the elder, the
  guard and any krokani you meet later), and Starlight will analyze and
  probe each one to pick the best influence type.

  Until then, Bloom does the influencing:
    bloom inf on             start | bloom inf off  stop
    bloom inf add <name>     add a monster (analyze + probe)
    bloom inf review         the list]==] }
table.insert(SH.order, "influencing")
SH.words["influencing"] = "influencing"
SH.words["howto"] = "howto"; SH.words["aliases"] = "howto"; SH.words["alias"] = "howto"; SH.words["inf"] = "influencing"; SH.words["influence"] = "influencing"
SH.cats = {}
table.insert(SH.cats, { key = "survival", title = [==[Survival]==], blurb = [==[curing, defences, afflictions, alerts]==], topics = { "cure", "defs", "affs", "alerts" } })
table.insert(SH.cats, { key = "hunting", title = [==[Hunting]==], blurb = [==[bashing, targets, the queue, loot, your beast]==], topics = { "hunt", "targets", "fightback", "grab", "beast" } })
table.insert(SH.cats, { key = "influencing", title = [==[Influencing]==], blurb = [==[influencing monsters]==], topics = { "influencing" } })
table.insert(SH.cats, { key = "people", title = [==[People]==], blurb = [==[name colours, clans and channels, chat]==], topics = { "people", "clans", "chat" } })
table.insert(SH.cats, { key = "quests", title = [==[Quests]==], blurb = [==[Verasavir, the globe run, the telescope]==], topics = { "verasavir", "globe", "telescope" } })
table.insert(SH.cats, { key = "classes", title = [==[Classes]==], blurb = [==[your class's shortcuts, tarot]==], topics = { "short", "tarot" } })
table.insert(SH.cats, { key = "travel", title = [==[Travel]==], blurb = [==[planes, the dream circuit, transverse]==], topics = { "planes", "mount" } })
table.insert(SH.cats, { key = "power", title = [==[Power]==], blurb = [==[pilgrims and scholars, pool links]==], topics = { "gather", "planes" } })
table.insert(SH.cats, { key = "shopping", title = [==[Shopping & items]==], blurb = [==[buy from your pack, rings, songs]==], topics = { "shop", "rings", "songbook" } })
table.insert(SH.cats, { key = "setup", title = [==[Setup]==], blurb = [==[panels, map, prompt, updates, reset]==], topics = { "gui", "chat", "update" } })
table.insert(SH.cats, { key = "mine", title = [==[Mine]==], blurb = [==[your own shortcuts, and how to make them]==], topics = { "howto" } })

local GOLD, DIM = "<gold>", "<dim_grey>"

-- a clickable bit of plain text (gold, or grey when dim) that runs Lua
local function link(text, code, hint, dim)
  fg(dim and "dim_grey" or "gold")
  echoLink(text, code, hint or "", true)
  resetFormat()
end
-- put a command in the input line (not sent), ready to finish
local function fillCode(cmd)
  return string.format("clearCmdLine(); appendCmdLine(%q)", cmd)
end

function SH.catOf(topic)
  for _, c in ipairs(SH.cats) do
    for _, t in ipairs(c.topics) do if t == topic then return c end end
  end
end
local function catByKey(k) for _, c in ipairs(SH.cats) do if c.key == k then return c end end end

local function bar(title)
  cecho("\n<gold>✦ " .. title .. " ✦<reset>\n")
end

function SH.menu()
  bar("STARLIGHT")
  cecho(DIM .. "  click a category, or type sthelp and a word to search\n\n")
  for _, c in ipairs(SH.cats) do
    cecho("  ")
    link(c.title, "starlight.help.category('" .. c.key .. "')", "open " .. c.title)
    cecho(string.rep(" ", math.max(2, 19 - #c.title)) .. DIM .. c.blurb .. "<reset>\n")
  end
  cecho("\n")
end

function SH.category(key)
  local c = catByKey(key)
  if not c then return SH.menu() end
  bar(c.title)
  cecho("  ")
  link("« menu", "starlight.help.menu()", "back to the menu", true)
  cecho("\n\n")
  for _, t in ipairs(c.topics) do
    local tp = SH.topics[t]
    if tp then
      cecho("  ")
      link(tp.title, "starlight.help.topic('" .. t .. "', '" .. c.key .. "')", "open " .. tp.title)
      cecho("\n")
    end
  end
  -- shortcuts filed here
  local short = starlight.short
  local list = short and short.inCategory and short.inCategory(c.key) or {}
  if #list > 0 then
    cecho("\n" .. DIM .. "  shortcuts here (click to use):<reset>\n")
    for _, sc in ipairs(list) do
      cecho("    ")
      link(string.format("%-7s", sc.word), fillCode(sc.word .. " "), sc.cmd)
      echo(" " .. (sc.cmd:gsub("%%s", "<name>")))
      cecho((sc.mine and (DIM .. "  (yours)<reset>") or "") .. "\n")
    end
  end
  if c.key == "mine" and #list == 0 then
    cecho("\n" .. DIM .. "  No shortcuts of your own here yet.<reset>\n")
  end
  cecho("\n")
end

function SH.topic(topic, from)
  local t = SH.topics[topic]
  if not t then return SH.menu() end
  local c = (from and catByKey(from)) or SH.catOf(topic)
  bar(t.title)
  cecho("  ")
  if c then
    link("« " .. c.title, "starlight.help.category('" .. c.key .. "')", "back to " .. c.title, true)
    cecho(DIM .. "   ")
  end
  link("« menu", "starlight.help.menu()", "back to the menu", true)
  cecho(DIM .. "   (click a command to put it in your input line)<reset>\n")
  for line in (t.text .. "\n"):gmatch("(.-)\n") do
    -- commands: four spaces, then a lowercase word, then two+ spaces before the description
    local cmd, desc = line:match("^(    %l[%w%s<>|%[%]%.,'/#%%-]-)(%s%s+.*)$")
    if not cmd then cmd = line:match("^(    %l[%w%s<>|%[%]%.,'/#%%-]-)%s*$"); desc = "" end
    if cmd and not cmd:find("%.%s") then
      local first = (cmd:gsub("^%s+", "")):match("^([^|]+)"):gsub("%s+$", "")
      -- fill up to the first <placeholder>
      local fill = first:match("^(.-)%s*[<%[]") or first
      fill = fill:gsub("%s+$", "")
      if not fill:find("[<%[]") and #fill > 0 then fill = fill .. (first:find("[<%[]") and " " or "") end
      echo("    ")
      link((cmd:gsub("^%s+", "")), fillCode(fill), "put '" .. fill .. "' in the input line")
      echo(desc .. "\n")
    else
      echo(line .. "\n")
    end
  end
  cecho("\n")
end

function SH.show(word)
  word = (word or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  -- commands of their own, not help
  local first = word:match("^(%S+)")
  if first == "update" or first == "version" or first == "reload" or first == "reset" then return end
  if word == "" or word == "help" or word == "menu" then return SH.menu() end
  if catByKey(word) then return SH.category(word) end
  for _, c in ipairs(SH.cats) do if c.title:lower() == word then return SH.category(c.key) end end
  local topic = SH.words[word]
  if not topic then
    local hits = {}
    for _, k in ipairs(SH.order) do
      if (SH.topics[k].title .. SH.topics[k].text):lower():find(word, 1, true) then table.insert(hits, k) end
    end
    if #hits == 1 then topic = hits[1]
    elseif #hits > 1 then
      cecho("\n<gold>[starlight]<reset> \"" .. word .. "\" is in: ")
      for i, k in ipairs(hits) do
        link(SH.topics[k].title, "starlight.help.topic('" .. k .. "')", "open")
        if i < #hits then cecho(", ") end
      end
      cecho("\n")
      return
    else
      cecho("\n<gold>[starlight]<reset> Nothing about \"" .. word .. "\". ")
      link("Open the menu", "starlight.help.menu()", "menu")
      cecho("\n")
      return
    end
  end
  SH.topic(topic)
end

for _, id in ipairs(SH.aliases or {}) do killAlias(id) end
if SH.alias then killAlias(SH.alias) end
SH.aliases = {
  tempAlias([[^(?i)starlight(?:\s+(.+))?$]], function() SH.show(matches[2]) end),
  tempAlias([[^(?i)sthelp(?:\s+(.+))?$]], function() SH.show(matches[2]) end),
}
