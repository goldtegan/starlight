-- Starlight help (made by helpgen.py from each part's notes)
starlight = starlight or {}
starlight.help = starlight.help or {}
local SH = starlight.help
SH.topics, SH.order, SH.words = {}, {}, {}
SH.topics["cure"] = { title = [==[Curing profiles]==], text = [==[  Lusternia cures for you on the server (AUTOCURING). This script sets
  the order it cures things in, as named profiles you can switch with
  one command.

    cure                 show the current profile and the list
    cure <name>          switch to a profile (e.g. cure bash)
    cure show <name>     show what a profile sets, without switching
    cure check           ask the game to show your current queues

  A profile can also change AUTOCURING SET values under "settings".

  Each queue is a list of afflictions, most important first. Always end
  with "aff" so anything not named still gets cured. A queue left out of
  a profile is not touched.

  To add a profile, copy the "bash" block, rename it and change the lists.]==] }
table.insert(SH.order, "cure")
SH.words["cure"] = "cure"
SH.words["curing"] = "cure"
SH.words["curatives"] = "cure"
SH.words["autocuring"] = "cure"
SH.topics["defs"] = { title = [==[Defence profiles]==], text = [==[  Lusternia raises defences for you on the server (AUTODEF). This script
  writes your AUTODEF profiles from the list below, so they can be set up
  again with one command (new character, a friend, a reset).

    defset scan           read DEFS LIST so Starlight knows which
                          defences you have and can raise
    defset plan           the profiles everyone should have, what goes
                          in each and why (start here)
    defset guide          how AutoDef works, step by step
    defset threats        what counters what (aeon -> quicksilver...)
    defset why <word>     why a defence is in, or how to stop a threat
    defset vs <threat|group> [more...]
                          make a PvP profile for that fight and switch
    defset group <name> = <threat>, <threat>
                          remember what a group or pathway hits with
    defset learn <threat> <defence> [why]
                          teach Starlight a new counter
    defset add <profile> <defence> keepup|defup|off
                          change a profile (here and in the game)
    defset                show Starlight's defence profiles
    defset setup          send every profile to the game
    defset <name>         switch to that profile and DEFUP
    defset show <name>    ask the game to show that profile
    defset link on|off    switch defences along with curing
                          (cure bash -> hunting, cure default -> default)
    defset rechant        what gets raised again when it fades: Fortuna
                          once you're not bashing; black tea straight
                          away, even mid-fight (it guards against blackout)
    defset rechant on|off

  KEEPUP re-raises a defence whenever it fades or is stripped (keepup only
  works while autocuring is on). DEFUP raises it once. Defences that cost
  power are DEFUP so a fight can't drain your power without you knowing.

  Profiles can include another profile, so "hunting" gets everything in
  your "default" profile plus the ones listed. Starlight never clears your
  default profile, it only adds to it.

  The game's names for defences aren't always the skill's name. If the
  game says it doesn't know one, look it up with DEFS LIST ALL <word> and
  fix the name below.]==] }
table.insert(SH.order, "defs")
SH.words["defs"] = "defs"
SH.words["defences"] = "defs"
SH.words["defenses"] = "defs"
SH.words["defset"] = "defs"
SH.words["defup"] = "defs"
SH.topics["affs"] = { title = [==[Afflictions]==], text = [==[  Lusternia tells Mudlet about every affliction you gain and lose
  (GMCP). This shows them to you, coloured by what cures them, warns
  about the dangerous ones and about running low on curatives.

    affsum on|off            the "[[ You have: ... ]]" line after changes
    affalert                 list the afflictions that get a big warning
    affalert add <aff>       | affalert remove <aff>
    stock                    your curatives in the rift
    stock warn <n>           warn when a curative drops below n (20)

  Colours: slush (mental) purple, dust (internal) yellow, steam
  (spiritual) cyan, ice (physical) blue, writhe orange, timed grey.]==] }
table.insert(SH.order, "affs")
SH.words["affs"] = "affs"
SH.words["afflictions"] = "affs"
SH.words["stock"] = "affs"
SH.words["affalert"] = "affs"
SH.topics["hunt"] = { title = [==[Hunt]==], text = [==[  Laethis-style hunting on top of Bloom. Bloom still picks the attack
  (your cat and Symbol Strike), knows the monsters you added with
  BLOOM ADD, and tracks balance. Starlight adds:

    hunt                     fight everything here (toggles BLOOM ON/OFF)
    bash                     sweep this whole area, fighting as you go;
                             again to stop
    bash report              the last sweep: rooms, time, kills, gold

    huntgroup add <name>     a player who won't stop the hunt (your group)
    huntgroup remove <name>  | huntgroup clear | huntgroup
    huntignoreroom here      never hunt or walk to this room
    huntignoreroom add <n>   the same for room number n, from anywhere
    huntignoreroom remove [n]  put it back (this room, or room n)
    huntignoreroom           list them | huntignoreroom clear
    huntmax <n>              only start a room with n monsters or fewer
    huntstrength <n>         only start where the monsters' ratings add up
                             to n or less (0 = no limit). A rating is 1-20:
                             roughly how many of your attacks one takes to
                             kill, so 20 is godlike. Learned from your kills.
    huntrating               the ratings Starlight has learned so far
    catalogue                CONSIDER each new kind of monster here, so it
                             can be rated before you've fought it
    hunt force               start here anyway
    huntwhy                  Bloom not attacking? what it makes of
                             everything in the room
    huntprio                 this area's monsters and their priority
    huntprio <name> <n>      set a priority (higher is attacked first)
    huntfirst <name>         attack this one first in this area
    huntignore <name>        don't attack it | huntunignore <name>
    huntremove <name>        delete it from Bloom's list
                             (<name> can be part of a name: "sentinel")
    huntfar <n>              skip rooms whose path leaves the area for
                             n rooms or more (default 10)

    progress                 kills, gold and level per hour
    progress reset

    qin <command>            do it the moment you next have balance and
                             equilibrium (before Bloom's next attack)
    qshow                    what's waiting | qin clear  empty it
    n, s, w, sw, up, enter.. while fighting, a direction waits for your
                             balance and equilibrium, then goes before
                             Bloom's next attack
    hunt moves on|off        turn that off or on
    hunt chase add|remove <word>  follow monsters with this word when they
                             wander or run off (starts with: cow)

    gtfo                     get out now: stops hunting and steps back the
                             way you came (or the way you say: gtfo sw)
    gtfo at <percent>        flee by itself below this much health (30)
    gtfo on|off | gtfo status

    hunt deltas on|off       (+123h -45m) after your prompt
    hunt lines on|off        BALANCE / EQUILIBRIUM READY dividers
    hunt damage sum|all|hide|panel  with CONFIG DENIZENDAMAGE ON: hide the
                             damage lines and show one short total per
                             attack on your prompt (sum), on the left
                             panel only (panel), show them all, or hide
    hunt forget <name>|all   forget a monster's learned health (e.g. if it
                             was learned wrong)
    hunt health on|off       a monster's estimated health in your prompt.
                             With CONFIG DENIZENDAMAGE ON it learns each
                             monster's real health from your damage;
                             otherwise it counts how many attacks each
                             kind takes to kill.

  Needs Bloom (and the Bloom extras) and the Mudlet mapper.]==] }
table.insert(SH.order, "hunt")
SH.words["hunt"] = "hunt"
SH.words["hunting"] = "hunt"
SH.words["bash"] = "hunt"
SH.words["bashing"] = "hunt"
SH.words["queue"] = "hunt"
SH.words["qin"] = "hunt"
SH.words["gtfo"] = "hunt"
SH.topics["targets"] = { title = [==[Targets (by word)]==], text = [==[  Add monsters by a word instead of one exact name at a time.

    hunt add <word>          every monster whose name has this word is a
                             target: "hunt add krokani" covers the krokani
                             elder, the guard, and any krokani you meet
                             later (they're added to Bloom by themselves)
    hunt add <word> <n>      the same, with priority n (higher goes first)
    hunt words               your words, and the names each has added
    hunt drop <word>         stop adding new ones for that word (the ones
                             already added stay - huntremove <name> for those)

    hunt compare             who Bloom is about to attack, and who
                             Starlight would pick - they should agree
    hunt import              copy Bloom's monster and influence lists
                             into Starlight (done by itself the first
                             time, and before every hunt compare)

  This is the first step of Starlight doing its own bashing: for now
  Bloom still does the attacking, and Starlight's own choice is only shown
  by hunt compare so the two can be checked against each other.]==] }
table.insert(SH.order, "targets")
SH.words["targets"] = "targets"
SH.words["target"] = "targets"
SH.words["words"] = "targets"
SH.words["hunt add"] = "targets"
SH.words["compare"] = "targets"
SH.topics["fightback"] = { title = [==[Fight back]==], text = [==[  Bloom only attacks monsters you've added. When a monster that isn't on
  Bloom's list attacks you first (a line from it that mentions you, then
  your health drops), Starlight adds it to Bloom so Bloom hits back.
  Only while Bloom is on.

  It never adds creatures on your grab catch list (like the firefly
  squid), or anything on the "never" list.

    fightback              show settings
    fightback on|off
    fightback never <word> never add monsters with this word
    fightback allow <word> take a word off the never list]==] }
table.insert(SH.order, "fightback")
SH.words["fightback"] = "fightback"
SH.words["aggro"] = "fightback"
SH.words["aggressive"] = "fightback"
SH.topics["gather"] = { title = [==[Gather (pilgrims, artists, scholars and bards)]==], text = [==[    gather            start (or stop) the run. It walks the roads and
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
  along it. Keep your serene pearl ring on for the Sea of Despair.]==] }
table.insert(SH.order, "gather")
SH.words["gather"] = "gather"
SH.words["pilgrims"] = "gather"
SH.words["pilgrim"] = "gather"
SH.words["bards"] = "gather"
SH.words["scholars"] = "gather"
SH.words["artists"] = "gather"
SH.topics["planes"] = { title = [==[Planes]==], text = [==[    trc / tre / tret / trp / tra
                             TRANSVERSE COSMIC / ELEMENTAL / ETHEREAL /
                             PRIME / ASTRAL (astral: from a cosmic nexus)
    tel                      TELEPORT NEXUS
    tel <name>               TELEPORT <name>
    teln                     TELEPORT NEXUS

    bash (on the elemental plane, from the Source of the Mystic River)
                             the dream circuit: down the Mystic River and
                             the falls, clear the Lake of Dreams, take the
                             whirlpool to the Great Starry Sea, clear the
                             starsuckers, then the whirlpool back to the
                             Source, where it stops. 'bash' again stops it.
                             (also: ebash)

  Light essence is yours to keep: Starlight never puts it in the pool
  by itself.
    essence pool [n]         put n (or all) of your light essence into the
                             Pool of Stars, one after another

  Pool of Stars links: each "You channel energy from your link" is
  counted on the line (link 7/20), and at the limit UNLINK POOL is sent
  for you. Below 15% power the pool feeds you dross instead: those links
  are just numbered, and the pool cuts you off itself at 15%.
    lp <n>                   LINK POOL, then unlink after n links
                             (lp alone: your usual limit)
    links                    how many so far
    links max <n>            the limit (default 20)
    links cmd <command>      send something else at the limit (default:
                             unlink pool) | links cmd off  (alert only)
    links reset              start the count again]==] }
table.insert(SH.order, "planes")
SH.words["planes"] = "planes"
SH.words["dream"] = "planes"
SH.words["travel"] = "planes"
SH.words["tel"] = "planes"
SH.words["teleport"] = "planes"
SH.words["astral"] = "planes"
SH.words["ethereal"] = "planes"
SH.topics["globe"] = { title = [==[Globe Run - sand, globes and supplicants for New Celest]==], text = [==[    startglobe [dir]         run the whole thing (dir: n ne se sw nw)
    startglobe [dir] <part>  start partway: sand, jethri, fill, give, deliver, trash
    stopglobe                stop right away
    globe                    show progress

  Finding supplicants: it explores every street room in New Celest,
  starting outside the cathedral, and learns the layout as it goes.
    globe record / globe record stop   use your own route instead
    globe route clear                  go back to exploring every room

  Directions: n Elohora, ne Methrenton, se Shakiniel, sw Japhiel, nw Raziela.
  It stops on anything unexpected, so stay at the keyboard while it runs.]==] }
table.insert(SH.order, "globe")
SH.words["globe"] = "globe"
SH.words["globes"] = "globe"
SH.words["sand"] = "globe"
SH.topics["grab"] = { title = [==[AutoGrab - pick things up automatically when they're in your room]==], text = [==[    grab                  turn it on or off
    grab add <word>       pick up anything with this word in its name
    grab del <word>       stop picking it up
    grab list             show your words and whether it's on
    grab catch add <word> creatures you can pick up (e.g. firefly squid)
    grab catch del <word>
    grab follow           follow a creature on the catch list when it
                          leaves the room, and grab it there (on/off)

  Starts with: trash, hay.  Handles piles too ("There are 2 bits of
  light essence here.") and picks up every one, plus fresh drops
  ("...coalesce into a bit of light essence.").  It only picks up items lying in the room,
  never monsters or people, and retries when something slips out of
  your hands ("With a sickeningly wet feeling...").]==] }
table.insert(SH.order, "grab")
SH.words["grab"] = "grab"
SH.words["autograb"] = "grab"
SH.words["catch"] = "grab"
SH.words["squid"] = "grab"
SH.topics["verasavir"] = { title = [==[Vanquish the Verasavir Ghosts]==], text = [==[    vv                   do the whole quest (you need a cow corpse first)
    vv <step>            start from a step: hunt, rynak, guardian, crystal,
                         jar, bag, finish
    vv check             what you're carrying and what's still missing
    vv stop              stop (stops Bloom too)

  1. hunt      Bloom walks every room in the valley (nothing skipped),
               then again if anything's still missing: 20 ghostly
               wolves, a grey wolf, a red fox and a large python
  2. rynak     greet Rynak, take the quest, then GIVE WOLF TO RYNAK until
               he says twenty (the grey and black fiend wolves he hands
               back are just ignored)
  3. guardian  kill the bestial guardian at the impasse (fills the crystal)
  4. crystal   give Rynak the RED crystal (never your heating crystal),
               say yes to helping further, take the jar
  5. jar       fox-hunter: jar, grey wolf, then fox -> jar of blood
  6. bag       leather-worker at the firepit: cow; then find him (firepit
               or his hut), wait until the bag is ready ("I await a python as
               payment"), and only then the python -> leather bag (picks up where it left
               off if the cow's already handed over)
  7. finish    Rynak: jar and bag, finish the ritual, then push the tree
               and put the package in the hole

  Bloom needs these monsters added (BLOOM ADD): ghostly wolf, grey wolf,
  black fiend wolf, red fox, large python and bestial guardian.]==] }
table.insert(SH.order, "verasavir")
SH.words["verasavir"] = "verasavir"
SH.words["vera"] = "verasavir"
SH.words["ghosts"] = "verasavir"
SH.words["vv"] = "verasavir"
SH.topics["telescope"] = { title = [==[Silverfur Family Telescope (the sextant quest)]==], text = [==[  Your sextant plays "warmer, colder". Starlight colours each reading,
  cold to hot, and when it locks it works out the answer for Ojyu.

    sxa <number>          set A from the chalkboard (do this first)
    sx                    where you are: A, the last reading, the answer
    sx reset              start a fresh run (forget A and B)

  The readings:
    no gears lock                wrong area
    a single gear to lock        right area, still far   (cold)
    two gears to lock            getting close           (warmer)
    the last gear refuses        one room away           (hot)
    the bubbled glass stops      locked: the display shows B
  Daytime ("blind yourself in the direct sun"): wait for night.
  Cloud cover: Ojyu redirects you, so read the chalkboard again for the
  new A.

  The answer is C = the square root of (A x A + B x B), rounded:
  say that number to Ojyu.]==] }
table.insert(SH.order, "telescope")
SH.words["telescope"] = "telescope"
SH.words["sextant"] = "telescope"
SH.words["silverfur"] = "telescope"
SH.words["ojyu"] = "telescope"
SH.words["sx"] = "telescope"
SH.words["sxa"] = "telescope"
SH.topics["rings"] = { title = [==[Rings (enchanted jewellery for your defences)]==], text = [==[    rings               probe every ring you're wearing and show a table:
                        its enchantment, charges left, and months until it
                        crumbles. Empty ones and ones about to decay are
                        flagged.
    rings recharge      in a shop that sells energy cubes: picks the cube
                        with the most stock and recharges every ring that
                        isn't full (about 3 gold a charge)
    rings warn <n>      flag rings with n months or less left (default 3)
    II RING             (the game's own list) now shows each ring's
                        enchantment and charges at the end of its line
    rings cube <id>     your own energy cube (once you have one): rings are
                        then topped up from it by themselves when low
    rings cube off      stop doing that

  Every time a ring is rubbed it counts down; at 2 charges left you get a
  warning. If DEFUP skips enchantments, those rings are flagged empty.

  Your DEFUP rubs these rings, so an empty ring means a missing defence.]==] }
table.insert(SH.order, "rings")
SH.words["rings"] = "rings"
SH.words["ring"] = "rings"
SH.words["enchantments"] = "rings"
SH.words["cube"] = "rings"
SH.topics["songbook"] = { title = [==[Complex songs and clasped books]==], text = [==[  Every five days in a row of the bard and scholar challenges (three a
  day), you're given a complex song and a small clasped book. Handing
  them in gives you a lasting boost (health for the song, ego for the
  book).

    songbook        hand in whatever you're carrying:
                      song -> Adalgiso Batyun, behind the Vesteran World
                              Stage (west, then southwest)
                      book -> Weeky Peedia in the World Library

  You get a reminder whenever one turns up in your inventory.]==] }
table.insert(SH.order, "songbook")
SH.words["songbook"] = "songbook"
SH.words["songs"] = "songbook"
SH.words["books"] = "songbook"
SH.words["song"] = "songbook"
SH.words["book"] = "songbook"
SH.topics["people"] = { title = [==[People (names coloured by organization)]==], text = [==[    ppl                     help
    ppl scan                look up everyone online you don't know yet
    ppl look <name>         look up one person (refreshes them too)
    ppl add <name> <org>    set someone by hand (cel, mag, hal, gau, ser, glom, rogue)
    ppl del <name>          forget someone
    ppl list [org]          everyone you know, grouped by org
    ppl color <org> <color> change an org's colour (a Mudlet colour name)

  Anyone you meet (in your room) who you don't know yet is looked up by
  themselves, quietly, through the Lusternia character API. Their name is
  then coloured everywhere it appears, and in the Starlight panel.]==] }
table.insert(SH.order, "people")
SH.words["people"] = "people"
SH.words["ppl"] = "people"
SH.words["colors"] = "people"
SH.words["colours"] = "people"
SH.words["names"] = "people"
SH.words["orgs"] = "people"
SH.topics["clans"] = { title = [==[Clan shortcuts]==], text = [==[    tras <message>          says it on clan 1 (CLT1)   } your shortcuts,
    cel <message>           says it on clan 2 (CLT2)   } any capitals work
    coa <message>           says it on clan 3 (CLT3)   } (TRAS, Cel...)

    clanshort                 list your shortcuts   (CLANS itself still
                              goes to the game)
    clanshort add <short> <n> a new shortcut for clan number n
    clanshort remove <short>

  The numbers are the ones CLANS shows you. If you join or leave a clan
  and they shift, update the shortcut with 'clanshort add'.]==] }
table.insert(SH.order, "clans")
SH.words["clans"] = "clans"
SH.words["clan"] = "clans"
SH.words["channels"] = "clans"
SH.words["tras"] = "clans"
SH.words["cel"] = "clans"
SH.words["coa"] = "clans"
SH.topics["alerts"] = { title = [==[Portal alerts and teleport colours]==], text = [==[  Someone opening a portal into your room:
    "A piercing shriek ... a shimmering portal appears."  -> big warning
    "A shimmering portal glows brightly as X emerges"     -> who came through
    "A shimmering portal collapses on itself..."          -> portal closed

  Your shield (EVOKE PENTAGRAM, shortcut: ts) coming down gets a big
  SHIELD DOWN warning.

  Your critical hits glow, brighter the bigger they are.
  Levelling up fades through starry colours, with your new level and
  title in bright gold.
  A monster or player putting up a shield gets an orange SHIELDED tag.
  Someone teleporting to you (INCOMING, then who ARRIVED), your teleport
  being stopped, timeslip going off (ATTACKED), and someone looking
  upon you from afar (WATCHED, name in their city colour) get warnings too.
  Your divine spark flaring back lights up, with a big CAN NOW PHOENIX.
  Your own teleport and ascending messages fade gold -> white -> purple.

  Your own teleport ("You tug upon the aether strands...") fades through
  violet, silver and gold, with where you're going in gold.

    alerts                 show what's on
    alerts portals on|off
    alerts teleport on|off]==] }
table.insert(SH.order, "alerts")
SH.words["alerts"] = "alerts"
SH.words["portals"] = "alerts"
SH.words["portal"] = "alerts"
SH.words["shield"] = "alerts"
SH.topics["tarot"] = { title = [==[Tarot]==], text = [==[  Every card you know, ready to fling. Cards you throw at someone go in
  your input line with your target filled in; cards you fling at the
  ground (Fool, Warrior, Enigma...) can be clicked to send straight away.

    tarot                 all your cards, what they do, and their cost
    tarot <card>          the game's own page for it (AB TAROT <card>)
    tarot combo           a simple order for a tarot fight

  Making cards, start to finish:
    tarot 100 hermit      plan it: reads your DECKLIST first, uses the
                          blankcards you have, then wood for the rest,
                          herbs and palettes, then [go]
    tarot go              do the plan: OUTD your blanks, OUTR wood, mix
                          only the tints your rift is short of, OUTR one
                          of each tint per palette, prepare palettes,
                          PAPERCRAFT CARDS,
                          inscribe every card, IND them into your deck,
                          then INR EVERYTHING to put leftovers back
    tarot stop            stop part way
    tarot set palette <n> applications one palette paints (15)
    tarot set tints buy   you buy your tints: never mix, just say if
                          your rift is short
    tarot set tints make  mix whatever your rift is short of (default)
  Each card takes "applications" of paint (AB TAROT shows them: hermit 1,
  aeon 2, world 10). A palette holds 15, so Starlight inscribes a
  palette's worth at a time (INSCRIBE 15 CARD WITH HERMIT, INSCRIBE 7
  CARD WITH AEON...) and works out how many palettes you need.

  One step at a time:
    tarot make            the steps, and what you're short of
    tarot cards <n>       PAPERCRAFT CARDS n times (1 wood = 20 blank cards)
    tarot paint <n>       mix one of each tincture and PREPARE PALETTE, n times
                          (rosehips, pennyroyal, arnica, myrtle, galingale,
                          yarrow, juniper, sparkleberry, gold and faeleaf)
  Each goes the moment the game is ready (waits for balance/equilibrium
  if a step needs it, and tries again if it bounced).

  Six of these are defences the game's AutoDef knows (DEFS LIST):
  starleaper, tarotprincess, tarotfool, tarotenigma, tarotwarrior and
  tarotworld. Starleaper (an idea for everyday) and Princess (solo PvP)
  are in your defence plan (defset plan). The others are attacks you set
  up just before a fight, so they're left to you.

  When someone flings tarot at YOU: aeon -> quicksilver, moon ->
  white tea, lust and lovers -> oolong tea. Only one tea at a time, so
  defset vs tarot goes with oolong; defset vs aeon mental for a Moon
  user. World shatters magical shields, so don't lean on yours.]==] }
table.insert(SH.order, "tarot")
SH.words["tarot"] = "tarot"
SH.words["cards"] = "tarot"
SH.words["fling"] = "tarot"
SH.words["deck"] = "tarot"
SH.words["decklist"] = "tarot"
SH.topics["mount"] = { title = [==[Mount]==], text = [==[  Knows whether you're riding (shown on the left panel by your beast:
  "ready / mounted"), and (if you want) gets you back on when something
  knocks you off.

    mount                 are you riding, what, and is auto on
    mon / moff            get back on by itself after being knocked off
                          (never after you DISMOUNT yourself, so you can
                          step down to fly or whatever you like)
    mount set <what>      what to VAULT onto when no beast is out
  Starlight vaults onto whichever beast you have out (the one you last
  BEAST SUMMONed), so switching beasts needs nothing extra.

  When your beast arrives and you saddle her, Starlight vaults on.
  If the mapper tries to gallop while you're on foot ("You need to be
  riding a proper mount to gallop"), Starlight vaults on and carries on
  with that step.

  Getting back on waits for balance and equilibrium on your prompt, like
  everything else, and only tries once each time you're knocked off.]==] }
table.insert(SH.order, "mount")
SH.words["mount"] = "mount"
SH.words["riding"] = "mount"
SH.words["vault"] = "mount"
SH.words["dismount"] = "mount"
SH.words["remount"] = "mount"
SH.topics["beast"] = { title = [==[Your beast]==], text = [==[  The left panel shows your beast: its name, level (out of 12), how it's
  doing, and whether it's ready to act. The details come from BEAST INFO,
  so type that now and then to refresh them.

    beast name <name>     what you named it (the game doesn't show it)
    beast panel on|off    show or hide it on the left panel
    qq                    quitting: DISMOUNT (if you're riding her), then
                          BEAST DISMISS FEED so she feeds from her feedbag
                          in the stable, then QQ
    beast warn <percent>  after a BEAST INFO, warn if her health is under
                          this (default 40)

  Her feedbag: PROBE her now and then ("Her feedbag is brimming with food
  and she is looking well-fed.") and the panel keeps that reading, with
  how long ago it was. Green is fine, gold means take a look (or it's
  been 2 hours), red means feed her. Filling the feedbag counts too.

  Summoning on login (you can have a beast for each job):
    beast autofeed on|off when she "desperately needs food", OUTR FEED, BEAST
                          FILL FEEDBAG WITH FEED, INR FEED (on by default)
    beast feedevery <min>|off  while she's out, top up her feedbag every
                          60 minutes (or what you set)
    beast login last      when you log in, summon the beast you had out last (default)
    beast login ask       when you log in, offer each beast to summon
    beast login <word>    summon that one every time (BEAST SUMMON <word>)
    beast login off       don't offer anything
  Starlight learns your beasts from your own BEAST SUMMON commands.

  Fighting (once it's trained for BATTLE: BEAST TRAIN BATTLE, 20 trains):
    beast attack on|off   while Bloom is hunting, send it at your target
                          each time it's ready (BEAST ORDER ATTACK)
    beast breathe <type>  breathe instead (fire, cold, lightning, gas,
                          psionicblast; needs MinorBreath trained and 500
                          beast mana). beast breathe off to stop.]==] }
table.insert(SH.order, "beast")
SH.words["beast"] = "beast"
SH.words["pet"] = "beast"
SH.words["panther"] = "beast"
SH.topics["shop"] = { title = [==[Shopping (gold from your pack)]==], text = [==[    buy <thing>           buy it, taking just enough gold out of your pack
    buy <n> <thing>       several (e.g. buy 5 dust)
    buy                   buy what you just looked up with WARES <thing>
    [buy]                 click it at the end of any WARES line
    order <thing>         the same, for a restaurant's menu
    shop pack <name>      the container your gold is in (default: pack)
    shop                  show settings

  Starlight remembers the prices from the last WARES or MENU it saw in the
  room. If it doesn't know a price, it looks up just that item (WARES
  <thing>, so no long list and no MORE), takes the gold it needs from your
  pack and buys it.]==] }
table.insert(SH.order, "shop")
SH.words["shop"] = "shop"
SH.words["buy"] = "shop"
SH.words["order"] = "shop"
SH.words["gold"] = "shop"
SH.words["wares"] = "shop"
SH.words["menu"] = "shop"
SH.topics["loop"] = { title = [==[Loop (do something over and over)]==], text = [==[    loop <command> <times>    do it that many times, each time the
                              moment your prompt shows balance and
                              equilibrium ("ex"), like qin
                              e.g. loop cook oatfeed 200
                              several commands each time: use ;;
                              e.g. loop outr feed;;beast fill feedbag with feed 5
    sloop                     stop looping
    loop                      how far along it is

  If the game says "You must regain balance/equilibrium first", that go
  is done again and isn't counted.]==] }
table.insert(SH.order, "loop")
SH.words["loop"] = "loop"
SH.words["sloop"] = "loop"
SH.words["repeat"] = "loop"
SH.words["loops"] = "loop"
SH.topics["short"] = { title = [==[Shortcuts (and class sets)]==], text = [==[  Short words for long commands. Anything you type after a shortcut is
  added on the end (or put where %s is).

    short                         list your shortcuts
    short add <word> <command>    e.g. short add hb starchant holybeing
                                       short add hh starchant holyhealing for %s
    short add <word> <command> in <category>
                                  file it under a help menu category
                                  (survival, hunting, influencing, people,
                                  quests, classes, travel, power, shopping,
                                  setup, mine)
    short remove <word>
  Several commands in one: join them with ;; as usual, e.g.
    short add bfg outr feed;;beast fill feedbag with feed;;inr feed

  Your shortcuts show up in the help menu (sthelp) under the category
  that fits: Starlight guesses from the command (starchant -> classes,
  say/tell -> people, buy -> shopping, directions -> travel...), or puts
  them under Mine.

  Your class's set is switched on by itself when you log in (Starlight
  reads your class from the game). Your own shortcuts always win over the
  class set, so you can change any of them.]==] }
table.insert(SH.order, "short")
SH.words["short"] = "short"
SH.words["shortcuts"] = "short"
SH.words["class"] = "short"
SH.words["celestine"] = "short"
SH.words["aliases"] = "short"
SH.topics["gui"] = { title = [==[GUI (left panel)]==], text = [==[    YOU      a body diagram (lights up for damaged / mutilated / burned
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

  Map, chat and vitals are on the right (see "Right panel").]==] }
table.insert(SH.order, "gui")
SH.words["gui"] = "gui"
SH.words["panel"] = "gui"
SH.words["left"] = "gui"
SH.words["stars"] = "gui"
SH.topics["update"] = { title = [==[Updates]==], text = [==[    starlight version     which version you have, and where updates come from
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
  you if there is one. Your settings are kept when it updates.]==] }
table.insert(SH.order, "update")
SH.words["update"] = "update"
SH.words["updates"] = "update"
SH.words["version"] = "update"
SH.words["github"] = "update"
SH.topics["chat"] = { title = [==[Right panel, timestamps and text size]==], text = [==[  The right side of the screen in Pool of Stars colours:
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
  of the window) so you don't get two.]==] }
table.insert(SH.order, "chat")
SH.words["chat"] = "chat"
SH.words["map"] = "chat"
SH.words["vitals"] = "chat"
SH.words["font"] = "chat"
SH.words["stamps"] = "chat"
SH.words["timestamps"] = "chat"
SH.words["right"] = "chat"
SH.words["rgui"] = "chat"
SH.topics["howto"] = { title = [==[Making your own shortcuts]==], text = [==[  Starlight's shortcuts are the easy way to make your own aliases.

    short add hb starchant holybeing
                             type hb, and it sends the whole thing
    short add hh starchant holyhealing for %s
                             %s is where the rest goes: hh lorn heals Lorn
    short add fl fire cat %s in hunting
                             "in <category>" files it under that menu
                             category (otherwise Starlight guesses)
    short remove <word>      take one away (or switch off a class one)
    short                    list them all

  Yours always win over your class's set, so short add with a word you
  already have just replaces it. They show up in this menu under the
  category that fits, or under Mine.

  For things that need several commands or some logic, Mudlet's own alias
  editor (the Aliases button) is the place - but Starlight can't sort
  those into this menu.]==] }
table.insert(SH.order, "howto")
SH.words["howto"] = "howto"
SH.topics["influencing"] = { title = [==[Influencing]==], text = [==[  Coming soon: Starlight's own influencing, replacing Bloom's.
  You'll add monsters by a word (inf add krokani covers the elder, the
  guard and any krokani you meet later), and Starlight will analyze and
  probe each one to pick the best influence type.

  Until then, Bloom does the influencing:
    bloom inf on             start | bloom inf off  stop
    bloom inf add <name>     add a monster (analyze + probe)
    bloom inf review         the list]==] }
table.insert(SH.order, "influencing")
SH.words["influencing"] = "influencing"
SH.words["howto"] = "howto"; SH.words["aliases"] = "howto"; SH.words["alias"] = "howto"; SH.words["inf"] = "influencing"; SH.words["influence"] = "influencing"
SH.cats = {}
table.insert(SH.cats, { key = "survival", title = [==[Survival]==], blurb = [==[curing, defences, afflictions, alerts]==], topics = { "cure", "defs", "affs", "alerts" } })
table.insert(SH.cats, { key = "hunting", title = [==[Hunting]==], blurb = [==[bashing, targets, the queue, loot, your beast]==], topics = { "hunt", "targets", "fightback", "grab", "beast" } })
table.insert(SH.cats, { key = "influencing", title = [==[Influencing]==], blurb = [==[influencing monsters]==], topics = { "influencing" } })
table.insert(SH.cats, { key = "people", title = [==[People]==], blurb = [==[name colours, clans and channels, chat]==], topics = { "people", "clans", "chat" } })
table.insert(SH.cats, { key = "quests", title = [==[Quests]==], blurb = [==[Verasavir, the globe run, the telescope]==], topics = { "verasavir", "globe", "telescope" } })
table.insert(SH.cats, { key = "classes", title = [==[Classes]==], blurb = [==[your class's shortcuts, tarot]==], topics = { "short", "tarot" } })
table.insert(SH.cats, { key = "travel", title = [==[Travel]==], blurb = [==[planes, the dream circuit, transverse]==], topics = { "planes", "mount" } })
table.insert(SH.cats, { key = "power", title = [==[Power]==], blurb = [==[pilgrims and scholars, pool links]==], topics = { "gather", "planes" } })
table.insert(SH.cats, { key = "shopping", title = [==[Shopping & items]==], blurb = [==[buy from your pack, rings, songs]==], topics = { "shop", "rings", "songbook" } })
table.insert(SH.cats, { key = "setup", title = [==[Setup]==], blurb = [==[panels, map, prompt, updates, reset]==], topics = { "gui", "chat", "update" } })
table.insert(SH.cats, { key = "mine", title = [==[Mine]==], blurb = [==[your own shortcuts, and how to make them]==], topics = { "howto" } })

local GOLD, DIM = "<gold>", "<dim_grey>"

-- a clickable bit of plain text (gold, or grey when dim) that runs Lua
local function link(text, code, hint, dim)
  fg(dim and "dim_grey" or "gold")
  echoLink(text, code, hint or "", true)
  resetFormat()
end
-- put a command in the input line (not sent), ready to finish
local function fillCode(cmd)
  return string.format("clearCmdLine(); appendCmdLine(%q)", cmd)
end

function SH.catOf(topic)
  for _, c in ipairs(SH.cats) do
    for _, t in ipairs(c.topics) do if t == topic then return c end end
  end
end
local function catByKey(k) for _, c in ipairs(SH.cats) do if c.key == k then return c end end end

local function bar(title)
  cecho("\n<gold>✦ " .. title .. " ✦<reset>\n")
end

function SH.menu()
  bar("STARLIGHT")
  cecho(DIM .. "  click a category, or type sthelp and a word to search\n\n")
  for _, c in ipairs(SH.cats) do
    cecho("  ")
    link(c.title, "starlight.help.category('" .. c.key .. "')", "open " .. c.title)
    cecho(string.rep(" ", math.max(2, 19 - #c.title)) .. DIM .. c.blurb .. "<reset>\n")
  end
  cecho("\n")
end

function SH.category(key)
  local c = catByKey(key)
  if not c then return SH.menu() end
  bar(c.title)
  cecho("  ")
  link("« menu", "starlight.help.menu()", "back to the menu", true)
  cecho("\n\n")
  for _, t in ipairs(c.topics) do
    local tp = SH.topics[t]
    if tp then
      cecho("  ")
      link(tp.title, "starlight.help.topic('" .. t .. "', '" .. c.key .. "')", "open " .. tp.title)
      cecho("\n")
    end
  end
  -- shortcuts filed here
  local short = starlight.short
  local list = short and short.inCategory and short.inCategory(c.key) or {}
  if #list > 0 then
    cecho("\n" .. DIM .. "  shortcuts here (click to use):<reset>\n")
    for _, sc in ipairs(list) do
      cecho("    ")
      link(string.format("%-7s", sc.word), fillCode(sc.word .. " "), sc.cmd)
      echo(" " .. (sc.cmd:gsub("%%s", "<name>")))
      cecho((sc.mine and (DIM .. "  (yours)<reset>") or "") .. "\n")
    end
  end
  if c.key == "mine" and #list == 0 then
    cecho("\n" .. DIM .. "  No shortcuts of your own here yet.<reset>\n")
  end
  cecho("\n")
end

function SH.topic(topic, from)
  local t = SH.topics[topic]
  if not t then return SH.menu() end
  local c = (from and catByKey(from)) or SH.catOf(topic)
  bar(t.title)
  cecho("  ")
  if c then
    link("« " .. c.title, "starlight.help.category('" .. c.key .. "')", "back to " .. c.title, true)
    cecho(DIM .. "   ")
  end
  link("« menu", "starlight.help.menu()", "back to the menu", true)
  cecho(DIM .. "   (click a command to put it in your input line)<reset>\n")
  for line in (t.text .. "\n"):gmatch("(.-)\n") do
    -- commands: four spaces, then a lowercase word, then two+ spaces before the description
    local cmd, desc = line:match("^(    %l[%w%s<>|%[%]%.,'/#%%-]-)(%s%s+.*)$")
    if not cmd then cmd = line:match("^(    %l[%w%s<>|%[%]%.,'/#%%-]-)%s*$"); desc = "" end
    if cmd and not cmd:find("%.%s") then
      local first = (cmd:gsub("^%s+", "")):match("^([^|]+)"):gsub("%s+$", "")
      -- fill up to the first <placeholder>
      local fill = first:match("^(.-)%s*[<%[]") or first
      fill = fill:gsub("%s+$", "")
      if not fill:find("[<%[]") and #fill > 0 then fill = fill .. (first:find("[<%[]") and " " or "") end
      echo("    ")
      link((cmd:gsub("^%s+", "")), fillCode(fill), "put '" .. fill .. "' in the input line")
      echo(desc .. "\n")
    else
      echo(line .. "\n")
    end
  end
  cecho("\n")
end

function SH.show(word)
  word = (word or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  -- commands of their own, not help
  local first = word:match("^(%S+)")
  if first == "update" or first == "version" or first == "reload" or first == "reset" then return end
  if word == "" or word == "help" or word == "menu" then return SH.menu() end
  if catByKey(word) then return SH.category(word) end
  for _, c in ipairs(SH.cats) do if c.title:lower() == word then return SH.category(c.key) end end
  local topic = SH.words[word]
  if not topic then
    local hits = {}
    for _, k in ipairs(SH.order) do
      if (SH.topics[k].title .. SH.topics[k].text):lower():find(word, 1, true) then table.insert(hits, k) end
    end
    if #hits == 1 then topic = hits[1]
    elseif #hits > 1 then
      cecho("\n<gold>[starlight]<reset> \"" .. word .. "\" is in: ")
      for i, k in ipairs(hits) do
        link(SH.topics[k].title, "starlight.help.topic('" .. k .. "')", "open")
        if i < #hits then cecho(", ") end
      end
      cecho("\n")
      return
    else
      cecho("\n<gold>[starlight]<reset> Nothing about \"" .. word .. "\". ")
      link("Open the menu", "starlight.help.menu()", "menu")
      cecho("\n")
      return
    end
  end
  SH.topic(topic)
end

for _, id in ipairs(SH.aliases or {}) do killAlias(id) end
if SH.alias then killAlias(SH.alias) end
SH.aliases = {
  tempAlias([[^(?i)starlight(?:\s+(.+))?$]], function() SH.show(matches[2]) end),
  tempAlias([[^(?i)sthelp(?:\s+(.+))?$]], function() SH.show(matches[2]) end),
}
