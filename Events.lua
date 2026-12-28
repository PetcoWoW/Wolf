-- Wolf: the event engine (Update 151; this file was a spare). Jay's I1 on the engine: "buy before an event, sell into it".
-- Wolf's replays and the Dec 2 lock-in on Jay's house (the Connections doc) found one thing that moves prices ahead of
-- time: a known event. So every pick here belongs to an event on Forever's calendar. News, momentum, chains and
-- crafters' margins showed no edge: they stay reasons on other pages, never picks here.
-- (Update 153, Jay: "if it picks for that reason, it should check the price history ... it needs to know why it can't
-- go back up" and "telling people an exact date can be bad") The Dec 17 study, all 12 US houses:
--   - an event's items must have moved at its last run: the robot's event record (tools/feed/events.mjs) keeps what
--     rose 20%+ in an event's first two days (3x its own swing). The Darkmoon Faire (Dec 7): 15 of its 17 turn-ins;
--     Winter Veil (Dec 15): Small Egg, none of its cloth or leather. What didn't move isn't picked.
--   - battleground weeks: none. A Call to Arms runs every week, back to back - there's no week to buy ahead of, and
--     the kit's moves lined up with the raids' opening, not the battleground (Greater Fire Protection Potion was a
--     battleground pick on that list alone).
--   - when to sell, measured: the Faire's turn-ins peaked the day it opened (+45%) and the day after, then fell back;
--     Winter Veil's rose 3 days before it opened and were gone 2 days after. So a pick carries a window - the days
--     around its event when it has sold high before - and a lane (sell within a week, or hold 1-3 weeks), never a
--     date to hit. Wolf watches the window for what you hold or watch (the pop-ups, Extra/UI20.lua).
--   - an item well off a recent peak, its sales gone too (the robot's list): Wolf finds why - the event it rose for
--     (comes back: the pick stands), a story that week, or its whole group peaking together (a one-off: SKIP, with
--     why), or nothing (SKIP: Wolf doesn't buy a fall it can't explain).
--   Coming up: the next battleground week (no picks, and why), the next Faire, the holiday on or next, and raid night
--   (every Tuesday's reset). Picks, each tagged:
--     BUY  - its event is ahead, it moved last time, and the price isn't up yet
--     HOLD - you hold it: keep it for its window
--     SELL - its window is open: sell into it
--     SKIP - already up 25%+ on its usual, its market is falling, or it fell off a peak for a reason that won't repeat
-- No price targets, no dates: a window and a lane.
local _, FT = ...
local L = FT.L

local E = {}
FT.EventPicks = E

local DAY = 86400
local AHEAD = 28          -- days before an event its picks show
local BUY_LAST = 14       -- (Update 187) ...and the last day to buy for it, before its window: bought 2 to 4 weeks ahead, the first
                          -- raids' goods made 28% on average (sold as they opened); bought in the last 10 days, nothing
local PER_EVENT = 12      -- picks an event, the busiest
local INPUTS = 5          -- of them at most this many inputs (what goes into the event's items)
local MIN_PER_DAY = 10    -- sells at least this many a day
local SPIKED = 1.25       -- already this far over its usual: SKIP
local UNDER = 0.90        -- this far under its usual: said on the row
local SHORT_DAYS = 7      -- a window opening within a week: the short-term lane (else: hold 1-3 weeks)
-- (153) the sell window around an event's start, in days, from the study: the Faire peaked the day it opened and the
-- day after; Winter Veil's items rose 3 days before it opened and were gone 2 days after (the other holidays: Veil's
-- until their own first run is measured)
local WINDOW = { faire = { 0, 1 }, holiday = { -3, 0 } }
local GROUP_PEAK = 5     -- a fall's group: this many of its items peaked within a day of it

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

---------------------------------------------------------------------------
-- (153) The event record and the falls: the robot's (FT.FEED.ev, tools/feed/events.mjs). Days here are UTC days
-- since 1970, the robot's (not FT.Day's).
---------------------------------------------------------------------------
local function UDay(t) return math.floor((t or time()) / DAY) end
E.UDay = UDay
local recSrc, lift, falls, causes, fallDays = false, {}, nil, {}, nil
local function Record()
    local ev = FT.FEED and FT.FEED.ev
    if ev ~= recSrc then
        recSrc, lift, falls, causes, fallDays = ev, {}, nil, {}, nil
        if type(ev) == "table" and type(ev.lift) == "table" then
            for kind, r in pairs(ev.lift) do
                if type(r) == "table" and type(r.up) == "string" then
                    local up = {}
                    for id, pct in r.up:gmatch("(%d+):(%d+)") do up[tonumber(id)] = tonumber(pct) end
                    lift[kind] = { t = tonumber(r.t), hours = tonumber(r.hours), up = up }
                end
            end
        end
    end
    return lift
end
-- an event kind's record: { t (when it ran), up = { item = % it rose } }, or nil: not measured yet
function E.Lift(kind) return Record()[kind] end
local function Falls()
    Record()
    if falls == nil then
        falls = {}
        local ev = recSrc
        if type(ev) == "table" and type(ev.peak) == "string" then
            for id, d, f, sl in ev.peak:gmatch("(%d+)=(%w+),(%w+),(%w+);") do
                falls[tonumber(id)] = { day = tonumber(d, 36), fell = tonumber(f, 36) / 1000, sales = tonumber(sl, 36) / 1000 }
            end
        end
    end
    return falls
end

-- a story's groups and items touch this item?
local function Touches(e, id, g)
    for _, x in ipairs(type(e.items) == "table" and e.items or {}) do if tonumber(x) == id then return true end end
    if not g then return false end
    local groups = (type(e.groups) == "table" and #e.groups > 0) and e.groups or (FT.Invest and FT.Invest.GroupsOf and FT.Invest.GroupsOf(e))
    for _, x in ipairs(groups or {}) do if tonumber(x) == g then return true end end
    return false
end

-- why an item fell off a recent peak: "event" (the event it rose for: it comes back), "news" (a story around then),
-- "group" (its whole group peaked together: a rush that's over), "unknown"; nil when it hasn't fallen. Then the
-- detail (the event's kind, the story, the group) and the fall { day, fell (now / peak), sales (now / at the peak) }
function E.Cause(id)
    local f = Falls()[id]
    if not f then return nil end
    local c = causes[id]
    if c then return c[1], c[2], f end
    local cause, what = "unknown", nil
    for kind, r in pairs(Record()) do
        if r.up[id] and r.t then
            local s = UDay(r.t)
            -- (from 3 days before it to its last day: a Faire turn-in that peaked on the Faire's 4th day is the Faire's)
            local last = s + math.max(2, math.ceil(((r.hours or 168) * 3600) / DAY) - 1)
            if f.day >= s - 3 and f.day <= last then cause, what = "event", kind end
        end
    end
    local Eng = FT.Engine
    local g = Eng and Eng.Group and Eng.Group(id)
    if cause == "unknown" and FT.Intel and FT.Intel.Entries then
        for _, e in ipairs(FT.Intel.Entries()) do
            local at = tonumber(e.at)
            local d = at and UDay(at)
            if d and d >= f.day - 2 and d <= f.day + 1 and e.lean ~= "up" and Touches(e, id, g) then cause, what = "news", e break end
        end
    end
    if cause == "unknown" and g then
        -- (the 153 audit) each fall's group worked out once for the whole list, not once per item asked about
        if not fallDays then
            fallDays = {}
            for oid, of in pairs(Falls()) do
                local og = Eng.Group(oid)
                if og then local list = fallDays[og] or {}; fallDays[og] = list; list[#list + 1] = of.day end
            end
        end
        local n = 0
        for _, d in ipairs(fallDays[g] or {}) do if math.abs(d - f.day) <= 1 then n = n + 1 end end
        if n >= GROUP_PEAK then cause, what = "group", g end -- (n counts this item too)
    end
    causes[id] = { cause, what }
    return cause, what, f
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

local function EventName(ev)
    if ev.kind == "bg" then return L[(ev.name:match(": (.+)$") or ev.name)] or ev.name end
    if ev.kind == "faire" then return L["Darkmoon Faire"] end
    local nm = ev.name:gsub("^Feast of ", "")
    return L[nm] or nm
end
E.EventName = EventName

-- the row's short why, and the card's longer one (with what it did at the event's last run)
local function Why(p, ev)
    local x, short, long = p.x, nil, nil
    local name = function(id) return FT.Name(id) or ("item " .. id) end
    local en = EventName(ev)
    if x.role == "input" and x.of then
        short = PerText(x.qty, name(x.of))
        long = string.format(L["%s, %d%% of its cost."], short, math.floor(x.share * 100 + 0.5))
        if ev.kind == "faire" then long = long .. " " .. string.format(L["%s is a Darkmoon Faire turn-in."], name(x.of)) end
    elseif ev.kind == "faire" then
        short = L["a turn-in"]
        long = L["A Darkmoon Faire turn-in: players buy them before the trip, for tickets."]
    else
        local why = FT.Season and FT.Season.Why(ev.kind, x.id)
        short = why or L["holiday demand"]
        long = why and (why:sub(1, 1):upper() .. why:sub(2) .. ".") or L["Holiday demand."]
    end
    if p.lift then
        short = short .. string.format(L[", +%d%% last time"], p.lift)
        long = long .. " " .. string.format(L["At the last %s it rose %d%% in its first two days."], en, p.lift)
    end
    if p.now and p.usual and p.now <= p.usual * UNDER and p.tag == "BUY" then
        short = short .. string.format(L[", and %d%% under its week"], math.floor((1 - p.now / p.usual) * 100 + 0.5))
    end
    return short, long
end

-- the sell window around an event's start (UTC days), from the study
local function Window(ev)
    local w = WINDOW[ev.kind] or WINDOW.holiday
    local s = UDay(ev.t)
    return s + w[1], s + w[2]
end
E.Window = Window
-- the lane ("short": the window opens within a week or is open; "hold": 1-3 weeks) and the row's words
local function Lane(ws, today)
    if today >= ws then return "short", L["sell now"] end
    if ws - today <= SHORT_DAYS then return "short", L["sell in 1-7 days"] end
    return "hold", L["sell in 1-3 weeks"]
end
-- when in its window it sold high before, in words
local function How(ev)
    if ev.kind == "faire" then return L["the day it opens or the day after"] end
    return L["in the 3 days before it opens"]
end

local function FellText(p)
    local f = p.fall
    local pct = math.floor((1 - f.fell) * 100 + 0.5)
    local peak = Md(f.day * DAY + 43200)
    if p.cause == "news" then
        local title = p.causeX and (p.causeX.title or p.causeX.text) or ""
        if #title > 70 then title = title:sub(1, 67) .. "..." end
        return string.format(L["It fell %d%% from its peak after a story that week: \"%s\". A change like that doesn't undo itself: no buy."], pct, title)
    elseif p.cause == "group" then
        return string.format(L["Its whole group peaked together on %s and fell back %d%%: a rush that's over, not a dip. No buy."], peak, pct)
    end
    return string.format(L["It fell %d%% from a peak on %s, with its sales down %d%%, and Wolf can't find why. Wolf doesn't buy a fall it can't explain."],
        pct, peak, math.floor((1 - f.sales) * 100 + 0.5))
end

local function Call(p, ev)
    local en = EventName(ev)
    if p.tag == "SKIP" then
        if p.skip == "fell" then return FellText(p) end
        if p.skip == "late" then return L["Too late to buy for it. What pays is buying 2 to 4 weeks ahead."] end
        if p.skip == "falling" then return L["Its market is falling. No buys until it settles."] end
        return string.format(L["Up %d%% on its usual already. Wolf doesn't buy into a rise that's already happened."], math.floor((p.now / p.usual - 1) * 100 + 0.5))
    end
    if p.tag == "SELL" then
        return string.format(L["Its sell window is open: sell now. Last time the rise was gone %s."],
            ev.kind == "faire" and L["after the Faire's second day"] or L["two days after it opened"])
    end
    if p.tag == "HOLD" then
        return string.format(L["You hold %s. Keep them for %s and sell %s: that's when it sold high last time."], FT.Num(p.held), en, How(ev))
    end
    return string.format(L["Buy now for %s. Sell %s: that's when it sold high last time."],
        ev.kind == "faire" and L["the Darkmoon Faire"] or en, How(ev))
end

-- the track record: what the event did at its last run, for the items Wolf follows for it
function E.Record(p)
    local r = E.Lift(p.ev.kind)
    if not r then return "" end
    local n, up = 0, 0
    for _, x in ipairs(ItemsOf(p.ev.kind)) do
        if x.role == "item" then n = n + 1; if r.up[x.id] then up = up + 1 end end
    end
    return string.format(L["At the last %s, %d of the %d items Wolf follows for it rose 20%%+ in its first two days, then fell back. Wolf picks only those."],
        EventName(p.ev), up, n)
end

local memo, memoAt
local function Stamp()
    local rt = FT.Feed and FT.Feed.ReadT and FT.Feed.ReadT() or 0
    return tostring(rt) .. ":" .. math.floor(time() / 900)
end

-- every pick: { id, tag, ev, card key, x (its item or input), now, usual, perDay, held, lane, sellText, lift, and
-- for a fall: cause, causeX, fall }, in the order shown (the short-term lane first; BUY, HOLD, SELL, SKIP; the
-- soonest event first; the busiest first); and the cards with their counts
function E.Picks(now)
    local s = Stamp()
    if memo and memoAt == s and not now then return memo.picks, memo.cards end
    local stampNow = now
    now = now or time()
    local today = UDay(now)
    local cards = E.Coming(now)
    local picks, taken = {}, {}
    -- the events still to come first (their buys), then the ones on: an item is picked once
    local work = {}
    for _, card in ipairs(cards) do if not card.on then work[#work + 1] = card end end
    for _, card in ipairs(cards) do if card.on then work[#work + 1] = card end end
    for _, card in ipairs(work) do
        card.n = 0
        local ev = card.ev
        local rec = ev and E.Lift(ev.kind)
        local ws, we
        if ev then ws, we = Window(ev) end
        if not ev then
            card.foot = L["consumables: see Raiders"]
        elseif ev.kind == "bg" then
            card.foot, card.none = L["runs every week: no picks"], "bg"
        elseif not rec then
            card.foot, card.none = L["no picks until Wolf has measured one"], "new"
        elseif today > we then
            card.foot, card.none = L["its rush is over"], "over"
        else
            -- the event's own items and the inputs that go into them that moved at its last run, the busiest of each
            local items, inputs = {}, {}
            for _, x in ipairs(ItemsOf(ev.kind)) do
                local price = not taken[x.id] and rec.up[x.id] and FT.Price(x.id)
                local per = price and PerDay(x.id) or 0
                if price and price > 0 and per >= MIN_PER_DAY then
                    -- an item: the gold that trades in it a day; an input: how much of its market the event's item is
                    -- (the item's sales x what one takes, over the input's own sales)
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
                local p = { id = id, ev = ev, card = card.key, now = c.now, usual = usual, perDay = c.perDay, held = held,
                    role = c.x.role, x = c.x, lift = rec.up[id] }
                -- (the 153 audit) a fall for a reason that won't repeat comes before HOLD: what you hold gets told
                -- (the pop-up's "call changed"), not kept for an event that won't lift it
                local cause, what, fall = E.Cause(id)
                if today >= ws then
                    p.tag = "SELL"
                elseif cause and cause ~= "event" then
                    p.tag, p.skip, p.cause, p.causeX, p.fall = "SKIP", "fell", cause, what, fall
                elseif held > 0 then
                    p.tag = "HOLD"
                elseif usual and c.now >= usual * SPIKED then
                    p.tag, p.skip = "SKIP", "up"
                elseif ws - today < BUY_LAST then
                    p.tag, p.skip = "SKIP", "late"
                else
                    local call = FT.Engine and FT.Engine.Call and FT.Engine.Call(id)
                    local tag = FT.Invest and FT.Invest.Tag and FT.Invest.Tag(call)
                    if tag == "FALLING" or tag == "HELD" then p.tag, p.skip = "SKIP", "falling" else p.tag = "BUY" end
                end
                p.lane, p.sellText = Lane(ws, today)
                if p.tag == "SKIP" then p.sellText = L["don't buy"] end
                p.ws, p.we = ws, we
                picks[#picks + 1] = p
                card.n = card.n + 1
            end
            local n1 = card.n == 1
            if today >= ws then card.foot = string.format(L["%d to sell now"], card.n)
            elseif ev.kind == "faire" then card.foot = string.format(n1 and L["%d pick · sell the day it opens"] or L["%d picks · sell the day it opens"], card.n)
            else card.foot = string.format(n1 and L["%d pick · sell the days before it opens"] or L["%d picks · sell the days before it opens"], card.n) end
        end
    end
    local rank = { BUY = 1, HOLD = 2, SELL = 3, SKIP = 4 }
    local laneRank = { short = 1, hold = 2 }
    local order = {}
    for i, c in ipairs(cards) do order[c.key] = i end
    table.sort(picks, function(a, b)
        if a.lane ~= b.lane then return laneRank[a.lane] < laneRank[b.lane] end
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
function E.Text(p)
    local short, long = Why(p, p.ev)
    if p.tag == "SKIP" and p.skip == "fell" then
        short = p.cause == "news" and L["fell after a story: no buy"] or (p.cause == "group" and L["its group's rush is over"] or L["fell off its peak: no buy"])
    end
    return short, long, Call(p, p.ev)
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
