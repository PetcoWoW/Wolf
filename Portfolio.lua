-- Wolf: what your characters own (bags, bank, mail) and what it's worth at market prices.
-- Written for Wolf (Dec 2026, the standalone rewrite).
local ADDON, FT = ...

local L = FT.L
local P = {}
FT.Port = P

-- What's held, read once until your things or the sources change:
-- itemID -> { id, total, chars = { [name] = { bags, bank, mail, post } } }
local held, heldUntil = nil, nil
local function Forget() held = nil end
FT.On("FT_INVENTORY_CHANGED", Forget)
FT.On("FT_SOURCES_CHANGED", Forget)

-- (Update 190, a player: "i updated ah scan and its showing value of an item lower than its selling on ah") what's
-- kept below was made again only when the market's list was a new one - and a scan of your items, a search or another
-- Wolf's prices change that list in place, so Holdings kept the old value. Now by this number: it goes up when the
-- price of something you hold moved, or a scan ended. (Not in the middle of a scan or an hour of prices: once, after)
local moved, rev = {}, 0
local function Rev()
    if next(moved) == nil then return rev end
    if FT.Feed and FT.Feed.Taking and FT.Feed.Taking() or FT.Scanner and FT.Scanner.mode == "full" then return rev end
    for id in pairs(moved) do
        if held and held[id] then rev = rev + 1 break end
    end
    wipe(moved)
    return rev
end
FT.On("FT_SCAN_DONE", function() rev = rev + 1 end)
P.Rev = Rev

local TRANSIT_DAYS = 30
-- (Update 161) a mailbox's reading as it stands now: a letter's items leave it the day the letter expires (its lots,
-- G.ScanMail); returns the counts and when the next lot expires. A reading from before 161 (no lots) as it was.
local function MailNow(inv, now)
    if not (inv.mailT and inv.mail) then return nil, nil end
    local lots = inv.mailLots
    if type(lots) ~= "table" then return inv.mail, nil end
    local nextExp
    for id, list in pairs(lots) do
        local n = 0
        for i = #list, 1, -1 do
            local l = list[i]
            if (l[2] or 0) <= now then table.remove(list, i)
            else
                n = n + l[1]
                if not nextExp or l[2] < nextExp then nextExp = l[2] end
            end
        end
        if #list == 0 then lots[id] = nil end
        if (inv.mail[id] or 0) > n then inv.mail[id] = n > 0 and n or nil end
    end
    for id in pairs(inv.mail) do if not lots[id] then inv.mail[id] = nil end end
    return inv.mail, nextExp
end
P.MailNow = MailNow

-- (Update 161) where each character's reading of a place came from, when not Wolf's own: name -> place -> "Bagnon"
local fromAddon = {}
P.FromAddon = function() return fromAddon end

local function Gather()
    local items, now = {}, time()
    heldUntil = nil
    wipe(fromAddon)
    local function Count(name, id, n, where)
        if type(id) ~= "number" or type(n) ~= "number" or n <= 0 then return end
        local item = items[id] or { id = id, total = 0, chars = {} }
        items[id] = item
        local char = item.chars[name] or { bags = 0, bank = 0, mail = 0, post = 0 }
        item.chars[name] = char
        item.total, char[where] = item.total + n, char[where] + n
    end
    -- (Update 161) Bagnon's: only where Wolf has no reading of its own (FT.BagAddons), only what the AH trades
    local bag = FT.BagAddons and FT.BagAddons.On() and FT.BagAddons.ByName() or {}
    local used = {}
    local function FromBag(name, place, counts)
        fromAddon[name] = fromAddon[name] or {}
        fromAddon[name][place] = "Bagnon"
        for id, n in pairs(counts) do
            if FT.BagAddons.Tradable(id) then Count(name, id, n, place) end
        end
    end
    -- each of this side's characters, as last read (what's soulbound was left out); its mail once it was read
    local mailFromBag = {}
    for guid, char in pairs(FT.db.chars) do
        local inv = FT.db.inv[guid]
        if type(char) == "table" and not char.forgot and FT.SameSide(char.side) then
            local name = char.name or "?"
            local b = bag[name:lower()]
            if b then used[name:lower()] = true end
            inv = type(inv) == "table" and inv or {}
            local mail, nextExp = MailNow(inv, now)
            if nextExp and (not heldUntil or nextExp < heldUntil) then heldUntil = nextExp end
            local places = { bags = inv.bags, bank = inv.bank, mail = mail }
            local mine = guid == FT.charKey
            if b and not mine then
                -- no reading of its own; or its bank read with Classic's numbers (before 161) where Bagnon has Forever's
                if not inv.bags then FromBag(name, "bags", b.data.bags); places.bags = nil end
                if b.data.hasBank and (not inv.bank or inv.bankV ~= 2) then FromBag(name, "bank", b.data.bank); places.bank = nil end
                if b.data.hasMail and not mail then FromBag(name, "mail", b.data.mail); places.mail = nil; mailFromBag[name] = true end
            end
            for _, where in ipairs({ "bags", "bank", "mail" }) do
                for id, n in pairs(places[where] or {}) do Count(name, id, n, where) end
            end
        end
    end
    -- characters only Bagnon has seen
    for key, b in pairs(bag) do
        if not used[key] then
            local name = b.name
            FromBag(name, "bags", b.data.bags)
            if b.data.hasBank then FromBag(name, "bank", b.data.bank) end
            if b.data.hasMail then FromBag(name, "mail", b.data.mail); mailFromBag[name] = true end
        end
    end
    -- sent to one of yours and not in its mailbox as read yet: still yours, on its way
    for _, sent in ipairs(FT.db.transit or {}) do
        -- (Update 161) a letter not seen arriving in 30 days would have come back: no longer on its way; mail Bagnon
        -- counts for that character already has it (Bagnon adds what you send to your alts)
        if FT.SameSide(sent.side) and (not sent.t or now - sent.t <= TRANSIT_DAYS * 86400) and not mailFromBag[sent.toName or "?"] then
            for id, n in pairs(sent.items or {}) do Count(sent.toName or "?", id, n, "post") end
        end
    end
    return items
end

function P.Holdings()
    if held and heldUntil and time() >= heldUntil then held = nil end
    held = held or Gather()
    return held
end

-- gold in a character's mailbox (its last reading) and on its way there from your other characters
function P.MailGold(guid)
    local inv = FT.db.inv[guid]
    local g = inv and inv.mailT and inv.mailGold or 0
    for _, x in ipairs(FT.db.transit or {}) do
        if x.to == guid then g = g + (x.gold or 0) end
    end
    return g
end

function P.EachHolding(fn)
    for itemID in pairs(P.Holdings()) do fn(itemID) end
end

function P.Count(itemID)
    local h = P.Holdings()[itemID]
    return h and h.total or 0
end

-- (91.1, Jay: "it's showing things that they don't actually have in their bags as if they had it") what this
-- character can use now: its bags and bank (the game's count) and its own mailbox (its last reading). What your
-- other characters hold, or what's on its way to them, is theirs: said apart (P.Away), never counted as yours here.
function P.Here(itemID)
    if not itemID then return 0 end
    local n = FT.ItemCount(itemID, true) or 0
    local inv = FT.charKey and FT.db.inv and FT.db.inv[FT.charKey]
    if inv and inv.mailT and inv.mail then n = n + (inv.mail[itemID] or 0) end
    return n
end
-- what your other characters hold of it (bags, bank, mail, on its way to them)
function P.Away(itemID)
    if not itemID then return 0 end
    local total = P.Count(itemID)
    local inv = FT.charKey and FT.db.inv and FT.db.inv[FT.charKey]
    local mine = 0
    if inv then
        mine = (inv.bags and inv.bags[itemID] or 0) + (inv.bank and inv.bank[itemID] or 0)
            + ((inv.mailT and inv.mail and inv.mail[itemID]) or 0)
        -- (Update 187) and what's on its way to this one
        for _, x in ipairs(FT.db.transit or {}) do
            if x.to == FT.charKey then mine = mine + (x.items and x.items[itemID] or 0) end
        end
    end
    return math.max(0, total - mine)
end
function P.AwayText(itemID)
    local n = P.Away(itemID)
    return n > 0 and FT.C("dim", " " .. string.format(L["(%s on your other characters)"], FT.Num(n))) or ""
end

-- gold of this side's characters
function P.Gold()
    local total, seen = 0, {}
    if FT.charKey then
        total = GetMoney()
        seen[FT.charKey] = true
    end
    local names = {}
    for guid, c in pairs(FT.db.chars) do
        if FT.SameSide(c.side) and not c.forgot then
            names[(c.name or "?"):lower()] = true
            if not seen[guid] and type(c.money) == "number" then
                total = total + c.money
                seen[guid] = true
            end
        end
    end
    -- in mailboxes and on the way between your characters (a bank alt's gold before it opens the mailbox)
    for guid, c in pairs(FT.db.chars) do
        if FT.SameSide(c.side) and not c.forgot then total = total + P.MailGold(guid) end
    end
    -- (Update 161) the gold of characters only Bagnon has seen
    if FT.BagAddons and FT.BagAddons.On() then
        for key, b in pairs(FT.BagAddons.ByName()) do
            if not names[key] and b.data.money then total = total + b.data.money end
        end
    end
    return total
end

-- (Update 82, the audit; Update 131, Jay's audit: "what are we doing here?") the one call on something you hold,
-- wherever it shows (Today, Holdings, the Sell view). Three systems used to tag a row on their own (the brain's holder
-- call, the old rulebook's sell, the Wolf's-buy exit with its "sell from" price); now one, in this order: a vendor pays
-- more; falling for a reason (the engine); a pile too big to sell at once; a buy the engine backs; else nothing.
-- -> signal, strength, reason, label
function P.HeldCall(id, s, total)
    -- (Update 84) the auction house is the wrong place for it (gray, a vendor's goods, quest, conjured): no call
    if FT.Tradeable and not FT.Tradeable(id) then return nil, 0, nil, nil end
    local price = s and s.price
    -- (Update 170, AuctionMaster's sell advice) what selling really brings: the auction house after its cut and the
    -- deposits lost until it sells (19 for an item that sells 1 time in 20), against a vendor and disenchanting.
    -- The auction house only where it brings 1 silver more than a vendor; under 70% of its usual price: hold it
    local x = FT.Sales and FT.Sales.Expect and price and FT.Sales.Expect(id, price, 1)
    if x and x.advice == "vendor" and (x.vendor or 0) > 0 then
        local why = FT.Sales.WhyText(x.why)
        return "VENDOR", 2, why and (L["A vendor pays more"] .. ": " .. why) or L["A vendor pays more than the auction house after its cut"], nil
    end
    if x and x.advice == "disenchant" then
        local why = FT.Sales.WhyText(x.why)
        return "DE", 2, L["Disenchanting brings more than selling it"] .. (why and (": " .. why) or ""), L["DISENCHANT"]
    end
    -- (Update 187) bought on Wolf's call: its plan is the call - keep it to its price, or sell it now
    local SA = FT.SellAlerts
    local line, plan
    if SA and SA.PlanLine then line, plan = SA.PlanLine(id) end
    if plan then return plan.how and "SELL" or "HOLD", plan.how and 2 or 1, line, nil end
    local c = FT.Engine and FT.Engine.Call(id)
    if c and (c.trap or (c.tag or ""):find("^group_")) then return "WATCH", 2, c.plain, L["FALLING"] end
    total = total or P.Count(id)
    local pile = price and FT.SellDown and FT.SellDown.Pile(id, total, price)
    if pile then
        return "SELL", 1, string.format(L["Sell a few a day for about %d days: all at once would drop the price"], math.min(30, math.ceil(pile.days))), L["SELL DOWN"]
    end
    if c and c.verdict == "BUY" then return "BUY", 1, c.plain, L["ADD MORE"] end
    return "OWN", 0, c and c.market and c.plain or nil, nil
end

-- (Update 170, the update audit: Sell yours said SELL on everything a vendor didn't pay more for, while the tooltip and
-- Sessions said KEEP) what to do with something you hold, the one way: the sell alerts' call first (SELL, with why),
-- then the Holdings call (VENDOR, DISENCHANT, SELL DOWN, FALLING); else KEEP. -> signal, label, reason
function P.WhatToDo(id, s)
    local a = FT.SellAlerts and FT.SellAlerts.CallFor and FT.SellAlerts.CallFor(id)
    if a and not a.buy then return "SELL", a.tag, a.line end
    local sig, _, reason, label = P.HeldCall(id, s or (FT.An and FT.An.Stats(id)))
    if sig == "VENDOR" or sig == "DE" or sig == "WATCH" or sig == "SELL" then return sig, label, reason end
    return "HOLD", nil, reason
end

-- What's held that has a price, the most valuable first: { id, qty, price, value, ch7, stats, signal, strength,
-- reason, label, chars }; then what it's all worth, and what it was worth a week ago (by each one's week change)
-- (Update 170, Jay's "script ran too long") a dozen pages and the brain ask for these rows, and each ask read every
-- holding's stats - all your characters' bags, banks and mail; with stats ten minutes old, every holding's 60 days of
-- history at once. Kept now until what you hold, the prices or your settings change (a minute at most). Read them,
-- never change them.
local rowsMemo = {}
FT.On("FT_SETTINGS_CHANGED", function() rowsMemo.rows = nil end)
for _, ev in ipairs({ "FT_OWNED_CHANGED", "FT_AH_BOUGHT", "FT_JOURNAL_CHANGED", "FT_WATCH_CHANGED" }) do
    FT.On(ev, function() rowsMemo.rows = nil end)
end
function P.Rows()
    local h, m = P.Holdings(), FT.Market and FT.Market.Rows and FT.Market.Rows()
    local c = rowsMemo
    local v = Rev()
    if c.rows and c.h == h and c.m == m and c.v == v and GetTime() - c.at < 60 then return c.rows, c.worth, c.weekAgo end
    local rows, worth, weekAgo = P.RowsNow()
    c.rows, c.worth, c.weekAgo, c.h, c.m, c.v, c.at = rows, worth, weekAgo, h, m, v, GetTime()
    return rows, worth, weekAgo
end
function P.RowsNow()
    local rows, worth, weekAgo = {}, 0, 0
    for id, item in pairs(P.Holdings()) do
        local stats = FT.An.Stats(id)
        -- (Update 137) what it's counted at: the trust ladder's (P.UnitValue), never a lone listing; listed: the ask
        local price = P.UnitValue(id, stats)
        if price then
            local row = { id = id, qty = item.total, price = price, listed = stats.price, value = price * item.total, ch7 = stats.ch7,
                stats = stats, chars = item.chars }
            row.signal, row.strength, row.reason, row.label = P.HeldCall(id, stats, item.total)
            rows[#rows + 1] = row
            worth = worth + row.value
            weekAgo = weekAgo + (row.ch7 and row.value / (1 + row.ch7) or row.value)
        end
    end
    table.sort(rows, function(a, b) return a.value > b.value end)
    return rows, worth, weekAgo
end

-- (Update 74, the rulebook 14) an item's share of what you're worth (items + listings + gold); nil under 100g in all
-- (a new character's few items aren't "a concentrated bet"). Worked out once per price update.
local shareFor, shareTotal, shareBy
local shareV, shareAt = 0, 0
function P.Share(id)
    local rows = FT.Market and FT.Market.Rows and FT.Market.Rows()
    if shareFor ~= rows or not shareBy or (shareV ~= Rev() and GetTime() - shareAt > 10) then
        shareFor, shareBy, shareV, shareAt = rows, {}, Rev(), GetTime()
        -- (Update 187) of all you own: your other characters' gold and what's listed too (a bank alt's 5,000g was left out,
        -- and 20g of cloth was "a third of your worth")
        shareTotal = P.Worth()
        for _, x in ipairs((P.Rows())) do shareBy[x.id] = x.value end
    end
    if not (shareTotal and shareTotal >= 1000000 and shareBy[id]) then return nil end
    return shareBy[id] / shareTotal
end
FT.On("FT_INVENTORY_CHANGED", function() shareBy = nil end)

---------------------------------------------------------------------------
-- What you own, at every price update (v0.42): a snapshot each time new prices come in (Blizzard's with a reload,
-- your scans, a guild member's scan). { t = the prices' time, v = items + listings + gold, at = when it was taken,
-- move = what those prices did }, the last 48 per side. Today shows what the last one did to your worth.
---------------------------------------------------------------------------
local SNAPS = 48

local function PricesTime()
    local scanT = FT.ScanTime and FT.ScanTime() or nil
    local apiT = FT.Feed and FT.Feed.On() and FT.Feed.Time() or nil
    local t = math.max(scanT or 0, apiT or 0)
    return t > 0 and t or nil
end

-- (Update 132, Midas's lesson: your money says what it's really worth) an item a vendor sells - any amount, to
-- anyone - is worth what a vendor pays you for it: its auction house listings are asks that rarely sell (a stack of
-- throwing knives "worth" 2g each made a fortune that wasn't). Only your own sales can prove more: the best you sold
-- one for in your journal, never over today's price
local proven, provenOK = {}, false
FT.On("FT_JOURNAL_CHANGED", function() provenOK = false end)
local function Proven(id)
    if not provenOK then
        provenOK = true
        wipe(proven)
        local evs = FT.Journal and FT.Journal.Events and FT.Journal.Events() or {}
        local from = time() - 30 * 86400
        for _, e in ipairs(evs) do
            if e.k == "S" and e.id and e.t >= from and (e.q or 0) > 0 then
                local unit = e.v / e.q
                if unit > (proven[e.id] or 0) then proven[e.id] = unit end
            end
        end
    end
    return proven[id]
end
-- (Update 137, Jay: "are they actually selling for 30 gold, or some guy just put it up for 30 gold?") everything
-- else: Wolf's one trust ladder (FT.Worth): what it really sold for; a listing only where that market is real; a
-- gray, a lone listing or gear nobody bought: what a vendor pays (or what it disenchants into); never over three times
-- its month's usual price. Today and Holdings both count with this, so they say the same.
function P.UnitValue(id, s)
    if FT.VendorItem and FT.VendorItem(id) then
        s = s or FT.An.Stats(id)
        local price = s and s.price
        local v = FT.VendorSell and FT.VendorSell(id) or 0
        local p = Proven(id)
        if p and price and p > v then return math.min(p, price) end
        return v > 0 and v or nil
    end
    local v = FT.Worth(id)
    return (v and v > 0) and v or nil
end
-- what share of a listing is likely to sell: its sell-through, as the robot reads it (a busy material keeps most of
-- its value, a slow listing much less); unknown: 60%
local function SellOdds(id)
    local r = FT.Feed and FT.Feed.Read and FT.Feed.Read(id)
    if r and r.thru then return math.max(0.3, math.min(1, r.thru + 0.2)) end
    return 0.6
end
P.SellOdds = SellOdds

-- your listings on the auction house (not sold yet): posting moves an item there, it stays yours. (Update 132) each
-- counted at what it's worth (above) times the odds it sells
function P.ListedWorth()
    local total = 0
    if not (FT.Owned and FT.Owned.List) then return 0 end
    local function Add(list)
        for _, b in ipairs(list) do
            if b.itemID and not b.sold then
                local v = P.UnitValue(b.itemID)
                if v then total = total + v * (b.qty or 1) * SellOdds(b.itemID) end
            end
        end
    end
    Add((FT.Owned.List()))
    -- (Update 161) and what your other characters have listed (their last visit)
    if FT.Owned.OthersLive then Add(FT.Owned.OthersLive()) end
    return total
end

-- (Update 187) auctions that ended and whose letters aren't opened yet (FT.Owned.InMail): the goods at the same odds a listing
-- has, the gold of the sold ones after the cut. -> goods' worth, gold
function P.InMail()
    if not (FT.Owned and FT.Owned.InMail) then return 0, 0 end
    local goods, sold = FT.Owned.InMail()
    local g, s = 0, 0
    for _, x in ipairs(goods) do
        local v = P.UnitValue(x.a.itemID)
        if v then g = g + v * (x.a.qty or 1) * SellOdds(x.a.itemID) end
    end
    for _, x in ipairs(sold) do s = s + x.a.unit * (x.a.qty or 1) * (1 - FT.Cut()) end
    return g, s
end

-- items (bags, bank, mail, on the way), listings and gold: what Today's "Everything you own" says. (Update 161) The
-- items' part is worked out once per holdings and prices (Today, Holdings and the share math all ask for it)
local itemsMemo = {}
FT.On("FT_JOURNAL_CHANGED", function() itemsMemo.h = nil end)
local function ItemsWorth()
    local h = P.Holdings()
    local m = FT.Market and FT.Market.Rows and FT.Market.Rows()
    local r = Rev()
    if itemsMemo.h == h and itemsMemo.m == m and itemsMemo.r == r and itemsMemo.v then return itemsMemo.v end
    local total = 0
    for id, x in pairs(h) do
        local v = P.UnitValue(id)
        if v then total = total + v * x.total end
    end
    itemsMemo.h, itemsMemo.m, itemsMemo.r, itemsMemo.v = h, m, r, total
    return total
end
function P.Worth()
    local goods, sold = P.InMail()
    return ItemsWorth() + P.ListedWorth() + goods + sold + P.Gold()
end

-- (Update 161, Jay: "people ask how do I have so much gold in my holdings?") what it would really bring if you sold
-- it all this week: of each item no more than the whole server buys in 7 days at its price, the rest at what a vendor
-- pays (a pile 13 days deep doesn't sell this week); items with no sales seen at their price, as counted. Listings
-- and gold as they are. Returns the total, and the item that makes most of the gap: { id, qty, days, gap }.
local WEEK = 7
function P.WeekWorth()
    local total, worst = 0, nil
    for _, r in ipairs((P.Rows())) do
        local rate = FT.Sales and FT.Sales.Rate and FT.Sales.Rate(r.id)
        local perDay = rate and tonumber(rate.perDay) or 0
        if perDay > 0 then
            local cap = math.max(1, math.floor(perDay * WEEK))
            local sells = math.min(r.qty, cap)
            local vendor = FT.VendorSell and FT.VendorSell(r.id) or 0
            local v = sells * r.price + (r.qty - sells) * math.min(vendor, r.price)
            total = total + v
            local gap = r.value - v
            if gap > 0 and (not worst or gap > worst.gap) then
                worst = { id = r.id, qty = r.qty, days = r.qty / perDay, gap = gap }
            end
        else
            total = total + r.value
        end
    end
    local goods, sold = P.InMail()
    return total + P.ListedWorth() + goods + sold + P.Gold(), worst
end

function P.Snaps()
    if not FT.db then return {} end
    FT.db.worthLog = FT.db.worthLog or {}
    local key = FT.sideKey or "?"
    FT.db.worthLog[key] = FT.db.worthLog[key] or {}
    return FT.db.worthLog[key]
end

-- What you did today, at the prices of the moment: loot, gold, buys, crafts, sales (a price update is not in it).
-- { day, v } per side; a new day starts again from 0.
function P.Played()
    if not (FT.db and FT.sideKey) then return 0 end
    FT.db.worthPlay = FT.db.worthPlay or {}
    local x = FT.db.worthPlay[FT.sideKey]
    if not x or x.day ~= FT.Day() then return 0 end
    return x.v or 0
end

local function AddPlayed(d)
    FT.db.worthPlay = FT.db.worthPlay or {}
    local x = FT.db.worthPlay[FT.sideKey]
    if not x or x.day ~= FT.Day() then
        x = { day = FT.Day(), v = 0 }
        FT.db.worthPlay[FT.sideKey] = x
    end
    x.v = x.v + d
end

-- which readings the worth is made of: a character, bank or mailbox read for the first time adds what was already
-- there, which is not something you picked up
local function Readings()
    local k = 0
    for guid, inv in pairs(FT.db.inv or {}) do
        local c = FT.db.chars[guid]
        if c and FT.SameSide(c.side) and type(inv) == "table" then
            k = k + 1 + (inv.bankT and 1000 or 0) + (inv.mailT and 1000000 or 0)
        end
    end
    return k
end

-- What you hold, counted (items with listings, and gold): what changed since the last count, at the prices of now,
-- is what you picked up or spent. Kept in memory only: the first count after a login is the starting point.
local basket
local function Count()
    local items = {}
    for id, h in pairs(P.Holdings()) do items[id] = h.total end
    if FT.Owned and FT.Owned.List then
        for _, b in ipairs((FT.Owned.List())) do
            if b.itemID and not b.sold then items[b.itemID] = (items[b.itemID] or 0) + (b.qty or 1) end
        end
    end
    return { items = items, gold = P.Gold(), k = Readings() }
end

local function TrackPlay()
    local now = Count()
    local before = basket
    basket = now
    if not before or before.k ~= now.k then return end
    local d = now.gold - before.gold
    for id, n in pairs(now.items) do
        local was = before.items[id] or 0
        if n ~= was then
            local s = FT.An.Stats(id)
            if s and s.price then d = d + (n - was) * s.price end
        end
    end
    for id, was in pairs(before.items) do
        if not now.items[id] then
            local s = FT.An.Stats(id)
            if s and s.price then d = d - was * s.price end
        end
    end
    d = math.floor(d)
    if d ~= 0 then AddPlayed(d) end
end
P.TrackPlay = TrackPlay

-- A snapshot is taken when new prices come in; its `move` is what those prices did (the worth just before them
-- is kept up to date as your bags and gold change, so what you picked up meanwhile is not counted as a move).
function P.Snapshot()
    if not (FT.db and FT.sideKey) then return end
    TrackPlay()
    local t = PricesTime()
    if not t then return end
    local list = P.Snaps()
    local last = list[#list]
    local v = math.floor(P.Worth())
    if v <= 0 then return end
    local k = basket and basket.k
    if last and last.t == t then
        -- the same prices: your things changed (counted above), not the prices
        last.v, last.at, last.k = v, time(), k
    elseif last and last.t > t then
        return -- older prices than the last snapshot's (a reload before the newest arrived): nothing to say
    else
        list[#list + 1] = { t = t, v = v, at = time(), k = k, move = (last and last.k == k) and (v - last.v) or nil }
        while #list > SNAPS do table.remove(list, 1) end
    end
    -- (Update 74) a day's last worth, 60 days: Today's week and its line of your gold over time
    do
        FT.db.worthDaily = FT.db.worthDaily or {}
        -- (Update 75) no seeding from older snapshots: they were often counted another way (other characters, other
        -- items), which drew a false fall on Today. 74's seeded days are dropped once; the days start from here.
        if not FT.db.worthDaily75 then FT.db.worthDaily, FT.db.worthDaily75 = {}, true end
        local d = FT.db.worthDaily[FT.sideKey]
        if not d then
            d = {}
            FT.db.worthDaily[FT.sideKey] = d
        end
        d[FT.Day()] = v
        for day in pairs(d) do if day < FT.Day() - 60 then d[day] = nil end end
    end
    FT.Fire("FT_WORTH_CHANGED")
end

-- the last update's move, the move since about a day ago (nil when there's nothing to compare) and the newest snapshot
function P.WorthMoves()
    local list = P.Snaps()
    local n = #list
    if n == 0 then return nil end
    local now = list[n]
    local lastMove = now.move
    if lastMove == nil and n >= 2 and not now.k then lastMove = now.v - list[n - 1].v end -- a v0.42 snapshot
    local dayAgo
    for i = n - 1, 1, -1 do
        dayAgo = list[i]
        if now.t - list[i].t >= 20 * 3600 then break end
    end
    return lastMove, dayAgo and (now.v - dayAgo.v) or nil, now
end

-- (Update 74) your worth a week ago (the closest day 7+ days back; else the oldest of 2+ days back): the change,
-- and over how many days (nil: too new)
function P.WeekMove()
    local d = FT.db and FT.db.worthDaily and FT.db.worthDaily[FT.sideKey]
    if not d then return nil end
    local today = FT.Day()
    local now = d[today]
    if not now then return nil end
    local best
    for day in pairs(d) do
        if day <= today - 7 and (not best or day > best) then best = day end
    end
    if not best then
        for day in pairs(d) do if day <= today - 2 and (not best or day < best) then best = day end end
    end
    if not best then return nil end
    return now - d[best], today - best
end

FT.On("FT_MARKET_READY", function() FT.Debounce("worthSnap", 3, P.Snapshot) end)
FT.On("FT_SCAN_DONE", function() FT.Debounce("worthSnap", 3, P.Snapshot) end)
-- your things change (loot, mail, a buy, a craft, a listing, gold): the worth follows, and Today and You with it
local function Track() FT.Debounce("worthSnap", 2, P.Snapshot) end
FT.On("FT_INVENTORY_CHANGED", Track)
FT.On("FT_OWNED_CHANGED", Track)
FT.On("PLAYER_MONEY", Track)

-- What today's holdings were worth on each of the last `days` days (14): { { t, value } }, oldest first. Each item
-- at its close that day (or the last before); before its first known day, at its first price (no false jump).
function P.History(days)
    days = days or 14
    local today = FT.Day()
    local first = today - days + 1
    local worth = {}
    for id, item in pairs(P.Holdings()) do
        local closes = FT.Hist.Daily(id, days + 3)
        local at, price = 1, closes[1] and closes[1].c
        for day = first, closes[1] and today or first - 1 do
            -- (the newest close on or before the day)
            while closes[at] and closes[at].day <= day do
                price, at = closes[at].c, at + 1
            end
            if price then worth[day] = (worth[day] or 0) + price * item.total end
        end
    end
    local out = {}
    for day = first, today do
        if worth[day] then out[#out + 1] = { t = FT.DayStart(day), value = worth[day] } end
    end
    return out
end

-- The group a holding goes in, for the Portfolio list: "gear" (armor and weapons that bind when equipped: can be
-- sold), "mat" (trade goods, reagents, gems, anything a recipe uses), "crafted" (what professions make, potions and
-- other consumables) or "other"
local groupOf = {}
function P.Group(id)
    local g = groupOf[id]
    if g then return g end
    local _, _, _, equipLoc, _, classID = FT.GetItemInfoInstant(id)
    local bind = select(14, FT.GetItemInfo(id))
    if (classID == 2 or classID == 4) and equipLoc and equipLoc ~= "" and equipLoc ~= "INVTYPE_NON_EQUIP_IGNORE" then
        g = (bind == 2 or bind == nil) and "gear" or "other"
        if bind == nil then return g end -- not loaded yet: asked again next time
    elseif classID == 7 or classID == 5 or classID == 3 or (FT.Craft and FT.Craft.UsedIn and FT.Craft.UsedIn(id)) then
        g = "mat"
    elseif classID == 0 or (FT.Craft and FT.Craft.ByOutput and FT.Craft.ByOutput(id)) then
        g = "crafted"
    else
        g = "other"
    end
    if classID then groupOf[id] = g end
    return g
end

-- Every character of this side (your bank alt too): gold, what its bags, bank and mail are worth, and when each
-- was last seen - a character counts only from its own logins, so an old "last seen" means old numbers.
-- { guid, name, classFile, current, gold, worth, seenT, bankT, mailT, moneyT }, the richest first
function P.Characters()
    local worth = {}
    for _, h in ipairs((P.Rows())) do
        for name, c in pairs(h.chars or {}) do
            worth[name] = (worth[name] or 0) + h.price * (c.bags + c.bank + c.mail + (c.post or 0))
        end
    end
    -- (Update 187) and what each has on the auction house, or in the letters of auctions that ended: the characters add up
    -- to what Holdings says you own
    local function Listed(guid, a)
        local c, v = guid and FT.db.chars[guid], a.itemID and not a.sold and P.UnitValue(a.itemID)
        if c and v then worth[c.name or "?"] = (worth[c.name or "?"] or 0) + v * (a.qty or 1) * SellOdds(a.itemID) end
    end
    local owed = {}
    if FT.Owned and FT.Owned.InMail then
        for _, a in ipairs((FT.Owned.List())) do Listed(FT.charKey, a) end
        for _, a in ipairs((FT.Owned.OthersLive())) do Listed(a.guid, a) end
        local goods, sold = FT.Owned.InMail()
        for _, x in ipairs(goods) do Listed(x.guid, x.a) end
        for _, x in ipairs(sold) do owed[x.guid] = (owed[x.guid] or 0) + x.a.unit * (x.a.qty or 1) * (1 - FT.Cut()) end
    end
    local out = {}
    local names = {}
    for guid, c in pairs(FT.db.chars) do
        if FT.SameSide(c.side) and not c.forgot then
            names[(c.name or "?"):lower()] = true
            local inv = FT.db.inv[guid] or {}
            local current = guid == FT.charKey
            local gold = (current and GetMoney() or (type(c.money) == "number" and c.money or 0)) + P.MailGold(guid) + (owed[guid] or 0)
            out[#out + 1] = {
                guid = guid, name = c.name or "?", classFile = c.classFile, current = current,
                gold = gold, worth = worth[c.name or "?"] or 0, seenT = current and time() or c.seenT,
                bankT = inv.bankT, mailT = inv.mailT, moneyT = c.moneyT,
            }
        end
    end
    -- (Update 161) and the ones only Bagnon has seen
    if FT.BagAddons and FT.BagAddons.On() then
        for key, b in pairs(FT.BagAddons.ByName()) do
            if not names[key] then
                out[#out + 1] = { guid = "bagnon:" .. b.name, name = b.name, gold = b.data.money or 0,
                    worth = worth[b.name] or 0, from = "Bagnon" }
            end
        end
    end
    for _, x in ipairs(out) do x.total = x.gold + x.worth end
    table.sort(out, function(a, b) return a.total > b.total end)
    return out
end

-- when each character was here last: at login and at logout
local function Seen()
    local me = FT.charKey and FT.db.chars[FT.charKey]
    if me then me.seenT = time() end
end
FT.On("FT_LOGIN", Seen)
FT.On("PLAYER_LOGOUT", Seen)

---------------------------------------------------------------------------
-- Sessions: a farming run (mining, herbs, a dungeon...) - everything you loot, what it's worth now, gold an hour.
-- Counted from the game's own loot lines (yours only: "You receive loot", items pushed into your bags, gold you
-- loot), so mail, auction buys and crafts never get in. (Update 141) And gold you trade: what a finished trade gave
-- you less what you gave (summons, portals, enchants sold in town). Survives a /reload or a relog. AFK pauses it.
---------------------------------------------------------------------------
local Ses = {}
FT.Session = Ses

-- 3725 -> "1 h 2 min"
function FT.Duration(secs)
    secs = math.floor(secs or 0)
    local h, m = math.floor(secs / 3600), math.floor((secs % 3600) / 60)
    if h > 0 then return string.format(L["%d h %d min"], h, m) end
    return string.format(L["%d min"], m)
end
local MAX_SAVED = 50
local MAX_KEPT = 120 -- (Update 187) ...and the best run of each place past those, up to this many in all
local RATE_AFTER = 600
Ses.RATE_AFTER = RATE_AFTER -- gold an hour shows from this many seconds into a session

-- the game's loot lines as patterns, from its own strings (any language): %s the item, %d how many
local function Pattern(fmt)
    if type(fmt) ~= "string" then return nil end
    local p = fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
    p = p:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
    return "^" .. p .. "$"
end
local lootPatterns
local function LootPatterns()
    if lootPatterns then return lootPatterns end
    lootPatterns = {}
    -- the "x5" ones first: the plain ones would match them too
    for _, key in ipairs({ "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "LOOT_ITEM_SELF", "LOOT_ITEM_PUSHED_SELF" }) do
        local p = Pattern(_G[key])
        if p then lootPatterns[#lootPatterns + 1] = p end
    end
    if #lootPatterns == 0 then
        lootPatterns = { "^You receive loot: (.+)x(%d+)%.$", "^You receive item: (.+)x(%d+)%.$", "^You receive loot: (.+)%.$", "^You receive item: (.+)%.$" }
    end
    return lootPatterns
end

-- (Update 112) "You create: [Thorium Bar]x5." -> itemID, 5: what you craft and smelt (Holdings: "Made")
local createPatterns
function Ses.ParseCreate(msg)
    if type(msg) ~= "string" then return nil end
    if not createPatterns then
        createPatterns = {}
        for _, key in ipairs({ "LOOT_ITEM_CREATED_SELF_MULTIPLE", "LOOT_ITEM_CREATED_SELF" }) do
            local p = Pattern(_G[key])
            if p then createPatterns[#createPatterns + 1] = p end
        end
        if #createPatterns == 0 then createPatterns = { "^You create: (.+)x(%d+)%.$", "^You create: (.+)%.$" } end
    end
    for _, p in ipairs(createPatterns) do
        local link, n = msg:match(p)
        if link then
            local id = FT.ItemIDFromLink(link) or tonumber(link:match("item:(%d+)"))
            if id then return id, tonumber(n) or 1 end
        end
    end
    return nil
end

-- "You receive loot: [Thorium Ore]x3." -> itemID, 3
function Ses.ParseLoot(msg)
    if type(msg) ~= "string" then return nil end
    for _, p in ipairs(LootPatterns()) do
        local link, n = msg:match(p)
        if link then
            local id = FT.ItemIDFromLink(link) or tonumber(link:match("item:(%d+)"))
            if id then return id, tonumber(n) or 1 end
        end
    end
    return nil
end

-- "You loot 1 Gold, 20 Silver, 5 Copper" (and your share of a group's) -> copper
local moneyPatterns
function Ses.ParseMoney(msg)
    if type(msg) ~= "string" then return 0 end
    if not moneyPatterns then
        moneyPatterns = {}
        for key, mult in pairs({ GOLD_AMOUNT = 10000, SILVER_AMOUNT = 100, COPPER_AMOUNT = 1 }) do
            local f = _G[key] or (key == "GOLD_AMOUNT" and "%d Gold") or (key == "SILVER_AMOUNT" and "%d Silver") or "%d Copper"
            moneyPatterns[#moneyPatterns + 1] = { f:gsub("%%d", "(%%d+)"), mult }
        end
    end
    local total = 0
    for _, p in ipairs(moneyPatterns) do
        local n = msg:match(p[1])
        if n then total = total + tonumber(n) * p[2] end
    end
    return total
end

-- what one is worth now: its market price - the same number as its tooltip and the Portfolio (FT.Price, the newest
-- of your scans, the Blizzard API and Auctionator) - else what a vendor pays when the auction house has none;
-- nil: no price anywhere yet (shown as such, never counted as 0 without saying so)
-- (v0.62) What an item really goes for, not what it's listed at. The prices are listings: on a thin market a
-- listing can sit at 30g for weeks while what sells goes for 12g. So: what it sold for (the price robot comparing
-- the auction house hour by hour, your own scans, your guild's) when sales were seen - never more than it's listed
-- at; with no sale seen on a thin market (under one a day) of patterns and gear, or only a couple listed, a
-- careful share of the listing - said so; never under what a vendor pays. info: { listed, sold, unproven }
local UNPROVEN = 0.6
local worthCache, worthFor = {}, nil
local WorthNow
function FT.Worth(itemID)
    -- (kept until new prices: drops, dungeons and sessions ask for the same items again and again)
    local rows = FT.Market.Rows()
    if worthFor ~= rows then worthCache, worthFor = {}, rows end
    local c = worthCache[itemID]
    if c then return c[1], c[2], c[3] end
    local v, via, info = WorthNow(itemID)
    worthCache[itemID] = { v, via, info }
    return v, via, info
end
FT.On("FT_PRICES_CHANGED", function() worthFor = nil end)
-- (Update 190) a new price of one item (FT.Hist): what it was worth is forgotten, and Holdings counts it again
function FT.PriceMoved(id)
    worthCache[id] = nil
    moved[id] = true
end
-- (a search of it, a scan: what it sells for may have moved too)
FT.On("FT_LIVE_UPDATED", function(id) if type(id) == "number" then FT.PriceMoved(id) end end)
FT.On("FT_SCAN_DONE", function() worthFor = nil end)

-- (v0.63) a gray (poor quality) item: vendor trash, whatever it's listed at. (Update 69) Known from Wolf's own item
-- data first (the game's cache doesn't know an item you haven't seen), then a gray the game told us about before,
-- then the game - asked to load what it doesn't know yet, so the next look knows
-- (Update 71) never asks the server: an item the game hasn't loaded is judged by the rest of the ladder
local RawQ = (C_Item and C_Item.GetItemQualityByID) or function(id) return select(3, GetItemInfo(id)) end
local function GetQ(id)
    if not FT.Cached(id) then return nil end
    return RawQ(id)
end
function FT.IsGray(itemID)
    if not itemID then return false end
    if FT.SRC_GRAY and FT.SRC_GRAY[itemID] then return true end
    local learned = FT.db and FT.db.gray
    if learned and learned[itemID] then return true end
    local r = FT.Market.Row(itemID)
    local q = r and r.q
    if q == nil then
        local ok, x = pcall(GetQ, itemID)
        q = ok and x or nil
        if r and type(q) == "number" and FT.Market.NoteQuality then FT.Market.NoteQuality(itemID, q) end
    end
    if q == 0 and FT.db then
        FT.db.gray = FT.db.gray or {}
        FT.db.gray[itemID] = true
    end
    return q == 0
end

-- (Update 69) One trust ladder for what an item is worth, everywhere (Drops, Spots, Dungeons, Craft it, Today, the
-- session): 1. what it really sold for; 2. what it's listed at - only when that market is real (sales seen, a few
-- sellers or a few listed, or close to its usual price); 3. what a vendor pays. Grays: always the vendor. Never above
-- three times its month's usual price, so one odd listing can't make an item worth 100g.
local TOO_HIGH, NEAR_USUAL = 3, 1.5
function WorthNow(itemID)
    local vendor = FT.VendorSell(itemID)
    local hasV = vendor and vendor > 0
    if FT.IsGray(itemID) then
        return hasV and vendor or nil, hasV and "vendor" or nil, nil
    end
    local listed, _, src, qty = FT.Price(itemID)
    if not listed or listed <= 0 then
        if hasV then return vendor, "vendor", nil end
        return nil, nil, nil
    end
    local usual, days = FT.Hist.Typical(itemID, 30)
    local capped
    if usual and listed > usual * TOO_HIGH then listed, capped = usual, true end
    local rate = FT.Sales.Rate(itemID)
    local sold = rate and (rate.sold or 0) >= 2 and rate.avgPrice or nil
    if sold and usual and sold > usual * TOO_HIGH then sold = usual end
    local v, info
    if sold then
        v, info = math.min(listed, sold), { listed = listed, sold = sold }
    else
        local l = FT.Hist.Latest(itemID)
        local sellers = l and l.sl
        local real = (rate and (rate.sold or 0) >= 1) or (sellers and sellers >= 2) or (qty or 0) >= 3
            or (usual and (days or 0) >= 5 and listed <= usual * NEAR_USUAL)
        local r = FT.Market.Row(itemID)
        local cls = r and r.cls
        local thin = not rate or (rate.perDay or 0) < 1
        -- (Update 69) gear, patterns and anything green or better sell one at a time, and anyone can list one at any
        -- price: a sale is the evidence, a listing never is. One sale seen: that. None: what it surely brings -
        -- what it disenchants into (its dust and essences at what they go for), else what a vendor pays.
        local q = r and r.q
        if q == nil then
            local ok, x = pcall(GetQ, itemID)
            q = ok and x or nil
        end
        -- (Update 183, Black Lotus at a vendor's 10s) not materials, consumables, reagents and gems, whatever their
        -- colour: those are traded by the stack. A green herb with no sales known (a price another Wolf sent) fell to
        -- the vendor - 179 of 1,213 of them did
        if cls == nil then cls = select(6, FT.GetItemInfoInstant(itemID)) end
        local goods = cls == 7 or cls == 0 or cls == 5 or cls == 3
        local oneOff = cls == 9 or cls == 2 or cls == 4 or (not goods and type(q) == "number" and q >= 2)
        local once = oneOff and rate and (rate.sold or 0) >= 1 and rate.avgPrice or nil
        -- (none this week: the month's, from the price robot)
        if oneOff and not once and FT.Feed and FT.Feed.Month then once = FT.Feed.Month(itemID) end
        if once and usual and once > usual * TOO_HIGH then once = usual end
        if once then
            v, info = math.min(listed, once), { listed = listed, sold = once }
        elseif oneOff then
            local de = FT.Enchant and FT.Enchant.Value and FT.Enchant.Value(itemID)
            if de and de > 0 and (not hasV or de > vendor) then
                -- (its materials' price after the AH's cut: said as a price before the cut, like every "ah" worth)
                return de / math.max(1 - FT.Cut(), 0.5), "ah", { listed = listed, unproven = true, de = true }
            end
            if hasV then return vendor, "vendor", { listed = listed, unproven = true } end
            return nil, nil, { listed = listed, unproven = true }
        elseif goods and (src == "soldout" or src == "soldfor" or src == "typical") then
            v, info = listed, { listed = listed }
        elseif goods and not real and FT.Feed and FT.Feed.Typical and FT.Feed.Typical(itemID) then
            -- (Update 183, RULE R14) a lone listing of a material: no more than its region's typical price, never a vendor's
            v, info = math.min(listed, (FT.Feed.Typical(itemID))), { listed = listed, unproven = true }
        elseif not real then
            -- a lone listing and no sale: the vendor's price is the honest one
            if hasV then return vendor, "vendor", { listed = listed, unproven = true } end
            v, info = listed * UNPROVEN, { listed = listed, unproven = true }
        elseif thin and (qty or 0) <= 2 then
            v, info = listed * UNPROVEN, { listed = listed, unproven = true }
        else
            v = listed
        end
    end
    if capped then info = info or {}; info.capped = usual end
    if hasV and vendor > v then return vendor, "vendor", info end
    return v, "ah", info
end

-- (Update 190) why Holdings counts it under what it's listed at, however small the gap (nil: it doesn't)
function FT.CountedNote(itemID)
    local v, _, info = FT.Worth(itemID)
    if not (v and info and info.listed and info.sold) or info.unproven or v >= info.listed then return nil end
    local listed, sold = FT.Money(info.listed, "short"), FT.Money(math.floor(v), "short")
    if listed == sold then return nil end
    return string.format(FT.L["Listed at %s, but it has been selling for %s: Wolf counts the lower one."], listed, sold)
end

-- listed vs what it sells for, in words when they part ("listed 30g · sells ~12g"; "listed 30g, no sale seen yet")
function FT.WorthNote(itemID)
    local v, _, info = FT.Worth(itemID)
    if not (info and info.listed) then return nil end
    if info.de then return string.format(FT.L["listed %s, no sale seen: valued at what it disenchants into"], FT.Money(info.listed, "short")) end
    if info.unproven then return string.format(FT.L["listed %s, no sale seen yet"], FT.Money(info.listed, "short")) end
    if info.sold and info.sold < info.listed * 0.8 then
        return string.format(FT.L["listed %s · sells %s"], FT.Money(info.listed, "short"), FT.Money(math.floor(v), "short"))
    end
    return nil
end

-- (v0.62) What you paid for an item: what you typed on its page, else your auction house buys (the auction house's
-- mail, the 90 days the journal keeps). (Update 83, a CurseForge request) the average over everything you hold: what
-- you bought counts at what you paid, what you farmed, looted or had before the records counts as free - so a stack
-- topped up from farming brings the average down, and mail between your characters changes nothing (they're one
-- pile). { unit, qty (bought), held, free (held past what was bought), manual }
-- (89.7, Jay: "the paid in Holdings doesn't seem accurate") first in, first out: your buys are lots in the order you
-- made them, and each sale takes from the oldest lot first - so what you still hold is priced at the buys it came
-- from, not at the average of everything you ever bought (100 bought at 1g and sold, then 50 at 3g: you paid 3g for
-- the 50, not 1g 67s). What you hold past the lots left (farmed, looted, from before the records) counts free; when
-- you hold fewer than the lots left (crafted with, sold to a vendor, used), the newest lots are the ones you hold.
-- (Update 98, Jay: "it says I paid for Death Lotus... I don't think I ever bought it") buys you say weren't buys:
-- FT.db.notBought[itemID] = time - the buys of it up to then are left out
local paidIdx, paidN, paidEv, paidV, paidVNow = nil, nil, nil, nil, 0
local function Lots()
    local ev = FT.Journal and FT.Journal.Events() or {}
    if paidN == #ev and paidEv == ev and paidV == paidVNow and paidIdx then return paidIdx end
    paidIdx, paidN, paidEv, paidV = {}, #ev, ev, paidVNow
    local notBought = FT.db and FT.db.notBought or {}
    for _, e in ipairs(ev) do
        local id, q = e.id, e.q or 0
        if id and q > 0 and (e.k == "S" or (e.k == "B" and not (notBought[id] and e.t <= notBought[id]))) then
            local x = paidIdx[id]
            if not x then x = { lots = {} } paidIdx[id] = x end
            if e.k == "B" then
                x.lots[#x.lots + 1] = { q = q, unit = (e.v or 0) / q, t = e.t }
            else
                -- a sale: from the oldest lot first
                local left = q
                while left > 0 and x.lots[1] do
                    local lot = x.lots[1]
                    if lot.q <= left then
                        left = left - lot.q
                        table.remove(x.lots, 1)
                    else
                        lot.q = lot.q - left
                        left = 0
                    end
                end
            end
        end
    end
    return paidIdx
end

-- the buys of an item you say weren't (a letter misread, someone else's): left out from now on
-- (Update 161) how fresh each place's reading of a character is: { bags, bank, mail = a time, "live" or "Bagnon";
-- hidden = letters past the 50 the mailbox shows }
function P.Ages(name)
    local from = fromAddon[name] or {}
    local out = { bags = from.bags, bank = from.bank, mail = from.mail }
    for guid, c in pairs(FT.db.chars) do
        if c.name == name and FT.SameSide(c.side) and not c.forgot then
            local inv = FT.db.inv[guid] or {}
            local mine = guid == FT.charKey
            out.bags = out.bags or (mine and "live" or inv.t)
            out.bank = out.bank or ((mine and inv.bankLiveT and FT.db.bankLive and FT.db.bankLive.ok) and "live" or inv.bankT)
            out.mail = out.mail or inv.mailT
            out.hidden, out.guid, out.mine = inv.mailHidden, guid, mine
            break
        end
    end
    return out
end

-- (Update 161) right-click "Not there any more": one place's reading of one item, out (Wolf's readings only - what
-- Bagnon says is its own). The next reading of that place puts back whatever is really there.
function P.ClearReading(name, place, itemID)
    if place == "post" then
        for _, x in ipairs(FT.db.transit or {}) do
            if x.toName == name and x.items then x.items[itemID] = nil end
        end
    else
        local a = P.Ages(name)
        local inv = a.guid and FT.db.inv[a.guid]
        if not inv then return end
        if inv[place] then inv[place][itemID] = nil end
        if place == "mail" and inv.mailLots then inv.mailLots[itemID] = nil end
    end
    FT.Fire("FT_INVENTORY_CHANGED")
end

-- (Update 161) "Forget this character": a character you deleted, moved or don't play - its bags, bank, mail, gold
-- and listings leave what you own (until it logs in again: its first reading brings it back)
function P.ForgetCharacter(guid)
    local c = guid and FT.db.chars[guid]
    if not c or guid == FT.charKey then return end
    c.forgot, c.money = time(), nil
    FT.db.inv[guid] = nil
    for key in pairs(FT.db.owned or {}) do
        if key == guid or (type(key) == "string" and key:match("^(.-)@") == guid) then FT.db.owned[key] = nil end
    end
    local list = FT.db.transit or {}
    for i = #list, 1, -1 do if list[i].to == guid then table.remove(list, i) end end
    FT.Fire("FT_INVENTORY_CHANGED")
end

function FT.ForgetBuys(itemID)
    FT.db.notBought = FT.db.notBought or {}
    FT.db.notBought[itemID] = time()
    paidVNow = paidVNow + 1
    FT.Fire("FT_PAID_CHANGED", itemID)
end
-- the buys behind what you paid, newest first: { { t, q, unit } } (the ones you still hold)
local function Receipts(lots, held)
    local out, need = {}, held
    for i = #lots, 1, -1 do
        if need <= 0 then break end
        local lot = lots[i]
        local take = math.min(lot.q, need)
        out[#out + 1] = { t = lot.t, q = take, unit = lot.unit }
        need = need - take
    end
    return out
end

function FT.Paid(itemID)
    local m = FT.db and FT.db.paid and FT.db.paid[itemID]
    if m and m.unit then return { unit = m.unit, qty = m.qty, manual = true } end
    local x = Lots()[itemID]
    if not (x and x.lots[1]) then return nil end
    local p = FT.PaidOf(itemID, x)
    if p then
        local total = 0
        for _, lot in ipairs(x.lots) do total = total + lot.q end
        p.buys = Receipts(x.lots, (p.held and p.held > 0) and math.min(p.held, total) or total)
    end
    return p
end
-- (Update 98) what you paid each, for the pages that compare a price with it - nil when most of what you hold was
-- farmed (one bought among a hundred farmed isn't what the stack cost)
function FT.PaidEach(itemID)
    local p = FT.Paid(itemID)
    if not (p and p.unit and p.unit > 0) then return nil end
    if not p.manual and (p.free or 0) > (p.qty or 0) then return nil end
    return p.unit
end
function FT.PaidOf(itemID, x)
    -- what you hold: bags, bank, mail - and what's up on the auction house (posted isn't sold)
    local held = P.Count(itemID) or 0
    local up = FT.Owned and FT.Owned.Mine and FT.Owned.Mine(itemID)
    if up and up.qty then held = held + up.qty end
    local q, v = 0, 0
    for _, lot in ipairs(x.lots) do q, v = q + lot.q, v + lot.q * lot.unit end
    if held > q then
        -- more than the buys left: the rest counts free (unit: the average over all you hold; bought: what you paid
        -- each for the ones you bought)
        return { unit = v / held, bought = v / q, qty = q, held = held, free = held - q, first = x.lots[1].t }
    end
    if held > 0 and held < q then
        -- fewer than the buys left: the newest ones are what you hold
        local need, cost, first = held, 0, nil
        for i = #x.lots, 1, -1 do
            local lot = x.lots[i]
            local take = math.min(lot.q, need)
            cost, need, first = cost + take * lot.unit, need - take, lot.t
            if need <= 0 then break end
        end
        return { unit = cost / held, bought = cost / held, qty = held, held = held, free = 0, first = first }
    end
    return { unit = v / q, bought = v / q, qty = q, held = held, free = 0, first = x.lots[1].t }
end
-- (Update 85.5, Jay) a position in a line: "You have 40 · paid 12s · now +25% · 6 days" (nil: you hold none)
function FT.PositionText(itemID)
    local held = P.Count(itemID) or 0
    if held <= 0 then return nil end
    local bits = { string.format(FT.L["You have %s"], FT.Num(held)) }
    local p = FT.Paid(itemID)
    local now = FT.Price(itemID)
    if p and not p.manual and (p.free or 0) > (p.qty or 0) then
        -- (Update 98) mostly farmed: not a price paid averaged over what cost nothing
        bits[#bits + 1] = string.format(FT.L["%s farmed, %s bought"], FT.Num(p.free), FT.Num(p.qty or 0))
    elseif p and p.unit and p.unit > 0 then
        bits[#bits + 1] = string.format(FT.L["paid %s"], FT.Money(math.floor(p.unit), "short"))
        if now then
            local ch = (now - p.unit) / p.unit
            bits[#bits + 1] = FT.C(ch >= 0 and "up" or "down", string.format(FT.L["now %s"], FT.Pct(ch)))
        end
        if p.first then
            local days = math.floor((time() - p.first) / 86400)
            if days >= 1 then bits[#bits + 1] = string.format(days == 1 and FT.L["%d day"] or FT.L["%d days"], days) end
        end
    end
    return table.concat(bits, FT.C("dim", "  ·  "))
end

function FT.SetPaid(itemID, unit)
    FT.db.paid = FT.db.paid or {}
    FT.db.paid[itemID] = unit and unit > 0 and { unit = unit, t = time() } or nil
    FT.Fire("FT_PAID_CHANGED", itemID)
end
-- "you paid ~1g 05s for 80 · now +12%"
function FT.PaidText(itemID)
    local p = FT.Paid(itemID)
    if not p then return nil end
    local now = FT.Price(itemID)
    local txt
    local mostlyFarmed = not p.manual and (p.free or 0) > (p.qty or 0)
    if mostlyFarmed then
        -- (Update 98, Jay: Death Lotus, 1 bought of ~100) mostly farmed: how many of each, and no change "since you
        -- paid" averaged over what cost nothing
        txt = string.format(FT.L["%s farmed or from before (free), %s bought at %s each"], FT.Num(p.free), FT.Num(p.qty or 0),
            FT.Money(math.floor(p.bought or p.unit), "short"))
    elseif p.free and p.free > 0 then
        -- (89.7) what you paid each for the ones you bought, and the farmed ones apart
        -- (Update 98) mostly farmed: said so first
        txt = string.format(FT.L["you paid %s each for %s; %s farmed or from before (free)"], FT.Money(math.floor(p.bought or p.unit), "short"),
            FT.Num(p.qty or 0), FT.Num(p.free)) .. " · " .. string.format(FT.L["average over all %s"], FT.Money(math.floor(p.unit), "short"))
    elseif p.manual then
        txt = string.format(FT.L["you paid %s (yours)"], FT.Money(math.floor(p.unit), "short"))
    else
        txt = p.qty and string.format(FT.L["you paid %s for %s"], FT.Money(math.floor(p.unit), "short"), FT.Num(p.qty))
            or string.format(FT.L["you paid %s"], FT.Money(math.floor(p.unit), "short"))
    end
    if now and p.unit > 0 and not mostlyFarmed then
        local ch = (now - p.unit) / p.unit
        txt = txt .. " · " .. FT.C(ch >= 0 and "up" or "down", string.format(FT.L["now %s"], FT.Pct(ch)))
    end
    -- (Update 98, Jay: "where is it pulling the data from for what they paid?") the buys behind it, from the
    -- auction house's "won" letters
    if p.buys and p.buys[1] then
        local lines = {}
        for i = 1, math.min(3, #p.buys) do
            local b = p.buys[i]
            lines[#lines + 1] = string.format(FT.L["Bought %s on %s at %s each"], FT.Num(b.q), date("%m/%d", b.t), FT.Money(math.floor(b.unit), "short"))
        end
        if #p.buys > 3 then lines[#lines + 1] = string.format(FT.L["and %d more buys"], #p.buys - 3) end
        txt = txt .. "\n" .. FT.C("dim", table.concat(lines, "\n") .. "\n" .. FT.L["(from the auction house's \"won\" letters; right-click if one wasn't a buy)"])
    end
    return txt
end

-- (Update 160, Jay: "rogues doing pick pocket runs, or chain opening junkboxes, or people running dungeons to vendor
-- greens/blues") a session counts what you'll really walk away with:
--   a junkbox or lockbox: what it holds on average (Wolf Data's FT.SRC_BOX: its coin and each item's expected count at
--     what each is worth) - opened, the box comes off and what came out of it counts instead (Ses.OpenedBox);
--   gear (weapons, armor, green and up): what a vendor pays, unless the auction house was seen selling it.
local boxMemo = {}
FT.On("FT_PRICES_CHANGED", function() wipe(boxMemo) end)
function Ses.IsBox(itemID) return itemID ~= nil and FT.SRC_BOX ~= nil and FT.SRC_BOX[itemID] ~= nil end
function Ses.BoxValue(itemID)
    local row = FT.SRC_BOX and FT.SRC_BOX[itemID]
    if not row then return nil end
    local memo = boxMemo[itemID]
    if memo ~= nil then return memo or nil end
    local coin, items = row:match("^(%d*)|(.*)$")
    local v = tonumber(coin) or 0
    for id, n in (items or ""):gmatch("(%d+)%*(%d+)") do
        local w = FT.Worth(tonumber(id))
        if w then v = v + w * tonumber(n) / 10000 end
    end
    boxMemo[itemID] = v > 0 and v or false
    return v > 0 and v or nil
end
function Ses.IsGear(itemID)
    if not itemID or FT.IsGray(itemID) then return false end
    local cls = select(6, FT.GetItemInfoInstant(itemID))
    return cls == 2 or cls == 4
end
-- (Update 168, Jay: "If something is bind on pickup, it should just go to vendor cost or disenchant cost, whichever is
-- better") binds when picked up (or a quest item): it never reaches the auction house, so no auction price. From the
-- item's own bind type; an item the game hasn't loaded yet is asked again next time (the tracker redraws each second)
local boundMemo = {}
function Ses.IsBound(itemID)
    if not itemID then return false end
    local m = boundMemo[itemID]
    if m ~= nil then return m end
    -- (Update 169, Jay: "you're doing this too fast" whenever he enters a new zone) through FT.GetItemInfo: the
    -- game's own lookup, asked every second for an item it hadn't loaded, sent the server a question each time
    local name, _, _, _, _, _, _, _, _, _, _, _, _, bindType = FT.GetItemInfo(itemID)
    if not name then return false end
    m = bindType == 1 or bindType == 4
    boundMemo[itemID] = m
    return m
end
-- what disenchanting it brings this character: only an enchanter (Disenchant known) with the skill for it
function Ses.DEFor(itemID)
    if not (FT.Enchant and FT.Enchant.Value) or (FT.IsEnchanter and FT.IsEnchanter() == false) then return nil end
    local de, skill = FT.Enchant.Value(itemID)
    if not de or de <= 0 then return nil end
    local me = FT.charKey and FT.db.chars and FT.db.chars[FT.charKey]
    local mine = me and tonumber(me.enchanting)
    if skill and mine and mine < skill then return nil end
    return de
end
-- an item's worth in a session: value, and how ("ah", "vendor", "box", "de")
function Ses.UnitValue(itemID)
    if Ses.IsBox(itemID) then
        local v = Ses.BoxValue(itemID)
        if v then return v, "box" end
    end
    if Ses.IsBound(itemID) then
        local vendor = FT.VendorSell(itemID)
        local de = Ses.DEFor(itemID)
        if de and de > (vendor or 0) then return de, "de" end
        return vendor or 0, "vendor"
    end
    local v, via, info = FT.Worth(itemID)
    if Ses.IsGear(itemID) and not (info and info.sold) then
        local vendor = FT.VendorSell(itemID)
        if vendor and vendor > 0 then return vendor, "vendor" end
    end
    return v, via
end
-- (Update 160) what a piece of gear brings each way, for the tracker's hover: vendor, the auction house's sale (nil:
-- none seen), disenchanting
function Ses.GearWays(itemID)
    local _, _, info = FT.Worth(itemID)
    local de = FT.Enchant and FT.Enchant.Value and FT.Enchant.Value(itemID)
    return FT.VendorSell(itemID), info and info.sold, de
end

function Ses.Current() return FT.db.session end
function Ses.Running() local s = FT.db.session return s ~= nil and not s.paused end

local function Zone()
    return (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or "?"
end
-- (Update 174) the battlegrounds by name (Ses.InPvP below; Update 175: up here, Stop reads it too)
local BATTLEGROUNDS = { ["Alterac Valley"] = true, ["Warsong Gulch"] = true, ["Arathi Basin"] = true }
Ses.BATTLEGROUNDS = BATTLEGROUNDS

-- (Update 187, the tab audit; as Goblinomics counts it) what a run wore off your gear: s.wear, the durability points lost while
-- it ran. What a point costs is learned at a vendor who repairs (the whole bill over what's missing), kept per character
do
    local last
    local function Missing()
        if not GetInventoryItemDurability then return nil end
        local m = 0
        for slot = 1, 19 do
            local now, most = GetInventoryItemDurability(slot)
            if type(now) == "number" and type(most) == "number" and most > now then m = m + most - now end
        end
        return m
    end
    FT.On("PLAYER_ENTERING_WORLD", function() last = nil end)
    FT.On("UPDATE_INVENTORY_DURABILITY", function()
        local m = Missing()
        local s = FT.db and FT.db.session
        -- (a repair, or other gear put on, only moves the mark)
        if m and last and m > last and m - last <= 60 and s and not s.paused then s.wear = (s.wear or 0) + m - last end
        if m and last and m < last then FT.Fire("FT_REPAIRED") end -- (Sales by source: that gold went on repairs)
        last = m
    end)
    FT.On("MERCHANT_SHOW", function()
        if not (GetRepairAllCost and FT.charKey and FT.db) then return end
        local ok, cost = pcall(GetRepairAllCost)
        local m = Missing()
        if ok and type(cost) == "number" and cost > 0 and m and m > 0 then
            FT.db.repairRate = FT.db.repairRate or {}
            FT.db.repairRate[FT.charKey] = cost / m
        end
    end)
    -- copper; nil: nothing lost, or no repair seen yet
    function Ses.Repairs(s)
        local rate = s and FT.db.repairRate and FT.db.repairRate[s.who or FT.charKey]
        if not (rate and (s.wear or 0) > 0) then return nil end
        return math.floor(s.wear * rate + 0.5)
    end
end

-- (Update 187, Jay's Sessions S1) what a session is made of, as it's counted: its nodes, its kills and what dropped, and
-- its time in each zone
--   s.nodes = { [object] = { c, items = { [id] = n } } }, s.kills, s.drops = { [id] = bodies }, s.zones = { [zone] = secs }
local function NoteFrom(s, id)
    for _, w in ipairs(FT.Farm and FT.Farm.TakeWindows and FT.Farm.TakeWindows(id) or {}) do
        for obj, o in pairs(w.nodes) do
            s.nodes = s.nodes or {}
            local n = s.nodes[obj] or { c = 0, items = {} }
            s.nodes[obj] = n
            n.c = n.c + o.c
            for i, q in pairs(o.items) do n.items[i] = (n.items[i] or 0) + q end
        end
        if w.kills > 0 then s.kills = (s.kills or 0) + w.kills end
        for i, q in pairs(w.mobs) do s.drops = s.drops or {}; s.drops[i] = (s.drops[i] or 0) + q end
    end
end
-- the time since the last look goes to the zone you were in then
local function NoteZone(s)
    if not s then return end
    local now, z = Ses.Elapsed(s), Zone()
    if s.zoneNow and now > (s.zoneAt or 0) then
        s.zones = s.zones or {}
        s.zones[s.zoneNow] = (s.zones[s.zoneNow] or 0) + now - (s.zoneAt or 0)
    end
    s.zoneNow, s.zoneAt = z ~= "?" and z or s.zoneNow, now
end
FT.On("ZONE_CHANGED_NEW_AREA", function() NoteZone(FT.db and FT.db.session) end)

-- seconds it has run (pauses left out)
function Ses.Elapsed(s)
    s = s or FT.db.session
    if not s then return 0 end
    return (s.secs or 0) + ((not s.paused and s.since) and (time() - s.since) or 0)
end

-- { worth, perHour, items = { { id, qty, value, via } } (most valuable first), money }
function Ses.Summary(s)
    s = s or FT.db.session
    if not s then return nil end
    local items, worth, unpriced = {}, (s.money or 0) + (s.trade or 0), 0
    -- (Update 170, KiraFarm) the same finds at a vendor (the floor), beside their worth; and a price that went missing
    -- since (the item's price unknown now) keeps what it was worth when found, marked stale, instead of counting 0
    local vendorWorth, stale = (s.money or 0) + (s.trade or 0), 0
    for id, qty in pairs(s.items or {}) do
        local unit, via = Ses.UnitValue(id)
        local thenUnit = s.found and s.found[id] and qty > 0 and s.found[id] / qty or nil
        local isStale
        if (not unit or unit <= 0) and thenUnit and thenUnit > 0 then unit, via, isStale = thenUnit, "then", true; stale = stale + 1 end
        local v = (unit or 0) * qty
        worth = worth + v
        vendorWorth = vendorWorth + (FT.VendorSell and FT.VendorSell(id) or 0) * qty
        if not unit then unpriced = unpriced + 1 end
        items[#items + 1] = { id = id, qty = qty, value = v, unit = unit, via = via, stale = isStale,
            thenUnit = thenUnit, last = s.lastLoot == id }
    end
    table.sort(items, function(a, b)
        if a.value ~= b.value then return a.value > b.value end
        return a.id < b.id
    end)
    local secs = Ses.Elapsed(s)
    -- gold an hour only from 10 minutes on (a lucky first minute made it look huge), and without the single most
    -- valuable find too (one rare drop shouldn't set your rate)
    local best = items[1] and items[1].value or 0
    local ok = secs >= RATE_AFTER
    local out = { worth = worth, perHour = ok and worth / secs * 3600 or nil,
        perHourNoBest = ok and #items > 1 and (worth - best) / secs * 3600 or nil, bestItem = items[1],
        items = items, money = s.money or 0, trade = s.trade or 0, trades = s.trades or 0, secs = secs, unpriced = unpriced,
        rateIn = math.max(0, RATE_AFTER - secs), vendorWorth = vendorWorth, stale = stale,
        vendorPerHour = ok and vendorWorth / secs * 3600 or nil }
    -- (Update 160) pockets picked: how many and what one brought
    if (s.pockets or 0) > 0 then
        out.pockets = s.pockets
        out.pocketEach = ((s.pocketGold or 0) + (s.pocketValue or 0)) / s.pockets
    end
    -- boxes: opened, still to open (in the session), what one opened brought
    local opened, left = 0, 0
    for _, n in pairs(s.opened or {}) do opened = opened + n end
    for id, qty in pairs(s.items or {}) do if Ses.IsBox(id) then left = left + qty end end
    if opened > 0 then
        out.boxesOpened, out.boxesLeft = opened, left
        out.boxEach = ((s.boxGold or 0) + (s.boxValue or 0)) / opened
    end
    -- runs of a dungeon: the ones done, and this one so far
    if type(s.runs) == "table" and #s.runs > 0 then
        local rs, rw = 0, 0
        for _, r in ipairs(s.runs) do rs, rw = rs + (r.secs or 0), rw + (r.worth or 0) end
        out.runs = #s.runs
        out.runSecs, out.runWorth = rs / #s.runs, rw / #s.runs
        out.thisRun = worth - (s.runFromWorth or 0)
    end
    return out
end

function Ses.Start(auto)
    local cur = FT.db.session
    if cur and not (cur.auto and not auto) then return end
    -- (v0.57) your own session takes over from a farming one: that one is saved first
    if cur then Ses.Stop("your own session") end
    -- (Update 170) a farming session parked for a dungeon: saved too (yours takes over from both)
    if not auto and FT.db.parked then
        FT.db.session, FT.db.parked = FT.db.parked, nil
        Ses.Stop("your own session")
    end
    -- (Update 175, Jay's AV session: one of his own, started inside, 523 loots of battleground over two days) no
    -- session starts in a battleground or an arena, yours included: one line says so
    if not auto and Ses.InPvP() then
        FT.Print(L["Not in a battleground or an arena: start your session once you're out."])
        return
    end
    local inside, ikind = false, nil
    inside, ikind = FT.Instance()
    -- (Update 183) who: a session is this character's (Ses.AtLogin)
    FT.db.session = { who = FT.charKey, start = time(), since = time(), secs = 0, items = {}, money = 0, zone = Zone(), auto = auto or nil,
        lastAt = time(), loots = 0, instance = inside and ikind or nil,
        runZone = inside and (ikind == "party" or ikind == "raid") and Zone() or nil } -- (Update 160: its runs)
    NoteZone(FT.db.session)
    if not auto then
        FT.Print(L["Session started: everything you loot and the gold you trade counts. Stop it with a right-click on the minimap button."])
    end
    FT.Fire("FT_SESSION_CHANGED")
end

function Ses.Pause(on)
    local s = FT.db.session
    if not s then return end
    if on == nil then on = not s.paused end
    if on and not s.paused then
        s.secs = Ses.Elapsed(s)
        s.since, s.paused = nil, true
    elseif not on and s.paused then
        s.since, s.paused, s.afk, s.pausedAt = time(), nil, nil, nil
    end
    FT.Fire("FT_SESSION_CHANGED")
end

-- (v0.57) a farming session's name: where, and what it was mostly (herbs, mining, skinning, cloth, or mobs)
local AUTO_KIND = { herb = "herbs", ore = "mining", leather = "skinning", cloth = "cloth" }
local function KindOf(s)
    if s.trading then return "trading" end -- (Update 142) a session that trades started
    if (s.pockets or 0) >= 5 then return "pickpockets" end -- (Update 160)
    if s.opening and (s.loots or 0) > 0 and not next(s.runs or {}) then
        local opened = 0
        for _, n in pairs(s.opened or {}) do opened = opened + n end
        if opened >= (s.loots or 0) / 3 then return "opening boxes" end
    end
    local by = {}
    for id, qty in pairs(s.items or {}) do
        local k = FT.Farm and FT.Farm.KindOf(id)
        k = k and AUTO_KIND[k] or "mobs"
        by[k] = (by[k] or 0) + qty
    end
    local best, n = "mobs", 0
    for k, q in pairs(by) do if q > n then best, n = k, q end end
    return best
end
Ses.KindOf = KindOf

local function AutoName(s)
    if s.trading then
        return string.format("%s · %s, %d min", s.zone or "?", L["trading"], math.floor((s.secs or 0) / 60 + 0.5))
    end
    local special = KindOf(s)
    if special == "pickpockets" or special == "opening boxes" then
        return string.format("%s · %s, %d min", s.zone or "?", L[special], math.floor((s.secs or 0) / 60 + 0.5))
    end
    local by, total = {}, 0
    for id, qty in pairs(s.items or {}) do
        local k = FT.Farm and FT.Farm.KindOf(id)
        k = k and AUTO_KIND[k] or "mobs"
        by[k] = (by[k] or 0) + qty
        total = total + qty
    end
    local best, n = "mobs", 0
    for k, q in pairs(by) do if q > n then best, n = k, q end end
    return string.format("%s · %s, %d min", s.zone or "?", L[best], math.floor((s.secs or 0) / 60 + 0.5))
end

-- (v0.61) what a session is called while it runs: its zone, and for a farming one what it's mostly ("Felwood · herbs")
function Ses.Label(s)
    s = s or FT.db.session
    if not s then return nil end
    if s.auto then return (AutoName(s):gsub(", %d+ min$", "")) end
    return s.zone or "?"
end

-- (v0.61) on screen: the small session window. Yours by Settings (Session panel), a farming one only when pinned;
-- the minimap's session card pins or unpins either
function Ses.OnScreen(s)
    s = s or FT.db.session
    if not s then return false end
    if s.pinned ~= nil then return s.pinned end
    return not s.auto and FT.S.sessionPanel ~= false
end
function Ses.SetOnScreen(on)
    local s = FT.db.session
    if not s then return end
    s.pinned = on and true or false
    FT.Fire("FT_SESSION_CHANGED")
    if FT.UpdateHUD then FT.UpdateHUD() end
end

local AUTO_MIN_SECS, AUTO_MIN_LOOTS = 300, 3
-- (Update 166, Jay: "it just ends as soon as I hop into another layer") why each session ended, the last 10, kept or
-- not: /wolf sessions says them. why: "you", or what ended it; none given: where Stop was called from
local function NoteEnd(s, why, kept)
    FT.db.sessionEnds = type(FT.db.sessionEnds) == "table" and FT.db.sessionEnds or {}
    local inside, kind = false, nil
    inside, kind = FT.Instance()
    if not why then why = "? " .. tostring((debugstack and debugstack(3, 1, 0)) or ""):gsub("%s+$", ""):sub(1, 120) end
    table.insert(FT.db.sessionEnds, 1, { t = time(), why = why, zone = Zone(), from = s.zone, auto = s.auto and true or nil,
        group = (IsInGroup and IsInGroup()) and true or nil, inst = inside and tostring(kind) or nil, kept = kept or nil,
        secs = math.floor(s.secs or 0), loots = s.loots or 0 })
    for i = #FT.db.sessionEnds, 11, -1 do FT.db.sessionEnds[i] = nil end
    s.endWhy = why
end
Ses.NoteEnd = NoteEnd
-- /wolf session why: the last sessions' ends, newest first
-- (Update 180) what holds loot back right now, in a line: a window open, resting, a battleground, farming sessions off,
-- a session paused - or nothing
function Ses.NowWords()
    local s, bits = FT.db.session, {}
    local open = Ses.BusyWords()
    if open then bits[#bits + 1] = string.format(L["%s open: loot isn't counted"], open) end
    if s then
        bits[#bits + 1] = string.format(s.paused and L["a session is paused (%s)"] or L["a session is running (%s)"], s.zone or "?")
    else
        if FT.S.autoSession == false then bits[#bits + 1] = L["farming sessions are off in Settings"] end
        if IsResting and IsResting() then bits[#bits + 1] = L["resting (a city or an inn): a farming session won't start here"] end
        if Ses.InPvP() then bits[#bits + 1] = L["in a battleground"] end
        if #bits == 0 then bits[#bits + 1] = L["nothing holding it back: your next loot starts a farming session"] end
    end
    local seen = Ses.lastSeen
    if seen then bits[#bits + 1] = string.format(L["last loot %s: %s"], FT.Ago(seen.t), seen.why or "?") end
    local c = Ses.busyCleared
    if c then bits[#bits + 1] = string.format(L["%s was stuck open at %s - cleared"], c.what, date("%H:%M", c.t)) end
    return table.concat(bits, " · ")
end

function Ses.EndsReport()
    FT.Print(L["Right now:"] .. " " .. Ses.NowWords())
    local ends = type(FT.db.sessionEnds) == "table" and FT.db.sessionEnds or {}
    if #ends == 0 then return FT.Print(L["No session has ended since Update 166."]) end
    FT.Print(L["Why the last sessions ended (newest first):"])
    for _, e in ipairs(ends) do
        local bits = { date("%m/%d %H:%M", e.t), e.why or "?", (e.from or "?") .. ((e.zone and e.zone ~= e.from) and (" > " .. e.zone) or "") }
        if e.group then bits[#bits + 1] = L["in a group"] end
        if e.inst then bits[#bits + 1] = string.format(L["the game said inside (%s)"], e.inst) end
        bits[#bits + 1] = string.format(L["%d min, %d loots"], math.floor((e.secs or 0) / 60 + 0.5), e.loots or 0)
        if e.auto and not e.kept then bits[#bits + 1] = L["too short to keep"] end
        FT.Print("  " .. table.concat(bits, " · "))
    end
end

-- at: when it really ended (Update 183: an old one found at login ended when you logged out, not now)
function Ses.Stop(why, at)
    local s = FT.db.session
    if not s then return end
    at = at or time()
    if s.auto then
        -- too little to mean anything: not kept
        -- (Update 166) its clock stops here: the time was counted twice below when it ended running (a hearth, a
        -- flight, an inn) - saved with twice its minutes, half its gold an hour
        s.secs, s.since = Ses.Elapsed(s), nil
        -- (a trading one: kept when a trade brought gold)
        if (s.trading and (s.trade or 0) <= 0)
            or (not s.trading and not (s.opened and next(s.opened)) and (s.secs < AUTO_MIN_SECS or (s.loots or 0) < AUTO_MIN_LOOTS)) then
            NoteEnd(s, why, false)
            -- (Update 166) kept aside a while: the next loot here can take it back up
            s.stop = at
            FT.db.lastDropped = s
            FT.db.session = nil
            FT.Fire("FT_SESSION_CHANGED")
            return
        end
        s.name = AutoName(s)
    end
    NoteEnd(s, why, true)
    local sum = Ses.Summary(s)
    NoteZone(s)
    s.zoneNow, s.zoneAt = nil, nil
    s.secs = Ses.Elapsed(s)
    s.stop = at
    s.worth = math.floor(sum.worth)
    -- (Update 187) what each thing was worth as it ended, so its page adds up to what it made
    s.vals = {}
    for _, it in ipairs(sum.items) do if (it.value or 0) >= 1 then s.vals[it.id] = math.floor(it.value) end end
    s.kind = KindOf(s) -- (v0.68) for Spots: what you farmed there (herbs, mining, skinning, cloth, mobs)
    -- (v0.68) your best this week: the best gold an hour of your sessions of the last 7 days (20 minutes or more)
    local bestWeek = true
    if sum.perHour and s.secs >= 1200 and not BATTLEGROUNDS[s.zone or ""] then -- (Update 175) a battleground: never your best
        local n = 0
        for _, x in ipairs(FT.db.sessions or {}) do
            if (x.stop or 0) > time() - 7 * 86400 and (x.secs or 0) >= 1200 then
                n = n + 1
                if (x.worth or 0) / x.secs * 3600 >= sum.perHour then bestWeek = false end
            end
        end
        bestWeek = bestWeek and n >= 2
    else
        bestWeek = false
    end
    local best = bestWeek and ("  " .. FT.C("up", L["your best spot this week"])) or ""
    s.name = s.name or string.format("%s, %d min", s.zone or "?", math.floor(s.secs / 60 + 0.5))
    FT.db.sessions = FT.db.sessions or {}
    table.insert(FT.db.sessions, 1, s)
    Ses.Trim()
    FT.db.session = nil
    -- (Update 160, Jay: "send a chat message when a session ends only, short line with how much they made + gp/hour")
    -- one line in chat (Settings > Alerts: Session summary in chat); the quiet log keeps it either way
    local where = (s.auto and s.name and s.name:gsub(", %d+ min$", "")) or s.zone or "?"
    local line = string.format(L["Session over · %s, %s · made %s"], where,
        FT.Duration and FT.Duration(s.secs) or (math.floor(s.secs / 60) .. " min"), FT.Money(s.worth, "short"))
    if sum.perHour then line = line .. " · " .. string.format(L["%s an hour"], FT.Money(math.floor(sum.perHour), "short")) end
    line = line .. best
    if FT.S.sessionChat ~= false then FT.Tell(line) else FT.Print(line) end
    Ses.lastEnded = { at = time(), line = line }
    FT.Fire("FT_SESSION_CHANGED")
end

function Ses.List() return FT.db.sessions or {} end

-- (Update 187, Jay's Sessions mock-up 2) what a run's loot really sold for. The auction house's letters say what sold, not which
-- run it came from: everything you got is lined up by when (a run's loot, what you bought, what you crafted), and a sale or a
-- craft takes from the oldest first. So two Felwood runs don't both claim the same Dreamfoil, and herbs you bought to resell
-- aren't a run's.
-- { [run] = { gold (after the cut), est (what Wolf said those were worth), items = { [id] = { q, gold, used (in your crafts) } } } }
local soldBy
function Ses.EstOf(s, id, qty)
    local all = s.items and s.items[id] or 0
    local v = s ~= FT.db.session and ((s.vals and s.vals[id]) or (s.found and s.found[id])) or nil
    if v and all > 0 then return v * qty / all end
    return (Ses.UnitValue(id) or 0) * qty
end
function Ses.Sold(s)
    if not soldBy then
        soldBy = setmetatable({}, { __mode = "k" })
        local runs, line, looted = {}, {}, {}
        for _, x in ipairs(Ses.List()) do runs[#runs + 1] = x end
        if FT.db.session then runs[#runs + 1] = FT.db.session end
        for _, x in ipairs(runs) do
            soldBy[x] = { gold = 0, est = 0, items = {} }
            for id in pairs(x.items or {}) do looted[id] = true end
            line[#line + 1] = { t = x.start or 0, run = x }
        end
        for i, e in ipairs(FT.Journal and FT.Journal.Events and FT.Journal.Events() or {}) do
            if e.k == "M" or ((e.k == "S" or e.k == "B") and looted[e.id]) then line[#line + 1] = { t = e.t, e = e, n = i } end
        end
        table.sort(line, function(a, b)
            if a.t ~= b.t then return a.t < b.t end
            if (a.run ~= nil) ~= (b.run ~= nil) then return a.run ~= nil end
            return (a.n or 0) < (b.n or 0)
        end)
        local have = {}
        local function In(id, q, run) have[id] = have[id] or {}; table.insert(have[id], { q = q, run = run }) end
        local function Out(id, need, each)
            local lots = have[id]
            while lots and lots[1] and need > 0 do
                local lot = lots[1]
                local t = math.min(lot.q, need)
                lot.q, need = lot.q - t, need - t
                if lot.run then
                    local r = soldBy[lot.run]
                    local it = r.items[id] or { q = 0, gold = 0, used = 0 }
                    r.items[id] = it
                    if each then
                        it.q, it.gold = it.q + t, it.gold + t * each
                        r.gold, r.est = r.gold + t * each, r.est + Ses.EstOf(lot.run, id, t)
                    else
                        it.used = it.used + t
                    end
                end
                if lot.q <= 0 then table.remove(lots, 1) end
            end
        end
        for _, x in ipairs(line) do
            if x.run then
                for id, q in pairs(x.run.items or {}) do In(id, q, x.run) end
            elseif x.e.k == "B" then In(x.e.id, x.e.q)
            elseif x.e.k == "S" then Out(x.e.id, x.e.q, (x.e.v - (x.e.f or 0)) / x.e.q)
            else
                local r = FT.Craft and FT.Craft.RecipeFor and FT.Craft.RecipeFor(x.e.id)
                local crafts = r and x.e.q / math.max(1, r.outputQty or 1) or 0
                for _, part in ipairs(r and r.reagents or {}) do
                    if part.itemID and looted[part.itemID] then Out(part.itemID, (part.qty or 1) * crafts) end
                end
                if looted[x.e.id] then In(x.e.id, x.e.q) end
            end
        end
    end
    return soldBy[s] or { gold = 0, est = 0, items = {} }
end
for _, e in ipairs({ "FT_JOURNAL_CHANGED", "FT_SESSION_CHANGED", "FT_DATA_CLEARED" }) do FT.On(e, function() soldBy = nil end) end
-- a session's gold an hour (nil: under 10 minutes, too short to say)
function Ses.RateOf(s)
    return (s.secs or 0) >= RATE_AFTER and (s.worth or 0) / s.secs * 3600 or nil
end
-- (Update 187) the oldest go past 50, but never the best run of a place and kind
function Ses.Trim()
    local list = FT.db.sessions
    if not list or #list <= MAX_SAVED then return end
    local best = {}
    for _, s in ipairs(list) do
        local r = Ses.RateOf(s)
        local key = (s.zone or "?") .. ":" .. (s.kind or KindOf(s))
        if r and (not best[key] or r > best[key].r) then best[key] = { s = s, r = r } end
    end
    for i = #list, 1, -1 do
        if #list <= MAX_SAVED then break end
        local s = list[i]
        local b = best[(s.zone or "?") .. ":" .. (s.kind or KindOf(s))]
        if not (b and b.s == s) or #list > MAX_KEPT then table.remove(list, i) end
    end
end

-- (Update 72) your farming at a glance, the last `days` (7): { n, secs, worth, perHour, dungeonSecs, worldSecs,
-- kinds = { [kind] = secs }, best (the session with the best gold an hour, 20 minutes or more), top = { id, qty,
-- value } (what brought the most) }; nil when there's none
function Ses.Stats(days)
    local since = time() - (days or 7) * 86400
    local out = { n = 0, secs = 0, worth = 0, dungeonSecs = 0, worldSecs = 0, kinds = {} }
    local found = {}
    for _, s in ipairs(FT.db.sessions or {}) do
        if (s.stop or s.start or 0) >= since and (s.secs or 0) > 0 then
            out.n = out.n + 1
            out.secs = out.secs + s.secs
            out.worth = out.worth + (s.worth or 0)
            local dungeon = s.instance == "party" or s.instance == "raid"
                or (s.instance == nil and FT.Drops and FT.Drops.DungeonOf and FT.Drops.DungeonOf(s.zone)) and true or false
            if dungeon then out.dungeonSecs = out.dungeonSecs + s.secs else out.worldSecs = out.worldSecs + s.secs end
            local k = s.kind or KindOf(s)
            out.kinds[k] = (out.kinds[k] or 0) + s.secs
            local rate = s.secs >= 1200 and (s.worth or 0) / s.secs * 3600 or nil
            if rate and (not out.best or rate > out.bestRate) then out.best, out.bestRate = s, rate end
            for id, qty in pairs(s.items or {}) do found[id] = (found[id] or 0) + qty end
        end
    end
    if out.n == 0 then return nil end
    out.perHour = out.secs >= 600 and out.worth / out.secs * 3600 or nil
    for id, qty in pairs(found) do
        local v = (Ses.UnitValue(id) or 0) * qty
        if not out.top or v > out.top.value then out.top = { id = id, qty = qty, value = v } end
    end
    return out
end

-- a saved session renamed (empty: its zone and length again), or deleted
function Ses.Rename(s, name)
    name = name and name:gsub("^%s+", ""):gsub("%s+$", "") or ""
    s.named = name ~= "" or nil -- (Update 187) a name of yours: the list says it, not the zone
    s.name = name ~= "" and name or string.format("%s, %d min", s.zone or "?", math.floor((s.secs or 0) / 60 + 0.5))
    FT.Fire("FT_SESSION_CHANGED")
end
function Ses.Delete(s)
    for i, x in ipairs(FT.db.sessions or {}) do
        if x == s then table.remove(FT.db.sessions, i) break end
    end
    FT.Fire("FT_SESSION_CHANGED")
end

-- (v0.68) your own gold an hour in a zone, from your sessions there of the last 30 days (kinds: which of herbs,
-- mining, skinning, cloth, mobs count; nil all): { perHour, secs, n } - nil under 20 minutes in all
function Ses.ZoneRate(zone, kinds)
    if not zone then return nil end
    local worth, secs, n, since = 0, 0, 0, time() - 30 * 86400
    for _, s in ipairs(Ses.List()) do
        if s.zone == zone and (s.stop or 0) > since and (not kinds or kinds[s.kind or KindOf(s)]) then
            worth, secs, n = worth + (s.worth or 0), secs + (s.secs or 0), n + 1
        end
    end
    if secs < 1200 then return nil end
    return { perHour = worth / secs * 3600, secs = secs, n = n }
end

-- (Update 174) your usual gold an hour (for the calendar's shading) went with the calendar

---------------------------------------------------------------------------
-- (v0.57) The farming tracker: a session that runs itself. Your first gather or loot out of town (not resting in a
-- city or inn, not in a battleground) starts one, quietly - nothing on screen. Kept in Holdings > Sessions with where
-- and what ("Felwood · herbs"), one line in chat; one under 5 minutes or 3 loots isn't kept. Starting your own
-- session saves it and takes over. Settings > Alerts.
-- (Update 72) It ends when you're done, and only then:
--  * quiet for a while: paused, and those minutes don't count. "A while" is your own pace: four of your usual gaps
--    between loots (fast herbing: a few minutes; slow nodes: longer), 3 to 10 minutes
--  * paused 15 minutes, or logged out 10: over
--  * a city or an inn for two minutes, a flight, your hearthstone, a dungeon or a battleground: over at once
--  * after a pause, loot somewhere else (another zone) or of another kind (mobs after herbs): a new session
--  * after a pause one stray loot doesn't wake it (a mob on your way somewhere): two within 3 minutes do
---------------------------------------------------------------------------
local AUTO_END, OUT_END, REST_END = 900, 600, 120
-- (Update 160) a pocket's loot comes within 4 seconds; a box's up to 2 after its loot window closes; boxes opened go
-- back into their run when it ended in the last 3 hours; opening boxes in town holds off its end 2 minutes
local POCKET_WINDOW, BOX_WINDOW, RESUME_WITHIN, OPENING_REST = 4, 2, 3 * 3600, 120
local TRADE_IDLE = 900 -- (Update 142) a trading session: quiet this long, paused
local IDLE_MIN, IDLE_MAX, IDLE_GAPS, IDLE_FIRST = 180, 600, 4, 300
local WAKE_WITHIN = 180
local HEARTH = { [8690] = true, [556] = true } -- Hearthstone, Astral Recall
-- (Update 174, Jay's screenshot: a session called Alterac Valley, 10 hours on) a battleground or an arena is never a
-- farming place. Inside one the client can answer with secrets (Update 170 read those as "out in the world"), so the
-- zone's name decides too
function Ses.InPvP()
    if BATTLEGROUNDS[Zone()] then return true end
    if not IsInInstance then return false end
    local inside, kind = IsInInstance()
    if FT.Secret(inside) or FT.Secret(kind) then
        local it
        if GetInstanceInfo then it = select(2, GetInstanceInfo()) end
        if it == nil or FT.Secret(it) then return false end
        kind, inside = it, it ~= "none"
    end
    return (inside and (kind == "pvp" or kind == "arena")) and true or false
end
local function OutInTheWorld()
    if IsResting and IsResting() then return false end
    return not Ses.InPvP()
end

-- a loot line (not an item handed to you): starts a farming session when none runs
local function OwnLoot(msg)
    for _, key in ipairs({ "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_SELF" }) do
        local p = _G[key] and _G[key]:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
        if p and msg:match("^" .. p .. "$") then return true end
    end
    return not _G.LOOT_ITEM_SELF and msg:find("^You receive loot") ~= nil
end
-- (Update 166) a farming session that ended less than 15 minutes ago, here, for a reason other than ones you'd agree
-- with (your Stop, your hearth, a flight, an instance, a trade): your next loot here takes it back up, the time between
-- not counted. A backstop for whatever else ends one that shouldn't have ended.
local TAKE_BACK = 900
local FINAL = { you = true, hearth = true, flight = true, instance = true, ["your own session"] = true,
    ["farming now"] = true, ["trading now"] = true, ["logged out"] = true, ["another character"] = true, ["left the instance"] = true, ["parked too long"] = true }
function Ses.TakeBack()
    if FT.db.session then return nil end
    local now, z = time(), Zone()
    local kept, dropped = FT.db.sessions and FT.db.sessions[1], FT.db.lastDropped
    local last = kept
    if type(dropped) == "table" and (dropped.stop or 0) > ((kept and kept.stop) or 0) then last = dropped end
    if not (type(last) == "table" and last.auto and not last.trading and last.stop and now - last.stop <= TAKE_BACK
        and last.zone == z and not FINAL[last.endWhy or ""]) then return nil end
    if last == kept then table.remove(FT.db.sessions, 1) end
    FT.db.lastDropped = nil
    if type(last.name) == "string" and last.name:find(", %d+ min$") then last.name = nil end
    last.stop, last.worth, last.paused, last.idle, last.pausedAt, last.waking, last.endWhy = nil, nil, nil, nil, nil, nil, nil
    last.since, last.lastAt = now, now
    FT.db.session = last
    FT.Debug("farming session taken back up")
    FT.Fire("FT_SESSION_CHANGED")
    return last
end
function Ses.AutoMaybe(msg, money)
    if FT.S.autoSession == false or FT.db.session or not OutInTheWorld() then return end
    if not money and not OwnLoot(msg) then return end
    if Ses.TakeBack() then return end
    Ses.Start(true)
end

-- your pace: how long without loot means you've stopped (four of your usual gaps, 3 to 10 minutes)
function Ses.IdleAfter(s)
    local g = s and s.gaps
    if type(g) ~= "table" or #g < 4 then return IDLE_FIRST end
    local t = {}
    for i, v in ipairs(g) do t[i] = v end
    table.sort(t)
    return math.max(IDLE_MIN, math.min(IDLE_MAX, t[math.ceil(#t / 2)] * IDLE_GAPS))
end
local function NoteGap(s, now)
    if not (s.lastAt and not s.paused) then return end
    s.gaps = type(s.gaps) == "table" and s.gaps or {}
    s.gaps[#s.gaps + 1] = now - s.lastAt
    while #s.gaps > 20 do table.remove(s.gaps, 1) end
end

-- (Update 166, Jay: "it just ends as soon as I hop into another layer") a layer hop: you join someone's group, the
-- world reloads around you, you leave the group. Wolf can't see layers, but it sees those. For 3 minutes after any of
-- them a farming session only ends for your hearth, a flight, a trade or real loot elsewhere; the quiet rules (an inn,
-- 15 minutes paused) wait until the 3 minutes are up, and "somewhere else" isn't trusted.
local HOP_WINDOW = 180
local HOP_ENDS = { hearth = true, flight = true, ["farming now"] = true, ["trading now"] = true, instance = true,
    ["left the instance"] = true } -- (Update 170: leaving a dungeon is a loading screen too)
Ses.hopUntil = 0
function Ses.Hopping() return time() < (Ses.hopUntil or 0) end
function Ses.NoteHop() Ses.hopUntil = time() + HOP_WINDOW end
local grouped
FT.On("GROUP_ROSTER_UPDATE", function()
    local g = (IsInGroup and IsInGroup()) and true or false
    if g ~= (grouped or false) then Ses.NoteHop() end
    grouped = g
end)
FT.On("LOADING_SCREEN_ENABLED", function() Ses.NoteHop() end)
-- (Update 166) a real instance: a dungeon, a raid, a battleground or an arena. The game can say "inside" for other
-- places (the layer hop's world reload is the suspect): those aren't instances to a session
function Ses.RealInstance()
    if not IsInInstance then return false, nil end
    local inside, kind = IsInInstance()
    -- (Update 170, the audit: Update 148's lesson) the client can answer with secrets in a dungeon - a test on one is an
    -- error; then the zone's instance type, else not inside
    if FT.Secret and (FT.Secret(inside) or FT.Secret(kind)) then
        local it
        if GetInstanceInfo then it = select(2, GetInstanceInfo()) end
        if FT.Secret and FT.Secret(it) then return false, nil end
        inside, kind = it ~= nil and it ~= "none", it
    end
    if inside and (kind == "party" or kind == "raid" or kind == "pvp" or kind == "arena") then return true, kind end
    return false, nil
end

-- a farming session over, for a reason you'd agree with
local function AutoEnd(why)
    local s = FT.db and FT.db.session
    if not (s and s.auto) then return end
    -- (Update 166) just after a layer hop only the ends you'd always agree with count; the rest are checked again after
    if Ses.Hopping() and not HOP_ENDS[why] then return end
    FT.Debug("farming session over:", why)
    Ses.Stop(why)
end
Ses.AutoEnd = AutoEnd

-- (Update 175, Jay's /wolf session why: "Alterac Valley · 15 min, 523 loots") paused for going quiet: the clock counts
-- up to your last loot, never before it started running. The quiet stretch was taken off the whole session - time
-- logged out included, never counted to begin with - and ate the hours before it (10 hours down to 15 minutes)
local function PauseQuiet(s, now)
    local last = s.lastAt or s.start or now
    if s.since then s.secs = (s.secs or 0) + math.max(0, math.min(last, now) - s.since) end
    s.since, s.paused, s.idle, s.pausedAt = nil, true, true, last
    FT.Fire("FT_SESSION_CHANGED")
end
Ses.PauseQuiet = PauseQuiet

-- the idle check (every 30 seconds): paused after your quiet stretch (taken back off), over after 15 minutes
-- paused; a city or an inn for two minutes, or a flight: over
function Ses.AutoTick(now)
    local s = FT.db.session
    if not s then return end
    now = now or time()
    -- (Update 174) your own session: paused after a quarter hour with no loot or trade, the quiet time taken back off
    -- (it ran on and on, hours of nothing counted into your gold an hour); never ended
    if not s.auto then
        if not s.paused and now - (s.lastAt or s.start) > TRADE_IDLE then PauseQuiet(s, now) end
        return
    end
    if UnitOnTaxi and UnitOnTaxi("player") then return AutoEnd("flight") end
    -- (Update 142) a trading session lives in town: no city or inn ending; quiet for a quarter hour, paused; then the
    -- usual 15 minutes paused, over
    if s.trading then
        if not s.paused and now - (s.lastAt or s.start) > TRADE_IDLE then
            PauseQuiet(s, now)
            FT.Fire("FT_SESSION_CHANGED")
        elseif s.paused and now - (s.pausedAt or now) > AUTO_END then
            AutoEnd("paused")
        end
        return
    end
    if IsResting and IsResting() and not (s.openingAt and now - s.openingAt < OPENING_REST) then
        s.restAt = s.restAt or now
        if now - s.restAt >= REST_END then return AutoEnd("resting") end
    else
        s.restAt = nil
    end
    local idle = Ses.IdleAfter(s)
    if not s.paused and now - (s.lastAt or s.start) > idle then
        PauseQuiet(s, now)
        FT.Fire("FT_SESSION_CHANGED")
    elseif s.paused and now - (s.pausedAt or now) > AUTO_END then
        AutoEnd("paused")
    end
end
FT.Ticker(30, function() if FT.db then pcall(Ses.AutoTick) end end)

---------------------------------------------------------------------------
-- (Update 160) Pockets, boxes and runs
--   Pick Pocket: each one cast counts; the coin and items looted in the next few seconds came from the pocket.
--   A box opened (the loot window's source is an item, not a creature or a node): what comes out counts as the box's,
--   and the box you opened comes off the session's list (it was counted at what it holds). Opening them in town
--   counts too: into the run they came from when it ended in the last 3 hours (it's back on screen while you open
--   them), else into a session of its own.
--   A dungeon: each time you come back into it after leaving alive (a reset; not a corpse run), the run before is
--   closed - time and gold a run.
---------------------------------------------------------------------------
local PICK_POCKET = { [921] = true }
local pocketAt, pendingPocket = 0, false
local boxOpen, boxCounts, boxClosedAt = false, nil, 0
Ses.PICK_POCKET = PICK_POCKET

local function BoxCounts()
    local out = {}
    for id in pairs(FT.SRC_BOX or {}) do out[id] = FT.ItemCount and FT.ItemCount(id) or 0 end
    return out
end
-- the loot coming in now: from a pocket, from a box, or neither
local function LootFrom(now)
    if boxOpen or now - boxClosedAt <= BOX_WINDOW then return "box" end
    if now - pocketAt <= POCKET_WINDOW then return "pocket" end
    return nil
end
Ses.LootFrom = function() return LootFrom(time()) end
-- coin or an item's worth from a pocket or a box, into the session's count of it
local function Attribute(s, copper, now)
    local from = LootFrom(now)
    if from == "pocket" then
        if pendingPocket then s.pockets, pendingPocket = (s.pockets or 0) + 1, false end
        s.pocketValue = (s.pocketValue or 0) + copper
    elseif from == "box" then
        s.boxValue = (s.boxValue or 0) + copper
        s.openingAt = now
    end
end
Ses.Attribute = Attribute

-- boxes opened: off the list (their worth went with them), counted as opened
function Ses.OpenedBox(id, n)
    local s = FT.db.session
    if not (s and id and n and n > 0) then return end
    s.opened = s.opened or {}
    s.opened[id] = (s.opened[id] or 0) + n
    local had = s.items[id]
    if had and had > 0 then
        local left = math.max(0, had - n)
        if s.found and s.found[id] then s.found[id] = math.floor(s.found[id] * left / had) end
        s.items[id] = left > 0 and left or nil
        if s.found and left == 0 then s.found[id] = nil end
    end
    FT.Fire("FT_SESSION_LOOT")
end

-- a box opened with no session running: back into the run it came from (ended in the last 3 hours, boxes left in
-- it), else a session of its own - in town too
function Ses.ForBoxes()
    if FT.db.session then return FT.db.session end
    local last = FT.db.sessions and FT.db.sessions[1]
    -- (Update 183) never one from before a logout: opening a box brought Friday's session back, its hours and loot with it
    if last and (last.stop or 0) >= time() - RESUME_WITHIN and last.endWhy ~= "logged out"
        and (not last.who or last.who == FT.charKey) then
        local boxes = false
        for id in pairs(last.items or {}) do if Ses.IsBox(id) then boxes = true end end
        if boxes then
            table.remove(FT.db.sessions, 1)
            last.stop, last.worth, last.paused, last.idle, last.pausedAt = nil, nil, nil, nil, nil
            if type(last.name) == "string" and last.name:find(", %d+ min$") then last.name = nil end -- (named again when it ends)
            last.since, last.lastAt, last.opening = time(), time(), true
            FT.db.session = last
            FT.Fire("FT_SESSION_CHANGED")
            return last
        end
    end
    if FT.S.autoSession == false then return nil end
    Ses.Start(true)
    local s = FT.db.session
    if s then s.opening = true end
    return s
end

-- the bag item a loot window comes from (its GUID: the loot's source), nil when the game can't say; held: whether any
-- box is in your bags at all (the check when it can't)
local function SourceItem(guid)
    if not (C_Container and C_Container.GetContainerNumSlots and C_Item and C_Item.GetItemGUID and ItemLocation) then return nil end
    for bag = 0, 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local okLoc, loc = pcall(ItemLocation.CreateFromBagAndSlot, ItemLocation, bag, slot)
            local okG, g = false, nil
            if okLoc and loc then okG, g = pcall(C_Item.GetItemGUID, loc) end
            if okG and g == guid then
                local info = C_Container.GetContainerItemInfo(bag, slot)
                return info and info.itemID or nil
            end
        end
    end
    return nil
end
Ses.SourceItem = SourceItem
FT.On("LOOT_OPENED", function()
    local ok, guid = false, nil
    if GetLootSourceInfo then ok, guid = pcall(GetLootSourceInfo, 1) end
    -- (Update 156's lesson: in a dungeon the game may hand a hidden value - it can't be read, so it's no box)
    if not ok or (issecretvalue and issecretvalue(guid)) or type(guid) ~= "string" or not guid:find("^Item%-") then return end
    -- a box only (a clam, a bag of goods, a reward satchel isn't one): by the item itself when the game says which,
    -- else by whether you hold a box at all
    local id = SourceItem(guid)
    local counts = BoxCounts()
    if id then
        if not Ses.IsBox(id) then return end
    else
        local held = 0
        for _, n in pairs(counts) do held = held + n end
        if held == 0 then return end
    end
    boxOpen, boxCounts = true, counts
    local s = Ses.ForBoxes()
    if s then
        s.opening, s.openingAt = true, time()
        if s.paused and s.idle then s.since, s.paused, s.idle, s.pausedAt = time(), nil, nil, nil end
    end
end)
FT.On("LOOT_CLOSED", function()
    if not boxOpen then return end
    boxOpen, boxClosedAt = false, time()
    local before = boxCounts
    boxCounts = nil
    -- the bags update a moment later: which box went
    C_Timer.After(0.6, function()
        local after = BoxCounts()
        local any = false
        for id, n in pairs(before or {}) do
            local d = n - (after[id] or 0)
            if d > 0 then Ses.OpenedBox(id, d); any = true end
        end
        if not any and FT.db.session then FT.Fire("FT_SESSION_LOOT") end
    end)
end)

-- your hearthstone: done here; Pick Pocket: a pocket
FT.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spellID)
    if unit ~= "player" then return end
    if HEARTH[spellID] then AutoEnd("hearth") end
    if PICK_POCKET[spellID] then
        pocketAt = time()
        local s = FT.db and FT.db.session
        -- (Update 170, KiraFarm: every source counted once) the same mob picked twice counts once
        local guid = UnitGUID and UnitGUID("target")
        if guid and FT.Secret and FT.Secret(guid) then guid = nil end
        if guid and s then
            s.picked = type(s.picked) == "table" and s.picked or {}
            if s.picked[guid] then return end
            s.picked[guid] = true
            local n = 0
            for _ in pairs(s.picked) do n = n + 1 end
            if n > 300 then s.picked = { [guid] = true } end
        end
        if s and not s.paused then s.pockets, pendingPocket = (s.pockets or 0) + 1, false else pendingPocket = true end
    end
end)
-- a dungeon or a battleground: done out there (one inside starts on its own); back into the dungeon after leaving it:
-- the run before is closed
---------------------------------------------------------------------------
-- (Update 170, from KiraFarm) a dungeon or raid sets a farming session aside: entering one parks it (paused, kept), the
-- run inside is a session of its own, and leaving brings the farming session back as it was. A corpse run never
-- ends the run; grouped, stepping outside (a summon, a vendor trip) keeps it until 5 seconds alone outside alive, or a
-- different instance. Solo, a living exit ends it. Your own (manual) sessions aren't parked: they keep their runs.
---------------------------------------------------------------------------
local PARK_MAX = 3 * 3600   -- parked longer than this (you logged off inside, say): saved, not brought back
local GROUP_GRACE = 5       -- grouped and outside: this long alone, alive, ends the run
function Ses.Park()
    local s = FT.db.session
    if not (s and s.auto) then return end
    s.secs = Ses.Elapsed(s)
    s.since, s.paused, s.parkedAt = nil, true, time()
    FT.db.parked, FT.db.session = s, nil
    FT.Debug("farming session parked: a dungeon")
    FT.Fire("FT_SESSION_CHANGED")
end
function Ses.Unpark()
    local p = FT.db.parked
    if not p or FT.db.session then return end
    FT.db.parked = nil
    FT.db.session = p
    if time() - (p.parkedAt or 0) > PARK_MAX then
        Ses.Stop("parked too long")
        return
    end
    p.parkedAt, p.paused, p.idle, p.since, p.lastAt = nil, nil, nil, time(), time()
    FT.Debug("farming session back from the dungeon")
    FT.Fire("FT_SESSION_CHANGED")
end
function Ses.Parked() return FT.db and FT.db.parked end
local function Dead() return UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") and true or false end
local function Grouped() return IsInGroup and IsInGroup() and true or false end
-- out of a run: ends it, then the parked farming session comes back
local function LeaveRun(why)
    local s = FT.db.session
    if s and s.auto and s.runZone then AutoEnd(why) end
    if not FT.db.session then Ses.Unpark() end
end
local outsideCheck = 0
local function CheckOutside()
    outsideCheck = outsideCheck + 1
    local ticket = outsideCheck
    C_Timer.After(GROUP_GRACE, function()
        if ticket ~= outsideCheck then return end
        local s = FT.db.session
        local inside = Ses.RealInstance()
        if inside or Dead() then return end
        if s and s.auto and s.runZone and Grouped() then s.outside = true; return end -- (still grouped: the run waits)
        LeaveRun("left the instance")
    end)
end
FT.On("GROUP_ROSTER_UPDATE", function()
    local s = FT.db and FT.db.session
    if s and s.auto and s.runZone and s.outside and not Grouped() then CheckOutside() end
end)

FT.On("PLAYER_ENTERING_WORLD", function(login, reload)
    if not (login or reload) then Ses.NoteHop() end -- (Update 166) a loading screen: maybe a layer hop
    local s = FT.db and FT.db.session
    -- (Update 174) into a battleground or arena: a farming session there is over (secret answers included); one that
    -- started inside one by mistake (Update 170's) is over once you're out
    if s and s.auto and (Ses.InPvP() or (BATTLEGROUNDS[s.zone] and Zone() ~= s.zone)) then
        AutoEnd("instance")
        s = FT.db.session
    end
    -- (Update 175) your own session: paused while you're in a battleground or an arena (its time and loot not
    -- counted), back on once you're out
    if s and not s.auto then
        local now = time()
        if Ses.InPvP() then
            if not s.paused then
                if s.since then s.secs = (s.secs or 0) + math.max(0, now - s.since) end
                s.since, s.paused, s.idle, s.pausedAt, s.bg = nil, true, nil, now, true
                FT.Fire("FT_SESSION_CHANGED")
            end
        elseif s.bg then
            s.since, s.paused, s.pausedAt, s.bg, s.lastAt = now, nil, nil, nil, now
            FT.Fire("FT_SESSION_CHANGED")
        end
    end
    if not IsInInstance then return end
    local inside, kind = Ses.RealInstance() -- (Update 166: was IsInInstance - a layer hop read as an instance)
    local dungeon = inside and (kind == "party" or kind == "raid")
    -- (Update 170) out in the world with a farming session parked and no run: it comes back (a reload included)
    if not s then
        if not inside and Ses.Parked() and not Dead() then Ses.Unpark() end
        return
    end
    -- (Update 170) a farming session out in the world, into a dungeon or raid: parked, not ended
    if s.auto and dungeon and not s.runZone then return Ses.Park() end
    if s.auto and inside and Zone() ~= (s.runZone or s.zone) then
        AutoEnd("instance") -- (a different instance: the run before is over; a parked one stays parked)
        return
    end
    -- (Update 170) out of the instance alive: grouped, the run waits (a summon, a vendor trip) until 5 seconds alone
    -- outside; solo, it's over and the parked farming session comes back. A corpse run changes nothing
    if s.auto and s.runZone and not inside then
        if Dead() then return end
        if Grouped() then s.outside = true; CheckOutside(); return end
        return LeaveRun("left the instance")
    end
    if s.auto and s.runZone and inside then s.outside = nil end
    if inside and (kind == "party" or kind == "raid") then
        s.runZone = s.runZone or Zone()
        if Zone() == s.runZone and s.leftRun then
            local sum = Ses.Summary(s)
            s.runs = type(s.runs) == "table" and s.runs or {}
            s.runs[#s.runs + 1] = { secs = math.floor(sum.secs - (s.runFromSecs or 0)), worth = math.floor(sum.worth - (s.runFromWorth or 0)) }
            s.runFromSecs, s.runFromWorth, s.leftRun = math.floor(sum.secs), math.floor(sum.worth), nil
            FT.Fire("FT_SESSION_CHANGED")
        end
    elseif s.runZone and not inside and not (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then
        s.leftRun = true -- (out as a ghost: a corpse run, the same run)
    end
end)

-- what a loot is, for a session's kind: herbs, mining, skinning, cloth, or mobs
local function LootKind(id)
    local k = id and FT.Farm and FT.Farm.KindOf(id)
    return k and AUTO_KIND[k] or "mobs"
end

-- a loot after an idle pause: somewhere else or something else - a new session; the same, twice within 3 minutes -
-- on again (from the first). true: this loot goes on to be counted (in the session there is now)
local function Wake(s, id, n, msg)
    if not (s and s.paused and s.idle) then return true end
    local now = time()
    if (s.zone ~= Zone() and not Ses.Hopping()) or ((s.loots or 0) >= 3 and id and LootKind(id) ~= KindOf(s)) then
        AutoEnd("somewhere else")
        Ses.AutoMaybe(msg)
        return true
    end
    local w = s.waking
    -- (a second loot line in the same second is the same node or corpse: not a second loot)
    if w and now > w.t and now - w.t <= WAKE_WITHIN then
        s.since, s.paused, s.idle, s.pausedAt, s.waking = w.t, nil, nil, nil, nil
        for wid, wn in pairs(w.items or {}) do s.items[wid] = (s.items[wid] or 0) + wn end
        s.money = (s.money or 0) + (w.money or 0)
        s.loots = (s.loots or 0) + (w.loots or 0)
        FT.Fire("FT_SESSION_CHANGED")
        return true
    end
    -- the first: held until a second shows you're back (more of it in the same second: added to it)
    if not (w and w.t == now) then s.waking = { t = now, items = {}, money = 0, loots = 0 } end
    if id then s.waking.items[id] = (s.waking.items[id] or 0) + (n or 1); s.waking.loots = s.waking.loots + 1 end
    return false
end

-- (Update 170, KiraFarm: "item and coin messages are ignored while the mailbox, merchant or trade window is open")
-- a vendor's goods you buy, your mail and a trade arrive as "You receive item:" too: none of it is loot. While one of
-- the three is open, and for 0.6 seconds after (the last line can come just after it closes), no line counts - a
-- trade's gold is counted on its own (TRADE_*), what you sell to a vendor never was
local busy, busyUntil = {}, 0
local BUSY_AFTER = 0.6
for open, close in pairs({ MAIL_SHOW = "MAIL_CLOSED", MERCHANT_SHOW = "MERCHANT_CLOSED", TRADE_SHOW = "TRADE_CLOSED" }) do
    FT.On(open, function() busy[open] = true end)
    FT.On(close, function() busy[open] = nil; busyUntil = GetTime() + BUSY_AFTER end)
end
-- (Update 180, Jay: "Session tracker no longer tracks anything" after a Stormwind visit) a window counts as open only
-- while it's on screen: a close the game never said (or Wolf never heard) held every loot line after it, until a
-- reload. The game's own frame for each; one that doesn't exist (an addon's own) keeps the events' word.
local BUSY_FRAMES = { MAIL_SHOW = "MailFrame", MERCHANT_SHOW = "MerchantFrame", TRADE_SHOW = "TradeFrame" }
local BUSY_WORDS = { MAIL_SHOW = "the mailbox", MERCHANT_SHOW = "a vendor", TRADE_SHOW = "a trade" }
Ses.busyCleared = nil
local function StaleBusy()
    for open in pairs(busy) do
        local f = _G[BUSY_FRAMES[open]]
        if type(f) == "table" and f.IsShown and not f:IsShown() then
            busy[open] = nil
            Ses.busyCleared = { what = BUSY_WORDS[open], t = time() }
            FT.Debug("session: " .. BUSY_WORDS[open] .. " was still marked open - closed now")
        end
    end
end
function Ses.Busy()
    if next(busy) ~= nil then StaleBusy() end
    return next(busy) ~= nil or GetTime() < busyUntil
end
-- what's open, in words ("the mailbox, a vendor"), nil when nothing is
function Ses.BusyWords()
    if next(busy) ~= nil then StaleBusy() end
    local out = {}
    for open in pairs(busy) do out[#out + 1] = BUSY_WORDS[open] end
    table.sort(out)
    return #out > 0 and table.concat(out, ", ") or nil
end

-- (Update 174, Jay: "it's not counting the different zones I'm going") a farming session is one zone: a second loot
-- of your own in another zone within 3 minutes closes it and starts the next one there (one loot isn't enough - a
-- mob at the border, a herb just over the line). Not a dungeon's run (it has its own rules), not a trading session,
-- not right after a layer hop (Update 166), never your own session
local NEW_ZONE_WITHIN = 180
function Ses.ZoneCheck(msg, money)
    local s = FT.db.session
    if not (s and s.auto and not s.runZone and not s.trading and not s.paused) then return end
    local z = Zone()
    if z == s.zone or z == "?" or Ses.Hopping() or not OutInTheWorld() then s.elsewhere = nil; return end
    if not money and not OwnLoot(msg or "") then return end
    local now, e = time(), s.elsewhere
    if e and e.zone == z and now - e.t <= NEW_ZONE_WITHIN then
        s.elsewhere = nil
        AutoEnd("new zone")
        if not FT.db.session then Ses.AutoMaybe(msg, money) end
        return
    end
    s.elsewhere = { zone = z, t = now }
end
-- (Update 174) your own session pauses when you've gone quiet too (it never ends on its own): the next loot or trade
-- puts it back on, the quiet time not counted
local function WakeOwn(s)
    if s and not s.auto and s.paused and s.idle then
        s.since, s.paused, s.idle, s.pausedAt = time(), nil, nil, nil
        FT.Fire("FT_SESSION_CHANGED")
    end
end
Ses.WakeOwn = WakeOwn

FT.On("CHAT_MSG_LOOT", function(msg)
    -- (Update 180) the last loot line and what became of it, for /wolf session why
    local seen = { t = time() }
    Ses.lastSeen = seen
    if Ses.Busy() then seen.why = string.format(L["not counted: %s open"], Ses.BusyWords() or L["a window just closed"]) return end
    if type(msg) == "string" then Ses.ZoneCheck(msg) end
    if not FT.db.session and type(msg) == "string" then Ses.AutoMaybe(msg) end
    local s = FT.db.session
    WakeOwn(s)
    local id, n = Ses.ParseLoot(msg)
    if s and s.auto then
        -- only your own loot keeps a farming session going (an item handed to you doesn't)
        if not OwnLoot(msg) then return end
        -- (Update 142) out looting after trading in town: the trading session ends, a farming one starts (in town -
        -- a lockbox, a clam - it's just counted)
        if s.trading and OutInTheWorld() then
            AutoEnd("farming now")
            Ses.AutoMaybe(msg)
            s = FT.db.session
            if not s then return end
        end
        if s.paused and s.idle then
            if not Wake(s, id, n, msg) then
                if FT.Farm and FT.Farm.TakeWindows then FT.Farm.TakeWindows(id, true) end -- (its node waits with it)
                return
            end
            s = FT.db.session
        end
    end
    if not s or s.paused then
        seen.why = not s and ((type(msg) == "string" and OwnLoot(msg)) and L["no session started"] or L["not your own loot"]) or L["not counted: the session is paused"]
        return
    end
    seen.why = id and L["counted"] or L["not an item Wolf could read"]
    if id then
        local now = time()
        if s.auto then NoteGap(s, now) end
        s.items[id] = (s.items[id] or 0) + n
        NoteFrom(s, id)
        NoteZone(s)
        -- what it was worth when found (the session's page shows then against now)
        s.found = s.found or {}
        s.found[id] = (s.found[id] or 0) + math.floor((Ses.UnitValue(id) or 0) * n)
        s.lastLoot, s.lastN, s.lastT = id, n, now
        s.lastAt, s.loots = now, (s.loots or 0) + 1
        Attribute(s, math.floor((Ses.UnitValue(id) or 0) * n), now) -- (Update 160) a pocket's or a box's
        FT.Fire("FT_SESSION_LOOT", id, n)
    end
end)
FT.On("CHAT_MSG_MONEY", function(msg)
    if Ses.Busy() then return end -- (Update 170: no coin counts while the mailbox, a vendor or a trade is open)
    -- (Update 142) coin looted after trading in town: the trading session ends, a farming one starts
    local t = FT.db.session
    if t and t.trading and Ses.ParseMoney(msg) > 0 and OutInTheWorld() then AutoEnd("farming now") end
    if Ses.ParseMoney(msg) > 0 then Ses.ZoneCheck(msg, true) end
    if not FT.db.session and Ses.ParseMoney(msg) > 0 then Ses.AutoMaybe(msg, true) end
    local s = FT.db.session
    if Ses.ParseMoney(msg) > 0 then WakeOwn(s) end
    if s and s.auto and s.paused and s.idle then
        -- (coin wakes it the same way: twice; the coin of the first is held with it)
        if not Wake(s, nil, nil, msg) then
            if s.waking then s.waking.money = (s.waking.money or 0) + Ses.ParseMoney(msg); s.waking.loots = (s.waking.loots or 0) + 1 end
            if FT.Farm and FT.Farm.TakeWindows then FT.Farm.TakeWindows(nil, true) end
            return
        end
        s = FT.db.session
    end
    if not s or s.paused then return end
    local c = Ses.ParseMoney(msg)
    if c > 0 then
        local now = time()
        if s.auto then NoteGap(s, now) end
        s.money = (s.money or 0) + c
        NoteFrom(s, nil)
        NoteZone(s)
        s.lastAt, s.loots = now, (s.loots or 0) + 1
        local from = LootFrom(now)
        if from == "pocket" then s.pocketGold = (s.pocketGold or 0) + c; s.pocketValue = (s.pocketValue or 0) - c end
        if from == "box" then s.boxGold = (s.boxGold or 0) + c; s.boxValue = (s.boxValue or 0) - c end
        Attribute(s, c, now) -- (Update 160) (gold kept apart from the items' worth: "57g from pockets")
        FT.Fire("FT_SESSION_LOOT")
    end
end)
-- (Update 141, Jay: "track traded gold as well, for people selling summons/ports/enchants in town") a finished trade:
-- the gold they put in less the gold you put in, read while the trade window is open (the last amounts both of you
-- accepted), counted when the game says the trade is done. Only into a session that's running.
local tradeIn, tradeOut = 0, 0
local function TradeRead()
    tradeIn = (GetTargetTradeMoney and GetTargetTradeMoney()) or 0
    tradeOut = (GetPlayerTradeMoney and GetPlayerTradeMoney()) or 0
end
FT.On("TRADE_SHOW", function() tradeIn, tradeOut = 0, 0 end)
FT.On("TRADE_MONEY_CHANGED", TradeRead)
FT.On("TRADE_ACCEPT_UPDATE", TradeRead)
-- (Update 142, Jay: yes - trades start a session by themselves) a trade that brought gold with no session running
-- starts a trading one (the farming kind: it ends on its own, and it's kept only if trades brought gold); a farming
-- session sitting paused gives way to it; a paused trading one wakes. Your own session just counts it.
function Ses.Traded(net)
    if not net or net == 0 or not FT.db then return end
    local s = FT.db.session
    if net > 0 and FT.S.autoSession ~= false then
        if s and s.auto and not s.trading and s.paused then
            AutoEnd("trading now")
            s = FT.db.session
        end
        if not s then
            Ses.Start(true)
            s = FT.db.session
            if s then s.trading, s.lastAt = true, time() end
        elseif s.trading and s.paused then
            s.since, s.paused, s.idle, s.pausedAt = time(), nil, nil, nil
            FT.Fire("FT_SESSION_CHANGED")
        end
    end
    if net > 0 then WakeOwn(s) end
    if not s or s.paused then return end
    -- (once a trade, however many times the game's line arrives: kept on the session itself)
    local now = time()
    if s.tradeAt == now then return end
    s.tradeAt = now
    s.trade = (s.trade or 0) + net
    s.trades = (s.trades or 0) + 1
    s.lastAt = time()
    FT.Fire("FT_SESSION_LOOT")
end
FT.On("UI_INFO_MESSAGE", function(...)
    local done = ERR_TRADE_COMPLETE or "Trade complete."
    for i = 1, select("#", ...) do
        if select(i, ...) == done then
            Ses.Traded(tradeIn - tradeOut)
            tradeIn, tradeOut = 0, 0
            return
        end
    end
end)
FT.On("TRADE_CLOSED", function() C_Timer.After(1, function() tradeIn, tradeOut = 0, 0 end) end)

-- away from the keyboard: paused, and on again when you're back (only if AFK paused it)
FT.On("PLAYER_FLAGS_CHANGED", function(unit)
    if unit ~= "player" or not FT.db.session then return end
    local afk = UnitIsAFK and UnitIsAFK("player")
    -- (Update 148, Jay's error: "attempt to perform boolean test on local 'afk' (a secret boolean value)") Forever's
    -- client can hand back a secret: one an addon can't read. Then the session stays as it is
    if FT.Secret(afk) then return end
    local s = FT.db.session
    if afk and not s.paused then
        Ses.Pause(true)
        s.afk, s.pausedAt = true, time() -- (Update 183: a time to end by - an AFK pause never ended a farming session)
    elseif not afk and s.paused and s.afk then
        Ses.Pause(false)
    end
end)
-- logged out mid-session: the time away doesn't count
FT.On("PLAYER_LOGOUT", function()
    local s = FT.db.session
    if s then s.outAt = time() end
    if s and not s.paused then
        s.secs = Ses.Elapsed(s)
        s.since = nil
        s.resume = true
    end
end)
-- (Update 166) farming sessions saved with their time counted twice: active time can't be longer than start to
-- stop, so those that say so are halved (once; those with a long pause in them can't be told apart, and stay)
function Ses.FixDoubled()
    if FT.db.secsFix166 then return end
    for _, x in ipairs(FT.db.sessions or {}) do
        if type(x) == "table" and x.auto and x.start and x.stop and (x.secs or 0) > x.stop - x.start + 5 then
            x.secs = math.floor(x.secs / 2)
        end
    end
    FT.db.secsFix166 = true
end
-- (Update 183, Jay: "logged on a new character and tracker still shows old one") the saved data is the whole account's,
-- and a session went on with whoever logged in next. It belongs to the character that started it: another one logging in
-- ends it, at the time the first left. Your own (started by hand) ends too after an hour logged out - it never ended at
-- all, and ran from Friday to Sunday. A quick relog of the same character still goes on. true: it was ended
local OWN_OUT_END = 3600
function Ses.AtLogin()
    local function Old(s)
        local last = s.outAt or s.lastAt or s.start or 0
        -- (one from before Update 183 doesn't say whose it is: somewhere else than here, it isn't taken for yours)
        if s.who and s.who ~= FT.charKey then return "another character", last end
        if not s.who and s.zone ~= Zone() then return "logged out", last end
        if not s.auto and time() - last > OWN_OUT_END then return "logged out", last end
    end
    -- (a farming session set aside for a dungeon run: the same, and saved, not brought back to someone else)
    local p = FT.db.parked
    local why, at = nil, nil
    if p then why, at = Old(p) end
    if why then
        local s = FT.db.session
        FT.db.session, FT.db.parked = p, nil
        Ses.Stop(why, math.min(time(), at))
        FT.db.session = s
    end
    local s = FT.db.session
    if not s then return why ~= nil end
    why, at = Old(s)
    if not why then s.who = s.who or FT.charKey return false end
    s.since, s.resume = nil, nil
    Ses.Stop(why, math.min(time(), at))
    return true
end
FT.On("FT_READY", function()
    Ses.FixDoubled()
    Ses.AtLogin()
    local s = FT.db.session
    if s and s.auto then
        -- a farming session: a /reload goes straight on; longer away, the quiet time is taken off and it waits
        -- paused for the next loot; 30 minutes or more since the last loot, it's over
        local now = time()
        local last = s.lastAt or s.start
        if s.resume then
            s.resume = nil
            if now - last <= Ses.IdleAfter(s) then
                s.since = now
            else
                s.secs = math.max(0, (s.secs or 0) - math.max(0, (s.outAt or now) - last))
                s.paused, s.idle, s.pausedAt = true, true, last
            end
        end
        -- (Update 72) logged out 10 minutes, or 15 since the last loot: over
        if now - last > AUTO_END or (s.outAt and now - s.outAt > OUT_END) then
            -- (Update 183, Jay: a Friday session was "now" on Sunday) it ended when you left, and says so
            Ses.Stop("logged out", math.min(now, s.outAt or last))
        else FT.Fire("FT_SESSION_CHANGED") end
        return
    end
    if s and s.resume then
        s.since, s.resume = time(), nil
        FT.Print(L["Your session goes on (the time logged out doesn't count)."])
        FT.Fire("FT_SESSION_CHANGED")
    end
end)

---------------------------------------------------------------------------
-- The market recap at login (one line, like a stock app's morning summary) and sell-day pings: something you own
-- on a good day to sell - once a day each, a few at most, in one line
---------------------------------------------------------------------------
local loginAt
FT.On("FT_READY", function() loginAt = time() end)

local function BestMove()
    local best
    for _, d in ipairs(FT.Deals.List() or {}) do
        if not best or (d.profit or 0) > (best.profit or 0) then best = d end
    end
    if not best then return nil end
    local H = FT.House
    local what = FT.ItemText(best.id)
    local how = (best.kind == "HOUSES" and string.format(L["carry %s to %s"], what, H.Name(best.sellHouse)))
        or (best.kind == "VENDOR" and string.format(L["vendor %s"], what)) or string.format(L["flip %s"], what)
    return how .. " " .. FT.C("up", "(+" .. FT.Money(math.floor(best.profit), "short") .. ")")
end

function P.Recap()
    local rows, total = P.Rows()
    local worth = (total or 0) + P.Gold()
    local r = FT.db.recap or {}
    FT.db.recap = r
    local bits = { string.format(L["Portfolio %s"], FT.Money(math.floor(worth), "short")) }
    if r.worth and r.worth > 0 then
        bits[1] = bits[1] .. " " .. FT.Pct(worth / r.worth - 1) .. FT.C("dim", " " .. L["since last time"])
    end
    local toSell = 0
    for _, h in ipairs(rows) do if h.signal == "SELL" or h.signal == "TRIM" then toSell = toSell + 1 end end
    if toSell > 0 then bits[#bits + 1] = string.format(L["%d worth selling (Portfolio > Sell yours)"], toSell) end
    local move = BestMove()
    if move then bits[#bits + 1] = L["best move"] .. ": " .. move end
    local right, n = FT.An.Scorecard()
    if n >= 10 then bits[#bits + 1] = FT.C("dim", string.format(L["its calls: %d%% right"], math.floor(right / n * 100 + 0.5))) end
    FT.Print(FT.C("accent", L["Market recap"]) .. "  " .. table.concat(bits, FT.C("dim", "  ·  ")))
    r.worth, r.t = worth, time()
end

-- (v0.25: the Eye says this at login, with your moves - P.Recap stays for /wolf recap)

function P.SellPings()
    if FT.S.sellPing == false then return end
    if loginAt and time() - loginAt < 90 then return end -- the recap just said it
    local today = FT.Day()
    local pinged = FT.db.pinged
    if not pinged or pinged.day ~= today then pinged = { day = today }; FT.db.pinged = pinged end
    local lines = {}
    for _, h in ipairs((P.Rows())) do
        if #lines >= 3 then break end
        if not pinged[h.id] and (h.signal == "SELL" or h.signal == "TRIM") and (h.strength or 0) >= 2 then
            local s = FT.An.Stats(h.id)
            pinged[h.id] = true
            local _, _, _, _, link = FT.Item(h.id)
            lines[#lines + 1] = (link or FT.ItemText(h.id)) .. " x" .. FT.Num(h.qty)
                .. (s.dev and (" " .. FT.Pct(s.dev)) or "")
        end
    end
    if #lines > 0 then
        FT.Print(FT.C("up", L["Good day to sell"]) .. "  " .. table.concat(lines, FT.C("dim", "  ·  ")))
    end
end
-- (v0.25: what to sell is the Eye's, once it knows enough - FT.Eye)

---------------------------------------------------------------------------
-- Auctionator shopping lists: a list of ours (deals to buy, a craft's materials) as one of Auctionator's, so
-- buying is a click away in its Shopping tab (Auctionator.API.v1; without it: the names in chat)
---------------------------------------------------------------------------
-- (v0.68) each entry an itemID, or { id, qty (how many to buy), max (the most to pay a unit, copper) }: the list
-- then stops at your price and counts down to your number, in Auctionator
function FT.ToAuctionator(listName, ids, quiet)
    local names, seen, opts = {}, {}, {}
    for _, x in ipairs(ids or {}) do
        local id = type(x) == "table" and x.id or x
        local name = id and FT.Item(id)
        if name and not seen[name] then
            seen[name] = true
            names[#names + 1] = name
            if type(x) == "table" then opts[name] = x end
        end
    end
    if #names == 0 then
        if not quiet then FT.Tell(L["Nothing to put in a list yet."]) end
        return false
    end
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    local caller = "WolfOfBootyBay"
    if api and api.CreateShoppingList then
        local terms = {}
        for _, name in ipairs(names) do
            local ok, term = false, nil
            local o = opts[name]
            local q = { searchString = name, isExact = true }
            if o and o.max and o.max > 0 then q.maxPrice = math.floor(o.max) end
            if o and o.qty and o.qty > 0 then q.quantity = math.floor(o.qty) end
            if api.ConvertToSearchString then
                ok, term = pcall(api.ConvertToSearchString, caller, q)
                -- (an older Auctionator without these fields: the plain search)
                if not (ok and type(term) == "string") then ok, term = pcall(api.ConvertToSearchString, caller, { searchString = name, isExact = true }) end
            end
            terms[#terms + 1] = (ok and type(term) == "string") and term or ('"' .. name .. '"')
        end
        if api.DeleteShoppingList then pcall(api.DeleteShoppingList, caller, listName) end
        local ok = pcall(api.CreateShoppingList, caller, listName, terms)
        if ok then
            if not quiet then FT.Tell(string.format(L["Auctionator shopping list \"%s\": %d items. Open Auctionator's Shopping tab at the auction house."], listName, #names)) end
            return true
        end
    end
    if not quiet then FT.Tell(string.format(L["Search these in Auctionator: %s"], table.concat(names, ", "))) end
    return false
end

---------------------------------------------------------------------------
-- (Update 69) Positions: what what you hold cost you, what it's worth now, and how to get out of it.
-- Basis: your auction house buys (the mail, FT.Paid), and what you picked up at its worth the moment you looted it
-- (FT.db.basis). Something held before Wolf kept this starts at its price the first day Holdings sees it.
---------------------------------------------------------------------------
local function Basis()
    local b = FT.db and FT.db.basis
    if type(b) ~= "table" then
        b = {}
        if FT.db then FT.db.basis = b end
    end
    return b
end

-- (Update 97, Jay: "we gotta make sure it's accurate numbers") the loot is kept as lots, a day's loot in one, so what
-- you hold is priced at the loots it came from (the newest first, as with buys) - not at the average of every one
-- you ever looted and long since sold. { t, lots = { { t, q, v, seeded }, ... } } oldest first; a record from before
-- (q, v, t) becomes one lot.
local MAX_LOTS = 40
local function LotsOf(x)
    if not x.lots then
        x.lots = {}
        if (x.q or 0) > 0 then x.lots[1] = { t = x.t or time(), q = x.q, v = x.v or 0, seeded = x.seeded } end
        x.q, x.v, x.seeded = nil, nil, nil
    end
    -- the oldest two as one past the cap
    while #x.lots > MAX_LOTS do
        local a, b = x.lots[1], x.lots[2]
        b.q, b.v, b.t, b.seeded, b.made = a.q + b.q, a.v + b.v, a.t, a.seeded and b.seeded or nil, a.made and b.made or nil
        table.remove(x.lots, 1)
    end
    return x.lots
end

FT.On("CHAT_MSG_LOOT", function(msg)
    if not (FT.db and Ses.ParseLoot) then return end
    local id, n = Ses.ParseLoot(msg)
    -- (Update 112) what you make counts too, as made (it was "held before Wolf" until now)
    local made
    if not id then
        id, n = Ses.ParseCreate(msg)
        made = id and true or nil
        if made and FT.Journal and FT.Journal.Made then FT.Journal.Made(id, n or 1) end
    end
    if not id then return end
    local v = FT.Worth(id)
    if not v then return end
    n = n or 1
    local b = Basis()
    local x = b[id]
    if not x then x = { t = time() }; b[id] = x end
    local lots = LotsOf(x)
    local last = lots[#lots]
    if last and not last.seeded and last.made == made and FT.Day(last.t) == FT.Day() then
        last.q, last.v = last.q + n, last.v + v * n
    else
        lots[#lots + 1] = { t = time(), q = n, v = v * n, made = made }
        LotsOf(x)
    end
end)

local SELL_SHARE = 0.2 -- of a day's sales one seller can take without pushing the price down
-- { held, unit (what each cost you), bought, boughtEach, picked, seeded, since, now (worth each), gain, pct, perDay,
--   demandDays, sellDays, postToday, raid = FT.Futures.DemandAhead } for an item you hold (nil: not held)
-- What you hold: the auction buys you still hold first (FT.Paid: what you paid), the rest from your loot, the newest
-- lots first (its worth when looted); past those, held from before Wolf: its worth the first day seen.
function FT.Position(itemID, held)
    if not (itemID and held and held > 0) then return nil end
    local now = FT.Worth(itemID)
    local paid = FT.Paid(itemID)
    local cost, have, bought, boughtEach = 0, 0, 0, nil
    if paid and paid.unit and paid.unit > 0 then
        if paid.manual then
            -- a price you typed: all of it
            cost, have = paid.unit * held, held
        else
            bought = math.min(held, paid.qty or 0)
            boughtEach = paid.bought or paid.unit
            cost, have = boughtEach * bought, bought
        end
    end
    -- (Update 187) just bought, its letter not opened yet: what it cost, not "had it"
    if not (paid and paid.manual) then
        for _, x in ipairs(FT.db.transit or {}) do
            local n = x.ah and x.cost and x.items and x.items[itemID] or 0
            n = math.min(n, held - have)
            if n > 0 then
                cost, have, bought = cost + n * x.cost, have + n, bought + n
                boughtEach = cost / have
            end
        end
    end
    local b = Basis()
    local x = b[itemID]
    local picked, seededQ, madeQ, since = 0, 0, 0, paid and paid.first or bought > 0 and time() or nil
    if have < held then
        if not x then x = { t = time() }; b[itemID] = x end
        local lots = LotsOf(x)
        for i = #lots, 1, -1 do
            if have >= held then break end
            local lot = lots[i]
            local take = math.min(lot.q, held - have)
            if take > 0 then
                cost, have = cost + take * (lot.v / lot.q), have + take
                if lot.seeded then seededQ = seededQ + take elseif lot.made then madeQ = madeQ + take else picked = picked + take end
                since = math.min(since or lot.t, lot.t)
            end
        end
        if have < held and now then
            -- held from before: from today's worth, kept as the oldest lot
            local rest = held - have
            local first = lots[1]
            if first and first.seeded then
                first.q, first.v = first.q + rest, first.v + rest * now
            else
                table.insert(lots, 1, { t = time(), q = rest, v = rest * now, seeded = true })
            end
            cost, have, seededQ = cost + rest * now, held, seededQ + rest
            since = math.min(since or time(), lots[1].t)
        end
    end
    local p = { held = held, now = now, bought = bought, boughtEach = boughtEach, picked = picked, made = madeQ,
        seeded = seededQ > 0 or nil, seededQ = seededQ, since = since }
    if have > 0 then
        p.unit = cost / have
        if now then
            p.gain = (now - p.unit) * held
            p.pct = p.unit > 0 and (now - p.unit) / p.unit or nil
        end
    end
    local rate = FT.Sales.Rate(itemID)
    if rate and (rate.perDay or 0) > 0 then
        p.perDay = rate.perDay
        p.demandDays = held / rate.perDay
        p.postToday = math.max(1, math.floor(rate.perDay * SELL_SHARE))
        p.sellDays = held / math.max(rate.perDay * SELL_SHARE, 0.2)
    end
    p.raid = FT.Futures and FT.Futures.DemandAhead and FT.Futures.DemandAhead(itemID) or nil
    -- (Update 73) at the Black Market's ceiling it can't climb for the raids: nothing to hold for
    local cap = FT.PriceCap and FT.PriceCap(itemID)
    if cap and p.raid and (FT.Price(itemID) or 0) >= cap * 0.9 then p.raid, p.capped = nil, cap end
    return p
end

-- the hover's lines: { {left, right}, ... }
function FT.PositionLines(p)
    if not p then return {} end
    local L, out = FT.L, {}
    if p.unit and p.now then
        local how = {}
        if p.bought > 0 then how[#how + 1] = string.format(L["bought %s"], FT.Num(p.bought)) end
        if p.picked > 0 then how[#how + 1] = string.format(L["picked up %s"], FT.Num(p.picked)) end
        if (p.made or 0) > 0 then how[#how + 1] = string.format(L["made %s"], FT.Num(p.made)) end
        if p.seeded then how[#how + 1] = string.format(L["held since %s"], date("%m/%d", p.since)) end
        out[#out + 1] = { L["You got it at"], string.format("%s %s", FT.Money(math.floor(p.unit), "short"),
            #how > 0 and ("(" .. table.concat(how, ", ") .. ")") or "") }
        out[#out + 1] = { L["Since then"], FT.C((p.gain or 0) >= 0 and "up" or "down", string.format("%s%s (%s)",
            (p.gain or 0) >= 0 and "+" or "-", FT.Money(math.floor(math.abs(p.gain or 0)), "short"), FT.Pct(p.pct or 0))) }
    end
    if p.demandDays then
        out[#out + 1] = { L["Days of demand you hold"], string.format(L["%s (it sells %s a day)"],
            FT.Num(math.max(1, math.floor(p.demandDays + 0.5))), FT.Num(math.floor(p.perDay + 0.5))) }
        out[#out + 1] = { L["Selling it all"], string.format(L["%s days at %s a day, so the price holds"],
            FT.Num(math.max(1, math.ceil(p.sellDays))), FT.Num(p.postToday)) }
    end
    if p.raid and p.raid.days then
        local start = math.max(0, p.raid.days - 7)
        out[#out + 1] = { L["Sell window"], start <= 0 and FT.C("up", string.format(L["now: the raids open in %d days"], p.raid.days))
            or string.format(L["from %d days from now (the raids open in %d)"], start, p.raid.days) }
    elseif p.postToday then
        out[#out + 1] = { L["Post today"], FT.Num(math.min(p.held, p.postToday)) }
    end
    return out
end

-- (Update 69) the raid early warning: once per raid opening, a chat line when it's a week or two away and you hold
-- what its consumables are made of
local function RaidWarning()
    if not (FT.db and FT.Futures and FT.Futures.Days and FT.Port and FT.Port.Holdings) then return end
    local days, ev = FT.Futures.Days()
    if not (days and ev and ev.t and days <= 14 and days >= 3) then return end
    FT.db.told = FT.db.told or {}
    if FT.db.told.raidWarn == ev.t then return end
    local worth, n, best, bestV = 0, 0, nil, 0
    for id, h in pairs(FT.Port.Holdings()) do
        if (h.total or 0) > 0 and FT.Futures.DemandAhead(id) then
            local v = (FT.Worth(id) or 0) * h.total
            worth, n = worth + v, n + 1
            if v > bestV then best, bestV = id, v end
        end
    end
    if n == 0 or worth < 10000 then return end
    if FT.ChatAction then FT.ChatAction("holdings", function() FT.Show(); FT.ShowSub("you", "portfolio") end) end
    FT.Say(2, string.format(FT.L["Raids open in %d days: you hold %d things raid consumables are made of (%s, most in %s). They usually climb toward raid night: start posting about a week out."],
        days, n, FT.Money(math.floor(worth), "gold"), FT.ItemText(best)) .. " " .. (FT.ChatLink and FT.ChatLink("holdings", FT.L["Holdings"]) or ""),
        function() FT.db.told.raidWarn = ev.t end)
end
FT.LoginOffer(function() RaidWarning() end)
FT.RaidWarning = RaidWarning

-- (Update 69) the weekly recap: once a week, the first time prices are in, one chat line - what the auction house
-- brought you in the last 7 days, your best trade, what you picked up, and what you hold on paper
local function WeeklyRecap()
    if not (FT.db and FT.Journal and FT.Journal.Summary) then return end
    FT.db.told = FT.db.told or {}
    local week = math.floor((time() - 4 * 86400) / (7 * 86400)) -- (weeks from a Monday)
    if FT.db.told.recap == week then return end
    if FT.db.told.recap == nil then FT.db.told.recap = week return end -- (not the first week Wolf counts: nothing to sum yet)
    local tot, rows = FT.Journal.Summary(time() - 7 * 86400)
    local best
    for _, r in ipairs(rows) do if r.id and r.result > 0 and (not best or r.result > best.result) then best = r end end
    local picked = 0
    for id, n in pairs(FT.Eye and FT.Eye.Looted and FT.Eye.Looted(7) or {}) do picked = picked + (FT.Worth(id) or 0) * n end
    if tot.income <= 0 and picked < 10000 then return end
    local L = FT.L
    local bits = { string.format(L["%s from sales"], FT.Money(math.floor(tot.income), "gold")) }
    if best then bits[#bits + 1] = string.format(L["best: %s +%s"], FT.ItemText(best.id), FT.Money(best.result, "gold")) end
    if picked >= 10000 then bits[#bits + 1] = string.format(L["picked up %s"], FT.Money(math.floor(picked), "gold")) end
    if FT.ChatAction then FT.ChatAction("trades", function() FT.Show(); FT.ShowSub("you", "journal") end) end
    FT.Say(6, string.format(L["Your week: %s."], table.concat(bits, ", ")) .. " "
        .. (FT.ChatLink and FT.ChatLink("trades", L["Sales"], "") or ""), function() FT.db.told.recap = week end)
end
FT.LoginOffer(function() WeeklyRecap() end)
FT.WeeklyRecap = WeeklyRecap

---------------------------------------------------------------------------
-- (Update 96, Jay: "I want the identity of our add-on to be a hedge fund manager... if you take every user's holdings as
-- if Wolf is like the manager of their funds") The Book: everything you hold seen the way a fund sees it - what kind
-- of position it is, what you paid, why you hold it, the plan to get out, how long it's been - with your mandate
-- (Steady, Balanced, Aggressive: how much risk Wolf takes for you), a guard on your losses from your peak (the
-- high-water mark), and a letter each month. Full Wolf; on a guided start, from step 4 (Data/Extra5.lua).
---------------------------------------------------------------------------
local F = {}
FT.Fund = F
local DAY = 86400

-- the mandate: { buy = share of your gold the buy lists may put in, take = profit to take on your own buys, cut = loss
-- to rethink at, warn / stop = falls from your peak: Wolf says so / stops suggesting new buys }
F.MANDATES = {
    steady = { name = "risk:steady", buy = 0.25, take = 0.15, cut = -0.10, warn = 0.10, stop = 0.20, hideFlagged = true,
        what = "Small, safe positions: items near their floor, small flips, flagged deals left out. A quarter of your gold at most in new buys." },
    balanced = { name = "Balanced", buy = 0.5, take = 0.25, cut = -0.20, warn = 0.15, stop = 0.25,
        what = "The usual mix: flips, items near their floor, stocking up for events. Half your gold at most in new buys." },
    aggressive = { name = "Aggressive", buy = 0.75, take = 0.40, cut = -0.30, warn = 0.25, stop = 0.40,
        what = "Bigger positions and longer holds: events, bets on recipes, more room to fall. Three quarters of your gold at most in new buys." },
}
function F.Mandate()
    local m = FT.S and FT.S.mandate
    if not F.MANDATES[m or ""] then m = "balanced" end
    return m, F.MANDATES[m]
end
function F.BuyShare() local _, m = F.Mandate() return m.buy end
function F.HideFlagged() local _, m = F.Mandate() return m.hideFlagged == true end

-- your worth's peak these 90 days (the high-water mark) and how far under it you are now (0.12: 12% under)
function F.Drawdown()
    local d = FT.db and FT.db.worthDaily and FT.db.worthDaily[FT.sideKey]
    if not d then return nil end
    local today = FT.Day()
    local peak, now
    for day, v in pairs(d) do
        if day >= today - 90 and type(v) == "number" then
            if not peak or v > peak then peak = v end
        end
    end
    now = d[today] or P.Worth()
    if not (peak and peak > 0 and now) then return nil end
    return math.max(0, 1 - now / peak), peak, now
end
-- "warn", "stop" or nil; and whether you said to go on anyway (FT.db.fund.resume: until a new peak)
function F.Guard()
    local dd, peak = F.Drawdown()
    if not dd then return nil end
    local _, m = F.Mandate()
    FT.db.fund = FT.db.fund or {}
    local f = FT.db.fund
    if f.resume and f.resume ~= peak then f.resume = nil end
    if dd >= m.stop and f.resume ~= peak then return "stop", dd, peak end
    if dd >= m.warn then return "warn", dd, peak end
    return nil, dd, peak
end
-- new buys held back (the guard's stop, on full Wolf)
function F.Paused()
    local g = F.Guard()
    return g == "stop"
end
function F.Resume()
    local _, _, peak = F.Guard()
    FT.db.fund = FT.db.fund or {}
    FT.db.fund.resume = peak
    FT.Fire("FT_INVENTORY_CHANGED")
end

-- what kind of position a holding is
local function Kind(id, pos, price)
    for _, b in pairs(FT.SEASON_BOOK or {}) do
        for _, x in ipairs(b.buy or {}) do if x[1] == id then return "event" end end
    end
    if pos and pos.raid then return "raid" end
    if FT.Trust and FT.Trust.Buy and FT.Trust.Buy(id) then return "wolf" end
    local v = FT.SellPriceKnown(id) or 0
    if v > 0 and price and price <= v * 1.5 then return "floor" end
    if FT.Brain and FT.Brain.Profs and next(FT.Brain.Profs(id)) then return "craft" end
    return "other"
end
F.KINDS = { event = "Event", raid = "Raid stock", wolf = "Wolf's buy", floor = "Near the floor", craft = "Craft material", other = "Held" }

-- (Update 170, Jay: yes - the audit found it) the Book's plan for each position went: "take the profit over your X
-- target", "rethink under Y" were price targets, against Wolf's rule (no targets, no sell-by dates), and it could say
-- SELL where Wolf's own call said KEEP. A holding's call is Wolf's one call now (P.HeldCall, the tooltip, Holdings)

-- every position: { id, qty, value, kind, kindName, paid (each), pct, days (held), share (of your
-- worth), flags = { "a quarter of what you own", ... }, signal, label, reason }, the biggest first; and your worth
function F.Positions()
    local rows, total = P.Rows()
    local worth = (total or 0) + P.Gold()
    local out = {}
    for _, r in ipairs(rows) do
        local pos = FT.Position(r.id, r.qty)
        local kind = Kind(r.id, pos, r.price)
        local x = { id = r.id, qty = r.qty, value = r.value, kind = kind, kindName = FT.L[F.KINDS[kind]], paid = pos and pos.unit,
            -- (Update 97, Jay: "it's saying I bought Death Lotus... I farmed all of it") how it was got: auction
            -- buys, loot (its worth when looted) or held before Wolf (its worth the first day seen) - "paid" only for buys
            bought = pos and pos.bought or 0, boughtEach = pos and pos.boughtEach, picked = pos and pos.picked or 0,
            seeded = pos and pos.seeded or nil,
            pct = pos and pos.pct, days = pos and pos.since and math.floor((time() - pos.since) / DAY) or nil,
            share = worth > 0 and r.value / worth or 0, signal = r.signal, label = r.label, reason = r.reason, flags = {} }
        if x.share >= 0.25 then x.flags[#x.flags + 1] = FT.L["a quarter of what you own"] end
        if pos and pos.demandDays and pos.demandDays > 7 then
            x.flags[#x.flags + 1] = string.format(FT.L["%d days of the server's sales: sell a few a day"], math.floor(pos.demandDays + 0.5))
        end
        out[#out + 1] = x
    end
    table.sort(out, function(a, b) return a.value > b.value end)
    return out, worth
end

-- the month in a letter: { { title, text, fn } } (the What's new window's rows)
local function MarketMonth()
    local s = FT.MarketIndex and FT.MarketIndex.Series and FT.MarketIndex.Series()
    local p = s and s.points
    if not (p and #p >= 8) then return nil end
    local from = p[math.max(1, #p - 30)].level
    return from and from > 0 and p[#p].level / from - 1 or nil
end
function F.Month()
    local d = FT.db and FT.db.worthDaily and FT.db.worthDaily[FT.sideKey]
    if not d then return nil end
    local today = FT.Day()
    local first
    for day = today - 30, today - 7 do if d[day] then first = day break end end
    if not (first and d[today] and d[first] > 0) then return nil end
    return d[today] / d[first] - 1, today - first, d[today]
end
function F.Letter()
    local L = FT.L
    local out = {}
    local ch, days, worth = F.Month()
    local mkt = MarketMonth()
    if ch then
        out[#out + 1] = { string.format(L["Your last %d days"], days), string.format(L["What you own is worth %s: %s."], FT.Money(math.floor(worth), "gold"), FT.Pct(ch))
            .. (mkt and (" " .. string.format(L["The market: %s."], FT.Pct(mkt))) or "") }
    else
        out[#out + 1] = { L["Your month"], L["A week of your worth is needed first: the letter fills in as Wolf watches it."] }
    end
    local pos = F.Positions()
    local up, down = {}, {}
    for _, x in ipairs(pos) do if x.pct then if x.pct > 0 then up[#up + 1] = x else down[#down + 1] = x end end end
    table.sort(up, function(a, b) return a.pct > b.pct end)
    table.sort(down, function(a, b) return a.pct < b.pct end)
    local function Names(list)
        local t = {}
        for i = 1, math.min(3, #list) do t[#t + 1] = FT.ItemText(list[i].id, 22) .. " " .. FT.Pct(list[i].pct) end
        return table.concat(t, ", ")
    end
    if #up > 0 then out[#out + 1] = { L["What worked"], Names(up) } end
    if #down > 0 then out[#out + 1] = { L["What didn't"], Names(down) .. ". " .. L["Holdings has a call for each."] } end
    local rec = FT.Trust and FT.Trust.Line and FT.Trust.Line()
    out[#out + 1] = { L["Wolf's record"], rec or L["Too few of Wolf's buys closed this month to say."] }
    local ev = {}
    for i, e in ipairs(FT.Ahead and FT.Ahead.Events(30) or {}) do
        if i > 3 then break end
        ev[#ev + 1] = (e.name or e.short) .. " " .. date("%b %d", e.t)
    end
    if #ev > 0 then out[#out + 1] = { L["Next month"], table.concat(ev, ", ") } end
    out[#out + 1] = { L["Share it"], L["One line in guild chat, in percentages only: nobody sees your gold."], F.ShareLetter }
    return out
end
function F.ShareLetter()
    local ch = F.Month()
    if not ch then FT.Print(FT.L["Nothing to share yet: a week of your worth is needed first."]) return end
    local mkt = MarketMonth()
    local pos = F.Positions()
    local best
    for _, x in ipairs(pos) do if x.pct and (not best or x.pct > best.pct) then best = x end end
    local msg = string.format(FT.L["Wolf's letter: my holdings %s this month"], FT.Pct(ch)) .. (mkt and string.format(FT.L[" (the market %s)"], FT.Pct(mkt)) or "")
        .. (best and best.pct > 0 and string.format(FT.L[", best: %s %s"], FT.Name(best.id) or "?", FT.Pct(best.pct)) or "") .. "."
    if IsInGuild and IsInGuild() and SendChatMessage then SendChatMessage(msg, "GUILD") else FT.Print(msg) end
end
function F.ShowLetter()
    if FT.News and FT.News.ShowList then
        FT.News.ShowList(string.format(FT.L["The letter: %s"], date("%B %Y")), FT.L["Your gold, managed like a fund: the month in a few lines."], F.Letter())
    end
end

-- once a month (and when the guard trips): a line in chat
local function Told()
    if not FT.db then return end
    FT.db.fund = FT.db.fund or {}
    local f = FT.db.fund
    local month = date("%Y-%m")
    if f.letter ~= month and F.Month() then
        if FT.ChatAction then FT.ChatAction("letter", F.ShowLetter) end
        FT.Say(6, FT.L["Your monthly letter is ready."] .. " " .. (FT.ChatLink and FT.ChatLink("letter", FT.L["Read it"], "") or ""),
            function() f.letter = month end)
    end
    local g, dd = F.Guard()
    if g and f.told ~= g .. ":" .. FT.Day() then
        FT.Say(3, g == "stop" and string.format(FT.L["What you own is %s under its peak: Wolf holds back new buys until it recovers (Holdings: go on anyway)."], FT.Pct(dd):gsub("^%+", ""))
            or string.format(FT.L["What you own is %s under its peak: Holdings says what to sell first."], FT.Pct(dd):gsub("^%+", "")),
            function() f.told = g .. ":" .. FT.Day() end)
    end
end
FT.LoginOffer(function() Told() end)
FT.On("FT_READY", function()
    C_Timer.After(1, function()
        if FT.S and not F.MANDATES[FT.S.mandate or ""] then FT.S.mandate = "balanced" end
    end)
end)
