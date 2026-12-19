# The farm study v2 (v0.63), step 2: the spots Wolf shows (Farm it > Spots), into WolfData/Spots.lua.
# The data first (tools/study/farms.py: cMaNGOS loot and spawns, ForeverDB zones, coin and skinning, the price
# robot's sales), then what the guides say, judged against it (Nov 28, 2026: Icy Veins, Wowhead, warcrafttavern.
# Update 160: a boost seller's farm list dropped - Jay's rule, no sites that sell gold or boosts). Each spot keeps
# where it came from: "data" (found in the numbers, the
# guides don't name it), "both" (a guide's spot the numbers back), "guide" (a guide's spot the data can't score -
# rare elites, dungeons - with its note). Gold an hour is worked out in game at today's prices from what's kept:
# kills an hour, coin and vendor loot a kill, and each item's expected count a kill (or an hour, for nodes).
# python3 tools/study/spots.py /tmp/farmstudy.json WolfData/Spots.lua
import json, sys
study = json.load(open(sys.argv[1]))
mobs = {m["name"]: m for m in study["mobs"]}

# (name, zone, mob names, src, needs, note) - the open-world mob spots
MOBS = [
    ("Dust Devils", "Westfall", ["Dust Devil"], "data", None, "Magic Dust and Elemental Air; a low-level farm the guides skip"),
    ("Whirlwinds", "Desolace", ["Whirlwind Shredder", "Whirlwind Stormwalker", "Whirlwind Ripper"], "data", None,
        "Elemental Air from every kind: the best farm in the 30s by the numbers, three times the guides' best"),
    ("Swirling Vortexes", "Thousand Needles", ["Swirling Vortex"], "data", None, "Elemental Air; few of them, quick respawns"),
    ("Exiles", "Arathi Highlands", ["Thundering Exile", "Cresting Exile", "Burning Exile"], "both", None,
        "Charms (Whirlwind Axe quest: steady demand) and elemental Air, Water, Fire; contested on PvP realms"),
    ("Rock Elementals", "Badlands", ["Rock Elemental", "Lesser Rock Elemental"], "both", None, "Elemental Earth"),
    ("Snapping turtles", "Dustwallow Marsh", ["Mudrock Spikeshell"], "both", "Skinning", "Turtle meat, shells, clams; skins Turtle Scale"),
    ("Steeljaw Snappers", "Tanaris", ["Steeljaw Snapper"], "both", "Skinning", "South coast turtles: meat, shells, clams; skins Turtle Scale and Thick Leather; calm on PvP realms"),
    ("Rocs", "Tanaris", ["Fire Roc", "Searing Roc"], "both", None, "Buzzard Wings and Giant Eggs, north of Gadgetzan"),
    ("Gusting Vortexes", "Tanaris", ["Gusting Vortex"], "data", None, "Breath of Wind and Elemental Air"),
    ("Blisterpaws", "Tanaris", ["Rabid Blisterpaw"], "data", "Skinning", "The best skinning of the 40s by the numbers: lots of them, Thick Leather"),
    ("Basilisks", "Stranglethorn Vale", ["Ironjaw Basilisk", "Thrashtail Basilisk", "Cold Eye Basilisk"], "both", "Skinning",
        "Vendor tails and eyes, Cold Basilisk Eyes; skins Thick Leather - near Crystalvein Mine"),
    ("Lava spiders", "Searing Gorge", ["Greater Lava Spider", "Searing Lava Spider"], "data", None, "Ironweb Spider Silk"),
    ("Fire elementals", "Searing Gorge", ["Inferno Elemental", "Blazing Elemental", "Magma Elemental"], "data", None, "Elemental Fire, Heart of Fire"),
    ("Timberweb spiders", "Azshara", ["Timberweb Recluse"], "data", None, "Ironweb Spider Silk"),
    ("Saltwater turtles", "The Hinterlands", ["Saltwater Snapjaw"], "both", "Skinning", "North of Revantusk: shells, Turtle Scale and Thick Leather; contested on PvP realms"),
    ("Owlbeasts", "Winterspring", ["Crazed Owlbeast", "Berserk Owlbeast", "Moontouched Owlbeast"], "both", None, "Ironfeathers and Giant Eggs (eggs fell from ~1g to ~18s in November)"),
    ("Toxic Horrors", "Felwood", ["Toxic Horror"], "both", None, "Essence of Water: the best farm from 50 by the numbers"),
    ("Jadefire satyrs", "Felwood", ["Jadefire Rogue", "Jadefire Felsworn", "Jadefire Shadowstalker"], "both", None, "Felcloth, Demonic Runes, Mageweave and Runecloth, recipes"),
    ("Blighted Horrors", "Eastern Plaguelands", ["Blighted Horror"], "data", None, "Essence of Water"),
    ("Plaguebats", "Eastern Plaguelands", ["Plaguebat", "Noxious Plaguebat", "Monstrous Plaguebat"], "both", None, "Evil Bat Eyes and vendor fangs: many of them, brain-off"),
    ("Scourge Warders", "Eastern Plaguelands", ["Scourge Warder"], "data", None, "Essence of Undeath"),
    ("Winterfall furbolgs", "Winterspring", ["Winterfall Ursa", "Winterfall Shaman", "Winterfall Den Watcher"], "both", None, "Runecloth, Winterfall Firewater, recipes"),
    ("Frostsabers", "Winterspring", ["Frostsaber", "Frostsaber Stalker", "Frostsaber Huntress"], "both", None, "Vendor fangs and tails: steady, brain-off"),
    ("Silithid", "Silithus", ["Sand Skitterer", "Rock Stalker"], "data", None, "Ironweb Spider Silk; huge numbers of them"),
    ("Air elementals", "Silithus", ["Cyclone Warrior", "Dust Stormer"], "data", None, "Essence of Air"),
    ("Blasted Lands beasts", "Blasted Lands", ["Redstone Crystalhide", "Helboar", "Felbeast"], "data", "Skinning", "Rugged Leather; the best 50s skinning by the numbers"),
    ("Deadwind ogres", "Deadwind Pass", ["Deadwind Ogre Mage"], "both", None, "Runecloth, mana potions"),
    # (Update 135, the refresh: today's ForeverDB, Forever's own mobs from its drop tables, today's prices)
    ("Twilight cultists", "Silithus", ["Twilight Geolord", "Twilight Avenger", "Twilight Master", "Twilight Flamereaver", "Twilight Overlord"], "data", None,
        "Runecloth and Major Mana Potions; Avengers drop the Greater Arcane Elixir recipe"),
    ("Stonelash scorpids", "Silithus", ["Stonelash Pincer", "Stonelash Flayer"], "data", None, "Glowing Scorpid Blood and Large Scorpid Claws; hundreds of them"),
    ("Burning Steppes scorpids", "Burning Steppes", ["Firetail Scorpid", "Deathlash Scorpid"], "data", None, "Glowing Scorpid Blood and Large Scorpid Claws"),
    ("Sky Shadows", "Deadwind Pass", ["Sky Shadow"], "data", None, "Mysterious Unhatched Eggs and Elegant Writing Tools"),
    ("Portal Seekers", "Blasted Lands", ["Portal Seeker"], "data", None, "Pattern: Heavy Scorpid Vest (about 1 in 9) and Runecloth; only 6 of them"),
    ("Arkkoran nagas", "Azshara", ["Arkkoran Oracle", "Arkkoran Pincer", "Arkkoran Clacker", "Arkkoran Muckdweller"], "data", None,
        "A pattern farm: Oracles drop Pattern: Stormshroud Armor (about 1 in 50); little else"),
    ("Dark Casters", "Eastern Plaguelands", ["Dark Caster"], "data", None, "A pattern farm: Wizardweave Turban and Robe (about 1 in 45 each); only 12 of them"),
    ("Scarlet Spellbinders", "Western Plaguelands", ["Scarlet Spellbinder"], "data", None, "A pattern farm: Formula: Enchant Weapon - Crusader (about 1 in 130); only 8 of them"),
    ("Wormwing harpies", "Mount Hyjal", ["Wormwing Fledgling", "Wormwing Ambusher", "Wormwing Harpy", "Wormwing Windwitch"], "data", None,
        "Forever's own: few kills recorded yet, so a rough number"),
    ("Fleshflay Raveners", "Mount Hyjal", ["Fleshflay Ravener"], "data", None, "Essence of Undeath and Runecloth. Forever's own: few kills recorded yet, so a rough number"),
]
# (name, zone, level, src, needs, note, items) - what the data can't score: rare elites, a few spawns
GUIDE = [
    ("Devilsaurs", "Un'Goro Crater", "54-55", "guide", "Skinning", "Elite; 6 spawns, ~15 min respawn: Devilsaur Leather. Camped on busy realms", [15417]),
]
# the gathering spots: (name, zone, level, needs, [(node name)]) - nodes an hour from how dense the zone is
NODES = [
    ("High herbs", "Azshara", "48-55", "Herbalism 270", ["Dreamfoil", "Mountain Silversage", "Golden Sansam", "Sungrass", "Purple Lotus"]),
    ("Dreamfoil and Silversage", "Felwood", "48-55", "Herbalism 270", ["Dreamfoil", "Mountain Silversage"]),
    ("Plaguebloom", "Eastern Plaguelands", "53-60", "Herbalism 285", ["Plaguebloom", "Mountain Silversage", "Black Lotus"]),
    ("Winterspring herbs", "Winterspring", "55-60", "Herbalism 285", ["Mountain Silversage", "Icecap", "Dreamfoil", "Black Lotus"]),
    ("Blindweed", "Swamp of Sorrows", "35-45", "Herbalism 235", ["Blindweed"]),
    ("Rich Thorium", "Burning Steppes", "50-58", "Mining 275", ["Rich Thorium Vein", "Mountain Silversage", "Black Lotus"]),
    ("Small Thorium", "Blasted Lands", "45-55", "Mining 230", ["Small Thorium Vein", "Sungrass"]),
    ("Ooze thorium", "Silithus", "55-60", "Mining 275", ["Ooze Covered Rich Thorium Vein"]),
    ("Truesilver and Mithril", "Badlands", "35-45", "Mining 230", ["Truesilver Deposit"]),
    ("Heavy Thorium", "Mount Hyjal", "56-60", "Mining 300", ["Heavy Thorium Vein", "Dreamfoil", "Mountain Silversage"]),
]

def enc(d):
    return ",".join("%d:%d" % (i, round(v)) for i, v in sorted(d.items(), key=lambda x: -x[1]) if round(v) > 0)

out = ["-- Wolf: the farm spots (v0.63, the farm study v2 - tools/study/spots.py; regenerated by hand, last in Update 135). Each",
       "-- spot: name, zone, level, kind (mobs / nodes), what it needs, kills or nodes an hour, coin and vendor loot a kill",
       "-- (copper), items (id:expected a kill x10000, or an hour x100 for nodes), skin (the same, for skinners), where it came",
       "-- from (data: Wolf's find / both: the guides' spot, the numbers back it / guide: from the guides), a note; rough: Forever's",
       "-- own mobs, few kills recorded.",
       "WolfData = WolfData or {}",
       "local FT = WolfData -- (Wolf takes these tables as it loads: Wolf's Data/Sources.lua)", "FT.SPOTS = {"]
def lstr(s):
    return '"' + (s or "").replace("\\", "\\\\").replace('"', '\\"') + '"'
def mob_line(name, zone, ms, src, needs, note, extra=""):
    lo = min(int(m["level"].split("-")[0]) for m in ms); hi = max(int(m["level"].split("-")[-1]) for m in ms)
    # kills an hour: what the spawns allow (farms.py), at most ~70 (a kill, its loot and the walk to the next take
    # most players ~50s) - 20 for elites
    kph = min(max(m["kph"] for m in ms), 20 if any(m["elite"] for m in ms) else 70)
    n = len(ms)
    coin = sum(m["coin_h"] / max(m["kph"], 1) for m in ms) / n
    vend = sum(m["vendor_h"] / max(m["kph"], 1) for m in ms) / n
    items, skin = {}, {}
    for m in ms:
        for i, e in m.get("items", {}).items():
            items[int(i)] = items.get(int(i), 0) + e / n * 10000
        for i, e in m.get("skin", {}).items():
            skin[int(i)] = skin.get(int(i), 0) + e / n * 10000
    return "    { n = %s, zone = %s, lv = \"%d-%d\", kind = \"mobs\", needs = %s, kph = %d, coin = %d, vend = %d, items = \"%s\", skin = \"%s\", src = \"%s\", note = %s, elite = %s%s%s }," % (
        lstr(name), lstr(zone), lo, hi, lstr(needs) if needs else "nil", kph, round(coin), round(vend), enc(items), enc(skin), src, lstr(note), "true" if any(m["elite"] for m in ms) else "false",
        ", rough = true" if any(m.get("forever") for m in ms) else "", extra)

curated = set()
for name, zone, members, src, needs, note in MOBS:
    ms = [mobs[m] for m in members if m in mobs]
    if not ms:
        print("missing", name); continue
    curated.update(members)
    out.append(mob_line(name, zone, ms, src, needs, note))

# ---- (Update 160, Jay: "come up with the alpha on a lot of different lucrative farms") the farm scout: every mob of
# the study at today's prices, picked by the numbers - no guide names them. What it takes:
#   gold: 15g an hour or more at 70 kills an hour (non-elite, 6+ spawns in one zone - farms.py)
#   a pattern farm: its best drop a recipe, 8g an hour or more from it
#   and its best drop really sells (the robot saw sales, not only a listing) - a farm whose money is a listing nobody
#   buys is no farm. Mobs of one zone that share a name (Arkkoran Oracle, Arkkoran Pincer) are one spot. The 15 best.
SCOUT_MAX, SCOUT_GOLD, SCOUT_PATTERN = 15, 150000, 80000
TOWNS = {"Undercity", "Stormwind City", "Darnassus", "Orgrimmar", "Ironforge", "Thunder Bluff", "Moonglade", "Arathi Basin", "Shen'dralas"}
def per_hour(m):
    kph = min(m["kph"], 70)
    return (m["steady_h"] + m["rare_h"]) / max(m["kph"], 1) * kph
def one_in(e):
    return "most kills" if e >= 0.5 else "about 1 in %d" % round(1 / max(e, 0.0001))
# (Update 160, Jay: "make sure that whatever we find they don't have") the farm sites that already name a mob or
# its best drop (tools/study/known.py, from tools/study/compendium.json): nobody first, then known from Classic
# guides only, then a Forever guide's spot (kept, ranked last, and not "Wolf's find")
KNOWN = json.load(open(sys.argv[5])) if len(sys.argv) > 5 and sys.argv[5] else {"mobs": {}, "items": {}}
def known_by(m, item_name):
    """[(site, kind, what)] - what: "mob" (it names the mob) or "drop" (only its best drop)"""
    out, seen = [], set()
    for what, lst in (("mob", KNOWN["mobs"].get(m["name"]) or []), ("drop", KNOWN["items"].get(item_name or "") or [])):
        for src, kind in lst:
            if src not in seen:
                seen.add(src)
                out.append((src, kind, what))
    return out
groups = {}
for m in study["mobs"]:
    if m["name"] in curated or m["elite"] or m["zone"] in TOWNS or not m.get("keys"):
        continue
    key = m["keys"][0]
    if key[2] < 0.5:  # (its best drop sold under one every two days: a listing, not a market)
        continue
    ph = per_hour(m)
    # (a pattern farm: the recipe itself pays 8g an hour, and drops 1 in 1,000 kills or more often - a world drop
    # such as Greater Arcane Elixir's 1 in 5,000 is luck, not a farm)
    key_h = m["notable"][0][1] * min(m["kph"], 70) / max(m["kph"], 1) if m["notable"] else 0
    pattern = key[3] == 9 and key[1] >= 0.001 and key_h >= SCOUT_PATTERN
    if key[3] == 9 and not pattern and key[1] < 0.001:
        # (its money is the rest: judged as a gold farm, named by what pays)
        pass
    if ph < SCOUT_GOLD and not pattern:
        continue
    g = groups.setdefault((m["zone"], m["name"].split(" ")[0]), [])
    g.append(m)
scouted = []
for (zone, word), ms in groups.items():
    best = max(ms, key=per_hour)
    def plural(n):
        return n[:-1] + "ies" if n.endswith("y") and not n.endswith(("ay", "ey", "oy")) else (n + "es" if n.endswith(("s", "x", "sh", "ch")) else n + "s")
    title = plural(best["name"]) + (" and kin" if len(ms) > 1 else "")
    # (named by the drop that pays: a 1 in 5,000 world drop isn't what a spot is for)
    order = [k for k in range(len(best["keys"])) if not (best["keys"][k][3] == 9 and best["keys"][k][1] < 0.001)] or [0]
    key = best["keys"][order[0]]
    kname = best["notable"][order[0]][0] if best["notable"] else "its drops"
    # (a spot whose money is a drop of unknown rate - a recipe seen on one kill - is a lead, not a farm: printed for
    # a person to check, never in Wolf's list)
    if key[0] in (best.get("unknown") or []):
        print("lead: %s (%s): %s, drop rate unknown - %d kill%s recorded" % (best["name"], zone, kname, best.get("kills") or 0,
            "" if best.get("kills") == 1 else "s"))
        continue
    key_h = best["notable"][order[0]][1] * min(best["kph"], 70) / max(best["kph"], 1)
    second = best["notable"][order[1]][0] if len(order) > 1 and best["notable"][order[1]][0] and best["notable"][order[1]][3] != "vendor" else None
    bits = []
    if key[3] == 9 and key_h >= per_hour(best) / 2:
        # (Wolf's Farm card says "a pattern farm" itself when the chase is most of an hour)
        bits.append("%s, %s" % (kname, one_in(key[1])))
    else:
        bits.append("%s, %s" % (kname, one_in(key[1])) + (" and %s" % second if second else ""))
    if best.get("forever"):
        k = best.get("kills") or 0
        bits.append("Forever's own: %s, so a rough number" % ("%d kill%s recorded" % (k, "" if k == 1 else "s") if k else "few kills recorded"))
    kb = known_by(best, kname)
    forever = [(s, w) for s, k, w in kb if k == "forever"]
    if forever:
        tier = 2
        names = ", ".join(s for s, _ in forever[:2])
        bits.append(("named by %s" if any(w == "mob" for _, w in forever) else "%s names its drop") % names)
    elif kb:
        tier = 1
        bits.append("a Classic farm no Forever guide Wolf reads names")
    else:
        tier = 0
        bits.append("no farm guide Wolf reads names it")
    note = "; ".join(bits)
    scouted.append((tier, per_hour(best), title, zone, ms, note, key[0]))
scouted.sort(key=lambda x: (x[0], -x[1]))
for tier, ph, title, zone, ms, note, kid in scouted[:SCOUT_MAX]:
    out.append(mob_line(title, zone, ms, "both" if tier == 2 else "data", None, note, ", scout = true, key = %d" % kid))
    print("scout: %-28s %-22s %5.1fg/h  %s" % (title, zone, ph / 10000, note))
for name, zone, lv, src, needs, note, items in GUIDE:
    out.append("    { n = %s, zone = %s, lv = \"%s\", kind = \"mobs\", needs = %s, kph = 8, coin = 0, vend = 0, items = \"\", skin = \"%s\", src = \"%s\", note = %s, elite = true }," % (
        lstr(name), lstr(zone), lv, lstr(needs), ",".join("%d:15000" % i for i in items), src, lstr(note)))
nodes = study["nodes"]
for name, zone, lv, needs, kinds in NODES:
    per_hour = {}
    total_pts = sum(nd["points"] for nd in nodes if nd["zone"] == zone and nd["node"] in kinds)
    nph = 45 if total_pts >= 200 else (35 if total_pts >= 100 else 25)
    for nd in nodes:
        if nd["zone"] == zone and nd["node"] in kinds:
            share = nd["points"] / max(1, total_pts)
            for i, e in nd.get("items", {}).items():
                per_hour[int(i)] = per_hour.get(int(i), 0) + e * share * nph * 100
    out.append("    { n = %s, zone = %s, lv = \"%s\", kind = \"nodes\", needs = %s, kph = %d, coin = 0, vend = 0, items = \"%s\", src = \"both\", note = %s }," % (
        lstr(name), lstr(zone), lv, lstr(needs), nph, enc(per_hour), lstr("about %d nodes an hour along a loop" % nph)))
out.append("}")
# (Update 135) NEW on the Farm page: a spot the last refresh added. With a refresh number and the file before it
# (spots.py study.json Spots.lua 135 Spots_before.lua), a spot the old file lacked gets added = 135; one the old file
# had keeps its own added; and the file says which refresh it is (FT.SPOTS_REFRESH).
if len(sys.argv) > 4:
    import re
    refresh = int(sys.argv[3])
    before = open(sys.argv[4]).read()
    had = {}
    for m in re.finditer(r'\{ n = "((?:[^"\\]|\\.)*)"[^\n]*', before):
        a = re.search(r", added = (\d+)", m.group(0))
        had[m.group(1)] = int(a.group(1)) if a else None
    for i, line in enumerate(out):
        m = re.match(r'    \{ n = "((?:[^"\\]|\\.)*)"', line)
        if not m:
            continue
        name = m.group(1)
        added = had.get(name, refresh) if name in had else refresh
        if added:
            out[i] = line[:-3] + ", added = %d }," % added
    out.append("FT.SPOTS_REFRESH = %d" % refresh)
open(sys.argv[2], "w").write("\n".join(out) + "\n")
print("spots:", len(out) - 9)
