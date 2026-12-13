#!/usr/bin/env python3
"""The reputation study, step 4: the write-up for Jay's review, from catalog.json and prices.json.

  python3 tools/study/reps/study.py <catalog.json> <prices.json> > study.md
"""
import sys, json, collections, datetime

CAT = json.load(open(sys.argv[1], encoding="utf-8"))
PR = json.load(open(sys.argv[2], encoding="utf-8"))
H = {int(k): v for k, v in PR["houses"].items()}
PROFS = ["Alchemy", "Blacksmithing", "Cooking", "Enchanting", "Engineering", "Leatherworking", "Tailoring"]
ORDER = {"none": 0, "Neutral": 0, "Friendly": 1, "Honored": 2, "Revered": 3, "Exalted": 4}
TO = {"Friendly": 3000, "Honored": 9000, "Revered": 21000, "Exalted": 42000}

def m(c):
    if c is None: return "?"
    c = int(round(c)); s = "-" if c < 0 else ""; c = abs(c)
    if c >= 10000: return "%s%dg %02ds" % (s, c // 10000, (c // 100) % 100)
    if c >= 100: return "%s%ds %02dc" % (s, c // 100, c % 100)
    return "%s%dc" % (s, c)

def thin(x): return ("%s (thin)" % x) if x < 5 else str(round(x))

def when(t): return datetime.datetime.fromtimestamp(t, datetime.timezone.utc).strftime("%Y-%m-%d %H:%M UTC")
P = print

P("# Merchant's Favor and the supply camps: the study")
P()
P("For review before anything is built. Prices: Normal Horde (114, Durotar Supply and Logistics) and PvP Alliance "
  "(110, Azeroth Commerce Authority), robot feed of %s. Each item's price is what it really sold for over 7 days "
  "(3+ sales), else the cheapest listing. Vendor materials left out." % when(int(PR["feed_time"]["114"])))
P()
P("Sources: wow-professions.com (recipe tables, Favor costs, read 2026-12-13), ForeverDB %s (the game's own items, "
  "vendors, standings and quest reputation), Wolf's Data/Recipes.lua (what recipes make), Icy Veins (writ drops, "
  "Nov 19 2026), warcraft.wiki.gg (rewards, Oct 20 2026). No gold or boost sellers." % CAT["source"]["forever_db"])
P()

# ---------- 1. how it works
P("## 1. How Favor and reputation work (game data checked)")
P()
P("- **Favor comes from crates only.** Fill a Waylaid Crate with one bundle, hand it in: Apprentice 5 / Journeyman 10 / "
  "Expert 15 / Artisan 20 Favor, double for crafted-goods crates (Fabrics, Ingots, Parts). First crate ever: "
  "Shipping Label, +50 Favor. Favor is per character.")
P("- **Crates give no reputation.** In the game data only four things give camp reputation:")
P("  - Shipping Label (once): 2,000.")
P("  - Craftsman's Writs: 150 different writs per side, 45 give 75, 60 give 125, 45 give 200. Each one starts a "
  "quest to deliver one crafted item (Azure Silk Hood, Big Bronze Bomb, Wicked Leather Bracers...). Each writ can be "
  "done once a day (Icy Veins). wow-professions says 175/225/300 and \"once ever\": the game data says otherwise.")
P("  - Crate Return with a Forged Delivery Receipt (15 Favor, Friendly): an empty crate becomes 50 reputation. No limit.")
P("  - \"You're Hired!\" and \"Special Deliveries\" (once each) exist in the game; their reputation (3,000 and 4,000) "
  "is from wow-professions only.")
P("- **Writs trade.** Both the opened writs (Craftsman's Writ: X) and the items they ask for are on the auction house, "
  "all 150 at both houses.")
P("- **Recipes bind on pickup**, and so does almost everything they make. What reaches the auction house is in section 5.")
P()

# ---------- 2. gold per favor
P("## 2. What a Merchant's Favor costs")
P()
for hid in (114, 110):
    h = H[hid]
    P("**%s**: buying an empty crate plus its cheapest bundle costs **%s per Favor** at best. Every crate sits within a few "
      "copper of that, so the market has already priced crates to the Favor they give." % (h["name"], m(h["favor_gold"])))
    P()
    P("| Crate | Favor | Empty crate | Cheapest bundle | Per Favor (buy crate) | Per Favor (crate dropped) |")
    P("| --- | --- | --- | --- | --- | --- |")
    for r in h["crates"][:8]:
        P("| %s | %d | %s | %s | %s | %s |" % (r["name"], r["favor"], m(r["crate_price"]), m(r["fill_cost"]),
          m(r.get("per_favor_buy_crate")), m(r.get("per_favor_have_crate"))))
    P()
P("A crate that drops for you is the cheap Favor: Journeyman Herbs is about 1s per Favor to fill. Selling dropped "
  "crates you won't fill returns roughly the same as filling them, since crates trade at the Favor rate.")
P()

# ---------- 3. gold per reputation
P("## 3. What camp reputation costs")
P()
for hid in (114, 110):
    h = H[hid]
    rc = h["receipt"]["per_rep"]
    ws = sorted(h["writs"], key=lambda r: r["per_rep_buy_writ"])
    under = [w for w in ws if w["per_rep_buy_writ"] <= rc]
    P("**%s**: a receipt turn-in costs %s per reputation (15 Favor plus the cheapest empty crate). Buying a writ and "
      "its item costs %s per reputation at the cheapest, %s in the middle. %d writs beat the receipt; done once each "
      "they give %s reputation a day." % (h["name"], m(rc), m(ws[0]["per_rep_buy_writ"]),
      m(ws[len(ws) // 2]["per_rep_buy_writ"]), len(under), format(sum(w["rep"] for w in under), ",")))
    P()
    P("| Standing | Reputation after the Shipping Label | Cheapest writs first | Receipts only |")
    P("| --- | --- | --- | --- |")
    for st, need in TO.items():
        left, gold, days = need - 2000, 0, 0
        while left > 0 and days < 30:
            days += 1
            for w in under:
                if left <= 0: break
                gold += w["per_rep_buy_writ"] * w["rep"]; left -= w["rep"]
        P("| %s | %s | %s (%d day%s) | %s |" % (st, format(need - 2000, ","), m(gold), days, "s" if days > 1 else "",
          m((need - 2000) * rc)))
    P()
    P("Cheapest writs right now (writ + item, per reputation):")
    P()
    P("| Writ asks for | Rep | Item | Made yourself | Writ | Writs sold a day | Per rep |")
    P("| --- | --- | --- | --- | --- | --- | --- |")
    for w in ws[:12]:
        P("| %s | %d | %s | %s | %s | %s | %s |" % (w["item_name"], w["rep"], m(w["item_price"]), m(w["made_cost"]),
          m(w["writ_price"]), w["writs_sold_day"], m(w["per_rep_buy_writ"])))
    P()

# ---------- 4. per profession
P("## 4. Profession by profession")
P()
P("Favor totals are for every recipe the profession's camp vendor sells. Gold is at the cheapest Favor price above.")
P()
rows = {hid: [r for r in H[hid]["recipes"]] for hid in H}
cat = {c: {r["id"]: r for r in rows_} for c, rows_ in CAT["camps"].items()}
for prof in PROFS:
    P("### %s" % prof)
    P()
    side = CAT["camps"]["Durotar Supply and Logistics"]
    mine = [r for r in side if r.get("prof") == prof and r.get("teaches")]
    by = collections.Counter("none" if r["standing"] == "Neutral" else r["standing"] for r in mine)
    fav = sum((r.get("wp") or {}).get("favor") or 0 for r in mine)
    trade = [r for r in mine if (r.get("makes") or {}).get("bind") in ("none", "equip", "use")]
    bop = [r for r in mine if (r.get("makes") or {}).get("bind") == "pickup"]
    ench = [r for r in mine if (r.get("makes") or {}).get("enchant")]
    P("- %d recipes (%s). All of them: %s Favor, about %s / %s (Horde / Alliance house)." % (len(mine),
      ", ".join("%d %s" % (by[k], "no standing" if k in ("none", "Neutral") else k) for k in sorted(by, key=lambda k: ORDER[k])),
      format(fav, ","), m(fav * H[114]["favor_gold"]), m(fav * H[110]["favor_gold"])))
    if bop: P("- %d make gear or items that bind on pickup: no auction house, only material demand." % len(bop))
    if ench: P("- %d are enchants: sold as a service, not on the auction house." % len(ench))
    if trade:
        P("- %d make things that trade:" % len(trade))
        P()
        P("| Makes | Standing | Favor | Price H / A | Sold a day H / A | Profit each H / A | Crafts to pay the Favor back H / A |")
        P("| --- | --- | --- | --- | --- | --- | --- |")
        byid = {hid: {r["id"]: r for r in rows[hid]} for hid in H}
        tr = []
        for r in trade:
            a, b = byid[114].get(r["id"]), byid[110].get(r["id"])
            if not a or not b: continue
            tr.append((max(a.get("profit") or -1e12, b.get("profit") or -1e12), a, b))
        for _, a, b in sorted(tr, key=lambda x: -x[0]):
            P("| %s | %s | %s | %s / %s | %s / %s | %s / %s | %s / %s |" % (a["makes_name"],
              a["standing"] if a["standing"] != "none" else "-", a["favor"] or "?", m(a["price"]), m(b["price"]),
              thin(a["sold_day"]), thin(b["sold_day"]), m(a.get("profit")), m(b.get("profit")),
              a.get("crafts_to_payback") or "-", b.get("crafts_to_payback") or "-"))
    notes = []
    for r in mine:
        if r.get("issue"): notes.append("%s: %s." % (r["name"], r["issue"]))
        if not r.get("wp"): notes.append("%s: sold at the camp in the game data, not on wow-professions (no Favor cost yet)." % r["name"])
        if not r["wolf_f"]: notes.append("%s: Wolf's sources don't list the camp vendor yet." % r["name"])
    for r in CAT["camps"]["Azeroth Commerce Authority"]:
        if r.get("prof") == prof and r.get("notes"): notes += ["%s (Alliance): %s." % (r["name"], n) for n in r["notes"]]
    for r in side:
        if r.get("prof") == prof and r.get("notes"): notes += ["%s (Horde): %s." % (r["name"], n) for n in r["notes"]]
    if notes:
        P()
        P("Data notes:")
        P()
        for n in notes[:12]: P("- " + n)
        if len(notes) > 12: P("- and %d more like these." % (len(notes) - 12))
    P()

# ---------- 5. investor view
P("## 5. What this puts on the auction house (the investor view)")
P()
for hid in (114, 110):
    h = H[hid]
    P("**%s**" % h["name"])
    P()
    busy = sorted(h["crates"], key=lambda r: -r["crates_sold_day"])[:6]
    P("- Crate fillers buy the cheapest bundle of each crate. The busiest crates and what they pull on:")
    for r in busy:
        gap = (" (the next bundle costs %d%% more, so this one has room to climb)" % round(r["gap"] * 100)) if r.get("gap") and r["gap"] >= 0.3 else ""
        P("  - %s, %s crates sold a day: %d %s%s" % (r["name"], format(round(r["crates_sold_day"]), ","), r["fill_qty"], r["fill_name"], gap))
    ws = sorted(h["writs"], key=lambda r: -r["writs_sold_day"])[:6]
    P("- Writ items: every writ sold is one more of its item wanted. Busiest: %s." % ", ".join(
        "%s (%s writs a day)" % (w["item_name"], w["writs_sold_day"]) for w in ws))
    P()
P("- Camp recipe outputs that trade are in section 4: the Alchemy potions and elixirs, Cooking smoothies, Engineering "
  "bombs and gadgets, two armor kits and two reagent bags.")
P()

# ---------- 6. other reputations
P("## 6. Other turn-in reputations (next part, not studied yet)")
P()
P("Factions whose standing gates items in the game data, by how many items:")
P()
oth = [("Theramore Expeditionary Force", 58), ("Darkspear Raiders", 58), ("Nightclaw Druids", 50), ("Cenarion Circle", 39),
       ("Thorium Brotherhood", 31), ("Argent Dawn", 28), ("Zandalar Tribe", 23), ("Gelkis Clan Centaur", 22),
       ("Timbermaw Hold", 19), ("The Watchers", 18), ("Magram Clan Centaur", 18), ("Brood of Nozdormu", 15),
       ("Kirin Tor", 9), ("Barkskin Burrow", 9), ("Earthen Ring", 8), ("Powderfuse", 6), ("Hydraxian Waterlords", 2)]
P(", ".join("%s %d" % x for x in oth) + ".")
