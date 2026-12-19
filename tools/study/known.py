# (Update 160, Jay: "make sure that whatever we find they don't have") which farm sites already name a find: every
# page of tools/study/compendium.json marked check=true is read (once a day, by the sources job), its words kept,
# and each mob of the farm study and its best drops looked up in them. A name found on a page means that site
# knows it. Sites that sell gold or boosts stay off (check=false: Jay's rule).
# python3 tools/study/known.py tools/study/compendium.json /tmp/farmstudy.json /tmp/known.json [cache folder]
import html, json, os, re, sys, urllib.request

COMP, STUDY, OUT = sys.argv[1:4]
CACHE = sys.argv[4] if len(sys.argv) > 4 else None
UA = "Mozilla/5.0 (Wolf farm scout; github.com/PetcoWoW/Wolf)"

def words(raw):
    raw = re.sub(r"(?is)<(script|style)[^>]*>.*?</\1>", " ", raw)
    text = html.unescape(re.sub(r"<[^>]+>", " ", raw))
    return " " + re.sub(r"[^a-z0-9']+", " ", text.lower()) + " "

def read(url):
    if CACHE:
        f = os.path.join(CACHE, re.sub(r"[^A-Za-z0-9]+", "_", url)[:150] + ".html")
        if os.path.exists(f):
            return open(f, encoding="utf-8", errors="replace").read()
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=25) as r:
        return r.read().decode("utf-8", errors="replace")

comp = json.load(open(COMP))
pages = []  # (source name, kind, its words)
report = []
for s in comp["sources"]:
    if not s.get("check") or s.get("seller"):
        continue
    for url in s.get("urls", []):
        try:
            pages.append((s["name"], s.get("kind", "forever"), words(read(url))))
            report.append("ok    %s  %s" % (s["name"], url))
        except Exception as e:  # (a site down or refusing robots: that page counts as not read, said in the report)
            report.append("fail  %s  %s  (%s)" % (s["name"], url, str(e)[:80]))

def norm(name):
    return " " + re.sub(r"[^a-z0-9']+", " ", (name or "").lower()).strip() + " "

def who(name):
    n = norm(name)
    if len(n.strip()) < 4:
        return []
    out = []
    for src, kind, w in pages:
        # (a mob's name, singular or plural: "Deadwind Warlock" finds "Deadwind Warlocks")
        if n in w or n[:-1] + "s " in w or n[:-1] + "es " in w:
            if src not in [x[0] for x in out]:
                out.append((src, kind))
    return out

study = json.load(open(STUDY))
known = {"mobs": {}, "items": {}, "read": report}
for m in study["mobs"]:
    k = who(m["name"])
    if k:
        known["mobs"][m["name"]] = k
    for nb in m.get("notable") or []:
        if nb and nb[0] and nb[0] not in known["items"]:
            k = who(nb[0])
            if k:
                known["items"][nb[0]] = k
json.dump(known, open(OUT, "w"), indent=1)
print("\n".join(report))
print("pages read %d; mobs named somewhere %d, items %d" % (len(pages), len(known["mobs"]), len(known["items"])))
