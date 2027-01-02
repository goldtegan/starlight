"""Make src/help.lua from each module's header comment."""
import re
TOPICS = [  # file, topic, other words that find it
  ("curing", "cure", ["curing", "curatives", "autocuring"]),
  ("defences", "defs", ["defences", "defenses", "defset", "defup"]),
  ("afflictions", "affs", ["afflictions", "stock", "affalert"]),
  ("hunt", "hunt", ["hunting", "bash", "bashing", "queue", "qin", "gtfo"]),
  ("targets", "targets", ["target", "words", "hunt add", "compare"]),
  ("aggro", "fightback", ["aggro", "aggressive"]),
  ("gather", "gather", ["pilgrims", "pilgrim", "bards", "scholars", "artists"]),
  ("planes", "planes", ["dream", "travel", "tel", "teleport", "astral", "ethereal"]),
  ("globe", "globe", ["globes", "sand"]),
  ("grab", "grab", ["autograb", "catch", "squid"]),
  ("verasavir", "verasavir", ["vera", "ghosts", "vv"]),
  ("telescope", "telescope", ["sextant", "silverfur", "ojyu", "sx", "sxa"]),
  ("rings", "rings", ["ring", "enchantments", "cube"]),
  ("songbook", "songbook", ["songs", "books", "song", "book"]),
  ("people", "people", ["ppl", "colors", "colours", "names", "orgs"]),
  ("clans", "clans", ["clan", "channels", "tras", "cel", "coa"]),
  ("alerts", "alerts", ["portals", "portal", "shield"]),
  ("tarot", "tarot", ["cards", "fling", "deck", "decklist"]),
  ("mount", "mount", ["riding", "vault", "dismount", "remount"]),
  ("beast", "beast", ["pet", "panther"]),
  ("shop", "shop", ["buy", "order", "gold", "wares", "menu"]),
  ("loop", "loop", ["sloop", "repeat", "loops"]),
  ("shortcuts", "short", ["shortcuts", "class", "celestine", "aliases"]),
  ("gui", "gui", ["panel", "left", "stars"]),
  ("update", "update", ["updates", "version", "github"]),
  ("rightgui", "chat", ["map", "vitals", "font", "stamps", "timestamps", "right", "rgui"]),
]
out = ['-- Starlight help (made by helpgen.py from each part\'s notes)',
       'starlight = starlight or {}', 'starlight.help = starlight.help or {}',
       'local SH = starlight.help', 'SH.topics, SH.order, SH.words = {}, {}, {}']
for f, topic, words in TOPICS:
    src = open(f"src/{f}.lua", encoding="utf-8").read()
    m = re.match(r"--\[(=*)\[\n(.*?)\n--\]\1\]", src, re.S)
    body = m.group(2)
    lines = body.split("\n")
    title = lines[0].strip()
    title = re.sub(r"^Starlight - ", "", title)
    rest = "\n".join(l for l in lines[1:] if not re.match(r"^\s*-{10,}\s*$", l))
    out.append(f'SH.topics["{topic}"] = {{ title = [==[{title}]==], text = [==[{rest}]==] }}')
    out.append(f'table.insert(SH.order, "{topic}")')
    for w in [topic] + words:
        out.append(f'SH.words["{w}"] = "{topic}"')
# extra pages, categories and the menu code live in help_tail.lua
out.append(open("src/help_tail.lua", encoding="utf-8").read())
open("src/help.lua", "w", encoding="utf-8").write("\n".join(out))
print("help topics:", len(TOPICS))
