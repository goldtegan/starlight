--[[
  Starlight - GUI (left panel)
  ----------------------------------------------------------------------
    YOU      a body diagram (lights up for damaged / mutilated / burned
             parts) and your afflictions, in the cure colours
    READY    balance and equilibrium, and anything waiting in qin
    TARGET   what you're fighting, a bar of how much is left, and the
             next target after it
    PLAYERS  who else is in the room, in their org's colour
             (a gold star = your huntgroup)
    BEAST    your beast: name, level out of 12, health, ready or busy,
             mounted or not, and her feedbag from your last PROBE
             (type BEAST INFO to refresh; beast name <name> to name it)
    DENIZENS the creatures in the room (your Bloom targets in rose)
    ITEMS    what's lying in the room

    gui on|off        show or hide the panel
    gui width <px>    panel width (default 250)
    gui top <px>      how far down the screen it starts (default 160)

  Map, chat and vitals are on the right (see "Right panel").
--]]

starlight = starlight or {}
starlight.gui = starlight.gui or {}
local U = starlight.gui

U.file = getMudletHomeDir() .. "/starlight_gui.lua"
if not U.S then
  U.S = {}
  if io.exists(U.file) then table.load(U.file, U.S) end
end
local S = U.S
if S.on == nil then S.on = true end
S.width = S.width or 250
S.top = S.top or 160
local function save() table.save(U.file, S) end

-- Colours: the Pool of Stars. Deep navy, near-black violet, gold, silver
-- and a little pearl (for the kitties).
local C = {
  bg    = "qlineargradient(x1:0, y1:0, x2:0, y2:1, stop:0 #0a0f26, stop:0.55 #0e0b22, stop:1 #140a1e)",
  panel = "rgba(20, 14, 38, 210)",          -- near-black violet, a touch see-through
  head  = "#e8c766",                         -- gold
  line  = "#2c2350",                         -- violet hairline
  text  = "#d6d8e6",                         -- silver
  dim   = "#8a8fa8",                         -- dim silver
  pearl = "#ece6f5",
  ok    = "qlineargradient(x1:0, y1:0, x2:0, y2:1, stop:0 #1d2654, stop:1 #12183a)",  -- starry navy
  warn  = "qlineargradient(x1:0, y1:0, x2:0, y2:1, stop:0 #c9a133, stop:1 #8c6d17)",  -- gold
  bad   = "qlineargradient(x1:0, y1:0, x2:0, y2:1, stop:0 #a3264c, stop:1 #5e1029)",  -- deep rose
  burn  = "qlineargradient(x1:0, y1:0, x2:0, y2:1, stop:0 #d26a26, stop:1 #7d3512)",  -- ember
}
local CURE_HEX = { slush = "#c4a1ff", steam = "#8fd3ff", dust = "#e8c766", ice = "#a9b8ff",
                   writhe = "#f0a35e", other = "#b9bccb" }

local function css(bg, extra)
  return string.format([[background-color: %s; color: %s; font-family: "Bitstream Vera Sans Mono", monospace; %s]],
    bg, C.text, extra or "")
end

local function esc(s) return (tostring(s or ""):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end
local function font(col, s) return string.format('<font color="%s">%s</font>', col, s) end

----------------------------------------------------------------------
-- Body diagram, centred in the panel
function U.placeParts(w)
  local pw, cx = 62, math.floor(w / 2)
  local pos = {
    head  = { cx - pw / 2,          28  },
    rarm  = { cx - pw / 2 - pw - 4, 56  },
    chest = { cx - pw / 2,          56  },
    larm  = { cx + pw / 2 + 4,      56  },
    gut   = { cx - pw / 2,          84  },
    rleg  = { cx - pw - 2,          112 },
    lleg  = { cx + 2,               112 },
  }
  for part, p in pairs(pos) do
    if U.parts and U.parts[part] then U.parts[part]:move(math.floor(p[1]), p[2]) end
  end
end

function U.myName()
  local n = gmcp.Char and gmcp.Char.Name and gmcp.Char.Name.name
  return n and n:upper() or "YOU"
end

-- The starry sky behind the whole panel
function U.drawStars(w)
  -- a little starry sky in the empty space below
  U.stars = Geyser.Label:new({ name = "starlight.gui.stars", x = 0, y = 0, width = "100%", height = "100%" }, U.box)
  U.stars:setStyleSheet("background-color: rgba(0,0,0,0); qproperty-alignment: 'AlignTop | AlignLeft';")
  local glyphs = { "·", "·", "·", "✧", "⋆", "✦" }
  local rows = {}
  for _ = 1, 110 do
    local row = {}
    for _ = 1, math.floor(w / 9) do
      if math.random() < 0.13 then
        local g = glyphs[math.random(#glyphs)]
        local col = (g == "✦" or g == "⋆") and (math.random() < 0.5 and "#a8904e" or "#9a9cb0") or (math.random() < 0.5 and "#4a4d68" or "#6a6299")
        table.insert(row, '<font color="' .. col .. '">' .. g .. "</font>")
      else
        table.insert(row, "&nbsp;")
      end
    end
    table.insert(rows, table.concat(row))
  end
  U.stars:echo('<span style="font-family: monospace;">' .. table.concat(rows, "<br>") .. "</span>")
end

-- Build
function U.build()
  local w = S.width
  setBorderLeft(w)
  U.box = Geyser.Container:new({ name = "starlight.gui.box", x = 0, y = 0, width = w, height = "100%" })
  local function label(name, y, h)
    local l = Geyser.Label:new({ name = "starlight.gui." .. name, x = 0, y = y, width = "100%", height = h }, U.inner)
    l:setStyleSheet(css(C.panel, "border-bottom: 1px solid " .. C.line .. "; padding: 4px;"))
    return l
  end
  local bg = Geyser.Label:new({ name = "starlight.gui.bg", x = 0, y = 0, width = "100%", height = "100%" }, U.box)
  bg:setStyleSheet(css(C.bg))
  U.drawStars(w)
  -- everything else sits a little way down the screen (gui top <px>)
  U.inner = Geyser.Container:new({ name = "starlight.gui.inner", x = 0, y = S.top, width = "100%", height = "-0px" }, U.box)
  -- a soft dark backdrop behind the sections, so the stars don't sit under the text
  local back = Geyser.Label:new({ name = "starlight.gui.back", x = 0, y = 0, width = "100%", height = 800 }, U.inner)
  back:setStyleSheet("background-color: rgba(12, 10, 30, 235); border-top: 1px solid #2c2350; border-bottom: 1px solid #2c2350;")

  -- YOU: header, body parts, afflictions
  U.youHead = label("youHead", 0, 22)
  U.youHead:echo(font(C.head, "&nbsp;✦ " .. U.myName()))
  local pw, ph = 62, 24
  U.parts = {}
  for part, title in pairs({ head = "Head", rarm = "R arm", chest = "Chest", larm = "L arm",
                             gut = "Gut", rleg = "R leg", lleg = "L leg" }) do
    local l = Geyser.Label:new({ name = "starlight.gui.part." .. part, x = 0, y = 0, width = pw, height = ph }, U.inner)
    l.title = title
    U.parts[part] = l
  end
  U.placeParts(w)
  U.affs = label("affs", 142, 96)
  U.affs:setStyleSheet(css("rgba(0,0,0,0)", "padding: 4px; qproperty-wordWrap: true; qproperty-alignment: 'AlignTop | AlignLeft';"))

  U.ready  = label("ready", 240, 26)
  U.target = label("target", 268, 46)
  U.target:setStyleSheet(css(C.panel, "padding: 4px; qproperty-alignment: 'AlignTop | AlignLeft';"))
  U.gauge = Geyser.Gauge:new({ name = "starlight.gui.gauge", x = 8, y = 316, width = "-8px", height = 14 }, U.inner)
  U.info = label("info", 332, 20)
  U.info:setStyleSheet(css(C.panel, "padding-left: 6px;"))
  -- violet fading to pearl, like starlight on the water
  U.gauge.front:setStyleSheet([[background-color: qlineargradient(x1:0, y1:0, x2:1, y2:0,
    stop:0 #4b2d86, stop:0.6 #8f6fd0, stop:1 #e6e0f4); border-radius: 4px;]])
  U.gauge.back:setStyleSheet([[background-color: #150f2a; border: 1px solid #2c2350; border-radius: 4px;]])
  U.next = label("next", 352, 24)
  U.next:setStyleSheet(css(C.panel, "border-bottom: 1px solid " .. C.line .. "; padding-left: 6px;"))
  U.players = label("players", 378, 70)
  U.players:setStyleSheet(css("rgba(0,0,0,0)", "border-bottom: 1px solid " .. C.line .. "; padding: 4px; qproperty-wordWrap: true; qproperty-alignment: 'AlignTop | AlignLeft';"))
  -- what's in the room: denizens, then items
  -- your beast
  U.beast = label("beast", 450, 62)
  U.beast:setStyleSheet(css("rgba(0,0,0,0)", "border-bottom: 1px solid " .. C.line .. "; padding: 4px; qproperty-wordWrap: true; qproperty-alignment: 'AlignTop | AlignLeft';"))
  U.here = label("here", 514, 290)
  U.here:setStyleSheet(css("rgba(0,0,0,0)", "padding: 4px; qproperty-wordWrap: true; qproperty-alignment: 'AlignTop | AlignLeft';"))
  U.built = true
  U.refresh()
end

function U.hide()
  if U.box then U.box:hide() end
  setBorderLeft(0)
end

function U.show()
  if not U.built then U.build() else U.box:show(); setBorderLeft(S.width) end
  U.refresh()
end

----------------------------------------------------------------------
-- What each body part shows
local PART_AFFS = {
  head  = { damagedskull = 2, damagedthroat = 2 },
  chest = { crushedchest = 2, collapsedlung = 2 },
  gut   = { damagedorgans = 2, internalbleeding = 2 },
  larm  = { damagedleftarm = 1, mutilatedleftarm = 2, clampedleftarm = 1 },
  rarm  = { damagedrightarm = 1, mutilatedrightarm = 2, clampedrightarm = 1 },
  lleg  = { damagedleftleg = 1, mutilatedleftleg = 2 },
  rleg  = { damagedrightleg = 1, mutilatedrightleg = 2 },
}

local WOUND_KEY = { head = "headwounds", chest = "chestwounds", gut = "gutwounds",
  larm = "leftarmwounds", rarm = "rightarmwounds", lleg = "leftlegwounds", rleg = "rightlegwounds" }
function U.wounds(part)
  local v = gmcp.Char and gmcp.Char.Vitals or {}
  return tonumber(v[WOUND_KEY[part] or ""]) or 0
end

local function partState(part)
  local A = starlight.affs
  local worst = 0
  for aff, level in pairs(PART_AFFS[part]) do
    if A and A.has(aff) then worst = math.max(worst, level) end
  end
  if A and (A.has("ablaze") or A.has("burns")) and (part == "chest" or part == "gut") then
    return C.burn
  end
  -- wounds the game reports for each body part (any at all = warm gold)
  local w = U.wounds(part)
  if worst < 1 and w > 0 then worst = 1 end
  return worst == 2 and C.bad or worst == 1 and C.warn or C.ok
end

----------------------------------------------------------------------
-- Refresh (throttled)
function U.refresh()
  if not (U.built and S.on) then return end
  if U.pending then return end
  U.pending = true
  tempTimer(0.15, function() U.pending = false; U.draw() end)
end

function U.draw()
  if not U.built then return end
  local A, H = starlight.affs, starlight.hunt

  U.youHead:echo(font(C.head, "&nbsp;✦ " .. U.myName()))
  -- body
  for part, l in pairs(U.parts) do
    l:setStyleSheet(css(partState(part), "border: 1px solid #6b7190; border-radius: 6px; qproperty-alignment: 'AlignCenter';"))
    local w = U.wounds(part)
    l:echo('<center><font color="' .. C.pearl .. '">' .. l.title .. (w > 0 and (" " .. w) or "") .. "</font></center>")
  end

  -- afflictions
  local list = A and A.list() or {}
  local bits = {}
  for _, aff in ipairs(list) do
    local cure = A.cureOf[(aff:gsub("%d+$", ""))] or "other"
    local name = aff
    if A.blocks[aff] then name = "<b>" .. aff .. "</b>" end
    table.insert(bits, font(CURE_HEX[cure], name))
  end
  U.affs:echo(#bits > 0 and table.concat(bits, font(C.dim, " · ")) or font(C.dim, "✧ no afflictions"))

  -- readiness
  local flags = H and H.flags or ""
  local bal = flags:find("x", 1, true) and font(C.pearl, "bal") or font("#5b5470", "bal")
  local eq  = flags:find("e", 1, true) and font(C.pearl, "eq")  or font("#5b5470", "eq")
  local q = (H and H.q and #H.q > 0) and font(C.dim, "  queue: ") .. font(C.head, esc(H.q[1]) .. (#H.q > 1 and (" +" .. (#H.q - 1)) or "")) or ""
  local AL = starlight.alerts
  local sh = ""
  if AL and AL.shield ~= nil then
    sh = "&nbsp;" .. (AL.shield and font("#8fa8ff", "shield") or font("#a3264c", "<b>no shield</b>"))
  end
  U.ready:echo(font(C.head, "✦ READY") .. "&nbsp;&nbsp;" .. bal .. "&nbsp;" .. eq .. sh .. q)

  -- target
  local targets = (bl and bl.room and bl.room.targets) or {}
  local t = targets[1]
  if t and bl.active then
    local pct, swings
    if H and H.estimate then pct, swings = H.estimate() end
    U.target:echo(font(C.head, "✦ TARGET") .. "<br>" .. font(C.pearl, esc(t.mob.name)))
    local last = (H and H.lastDmg and H.short) and (font(C.dim, " · ") .. font("#f08080", H.short(H.lastDmg) .. " dmg")) or ""
    U.info:echo(font(C.dim, pct and (pct .. "% left" .. (swings and (" · " .. swings .. " to go") or ""))
                              or "learning its health...") .. last)
    U.gauge:show()
    U.gauge:setValue(pct or 100, 100)
  else
    U.target:echo(font(C.head, "✦ TARGET") .. "<br>" .. font(C.dim, (bl and bl.active) and "nothing here" or "not hunting"))
    U.info:echo("")
    U.gauge:hide()
  end
  local nxt = targets[2]
  U.next:echo(nxt and (font(C.dim, "next: ") .. esc(nxt.mob.name) .. (#targets > 2 and font(C.dim, " +" .. (#targets - 2)) or ""))
                   or font(C.dim, "next: —"))

  -- players
  local me = (gmcp.Char and gmcp.Char.Name and gmcp.Char.Name.name or ""):lower()
  local group = H and H.S and H.S.huntgroup or {}
  local names = {}
  for _, p in pairs((gmcp.Room and gmcp.Room.Players) or {}) do
    local n = p.name or ""
    if n:lower() ~= me then
      local P = starlight.people
      local col = (P and P.hexFor and P.hexFor(n)) or "#f3c6e8"      -- their org's colour
      local tag = group[n:lower()] and font(C.head, "✦") or ""         -- star = huntgroup
      table.insert(names, tag .. font(col, esc(n)))
    end
  end
  -- denizens and items in the room
  local targetSet = {}
  for _, tt in ipairs(targets) do if tt.mob and tt.mob.name then targetSet[tt.mob.name:lower()] = true end end
  local mobs, items, order = {}, {}, { mobs = {}, items = {} }
  for _, it in pairs(U.room or {}) do
    local a, n = it.attrib or "", it.name or "?"
    local kind = (a:find("m") and not a:find("d")) and "mobs" or "items"
    local bucket = kind == "mobs" and mobs or items
    if not bucket[n] then bucket[n] = 0; table.insert(order[kind], n) end
    bucket[n] = bucket[n] + 1
  end
  table.sort(order.mobs); table.sort(order.items)
  local function lines(kind, bucket, colFor)
    local out = {}
    for _, n in ipairs(order[kind]) do
      local count = bucket[n] > 1 and font(C.dim, " ×" .. bucket[n]) or ""
      table.insert(out, font(colFor(n), esc(n)) .. count)
    end
    return out
  end
  local ml = lines("mobs", mobs, function(n) return targetSet[n:lower()] and "#f0a0b8" or C.pearl end)
  local il = lines("items", items, function() return C.dim end)
  local maxItems = 14
  if #il > maxItems then
    local more = #il - maxItems
    for i = #il, maxItems + 1, -1 do table.remove(il, i) end
    table.insert(il, font(C.dim, "… and " .. more .. " more"))
  end
  U.here:echo(font(C.head, "✦ DENIZENS") .. "<br>" .. (#ml > 0 and table.concat(ml, "<br>") or font(C.dim, "none")) ..
              "<br><br>" .. font(C.head, "✦ ITEMS") .. "<br>" .. (#il > 0 and table.concat(il, "<br>") or font(C.dim, "none")))

  -- beast
  local BS = starlight.beast and starlight.beast.S
  if BS and BS.show and (BS.name or BS.info.species) then
    local i = BS.info
    local name = BS.name or "your beast"
    local hpTxt = ""
    if i.health and i.maxhealth and i.maxhealth > 0 then
      local p = math.floor(i.health / i.maxhealth * 100 + 0.5)
      local col = p >= 75 and "#7fd68a" or (p >= 40 and "#e8c766" or "#e0607a")
      hpTxt = font(col, p .. "%") .. font(C.dim, " health")
    end
    local ready = starlight.beast.ready() and font("#ece6f5", "ready") or font(C.dim, "busy")
    local ftxt, fcol = starlight.beast.feedText()
    U.beast:echo(font(C.head, "✦ " .. esc(name):upper()) .. "&nbsp;" .. font(C.dim, esc((i.species or ""):lower())) .. "<br>" ..
      font(C.pearl, "Lvl " .. (i.level or "?") .. "/" .. starlight.beast.MAXLEVEL) ..
      ((i.level and i.level >= starlight.beast.MAXLEVEL) and font(C.dim, " max")
        or (i.pct and font(C.dim, " (" .. i.pct .. "%)") or "")) ..
      (i.status and font(C.dim, " · " .. esc(i.status)) or "") ..
      (i.bodyTrains and font(C.dim, " · body " .. i.bodyTrains) or "") .. "<br>" ..
      (hpTxt ~= "" and (hpTxt .. font(C.dim, " · ")) or "") .. ready ..
      font(C.dim, " / ") .. ((starlight.mount and starlight.mount.on) and font("#ffd75f", "mounted")
                                                                    or font("#f2eaff", "not mounted")) ..
      "<br>" .. font(fcol, esc(ftxt)))
    U.beast:show()
  else
    U.beast:echo("")
  end

  U.players:echo(font(C.head, "✦ PLAYERS") .. "<br>" .. (#names > 0 and table.concat(names, ", ") or font(C.dim, "none")))
end

----------------------------------------------------------------------
-- Register (safe to reload)
for _, id in ipairs(U.handlers or {}) do killAnonymousEventHandler(id) end
for _, id in ipairs(U.aliases or {}) do killAlias(id) end
if U.trig then killTrigger(U.trig) end
U.handlers, U.aliases = {}, {}
for _, e in ipairs({ "starlight aff gained", "starlight aff lost", "gmcp.Char.Vitals", "gmcp.Room.Players",
                     "gmcp.Room.AddPlayer", "gmcp.Room.RemovePlayer", "gmcp.Room.Info",
                     "bloom targets updated", "bloom room cleared", "starlight shield", "starlight beast" }) do
  table.insert(U.handlers, registerAnonymousEventHandler(e, U.refresh))
end
U.trig = tempRegexTrigger([[^\d+h, \d+m, \d+e, \d+p]], U.refresh)

-- Room contents from GMCP
U.room = U.room or {}
local function isRoom(d) return d and d.location == "room" end
local function onItems(e)
  local d
  if e == "gmcp.Char.Items.List" then
    d = gmcp.Char.Items.List
    if not isRoom(d) then return end
    U.room = {}
    for _, it in ipairs(d.items or {}) do U.room[tostring(it.id)] = it end
  elseif e == "gmcp.Char.Items.Add" or e == "gmcp.Char.Items.Update" then
    d = e == "gmcp.Char.Items.Add" and gmcp.Char.Items.Add or gmcp.Char.Items.Update
    if not (isRoom(d) and d.item) then return end
    U.room[tostring(d.item.id)] = d.item
  elseif e == "gmcp.Char.Items.Remove" then
    d = gmcp.Char.Items.Remove
    if not (isRoom(d) and d.item) then return end
    U.room[tostring(d.item.id)] = nil
  end
  U.refresh()
end
for _, e in ipairs({ "gmcp.Char.Items.List", "gmcp.Char.Items.Add", "gmcp.Char.Items.Update", "gmcp.Char.Items.Remove" }) do
  table.insert(U.handlers, registerAnonymousEventHandler(e, onItems))
end   -- balance, queue and damage change on each prompt

table.insert(U.aliases, tempAlias([[^gui (on|off)$]], function()
  S.on = matches[2] == "on"; save()
  if S.on then U.show() else U.hide() end
end))
table.insert(U.aliases, tempAlias([[^gui top (\d+)$]], function()
  S.top = tonumber(matches[2]); save()
  if U.inner then U.inner:move(0, S.top) end
  cecho("\n<gold>[gui]<reset> starts " .. S.top .. "px down\n")
end))
table.insert(U.aliases, tempAlias([[^gui width (\d+)$]], function()
  S.width = math.max(180, tonumber(matches[2])); save()
  if not U.built then U.show() return end
  U.box:resize(S.width, "100%")
  if S.on then setBorderLeft(S.width) end
  U.placeParts(S.width)
  U.refresh()
  cecho("\n<gold>[gui]<reset> width " .. S.width .. "\n")
end))

if S.on then
  if U.box then U.box:hide() end
  U.built = false
  U.build()
end
