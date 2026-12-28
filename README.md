# Starlight

A Pool of Stars themed system for Lusternia, for the Mudlet client:
hunting, curing, defences, a GUI, quests, tarot making and more.
Type `STARLIGHT` in game for help, or `sthelp` for the menu.

## Building

    python3 build.py                          # Starlight.mpackage
    STARLIGHT_SCREEN=laptop python3 build.py  # Starlight-MacBook.mpackage

`helpgen.py` writes `src/help.lua` from the comment at the top of each
module, so run it after changing a module's help.

## Installing

In Mudlet: Toolbox → Package Manager → Install, and pick
`dist/Starlight.mpackage` (or `dist/Starlight-MacBook.mpackage` for a
13" screen).

## Updating

Type `starlight update` (or just `update`) in Mudlet. Starlight reads
`dist/latest.txt` here, and if it's newer, downloads and installs the
matching package. Settings are kept.

## Releasing

    python3 release.py    # builds both packages into dist/, writes latest.txt

then commit and push.
