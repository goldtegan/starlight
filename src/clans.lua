--[[
  Starlight - Clan shortcuts
  ----------------------------------------------------------------------
    tras <message>          says it on clan 1 (CLT1)   } your shortcuts,
    cel <message>           says it on clan 2 (CLT2)   } any capitals work
    coa <message>           says it on clan 3 (CLT3)   } (TRAS, Cel...)

    clanshort                 list your shortcuts   (CLANS itself still
                              goes to the game)
    clanshort add <short> <n> a new shortcut for clan number n
    clanshort remove <short>

  The numbers are the ones CLANS shows you. If you join or leave a clan
  and they shift, update the shortcut with 'clanshort add'.
--]]

starlight = starlight or {}
starlight.clans = starlight.clans or {}
local CL = starlight.clans

CL.file = getMudletHomeDir() .. "/starlight_clans.lua"
if not CL.S then
  CL.S = {}
  if io.exists(CL.file) then table.load(CL.file, CL.S) end
end
local S = CL.S
S.short = S.short or { tras = { n = 1, name = "Trasto" },
                       cel  = { n = 2, name = "Celestial Gathering" },
                       coa  = { n = 3, name = "The Coalition" } }
local function save() table.save(CL.file, S) end
local function say(msg) starlight.put("<white>[<gold>clans<white>]<reset> " .. msg) end

-- One alias per shortcut, case doesn't matter
function CL.rebuild()
  for _, id in ipairs(CL.aliases or {}) do killAlias(id) end
  CL.aliases = {}
  for short, c in pairs(S.short) do
    local n = c.n
    table.insert(CL.aliases, tempAlias("^(?i)" .. short .. " (.+)$", function()
      send("clt" .. n .. " " .. matches[2])
    end))
  end
end

function CL.list()
  say("Clan shortcuts:")
  local keys = {}
  for k in pairs(S.short) do table.insert(keys, k) end
  table.sort(keys, function(a, b) return S.short[a].n < S.short[b].n end)
  for _, k in ipairs(keys) do
    local c = S.short[k]
    cecho(string.format("   <gold>%-6s<reset> clt%d  %s\n", k, c.n, c.name or ""))
  end
end

if CL.cmd then killAlias(CL.cmd) end
CL.cmd = tempAlias([[^clanshort(?:\s+(add|remove)\s+(\w+)(?:\s+(\d+))?)?$]], function()
  local op, short, n = matches[2], matches[3] and matches[3]:lower(), tonumber(matches[4])
  if op == "add" and short and n then
    S.short[short] = { n = n }
    save(); CL.rebuild()
    say("<gold>" .. short .. "<reset> now talks on clan " .. n .. ".")
  elseif op == "remove" and short then
    S.short[short] = nil
    save(); CL.rebuild()
    say("Removed " .. short .. ".")
  elseif op then
    say("clanshort add <short> <number> | clanshort remove <short>")
  else
    CL.list()
  end
end)

CL.rebuild()
