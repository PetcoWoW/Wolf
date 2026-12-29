-- Wolf: the calls (Update 187; this file was a spare, its last use is in tools/archive/update-187).
--
-- Jay: "wolf calls aren't actually making people gold at all" / "a buy call without a sell call loses people gold".
-- The study (Dec 27, 2026: three weeks of real prices, a virtual auction house with other buyers, undercutters, bots, the
-- cut and the deposits): the old buys turned 500g into 317g on his house. What pays, and what's here:
--   * the robot reads every busy item once an hour and says what its price will likely do in a day (tools/feed/engine.py;
--     FT.Feed.Forecast). A buy is one that still makes gold after the cut, the undercut and the deposits it'll likely
--     lose - deposits alone ate half of what the old calls made
--   * and never over 90% of what it really sold for (the lower of its week and yesterday): the robot sends the most to pay
--     with every item that could be a buy
--   * many of them: 5% of your gold each (8% under 200g), a tenth of what sells in a day, a quarter of what's up. (Dec 28, the
--     simulation: five people on one auction house, two weeks of real prices, on eight houses. The narrower rules of that
--     morning - 80%, 3%, 5% - made the best gold per 100g and left most of a player's gold idle; these make twice the gold for
--     nearly the same per 100g, there and in the robot's own stricter record)
--   * every buy has a real way out: half of what you paid. The people in the simulation all asked for one ("keep it (-45%)"
--     just made me stare at it), and it costs next to nothing
--   * a price to sell at is never one silly listing: 1.6 times what it really sold for at the most (C.Real)
--   * the same calls for everyone, in smaller amounts where more Wolf users are around (C.Crowd): 100 people on the same calls
--     at the full amounts lost gold, at a tenth of them they made it
--   * every buy has its whole plan from the start: how many, the price to sell at, when to get out, the last day. What
--     you bought keeps the plan it was bought on (Extra/UI20.lua)
--   * crafts are calls too (85% made gold, 100g came back as 114g), sold by the same rules: any that pays 2% after everything
-- The numbers below are the robot's as well (RULES in engine.py): a change here is a change there.
local _, FT = ...
local L = FT.L

local C = {}
FT.Calls = C

C.FEE = 0.10              -- the cut, the undercut and paying a little over the lowest price
C.DEPOSIT, C.LISTING = 8, 0.2 -- a deposit is a fifth of what a vendor pays; weighed 8 times (it's lost again and again)
C.FEE_MIN = 100           -- a listing costs a silver at the least
C.BUSY = 50               -- sells this many a day
C.LOW = 20                -- and costs 20 copper or more: a buy at 1c that sells at 1c costs trust
C.DAY, C.UP = 0.10, 0.25  -- at most a tenth of a day's sales, a quarter of what's listed
C.DAYS, C.STOP = 7, 0.50  -- a week at most; out when it's worth half of what you paid
C.STRONG = 0.12           -- 100g came back as 132g from here up (113g under it)
C.SILLY = 1.6             -- a listing this many times over what it really sells for isn't its price
C.AGE = 8 * 3600          -- a forecast older than this makes no new buys
C.RESERVE = 0.05          -- of your gold, kept back for the listing fees
-- one set of rules for everyone; only the bet is bigger on a small purse. least: a call makes this much of your gold or it's
-- not worth a line (1s on 20g)
C.SMALL = { upTo = 2000000, bet = 0.08, profit = 0.35, most = 20, craft = 0.12, least = 0.0005 }
C.BIG = { bet = 0.05, profit = 0.35, most = 20, craft = 0.12, least = 0.0005 }
C.LEAST = 100 -- 1s: a buy that makes gold is shown, how much is on its row (5s hid 4 of the 5 the robot had, Jay Dec 28)
C.CRAFT_LEAST = 200
C.CRAFT, C.CRAFT_BUSY, C.CRAFT_DAY = 0.02, 50, 0.05 -- a craft pays 2%+ after everything, sells 50 a day; 5% of a day's sales

function C.Gold() return GetMoney and GetMoney() or 0 end
function C.Rules(gold) return (gold or C.Gold()) <= C.SMALL.upTo and C.SMALL or C.BIG end

-- how many Wolf users are on your auction house: the ones heard from in the last three days (Share.lua), you among them. The
-- amounts are for ten people on one call in the same hour; with more they shrink to match, so the same call for everybody
-- doesn't buy it all out and then undercut itself. (In the simulation: 100 people following every call lost 8% at the full
-- amounts, made 29% this way.) Hardly anybody heard from is on a given call that hour: one in twenty is what's counted.
-- (Dec 28, Jay's screenshots: it counted every one of them. About 235 on his server cut each call to a 24th and hid most
-- crafts: 45 down to 4)
C.CROWD, C.CROWD_ACT = 10, 0.05
function C.Crowd()
    local X = FT.Share
    local n = X and X.Count and X.Count(3) or 0
    return math.max(1, (n * C.CROWD_ACT + 1) / C.CROWD)
end
-- what it could really be sold for: the lowest listing, but never over C.SILLY times what it sold for. (One listing at 99g on
-- a 1s item said "sell now, +926,069%")
function C.Real(id, now)
    local r = now and FT.Feed and FT.Feed.Read and FT.Feed.Read(id)
    local sold = r and math.max(r.vwap or 0, 0.8 * (r.usual or 0)) or 0
    return sold > 0 and math.min(now, C.SILLY * sold) or now
end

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
-- the same without the rules on top: how far a price that isn't a buy is from being one (g: C.Ahead's)
function C.Raw(id, now, g)
    g = g or C.Ahead(id, now)
    return g and g - C.FEE - C.DEPOSIT * C.Deposit(id, now) / now or nil
end
-- what a buy at `now` makes, after everything it costs to sell again (a log); 0 and under: not a buy. nil: not read
function C.Score(id, now)
    now = now or FT.Price(id)
    local g = C.Ahead(id, now)
    if not g then return nil end
    local score = C.Raw(id, now, g)
    local top = C.Top(id)
    if not top or now > top or now < C.LOW then return math.min(score, 0) end -- (too near what it always costs: the fees eat it)
    return score
end

---------------------------------------------------------------------------
-- A buy's plan
---------------------------------------------------------------------------
-- "by Sunday" / "by Jan 4": the day a plan ends
function C.By(t)
    if t - time() < 6.5 * 86400 then return date("%A", t) end
    return date("%b ", t) .. tonumber(date("%d", t))
end
-- how many of one at `now`: a small bet, a tenth of what sells in a day, a quarter of what's listed, what's up at that price
-- -> how many, a listing's fee for one
function C.Amount(id, now, perDay, cash)
    local gold = C.Gold()
    local R = C.Rules(gold)
    cash = cash or gold * (1 - C.RESERVE)
    C.AskFee(id)
    local dep = C.Deposit(id, now)
    local listed = select(4, FT.Price(id)) or 0
    local n = math.min(R.bet * gold, cash) / (now + dep)
    local crowd = C.Crowd()
    n = math.min(n, (perDay or PerDay(id)) * C.DAY / crowd)
    if listed > 0 then n = math.min(n, math.max(1, listed * C.UP / crowd)) end
    -- what's really up at about this price (your own look at it, or the robot's count): deeper in it costs more
    local E = FT.Engine
    local up = E and E.UpAt and E.UpAt(id, now)
    if up then n = math.min(n, math.max(1, up)) end
    n = math.floor(n)
    return n, dep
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
    local n, dep = C.Amount(id, now, perDay, cash)
    if n < 1 then return nil end
    local expected = n * now * (math.exp(score) - 1) - math.max(0, C.FEE_MIN - dep * n)
    if expected < math.max(100, math.min(R.least * gold, C.LEAST)) then return nil end
    -- max: the most to pay for one - a little over the price, never past where the gold's gone
    local top = math.floor(math.min(now * math.min(1.05, math.exp(score)), C.Top(id) or math.huge))
    return { n = n, unit = now, max = math.max(now, top), spend = n * now, sell = C.SellAt(now, R), out = C.OutAt(now), last = time() + C.DAYS * 86400,
        lose = n * now * C.STOP, expected = expected, score = score, strong = score >= C.STRONG, profit = R.profit }
end
local function Round(v) return math.max(1, math.floor(v + 0.5)) end
function C.SellAt(paid, R) return Round(paid * (1 + (R or C.Rules()).profit) / (0.99 * (1 - FT.Cut()))) end
function C.OutAt(paid) return Round(paid * (1 - C.STOP) / (0.99 * (1 - FT.Cut()))) end
-- the plan in words, one line: "Buy 40 at 12s · sell at 17s 20c or more, get out at 6s 40c · by Sunday"
function C.PlanText(p)
    if not p then return nil end
    return string.format(L["Buy %s at %s  ·  sell at %s or more, get out at %s  ·  by %s"], FT.Num(p.n), FT.Money(Round(p.unit), "short"), FT.Money(p.sell, "short"), FT.Money(p.out, "short"), C.By(p.last))
end
-- the same, for a narrow place: "Buy 14, sell at 2g 39s, by Jan 3"
function C.PlanShort(p, out)
    if out then return string.format(L["Buy %s, sell at %s or out at %s, by %s"], FT.Num(p.n), FT.Money(p.sell, "short"), FT.Money(p.out, "short"), C.By(p.last)) end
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
        string.format(L["If it drops to %s, get out: you'd lose about %s."], FT.Money(p.out, "short"), FT.Money(math.floor(p.lose or 0), "short")),
        string.format(L["Last day: %s. Sell what's left at the going price."], C.By(p.last)),
    }
end

-- what to do now with something bought on a plan. lot: { unit (paid), t, small (bought under the small rules), ev }; now: its
-- price -> "profit" | "top" | "down" | "time" | "stop" | nil (keep it), what it makes each after the cut (a share)
function C.Exit(id, lot, now)
    if not (lot and now and now > 0 and lot.unit and lot.unit > 0) then return nil end
    now = C.Real(id, now)
    local net = now * 0.99 * (1 - FT.Cut()) / lot.unit - 1
    local f = C.Fresh() and C.Ahead(id, now) or nil
    if net >= (lot.profit or C.BIG.profit) then return "profit", net end
    if net <= -C.STOP then return "stop", net end
    if time() >= (lot.last or lot.t + C.DAYS * 86400) then return "time", net end
    if f and f < 0 and net > -0.05 then return "top", net end
    if f and f < -0.12 then return "down", net end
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
    local n = math.floor(math.min(perDay * C.CRAFT_DAY / C.Crowd() / qty, math.min(R.craft * gold, budget or gold) / cost))
    local cd = (FT.Craft and FT.Craft.CooldownDays and FT.Craft.CooldownDays(r)) or (type(r.name) == "string" and r.name:find("^Transmute") and 1)
    if cd then n = math.min(n, 1) end
    n = math.min(n, C.CRAFTS_MOST) -- (Update 187: "Make 568" is half an hour at the fire for 3g)
    local profit = cost * (math.exp(score) - 1)
    -- top: what its materials may cost before it stops paying; over: how far over today's price each may go
    local over = math.exp(score - C.CRAFT)
    return { n = math.max(n, 0), cost = cost, top = math.floor(e.cost * 1.03 * over), over = math.min(1.1, math.max(1.01, 1.03 * over)), sell = sell, profit = profit, expected = profit * math.max(n, 0), score = score, gone = gone, listed = listed }
end

-- the crafts worth making on this character now: what your characters know, that pays, the
-- most gold first: { id, c (Craft.ProfitCrafts' row), k (C.Craft's) }. nil: still being worked out (fn is called then)
function C.Crafts(fn, budget)
    local Craft = FT.Craft
    local list = Craft and Craft.ProfitCrafts and Craft.ProfitCrafts(fn)
    if not list then return nil end
    local out = {}
    for _, c in ipairs(list) do
        local k = c.known and c.call and c.mode == "sell" and C.Craft(c.recipe, nil, c.perDay, budget)
        if k and k.n >= 1 and k.expected >= C.CRAFT_LEAST and not (Craft.TimerOf and Craft.TimerOf(c.id)) then out[#out + 1] = { id = c.id, c = c, k = k } end
    end
    table.sort(out, function(a, b) if a.k.expected ~= b.k.expected then return a.k.expected > b.k.expected end return a.id < b.id end)
    return out
end

-- the most to pay for a craft's materials, over today's price (1.1: a tenth): less where the craft pays less than that
function C.MatsOver(r, e)
    local k = r and C.On() and C.Craft(r, e) or nil
    return k and k.over or 1.1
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

---------------------------------------------------------------------------
-- And how they've done for you (the simulation's people: "show me the record split by buying and crafting, and mine as well as
-- everyone's"): what you sold these four weeks of what you bought on Wolf's calls, and of what you made
---------------------------------------------------------------------------
C.YOURS_MIN = 10000 -- 1g in or more: less says nothing
local yours, yoursAt
FT.On("FT_JOURNAL_CHANGED", function() yours = nil end)
-- kind: "buy" | "craft" -> { into, back, per100 } or nil
function C.Yours(kind)
    local J, SA = FT.Journal, FT.SellAlerts
    if not (J and J.Summary) then return nil end
    if not yours or time() - yoursAt > 600 then
        yours, yoursAt = { buy = { into = 0, back = 0 }, craft = { into = 0, back = 0 } }, time()
        local mine = SA and SA.Mine and SA.Mine() or {}
        local ok, _, rows = pcall(J.Summary, time() - 28 * 86400)
        for _, row in ipairs(ok and rows or {}) do
            local t = row.sold > 0 and row.cost > 0 and (row.soldMade * 2 > row.sold and yours.craft or mine[row.id or 0] and yours.buy)
            if t then t.into, t.back = t.into + row.cost + math.max(0, row.deposits), t.back + row.income end
        end
    end
    local t = yours[kind]
    if not t or t.into < C.YOURS_MIN then return nil end
    return { into = t.into, back = t.back, per100 = math.floor(100 * t.back / t.into + 0.5) }
end
function C.YoursText(kind)
    local y = C.Yours(kind)
    if not y then return nil end
    return string.format(kind == "craft" and L["Your own crafts: 100g in, %dg back."] or L["Your own buys on Wolf's calls: 100g in, %dg back."], y.per100)
end
