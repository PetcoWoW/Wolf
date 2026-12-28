-- Wolf: the engine (Update 131; this file was a spare: it held Wolf Flip and its sniper, Updates 89-122). Replaces the brain, the Outlook and the Eye's guesses with five plain layers that
-- write one record per item, the last one deciding (Jay: "each layer is incredibly simple and they all speak the same
-- language"). The rules are the price study's (Dec 11, 2026: 87,196 item-days on twelve US houses, every rule kept
-- only if it held on both halves of the houses; the skill wolf-market-read has them):
--   1 Facts    what the item is: its group (the game's class and subclass), a vendor's goods
--   2 Prices   the robot's read (usual trading price, normal swing, the day's trading price, sell-through, sales against
--              usual, and the hour's book moves) and the price you see now (your scans, the network, the feed)
--   3 Read     where the day's trading price sits against usual; the trap flags (unsold, calm item, shock, volume
--              off, group down); a lone cheap listing
--   4 Events   the item's group: quiet, watching (listings piling up while the price holds), falling, settling
--   5 Call     the rule table, first match wins:
--                group watching or falling     no buys on it
--                lone cheap listing            BUY (a snipe: 94% made money)
--                dip, 2+ flags                 TRAP (36% stay down)
--                dip, 1 flag                   a risky dip: no call
--                dip, no flags                 BUY (71% bounced 10%+ within 3 days)
--                anything else                 nothing to do
-- (Update 187: what's a buy, and its plan, are the call engine's: Extra/UI1.lua.) Every call that changes is logged with its time (the
-- replay grades them). The game only compares: the history is the robot's work.
local _, FT = ...
local L = FT.L

local E = {}
FT.Engine = E

local DIP = 0.85          -- a market dip: the day's trading price 15%+ under its usual
local CHEAP = 0.80        -- a lone cheap listing: 20%+ under its usual low...
local CHEAP_SOLD, CHEAP_TOP = 0.75, 1.30 -- (Update 187) ...and 25%+ under what it sells for, not on a spike
local AGREE = 0.10        -- (Update 187) a dip is there to buy: its cheapest listing 10% over what it sold for at most
local NORMAL = 0.90       -- ...while the trading price is normal (Update 187: as the robot grades it)
local UNSOLD, CALM, SHOCK = 0.30, 0.10, 3
local VOL_LOW, VOL_HIGH = 0.5, 2
local GROUP_DOWN = 0.85   -- the group's day: down 15%+
local G_FALL, G_FLAT, G_FLOOD, G_EASED, G_STILL = 0.92, 0.97, 1.30, 1.15, 0.03
local G_MIN = 5           -- a group's hour needs 5 of its items in the book
local LIVE_AGE = 6 * 3600 -- a price older than this isn't "now" for a snipe
local LOG_MAX = 400

---------------------------------------------------------------------------
-- 1 Facts
---------------------------------------------------------------------------
-- (Update 162, Jay's error "attempt to compare number with string") an item's group and a group's name were kept in
-- one table: a group's number (class x 100 + subclass, 709 herbs) is also some item's ID, so an item could come out
-- grouped under "Herb" - and the group list, numbers and a word, couldn't be sorted. Two tables now.
local groupOf, groupName = {}, {}
local function Group(id)
    local g = groupOf[id]
    if g ~= nil then return g or nil, g and groupName[g] end
    local info = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    if not info then return nil end
    local _, _, subName, _, _, cls, sub = info(id)
    cls, sub = tonumber(cls), tonumber(sub)
    g = cls and sub and (cls * 100 + sub) or false
    groupOf[id] = g
    if g and subName and not groupName[g] then groupName[g] = subName end
    return g or nil, g and groupName[g]
end
E.Group = Group

---------------------------------------------------------------------------
-- 2 Prices
---------------------------------------------------------------------------
local function Med(t)
    local n = #t
    if n == 0 then return nil end
    table.sort(t)
    local m = math.floor(n / 2)
    return n % 2 == 1 and t[m + 1] or (t[m] + t[m + 1]) / 2
end
E.Med = Med

-- (Update 170, Jay's "History.lua: script ran too long" opening Wolf) the median low of the week before today. Today's
-- charts ask it of 40 items in each of up to six groups, and it read them through the shared 60-day build - after
-- every hourly price file, 240 items' 60 days (your scans, Auctionator's, the robot's) in the one frame Wolf opened in.
-- Now: only the 8 days it reads (H.RecentDays, not kept), and kept for the day - days before today don't change
local lowsBuf = {}
local lowOf, lowDay = {}, nil
local stockOf, stockBuf = {}, {} -- (Update 176) id -> usual listed (false: not known); a buffer
local function UsualLow(id)
    if not (FT.Hist and (FT.Hist.RecentDays or FT.Hist.Daily)) then return nil end
    local today = FT.Day()
    -- (and when the robot's file starts a new day: its lows of yesterday come with it)
    local ft = FT.Feed and FT.Feed.Time and FT.Feed.Time()
    local stamp = today * 100000 + (ft and FT.Day(ft) or 0) % 100000
    if lowDay ~= stamp then wipe(lowOf); wipe(stockOf); lowDay = stamp end
    local c = lowOf[id]
    if c ~= nil then return c or nil end
    wipe(lowsBuf)
    wipe(stockBuf)
    for _, d in ipairs((FT.Hist.RecentDays or FT.Hist.Daily)(id, 8) or {}) do
        if d.day < today and d.l and d.l > 0 then lowsBuf[#lowsBuf + 1] = d.l end
        if d.day < today and d.v and d.v > 0 then stockBuf[#stockBuf + 1] = d.v end
    end
    c = #lowsBuf >= 4 and Med(lowsBuf) or nil
    lowOf[id] = c or false
    stockOf[id] = #stockBuf >= 4 and Med(stockBuf) or false
    return c
end
-- (Update 176, from Umbral Market's "Selling out") how many are usually listed: the middle of the last week's days
-- (4 or more), read with the usual low (the same days, the same cache). nil: not known
-- peek: only what's worked out already (the sell alerts look over everything you hold at once: a week of history
-- each, all in one frame, could run too long; what you hold is worked out in the background - WarmLows)
function E.UsualStock(id, peek)
    if not id then return nil end
    if peek then
        local ft = FT.Feed and FT.Feed.Time and FT.Feed.Time()
        local stamp = FT.Day() * 100000 + (ft and FT.Day(ft) or 0) % 100000
        if lowDay ~= stamp then return nil end
        return stockOf[id] or nil
    end
    UsualLow(id)
    local v = stockOf[id]
    return v or nil
end
E.UsualLowOf = UsualLow -- (tests: the snipe rule's usual low)
-- (a new day of your own scans for yesterday, a house switch: read again)
FT.On("FT_HOUSE_CHANGED", function() lowDay = nil end)

---------------------------------------------------------------------------
-- 4 Events: the group's state, from every item the robot read in it (cached until the feed changes)
---------------------------------------------------------------------------
local groups, groupsAt = {}, nil
local base, baseAt = {}, nil
-- (Update 145) this file's own read of the groups (what a Wolf passes on), and the read Wolf goes by: a newer one
-- from the Wolf network when it has come (Sources\Feed.lua, F.Overlay), else this file's
local STATE_OF = { f = "falling", w = "watching", s = "settling", q = "quiet" }
-- (Update 185) one item into its group's numbers; and the numbers into the groups' states
local function Gather(acc, id)
    local F = FT.Feed
    local g = Group(id)
    local r = g and ((F.Overlay and F.Overlay() and F.BaseRead) or F.Read)(id)
    if not r then return end
    local a = acc[g]
    if not a then a = { day = {}, p24 = {}, l24 = {}, p6 = {}, fell = {}, sample = id }; acc[g] = a end
    if r.vwap then a.day[#a.day + 1] = r.vwap / r.usual end
    if r.p24 and r.l24 then
        a.p24[#a.p24 + 1], a.l24[#a.l24 + 1] = r.p24, r.l24
        if r.p6 then a.p6[#a.p6 + 1] = r.p6 end
        if r.fell then a.fell[#a.fell + 1] = r.fell end
    end
end
local function Settle(acc)
    local out = {}
    for g, a in pairs(acc) do
        local s = { name = groupName[g], state = "quiet", sample = a.sample }
        if #a.day >= 3 then s.day = Med(a.day) end
        if #a.p24 >= G_MIN then
            s.p24, s.l24 = Med(a.p24), Med(a.l24)
            s.p6 = #a.p6 >= G_MIN and Med(a.p6) or nil
            s.fell = #a.fell >= G_MIN and Med(a.fell) or nil
            if s.p24 <= G_FALL then s.state = "falling"
            elseif s.l24 >= G_FLOOD and s.p24 >= G_FLAT then s.state = "watching"
            elseif s.fell and s.fell <= G_FALL and s.p6 and math.abs(s.p6 - 1) <= G_STILL and s.l24 <= G_EASED then s.state = "settling" end
        end
        out[g] = s
    end
    return out
end
local warming = nil -- the hour whose groups are being worked out in the background
local function FileGroups()
    local F = FT.Feed
    local h = F and F.House and F.House()
    local at = h and h.t or 0
    if baseAt == at or (warming == at and at > 0) then return base end
    baseAt = at
    base = {}
    if not h then return base end
    local acc = {}
    for id in pairs(F.ReadIDs()) do Gather(acc, id) end
    base = Settle(acc)
    return base
end
-- (Update 185) an hour that came in while you play: its groups worked out a little each frame (all at once was 30 ms, one
-- frame of the game), the hour before's standing until then; done() either way
function E.WarmGroups(done)
    local F = FT.Feed
    local h = F and F.House and F.House()
    if not h or baseAt == h.t then return done() end
    local at, acc, ids = h.t, {}, {}
    for id in pairs(F.ReadIDs()) do ids[#ids + 1] = id end
    warming = at
    local over = false
    local function Over()
        if over then return end
        over = true
        if warming == at then warming = nil end
        done()
    end
    FT.Job("engine:groups", #ids, function(k) Gather(acc, ids[k]) end, function()
        local now = F.House()
        if now and now.t == at then base, baseAt, groupsAt = Settle(acc), at, nil end
        Over()
    end)
    C_Timer.After(20, Over) -- (never left waiting)
end
E.RobotGroups = FileGroups
local function GroupStates()
    local F = FT.Feed
    local at = F and F.ReadT and F.ReadT() or 0
    if groupsAt == at then return groups end
    groupsAt = at
    local o = F and F.Overlay and F.Overlay()
    if not o then groups = FileGroups() return groups end
    groups = {}
    local function N(v) local n = v and v ~= "" and tonumber(v, 36) return n and n / 1000 or nil end
    for g, part in pairs(o.groups) do
        local st, p24, l24, day, p6, fell, sample = part:match("^(%a),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),?(.*)$")
        if st then
            local sid = sample and sample ~= "" and tonumber(sample, 36) or nil
            if sid then Group(sid) end
            groups[g] = { name = groupName[g], state = STATE_OF[st] or "quiet", sample = sid, p24 = N(p24), l24 = N(l24), day = N(day), p6 = N(p6), fell = N(fell) }
        end
    end
    return groups
end
---------------------------------------------------------------------------
-- 4b (Update 132) Live: the group, from the prices Wolfs see right now
---------------------------------------------------------------------------
-- The robot reads the market once an hour. Between its reads, every price a Wolf on the server sees at the auction
-- house (their searches, scans, the channel) is held against that item's last 24 hours of lows; when five or more
-- of a group's items seen in the last 90 minutes sit 8%+ under theirs (the median), the group is falling now - the
-- same line the robot's read uses, an hour sooner. Crashes grind (the study: 5% bounce within 12 hours), so a live
-- price back up doesn't end the robot's "falling": the next read does.
local LIVE_FRESH, LIVE_EVERY = 90 * 60, 60
local live, liveAt, liveSig = {}, 0, ""
local lowsA, lowsB, liveBuf = {}, {}, {}
local function LiveStates(force)
    local now = time()
    if not force and now - liveAt < LIVE_EVERY then return live end
    liveAt = now
    wipe(live)
    local F = FT.Feed
    local h = F and F.House and F.House()
    if not (h and F.ReadIDs and FT.Hist and FT.Hist.Latest) then return live end
    local feedT = h.t or 0
    local acc = {}
    for id in pairs(F.ReadIDs()) do
        local x = FT.Hist.Latest(id)
        if x and not x.gone and x.p and x.source ~= "feed" and x.t > feedT and now - x.t <= LIVE_FRESH then
            local g = Group(id)
            -- (Update 132.1, Jay's chat: "Book", "Staves" falling) materials and consumables only: gear and recipes
            -- list a few odd pieces each and their lows jump around
            local cls = g and math.floor(g / 100)
            if g and (cls == 0 or cls == 7) and F.HourLowsInto(id, lowsA, lowsB) and #lowsA >= 12 then
                local lastHour = lowsA[#lowsA]
                wipe(liveBuf)
                for i = 1, #lowsA do liveBuf[i] = lowsA[i] end
                local base = Med(liveBuf)
                -- and under the robot's own last hour too: a price that's only night-time cheap (its last hour was
                -- low as well) isn't a fall that started now
                if base and base > 0 and lastHour and x.p <= lastHour * 0.97 then
                    local a = acc[g]
                    if not a then a = { r = {}, t = 0 }; acc[g] = a end
                    a.r[#a.r + 1] = x.p / base
                    if x.t > a.t then a.t = x.t end
                end
            end
        end
    end
    for g, a in pairs(acc) do
        if #a.r >= G_MIN then live[g] = { p = Med(a.r), n = #a.r, t = a.t } end
    end
    return live
end
E.LiveStates = LiveStates

local merged, mergedAt, mergedLive = {}, nil, nil
local function Merged()
    local robot = GroupStates()
    local lv = LiveStates()
    if mergedAt == groupsAt and mergedLive == liveAt then return merged end
    mergedAt, mergedLive = groupsAt, liveAt
    wipe(merged)
    for g, s in pairs(robot) do merged[g] = s end
    for g, l in pairs(lv) do
        local s = merged[g]
        local m = {}
        if s then for k, v in pairs(s) do m[k] = v end else m.name, m.state, m.sample = groupName[g], "quiet", nil end
        m.live = l
        if l.p <= G_FALL and m.state ~= "falling" then m.state, m.p24, m.liveFall = "falling", l.p, true end
        merged[g] = m
    end
    return merged
end

function E.GroupState(id)
    local g = Group(id)
    return g and Merged()[g] or nil
end
function E.GroupOf(g) return Merged()[g] end
-- every group not quiet: { { key, name, state, p24, l24 }, ... } worst first (Today's alert)
function E.Alerts()
    local out = {}
    local rank = { falling = 1, watching = 2, settling = 3 }
    for g, s in pairs(Merged()) do
        if s.state ~= "quiet" then out[#out + 1] = { key = g, name = s.name, state = s.state, p24 = s.p24, l24 = s.l24, sample = s.sample, live = s.live } end
    end
    table.sort(out, function(a, b)
        if rank[a.state] ~= rank[b.state] then return rank[a.state] < rank[b.state] end
        return (a.p24 or 1) < (b.p24 or 1)
    end)
    return out
end

---------------------------------------------------------------------------
-- 3 Read
---------------------------------------------------------------------------
local FLAG_WORDS = {
    unsold = "most listings aren't selling", calm = "it rarely moves this much", shock = "a far bigger drop than its usual swings",
    quiet = "buyers have gone quiet", dumped = "it's being dumped", group = "its whole group is down",
    news = "news says it's going down",
}

-- (Update 144) the news guard. The Dec 9-11 replay (every US house, the three days after): clean dips on items a
-- story said would go down bounced 10%+ 36% of the time against 63% for the rest, and 75% stayed 15%+ down against
-- 56% - the same way in both halves of the houses. So a dip on an item with a "down" story this week is a Trap,
-- the story its reason. Only a story about the item itself (its items), not one about what it's made into.
local NEWS_DAYS = 7
local newsDown, newsAt = nil, nil
local function NewsDown(id)
    local I = FT.Intel
    if not (I and I.On and I.On("intel") and I.Entries) then return nil end
    if not newsDown or not newsAt or GetTime() - newsAt > 300 then
        newsDown, newsAt = {}, GetTime()
        local today = FT.Day()
        for _, e in ipairs(I.Entries()) do
            local seen = I.DayOf and I.DayOf(e.seen)
            if e.lean == "down" and type(e.items) == "table" and seen and seen >= today - NEWS_DAYS then
                for _, item in ipairs(e.items) do
                    local had = newsDown[item]
                    if not had or (I.DayOf(had.seen) or 0) < seen then newsDown[item] = e end
                end
            end
        end
    end
    return newsDown[id]
end
E.NewsDown = NewsDown
FT.On("FT_INTEL_CHANGED", function() newsDown = nil end)

-- (Update 144, Jay's freshness test: a BUY on a dip stayed a BUY after the dip was gone, until a /reload) the price
-- seen live - your search or scan, another Wolf's - within the last 90 minutes, newer than the hourly file, with its
-- cheapest listing back at 95% of the usual or more: the dip is over. Taking a buy away is always safe.
local BACK, BACK_AGE = 0.95, 90 * 60
local function Bounced(x)
    local readT = FT.Feed and FT.Feed.ReadT and FT.Feed.ReadT()
    return x.now and x.t and x.usual and readT and x.t > readT and time() - x.t <= BACK_AGE and x.now >= x.usual * BACK
end
E.Bounced = Bounced
E.FLAG_WORDS = FLAG_WORDS

function E.Read(id)
    local F = FT.Feed
    local r = F and F.Read and F.Read(id)
    local x = { id = id }
    local now, t, src, _, gone = FT.Price(id)
    x.now, x.t, x.src = now, t, src
    if not r then return x end
    x.usual, x.swing, x.vwap = r.usual, r.swing, r.vwap
    x.gone, x.low = gone, r.low
    x.dev = r.vwap and (r.vwap / r.usual - 1) or nil
    local flags = {}
    if r.vwap and r.vwap <= r.usual * DIP then
        x.dip = true
        if r.thru and r.thru < UNSOLD then flags[#flags + 1] = "unsold" end
        if r.swing and r.swing < CALM then flags[#flags + 1] = "calm" end
        if r.swing and r.swing > 0 and math.log(r.vwap / r.usual) / r.swing <= -SHOCK then flags[#flags + 1] = "shock" end
        if r.salesx and r.salesx < VOL_LOW then flags[#flags + 1] = "quiet" elseif r.salesx and r.salesx > VOL_HIGH then flags[#flags + 1] = "dumped" end
        local gs = E.GroupState(id)
        if gs and gs.day and gs.day <= GROUP_DOWN then flags[#flags + 1] = "group" end
    end
    x.flags = flags
    -- a lone cheap listing: the price you see now far under its usual low, while it trades normally
    -- (Update 176, Jay: "what if the price is incorrect, or it's like a bait price?") only a price Wolf saw itself
    -- (your scan or search, Blizzard's file, Auctionator) makes a cheap-listing buy: never another Wolf's alone, nor
    -- a saved one (after a reload Wolf can't tell whose it was)
    local seen = FT.Net and FT.Net.OWN_SOURCES or { full = true, mine = true, live = true, search = true, snipe = true, feed = true, auctionator = true }
    -- (Update 185) nor one that's sold out: its last price stands, but there's nothing to buy at it
    -- (Update 187) as the robot grades it: 25%+ under what it sells for, on an item that sells (graded Dec 9-23 at the
    -- listings that were there: right 75% of the time)
    if now and t and not gone and seen[src or ""] and time() - t <= LIVE_AGE and now <= r.usual * CHEAP_SOLD
        and r.vwap and r.vwap >= r.usual * NORMAL and r.vwap <= r.usual * CHEAP_TOP and not (r.thru and r.thru < UNSOLD) then
        local low = UsualLow(id)
        if low and now <= low * CHEAP then x.cheap, x.usualLow = true, low end
    end
    return x
end

---------------------------------------------------------------------------
-- 5 Call
---------------------------------------------------------------------------
local GROUP_SAY = { falling = "%s are falling: no buys until they settle", watching = "%s: listings are piling up, prices may follow" }

local cache, cacheAt = {}, nil
local function Log(id, c)
    local db = FT.db
    if not db then return end
    db.callLog = db.callLog or {}
    local log = db.callLog
    local last = db.callLast or {}
    db.callLast = last
    local key = c.verdict .. ":" .. c.tag
    if last[id] == key then return end
    last[id] = key
    log[#log + 1] = { time(), id, c.verdict, c.tag, math.floor((c.market and (c.market.vwap or c.market.now)) or 0) }
    while #log > LOG_MAX do table.remove(log, 1) end
end

---------------------------------------------------------------------------
-- (Update 170, Jay: "Wolf's biggest asset... is that we make calls... we need a good system behind why") every call
-- carries how calls like it have done on this house: the robot replays the rules on the last 28 days and grades each
-- call 3 days on (tools/feed/calls.mjs). Jay's R3: the record picks the word - STRONG at 70% right or better, plain
-- at 55-70%, and under 55% (20 or more graded) the call goes quiet until it recovers. Fewer than 10 graded: no word.
---------------------------------------------------------------------------
E.STRONG, E.QUIET, E.QUIET_N, E.RECORD_MIN = 0.70, 0.55, 20, 10
E.STRONG_N = 50 -- (Update 187) a buy is STRONG on 50 graded of its kind or more
local RECORD_OF = { dip = "dip", snipe = "cheap", trap = "trap" }
E.RECORD_OF = RECORD_OF
-- kind's record: { n, right, even, wrong, rate } (nil: too few graded, or an older feed)
function E.Record(kind)
    local r = kind and FT.Feed and FT.Feed.Record and FT.Feed.Record(kind)
    if not r or r.n < E.RECORD_MIN then return nil end
    r.rate = r.right / r.n
    return r
end
-- (Update 187, the check-up: Wolf's #1 buy was right 43% of the time) a buy's record is its own kind of item's: dips on
-- herbs and dips on cooking materials are different calls, and one score for all of them put the worst first. The
-- robot grades each kind at the listings that were there (F.BuyRecord); an older feed: every dip's, as before
function E.BuyRecord(id, tag, usual)
    local F = FT.Feed
    local g, name = nil, nil
    if id then g, name = Group(id) end
    local r = F and F.BuyRecord and F.BuyRecord(tag == "snipe" and "c" or "d", g, usual)
    if not r then return E.Record(RECORD_OF[tag or ""]) end
    r.rate = r.right / r.n
    r.name = r.kind and name or nil
    return r
end

-- (Update 187) how many of a buy to say: what's up at about its lowest price (your own look at its listings, else the
-- robot's count, else a tenth of what's listed), no more than 60% of what sells in a day, and what the gold buys.
-- Deeper into the pile the price climbs and the gain is gone (graded: the cheapest one +6%, the cheapest quarter 0%)
local UP_NEAR, UP_SHARE, DAY_SHARE = 1.02, 0.10, 0.6
function E.UpAt(id, now)
    if not (id and now and now > 0) then return nil end
    local up
    local H = FT.Hist
    local b = H and H.Book and H.Book(id)
    if b and b.t and time() - b.t <= E.BOOK_AGE then
        up = 0
        for i = 1, H.Depth(b) do
            local p, q = H.LevelAt(b, i)
            if not p or p > now * UP_NEAR then break end
            up = up + (q or 0)
        end
        if up == 0 then up = nil end
    end
    local r = not up and FT.Feed and FT.Feed.Read and FT.Feed.Read(id)
    if r and r.low and r.low > 0 then up = r.low end
    if not up then
        local _, _, _, listed = FT.Price(id)
        up = listed and listed > 0 and math.ceil(listed * UP_SHARE) or nil
    end
    return up
end
function E.BuyCount(id, now, perDay, budget)
    if not (id and now and now > 0) then return 0 end
    -- (Update 187) the call engine's plan says how many (small bets, many of them)
    local C = FT.Calls
    if C and C.On() then
        local p = C.Plan(id, now, perDay, budget)
        return p and p.n or 0
    end
    local up = E.UpAt(id, now)
    local n = math.max(1, math.floor((perDay or 1) * DAY_SHARE + 0.5))
    if up then n = math.min(n, up) end
    if budget then n = math.min(n, math.floor(budget / now)) end
    return math.max(0, n)
end

-- (Update 170, the update audit: Invest's hero, Today's moves and the buy alerts each worked out a buy's gold their
-- own way - three numbers for one call) a buy's expected gold, the one way: each one bought sells back at its usual
-- after the auction house's cut, times how often calls like it have been right on this house (its record; no record
-- yet: the study's 71% for a clean dip). n: how many - each page says how many it suggests
E.DIP_RATE = 0.71
-- (Update 176, from Umbral Market's sniper) a cheap listing is bought to put back up: it sells at no more than one
-- copper under the next listing above what you buy (the price fresh, 3 hours or newer), and no more than its usual.
-- A dip waits for its usual to come back: its usual. nil id: the usual
E.BOOK_AGE = 3 * 3600
function E.ResellAt(id, c, now, usual)
    if not (usual and usual > 0) then return usual end
    if not (id and c and c.tag == "snipe" and now and now > 0) then return usual end
    local H = FT.Hist
    local b = H and H.Book and H.Book(id)
    if not (b and b.t and time() - b.t <= E.BOOK_AGE) then return usual end
    for i = 1, H.Depth(b) do
        local p = H.LevelAt(b, i)
        if not p then break end
        if p > now * 1.001 then return math.min(usual, math.max(now, p - 1)) end
    end
    return usual
end
-- (Update 176) what's too little to bother with, as the sniper has it: under 50 silver, or under 10% on what it costs
E.MIN_GOLD, E.MIN_MARGIN = 5000, 0.10
-- (Update 187) with the kind's own record: what buys of its kind typically made, the ones that lost counted (it was the
-- gain when right times how often, as if a wrong one cost nothing) - never more than its usual price would bring.
-- floor: the least worth saying (a character with 2 gold: 5 silver is)
function E.MinGold(budget) return math.max(500, math.min(E.MIN_GOLD, math.floor((budget or 1e9) * 0.02))) end
function E.ExpectedGold(c, now, usual, n, id, floor)
    if not (now and now > 0 and usual and n and n > 0) then return 0, 0 end
    -- (Update 187) the call engine's: what it makes after the cut, the undercut and the deposits it'll likely lose
    local C = FT.Calls
    if C and C.On() then
        local sc = C.Score(id or (c and c.id), now)
        if not (sc and sc > 0) then return 0, 0 end
        return n * now * (math.exp(sc) - 1), c and c.record and c.record.rate or nil
    end
    local rate = c and c.record and c.record.rate or E.DIP_RATE
    local typical = c and c.record and c.record.typical
    id = id or (c and c.id)
    local sell = E.ResellAt(id, c, now, usual) or usual
    -- (Update 176) the deposits it'll likely lose before it sells, each (Sales.Expect's rule)
    local Sa = FT.Sales
    local lost = (id and Sa and Sa.Deposit and Sa.LostDeposits) and Sa.Deposit(id, 1) * Sa.LostDeposits(id, sell) or 0
    local each = sell * (1 - FT.Cut()) - now - lost
    if each < now * E.MIN_MARGIN then return 0, rate end
    local gold = typical and n * math.min(each, now * typical) or n * each * rate
    if gold < (floor or E.MIN_GOLD) then return 0, rate end
    return gold, rate
end
-- the record in words, for the hover lines: "Calls like this: right 25 of 34 these 4 weeks"
function E.RecordText(r)
    if not r then return nil end
    if r.text then return r.text end -- (Update 187) in gold
    if r.name then return string.format(L["Buys like this on %s: right %d of %d these 4 weeks (%d wrong)"], r.name, r.right, r.n, r.wrong) end
    return string.format(L["Calls like this: right %d of %d these 4 weeks (%d wrong)"], r.right, r.n, r.wrong)
end
local QUIET_SAY = {
    dip = "dip buys have been right only %d of %d lately: I'm sitting this out",
    snipe = "cheap-listing buys have been right only %d of %d lately: I'm sitting this out",
    trap = "a dip with warning signs, but my trap calls have been right only %d of %d lately: no call",
}
-- the record on a call: strong, plain or quiet (a quiet call becomes "nothing to do", with the reason)
function E.Judge(id, c)
    -- (Update 187) the call engine's buys: strong from a score that made 20% on average, their record in gold. Buys that
    -- lose gold as a whole (50 or more, 3% and more lost after fees) go quiet until they don't
    local C = FT.Calls
    if C and C.On() and c.verdict == "BUY" then
        local strong = (c.score or 0) >= C.STRONG
        local rec = C.Record(strong and "strong" or "plain")
        c.gold = rec
        c.record = rec and { n = rec.n, right = rec.made, even = 0, wrong = rec.n - rec.made, rate = rec.rate, per100 = rec.per100, text = C.RecordText(strong and "strong" or "plain") } or nil
        c.why = c.why or {}
        c.why[#c.why + 1] = C.RecordText(strong and "strong" or "plain")
        if rec and rec.n >= 50 and rec.per100 < 97 then
            local say = string.format(L["buys like this have been losing gold lately (100g in, %dg back): I'm sitting this out"], rec.per100)
            c.quiet, c.wasTag, c.wasVerdict = true, c.tag, c.verdict
            c.verdict, c.tag, c.rule = "HOLD", "quiet", "e_quiet"
            c.plain, c.short = say, say
            c.have, c.none = L["Keep"], L["Not now"]
            c.say = L["Not now"] .. "  ·  " .. (c.where and (c.where .. "  ·  ") or "") .. say
            c.size, c.act, c.strength = "", nil, 1
        elseif strong then
            c.strong, c.strength = true, 3
            c.none = L["Strong buy"]
            c.say = L["Strong buy"] .. c.say:sub(#L["Buy"] + 1)
        end
        return c
    end
    local kind = RECORD_OF[c.tag or ""]
    local r = (c.tag == "dip" or c.tag == "snipe") and E.BuyRecord(id, c.tag, c.market and c.market.normal) or E.Record(kind)
    if not r then return c end
    c.record = r
    c.why = c.why or {}
    c.why[#c.why + 1] = E.RecordText(r)
    if r.n >= E.QUIET_N and r.rate < E.QUIET then
        local say = (r.name and (r.name .. ": ") or "") .. string.format(L[QUIET_SAY[c.tag]], r.right, r.n)
        c.quiet, c.wasTag, c.wasVerdict = true, c.tag, c.verdict
        c.verdict, c.tag, c.rule = "HOLD", "quiet", "e_quiet"
        c.plain, c.short = say, say
        c.have, c.none = L["Keep"], L["Not now"]
        c.say = L["Not now"] .. "  ·  " .. (c.where and (c.where .. "  ·  ") or "") .. say
        c.trap, c.size, c.act, c.strength = nil, "", nil, 1
    elseif r.rate >= E.STRONG and (r.typical == nil or r.n >= E.STRONG_N) then
        c.strong = true
        c.strength = 3
        if c.verdict == "BUY" then c.none = L["Strong buy"]; c.say = L["Strong buy"] .. c.say:sub(#L["Buy"] + 1) end
    end
    return c
end

-- (Update 170) the item's usual cheapest hours, as they fall next on your clock: { { slot, pct, at (time), inHours,
-- text = "Tue 3am" } } (the robot's slots are hours of the week since 1970, UTC); nil: no pattern known
function E.CheapTimes(id)
    local F = FT.Feed
    local list = F and F.CheapHours and F.CheapHours(id)
    if not list then return nil end
    local nowH = math.floor(time() / 3600)
    local out = {}
    for _, q in ipairs(list) do
        local ahead = (q.slot - nowH % 168) % 168
        local at = (nowH + ahead) * 3600
        local hour = tonumber(date("%H", at)) or 0
        local h12 = hour % 12 == 0 and 12 or hour % 12
        out[#out + 1] = { slot = q.slot, pct = q.pct, at = at, inHours = ahead,
            text = date("%a", at) .. " " .. h12 .. (hour < 12 and "am" or "pm") }
    end
    return out
end

-- (Update 170, Jay's R3) the badge's word on a strong call: STRONG BUY (the engine's buy with a record of 70%+),
-- STRONG SELL (selling 15%+ over its usual, while high sells have been right 70%+). nil: the usual word
function E.StrongWord(id, v)
    if not id then return nil end
    if v == "BUY" then
        local c = E.Call(id)
        return c and c.strong and c.verdict == "BUY" and L["STRONG BUY"] or nil
    end
    if v == "SELL" then
        local r = E.Record("high")
        if not (r and r.rate >= E.STRONG) then return nil end
        local x = E.Read(id)
        return x and x.dev and x.dev >= 0.15 and L["STRONG SELL"] or nil
    end
    return nil
end

-- (Update 187) one normal price everywhere: the engine's (what it sold for, the middle of the week before; a new normal
-- once a moved price settles), else the pages' own week. Every "N% under normal" goes through here
function FT.Normal(id, s)
    local r = id and FT.Feed and FT.Feed.Read and FT.Feed.Read(id)
    if r and r.usual and r.usual > 0 then return r.usual end
    s = s or (id and FT.An and FT.An.Stats(id))
    return s and (s.avg or s.fair) or nil
end

-- the call, in the shape the pages already read (verdict BUY / WAIT / HOLD / SKIP, have / none / say / plain / why,
-- market, strength, rule), plus trap, flags, group
local function rateOf(id)
    local r = FT.Sales and FT.Sales.Rate and FT.Sales.Rate(id)
    return r and r.perDay or 0
end
function E.Call(id)
    if not id then return nil end
    local F = FT.Feed
    local at = F and F.ReadT and F.ReadT() or 0
    if cacheAt ~= at then wipe(cache); cacheAt = at end
    local c = cache[id]
    if c then return c end
    if FT.VendorItem and FT.VendorItem(id) then
        c = { verdict = "SKIP", tag = "vendor", say = L["Sold by vendors"], plain = L["Sold by vendors"], why = {}, have = L["Sell"], none = L["Skip"], strength = 0, rule = "e_vendor" }
        cache[id] = c
        return c
    end
    local x = E.Read(id)
    local gs = E.GroupState(id)
    local C = FT.Calls
    local engine = C and C.On() or false
    local score = engine and C.Fresh() and (rateOf(id) >= C.BUSY) and C.Score(id, x.now) or nil
    -- (an item the robot doesn't read - it sells under 10 a day - has no market here: the pages skip it)
    local rate = FT.Sales and FT.Sales.Rate and FT.Sales.Rate(id)
    local mk = x.usual and { now = x.now or x.vwap, normal = x.usual, typical = x.usual, vwap = x.vwap, dev = x.dev or 0, t = x.t,
        noise = x.swing or 0, state = x.dip and "dip" or "normal", perDay = rate and rate.perDay or nil } or nil
    -- (Update 134, Jay: "way too many words") short: the one reason a move's line says (the first sign of a trap)
    local verdict, tag, plain, why, short = "HOLD", "fair", L["nothing to do"], {}, nil
    -- (Update 159) the robot's new normal for it: settled (its usual is the new price already), or still moving
    local nn = FT.Feed and FT.Feed.NewNormal and FT.Feed.NewNormal(id)
    if not x.usual then
        tag, plain = "thin", L["too few sales to judge"]
    elseif gs and (gs.state == "falling" or gs.state == "watching") and not (score and score > 0 and x.now and not x.gone and not NewsDown(id)) then
        -- (Update 187: not what the call engine backs. Graded on eight auction houses, its buys in a falling market gave 120g
        -- back for 100g, the ones in a calm one 113g; a story that says the item goes down still stops a buy)
        verdict, tag = "WAIT", "group_" .. gs.state
        plain = string.format(L[GROUP_SAY[gs.state]], gs.name or L["its group"])
    elseif engine then
        -- (Update 187) the call engine says what's a buy (Extra/UI1.lua): what still makes gold after the cut, the undercut
        -- and the deposits. A dip or a cheap listing it doesn't back isn't one any more; how it looks is the reason said
        if score and score > 0 and x.now and not x.gone and not NewsDown(id) then
            verdict, tag = "BUY", x.cheap and "snipe" or "dip"
            local under = math.floor((1 - x.now / x.usual) * 100 + 0.5)
            plain = under >= 5 and string.format(L["%d%% under what it sells for, and still selling"], under) or L["its recent prices and the other auction houses say it's worth more"]
        elseif x.dip and NewsDown(id) then
            verdict, tag = "WAIT", "trap"
            local story = NewsDown(id)
            short = story and story.title and string.format(L["news: %s"], story.title) or L[FLAG_WORDS.news]
            plain = L["falling for a reason"] .. ": " .. short
        elseif x.dip and nn and nn.state == "moving" and nn.now < nn.old then
            verdict, tag = "WAIT", "moving"
            plain = string.format(L["still finding its price: down %d%% since %s"], math.floor((1 - nn.now / nn.old) * 100 + 0.5), (date("!%b %d", nn.since):gsub(" 0", " ")))
            short = L["still finding its price"]
        elseif x.dip or x.cheap then
            verdict, tag = "HOLD", "bounced"
            plain = C.Fresh() and L["cheaper than usual, but not by enough to pay for the fees"] or L["these prices are too old for a new buy: it needs a fresh hour"]
            short = plain
        end
    elseif x.cheap then
        verdict, tag = "BUY", "snipe"
        plain = string.format(L["a cheap listing, %d%% under what it sells for"], math.floor((1 - x.now / x.usual) * 100 + 0.5))
    elseif x.dip and nn and nn.state == "moving" and nn.now < nn.old then
        -- (Update 159) still finding its price after a fall: a third kept falling, 1 in 6 came back (Dec 19, all US
        -- houses) - no buy until it settles
        verdict, tag = "WAIT", "moving"
        plain = string.format(L["still finding its price: down %d%% since %s"], math.floor((1 - nn.now / nn.old) * 100 + 0.5),
            (date("!%b %d", nn.since):gsub(" 0", " ")))
        short = L["still finding its price"]
    elseif x.dip and (Bounced(x) or (x.now and not x.gone and x.now >= x.usual * BACK)) then
        -- (Update 187, the tab audit) what it sold for is a day old by the time it's read: with the cheapest one now back at
        -- its usual price the fall is over (Smoked Desert Dumplings: "falling for a reason", listed 35% over their usual)
        verdict, tag = "HOLD", "bounced"
        plain = L["back near its usual price: the dip is over"]
    elseif x.dip and (#x.flags >= 2 or NewsDown(id)) then
        verdict, tag = "WAIT", "trap"
        local w = {}
        local story = NewsDown(id)
        if story then
            x.flags[#x.flags + 1] = "news"
            w[1] = story.title and string.format(L["news: %s"], story.title) or L[FLAG_WORDS.news]
        end
        for _, f in ipairs(x.flags) do if f ~= "news" then w[#w + 1] = L[FLAG_WORDS[f]] end end
        plain = L["falling for a reason"] .. ": " .. table.concat(w, ", ")
        short = w[1]
    elseif x.dip and #x.flags == 1 then
        verdict, tag = "WAIT", "risky"
        plain = L["risky dip"] .. ": " .. L[FLAG_WORDS[x.flags[1]]]
        short = L[FLAG_WORDS[x.flags[1]]]
    elseif x.dip and (x.gone or not x.now or not x.vwap or x.now > x.vwap * (1 + AGREE)) then
        -- (Update 187) it sold cheap, but nothing's up at that price now: buying at today's listings was right 22% of
        -- the time
        verdict, tag = "HOLD", "bounced"
        plain = L["it sold cheap, but its listings are back up: nothing cheap to buy"]
    elseif x.dip then
        verdict, tag = "BUY", "dip"
        plain = L["it fell on its own, and it's still selling"]
    end
    -- (Update 170, from Better Price Tracker) when it's usually cheapest (the robot's, only where the pattern beat a flat
    -- price on the last week): said on every call; nothing else to do and the next cheap hour within a day, 5%+ under
    -- its week's middle - WAIT, a call of its own (no price promised: when it's usually cheaper, and by how much)
    local times = E.CheapTimes(id)
    if times then
        local bits = {}
        for _, t in ipairs(times) do bits[#bits + 1] = t.text end
        why[#why + 1] = string.format(L["usually cheapest %s (%d%% under its week)"], table.concat(bits, ", "), math.floor(times[1].pct * 100 + 0.5))
        local soon = times[1]
        for _, t in ipairs(times) do if t.inHours < soon.inHours then soon = t end end
        if verdict == "HOLD" and tag == "fair" and soon.pct >= 0.05 and soon.inHours >= 1 and soon.inHours <= 24 then
            verdict, tag = "WAIT", "timing"
            plain = string.format(L["usually %d%% cheaper %s (in %dh)"], math.floor(soon.pct * 100 + 0.5), soon.text, soon.inHours)
            short = plain
        end
    end
    if gs and gs.state == "settling" then why[#why + 1] = string.format(L["%s settled: this is its new usual"], gs.name or L["its group"]) end
    if nn and nn.state == "settled" then
        why[#why + 1] = string.format(L["a new normal since %s (was %s): this is its usual"], (date("!%b %d", nn.since):gsub(" 0", " ")),
            FT.Money(math.floor(nn.old), "short"))
    end
    local where
    if x.dev and x.usual then
        -- (Update 187) the price you see against its usual - it was the day's sales against it, so one item said "24%
        -- under" here and another number beside its price
        local dev = x.now and x.now / x.usual - 1 or x.dev
        local pc = math.floor(math.abs(dev) * 100 + 0.5)
        where = dev <= -0.03 and string.format(L["%d%% under its usual"], pc) or dev >= 0.03 and string.format(L["%d%% over its usual"], pc) or L["at its usual price"]
    end
    local HAVE = { BUY = L["Add more"], WAIT = (tag == "risky" or tag == "timing") and L["Keep"] or L["Falling: watch it"], HOLD = L["Keep"] }
    local NONE = { BUY = L["Buy"], WAIT = tag == "risky" and L["Not now"] or tag == "timing" and L["Wait"] or L["Not now"], HOLD = L["Not now"] }
    local verb = NONE[verdict]
    c = { verdict = verdict, tag = tag, size = verdict == "BUY" and "half" or "", act = verdict == "BUY" and mk and mk.now or nil,
        have = HAVE[verdict], none = NONE[verdict], plain = plain, short = short or plain, where = where, why = why, market = mk, t = x.t,
        say = verb .. "  ·  " .. (where and (where .. "  ·  ") or "") .. plain,
        strength = verdict == "BUY" and 2 or (tag == "trap" or tag:sub(1, 6) == "group_") and 2 or 1,
        rule = "e_" .. tag, trap = tag == "trap" or nil, flags = x.flags, group = gs, dip = x.dip and plain or nil }
    c.id = id -- (Update 176: the buy's gold reads its listings)
    c.score = verdict == "BUY" and score or nil -- (Update 187)
    E.Judge(id, c)
    cache[id] = c
    if c.verdict ~= "HOLD" then Log(id, c) end
    -- a buy that follows a BUY is Wolf's (Extra\UI9.lua keeps their score)
    if verdict == "BUY" and FT.Trust and FT.Trust.Said then FT.Trust.Said(id) end
    return c
end

-- a scan or a live price: that item's call is worked out again (the group's waits for the next price file)
function E.Forget(id) if id then cache[id] = nil else wipe(cache) end end
FT.On("FT_LIVE_UPDATED", function(id) if type(id) == "number" then cache[id] = nil else wipe(cache) end end)
FT.On("FT_SCAN_DONE", function() wipe(cache) end)

---------------------------------------------------------------------------
-- (Update 132) What Today's "Right now" draws: the groups that move, and a group's line
---------------------------------------------------------------------------
-- every group with a read (5+ of its items), the moving ones first, then by how far it is off its last 24 hours:
-- { { key, name, state, change, live, sample }, ... }
function E.Movers(n)
    local out = {}
    local rank = { falling = 1, watching = 2, settling = 3, quiet = 4 }
    for g, s in pairs(Merged()) do
        -- (Update 134, Jay: "being able to see the three markets... the most interesting feature") a group the robot
        -- has no 24-hour read for still counts, on its day against its usual: Today always has three to show
        local ch = s.live and s.live.p or s.p24 or s.day
        if ch and s.name then
            out[#out + 1] = { key = g, name = s.name, state = s.state, change = ch - 1, live = s.live, sample = s.sample, l24 = s.l24 }
        end
    end
    table.sort(out, function(a, b)
        if rank[a.state] ~= rank[b.state] then return rank[a.state] < rank[b.state] end
        return math.abs(a.change) > math.abs(b.change)
    end)
    if n then for i = #out, n + 1, -1 do out[i] = nil end end
    return out
end

-- A group's line: its items' prices against their usual (1 = usual), the median of its items at each point, and how
-- many sold. range "1D": the last 48 hours, hour by hour (the robot's hourly lows), then now (the live median);
-- "1W" and "1M": day by day (the feed's daily lows). A point too few items saw is nil: a gap, drawn as one.
-- { values = { [i] = v|nil }, sold = { [i] = n }, times = { [i] = t }, n = points, turn = i (where it started to fall) }
-- (Update 146, Jay: stutters) a group's chart took 10-15 ms and 2 MB to work out, Today's Right now asked for four
-- each time it drew, and the cache was weak - the garbage collector emptied it, so every draw worked them out again
-- (56 ms and 10 MB a draw). Now the part from the price file (every item's hours or days) is kept until the next read,
-- and only the live point and the turn are worked out again.
local series, seriesN = {}, 0
local seriesBase, baseT = {}, nil
local SERIES_ITEMS = 40
local function ItemsOf(g)
    local F = FT.Feed
    local ids = {}
    for id in pairs(F.ReadIDs()) do if Group(id) == g then ids[#ids + 1] = id end end
    if #ids > SERIES_ITEMS then
        local rate = {}
        for _, id in ipairs(ids) do local r = F.Read(id); rate[id] = r and r.usual or 0 end
        table.sort(ids, function(a, b) return rate[a] > rate[b] end)
        for i = #ids, SERIES_ITEMS + 1, -1 do ids[i] = nil end
    end
    return ids
end
local function BaseOf(id)
    local low = UsualLow(id)
    if low then return low end
    local F = FT.Feed
    if F.HourLowsInto(id, lowsA, lowsB) and #lowsA >= 6 then
        wipe(liveBuf)
        for i = 1, #lowsA do liveBuf[i] = lowsA[i] end
        return Med(liveBuf)
    end
    return nil
end
function E.Series(g, range)
    local F = FT.Feed
    local h = F and F.House and F.House()
    if not (g and h and F.ReadIDs) then return nil end
    range = range or "1D"
    local key = g .. ":" .. range .. ":" .. (h.t or 0) .. ":" .. liveAt
    local c = series[key]
    if c then return c end
    if seriesN > 60 then wipe(series); seriesN = 0 end
    if baseT ~= h.t then wipe(seriesBase); baseT = h.t end
    local bk = g .. ":" .. range
    local b = seriesBase[bk]
    if not b then
    local cols, sold, times = {}, {}, {}
    local n = 0
    if range == "1D" then
        for _, id in ipairs(ItemsOf(g)) do
            local base = BaseOf(id)
            local hr = base and base > 0 and F.Hourly(id)
            if hr and hr.hours then
                for i, x in ipairs(hr.hours) do
                    times[i] = x.t
                    if i > n then n = i end
                    if x.p and x.p > 0 then
                        cols[i] = cols[i] or {}
                        local col = cols[i]
                        col[#col + 1] = x.p / base
                    end
                    if x.n then sold[i] = (sold[i] or 0) + x.n end
                end
            end
        end
    else
        local days = range == "1W" and 7 or 30
        local today = FT.Day()
        local from = today - days + 1
        local lows = {}
        n = days
        for i = 1, days do times[i] = (FT.Day0() or 0) + (from + i - 1) * 86400 + 43200 end
        for _, id in ipairs(ItemsOf(g)) do
            local base = BaseOf(id)
            if base and base > 0 then
                wipe(lows)
                if F.LowsInto(id, from, lows) then
                    for d, low in pairs(lows) do
                        local i = d - from + 1
                        if i >= 1 and i <= days then
                            cols[i] = cols[i] or {}
                            local col = cols[i]
                            col[#col + 1] = low / base
                        end
                    end
                end
                local sd = F.SoldDays(id)
                if sd then
                    for rd, v in pairs(sd) do
                        local d = math.floor((rd * 86400 + 43200 - (FT.Day0() or 0)) / 86400)
                        local i = d - from + 1
                        if i >= 1 and i <= days then sold[i] = (sold[i] or 0) + v end
                    end
                end
            end
        end
    end
    local values = {}
    for i = 1, n do
        local col = cols[i]
        if col and #col >= 3 then values[i] = Med(col) end
    end
    b = { values = values, sold = sold, times = times, n = n }
    seriesBase[bk] = b
    end
    -- (a copy of the file's part: the live point goes on the copy)
    local values, sold, times, n = {}, {}, {}, b.n
    for i = 1, b.n do values[i], sold[i], times[i] = b.values[i], b.sold[i], b.times[i] end
    -- now: the live median, when Wolfs saw the group since the robot's read
    local lv = LiveStates()[g]
    if range == "1D" and lv then
        n = n + 1
        values[n], times[n], sold[n] = lv.p, lv.t, nil
    end
    -- where it turned: the last point at its level before the fall (a falling group only)
    -- (Update 132.1: the highest point marked a spike, not the fall) the last point still at the group's level -
    -- the median of the line's first half - after which it stays under it
    local s = Merged()[g]
    local turn
    if s and s.state == "falling" then
        local half = {}
        for i = 1, math.floor(n / 2) do if values[i] then half[#half + 1] = values[i] end end
        local level = #half >= 3 and Med(half) or nil
        if level then
            for i = n - 1, 1, -1 do
                if values[i] and values[i] >= level - 0.01 then turn = i break end
            end
        end
        if turn and turn >= n - 1 then turn = nil end
    end
    -- the change over the range's last day (1D: 24 hours back; 1W / 1M: the day before)
    local back = range == "1D" and 24 or 1
    local last, prev
    for i = n, 1, -1 do if values[i] then last = last or { i = i, v = values[i] } end end
    if last then for i = last.i - back, 1, -1 do if values[i] then prev = values[i] break end end end
    c = { values = values, sold = sold, times = times, n = n, turn = turn, range = range, state = s and s.state, name = s and s.name or groupName[g],
        day = (last and prev and prev > 0) and (last.v / prev - 1) or nil, level = last and (last.v - 1) or nil }
    series[key] = c
    seriesN = seriesN + 1
    return c
end

-- (Update 170) the week's lows Today's charts stand on, read ahead in the background when the day (or the robot's
-- day) turns: the first opening of the day draws from what's kept instead of reading 240 items in its one frame
local warmedFor
local function WarmLows()
    local F = FT.Feed
    if not (F and F.ReadIDs and FT.Job) then return end
    local ft = F.Time and F.Time()
    local stamp = FT.Day() * 100000 + (ft and FT.Day(ft) or 0) % 100000
    if warmedFor == stamp then return end
    warmedFor = stamp
    local want = { [709] = true, [706] = true, [707] = true }
    for i, m in ipairs(E.Movers()) do if i > 6 then break end want[m.key] = true end
    local ids, seen = {}, {}
    for id in pairs(F.ReadIDs()) do if want[Group(id) or 0] then ids[#ids + 1] = id; seen[id] = true end end -- (one pass)
    -- (Update 176) what you hold too: its usual stock, for Selling out
    if FT.Port and FT.Port.EachHolding then
        FT.Port.EachHolding(function(id) if not seen[id] then seen[id] = true; ids[#ids + 1] = id end end)
    end
    if #ids == 0 then return end
    FT.Job("chartLows", #ids, function(i) UsualLow(ids[i]) end, function()
        -- (Update 176) the stock of what you hold is known now: the sell alerts' next look reads it (they look at
        -- every new price and each minute)
        local SA = FT.SellAlerts
        if SA and SA.Fresh then SA.Fresh() end
    end, 1)
end
FT.On("FT_PRICES_CHANGED", function() FT.Debounce("chartLows", 8, WarmLows) end)
FT.On("FT_READY", function() FT.Debounce("chartLows", 20, WarmLows) end)

-- a price came in: the live states again (at most once a minute), and every call is worked out again
local function LiveCheck()
    local before = liveSig
    LiveStates(true)
    local parts = {}
    for g, l in pairs(live) do parts[#parts + 1] = g .. (l.p <= G_FALL and "f" or "q") end
    table.sort(parts)
    liveSig = table.concat(parts, ",")
    if liveSig == before then return end
    wipe(cache)
    -- (Jay, Dec 12: "I don't really want chat spam at all") no chat line: Today's Right now shows it
    FT.Fire("FT_GROUPS_CHANGED")
end
local liveDirty = false
E.LiveCheck = LiveCheck
FT.On("FT_PRICES_CHANGED", function(source) if source ~= "feed" then liveDirty = true end end)
FT.On("FT_PEER_PRICES", function() liveDirty = true end) -- (Update 146: a group's crash is still seen within a minute)
FT.On("FT_READY", function()
    FT.Ticker(LIVE_EVERY, function()
        if liveDirty then liveDirty = false; LiveCheck() end
    end)
end)
