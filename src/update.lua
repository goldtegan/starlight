--[[
  Starlight - Updates
  ----------------------------------------------------------------------
    starlight version     which version you have, and where updates come from
    starlight update      install the newest version from GitHub
                          (github.com/goldtegan/starlight): no Package
                          Manager, no downloading files yourself
    update                the same, for short
    starlight update from <path>   where you save new Starlight.mpackage
                          files, e.g. starlight update from
                          C:/Users/me/Downloads/Starlight.mpackage

  Something stuck or acting odd?
    starlight reset       clear the queue, stop any quest, gather, sweep or
                          walk, and forget half-done pick-ups and pool links
    starlight reload      reset, then reinstall Starlight fresh from the copy
                          Mudlet keeps (no download; settings are kept)

  Starlight checks for a new version once a day when you log in, and tells
  you if there is one. Your settings are kept when it updates.
--]]

starlight = starlight or {}
starlight.update = starlight.update or {}
local UP = starlight.update

UP.file = getMudletHomeDir() .. "/starlight_update.lua"
if not UP.S then
  UP.S = {}
  if io.exists(UP.file) then table.load(UP.file, UP.S) end
end
local S = UP.S
local function save() table.save(UP.file, S) end
-- A line of Starlight's own: on a fresh line when the cursor is on one,
-- otherwise right after the current line, with no trailing newline (so no
-- blank gap appears before the game's next line)
function starlight.put(text)
  if getCurrentLine() == "" then cecho(text .. "\n") else cecho("\n" .. text) end
end

local function say(msg) starlight.put("<white>[<gold>starlight<white>]<reset> " .. msg) end

local function parts(v)
  local t = {}
  for n in tostring(v or ""):gsub("^v", ""):gmatch("%d+") do table.insert(t, tonumber(n)) end
  return t
end
-- is version a newer than version b?
function UP.newer(a, b)
  local x, y = parts(a), parts(b)
  for i = 1, math.max(#x, #y) do
    local p, q = x[i] or 0, y[i] or 0
    if p ~= q then return p > q end
  end
  return false
end

local function repo() return starlight.REPO ~= "" and starlight.REPO or nil end

-- Reinstall from a file on this computer
function UP.fromFile()
  local path = S.localPath
  if not (path and io.exists(path)) then
    say("Tell me where you save Starlight first: <gold>starlight update from <path to Starlight.mpackage><reset>")
    return
  end
  say("Installing Starlight from " .. path .. " (your settings stay as they are)")
  tempTimer(0.5, function() installPackage(path) end)
  uninstallPackage("Starlight")
end

function UP.check(install, quiet)
  if not repo() and install and S.localPath then return UP.fromFile() end
  if not repo() then
    if not quiet then say("This copy of Starlight wasn't downloaded from GitHub, so it can't update itself.") end
    return
  end
  UP.install, UP.quiet = install, quiet
  -- 1. ask GitHub for the newest commit. Files fetched by that commit's
  --    id are always fresh (".../main/..." can be a few minutes stale).
  UP.sha = nil
  UP.shaFile = getMudletHomeDir() .. "/starlight_commit.json"
  downloadFile(UP.shaFile, "https://api.github.com/repos/" .. repo() .. "/commits/main?t=" .. os.time())
  if not quiet then say("Checking GitHub for a new version...") end
end

-- 2. dist/latest.txt holds the newest version number
function UP.fetchLatest()
  UP.apiFile = getMudletHomeDir() .. "/starlight_latest.txt"
  downloadFile(UP.apiFile, UP.raw("dist/latest.txt") .. "?t=" .. os.time())
end

function UP.raw(path)
  return "https://raw.githubusercontent.com/" .. repo() .. "/" .. (UP.sha or "main") .. "/" .. path
end

local function onDone(_, file)
  if file == UP.shaFile then
    local f = io.open(file); local text = f and f:read("*a"); if f then f:close() end
    UP.sha = text and text:match('"sha"%s*:%s*"(%x+)"')
    UP.fetchLatest()
  elseif file == UP.apiFile then
    local f = io.open(file); local text = f and f:read("*a"); if f then f:close() end
    local latest = text and text:match("(%d+%.%d+[%.%d]*)")
    S.lastCheck = os.time(); save()
    if not latest then if not UP.quiet then say("Couldn't read the latest version from GitHub.") end return end
    if not UP.newer(latest, starlight.VERSION) then
      if not UP.quiet then say("You have the newest Starlight (" .. starlight.VERSION .. ").") end
      return
    end
    if not UP.install then
      say("<gold>Starlight " .. latest .. "<reset> is out (you have " .. starlight.VERSION ..
          "). Type <gold>starlight update<reset> to install it.")
      return
    end
    UP.pkgFile = getMudletHomeDir() .. "/Starlight-update.mpackage"
    -- the MacBook build fetches the MacBook package
    local pkg = (starlight.SCREEN == "laptop") and "Starlight-MacBook.mpackage" or "Starlight.mpackage"
    say("Downloading Starlight " .. latest .. "...")
    downloadFile(UP.pkgFile, UP.raw("dist/" .. pkg) .. "?t=" .. os.time())
  elseif file == UP.pkgFile then
    UP.reset(true)
    say("Installing... (your settings stay as they are)")
    local path = UP.pkgFile
    tempTimer(0.5, function() installPackage(path) end)
    uninstallPackage("Starlight")
  end
end

local function onError(_, err, file)
  if file == UP.shaFile then UP.sha = nil; UP.fetchLatest(); return end
  if file == UP.apiFile or file == UP.pkgFile then
    say("Couldn't reach GitHub: " .. tostring(err))
  end
end

for _, id in ipairs(UP.handlers or {}) do killAnonymousEventHandler(id) end
UP.handlers = {
  registerAnonymousEventHandler("sysDownloadDone", onDone),
  registerAnonymousEventHandler("sysDownloadError", onError),
}

----------------------------------------------------------------------
-- When something's stuck: reset clears what's running and waiting;
-- reload also reinstalls Starlight from the copy Mudlet keeps.
function UP.reset(quiet)
  local cleared = {}
  local H = starlight.hunt
  if H then
    if H.q and #H.q > 0 then table.insert(cleared, #H.q .. " queued") end
    H.q, H.qBusy, H.powerWait = {}, false, nil
    if H.sweep and H.sweep.active and H.stopSweep then pcall(H.stopSweep); table.insert(cleared, "sweep") end
  end
  local K = starlight.qk
  if K and K.co then pcall(K.stop); table.insert(cleared, "quest") end
  local G = starlight.gather
  if G and G.active and G.stop then pcall(G.stop, "Stopped (reset)."); table.insert(cleared, "gather") end
  local P = starlight.planes
  if P then
    if P.phase and P.stop then pcall(P.stop, "Stopped (reset)."); table.insert(cleared, "dream circuit") end
    P.links, P.reservoir, P.linked, P.nextTarget = 0, nil, false, nil
  end
  if starlight.walk and starlight.walk.cancel then pcall(starlight.walk.cancel) end
  if agrab then agrab.pending = {} end
  if not quiet then
    say("Reset: " .. (#cleared > 0 and table.concat(cleared, ", ") or "nothing was running") ..
      ". Queue, walking and pick-ups cleared. (Bloom left as it is.)")
  end
end

function UP.reload()
  local src = getMudletHomeDir() .. "/Starlight/Starlight.xml"
  if not io.exists(src) then
    say("Can't find Mudlet's copy of Starlight to reload from. <gold>starlight reset<reset> clears what's stuck without reinstalling.")
    return
  end
  -- copy it out first: uninstalling deletes that folder
  local tmp = getMudletHomeDir() .. "/starlight_reload.xml"
  local i = io.open(src, "rb"); local data = i:read("*a"); i:close()
  local o = io.open(tmp, "wb"); o:write(data); o:close()
  UP.reset(true)
  say("Reloading Starlight " .. (starlight.VERSION or "") .. " (settings stay as they are)...")
  tempTimer(0.5, function() installPackage(tmp) end)
  uninstallPackage("Starlight")
end

if UP.resetAlias then killAlias(UP.resetAlias) end
if UP.reloadAlias then killAlias(UP.reloadAlias) end
UP.resetAlias = tempAlias([[^(?i)starlight reset$]], function() UP.reset() end)
UP.reloadAlias = tempAlias([[^(?i)starlight reload$]], function() UP.reload() end)

if UP.alias then killAlias(UP.alias) end
if UP.fromAlias then killAlias(UP.fromAlias) end
UP.fromAlias = tempAlias([[^(?i)starlight update from (.+)$]], function()
  local path = matches[2]:gsub('^"(.*)"$', "%1"):gsub("\\", "/")
  S.localPath = path; save()
  if io.exists(path) then
    say("Got it. <gold>starlight update<reset> will install from " .. path)
  else
    say("I can't find a file at " .. path .. " yet. Saved anyway; check the path when you next update.")
  end
end)
if UP.shortAlias then killAlias(UP.shortAlias) end
UP.shortAlias = tempAlias([[^(?i)update$]], function() UP.check(true, false) end)
UP.alias = tempAlias([[^(?i)starlight (update|version)$]], function()
  if matches[2]:lower() == "update" then UP.check(true, false)
  else
    say("Starlight <gold>" .. tostring(starlight.VERSION) .. "<reset>" ..
        (repo() and (" from github.com/" .. repo()) or " (built by hand)"))
  end
end)

-- once a day, quietly
if repo() and os.time() - (S.lastCheck or 0) > 20 * 3600 then
  tempTimer(15, function() UP.check(false, true) end)
end
