--[[
  Starlight - Mount
  ----------------------------------------------------------------------
  Knows whether you're riding (shown on the left panel by your beast:
  "ready / mounted"), and (if you want) gets you back on when something
  knocks you off.

    mount                 are you riding, what, and is auto on
    mon / moff            get back on by itself after being knocked off
                          (never after you DISMOUNT yourself, so you can
                          step down to fly or whatever you like)
    mount set <what>      what to VAULT onto when no beast is out
  Starlight vaults onto whichever beast you have out (the one you last
  BEAST SUMMONed), so switching beasts needs nothing extra.

  When your beast arrives and you saddle her, Starlight vaults on.
  If the mapper tries to gallop while you're on foot ("You need to be
  riding a proper mount to gallop"), Starlight vaults on and carries on
  with that step.

  Getting back on waits for balance and equilibrium on your prompt, like
  everything else, and only tries once each time you're knocked off.
--]]

starlight = starlight or {}
starlight.mount = starlight.mount or {}
local M = starlight.mount
local function say(msg)
  starlight.put("<white>[<tan>mount<white>]<reset> " .. msg)
  if getCurrentLine() ~= "" then cecho("\n") end
end

M.file = getMudletHomeDir() .. "/starlight_mount.lua"
if not M.S then
  M.S = { auto = false }
  if io.exists(M.file) then table.load(M.file, M.S) end
end
local S = M.S
local function save() table.save(M.file, S) end

-- what to vault onto: the beast you have out (from your last BEAST SUMMON),
-- or failing that the last thing you vaulted onto
function M.target()
  local B = starlight.beast and starlight.beast.S
  return (B and B.out) or S.target
end

function M.set(on, what)
  M.on = on
  if what then M.what = what end
  if starlight.gui and starlight.gui.draw then pcall(starlight.gui.draw) end
end

-- Get back on, once you have balance and equilibrium
function M.remount()
  if not S.auto or M.on then return end
  if not M.target() then
    say("Knocked off! Type <white>mount set WHAT<reset> once, so Starlight knows what to vault onto.")
    return
  end
  M.waiting = true
  local function go()
    local H = starlight.hunt
    if not M.waiting or M.on then return true end
    if H and H.ready and not H.ready() then return false end
    M.waiting = false
    send("vault " .. M.target(), false)
    return true
  end
  if go() then return end
  if M.ev then killAnonymousEventHandler(M.ev) end
  M.ev = registerAnonymousEventHandler("starlight prompt", function()
    if go() then killAnonymousEventHandler(M.ev); M.ev = nil end
  end)
end

for _, id in ipairs(M.trigs or {}) do killTrigger(id) end
for _, id in ipairs(M.aliases or {}) do killAlias(id) end
if M.sendEv then killAnonymousEventHandler(M.sendEv) end
M.trigs, M.aliases = {}, {}
local function t(p, f) table.insert(M.trigs, tempRegexTrigger(p, f)) end
local function a(p, f) table.insert(M.aliases, tempAlias(p, f)) end

-- on
-- "You easily vault onto the back of a gilded-winter she-bear."
t([[^You (?:\w+ )?(?:vault|leap|swing|climb|hop|jump)\b.*?\b(?:onto|upon|astride) (?:the back of )?(.+?)\.$]], function()
  M.set(true, matches[2]); M.waiting = false
  if M.galloping then
    M.galloping = false
    if M.lastGallop then starlight.act(M.lastGallop, true); M.lastGallop = nil end
  end
  -- the VAULT that worked is the one to use again
  if M.tried and M.tried ~= S.target then S.target = M.tried; save() end
end)
-- "You must dismount before you dismiss your beast!" /
-- "You must dismount from what you are currently riding before ..."
t([[^You must dismount\b]], function() M.set(true) end)
-- off, by your own choice: no remount
t([[^You step down off of (.+)\.$]], function() M.set(false, matches[2]); M.waiting = false end)
t([[^You (?:are not|aren't) (?:riding|mounted)]], function() M.set(false) end)
t([[^You reach out through your bond with your beast and dismiss]], function() M.set(false); M.waiting = false end)
-- off, not by choice: get back on if auto is on
local function knocked()
  if not M.on then return end
  M.set(false)
  M.remount()
end
t([[^You (?:are|get) (?:thrown|knocked|flung|bucked|tossed|dragged|pulled) (?:off|from)]], knocked)
t([[^You (?:fall|tumble|slide|topple) (?:off|from)]], knocked)
t([[ (?:throws|knocks|flings|bucks|tosses|drags|pulls|yanks|sweeps) you (?:off|from|out of)]], knocked)

-- the mapper tries to gallop while you're on foot: get on, then carry on
-- with the step it wanted ("You need to be riding a proper mount to gallop.")
t([[^You need to be riding a proper mount to gallop\.$]], function()
  M.set(false)
  if M.galloping then return end            -- already getting on
  local what = M.target()
  if not what then
    say("You're on foot. Type <white>vault WHAT<reset> once and Starlight will do it for you from then on.")
    return
  end
  M.galloping = true
  say("On foot: vaulting onto your <white>" .. what .. "<reset>, then on we go.")
  starlight.act("vault " .. what, true)
end)
t([[^You do not see that beast here to vault\.$]], function()
  if M.galloping then
    M.galloping, M.lastGallop = false, nil
    say("<red>Your beast isn't here.<reset> Summon her first (beast summon " .. (M.target() or "WHAT") .. ").")
  end
end)

-- your beast arrives and you saddle her ("As a gilded-winter she-bear comes
-- to a stop in front of you, you pull out <any saddle> and place it upon
-- her back..."): get on as soon as balance and equilibrium are back
t([[^As .+? comes to a stop in front of you, you pull out ]], function()
  if M.on then return end
  local what = M.target()
  if not what then return end
  starlight.act("vault " .. what, true)
end)

-- learn what you vault onto from your own commands
M.sendEv = registerAnonymousEventHandler("sysDataSendRequest", function(_, cmd)
  local what = cmd and cmd:lower():match("^%s*vault%s+(%S+)")
  if what then M.tried = what end          -- kept only if the vault works
  if cmd and cmd:lower():match("^%s*gallop%s+%S+") then M.lastGallop = cmd end
end)

a([[^(?i)mon$]], function() expandAlias("mount auto on") end)
a([[^(?i)moff$]], function() expandAlias("mount auto off") end)
a([[^mount(?:\s+(\w+))?(?:\s+(.+))?$]], function()
  local w, rest = matches[2] and matches[2]:lower(), matches[3]
  if w == "auto" then
    if rest then S.auto = (rest:lower() == "on") else S.auto = not S.auto end
    save()
    say("Getting back on by itself: " .. (S.auto and "<green>on" or "<red>off") .. "<reset>" ..
        (S.auto and not M.target() and "  <dim_grey>(also: mount set WHAT)<reset>" or ""))
  elseif w == "set" and rest then
    S.target = rest:lower(); save()
    say("Vaulting onto: <white>" .. S.target)
  elseif w then
    send(matches[1])          -- MOUNT <something> is the game's own command
  else
    say((M.on and ("<green>Riding<reset>" .. (M.what and (" " .. M.what) or ""))
                or "<dim_grey>Not riding<reset>") ..
        ".  Auto: " .. (S.auto and "<green>on" or "<red>off") .. "<reset>" ..
        ".  Vaults onto: " .. (M.target() and ("<white>" .. M.target() .. "<reset>") or "<dim_grey>not set<reset>"))
  end
end)
