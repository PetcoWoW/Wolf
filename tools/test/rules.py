#!/usr/bin/env python3
# (Update 150) RULES.md and the code agree: every "RULE R<n>" tag in Wolf's code has a row in RULES.md, and every row
# that lives in Wolf's code (not the robot's, not removed) has its tag. A rule can't slip in unlisted, or linger listed
# after it's gone. Usage: python3 tools/test/rules.py [repo root]
import os, re, sys
root = sys.argv[1] if len(sys.argv) > 1 else "."
rows = {}
for line in open(os.path.join(root, "RULES.md"), encoding="utf-8"):
    m = re.match(r"^\| (R\d+) \| (.*?) \| (.*?) \| .*\| (\w[\w ]*?) \|\s*$", line)
    if m: rows[m.group(1)] = (m.group(3), m.group(4))
tags = {}
for d, dirs, files in os.walk(root):
    rel = os.path.relpath(d, root)
    dirs[:] = [x for x in dirs if not x.startswith(".") and not (rel == "." and x == "tools")]
    for f in files:
        if not f.endswith((".lua", ".cs")): continue
        p = os.path.join(d, f)
        for n, line in enumerate(open(p, encoding="utf-8", errors="replace"), 1):
            for m in re.finditer(r"RULE (R\d+)\b", line):
                tags.setdefault(m.group(1), []).append(f"{os.path.relpath(p, root)}:{n}")
bad = []
for r, where in tags.items():
    if r not in rows: bad.append(f"{r} is tagged at {', '.join(where)} but has no row in RULES.md")
    elif rows[r][1] == "Removed": bad.append(f"{r} is marked Removed in RULES.md but still tagged at {', '.join(where)}")
for r, (where, verdict) in rows.items():
    if where.startswith("robot") or verdict == "Removed": continue
    if r not in tags: bad.append(f"{r} ({where}) has a row in RULES.md but no RULE tag in the code")
    elif not any(w.startswith(where) for w in tags[r]): bad.append(f"{r} is tagged at {tags[r]}, RULES.md says {where}")
if bad:
    print("\n".join(bad)); sys.exit(1)
print(f"rules: {len(rows)} in RULES.md, {len(tags)} tagged in the code, all matching")
