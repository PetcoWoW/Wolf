#!/usr/bin/env python3
"""The reputation study, step 2: check the Merchant's Favor catalog against Forever's own data.

  python3 tools/study/reps/catalog.py <forever-db checkout> > catalog.json

Reads:
  wp_raw.txt              wow-professions.com's recipe tables (profession | recipe | level | skill | Favor | standing)
  ForeverDB repitem       every item that needs a standing with a faction (the game's own ItemSparse), both camps
  ForeverDB qrep / qx     reputation each quest gives (writs, Shipping Label, Crate Return)
  ForeverDB_Full iinfo    how each item binds (1 pickup, 2 equip, 3 use, 4 quest)
  Data/Recipes.lua        what each recipe makes and from what
  WolfData/Sources.lua    which items Wolf already knows as Favor-vendor items (f=)
Writes one JSON with every camp item, what it makes, how that binds, and what wow-professions says it costs.
"""
import os, re, sys, json, collections
from lupa import LuaRuntime

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
FDB = sys.argv[1] if len(sys.argv) > 1 else "/tmp/forever-db"
CAMPS = {2586: "Azeroth Commerce Authority", 2587: "Durotar Supply and Logistics"}
# everyone at the two camps who sells for Merchant's Favor (ForeverDB repnpc + vend)
VENDORS = {2586: [256389, 256729, 256730, 256731, 256732, 256733, 256734, 256735, 256736, 256742],
           2587: [256384, 248196, 248197, 248198, 248199, 248200, 248201, 248202, 256400, 256672]}
STANDING = {3: "Neutral", 4: "Friendly", 5: "Honored", 6: "Revered", 7: "Exalted"}
PROF = {171: "Alchemy", 164: "Blacksmithing", 333: "Enchanting", 202: "Engineering", 165: "Leatherworking",
        197: "Tailoring", 185: "Cooking", 129: "First Aid"}
PREFIX = re.compile(r"^(Recipe|Pattern|Plans|Schematic|Formula|Manual|Design): ")

lua = LuaRuntime(unpack_returned_tuples=True)
for sub in ("ForeverDB", "ForeverDB_Full"):
    d = os.path.join(FDB, sub)
    for f in sorted(x for x in os.listdir(d) if x.endswith(".lua")):
        lua.execute(open(os.path.join(d, f), encoding="utf-8").read())
D = lua.globals().ForeverDB
FULL = lua.globals().ForeverDBFull

def item(i):
    v = D.item[i]
    return v and {"name": v[1], "quality": v[2], "reqLevel": v[3], "class": v[5], "sub": v[6],
                  "skill": v[10], "skillRank": v[11]}

def bind(i):
    v = FULL.iinfo[i] if FULL and FULL.iinfo else None
    return v and {0: "none", 1: "pickup", 2: "equip", 3: "use", 4: "quest"}.get(v[1], v[1])

# what Forever's recipes make
recipes = collections.defaultdict(list)  # (prof, name) -> [(rid, out, qty, mats)]
src = open(os.path.join(ROOT, "Data", "Recipes.lua"), encoding="utf-8").read()
for m in re.finditer(r'^\[(\d+)\]=\{(\d+),(\d+),([\d.]+),"((?:[^"\\]|\\.)*)"((?:,\d+,\d+)*)\}', src, re.M):
    nums = [int(x) for x in m[6].split(",") if x]
    recipes[(int(m[2]), m[5].replace('\\"', '"'))].append(
        (int(m[1]), int(m[3]), float(m[4]), {nums[i]: nums[i + 1] for i in range(0, len(nums), 2)}))

# Wolf's sources: items carrying f= (a Favor vendor)
srcs = open(os.path.join(ROOT, "WolfData", "Sources.lua"), encoding="utf-8").read()
wolf_f = set(int(x) for x in re.findall(r'\[(\d+)\]="[^"]*\bf=', srcs))

def key(n):
    """names the site and the game spell a little differently (Wristguard/Wristguards, Off Hand/Off-Hand)"""
    return re.sub(r"s\b", "", (n or "").replace("-", " ").lower())
rkey = {(p, key(n)): v for (p, n), v in recipes.items()}

# wow-professions rows
wp = {}
for line in open(os.path.join(HERE, "wp_raw.txt"), encoding="utf-8"):
    if line.startswith("#") or "|" not in line: continue
    p, n, lv, sk, fav, st = [x.strip() for x in line.split("|")]
    wp[(p, key(n))] = {"site_name": n, "level": None if lv == "-" else int(lv), "skill": int(sk), "favor": int(fav), "standing": st}

out = {"camps": {}, "quests": [], "unmatched_wp": []}
seen_wp = set()
for fid, fname in CAMPS.items():
    rows = []
    need = {}
    for st, ids in (D.repitem[fid] or {}).items():
        for _, iid in ids.items(): need[iid] = STANDING.get(st, st)
    sold = collections.defaultdict(list)
    for iid, vv in D.vend.items():
        for _, v in vv.items():
            if v in VENDORS[fid]: sold[int(iid)].append((D.npc[v] or {1: "?"})[1])
    for iid in sorted(set(sold) | set(need)):
            it = item(iid) or {"name": "?"}
            row = {"id": iid, "name": it["name"], "standing": need.get(iid, "none"), "bind": bind(iid),
                   "class": it.get("class"), "wolf_f": iid in wolf_f, "sold_by": sold.get(iid, [])}
            base = PREFIX.sub("", it["name"] or "")
            prof = PROF.get(it.get("skill"))
            row["prof"], row["teaches"] = prof, base if base != it["name"] else None
            if row["teaches"]:
                rs = recipes.get((it.get("skill"), base)) or rkey.get((it.get("skill"), key(base)))
                if rs:
                    rid, made, qty, mats = rs[0]
                    mi = item(made) or {"name": "?"}
                    row["recipe"] = rid
                    row["makes"] = {"id": made, "name": mi["name"], "qty": qty, "bind": bind(made),
                                    "class": mi.get("class"), "sub": mi.get("sub")}
                    row["mats"] = mats
                elif prof == "Enchanting" and base.startswith("Enchant "):
                    row["makes"] = {"enchant": True}
                else:
                    row["issue"] = "recipe not in Forever's recipe list"
                w = wp.get((prof, key(base)))
                if w:
                    row["wp"] = w
                    seen_wp.add((prof, key(base)))
                    if w["standing"] != "none" and w["standing"] != row["standing"]:
                        row.setdefault("notes", []).append("site says %s, the game %s" % (w["standing"], row["standing"]))
                    if w["standing"] == "none" and row["standing"] not in ("none", "Neutral"):
                        row.setdefault("notes", []).append("site says no standing, the game %s" % row["standing"])
            rows.append(row)
    out["camps"][fname] = sorted(rows, key=lambda r: (r.get("prof") or "~", r["name"]))
out["unmatched_wp"] = sorted("%s | %s" % (k[0], v["site_name"]) for k, v in wp.items() if k not in seen_wp)

# reputation per quest for both camps (writs, labels, crate returns)
qname = lambda q: (D.quest[q] or {1: "?"})[1]
for q, v in D.qrep.items():
    for f, r in v.items():
        if f in CAMPS:
            x = D.qx[q]
            objs = [o for _, o in x[10].items()] if x and x[10] else []
            out["quests"].append({"quest": int(q), "name": qname(q), "camp": CAMPS[f], "rep": r,
                                  "items": [{"id": o, "name": (item(o) or {"name": "?"})["name"]} for o in objs]})
out["quests"].sort(key=lambda r: (r["camp"], r["rep"], r["name"]))
out["source"] = {"forever_db": open(os.path.join(FDB, "ForeverDB", "ForeverDB.lua"), encoding="utf-8").read(200)
                 .split("build=\"")[1].split("\"")[0], "wp_read": "2026-12-13"}
json.dump(out, sys.stdout, indent=1)
