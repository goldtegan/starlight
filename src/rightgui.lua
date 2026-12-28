--[[
  Starlight - Right panel, timestamps and text size
  ----------------------------------------------------------------------
  The right side of the screen in Pool of Stars colours:
    MAP      your map (the same map the walking scripts use)
    CHAT     channels and tells, in tabs: All, Tells, Clans, Org, Local,
             Other. A tab you aren't looking at shows how many are new.
    VITALS   health, mana, ego, power and experience bars, in a strip
             (from level 100 the experience bar shows your essence)
             along the bottom (under the text) or on the right

    rgui vitals bottom|right   where the bars go (bottom to start)
    rgui raw              show the next chat message exactly as the game
                          sent it (to fix chat that looks wrong)

    rgui on|off           show or hide the right panel
    rgui width <px>       its width (default 560)
    rgui chatfont <n>     chat text size
    essence goal <n>      at level 100+, the experience bar shows your
                          essence; this makes it fill toward n (e.g. the
                          cost of something you're saving for)
    essence goal off | essence reset (restart the "+N this session" count)
    rgui screen laptop    sizes for a 13" laptop: narrower panels, the left
                          one higher up, text 13, chat 10
    rgui screen desktop   back to the big-screen sizes

  Text and timestamps:
    font <n>              size of the main text (e.g. font 14)
    stamps on|off         a soft violet time at the start of your prompt
    stamps long|short     14:41:44.920 or 14:41:44
    stamps prompt|every   the time on your prompt only, or on every line
    prompt laethis        ex h92[7168] m92[8510] e119[9288] p3 em100 Bd ✦
                          (eq/balance first, red - when you're off it)
    prompt pct            92%h, 92%m, 119%e, 3p, 100em Bexd- ✦
    prompt game           the game's own prompt
                          A blue star shows while your shield is up.

  Turn Mudlet's own timestamps off (the clock button at the bottom right
  of the window) so you don't get two.
--]]

starlight = starlight or {}
starlight.rgui = starlight.rgui or {}
local R = starlight.rgui

R.file = getMudletHomeDir() .. "/starlight_rgui.lua"
if not R.S then
  R.S = {}
  if io.exists(R.file) then table.load(R.file, R.S) end
end
local S = R.S
if S.on == nil then S.on = true end
if S.stamps == nil then S.stamps = true end
S.width    = S.width or 560
S.chatFont = S.chatFont or 11
S.long     = S.long or false
S.vitals   = S.vitals or "bottom"
if S.promptPct == nil then S.promptPct = true end
S.promptStyle = S.promptStyle or "laethis"   -- laethis, pct or game
S.stampMode = S.stampMode or "prompt"   -- prompt: the time on your prompt line only (like Laethis); every: every line
local function save() table.save(R.file, S) end
local function say(msg) starlight.put("<white>[<gold>gui<white>]<reset> " .. msg) end

local C = {
  bg     = "qlineargradient(x1:0, y1:0, x2:0, y2:1, stop:0 #0a0f26, stop:0.55 #0e0b22, stop:1 #140a1e)",
  head   = "#e8c766",
  line   = "#2c2350",
  text   = "#d6d8e6",
  dim    = "#8a8fa8",
  tabOn  = "qlineargradient(x1:0, y1:0, x2:0, y2:1, stop:0 #3a2a6e, stop:1 #221845)",
  tabOff = "rgba(20, 14, 38, 230)",
}
local function css(bg, extra)
  return string.format([[background-color: %s; color: %s; font-family: "Bitstream Vera Sans Mono", monospace; %s]],
    bg, C.text, extra or "")
end

----------------------------------------------------------------------
-- Chat tabs
R.tabs = { "All", "Tells", "Clans", "Org", "Local", "Other" }
R.unread = R.unread or {}
R.current = R.current or "All"

function R.tabFor(channel)
  local c = (channel or ""):lower()
  if c:find("^tell") then return "Tells" end
  if c:find("^clt") or c:find("^clan") then return "Clans" end
  if c == "ct" or c == "gt" or c == "gnt" or c == "ot" or c == "cgt" or c:find("^gts")
     or c:find("^city") or c:find("^guild") or c:find("^commune") then return "Org" end
  if c == "say" or c == "says" or c == "emote" or c == "yell" or c == "shout" then return "Local" end
  return "Other"
end

-- Lusternia's channel text has clickable-link codes in it (that's the
-- "[4zSEND HREF=..." mess in the old chat). Take them out.
function R.clean(text)
  text = text or ""
  text = text:gsub("\27%[%d*z", "")                          -- MXP mode codes
  text = text:gsub("<[^<>]*SEND[^<>]*>", "")                   -- <SEND HREF="...">  </SEND>
  -- if the brackets came through as something else, take the leftovers too
  text = text:gsub('[^%w%s%(%)%[%]]?SEND HREF="[^"]*"[^%w%s%(%)]?', "")
  text = text:gsub('[^%w%s%(%)%[%]]?/SEND[^%w%s%(%):,]?', "")
  return text
end

local function tabLabelText(name)
  local n = R.unread[name] or 0
  local col = (name == R.current) and C.head or C.dim
  local count = (n > 0 and name ~= R.current) and string.format(' <font color="%s">(%d)</font>', C.head, n) or ""
  return string.format('<center><font color="%s">%s</font>%s</center>', col, name, count)
end

function R.drawTabs()
  if not R.tabLabels then return end
  for _, name in ipairs(R.tabs) do
    local l = R.tabLabels[name]
    l:setStyleSheet(css(name == R.current and C.tabOn or C.tabOff,
      "border-bottom: 1px solid " .. C.line .. "; border-right: 1px solid " .. C.line .. ";"))
    l:echo(tabLabelText(name))
  end
end

function R.showTab(name)
  R.current = name
  R.unread[name] = 0
  for _, t in ipairs(R.tabs) do
    if t == name then R.consoles[t]:show() else R.consoles[t]:hide() end
  end
  R.drawTabs()
end

local function stamp()
  local fmt = S.long and "%H:%M:%S" or "%H:%M"
  return os.date(fmt)
end

-- Colour people's names in a chat line by their org (like the main window).
-- Works on the decho text: each known name gets its org colour, then the
-- colour that was in force before it comes back.
function R.colourNames(dtext)
  local P = starlight.people
  if not (P and P.data and P.data.people and P.colorFor) then return dtext end
  local out, last = {}, "<r>"
  for tag, piece in ("<r>" .. dtext .. "<__end>"):gmatch("(<[^<>]*>)([^<]*)") do
    if tag ~= "<__end>" then table.insert(out, tag); last = tag end
    piece = piece:gsub("%f[%a]%a%a%a+%f[%A]", function(w)
      local cap = w:sub(1, 1):upper() .. w:sub(2):lower()
      if not P.data.people[cap] then return nil end
      local rgb = color_table[P.colorFor(cap) or ""]
      if not rgb then return nil end
      return string.format("<%d,%d,%d>%s%s", rgb[1], rgb[2], rgb[3], w, last)
    end)
    table.insert(out, piece)
  end
  return table.concat(out)
end

function R.onChat()
  local d = gmcp.Comm and gmcp.Comm.Channel and gmcp.Comm.Channel.Text
  if not (d and R.consoles) then return end
  local tab = R.tabFor(d.channel)
  if R.raw then
    R.raw = false
    local shown = (d.text or ""):gsub("\27", "<ESC>")
    cecho("\n<gold>[gui raw]<reset> channel=" .. tostring(d.channel) .. "\n")
    echo(shown .. "\n")
  end
  local text = R.clean(d.text)
  local line = "<139,143,168>" .. stamp() .. " <r>" .. R.colourNames(ansi2decho(text)) .. "\n"
  for _, t in ipairs({ "All", tab }) do
    local mc = R.consoles[t]
    mc:decho(line)
    if t ~= R.current then R.unread[t] = (R.unread[t] or 0) + 1 end
  end
  R.drawTabs()
end

----------------------------------------------------------------------
-- Vitals
R.bars = { { "hp", "maxhp", "Health", "#b8324f", "#5e1029" },
           { "mp", "maxmp", "Mana",   "#4f6fd0", "#1d2654" },
           { "ego", "maxego", "Ego",  "#8f6fd0", "#3a2a6e" },
           { "pow", "maxpow", "Power","#e8c766", "#6e5a1c" },
           { "nl", nil,     "Experience", "#c9c3dc", "#3b3550" } }

-- Essence (level 100 and up): from GMCP if the game sends it, otherwise
-- from the Essence line in QSC or SCORE
function R.commas(n)
  local str = tostring(math.floor(n))
  while true do
    local k
    str, k = str:gsub("^(%d+)(%d%d%d)", "%1,%2")
    if k == 0 then return str end
  end
end
function R.essence()
  local v = gmcp.Char and gmcp.Char.Vitals or {}
  local st = gmcp.Char and gmcp.Char.Status or {}
  local g = tonumber(tostring(v.essence or st.essence or ""):gsub(",", ""), 10)
  if g then R.setEssence(g) end
  return R.ess
end
function R.setEssence(n)
  if not n then return end
  R.ess = n
  if not R.essStart then R.essStart = n end   -- where this session started
  S.lastEssence = n
end
R.ess = R.ess or S.lastEssence

function R.onVitals()
  if not R.gauges then return end
  local v = gmcp.Char and gmcp.Char.Vitals or {}
  for _, b in ipairs(R.bars) do
    local g = R.gauges[b[1]]
    local cur = tonumber(v[b[1]]) or (b[1] == "nl" and 0 or nil)
    local max = b[2] and tonumber(v[b[2]]) or 100
    if b[1] == "pow" and not max then max = 10 end
    if g and cur and max and max > 0 then
      local label
      if b[1] == "nl" then
        local st = gmcp.Char and gmcp.Char.Status or {}
        local lvl = tonumber(tostring(st.level or ""):match("%d+"))
        if lvl and lvl >= 100 then
          -- past 100 you earn essence instead
          local ess = R.essence()
          if ess then
            local gain = R.essStart and (ess - R.essStart) or 0
            label = "Essence&nbsp;&nbsp;" .. R.commas(ess) ..
              (gain > 0 and ("&nbsp;&nbsp;+" .. R.commas(gain) .. " this session") or "") ..
              (S.essGoal and string.format("&nbsp;&nbsp;(%d%% of %s)", math.floor(ess * 100 / S.essGoal), R.commas(S.essGoal)) or "")
            if S.essGoal then cur, max = math.min(ess, S.essGoal), S.essGoal else cur, max = 1, 1 end
          else
            label = "Essence&nbsp;&nbsp;(type QSC to show it)"
            cur, max = 0, 1
          end
        else
          label = string.format("%s&nbsp;&nbsp;%s%%%s", b[3], cur, lvl and (" to Lvl " .. (lvl + 1)) or "")
        end
      else
        label = string.format("%s&nbsp;&nbsp;%s/%s", b[3], cur, max)
      end
      g:setValue(math.min(cur, max), max, '<span style="color:#ece6f5">&nbsp;' .. label .. "</span>")
    end
  end
end

----------------------------------------------------------------------
-- Build
function R.build()
  local w = S.width
  setBorderRight(w)
  R.box = Geyser.Container:new({ name = "starlight.r.box", x = -w, y = 0, width = w, height = "100%" })
  local bg = Geyser.Label:new({ name = "starlight.r.bg", x = 0, y = 0, width = "100%", height = "100%" }, R.box)
  bg:setStyleSheet(css(C.bg, "border-left: 1px solid " .. C.line .. ";"))
  R.bg = bg

  local function header(name, y, text)
    local l = Geyser.Label:new({ name = "starlight.r." .. name, x = 0, y = y, width = "100%", height = 20 }, R.box)
    l:setStyleSheet(css("rgba(20, 14, 38, 230)", "border-bottom: 1px solid " .. C.line .. "; padding-left: 6px;"))
    l:echo(string.format('<font color="%s">&nbsp;✦ %s</font>', C.head, text))
    return l
  end

  -- MAP: top 45%
  header("mapHead", 0, "MAP")
  R.map = Geyser.Mapper:new({ name = "starlight.r.map", x = 2, y = 20, width = "-2px", height = "45%-20px" }, R.box)

  -- CHAT: tabs + one console per tab
  R.chatTop = "45%"
  R.chatHead = header("chatHead", "45%", "CHAT")
  R.tabLabels, R.consoles = {}, {}
  local n = #R.tabs
  for i, name in ipairs(R.tabs) do
    local l = Geyser.Label:new({ name = "starlight.r.tab." .. name,
      x = string.format("%.2f%%", (i - 1) * 100 / n), y = "45%+20px",
      width = string.format("%.2f%%", 100 / n), height = 22 }, R.box)
    l:setClickCallback(function() R.showTab(name) end)
    R.tabLabels[name] = l
    local mc = Geyser.MiniConsole:new({ name = "starlight.r.chat." .. name, x = 4, y = "45%+44px",
      width = "-4px", height = "33%", autoWrap = true, scrollBar = false, fontSize = S.chatFont }, R.box)
    mc:setColor(14, 11, 34)
    R.consoles[name] = mc
  end

  -- VITALS: on the right under the chat, or in a strip along the bottom
  local onRight = S.vitals == "right"
  if onRight then header("vitHead", "78%+46px", "VITALS") end
  R.gauges = {}
  if R.bottom then R.bottom:hide() end
  setBorderBottom(onRight and 0 or 30)
  if not onRight then
    local L = starlight.gui and starlight.gui.S
    local lw = (L and L.on and L.width) or 0
    R.bottom = Geyser.Container:new({ name = "starlight.r.bottom", x = lw, y = -30,
      width = string.format("100%%-%dpx", lw + w), height = 30 })
    local bbg = Geyser.Label:new({ name = "starlight.r.bottom.bg", x = 0, y = 0, width = "100%", height = "100%" }, R.bottom)
    bbg:setStyleSheet(css(C.bg, "border-top: 1px solid " .. C.line .. ";"))
    local tag = Geyser.Label:new({ name = "starlight.r.bottom.tag", x = 0, y = 0, width = 84, height = "100%" }, R.bottom)
    tag:setStyleSheet("background-color: rgba(0,0,0,0);")
    tag:echo(string.format('<font color="%s">&nbsp;✦ VITALS</font>', C.head))
    R.barBox = Geyser.Container:new({ name = "starlight.r.bars", x = 84, y = 0, width = "-6px", height = "100%" }, R.bottom)
  end
  local nb = #R.bars
  for i, b in ipairs(R.bars) do
    local cons
    if onRight then
      cons = { name = "starlight.r.g." .. b[1], x = 8, y = string.format("78%%+%dpx", 70 + (i - 1) * 24),
               width = "-8px", height = 20 }
    else
      cons = { name = "starlight.r.g." .. b[1], x = string.format("%.2f%%", (i - 1) * 100 / nb), y = 5,
               width = string.format("%.2f%%", 100 / nb - 0.6), height = 20 }
    end
    local g = Geyser.Gauge:new(cons, onRight and R.box or R.barBox)
    g.front:setStyleSheet(string.format([[background-color: qlineargradient(x1:0, y1:0, x2:1, y2:0,
      stop:0 %s, stop:1 %s); border-radius: 4px;]], b[5], b[4]))
    g.back:setStyleSheet([[background-color: #150f2a; border: 1px solid #2c2350; border-radius: 4px;]])
    g.text:setStyleSheet([[font-family: "Bitstream Vera Sans Mono", monospace; font-size: 9pt;]])
    R.gauges[b[1]] = g
  end
  -- chat gets the space the bars left
  if not onRight then
    for _, mc in pairs(R.consoles) do mc:resize("-4px", "55%-50px") end
  end

  -- If the map already existed (made earlier by another package), it sits
  -- underneath the panel background. Push the background to the back.
  pcall(function() R.bg:lower() end)
  pcall(lowerWindow, "starlight.r.bg")
  pcall(function() R.map:raise() end)
  R.built = true
  R.centre()
  R.showTab(R.current)
  R.onVitals()
end

-- Point the map at where you are
function R.centre()
  local id = (mmp and mmp.currentroom) or (gmcp.Room and gmcp.Room.Info and tonumber(gmcp.Room.Info.num))
  if id and roomExists and roomExists(id) then centerview(id) end
end

function R.show()
  if not R.built then R.build() else
    R.box:show(); setBorderRight(S.width)
    if R.bottom and S.vitals ~= "right" then R.bottom:show(); setBorderBottom(30) end
  end
end
function R.hide()
  if R.box then R.box:hide() end
  if R.bottom then R.bottom:hide() end
  setBorderRight(0)
  setBorderBottom(0)
end

----------------------------------------------------------------------
-- Timestamps on game lines. Long lines wrap in under the text, not under
-- the time, so the time column stays clear.
function R.indent()
  local n = (S.stamps and S.stampMode == "every") and (S.long and 13 or 9) or 0
  pcall(setWindowWrapIndent, "main", n)
end

-- The time goes in front of the line as it arrives.
-- Percentages (and a star while your shield is up) right after the prompt
local function pctCol(p)
  if p >= 75 then return "<ansi_light_green>" elseif p >= 40 then return "<yellow>" else return "<red>" end
end
-- Laethis style:  ex h92[7168] m92[8510] e119[9288] p3 em100 Bd ✦
local function rgbFor(p)
  if p >= 75 then return "<0,200,0>" elseif p >= 40 then return "<220,200,0>" else return "<220,40,40>" end
end
function R.laethisPrompt(h, m, eg, pw, em, flags)
  local v = gmcp.Char and gmcp.Char.Vitals or {}
  local function stat(letter, cur, max)
    cur = tonumber(cur); max = tonumber(max)
    if not (cur and max and max > 0) then return "<192,192,192>" .. letter .. cur end
    local p = math.floor(cur / max * 100 + 0.5)
    local col = rgbFor(p)
    return col .. letter .. p .. "<85,85,85>[" .. col .. cur .. "<85,85,85>]"
  end
  flags = flags or ""
  local eq = flags:find("e") and "<0,220,0>e" or "<220,0,0>-"
  local bal = flags:find("x") and "<0,220,0>x" or "<220,0,0>-"
  local rest = flags:gsub("[ex]", "")
  local out = eq .. bal .. " " .. stat("h", h, v.maxhp) .. " " .. stat("m", m, v.maxmp) .. " " ..
              stat("e", eg, v.maxego) .. " <128,128,128>p" .. pw
  if em then out = out .. " <128,128,128>em" .. em end
  if rest ~= "" then out = out .. " <128,128,128>" .. rest end
  local AL = starlight.alerts
  if AL and AL.shield then out = out .. " <100,149,237>✦" end
  return out .. "<r>"
end

function R.decoratePrompt(n, col)
  moveCursor(0, n)
  local cur = getCurrentLine()
  col = col or 0
  local st, en, h, m, eg, pw, em, flags =
    cur:find("(%d+)h, (%d+)m, (%d+)e, (%d+)p,? ?(%d*)e?m? ?(%w*)%-", col + 1)
  if st and st ~= col + 1 then return end
  if not st then return end
  if S.promptStyle == "laethis" then
    selectSection(st - 1, en - st + 1)
    replace("")
    moveCursor(st - 1, n)
    dinsertText(R.laethisPrompt(h, m, eg, pw, em ~= "" and em or nil, flags))
    deselect(); resetFormat()
  elseif S.promptStyle == "pct" then
    local v = gmcp.Char and gmcp.Char.Vitals or {}
    local parts = {}
    for _, t in ipairs({ { "h", "maxhp" }, { "m", "maxmp" }, { "e", "maxego" } }) do
      local s2, _, num = cur:find("(%d+)" .. t[1] .. ",", col + 1)
      local max = tonumber(v[t[2]])
      if s2 and max and max > 0 then table.insert(parts, { st = s2, len = #num, pct = math.floor(tonumber(num) / max * 100 + 0.5) }) end
    end
    table.sort(parts, function(a, b) return a.st > b.st end)
    for _, p in ipairs(parts) do
      selectSection(p.st - 1, p.len)
      replace("")
      moveCursor(p.st - 1, n)
      dinsertText(rgbFor(p.pct) .. p.pct .. "%<r>")
    end
    deselect(); resetFormat()
    local AL = starlight.alerts
    if AL and AL.shield then
      local _, e = getCurrentLine():find("%-", col + 1)
      if e then moveCursor(e, n); dinsertText(" <100,149,237>✦<r>") end
    end
  end
  moveCursorEnd()
end

-- The line this trigger is for. Usually that's the cursor's line, but if
-- a script printed something while the line was being handled (a queued
-- command, a message), the cursor has moved on, so look back for it.
-- Returns the line number and where on it the game's text starts (a
-- message with no line break, like Bloom's "Bashing active!", can sit in
-- front of it).
function R.thisLine()
  local n = getLineNumber()
  local key = line:sub(1, 16)
  moveCursor(0, n)
  if getCurrentLine():sub(1, #key) == key then return n, 0 end
  local last = getLineCount()
  for i = last, math.max(0, last - 8), -1 do
    moveCursor(0, i)
    local cur = getCurrentLine()
    if cur:sub(1, #key) == key then return i, 0 end
    if key ~= "" then
      local at = cur:find(key, 1, true)
      if at then return i, at - 1 end
    end
  end
  return nil
end

function R.onLine()
  local isPrompt = line:find("^%d+h, %d+m, %d+e, %d+p")
  local stamp = S.stamps and (S.stampMode == "every" or isPrompt)
  if not (isPrompt or stamp) then return end
  local n, col = R.thisLine()
  if not n then moveCursorEnd(); return end
  if isPrompt then R.decoratePrompt(n, col) end
  if stamp then
    local ts = os.date("%H:%M:%S")
    if S.long then ts = ts .. string.format(".%03d", math.floor((getEpoch() % 1) * 1000)) end
    moveCursor(col, n)
    setFgColor(107, 90, 154)
    insertText(ts .. " ")
    resetFormat()
  end
  moveCursorEnd()
end

-- Bloom's pink target highlight finds the word in the original line, so
-- with a time in front it landed 9 letters early. Give it a version that
-- looks at the line as it is now.
function R.fixBloomHighlight()
  local X = bl and bl.x
  if not (X and X.setHighlight) or X.starlightFixed then return end
  X.starlightFixed = true
  function X.setHighlight(word)
    if word == X.hlWord then return end
    if X.hlTrigger then killTrigger(X.hlTrigger); X.hlTrigger = nil end
    X.hlWord = word
    if not word then return end
    X.hlTrigger = tempRegexTrigger("(?i)\\b" .. word .. "\\b", function()
      local text, pos, want = getCurrentLine():lower(), 1, word:lower()
      while true do
        local s, e = text:find(want, pos, true)
        if not s then break end
        selectSection(s - 1, e - s + 1)
        fg(X.pink)
        setBold(true)
        pos = e + 1
      end
      deselect()
      resetFormat()
    end)
  end
  local w = X.hlWord
  X.hlWord = nil
  if X.hlTrigger then killTrigger(X.hlTrigger); X.hlTrigger = nil end
  X.setHighlight(w)
end
R.fixBloomHighlight()
tempTimer(3, R.fixBloomHighlight)      -- in case Bloom loads after Starlight

----------------------------------------------------------------------
-- Register (safe to reload)
for _, id in ipairs(R.handlers or {}) do killAnonymousEventHandler(id) end
for _, id in ipairs(R.aliases or {}) do killAlias(id) end
if R.trig then killTrigger(R.trig) end
R.handlers, R.aliases = {}, {}
local function on(e, fn) table.insert(R.handlers, registerAnonymousEventHandler(e, fn)) end
local function alias(p, fn) table.insert(R.aliases, tempAlias(p, fn)) end

on("gmcp.Comm.Channel.Text", function() R.onChat() end)
on("gmcp.Char.Vitals", function() R.onVitals() end)
on("gmcp.Room.Info", function() tempTimer(0.1, R.centre) end)
-- Ask the game to send channel messages. This has to happen after you
-- connect, so do it on every connection and login (and now, in case
-- you're already connected).
function R.askForChat() pcall(sendGMCP, [[Core.Supports.Add ["Comm.Channel 1"] ]]) end
on("sysConnectionEvent", function() tempTimer(2, R.askForChat) end)
on("gmcp.Char.Name", function() R.askForChat() end)
R.askForChat()

R.trig = tempRegexTrigger("^", function() R.onLine() end)
if R.essTrig then killTrigger(R.essTrig) end
R.essTrig = tempRegexTrigger([[Essence\s*:\s*([\d,]+)]], function()
  R.setEssence(tonumber((matches[2]:gsub(",", ""))))
  save()
  R.onVitals()
end)

alias([[^essence goal (\d[\d,]*)$]], function()
  S.essGoal = tonumber((matches[2]:gsub(",", ""))); save(); R.onVitals()
  cecho("\n<gold>[starlight]<reset> Essence bar fills toward " .. R.commas(S.essGoal) .. ".\n")
end)
alias([[^essence goal off$]], function()
  S.essGoal = nil; save(); R.onVitals()
  cecho("\n<gold>[starlight]<reset> Essence bar: no goal.\n")
end)
alias([[^essence reset$]], function()
  R.essStart = R.ess; R.onVitals()
  cecho("\n<gold>[starlight]<reset> Essence gain counter reset.\n")
end)

alias([[^rgui (on|off)$]], function()
  S.on = matches[2] == "on"; save()
  if S.on then R.show() else R.hide() end
end)
alias([[^rgui width (\d+)$]], function()
  S.width = math.max(300, tonumber(matches[2])); save()
  if R.built then
    R.box:move(-S.width, 0); R.box:resize(S.width, "100%")
    if S.on then setBorderRight(S.width) end
  end
  say("right panel width " .. S.width)
end)
alias([[^rgui vitals (bottom|right)$]], function()
  S.vitals = matches[2]; save()
  if R.box then R.box:hide() end
  if R.bottom then R.bottom:hide() end
  R.built = false
  if S.on then R.build() end
  say("vitals on the " .. S.vitals)
end)
alias([[^rgui raw$]], function() R.raw = true; say("The next chat message will be shown as the game sent it.") end)
alias([[^rgui chatfont (\d+)$]], function()
  S.chatFont = tonumber(matches[2]); save()
  for _, mc in pairs(R.consoles or {}) do mc:setFontSize(S.chatFont) end
  say("chat text size " .. S.chatFont)
end)
alias([[^font (\d+)$]], function()
  S.font = tonumber(matches[2]); save()
  setFontSize("main", S.font)
  say("text size " .. S.font)
end)
alias([[^prompt (laethis|pct|game)$]], function()
  S.promptStyle = matches[2]; save()
  say("prompt style: " .. ({ laethis = "ex h92[7168] m92[8510]...", pct = "92%h, 92%m, ...",
                               game = "the game's own" })[S.promptStyle])
end)
alias([[^stamps (on|off|long|short|prompt|every)$]], function()
  local m = matches[2]
  if m == "on" or m == "off" then S.stamps = (m == "on")
  elseif m == "prompt" or m == "every" then S.stampMode = m
  else S.long = (m == "long") end
  save()
  R.indent()
  say("timestamps " .. (S.stamps and "on" or "off") .. ", " .. (S.long and "long" or "short") ..
      ", " .. (S.stampMode == "every" and "on every line" or "on your prompt"))
end)

-- Screen presets (both panels, text sizes)
R.SCREENS = {
  laptop  = { left = 210, top = 40,  right = 400, chat = 10, font = 13 },
  desktop = { left = 250, top = 160, right = 560, chat = 11, font = 14 },
}
function R.applyScreen(name, quiet)
  local p = R.SCREENS[name]
  if not p then return end
  S.screen, S.width, S.chatFont, S.font = name, p.right, p.chat, p.font
  save()
  setFontSize("main", S.font)
  local U = starlight.gui
  if U and U.S then
    U.S.width, U.S.top = p.left, p.top
    table.save(U.file, U.S)
    if U.S.on then
      if U.box then U.box:hide() end
      U.built = false
      U.build()
    end
  end
  if S.on then
    if R.box then R.box:hide() end
    if R.bottom then R.bottom:hide() end
    R.built = false
    R.build()
  end
  if not quiet then
    say(string.format("%s sizes: left panel %d, right panel %d, text %d, chat %d. Fine-tune with gui width, gui top, rgui width, font and rgui chatfont.",
      name, p.left, p.right, p.font, p.chat))
  end
end
alias([[^rgui screen (laptop|desktop)$]], function() R.applyScreen(matches[2]) end)

if S.font then setFontSize("main", S.font) end
R.indent()
if S.on then
  if R.box then R.box:hide() end
  R.built = false
  R.build()
end

-- This build was made for a particular screen: use its sizes the first time
if starlight.SCREEN and S.screenBuild ~= starlight.SCREEN then
  S.screenBuild = starlight.SCREEN; save()
  tempTimer(0.5, function() R.applyScreen(starlight.SCREEN) end)
end
