-- Wolf: the deals journal - what you really bought and sold at the auction house, and what it brought.
-- Written for Wolf (Dec 2026, the standalone rewrite).
--
-- The auction house's letters say it exactly: a sale's invoice gives the price, the cut, the deposit back, how
-- many and who bought. They're read when the mailbox opens; the deposit of what you post here is written as you
-- post. Kept per server and side (all your characters, both auction houses) for 90 days. The cut each house takes
-- is learned from its sales (Blackwater signs its letters with its own name).
--
-- One entry: when (t), what kind (k), the item (id), how many (q), the gold (v) and the cut (f):
--   S sold (v the price, f the cut)    B bought (v what was paid)
--   D deposit paid                     R deposit back, with a sale
--   X expired, C cancelled: came back by mail (q how many)
--   M made (Update 187): you crafted it, q of them - the materials it took leave the books with it
local ADDON, FT = ...

local J = {}
FT.Journal = J

local KEEP_DAYS, MOST = 90, 4000
local LETTER_DAYS = 30 -- how long the game keeps a letter

---------------------------------------------------------------------------
-- The record, kept as one string: "t,k,id,q,v,f;" per entry, the numbers in Wolf's short number code
---------------------------------------------------------------------------
local Enc, Dec = FT.Hist.Enc, FT.Hist.Dec
local ONE = "^" .. ("(%w*),"):rep(5) .. "(%w*)$"

local list -- the entries, oldest first (read once, then kept here)

local function Store()
    local side = FT.Side()
    side.journal = side.journal or ""
    side.journalSeen = side.journalSeen or {}
    return side
end

local function Counted(kind) return kind == "S" or kind == "B" end

local function Parse(text)
    local t, k, id, q, v, f = text:match(ONE)
    if not t or t == "" or not k:match("^%a$") then return nil end
    local entry = { t = Dec(t), k = k, id = Dec(id), q = Dec(q) or 0, v = Dec(v) or 0, f = Dec(f) or 0 }
    -- (Forever's letters say 0 for a sale or a buy of one, and for a stack sold whole: one at least)
    if Counted(k) and entry.q <= 0 then entry.q = 1 end
    return entry
end

local function Write(e)
    return table.concat({ Enc(e.t), e.k, e.id and Enc(e.id) or "", Enc(e.q), Enc(e.v), Enc(e.f) }, ",") .. ";"
end

local function Entries()
    if not list then
        list = {}
        for text in Store().journal:gmatch("([^;]+);") do
            list[#list + 1] = Parse(text)
        end
    end
    return list
end

-- written back, the old and the over-many left out
local function Keep()
    local from, oldest = 1, time() - KEEP_DAYS * 86400
    while list[from] and (list[from].t < oldest or #list - from >= MOST) do from = from + 1 end
    local kept, out = {}, {}
    for i = from, #list do
        kept[#kept + 1] = list[i]
        out[#out + 1] = Write(list[i])
    end
    list = kept
    Store().journal = table.concat(out)
end

-- one entry (kind as above), put in its time's place: a letter read late is of its own time
function J.Add(k, itemID, qty, value, fee, t)
    Entries()
    local function Whole(n) return math.floor((n or 0) + 0.5) end
    local e = { t = t or time(), k = k, id = itemID, q = Whole(qty), v = Whole(value), f = Whole(fee) }
    local at = #list + 1
    while at > 1 and list[at - 1].t > e.t do at = at - 1 end
    table.insert(list, at, e)
    -- (Update 187) the newest, with nothing to leave out: written at the end - not all 90 days again for every letter
    if at == #list and #list < MOST and list[1].t >= time() - KEEP_DAYS * 86400 then
        local side = Store()
        side.journal = side.journal .. Write(e)
    else
        Keep()
    end
    FT.Debounce("journalChanged", 0.5, function() FT.Fire("FT_JOURNAL_CHANGED") end)
end

-- (Update 187, the tab audit) what you make: its materials' cost is what a crafted thing cost you, so selling it isn't
-- all profit. A run of the same craft is one entry.
function J.Made(itemID, qty)
    if not (itemID and qty and qty > 0) then return end
    local last = Entries()[#list]
    if last and last.k == "M" and last.id == itemID and time() - last.t < 86400 then
        last.q, last.t = last.q + math.floor(qty), time()
        local side = Store()
        side.journal = (side.journal:gsub("[^;]*;$", "", 1)) .. Write(last)
        FT.Debounce("journalChanged", 0.5, function() FT.Fire("FT_JOURNAL_CHANGED") end)
        return
    end
    J.Add("M", itemID, qty, 0, 0)
end

-- what you post here: its deposit
function J.Posted(itemID, qty, deposit)
    if deposit and deposit > 0 then J.Add("D", itemID, qty, deposit, 0) end
end

---------------------------------------------------------------------------
-- How many a letter is for, when its count says 0
-- (91.1, Jay: "holdings are not showing accurate numbers for what they bought it as": each stack sold whole was
-- written as one, so the buys it sold stayed on the books.) In turn: the letter's count, the "(20)" ending its
-- subject, what Wolf saw of that auction, its gold over the item's price when that's plainly a stack, else one.
---------------------------------------------------------------------------
local function Positive(n) return type(n) == "number" and n > 0 and n or nil end

local function StackBy(gold, itemID)
    local each = itemID and FT.Price and FT.Price(itemID)
    if not (each and each > 0 and type(gold) == "number" and gold > each * 1.5) then return nil end
    local n = math.floor(gold / each + 0.5)
    -- (near enough to the price apiece to be sure)
    if n >= 2 and math.abs(gold / n - each) / each <= 0.35 then return n end
    return nil
end

function J.HowMany(count, subject, known, gold, itemID)
    return Positive(count)
        or Positive(type(subject) == "string" and tonumber(subject:match("%((%d+)%)%s*$")))
        or Positive(known)
        or StackBy(gold, itemID)
        or 1
end

-- (91.1) once, when prices are in: the sales and buys written as one that were plainly a stack get their count
local function CountsBack()
    local side = Store()
    if side.journalFix911 or not (FT.Price and list) then return end
    local rows = FT.Market and FT.Market.Rows and FT.Market.Rows()
    if not (rows and #rows > 0) then return end
    local fixed = 0
    for _, e in ipairs(list) do
        if Counted(e.k) and e.q == 1 and e.id and e.v and e.v > 0 then
            local n = J.HowMany(nil, nil, nil, e.v, e.id)
            if n > 1 then e.q, fixed = n, fixed + 1 end
        end
    end
    side.journalFix911 = true
    if fixed > 0 then
        Keep()
        FT.Debug("journal: counts put back on", fixed, "letters")
    end
end
FT.On("FT_PRICES_CHANGED", function() if list then CountsBack() end end)

-- every entry, oldest first (read only)
function J.Events()
    Entries()
    CountsBack()
    return list
end

function J.Empty() return #Entries() == 0 end

-- (the saved data was cleared, or another character logged in: read afresh)
local function Forget() list = nil end
FT.On("FT_DATA_CLEARED", Forget)
FT.On("FT_LOGIN", Forget)

---------------------------------------------------------------------------
-- The auction house's letters
---------------------------------------------------------------------------
-- the game's subjects ("Auction successful: %s"...), in its language, as patterns catching the item's name
local function Catching(format)
    if type(format) ~= "string" then return nil end
    local escaped = format:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
    return "^" .. escaped:gsub("%%%%s", "(.+)") .. "$"
end
local LETTERS = {
    { kind = "sold", pattern = Catching(AUCTION_SOLD_MAIL_SUBJECT) },
    { kind = "won", pattern = Catching(AUCTION_WON_MAIL_SUBJECT) },
    { kind = "expired", pattern = Catching(AUCTION_EXPIRED_MAIL_SUBJECT) },
    { kind = "cancelled", pattern = Catching(AUCTION_REMOVED_MAIL_SUBJECT) },
}

-- a subject -> its kind and the item's name (nil for any other letter)
function J.Classify(subject)
    if type(subject) ~= "string" then return nil end
    for _, letter in ipairs(LETTERS) do
        local name = letter.pattern and subject:match(letter.pattern)
        if name then return letter.kind, name end
    end
    return nil
end

-- Letters written before, by what they say (kind, item, buyer, gold, count) and when they run out (as the client
-- counts that: within five minutes). A day after, what they were known by is let go.
local SAME_WITHIN = 300

local function TimesSeen(key, expires)
    local n = 0
    for _, at in ipairs(Store().journalSeen[key] or {}) do
        if math.abs(at - expires) < SAME_WITHIN then n = n + 1 end
    end
    return n
end

local function NoteSeen(key, expires)
    local seen = Store().journalSeen
    seen[key] = seen[key] or {}
    table.insert(seen[key], expires)
end

local function ForgetOldSeen()
    local seen, yesterday = Store().journalSeen, time() - 86400
    for key, times in pairs(seen) do
        for i = #times, 1, -1 do
            if times[i] < yesterday then table.remove(times, i) end
        end
        if not times[1] then seen[key] = nil end
    end
end

-- a letter's item: its attachment's link says it for sure, with the count as newer clients' 4th answer (when their
-- 2nd is that same item); else the attachment's name, else the subject's
local function Attached(i, name)
    local link = GetInboxItemLink and GetInboxItemLink(i, 1)
    local itemID = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
    if GetInboxItem then
        local attachedName, attachedID, _, count = GetInboxItem(i, 1)
        if itemID then return itemID, (attachedID == itemID and type(count) == "number") and count or nil end
        if type(attachedName) == "string" then name = attachedName end
    end
    return itemID or (name and FT.NameIndex()[name]) or nil, nil
end

-- the cut this house takes, from a sale big enough to tell it (the newest letter's word stands)
local function LearnCut(sender, price, cut, at)
    local field = FT.House.OfSender(sender) == "neutral" and "cutSeenNeutral" or "cutSeen"
    local before = FT.db[field]
    if price and type(cut) == "number" and price >= 1000 and not (before and (before.at or 0) > at) then
        FT.db[field] = { rate = cut / price, at = at }
    end
end

local function Ended(itemID, qty)
    return FT.Owned and FT.Owned.Ended and FT.Owned.Ended(itemID, qty)
end

-- What each kind of letter writes; true when it wrote. The letter: i, sender, subject, money, at, the item (id,
-- by name) and its invoice (when the game gives one: kind, price, deposit, cut, count).
local WRITE = {}

function WRITE.sold(m)
    LearnCut(m.sender, m.price, m.cut, m.at)
    local known = Ended(m.id, Positive(m.count))
    if m.invoice and m.price then
        J.Add("S", m.id, J.HowMany(m.count, m.subject, known, m.price, m.id), m.price, m.cut, m.at)
        if m.deposit and m.deposit > 0 then J.Add("R", m.id, 0, m.deposit, 0, m.at) end
    elseif type(m.money) == "number" and m.money > 0 then
        -- no invoice to read: the gold that came (the price less the cut, with the deposit back)
        J.Add("S", m.id, 1, m.money, 0, m.at)
    end
    return true
end

function WRITE.won(m)
    if not (m.invoice and m.price) then return false end
    local itemID, qty = Attached(m.i, m.name)
    itemID = itemID or m.id
    J.Add("B", itemID, Positive(m.count) or qty or J.HowMany(nil, m.subject, nil, m.price, itemID), m.price, 0, m.at)
    return true
end

local function CameBack(m, kind)
    local itemID, qty = Attached(m.i, m.name)
    itemID = itemID or m.id
    Ended(itemID, qty)
    J.Add(kind, itemID, qty or 1, 0, 0, m.at)
    return true
end
function WRITE.expired(m) return CameBack(m, "X") end
function WRITE.cancelled(m) return CameBack(m, "C") end

-- Reading the mailbox. Each invoice is a question to the server, so:
-- (Update 69) a letter read while the mailbox is open isn't asked about again (every letter taken changes the
--   inbox; asking again each time made a full mailbox say "you're doing that too fast");
-- (Update 78) a full mailbox is read a few letters a second, not all at once ("You're doing that too much");
-- a letter you take or delete is read right then, whatever the pace (it's about to go).
-- Two letters alike this visit (two auctions of one item ending together) each count, read together or not.
local PER_TURN, TURN = 3, 1
local thisVisit, alike = {}, {}
local open, waiting, lastTurn = false, false, -math.huge

local Read

local function ReadOnSoon()
    if waiting then return end
    waiting = true
    C_Timer.After(TURN, function()
        waiting = false
        if open then Read() end
    end)
end

-- one letter read: true when it wrote
local function Take(i, kind, name, sender, subject, money, daysLeft, now, Index)
    local expires = now + math.floor(daysLeft * 86400)
    local m = { i = i, kind = kind, sender = sender, subject = subject, money = money,
        -- (it came when it would run out less the time letters keep)
        at = math.min(now, expires - LETTER_DAYS * 86400) }
    if GetInboxInvoiceInfo then
        local invoice, item, buyer, price, _, deposit, cut, _, _, count = GetInboxInvoiceInfo(i)
        m.invoice, m.buyer, m.price, m.deposit, m.cut, m.count = invoice, buyer, price, deposit, cut, count
        name = item or name
    end
    m.name = name
    m.id = name and Index()[name]
    local key = table.concat({ kind, tostring(name), tostring(m.buyer), tostring(m.price or money), tostring(m.count) }, "|")
    local twin = key .. "|" .. math.floor(expires / SAME_WITHIN)
    alike[twin] = (alike[twin] or 0) + 1
    if alike[twin] <= TimesSeen(key, expires) then return false end
    NoteSeen(key, expires)
    return WRITE[kind](m)
end

-- only: the one letter to read now (taken or deleted); else as many as the pace allows
Read = function(only)
    if not (GetInboxNumItems and GetInboxHeaderInfo and FT.db) then return end
    local now = time()
    local left, more, written = PER_TURN, false, 0
    if not only then
        -- (however often the inbox changes: sooner than a turn after the last, nothing new is asked)
        if GetTime() - lastTurn < TURN then left = 0 else lastTurn = GetTime() end
    end
    local index
    local function Index()
        index = index or FT.NameIndex()
        return index
    end
    local heads = {}
    for i = 1, GetInboxNumItems() or 0 do
        local _, _, sender, subject, money, _, daysLeft = GetInboxHeaderInfo(i)
        local kind, name = J.Classify(subject)
        if kind and type(daysLeft) == "number" then
            -- this visit's letters, by subject, gold and when they run out (to the minute), the alike counted
            local head = table.concat({ tostring(subject), tostring(money), math.floor((now + daysLeft * 86400) / 60) }, "|")
            heads[head] = (heads[head] or 0) + 1
            head = head .. "#" .. heads[head]
            if thisVisit[head] or (only and i ~= only) then
                -- (read already, or not the one asked for)
            elseif not only and left <= 0 then
                more = true
            else
                if not only then left = left - 1 end
                thisVisit[head] = true
                if Take(i, kind, name, sender, subject, money, daysLeft, now, Index) then written = written + 1 end
            end
        end
    end
    if written > 0 then FT.Debug("journal:", written, "letters of the auction house written") end
    ForgetOldSeen()
    if more then ReadOnSoon() end
end

-- read whenever the inbox changes, and the moment a letter is taken or deleted, before it goes ("Open all" and the
-- mail addons' "Collect all" are faster than any wait)
FT.On("MAIL_SHOW", function()
    open = true
    Read()
end)
FT.On("MAIL_INBOX_UPDATE", function() FT.Debounce("journalMail", 0.2, Read) end)
FT.On("MAIL_CLOSED", function()
    wipe(thisVisit)
    wipe(alike)
    open = false
end)

local hooked = false
FT.On("FT_READY", function()
    if hooked then return end
    hooked = true
    for _, name in ipairs({ "TakeInboxMoney", "TakeInboxItem", "AutoLootMailItem", "DeleteInboxItem" }) do
        if type(_G[name]) == "function" then
            hooksecurefunc(name, function(i) pcall(Read, type(i) == "number" and i or nil) end)
        end
    end
end)

---------------------------------------------------------------------------
-- What it brought
---------------------------------------------------------------------------
-- (89.7, Jay: "the trades in Holdings need to be accurate") A sale's result is against what those units cost you:
-- first in, first out over every buy kept, not only the period's. Buying 100 and selling 10 this week isn't a loss
-- of 90, it's 90 still held. Units with no buy on record (farmed, looted, from before) cost nothing.
-- (Update 187) what you made cost what its materials did: the ones you bought, oldest first, and what a vendor sells at
-- the vendor's price; farmed ones nothing.
local function Lots()
    local held = {}
    local book = {}
    local function Out(id, need)
        local cost, made, lots = 0, 0, held[id]
        while lots and lots[1] and need > 0 do
            local lot = lots[1]
            local take = math.min(lot.q, need)
            cost, need, lot.q = cost + take * lot.unit, need - take, lot.q - take
            if lot.made then made = made + take end
            if lot.q <= 0 then table.remove(lots, 1) end
        end
        return cost, made, need
    end
    local function In(id, q, unit, made)
        held[id] = held[id] or {}
        table.insert(held[id], { q = q, unit = unit, made = made })
    end
    function book.Bought(e) In(e.id, e.q, e.v / e.q) end
    function book.Sold(e) return Out(e.id, e.q) end
    function book.Made(e)
        local r = FT.Craft and FT.Craft.RecipeFor and FT.Craft.RecipeFor(e.id)
        if not (r and r.reagents) then return 0 end
        local crafts, cost = e.q / math.max(1, r.outputQty or 1), 0
        for _, part in ipairs(r.reagents) do
            if part.itemID then
                local c, _, short = Out(part.itemID, (part.qty or 1) * crafts)
                local vendor = short > 0 and FT.VendorItem and FT.VendorItem(part.itemID) and FT.VendorBuy(part.itemID)
                cost = cost + c + (vendor and vendor * short or 0)
            end
        end
        In(e.id, e.q, cost / e.q, true)
        return cost
    end
    return book
end

-- what each entry adds to its item's row and to the totals
local TALLY = {
    M = function(row, tot, e, cost)
        row.made, row.madeCost = row.made + e.q, row.madeCost + cost
    end,
    S = function(row, tot, e, cost, made)
        row.soldMade = row.soldMade + (made or 0)
        local net = e.v - e.f
        row.sold, row.income, row.cost = row.sold + e.q, row.income + net, row.cost + cost
        tot.sold, tot.income, tot.cut, tot.cost = tot.sold + e.q, tot.income + net, tot.cut + e.f, tot.cost + cost
    end,
    B = function(row, tot, e)
        row.bought, row.spent = row.bought + e.q, row.spent + e.v
        tot.bought, tot.spent = tot.bought + e.q, tot.spent + e.v
    end,
    D = function(row, tot, e)
        row.deposits, tot.deposits = row.deposits + e.v, tot.deposits + e.v
    end,
    R = function(row, tot, e)
        row.deposits, tot.back = row.deposits - e.v, tot.back + e.v
    end,
    X = function(row, tot, e)
        row.expired, tot.expired = row.expired + e.q, tot.expired + e.q
    end,
    C = function(row, tot, e)
        row.cancelled, tot.cancelled = row.cancelled + e.q, tot.cancelled + e.q
    end,
}

local function Zeros(t, ...)
    for i = 1, select("#", ...) do t[select(i, ...)] = 0 end
    return t
end

-- Since `from` (a time): the totals { income (sales less the cut), cut, cost (of what sold), spent (on buys),
-- deposits (paid), back (deposits returned), lost (deposits not returned), result, sold, bought, expired,
-- cancelled }, and a row per item { id, sold, income, cost, bought, spent, deposits, expired, cancelled, result,
-- made, madeCost (what its materials cost you), soldMade, avgBuy, avgSell }
function J.Summary(from)
    local tot = Zeros({}, "income", "cut", "cost", "spent", "deposits", "back", "sold", "bought", "expired", "cancelled")
    local rows, rowOf = {}, {}
    local lots = Lots()
    for _, e in ipairs(Entries()) do
        local cost, made = 0, 0
        if e.id and (e.q or 0) > 0 then
            if e.k == "B" then lots.Bought(e)
            elseif e.k == "M" then cost = lots.Made(e)
            elseif e.k == "S" then cost, made = lots.Sold(e) end
        end
        if e.t >= from and TALLY[e.k] then
            local key = e.id or 0
            local row = rowOf[key]
            if not row then
                row = Zeros({ id = e.id }, "sold", "income", "cost", "bought", "spent", "deposits", "expired", "cancelled", "made", "madeCost", "soldMade")
                rowOf[key] = row
                rows[#rows + 1] = row
            end
            TALLY[e.k](row, tot, e, cost, made)
        end
    end
    for _, row in ipairs(rows) do
        row.result = row.income - row.cost - math.max(0, row.deposits)
        row.avgBuy = row.bought > 0 and row.spent / row.bought or row.made > 0 and row.madeCost > 0 and row.madeCost / row.made or nil
        row.avgSell = row.sold > 0 and row.income / row.sold or nil
    end
    -- (a deposit paid in the game's own window was never seen paid: its return is no income)
    tot.lost = math.max(0, tot.deposits - tot.back)
    tot.result = tot.income - tot.cost - tot.lost
    return tot, rows
end

---------------------------------------------------------------------------
-- (Update 187, Jay's 1B; the idea is Goblinomics' ledger and Journalator's) Where your gold comes from, all of it: every change of
-- your gold is put under what made it - a quest, a mob's coin, a vendor, repairs, training, a flight. The auction house has the
-- letters above; mail and gold you send your own characters are left out (moved, not made).
-- Kept by the hour for 90 days, for this side: side.gold = { [hour] = "q12345:1;r-300:2;" } (what, copper, how often)
--   q quest, l looted coin, v sold to a vendor, r repairs, t training and recipes, g vendor goods, f flights, x a trade, o the rest
---------------------------------------------------------------------------
local M = {}
FT.Money90 = M
local HOURS = KEEP_DAYS * 24
local function Hour(t) return math.floor((t or time()) / 3600) end
local function Read(str)
    local out = {}
    for k, v, n in (str or ""):gmatch("(%a)(%-?%d+):(%d+);") do out[k .. (v:sub(1, 1) == "-" and "-" or "+")] = { tonumber(v), tonumber(n) } end
    return out
end
function M.Add(what, copper, t)
    if copper == 0 then return end
    local side = Store()
    side.gold = type(side.gold) == "table" and side.gold or {}
    local h = Hour(t)
    if not side.gold[h] then
        for old in pairs(side.gold) do if type(old) ~= "number" or old < h - HOURS then side.gold[old] = nil end end
    end
    local all = Read(side.gold[h])
    local key = what .. (copper < 0 and "-" or "+")
    local x = all[key] or { 0, 0 }
    all[key] = { x[1] + copper, x[2] + 1 }
    local bits = {}
    for k, v in pairs(all) do bits[#bits + 1] = k:sub(1, 1) .. string.format("%d", v[1]) .. ":" .. v[2] .. ";" end
    table.sort(bits)
    side.gold[h] = table.concat(bits)
    FT.Debounce("moneyChanged", 0.5, function() FT.Fire("FT_MONEY_CHANGED") end)
end
-- since `from`: { [what] = { came, times, went, times } }, and when the first one kept was (nil: none yet)
function M.Since(from)
    local out, first = {}, nil
    for h, str in pairs(type(Store().gold) == "table" and Store().gold or {}) do
        if type(h) == "number" then
            if not first or h < first then first = h end
            if h * 3600 + 3599 >= from then
                for k, v in pairs(Read(str)) do
                    local x = out[k:sub(1, 1)] or { 0, 0, 0, 0 }
                    out[k:sub(1, 1)] = x
                    if v[1] > 0 then x[1], x[2] = x[1] + v[1], x[2] + v[2] else x[3], x[4] = x[3] - v[1], x[4] + v[2] end
                end
            end
        end
    end
    return out, first and first * 3600 or nil
end

-- what's open, and what just happened (each with its time): a change of gold is judged by both a moment later, when
-- everything the game says about it is in
local at, open = {}, {}
-- (as the session tracker learned in Update 180) a window counts as open only while it's on screen: a close the game never
-- said would have put everything after it under that window
local FRAMES = { mail = "MailFrame", merchant = "MerchantFrame", trainer = "ClassTrainerFrame", trade = "TradeFrame" }
local function Open(k)
    local f = open[k] and FRAMES[k] and _G[FRAMES[k]]
    if type(f) == "table" and f.IsShown and not f:IsShown() then open[k] = nil end
    if k == "ah" then return open.ah and FT.ahOpen ~= false or FT.ahOpen or nil end
    return open[k]
end
local function Just(k, secs) return at[k] and GetTime() - at[k] <= (secs or 2) end
local gold, waiting = nil, 0
local NEAR = 0.4
local function Judge(d, was)
    if d > 0 and at.questGold and Just("quest", 3) and at.questGold > 0 then
        local q = math.min(d, at.questGold)
        at.questGold = at.questGold - q
        M.Add("q", q)
        d = d - q
        if d <= 0 then return end
    end
    if was.mail or was.ah then return end
    if was.trade or Just("trade", 3) then return M.Add("x", d) end
    if was.merchant then
        if d > 0 then return M.Add("v", d) end
        return M.Add(Just("repair") and "r" or Just("recipe") and "t" or "g", d)
    end
    if d < 0 and was.trainer then return M.Add("t", d) end
    if d < 0 and Just("taxi", 5) then return M.Add("f", d) end
    if d > 0 and Just("coin") then return M.Add("l", d) end
    M.Add("o", d)
end
FT.On("PLAYER_MONEY", function()
    local now = GetMoney() or 0
    -- (the game can say 0 for a moment after a log-in: asked again before it's believed)
    if now == 0 and (gold or 0) > 0 then
        C_Timer.After(5, function() if (GetMoney() or 0) == 0 then gold = 0 end end)
        return
    end
    local d = gold and now - gold or 0
    gold = now
    if d == 0 then return end
    local was = { mail = Open("mail"), ah = Open("ah"), merchant = Open("merchant"), trainer = Open("trainer"), trade = Open("trade") }
    C_Timer.After(NEAR, function() Judge(d, was) end)
end)
-- (where it stands on arriving: what changed while you were away isn't yours to explain)
FT.On("PLAYER_ENTERING_WORLD", function() C_Timer.After(1, function() if (GetMoney() or 0) > 0 then gold = GetMoney() end end) end)
for what, ev in pairs({ mail = "MAIL", merchant = "MERCHANT", trainer = "TRAINER", trade = "TRADE" }) do
    FT.On(ev .. "_SHOW", function() open[what] = true end)
    FT.On(ev .. "_CLOSED", function() open[what] = nil; at[what] = GetTime() end)
end
FT.On("AUCTION_HOUSE_SHOW", function() open.ah = true end)
FT.On("AUCTION_HOUSE_CLOSED", function() open.ah = nil end)
FT.On("CHAT_MSG_MONEY", function() at.coin = GetTime() end)
FT.On("QUEST_TURNED_IN", function(_, _, copper)
    if type(copper) == "number" and copper > 0 then
        at.questGold = (Just("quest", 3) and at.questGold or 0) + copper
        at.quest = GetTime()
    end
end)
FT.On("FT_REPAIRED", function() at.repair = GetTime() end)
if hooksecurefunc then
    if TakeTaxiNode then hooksecurefunc("TakeTaxiNode", function() at.taxi = GetTime() end) end
    if RepairAllItems then hooksecurefunc("RepairAllItems", function(guild) if not guild then at.repair = GetTime() end end) end
    if BuyMerchantItem then
        hooksecurefunc("BuyMerchantItem", function(i)
            local ok, id = pcall(function() return GetMerchantItemID and GetMerchantItemID(i) end)
            at.recipe = ok and id and FT.ItemClass and FT.ItemClass(id) == 9 and GetTime() or nil
        end)
    end
end

-- Sales' By source, from both: { came = { { what, copper, n } }, went = {...}, sums, first }
function J.Sources(from)
    local tot = J.Summary(from)
    local by, first = M.Since(from)
    local came, went = {}, {}
    if tot.income > 0 then came[1] = { what = "a", copper = tot.income, n = tot.sold } end
    local out = tot.spent + tot.lost
    if out > 0 then went[1] = { what = "a", copper = out, n = tot.bought } end
    for k, x in pairs(by) do
        if x[1] > 0 then came[#came + 1] = { what = k, copper = x[1], n = x[2] } end
        if x[3] > 0 then went[#went + 1] = { what = k, copper = x[3], n = x[4] } end
    end
    local sums = {}
    for i, list in ipairs({ came, went }) do
        sums[i] = 0
        for _, r in ipairs(list) do sums[i] = sums[i] + r.copper end
        table.sort(list, function(a, b) if a.copper ~= b.copper then return a.copper > b.copper end return a.what < b.what end)
    end
    return { came = came, went = went, came_all = sums[1], went_all = sums[2], first = first }
end
