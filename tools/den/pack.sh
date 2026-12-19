#!/usr/bin/env bash
# Wolf's Den, packed: tools/den/pack.sh <out dir> [prices file] [version]
# <out dir>/WolfDen: the TOC, the recipes (Wolf's Data/Recipes.lua, as WolfDen.RECIPE_DB), the prices' index (the
# robot's FEED_DEN_OUT file; without one, the empty Prices.lua), its loader (Load.lua) and Wolf's logo.
# (Update 150) and each piece the robot wrote beside the index (WolfDen_US_PvP.lua...) as its own load-on-demand addon,
# <out dir>/WolfDen_US_PvP - unless DEN_PIECES=0 (the companion's zip: the index alone)
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
OUT=$1; PRICES=${2:-}; VERSION=${3:-}
rm -rf "$OUT/WolfDen" && mkdir -p "$OUT/WolfDen"
cp "$ROOT/WolfDen/WolfDen.toc" "$ROOT/WolfDen/Prices.lua" "$ROOT/WolfDen/Load.lua" "$OUT/WolfDen/"
rm -rf "$OUT"/WolfDen_*
for ext in tga blp png; do [ -f "$ROOT/media/logo.$ext" ] && cp "$ROOT/media/logo.$ext" "$OUT/WolfDen/logo.$ext"; done
python3 - "$ROOT/Data/Recipes.lua" "$OUT/WolfDen/Recipes.lua" <<'PY'
import sys
s = open(sys.argv[1], encoding="utf-8").read()
import re
head = "local ADDON, FT = ...\n"
assert s.count(head) == 1, "Data/Recipes.lua: its start isn't what it was"
s = s.replace(head, "WolfDen = WolfDen or {}\n")
# its tables (RECIPE_DB, ENCHANT_DB, RECIPE_ITEMS): each FT.X = { at a line's start becomes WolfDen.X = {
s, n = re.subn(r"(?m)^FT\.([A-Z_]+) = \{", r"WolfDen.\1 = {", s)
assert n >= 1 and "FT." not in s, "Data/Recipes.lua: something besides its tables uses FT"
s = s.replace("-- Wolf of Booty Bay: every crafting recipe", "-- Wolf's Den: every crafting recipe", 1)
open(sys.argv[2], "w", encoding="utf-8").write(s)
PY
if [ -n "$PRICES" ]; then
  grep -q '^WolfDen.FEED = {$' "$PRICES" || { echo "pack: $PRICES isn't a Den price file" >&2; exit 1; }
  cp "$PRICES" "$OUT/WolfDen/Prices.lua"
fi
if [ -n "$VERSION" ]; then sed -i "s/^## Version: .*/## Version: $VERSION/" "$OUT/WolfDen/WolfDen.toc"; fi
if [ -n "$PRICES" ] && [ "${DEN_PIECES:-1}" != 0 ]; then
  INTERFACE=$(grep -m1 '^## Interface:' "$ROOT/WolfDen/WolfDen.toc" | sed 's/^## Interface: *//; s/\r//')
  for piece in "$(dirname "$PRICES")"/WolfDen_*.lua; do
    [ -f "$piece" ] || continue
    name=$(basename "$piece" .lua)
    case "$name" in WolfDen_[A-Z][A-Z]_PvP|WolfDen_[A-Z][A-Z]_Normal|WolfDen_[A-Z][A-Z]_RP|WolfDen_[A-Z][A-Z]_RPPvP) ;; *) echo "pack: $name isn't a Den piece" >&2; exit 1;; esac
    grep -q '^WolfDen.PIECE = {$' "$piece" || { echo "pack: $piece isn't a Den piece" >&2; exit 1; }
    words=$(echo "$name" | sed 's/^WolfDen_//; s/_RPPvP$/ RP-PvP/; s/_/ /')
    mkdir -p "$OUT/$name"
    cp "$piece" "$OUT/$name/Prices.lua"
    {
      echo "## Interface: $INTERFACE"
      echo "## Title: |cfff0b90bWolf|r's Den: $words prices"
      echo "## Notes: The $words auction houses' prices for Wolf. Wolf's Den loads it only for $words characters, so you can leave it on."
      # (Update 158, Jay: "when people are picking what server AH info they want, disabling one seems to disable them
      # all") the game groups addons whose names share a start (WolfDen, WolfDen_US_PvP...) under one entry in its
      # AddOns list; each piece names itself as its own group, so each is its own line to turn on or off
      echo "## Group: $name"
      echo "## Version: ${VERSION:-0}"
      echo "## Author: PetcoWoW"
      echo "## X-License: All Rights Reserved"
      echo "## LoadOnDemand: 1"
      echo "## IconTexture: Interface\\AddOns\\WolfDen\\logo"
      echo "## Category: Auction/Economy"
      echo ""
      echo "Prices.lua"
    } > "$OUT/$name/$name.toc"
  done
fi
echo "packed $OUT/WolfDen ($(du -sk "$OUT/WolfDen" | cut -f1) KB)"
