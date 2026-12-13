#!/usr/bin/env python3
"""(money in copper) The other reputations study, step 2: what each repeatable turn-in costs in gold per reputation,
the gold to reach each standing buying the cheapest turn-in that still counts, and what each faction's rewards sell
for. Same two houses and the same price rule as the Merchant's Favor study.

  python3 price.py <catalog.json> <Feed.lua of a release> > prices.json

An item's price is what it really sold for over 7 days (3+ sales), else the cheapest listing; a crafted item with
no price is costed from its materials (one level, Wolf's Data/Recipes.lua). A turn-in is "buyable" when every item
it wants trades and has a price. Vendor materials (coal, thread, flux...) are left out of costs.
"""
import os, re, sys, json

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
CAT = json.load(open(sys.argv[1], encoding="utf-8"))
FEED = sys.argv[2]
HOUSES = {114: ("Normal Horde", "Horde"), 110: ("PvP Alliance", "Alliance")}
VENDOR_MATS = {2320, 2321, 4291, 8343, 14341, 3371, 3372, 8925, 18256, 2324, 2325, 2604, 2605, 4340, 4341, 4342,
               6260, 2880, 3466, 2678, 2692, 3713, 4399, 4400, 6217, 6338, 11291, 159, 1179, 3857, 17020, 17034,
               17035, 10290, 6530, 4289}
# reputation from Neutral 0 (the game's steps)
AT = [("Friendly", 3000), ("Honored", 9000), ("Revered", 21000), ("Exalted", 42000)]
BOUND = {1, 4}   # binds when picked up, quest item
# quests whose giver only deals with you at Friendly (Classic's Lokhtos Darkbargainer, Thorium Brotherhood): the game
# data puts no standing on them
FRIENDLY_NPC = {6642, 6643, 6644, 6645, 6646}


def b36(s): return int(s, 36) if s else None


text = open(FEED, encoding="utf-8").read()
stamp, price = {}, {}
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


src = open(os.path.join(ROOT, "Data", "Recipes.lua"), encoding="utf-8").read()
made_by = {}
for m in re.finditer(r'^\[(\d+)\]=\{(\d+),(\d+),([\d.]+),"((?:[^"\\]|\\.)*)"((?:,\d+,\d+)*)\}', src, re.M):
    nums = [int(x) for x in m[6].split(",") if x]
    made_by.setdefault(int(m[3]), (float(m[4]), {nums[i]: nums[i + 1] for i in range(0, len(nums), 2)}))


def unit(hid, iid, depth=0):
    """(price, how): the market, or its materials when it has no price"""
    p, how, _ = market(hid, iid)
    if depth < 2 and iid in made_by:
        qty, mats = made_by[iid]
        total, miss = 0, False
        for m, n in mats.items():
            if m in VENDOR_MATS: continue
            u, _ = unit(hid, m, depth + 1)
            if u is None: miss = True; break
            total += u * n
        # (only when nobody sells it: a made price under the market is often a cooldown - Mooncloth, transmutes)
        if not miss and p is None: return total / qty, "made"
    return p, how


ITEMS = {int(k): v for k, v in CAT["items"].items()}
NAME = lambda i: ITEMS.get(i, {}).get("name", "?")  # noqa: E731
out = {"feed_time": stamp, "houses": {}}
for hid, (hname, side) in HOUSES.items():
    H = {"name": hname, "side": side, "factions": {}}
    for fk, fi in CAT["factions"].items():
        f = int(fk)
        rows = []
        for q in CAT["quests"]:
            rep = q["rep"].get(fk) or q["rep"].get(f)
            if not rep or q["side"] not in ("both", side): continue
            cost, how, ok, bound, parts, unknown, starter = 0, [], True, False, [], False, False
            want = list(q["items"])
            # a quest started by an item (a writ): that item is part of the price
            if q.get("starts_from") and q["starts_from"] not in [i for i, _ in want]:
                want.append([q["starts_from"], 1])
            for iid, n in want:
                if n is None:
                    unknown = True; n = 1
                if iid in VENDOR_MATS:
                    parts.append({"id": iid, "n": n, "vendor": True}); continue
                info = ITEMS.get(iid, {})
                # (Cenarion Circle's task briefings: a free drop that starts the quest, not something you buy)
                if info.get("bond") in BOUND and "Task Briefing" in (info.get("name") or ""):
                    parts.append({"id": iid, "n": n, "starter": True}); starter = True; continue
                if info.get("bond") in BOUND: bound = True
                u, h = unit(hid, iid)
                _, _, day = market(hid, iid)
                parts.append({"id": iid, "n": n, "unit": None if u is None else int(round(u)), "how": h,
                              "sold_day": round(day, 1), "bond": info.get("bond")})
                if u is None: ok = False
                else: cost += u * n
            lo = q["minrep"][1] if q.get("minrep") and str(q["minrep"][0]) == fk else None
            hi = q["maxrep"][1] if q.get("maxrep") and str(q["maxrep"][0]) == fk else None
            if lo is not None and lo <= 1: lo = None   # (Neutral: where everyone starts)
            if lo is None and q["q"] in FRIENDLY_NPC: lo = 3000
            # a limit on another faction (the goblin towns' "while you're hated by them" quests): not a way up
            other = [x for x in (q.get("minrep"), q.get("maxrep")) if x and str(x[0]) != fk]
            # (only while hated: "until 0" - a way back to Neutral, not up)
            repair = hi is not None and hi <= 0
            r = {"q": q["q"], "name": q["name"], "rep": rep, "rep_classic": q["rep_classic"].get(fk),
                 "items": parts, "from": lo, "until": hi, "counts": q["counts_from"], "unknown_count": unknown,
                 "other_limit": other or None, "repair": repair,
                 "buyable": ok and not bound and not unknown and not other and not repair and not starter,
                 "with_drop": ok and starter and not bound and not unknown, "bound": bound}
            if ok: r["cost"] = int(round(cost)); r["per_rep"] = round(cost / rep, 1)
            rows.append(r)
        if not rows: continue
        rows.sort(key=lambda r: (not r["buyable"], r.get("per_rep") or 1e12))
        # gold to each standing: always the cheapest buyable turn-in that still counts at that reputation
        path, rep, gold, n = [], 0, 0, 0
        buy = [r for r in rows if r["buyable"] and r.get("per_rep")]
        for st, goal in AT:
            while rep < goal:
                ok = [r for r in buy if (r["from"] is None or rep >= r["from"]) and (r["until"] is None or rep <= r["until"])]
                if not ok: break
                r = ok[0]
                k = -(-(min(goal, (r["until"] or 10 ** 9) + 1) - rep) // r["rep"])
                rep += k * r["rep"]; gold += k * r["cost"]; n += k
            farmed = rep < goal
            if farmed and any(r["bound"] for r in rows):
                rep = goal   # (a step only farmed items climb: counted as farmed, and the gold goes on from there)
            path.append({"standing": st, "reached": rep >= goal, "farmed": farmed, "gold": int(gold), "turnins": n})
            if rep < goal: break
        # the rewards, by standing
        rew = []
        for st, ids in (CAT["rewards"].get(fk) or {}).items():
            for i in ids:
                info = ITEMS.get(i, {})
                p, how, day = market(hid, i)
                row = {"standing": st, "id": i, "name": info.get("name"), "bond": info.get("bond"),
                       "price": None if p is None else int(round(p)), "how": how, "sold_day": round(day, 1)}
                mk = CAT["makes"].get(str(i))
                if mk:
                    out_id = mk["makes"]
                    op, ohow, oday = market(hid, out_id)
                    c, miss = 0, False
                    for mid, n in mk["mats"].items():
                        mid = int(mid)
                        if mid in VENDOR_MATS: continue
                        u, _ = unit(hid, mid, 1)
                        if u is None: miss = True; break
                        c += u * n
                    ob = ITEMS.get(out_id, {}).get("bond")
                    row["makes"] = {"id": out_id, "name": NAME(out_id), "bond": ob, "price": None if op is None else int(round(op)),
                                    "how": ohow, "sold_day": round(oday, 1), "mats": None if miss else int(round(c))}
                    if op and not miss and ob not in BOUND:
                        row["makes"]["profit"] = int(round(op * mk["qty"] * 0.95 - c))
                rew.append(row)
        H["factions"][fk] = {"name": fi["name"], "turnins": rows, "path": path, "rewards": rew}
    out["houses"][hid] = H
json.dump(out, sys.stdout, indent=0)
