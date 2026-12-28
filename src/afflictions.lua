--[=[
  Starlight - Afflictions
  ----------------------------------------------------------------------
  Lusternia tells Mudlet about every affliction you gain and lose
  (GMCP). This shows them to you, coloured by what cures them, warns
  about the dangerous ones and about running low on curatives.

    affsum on|off            the "[[ You have: ... ]]" line after changes
    affalert                 list the afflictions that get a big warning
    affalert add <aff>       | affalert remove <aff>
    stock                    your curatives in the rift
    stock warn <n>           warn when a curative drops below n (20)

  Colours: slush (mental) purple, dust (internal) yellow, steam
  (spiritual) cyan, ice (physical) blue, writhe orange, timed grey.
--]=]

starlight = starlight or {}
starlight.affs = starlight.affs or {}
local A = starlight.affs

----------------------------------------------------------------------
-- What cures what (from AFFS LIST)
local CURES = {
  slush  = { "addiction", "allergies", "anorexia", "ataxia", "clumsiness", "confusion", "epilepsy",
             "hallucinations", "paranoia", "recklessness", "sensitivity", "stupidity", "temporaryinsanity" },
  steam  = { "achromaticaura", "aeon", "cloudcoils", "deaf", "disloyalty", "egovice", "healthleech",
             "holyfire", "jinx", "luminosity", "manabarbs", "pacifism", "powerspikes", "slickness",
             "timewarp", "warpedaura" },
  dust   = { "asthenia", "asthma", "blind", "clot", "deathmark", "dysentery", "frostbite", "frozen",
             "haemophilia", "infestation", "paralysis", "particulates", "powersap", "pox", "relapsing",
             "rigormortis", "scabies", "shivering", "sickening", "vomiting" },
  ice    = { "ablaze", "burns", "collapsedlung", "crushedchest", "damagedleftarm", "damagedleftleg",
             "damagedorgans", "damagedrightarm", "damagedrightleg", "damagedskull", "damagedthroat",
             "internalbleeding", "mutilatedleftarm", "mutilatedleftleg", "mutilatedrightarm",
             "mutilatedrightleg" },
  writhe = { "clampedleftarm", "clampedrightarm", "crucified", "entangled", "gored", "grapple",
             "hoisted", "impaled", "transfixed" },
}
local COLOUR = { slush = "<orchid>", steam = "<cyan>", dust = "<gold>", ice = "<cornflower_blue>",
                 writhe = "<orange>", other = "<grey>" }

A.cureOf = {}
for cure, list in pairs(CURES) do
  for _, aff in ipairs(list) do A.cureOf[aff] = cure end
end

-- Afflictions that stop a whole kind of cure
A.blocks = { anorexia = "eating (dust)", asthma = "smoking (steam)", slickness = "applying (ice)" }

----------------------------------------------------------------------
-- Settings
A.file = getMudletHomeDir() .. "/starlight_affs.lua"
if not A.S then
  A.S = {}
  if io.exists(A.file) then table.load(A.file, A.S) end
end
local S = A.S
if S.summary == nil then S.summary = true end
S.alerts = S.alerts or { paralysis = true, aeon = true, anorexia = true, asthma = true, slickness = true,
                         entangled = true, transfixed = true, frozen = true }
-- Icewynd's monsters love freezing you and giving amnesia together
if S.alerts.amnesia == nil and not S.amnesiaAdded then S.alerts.amnesia = true; S.amnesiaAdded = true end
S.stockWarn = S.stockWarn or 20

local function save() table.save(A.file, S) end
local function say(msg) starlight.put("<white>[<orchid>affs<white>]<reset> " .. msg) end

----------------------------------------------------------------------
-- Tracking
A.current = A.current or {}          -- aff -> time gained
A.dirty = false

local function base(aff)
  -- leveled afflictions arrive as e.g. "timewarp2"; colour them by their base
  return (aff:gsub("%d+$", ""))
end

function A.colourOf(aff)
  return COLOUR[A.cureOf[base(aff)] or "other"]
end

function A.has(aff) return A.current[aff] ~= nil end

function A.list()
  local list = {}
  for aff in pairs(A.current) do table.insert(list, aff) end
  table.sort(list, function(a, b) return A.current[a] < A.current[b] end)
  return list
end

-- Deafness and blindness are defences you keep on purpose (thirdeye etc.
-- see and hear through them), so they're not listed as afflictions.
A.HIDDEN = { deaf = true, deafness = true, blind = true, blindness = true }

local function gained(aff)
  if A.HIDDEN[(aff or ""):lower()] then return end
  if A.current[aff] then return end
  A.current[aff] = getEpoch()
  A.dirty = true
  raiseEvent("starlight aff gained", aff)
  if S.alerts[base(aff)] then
    local why = A.blocks[aff] and (" - can't use " .. A.blocks[aff]) or ""
    cecho("\n<white:red> !! " .. aff:upper() .. " !! <reset><red>" .. why .. "<reset>\n")
  end
  -- locked out of two kinds of cure at once
  local blocked = {}
  for a, what in pairs(A.blocks) do if A.current[a] then table.insert(blocked, what) end end
  if #blocked >= 2 then
    cecho("\n<white:dark_violet> !! LOCKING !! <reset><violet> blocked: " .. table.concat(blocked, ", ") .. "<reset>\n")
  end
end

local function lost(aff)
  if not A.current[aff] then return end
  A.current[aff] = nil
  A.dirty = true
  raiseEvent("starlight aff lost", aff)
end

function A.onList()
  local seen = {}
  for _, a in pairs(gmcp.Char.Afflictions.List or {}) do
    local name = type(a) == "table" and a.name or a
    if name then seen[name] = true; gained(name) end
  end
  for aff in pairs(A.current) do if not seen[aff] then lost(aff) end end
end

function A.onAdd()
  local a = gmcp.Char.Afflictions.Add
  local name = type(a) == "table" and a.name or a
  if name then gained(name) end
end

function A.onRemove()
  for _, a in pairs(gmcp.Char.Afflictions.Remove or {}) do
    local name = type(a) == "table" and a.name or a
    if name then lost(name) end
  end
end

-- After the prompt, once per change
function A.onPrompt()
  if not (A.dirty and S.summary) then A.dirty = false return end
  A.dirty = false
  local list = A.list()
  local parts = {}
  for _, aff in ipairs(list) do table.insert(parts, A.colourOf(aff) .. aff) end
  cecho("\n<dim_grey>[[ <white>You have: " .. (#parts > 0 and table.concat(parts, "<dim_grey>, ") or "<green>nothing") ..
        "<dim_grey> ]]<reset>")
end

----------------------------------------------------------------------
-- Curative stock (the rift)
A.rift = A.rift or {}
-- Names as the rift reports them (IR and ILR), with a couple of spellings
-- the game data might use instead
local CURATIVES = { "healing", "mana", "bromides", "bromide", "lucidityslush", "restorativeice",
                    "dust", "puritydust", "steam", "soothingsteam", "sparkleberry", "reishi",
                    "chervil", "allheale" }

local function riftItem(it)
  if not it or not it.name then return end
  local old = A.rift[it.name]
  local new = tonumber(it.amount) or 0
  A.rift[it.name] = new
  if old and new < old and new < S.stockWarn and table.contains(CURATIVES, it.name) then
    cecho("\n<white:dark_orange> LOW STOCK <reset><orange> " .. it.name .. ": " .. new .. " left<reset>\n")
  end
end

function A.onRiftList()
  for _, it in pairs(gmcp.IRE.Rift.List or {}) do riftItem(it) end
end

function A.onRiftChange() riftItem(gmcp.IRE.Rift.Change) end

function A.stock()
  say("Curatives in your rift  <dim_grey>(warning below " .. S.stockWarn .. ")")
  local any = false
  for _, name in ipairs(CURATIVES) do
    local n = A.rift[name]
    if n then
      any = true
      cecho(string.format("   %s%5d<reset>  %s\n", n < S.stockWarn and "<red>" or "<green>", n, name))
    end
  end
  if not any then cecho("   <dim_grey>nothing reported yet - type IR or ILR in the game once.<reset>\n") end
end

----------------------------------------------------------------------
-- Register (safe to reload)
for _, id in ipairs(A.trigs or {}) do killTrigger(id) end
for _, id in ipairs(A.aliases or {}) do killAlias(id) end
for _, id in ipairs(A.handlers or {}) do killAnonymousEventHandler(id) end
A.trigs, A.aliases, A.handlers = {}, {}, {}
local function on(e, fn) table.insert(A.handlers, registerAnonymousEventHandler(e, fn)) end
local function alias(p, fn) table.insert(A.aliases, tempAlias(p, fn)) end

on("gmcp.Char.Afflictions.List",   A.onList)
on("gmcp.Char.Afflictions.Add",    A.onAdd)
on("gmcp.Char.Afflictions.Remove", A.onRemove)
on("gmcp.IRE.Rift.List",   A.onRiftList)
on("gmcp.IRE.Rift.Change", A.onRiftChange)
table.insert(A.trigs, tempRegexTrigger([[^\d+h, \d+m, \d+e, \d+p]], A.onPrompt))

alias([[^affsum (on|off)$]], function()
  S.summary = matches[2] == "on"; save()
  say("Affliction summary " .. (S.summary and "<green>on" or "<red>off"))
end)
alias([[^affalert(?:\s+(add|remove)\s+(\w+))?$]], function()
  local cmd, aff = matches[2], matches[3] and matches[3]:lower()
  if cmd == "add" then S.alerts[aff] = true; save(); say("Big warning for " .. aff .. ".")
  elseif cmd == "remove" then S.alerts[aff] = nil; save(); say("No big warning for " .. aff .. ".")
  else
    local list = {}
    for aff in pairs(S.alerts) do table.insert(list, A.colourOf(aff) .. aff .. "<reset>") end
    table.sort(list)
    say("Big warnings for: " .. table.concat(list, ", "))
  end
end)
alias([[^stock$]], A.stock)
alias([[^stock warn (\d+)$]], function()
  S.stockWarn = tonumber(matches[2]); save()
  say("Warning when a curative drops below " .. S.stockWarn .. ".")
end)

-- ask for the current state, so it's right straight after installing
pcall(sendGMCP, [[Core.Supports.Add ["IRE.Rift 1"] ]])
pcall(sendGMCP, "IRE.Rift.Request")
