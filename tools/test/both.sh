#!/usr/bin/env bash
# (the cleanup, Dec 2026) The load test on both builds at once - Wolf, and the CurseForge build (tools/curseforge/
# public.py, with Wolf's Den) - one per CPU core. About 3 minutes for everything.
#   bash tools/test/both.sh                    every step
#   bash tools/test/both.sh "step,another"     only those steps (a few seconds)
#   WOLF_GOLDEN=1 bash tools/test/both.sh ...  rewrite the golden files from this run (Wolf's)
# Prints each build's errors and its slowest steps; exit 1 if either has an error.
cd "$(dirname "$0")/../.." || exit 1
REPO=$(pwd)
# (Update 150) RULES.md and the RULE tags in the code agree: a mismatch stops here
python3 tools/test/rules.py . || exit 1
T=$(mktemp -d)
npm ls --prefix "$T/n" luaparse >/dev/null 2>&1 || npm i --silent --prefix "$T/n" luaparse >/dev/null 2>&1
# (Update 170, the update audit) the lints that catch what reached Jay's game: a short local read as a global ("attempt
# to call global 'P'"), several locals from one and/or (always nil), characters the game's fonts draw as squares
for lint in audit multret glyphs; do
  out=$(LUAPARSE="$T/n/node_modules/luaparse" node tools/test/$lint.js . 2>&1); code=$?
  if [[ $code -ne 0 ]] || { [[ $lint != audit ]] && echo "$out" | grep -qE ":[0-9]+:"; }; then
    echo "$lint:"; echo "$out" | grep -E "SUSPICIOUS|USED BEFORE|UNEXPECTED|:[0-9]+:" | head -20; exit 1
  fi
done
python3 -c "import lupa" 2>/dev/null || pip install -q lupa --break-system-packages >/dev/null 2>&1
gunzip -c tools/test/feeds/hourly.lua.gz > "$T/hourly.lua"
gunzip -c tools/test/feeds/base.lua.gz > "$T/base.lua"
mkdir -p "$T/W"
git ls-files -co --exclude-standard | grep -v '\.new$' | tar -cf - -T - 2>/dev/null | (cd "$T/W" && tar -xf -)
cp -r "$T/W" "$T/B"
python3 "$T/W/tools/curseforge/public.py" "$T/B" >/dev/null
bash "$T/W/tools/den/pack.sh" "$T/den" >/dev/null
start=$(date +%s)
for v in W B; do
  ( WOLF_MS_SLACK=2 WOLF_DEN=$([ $v = B ] && echo "$T/den") WOLF_ONLY="$1" WOLF_SLOW=${WOLF_SLOW:-5} \
    python3 "$T/$v/tools/test/loadtest.py" "$T/$v" "$T/hourly.lua" "$T/base.lua" > "$T/out$v" 2>&1 ) &
done
# (Update 119) login memory and frames, as the game's memory list sees them: the peak with garbage, the slowest frame
if [[ -z "$1" ]]; then
  ( python3 "$T/W/tools/test/memtest.py" "$T/W" "$T/hourly.lua" --seconds 120 --top 0 \
      --budget-held 36000 --budget-peak 75000 --budget-frame "${WOLF_FRAME:-40}" > "$T/outM" 2>&1; echo "exit $?" >> "$T/outM" ) &
  # (Update 183) a CurseForge player's login with only the Den, in every state it can be in; and a farming run (each
  # loot's frames, what Wolf makes)
  ( python3 "$T/W/tools/test/dentest.py" "$T/B" "$T/hourly.lua" > "$T/outD" 2>&1; echo "exit $?" >> "$T/outD" ) &
  # (Update 185) the next hour loaded with no /reload: the same as a /reload, and everything that can go wrong with it
  ( python3 "$T/W/tools/test/hourtest.py" "$T/W" "$T/hourly.lua" --fuzz 40 > "$T/outH" 2>&1; echo "exit $?" >> "$T/outH" ) &
  ( python3 "$T/W/tools/test/memtest.py" "$T/W" "$T/hourly.lua" --seconds 330 --farm 22 --transfer --top 0 --budget-loot 40 \
      > "$T/outF" 2>&1; echo "exit $?" >> "$T/outF" ) &
  # (Update 167, Jay: "Wolf is climbing a lot in memory/fps drop usage after AH") a login and a visit to the auction
  # house - a full scan of 40,000 listings, a minute of sniping - and what Wolf makes (throwaway the game cleans up)
  ( python3 "$T/W/tools/test/memtest.py" "$T/W" "$T/hourly.lua" --seconds 180 --ah 1 --made --top 0 \
      --budget-made 110 > "$T/outA" 2>&1; echo "exit $?" >> "$T/outA" ) &
fi
wait
fail=0
if [[ -f "$T/outM" ]]; then
  echo "Memory at login: $(grep -E "held after login" "$T/outM" | sed "s/^ *//"); $(grep -E "peak while running" "$T/outM" | sed "s/^ *//"); $(grep -E 'slowest frames' "$T/outM" | cut -d, -f1 | sed 's/^ *//')"
  grep -E "OVER BUDGET|ERRORS" "$T/outM" && fail=1
fi
if [[ -f "$T/outD" ]]; then
  echo "A CurseForge player with only the Den:"
  grep "^DEN" "$T/outD" | sed 's/^/  /'
  grep -q "^exit 0" "$T/outD" || { fail=1; tail -5 "$T/outD"; }
fi
if [[ -f "$T/outH" ]]; then
  echo "The next hour with no /reload:"
  grep "^HOUR" "$T/outH" | cut -c1-300 | sed 's/^/  /'
  grep -q "^exit 0" "$T/outH" || { fail=1; tail -5 "$T/outH"; }
fi
if [[ -f "$T/outF" ]]; then
  echo "Farming: $(grep -E "a loot \(" "$T/outF" | sed 's/^ *//')"
  grep -E "OVER BUDGET|ERRORS" "$T/outF" && fail=1
fi
if [[ -f "$T/outA" ]]; then
  echo "At the auction house: made $(grep -E "made \(allocated\)" "$T/outA" | sed 's/.*, //') in 3 minutes (login, a full scan, a minute sniping)"
  grep -E "OVER BUDGET|ERRORS" "$T/outA" && fail=1
fi
for v in W B; do
  name=$([ $v = W ] && echo "Wolf" || echo "CurseForge build")
  e=$(grep -E 'errors, ' "$T/out$v" | tail -1)
  echo "$name: $e"
  grep -E "^ERROR" "$T/out$v" | sort | uniq -c | head -15
  grep -E "^SLOW" "$T/out$v" | head -5 | sed 's/^/  /'
  [[ "$e" == "0 errors, 0 distinct" ]] || fail=1
done
# the golden files a WOLF_GOLDEN run wrote: back into the repository
if [[ -n "$WOLF_GOLDEN" ]]; then cp "$T"/W/tools/test/*.txt "$REPO/tools/test/" 2>/dev/null; echo "goldens copied back"; fi
echo "both builds: $(( $(date +%s) - start ))s  (outputs in $T)"
exit $fail
