# The login fidelity test: Wolf's memory and frame time at login, with a real price feed and real-sized saved data.
#
#   python3 tools/test/memtest.py <addon dir> <Feed.lua> [SavedVariables .lua] [--seconds 120] [--top 25]
#
# One login in the fake game (no reload pass, so nothing is counted twice). It reports:
#   - memory after the files load, after login, and while the first minutes run (the peak counts garbage too, as the
#     game's own addon-memory number does)
#   - the slowest frames of those minutes (everything Wolf ran in one frame, timers and OnUpdates together)
#   - what Wolf still holds afterwards, grouped by the cache or table that holds it
# The budgets at the bottom fail the run (exit 1) when login goes over them.
import sys, os, argparse
import lupa.lua51 as L51

ap = argparse.ArgumentParser()
ap.add_argument("root")
ap.add_argument("feed")
ap.add_argument("saved", nargs="?")
ap.add_argument("--seconds", type=float, default=120)
ap.add_argument("--at-feed", action="store_true", help="start the game's clock 10 minutes after the price file was built (a real-time login)")
ap.add_argument("--fps", type=float, default=60, help="the frame rate played at (GetFramerate says it too)")
ap.add_argument("--top", type=int, default=25)
ap.add_argument("--fresh", action="store_true", help="measure a first-ever login (default: a returning player's, after a first session is saved)")
ap.add_argument("--profile", action="store_true", help="where the time goes in frames over 50 ms (slows every frame down: the times read high)")
ap.add_argument("--made", action="store_true", help="the garbage collector held off: how much is made (allocated) each 5 s, and by which timer")
ap.add_argument("--where", action="store_true", help="with --made: which lines make it (sampled; the run is slower)")
ap.add_argument("--save", help="write the saved data after the run to this file (to reuse with the saved argument)")
ap.add_argument("--budget-held", type=int, default=0, help="KB Wolf may hold after login (0: report only)")
ap.add_argument("--budget-frame", type=float, default=0, help="ms the slowest frame may take (0: report only)")
# (Update 119, Jay: "the peak is very much real") what the game's memory list shows is the peak with garbage, not the
# held number after a forced collect: budgeted too
# (Update 150) the hourly prices on the channel: at 40 s a Wolf a day behind asks, this Wolf (a friend: no scan of its
# own, the hourly file) sends its whole market, and then takes the same transfer back as a Wolf a day behind would -
# both sides' work lands in the measured frames
ap.add_argument("--transfer", action="store_true", help="send and take a whole hourly-prices transfer at 40 s")
ap.add_argument("--budget-peak", type=int, default=0, help="KB Wolf may reach while running, garbage included (0: report only)")
# (Update 167, Jay: "Wolf is climbing a lot in memory/fps drop usage after AH") a visit to the auction house: open at
# 30 s with Wolf's window on its AH tab, a whole-house scan of ~40,000 listings across the price file's items (Wolf's own
# or another addon's: the same list), the sniper on an item for a minute, closed at 120 s - and the memory every 5 s
ap.add_argument("--budget-made", type=int, default=0, help="with --made: MB Wolf may make (allocate) in the whole run (0: report only)")
ap.add_argument("--ah", type=int, default=0, help="visit the auction house this many times: 90 s each, every 150 s from 30 s (a full scan each, prices moved, the sniper)")
# (Update 183, Jay: "slight lag when I hit a node and loot... Wolf is running at 125 mb solid") a farming run: a session of
# 45 kinds of loot already in it, on screen, then a node looted every 12 s from 40 s on (its loot window, its lines, the
# bags): each loot's frames (the loot's own and the 4 s after) timed apart
ap.add_argument("--farm", type=int, default=0, help="loot this many nodes, one every 12 s from 40 s")
ap.add_argument("--budget-loot", type=float, default=0, help="with --farm: ms the slowest frame after a loot may take (0: report only)")
a = ap.parse_args()

here = os.path.dirname(os.path.abspath(__file__))
# a returning player: a first session played and saved, then the login measured with that saved data
if not a.fresh and not a.saved:
    import subprocess, tempfile
    a.saved = os.path.join(tempfile.mkdtemp(), "WolfOfBootyBay.lua")
    subprocess.run([sys.executable, os.path.abspath(__file__), a.root, a.feed, "--fresh", "--seconds", "90", "--top", "0",
                    "--save", a.saved], check=True, stdout=subprocess.DEVNULL)
    print("(a first session played and saved: %d KB of saved data)" % (os.path.getsize(a.saved) / 1024))
lua = L51.LuaRuntime(unpack_returned_tuples=True)
lua.execute(open(os.path.join(here, 'wowmock.lua')).read())
lua.execute(open(os.path.join(here, 'layout.lua')).read())
# (a file of Lua run before the addon loads: e.g. the real item classes, /tmp/realitems.lua)
if os.environ.get("WOLF_PRE"): lua.execute(open(os.environ["WOLF_PRE"], encoding="utf-8").read())
if a.at_feed:
    import re as _re
    _b = _re.search(r'built = (\d+)', open(a.feed, encoding='utf-8', errors='replace').read(5000))
    if _b: lua.execute("mock.now = %d" % (int(_b.group(1)) + 600))
toc = [l.strip().replace('\\', '/') for l in open(os.path.join(a.root, 'WolfOfBootyBay.toc')) if l.strip() and not l.startswith('#')]
ns = lua.eval('{}')
loader = lua.eval('''function(src, name, ns)
  local f, e = loadstring(src, "@" .. name)
  if not f then mock.err("load " .. name, e) return end
  mock.call("run " .. name, f, "WolfOfBootyBay", ns)
end''')
mem = lua.eval('function(full) if full then collectgarbage("collect") end return collectgarbage("count") end')

m0 = mem(True)
if a.saved:
    lua.execute(open(a.saved, encoding='utf-8').read())
m_saved = mem(True)
for f in toc:
    path = a.feed if f == 'Data/Feed.lua' else os.path.join(a.root, f)
    loader(open(path, encoding='utf-8').read(), f, ns)
m_files = mem(True)

if a.made:
    # each background job's allocations, by its name
    lua.eval('''function(FT)
      mock.madeJob = {}
      local real = FT.Job
      mock.jobRuns = {}
      FT.Job = function(name, n, step, done, budget)
        local key = tostring(name):gsub("%d+$", "")
        mock.jobRuns[key] = (mock.jobRuns[key] or 0) + 1
        mock.jobItems = mock.jobItems or {}
        mock.jobItems[key] = (mock.jobItems[key] or 0) + (n or 0)
        local function wrapped(i)
          local m0 = collectgarbage("count")
          local r = step(i)
          mock.madeJob[key] = (mock.madeJob[key] or 0) + collectgarbage("count") - m0
          return r
        end
        return real(name, n, wrapped, done, budget)
      end
    end''')(ns)
# one frame at a time, timed: all of Wolf's timers and OnUpdates of that frame
lua.execute('''
function mock.frame(step)
  local t0 = os.clock()
  mock.now = mock.now + step
  local due, keep = {}, {}
  for _, t in ipairs(mock.timers) do if t.at <= mock.now then due[#due + 1] = t else keep[#keep + 1] = t end end
  mock.timers = keep
  for _, t in ipairs(due) do mock.call("timer", t.fn) end
  for _, f in ipairs(mock.frames) do
    local u = f.__scripts.OnUpdate
    if u and f.__shown and f:IsVisible() then mock.call("OnUpdate", u, f, step) end
  end
  return (os.clock() - t0) * 1000
end
-- calls over 8 ms, by where the function is written
mock.slowCalls = {}
local realCall = mock.call
function mock.call(where, fn, ...)
  local t0 = os.clock()
  local ok = realCall(where, fn, ...)
  local ms = (os.clock() - t0) * 1000
  if ms > 8 then
    local i = debug.getinfo(fn, "S")
    mock.slowCalls[#mock.slowCalls + 1] = string.format("%.0f ms @%.1fs %s %s:%d", ms, GetTime() + 1795560000 - (mock.t0 or 0), where, i.short_src, i.linedefined)
  end
  return ok
end
-- a sampling profile of each frame: where the time goes (kept for frames over 50 ms)
mock.profiles = {}
function mock.profiled(fn, ...)
  local hits = {}
  debug.sethook(function()
    local parts = {}
    for lvl = 2, 40 do
      local i = debug.getinfo(lvl, "Sl")
      if not i then break end
      if i.short_src:find("%.lua$") and not i.short_src:find("wowmock") then
        parts[#parts + 1] = i.short_src:match("([^/]+)$") .. ":" .. (i.linedefined or 0)
      end
    end
    local key = table.concat(parts, " < ", 1, math.min(#parts, 4))
    hits[key] = (hits[key] or 0) + 1
    -- inclusive: every function on the stack, once a sample
    local once = {}
    for _, p in ipairs(parts) do if not once[p] then once[p] = true; hits["+" .. p] = (hits["+" .. p] or 0) + 1 end end
  end, "", 2000)
  local t0 = os.clock()
  fn(...)
  local ms = (os.clock() - t0) * 1000
  debug.sethook()
  return ms, hits
end
function mock.timed(fn) local t0 = os.clock(); fn(); return (os.clock() - t0) * 1000 end
''')
timed = lua.eval('mock.timed')
ms_loaded = timed(lua.eval('function() mock.fire("ADDON_LOADED", "WolfOfBootyBay") end'))
ms_login = timed(lua.eval('function() mock.fire("PLAYER_LOGIN") end'))
ms_world = timed(lua.eval('function() mock.fire("PLAYER_ENTERING_WORLD", true, false) end'))
lua.execute('mock.t0 = mock.now')
if a.transfer:
    lua.eval('''function(FT)
      local sent, H = {}, FT.Hist
      IsInGuild = function() return true end
      FT.S.shareSend = true
      local function Hear(prefix, sender, ...) mock.fire("CHAT_MSG_ADDON", prefix, table.concat({ ... }, "\\t"), "GUILD", sender) end
      C_Timer.After(40, function()
        local meta = FT.R().meta
        meta.lastFull, meta.lastPeer = 0, 0
        mock.transfer = { feed = meta.lastFeed, start = GetTime() }
        local real = C_ChatInfo.SendAddonMessage
        C_ChatInfo.SendAddonMessage = function(prefix, text, kind, target)
          sent[#sent + 1] = { prefix, text }
          return true
        end
        Hear("WOLFBBD", "Cass-Realm", "Q", "1", FT.WireKey and FT.WireKey() or FT.houseKey, H.Enc(time() - 86400), "-", "3")
        C_Timer.After(3, function()
          Hear("WOLFBBD", "Cass-Realm", "P", "1", UnitName("player"), H.Enc(meta.lastFeed or 0), "3", "2")
        end)
        -- when the sending's done: the same transfer taken in, as a Wolf a day behind
        local function Done()
          local last = sent[#sent]
          if not (last and last[2]:sub(1, 1) == "E") then C_Timer.After(1, Done) return end
          C_ChatInfo.SendAddonMessage = real
          mock.transfer.sent, mock.transfer.sendSecs = #sent, GetTime() - mock.transfer.start
          meta.lastFeed = time() - 86400
          for _, m in ipairs(sent) do
            local f = { strsplit("\\t", m[2]) }
            if f[1] == "C" or f[1] == "B" then Hear(m[1], "Fred-Realm", f[1], f[2], f[3], f[4], f[5], f[6], f[7]) end
          end
          local i = 0
          local function Next()
            for _ = 1, 3 do
              i = i + 1
              local m = sent[i]
              if not m then mock.transfer.took = FT.priceNews and FT.priceNews.kind return end
              local k = m[2]:sub(1, 1)
              if k == "Z" or k == "D" or k == "E" then Hear(m[1], "Fred-Realm", strsplit("\\t", m[2])) end
            end
            C_Timer.After(1, Next)
          end
          Next()
        end
        C_Timer.After(5, Done)
      end)
    end''')(ns)
if a.farm:
    lua.execute("mock.farmNodes = %d; mock.lootAt = {}" % a.farm)
    lua.eval('''function(FT)
      IsResting = function() return false end
      GetRealZoneText = function() return "Silithus" end
      LOOT_ITEM_SELF = "You receive loot: %s."
      LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d."
      local ids = {}
      FT.Hist.EachItem(function(id) if type(id) == "number" then ids[#ids + 1] = id end end)
      table.sort(ids)
      local carry = {}
      local realCount = GetItemCount
      local function Say(id, n)
        carry[id] = (carry[id] or 0) + n
        local link = "|cffffffff|Hitem:" .. id .. "::::::::60:::::|h[Item " .. id .. "]|h|r"
        mock.fire("CHAT_MSG_LOOT", n > 1 and ("You receive loot: " .. link .. "x" .. n .. ".") or ("You receive loot: " .. link .. "."))
      end
      -- what the bags hold: the test's own bags, and what was looted
      local C = C_Container
      local slots = function() local t = {}; for id, n in pairs(carry) do t[#t + 1] = { id, n } end; table.sort(t, function(x, y) return x[1] < y[1] end); return t end
      C.GetContainerNumSlots = function(b) return (b >= 0 and b <= 4) and 16 or 0 end
      C.GetContainerItemInfo = function(b, i)
        local x = slots()[b * 16 + i]
        return x and { itemID = x[1], stackCount = x[2], hyperlink = "|Hitem:" .. x[1] .. "::|h[x]|h", quality = 1, isBound = false } or nil
      end
      C.GetContainerItemID = function(b, i) local x = slots()[b * 16 + i]; return x and x[1] or nil end
      C.GetContainerItemLink = function(b, i) local x = slots()[b * 16 + i]; return x and ("|Hitem:" .. x[1] .. "::|h[x]|h") or nil end
      C_Timer.After(30, function()
        FT.db.session = nil
        FT.Session.Start(true)
        local s = FT.db.session
        for k = 1, 45 do local id = ids[k * 97 % #ids + 1]; s.items[id] = k; carry[id] = k end
        s.loots, s.secs = 200, 3600
        FT.Session.SetOnScreen(true)
        for i = 1, mock.farmNodes do
          C_Timer.After(12 * i, function()
            mock.lootAt[i] = mock.now
            mock.fire("LOOT_READY"); mock.fire("LOOT_OPENED")
            Say(10620, 2); Say(ids[(i * 31) % 45 * 97 % #ids + 1], 1)
            mock.fire("BAG_UPDATE", 0); mock.fire("BAG_UPDATE_DELAYED"); mock.fire("LOOT_CLOSED")
          end)
        end
      end)
    end''')(ns)
if a.ah:
    lua.execute("mock.ahVisits = %d" % a.ah)
    lua.eval('''function(FT)
      local AH = C_AuctionHouse
      local ids = {}
      FT.Hist.EachItem(function(id) if type(id) == "number" then ids[#ids + 1] = id end end)
      table.sort(ids)
      local list, seed = {}, 7
      local function rnd(n) seed = (seed * 1103515245 + 12345) % 2147483648; return seed % n end
      local sellers = {}
      for i = 1, 400 do sellers[i] = "Seller" .. i end
      while #list < 40000 and #ids > 0 do
        local id = ids[rnd(#ids) + 1]
        list[#list + 1] = { id, 1 + rnd(20), 100 + rnd(500000), sellers[rnd(400) + 1] }
      end
      mock.ahList = #list
      AH.GetNumReplicateItems = function() return mock.ahOpenList and #list or 0 end
      AH.GetReplicateItemInfo = function(i)
        local x = list[i + 1]
        if not x then return end
        return "x", nil, x[2], 1, false, 1, nil, 0, 0, x[3] * x[2], 0, 0, false, x[4], nil, false, x[1]
      end
      -- the sniper's answers: a real commodity's book, 200 listings, each its own table as the game gives them
      AH.GetNumCommoditySearchResults = function(id) return (FT.ahOpen and id == ids[5]) and 200 or 0 end
      AH.HasFullCommoditySearchResults = function() return true end
      AH.GetCommoditySearchResultInfo = function(id, i)
        return { itemID = id, unitPrice = 900000 + i * 1000 + rnd(500), quantity = 1 + rnd(20), owners = { sellers[1 + (i % 400)] },
          totalNumberOfOwners = 1, timeLeftSeconds = 3600 * (1 + rnd(40)), containsOwnerItem = false, auctionID = i }
      end
      local realRep = AH.ReplicateItems
      AH.ReplicateItems = function(...)
        mock.ahAsked = true
        C_Timer.After(4, function() mock.ahOpenList = true; mock.fire("REPLICATE_ITEM_LIST_UPDATE") end)
        if realRep then return realRep(...) end
      end
      local function Visit(v)
        mock.ahMark = "open"
        FT.db.lastReplicate = 0
        mock.ahAsked, mock.ahOpenList = false, false
        -- the prices moved since the last visit
        for _, x in ipairs(list) do x[3] = math.max(1, math.floor(x[3] * (0.9 + rnd(21) / 100))) end
        mock.fire("AUCTION_HOUSE_SHOW")
        C_Timer.After(1, function()
          if v == 1 and FT.Toggle then pcall(FT.Toggle) end
          -- nobody asked for the scan (auto scan off): another addon's, read the same way
          if not mock.ahAsked then FT.Scanner.otherReplicateAt = GetTime(); mock.ahOpenList = true; mock.fire("REPLICATE_ITEM_LIST_UPDATE") end
        end)
        -- the sniper on one item for a minute: answers as they're asked
        C_Timer.After(20, function()
          local SN = FT.Snipe
          if SN and SN.Snipe and ids[5] then
            -- (the server answers what was asked, 0.3 s later: an answer nobody asked for is read in full)
            if not mock.ahAnswers then
              mock.ahAnswers = true
              local realSend = AH.SendSearchQuery
              AH.SendSearchQuery = function(key, ...)
                local id = type(key) == "table" and key.itemID
                if id and FT.ahOpen then C_Timer.After(0.3, function() if FT.ahOpen then mock.fire("COMMODITY_SEARCH_RESULTS_UPDATED", id) end end) end
                if realSend then return realSend(key, ...) end
              end
            end
            pcall(SN.Snipe, ids[5], 915000) -- (a snipe price under most of the 200 listings, as one is)
          end
        end)
        C_Timer.After(90, function()
          mock.ahMark = "closed"
          if FT.Snipe and FT.Snipe.Stop then pcall(FT.Snipe.Stop) end
          mock.fire("AUCTION_HOUSE_CLOSED")
          if v == 1 and FT.Toggle and FT.frame and FT.frame:IsShown() then pcall(FT.Toggle) end
        end)
      end
      for v = 1, mock.ahVisits do C_Timer.After(30 + 150 * (v - 1), function() Visit(v) end) end
      -- (the test's own list: not Wolf's to hold, once the last visit's over)
      C_Timer.After(30 + 150 * (mock.ahVisits - 1) + 91, function() for k = #list, 1, -1 do list[k] = nil end end)
    end''')(ns)
frame = lua.eval('mock.frame')
step = 1 / a.fps
lua.execute("function GetFramerate() return %f end" % a.fps)
frames, peak, t = [], mem(False), 0.0
ahMarks, ahHeld = [], []
ahHeldAt = set(int(x / step) for x in [25] + [28 + 150 * v for v in range(1, a.ah)] + [122 + 150 * v for v in range(a.ah)] + [a.seconds - 1])
prof, profiles = lua.eval('mock.profiled'), []
peak_at = 0
n = int(a.seconds / step)
if a.made:
    lua.execute('''
      collectgarbage("collect"); collectgarbage("stop")
      mock.madeBy = {}
      local realCall = mock.call
      function mock.call(where, fn, ...)
        local m0 = collectgarbage("count")
        local ok = realCall(where, fn, ...)
        local d = collectgarbage("count") - m0
        local from = tonumber(os.getenv("WOLF_MADE_FROM"))
        if from and GetTime() + 1795560000 - (mock.t0 or 0) < from then return ok end
        if d > (tonumber(os.getenv("WOLF_MADE_MIN")) or 500) and (where ~= "timer" or os.getenv("WOLF_MADE_TIMERS")) then
          local i = debug.getinfo(fn, "S")
          local k = i.short_src:match("([^/]+)$") .. ":" .. i.linedefined
          mock.madeBy[k] = (mock.madeBy[k] or 0) + d
        end
        return ok
      end''')
    if a.where:
        # (Update 97, Jay: "the game stutters... memory 100, 150, 90, 200, 100 for 5-6 seconds") what's made, by the line
        # running when it was made (sampled every 500 instructions) and by every function on the stack (+)
        lua.execute('''
          mock.madeAt = {}
          local last = collectgarbage("count")
          debug.sethook(function()
            local now = collectgarbage("count")
            local d = now - last
            last = now
            if d <= 0 then return end
            local once = {}
            for lvl = 2, 30 do
              local i = debug.getinfo(lvl, "Sl")
              if not i then break end
              if i.short_src:find("%.lua$") and not i.short_src:find("wowmock") then
                local f = i.short_src:match("([^/]+)$")
                if not once.top then once.top = true; local k = f .. ":" .. (i.currentline or 0); mock.madeAt[k] = (mock.madeAt[k] or 0) + d end
                local k = "+" .. f .. ":" .. (i.linedefined or 0)
                if not once[k] then once[k] = true; mock.madeAt[k] = (mock.madeAt[k] or 0) + d end
              end
            end
            last = collectgarbage("count") -- (the sampler's own tables aren't Wolf's)
          end, "", 500)''')
    made0 = mem(False)
    marks = []
for i in range(n):
    if a.profile:
        ms, hits = prof(frame, step)
    else:
        ms, hits = frame(step), {}
    if a.profile and ms > 50:
        tot = sum(v for k, v in hits.items() if not k.startswith("+")) or 1
        top = sorted(((v, k) for k, v in hits.items() if not k.startswith("+")), reverse=True)[:6]
        top += sorted(((v, k) for k, v in hits.items() if k.startswith("+")), reverse=True)[:22]
        profiles.append((ms, t, [(round(100 * v / tot), k) for v, k in top]))
    t += step
    frames.append((ms, t))
    if a.made and i % (int(5 / step) if a.ah else 300) == 0:
        marks.append((round(t), mem(False) - made0))
    if i % 30 == 0 and not a.made:
        m = mem(False)
        if m > peak: peak, peak_at = m, t
    if a.ah and i % int(5 / step) == 0:
        ahMarks.append((round(t), mem(False) - m0, sum(f[0] for f in frames[-int(5 / step):])))
    if a.ah and i in ahHeldAt and not a.made: # (a full collect would reset what --made counts)
        ahHeld.append((round(t), mem(True) - m0))
if a.made:
    print("  made (allocated) by second: " + ", ".join("%ds %d MB" % (tt, mm / 1024) for tt, mm in marks))
    mj = lua.eval('mock.madeJob')
    for k, v in sorted(((k, mj[k]) for k in mj), key=lambda x: -x[1])[:15]:
        print("    job %-22s %7d KB  (%d runs, %d items)" % (k, v, lua.eval('mock.jobRuns')[k] or 0, lua.eval('mock.jobItems')[k] or 0))
    mb = lua.eval('mock.madeBy')
    for k, v in sorted(((k, mb[k]) for k in mb), key=lambda x: -x[1])[:15]:
        print("    %7d KB  %s" % (v, k))
    if a.where:
        lua.execute('debug.sethook()')
        ma = lua.eval('mock.madeAt')
        rows = sorted(((k, ma[k]) for k in ma), key=lambda x: -x[1])
        print("  made by line (where it ran):")
        for k, v in [r for r in rows if not r[0].startswith("+")][:25]:
            print("    %7d KB  %s" % (v, k))
        print("  made by function (all it called, +):")
        for k, v in [r for r in rows if r[0].startswith("+")][:40]:
            print("    %7d KB  %s" % (v, k))
    lua.execute('collectgarbage("restart")')
m_after = mem(True)

print("Wolf at login, %d s of play (%s)" % (a.seconds, os.path.basename(a.feed)))
if a.ah:
    print("  the AH: %d visits, %s listings each, every 150 s from 30 s" % (a.ah, lua.eval("mock.ahList")))
    print("  memory (garbage included) / Wolf's ms in the last 5 s:")
    print("    " + ", ".join("%ds %d MB/%d ms" % (tt, mm / 1024, ms) for tt, mm, ms in ahMarks))
    print("  held (after a full collect): " + ", ".join("%ds %d KB" % (tt, mm) for tt, mm in ahHeld))
print("  saved data loaded      %7d KB" % (m_saved - m0))
print("  the addon's files      %7d KB  (price feed included)" % (m_files - m_saved))
print("  login events           %7.0f ms  (loaded %.0f, login %.0f, world %.0f)" % (ms_loaded + ms_login + ms_world, ms_loaded, ms_login, ms_world))
print("  peak while running     %7d KB  at %.0f s (garbage included)" % (peak - m0, peak_at))
print("  held after login       %7d KB  (after a full collect)" % (m_after - m0))
slow = sorted(frames, reverse=True)
worstLoot = 0
if a.farm:
    at = [x - lua.eval("mock.t0") for x in lua.eval("mock.lootAt").values()]
    near = [[f for f in frames if x - 0.03 <= f[1] <= x + 4] for x in at]
    per = [max(n) for n in near if n]
    if per:
        worstLoot = max(p[0] for p in per)
        print("  a loot (%d): slowest frame %.0f ms (typical %.0f), Wolf's work in the 4 s after it %.0f ms typical" % (len(per), worstLoot,
            sorted(p[0] for p in per)[len(per) // 2], sorted(sum(f[0] for f in n) for n in near if n)[len(per) // 2]))
        # where in those 4 seconds the work falls
        by = {}
        for x, n in zip(at, near):
            for ms, tt in n:
                if ms > 2: by.setdefault(round(tt - x, 1), []).append(ms)
        print("  work after a loot by moment: " + ", ".join("+%.1fs %.0f ms x%d" % (k, sum(v) / len(v), len(v)) for k, v in sorted(by.items())))
print("  slowest frames: " + ", ".join("%.0f ms @%.1fs" % f for f in slow[:8]))
for ms, at, top in profiles:
    print("  frame %.0f ms @%.1fs:" % (ms, at))
    for pct, k in top: print("      %3d%%  %s" % (pct, k))
sc = lua.eval('mock.slowCalls')
print("  slow calls: \n    " + "\n    ".join(sc[i] for i in range(1, min(len(sc), 25) + 1)))
# (Update 143) Wolf's share of the game's main thread, second by second: what a CPU meter sees of Wolf
bysec = {}
for ms, tt in frames: bysec[int(tt)] = bysec.get(int(tt), 0) + ms
busy = sorted(bysec.items(), key=lambda x: -x[1])[:3]
print("  busiest seconds (Wolf's work in that second): " + ", ".join("%.0f ms @%ds (%.0f%%)" % (v, k, v / 10) for k, v in busy))
print("  frames over 16 ms: %d, over 50 ms: %d; Wolf's time in all frames: %.0f ms"
      % (sum(1 for f in frames if f[0] > 16), sum(1 for f in frames if f[0] > 50), sum(f[0] for f in frames)))

# what's held, by the table (or cache) that holds it
size = lua.eval(r'''function(FT, top)
  local seen = { [_G] = true, [mock] = true, [string] = true, [table] = true, [math] = true }
  local groups, gtables = {}, {}
  local function grp(path)
    local last = path:match(".*%^([^%^]+)$") or path
    return (last:match("^([^%.]+%.?[^%.]*)") or last)
  end
  local function walk(v, path)
    local t = type(v)
    if t == "string" then if not seen[v] then seen[v] = true; local g = grp(path); groups[g] = (groups[g] or 0) + #v + 24 end return end
    if t == "function" then
      if seen[v] then return end seen[v] = true
      for i = 1, 255 do local n, x = debug.getupvalue(v, i); if not n then break end walk(x, path .. "^" .. n) end
      return
    end
    if t ~= "table" or seen[v] then return end
    seen[v] = true
    local own = 56
    for k in pairs(v) do own = own + 40 end
    local g = grp(path)
    groups[g] = (groups[g] or 0) + own
    gtables[g] = (gtables[g] or 0) + 1
    for k, x in pairs(v) do
      walk(k, path .. ".#k")
      walk(x, path .. "." .. (type(k) == "string" and k or "#"))
    end
    local mt = getmetatable(v); if type(mt) == "table" then walk(mt, path .. ".<mt>") end
  end
  for k, v in pairs(FT) do walk(v, "FT." .. tostring(k)) end
  local rows, tot = {}, 0
  for g, s in pairs(groups) do rows[#rows + 1] = { g, s }; tot = tot + s end
  table.sort(rows, function(a, b) return a[2] > b[2] end)
  local out = { string.format("  what's held (estimated %d KB), biggest first:", tot / 1024) }
  for i = 1, top do local r = rows[i]; if r then out[#out + 1] = string.format("    %7d KB %7d tables  %s", r[2] / 1024, gtables[r[1]] or 0, r[1]:sub(1, 100)) end end
  return table.concat(out, "\n")
end''')
print(size(ns, a.top))
if a.save:
    lua.execute('mock.fire("PLAYER_LOGOUT")')
    ser = lua.eval(r'''function()
      local out, seen = {}, {}
      local function key(k)
        if type(k) == "string" and k:match("^[%a_][%w_]*$") then return k end
        if type(k) == "string" then return "[" .. string.format("%q", k) .. "]" end
        return "[" .. tostring(k) .. "]"
      end
      local function w(v, ind)
        local t = type(v)
        if t == "string" then out[#out + 1] = string.format("%q", v)
        elseif t == "number" then out[#out + 1] = (v == math.floor(v) and math.abs(v) < 2^53) and string.format("%d", v) or string.format("%.17g", v)
        elseif t == "boolean" then out[#out + 1] = tostring(v)
        elseif t == "table" and not seen[v] then
          seen[v] = true
          out[#out + 1] = "{\n"
          for k, x in pairs(v) do
            local tk, tx = type(k), type(x)
            if (tk == "string" or tk == "number") and (tx == "string" or tx == "number" or tx == "boolean" or tx == "table") then
              out[#out + 1] = ind .. "  " .. key(k) .. " = "; w(x, ind .. "  "); out[#out + 1] = ",\n"
            end
          end
          out[#out + 1] = ind .. "}"
        else out[#out + 1] = "nil" end
      end
      out[#out + 1] = "WolfOfBootyBayDB = "
      w(WolfOfBootyBayDB, "")
      return table.concat(out)
    end''')
    open(a.save, "w", encoding="utf-8").write(ser())
if a.transfer:
    tr = lua.eval("mock.transfer")
    if tr is None: print("transfer: never started")
    else: print("transfer: %s messages sent in %.0f s, taken as %s" % (tr.sent, tr.sendSecs or -1, tr.took))
if os.environ.get("WOLF_POST"): lua.execute("return function(...) " + open(os.environ["WOLF_POST"]).read() + " end")(ns)
errs = list(lua.eval("mock.errors").values())
if errs:
    print("ERRORS:", len(errs)); print(errs[0][:800])
bad = []
if a.budget_held and m_after - m0 > a.budget_held: bad.append("held %d KB > %d" % (m_after - m0, a.budget_held))
if a.budget_peak and peak - m0 > a.budget_peak: bad.append("peak %d KB > %d" % (peak - m0, a.budget_peak))
if a.budget_loot and worstLoot > a.budget_loot: bad.append("a loot's frame %.0f ms > %.0f" % (worstLoot, a.budget_loot))
if a.budget_frame and slow[0][0] > a.budget_frame: bad.append("slowest frame %.0f ms > %.0f" % (slow[0][0], a.budget_frame))
if a.made and a.budget_made and marks and marks[-1][1] / 1024 > a.budget_made: bad.append("made %d MB > %d" % (marks[-1][1] / 1024, a.budget_made))
if bad:
    print("OVER BUDGET: " + "; ".join(bad)); sys.exit(1)
