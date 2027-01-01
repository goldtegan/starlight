--[[
  Starlight - Gather (pilgrims, artists, scholars and bards)
  ----------------------------------------------------------------------
    gather            start (or stop) the run. It walks the roads and
                      mountain paths from your own run, invites every
                      wanderer it meets, then delivers them:
                        pilgrims -> Avechna the Avenger
                        artists  -> the Vesteran Gallery
                        then TELEPORT NEXUS to Celest
                        scholars -> the library (LIB)
                        bards    -> the stage (STAGE)
    gather deliver    stop collecting and deliver who you have now
    gather status     who's following and where you are on the route
    gather skip       skip the next room on the route

  Starts from the nearest room on the route, so you can begin anywhere
  along it. Keep your serene pearl ring on for the Sea of Despair.
--]]

starlight = starlight or {}
starlight.gather = starlight.gather or {}
local G = starlight.gather
local W = starlight.walk

G.SAY = "say I can take you to a library, a stage, Avechna's Peak, or the Vesteran Gallery if you follow me."

-- Your run, in order (Magnagora avoided; 'not here' rooms left out)
G.route = {
  1590, 1591, 1159, 473, 474, 475, 476, 477, 478, 479, 480, 481, 482, 483, 484, 485,
  486, 487, 488, 489, 490, 491, 492, 493, 494, 495, 496, 497, 498, 499, 500, 501,
  502, 503, 504, 505, 506, 507, 508, 509, 510, 511, 512, 513, 514, 515, 516, 517,
  518, 519, 520, 521, 522, 523, 524, 525, 526, 527, 528, 529, 530, 531, 532, 533,
  534, 535, 536, 537, 538, 539, 540, 541, 294, 295, 296, 297, 298, 299, 300, 301,
  302, 303, 304, 305, 306, 307, 308, 309, 310, 311, 312, 313, 314, 315, 316, 317,
  318, 319, 320, 321, 322, 323, 324, 325, 326, 327, 328, 329, 330, 331, 332, 333,
  334, 335, 336, 337, 338, 339, 340, 341, 342, 343, 344, 345, 346, 1758, 1750, 1751,
  1752, 1753, 1754, 1755, 1756, 3567, 3566, 3565, 3564, 3563, 3562, 3561, 3560, 3559, 3558, 3557,
  3556, 3555, 5592, 5593, 5594, 5595, 5596, 3101, 3100, 3099, 1710, 1708, 1707, 1706, 1711, 375,
  374, 373, 372, 371, 370, 369, 368, 367, 366, 365, 364, 363, 362, 361, 360, 359,
  358, 357, 356, 355, 354, 353, 352, 351, 350, 349, 348, 347, 376, 377, 378, 379,
  380, 381, 382, 383, 384, 385, 386, 387, 388, 389, 390, 391, 392, 393, 394, 395,
  396, 397, 398, 399, 400, 401, 402, 403, 404, 405, 406, 407, 408, 409, 410, 411,
  412, 414, 415, 416, 417, 418, 419, 420, 421, 422, 423, 424, 455, 456, 457, 458,
  459, 460, 461, 462, 463, 464, 465, 466, 467, 468, 469, 470, 471, 472, 2681, 2680,
  2679, 1887, 1889, 1890, 1891, 1892, 1893, 1894, 1895, 1898, 1899, 1900, 1901, 1902, 1903, 1904,
  1905, 1906, 1907, 1908, 1909, 1910, 1912, 1913, 1915, 1916, 1917, 1919, 1920, 1921, 1922, 1923,
  1924, 1925, 1926, 1927, 1928, 1929, 1930, 1931, 1932, 1933, 1934, 1935, 1936, 29258, 54477, 54484,
  54433, 54389, 1937, 1938, 1939, 1940, 1941, 1943, 1944, 1945, 1946, 1947, 1948, 1949, 1950, 1951,
  1952, 1953, 1954, 1955, 1956, 1957, 1958, 1959, 1960, 1961, 1962, 1963, 1975, 2024, 2025, 2026,
  2027, 2028, 2029, 2030, 2031, 2032, 2033, 2034, 2035, 2036, 2037, 2038, 2039, 2040, 2041, 2042,
  2043, 2044, 2045, 2046, 2047, 2048, 2049, 2050, 2051, 2052, 2053, 2054, 2055, 2056, 2057, 2058,
  2059, 2060, 2061, 2062, 2063, 2064, 2066, 2067, 2068, 2069, 2070, 2071, 2072, 2073, 2074, 2075,
  2076, 2077, 2078, 2079, 2080, 2081, 2082, 2083, 2084, 2085, 2086, 2087, 2088, 2089, 2090, 2092,
  2093, 2094, 2095, 2096, 2097, 2098, 2099, 2100, 2101, 2102, 2103, 2104, 2105, 2106, 2107, 2108,
  2109, 2110, 2111, 2112, 2113, 2114, 2115, 2116, 2117, 2118, 2119, 2120, 2121, 2122, 2123, 2124,
  2125, 2126, 2127, 2128, 2129, 2130, 2131, 2132, 2133, 2134, 2135, 2136, 2137, 2138, 2139, 2492,
  2493, 2494, 2495, 2496, 2497, 2498, 2500, 2501, 2502, 2503, 2504, 2505, 2506, 2507, 2508, 2509,
  2510, 2511, 2512, 2513, 2514, 2515, 2516, 2518, 2519, 2520, 2521, 2522, 2523, 2524, 2525, 2526,
  2528, 2529, 2530, 2531, 2532, 2534, 2535, 2536, 2537, 2538, 2539, 2541, 2542, 2543, 2544, 2545,
  2546, 2547, 2548, 2549, 2550, 2551, 2552, 2553, 2554, 2555, 2556, 2577, 2578, 2579, 2580, 2581,
  2582, 2583, 2584, 2585, 2586, 2587, 2588, 2589, 2590, 2591, 2592, 2593, 2594, 2595, 2596, 2597,
  2598, 2599, 2600, 2601, 2602, 2603, 2604, 2605, 2606, 2607, 2608, 2609, 2610, 2611, 2612, 2613,
  2614, 2615, 2616, 2617, 2618, 2619, 2621, 2622, 2623, 2624, 2625, 2626, 2627, 2628, 2629, 2630,
  2631, 2632, 2633, 2634, 2635, 2636, 2637, 2638, 2639, 2640, 2641, 2642, 2643, 2644, 2645, 2646,
  2647, 2648, 2649, 2650, 2651, 2652, 2653, 2655, 2656, 2657, 2658, 2659, 2660, 2661, 2662, 2663,
  2664, 2665, 2666, 2668, 2669, 2670, 2671, 2672, 2673, 2674, 2675, 2676, 2677, 2678,
}

G.dest = {
  { kind = "pilgrim", room = 35,    name = "Avechna the Avenger" },
  { kind = "artist",  room = 29617, name = "the Vesteran Gallery", via = 7333, enter = "in" },
  { kind = "nexus" },                                   -- teleport back to Celest
  { kind = "scholar", room = 9419,  name = "the library" },
  { kind = "bard",    room = 12813, name = "the stage" },
}

G.counts = G.counts or { pilgrim = 0, artist = 0, scholar = 0, bard = 0 }
G.following = G.following or {}     -- item id -> true
G.items = G.items or {}             -- room items: id -> name

local function say(msg) starlight.put("<white>[<gold>gather<white>]<reset> " .. msg) end
local function lower(s) return (s or ""):lower() end

local function kindOf(name)
  name = lower(name)
  if name:find("bloodthirsty", 1, true) then return nil end   -- loboshigaru monsters, not wanderers
  if name:find("pilgrim", 1, true) then return "pilgrim" end
  if name:find("wandering bard", 1, true) then return "bard" end
  if name:find("wandering artist", 1, true) then return "artist" end
  if name:find("scholar", 1, true) then return "scholar" end
end

local function total()
  local n = 0
  for _, c in pairs(G.counts) do n = n + c end
  return n
end

----------------------------------------------------------------------
-- Room items (who's here)
local function isRoom(d) return d and d.location == "room" end

function G.onItemsList()
  local d = gmcp.Char.Items.List
  if not isRoom(d) then return end
  local before, beforeRoom = G.items, G.itemsRoom
  G.items, G.itemsRoom = {}, W.here()
  for _, it in ipairs(d.items or {}) do
    local id = tostring(it.id)
    G.items[id] = it.name
    -- a wanderer who was beside you in the last room and is beside you in
    -- this one came along: they're following you (even if gather was
    -- stopped when they started), so don't invite them again
    if beforeRoom and beforeRoom ~= G.itemsRoom and before[id] and kindOf(it.name) and not G.following[id] then
      G.following[id] = true
    end
  end
  -- we now know who's in this room: look them over and move on
  if G.waitItems and G.itemsRoom == G.waitItems then
    G.waitItems = nil
    G.check()
  end
end
function G.onItemsAdd()
  local d = gmcp.Char.Items.Add
  if isRoom(d) and d.item then G.items[tostring(d.item.id)] = d.item.name end
end
function G.onItemsRemove()
  local d = gmcp.Char.Items.Remove
  if isRoom(d) and d.item then G.items[tostring(d.item.id)] = nil end
end

local function newWanderers()
  local list = {}
  for id, name in pairs(G.items) do
    if kindOf(name) and not G.following[id] then table.insert(list, id) end
  end
  return list
end

----------------------------------------------------------------------
-- Walking the route
function G.start()
  if not (mmp and W.here() and roomExists(W.here())) then
    say("This room isn't on your map, so I can't plan the route from here.")
    return
  end
  -- start from the nearest room on the route
  local here, best, bestLen = W.here(), 1, math.huge
  for i, id in ipairs(G.route) do
    if id == here then best, bestLen = i, 0 break end
  end
  if bestLen > 0 then
    for i, id in ipairs(G.route) do
      local len = W.pathLength(id)
      if len and len < bestLen then best, bestLen = i, len end
    end
  end
  G.idx = best
  -- keep who's following from before (stopping doesn't send them away);
  -- anyone who has wandered off is dropped as soon as you move on
  G.active, G.state = true, "walking"
  G.started = getEpoch()
  say(string.format("Starting at step %d of %d. <white>gather<reset> again to stop.", best, #G.route))
  G.check()
end

function G.stop(msg)
  G.active, G.state, G.enter = false, "idle", nil
  if G.timer then killTimer(G.timer); G.timer = nil end
  W.cancel()
  say(msg or "Stopped.")
end

local function later(sec, fn)
  if G.timer then killTimer(G.timer) end
  G.timer = tempTimer(sec, function() G.timer = nil; fn() end)
end

-- In a room: invite anyone new, then move on
function G.check()
  if not G.active or G.state ~= "walking" then return end
  if W.fighting() then later(1, G.check) return end
  -- anyone marked as following who didn't come along isn't following any more
  for id in pairs(G.following) do
    if not G.items[id] then G.following[id] = nil end
  end
  local fresh = newWanderers()
  if #fresh > 0 then
    -- still waiting out "say" too soon? wait here, then invite
    local left = (G.cooldownUntil or 0) - getEpoch()
    if left > 0 then later(left, G.check) return end
    G.talkIdx = G.idx                 -- come back here if the say is refused
    G.say()                           -- they follow on their own: no need to wait
  end
  G.next()
end

function G.say()
  G.saidAt = getEpoch()
  send(G.SAY)
end

function G.next()
  if not G.active or G.state ~= "walking" then return end
  local here = W.here()
  for _ = 1, 50 do
    while G.route[G.idx] and G.route[G.idx] == here do G.idx = G.idx + 1 end
    local target = G.route[G.idx]
    if not target then
      say("End of the route: " .. total() .. " following you. Delivering!")
      return G.deliver()
    end
    local dir = W.firstStep(target)
    if dir then W.step(dir) return end
    cecho("\n<dim_grey>[gather] no path to room " .. target .. ", skipping it<reset>\n")
    G.idx = G.idx + 1
  end
end

function G.onRoom()
  if not G.active then return end
  if G.state == "walking" then
    -- move on as soon as the game tells us who's in the room (no fixed pause);
    -- if that list never comes, the next prompt does it instead
    G.waitItems = W.here()
  elseif G.state == "delivering" then
    G.deliverArrived()
  end
end

----------------------------------------------------------------------
-- Delivering
function G.deliver()
  G.active, G.state = true, "delivering"
  G.stop_i = 0
  G.nextStop()
end

function G.nextStop()
  G.stop_i = G.stop_i + 1
  local s = G.dest[G.stop_i]
  if not s then
    G.stop("All delivered! Took " .. math.floor((getEpoch() - (G.started or getEpoch())) / 60) .. " minutes.")
    return
  end
  if s.kind == "nexus" then
    if G.counts.scholar + G.counts.bard == 0 then return G.nextStop() end
    say("Teleporting to the nexus.")
    G.waitingFor = "nexus"
    local H = starlight.hunt
    if H and H.q then table.insert(H.q, 1, "teleport nexus"); H.qTry() else send("teleport nexus") end
    later(40, function() if G.waitingFor == "nexus" then G.waitingFor = nil; G.nextStop() end end)
    return
  end
  if (G.counts[s.kind] or 0) == 0 then return G.nextStop() end
  say("Taking " .. G.counts[s.kind] .. " " .. s.kind .. "s to " .. s.name .. ".")
  if W.here() == s.room then G.waitingFor = s.room; return G.deliverArrived() end
  if s.via then
    -- the mapper can't reach it: walk to the door, then go IN
    G.waitingFor, G.enter = s.via, s.enter
    if W.here() == s.via then return G.deliverArrived() end
    mmp.gotoRoom(s.via)
    return
  end
  G.waitingFor = s.room
  mmp.gotoRoom(s.room)
end

function G.deliverArrived()
  if G.waitingFor == "nexus" then
    if W.roomName():find("Pool of Stars", 1, true) then
      G.waitingFor = nil
      later(1, G.nextStop)
    end
    return
  end
  if G.waitingFor == "entered" then       -- through the door: we're there
    G.waitingFor = nil
    later(3, G.nextStop)
    return
  end
  if G.enter and W.here() == G.waitingFor then
    local cmd = G.enter
    G.enter, G.waitingFor = nil, "entered"
    W.step(cmd)
    return
  end
  if G.waitingFor and W.here() == G.waitingFor then
    G.waitingFor = nil
    later(3, G.nextStop)              -- give them a moment to thank you
  end
end

function G.onDelivered(n, plural)
  local kind = lower(plural):gsub("s$", "")
  if G.counts[kind] then G.counts[kind] = 0 end
  -- forget who was following: they've gone
  for id, name in pairs(G.items) do if kindOf(name) == kind then G.following[id] = nil end end
end

function G.onFollow(name)
  local kind = kindOf(name)
  if not kind then return end
  G.counts[kind] = G.counts[kind] + 1
  -- mark the one that said it: the same name if we can, else the same kind
  local want = lower(name)
  for _, exact in ipairs({ true, false }) do
    for id, n in pairs(G.items) do
      if not G.following[id] and ((exact and lower(n) == want) or (not exact and kindOf(n) == kind)) then
        G.following[id] = true
        return
      end
    end
  end
end

function G.status()
  say(string.format("Following: %d pilgrims, %d artists, %d scholars, %d bards",
    G.counts.pilgrim, G.counts.artist, G.counts.scholar, G.counts.bard))
  if G.active then
    cecho(string.format("   %s, step %d of %d\n", G.state, G.idx or 0, #G.route))
  end
end

----------------------------------------------------------------------
-- Register (safe to reload)
for _, id in ipairs(G.trigs or {}) do killTrigger(id) end
for _, id in ipairs(G.aliases or {}) do killAlias(id) end
for _, id in ipairs(G.handlers or {}) do killAnonymousEventHandler(id) end
G.trigs, G.aliases, G.handlers = {}, {}, {}
local function trig(p, fn) table.insert(G.trigs, tempRegexTrigger(p, fn)) end
local function alias(p, fn) table.insert(G.aliases, tempAlias(p, fn)) end
local function on(e, fn) table.insert(G.handlers, registerAnonymousEventHandler(e, fn)) end

trig([[^(.+) begins to follow you\.$]], function() G.onFollow(matches[2]) end)
trig([[^You must wait a short while to use a say-like command again\.$]], function()
  -- the invite didn't go out: walk back to that room and try again there
  if G.active and G.state == "walking" and G.talkIdx then
    G.cooldownUntil = getEpoch() + 2
    G.idx = G.talkIdx
    G.talkIdx = nil
  end
end)
trig([[^The (?:group|troupe) of (\d+) (\w+) gathers]], function() G.onDelivered(matches[2], matches[3]) end)

on("gmcp.Room.Info", G.onRoom)
on("starlight prompt", function()
  if G.waitItems and G.active and G.state == "walking" then
    local room = G.waitItems
    -- give the room list one more prompt to turn up, then go anyway
    G.waitPrompts = (G.waitPrompts or 0) + 1
    if G.waitPrompts >= 2 or G.itemsRoom == room then
      G.waitItems, G.waitPrompts = nil, 0
      G.check()
    end
  else
    G.waitPrompts = 0
  end
end)
on("gmcp.Char.Items.List", G.onItemsList)
on("gmcp.Char.Items.Add", G.onItemsAdd)
on("gmcp.Char.Items.Remove", G.onItemsRemove)
on("mmapper failed path", function()
  if G.active and G.state == "delivering" and G.waitingFor then
    say("The mapper can't find a way to " .. tostring(G.waitingFor) ..
        ". Walk there yourself (they'll follow), then type <white>gather deliver<reset>.")
    G.active = false
  end
end)

alias([[^gather$]], function() if G.active then G.stop() else G.start() end end)
alias([[^gather deliver$]], function()
  if G.timer then killTimer(G.timer); G.timer = nil end
  G.deliver()
end)
alias([[^gather status$]], G.status)
alias([[^gather skip$]], function()
  G.idx = (G.idx or 1) + 1
  say("Skipping ahead to step " .. G.idx .. ".")
  if G.active and G.state == "walking" then G.next() end
end)
alias([[^gather reset$]], function()
  G.counts = { pilgrim = 0, artist = 0, scholar = 0, bard = 0 }
  G.following = {}
  say("Follower counts reset.")
end)
