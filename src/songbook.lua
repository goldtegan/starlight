--[[
  Starlight - Complex songs and clasped books
  ----------------------------------------------------------------------
  Every five days in a row of the bard and scholar challenges (three a
  day), you're given a complex song and a small clasped book. Handing
  them in gives you a lasting boost (health for the song, ego for the
  book).

    songbook        hand in whatever you're carrying:
                      song -> Adalgiso Batyun, behind the Vesteran World
                              Stage (west, then southwest)
                      book -> Weeky Peedia in the World Library

  You get a reminder whenever one turns up in your inventory.
--]]

starlight = starlight or {}
starlight.songbook = starlight.songbook or {}
local SB = starlight.songbook
local K = starlight.qk

local SONG, BOOK = "complex song", "clasped book"

local function track(where)
  for _ = 1, 4 do
    send("path track " .. where)
    local r = K.wait({ [[^You have reached your destination\.$]], [[^You cannot find a new path so soon\.$]],
                       [[too far|can't find a path|cannot find a path]] }, 120)
    if r == 1 then return true end
    if r == 2 then K.sleep(4) else return false end
  end
  return false
end

function SB.run()
  K.run("songbook", function()
    K.refreshInv()
    local song, book = K.find(SONG), K.find(BOOK)
    if not song and not book then K.say("No complex song or clasped book on you.") return end

    if song then
      K.say("Taking the song to Adalgiso at the World Stage.")
      if not track("worldstage") then K.say("<red>Couldn't path to the World Stage.") return end
      send("west"); send("southwest")
      send("give " .. song .. " to adalgiso")
      if K.wait({ [[one of my favourite songs|Thank you, \w+\.\.\.]] }, 10) then K.say("<green>Song delivered - health boost!") end
    end

    if book then
      K.say("Taking the book to Weeky in the World Library.")
      if not track("worldlibrary") then K.say("<red>Couldn't path to the World Library.") return end
      send("give " .. book .. " to weeky")
      if K.wait({ [[This is just what I needed]] }, 10) then K.say("<green>Book delivered - ego boost!") end
    end
  end)
end

-- A reminder when one arrives
function SB.onAdd()
  local d = gmcp.Char.Items.Add
  if not (d and d.location == "inv" and d.item) then return end
  local name = (d.item.name or ""):lower()
  if name:find(SONG, 1, true) or name:find(BOOK, 1, true) then
    cecho("\n<white:dark_violet> ✦ " .. d.item.name .. " <reset><violet> - type <white>songbook<violet> to hand it in for a boost<reset>\n")
  end
end

for _, id in ipairs(SB.handlers or {}) do killAnonymousEventHandler(id) end
if SB.alias then killAlias(SB.alias) end
SB.handlers = { registerAnonymousEventHandler("gmcp.Char.Items.Add", SB.onAdd) }
SB.alias = tempAlias([[^songbook$]], SB.run)
