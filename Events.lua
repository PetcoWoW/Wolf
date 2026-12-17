-- Wolf: the event engine (Update 151; this file was a spare). Jay's I1 on the engine: "buy before an event, sell into it".
-- Wolf's replays and the Dec 2 lock-in on Jay's house (the Connections doc) found one thing that moves prices ahead of
-- time: a known event. Items an event pulls on rose 25%+ in the week before it 40% of the time (any item: 19%), and
-- most gave it back the week after. So every pick here belongs to an event on Forever's calendar and carries a
-- sell-by: the day the event ends (a battleground week), or the day it opens (the Faire: turn-ins are bought before
-- the trip). News, momentum, chains and crafters' margins showed no edge: they stay reasons on other pages, never
-- picks here.
--   Coming up: the next battleground week, the next Faire, the holiday on or next, and raid night (every Tuesday's
--   reset). Picks: each event's items (its list in Wolf's data) and their inputs (what goes into them), the busiest
--   first, each tagged:
--     BUY  - the event opens within three weeks and the price isn't up yet
--     HOLD - you hold it: keep it for the event
--     SELL - the event is on: sell into it
--     SKIP - already up 25%+ on its usual, or its market is falling
-- No price targets: the sell-by is a day, never a number.
local _, FT = ...
local L = FT.L

local E = {}
FT.EventPicks = E

local DAY = 86400
local AHEAD = 21          -- days before an event its picks show
local PER_EVENT = 12      -- picks an event, the busiest
local INPUTS = 5          -- of them at most this many inputs (what goes into the event's items)
local MIN_PER_DAY = 10    -- sells at least this many a day
local SPIKED = 1.25       -- already this far over its usual: SKIP
local UNDER = 0.90        -- this far under its usual: said on the row
E.RECORD = "In Wolf's tests, event picks rose 25%+ in the week before their event 40% of the time (any item: 19%). Most gave it back the week after."

local function Md(t) return date("%b ", t) .. tonumber(date("%d", t)) end
E.Md = Md
-- "Dec 22–29", or "Dec 29 – Jan 4" across a month
local function Span(a, b)
    if date("%m", a) == date("%m", b) then return Md(a) .. "–" .. tonumber(date("%d", b)) end
    return Md(a) .. " – " .. Md(b)
end
E.Span = Span

---------------------------------------------------------------------------
-- The calendar: the cards
---------------------------------------------------------------------------
-- the next raid reset (US: Tuesday 15:00 UTC)
local function RaidNight(now)
    local t = now - (now % DAY) + 15 * 3600
    for _ = 1, 8 do
        if t > now and tonumber(date("!%w", t)) == 2 then return t end
        t = t + DAY
    end
    return nil
end
E.RaidNight = RaidNight

-- { bg, faire, holiday, raid } as cards: { kind, t, ends, title, sub, key }, soonest first; nil parts left out
function E.Coming(now)
    now = now or time()
    local evs = FT.Ahead and FT.Ahead.Events and FT.Ahead.Events(AHEAD, now) or {}
    local bg, faire, holiday
    for _, ev in ipairs(evs) do
        -- (a battleground week runs every week: the next one to open is the one to buy for)
        if ev.kind == "bg" and not bg and ev.t > now then bg = ev
        elseif ev.kind == "faire" and not faire then faire = ev
        elseif ev.kind ~= "bg" and ev.kind ~= "faire" and ev.kind ~= "raid" and FT.Season and FT.Season.Items(ev.kind) and not holiday then holiday = ev end
    end
    local out = {}
    local function Card(ev, title, sub)
        out[#out + 1] = { kind = ev.kind, t = ev.t, ends = ev.ends, title = title, sub = sub, ev = ev,
            key = ev.kind .. ":" .. ev.t, on = ev.t <= now }
    end
    if bg then
        local where = (bg.name:match(": (.+)$") or bg.name)
        Card(bg, L[where] or where, L["Call to Arms"] .. " · " .. Span(bg.t, bg.ends - 1))
    end
    if faire then
        local where = faire.where and (L[faire.where] or faire.where)
        local when = faire.t <= now and string.format(L["on until %s"], Md(faire.ends - 1)) or string.format(L["opens %s"], Md(faire.t))
        Card(faire, L["Darkmoon Faire"], (where and (where .. " · ") or "") .. when)
    end
    if holiday then
        local nm = holiday.name:gsub("^Feast of ", "")
        Card(holiday, L[nm] or nm, holiday.t <= now and string.format(L["now until %s"], Md(holiday.ends - 1)) or string.format(L["opens %s"], Md(holiday.t)))
    end
    local rn = RaidNight(now)
    if rn then
        out[#out + 1] = { kind = "raid", t = rn, ends = rn + DAY, title = L["Raid night"], key = "raid",
            sub = date("%a, ", rn) .. Md(rn) .. " · " .. L["every week"] }
    end
    table.sort(out, function(a, b)
        if a.kind == "raid" or b.kind == "raid" then return b.kind == "raid" and a.kind ~= "raid" end
        return a.t < b.t
    end)
    return out
end

---------------------------------------------------------------------------
-- The picks
---------------------------------------------------------------------------
local function PerDay(id)
    local r = FT.Feed and FT.Feed.Rate and FT.Feed.Rate(id)
    if r and r.perDay then return r.perDay end
    r = FT.Sales and FT.Sales.Rate and FT.Sales.Rate(id)
    return r and r.perDay or 0
end
local function Usual(id)
    local r = FT.Feed and FT.Feed.Read and FT.Feed.Read(id)
    if r and r.usual and r.usual > 0 then return r.usual end
    local s = FT.An and FT.An.Stats and FT.An.Stats(id)
    return s and (s.fair or s.avg) or nil
end
local function Held(id)
    local h = FT.Port and FT.Port.Holdings and FT.Port.Holdings()[id]
    return h and h.total or 0
end
local function Vendor(id) return FT.VENDOR_REAGENTS and FT.VENDOR_REAGENTS[id] end

local PVP_NOTE
local function PvPNote(id)
    if not PVP_NOTE then
        PVP_NOTE = {}
        for _, x in ipairs(FT.SRC_PVP or {}) do PVP_NOTE[x[1]] = { who = x[2], what = x[4] } end
    end
    return PVP_NOTE[id]
end

-- an event's items, with their inputs: { id, role = "item" / "input", of = the item an input goes into, qty, share }
local function ItemsOf(kind)
    local base
    if kind == "bg" then base = FT.SRC_LIST_PVP
    elseif kind == "faire" then base = FT.SRC_LIST_FAIRE
    else base = FT.Season and FT.Season.Items(kind) end
    local out, seen = {}, {}
    for _, id in ipairs(base or {}) do
        if not seen[id] then seen[id] = true; out[#out + 1] = { id = id, role = "item" } end
    end
    -- inputs: what one of each item takes, the biggest part of its cost kept
    local inputs = {}
    for _, x in ipairs(out) do
        local r = FT.Craft and FT.Craft.RecipeFor and FT.Craft.RecipeFor(x.id)
        if r and r.reagents then
            local total, parts = 0, {}
            for _, rg in ipairs(r.reagents) do
                local p = rg.itemID and (Vendor(rg.itemID) and 0 or FT.Price(rg.itemID))
                if p then total = total + p * (rg.qty or 1); parts[#parts + 1] = { rg.itemID, rg.qty or 1, p * (rg.qty or 1) } end
            end
            for _, pt in ipairs(parts) do
                local id = pt[1]
                if not Vendor(id) and total > 0 then
                    local share = pt[3] / total
                    local was = inputs[id]
                    if share >= 0.15 and (not was or share > was.share) then
                        inputs[id] = { id = id, role = "input", of = x.id, qty = pt[2] / math.max(r.outputQty or 1, 1), share = share }
                    end
                end
            end
        end
    end
    if kind == "bg" then
        for _, id in ipairs(FT.SRC_LIST_PVPMATS or {}) do
            if not inputs[id] and not seen[id] and not Vendor(id) then inputs[id] = { id = id, role = "input" } end
        end
    end
    local ids = {}
    for id in pairs(inputs) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do if not seen[id] then seen[id] = true; out[#out + 1] = inputs[id] end end
    return out
end
E.ItemsOf = ItemsOf

-- "3 per Swiftness Potion", "1 per 3 Green Fireworks" (a recipe that makes several)
local function PerText(q, name)
    if q and q > 0 and q < 1 then return string.format(L["1 per %d %s"], math.floor(1 / q + 0.5), name) end
    return string.format(L["%s per %s"], FT.Num(math.floor((q or 1) + 0.5)), name)
end

-- the row's short why, and the card's longer one
local function Why(x, ev, now, usual)
    local short, long
    local name = function(id) return FT.Name(id) or ("item " .. id) end
    if x.role == "input" and x.of then
        short = PerText(x.qty, name(x.of))
        long = string.format(L["%s, %d%% of its cost."], short, math.floor(x.share * 100 + 0.5))
        local pv = ev.kind == "bg" and PvPNote(x.of)
        if pv then long = long .. " " .. string.format(L["%s is on Wolf's PvP list: %s."], name(x.of), L[pv.what] or pv.what) end
        if ev.kind == "faire" then long = long .. " " .. string.format(L["%s is a Darkmoon Faire turn-in."], name(x.of)) end
    elseif x.role == "input" then
        short = L["goes into the PvP kit"]
        long = L["A material of the PvP potions and bombs on Wolf's PvP list."]
    elseif ev.kind == "bg" then
        short = L["on Wolf's PvP list"]
        local pv = PvPNote(x.id)
        long = pv and string.format(L["On Wolf's PvP list (%s): %s."], L[pv.who] or pv.who, L[pv.what] or pv.what) or L["On Wolf's PvP list."]
    elseif ev.kind == "faire" then
        short = L["a turn-in"]
        long = L["A Darkmoon Faire turn-in: players buy them before the trip, for tickets."]
    else
        local why = FT.Season and FT.Season.Why(ev.kind, x.id)
        short = why or L["holiday demand"]
        long = why and (why:sub(1, 1):upper() .. why:sub(2) .. ".") or L["Holiday demand."]
    end
    if now and usual and now <= usual * UNDER and x.role == "item" and ev.kind == "faire" then
        short = short .. string.format(L[", and %d%% under its week"], math.floor((1 - now / usual) * 100 + 0.5))
    end
    return short, long
end

local function EventName(ev)
    if ev.kind == "bg" then return L[(ev.name:match(": (.+)$") or ev.name)] or ev.name end
    if ev.kind == "faire" then return L["Darkmoon Faire"] end
    local nm = ev.name:gsub("^Feast of ", "")
    return L[nm] or nm
end
E.EventName = EventName

local function SellBy(ev, now)
    if ev.t <= now then return ev.ends - 1, L["sell now"] end
    if ev.kind == "faire" then return ev.t, string.format(L["sell by %s"], Md(ev.t)) end
    return ev.ends - 1, string.format(L["sell by %s"], Md(ev.ends - 1))
end

local function Call(p, ev, now)
    local en = EventName(ev)
    if p.tag == "SKIP" then
        if p.skip == "falling" then return L["Its market is falling. No buys until it settles."] end
        return string.format(L["Up %d%% on its usual already. Wolf doesn't buy into a rise that's already happened."], math.floor((p.now / p.usual - 1) * 100 + 0.5))
    end
    if p.tag == "SELL" then
        return string.format(L["%s is on now. Sell while it lasts: event prices fall back once it's over."], en)
    end
    if p.tag == "HOLD" then
        return string.format(L["You hold %s. Keep them for %s and %s."], FT.Num(p.held), en, p.sellText)
    end
    local whenText = ev.kind == "bg" and (L["Call to Arms"] .. ", " .. Span(ev.t, ev.ends - 1))
        or ((ev.where and (L[ev.where] or ev.where) .. ", " or "") .. string.format(L["opens %s"], Md(ev.t)))
    if ev.kind == "faire" then
        return string.format(L["Buy now for the %s (%s). Sell the week it opens: turn-in prices fall back once it's over."], en, whenText)
    end
    return string.format(L["Buy now for %s (%s). %s, while it's on: event prices fall back once it's over."], en, whenText,
        (p.sellText:gsub("^%l", string.upper)))
end

local memo, memoAt
local function Stamp()
    local rt = FT.Feed and FT.Feed.ReadT and FT.Feed.ReadT() or 0
    return tostring(rt) .. ":" .. math.floor(time() / 900)
end

-- every pick: { id, tag, ev, card key, x (its item or input), now, usual, perDay, held, sellBy, sellText, spark }, in the
-- order shown (BUY, HOLD, SELL, SKIP; the soonest event first; the busiest first); and the cards with their counts
function E.Picks(now)
    local s = Stamp()
    if memo and memoAt == s and not now then return memo.picks, memo.cards end
    local stampNow = now
    now = now or time()
    local cards = E.Coming(now)
    local picks, taken = {}, {}
    -- the events still to come first (their buys), then the ones on: an item is picked once
    local work = {}
    for _, card in ipairs(cards) do if not card.on then work[#work + 1] = card end end
    for _, card in ipairs(cards) do if card.on then work[#work + 1] = card end end
    for _, card in ipairs(work) do
        card.n = 0
        if card.ev then
            local ev = card.ev
            -- the event's own items and the inputs that go into them, the busiest of each (a holiday: its own items)
            local items, inputs = {}, {}
            for _, x in ipairs(ItemsOf(ev.kind)) do
                local price = not taken[x.id] and FT.Price(x.id)
                local per = price and PerDay(x.id) or 0
                if price and price > 0 and per >= MIN_PER_DAY and (x.role == "item" or ev.kind == "bg" or ev.kind == "faire") then
                    -- an item: the gold that trades in it a day; an input: how much of its market the event's item is
                    -- (the item's sales x what one takes, over the input's own sales) - an event moves an input it's a
                    -- big part of, not one a raid or the leveling routes buy far more of
                    local weight = price * per
                    if x.role == "input" then weight = x.of and (PerDay(x.of) * (x.qty or 1) / per) or 0 end
                    local into = x.role == "item" and items or inputs
                    into[#into + 1] = { x = x, now = price, perDay = per, gold = weight }
                end
            end
            local function Busiest(a, b) if a.gold ~= b.gold then return a.gold > b.gold end return a.x.id < b.x.id end
            table.sort(items, Busiest)
            table.sort(inputs, Busiest)
            local cand = {}
            for k = 1, math.min(#items, PER_EVENT - math.min(#inputs, INPUTS)) do cand[#cand + 1] = items[k] end
            for k = 1, math.min(#inputs, PER_EVENT - #cand) do cand[#cand + 1] = inputs[k] end
            for k = 1, #cand do
                local c = cand[k]
                local id = c.x.id
                taken[id] = true
                local usual = Usual(id)
                local held = Held(id)
                local p = { id = id, ev = ev, card = card.key, now = c.now, usual = usual, perDay = c.perDay, held = held, role = c.x.role }
                if ev.t <= now then
                    p.tag = "SELL"
                elseif held > 0 then
                    p.tag = "HOLD"
                elseif usual and c.now >= usual * SPIKED then
                    p.tag, p.skip = "SKIP", "up"
                else
                    local call = FT.Engine and FT.Engine.Call and FT.Engine.Call(id)
                    local tag = FT.Invest and FT.Invest.Tag and FT.Invest.Tag(call)
                    if tag == "FALLING" or tag == "HELD" then p.tag, p.skip = "SKIP", "falling" else p.tag = "BUY" end
                end
                p.sellBy, p.sellText = SellBy(ev, now)
                if p.tag == "SKIP" then p.sellText = L["don't buy"] end
                p.x = c.x
                picks[#picks + 1] = p
                card.n = card.n + 1
            end
            if card.on then card.foot = string.format(L["%d to sell while it's on"], card.n)
            elseif card.kind == "faire" then card.foot = string.format(L["%d picks · sell the week it opens"], card.n)
            else card.foot = string.format(L["%d picks · sell by %s"], card.n, Md(card.ends - 1)) end
        else
            card.foot = L["consumables: see Raiders"]
        end
    end
    local rank = { BUY = 1, HOLD = 2, SELL = 3, SKIP = 4 }
    local order = {}
    for i, c in ipairs(cards) do order[c.key] = i end
    table.sort(picks, function(a, b)
        if rank[a.tag] ~= rank[b.tag] then return rank[a.tag] < rank[b.tag] end
        if order[a.card] ~= order[b.card] then return order[a.card] < order[b.card] end
        local ga, gb = a.now * a.perDay, b.now * b.perDay
        if ga ~= gb then return ga > gb end
        return a.id < b.id
    end)
    if not stampNow then memo, memoAt = { picks = picks, cards = cards }, s end
    return picks, cards
end

-- a pick's words, worked out when shown (item names come in late): short (the row), long (why), call
function E.Text(p, now)
    local short, long = Why(p.x, p.ev, p.now, p.usual)
    if p.tag == "HOLD" then short = string.format(L["you hold %s; "], FT.Num(p.held)) .. short end
    return short, long, Call(p, p.ev, now or time())
end

-- the last 14 days of an item's lows, oldest first (for the row's line and the card's chart)
function E.Spark(id, days)
    days = days or 14
    local today = FT.Day(time())
    local d = FT.Feed and FT.Feed.Daily and FT.Feed.Daily(id, today - days + 1)
    local out = {}
    for k = today - days + 1, today do
        local row = d and d[k]
        if row and row.low then out[#out + 1] = row.low end
    end
    local now = FT.Price(id)
    if now and #out > 0 then out[#out] = now elseif now then out[#out + 1] = now end
    return out
end

FT.On("FT_PRICES_CHANGED", function() memo = nil end)
FT.On("FT_READ_CHANGED", function() memo = nil end)
-- (what you hold makes a pick HOLD: bought or sold, the tags follow)
FT.On("FT_INVENTORY_CHANGED", function() memo = nil end)
