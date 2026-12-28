--[[
  Starlight - People (names coloured by organization)
  ----------------------------------------------------------------------
    ppl                     help
    ppl scan                look up everyone online you don't know yet
    ppl look <name>         look up one person (refreshes them too)
    ppl add <name> <org>    set someone by hand (cel, mag, hal, gau, ser, glom, rogue)
    ppl del <name>          forget someone
    ppl list [org]          everyone you know, grouped by org
    ppl color <org> <color> change an org's colour (a Mudlet colour name)

  Anyone you meet (in your room) who you don't know yet is looked up by
  themselves, quietly, through the Lusternia character API. Their name is
  then coloured everywhere it appears, and in the Starlight panel.
--]]

starlight = starlight or {}
starlight.people = starlight.people or {}
local lu = starlight.people

----------------------------------------------------------------------
-- Settings
----------------------------------------------------------------------
lu.apiChar   = "https://api.lusternia.com/characters/"   -- + name .. ".json"
lu.apiOnline = "https://api.lusternia.com/characters.json"
lu.saveFile  = getMudletHomeDir() .. "/starlight_people.lua"
lu.oldFile   = getMudletHomeDir() .. "/lusternia_utils_data.lua"   -- from the very first script

lu.orgOrder = { "celest", "magnagora", "hallifax", "gaudiguch",
                "serenwilde", "glomdoring", "rogue" }

lu.defaultOrgs = {
  celest     = { label = "Celest",     fg = "gold" },
  magnagora  = { label = "Magnagora",  fg = "dark_red" },
  hallifax   = { label = "Hallifax",   fg = "white" },
  gaudiguch  = { label = "Gaudiguch",  fg = "orange" },
  serenwilde = { label = "Serenwilde", fg = "green" },
  glomdoring = { label = "Glomdoring", fg = "medium_purple" },
  rogue      = { label = "Rogue",      fg = "light_slate_gray" },
}

----------------------------------------------------------------------
-- Saving and loading
----------------------------------------------------------------------
function lu.save()
  table.save(lu.saveFile, lu.data)
end

function lu.load()
  local t = {}
  if io.exists(lu.saveFile) then table.load(lu.saveFile, t)
  elseif io.exists(lu.oldFile) then table.load(lu.oldFile, t) end   -- bring old names across
  t.people    = t.people or {}
  t.waypoints = t.waypoints or {}
  t.colors    = t.colors or {}
  lu.data = t
end

lu.load()

local function orgInfo(key)
  local o = lu.defaultOrgs[key]
  if not o then return nil end
  return { label = o.label, fg = lu.data.colors[key] or o.fg }
end

-- Colour for a person's name, or nil if we don't know them (used by the GUI).
function lu.colorFor(name)
  local org = lu.data.people[name]
  local info = org and orgInfo(org)
  return info and info.fg or nil
end

local function say(msg)
  cecho("\n<white>[<gold>people<white>]<reset> " .. msg)
end

local function cap(name)
  name = name:lower()
  return name:sub(1, 1):upper() .. name:sub(2)
end

-- "cel", "Glom", "serenwilde" -> org key
function lu.matchOrg(text)
  if not text then return nil end
  text = text:lower()
  for _, key in ipairs(lu.orgOrder) do
    if key:sub(1, #text) == text then return key end
  end
  if text == "none" or text == "(none)" then return "rogue" end
  return nil
end

----------------------------------------------------------------------
-- Highlighting
----------------------------------------------------------------------
function lu.highlightLine()
  local people = lu.data.people
  if not next(people) then return end
  local text = line
  local pos = 1
  while true do
    local s, e = text:find("%f[%a]%a%a%a+%f[%A]", pos)   -- any word, any case
    if not s then break end
    local w = text:sub(s, e)
    local org = people[w:sub(1, 1):upper() .. w:sub(2):lower()]
    if org then
      local info = orgInfo(org)
      if info then
        selectSection(s - 1, e - s + 1)
        fg(info.fg)
      end
    end
    pos = e + 1
  end
  deselect()
  resetFormat()
end

----------------------------------------------------------------------
-- Lookups through the IRE character API
----------------------------------------------------------------------
lu.pending = lu.pending or {}

local function readFile(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end

-- Look through every text field for an org name, so this works whether
-- the API calls it "city", "commune" or something else.
local function orgFromData(d)
  local hidden = false
  for _, field in ipairs({ "city", "faction", "commune", "organization", "org" }) do
    local v = d[field]
    if type(v) == "string" then
      local lv = v:lower()
      if lv:find("hidden") then hidden = true end
      if lv == "(none)" or lv == "none" or lv == "" then return "rogue" end
      for _, key in ipairs(lu.orgOrder) do
        if lv:find(key, 1, true) then return key end
      end
    end
  end
  return nil, hidden
end

function lu.lookup(name, quiet)
  name = name:lower()
  local path = getMudletHomeDir() .. "/starlight_ppl_" .. name .. ".json"
  lu.pending[path] = { name = cap(name), quiet = quiet }
  downloadFile(path, lu.apiChar .. name .. ".json")
end

function lu.scan()
  local path = getMudletHomeDir() .. "/starlight_ppl_online.json"
  lu.pending[path] = { online = true }
  downloadFile(path, lu.apiOnline)
  say("Fetching the online list...")
end

local function handleOnline(path)
  local ok, d = pcall(yajl.to_value, readFile(path) or "")
  os.remove(path)
  if not ok or type(d) ~= "table" then
    say("<red>Couldn't read the online list.<reset>")
    return
  end
  local list = d.characters or d
  local unknown = {}
  for _, c in ipairs(list) do
    local n = type(c) == "table" and c.name or c
    if type(n) == "string" and not lu.data.people[cap(n)] then
      table.insert(unknown, n)
    end
  end
  if #unknown == 0 then
    say("Everyone online is already in your list.")
    return
  end
  say(string.format("Looking up %d new name(s)...", #unknown))
  lu.scanCount = { left = #unknown, found = 0 }
  for i, n in ipairs(unknown) do
    tempTimer(i * 0.3, function() lu.lookup(n, true) end)
  end
end

local function finishScanStep(found)
  local sc = lu.scanCount
  if not sc then return end
  sc.left = sc.left - 1
  if found then sc.found = sc.found + 1 end
  if sc.left <= 0 then
    say(string.format("Scan done: %d new person(s) added.", sc.found))
    lu.scanCount = nil
  end
end

local function handleChar(path, job)
  local ok, d = pcall(yajl.to_value, readFile(path) or "")
  os.remove(path)
  if not ok or type(d) ~= "table" then
    if not job.quiet then say("<red>No API data for " .. job.name .. ".<reset>") end
    finishScanStep(false)
    return
  end
  local name = d.name and cap(d.name) or job.name
  local org, hidden = orgFromData(d)
  if org then
    lu.data.people[name] = org
    lu.save()
    local info = orgInfo(org)
    if not job.quiet then
      say(string.format("<%s>%s<reset> is %s.", info.fg, name, info.label))
    end
    finishScanStep(true)
  else
    if not job.quiet then
      say(name .. (hidden and " has their organization hidden."
                          or " - couldn't tell their organization.")
          .. " Use: ppl add " .. name .. " <org>")
    end
    finishScanStep(false)
  end
end

function lu.onDownloadDone(_, path)
  local job = lu.pending[path]
  if not job then return end
  lu.pending[path] = nil
  if job.online then handleOnline(path) else handleChar(path, job) end
end

function lu.onDownloadError(_, err, path)
  local job = path and lu.pending[path]
  if not job then return end
  lu.pending[path] = nil
  if job.online then
    say("<red>Couldn't fetch the online list: " .. tostring(err) .. "<reset>")
  else
    if not job.quiet then
      say("<red>Lookup failed for " .. job.name .. ": " .. tostring(err) .. "<reset>")
    end
    finishScanStep(false)
  end
end

----------------------------------------------------------------------
-- People commands
----------------------------------------------------------------------
function lu.list(filter)
  local groups, total = {}, 0
  for name, org in pairs(lu.data.people) do
    if not filter or org == filter then
      groups[org] = groups[org] or {}
      table.insert(groups[org], name)
      total = total + 1
    end
  end
  if total == 0 then say("Nobody yet. Try: ppl scan") return end
  for _, key in ipairs(lu.orgOrder) do
    local names = groups[key]
    if names then
      table.sort(names)
      local info = orgInfo(key)
      cecho(string.format("\n<%s>%s (%d):<reset> %s",
        info.fg, info.label, #names, table.concat(names, ", ")))
    end
  end
end

function lu.pplHelp()
  say("People commands:")
  cecho("\n  ppl scan                look up everyone online")
  cecho("\n  ppl look <name>         look up one person")
  cecho("\n  ppl add <name> <org>    set by hand (cel, mag, hal, gau, ser, glom, rogue)")
  cecho("\n  ppl del <name>          forget someone")
  cecho("\n  ppl list [org]          show who you know")
  cecho("\n  ppl color <org> <color> change a highlight colour")
end

function lu.ppl(args)
  local a = {}
  for w in (args or ""):gmatch("%S+") do table.insert(a, w) end
  local cmd = a[1] and a[1]:lower()

  if not cmd then
    lu.pplHelp()
  elseif cmd == "scan" then
    lu.scan()
  elseif cmd == "look" and a[2] then
    lu.lookup(a[2], false)
  elseif cmd == "add" and a[2] and a[3] then
    local org = lu.matchOrg(a[3])
    if not org then say("Unknown org: " .. a[3]) return end
    lu.data.people[cap(a[2])] = org
    lu.save()
    local info = orgInfo(org)
    say(string.format("<%s>%s<reset> set to %s.", info.fg, cap(a[2]), info.label))
  elseif cmd == "del" and a[2] then
    lu.data.people[cap(a[2])] = nil
    lu.save()
    say("Forgot " .. cap(a[2]) .. ".")
  elseif cmd == "list" then
    local filter = a[2] and lu.matchOrg(a[2])
    if a[2] and not filter then say("Unknown org: " .. a[2]) return end
    lu.list(filter)
  elseif cmd == "color" and a[2] and a[3] then
    local org = lu.matchOrg(a[2])
    if not org then say("Unknown org: " .. a[2]) return end
    if not color_table[a[3]] then
      say("Unknown colour. Try names like gold, red, green, cyan, orange, magenta.")
      return
    end
    lu.data.colors[org] = a[3]
    lu.save()
    say(string.format("<%s>%s<reset> will now show in %s.", a[3], orgInfo(org).label, a[3]))
  else
    lu.pplHelp()
  end
end

----------------------------------------------------------------------
-- Look up new faces by themselves (a few at a time, never twice a session)
lu.tried = lu.tried or {}
function lu.meet(name)
  if type(name) ~= "string" or name == "" then return end
  name = cap(name)
  local me = gmcp.Char and gmcp.Char.Name and gmcp.Char.Name.name
  if name == me or lu.data.people[name] or lu.tried[name] then return end
  lu.tried[name] = true
  lu.lookup(name, true)
end

function lu.onRoomPlayers()
  local i = 0
  for _, p in pairs((gmcp.Room and gmcp.Room.Players) or {}) do
    i = i + 1
    local n = p.name
    tempTimer(i * 0.4, function() lu.meet(n) end)
  end
end

-- Hex colour for a name (for the GUI), or nil
function lu.hexFor(name)
  local c = lu.colorFor(cap(name or ""))
  local rgb = c and color_table[c]
  if rgb then return string.format("#%02x%02x%02x", rgb[1], rgb[2], rgb[3]) end
end

----------------------------------------------------------------------
-- Register (safe to reload)
lu.ids = lu.ids or { aliases = {}, triggers = {}, handlers = {} }
for _, id in ipairs(lu.ids.aliases)  do killAlias(id) end
for _, id in ipairs(lu.ids.triggers) do killTrigger(id) end
for _, id in ipairs(lu.ids.handlers) do killAnonymousEventHandler(id) end
lu.ids = { aliases = {}, triggers = {}, handlers = {} }

table.insert(lu.ids.aliases, tempAlias([[^ppl(?:\s+(.*))?$]], function() lu.ppl(matches[2]) end))
table.insert(lu.ids.triggers, tempRegexTrigger("^", function() lu.highlightLine() end))
table.insert(lu.ids.handlers, registerAnonymousEventHandler("sysDownloadDone",  lu.onDownloadDone))
table.insert(lu.ids.handlers, registerAnonymousEventHandler("sysDownloadError", lu.onDownloadError))
table.insert(lu.ids.handlers, registerAnonymousEventHandler("gmcp.Room.Players", lu.onRoomPlayers))
table.insert(lu.ids.handlers, registerAnonymousEventHandler("gmcp.Room.AddPlayer", function()
  local p = gmcp.Room.AddPlayer
  if p then lu.meet(p.name) end
end))
