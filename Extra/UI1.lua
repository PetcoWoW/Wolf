-- Wolf: the calls (Update 187; this file was a spare, its last use is in tools/archive/update-187).
--
-- Jay: "wolf calls aren't actually making people gold at all" / "a buy call without a sell call loses people gold".
-- The study (Dec 27, 2026: three weeks of real prices, a virtual auction house with other buyers, undercutters, bots, the
-- cut and the deposits): the old buys turned 500g into 317g on his house. What pays, and what's here:
--   * the robot reads every busy item once an hour and says what its price will likely do in a day (tools/feed/engine.py;
--     FT.Feed.Forecast). A buy is one that still makes gold after the cut, the undercut and the deposits it'll likely
--     lose - deposits alone ate half of what the old calls made
--   * and never over 80% of what it really sold for (the lower of its week and yesterday): the robot sends the most to pay
--     with every item that could be a buy. Replayed on the whole market (Dec 28): 100g came back as 117g, not 109g
--   * small bets, many of them: 3% of your gold each (8% under 200g), 5% of what sells in a day, an eighth of what's up
--   * every buy has its whole plan from the start: how many, the price to sell at, when to get out, the last day. What
--     you bought keeps the plan it was bought on (Extra/UI20.lua)
--   * crafts are calls too (81% made gold on his house, 100g came back as 122g), bought and sold by the same rules
--   * not everyone gets the same call: with a third of the buyers, 100g of crafts made 27g, not 270g (C.Mine)
-- The numbers below are the robot's as well (RULES in engine.py): a change here is a change there.
local _, FT = ...
local L = FT.L

local C = {}
FT.Calls = C

C.FEE = 0.08              -- the cut, the undercut and paying a little over the lowest price
C.DEPOSIT, C.LISTING = 8, 0.2 -- a deposit is a fifth of what a vendor pays; weighed 8 times (it's lost again and again)
C.FEE_MIN = 100           -- a listing costs a silver at the least
C.BUSY = 100              -- sells this many a day
C.DAY, C.UP = 0.05, 0.125 -- at most 5% of a day's sales, an eighth of what's listed
C.DAYS, C.STOP = 7, 0.60  -- a week at most; out when it's down 60%
C.STRONG = 0.08           -- 25% made on average from here up
C.AGE = 8 * 3600          -- a forecast older than this makes no new buys
C.RESERVE = 0.05          -- of your gold, kept back for the listing fees
C.SMALL = { upTo = 2000000, bet = 0.08, profit = 0.80, keep = -0.05, run = 0.05, most = 12, craft = 0.20, least = 0.0005 }
C.BIG = { bet = 0.03, profit = 0.35, keep = 0, most = 20, craft = 0.10, least = 0 }
C.CRAFT, C.CRAFT_BUSY = 0.12, 50 -- a craft pays 12%+ after the cut, and what it makes sells 50 a day

function C.Gold() return GetMoney and GetMoney() or 0 end
function C.Rules(gold) return (gold or C.Gold()) <= C.SMALL.upTo and C.SMALL or C.BIG end

local function PerDay(id)
    local r = FT.Sales and FT.Sales.Rate and FT.Sales.Rate(id)
    return r and r.perDay or 0
end
-- a listing's deposit, each, and whether it's known: what the auction house itself says (C.AskFee, once you're there), else
-- a fifth of what a vendor pays (the game's number, or the robot's with the forecast). (Dec 28: an item the game hadn't
-- loaded yet counted as free to list, and looked like a better buy than it was.) sell: what it'll be listed at - with
-- nothing known a vendor is guessed to pay a quarter of it, and the game is asked
local fees = {}
C.Fees = fees
function C.Deposit(id, sell)
    if fees[id] then return fees[id], true end
    local v = FT.SellPriceKnown and FT.SellPriceKnown(id)
    if not v and FT.Feed and FT.Feed.Forecast then v = select(4, FT.Feed.Forecast(id)) end
    if v then return v * C.LISTING, true end
    if FT.Cached and FT.Cached(id) then return 0, true end -- (loaded, and no vendor takes it: free but for the silver)
    if FT.RequestItem then FT.RequestItem(id, true) end
    return (sell or 0) * 0.25 * C.LISTING, false
end
-- the auction house's own fee for the shortest listing, asked of the game while you're there (an answer it has at once)
function C.AskFee(id)
    local AH = C_AuctionHouse
    if fees[id] or not (FT.ahOpen and AH and AH.CalculateCommodityDeposit) then return end
    if not (FT.Buy and FT.Buy.IsCommodity and FT.Buy.IsCommodity(id)) then return end
    local ok, d = pcall(AH.CalculateCommodityDeposit, id, 1, 200)
    if ok and type(d) == "number" and d > 0 then fees[id] = d / 200 end
end

---------------------------------------------------------------------------
-- What the price will likely do
---------------------------------------------------------------------------
-- the engine is there for this auction house. An hour it didn't run is no reason to go back to the old rules (they lost
-- gold): it counts as there for three days after its last forecast, with no new buys until the next one
local SEEN_FOR = 3 * 86400
function C.On()
    local t = FT.Feed and FT.Feed.ForecastT and FT.Feed.ForecastT()
    local key, db = FT.houseKey, FT.db
    if not (key and db) then return t ~= nil end
    if t then
        db.engineT = db.engineT or {}
        if (db.engineT[key] or 0) < t then db.engineT[key] = t end
        return true
    end
    local last = db.engineT and db.engineT[key]
    return last ~= nil and time() - last < SEEN_FOR
end
function C.Fresh()
    local t = FT.Feed and FT.Feed.ForecastT and FT.Feed.ForecastT()
    return t ~= nil and time() - t <= C.AGE
end
-- how far the price will likely be from `now` in a day (a natural log: 0.1 is about +10%); nil: not read. The robot's
-- number is from its own price: a price that has moved since is that much closer to (or further from) where it's going
function C.Ahead(id, now)
    local F = FT.Feed
    local f, p0 = nil, nil
    if F and F.Forecast then f, p0 = F.Forecast(id) end
    now = now or FT.Price(id)
    if not (f and p0 and p0 > 0 and now and now > 0) then return nil end
    return f + math.log(p0 / now)
end
-- the most to pay for one: 80% of what it really sold for (the robot's). nil: it isn't one to buy at any likely price
function C.Top(id)
    local F = FT.Feed
    return F and F.Forecast and select(3, F.Forecast(id)) or nil
end
-- what a buy at `now` makes, after everything it costs to sell again (a log); 0 and under: not a buy. nil: not read
function C.Score(id, now)
    now = now or FT.Price(id)
    local g = C.Ahead(id, now)
    if not g then return nil end
    local score = g - C.FEE - C.DEPOSIT * C.Deposit(id, now) / now
    local top = C.Top(id)
    if not top or now > top then return math.min(score, 0) end -- (too near what it always costs: the fees eat it)
    return score
end

---------------------------------------------------------------------------
-- Whose call it is
---------------------------------------------------------------------------
-- a number from 0 to 1 for this character, this item and this day: the same all day, another for the next player
local function Hash(id)
    local who = (UnitGUID and UnitGUID("player")) or "?"
    local s = who .. ":" .. id .. ":" .. (FT.Day and FT.Day() or 0)
    local h = 5381
    for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
    return (h % 10007) / 10007
end
C.Hash = Hash
-- (Jay: spread the calls) how many of the good calls a player sees: all of them on a quiet house, fewer the more Wolfs are on
-- it, a third at the least. rows: best first -> the ones that are yours, best first; never fewer than `least` (3)
function C.Share()
    local N = FT.Net
    local ok, n = pcall(function() return N and N.WolfsHere and N.WolfsHere() end)
    n = ok and tonumber(n) or 1
    return math.max(0.35, math.min(1, 6 / math.max(1, n)))
end
function C.Mine(rows, least)
    local share = C.Share()
    if share >= 1 or #rows <= (least or 3) then return rows end
    local at = {}
    for i, x in ipairs(rows) do at[i] = { i = i, h = Hash(x.id) } end
    table.sort(at, function(a, b) if a.h ~= b.h then return a.h < b.h end return a.i < b.i end)
    local keep = {}
    for k, a in ipairs(at) do if a.h < share or k <= (least or 3) then keep[a.i] = true end end
    local out = {}
    for i, x in ipairs(rows) do if keep[i] then out[#out + 1] = x end end
    return out
end

---------------------------------------------------------------------------
-- A buy's plan
---------------------------------------------------------------------------
-- "by Sunday" / "by Jan 4": the day a plan ends
function C.By(t)
    if t - time() < 6.5 * 86400 then return date("%A", t) end
    return date("%b ", t) .. tonumber(date("%d", t))
end
-- { n, unit, spend, sell (list it at this or more), out (get out at this or less), last (time), expected (gold), score, strong };
-- nil: nothing to buy with, or too little to bother with. budget: what's left to spend (nil: this character's)
function C.Plan(id, now, perDay, budget, score)
    now = now or FT.Price(id)
    score = score or C.Score(id, now)
    if not (score and score > 0 and now and now > 0) then return nil end
    local gold = C.Gold()
    local R = C.Rules(gold)
    local cash = math.max(0, math.min(budget or gold, gold * (1 - C.RESERVE)))
    C.AskFee(id)
    local dep = C.Deposit(id, now)
    local listed = select(4, FT.Price(id)) or 0
    local n = math.min(R.bet * gold, cash) / (now + dep)
    n = math.min(n, (perDay or PerDay(id)) * C.DAY)
    if listed > 0 then n = math.min(n, math.max(1, listed * C.UP)) end
    -- what's really up at about this price (your own look at it, or the robot's count): deeper in it costs more
    local E = FT.Engine
    local up = E and E.UpAt and E.UpAt(id, now)
    if up then n = math.min(n, math.max(1, up)) end
    n = math.floor(n)
    if n < 1 then return nil end
    local expected = n * now * (math.exp(score) - 1) - math.max(0, C.FEE_MIN - dep * n)
    if expected < math.max(100, R.least * gold) then return nil end
    -- max: the most to pay for one - a little over the price, never past where the gold's gone
    local top = math.floor(math.min(now * math.min(1.05, math.exp(score)), C.Top(id) or math.huge))
    return { n = n, unit = now, max = math.max(now, top), spend = n * now, sell = C.SellAt(now, R), out = C.OutAt(now), last = time() + C.DAYS * 86400,
        expected = expected, score = score, strong = score >= C.STRONG, profit = R.profit }
end
local function Round(v) return math.max(1, math.floor(v + 0.5)) end
function C.SellAt(paid, R) return Round(paid * (1 + (R or C.Rules()).profit) / (0.99 * (1 - FT.Cut()))) end
function C.OutAt(paid) return Round(paid * (1 - C.STOP) / (0.99 * (1 - FT.Cut()))) end
-- the plan in words, one line: "Buy 40 at 12s · sell at 17s 20c or more · out by Sunday"
function C.PlanText(p)
    if not p then return nil end
    return string.format(L["Buy %s at %s  ·  sell at %s or more  ·  out by %s"], FT.Num(p.n), FT.Money(Round(p.unit), "short"), FT.Money(p.sell, "short"), C.By(p.last))
end
-- the same, for a narrow place: "Buy 14, sell at 2g 39s, by Jan 3"
function C.PlanShort(p)
    return string.format(L["Buy %s, sell at %s, by %s"], FT.Num(p.n), FT.Money(p.sell, "short"), C.By(p.last))
end
-- what this character would do with a BUY on it now: its plan (nil: not a buy, or too little gold for one)
function C.PlanFor(id)
    local E = FT.Engine
    local c = id and C.On() and E and E.Call and E.Call(id)
    if not (c and c.verdict == "BUY" and c.score) then return nil end
    return C.Plan(id, c.market and c.market.now, nil, nil, c.score), c
end
-- and the rest of it, for the hovers
function C.PlanLines(p)
    return {
        string.format(L["Sell at %s or more. Wolf tells you sooner if that's as good as it gets."], FT.Money(p.sell, "short")),
        string.format(L["If it drops to %s, get out."], FT.Money(p.out, "short")),
        string.format(L["Last day: %s. Sell what's left at the going price."], C.By(p.last)),
    }
end

-- what to do now with something bought on a plan. lot: { unit (paid), t, small (bought under the small rules), ev }; now: its
-- price -> "profit" | "top" | "down" | "time" | "stop" | nil (keep it), what it makes each after the cut (a share)
function C.Exit(id, lot, now)
    if not (lot and now and now > 0 and lot.unit and lot.unit > 0) then return nil end
    local R = lot.small and C.SMALL or C.BIG
    local net = now * 0.99 * (1 - FT.Cut()) / lot.unit - 1
    local f = C.Fresh() and C.Ahead(id, now) or nil
    if net >= (lot.profit or R.profit) and not (R.run and f and f > R.run) then return "profit", net end
    if net <= -C.STOP then return "stop", net end
    if time() >= (lot.last or lot.t + C.DAYS * 86400) then return "time", net end
    if f and f < R.keep and net > -0.05 then return "top", net end
    if f and f < R.keep - 0.12 then return "down", net end
    return nil, net
end

---------------------------------------------------------------------------
-- Crafts, by the same rules
---------------------------------------------------------------------------
C.CRAFTS_MOST = 200 -- crafts in one call: about ten minutes of them
-- a recipe as a call: { n (crafts), cost, sell (each), profit (a craft), expected, score }; nil: it doesn't pay enough. e: Craft.Eval's
function C.Craft(r, e, perDay, budget)
    e = e or (FT.Craft and FT.Craft.Eval(r))
    if not (e and e.complete and e.cost and e.cost > 0) then return nil end
    local out, qty = r.output, r.outputQty or 1
    local now, _, _, listed, gone = FT.Price(out)
    perDay = perDay or PerDay(out)
    if not now or now <= 0 or perDay < C.CRAFT_BUSY then return nil end
    local read = FT.Feed and FT.Feed.Read and FT.Feed.Read(out)
    -- (what it really sold for, not a listing nobody buys)
    local sell = (read and read.vwap and read.vwap > 0) and math.min(now, read.vwap) or now
    local cost = e.cost * 1.03 + C.Deposit(out, sell) * qty -- (materials a little into the pile, and one deposit)
    local g = C.Fresh() and C.Ahead(out, now) or 0
    local score = math.log(sell * 0.93 * qty / cost) + math.min(0, g * 0.5)
    if score <= C.CRAFT then return nil end
    local gold = C.Gold()
    local R = C.Rules(gold)
    local n = math.floor(math.min(perDay * C.DAY / qty, math.min(R.craft * gold, budget or gold) / cost))
    local cd = (FT.Craft and FT.Craft.CooldownDays and FT.Craft.CooldownDays(r)) or (type(r.name) == "string" and r.name:find("^Transmute") and 1)
    if cd then n = math.min(n, 1) end
    n = math.min(n, C.CRAFTS_MOST) -- (Update 187: "Make 568" is half an hour at the fire for 3g)
    local profit = cost * (math.exp(score) - 1)
    return { n = math.max(n, 0), cost = cost, sell = sell, profit = profit, expected = profit * math.max(n, 0), score = score, gone = gone, listed = listed }
end

-- the crafts worth making on this character now: what your characters know, that pays, the ones that are yours (C.Mine), the
-- most gold first: { id, c (Craft.ProfitCrafts' row), k (C.Craft's) }. nil: still being worked out (fn is called then)
function C.Crafts(fn, budget)
    local Craft = FT.Craft
    local list = Craft and Craft.ProfitCrafts and Craft.ProfitCrafts(fn)
    if not list then return nil end
    local out = {}
    for _, c in ipairs(list) do
        local k = c.known and c.call and c.mode == "sell" and C.Craft(c.recipe, nil, c.perDay, budget)
        if k and k.n >= 1 and k.expected >= 1000 and not (Craft.TimerOf and Craft.TimerOf(c.id)) then out[#out + 1] = { id = c.id, c = c, k = k } end
    end
    table.sort(out, function(a, b) if a.k.expected ~= b.k.expected then return a.k.expected > b.k.expected end return a.id < b.id end)
    return C.Mine(out)
end

---------------------------------------------------------------------------
-- How calls like it have done: in gold (the robot's paper record: bought at what was really up, sold by the plan at the
-- cheapest listing, the cut and the deposits off)
---------------------------------------------------------------------------
C.RECORD_MIN = 30
-- kind: "strong" | "plain" (every auction house of your region) | "craft" (yours) -> { n, made, into, back (gold), per100 } or nil
function C.Record(kind)
    local r = FT.Feed and FT.Feed.EngineRecord and FT.Feed.EngineRecord()
    local x = r and r[kind]
    if not x or x.n < C.RECORD_MIN or x.into <= 0 then return nil end
    return { n = x.n, made = x.made, into = x.into, back = x.back, per100 = math.floor(100 * x.back / x.into + 0.5), rate = x.made / x.n }
end
function C.RecordText(kind)
    local r = C.Record(kind)
    if not r then return nil end
    local what = kind == "craft" and L["Crafts like this"] or kind == "strong" and L["Strong buys"] or L["Buys like this"]
    return string.format(L["%s, last 4 weeks: %d of %d made gold. 100g in, %dg back after fees."], what, r.made, r.n, r.per100)
end
