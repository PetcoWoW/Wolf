#!/usr/bin/env python3
"""The other reputations study, step 3: the write-up.

  python3 study.py <catalog.json> <prices.json> > study.md
"""
import sys, json, time

CAT = json.load(open(sys.argv[1], encoding="utf-8"))
P = json.load(open(sys.argv[2], encoding="utf-8"))
ITEMS = {int(k): v for k, v in CAT["items"].items()}
NAME = lambda i: ITEMS.get(int(i), {}).get("name", "?")  # noqa: E731
ORDER = ["Friendly", "Honored", "Revered", "Exalted"]
BOUND = {1, 4}


def money(c):
    if c is None: return "-"
    c = int(round(c)); s = "-" if c < 0 else ""; c = abs(c)
    g, si, co = c // 10000, (c % 10000) // 100, c % 100
    if g >= 1000: return "%s%s,%03dg" % (s, g // 1000, g % 1000)
    if g: return "%s%dg %02ds" % (s, g, si)
    if si: return "%s%ds %02dc" % (s, si, co)
    return "%s%dc" % (s, co)


def per(c): return money(c) if c is not None else "-"


def items_text(r):
    return ", ".join("%s %s" % (x["n"], NAME(x["id"])) for x in r["items"])


out = []
w = out.append
stamp = time.strftime("%Y-%m-%d %H:%M UTC", time.gmtime(min(P["feed_time"].values())))
w("# The other reputations: the study")
w("")
w("For review before anything is built. Prices: Normal Horde (114) and PvP Alliance (110), robot feed of %s. "
  "Each item's price is what it really sold for over 7 days (3+ sales), else the cheapest listing; a crafted item with "
  "no price is costed from its materials. Vendor materials (coal, vials, dye...) are left out." % stamp)
w("")
w("Sources: ForeverDB 2026-12-12 (the game's quests, reputation per quest, quartermaster rewards and what binds), "
  "the cMaNGOS classic server database (how many items each quest wants and the standing it stops at: ForeverDB keeps "
  "which items, not how many), Wowhead's WoW Forever database (the centaur quests' counts, read 2026-12-13), Wolf's "
  "Data/Recipes.lua (what reward recipes make). No gold or boost sellers.")
w("")

# ---- 1. who takes items
w("## 1. Which reputations take items you can repeat")
w("")
w("Every faction with a turn-in you can repeat, from the game data. **Buyable** means every item it wants trades and "
  "has an auction house price at one of the two houses; **farm only** means at least one item binds to you.")
w("")
w("| Faction | Turn-ins | Buyable | Farm only | Tradeable, nobody selling |")
w("| --- | --- | --- | --- | --- |")
rows = {}
for hid, H in P["houses"].items():
    for fk, F in H["factions"].items():
        e = rows.setdefault(F["name"], {})
        for r in F["turnins"]:
            k = r["name"]
            st = "buy" if r["buyable"] else ("bound" if r["bound"] else ("other" if (r["repair"] or r["other_limit"]) else "noprice"))
            prev = e.get(k)
            if prev != "buy": e[k] = st
SKIP = {"Durotar Supply and Logistics", "Azeroth Commerce Authority", "PvP Rank Points"}
for name in sorted(rows):
    if name in SKIP: continue
    e = rows[name]
    n = {s: sum(1 for v in e.values() if v == s) for s in ("buy", "bound", "noprice", "other")}
    if not (n["buy"] or n["bound"] or n["noprice"]): continue
    w("| %s | %d | %d | %d | %d |" % (name, len(e) - n["other"], n["buy"], n["bound"], n["noprice"]))
w("")
w("Left out: the two supply camps (the first study), and the goblin towns' \"while they hate you\" quests (Making "
  "Amends, Mending Old Wounds, War at Sea, Traitor to the Bloodsail): they only work below Neutral, a way back, not up.")
w("")

# ---- 2. what reputation costs
w("## 2. What reputation costs in gold")
w("")
w("Buying the cheapest turn-in that still counts at each step, from Neutral. Days aren't a limit: none of these "
  "has a daily cap in the game data.")
w("")
for hid, H in P["houses"].items():
    w("**%s**" % H["name"])
    w("")
    w("| Faction | Cheapest turn-in | Per reputation | Friendly | Honored | Revered | Exalted |")
    w("| --- | --- | --- | --- | --- | --- | --- |")
    lines = []
    for fk, F in H["factions"].items():
        if F["name"] in SKIP: continue
        buy = [r for r in F["turnins"] if r["buyable"] and r.get("per_rep") is not None]
        if not buy: continue
        b = buy[0]
        path = {p["standing"]: p for p in F["path"]}
        cells = []
        for s in ORDER:
            p = path.get(s)
            cells.append(("farm" if p.get("farmed") else money(p["gold"])) if p and p["reached"] else "stuck")
        lines.append((path.get("Exalted", {}).get("gold", 10 ** 12) if path.get("Exalted", {}).get("reached") else 10 ** 12,
                      "| %s | %s (%s for %s) | %s | %s |" % (F["name"], b["name"], items_text(b), b["rep"],
                                                          money(b["per_rep"]), " | ".join(cells))))
    for _, l in sorted(lines): w(l)
    w("")
w("Notes on the cheap ones:")
w("")
w("- **Gelkis and Magram centaurs (WoW Forever's own):** Economic Warfare, 5 Carved Centaur Totems for 750 "
  "reputation, the cheapest reputation in the game by far. The totems trade and sell.")
w("- **Ironforge and Gnomeregan:** Distracting Jarven, 1 Thunder Ale for 25. The server data marks it repeatable; "
  "Wowhead's page doesn't say. Worth one check in game before anyone counts on it.")
w("- **Thorium Brotherhood:** the step from Neutral to Friendly is the flux quests, and each wants Incendosaur "
  "Scales, a quest item that binds: that step is farmed, not bought (\"farm\" above; the gold after it starts at "
  "Friendly). From Friendly, Dark Iron Residue is cheap to Honored, then Blood of the Mountain. Lokhtos' favor quests "
  "are counted from Friendly as in Classic, where he only deals with you then; the game data puts no standing on them.")
for hid, H in P["houses"].items():
    cc = H["factions"].get("609")
    wd = sorted((r for r in (cc or {}).get("turnins", []) if r.get("with_drop") and r.get("per_rep") is not None), key=lambda r: r["per_rep"])
    if wd:
        w("- **Cenarion Circle, %s:** with a Logistics Task Briefing (a drop in Silithus that starts the quest), %s "
          "(%s for %s) is %s per reputation, next %s at %s." % (H["name"], wd[0]["name"], items_text(wd[0]),
          wd[0]["rep"], money(wd[0]["per_rep"]), wd[1]["name"], money(wd[1]["per_rep"])))
w("- **The city factions** all have Additional Runecloth (20 Runecloth for 50), about 840g to Exalted at either "
  "house.")
w("- **Darkmoon Faire:** the cheap turn-ins stop early (Neutral 500, 1,100...), so the price climbs fast after "
  "Friendly.")
w("")

# ---- 3. farm only
w("## 3. Reputations you can only farm")
w("")
w("The item binds to you, so gold can't buy these. One line per kind of turn-in:")
w("")
seen = set()
w("| Faction | Turn-in | Wants | Reputation |")
w("| --- | --- | --- | --- |")
farm = []
for hid, H in P["houses"].items():
    for fk, F in H["factions"].items():
        for r in F["turnins"]:
            if not r["bound"] or r["buyable"]: continue
            key = (F["name"], items_text(r))
            if key in seen: continue
            seen.add(key)
            farm.append((F["name"], r))
KEEP = {"Timbermaw Hold", "Argent Dawn", "Zandalar Tribe", "Thorium Brotherhood", "Kirin Tor", "Nightclaw Druids",
        "Earthen Ring", "Darkspear Raiders", "Theramore Expeditionary Force", "Wintersaber Trainers", "Ravenholdt",
        "Cenarion Circle", "Shen'dralar"}
shown = set()
for name, r in sorted(farm, key=lambda x: (x[0], -x[1]["rep"])):
    if name not in KEEP: continue
    # (the raid armor and set turn-ins: one line saying so)
    if any(k in r["name"] for k in ("Dreadnaught", "Redemption", "Cryptstalker", "Earthshatter", "Bonescythe",
                                    "Dreamwalker", "Frostfire", "Plagueheart", "of Faith", "Armaments", "Battlegear",
                                    "Hoodoo", "Prophetic", "Animist", "Presence of", "Death's Embrace", "Falcon",
                                    "Vodouisant", "Savage Guard", "Guard", "Libram", "Quel'Serrar", "Cauldron",
                                    "Scout Report", "Battle Orders", "Mortal Champions", "Binding Contract")):
        if (name, "raid") in shown: continue
        shown.add((name, "raid"))
        w("| %s | raid and event turn-ins (set pieces, insignia, idols, reports) | items from raids or events | 25-250 each |" % name)
        continue
    if (name, r["name"]) in shown: continue
    shown.add((name, r["name"]))
    w("| %s | %s | %s | %s |" % (name, r["name"], items_text(r), r["rep"]))
w("")

# ---- 4. nobody selling
w("## 4. Turn-in items that trade, but nobody is selling")
w("")
w("These trade, a reputation takes them, and neither house had one listed or sold in the robot's 7 days. Either "
  "players hand them all in or nobody farms them yet:")
w("")
none = {}
for hid, H in P["houses"].items():
    for fk, F in H["factions"].items():
        for r in F["turnins"]:
            if r["buyable"] or r["bound"] or r["repair"] or r["other_limit"]: continue
            for x in r["items"]:
                if x.get("unit") is None and not x.get("vendor") and x.get("bond") not in BOUND:
                    none.setdefault(F["name"], set()).add(NAME(x["id"]))
for name in sorted(none):
    if name in SKIP: continue
    w("- **%s:** %s" % (name, ", ".join(sorted(none[name]))))
w("")

# ---- 5. rewards
w("## 5. What the rewards are worth")
w("")
w("Almost every reward binds when picked up, so the worth is in what the recipes make. Below: reward recipes whose "
  "item trades and sold at least once every two days, best profit first (after the 5% auction house cut, materials "
  "at today's prices). **Unlock** is the gold to reach that standing buying turn-ins (section 2), where that works.")
w("")
for hid, H in P["houses"].items():
    w("**%s**" % H["name"])
    w("")
    w("| Faction | Standing | Makes | Profit a craft | Sold a day | Unlock | Pays back in |")
    w("| --- | --- | --- | --- | --- | --- | --- |")
    rs = []
    for fk, F in H["factions"].items():
        if F["name"] in SKIP: continue
        path = {p["standing"]: p for p in F["path"]}
        seen = set()
        for r in F["rewards"]:
            mk = r.get("makes")
            if not mk or mk.get("profit") is None or mk["profit"] <= 0 or mk["sold_day"] < 0.5: continue
            if (r["standing"], mk["id"]) in seen: continue
            seen.add((r["standing"], mk["id"]))
            p = path.get(r["standing"])
            unlock = p["gold"] if p and p["reached"] and not p.get("farmed") else None
            if r["standing"] == "Neutral": unlock = 0
            k = max(1, -(-unlock // mk["profit"])) if unlock is not None else None
            pay = ("%d craft%s" % (k, "" if k == 1 else "s")) if k else "farm"
            rs.append((-(mk["profit"] * min(mk["sold_day"], 5)), "| %s | %s | %s | %s | %s | %s | %s |" % (
                F["name"], r["standing"], mk["name"], money(mk["profit"]), mk["sold_day"],
                money(unlock) if unlock is not None else "farm", pay)))
    for _, l in sorted(rs)[:25]: w(l)
    w("")
w("Enchanting formulas (Thorium Brotherhood, Argent Dawn, Zandalar...) aren't items, so they aren't priced here.")
w("")

# ---- 6. doubts
w("## 6. What to check in game")
w("")
w("- **Counts are the classic server's.** The first study found WoW Forever changed reputation numbers the websites "
  "still show; it may have changed counts too. The reputation numbers here are ForeverDB's (the game's), and %d "
  "turn-ins give a different number in the classic server." % sum(
      1 for q in CAT["quests"] for f, v in q["rep"].items() if q["rep_classic"].get(f) not in (None, v)))
w("- **Distracting Jarven** repeating (section 2).")
w("- **Lokhtos' standing** for the Thorium Brotherhood favor quests (section 2).")
w("- **WoW Forever's new factions** (Kirin Tor, Nightclaw Druids, Earthen Ring, Darkspear Raiders, Theramore "
  "Expeditionary Force) take items that bind; only the centaurs' totems trade.")
w("")
print("\n".join(out))
