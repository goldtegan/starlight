#!/usr/bin/env python3
"""Build Starlight.mpackage from the files in src/ (in the order listed)."""
import html, os, sys, zipfile, datetime, subprocess
subprocess.run([sys.executable, "helpgen.py"], check=True)
NAME = "Starlight"
# On GitHub the version comes from the release tag (v0.71 -> 0.71)
VERSION = os.environ.get("STARLIGHT_VERSION", "1.79").lstrip("v")
SCREEN = os.environ.get("STARLIGHT_SCREEN", "")   # laptop: a build for a 13" screen
OUT = NAME + ("-MacBook" if SCREEN == "laptop" else "")
REPO = os.environ.get("GITHUB_REPOSITORY", os.environ.get("STARLIGHT_REPO", "goldtegan/starlight"))
MODULES = [("Updates", "src/update.lua"), ("Curing profiles", "src/curing.lua"), ("Defences", "src/defences.lua"), ("Afflictions", "src/afflictions.lua"), ("Hunt", "src/hunt.lua"), ("Fight back", "src/aggro.lua"), ("Walk", "src/walk.lua"), ("Gather", "src/gather.lua"), ("Planes", "src/planes.lua"), ("Globe run", "src/globe.lua"), ("Grab", "src/grab.lua"), ("Targets", "src/targets.lua"), ("Quest kit", "src/questkit.lua"), ("Verasavir", "src/verasavir.lua"), ("Telescope", "src/telescope.lua"), ("Rings", "src/rings.lua"), ("Songs and books", "src/songbook.lua"), ("People", "src/people.lua"), ("Clans", "src/clans.lua"), ("Portal alerts", "src/alerts.lua"), ("Shopping", "src/shop.lua"), ("Tarot", "src/tarot.lua"), ("Beast", "src/beast.lua"), ("Mount", "src/mount.lua"), ("Loop", "src/loop.lua"), ("Shortcuts", "src/shortcuts.lua"), ("GUI", "src/gui.lua"), ("Right panel", "src/rightgui.lua"), ("Help", "src/help.lua")]

version_lua = f'starlight = starlight or {{}}\nstarlight.VERSION = "{VERSION}"\nstarlight.REPO = "{REPO}"\n' + (f'starlight.SCREEN = "{SCREEN}"\n' if SCREEN else "")
scripts = f'''      <Script isActive="yes" isFolder="no">
        <name>Version</name>
        <packageName></packageName>
        <script>{html.escape(version_lua, quote=False)}</script>
        <eventHandlerList />
      </Script>
''' + "".join(f'''      <Script isActive="yes" isFolder="no">
        <name>{title}</name>
        <packageName></packageName>
        <script>{html.escape(open(path).read(), quote=False)}</script>
        <eventHandlerList />
      </Script>
''' for title, path in MODULES)
xml = f'''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE MudletPackage>
<MudletPackage version="1.001">
  <ScriptPackage>
    <ScriptGroup isActive="yes" isFolder="yes">
      <name>{NAME}</name>
      <packageName>{NAME}</packageName>
      <script></script>
      <eventHandlerList />
{scripts}    </ScriptGroup>
  </ScriptPackage>
</MudletPackage>
'''
AUTHOR = os.environ.get("STARLIGHT_AUTHOR", "Starlight")
cfg = f'''mpackage = [[{NAME}]]
author = [[{AUTHOR}]]
title = [[Starlight]]
description = [[A Pool of Stars themed system for Lusternia: hunting, curing, GUI and quests. Type STARLIGHT for help.]]
version = [[{VERSION}]]
created = [[{datetime.date.today().isoformat()}]]
'''
with zipfile.ZipFile(f"{OUT}.mpackage", "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr("config.lua", cfg)
    z.writestr(f"{NAME}.xml", xml)
print("built", OUT, VERSION, REPO or "(no repo)")
