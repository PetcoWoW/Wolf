# (Update 183, Jay: "there should always be an auction house price"; "you shouldn't need the companion app to make this
# function") a CurseForge player's login, with Wolf's Den and nothing else, in every state the Den can be in:
#
#   python3 tools/test/dentest.py <CurseForge build dir> <Feed.lua>
#
#   ok       this realm's folder loads
#   off      it's turned off in the game's AddOns list
#   offall   the same, for every character
#   reload   turned back on, but the game only loads it after a reload
#   late     it doesn't load at login, and would 12 seconds later
#   missing  it isn't installed
#   unknown  the realm doesn't tell its type (and the player then clicks PvP in the chat line)
#   soldout  it loads, and nobody lists Black Lotus this hour
#   (Update 189) and the Den itself, not only this realm's folder: nothing has a price, and the player is told why
#   noden    it isn't installed
#   denoff   it's turned off in the AddOns list: turned back on, and a /reload asked for
#   denstay  it's off again after Wolf turned it on once: left alone, and the player told where it is
#   denold   the game calls it out of date
#   denempty it loads with no prices in it
# In each one: every material and consumable of the price file has an auction price, none is worth a vendor's price while
# it goes for 3 times that or more at the auction house, Black Lotus isn't 10 silver, and nothing errors. Exit 1 if not.
# The Den is made from the test's price file, the way tools/feed/build.mjs writes it (index, folder, region prices).
import os, re, sys, subprocess, tempfile
root, feed = os.path.abspath(sys.argv[1]), sys.argv[2]
here = os.path.dirname(os.path.abspath(__file__))
text = open(feed, encoding="utf-8").read()
built = re.search(r"built = (\d+)", text).group(1)
line = re.search(r"\n\s*(\[110\] = \{ t = .*?\},)[ \t]*(?=\n)", text, re.S).group(1)
D = "0123456789abcdefghijklmnopqrstuvwxyz"
def b36(n):
    n, s = int(n), ""
    while True:
        n, r = divmod(n, 36); s = D[r] + s
        if not n: return s
parts = [x.split("=") for x in re.search(r'data = "([^"]*)"', line).group(1).split(";") if x]
base = {}
for i, v in parts:
    lows = [int(x, 36) for x in v.split(",")[7:] if x]
    now = v.split(",")[0]
    if lows or now: base[int(i)] = sorted(lows)[len(lows) // 2] if lows else int(now, 36)
LOTUS = 13468
assert LOTUS in base, "the test's price file has Black Lotus"
sold = re.sub(r'(?<=[;"])%d=[^,]*,[^,]*,[^,]*,' % LOTUS, "%d=,,," % LOTUS, line, count=1)
T = tempfile.mkdtemp()
for name, l in (("piece", line), ("sold", sold)):
    open(f"{T}/{name}.lua", "w").write("WolfDen = WolfDen or {}\nWolfDen.PIECE = { region = 1, ruleset = \"pvp\", built = %s, houses = {\n%s\n} }\n" % (built, l))
load = open(os.path.join(here, "..", "..", "WolfDen", "Load.lua"), encoding="utf-8").read()
open(f"{T}/pre.lua", "w").write('''
-- every item green and a material (the case that broke), a vendor pays 10s for each
do local inst, info = C_Item.GetItemInfoInstant, C_Item.GetItemInfo
  local function ID(x) return tonumber(x) or tonumber(tostring(x):match("item:(%%d+)") or "") end
  C_Item.GetItemInfoInstant = function(x) local id = ID(x); if not id then return inst(x) end return id, "Trade Goods", "", "", 134400, 7, 9 end
  C_Item.GetItemInfo = function(x) local id = ID(x); if not id then return info(x) end
    return "Item " .. id, "|Hitem:" .. id .. "::|h[Item " .. id .. "]|h", 2, 1, 1, "Trade Goods", "", 20, "", 134400, 1000, 7, 9, 0 end
  GetItemInfo, GetItemInfoInstant = C_Item.GetItemInfo, C_Item.GetItemInfoInstant
  C_Item.GetItemQualityByID = function() return 2 end
end
local MODE = os.getenv("DEN_MODE")
-- (Update 187) as Forever does it: a character is its GUID. With a name, turning one on does nothing and its state reads 2
-- "off": off for this character; "offall": for everyone; "reload": turned on, it only loads after a reload
local OFF = MODE == "off" or MODE == "offall" or MODE == "reload"
local on, loaded, t0 = not OFF, false, mock.now
if not UnitGUID then UnitGUID = function() return "Player-4411-0ABCDEF" end end
local function Me(c) return c == nil or c == UnitGUID("player") end
WolfDen = { FEED = { v = 1, built = %s, days = 28, daily = true, regions = { [1] = { name = "us", baseT = %s, base = "%s",
  pieces = { pvp = "WolfDen_US_PvP" }, houses = {} } } } }
C_AddOns = C_AddOns or {}
C_AddOns.GetAddOnInfo = function(n) return n, n, "", on, (MODE == "missing" and "MISSING") or (not on and "DISABLED") or nil end
C_AddOns.EnableAddOn = function(_, c) if OFF and Me(c) then on = true end end
C_AddOns.GetAddOnEnableState = function(_, c) if not Me(c) then return 2 end return on and 2 or 0 end
C_AddOns.LoadAddOn = function(n)
  if n ~= "WolfDen_US_PvP" or MODE == "missing" or not on or MODE == "reload" or (MODE == "late" and mock.now - t0 < 12) then return false end
  loaded = true
  dofile(MODE == "soldout" and "%s/sold.lua" or "%s/piece.lua")
  return true
end
C_AddOns.IsAddOnLoaded = function(n) return n == "WolfDen" or (n == "WolfDen_US_PvP" and loaded) or false end
local NODEN = { noden = "MISSING", denoff = "DISABLED", denstay = "DISABLED", denold = "INTERFACE_VERSION", denempty = "" }
if NODEN[MODE] then
  local base, reason, info, state = WolfDen.FEED.regions[1].base, NODEN[MODE], C_AddOns.GetAddOnInfo, false
  WolfTestBase = base
  if MODE == "denstay" then WolfOfBootyBayDB = { denWoke = { [UnitGUID("player")] = 1 } } end
  WolfDen = MODE == "denempty" and {} or nil
  C_AddOns.GetAddOnInfo = function(n) if n ~= "WolfDen" then return info(n) end return n, n, "", reason == "", reason ~= "" and reason or nil end
  C_AddOns.EnableAddOn = function(n, c) if n == "WolfDen" and Me(c) then WolfTestWoke = (WolfTestWoke or 0) + 1; state = true; reason = "" end end
  C_AddOns.GetAddOnEnableState = function(_, c) if not Me(c) then return 2 end return state and 2 or 0 end
  C_AddOns.IsAddOnLoaded = function(n) return n == "WolfDen" and MODE == "denempty" end
end
if MODE == "unknown" then
  GetRealmName = function() return "Somewhere" end
  GetRealmID = function() return 1 end
  local g = UnitGUID
  UnitGUID = function(u) return u == "player" and "Player-1-0ABCDEF" or g(u) end
end
''' % (built, built, "".join(f"{i}={b36(p)};" for i, p in sorted(base.items())), T, T) + "\nif WolfDen then (function()\n" + load + "\nend)() end\n")
open(f"{T}/post.lua", "w").write('''
local FT = ...
local MODE, F, bad = os.getenv("DEN_MODE"), FT.Feed, {}
local function Bad(...) bad[#bad + 1] = table.concat({ ... }, " ") end
local function Look(when)
  local n, none, vendor, ex = 0, 0, 0, nil
  for id, p in WolfTestBase:gmatch("(%d+)=(%w+);") do
    id, p = tonumber(id), FT.Hist.Dec(p)
    n = n + 1
    local now = FT.Price(id)
    if not now then none = none + 1; ex = ex or id end
    local v, via = FT.Worth(id)
    -- (one that's listed or sold for less than a vendor pays: the vendor is right)
    local r = FT.Sales.Rate(id)
    local goes = math.min(now or p, r and (r.sold or 0) >= 2 and r.avgPrice or now or p)
    if not v or (via == "vendor" and goes > 3 * v) then vendor = vendor + 1; ex = ex or id end
  end
  if n < 1000 then Bad(when, "only", n, "items") end
  if none > 0 then Bad(when, none, "items with no auction price, e.g.", ex) end
  if vendor > 0 then Bad(when, vendor, "items at a vendor's price, e.g.", ex) end
  local v, via = FT.Worth(13468)
  if not v or v <= 2000 or via ~= "ah" then Bad(when, "Black Lotus is worth", tostring(v), tostring(via)) end
  local _, _, src = FT.Price(13468)
  return n, src
end
-- (Update 189) no Den at all: said in chat once, with what to do; the tip says which; nothing errors
local NODEN = { noden = { "isn't installed", "not installed" }, denoff = { "type /reload once", "turned back on" },
  denstay = { "Tick it in", "Den off" }, denold = { "out of date", "out of date" }, denempty = { "has no prices in it", "no prices in it" } }
if NODEN[MODE] then
  local lines, line = 0, nil
  for _, m in ipairs(mock.prints) do if m:find("Wolf's Den", 1, true) then lines = lines + 1; line = m end end
  if lines ~= 1 or not line:find(NODEN[MODE][1], 1, true) then Bad("chat said", tostring(lines), "times:", tostring(line)) end
  if (F.WhyOff() or ""):find("companion", 1, true) then Bad("CurseForge's Wolf points to the companion") end
  if MODE == "denoff" and WolfTestWoke ~= 1 then Bad("turned on", tostring(WolfTestWoke), "times") end
  if MODE ~= "denoff" and WolfTestWoke then Bad("turned on, and it shouldn't be") end
  local P = FT.Tips
  local tip
  if P then
    FT.db.tips = nil
    P.Check()
    for _, e in pairs(FT.db.tips and FT.db.tips.out or {}) do if e.kind == "D" then tip = e.text elseif e.kind == "P" then Bad("a second tip about the same thing") end end
  end
  if not (tip and tip:find(NODEN[MODE][2], 1, true)) then Bad("the tip:", tostring(tip)) end
  FT.ShowSub("make", "home"); mock.run(1); FT.Show("craft"); mock.run(1)
  for _, e in ipairs(mock.errors) do Bad("error:", tostring(e):sub(1, 300)) end
  print("DEN " .. MODE .. ": " .. (#bad == 0 and "good - " .. line or "BAD"))
  for _, b in ipairs(bad) do print("DEN    " .. b) end
  return
end
local said
for _, m in ipairs(mock.prints) do if m:find("Which kind of realm", 1, true) or m:find("prices aren't loading", 1, true) then said = m end end
local n, src = Look("at login:")
local want = { ok = "feed", off = "feed", offall = "feed", reload = "typical", late = "feed", missing = "typical", unknown = "typical", soldout = "soldout" }
if src ~= want[MODE] then Bad("Black Lotus's price is from", tostring(src), "not", want[MODE]) end
if (MODE == "missing" or MODE == "unknown" or MODE == "reload") ~= (said ~= nil) then Bad("chat said:", tostring(said)) end
if MODE == "reload" and not (said and said:find("type /reload once", 1, true)) then Bad("chat said:", tostring(said)) end
if MODE == "unknown" then
  F.PickRealm("pvp")
  mock.run(12)
  local _, s2 = Look("after picking PvP:")
  if s2 ~= "feed" then Bad("after picking PvP the price is from", tostring(s2)) end
end
for _, e in ipairs(mock.errors) do Bad("error:", tostring(e):sub(1, 300)) end
print("DEN " .. MODE .. ": " .. (#bad == 0 and ("good - " .. n .. " items, Black Lotus from " .. tostring(src)) or "BAD"))
for _, b in ipairs(bad) do print("DEN    " .. b) end
''')
open(f"{T}/pre.lua", "a").write('\nWolfTestBase = WolfTestBase or WolfDen.FEED.regions[1].base\n')
empty = f"{T}/empty.lua"
open(empty, "w").write("local ADDON, FT = ...\nFT.FEED = nil\n")
fail = False
only = os.environ.get("DEN_ONLY", "").split()
for mode in ("ok", "off", "offall", "reload", "late", "missing", "unknown", "soldout", "noden", "denoff", "denstay", "denold", "denempty"):
    if only and mode not in only: continue
    r = subprocess.run([sys.executable, os.path.join(here, "memtest.py"), root, empty, "--fresh", "--seconds", "45", "--top", "0"],
        env={**os.environ, "DEN_MODE": mode, "WOLF_PRE": f"{T}/pre.lua", "WOLF_POST": f"{T}/post.lua"}, capture_output=True, text=True)
    lines = [l for l in r.stdout.splitlines() if l.startswith("DEN ")]
    if not lines: lines = [f"DEN {mode}: BAD (no answer)"] + (r.stdout + r.stderr).splitlines()[-4:]
    print("\n".join(lines))
    if "good" not in lines[0]: fail = True
sys.exit(1 if fail else 0)
