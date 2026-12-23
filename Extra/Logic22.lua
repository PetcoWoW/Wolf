-- Wolf: the sniper (Update 128, Jay: "rework the entire wolf tab to a snipe tab where instead of Wolf showing what to
-- snipe the person can put the item they want... it just needs to scan fast enough on the item the player picks so
-- they can buy it"). The player picks the items and the most to pay for each; while Snipe is on at the auction
-- house, Wolf searches them one after the other as fast as the server takes searches (the loop every working
-- sniper runs - tools/study/flip.md: search, read, again; back off when the server drops one; step aside the moment
-- you search, buy or post yourself). A listing at or under the most to pay is a hit: it goes to the top of the Snipe
-- tab and one press of Buy (or the Next key) buys it. The game wants a key press or a click for every purchase: no
-- addon buys on its own.
-- (Update 164, Jay picked S3: "an incredibly simple terminal with a fuzzy search bar... scan per item") one item at a
-- time, as fast as the server takes searches, and your last few items a click away (each keeps its price); while the
-- one item is sniped, about one search in RECENT_EVERY asks the cheapest price of the others in one go, so a recent item
-- that drops under its price shows on its chip. The area watch (Update 129) is gone: a hundred-item search takes over
-- eight seconds to answer on Forever (GoldCap's measure), and the terminal does one thing. Pacing from the snipers that
-- work on Forever (GoldMatters, GoldCap, DumbListings, Profiteer): a search the server dropped goes again shortly, and
-- only drops that keep coming slow it down; after a buy the item waits BOUGHT_WAIT before its next search.
local _, FT = ...
local L = FT.L

local SN = {}
FT.Snipe = SN

SN.GAP = 0.25          -- seconds between searches while the minute's budget has plenty of room
-- (Update 129) the server takes 100 searches a minute (FT.Scanner.BUDGET keeps Wolf at 90): once a third of the minute's
-- budget is used, searches go one per STEADY seconds - spread out, every one counts, none dropped
SN.STEADY = 60 / 90
SN.SLOW_GAP = 3        -- drops that keep coming (DROPS within DROP_WINDOW seconds): this slow, for SLOW_FOR
SN.SLOW_FOR = 60
SN.DROPS, SN.DROP_WINDOW = 3, 30
SN.RESEND = 0.5        -- (Update 164) a dropped search goes again this soon (DumbListings, Profiteer)
SN.BOUGHT_WAIT = 1.5   -- (Update 164, GoldMatters) after a buy: the server errors on a search of it any sooner
SN.RECENT = 4          -- (Update 164) the items a click away
SN.RECENT_EVERY = 10   -- one search in this many checks the recent items' cheapest instead
SN.YIELD = 4           -- seconds after your own search, buy or post before the next of ours
-- (Update 165, from Midas) a hit is seldom alone: whoever lists one cheap lists more at that price within seconds. So
-- for FOCUS seconds after a hit, a buy or a miss only that item is searched (no recent or group checks), as fast as
-- the minute's budget allows - but at most one search a FOCUS_ARMED while Buy shows it, so your press finds the line
-- free. (Replaces Update 129's 3 seconds of quiet after a hit, AHSentinel's, which nobody had measured.)
SN.FOCUS = 6
SN.FOCUS_ARMED = 1
SN.FRESH = 5           -- (Update 165, from Midas) a hit older than this goes dark: Buy never rests on an old answer
SN.NO_ANSWER = 3       -- this many searches of the timer's in a row unanswered: they need a press (Forever may want one)
SN.RETRY_TIMER = 20    -- while they do: the timer tries one again this often
SN.MAX_ITEMS = 12

-- the list: { [itemID] = { max = copper, t = when added } } (account-wide: a sniper's list goes with you)
function SN.List()
    if not FT.db then return {} end
    FT.db.snipe = type(FT.db.snipe) == "table" and FT.db.snipe or {}
    return FT.db.snipe
end
function SN.Count()
    local n = 0
    for _ in pairs(SN.List()) do n = n + 1 end
    return n
end
function SN.Ids()
    local ids = {}
    for id in pairs(SN.List()) do ids[#ids + 1] = id end
    table.sort(ids)
    return ids
end

-- the most to pay Wolf starts you at: its usual price on the snipers' curve (a cheap item needs a deep cut to be
-- worth the click; a dear one a small one), never more than a vendor-floor deal is worth. You change it.
local CURVE = { { 1000, 0.50 }, { 10000, 0.70 }, { 100000, 0.80 }, { 500000, 0.85 } }
local function Share(usual)
    if usual <= CURVE[1][1] then return CURVE[1][2] end
    for i = 2, #CURVE do
        local a, b = CURVE[i - 1], CURVE[i]
        if usual <= b[1] then return a[2] + (b[2] - a[2]) * (usual - a[1]) / (b[1] - a[1]) end
    end
    return CURVE[#CURVE][2]
end
function SN.Suggest(id)
    local s = FT.An and FT.An.Stats(id)
    local usual = (s and (s.avg or s.price)) or FT.Price(id)
    if not usual or usual <= 0 then return nil end
    return math.max(1, math.floor(usual * Share(usual)))
end

function SN.Add(id, max)
    id = tonumber(id)
    if not id then return false end
    local list = SN.List()
    if not list[id] and SN.Count() >= SN.MAX_ITEMS then return false end
    max = tonumber(max) or (list[id] and list[id].max) or SN.Suggest(id) or 0
    list[id] = { max = math.max(0, math.floor(max)), t = (list[id] and list[id].t) or time() }
    -- (Update 164) the price you set is the one kept for it
    for _, r in ipairs(SN.Recent()) do if r.id == id then r.max = list[id].max end end
    SN.hits[id] = nil
    FT.Fire("FT_SNIPE_CHANGED")
    return true
end
-- (Update 128, Jay: "they go in, put in item, and then hit snipe and it pulls up the listings and does fast refreshes")
-- the one item being sniped: picking another replaces it
function SN.Target()
    local ids = SN.Ids()
    return ids[1], ids[1] and SN.List()[ids[1]]
end
function SN.Snipe(id, max)
    for x in pairs(SN.List()) do if x ~= id then SN.Remove(x) end end
    if not SN.Add(id, max) then return false end
    SN.Remember(id, SN.List()[id].max)
    if not SN.Running() then SN.Start() end
    return true
end

-- (Update 164) your recent items, newest first: { { id, max } } (account-wide); picking one again keeps its price
function SN.Recent()
    if not FT.db then return {} end
    FT.db.snipeRecent = type(FT.db.snipeRecent) == "table" and FT.db.snipeRecent or {}
    return FT.db.snipeRecent
end
function SN.Remember(id, max)
    local list = SN.Recent()
    for i = #list, 1, -1 do if list[i].id == id then table.remove(list, i) end end
    table.insert(list, 1, { id = id, max = max })
    for i = #list, SN.RECENT + 1, -1 do list[i] = nil end
end
function SN.RecentMax(id)
    for _, x in ipairs(SN.Recent()) do if x.id == id then return x.max end end
    return nil
end
-- what the last check of a recent item saw: { low (its cheapest), under (at or under its price), t }
SN.recentSeen = {}
function SN.Remove(id)
    SN.List()[id] = nil
    SN.hits[id] = nil
    SN.seen[id] = nil
    SN.rows[id] = nil
    FT.Fire("FT_SNIPE_CHANGED")
end

-- what a search found: { [id] = { price (cheapest at or under the most), qty (how many at or under), max, t } }
SN.hits, SN.seen, SN.rows = {}, {}, {} -- seen: { [id] = { low (cheapest listed), n (listings), t } }; rows: listings
-- the most to pay for the item the sniper searches (yours)
function SN.MaxFor(id) return SN.List()[id] end
function SN.OnResult(id, rows, n)
    local x = SN.MaxFor(id)
    SN.rounds = (SN.rounds or 0) + 1
    SN.Answered()
    if not x then return end
    local low, under, qty = nil, nil, 0
    for _, r in ipairs(rows or {}) do
        if r.p and (not low or r.p < low) then low = r.p end
        if r.p and r.p <= x.max then
            qty = qty + (r.q or 1)
            if not under or r.p < under then under = r.p end
        end
    end
    local seen = SN.seen[id] or {}
    seen.low, seen.n, seen.t = low, n or #(rows or {}), GetTime()
    SN.seen[id] = seen
    -- every listing read, cheapest first (the tab shows them, with sellers). (Update 167) the scanner's rows as they
    -- are - fresh tables, read cheapest first - not copied every answer; sorted only if they came out of order
    rows = rows or {}
    for i = 2, #rows do
        if (rows[i].p or 0) < (rows[i - 1].p or 0) then
            table.sort(rows, function(a, b) return (a.p or 0) < (b.p or 0) end)
            break
        end
    end
    SN.rows[id] = rows
    local was = SN.hits[id]
    if under then
        SN.hits[id] = { id = id, price = under, qty = qty, max = x.max, t = GetTime(), low = low }
        -- (Update 129) the server's next moment is for your Buy, not our next search
        SN.holdUntil = math.max(SN.holdUntil or 0, GetTime() + SN.FOCUS_ARMED)
        if not (was and was.price == under and was.qty == qty) then SN.Focus(id) end
    else
        SN.hits[id] = nil
    end
    if (was == nil) ~= (SN.hits[id] == nil) or (was and SN.hits[id] and was.price ~= SN.hits[id].price) then
        FT.Fire("FT_SNIPE_HITS")
    else
        FT.Fire("FT_SNIPE_SEEN", id)
    end
end
-- a purchase took some: what's left under the most is searched again at once
function SN.Bought(id)
    if SN.hits[id] then SN.hits[id] = nil; FT.Fire("FT_SNIPE_HITS") end
    SN.nextId = id
    SN.Focus(id, true)
    -- (Update 164, GoldMatters' trace) right after a purchase the server answers a search of it with an error
    SN.holdUntil = math.max(SN.holdUntil or 0, GetTime() + SN.BOUGHT_WAIT)
end

-- (Update 165) the item that has the line to itself: { id, till }. take: a buy or a miss moves it to this item; a
-- hit alone leaves it with the item that has it
SN.focus = nil
function SN.Focus(id, take)
    local now, f = GetTime(), SN.focus
    if f and now <= f.till and f.id ~= id and not take then return end
    SN.focus = { id = id, till = now + SN.FOCUS }
end
function SN.Focused()
    local f = SN.focus
    if f and GetTime() <= f.till and SN.List()[f.id] then return f.id end
    SN.focus = nil
    return nil
end
-- (Update 165) a purchase that missed (someone got there first): no hit on it any more, and it's searched again next
function SN.Missed(id)
    if not (id and SN.List()[id]) then return end
    if SN.hits[id] then SN.hits[id] = nil; FT.Fire("FT_SNIPE_HITS") end
    SN.nextId = id
    SN.Focus(id, true)
end
-- (Update 165) hits whose answer is older than FRESH go dark
local function Expire()
    local now, gone = GetTime(), false
    for id, h in pairs(SN.hits) do
        if now - (h.t or 0) > SN.FRESH then SN.hits[id] = nil; gone = true end
    end
    if gone then FT.Fire("FT_SNIPE_HITS") end
end
SN.Expire = Expire

-- (Update 164) the recent items' check: their cheapest, one search for all of them (the browse list's answer)
function SN.OnSweep(rows, kind)
    if kind ~= "recent" then return end
    SN.rounds = (SN.rounds or 0) + 1
    SN.Answered()
    local target = SN.Target()
    for _, r in ipairs(rows or {}) do
        local id = r.itemKey and r.itemKey.itemID
        local max = id and id ~= target and SN.RecentMax(id)
        if max and r.minPrice and r.minPrice > 0 then
            SN.recentSeen[id] = { low = r.minPrice, under = r.minPrice <= max, t = GetTime() }
        end
    end
    FT.Fire("FT_SNIPE_SEEN")
end
local function RecentKeys()
    local keys, target = {}, SN.Target()
    for _, x in ipairs(SN.Recent()) do
        if x.id ~= target then keys[#keys + 1] = FT.Scanner.KeyFor and FT.Scanner.KeyFor(x.id) or { itemID = x.id } end
    end
    return keys
end

---------------------------------------------------------------------------
-- The loop
---------------------------------------------------------------------------
local ticker, turn, lastAt, slowUntil = nil, 0, 0, 0
local unanswered, needsAt = 0, 0
SN.holdUntil = 0
function SN.Running() return ticker ~= nil end
-- (Update 164) a dropped search: again in RESEND seconds; drops that keep coming: slow for a while
local drops = {}
function SN.Dropped(id)
    local now = GetTime()
    drops[#drops + 1] = now
    while drops[1] and now - drops[1] > SN.DROP_WINDOW do table.remove(drops, 1) end
    if #drops >= SN.DROPS then slowUntil = now + SN.SLOW_FOR end
    if id and SN.List()[id] then SN.nextId = id end
    SN.holdUntil = math.max(SN.holdUntil or 0, now + SN.RESEND)
end
-- (Update 164) the game says it takes a request again: the next search now, not at the timer's next tick
local Tick
function SN.Ready() if ticker and Tick then C_Timer.After(0, Tick) end end
-- (Update 129) searches of the timer's the server never answered (AHSentinel saw Forever answer some only after a
-- key press): past NO_ANSWER in a row, a press sends them (Buy, or the mouse wheel over it)
function SN.Answered() unanswered = 0; SN.needsPress = false end
function SN.Unanswered(pressed)
    if pressed then return end
    unanswered = unanswered + 1
    if unanswered >= SN.NO_ANSWER and not SN.needsPress then
        SN.needsPress, needsAt = true, GetTime()
        FT.Fire("FT_SNIPE_SEEN")
    end
end

local function YourTurn()
    local S = FT.Scanner
    if S and S.otherAt and GetTime() - S.otherAt < SN.YIELD then return true end
    if S and S.AHBusy and S.AHBusy() then return true end -- (the game's own buy or sell window is up)
    if FT.Buy and FT.Buy.Busy and FT.Buy.Busy() then return true end
    if FT.Sell and FT.Sell.Busy and FT.Sell.Busy() then return true end
    return false
end

-- the gap before the next search: fast while the minute's budget has room, spread out once it's being used
function SN.Gap()
    if GetTime() < slowUntil then return SN.SLOW_GAP end
    local S = FT.Scanner
    local used = S and S.Spent and S.Spent() or 0
    return used < (S and S.BUDGET or 90) / 3 and SN.GAP or SN.STEADY
end

-- (Update 132, Jay okayed: "one group sweep added to the player's own press in Wolf's windows") a group on the move
-- (falling or listings piling up) is read whole, one search for up to 100 of its items, on one of your own presses
-- here - never on the timer, at most once a minute. Its prices go into Wolf's and out to every Wolf on the server,
-- so the crash line and Today's chart are minutes fresh where it matters. Wolf never searches on its own for it.
local GROUP_EVERY = 60
local groupAt = 0
local function GroupSweep(pressed)
    if not pressed or GetTime() - groupAt < GROUP_EVERY then return false end
    local E, S, F = FT.Engine, FT.Scanner, FT.Feed
    if not (E and E.Movers and S and S.KeyFor and F and F.ReadIDs) then return false end
    local m = E.Movers(1)[1]
    if not (m and (m.state == "falling" or m.state == "watching")) then return false end
    local keys = {}
    for id in pairs(F.ReadIDs()) do
        if E.Group(id) == m.key then
            local k = S.KeyFor(id)
            if k then keys[#keys + 1] = k end
            if #keys >= 100 then break end
        end
    end
    if #keys < 5 then return false end
    if S.SweepAsk(keys, pressed, "group") then
        groupAt = GetTime()
        return true
    end
    return false
end
SN.GroupSweep = GroupSweep

-- the next search: the one item; now and then your recent items' cheapest instead (Update 164)
local sent = 0
local function Send(pressed)
    local S = FT.Scanner
    -- (Update 165) an item in focus: only it
    local focus = SN.Focused()
    if focus then
        if SN.nextId == focus then SN.nextId = nil end
        return S.SnipeAsk(focus, pressed)
    end
    if GroupSweep(pressed) then return true end
    sent = sent + 1
    if sent % SN.RECENT_EVERY == 0 and not SN.nextId then
        local keys = RecentKeys()
        if #keys > 0 and S.SweepAsk(keys, pressed, "recent") then return true end
    end
    local ids = SN.Ids()
    if #ids == 0 then return false end
    local id = SN.nextId
    if id and SN.List()[id] then SN.nextId = nil else
        turn = turn % #ids + 1
        id = ids[turn]
    end
    return S.SnipeAsk(id, pressed)
end

function Tick()
    if not FT.ahOpen then return SN.Stop() end
    Expire()
    local S = FT.Scanner
    if not S or S.mode or YourTurn() then return end
    if SN.Count() == 0 then return SN.Stop() end
    local now = GetTime()
    if now < SN.holdUntil then return end
    if SN.needsPress and now - needsAt < SN.RETRY_TIMER then return end -- (a press sends them; the timer tries now and then)
    if now - lastAt < SN.Gap() or S.SnipeBusy() then return end
    if SN.needsPress then needsAt = now end
    if Send(false) then lastAt = now end
end
-- (Update 164) when the last search went (the tab's "last one 0.3 s ago")
function SN.LastAt() return lastAt end

-- (Update 129, from AHSentinel's wheel) a press with nothing to buy: the next search goes now - the server's
-- budget and readiness still decide, the timer's gap doesn't
function SN.PressSearch()
    if not (ticker and FT.ahOpen) then return false end
    local S = FT.Scanner
    if not S or S.mode or S.SnipeBusy() then return false end
    if Send(true) then lastAt = GetTime(); return true end
    return false
end

function SN.Start()
    if ticker or not FT.ahOpen or SN.Count() == 0 then return false end
    SN.rounds, SN.sweeps, SN.startedAt = 0, 0, GetTime()
    unanswered, SN.needsPress = 0, false
    ticker = FT.Ticker(0.1, Tick)
    FT.Fire("FT_SNIPE_STATE", true)
    return true
end
function SN.Stop()
    if not ticker then return end
    ticker:Cancel()
    ticker = nil
    FT.Fire("FT_SNIPE_STATE", false)
end
function SN.Toggle() if ticker then SN.Stop() else SN.Start() end end

-- searches a second while it runs (for the tab's line)
function SN.Pace()
    if not ticker or not SN.startedAt then return nil end
    local secs = GetTime() - SN.startedAt
    if secs < 2 then return nil end
    return (SN.rounds or 0) / secs
end

-- (leaving: nothing of this visit's listings shows on the next one)
FT.On("AUCTION_HOUSE_CLOSED", function() SN.Stop(); SN.focus = nil; wipe(SN.hits); wipe(SN.rows); wipe(SN.seen); wipe(SN.recentSeen) end)
FT.On("FT_AH_BOUGHT", function(id) if id then SN.Bought(id) end end)
FT.On("FT_AH_MISSED", function(id, why, snipe) if snipe then SN.Missed(id) end end)
