-- Wolf: clicks outside Wolf, and the parts that must match (Update 132; this file was a spare). Three of Midas's good
-- habits (Rebo's Midas):
--   Alt-click an item - in your bags, a chat link, the auction house - puts its price card in your chat box: what it
--     costs now, its usual, the week's low and how fast it sells. It's in the box for you to send (Enter), on the
--     channel you last spoke in: the one-click answer to a guildmate's "price check?". Nothing is ever sent for you.
--   Shift-click an item link in chat (while you aren't typing) opens its card in Wolf.
--   Wolf Data (beside Wolf, from the same download) from another version, or Wolf's Den's prices days old, or Wolf
--     updated while the game ran: FT.PartsCheck() says so when asked (no chat line: Jay wants none).
-- Settings > Interface turns the clicks on and off (FT.S.altCard, FT.S.shiftCard). (Update 138) Alt-click is off
-- unless you turn it on: a player found it filling his chat box.
local _, FT = ...
local L = FT.L

local function G(c) return FT.MoneyPlain(math.floor(c + 0.5)) end

-- the card's words: "[Thorium Bar] Wolf: 2g 10s now · usual 2g 60s · week's low 1g 95s · sells 140 a day"
function FT.PriceCardText(itemID)
    if not itemID then return nil end
    local s = FT.An and FT.An.Stats(itemID)
    local now = s and s.price
    local _, _, _, _, link = FT.Item(itemID)
    local name = link or FT.ItemText(itemID)
    if not now then return string.format(L["%s Wolf: no price yet"], name) end
    local bits = { string.format(L["%s now"], G(now)) }
    local r = FT.Feed and FT.Feed.Read and FT.Feed.Read(itemID)
    local usual = (r and r.usual) or (s and (s.fair or s.avg))
    if usual then bits[#bits + 1] = string.format(L["usual %s"], G(usual)) end
    local low
    for _, d in ipairs(FT.Hist and FT.Hist.Daily and FT.Hist.Daily(itemID, 7) or {}) do
        if d.l and d.l > 0 and (not low or d.l < low) then low = d.l end
    end
    if low then bits[#bits + 1] = string.format(L["week's low %s"], G(low)) end
    local rate = FT.Sales and FT.Sales.Rate and FT.Sales.Rate(itemID)
    if rate and rate.perDay and rate.perDay >= 1 then bits[#bits + 1] = string.format(L["sells %s a day"], FT.Num(math.floor(rate.perDay + 0.5))) end
    return name .. " " .. L["Wolf:"] .. " " .. table.concat(bits, " · ")
end

-- in the box you're typing in, or a new one on the channel you last spoke in
function FT.PostPriceCard(itemID)
    local text = FT.PriceCardText(itemID)
    if not text then return false end
    return FT.ToChat(text, L["Price card"]) -- (Update 170: never ChatFrame_OpenChat)
end

local function Typing() return ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() ~= nil end

if hooksecurefunc and HandleModifiedItemClick then
    hooksecurefunc("HandleModifiedItemClick", function(link)
        if not (FT.S and FT.S.altCard == true) then return end
        if not (IsAltKeyDown and IsAltKeyDown()) or (IsShiftKeyDown and IsShiftKeyDown()) or (IsControlKeyDown and IsControlKeyDown()) then return end
        if InCombatLockdown and InCombatLockdown() then return end
        local id = FT.ItemIDFromLink(link)
        if id and not (FT.Secret and FT.Secret(id)) then FT.PostPriceCard(id) end
    end)
end

local function OnLink(link)
    if not (FT.S and FT.S.shiftCard ~= false) then return end
    if not (IsShiftKeyDown and IsShiftKeyDown()) or Typing() then return end
    if InCombatLockdown and InCombatLockdown() then return end
    if type(link) ~= "string" or not link:find("^item:") then return end
    local id = tonumber(link:match("^item:(%d+)"))
    if id and FT.PeekItem then
        if not (FT.IsShown and FT.IsShown()) and FT.Show then FT.Show() end
        FT.PeekItem(id)
    end
end
if EventRegistry and EventRegistry.RegisterCallback then
    EventRegistry:RegisterCallback("SetItemRef", function(_, link) OnLink(link) end)
elseif hooksecurefunc and SetItemRef then
    hooksecurefunc("SetItemRef", function(link) OnLink(link) end)
end

---------------------------------------------------------------------------
-- The parts that must match
---------------------------------------------------------------------------
local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
local Loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
local function Mid(v) local m = tostring(v or ""):match("^v?%d+%.(%d+)") return m and tonumber(m) end

function FT.PartsCheck()
    local out = {}
    local mine = Mid(FT.VERSION)
    -- Wolf Data comes in Wolf's own download: another version means one of the two didn't update
    if Loaded and GetMeta and Loaded("WolfData") then
        local theirs = Mid(GetMeta("WolfData", "Version"))
        if mine and theirs and theirs ~= mine and theirs > 0 and mine > 108 and theirs > 108 then
            out[#out + 1] = string.format(L["Wolf Data is from Update %d and Wolf from Update %d: update them together (the companion or CurseForge does both), then restart the game once."], theirs, mine)
        end
    end
    -- Wolf's Den's prices (CurseForge's Wolf): days old means the Den isn't updating
    if FT.denPrices and FT.FEED and tonumber(FT.FEED.built) then
        local days = math.floor((time() - tonumber(FT.FEED.built)) / 86400)
        if days >= 3 then out[#out + 1] = string.format(L["Wolf's Den's prices are %d days old: update Wolf's Den in CurseForge (it comes every hour)."], days) end
    end
    -- the code says a newer Wolf than the file list the game read at launch: updated while the game ran
    local toc = GetMeta and GetMeta("WolfOfBootyBay", "Version")
    local tocMid = Mid(toc)
    if mine and tocMid and tocMid < mine then
        out[#out + 1] = string.format(L["Wolf was updated to Update %d while the game ran: restart the game once to load its new files (a /reload isn't enough)."], mine)
    end
    return out
end

-- (Jay, Dec 12: no chat lines) the check is kept for /wolf debug and Settings; nothing is said in chat

---------------------------------------------------------------------------
-- (Update 146) Sell alerts: a slim toast over your bags when something you hold is worth selling (Jay's pick P1a,
-- "like a pop up but subtle"). Silent, never in combat or a dungeon, raid or battleground (it waits until you're
-- out), one at a time, each item once a day. Hover: why and how many; click: the Sell list (at the auction house)
-- or the item's card; right-click: not today. Settings > Alerts > Sell alerts turns it off.
--   Market: you hold it, it trades 15%+ over its usual and sells at 0.8x its usual day or more (the robot's read).
--     The study (12 US houses, 28 days, both halves of the houses agreeing): such a spike's next 3 days averaged 16%
--     under it, and 7 in 10 were still 5%+ over the usual the next day - selling into it pays, and a day later still
--     does. A live price back under 105% of the usual ends it; a group piling up listings (Watching) holds it back.
--     Its raid or battleground week (Futures' SELL calls for holders) counts too.
--   Wolf's buys: what you bought at the auction house while Wolf's call said BUY is remembered (what, how many,
--     at what, and the usual then). Back at 95% of that usual, or 10%+ up on what you paid after the cut: bounced.
--     3 days on, still 10%+ under it, or its group falling: not bouncing (the study: of dips still that far down on
--     day 3, 3 in 4 hadn't got back to their usual by day 7).
-- Only what the market takes in about a day is suggested ("sell 13 of your 26"); worth 1g or more, never less.
-- (Update 153, Jay: "if Wolf identifies that they're holding something on that list, it should notify them ... and it
-- should also do that for their watch list") Invest's picks (Events.lua), for what you hold or watch:
--   you hold it and its sell window opens: WINDOW OPEN; its window's last day: WINDOW CLOSING
--   you hold or watch it and Wolf's call on it turns to Skip (it fell off a peak for a reason that won't repeat, its
--     market is falling): CALL CHANGED
--   you watch it (not hold it) and it's a Buy 10%+ under its usual: BUY WINDOW
-- (and the old engine's battleground-week sells are gone: the study found battleground weeks move nothing)
---------------------------------------------------------------------------
local SA = {}
FT.SellAlerts = SA
SA.SPIKE, SA.SALES, SA.OVER = 1.15, 0.8, 1.05
SA.BACK, SA.UP, SA.STUCK, SA.STUCK_DAYS = 0.95, 1.10, 0.90, 3
SA.MIN = 10000            -- 1g: what an alert must be worth
SA.PLAN_MIN = 1000        -- (Update 187) 10s: the least a buy on a plan is watched for (small bets)
SA.KEEP_DAYS = 14         -- a Wolf buy is remembered this long
SA.SHOW, SA.FADE = 12, 1  -- seconds shown, seconds to fade (Update 170, T1: 12)
local LIVE_AGE = 90 * 60

local function Today() return date("%Y-%m-%d") end
local function Store()
    if not FT.db then return nil end
    local s = FT.db.sellAlerts or {}
    FT.db.sellAlerts = s
    s.said, s.hide, s.buys, s.calls = s.said or {}, s.hide or {}, s.buys or {}, s.calls or {}
    return s
end
SA.Store = Store
local function On() return FT.S and FT.S.sellAlerts ~= false end
local function Held(id) return (FT.Port and FT.Port.Count(id)) or 0 end
local function PerDay(id)
    local r = FT.Sales and FT.Sales.Rate and FT.Sales.Rate(id)
    return r and r.perDay or nil
end
-- what the market takes in about a day, of what you hold
local function SellQty(id, held)
    local per = PerDay(id)
    if not per or per <= 0 then return held end
    return math.max(1, math.min(held, math.floor(per + 0.5)))
end
local function Money(c) return FT.Money(math.floor(c + 0.5), "short") end
-- a live price newer than the read: yours or another Wolf's, the last 90 minutes
local function Live(id)
    local now, t = FT.Price(id)
    local readT = FT.Feed and FT.Feed.ReadT and FT.Feed.ReadT() or 0
    if now and t and t > readT and time() - t <= LIVE_AGE then return now end
    return nil
end
local function Group(id)
    local E = FT.Engine
    return E and E.GroupState and E.GroupState(id) or nil
end
-- (Update 170, the call maths) what selling q at unit will likely lose in deposits before it sells (Sales.Expect's rule)
local function LostDeposits(id, unit, q)
    local Sa = FT.Sales
    if not (Sa and Sa.Deposit and Sa.LostDeposits) then return 0 end
    return Sa.Deposit(id, q) * Sa.LostDeposits(id, unit)
end

---------------------------------------------------------------------------
-- Wolf's buys: remembered when you buy while the call says BUY
---------------------------------------------------------------------------
function SA.Bought(id, qty, unit)
    local s = Store()
    if not (s and id and qty and qty > 0 and unit and unit > 0) then return end
    local E = FT.Engine
    local c = E and E.Call and E.Call(id)
    if not (c and c.verdict == "BUY") then return end
    -- (Update 187) bought for an event it's still 2 to 4 weeks to: the event says when to sell, not a week's plan
    local EP = FT.EventPicks
    local ok, picks = pcall(function() return EP and EP.Picks and EP.Picks() end)
    for _, p in ipairs(ok and type(picks) == "table" and picks or {}) do if p.id == id and p.tag == "BUY" then return end end
    local r = FT.Feed and FT.Feed.Read and FT.Feed.Read(id)
    local usual = r and r.usual
    if not usual and FT.An and FT.An.Stats then
        local st = FT.An.Stats(id)
        usual = st and (st.fair or st.avg)
    end
    if not usual or usual <= 0 then return end
    local list = s.buys[id] or {}
    s.buys[id] = list
    local b = { t = time(), q = qty, u = math.floor(unit), usual = math.floor(usual), tag = c.tag }
    -- (Update 187, Jay: "alerts should tie in with Wolf's calls") the plan it's bought on, kept with it: what to sell at,
    -- the last day, and which rules (small: under 200g of gold then)
    local C = FT.Calls
    if C and c.score then
        local R = C.Rules()
        b.last, b.sell, b.out = time() + C.DAYS * 86400, C.SellAt(unit, R), C.OutAt(unit)
        s.mine = s.mine or {}
        s.mine[id] = b.t -- (for your own record: C.Yours)
    end
    list[#list + 1] = b
end

-- the buys on record for an item, as one: how many, at what each, the usual then, the first one's time
local function Lot(id)
    local s = Store()
    local list = s and s.buys[id]
    if not list then return nil end
    local q, v, uv, t = 0, 0, 0, nil
    local last, plan = nil, 0
    local keep = {}
    for _, b in ipairs(list) do
        if time() - b.t <= SA.KEEP_DAYS * 86400 then
            keep[#keep + 1] = b
            q, v, uv = q + b.q, v + b.q * b.u, uv + b.q * b.usual
            t = t and math.min(t, b.t) or b.t
            if b.last then plan = plan + b.q; last = last and math.min(last, b.last) or b.last end
        end
    end
    if #keep == 0 then s.buys[id] = nil return nil end
    s.buys[id] = keep
    local out = { q = q, unit = v / q, usual = uv / q, t = t }
    -- (187) on a plan when most of it was bought on one: one plan for the lot, at what was paid on average
    local C = FT.Calls
    if C and plan * 2 > q then
        out.plan, out.last, out.sell, out.out = true, last, C.SellAt(v / q), C.OutAt(v / q)
    end
    return out
end
-- what you bought on Wolf's calls these four weeks: item -> when
function SA.Mine()
    local s = Store()
    local mine = s and s.mine or {}
    for id, t in pairs(mine) do if time() - t > 28 * 86400 then mine[id] = nil end end
    return mine
end
-- (Update 187) the plan something you hold was bought on: the item card, the tooltip and Holdings say the same one the
-- alerts follow. { q, unit, t, sell, out, last, status ("sell" | nil), why (words), net } or nil
local EXIT_SAY = {
    profit = "it hit its sell price", top = "that's as good as it gets", down = "it's heading down",
    time = "its week is up", stop = "it dropped too far: get out",
}
SA.EXIT_SAY = EXIT_SAY
function SA.PlanOf(id)
    local st = id and Store()
    if not (st and st.buys[id]) then return nil end
    local lot = Held(id) > 0 and Lot(id)
    if not (lot and lot.plan) then return nil end
    local C = FT.Calls
    local cur = Live(id) or FT.Price(id)
    cur = cur and C.Real(id, cur) -- (not one silly listing)
    local how, net = C.Exit(id, lot, cur)
    -- (its market falling isn't a reason to sell by itself: the plan's own price to get out is)
    return { q = math.min(Held(id), lot.q), unit = lot.unit, t = lot.t, sell = lot.sell, out = lot.out, last = lot.last, how = how,
        why = how and L[EXIT_SAY[how]] or nil, net = net, now = cur, lot = lot }
end
-- in one line: "Your plan: sell at 17s or more, get out at 6s, by Sunday" / "Sell now: it hit its sell price (+38% after the cut)"
function SA.PlanLine(id)
    local p = SA.PlanOf(id)
    if not p then return nil end
    if p.how then
        return string.format(L["Sell now: %s"], p.why) .. (p.net and string.format(" (%+d%%)", math.floor(p.net * 100 + (p.net < 0 and -0.5 or 0.5))) or ""), p
    end
    return string.format(L["Your plan: sell at %s or more, get out at %s, by %s"], FT.Money(p.sell, "short"), FT.Money(p.out, "short"), FT.Calls.By(p.last)), p
end

local function FromWolfBuy(id, held)
    local lot = Lot(id)
    if not lot then return nil end
    if held <= 0 then Store().buys[id] = nil return nil end
    local q = math.min(held, lot.q)
    local r = FT.Feed and FT.Feed.Read and FT.Feed.Read(id)
    local cur = Live(id) or (r and r.vwap) or FT.Price(id)
    if not cur or cur <= 0 then return nil end
    if FT.Calls then cur = FT.Calls.Real(id, cur) end
    -- (Update 187) bought on a plan: the plan says when
    if lot.plan then
        local p = SA.PlanOf(id)
        if not (p and p.how) then return nil end
        local gain = (cur * (1 - FT.Cut()) - lot.unit) * q - LostDeposits(id, cur, q)
        if lot.unit * q < SA.PLAN_MIN then return nil end
        local words = L["bought at %s on Wolf's buy"]:format(Money(lot.unit)) .. "  ·  " .. L["now %s"]:format(Money(cur)) .. "  ·  " .. p.why
        if gain > 0 then words = words .. "  ·  " .. L["+%s on your %s after the cut"]:format(Money(gain), FT.Num(q)) end
        return { id = id, kind = "plan", how = p.how, gold = math.max(gain, 0), tag = L["SELL"], right = gain > 0 and ("+" .. Money(gain)) or L["get out"],
            qty = q, held = held, worth = math.max(gain, lot.unit * q * 0.1), line = words }
    end
    local net = cur * (1 - FT.Cut())
    local paid = L["bought at %s on Wolf's buy"]:format(Money(lot.unit))
    if cur >= lot.usual * SA.BACK or net >= lot.unit * SA.UP then
        local gain = (net - lot.unit) * q - LostDeposits(id, cur, q)
        if gain < SA.MIN then return nil end
        return { id = id, kind = "bounced", gold = gain, tag = L["SELL"], right = L["bounced"], qty = q, held = held, worth = gain,
            line = paid .. "  ·  " .. L["now %s"]:format(Money(cur)) .. "  ·  "
                .. L["+%s on your %s after the cut"]:format(Money(gain), FT.Num(q)) }
    end
    local g = Group(id)
    local falling = g and g.state == "falling"
    if (time() - lot.t >= SA.STUCK_DAYS * 86400 and cur <= lot.usual * SA.STUCK) or (falling and cur < lot.unit) then
        if lot.unit * q < SA.MIN then return nil end
        return { id = id, kind = "stuck", tag = L["SELL?"], right = L["not bouncing"], qty = q, held = held, worth = lot.unit * q,
            line = paid .. "  ·  " .. L["still %s"]:format(Money(cur)) .. "  ·  "
                .. (falling and L["its group is falling"] or L["dips still down after 3 days mostly stay down"]) }
    end
    return nil
end

-- trading 15%+ over its usual and selling at its usual pace or more, by the read (the sell-down plan asks too)
function SA.Spiking(id)
    local r = FT.Feed and FT.Feed.Read and FT.Feed.Read(id)
    if not (r and r.vwap and r.usual and r.usual > 0) then return false end
    if r.vwap < r.usual * SA.SPIKE or (r.salesx or 0) < SA.SALES then return false end
    local live = Live(id)
    return not (live and live < r.usual * SA.OVER)
end

local function FromSpike(id, held)
    local r = FT.Feed and FT.Feed.Read and FT.Feed.Read(id)
    if not (r and r.vwap and r.usual and r.usual > 0) then return nil end
    if r.vwap < r.usual * SA.SPIKE or (r.salesx or 0) < SA.SALES then return nil end
    local live = Live(id)
    if live and live < r.usual * SA.OVER then return nil end -- the spike's over
    local g = Group(id)
    if g and g.state == "watching" then return nil end
    local q = SellQty(id, held)
    local over = (live and math.max(live, r.usual) or r.vwap)
    -- (Update 170) the gold over its usual after the cut and the deposits it'll likely lose
    local gain = (over - r.usual) * q * (1 - FT.Cut()) - LostDeposits(id, over, q)
    if gain < SA.MIN then return nil end
    local pct = math.floor((r.vwap / r.usual - 1) * 100 + 0.5)
    local bits = {}
    -- (the group's day is a ratio: 1.15 is 15% up, Today's RISING)
    if g and g.name and g.name ~= "" and (g.day or 0) >= 1.15 and g.state ~= "falling" then bits[#bits + 1] = L["%s rising"]:format(g.name) end
    bits[#bits + 1] = L["%d%% over its usual"]:format(pct)
    local per = PerDay(id)
    if per and per >= 1 then bits[#bits + 1] = L["sells about %s a day"]:format(FT.Num(math.floor(per + 0.5))) end
    bits[#bits + 1] = q < held and L["sell %s of your %s"]:format(FT.Num(q), FT.Num(held)) or L["sell your %s"]:format(FT.Num(held))
    return { id = id, kind = "spike", tag = L["SELL"], right = "+" .. pct .. "%", qty = q, held = held, worth = gain, gold = gain,
        line = table.concat(bits, "  ·  ") }
end

-- (Update 176, from Umbral Market's "Selling out") what you hold is running out on the auction house: under 12 hours
-- of its sales left there and under half of what's usually listed - list now, while there's little to undercut.
-- Only a real market (5+ sold a day, 5+ usually listed); its stock from the newest prices (yours, a Wolf of your
-- house's or Blizzard's file), 3 hours old at most
SA.OUT_HOURS, SA.OUT_SHARE, SA.OUT_PER_DAY, SA.OUT_STOCK, SA.OUT_AGE = 12, 0.5, 5, 5, 3 * 3600
function SA.SellingOut(id)
    local per = PerDay(id)
    if not (per and per >= SA.OUT_PER_DAY) then return nil end
    local l = FT.Hist and FT.Hist.Latest and FT.Hist.Latest(id)
    if not (l and l.t and time() - l.t <= SA.OUT_AGE) then return nil end
    -- (a count Wolf saw itself or Blizzard's file says: another Wolf saying "none listed" is easy to say)
    local own = FT.Net and FT.Net.OWN_SOURCES
    if own and not own[l.source or ""] then return nil end
    local listed = l.gone and 0 or l.q
    if not listed then return nil end
    local usual = FT.Engine and FT.Engine.UsualStock and FT.Engine.UsualStock(id, true)
    if not (usual and usual >= SA.OUT_STOCK) then return nil end
    local hours = listed / (per / 24)
    if hours >= SA.OUT_HOURS or listed >= usual * SA.OUT_SHARE then return nil end
    return { hours = hours, listed = listed, usual = usual, per = per }
end
local function FromSellingOut(id, held)
    local x = SA.SellingOut(id)
    if not x then return nil end
    local r = FT.Feed and FT.Feed.Read and FT.Feed.Read(id)
    local price = math.max(FT.Price(id) or 0, (r and r.usual) or 0)
    if price <= 0 then return nil end
    local q = SellQty(id, held)
    local gold = price * q * (1 - FT.Cut()) - LostDeposits(id, price, q)
    if gold < SA.MIN then return nil end
    local left = x.hours < 1 and L["under an hour of sales left"] or L["about %dh of sales left"]:format(math.floor(x.hours + 0.5))
    local bits = { left, L["%s listed, usually %s"]:format(FT.Num(x.listed), FT.Num(math.floor(x.usual + 0.5))),
        q < held and L["sell %s of your %s"]:format(FT.Num(q), FT.Num(held)) or L["sell your %s"]:format(FT.Num(held)) }
    return { id = id, kind = "sellout", tag = L["SELL"], right = L["selling out"], qty = q, held = held, worth = gold, gold = gold,
        line = table.concat(bits, "  ·  ") }
end

-- Futures' SELL calls for holders (raid week, Onyxia's first week, battleground week, the Black Market's ceiling):
-- looked up at most every half hour (they change by the day), one list a frame in the background (FT.Job). The
-- consumables (the costliest list) only in the days before the raids open, the only time it says sell.
local events, eventsAt = {}, nil
local EVENT_LISTS = { "Materials", "TierMats", "EnchantMats", "Fire", "Consumables" } -- (153: no battleground weeks)
local RAID_WEEK = 3
local function EventList(name, into)
    local F = FT.Futures
    local fn = F and F[name]
    if not fn then return end
    if name == "Consumables" then
        local days = F.Days and F.Days()
        if not days or days > RAID_WEEK then return end
    end
    local ok, rows = pcall(fn, name == "Consumables" and "all" or nil)
    if ok and type(rows) == "table" then
        for _, x in ipairs(rows) do
            if x.id and x.move == "SELL" and not into[x.id] then into[x.id] = x.moveText or "" end
        end
    end
end
function SA.EventsStale() return not eventsAt or GetTime() - eventsAt >= 1800 end
function SA.Events() return events end

local function FromEvent(id, held)
    local text = SA.Events()[id]
    if not text then return nil end
    local q = SellQty(id, held)
    local price = Live(id) or FT.Price(id)
    if not price or price * q < SA.MIN then return nil end
    local low = text:lower()
    local right = low:find("battleground", 1, true) and L["BG week"] or low:find("onyxia", 1, true) and L["Onyxia week"] or L["raid week"]
    return { id = id, kind = "event", tag = L["SELL"], right = right, qty = q, held = held, worth = price * q,
        line = text .. "  ·  " .. (q < held and L["sell %s of your %s"]:format(FT.Num(q), FT.Num(held)) or L["sell your %s"]:format(FT.Num(held))) }
end

-- (Update 170, Jay's Invest mock-up) your buys on Wolf's calls, for Invest's home: each lot still held, what it's
-- done since (after the cut), and what to do now - SELL NOW (bounced), SELL? (not bouncing), else KEEP. Newest first
function SA.WolfBuys()
    local s = Store()
    local out = {}
    if not s then return out end
    for id in pairs(s.buys) do
        local held = Held(id)
        local lot = held > 0 and Lot(id)
        if lot then
            local r = FT.Feed and FT.Feed.Read and FT.Feed.Read(id)
            local cur = Live(id) or (r and r.vwap) or FT.Price(id)
            if cur and FT.Calls then cur = FT.Calls.Real(id, cur) end
            local a = FromWolfBuy(id, held)
            out[#out + 1] = { id = id, qty = math.min(held, lot.q), unit = lot.unit, t = lot.t, now = cur,
                pct = cur and lot.unit > 0 and (cur * (1 - FT.Cut()) / lot.unit - 1) or nil,
                status = a and ((a.kind == "bounced" or a.kind == "plan") and "SELL NOW" or "SELL?") or "KEEP", why = a and a.right or nil, plan = lot.plan and SA.PlanLine(id) or nil }
        end
    end
    table.sort(out, function(a, b) return (a.t or 0) > (b.t or 0) end)
    return out
end

-- (153) Invest's picks, by item (worked out once a check)
local function PickMap()
    local E, out = FT.EventPicks, {}
    if not (E and E.Picks) then return out end
    local ok, picks = pcall(E.Picks)
    if ok and type(picks) == "table" then for _, p in ipairs(picks) do out[p.id] = p end end
    return out
end
-- a call that turned to Skip since the last check (what Wolf said before is kept for what you hold or watch)
local peeking = false -- (Update 170) the tooltip's look: changes nothing that's remembered
local function Changed(id, p)
    local s = Store()
    local was = s.calls[id]
    if not peeking then s.calls[id] = p and p.tag or nil end
    return p and p.tag == "SKIP" and p.skip ~= "late" and was ~= nil and was ~= "SKIP"
end
local function SkipWhy(p)
    if p.skip == "fell" then
        return p.cause == "news" and L["it fell after a story that week"] or (p.cause == "group" and L["its group's rush is over"] or L["it fell off its peak, and Wolf can't find why"])
    end
    if p.skip == "falling" then return L["its market is falling"] end
    if p.skip == "late" then return L["it's too late to buy for it"] end
    return L["it's already up on its usual"]
end
local function FromPick(id, held, p)
    if not p then return nil end
    local en = FT.EventPicks.EventName(p.ev)
    local q = SellQty(id, held)
    local price = Live(id) or FT.Price(id) or p.now
    local sellWords = q < held and L["sell %s of your %s"]:format(FT.Num(q), FT.Num(held)) or L["sell your %s"]:format(FT.Num(held))
    if Changed(id, p) then
        return { id = id, kind = "changed", tag = L["SELL?"], right = L["call changed"], qty = q, held = held, worth = (price or 0) * held,
            line = string.format(L["Wolf's Invest pick for %s: now a Skip - %s"], en, SkipWhy(p)) }
    end
    if p.tag == "SELL" and price and price * q >= SA.MIN then
        local closing = p.we and FT.EventPicks.UDay() >= p.we
        return { id = id, kind = closing and "closing" or "window", tag = L["SELL"], right = closing and L["window closing"] or L["window open"],
            qty = q, held = held, worth = price * q,
            line = string.format(closing and L["%s: its sell window's last day"] or L["%s: its sell window is open"], en) .. "  ·  " .. sellWords }
    end
    return nil
end
-- what you watch but don't hold: a Buy 10%+ under its usual, or a call turned to Skip
local function FromWatch(id, p)
    if not p then return nil end
    local en = FT.EventPicks.EventName(p.ev)
    local price = Live(id) or FT.Price(id) or p.now
    if Changed(id, p) then
        return { id = id, kind = "changed", watched = true, tag = L["SKIP"], right = L["call changed"], qty = 0, held = 0, worth = price or 0,
            line = string.format(L["You watch it. Wolf's pick for %s is now a Skip - %s"], en, SkipWhy(p)) }
    end
    if p.tag == "BUY" and price and p.usual and price <= p.usual * 0.90 then
        local pct = math.floor((1 - price / p.usual) * 100 + 0.5)
        return { id = id, kind = "buy", watched = true, tag = L["BUY"], right = L["buy window"], qty = 0, held = 0, worth = price,
            line = string.format(L["You watch it: %d%% under its usual, ahead of %s"], pct, en) }
    end
    return nil
end

-- one item's alert, if any: Wolf's own buys first, then Invest's picks, then the market
function SA.For(id, picks)
    local held = Held(id)
    if held <= 0 then
        local s = Store()
        if s and s.buys[id] then s.buys[id] = nil end
        return nil
    end
    picks = picks or PickMap()
    return FromWolfBuy(id, held) or SA.FromNews(id, held) or FromPick(id, held, picks[id]) or FromSpike(id, held) or FromSellingOut(id, held) or FromEvent(id, held)
end

-- (Update 170, the track record) a sell alert's kind graded like the calls it follows: a spike or a bounce is a "sell
-- high" call, a dip that isn't bouncing a "trap" call. Quiet (under 55% right of 20+ graded) on your house: no alert
SA.RANK = { undercut = 0, plan = 0.5, news = 0.7, vendor = 7.5, bounced = 1, stuck = 2, changed = 3, closing = 4, window = 5, spike = 6, sellout = 6.5, event = 7, buy = 8, strong = 9 }
local RECORD_OF_KIND = { spike = "high", bounced = "high", stuck = "trap" }
function SA.Quiet(kind)
    local E = FT.Engine
    local r = E and E.Record and RECORD_OF_KIND[kind] and E.Record(RECORD_OF_KIND[kind])
    return r and r.n >= E.QUIET_N and r.rate < E.QUIET or false
end

-- (Update 170, Jay: "get alerted when new prices come in, if they need to sell something or if they need to buy
-- something") the buys: STRONG BUY only (a call whose kind has been right 70%+ on your house), worth 1g+ after the cut
-- on what sells in a day (20 at most); the watch list's buys come with the picks. Looked for once per price update,
-- among the clean dips Invest's scan already found (no second pass over the market)
local strongBuys, buysAt = {}, nil
local function StrongBuy(id)
    local E = FT.Engine
    local c = E and E.Call and E.Call(id)
    if not (c and c.verdict == "BUY" and c.strong and c.market and c.market.normal and c.market.now) then return nil end
    local per = PerDay(id) or 1
    -- (Update 187) as many as Invest says: what's really up at that price, within Wolf's share of your gold
    local budget = (GetMoney and GetMoney() or 0) * (FT.Fund and FT.Fund.BuyShare and FT.Fund.BuyShare() or 0.5)
    local q = E.BuyCount(id, c.market.now, per, budget)
    if q < 1 then return nil end
    local gain = E.ExpectedGold(c, c.market.now, c.market.normal, q, id) -- (Update 170: the one way, with the record)
    local C = FT.Calls
    local plan = C and C.On() and C.Plan(id, c.market.now, per, budget, c.score) or nil -- (187) small bets: 10s made is worth saying
    if gain < (plan and 1000 or SA.MIN) then return nil end
    return { id = id, kind = "strong", buy = true, strong = true, tag = L["BUY"], right = Money(c.market.now), qty = q,
        held = Held(id), worth = gain, gold = gain,
        line = plan and (C.PlanText(plan) .. "  ·  " .. (c.plain or "")) or (c.plain or "") .. ((c.record and E.RecordText) and ("  ·  " .. E.RecordText(c.record)) or "") }
end
SA.StrongBuy = StrongBuy

-- (Update 187) listed for less than a vendor pays: no market to judge, a vendor buys them all. Only what's listed now (by
-- prices 3 hours old at most), worth 10s or more together, the best three; the game's own vendor price, which Wolf has
-- for items the game has loaded
SA.VENDOR_MIN, SA.VENDOR_MOST = 1000, 3
function SA.UnderVendor(into)
    local F = FT.Feed
    if not (F and F.ReadIDs and FT.SellPriceKnown) then return into end
    local found = {}
    for id in pairs(F.ReadIDs()) do
        local pays = FT.SellPriceKnown(id)
        if pays and pays > 0 then
            local now, t, _, _, gone = FT.Price(id)
            if now and now > 0 and now < pays and not gone and t and time() - t <= SA.OUT_AGE and not (FT.VendorItem and FT.VendorItem(id)) then
                local up = FT.Engine and FT.Engine.UpAt and FT.Engine.UpAt(id, now) or 1
                local n = math.min(up, math.floor((GetMoney and GetMoney() or 0) / now))
                local gain = (pays - now) * n
                if n >= 1 and gain >= SA.VENDOR_MIN then
                    found[#found + 1] = { id = id, kind = "vendor", buy = true, tag = L["BUY"], right = Money(now), qty = n, held = Held(id), worth = gain, gold = gain,
                        line = string.format(L["Listed at %s, and a vendor pays %s. Buy them and sell them to any vendor."], Money(now), Money(pays)) }
                end
            end
        end
    end
    table.sort(found, function(a, b) if a.gold ~= b.gold then return a.gold > b.gold end return a.id < b.id end)
    for i = 1, math.min(#found, SA.VENDOR_MOST) do into[#into + 1] = found[i] end
    return into
end

-- (Update 187) news about something you hold: a story that says it goes down, the last 3 days. Once a story
SA.NEWS_DAYS = 3
local function FromNews(id, held)
    local E, I = FT.Engine, FT.Intel
    local e = E and E.NewsDown and E.NewsDown(id)
    local seen = e and I and I.DayOf and I.DayOf(e.seen)
    if not (e and seen and seen >= FT.Day() - SA.NEWS_DAYS) then return nil end
    local price = Live(id) or FT.Price(id)
    local q = SellQty(id, held)
    if not price or price * held < SA.MIN then return nil end
    return { id = id, kind = "news", tag = L["SELL?"], right = L["in the news"], qty = q, held = held, worth = price * held,
        line = (e.title or L["A new story names it"]) .. "  ·  " .. (q < held and L["sell %s of your %s"]:format(FT.Num(q), FT.Num(held)) or L["sell your %s"]:format(FT.Num(held))) }
end
SA.FromNews = FromNews

-- everything you hold worth an alert now (said or not), best first; then the strong buys
function SA.All()
    local out = {}
    if not (FT.Port and FT.Port.EachHolding) then return out end
    local picks = PickMap()
    local seen = {}
    FT.Port.EachHolding(function(id)
        seen[id] = true
        local ok, a = pcall(SA.For, id, picks)
        if ok and a and not SA.Quiet(a.kind) then out[#out + 1] = a end
    end)
    -- (153) what you watch and don't hold
    local watch = FT.db and FT.db.watch
    for id in pairs(type(watch) == "table" and watch or {}) do
        if not seen[id] and picks[id] and Held(id) <= 0 then
            seen[id] = true
            local ok, a = pcall(FromWatch, id, picks[id])
            if ok and a then out[#out + 1] = a end
        end
    end
    -- a Wolf buy remembered for something no longer held: forgotten; a call kept for what's neither held nor watched
    local s = Store()
    if s then
        for id in pairs(s.buys) do if Held(id) <= 0 then s.buys[id] = nil end end
        if not peeking then
            for id in pairs(s.calls) do if not seen[id] or not picks[id] then s.calls[id] = nil end end
        end
    end
    for _, a in ipairs(strongBuys) do
        if not seen[a.id] then seen[a.id] = true out[#out + 1] = a end
    end
    local rank = SA.RANK
    table.sort(out, function(a, b)
        if rank[a.kind] ~= rank[b.kind] then return rank[a.kind] < rank[b.kind] end
        if a.worth ~= b.worth then return a.worth > b.worth end
        return a.id < b.id
    end)
    return out
end

-- (Update 170) the same calls by item, for the tooltip and the bag marks: { [id] = alert }, worked out again at most
-- once a minute, and after new prices or a bag change. The setting only turns the toast off: the tooltip still says
-- SELL where the toast would
local byID, byAt
function SA.Calls()
    if byID and byAt and GetTime() - byAt < 60 then return byID end
    byID, byAt = {}, GetTime()
    peeking = true
    local ok, list = pcall(SA.All)
    peeking = false
    for _, a in ipairs(ok and list or {}) do
        if a.held and a.held > 0 and not byID[a.id] then byID[a.id] = a end
    end
    return byID
end
-- a tooltip never works the list out itself (a hover must stay cheap): it reads the last one and asks for a new one
function SA.CallFor(id)
    if not id then return nil end
    if not (byID and byAt and GetTime() - byAt < 60) then FT.Debounce("sellCalls", 0.5, SA.Calls) end
    return byID and byID[id] or nil
end
local function Forget() byAt = nil end
SA.Fresh = Forget -- (Update 176: the stock of what you hold just worked out)
FT.On("FT_PRICES_CHANGED", Forget)
FT.On("FT_INVENTORY_CHANGED", Forget)

---------------------------------------------------------------------------
-- (Update 170, AuctionMaster's bag marks) Settings > Alerts > "Marks on bag slots", off unless turned on: a small
-- gold corner on a bag slot whose item has a sell call (the tooltip's SELL line says why). Wolf's own little frame on
-- top of the slot: nothing of the game's bag is changed or hooked, so nothing to taint. Redrawn when a bag opens or
-- changes, never in combat.
---------------------------------------------------------------------------
local marks = setmetatable({}, { __mode = "k" })
local MARK = 9
local function BagButtons(each)
    for i = 1, 13 do
        local f = _G["ContainerFrame" .. i]
        if f and f.IsShown and f:IsShown() then
            local bag = f.GetID and f:GetID()
            local walk, st, first
            if f.EnumerateValidItems then walk, st, first = f:EnumerateValidItems() end
            if type(walk) == "function" then
                for _, b in walk, st, first do
                    each(b, b.GetBagID and b:GetBagID() or bag, b:GetID())
                end
            else
                for j = 1, (f.size or 36) do
                    local b = _G["ContainerFrame" .. i .. "Item" .. j]
                    if b then each(b, bag, b:GetID()) end
                end
            end
        end
    end
end
local function Mark(b, on)
    local m = marks[b]
    if not m then
        if not on then return end
        m = CreateFrame("Frame", nil, b)
        m:SetSize(MARK, MARK)
        m:SetPoint("TOPRIGHT", b, "TOPRIGHT", -2, -2)
        m:SetFrameLevel((b:GetFrameLevel() or 1) + 4)
        local t = m:CreateTexture(nil, "OVERLAY")
        t:SetAllPoints()
        t:SetTexture("Interface\\Buttons\\WHITE8X8")
        t:SetVertexColor(1, 0.82, 0.2, 0.95)
        m.t = t
        marks[b] = m
    end
    m:SetShown(on and true or false)
end
function SA.MarkOf(button) return marks[button] end
function SA.MarkBags()
    local want = FT.S and FT.S.bagMarks == true
    -- (off, with no mark ever put on: nothing to walk - bags change all the time)
    if not want and next(marks) == nil then return end
    if want and InCombatLockdown and InCombatLockdown() then return end
    local calls = want and SA.Calls() or {}
    BagButtons(function(b, bag, slot)
        local id
        if want and bag and slot and C_Container and C_Container.GetContainerItemInfo then
            local info = C_Container.GetContainerItemInfo(bag, slot)
            id = info and not FT.Secret(info) and info.itemID
        end
        Mark(b, id and calls[id] ~= nil)
    end)
end
local function MarkSoon() FT.Debounce("bagMarks", 0.3, SA.MarkBags) end
for _, e in ipairs({ "BAG_UPDATE_DELAYED", "FT_PRICES_CHANGED", "FT_SETTINGS_CHANGED" }) do FT.On(e, MarkSoon) end
if hooksecurefunc and _G.ToggleBag then hooksecurefunc("ToggleBag", MarkSoon) end
if hooksecurefunc and _G.OpenAllBags then hooksecurefunc("OpenAllBags", MarkSoon) end
if hooksecurefunc and _G.ToggleBackpack then hooksecurefunc("ToggleBackpack", MarkSoon) end

---------------------------------------------------------------------------
-- When: on new prices, a bag change, a buy, and coming out of combat or an instance
---------------------------------------------------------------------------
local pending = {}
function SA.CanShow()
    if InCombatLockdown and InCombatLockdown() then return false end
    -- (Update 148) the client can answer with a secret (unreadable): then InCombatLockdown's answer stands
    local fighting = UnitAffectingCombat and UnitAffectingCombat("player")
    if not FT.Secret(fighting) and fighting then return false end
    local inside, kind = IsInInstance()
    if FT.Secret(inside) or FT.Secret(kind) then return false end
    if inside and kind ~= "none" then return false end
    if Typing() then return false end -- (Update 170) never over a chat box being typed in
    return true
end

-- (Update 170, Jay's four rules) when new prices come in (the hourly prices or a scan of yours, by their time) and only
-- then: once per price update at most; only what's new since the last alert (a new call, or one that got stronger);
-- sells of what you hold worth 1g+ after the cut and the deposits it'll likely lose; buys STRONG BUY only and your
-- watch list's; never in combat, an instance or while typing. An update with nothing new shows nothing.
local function PriceTime()
    local scanT = FT.ScanTime and FT.ScanTime() or 0
    local F = FT.Feed
    local apiT = F and F.On and F.On() and F.Time and F.Time() or 0
    local t = math.max(scanT or 0, apiT or 0)
    return t > 0 and t or nil
end
SA.PriceTime = PriceTime
-- new since what was said of it: never said; or stronger - strong now and not then, a more urgent kind, or half again
-- the gold
function SA.IsNew(a, was)
    if type(was) ~= "table" then return true end
    if a.strong and not was.st then return true end
    local rank = SA.RANK
    if a.kind ~= was.k and (rank[a.kind] or 99) < (rank[was.k] or 99) then return true end
    return (a.worth or 0) >= (was.w or 0) * 1.5 and (a.worth or 0) - (was.w or 0) >= SA.MIN
end

local job
function SA.Check()
    local s = Store()
    if not (s and On()) then return end
    if not SA.CanShow() then return end -- (coming out of combat or the instance checks again)
    if job then return end
    local t = SA.PriceTime()
    if not t or t == s.lastT then return end
    if SA.EventsStale() and FT.Job then
        -- the event lists first, one a frame; then the rest
        local into = {}
        job = FT.Job("sellAlerts", #EVENT_LISTS, function(i) EventList(EVENT_LISTS[i], into) end, function()
            events, eventsAt, job = into, GetTime(), nil
            SA.Check()
        end, 8)
        return
    end
    if buysAt ~= t then
        -- the strong buys: of the clean dips Invest backs (its scan, worked out once per price file - the same list
        -- Invest's home leads with), the ones whose kind has a 70%+ record. The scan calls back when it's done
        local acc = FT.Invest and FT.Invest.Scan and FT.Invest.Scan(function() SA.Check() end)
        if FT.Invest and FT.Invest.Scan and not acc then return end
        local into = {}
        -- (Update 187) the calls that are this player's (FT.Invest.Buys: not everyone gets the same ones)
        local list = FT.Invest and FT.Invest.Buys and FT.Invest.Buys() or acc and acc.buys
        for _, x in ipairs(list or {}) do
            local a = StrongBuy(x.id)
            if a then into[#into + 1] = a end
        end
        SA.UnderVendor(into)
        strongBuys, buysAt = into, t
    end
    local day = Today()
    for id, d in pairs(s.hide) do if d ~= day then s.hide[id] = nil end end
    local now, fresh = {}, {}
    for _, a in ipairs(SA.All()) do
        now[a.id] = true
        if not s.hide[a.id] and SA.IsNew(a, s.said[a.id]) then fresh[#fresh + 1] = a end
    end
    -- a call that's over is forgotten: when it comes back, it's new
    for id in pairs(s.said) do if not now[id] then s.said[id] = nil end end
    s.lastT = t
    byAt = nil
    if #fresh == 0 then return end
    for _, a in ipairs(fresh) do
        s.said[a.id] = { k = a.kind, w = a.worth or 0, st = a.strong or nil }
        local dup = false
        for _, p in ipairs(pending) do if p.id == a.id then dup = true break end end
        if not dup then pending[#pending + 1] = a end
    end
    SA.Flush()
end

local function Soon() FT.Debounce("sellAlerts", 10, SA.Check) end
SA.Soon = Soon
FT.On("FT_PRICES_CHANGED", Soon)
FT.On("FT_MARKET_READY", Soon)
FT.On("FT_INVENTORY_CHANGED", Soon)
FT.On("FT_READY", function() C_Timer.After(30, Soon) end) -- after login's own work
FT.On("FT_AH_BUY", function(id, qty, unit) SA.Bought(id, qty, unit) end)
local function Out()
    if #pending > 0 then FT.Debounce("sellAlertsOut", 3, SA.Flush) else Soon() end
end
FT.On("PLAYER_REGEN_ENABLED", Out)
FT.On("ZONE_CHANGED_NEW_AREA", Out)
FT.On("PLAYER_ENTERING_WORLD", Out)

---------------------------------------------------------------------------
-- (Update 170, Jay's T1: "putting it at the top of the screen ... something that's like visible and easy to tell")
-- One line under the top edge: WOLF, new prices, how many to sell and to buy, the gold. Hover drops the list (a row
-- each: icon, SELL/BUY, the item and how many, its gold; hover a row for why); click a row: that item; click the bar:
-- the first one; right-click: not today. 12 seconds, then it fades; a hover holds it. Drag it anywhere (kept).
-- (P1a, the toast over the bags: tools/archive/update-170/UI20.lua)
---------------------------------------------------------------------------
local toast
local W, H, ROW_H, ROWS = 420, 26, 18, 6
local TAG_COLOR = { SELL = "accent", ["SELL?"] = "orange", BUY = "up", SKIP = "down", UNDERCUT = "down" }
local RIGHT_COLOR = { stuck = "accent", news = "accent", changed = "down", closing = "accent", undercut = "down" }
local function IconOf(id)
    local tex = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)
    if not tex and GetItemIcon then tex = GetItemIcon(id) end
    return tex or 134400
end
local function Plate(f, a)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.08, 0.067, 0.047, a)
    local function Edge(p1, p2, w, h, r, g, b)
        local t = f:CreateTexture(nil, "BORDER")
        t:SetColorTexture(r, g, b, 1)
        t:SetPoint(p1); t:SetPoint(p2)
        if w then t:SetWidth(w) else t:SetHeight(h) end
    end
    Edge("TOPLEFT", "TOPRIGHT", nil, 1, 0.79, 0.63, 0.23); Edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1, 0.54, 0.42, 0.17)
    Edge("TOPLEFT", "BOTTOMLEFT", 1, nil, 0.54, 0.42, 0.17); Edge("TOPRIGHT", "BOTTOMRIGHT", 1, nil, 0.54, 0.42, 0.17)
end
local function OpenItem(a)
    if not a then return end
    if (a.watched or a.buy) and FT.ItemCard and FT.ItemCard.Show then FT.ItemCard.Show(a.id)
    elseif FT.ahOpen and FT.SellIt then FT.SellIt(a.id)
    elseif FT.ItemCard and FT.ItemCard.Show then FT.ItemCard.Show(a.id)
    elseif FT.SellIt then FT.SellIt(a.id) end
end
local function RightOf(a)
    if a.gold and a.gold > 0 then return FT.C("up", "+" .. Money(a.gold)) end
    return FT.C(RIGHT_COLOR[a.kind] or (a.kind == "plan" and (a.gold or 0) <= 0 and "accent") or (a.buy and "text" or "up"), a.right or "")
end

local function Build()
    local f = CreateFrame("Button", "WolfSellAlert", UIParent)
    f:SetSize(W, H)
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    f:RegisterForDrag("LeftButton")
    Plate(f, 0.96)
    f.name = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.name:SetPoint("LEFT", 10, 0)
    f.name:SetJustifyH("LEFT")
    f.name:SetWordWrap(false)
    f.right = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.right:SetPoint("RIGHT", -10, 0)
    f.right:SetJustifyH("RIGHT")
    f.name:SetPoint("RIGHT", f.right, "LEFT", -8, 0)
    -- the list, under the bar
    local d = CreateFrame("Frame", nil, f)
    d:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -2)
    d:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -2)
    d:SetHeight(H)
    Plate(d, 0.92)
    d.rows = {}
    for i = 1, ROWS do
        local r = CreateFrame("Button", nil, d)
        r:SetHeight(ROW_H)
        r:SetPoint("TOPLEFT", 8, -6 - (i - 1) * ROW_H)
        r:SetPoint("TOPRIGHT", -8, -6 - (i - 1) * ROW_H)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(14, 14)
        r.icon:SetPoint("LEFT", 0, 0)
        r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.tag = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        r.tag:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
        r.tag:SetWidth(44)
        r.tag:SetJustifyH("LEFT")
        r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.right:SetPoint("RIGHT", 0, 0)
        r.right:SetJustifyH("RIGHT")
        r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.name:SetPoint("LEFT", r.tag, "RIGHT", 4, 0)
        r.name:SetPoint("RIGHT", r.right, "LEFT", -6, 0)
        r.name:SetJustifyH("LEFT")
        r.name:SetWordWrap(false)
        r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        r:SetScript("OnEnter", function(self)
            f.hover = true
            if self.a and self.a.line and self.a.line ~= "" and GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(FT.Name(self.a.id) or "?", 1, 1, 1)
                GameTooltip:AddLine(self.a.line, 0.66, 0.61, 0.49, true)
                GameTooltip:Show()
            end
        end)
        r:SetScript("OnLeave", function() f.hover = false if GameTooltip then GameTooltip:Hide() end end)
        r:SetScript("OnClick", function(self, button)
            if button == "RightButton" then SA.Clicked("RightButton") return end
            f:Hide()
            OpenItem(self.a)
            SA.Flush()
        end)
        d.rows[i] = r
    end
    d.hint = d:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    d.hint:SetPoint("BOTTOMLEFT", 10, 6)
    d.hint:SetPoint("BOTTOMRIGHT", -10, 6)
    d.hint:SetJustifyH("LEFT")
    d.hint:SetText(L["click a row: that item · right-click: not today"])
    d:SetScript("OnEnter", function() f.hover = true end)
    d:SetScript("OnLeave", function() f.hover = false end)
    d:Hide()
    f.drop = d
    -- (kept for the old callers: the why under a single alert)
    f.more = d.hint
    local function Place()
        f:ClearAllPoints()
        local s = Store()
        local p = s and s.bar
        if p then f:SetPoint("TOP", UIParent, "BOTTOMLEFT", p[1], p[2])
        else f:SetPoint("TOP", UIParent, "TOP", 0, -24) end
    end
    f.Place = Place
    Place()
    f:SetScript("OnDragStart", function(self) self.dragging = true self:StartMoving() end)
    f:SetScript("OnDragStop", function(self)
        if not self.dragging then return end
        self.dragging = false
        self.dragged = GetTime()
        self:StopMovingOrSizing()
        local s = Store()
        local l, r, t = self:GetLeft(), self:GetRight(), self:GetTop()
        if s and l and r and t then s.bar = { math.floor((l + r) / 2 + 0.5), math.floor(t + 0.5) } end
    end)
    f:SetScript("OnEnter", function(self) self.hover = true SA.Open(true) end)
    f:SetScript("OnLeave", function(self) self.hover = false end)
    f:SetScript("OnClick", function(self, button) SA.Clicked(button) end)
    f:SetScript("OnUpdate", function(self, el)
        -- the list closes once the mouse is off both
        if d:IsShown() and not self.hover and not (self.IsMouseOver and self:IsMouseOver()) and not (d.IsMouseOver and d:IsMouseOver()) then
            SA.Open(false)
        end
        if self.hover or self.dragging or self.pinned or d:IsShown() then self.age = math.min(self.age or 0, SA.SHOW) self:SetAlpha(1) return end
        self.age = (self.age or 0) + el
        local a = self.age
        if a < 0.3 then self:SetAlpha(a / 0.3)
        elseif a < SA.SHOW then self:SetAlpha(1)
        elseif a < SA.SHOW + SA.FADE then self:SetAlpha(1 - (a - SA.SHOW) / SA.FADE)
        else self:Hide() SA.Flush() end
    end)
    f:Hide()
    return f
end

-- the bar's words: one alert in full; several as counts ("new prices  2 SELL  1 BUY") and the gold
function SA.Fill(list)
    toast = toast or Build()
    SA.frame = toast
    toast.list = list
    local wolf = FT.C("accent", L["WOLF"]) .. "  "
    local total = 0
    for _, x in ipairs(list) do total = total + (x.gold or 0) end
    if #list == 1 then
        local a = list[1]
        local qty = (a.qty and a.qty > 1) and FT.C("dim", " ×" .. FT.Num(a.qty)) or ""
        toast.name:SetText(wolf .. FT.C(TAG_COLOR[a.tag] or "up", a.tag) .. "  " .. (FT.Name(a.id) or "?") .. qty)
        toast.right:SetText(RightOf(a))
    else
        local sells, buys, other = 0, 0, 0
        for _, x in ipairs(list) do
            if x.tag == L["SELL"] or x.tag == L["SELL?"] then sells = sells + 1
            elseif x.tag == L["BUY"] then buys = buys + 1
            else other = other + 1 end
        end
        local bits = { wolf .. FT.C("dim", L["new prices"]) }
        if sells > 0 then bits[#bits + 1] = FT.C("accent", string.format(L["%d SELL"], sells)) end
        if buys > 0 then bits[#bits + 1] = FT.C("up", string.format(L["%d BUY"], buys)) end
        if other > 0 then bits[#bits + 1] = FT.C("dim", string.format(L["%d more"], other)) end
        toast.name:SetText(table.concat(bits, "  "))
        toast.right:SetText(total > 0 and FT.C("up", "+" .. Money(total)) or "")
    end
    local d = toast.drop
    for i, r in ipairs(d.rows) do
        local a = list[i]
        r.a = a
        if a then
            r.icon:SetTexture(IconOf(a.id))
            r.tag:SetText(FT.C(TAG_COLOR[a.tag] or "up", a.tag))
            local qty = (a.qty and a.qty > 1) and FT.C("dim", " ×" .. FT.Num(a.qty)) or ""
            r.name:SetText((FT.Name(a.id) or "?") .. qty .. (a.strong and a.buy and FT.C("up", "  " .. L["strong"]) or ""))
            r.right:SetText(RightOf(a))
            r:Show()
        else
            r:Hide()
        end
    end
    local shown = math.min(#list, ROWS)
    d:SetHeight(6 + shown * ROW_H + 20)
    d.more = #list > ROWS and (#list - ROWS) or nil
    if d.more then d.hint:SetText(string.format(L["and %d more in Wolf"], d.more) .. "  ·  " .. L["right-click: not today"])
    else d.hint:SetText(L["click a row: that item · right-click: not today"]) end
end

function SA.Open(open)
    if not toast then return end
    toast.drop:SetShown(open and true or false)
end

-- show what's waiting, when it may be shown and nothing's on screen
function SA.Flush()
    if #pending == 0 or not On() then return end
    if toast and toast:IsShown() then return end
    if not SA.CanShow() then return end
    local s = Store()
    if not s then return end
    local list = {}
    for _, a in ipairs(pending) do
        if not s.hide[a.id] and (Held(a.id) > 0 or a.watched or a.buy or a.kind == "undercut") then list[#list + 1] = a end
    end
    wipe(pending)
    if #list == 0 then return end
    local rank = SA.RANK
    table.sort(list, function(a, b)
        if (a.buy or false) ~= (b.buy or false) then return not a.buy end -- sells first
        if rank[a.kind] ~= rank[b.kind] then return (rank[a.kind] or 99) < (rank[b.kind] or 99) end
        return (a.worth or 0) > (b.worth or 0)
    end)
    SA.Fill(list)
    toast.age, toast.hover = 0, false
    SA.Open(false)
    toast:SetAlpha(0)
    toast:Show()
    FT.Fire("FT_SELL_ALERT", #list)
end

function SA.Clicked(button)
    if not toast then return end
    if toast.dragged and GetTime() - toast.dragged < 0.3 then return end -- the end of a drag, not a click
    if toast.pinned then
        -- placing it (Settings): any click and it's done, where it is
        toast.pinned = false
        toast:SetFrameStrata("HIGH")
        toast:Hide()
        SA.Flush()
        return
    end
    local list = toast.list or {}
    if button == "RightButton" then
        -- not today: these stay quiet until tomorrow
        local s, day = Store(), Today()
        for _, a in ipairs(list) do s.hide[a.id] = day end
        toast:Hide()
        SA.Flush()
        return
    end
    toast:Hide()
    OpenItem(list[1])
    SA.Flush()
end
function SA.Pending() return pending end

-- (Update 168, Jay's pick from the sweep: "Say in chat when you are undercut" went to a quiet log nobody saw) an auction
-- of yours undercut: a row in this pop-up - UNDERCUT, how far under, yours and theirs - once a day an item, first in
-- the list. a: the auction ({ itemID, unit, qty, link }); low: the cheapest now
function SA.Undercut(a, low)
    if not (On() and a and a.itemID and a.unit and low and low < a.unit) then return end
    local s = Store()
    if not s then return end
    -- (Update 170: an undercut is said once a day an item, apart from the market's calls)
    s.under = s.under or {}
    local day = Today()
    if s.under[a.itemID] == day or s.hide[a.itemID] then return end
    s.under[a.itemID] = day
    local pct = math.floor((1 - low / a.unit) * 100 + 0.5)
    for _, p in ipairs(pending) do if p.id == a.itemID then return end end
    pending[#pending + 1] = { id = a.itemID, kind = "undercut", tag = L["UNDERCUT"], right = "-" .. math.max(1, pct) .. "%",
        qty = a.qty, held = a.qty, worth = (a.unit - low) * (a.qty or 1),
        line = L["yours %s, the cheapest now %s"]:format(Money(a.unit), Money(low)) }
    FT.Debounce("sellAlertsFlush", 1, SA.Flush)
end

-- (Update 148) Settings > Alerts > "Move it": a sample that stays until you click it, above Wolf's window, to drag where
-- you want the alerts; "Reset": back to the top center (Update 170)
function SA.Place()
    SA.Fill({ { id = 13463, kind = "spike", tag = L["SELL"], right = "+22%", gold = 180000, qty = 10, line = "" } })
    toast.name:SetText(L["Drag me where you want it · click when done"])
    toast.pinned, toast.age, toast.hover = true, 0, false
    SA.Open(false)
    toast:SetFrameStrata("DIALOG")
    toast:SetAlpha(1)
    toast:Show()
end
function SA.ResetPlace()
    local s = Store()
    if s then s.pos, s.bar = nil, nil end
    if toast then toast.Place() end
end
