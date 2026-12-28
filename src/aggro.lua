--[[
  Starlight - Fight back
  ----------------------------------------------------------------------
  Bloom only attacks monsters you've added. When a monster that isn't on
  Bloom's list attacks you first (a line from it that mentions you, then
  your health drops), Starlight adds it to Bloom so Bloom hits back.
  Only while Bloom is on.

  It never adds creatures on your grab catch list (like the firefly
  squid), or anything on the "never" list.

    fightback              show settings
    fightback on|off
    fightback never <word> never add monsters with this word
    fightback allow <word> take a word off the never list
--]]

starlight = starlight or {}
starlight.aggro = starlight.aggro or {}
local AG = starlight.aggro

AG.file = getMudletHomeDir() .. "/starlight_aggro.lua"
if not AG.S then
  AG.S = { on = true, never = {} }
  if io.exists(AG.file) then table.load(AG.file, AG.S) end
end
local S = AG.S
local function save() table.save(AG.file, S) end
local function say(msg) starlight.put("<white>[<gold>fightback<white>]<reset> " .. msg) end

AG.mobs = AG.mobs or {}       -- room creatures: id -> lower name
AG.done = AG.done or {}       -- ids already added (or tried)

local function bloomOn() return bl and bl.active end

-- Is this name already in Bloom's list?
local function inBloom(name)
  if not (db and bldb and bldb.denizens) then return true end   -- no Bloom: do nothing
  for _, row in ipairs(db:fetch(bldb.denizens) or {}) do
    if (row.name or ""):lower() == name then return true end
  end
  return false
end

local function blocked(name)
  for _, w in ipairs(S.never) do if name:find(w, 1, true) then return true end end
  local A = agrab
  if A and A.catchWord and A.catchWord(name) then return true end
  return false
end

-- A line that starts with a creature's name and mentions you
function AG.onLine()
  if not (S.on and bloomOn()) then return end
  local line = getCurrentLine():lower()
  for id, name in pairs(AG.mobs) do
    if not AG.done[id] and line:sub(1, #name) == name then
      AG.suspect = { id = id, name = name, at = getEpoch() }
      return
    end
  end
end

-- Next prompt: did your health drop?
function AG.onPrompt(hp)
  hp = tonumber(hp)
  local s = AG.suspect
  if s and AG.lastHp and hp < AG.lastHp and getEpoch() - s.at < 3 then
    AG.suspect = nil
    AG.done[s.id] = true
    if AG.mobs[s.id] and not blocked(s.name) and not inBloom(s.name) then
      say("<orange_red>" .. s.name .. "<reset> attacked you, adding it to Bloom so you fight back.")
      expandAlias("bloom add " .. s.id)
    end
  elseif s and getEpoch() - s.at >= 3 then
    AG.suspect = nil
  end
  AG.lastHp = hp
end

-- Room creatures from GMCP
local function isRoom(d) return d and d.location == "room" end
local function isMob(it) local a = it.attrib or ""; return a:find("m") and not a:find("d") end

local function onList()
  local d = gmcp.Char.Items.List
  if not isRoom(d) then return end
  AG.mobs = {}
  for _, it in ipairs(d.items or {}) do
    if isMob(it) then AG.mobs[tostring(it.id)] = (it.name or ""):lower() end
  end
end
local function onAdd()
  local d = gmcp.Char.Items.Add
  if isRoom(d) and d.item and isMob(d.item) then AG.mobs[tostring(d.item.id)] = (d.item.name or ""):lower() end
end
local function onRemove()
  local d = gmcp.Char.Items.Remove
  if isRoom(d) and d.item then AG.mobs[tostring(d.item.id)] = nil end
end

for _, id in ipairs(AG.trigs or {}) do killTrigger(id) end
for _, id in ipairs(AG.handlers or {}) do killAnonymousEventHandler(id) end
AG.trigs, AG.handlers = {}, {}
table.insert(AG.trigs, tempRegexTrigger([[(?i)\byou(?:r)?\b]], function() AG.onLine() end))
table.insert(AG.trigs, tempRegexTrigger([[^(\d+)h, \d+m, \d+e, \d+p]], function() AG.onPrompt(matches[2]) end))
local function on(e, fn) table.insert(AG.handlers, registerAnonymousEventHandler(e, fn)) end
on("gmcp.Char.Items.List", onList)
on("gmcp.Char.Items.Add", onAdd)
on("gmcp.Char.Items.Remove", onRemove)
on("gmcp.Room.Info", function() AG.mobs = {}; AG.suspect = nil end)

if AG.alias then killAlias(AG.alias) end
AG.alias = tempAlias([[^fightback(?:\s+(on|off|never|allow)(?:\s+(.+))?)?$]], function()
  local op, w = matches[2], matches[3] and matches[3]:lower()
  if op == "on" or op == "off" then S.on = (op == "on"); save()
  elseif op == "never" and w then table.insert(S.never, w); save()
  elseif op == "allow" and w then
    for i, x in ipairs(S.never) do if x == w then table.remove(S.never, i) end end
    save()
  end
  say((S.on and "<green>ON" or "<red>OFF") .. "<reset> (only while Bloom is on). Never add: " ..
      (#S.never > 0 and table.concat(S.never, ", ") or "nothing"))
end)
