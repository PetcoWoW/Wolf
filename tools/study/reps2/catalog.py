#!/usr/bin/env python3
"""The other reputations study, step 1: every quest you can repeat that takes items and gives reputation, from the
game's data (ForeverDB), with the item counts and reputation limits from the server database (cMaNGOS classic-db,
which ForeverDB's quests were built from), and each faction's reward items by standing.

  python3 catalog.py <forever-db folder> <ClassicDB_*.sql.gz> > catalog.json

Reputation per turn-in is ForeverDB's (the server databases, then what Questicus saw in WoW Forever). Item counts and
"repeat until" limits are the classic server's: ForeverDB keeps which items a quest wants, not how many. Where the
two databases give a quest different reputation, both are kept.
"""
import os, sys, json
from lupa import LuaRuntime

FDB, DUMP = sys.argv[1], sys.argv[2]
sys.path.insert(0, os.path.join(FDB, "tools"))
from sqldump import read_tables, Table  # noqa: E402

lua = LuaRuntime(unpack_returned_tuples=True)
for d in ("ForeverDB", "ForeverDB_Full"):
    p = os.path.join(FDB, d)
    for f in sorted(x for x in os.listdir(p) if x.endswith(".lua")):
        lua.execute(open(os.path.join(p, f), encoding="utf-8").read())
G = lua.globals()
D, X = G.ForeverDB, G.ForeverDBFull


def py(v, depth=0):
    if hasattr(v, "items") and depth < 8:
        return {k: py(x, depth + 1) for k, x in v.items()}
    return v


def lst(v):
    v = py(v) or {}
    return [v[k] for k in sorted(v)] if isinstance(v, dict) else []


T = read_tables([DUMP], ["quest_template"])
qt = Table(T["quest_template"])
C = {n: qt.col(n) for n in qt.cols}
cm = {}
for r in qt.rows:
    g = lambda n: r[qt.col(n)]  # noqa: E731
    items = [[g("reqitemid%d" % k), g("reqitemcount%d" % k)] for k in range(1, 5) if g("reqitemid%d" % k)]
    reps = {g("rewrepfaction%d" % k): g("rewrepvalue%d" % k) for k in range(1, 6) if g("rewrepfaction%d" % k)}
    cm[g("entry")] = {"items": items, "sf": g("specialflags"), "minrep": [g("requiredminrepfaction"), g("requiredminrepvalue")],
                      "maxrep": [g("requiredmaxrepfaction"), g("requiredmaxrepvalue")], "races": g("requiredraces"),
                      "lvl": g("minlevel"), "rep": reps}

# counts the classic server doesn't have (WoW Forever's own quests): Wowhead's Forever database, read 2026-12-13
FOREVER_COUNTS = {92811: {254432: 5}, 92812: {254432: 5}}
FAC = py(D.rfac)
FACI = py(D.rfaci) or {}
BYNAME = {v: k for k, v in FAC.items()}
STAND = {3: "Neutral", 4: "Friendly", 5: "Honored", 6: "Revered", 7: "Exalted"}
ALLIANCE, HORDE = 1 | 4 | 8 | 64, 2 | 16 | 32 | 128


def item_info(i):
    it = D.item[i]
    inf = X.iinfo[i] if X.iinfo else None
    bond = inf[1] if inf else None
    return {"id": i, "name": it[1] if it else "?", "q": it[2] if it else None, "lvl": it[4] if it else None,
            "bond": bond}


items = {}
quests = []
for q, rr in D.qrep.items():
    x = D.qx[q]
    if not x or not x[10] or D.qgone[q]:
        continue
    rep = {}
    for f, v in py(rr).items():
        f = f if isinstance(f, int) else (int(f) if str(f).isdigit() else BYNAME.get(f))
        if f and v and v > 0:
            rep[f] = v
    if not rep:
        continue
    c = cm.get(q)
    repeat = bool(((x[13] or 0) & 1) or (c and c["sf"] & 1))
    if not repeat:
        continue
    want = lst(x[10])
    counts = {i: n for i, n in (c["items"] if c else [])}
    counts.update(FOREVER_COUNTS.get(q, {}))
    races = (c and c["races"]) or x[1] or 0
    side = "both" if not races else ("Alliance" if races & ALLIANCE and not races & HORDE else
                                     ("Horde" if races & HORDE and not races & ALLIANCE else "both"))
    for i in want + ([x[18]] if x[18] else []):
        if i not in items:
            items[i] = item_info(i)
    quests.append({
        "q": q, "name": D.quest[q][1] if D.quest[q] else "?", "rep": rep,
        "rep_classic": {int(k): v for k, v in (c["rep"] if c else {}).items()},
        "items": [[i, counts.get(i)] for i in want],
        "counts_from": "classic server" if c else ("Wowhead (Forever)" if q in FOREVER_COUNTS else None),
        "minrep": c["minrep"] if c and c["minrep"][0] else None,
        "maxrep": c["maxrep"] if c and c["maxrep"][0] else None,
        "side": side, "lvl": (c and c["lvl"]) or (D.quest[q][3] if D.quest[q] else None),
        "giver": lst(D.qg[q]) if D.qg[q] else [],
        "starts_from": x[18],
        "text": (py(X.qtext[q]) or {}).get("o") if X.qtext and X.qtext[q] else None,
    })

# each faction's rewards by standing (the items its quartermasters sell)
rewards = {}
for f, by in (py(D.repitem) or {}).items():
    out = {}
    for st, ids in by.items():
        ids = list(ids.values()) if isinstance(ids, dict) else ids
        out[STAND.get(st, str(st))] = ids
        for i in ids:
            if i not in items:
                items[i] = item_info(i)
    rewards[int(f)] = out

# what a reward recipe makes (Wolf's Data/Recipes.lua: the recipe item -> its recipe -> the item made and materials)
import re  # noqa: E402
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
rsrc = open(os.path.join(ROOT, "Data", "Recipes.lua"), encoding="utf-8").read()
by_name = {}
for m in re.finditer(r'^\[(\d+)\]=\{(\d+),(\d+),([\d.]+),"((?:[^"\\]|\\.)*)"((?:,\d+,\d+)*)\}', rsrc, re.M):
    nums = [int(x) for x in m[6].split(",") if x]
    by_name.setdefault(m[5].lower(), {"skill": int(m[2]), "makes": int(m[3]), "qty": float(m[4]),
                                      "mats": {nums[i]: nums[i + 1] for i in range(0, len(nums), 2)}})
teaches = {}
blk = rsrc[rsrc.index("FT.RECIPE_ITEMS = {"):]
for m in re.finditer(r'^\["((?:[^"\\]|\\.)*)"\]=\{([\d,]+)\}', blk, re.M):
    for i in m[2].split(","):
        if i: teaches[int(i)] = m[1]
makes = {}
for f, by in rewards.items():
    for st, ids in by.items():
        for i in ids:
            n = teaches.get(i)
            r = by_name.get(n) if n else None
            if r:
                makes[i] = dict(r, recipe=n)
                if r["makes"] not in items:
                    items[r["makes"]] = item_info(r["makes"])

facs = sorted({f for q in quests for f in q["rep"]})
json.dump({"factions": {f: {"name": FAC.get(f), "info": FACI.get(f)} for f in facs},
           "quests": quests, "rewards": rewards, "makes": makes, "items": items}, sys.stdout, indent=0, default=str)
