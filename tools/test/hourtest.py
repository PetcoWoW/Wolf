# The hour with no /reload (Update 185): Wolf logged in with one hour's prices, the next hour's file put where the game
# loads it from, and everything that can go wrong with it.
#   python3 tools/test/hourtest.py <addon dir> <Feed.lua> [the next hour's Feed.lua] [--fuzz 200]
#   same   the hour loaded while playing gives what a /reload into that hour's file gives: every item's price, read,
#          call and group
#   files, moments, late, day, fuzz  bad files, folders that won't load, fights, instances, scans, another house on screen, wrong clocks, a day
#          of hours, damaged files at random: the prices there stay right, and nothing errors
import sys, os, re, subprocess, tempfile, random
here = os.path.dirname(os.path.abspath(__file__))
args = [a for a in sys.argv[1:] if not a.startswith("--")]
fuzz = int(sys.argv[sys.argv.index("--fuzz") + 1]) if "--fuzz" in sys.argv else 120
if "--fuzz" in sys.argv: args.remove(str(fuzz))
root, feed = args[0], args[1]
T = tempfile.mkdtemp()
def b36(n):
    d, o = "0123456789abcdefghijklmnopqrstuvwxyz", ""
    n = int(n)
    while True:
        n, r = divmod(n, 36); o = d[r] + o
        if n == 0: return o
text = open(feed, encoding="utf-8").read()
HOUSE = re.compile(r"\n(\s*)\[(\d+)\] = \{ t = (\d+),([^\n]*)")
def field(line, k):
    m = re.search(r'(?:^|[ ,])%s = "([^"]*)"' % k, line)
    return m and m[1]
# the next hour, made from this one: a seventh of the prices moved, some sold out, some back, the dips moved with them
def nexthour(text):
    def house(m):
        line, moved = m[4], {}
        def item(x):
            i, v = x[1], x[2].split(",")
            k = int(i)
            if v[0]:
                if k % 41 == 0: v[0], v[1], v[2] = "", "", ""
                elif k % 7 == 0: p = int(v[0], 36); moved[i] = 0.7 if k % 2 else 1.25; v[0] = b36(max(1, p * moved[i]))
            elif k % 3 == 0: v[0], v[1], v[2] = "2s", "3", "1"
            return f"{i}={','.join(v)};"
        data = field(line, "data")
        line = line.replace(data, re.sub(r"(\d+)=([^;]*);", item, data), 1)
        rd = field(line, "rd")
        if rd:
            def read(x):
                v = x[2].split(",")
                if x[1] in moved and len(v) > 2 and v[2]: v[2] = b36(int(v[2], 36) * moved[x[1]])
                return f"{x[1]}={','.join(v)};"
            line = line.replace(rd, re.sub(r"(\d+)=([^;]*);", read, rd), 1)
        return f"\n{m[1]}[{m[2]}] = {{ t = {int(m[3]) + 3600},{line}"
    t = HOUSE.sub(house, text)
    return re.sub(r"built = (\d+)", lambda m: "built = %d" % (int(m[1]) + 3600), t, count=1)
# tools/feed/hour.mjs (WolfRobot), the same file
def hourfile(text, shift=0):
    built = int(re.search(r"built = (\d+)", text)[1]) + shift
    out = []
    for m in HOUSE.finditer(text):
        data, n = "", 0
        for x in field(m[4], "data").split(";"):
            if "=" not in x: continue
            i, v = x.split("=", 1); v = v.split(",")
            if not v[0] or not v[1]: continue
            data += f"{i}={v[0]},{v[1]},{v[2]};"; n += 1
        s = f'        ["1:{m[2]}"] = {{ t = {int(m[3]) + shift}, n = {n}, len = {len(data)}, data = "{data}"'
        for k in ("rd", "nn", "fr", "bt", "rec", "fc", "er"):
            v = field(m[4], k)
            if v: s += f', {k} = "{v}"'
        out.append(s + " },")
    return ("-- Wolf hour %d\n-- One hour of WoW Forever auction prices, put here by the Wolf prices companion (made by tools/feed/hour.mjs).\n"
        "WolfHour = {\n    v = 1, built = %d,\n    houses = {\n%s\n    },\n    done = true,\n}\n") % (built, built, "\n".join(out))
# (the test feed is from before the robot's reads: every item sold gets one, so calls and dips are looked at too)
def withreads(text):
    def house(m):
        if field(m[4], "rd"): return m[0]
        rd = ""
        for x in field(m[4], "data").split(";"):
            if "=" not in x: continue
            i, v = x.split("=", 1); v = v.split(",")
            if not v[0] or not v[3] or int(v[3], 36) < 70: continue
            p, k = int(v[0], 36), int(i)
            rd += f"{i}={b36(p)},{b36(180 + k % 90)},{b36(p * (0.7 if k % 11 == 0 else 1))},{b36(300 + k % 600)},{b36(700 + k % 900)},{b36(950 + k % 90)},{b36(800 + k % 500)},,;"
        return m[0].replace('data = "', f'rd = "{rd}", data = "', 1)
    return HOUSE.sub(house, text)
text = withreads(text)
feed = f"{T}/feed.lua"
open(feed, "w", encoding="utf-8").write(text)
nxt = open(args[2], encoding="utf-8").read() if len(args) > 2 else nexthour(text)
open(f"{T}/next.lua", "w", encoding="utf-8").write(nxt)
hour = hourfile(nxt)
open(f"{T}/hour.lua", "w", encoding="utf-8").write(hour)
for k in range(1, 31): open(f"{T}/later{k}.lua", "w", encoding="utf-8").write(hourfile(nxt, 3600 * k))
# damaged files: cut anywhere, bytes changed, pieces lost or doubled
rnd = random.Random(185)
for k in range(1, fuzz + 1):
    s, how = hour, k % 5
    if how == 0: s = s[:rnd.randrange(1, len(s))]
    elif how == 1:
        b = list(s)
        for _ in range(rnd.choice((1, 3, 40, 2000))): b[rnd.randrange(150, len(b))] = rnd.choice("0129azAZ=,;.\"{}[]-\\ ")
        s = "".join(b)
    elif how == 2: i = rnd.randrange(150, len(s)); s = s[:i] + s[i + rnd.choice((1, 7, 900)):]
    elif how == 3: i = rnd.randrange(150, len(s)); s = s[:i] + s[max(0, i - rnd.choice((1, 50, 5000))):]
    else:
        # whole and well made, its numbers nonsense
        def odd(m): return m[1] + "=" + rnd.choice(("0,0,0", "zzzzzzzzzzzzzz,1,1", "-5,3,1", "1e9,2,2", ",,", "a", "inf,1,1", "nan,2,1", m[2], m[2], m[2])) + ";"
        s = re.sub(r'data = "([^"]*)"', lambda m: 'data = "' + re.sub(r"(\d+)=([^;]*);", odd, m[1]) + '"', s)
        lens = [len(x) for x in re.findall(r'data = "([^"]*)"', s)]
        s = re.sub(r"len = \d+", lambda m: "len = %d" % lens.pop(0), s)
    open(f"{T}/fuzz{k}.lua", "w", encoding="utf-8", newline="").write(s)

open(f"{T}/pre.lua", "w").write('''
T = os.getenv("HOUR_DIR")
mock.slots = {}      -- folder number -> its file (nil: no such folder)
mock.slotOn = {}     -- number -> false: turned off in the AddOns list
mock.slotDone = {}   -- loaded this session
mock.loads = 0
local function Num(n) return tonumber(tostring(n):match("^WolfHour_(%d+)$")) end
C_AddOns.GetAddOnInfo = function(n)
  local i = Num(n)
  if not i or not mock.slots[i] then return nil end
  return n, n, "", mock.slotOn[i] ~= false, mock.slotOn[i] == false and "DISABLED" or nil
end
-- (Update 187) as Forever does it: a character is its GUID, a name does nothing
C_AddOns.EnableAddOn = function(n, c) if c ~= nil and c ~= UnitGUID("player") then return end local i = Num(n) if i and not mock.noEnable then mock.slotOn[i] = nil end end
C_AddOns.LoadAddOn = function(n)
  local i = Num(n)
  if not i or not mock.slots[i] then return nil, "MISSING" end
  if mock.loadThrows then error("LoadAddOn blew up") end
  if mock.loadFails then return nil, mock.loadFails end
  if mock.slotOn[i] == false then return nil, "DISABLED" end
  assert(not mock.slotDone[i], "a folder loaded twice")
  mock.slotDone[i], mock.loads = true, mock.loads + 1
  -- (a file the game can't read: its own error box, and the add-on counts as loaded)
  local f = loadfile(mock.slots[i])
  if f then pcall(f, n, {}) end
  return true
end
C_AddOns.IsAddOnLoaded = function(n) local i = Num(n) return i and mock.slotDone[i] or false end
''')

open(f"{T}/post.lua", "w").write('''
local FT = ...
local MODE, F, H, E = os.getenv("HOUR_MODE"), FT.Feed, FT.Hist, FT.Engine
local bad, st = {}, F.hourState
local function Bad(...) bad[#bad + 1] = table.concat({ ... }, " ") end
local function Dump(path)
  local out = io.open(path, "w")
  local ids = {}
  for id in pairs(F.House("faction").raw) do ids[#ids + 1] = id end
  table.sort(ids)
  local function S(x) if type(x) == "number" then return string.format("%.4f", x) end return tostring(x) end
  for _, id in ipairs(ids) do
    local p, t, src, q, gone = FT.Price(id)
    local pp, pq = F.PriceOf(id)
    local r = F.Read(id) or {}
    local c = E.Call(id) or {}
    local ra = FT.Sales.Rate(id) or {}
    out:write(id, " ", S(p), " ", S(src), " ", S(gone or false), " feed ", S(pp), " ", S(pq), " read ", S(r.usual), " ", S(r.vwap), " ", S(r.p24),
      " call ", S(c.verdict), " ", S(c.tag), " rate ", S(ra.perDay), "\\n")
  end
  for g, x in pairs(E.RobotGroups()) do ids[#ids + 1] = 0 end
  local gs = {}
  for g, x in pairs(E.RobotGroups()) do gs[#gs + 1] = "group " .. g .. " " .. S(x.state) .. " " .. S(x.p24) .. " " .. S(x.l24) end
  table.sort(gs)
  out:write(table.concat(gs, "\\n"), "\\n")
  out:close()
end
-- a session in which these folders are there (all with this file)
local function Fresh(file, n)
  mock.slots, mock.slotOn, mock.slotDone, mock.loads = {}, {}, {}, 0
  mock.loadThrows, mock.loadFails, mock.noEnable, mock.combat = nil, nil, nil, false
  for i = 1, n or 24 do mock.slots[i] = file end
  wipe(st.spent); st.nextAt, st.misses, st.lastTry, st.dueSince, st.reading, st.why = nil, 0, -1000, nil, nil, nil
end
local fired = {}
for _, ev in ipairs({ "FT_SCAN_DONE", "FT_PRICES_CHANGED", "FT_READ_CHANGED" }) do
  FT.On(ev, function(a) fired[#fired + 1] = ev .. ":" .. tostring(a) .. ":" .. tostring(F.Time("faction")) end)
end
local T0 = F.Time("faction")
if not T0 then print("HOUR " .. MODE .. ": BAD no prices at login") return end

if MODE == "reload" then
  Dump(T .. "/reload.txt")
elseif MODE == "same" then
  Fresh(T .. "/hour.lua")
  FT.COMPANION = { version = "1.7.0", checked = time(), built = 1, t = T0, auto = true }
  mock.run(math.max(1, T0 + 3600 + 1500 - time() - 60), 1)
  if mock.loads ~= 0 then Bad("loaded before it was due") end
  wipe(fired)
  local slow = 0
  for _ = 1, 60 * 90 do slow = math.max(slow, mock.frame(1 / 60)) end
  if F.Time("faction") <= T0 then Bad("the hour didn't come in:", tostring(st.why), table.concat(F.hourLog, " | ")) end
  if mock.loads ~= 1 then Bad("folders loaded:", mock.loads) end
  local done, before, read = 0, 0, 0
  for _, x in ipairs(fired) do
    if x:find("FT_SCAN_DONE:feed", 1, true) then done = done + 1 end
    if x:find("FT_READ_CHANGED", 1, true) then read = read + 1 end
    if x:sub(-#tostring(T0)) == tostring(T0) then before = before + 1 end
  end
  if done ~= 1 or read ~= 1 then Bad("said", done, "times that prices are in,", read, "times that the read is new: once each") end
  if before > 0 then Bad(before, "were told of new prices before all of them were in:", table.concat(fired, " ")) end
  Dump(T .. "/hour.txt")
  print(string.format("HOUR same: its slowest frame %.0f ms", slow))
else
  local HASREAD = next(F.ReadIDs()) ~= nil
  FT.COMPANION = { version = "1.7.0", checked = time(), built = 1, t = T0, auto = true }
  mock.now = T0 + 3600 + 1600
  local good0 = FT.Price(13468)
  -- a try with this in the folders: what's true after
  local function Try(name, w, wantIn, wantWhy)
    local file = T .. "/case.lua"
    if type(w) == "table" then
      Fresh(file); local real = loadfile; mock.case = w
      local f = io.open(file, "w"); f:write("WolfHour = mock.case"); f:close()
    elseif w ~= nil then Fresh(w) end
    F.hours[F.HouseID("faction")] = nil
    FT.Fire("FT_SETTINGS_CHANGED")
    local t1 = F.Time("faction")
    if t1 ~= T0 then Bad(name, "- the file's own hour isn't back") end
    F.HourTick()
    mock.run(25, 0.1)
    local t2 = F.Time("faction")
    if wantIn and t2 == T0 then Bad(name .. ": didn't come in -", tostring(st.why)) end
    if not wantIn and t2 ~= T0 then Bad(name .. ": came in") end
    if wantWhy and not tostring(st.why):find(wantWhy, 1, true) then Bad(name .. ": why is", tostring(st.why)) end
    if _G.WolfHour ~= nil then Bad(name .. ": left its table behind") end
    if not FT.Price(13468) then Bad(name .. ": Black Lotus has no price") end
  end
  local env = {}
  setfenv(loadfile(T .. "/hour.lua"), env)()
  local W = env.WolfHour
  local key = F.RegionID() .. ":" .. F.HouseID("faction")
  local X = W.houses[key]
  local function With(ch, top)
    local x, w = {}, { v = W.v, built = W.built, done = true, houses = {} }
    for k, v in pairs(X) do x[k] = v end
    for k, v in pairs(ch or {}) do if v == "nil" then x[k] = nil else x[k] = v end end
    w.houses[key] = x
    for k, v in pairs(top or {}) do if v == "nil" then w[k] = nil else w[k] = v end end
    return w
  end
  local hid = F.HouseID("faction")
  if MODE == "files" then
  Try("a good hour", T .. "/hour.lua", true)
  Try("the same, by hand", With(), true)
  local f = io.open(T .. "/none.lua", "w"); f:write("WolfHour = nil\\n"); f:close()
  Try("an empty folder", T .. "/none.lua", false, "not a whole")
  f = io.open(T .. "/syntax.lua", "w"); f:write("WolfHour = { v = 1, houses = { [\\"1:110\\"] = { t = 5, data = \\"25=1"); f:close()
  Try("a file cut in the middle", T .. "/syntax.lua", false, "not a whole")
  f = io.open(T .. "/runs.lua", "w"); f:write("WolfHour = { v = 1 }\\nerror('x')"); f:close()
  Try("a file that errors", T .. "/runs.lua", false, "not a whole")
  Try("no end", With(nil, { done = "nil" }), false, "not a whole")
  Try("a newer format", With(nil, { v = 2 }), false, "not a whole")
  Try("no houses", With(nil, { houses = 5 }), false, "not a whole")
  Try("another realm type's", { v = 1, built = 1, done = true, houses = { ["1:999"] = X } }, false, "not this auction")
  Try("another region's", { v = 1, built = 1, done = true, houses = { ["3:110"] = X } }, false, "not this auction")
  Try("the same hour again", With({ t = T0 }), false, "same")
  Try("an older hour", With({ t = T0 - 7200 }), false, "same")
  Try("from tomorrow", With({ t = T0 + 90000 }), false, "future")
  Try("a time in words", With({ t = "now" }), false, "cut short")
  Try("data that isn't text", With({ data = 5 }), false, "cut short")
  Try("a length that's off", With({ len = X.len - 1 }), false, "cut short")
  Try("a count that's off", With({ n = X.n + 1 }), false)
  Try("a read that isn't text", With({ rd = 5 }), false, "broken rd")
  Try("only a few items", With({ data = "25=1,1,1;", len = 9, n = 1 }), false, "too few")
  Try("no read in it: the file's stays", With({ rd = "nil", nn = "nil", fr = "nil", bt = "nil", rec = "nil" }), true)
  if HASREAD and not next(F.ReadIDs()) then Bad("no read in the hour: the file's read is gone") end
  Try("a build time that's junk", With(nil, { built = "x" }), true)
  f = io.open(T .. "/text.lua", "w"); f:write("WolfHour = 'x'\\n"); f:close()
  Try("WolfHour is text", T .. "/text.lua", false, "not a whole")

  end
  if MODE == "files" then
  -- folders
  Fresh(T .. "/hour.lua"); for i = 1, 24 do mock.slotOn[i] = false end
  Try("folders turned off: turned on", nil, true)
  Fresh(T .. "/hour.lua"); for i = 1, 24 do mock.slotOn[i] = false end; mock.noEnable = true
  Try("folders that stay off", nil, false, "didn't load: DISABLED")
  Fresh(T .. "/hour.lua"); mock.loadFails = "INTERFACE_VERSION"
  Try("folders out of date", nil, false, "INTERFACE_VERSION")
  if mock.loads ~= 0 then Bad("out of date: counted as loaded") end
  Fresh(T .. "/hour.lua"); mock.loadThrows = true
  Try("the game's loader errors", nil, false, "didn't load")
  Fresh(nil, 0)
  Try("no folders (no companion, or the game not restarted yet)", nil, false)
  if F.HourAuto() then Bad("no folders: it says prices load by themselves") end
  Fresh(T .. "/hour.lua"); for i = 1, 20 do mock.slots[i] = nil end
  Try("only the last folders there", nil, true)
  end

  -- (this hour never seen before: the scan log forgets it)
  local function Unseen()
    local log = FT.R().scans
    for i = #log, 1, -1 do if math.abs(log[i].t - X.t) < 60 then table.remove(log, i) end end
    F.hours[hid] = nil
    FT.Fire("FT_SETTINGS_CHANGED")
  end
  if MODE == "moments" then
  -- not now
  local function Wait(name, on, off)
    Fresh(T .. "/hour.lua"); Unseen()
    on(); F.HourTick(); mock.run(60, 0.5)
    if mock.loads ~= 0 or F.Time("faction") ~= T0 then Bad(name .. ": loaded all the same") end
    off(); F.HourTick(); mock.run(40, 0.1)
    if F.Time("faction") == T0 then Bad(name .. ": over, and it didn't come in -", tostring(st.why)) end
  end
  Wait("a fight", function() mock.combat = true end, function() mock.combat = false end)
  local inst = IsInInstance
  Wait("a dungeon", function() IsInInstance = function() return true, "party" end end, function() IsInInstance = inst end)
  Wait("a dungeon the game won't tell of", function() keepInst = FT.Instance; FT.Instance = function() return true, "secret" end end, function() FT.Instance = keepInst end)
  Wait("a scan", function() FT.Scanner.mode = "full" end, function() FT.Scanner.mode = nil end)
  Wait("the auction house", function() FT.ahOpen = true end, function() FT.ahOpen = false end)
  Fresh(T .. "/hour.lua"); Unseen()
  FT.ahOpen = true; F.HourTick(); mock.run(1210, 5); mock.run(60, 0.1); FT.ahOpen = false
  if F.Time("faction") == T0 then Bad("the auction house for 20 minutes: it should have come in") end

  -- at the auction house the big craft list waits until you leave: not worked out again in the middle of buying
  local job, crafts = FT.Job, 0
  FT.Craft.ProfitCrafts(); mock.run(20, 0.1)
  FT.Job = function(name, ...) if name == "craftProfit" then crafts = crafts + 1 end return job(name, ...) end
  Fresh(T .. "/hour.lua"); Unseen()
  FT.ahOpen = true; F.HourTick(); mock.run(1210, 5); mock.run(60, 0.1); FT.Craft.ProfitCrafts(); mock.run(20, 0.1)
  if F.Time("faction") == T0 then Bad("at the auction house: the hour didn't come in") end
  if crafts ~= 0 then Bad("at the auction house: the craft list was worked out again", crafts, "times") end
  FT.ahOpen = false; mock.fire("AUCTION_HOUSE_CLOSED"); FT.Craft.ProfitCrafts(); mock.run(20, 0.1)
  if crafts ~= 1 then Bad("left the auction house: the craft list worked out", crafts, "times, not once") end
  FT.Job = job

  -- in the middle of it coming in
  local function Mid(name, fn, check)
    Fresh(T .. "/hour.lua"); Unseen()
    F.HourTick()
    for _ = 1, 400 do mock.run(0.016, 0.016) if F.Taking() then break end end
    if not F.Taking() then Bad(name .. ": never got to the prices") end
    fn(); mock.run(60, 0.05); if name == "a fight starts" then mock.combat = false end
    if F.Time("faction") == T0 then Bad(name .. ": the hour got lost") end
    if F.Taking() then Bad(name .. ": still taking") end
    if check then check() end
  end
  local house, hkey = FT.house, FT.houseKey
  local other = {}
  Mid("the neutral house opened", function()
    FT.R().meta.lastFeed = nil; FT.house, FT.houseKey = "neutral", hkey .. "-neutral-test"
  end, function()
    local r = FT.R()
    if r and r.meta and r.meta.lastFeed and FT.houseKey ~= hkey then Bad("the neutral house got the faction's prices") end
  end)
  FT.house, FT.houseKey = house, hkey
  FT.Fire("FT_HOUSE_CHANGED")
  Mid("a setting changed", function() FT.Fire("FT_SETTINGS_CHANGED") end)
  Mid("the Den's prices came", function() FT.Fire("FT_SOURCES_CHANGED") end)
  Mid("a loading screen", function() mock.fire("PLAYER_LEAVING_WORLD"); mock.fire("PLAYER_ENTERING_WORLD", false, false) end)
  Mid("a fight starts", function() mock.combat = true end); mock.combat = false
  Mid("asked again and again", function() for _ = 1, 50 do F.HourTick() end if mock.loads ~= 1 then Bad("asked again: loaded", mock.loads) end end)
  Mid("a logout", function() mock.fire("PLAYER_LOGOUT") end)

  -- what you saw since stands: a price seen after the hour, an item the hour doesn't have
  Fresh(T .. "/hour.lua"); Unseen()
  local seenID, goneID
  for id in pairs(F.House().raw) do
    local has = X.data:find("[;]" .. id .. "=")
    if has and not seenID and (FT.Price(id) or 0) > 1000 then seenID = id end
    if not has and not goneID and F.PriceOf(id) then goneID = id end
    if seenID and goneID then break end
  end
  local a, b = math.floor(FT.Price(seenID) * 1.1), goneID and math.floor(FT.Price(goneID) * 1.05)
  H.Observe(seenID, a, 5, 1, time(), "search"); if goneID then H.Observe(goneID, b, 5, 1, time(), "search") end
  F.HourTick(); mock.run(30, 0.1)
  if F.Time("faction") == T0 then Bad("with your own prices: the hour didn't come in") end
  if FT.Price(seenID) ~= a then Bad("your newer price was replaced by the older hour's:", tostring(FT.Price(seenID)), a) end
  if goneID then
    local p, _, _, _, gone = FT.Price(goneID)
    if p ~= b or gone then Bad("an item you saw listed was called sold out by an older list") end
  end
  -- a full scan of yours newer than the hour: its prices stand, the read is the hour's
  Fresh(T .. "/hour.lua"); Unseen()
  local meta = FT.R().meta
  local full = meta.lastFull
  meta.lastFull = time()
  F.HourTick(); mock.run(30, 0.1)
  if F.ReadT() == T0 then Bad("your own newer scan: the hour's read should still come") end
  meta.lastFull = full

  -- a computer's clock two hours off either way (the game's own clock is right)
  local real = time
  for _, off in ipairs({ -7200, 7200 }) do
    Fresh(T .. "/hour.lua"); Unseen()
    time = function(t) if t then return real(t) end return mock.now + off end
    F.HourTick(); mock.run(30, 0.1)
    time = real
    if F.Time("faction") == T0 then Bad("the clock", off, "s off: it didn't come in -", tostring(st.why)) end
  end

  end
  if MODE == "late" then
  -- not there yet: looked for again later, not over and over
  Fresh(T .. "/none.lua"); Unseen()
  FT.COMPANION.checked = time()
  mock.run(6 * 3600, 20)
  if mock.loads > 9 then Bad("nothing newer for six hours:", mock.loads, "folders used up") end
  if mock.loads < 5 then Bad("nothing newer for six hours: only", mock.loads, "tries") end
  if F.HourAuto() then Bad("nothing for six hours: it still says they come by themselves") end

  -- (Update 187) held back in a dungeon, then out: in within seconds, a wait after an empty try cut short
  Fresh(T .. "/none.lua"); Unseen()
  FT.COMPANION.checked = time()
  mock.now = math.max(mock.now, T0 + 3600 + 1500); st.lastTry = -1000
  F.HourTick(); F.HourTick(); mock.run(400, 1)
  local inst2 = IsInInstance
  IsInInstance = function() return true, "party" end
  mock.fire("PLAYER_ENTERING_WORLD", false, false)
  st.nextAt = mock.now + 3500
  for i = 1, 24 do mock.slots[i] = T .. "/hour.lua" end
  mock.run(900, 5)
  if F.Time("faction") ~= T0 then Bad("in a dungeon: it came in") end
  IsInInstance = inst2
  mock.fire("PLAYER_ENTERING_WORLD", false, false)
  mock.run(15, 0.1)
  if F.Time("faction") == T0 then Bad("out of the dungeon: not in after 15 seconds -", tostring(st.why)) end

  -- the companion started after the game (its note is from yesterday): its first hour is found all the same
  Fresh(T .. "/none.lua"); Unseen()
  FT.COMPANION.checked = time() - 86400
  st.alive = nil
  FT.Companion.Running = function() return false end
  st.loginAt = GetTime()
  mock.run(400, 2)
  if F.Time("faction") ~= T0 then Bad("the companion not up yet: something came in") end
  for i = 1, 24 do mock.slots[i] = T .. "/hour.lua" end
  mock.run(900, 2)
  if F.Time("faction") == T0 then Bad("the companion up after the game: its hour wasn't found in 15 minutes") end
  if not F.HourAuto() then Bad("an hour of the companion's came in: it should count as there") end

  end
  if MODE == "day" then
  -- a day of hours, one after another; then the folders are used up, quietly
  Fresh(nil, 0); Unseen()
  local m0 -- (from the third hour on: by then every list Wolf keeps has been worked out once)
  local got = 0
  Fresh(T .. "/hour.lua")
  for k = 1, 27 do
    if k > 1 then for i = 1, 24 do mock.slots[i] = T .. "/later" .. (k - 1) .. ".lua" end end
    local was = F.Time("faction")
    mock.now = math.max(mock.now, was + 3600 + 1500)
    mock.run(150, 0.5)
    if F.Time("faction") > was then got = got + 1 end
    if k == 3 then collectgarbage("collect"); m0 = collectgarbage("count") end
  end
  if got ~= 24 then Bad("27 hours in a row:", got, "came in, 24 folders") end
  if F.HourAuto() then Bad("no folder left: it still says they come by themselves") end
  collectgarbage("collect"); local m1 = collectgarbage("count")
  if m1 - m0 > 1500 then Bad(string.format("a day of hours holds %.0f KB more", m1 - m0)) end
  print(string.format("HOUR day: 24 hours in a row, %+.0f KB held between the third and the last", m1 - m0))
  end
  if MODE == "fuzz" then

  -- damaged files
  local took = 0
  for k = 1, tonumber(os.getenv("HOUR_FUZZ")) do
    Fresh(T .. "/fuzz" .. k .. ".lua"); Unseen()
    F.HourTick(); mock.run(12, 0.1)
    if F.Time("faction") ~= T0 then took = took + 1 end
    if _G.WolfHour ~= nil then Bad("damaged file", k, "left its table") end
    if not FT.Price(13468) then Bad("damaged file", k, ": Black Lotus has no price") end
    for _, id in ipairs({ 13468, 12359, 4306, 2589, 13463 }) do
      local p = FT.Price(id)
      if p and (p ~= p or p <= 0 or p == math.huge) then Bad("damaged file", k, ": a price of", tostring(p)) end
      pcall(F.Read, id); E.Call(id)
    end
    if #bad > 25 then break end
  end
  print(string.format("HOUR fuzz: %d damaged files, %d of them whole enough to use", tonumber(os.getenv("HOUR_FUZZ")), took))
  end
end
for _, e in ipairs(mock.errors) do Bad("error:", tostring(e):sub(1, 400)) end
print("HOUR " .. MODE .. ": " .. (#bad == 0 and "good" or "BAD"))
for i = 1, math.min(#bad, 30) do print("HOUR    " .. bad[i]) end
''')
fail = False
def run(mode, feedfile, seconds="60"):
    global fail
    r = subprocess.run([sys.executable, os.path.join(here, "memtest.py"), root, feedfile, "--fresh", "--at-feed", "--seconds", seconds, "--top", "0"],
        env={**os.environ, "HOUR_MODE": mode, "HOUR_DIR": T, "HOUR_FUZZ": str(fuzz), "WOLF_PRE": f"{T}/pre.lua", "WOLF_POST": f"{T}/post.lua"}, capture_output=True, text=True)
    lines = [l for l in r.stdout.splitlines() if l.startswith("HOUR ")]
    if not any(l.startswith(f"HOUR {mode}: good") for l in lines): fail = True; lines += ["HOUR %s: failed" % mode] + (r.stdout + r.stderr).splitlines()[-6:] * (not lines)
    print("\n".join(lines))
only = os.environ.get("HOUR_ONLY", "")
if only in ("", "same"):
    run("reload", f"{T}/next.lua"); run("same", feed)
    a, b = [open(f"{T}/{n}.txt").read().splitlines() if os.path.exists(f"{T}/{n}.txt") else [] for n in ("reload", "hour")]
    A, B = [{" ".join(l.split(" ")[:2]) if l.startswith("group") else l.split(" ")[0]: l for l in x if l} for x in (a, b)]
    # (another real hour's file: a week's sales move by an hour in it, and the hour doesn't carry them: left out)
    if len(args) > 2: A, B = [{k: re.sub(r" rate .*", "", l) for k, l in x.items()} for x in (A, B)]
    # (sold out this hour: Wolf goes by the last listing it saw, a fresh login by the day's lowest - either is right)
    def Sold(l): f = (l or "").split(" "); return " ".join(f[:1] + f[4:]) if len(f) > 4 and f[3] == "true" else l
    # (Update 187: with the call engine on, a hold that looks cheap by a hair or not is the same call, worded two ways)
    def Said(l): return re.sub(r" call HOLD (bounced|fair) ", " call HOLD ", Sold(l) or "")
    diff = [k for k in A if Said(A[k]) != Said(B.get(k))]
    print(f"HOUR same: {len(A)} items and groups, {len(diff)} unlike a /reload")
    for k in diff[:6]: print("HOUR    reload:", A[k]); print("HOUR    hour:  ", B.get(k))
    if not A or diff: fail = True
for mode in ("files", "moments", "late", "day", "fuzz"):
    if only in ("", mode): run(mode, feed)
sys.exit(1 if fail else 0)
