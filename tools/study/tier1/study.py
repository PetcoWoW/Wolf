#!/usr/bin/env python3
"""(money in copper) The crafted Tier 1 study: the 72 tier pieces professions can make (Shoulders, Hands, Legs, Feet of
the 18 Tier 1 sets), what each costs to make and what they really sell for, from the robot's 28 days at 12 houses.

  python3 study.py <forever-db folder> <history-us.json.gz (WolfRobot feed-history)> <Feed.lua of a release> > study.md

Recipes and reagents: ForeverDB (smake: the spell that makes it; spell reag: its reagents). Who it's for: method.gg's
Tier 1 guide (recipe groups by class and spec). Sales: the robot's strict sold counts where it has them.
"""
import os, re, sys, json, gzip, time
from lupa import LuaRuntime

FDB, HIST, FEED = sys.argv[1], sys.argv[2], sys.argv[3]
lua = LuaRuntime(unpack_returned_tuples=True)
for d in ("ForeverDB", "ForeverDB_Full"):
    p = os.path.join(FDB, d)
    for f in sorted(x for x in os.listdir(p) if x.endswith(".lua")):
        lua.execute(open(os.path.join(p, f), encoding="utf-8").read())
G = lua.globals(); D, X = G.ForeverDB, G.ForeverDBFull

GROUPS = {"Warrior (Protection)": "Legguards of Glory|Pauldrons of Glory|Handguards of Glory|Sabatons of Glory",
          "Warrior (Arms, Fury)": "Legplates of Glory|Shoulders of Glory|Gauntlets of Glory|Greaves of Glory",
          # (method.gg has these two the other way round; the legs' stats say Legguards are the tank's, Leggings the
          # damage dealer's: section 4)
          "Paladin (Retribution)": "Justice Leggings|Justice Pauldrons|Justice Handguards|Justice Sabatons",
          "Paladin (Protection)": "Justice Legguards|Justice Spaulders|Justice Gauntlets|Justice Greaves",
          "Paladin (Holy)": "Justice Legplates|Justice Epaulets|Justice Gloves|Justice Treads",
          "Hunter": "Wildstalker's Legguards|Wildstalker's Spaulders|Wildstalker's Gauntlets|Wildstalker's Greaves",
          "Shaman (Enhancement)": "Spiritcaller Leggings|Spiritcaller Spaulders|Spiritcaller Grips|Spiritcaller Treads",
          "Shaman (Elemental)": "Spiritcaller Kilt|Spiritcaller Mantle|Spiritcaller Gloves|Spiritcaller Boots",
          "Shaman (Restoration)": "Spiritcaller Pants|Spiritcaller Epaulets|Spiritcaller Gauntlets|Spiritcaller Greaves",
          "Druid (Feral tank)": "Grovekeeper Leggings|Grovekeeper Spaulders|Grovekeeper Gauntlets|Grovekeeper Treads",
          "Druid (Balance)": "Grovekeeper Trousers|Grovekeeper Shoulderpads|Grovekeeper Grips|Grovekeeper Stompers",
          "Druid (Feral damage)": "Grovekeeper Kilt|Grovekeeper Mantle|Grovekeeper Mitts|Grovekeeper Sandals",
          "Druid (Restoration)": "Grovekeeper Legguards|Grovekeeper Pauldrons|Grovekeeper Handguards|Grovekeeper Boots",
          "Rogue": "Grimstitch Pants|Grimstitch Spaulders|Grimstitch Gloves|Grimstitch Boots",
          "Mage": "Manaflare Pants|Manaflare Gloves|Manaflare Mantle|Manaflare Boots",
          "Priest (Shadow)": "Pants of Conviction|Gloves of Conviction|Mantle of Conviction|Treads of Conviction",
          "Priest (Holy, Discipline)": "Leggings of Conviction|Pauldrons of Conviction|Handguards of Conviction|Boots of Conviction",
          "Warlock": "Demonheart Leggings|Demonheart Spaulders|Demonheart Gloves|Demonheart Boots"}
SLOT = {7: "Legs", 3: "Shoulders", 10: "Hands", 8: "Feet"}
PROF = {164: "Blacksmithing", 165: "Leatherworking", 197: "Tailoring"}
ESSENCE = 274030
VENDOR = {14341, 2321, 4291, 8343, 3857, 2324, 2604, 6260, 2325, 4340, 4342, 10290, 2880}

byname = {}
for k, v in D.item.items():
    if v[1]: byname.setdefault(v[1], []).append(int(k))
makes = {}
for s, i in D.smake.items():
    if isinstance(i, int): makes.setdefault(i, []).append(int(s))
recipe_item = {}
for k, v in D.item.items():
    n = v[1] or ""
    if n.startswith(("Pattern: ", "Plans: ")): recipe_item[n.split(": ", 1)[1]] = (int(k), v[10], v[11])

hist = json.load(gzip.open(HIST))
text = open(FEED, encoding="utf-8").read()
def b36(s): return int(s, 36) if s else None
feed = {}
for hid in (114, 110):
    m = re.search(r"\[%d\] = \{ t = (\d+).*?data = \"([^\"]*)\"" % hid, text, re.S)
    d = {}
    for e in m[2].split(";"):
        if not e: continue
        i, rest = e.split("="); f = rest.split(",")
        p, q, n, sold, value, hours = (b36(x) for x in f[:6])
        d[int(i)] = (value / sold) if sold and sold >= 3 else p
    feed[hid] = d

def money(c):
    if c is None: return "-"
    c = int(round(c)); s = "-" if c < 0 else ""; c = abs(c)
    g, si = c // 10000, (c % 10000) // 100
    return "%s%dg %02ds" % (s, g, si) if g else "%s%ds" % (s, si)
def name(i): return D.item[i][1] if D.item[i] else "?"

rows = []
for spec, ns in GROUPS.items():
    for n in ns.split("|"):
        ids = [i for i in byname.get(n, []) if i < 280000 and D.item[i][4]]
        if not ids: continue
        i = ids[0]
        sp = makes.get(i, [None])[0]
        reag = {int(k): v for k, v in X.spell[sp]["reag"].items()} if sp and X.spell[sp] and X.spell[sp]["reag"] else {}
        rk = recipe_item.get(n)
        sold = val = exp = 0; houses = []
        for hid, H in hist.items():
            r = H["items"].get(str(i))
            if not r: continue
            houses.append(hid)
            for x in r.get("s", {}).values():
                if len(x) >= 5 and x[3]: sold += x[3]; val += x[4]
                else: sold += x[0]; val += x[1]
                exp += x[2]
        cost = {}
        for hid in (114, 110):
            c, miss = 0, []
            for m_, k in reag.items():
                if m_ in VENDOR: continue
                p = feed[hid].get(m_)
                if p is None: miss.append(m_)
                else: c += p * k
            cost[hid] = None if miss else c
        rows.append({"name": n, "id": i, "spec": spec, "slot": SLOT.get(D.item[i][7], "?"), "reag": reag,
                     "prof": PROF.get(rk[1]) if rk else None, "recipe": rk[0] if rk else None,
                     "houses": len(houses), "sold": sold, "avg": val / sold if sold else None, "expired": exp, "cost": cost})

days = sorted(int(d) for d in hist["110"]["seen"])
out = []; w = out.append
w("# Crafted Tier 1: the study")
w("")
w("For review before anything is built. Sales: the robot's %d days at %d US houses (to %s). Material costs: Normal "
  "Horde (114) and PvP Alliance (110), %s feed; each material at what it really sold for (3+ sales), else its cheapest "
  "listing; vendor thread and the like left out." % (len(days), len(hist), time.strftime("%b %d", time.gmtime(days[-1] * 86400)),
                                                        time.strftime("%Y-%m-%d %H:%M UTC", time.gmtime(int(re.search(r't = (\d+)', text)[1])))))
w("")
w("Sources: ForeverDB 2026-12-13 (the pieces, their recipes and reagents), method.gg's Tier 1 guide (which recipes "
  "are for which spec, the standing and the one-piece limit), Wowhead's Forever item pages (stats of the legs that trade). No gold or boost sellers.")
w("")
w("## 1. How crafted Tier 1 works")
w("")
w("- **72 pieces:** Shoulders, Hands, Legs and Feet for each of the 18 Tier 1 sets, made by Blacksmithing (plate), "
  "Leatherworking (leather, mail) and Tailoring (cloth) at skill 300. Each is locked to its class.")
w("- **Recipes come from Guardians of Hyjal reputation;** the first of each spec's four (the legs) at Friendly.")
w("- **They bind on equip,** so they trade. Each carries Unique-Equipped: Artisan's Tier (1): you can wear one crafted "
  "piece, two with the Rousing Seed Pod (Revered with the Guardians of Hyjal).")
ess = {hid: feed[hid].get(ESSENCE) for hid in (114, 110)}
w("- **Every recipe needs Malleable Essence of Nature,** which only comes from disenchanting Hyjal Summit and Barrow "
  "Deeps items: %s at Normal Horde, %s at PvP Alliance right now." % (money(ess[114]), money(ess[110])))
w("")
w("## 2. What sells")
w("")
traded = sorted([r for r in rows if r["houses"]], key=lambda r: (-r["sold"], -r["houses"]))
w("%d of the 72 have been on the auction house at any of the 12 houses, all of them legs: the legs are the only "
  "recipes at Friendly, so they're the only ones anyone can make yet. %d have sold, %d sales in all." % (
      len(traded), sum(1 for r in traded if r["sold"]), sum(r["sold"] for r in traded)))
w("")
w("| Piece | For | Profession | Houses seen | Sold | Sold for (avg) | Expired | Materials (Horde / Alliance) | Profit (Horde) |")
w("| --- | --- | --- | --- | --- | --- | --- | --- | --- |")
for r in traded:
    prof = r["avg"] * 0.95 - r["cost"][114] if r["avg"] and r["cost"][114] is not None else None
    w("| %s | %s | %s | %d | %d | %s | %d | %s / %s | %s |" % (r["name"], r["spec"], r["prof"] or "?", r["houses"], r["sold"],
      money(r["avg"]), r["expired"], money(r["cost"][114]), money(r["cost"][110]), money(prof)))
w("")
w("Profit is the average sale after the 5% cut, less materials at Normal Horde. With a handful of sales at a few "
  "houses, the averages are rough: a piece that sold twice isn't a market yet.")
w("")
w("## 3. What each one takes")
w("")
seen = set()
w("| Piece | Reagents |")
w("| --- | --- |")
for r in sorted(rows, key=lambda r: (r["slot"] != "Legs", r["spec"])):
    if r["slot"] != "Legs": continue
    w("| %s | %s |" % (r["name"], ", ".join("%d %s" % (k, name(m_)) for m_, k in sorted(r["reag"].items(), key=lambda kv: kv[0] != ESSENCE))))
w("")
others = [r for r in rows if r["slot"] != "Legs"]
ess_counts = sorted({r["reag"].get(ESSENCE) for r in others if r["reag"]} - {None})
w("The other 54 (shoulders, hands, feet) take %s Malleable Essence each, with their own cloth, leather or bars; "
  "none has reached the auction house yet." % (" or ".join(str(x) for x in ess_counts)))
w("")
# the legs on the auction house: their stats (Wowhead's Forever pages, read 2026-12-13)
STATS = {
    "Demonheart Leggings": "81 armor, 16 Sta, 19 Int, 10 Spi; 1.1% spell hit, +20 spell power",
    "Grimstitch Pants": "162 armor, 16 Str, 19 Agi, 19 Sta; 1.5% hit",
    "Grovekeeper Legguards": "162 armor, 20 Sta, 19 Int, 16 Spi; +33 healing",
    "Wildstalker's Legguards": "338 armor, 20 Agi, 18 Sta, 18 Int; 1% crit",
    "Leggings of Conviction": "81 armor, 19 Sta, 16 Int, 20 Spi; +33 healing",
    "Justice Legguards": "598 armor, 23 Sta, 21 Int; +7 Defense, 1.2% hit, +11 spell power",
    "Justice Leggings": "598 armor, 18 Str, 19 Sta, 17 Int; 1% crit, +8 spell power",
    "Manaflare Pants": "81 armor, 19 Int, 16 Sta, 9 Spi; +20 spell power, 5 spell penetration",
    "Grovekeeper Leggings": "162 armor, 19 Str, 15 Agi, 22 Sta; +7 Defense",
    "Grovekeeper Trousers": "162 armor, 20 Sta, 19 Int, 13 Spi; +21 spell power",
    "Legplates of Glory": "598 armor, 22 Str, 15 Agi, 23 Sta; 0.9% hit",
    "Justice Legplates": "598 armor, 19 Sta, 16 Int, 13 Spi; 1% crit, +31 healing",
    "Spiritcaller Leggings": "338 armor, 18 Str, 12 Agi, 19 Sta, 14 Int; +11 spell power",
}
w("## 4. The legs on the auction house: stats")
w("")
w("All also have +9 Nature Resistance. From Wowhead's Forever item pages.")
w("")
w("| Piece | For | Stats |")
w("| --- | --- | --- |")
for r in traded:
    w("| %s | %s | %s |" % (r["name"], r["spec"], STATS.get(r["name"], "-")))
w("")
w("One correction: method.gg lists Justice Leggings as the protection paladin's and Justice Legguards as "
  "retribution's. The stats say the opposite (Legguards carry Defense, Leggings Strength and crit), so this study "
  "goes by the stats.")
w("")
print("\n".join(out))
