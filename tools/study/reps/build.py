#!/usr/bin/env python3
"""The reputation study's data for Wolf (Update 136): Extra/Logic25.lua, FT.REPS.

  python3 tools/study/reps/build.py <catalog.json>

From the study's catalog (ForeverDB's camp vendors, standings and quest reputation; Favor costs from
wow-professions.com, read 2026-12-13). Prices are never baked in: Wolf prices every writ, item and crate in game.
"""
import os, sys, json

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
CAT = json.load(open(sys.argv[1], encoding="utf-8"))
OUT = os.path.join(ROOT, "Extra", "Logic25.lua")
SKILL = {"Alchemy": 171, "Blacksmithing": 164, "Enchanting": 333, "Engineering": 202, "Leatherworking": 165,
         "Tailoring": 197, "Cooking": 185}
STAND = {"none": 0, "Neutral": 0, "Friendly": 1, "Honored": 2, "Revered": 3, "Exalted": 4}
SIDES = {"Horde": "Durotar Supply and Logistics", "Alliance": "Azeroth Commerce Authority"}

def lstr(s): return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'

out = ["-- Wolf: a spare file (Update 136: the Reputation tab's data, made by tools/study/reps/build.py - don't edit by",
       "-- hand). The supply camps from the Merchant's Favor study: ForeverDB's camp vendors, standings and quest reputation",
       "-- (github.com/foreverfraddons/forever-db, GPL-3.0), Favor costs from wow-professions.com (read 2026-12-13).",
       "-- Prices are Wolf's own, in game.",
       "local _, FT = ...",
       "",
       "FT.REPS = {",
       "    v = 136,",
       "    -- the camps: faction, the Shipping Label, You're Hired! (3 crates) and Special Deliveries (3 writs) quests, with",
       "    -- the reputation each gives (the game's data)",
       "    camps = {",
       '        Horde = { fac = 2587, name = "Durotar Supply and Logistics", label = 98248, hired = 100361, special = 100363 },',
       '        Alliance = { fac = 2586, name = "Azeroth Commerce Authority", label = 98247, hired = 100360, special = 100362 },',
       "    },",
       "    questRep = { label = 2000, hired = 3000, special = 4000 },",
       "    -- the Forged Delivery Receipt (bought for 15 Favor at Friendly): an empty crate becomes 50 reputation",
       "    receipt = { item = 262902, favor = 15, rep = 50, need = 1 },",
       "    kodo = { item = 262766, favor = 6000, need = 4 },",
       "    -- each camp's recipe vendor by profession (skill line), and where the camp is",
       "    vendors = {",
       "        Horde = { [171] = 248196, [164] = 248197, [185] = 248198, [333] = 248199, [202] = 248200, [165] = 248201, [197] = 248202 },",
       "        Alliance = { [171] = 256729, [164] = 256730, [185] = 256731, [333] = 256732, [202] = 256733, [165] = 256734, [197] = 256735 },",
       "    },",
       "    vendorNames = {",
       "        [248196] = \"Apothecary Durelle\", [248197] = \"Gor'mak\", [248198] = \"Aza'bek\", [248199] = \"Beneris\", [248200] = \"Fizzlefuse\",",
       "        [248201] = \"Pawani\", [248202] = \"Jim'bek\", [256729] = \"Nina Surefire\", [256730] = \"Stondry Darkhammer\",",
       "        [256731] = \"Kalsey Sanden\", [256732] = \"Alynsia\", [256733] = \"Fritz Fizzle\", [256734] = \"Daniel Stitchsong\",",
       "        [256735] = \"Mivin Shadowweave\",",
       "    },",
       "    where = { Horde = { \"the Durotar camp, west of the Crossroads\", \"The Barrens\" }, Alliance = { \"the camp at Three Corners\", \"Redridge Mountains\" } },",
       "    -- the Craftsman's Writs (both camps): { quest, writ item, item it asks for, reputation }; each once, ever",
       "    -- (Blizzard's Dec 8, 2026 hotfix: no longer daily, and 175, 225 or 300 where they gave 75, 125 or 200)",
       "    writs = {"]
writs = sorted((q for q in CAT["quests"] if q["camp"] == SIDES["Horde"] and q["name"].startswith("Craftsman's Writ")),
               key=lambda q: q["quest"])
for q in writs:
    want = [i for i in q["items"] if "Writ" not in i["name"]][0]["id"]
    writ = [i for i in q["items"] if "Writ" in i["name"]][0]["id"]
    out.append("        { %d, %d, %d, %d }," % (q["quest"], writ, want, {75: 175, 125: 225, 200: 300}.get(q["rep"], q["rep"])))
out.append("    },")
out.append("    -- what each camp sells for Favor: [recipe item] = { profession's skill line, standing (0 none, 1 Friendly,")
out.append("    -- 2 Honored, 3 Revered, 4 Exalted), Favor (0 not known yet), item it makes (0 an enchant, none), skill needed")
out.append("    -- (0 not known yet), what it teaches }")
out.append("    sells = {")
n = {}
for side, camp in SIDES.items():
    out.append("        %s = {" % side)
    rows = []
    for r in CAT["camps"][camp]:
        if not r.get("prof") or not r.get("teaches"): continue
        favor = (r.get("wp") or {}).get("favor") or 0
        skill = (r.get("wp") or {}).get("skill") or 0
        makes = (r.get("makes") or {}).get("id") or 0
        rows.append("[%d]={%d,%d,%d,%d,%d,%s}" % (r["id"], SKILL[r["prof"]], STAND[r["standing"]], favor, makes, skill, lstr(r["teaches"])))
    n[side] = len(rows)
    for i in range(0, len(rows), 3):
        out.append("            " + ",".join(rows[i:i + 3]) + ",")
    out.append("        },")
out.append("    },")
out.append("}")
open(OUT, "w", encoding="utf-8").write("\n".join(out) + "\n")
print("%d writs, %s camp recipes -> %s" % (len(writs), n, OUT))
