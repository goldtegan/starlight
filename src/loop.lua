--[[
  Starlight - Loop (do something over and over)
  ----------------------------------------------------------------------
    loop <command> <times>    do it that many times, each time the
                              moment your prompt shows balance and
                              equilibrium ("ex"), like qin
                              e.g. loop cook oatfeed 200
                              several commands each time: use ;;
                              e.g. loop outr feed;;beast fill feedbag with feed 5
    sloop                     stop looping
    loop                      how far along it is

  If the game says "You must regain balance/equilibrium first", that go
  is done again and isn't counted.
--]]

starlight = starlight or {}
starlight.loop = starlight.loop or {}
local L = starlight.loop

local function say(msg) starlight.put("<white>[<violet>loop<white>]<reset> " .. msg) end

local function ready()
  local H = starlight.hunt
  if H and H.ready then return H.ready() end
  return true
end

local function split(cmd)
  local out = {}
  for part in (cmd .. ";;"):gmatch("(.-);;") do
    part = part:match("^%s*(.-)%s*$")
    if part ~= "" then table.insert(out, part) end
  end
  return out
end

function L.stop(msg)
  if not L.cmds then return end
  L.cmds = nil
  say(msg or ("Stopped after " .. (L.done or 0) .. " of " .. (L.total or 0) .. "."))
end

-- one go, if you can act and the last go has been answered
function L.tryGo()
  if not L.cmds or L.busy then return end
  if L.done >= L.total then return L.stop("Done: " .. L.total .. " times.") end
  if not ready() then return end
  L.done = L.done + 1
  L.busy, L.sentAt = true, getEpoch()
  for _, c in ipairs(L.cmds) do send(c, false) end
end

function L.start(cmd, n)
  L.cmds, L.total, L.done, L.busy = split(cmd), n, 0, false
  if #L.cmds == 0 then L.cmds = nil; return say("Nothing to loop.") end
  say(string.format("Doing <white>%s<reset> %d times. <white>sloop<reset> to stop.", cmd, n))
  L.tryGo()
end

for _, id in ipairs(L.handlers or {}) do killAnonymousEventHandler(id) end
for _, id in ipairs(L.trigs or {}) do killTrigger(id) end
for _, id in ipairs(L.aliases or {}) do killAlias(id) end
L.handlers, L.trigs, L.aliases = {}, {}, {}

-- each prompt: the last go has been answered; go again when ready
table.insert(L.handlers, registerAnonymousEventHandler("starlight prompt", function()
  if not L.cmds then return end
  L.busy = false
  L.tryGo()
end))
-- bounced: that go didn't happen, so don't count it (it goes again on a
-- prompt that shows "ex")
table.insert(L.trigs, tempRegexTrigger([[^You must regain (?:balance|equilibrium) first\.$]], function()
  if L.cmds and L.sentAt and getEpoch() - L.sentAt < 3 then
    L.done = math.max(L.done - 1, 0)
    L.sentAt = nil
  end
end))

table.insert(L.aliases, tempAlias([[^loop (.+?)\s+(\d+)$]], function()
  L.start(matches[2], tonumber(matches[3]))
end))
-- Mudlet splits what you type at ;; before Starlight sees it, so
-- "loop outr feed;;beast fill feedbag with feed 5" arrives as "loop outr
-- feed" and then "beast fill feedbag with feed 5". Catch the pieces that
-- follow straight after (holding them back from the game) until the one
-- that ends with the number.
table.insert(L.aliases, tempAlias([[^loop (.+?)$]], function()
  if matches[2]:match("%s%d+$") then return end   -- handled above
  L.collect = { matches[2] }
  if L.collectTimer then killTimer(L.collectTimer) end
  L.collectTimer = tempTimer(0.3, function()
    L.collectTimer = nil
    if L.collect then
      L.collect = nil
      say("How many times? e.g. <white>loop cook oatfeed 200")
    end
  end)
end))
table.insert(L.handlers, registerAnonymousEventHandler("sysDataSendRequest", function(_, cmd)
  if not L.collect then return end
  denyCurrentSend()
  local body, n = cmd:match("^(.-)%s+(%d+)%s*$")
  if body then
    table.insert(L.collect, body)
    local all = table.concat(L.collect, ";;")
    L.collect = nil
    if L.collectTimer then killTimer(L.collectTimer); L.collectTimer = nil end
    L.start(all, tonumber(n))
  else
    table.insert(L.collect, cmd)
  end
end))
table.insert(L.aliases, tempAlias([[^loop$]], function()
  if L.cmds then say(string.format("%d of %d done: <white>%s", L.done, L.total, table.concat(L.cmds, ";;")))
  else say("Not looping. <white>loop <command> <times><reset> to start.") end
end))
table.insert(L.aliases, tempAlias([[^sloop$]], function()
  if L.cmds then L.stop() else say("Not looping.") end
end))
