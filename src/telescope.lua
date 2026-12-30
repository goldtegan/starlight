--[[
  Starlight - Silverfur Family Telescope (the sextant quest)
  ----------------------------------------------------------------------
  Your sextant plays "warmer, colder". Starlight colours each reading,
  cold to hot, and when it locks it works out the answer for Ojyu.

    sxa <number>          set A from the chalkboard (do this first)
    sx                    where you are: A, the last reading, the answer
    sx reset              start a fresh run (forget A and B)

  The readings:
    no gears lock                wrong area
    a single gear to lock        right area, still far   (cold)
    two gears to lock            getting close           (warmer)
    the last gear refuses        one room away           (hot)
    the bubbled glass stops      locked: the display shows B
  Daytime ("blind yourself in the direct sun"): wait for night.
  Cloud cover: Ojyu redirects you, so read the chalkboard again for the
  new A.

  The answer is C = the square root of (A x A + B x B), rounded:
  say that number to Ojyu.
--]]

starlight = starlight or {}
starlight.telescope = starlight.telescope or {}
local SX = starlight.telescope

local function say(col, icon, msg)
  starlight.put(string.format("<%s>%s  %s<reset>", col, icon, msg))
end

local function answer()
  if not (SX.a and SX.b) then return nil end
  local c = math.sqrt(SX.a ^ 2 + SX.b ^ 2)
  return c, math.floor(c + 0.5)
end

local function showAnswer(icon)
  local c, n = answer()
  if c then
    SX.done = true          -- this run's answer is out: the next sxa starts afresh
    say("hot_pink", icon or "★ ★ ★",
      string.format("A = %d, B = %d  ->  C = %.2f:  <white>say %d<hot_pink> to Ojyu", SX.a, SX.b, c, n))
  end
end

for _, id in ipairs(SX.trigs or {}) do killTrigger(id) end
for _, id in ipairs(SX.aliases or {}) do killAlias(id) end
SX.trigs, SX.aliases = {}, {}
local function t(pat, fn) table.insert(SX.trigs, tempRegexTrigger(pat, fn)) end
local function a(pat, fn) table.insert(SX.aliases, tempAlias(pat, fn)) end

t([[able to get a single gear to lock]], function()
  say("cornflower_blue", "❄ ✦", "Cold: 1 of 3 gears. Right area, keep exploring.") end)
t([[able to get two gears to lock]], function()
  say("gold", "✦ ✦", "Warmer: 2 of 3 gears. You're close.") end)
t([[everything seems correct, however the last gear]], function()
  say("orange", "✦ ✦ ✦", "Hot: one room away! Try the rooms next door, especially up.") end)
t([[bubbled glass atop stops spinning]], function()
  say("medium_purple", "☾ ✧", "Locked in! Reading coming...") end)
t([[display reads '(\d+)' units]], function()
  SX.b = tonumber(matches[2])
  if SX.a then showAnswer()
  else say("hot_pink", "★ ★ ★", "B = " .. SX.b .. ". Now set A from the chalkboard: <white>sxa NUMBER") end
end)
t([[nearly blind yourself in the direct sun]], function()
  say("yellow", "☀", "Daytime: wait for night.") end)
t([[see nothing but cloud cover]], function()
  SX.a = nil
  say("light_slate_grey", "☁", "Cloudy: watch for Ojyu to redirect you, then read the chalkboard for the new A.") end)

a([[^sxa (\d+)$]], function()
  if SX.done then SX.b, SX.done = nil, false end   -- a new run
  SX.a = tonumber(matches[2])
  if SX.b then showAnswer("★")
  else say("lavender", "✧", "A = " .. SX.a .. ". Now go and use your sextant.") end
end)
a([[^sx(?: (reset))?$]], function()
  if matches[2] then
    SX.a, SX.b, SX.done = nil, nil, false
    say("lavender", "✧", "Fresh start. Read the chalkboard, then <white>sxa NUMBER")
    return
  end
  if SX.a and SX.b then showAnswer()
  else
    say("lavender", "✧", string.format("A = %s, B = %s. %s",
      SX.a or "not set", SX.b or "no reading yet",
      SX.a and "Go and use your sextant." or "Read the chalkboard, then <white>sxa NUMBER"))
  end
end)
