#!/usr/bin/env python3
"""(all money in copper) The reputation study, step 3: what Merchant's Favor and camp reputation cost in gold, and what the camp's recipes
pay back, at the two houses Wolf's studies follow (Normal Horde 114, PvP Alliance 110).

  python3 tools/study/reps/price.py <catalog.json> <Feed.lua of a release> > prices.json

Prices are what items really sold for (the robot's 7 days) when 3+ sold, else the cheapest listing. Vendor materials
(thread, vials, flux, dye...) are left out, as in the leveling study: the game tells the addon what a merchant asks.
"""
import os, re, sys, json

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(HERE, "..", "leveling"))
CAT = json.load(open(sys.argv[1], encoding="utf-8"))
FEED = sys.argv[2]
HOUSES = {114: "Normal Horde", 110: "PvP Alliance"}
CAMP = {114: "Durotar Supply and Logistics", 110: "Azeroth Commerce Authority"}
VENDOR_MATS = {2320, 2321, 4291, 8343, 14341, 3371, 3372, 8925, 18256, 2324, 2325, 2604, 2605, 4340, 4341, 4342,
               6260, 2880, 3466, 2678, 2692, 3713, 4399, 4400, 6217, 6338, 11291, 159, 1179, 3857, 17020, 17034, 17035,
               10290, 6530, 4289}
# reputation from Neutral 0 to each standing (the game's 3,000 / 6,000 / 12,000 / 21,000 steps)
TO = {"none": 0, "Neutral": 0, "Friendly": 3000, "Honored": 9000, "Revered": 21000, "Exalted": 42000}

def b36(s): return int(s, 36) if s else None
NAMES = {}
for c in CAT["camps"].values():
    for r in c: NAMES[r["id"]] = r["name"]
NAMES.update({int(k): v for k, v in json.load(open(os.path.join(HERE, "names.json"), encoding="utf-8")).items()})
text = open(FEED, encoding="utf-8").read()
stamp = {}
price = {}
for hid in HOUSES:
    m = re.search(r"\[%d\] = \{ t = (\d+).*?data = \"([^\"]*)\"" % hid, text, re.S)
    stamp[hid] = int(m[1])
    d = {}
    for e in m[2].split(";"):
        if not e: continue
        i, rest = e.split("=")
        f = rest.split(",")
        p, q, n, sold, value, hours = (b36(x) for x in f[:6])
        d[int(i)] = {"p": p, "q": q or 0, "sold": sold or 0, "avg": (value / sold) if sold else None}
    price[hid] = d

def market(hid, iid):
    e = price[hid].get(iid)
    if not e: return None, "none listed", 0
    per_day = e["sold"] / 7
    if e["sold"] >= 3 and e["avg"]: return e["avg"], "sold", per_day
    if e["p"]: return e["p"], ("listed" if e["q"] >= 5 else "thin"), per_day
    return None, "none listed", per_day

# what each item costs made from its recipe (one level deep: bars, bolts, leather)
src = open(os.path.join(ROOT, "Data", "Recipes.lua"), encoding="utf-8").read()
made_by = {}
for m in re.finditer(r'^\[(\d+)\]=\{(\d+),(\d+),([\d.]+),"((?:[^"\\]|\\.)*)"((?:,\d+,\d+)*)\}', src, re.M):
    nums = [int(x) for x in m[6].split(",") if x]
    made_by.setdefault(int(m[3]), (float(m[4]), {nums[i]: nums[i + 1] for i in range(0, len(nums), 2)}))

def mats_cost(hid, mats, depth=0):
    total, missing = 0, []
    for iid, n in mats.items():
        if iid in VENDOR_MATS: continue
        u = unit(hid, iid, depth + 1)
        if u is None: missing.append(iid); continue
        total += u * n
    return total, missing

def unit(hid, iid, depth=0):
    p, _, _ = market(hid, iid)
    if depth < 2 and iid in made_by:
        qty, mats = made_by[iid]
        c, miss = mats_cost(hid, mats, depth)
        if not miss and (p is None or c / qty < p): return c / qty
    return p

def g(c): return None if c is None else int(round(c))   # copper

out = {"houses": {}, "feed_time": stamp}
import importlib.util
spec = importlib.util.spec_from_file_location("crates", os.path.join(HERE, "crates.py"))
crates = importlib.util.module_from_spec(spec); spec.loader.exec_module(crates)

for hid, hname in HOUSES.items():
    H = {"name": hname, "camp": CAMP[hid]}
    # -- A. gold per Merchant's Favor, crate by crate
    rows = []
    for cid, cname, tier, qual, bundles in crates.DATA:
        favor = crates.FAVOR[tier][qual - 1]
        fills = []
        for iid, n in bundles:
            u, how, _ = market(hid, iid)
            fills.append({"id": iid, "qty": n, "cost": u * n if u else None, "how": how})
        fills.sort(key=lambda f: f["cost"] if f["cost"] is not None else 1e18)
        cp, chow, cday = market(hid, cid)
        best = fills[0]
        r = {"crate": cid, "name": cname, "tier": tier, "favor": favor, "crate_price": g(cp), "crate_how": chow,
             "crates_sold_day": round(cday, 1), "fill": best["id"], "fill_name": NAMES.get(best["id"]), "fill_qty": best["qty"], "fill_cost": g(best["cost"]),
             "fill_how": best["how"]}
        if best["cost"] is not None:
            r["per_favor_have_crate"] = g(best["cost"] / favor)
            if cp: r["per_favor_buy_crate"] = g((cp + best["cost"]) / favor)
        if len(fills) > 1 and fills[1]["cost"] and best["cost"]:
            r["next_fill"] = fills[1]["id"]; r["gap"] = round(fills[1]["cost"] / best["cost"] - 1, 2)
        rows.append(r)
    rows.sort(key=lambda r: r.get("per_favor_buy_crate") or 1e9)
    H["crates"] = rows
    buy = [r["per_favor_buy_crate"] for r in rows if r.get("per_favor_buy_crate")]
    H["favor_gold"] = min(buy) if buy else None   # the cheapest gold per Favor buying crate and fill
    # -- B. gold per reputation: writs (buy the writ and the item), and the Forged Delivery Receipt
    writs = []
    for q in CAT["quests"]:
        if q["camp"] != CAMP[hid] or not q["name"].startswith("Craftsman's Writ"): continue
        want = [i for i in q["items"] if "Writ" not in i["name"]][0]
        writ = [i for i in q["items"] if "Writ" in i["name"]][0]
        ip, ihow, iday = market(hid, want["id"])
        mk = None
        if want["id"] in made_by:
            qty, mats = made_by[want["id"]]
            c, miss = mats_cost(hid, mats)
            if not miss: mk = c / qty
        wp, whow, wday = market(hid, writ["id"])
        item_cost = min(x for x in (ip, mk) if x is not None) if (ip or mk) else None
        r = {"quest": q["quest"], "item": want["id"], "item_name": want["name"], "rep": q["rep"],
             "item_price": g(ip), "item_how": ihow, "item_sold_day": round(iday, 1), "made_cost": g(mk),
             "writ": writ["id"], "writ_price": g(wp), "writ_how": whow, "writs_sold_day": round(wday, 1)}
        if item_cost is not None:
            r["per_rep_have_writ"] = round(item_cost / q["rep"], 1)
            if wp: r["per_rep_buy_writ"] = round((item_cost + wp) / q["rep"], 1)
        writs.append(r)
    writs.sort(key=lambda r: r.get("per_rep_buy_writ") or 1e9)
    H["writs"] = writs
    empties = [r for r in rows if r["crate_price"]]
    cheapest_crate = min(empties, key=lambda r: r["crate_price"]) if empties else None
    if H["favor_gold"] and cheapest_crate:
        H["receipt"] = {"favor": 15, "crate": cheapest_crate["crate"], "crate_price": cheapest_crate["crate_price"],
                        "per_rep": round((15 * H["favor_gold"] + cheapest_crate["crate_price"]) / 50, 1)}
    # -- C. what each camp recipe pays back
    rec = []
    for row in CAT["camps"][CAMP[hid]]:
        mk = row.get("makes") or {}
        if not mk.get("id"): continue
        tradeable = mk.get("bind") in ("none", "equip", "use", None) and mk.get("bind") != "pickup"
        p, how, day = market(hid, mk["id"])
        c, miss = mats_cost(hid, {int(k): v for k, v in (row.get("mats") or {}).items()})
        r = {"id": row["id"], "recipe": row["name"], "prof": row["prof"], "standing": row["standing"],
             "favor": (row.get("wp") or {}).get("favor"), "makes": mk["id"], "makes_name": mk["name"], "qty": mk["qty"],
             "bind": mk.get("bind"), "tradeable": tradeable, "price": g(p), "how": how, "sold_day": round(day, 1),
             "mats": g(c) if not miss else None, "mats_missing": miss}
        if tradeable and p and not miss:
            r["profit"] = g(p * mk["qty"] * 0.95 - c)   # the 5% auction house cut
            if r["favor"] and H["favor_gold"] and r["profit"] and r["profit"] > 0:
                r["unlock_gold"] = int(r["favor"] * H["favor_gold"])
                r["crafts_to_payback"] = round(r["unlock_gold"] / r["profit"], 1)
        rec.append(r)
    H["recipes"] = rec
    out["houses"][hid] = H
json.dump(out, sys.stdout, indent=1)
