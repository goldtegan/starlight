--[[
  Starlight - Shopping (gold from your pack)
  ----------------------------------------------------------------------
    buy <thing>           buy it, taking just enough gold out of your pack
    buy <n> <thing>       several (e.g. buy 5 dust)
    buy                   buy what you just looked up with WARES <thing>
    [buy]                 click it at the end of any WARES line
    order <thing>         the same, for a restaurant's menu
    shop pack <name>      the container your gold is in (default: pack)
    shop                  show settings

  Starlight remembers the prices from the last WARES or MENU it saw in the
  room. If it doesn't know a price, it looks up just that item (WARES
  <thing>, so no long list and no MORE), takes the gold it needs from your
  pack and buys it.
--]]

starlight = starlight or {}
starlight.shop = starlight.shop or {}
local SP = starlight.shop

SP.file = getMudletHomeDir() .. "/starlight_shop.lua"
if not SP.S then
  SP.S = { pack = "pack" }
  if io.exists(SP.file) then table.load(SP.file, SP.S) end
end
local S = SP.S
local function save() table.save(SP.file, S) end
local function say(msg) starlight.put("<white>[<gold>shop<white>]<reset> " .. msg) end

SP.prices = SP.prices or {}     -- room -> list of { key, desc, price }

local function room() return gmcp.Room and gmcp.Room.Info and tostring(gmcp.Room.Info.num) or "?" end

-- Price lines from WARES and MENU
local function remember(key, desc, price)
  local r = room()
  SP.prices[r] = SP.prices[r] or {}
  table.insert(SP.prices[r], { key = key:lower(), desc = (desc or ""):lower(), price = tonumber(price) })
  -- waiting on this price? buy the moment it shows up
  local p = SP.pending
  if p and p.lookingUp and SP.find then
    local e = SP.find(p.what)
    if e then p.lookingUp = false; SP.fetchAndBuy(e) end
  end
end

function SP.find(word)
  word = word:lower()
  local list = SP.prices[room()] or {}
  local function base(k) return (k:gsub("%d+$", "")) end
  for _, e in ipairs(list) do if e.key == word then return e end end             -- dust, sphere
  for _, e in ipairs(list) do if base(e.key) == word then return e end end       -- cheesecake462391
  for _, e in ipairs(list) do
    if e.desc:find("%f[%a]" .. word:gsub("%p", "%%%0")) then return e end         -- "a spicy mango cheesecake"
  end
end

-- Buying
function SP.buy(verb, count, what)
  SP.pending = { verb = verb, count = count, what = what, tries = 0 }
  local e = SP.find(what)
  if e then return SP.fetchAndBuy(e) end
  if verb == "buy" then return SP.lookup(what) end
  SP.send()                                  -- a menu: just try it
end

-- Look up one item's price (WARES <thing> is short: no MORE needed)
function SP.lookup(what)
  local p = SP.pending
  p.lookingUp = true
  send("wares " .. what, false)
  -- (bought the moment its line arrives; this is only for "not listed")
  tempTimer(2, function()
    if SP.pending ~= p or not p.lookingUp then return end
    p.lookingUp = false
    local e = SP.find(what)
    if e then SP.fetchAndBuy(e)
    else SP.send() end                       -- not listed that way: try anyway
  end)
end

function SP.send()
  local p = SP.pending
  if not p then return end
  p.sentAt = getEpoch()
  send(p.verb .. " " .. (p.count > 1 and (p.count .. " ") or "") .. p.what, false)
end

function SP.fetchAndBuy(e)
  local p = SP.pending
  -- always from the pack, so the gold you carry loose stays as it is
  local take = e.price * p.count
  send("get " .. take .. " gold from " .. S.pack, false)
  p.took = take
  SP.send()                                  -- right behind it: the game does them in order
end

-- "You do not have enough gold to afford X."
function SP.onShort()
  local p = SP.pending
  if not p or getEpoch() - (p.sentAt or 0) > 5 then return end
  p.tries = p.tries + 1
  if p.tries > 2 then say("Still not enough gold. Is it all in your " .. S.pack .. "?"); SP.pending = nil; return end
  local e = SP.find(p.what)
  if e then return SP.fetchAndBuy(e) end
  -- look at the prices, then try again
  SP.lookingUp = true
  SP.prices[room()] = {}
  send(p.verb == "order" and "menu" or "wares", false)
  tempTimer(0.8, function()
    SP.lookingUp = false
    local e2 = SP.find(p.what)
    if e2 then SP.fetchAndBuy(e2)
    else say("Couldn't find the price of " .. p.what .. " in the " ..
             (p.verb == "order" and "menu" or "wares") .. " (if it's on a second page, type MORE, then try again).")
         SP.pending = nil end
  end)
end

for _, id in ipairs(SP.trigs or {}) do killTrigger(id) end
for _, id in ipairs(SP.aliases or {}) do killAlias(id) end
SP.trigs, SP.aliases = {}, {}
local function trig(p, fn) table.insert(SP.trigs, tempRegexTrigger(p, fn)) end
local function alias(p, fn) table.insert(SP.aliases, tempAlias(p, fn)) end

-- WARES:   "      dust: 20gp each     100      20gp"   "  keg394831: firemead (keg refills)   35   100gp"
trig([[^\s*([\w']+): (.*?)\s+\d+\s+(\d+)gp$]], function()
  local key = matches[2]
  remember(key, matches[3], matches[4])
  SP.lastKey = SP.lastKey or key             -- the first match of a WARES <thing>
  -- a click-to-buy link at the end of the line
  moveCursorEnd()
  cechoLink("  <dim_grey>[<gold>buy<dim_grey>]<reset>", [[expandAlias("buy ]] .. key .. [[")]], "buy " .. key, true)
end)
-- MENU:    "   a spicy mango cheesecake (cheesecake462391)      115gp"
trig([[^\s*(.*?)\s*\((\w+)\)\s+(\d+)gp$]], function() remember(matches[3], matches[2], matches[4]) end)
-- a new list replaces the old one
trig([[^Proprietor: |^As you review the menu]], function() SP.prices[room()] = {}; SP.lastKey = nil end)
trig([[^You do not have enough gold to afford ]], function() SP.onShort() end)

-- WARES <thing>: remember what you looked for, so a bare BUY buys it
alias([[^(?i)wares (.+)$]], function()
  SP.lastSearch, SP.lastKey = matches[2], nil
  send(matches[1], false)
end)
alias([[^(?i)buy$]], function()
  local what = SP.lastKey or SP.lastSearch
  if not what then say("Buy what? (<gold>wares <thing><reset> first, or <gold>buy <thing><reset>)") return end
  SP.buy("buy", 1, what)
end)
alias([[^(?i)(buy|order) (?:(\d+) )?(.+)$]], function()
  SP.buy(matches[2]:lower(), tonumber(matches[3]) or 1, matches[4])
end)
alias([[^shop(?: pack (\w+))?$]], function()
  if matches[2] then S.pack = matches[2]; save() end
  say("Gold comes from your <gold>" .. S.pack .. "<reset>. Known prices here: " .. #(SP.prices[room()] or {}))
end)
