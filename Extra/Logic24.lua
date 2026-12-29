-- Wolf: Invest's numbers (Update 135, Jay's signed pictures; this file was a spare). Invest took Make gold's place:
-- Dips, Levelers, Raiders, Yours and Farm. One pass over everything the robot reads makes Dips' parts - how many items
-- are under their normal price at once (a wide drop), the clean dips Wolf backs, the groups the news holds back, the
-- early signs - and the weekday pattern Raiders draws. The pass is done a slice a frame (a few hundred items each), so
-- opening Invest never stalls the game (the "script ran too long" of 132), and kept until new prices come.
--
-- The rules are the price study's (the wolf-market-read notes): a market dip is a trading price 15%+ under usual; a
-- clean one has no trap flag; a group falling or piling up gets no buy calls; listings thinning at a steady price is a
-- mild up sign (27% rose 5%+ against 16%). (Update 187: a buy has its plan now, Extra/UI1.lua.)
local _, FT = ...
local L = FT.L

local I = {}
FT.Invest = I

local DIP = 0.85          -- a market dip: trading 15%+ under its usual
local WIDE = 100          -- this many items in a dip at once, and
-- (Update 187, the tab audit) a quarter of everything read: with the whole market read (4,000 items, not 800) 500 dips is any
-- quiet day - the red banner stood there with the market up 4%
local WIDE_SHARE = 0.25
local BUSY = 100          -- a clean buy sells over this many a day (the signed picture)
local THIN, STEADY = 0.70, 0.03 -- listings down 30%+ on the day while the price holds (within 3% of the day before)
local SLICE = 250         -- items a frame
local STORY_DAYS = 7

-- (Update 144, Jay: "even if we get Intel, I don't really see the add-on dynamically changing anything") a story
-- that names items but no groups (the Intel writer's: it names items, the news watcher names groups) touches the
-- groups of its materials and consumables - the game's own class*100+subclass for each item, the engine's groups.
-- Today's news tile ties any story to its groups; holding buys back, a story that says its items go up doesn't
-- explain a fall, so it holds nothing (I.Stories leaves those out).
local storyGroups = setmetatable({}, { __mode = "k" })
local function GroupsOf(e)
    if type(e.groups) == "table" and #e.groups > 0 then return e.groups end
    if storyGroups[e] ~= nil then return storyGroups[e] or nil end
    local E = FT.Engine
    local out, seen = {}, {}
    if type(e.items) == "table" and E and E.Group then
        for _, id in ipairs(e.items) do
            local g = E.Group(id)
            local cls = g and math.floor(g / 100)
            if g and (cls == 0 or cls == 7) and not seen[g] and #out < 8 then seen[g] = true; out[#out + 1] = g end
        end
    end
    storyGroups[e] = #out > 0 and out or false
    return #out > 0 and out or nil
end
I.GroupsOf = GroupsOf

-- the stories this week that touched a group Wolf reads: { e, seen, groups = { key... } }
function I.Stories()
    local I_ = FT.Intel
    if not (I_ and I_.On and I_.On("intel") and I_.Entries) then return {} end
    local today, out = FT.Day(), {}
    for _, e in ipairs(I_.Entries()) do
        local seen = I_.DayOf and I_.DayOf(e.seen)
        local groups = (type(e.groups) == "table" and #e.groups > 0) and e.groups or (e.lean ~= "up" and GroupsOf(e))
        if groups and seen and seen >= today - STORY_DAYS and not e.shift then
            out[#out + 1] = { e = e, seen = seen, groups = groups }
        end
    end
    table.sort(out, function(a, b) return (a.seen or 0) > (b.seen or 0) end)
    return out
end

-- the groups held back: a group a story touched that is still falling or piling up (a group comes off once its price
-- stops falling for 6 hours - the engine calls it settling - and its items get calls again at the new normal)
function I.Held()
    local E = FT.Engine
    local out, seen = {}, {}
    if not (E and E.GroupOf) then return out end
    for _, st in ipairs(I.Stories()) do
        for _, g in ipairs(st.groups) do
            local s = E.GroupOf(g)
            if not seen[g] and s and (s.state == "falling" or s.state == "watching") then
                seen[g] = true
                out[#out + 1] = { key = g, name = s.name, state = s.state, story = st }
            end
        end
    end
    return out, seen
end

-- an item's tag, as Invest shows it (one engine, one set of words): BUY (a buy the study backs), HELD (its group fell
-- with the news: waiting for it to settle), RISKY (a dip with one warning sign), FALLING (falling for a reason), NORMAL
function I.Tag(c)
    if not c then return "NORMAL" end
    if c.verdict == "BUY" then return "BUY" end
    local tag = c.tag or ""
    if tag:find("^group_") then return "HELD" end
    if tag == "risky" then return "RISKY" end
    -- (Update 187, the tab audit) "usually cheaper Monday morning" is a WAIT too, and nothing is falling
    if c.verdict == "WAIT" and tag ~= "timing" then return "FALLING" end
    return "NORMAL"
end
I.TAG_COLOR = { BUY = "up", SELL = "up", HELD = "orange", RISKY = "accent", FALLING = "down", NORMAL = "dim", SIGN = "blue", CLOSE = "accent", CHEAP = "blue", HIGH = "orange",
    ["HOLD OFF"] = "down", HOLD = "dim", LOW = "blue" }

-- (Update 188, Jay: "it's good to have Wolf's picks, but there should also be other options for them to invest into. Some
-- people just want to make their own investments") what isn't a pick, and what it is: CLOSE - it misses being a pick by a
-- little; CHEAP - 10% or more under what it sells for, and likely going up, or flat; HOLD OFF - cheap, and still going down.
-- Never green, and never said to make gold: bought blind they don't. Each was bought on paper on the eight US faction auction
-- houses, Dec 13 to 28, by the same strict rules as Wolf's picks (113g back for 100g): how many of 100 made gold, back for 100g
I.OWN = { CLOSE = { made = 57, back = 105 }, UP = { made = 42, back = 93 }, FLAT = { made = 31, back = 87 }, DOWN = { made = 16, back = 76 } }
I.CLOSE_BY, I.CHEAP_AT, I.UP_AT, I.HIGH_AT = 0.04, 0.10, 0.05, 0.15
-- one item that isn't a buy -> tag, kind (I.OWN's), how far under what it sells for, how far it's likely going (a log; nil: not read)
function I.Own(id, now, usual, vwap, c)
    local C = FT.Calls
    if not (C and C.On() and id and now and now >= C.LOW and usual and usual > 0) then return nil end
    if c and (c.verdict == "BUY" or c.tag == "vendor") then return nil end
    local base = (vwap and vwap > 0) and math.min(usual, vwap) or usual
    local dev = now / base - 1
    if dev > -0.05 then return nil end
    local g = C.Fresh() and C.Ahead(id, now) or nil
    if c and c.verdict == "WAIT" and c.tag ~= "timing" or g and g < -I.UP_AT then
        if dev <= -I.CHEAP_AT then return "HOLD OFF", "DOWN", dev, g end
        return nil
    end
    if g and C.Top(id) and C.Raw(id, now, g) > -I.CLOSE_BY then return "CLOSE", "CLOSE", dev, g end
    if dev > -I.CHEAP_AT then return nil end
    return "CHEAP", g and g > I.UP_AT and "UP" or "FLAT", dev, g
end
-- in a few words, and the whole line
I.OWN_SAY = { CLOSE = "just missed", UP = "may go up", FLAT = "flat", DOWN = "still falling" }
function I.OwnWhy(x)
    if x.own == "CLOSE" then return L["the fees take nearly all it should make"] end
    if x.own == "UP" then return L["likely going up, not by enough to pay for the fees"] end
    if x.own == "DOWN" then return x.c and x.c.verdict == "WAIT" and x.c.plain or L["likely going lower: it may be cheaper tomorrow"] end
    return L["cheaper than usual, with no sign it's coming back yet"]
end
function I.OwnRecord(own)
    local r = I.OWN[own]
    return r and string.format(L["Bought blind, %d of 100 like it made gold: 100g in, %dg back after fees (Wolf's test, Dec 13 to 28)."], r.made, r.back)
end
local OWN_RANK = { CLOSE = 1, UP = 2, FLAT = 3, DOWN = 4 }
I.OWN_RANK = OWN_RANK

-- an item's tag in a line: what it means for this item
function I.Why(c, tag)
    local E = FT.Engine
    if tag == "BUY" then
        -- (Update 187) how its own kind of buy has done (it said "7 times in 10" on every dip, whatever its record)
        local r = c and c.record
        if c and c.score then
            -- (Update 187) the call engine's: why, then what calls like it made in gold
            local g = c.gold
            return c.plain .. (g and ("  ·  " .. string.format(L["buys like this: 100g in, %dg back"], g.per100)) or "")
        end
        local how = r and ("  ·  " .. string.format(L["right %d of %d these 4 weeks"], r.right, r.n)) or ""
        if c and c.tag == "snipe" then return L["a cheap listing: it sells at its normal price"] .. how end
        return L["a clean dip: it fell on its own"] .. how
    end
    if tag == "HELD" then
        local g = c and c.group
        return string.format(L["fell with %s after the news"], (g and g.name) or L["its group"])
    end
    local f = c and c.flags and c.flags[1]
    local words = f and E and E.FLAG_WORDS and E.FLAG_WORDS[f]
    if tag == "RISKY" then return words and L[words] or L["a dip with one warning sign"] end
    if tag == "FALLING" then
        if c and c.tag == "moving" then return c.plain end
        return words and (L["falling for a reason: "] .. L[words]) or L["falling for a reason"]
    end
    if c and c.tag == "timing" then return c.plain end
    if c and c.tag == "bounced" and c.dip then return L["back at its normal price"] end
    return L["at its normal price"]
end

---------------------------------------------------------------------------
-- The pass: every item the robot reads, a slice a frame
---------------------------------------------------------------------------
local result, stamp, running, waiting = nil, nil, false, {}

local function Stamp()
    local F = FT.Feed
    local t = F and F.ReadT and F.ReadT() or 0
    return tostring(t) .. ":" .. tostring(FT.house or "")
end

-- (Update 145, Jay's pick F2) when a newer read comes over the Wolf network: the buys it added are marked NEW for an
-- hour (a thin gold edge on the row), and a buy it ended stays once, dimmed - "the dip is over · was a buy at 1:05" -
-- then goes. Only when there was a list before to compare with.
local FRESH_FOR = 3600
local fresh = nil -- { t, at, was = { id = row }, wasT, new = { id = true }, ended = { row... }, endedShown }
local Fresh = {}
FT.Fresh = Fresh
function Fresh.Before()
    if not result then return nil end
    local was = {}
    for _, x in ipairs(result.buys) do was[x.id] = x end
    local F = FT.Feed
    return { was = was, wasT = F and F.ReadT and F.ReadT() or nil }
end
function Fresh.After(before, t)
    if not before then fresh = nil return end
    fresh = { t = t, at = time(), was = before.was, wasT = before.wasT }
    stamp = nil
end
function Fresh.State() return fresh end
function I.FreshNew(id)
    return fresh and fresh.new and fresh.new[id] and time() - fresh.at < FRESH_FOR or false
end
-- the buys the new read ended, once: the page that shows them says so (Seen), and the next fill drops them
function I.FreshEnded()
    if not (fresh and fresh.ended) or fresh.endedShown then return {} end
    return fresh.ended
end
function I.FreshSeen() if fresh and fresh.ended then fresh.endedShown = true end end

-- (Update 187) which buy comes first: the kind that's been right most often, then the one furthest under its usual.
-- (By the gold it should make, big piles of the busiest items led - and the first one was right 43% of the time.
-- That's the older feeds' order; with the call engine it's what a buy makes after its fees, I.Better)
function I.Better(a, b)
    -- (Update 187) the call engine's: the one that makes the most on its gold first
    local sa, sb = a.c and a.c.score, b.c and b.c.score
    if sa and sb and sa ~= sb then return sa > sb end
    -- (a kind with few graded counts for less: 20 middling ones are added to each)
    local function Rate(x)
        local r = x.c and x.c.record
        return r and math.floor((r.right + 12) / (r.n + 20) * 100 + 0.5) or 0
    end
    local ra, rb = Rate(a), Rate(b)
    if ra ~= rb then return ra > rb end
    if a.dev ~= b.dev then return a.dev < b.dev end
    return a.id < b.id
end

-- one buy's numbers: how many (what's really up at that price, 60% of a day's sales at most, and Wolf's share of your
-- gold), and the gold it should bring after the cut, by how its kind has done
function I.BuyMath(x)
    local E = FT.Engine
    local gold = GetMoney and GetMoney() or 0
    local budget = gold * (FT.Fund and FT.Fund.BuyShare and FT.Fund.BuyShare() or 0.5)
    if not (E and x and x.now and x.now > 0 and x.usual) then return nil end
    -- (Update 187) the call engine's plan: how many, what to sell at, when to get out
    local C = FT.Calls
    if C and C.On() then
        local p = C.Plan(x.id, x.now, x.perDay, budget, x.c and x.c.score)
        if not p then return nil end
        return { n = p.n, spend = p.spend, budget = budget, rate = x.c and x.c.gold and x.c.gold.rate or nil, expected = p.expected, plan = p }
    end
    local n = E.BuyCount(x.id, x.now, x.perDay, budget)
    if n < 1 then return nil end
    local expected, rate = E.ExpectedGold(x.c, x.now, x.usual, n, x.id, E.MinGold(budget))
    return { n = n, spend = n * x.now, budget = budget, rate = rate, expected = expected }
end

-- the buys worth your while on this character, best first: the one list Invest, Dips, Today and the alerts read (nil
-- while the market is being read; fn is called when it has been). Each row's m: its numbers
function I.Buys(fn)
    local acc = I.Scan(fn)
    if not acc then return nil end
    local out = {}
    -- (Update 187) each at the price it has now: a look at the auction house since the list was made can find the cheap ones
    -- gone (no buy any more) or fewer of them (a smaller one)
    local CE, moved = FT.Calls, false
    local live = CE and CE.On()
    for _, x in ipairs(acc.buys) do
        local m
        if live then
            local now, _, _, _, gone = FT.Price(x.id)
            if now and not gone and now ~= x.now then
                x.now, x.dev, moved = now, now / x.usual - 1, true
                x.c = FT.Engine.Call(x.id) or x.c
            end
            if now and not gone and x.c.verdict == "BUY" and (CE.Score(x.id, now) or 0) > 0 then m = I.BuyMath(x) end
        else
            m = I.BuyMath(x)
        end
        if m and m.expected > 0 then x.m = m; out[#out + 1] = x end
    end
    if moved then table.sort(out, I.Better) end
    -- (Update 187) the same calls for everyone, the best first: as many as the plan's rules hold at once, and no more than
    -- Wolf's share of your gold together
    local C = FT.Calls
    if C and C.On() then
        local left, keep = GetMoney and GetMoney() * (FT.Fund and FT.Fund.BuyShare and FT.Fund.BuyShare() or 0.5) or 0, {}
        local most = C.Rules().most
        for _, x in ipairs(out) do
            if #keep >= most then break end
            if x.m.spend <= left then left = left - x.m.spend; keep[#keep + 1] = x end
        end
        out = keep
    end
    return out, acc
end

local function Finish(acc)
    table.sort(acc.buys, I.Better)
    -- (Update 145) the first list after a newer read: what it added and what it ended
    if fresh and not fresh.new and fresh.t == (FT.Feed.ReadT and FT.Feed.ReadT()) then
        fresh.new, fresh.ended = {}, {}
        local now = {}
        for _, x in ipairs(acc.buys) do
            now[x.id] = true
            if not fresh.was[x.id] then fresh.new[x.id] = true end
        end
        for id, x in pairs(fresh.was) do
            if not now[id] then fresh.ended[#fresh.ended + 1] = { id = id, now = x.now, usual = x.usual, dev = x.dev, perDay = x.perDay, over = true, wasT = fresh.wasT } end
        end
        table.sort(fresh.ended, function(a, b) return a.id < b.id end)
    end
    -- the closest to a pick first, then what's likely going up the most; what's still falling last
    table.sort(acc.own, function(a, b)
        if a.own ~= b.own then return OWN_RANK[a.own] < OWN_RANK[b.own] end
        local ga, gb = a.ahead or 0, b.ahead or 0
        if ga ~= gb then return ga > gb end
        return a.id < b.id
    end)
    table.sort(acc.signs, function(a, b) return a.l24 < b.l24 end)
    acc.wide = acc.dips >= math.max(WIDE, acc.read * WIDE_SHARE)
    acc.at = time()
    result, running = acc, false
    local cbs = waiting
    waiting = {}
    for _, fn in ipairs(cbs) do pcall(fn, acc) end
    FT.Fire("FT_INVEST_READY")
end

-- crates (a week's worth of points, not a price) and what a holiday's end makes worthless are never one to buy
local crate
local function Never(id)
    if not crate then
        crate = {}
        for _, c in ipairs(FT.Crates and FT.Crates.DATA or {}) do crate[c[1]] = true end
    end
    if crate[id] then return true end
    local _, _, _, _, _, cls, sub = FT.GetItemInfoInstant(id)
    return cls == 15 and sub == 3
end
local function Run()
    local F, E = FT.Feed, FT.Engine
    if not (F and F.ReadIDs and F.Read and E and E.Call) then running = false return end
    local ids = {}
    for id in pairs(F.ReadIDs() or {}) do ids[#ids + 1] = id end
    table.sort(ids)
    local _, heldSet = I.Held()
    local acc = { dips = 0, read = #ids, buys = {}, own = {}, signs = {}, heldCount = {}, stamp = Stamp() }
    local i = 0
    local function Step()
        local stop = math.min(#ids, i + SLICE)
        for k = i + 1, stop do
            local id = ids[k]
            local r = F.Read(id)
            if r and r.usual and r.usual > 0 then
                if r.vwap and r.vwap <= r.usual * DIP then
                    acc.dips = acc.dips + 1
                    local g = E.Group and E.Group(id)
                    if g and heldSet[g] then acc.heldCount[g] = (acc.heldCount[g] or 0) + 1 end
                end
                -- (Update 187) a clean dip or a cheap listing (left out until now, and right more often than any dip),
                -- on an item that sells every day, at the price it's listed for (it was what it sold for)
                local now, _, _, _, gone = FT.Price(id)
                local C = FT.Calls
                local try
                if C and C.On() then
                    -- (Update 187) what the call engine backs, whatever it looks like
                    try = now and not gone and C.Fresh() and (C.Score(id, now) or 0) > 0
                else
                    try = now and not gone and (now <= r.usual * 0.8 or (r.vwap and r.vwap <= r.usual * DIP))
                end
                if try then
                    local c = E.Call(id)
                    if c and c.verdict == "BUY" and (c.tag == "dip" or c.tag == "snipe") then
                        local rate = FT.Sales and FT.Sales.Rate and FT.Sales.Rate(id)
                        local perDay = (rate and rate.perDay) or (c.market and c.market.perDay) or 0
                        if perDay > BUSY then
                            acc.buys[#acc.buys + 1] = { id = id, now = now, usual = r.usual, dev = now / r.usual - 1, perDay = perDay, c = c }
                        end
                    end
                end
                -- (Update 188) not a pick, and still one to look at
                if C and C.On() and now and not gone then
                    local rate = FT.Sales and FT.Sales.Rate and FT.Sales.Rate(id)
                    local perDay = rate and rate.perDay or 0
                    if perDay >= C.BUSY and now <= r.usual * 0.95 and not Never(id) then
                        local c = E.Call(id)
                        local tag, own, dev, g = I.Own(id, now, r.usual, r.vwap, c)
                        if tag then acc.own[#acc.own + 1] = { id = id, now = now, usual = math.floor(now / (1 + dev) + 0.5), dev = dev, -- (usual: what it sells for, the lower of its week and today)
                             perDay = perDay, c = c, tag = tag, own = own, ahead = g } end
                    end
                end
                if r.l24 and r.l24 <= THIN and r.p24 and math.abs(r.p24 - 1) <= STEADY then
                    acc.signs[#acc.signs + 1] = { id = id, l24 = r.l24 }
                end
            end
        end
        i = stop
        if i < #ids then C_Timer.After(0, Step) else Finish(acc) end
    end
    Step()
end

-- the pass's result (nil while it runs; fn is called when a pass it waited for is done - not when the result is
-- already there, so a page can ask from its own fill). New prices: worked out again.
function I.Scan(fn)
    local s = Stamp()
    if result and stamp == s then return result end
    if fn then waiting[#waiting + 1] = fn end
    if not running then
        running, stamp = true, s
        C_Timer.After(0, Run)
    end
    return nil
end
FT.On("FT_GROUPS_CHANGED", function() stamp = nil end)

---------------------------------------------------------------------------
-- Raiders: what raiders buy, and when
---------------------------------------------------------------------------
-- the consumables (Wolf's raid list) and their materials; kind: flask / elixir / potion / food / mats
local KIND_OF = { [3] = "flask", [2] = "elixir", [1] = "potion", [5] = "food" }
function I.RaidRows()
    local Fu, E = FT.Futures, FT.Engine
    local out, seen = {}, {}
    local function Add(id, kind)
        if not id or seen[id] then return end
        seen[id] = true
        local c = E and E.Call and E.Call(id)
        local s = FT.An and FT.An.Stats(id)
        -- the trading price the call was made on (the cheapest listing can sit above it), else today's
        local now = (c and c.market and (c.market.vwap or c.market.now)) or FT.Price(id)
        local normal = c and c.market and c.market.normal or (s and (s.fair or s.avg))
        if not (now and normal and normal > 0) then return end
        local rate = FT.Sales and FT.Sales.Rate and FT.Sales.Rate(id)
        local tag = I.Tag(c)
        local why = I.Why(c, tag)
        if tag == "NORMAL" then
            local m = c and c.market
            local t, own = I.Own(id, m and m.now or now, normal, m and m.vwap, c)
            if t then tag, why, now = t, I.OwnWhy({ own = own, c = c }), m and m.now or now
            elseif now / normal - 1 <= -0.05 then why = L["a little under its normal price"]
            elseif now / normal - 1 >= I.HIGH_AT then tag, why = "HIGH", L["over its normal price: one to sell, not to buy"] end
        end
        out[#out + 1] = { id = id, kind = kind, c = c, tag = tag, why = why, now = now, normal = normal,
            dev = now / normal - 1, perDay = rate and rate.perDay or (c and c.market and c.market.perDay) or 0 }
    end
    for _, x in ipairs(Fu and Fu.Consumables and Fu.Consumables() or {}) do
        local g = E and E.Group and E.Group(x.id)
        local kind = g and math.floor(g / 100) == 0 and KIND_OF[g % 100] or "potion"
        Add(x.id, kind)
    end
    local ok, mats = pcall(function() return Fu and Fu.Materials and Fu.Materials(40) end)
    for _, m in ipairs(ok and mats or {}) do Add(m.id, "mats") end
    -- what to act on first: held, falling, risky, buys; then the busiest
    local rank = { BUY = 0, CLOSE = 1, CHEAP = 2, HELD = 3, FALLING = 4, ["HOLD OFF"] = 4, RISKY = 5, HIGH = 6, NORMAL = 7 }
    table.sort(out, function(a, b)
        if rank[a.tag] ~= rank[b.tag] then return rank[a.tag] < rank[b.tag] end
        return a.perDay > b.perDay
    end)
    return out
end

-- when raiders buy: the raid consumables' sales by weekday against their week's average, from the price file's daily
-- sales (two weeks of this auction house). { [1..7] = share (1 = average), Monday first }, days counted; nil: too few
local week, weekAt
function I.Weekdays()
    local s = Stamp()
    if week and weekAt == s then return week.share, week.days end
    local F, Fu = FT.Feed, FT.Futures
    if not (F and F.SoldDays and Fu and Fu.Consumables) then return nil end
    local byDay = {}
    for _, x in ipairs(Fu.Consumables()) do
        for rd, v in pairs(F.SoldDays(x.id) or {}) do byDay[rd] = (byDay[rd] or 0) + v end
    end
    -- whole weeks only, so each weekday counts the same number of times
    local days = {}
    for rd in pairs(byDay) do days[#days + 1] = rd end
    table.sort(days)
    local n = #days - (#days % 7)
    if n < 7 then week, weekAt = { share = nil, days = 0 }, s return nil end
    local sum, cnt = {}, {}
    local total = 0
    for k = #days - n + 1, #days do
        local rd = days[k]
        local wd = tonumber(date("!%w", rd * 86400 + 43200)) -- 0 = Sunday
        local i = wd == 0 and 7 or wd
        sum[i] = (sum[i] or 0) + byDay[rd]
        cnt[i] = (cnt[i] or 0) + 1
        total = total + byDay[rd]
    end
    local avg = total / n
    local share = {}
    for i = 1, 7 do share[i] = (cnt[i] and avg > 0) and (sum[i] / cnt[i]) / avg or nil end
    week, weekAt = { share = share, days = n }, s
    return share, n
end

---------------------------------------------------------------------------
-- Yours: what you hold, with the market's call on each
---------------------------------------------------------------------------
function I.Holdings()
    local P, E = FT.Port, FT.Engine
    local out, total, falling = {}, 0, 0
    -- (Update 187, the tab audit) the sell calls too, the alerts' own: "nothing to do" stood here beside a STRONG SELL on Home
    local sells = FT.SellAlerts and FT.SellAlerts.Calls and FT.SellAlerts.Calls() or {}
    for id, h in pairs(P and P.Holdings and P.Holdings() or {}) do
        local n = h.total or 0
        local each = n > 0 and P.UnitValue and P.UnitValue(id)
        if each and each > 0 then
            local c = E and E.Call and E.Call(id)
            local tag = I.Tag(c)
            local worth = each * n
            total = total + worth
            if tag == "FALLING" or tag == "HELD" then falling = falling + 1 end
            local sell = sells[id]
            if sell and not sell.buy then tag = "SELL" else sell = nil end
            if tag == "NORMAL" then tag = "HOLD" end -- (Update 188: nothing to do with it is a call too)
            out[#out + 1] = { id = id, n = n, worth = worth, c = c, tag = tag, sell = sell, say = tag ~= "HOLD" }
        end
    end
    local rank = { SELL = 0, FALLING = 1, HELD = 1, RISKY = 2, BUY = 3, HOLD = 9 }
    table.sort(out, function(a, b)
        if rank[a.tag] ~= rank[b.tag] then return rank[a.tag] < rank[b.tag] end
        return a.worth > b.worth
    end)
    return out, total, falling
end
