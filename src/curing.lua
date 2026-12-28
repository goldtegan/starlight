--[[
  Starlight - Curing profiles
  ----------------------------------------------------------------------
  Lusternia cures for you on the server (AUTOCURING). This script sets
  the order it cures things in, as named profiles you can switch with
  one command.

    cure                 show the current profile and the list
    cure <name>          switch to a profile (e.g. cure bash)
    cure show <name>     show what a profile sets, without switching
    cure check           ask the game to show your current queues

  A profile can also change AUTOCURING SET values under "settings".

  Each queue is a list of afflictions, most important first. Always end
  with "aff" so anything not named still gets cured. A queue left out of
  a profile is not touched.

  To add a profile, copy the "bash" block, rename it and change the lists.
--]]

starlight = starlight or {}
starlight.cure = starlight.cure or {}
local C = starlight.cure

C.profiles = {
  -- Hunting monsters
  bash = {
    note = "Hunting. Health first, afflictions that stop you curing first.",
    queues = {
      -- first match wins: emergencies, then keep health up, then mana for the cat
      elixirqueue = "health 40, vessels 9, health 70, mana 40, health 85, mana 70, ego 50, mana 85, ego 80, vessels 1",
      slushqueue = "anorexia, stupidity, confusion, epilepsy, aff",  -- anorexia blocks eating dust
      dustqueue  = "paralysis, asthma, aff",                         -- asthma blocks smoking steam
      steamqueue = "slickness, aeon, aff",                           -- slickness blocks applying ice
      -- icequeue left as the game's default (broken limbs first)
    },
  },

  -- Back to the game's own order
  default = {
    note = "The game's default order for everything except ice.",
    queues = {
      slushqueue = "aff",
      dustqueue  = "aff",
      steamqueue = "aff",
    },
  },
}

-- The order the queues are sent in, and their names in the game
C.queueOrder = { "slushqueue", "dustqueue", "steamqueue", "icequeue", "elixirqueue" }

----------------------------------------------------------------------
C.file = getMudletHomeDir() .. "/starlight_curing.lua"
C.state = C.state or {}
if io.exists(C.file) and not C.loaded then
  table.load(C.file, C.state)
  C.loaded = true
end

local function save() table.save(C.file, C.state) end
local function say(msg) starlight.put("<white>[<orchid>cure<white>]<reset> " .. msg) end

local function names()
  local list = {}
  for name in pairs(C.profiles) do table.insert(list, name) end
  table.sort(list)
  return list
end

local function describe(name)
  local p = C.profiles[name]
  say("<yellow>" .. name .. "<reset>" .. (p.note and (" - " .. p.note) or ""))
  for _, q in ipairs(C.queueOrder) do
    if p.queues[q] then
      cecho(string.format("   <grey>%-11s<reset> %s\n", q, p.queues[q]))
    end
  end
  for field, value in pairs(p.settings or {}) do
    cecho(string.format("   <grey>%-11s<reset> %s %s\n", "set", field, value))
  end
end

function C.apply(name)
  local p = C.profiles[name]
  if not p then
    say("No profile called <red>" .. name .. "<reset>. Profiles: " .. table.concat(names(), ", "))
    return
  end
  for _, q in ipairs(C.queueOrder) do
    if p.queues[q] then
      send("ac mod " .. q .. " set " .. p.queues[q], false)
    end
  end
  for field, value in pairs(p.settings or {}) do
    send("ac set " .. field .. " " .. value, false)
  end
  C.state.profile = name
  save()
  raiseEvent("starlight curing profile", name)
  say("Switched to <yellow>" .. name .. "<reset>.")
end

function C.status()
  say("Current profile: <yellow>" .. (C.state.profile or "none yet") ..
      "<reset>   Profiles: " .. table.concat(names(), ", "))
  cecho("   <grey>cure <name> to switch, cure show <name> to look, cure check to see the game's queues\n")
end

function C.check()
  for _, q in ipairs({ "slushqueue", "dustqueue", "steamqueue" }) do
    send("ac mod " .. q .. " show", false)
  end
end

----------------------------------------------------------------------
if C.alias then killAlias(C.alias) end
C.alias = tempAlias([[^cure(?:\s+(\w+))?(?:\s+(\w+))?$]], function()
  local a, b = matches[2], matches[3]
  if not a or a == "" then
    C.status()
  elseif a == "check" then
    C.check()
  elseif a == "show" then
    if b and C.profiles[b] then describe(b) else C.status() end
  else
    C.apply(a)
  end
end)
