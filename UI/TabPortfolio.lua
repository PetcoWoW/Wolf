-- Wolf: Portfolio page - what your characters on this server own, valued at market prices.
local ADDON, FT = ...
local UI = FT.UI
local L = FT.L

local T = {}
FT.Tabs.portfolio = T
local DONUT_W -- (below: the donut's width)

local state = { sort = "value", desc = true, view = "portfolio", period = 7 }
local list
local portfolioParts = {} -- what the Portfolio view shows (hidden in the other views)
local journal             -- the Journal view
local charsView           -- the Characters view
local sellView            -- the Sell yours view (what to do with each thing you own)
local STALE_DAYS = 7      -- a character's bank or mailbox not seen for this long: its numbers are old

local function NameCell(row) return UI.IconCell(row, 26, 20, 12) end

-- the groups of the list, the most valuable first; a closed one shows its header only (remembered)
local GROUPS = { mat = "Materials", crafted = "Crafted", gear = "BoE gear", other = "Other" }
local function Closed()
    FT.db.portClosed = FT.db.portClosed or { other = true }
    return FT.db.portClosed
end

-- each column's sort: a holding's value for it (Paid: how far the price is from what you paid)
local SORT_GET = {
    value = function(x) return x.value end,
    qty = function(x) return x.qty end,
    price = function(x) return x.price end,
    ch7 = function(x) return x.ch7 end,
    -- (Update 112) what each cost you, and how far the price is from it
    cost = function(x)
        local p = FT.Position(x.id, x.qty)
        return p and p.unit or nil
    end,
    since = function(x)
        local p = FT.Position(x.id, x.qty)
        if not (p and p.unit and p.unit > 0 and x.price) then return nil end
        return x.price / p.unit - 1
    end,
}

-- the table's columns. (Update 112, Jay: "where it says paid, it still seems to be wrong for some people... a whole row
-- of I don't knows") how you got it and what each cost you, on every row: what you paid for what you bought, what
-- farmed and made things were worth the day you got them, what you had before Wolf its price the first day seen
-- (FT.Position, the Book's basis), and how far the price is from it
local HOLD_COLS = {
    { "name", "Item", "fill" }, { "qty", "Qty", 56 }, { "how", "How you got it", 130 }, { "cost", "Cost each", 72 },
    { "price", "Now", 74 }, { "since", "Since", 58 }, { "value", "Value", 90 },
}

local function HoldColumns()
    local cols = {}
    for i, c in ipairs(HOLD_COLS) do
        cols[i] = { key = c[1], title = L[c[2]], width = c[3], sort = (i > 1 and c[1] ~= "how") and c[1] or nil,
            justify = (i > 1 and c[1] ~= "how") and "RIGHT" or nil }
    end
    cols[1].make, cols[1].cellHeight = NameCell, 26
    -- (Update 137, Jay: "remove calls completely") Holdings is what you hold and what it's worth: no Signal column
    return cols
end

-- a group's row: open or closed, how many, what they're worth, how many to sell
local function DrawGroup(row, x)
    local c = row.cells
    c.name.icon:SetPoint("LEFT")
    c.name.icon:SetIcon(x.closed and "Interface\\Buttons\\UI-PlusButton-Up" or "Interface\\Buttons\\UI-MinusButton-Up")
    UI.FitBits(c.name.text, x.name .. FT.C("dim", "  ·  " .. (x.n == 1 and L["%d item"] or L["%d items"]):format(x.n)))
    for _, key in ipairs({ "qty", "price", "how", "cost", "since" }) do c[key]:SetText("") end
    c.value:SetText(FT.Money(x.value, "gold"))
end

-- the name line: (Update 69) your listings of it - "40 listed · undercut by 2s"; (Update 74, the rulebook 14) an
-- item a quarter or more of what you're worth (one market's fall would hurt)
local function HoldingLine(id, x)
    local bits = { FT.ItemText(id, 40) }
    local mine = FT.Owned and FT.Owned.Mine and FT.Owned.Mine(id)
    local listed = math.max(mine and mine.qty or 0, x and x.listed or 0) -- (your other characters' too)
    if listed > 0 then
        bits[#bits + 1] = FT.C("dim", L["%s listed"]:format(FT.Num(listed)))
        if mine and mine.low and mine.unit then
            bits[#bits + 1] = FT.C("down", L["undercut by %s"]:format(FT.Money(math.max(1, math.ceil(mine.unit) - mine.low), "short")))
        end
    end
    if x and (x.ended or 0) > 0 then bits[#bits + 1] = FT.C("accent", L["%s in the mail?"]:format(FT.Num(x.ended))) end
    local share = FT.Port.Share and FT.Port.Share(id)
    if share and share >= 0.25 then bits[#bits + 1] = FT.C("accent", L["%d%% of your worth"]:format(math.floor(share * 100 + 0.5))) end
    return table.concat(bits, FT.C("dim", "  ·  "))
end

-- (Update 112) how you got it, in a few words: "Bought", "Farmed", "Made", "Had it" and when - or the parts, when a
-- stack mixes them ("Bought 40 · farmed 200"); and what each cost you (nil: nothing known yet)
function T.HowGot(x)
    local p = FT.Position(x.id, x.qty)
    if not (p and p.unit) then return FT.C("dim", L["new to Wolf"]), nil, nil end
    local parts = {}
    if (p.bought or 0) > 0 then parts[#parts + 1] = { L["Bought"], p.bought, "accent" } end
    if (p.picked or 0) > 0 then parts[#parts + 1] = { L["Farmed"], p.picked, "up" } end
    if (p.made or 0) > 0 then parts[#parts + 1] = { L["Made"], p.made, "purple" } end
    if (p.seededQ or 0) > 0 then parts[#parts + 1] = { L["Had it"], p.seededQ, "muted" } end
    local how
    if #parts == 1 then
        local when = p.since and (time() - p.since < 7 * 86400 and date("%a", p.since) or date("%b %d", p.since)) or nil
        how = FT.C(parts[1][3], parts[1][1]) .. (when and FT.C("dim", "  " .. when) or "")
    else
        local bits = {}
        for i, x in ipairs(parts) do
            bits[#bits + 1] = FT.C(x[3], i == 1 and x[1] or x[1]:lower()) .. " " .. FT.Num(x[2])
        end
        how = table.concat(bits, FT.C("dim", " · "))
    end
    local since = (x.price and p.unit > 0) and (x.price / p.unit - 1) or nil
    return how, p.unit, since
end

local AllOld -- (Update 161) below: every unit from old readings
local function DrawHolding(row, x)
    local c = row.cells
    c.name.icon:SetPoint("LEFT", 14, 0)
    c.name.icon:SetItem(x.id)
    UI.FitBits(c.name.text, HoldingLine(x.id, x))
    -- (Update 161) counted only from readings a week old or more: dimmer (the hover says how old)
    c.qty:SetText(AllOld(x) and FT.C("dim", FT.Num(x.qty)) or FT.Num(x.qty))
    local how, cost, since = T.HowGot(x)
    UI.FitBits(c.how, how)
    c.cost:SetText(cost and FT.Money(math.floor(cost), "short") or FT.C("dim", "-"))
    c.price:SetText(x.price and FT.Money(x.price, "short") or "")
    c.since:SetText(since and FT.C(since >= 0 and "up" or "down", ("%+d%%"):format(math.floor(since * 100 + 0.5))) or "")
    c.value:SetText(FT.Money(x.value, "gold"))
end

-- where a holding is, character by character: "bags 20, bank 40, mail 5"
local function WhereText(c)
    local where = {}
    for _, place in ipairs({ { "bags", "bags" }, { "bank", "bank" }, { "mail", "mail" }, { "post", "mailed, on the way" } }) do
        local n = c[place[1]] or 0
        if n > 0 then where[#where + 1] = L[place[2]] .. " " .. n end
    end
    return table.concat(where, ", ")
end

-- (Update 161, Jay: "it says I bought 2, but I don't have those") how old each reading behind a holding is - said
-- first on its hover, so a count that's wrong points at where it comes from. Live ones (your bags; your bank once the
-- game's live count is proven) say nothing.
local function AgeWord(a)
    if a == nil or a == "live" then return nil end
    if a == "Bagnon" then return L["from Bagnon"] end
    return string.format(L["read %s"], FT.Ago(a))
end
local function AgeLine(name, c)
    local a = FT.Port.Ages(name)
    local bits = {}
    for _, place in ipairs({ { "bags", "bags" }, { "bank", "bank" }, { "mail", "mail" } }) do
        if (c[place[1]] or 0) > 0 then
            local w = AgeWord(a[place[1]])
            if w then bits[#bits + 1] = L[place[2]] .. " " .. w end
        end
    end
    if a.hidden and (c.mail or 0) > 0 then
        bits[#bits + 1] = string.format(L["%d more letters the mailbox didn't show"], a.hidden)
    end
    return #bits > 0 and table.concat(bits, " · ") or nil
end
-- every unit of it from readings a week old or more (not live, not Bagnon's): its count shows dimmer
AllOld = function(x)
    if (x.listed or 0) > 0 or (x.ended or 0) > 0 then return false end
    local now = time()
    for name, c in pairs(x.chars or {}) do
        local a = FT.Port.Ages(name)
        for _, place in ipairs({ "bags", "bank", "mail" }) do
            local t = a[place]
            if (c[place] or 0) > 0 and (type(t) ~= "number" or now - t < STALE_DAYS * 86400) then return false end
        end
        if (c.post or 0) > 0 then return false end
    end
    return true
end
T.AllOld = AllOld

local function HoldingTip(row, x)
    if x.header then
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        GameTooltip:AddLine(x.name, 1, 1, 1)
        UI.TipWords(L["%s items worth %s"]:format(FT.Num(x.n), FT.Money(x.value)))
        GameTooltip:AddLine(x.closed and L["Click: open"] or L["Click: close"], 0.6, 0.64, 0.7)
        return GameTooltip:Show()
    end
    UI.TipItem(row, x.id)
    GameTooltip:AddLine(" ")
    -- (Update 161) where it is first, each reading's age under it; then what you paid
    local names = {}
    for name in pairs(x.chars) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do
        GameTooltip:AddDoubleLine(name, WhereText(x.chars[name]), 0.9, 0.9, 0.9, 0.6, 0.65, 0.7)
        local ages = AgeLine(name, x.chars[name])
        if ages then GameTooltip:AddLine("   " .. ages, 0.5, 0.53, 0.58, true) end
    end
    -- (Update 187) and what isn't in anybody's bags
    if (x.listed or 0) > 0 then GameTooltip:AddDoubleLine(L["On the AH"], FT.Num(x.listed), 0.9, 0.9, 0.9, 0.6, 0.65, 0.7) end
    if (x.ended or 0) > 0 then
        GameTooltip:AddDoubleLine(L["Auctions that ended"], FT.Num(x.ended), 0.9, 0.9, 0.9, 0.6, 0.65, 0.7)
        GameTooltip:AddLine("   " .. L["back in your mail, or sold: open the mailbox"], 0.5, 0.53, 0.58, true)
    end
    if (x.listed or 0) > 0 or (x.ended or 0) > 0 then
        GameTooltip:AddLine("   " .. L["counted by how often it sells, so for less than in your bags"], 0.5, 0.53, 0.58, true)
    end
    -- (Update 81) what you paid, plainly (how you got it and since when: the row's own columns, which already held
    -- what the Book said - Update 170 folded the Book in with nothing to add here)
    local paidText = FT.PaidText and FT.PaidText(x.id)
    if paidText then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(paidText, 1, 0.82, 0, true)
    end
    -- (Update 137) how it's counted, when that isn't its listing: "listed 30g, no sale seen yet"
    -- (Update 190) and when it sells for less than it's listed at, by however little: said in full
    local counted = FT.CountedNote and FT.CountedNote(x.id)
    local note = not counted and FT.WorthNote and FT.WorthNote(x.id)
    if counted or note then
        GameTooltip:AddLine(" ")
        UI.TipWords(counted or string.format(L["Counted at %s each: %s."], FT.Money(math.floor(x.price or 0), "short"), note), true)
    end
    -- (Update 69) the position: what it cost you, since then, days of demand, how to get out
    local lines = FT.PositionLines(FT.Position(x.id, x.qty))
    if #lines > 0 then GameTooltip:AddLine(" ") end
    for _, ln in ipairs(lines) do GameTooltip:AddDoubleLine(ln[1], ln[2], 0.6, 0.64, 0.7, 1, 1, 1) end
    GameTooltip:Show()
end

-- a group: open or closed; right-click an item: its menu ((Update 98) with "That wasn't a buy" when Wolf has buys
-- of it); a click: its page
local function HoldingClick(x, button, row)
    if x.header then
        local closed = Closed()
        closed[x.key] = (not closed[x.key]) or nil
        return T.RefreshList()
    end
    if button == "RightButton" and FT.Link then
        local p = FT.Paid(x.id)
        local extras = p and not p.manual and p.buys and p.buys[1] and { { L["That wasn't a buy: forget what Wolf says you paid"], function()
            FT.ForgetBuys(x.id)
            T.RefreshList()
        end } } or {}
        -- (Update 161) "Not there any more": a reading Wolf kept (an alt's bags, a bank, a mailbox, mail on its way)
        -- that's wrong - out it goes; the next reading of that place puts back what's really there
        local names = {}
        for name in pairs(x.chars or {}) do names[#names + 1] = name end
        table.sort(names)
        for _, name in ipairs(names) do
            local c, a = x.chars[name], FT.Port.Ages(name)
            for _, place in ipairs({ { "bags", "bags" }, { "bank", "bank" }, { "mail", "mail" }, { "post", "mail on its way" } }) do
                local key, age = place[1], a[place[1]]
                if (c[key] or 0) > 0 and #extras < 6 and age ~= "live" and age ~= "Bagnon" and not (key == "bags" and a.mine) then
                    extras[#extras + 1] = { string.format(L["Not there any more: %s's %s (%s)"], name, L[place[2]], FT.Num(c[key])), function()
                        FT.Port.ClearReading(name, key, x.id)
                        T.RefreshList()
                    end }
                end
            end
        end
        return FT.Link.Menu(x.id, row, #extras > 0 and extras or nil)
    end
    if not UI.ItemClick(x.id) then FT.PeekItem(x.id) end
end

function T.Build(p)
    -- v0.50: the section bar top left, as on every Make gold and You page; the page's line beside it
    T.viewSeg = UI.GroupBar(p, "you")
    T.viewSeg:SetPoint("TOPLEFT", 12, -8)
    T.viewSeg:SetValue(state.view)
    -- (Update 69) Characters is a view of Holdings: what you hold by item, or by character
    T.byWho = UI.Segmented(p, { { "portfolio", L["By item"] }, { "chars", L["By character"] } }, function(v) T.SetView(v) end, 22)
    T.byWho:SetPoint("TOPRIGHT", -12, -8)
    T.sub = UI.WordWrap(UI.Text(p, 11, "dim"), false)
    T.sub:SetPoint("LEFT", T.viewSeg, "RIGHT", 14, 0)
    T.sub:SetPoint("RIGHT", T.byWho, "LEFT", -12, 0)
    T.sub:SetText(L["Bags, banks and mailboxes of your characters on this server, at auction house prices"])
    -- (Update 170) the line is a button on Holdings: under your peak with buys held back, a click brings them back;
    -- else what you sold this week, a click opens Sales
    T.subHit = CreateFrame("Button", nil, p)
    T.subHit:SetAllPoints(T.sub)
    T.subHit:SetScript("OnClick", function()
        local g = FT.Fund and FT.Fund.Guard and FT.Fund.Guard()
        if g == "stop" then
            UI.Confirm({ title = L["Go on anyway"], text = L["Wolf held back new buys because what you own fell far under its peak. This brings them back until your next peak."],
                ok = L["Go on anyway"], onOK = function() FT.Fund.Resume(); T.Refresh() end })
        elseif T.salesWeek then
            T.SetView("journal")
        end
    end)
    T.subHit:SetScript("OnEnter", function(self)
        local g = FT.Fund and FT.Fund.Guard and FT.Fund.Guard()
        if g ~= "stop" and not T.salesWeek then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(g == "stop" and L["Click: bring Wolf's buys back"] or L["Click: your sales"], 0.6, 0.64, 0.7)
        GameTooltip:Show()
    end)
    T.subHit:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- v0.42: where your gold sits (Today shows the worth and its moves), and beside it the table of what the chosen
    -- part holds
    local panel = UI.Panel(p)
    local cols = HoldColumns()
    T.header = UI.SortHeader(panel, cols, state, function() T.RefreshList() end)
    list = UI.List(panel, {
        rowHeight = 28, cols = cols,
        update = function(row, x)
            if not row.groupBg then
                row.groupBg = UI.Tex(row, "BACKGROUND", "bg2", 1)
                row.groupBg:SetAllPoints()
            end
            row.groupBg:SetShown(x.header == true)
            row.cells.name.icon:ClearAllPoints()
            if x.header then DrawGroup(row, x) else DrawHolding(row, x) end
        end,
        onClick = HoldingClick,
        onEnter = HoldingTip,
    })
    -- (95.5, Jay: "in the Holdings make List the default there, don't include Guide") Holdings is its table: no guide
    T.holdList = list
    list:SetPoint("TOPLEFT", T.header, "BOTTOMLEFT", 0, -2)
    list:SetPoint("BOTTOMRIGHT", -1, 4)
    list:SetEmptyText(L["Nothing priced yet. Open your bags and bank once per character."])
    T.BuildDonut(p)
    for _, x in ipairs({ T.donutBox, T.filter, T.showAll, panel }) do portfolioParts[#portfolioParts + 1] = x end
    T.BuildJournal(p)
    T.BuildChars(p)
    T.BuildSell(p)

    UI.OnSize(p, function()
        T.donutBox:ClearAllPoints()
        T.donutBox:SetPoint("TOPLEFT", 8, -38)
        T.donutBox:SetPoint("BOTTOMLEFT", 8, 8)
        T.donutBox:SetWidth(DONUT_W())
        if T.worth and T.rows then FT.Debounce("worthFit", 0.1, T.FillDonut) end
        T.showAll:ClearAllPoints()
        T.showAll:SetPoint("TOPRIGHT", -8, -38)
        T.filter:ClearAllPoints()
        T.filter:SetPoint("TOPLEFT", T.donutBox, "TOPRIGHT", 12, -6)
        T.filter:SetPoint("RIGHT", T.showAll, "LEFT", -10, 0)
        panel:ClearAllPoints()
        panel:SetPoint("TOPLEFT", T.donutBox, "TOPRIGHT", 10, -30)
        panel:SetPoint("BOTTOMRIGHT", -8, 8)
    end)
end

---------------------------------------------------------------------------
-- The deals journal (FT.Journal): what was bought and sold, and what it brought
---------------------------------------------------------------------------
local JSORT = {
    result = function(x) return x.result end, sold = function(x) return x.income end,
    bought = function(x) return x.spent end, expired = function(x) return x.expired + x.cancelled end,
}

---------------------------------------------------------------------------
-- Where your worth is (v0.57; a donut from v0.42 to v0.56): no ring to read - the total, then a row for each part,
-- biggest first: its gold and share, a bar of it behind the row, and its top items. What it is (herbs, ore, cloth,
-- leather, enchanting, consumables, gear, recipes), where it is (bags, bank, mail, on the AH) or how liquid it is
-- (sells today, this week, slow to sell - a fifth of a day's sales is what one seller can move - listed). A click
-- shows just that part in the table; again: everything.
---------------------------------------------------------------------------
DONUT_W = function() return (FT.Compact() and 320 or 360) + 16 * (tonumber(FT.S and FT.S.textSize) or 0) end
local WHAT = { { "herb", "Herbs", "up" }, { "ore", "Ore and stone", "orange" }, { "cloth", "Cloth", "purple" },
    { "leather", "Leather", "accent" }, { "enchant", "Enchanting", "blue" }, { "mats", "Other materials", "muted" },
    { "consum", "Consumables", "down" }, { "gear", "Gear", "text" }, { "recipe", "Recipes", "purple" }, { "other", "Other", "dim" } }
local WHERE = { { "bags", "Bags", "blue" }, { "bank", "Bank", "up" }, { "mail", "Mail", "purple" }, { "ah", "On the AH", "accent" } }
local LIQUID = { { "today", "Sells today", "up" }, { "week", "Sells this week", "blue" },
    { "slow", "Slow to sell", "orange" }, { "ah", "Listed on the AH", "accent" } }
local VIEWS = { what = WHAT, where = WHERE, liquid = LIQUID }
local MAX_PARTS = 7
local donutView, donutPick = "what", nil

local function Liquidity(id, qty)
    local rate = FT.Sales.Rate(id)
    local perDay = rate and rate.perDay or 0
    local days = qty / math.max(0.2, perDay * 0.2)
    if days <= 1 then return "today" elseif days <= 7 then return "week" end
    return "slow"
end

-- what an item is: by its class and subclass (the market's row, else the game's instant info)
local TRADE = { [9] = "herb", [7] = "ore", [5] = "cloth", [6] = "leather", [12] = "enchant" }
local kindCache = {}
local function WhatOf(id)
    if not id then return "other" end
    local k = kindCache[id]
    if k then return k end
    local r = FT.Market.Row(id)
    local cls, sub = r and r.cls, r and r.sub
    if not cls then
        local _, _, _, _, _, c, sc = FT.GetItemInfoInstant(id)
        cls, sub = c, sc
    end
    if cls == 7 then k = TRADE[sub] or "mats"
    elseif cls == 0 then k = "consum"
    elseif cls == 2 or cls == 4 then k = "gear"
    elseif cls == 9 then k = "recipe"
    elseif cls == 5 or cls == 3 then k = "mats"
    else k = "other" end
    if cls then kindCache[id] = k end
    return k
end

-- every row of the table split by where it is (a part of an item in each place), and your listed auctions
local function Pieces(rows)
    local out = {}
    for _, x in ipairs(rows) do
        local per = { bags = 0, bank = 0, mail = 0 }
        for _, c in pairs(x.chars or {}) do
            per.bags = per.bags + (c.bags or 0)
            per.bank = per.bank + (c.bank or 0)
            per.mail = per.mail + (c.mail or 0) + (c.post or 0)
        end
        for loc, n in pairs(per) do
            if n > 0 then out[#out + 1] = { row = x, loc = loc, qty = n, value = x.price * n } end
        end
    end
    -- (Update 137) your listings as Today counts them: what each is worth (never its ask) times the odds it sells
    -- (Update 161) your other characters' listings too, as P.ListedWorth counts them
    local listed = {}
    for _, b in ipairs((FT.Owned.List())) do listed[#listed + 1] = b end
    for _, b in ipairs(FT.Owned.OthersLive and FT.Owned.OthersLive() or {}) do listed[#listed + 1] = b end
    for _, b in ipairs(listed) do
        if b.itemID and not b.sold then
            local s = FT.An.Stats(b.itemID)
            local v = FT.Port.UnitValue(b.itemID, s)
            if v then
                out[#out + 1] = { id = b.itemID, loc = "ah", qty = b.qty or 1, value = v * (b.qty or 1) * FT.Port.SellOdds(b.itemID), stats = s }
            end
        end
    end
    -- (Update 187) auctions that ended, their letters not opened yet
    for _, x in ipairs(FT.Owned.InMail and (FT.Owned.InMail()) or {}) do
        local s = FT.An.Stats(x.a.itemID)
        local v = FT.Port.UnitValue(x.a.itemID, s)
        if v then
            local qty = x.a.qty or 1
            out[#out + 1] = { id = x.a.itemID, loc = "mail", ended = qty, qty = qty, value = v * qty * FT.Port.SellOdds(x.a.itemID), stats = s }
        end
    end
    return out
end

local function SliceOf(piece)
    if donutView == "where" then return piece.loc end
    if donutView == "what" then return WhatOf(piece.row and piece.row.id or piece.id) end
    if piece.loc == "ah" then return "ah" end
    return Liquidity(piece.row and piece.row.id or piece.id, piece.row and piece.row.qty or piece.qty)
end

-- the parts as numbers: { key, label, color, value, share, top = { names } }, biggest first (the small ones in
-- "Other" when there are too many)
function T.WorthParts()
    local defs = VIEWS[donutView]
    local sums, items = {}, {}
    for _, piece in ipairs(Pieces(T.rows or {})) do
        local k = SliceOf(piece)
        sums[k] = (sums[k] or 0) + piece.value
        local id = piece.row and piece.row.id or piece.id
        items[k] = items[k] or {}
        items[k][id] = (items[k][id] or 0) + piece.value
    end
    local parts, total = {}, 0
    for _, d in ipairs(defs) do
        local v = sums[d[1]] or 0
        if v > 0 then
            local top = {}
            for id, iv in pairs(items[d[1]]) do top[#top + 1] = { id, iv } end
            table.sort(top, function(x, y) if x[2] ~= y[2] then return x[2] > y[2] end return x[1] < y[1] end)
            local names = {}
            for i = 1, math.min(3, #top) do names[i] = FT.Name(top[i][1]) or "?" end
            parts[#parts + 1] = { key = d[1], label = L[d[2]], color = d[3], value = v, top = names, n = #top }
            total = total + v
        end
    end
    table.sort(parts, function(x, y) return x.value > y.value end)
    for _, pt in ipairs(parts) do pt.share = total > 0 and pt.value / total or 0 end
    return parts, total
end

local function PartRow(box)
    local r = CreateFrame("Button", nil, box)
    r:SetHeight(UI.RowH(36))
    r.fill = UI.Tex(r, "BACKGROUND", "accent", 0.16)
    r.fill:SetPoint("TOPLEFT", 0, -1)
    r.fill:SetPoint("BOTTOMLEFT", 0, 1)
    r.hover = UI.Tex(r, "BORDER", "hl", 0.7)
    r.hover:SetAllPoints()
    r.hover:Hide()
    r.sw = UI.Tex(r, "ARTWORK", "accent", 1)
    r.sw:SetSize(4, UI.RowH(36) - 8)
    r.sw:SetPoint("LEFT", 2, 0)
    r.pct = UI.Text(r, 12, "muted", "RIGHT")
    r.pct:SetPoint("TOPRIGHT", -8, -5)
    r.pct:SetWidth(40)
    r.val = UI.Text(r, 13, "text", "RIGHT")
    r.val:SetPoint("RIGHT", r.pct, "LEFT", -6, 0)
    r.val:SetWidth(UI.RowH(78) + 8 * (tonumber(FT.S.textSize) or 0))
    r.label = UI.Text(r, 13, "text")
    r.label:SetPoint("TOPLEFT", 12, -5)
    r.label:SetPoint("RIGHT", r.val, "LEFT", -6, 0)
    r.top = UI.Text(r, 10, "dim")
    r.top:SetPoint("BOTTOMLEFT", 12, 5)
    r.top:SetPoint("RIGHT", -8, 0)
    r:SetScript("OnEnter", function(self) self.hover:Show() end)
    r:SetScript("OnLeave", function(self) self.hover:Hide() end)
    r:SetScript("OnClick", function(self) if self.key then T.worth:Pick(self.key) end end)
    return r
end

function T.BuildDonut(p)
    local box = UI.Panel(p, "bg1", "line")
    T.donutBox = box
    box.seg = UI.Segmented(box, { { "what", L["What it is"] }, { "where", L["Where it is"] }, { "liquid", L["How liquid"], tip = L["Your things by how fast they turn into gold: sells today, sells this week, slow to sell, already listed."] } }, function(v)
        donutView, donutPick = v, nil
        T.FillDonut()
        T.RefreshList()
    end, 22)
    box.seg:SetPoint("TOPLEFT", 8, -8)
    box.seg:SetPoint("TOPRIGHT", -8, -8)
    box.seg:SetValue(donutView)
    box.total = UI.Text(box, 20, "text")
    box.total:SetPoint("TOPLEFT", 10, -40)
    -- (Update 161) the total's hover: what it would really bring this week, and why it's less
    box.totalHit = CreateFrame("Frame", nil, box)
    box.totalHit:SetPoint("TOPLEFT", box.total, "TOPLEFT", -2, 2)
    box.totalHit:SetPoint("BOTTOMRIGHT", box.total, "BOTTOMRIGHT", 2, -2)
    box.totalHit:EnableMouse(true)
    box.totalHit:SetScript("OnEnter", function(self) T.TotalTip(self) end)
    box.totalHit:SetScript("OnLeave", function() GameTooltip:Hide() end)
    box.sub = UI.Text(box, 11, "muted")
    box.sub:SetPoint("TOPLEFT", box.total, "BOTTOMLEFT", 1, -3)
    box.sub:SetPoint("RIGHT", box, "RIGHT", -10, 0)
    -- (v0.61) your listings someone undercut: a badge by the total, to Sell > My auctions
    box.undercut = UI.Button(box, "", 10, 20, "default", function() FT.Show("sell") end)
    box.undercut:SetPoint("TOPRIGHT", -10, -42)
    box.undercut:SetTip(L["Undercut"], L["Your listings someone listed cheaper since: My auctions has each one, and whether to wait or post it again."])
    box.parts = {}
    for i = 1, MAX_PARTS do
        local r = PartRow(box)
        r:SetPoint("TOPLEFT", 6, -40 - UI.Size(20) - UI.Size(11) - 16 - (i - 1) * (UI.RowH(36) + 3))
        r:SetPoint("RIGHT", box, "RIGHT", -6, 0)
        box.parts[i] = r
    end
    -- what the rows answer to (the old donut's Pick, for the table and the tests)
    T.worth = { picked = nil, byKey = {} }
    function T.worth:Pick(key)
        self.picked = (key and self.picked ~= key) and key or nil
        donutPick = self.picked
        T.FillDonut()
        T.RefreshList()
    end
    T.filter = UI.Text(p, 12, "text")
    T.showAll = UI.Button(p, L["Show everything"], 10, 22, "default", function() T.worth:Pick(nil) end)
    T.showAll:FitText(22)
end

function T.TotalTip(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(L["Everything you own, at market price"], 1, 1, 1)
    local now = FT.Port.Worth()
    local week, worst = FT.Port.WeekWorth()
    local coins, _, owed = FT.Port.Gold() or 0, FT.Port.InMail()
    GameTooltip:AddDoubleLine(L["Your things"], FT.Money(math.floor(math.max(0, now - coins - owed)), "gold"), 0.75, 0.78, 0.82, 1, 1, 1)
    GameTooltip:AddDoubleLine(L["Coins"], FT.Money(math.floor(coins), "gold"), 0.75, 0.78, 0.82, 1, 1, 1)
    if owed >= 100 then
        GameTooltip:AddDoubleLine(L["Sold, the gold in the mail"], FT.Money(math.floor(owed), owed >= 10000 and "gold" or "short"), 0.75, 0.78, 0.82, 1, 1, 1)
        local _, sold = FT.Owned.InMail()
        table.sort(sold, function(a, b) return a.a.unit * (a.a.qty or 1) > b.a.unit * (b.a.qty or 1) end)
        for i = 1, math.min(3, #sold) do
            local a = sold[i].a
            GameTooltip:AddLine("   " .. FT.Num(a.qty or 1) .. " " .. (FT.Name(a.itemID) or "?") .. "  " .. FT.Money(math.floor(a.unit * (a.qty or 1)), "short"), 0.6, 0.64, 0.7)
        end
        if #sold > 3 then GameTooltip:AddLine("   " .. string.format(L["+%d more"], #sold - 3), 0.6, 0.64, 0.7) end
    end
    GameTooltip:AddDoubleLine(L["At market price"], FT.Money(math.floor(now), "gold"), 0.75, 0.78, 0.82, 1, 1, 1)
    GameTooltip:AddDoubleLine(L["If you sold it all this week"], FT.Money(math.floor(week), "gold"), 0.75, 0.78, 0.82, 1, 0.82, 0)
    if worst and now - week >= 10000 then
        local name = FT.Name(worst.id) or ("item " .. worst.id)
        GameTooltip:AddLine(" ")
        UI.TipWords(string.format(L["The gap is mostly %s: %s is %d days of what the whole server buys."],
            name, FT.Num(worst.qty), math.max(1, math.floor(worst.days + 0.5))), true)
    end
    GameTooltip:AddLine(" ")
    UI.TipWords(L["This week: of each item, no more than the server buys in 7 days at its price; the rest at what a vendor pays."], true)
    GameTooltip:Show()
end

function T.FillDonut()
    if not T.worth then return end
    local box = T.donutBox
    local gold = FT.Port.Gold() or 0
    local parts, total = T.WorthParts()
    local _, owed = FT.Port.InMail() -- (Update 187) sold, the gold not collected yet
    -- the small ones together, past what fits in the box's height
    local top0 = 40 + UI.Size(20) + UI.Size(11) + 16
    local fit = MAX_PARTS
    local h = box:GetHeight()
    if h and h > top0 + 40 then fit = math.max(2, math.min(MAX_PARTS, math.floor((h - top0 - 4) / (UI.RowH(36) + 3)))) end
    if #parts > fit then
        local rest = { key = "rest", label = L["The rest"], color = "dim", value = 0, share = 0, top = {}, n = 0 }
        for i = fit, #parts do
            rest.value, rest.share = rest.value + parts[i].value, rest.share + parts[i].share
            rest.top[#rest.top + 1] = parts[i].label
            parts[i] = nil
        end
        parts[fit] = rest
    end
    T.worth.byKey, T.worth.parts = {}, parts
    for _, pt in ipairs(parts) do T.worth.byKey[pt.key] = pt end
    if donutPick and not T.worth.byKey[donutPick] then donutPick = nil end
    T.worth.picked = donutPick
    box.total:SetText(FT.Money(total + gold + owed, "gold"))
    local under = 0
    if FT.Owned and FT.Owned.List then
        for _, a in ipairs((FT.Owned.List()) or {}) do if not a.sold and FT.Owned.Undercut(a) then under = under + 1 end end
    end
    -- (Update 69) undercuts are on the rows now: no badge
    box.undercut:SetShown(false)
    if false then
        box.undercut:SetLabel(FT.C("down", string.format(under == 1 and L["%d undercut"] or L["%d undercut"], under)))
        box.undercut:FitText(16)
    end
    -- (Dec 28) what the total is made of, always whole: with gold waiting in the mail it has its own words (they used to be
    -- left out where they didn't fit, and the total added up to nothing you could see)
    local coins = gold > 0 and (FT.Money(gold, "gold") .. " " .. L["in coins"]) or L["no coins on you"]
    UI.FitBits(box.sub, owed >= 10000 and (coins .. FT.C("dim", "  ·  ") .. string.format(L["%s sold, in the mail"], FT.Money(owed, "gold")))
        or (L["all you own"] .. FT.C("dim", "  ·  ") .. coins))
    for i, r in ipairs(box.parts) do
        local pt = parts[i]
        r:SetShown(pt ~= nil)
        if pt then
            r.key = pt.key ~= "rest" and pt.key or nil
            local c = UI.C[pt.color] or UI.C.text
            r.sw:SetColorTexture(c[1], c[2], c[3], 1)
            r.fill:SetColorTexture(c[1], c[2], c[3], donutPick == pt.key and 0.32 or 0.16)
            r.fill:SetWidth(math.max(2, (DONUT_W() - 28) * pt.share))
            r.label:SetText(pt.label)
            UI.SetTextColor(r.label, donutPick == pt.key and "accent" or "text")
            r.val:SetText(FT.Money(pt.value, "gold"))
            r.pct:SetText(string.format("%d%%", math.floor(pt.share * 100 + 0.5)))
            UI.FitBits(r.top, table.concat(pt.top, " · ") .. ((pt.n or 0) > 3 and (" · " .. string.format(L["+%d more"], pt.n - 3)) or ""))
        end
    end
    local sl = donutPick and T.worth.byKey[donutPick]
    T.showAll:SetShown(sl ~= nil)
    if sl then
        T.filter:SetText(FT.C("accent", sl.label) .. "  " .. FT.Money(sl.value, "gold") .. FT.C("dim", string.format("  ·  %d%%", math.floor(sl.share * 100 + 0.5))))
    else
        T.filter:SetText(L["Everything"] .. FT.C("dim", "  ·  " .. L["click a part to see just that"]))
    end
end

-- the table's rows for the chosen slice: the part of each item that's there; none chosen: every part. (Update 187) The whole
-- table is made the same way: what's on the auction house was in the parts' numbers but not in the table, so an item posted
-- went off it and the table never added up to the left side. And these are the table's own rows: sorting them used to
-- shuffle the ones every other page reads
function T.SliceRows(rows)
    local out, byId = {}, {}
    for _, piece in ipairs(Pieces(rows)) do
        if not donutPick or SliceOf(piece) == donutPick then
            local base = piece.row
            if not base then
                local s = piece.stats
                base = { id = piece.id, price = FT.Port.UnitValue(piece.id, s), ch7 = s.ch7, stats = s, chars = {} }
            end
            local key = base.id
            local x = byId[key]
            if not x then
                x = {}
                for k, v in pairs(base) do x[k] = v end
                x.qty, x.value, x.listed, x.ended = 0, 0, 0, 0
                byId[key] = x
                out[#out + 1] = x
            end
            x.qty = x.qty + piece.qty
            if piece.loc == "ah" then x.listed = x.listed + piece.qty end
            x.ended = x.ended + (piece.ended or 0)
            x.value = x.value + piece.value
        end
    end
    return out
end

-- a gain green with "+", a loss red with "-" (0: grey)
local function Signed(c)
    if c == 0 then return FT.C("dim", "0") end
    return FT.C(c > 0 and "up" or "down", (c > 0 and "+" or "-") .. FT.Money(math.floor(math.abs(c)), "short"))
end

-- the period's start: today since midnight, or so many days back
local function PeriodStart()
    if state.period == 1 then return FT.DayStart(FT.Day()) end
    return time() - state.period * 86400
end

-- the trade that made the most (nil: none made anything)
local function BestTrade(rows)
    local best
    for _, r in ipairs(rows) do
        if r.id and r.result > 0 and (not best or r.result > best.result) then best = r end
    end
    return best
end

-- how many and for how much ("40 pcs  12g"; a dash for none)
local function QtyMoney(q, v)
    if q <= 0 and v <= 0 then return FT.C("dim", "—") end
    return FT.Num(q) .. FT.C("dim", " " .. L["pcs"] .. "  ") .. FT.Money(v, "short")
end

local JOURNAL_COLS = {
    { "name", "Item", "fill" }, { "bought", "Bought", 130, true }, { "sold", "Sold", 130, true }, { "avg", "Bought / sold at", 150 },
    { "result", "Result", 96, true }, { "expired", "Back unsold", 92, true },
}

local function DrawTrade(row, x)
    local c = row.cells
    c.name.icon:SetItem(x.id)
    c.name.text:SetText(x.id and FT.ItemText(x.id, 40) or FT.C("dim", L["an item not known by name"]))
    -- (Update 69) gathered in the period, not bought: how many were picked up
    local picked = x.bought == 0 and (x.picked or 0) > 0
    -- (Update 187) made, not bought: how many, and what their materials cost you
    local made = x.bought == 0 and (x.made or 0) > 0
    c.bought:SetText(made and (FT.C("dim", L["made"] .. " ") .. FT.Num(x.made) .. (x.madeCost > 0 and FT.C("dim", "  ") .. FT.Money(x.madeCost, "short") or ""))
        or picked and (FT.C("dim", L["picked up"] .. " ") .. FT.Num(x.picked)) or QtyMoney(x.bought, x.spent))
    c.sold:SetText(QtyMoney(x.sold, x.income))
    local function At(v) return v and FT.Money(v, "short") or "—" end
    c.avg:SetText((x.avgBuy or x.avgSell) and (At(x.avgBuy) .. FT.C("dim", " / ") .. At(x.avgSell)) or FT.C("dim", "—"))
    c.result:SetText(Signed(x.result))
    local back = x.expired + x.cancelled
    c.expired:SetText(back > 0 and FT.C("accent", FT.Num(back)) or FT.C("dim", "—"))
end

local function TradeTip(row, x)
    if x.id then UI.TipItem(row, x.id) else GameTooltip:SetOwner(row, "ANCHOR_RIGHT") end
    GameTooltip:AddLine(" ")
    if (x.made or 0) > 0 then
        UI.TipWords(x.madeCost > 0 and string.format(L["You made %s of these from materials that cost you %s (what you bought; farmed ones cost nothing). That's taken off what they sold for."],
            FT.Num(x.made), FT.Money(math.floor(x.madeCost)))
            or string.format(L["You made %s of these from materials you didn't buy: what they sold for is all yours."], FT.Num(x.made)), true)
    elseif x.sold > 0 and x.bought == 0 and (x.cost or 0) == 0 then
        UI.TipWords(L["Sold, not bought at the auction house (crafted, farmed): its result is what it brought."], true)
    end
    if x.deposits > 0 then GameTooltip:AddLine(L["Deposits lost: %s"]:format(FT.Money(x.deposits)), 0.96, 0.6, 0.3, true) end
    if x.expired + x.cancelled > 0 then
        UI.TipWords(L["Came back unsold: %s expired, %s taken off"]:format(FT.Num(x.expired), FT.Num(x.cancelled)), true)
    end
    GameTooltip:Show()
end

function T.BuildJournal(p)
    local f = CreateFrame("Frame", nil, p)
    f:SetPoint("TOPLEFT", 0, -30)
    f:SetPoint("BOTTOMRIGHT")
    f:Hide()
    journal = f
    f.sort, f.desc = "result", true
    -- (Update 69) Trades' scoreboard: made from sales, on paper (what you hold, against what it cost you), the best
    -- trade, the result
    f.cards = {}
    for i, title in ipairs({ "Made from sales", "On paper", "Best trade", "Result" }) do
        f.cards[i] = UI.Stat(f, L[title])
        f.cards[i]:SetHeight(UI.RowH(68)) -- (Update 187: 64 put the line under the number on the border)
    end
    f.period = UI.Segmented(f, { { 1, L["Today"] }, { 7, L["7d"] }, { 30, L["30d"] }, { 90, L["90d"] } }, function(days)
        state.period = days
        T.RefreshJournal()
    end, 22)
    f.period:SetValue(state.period)
    -- (95.12, from Goonberg Terminal) your trades as one line in guild chat: only when you press it
    f.share = UI.Button(f, L["Share"], 10, 22, "default", function() T.ShareJournal() end)
    f.share:FitText(20)
    f.share:SetTip(L["Share"], L["Puts one line in guild chat: what your trades made over the period you picked, how many sold, and your best item. Nothing is sent unless you press it."])
    f.note = UI.WordWrap(UI.Text(f, 11, "dim"), false)
    f.note:SetText(L["From the auction house's letters, read when you open your mailbox; deposits of what you post here. The cut is taken off what sold."])
    f.panel = UI.Panel(f)
    -- (Update 187, Jay's 1B) the trades by item, or every coin in and out by where it came from
    f.by = UI.Segmented(f, { { "item", L["By item"] }, { "source", L["By source"] } }, function(v) state.by = v; T.RefreshJournal() end, 22)
    f.by:SetPoint("TOPLEFT", 12, -82)
    f.source = T.BuildSources(f.panel)
    local cols = {}
    for i, c in ipairs(JOURNAL_COLS) do
        cols[i] = { key = c[1], title = L[c[2]], width = c[3], sort = c[4] and c[1] or nil, justify = i > 1 and "RIGHT" or nil }
    end
    cols[1].make, cols[1].cellHeight = NameCell, 26
    f.header = UI.SortHeader(f.panel, cols, f, function() T.RefreshJournal() end)
    f.list = UI.List(f.panel, {
        rowHeight = 28, cols = cols,
        update = DrawTrade,
        onClick = function(x) if x.id and not UI.ItemClick(x.id) then FT.PeekItem(x.id) end end,
        onEnter = TradeTip,
    })
    f.list:SetPoint("TOPLEFT", f.header, "BOTTOMLEFT", 0, -2)
    f.list:SetPoint("BOTTOMRIGHT", -1, 4)
    UI.OnSize(f, function(self, w)
        local cw = (w - 16 - 3 * 8) / 4
        for i, c in ipairs(self.cards) do
            c:ClearAllPoints()
            c:SetPoint("TOPLEFT", 8 + (i - 1) * (cw + 8), -8)
            c:SetWidth(cw)
        end
        -- the period and Share on the right, the note on their line
        self.period:ClearAllPoints()
        self.period:SetPoint("TOPRIGHT", -8, -82)
        self.share:ClearAllPoints()
        self.share:SetPoint("RIGHT", self.period, "LEFT", -8, 0)
        self.note:ClearAllPoints()
        self.note:SetPoint("LEFT", self.by, "RIGHT", 14, 0)
        self.note:SetPoint("RIGHT", self.share, "LEFT", -12, 0)
        self.panel:ClearAllPoints()
        self.panel:SetPoint("TOPLEFT", 8, -110)
        self.panel:SetPoint("BOTTOMRIGHT", -8, 8)
    end)
end

-- (95.12) the line Share puts in guild chat: "Wolf - my trades, last 7 days: +1,234g on 56 sold - best: [item] +300g"
-- (under a gold: in silver)
local function ChatGold(c)
    c = math.abs(c)
    if c < 10000 then return math.floor(c / 100 + 0.5) .. "s" end
    return FT.Thousands(math.floor(c / 10000 + 0.5)) .. "g"
end

function T.JournalLine()
    local tot, rows = FT.Journal.Summary(PeriodStart())
    local best = BestTrade(rows)
    local span = state.period == 1 and L["today"] or L["last %d days"]:format(state.period)
    local line = L["Wolf - my trades, %s: %s%s on %s sold"]:format(span, tot.result >= 0 and "+" or "-", ChatGold(tot.result), FT.Num(tot.sold))
    if best then
        local link = select(2, FT.GetItemInfo(best.id)) or FT.Name(best.id) or ("item " .. best.id)
        line = line .. " - " .. L["best: %s +%s"]:format(link, ChatGold(best.result))
    end
    return line, tot
end

function T.ShareJournal()
    if not (IsInGuild and IsInGuild()) then return FT.Tell(L["You're not in a guild: nothing was sent."]) end
    local line, tot = T.JournalLine()
    if (tot.sold or 0) == 0 then return FT.Tell(L["Nothing sold in that period yet: nothing was sent."]) end
    SendChatMessage(line, "GUILD")
end

-- (Update 69) what you gathered in the period is a row too (two weeks of loot are kept): worth a gold or more
local function WithGathered(rows)
    local byID = {}
    -- (Update 187) made and neither bought nor sold: a row when it's worth a gold or more, like the gathered
    for i = #rows, 1, -1 do
        local r = rows[i]
        if (r.made or 0) > 0 and r.sold + r.bought + r.expired + r.cancelled == 0 and r.deposits == 0 and (FT.Worth(r.id) or 0) * r.made < 10000 then
            table.remove(rows, i)
        elseif r.id then byID[r.id] = r end
    end
    local days = state.period == 1 and 1 or math.min(state.period, 14)
    for id, n in pairs(FT.Eye and FT.Eye.Looted and FT.Eye.Looted(days) or {}) do
        local r = byID[id]
        if not r and (FT.Worth(id) or 0) * n >= 10000 then
            r = { id = id, sold = 0, income = 0, bought = 0, spent = 0, expired = 0, cancelled = 0, deposits = 0, result = 0 }
            rows[#rows + 1] = r
            byID[id] = r
        end
        if r then r.picked = n end
    end
end

-- on paper: what you hold now against what it cost you (bought, or worth when picked up)
local function OnPaper()
    local paper = 0
    for id, h in pairs(FT.Port.Holdings()) do
        local pos = (h.total or 0) > 0 and FT.Position(id, h.total)
        if pos and pos.gain and not pos.seeded then paper = paper + pos.gain end
    end
    return paper
end

function T.RefreshJournal()
    local f = journal
    if not (f and f:IsShown()) then return end
    local tot, rows = FT.Journal.Summary(PeriodStart())
    WithGathered(rows)
    local best = BestTrade(rows)
    f.cards[1]:Set(FT.Money(tot.income, "short"), L["%s pcs, the cut %s"]:format(FT.Num(tot.sold), FT.Money(tot.cut, "short")))
    f.cards[2]:Set(Signed(OnPaper()), L["what you hold, since you got it"])
    f.cards[3]:Set(best and FT.C("up", "+" .. FT.Money(best.result, "short")) or FT.C("dim", "—"),
        best and FT.ItemText(best.id, 24) or L["no trade with a profit yet"])
    f.cards[4]:Set(Signed(tot.result), L["back unsold: %s expired, %s taken off"]:format(FT.Num(tot.expired), FT.Num(tot.cancelled)))
    local source = state.by == "source"
    f.by:SetValue(source and "source" or "item")
    f.header:SetShown(not source)
    f.list:SetShown(not source)
    f.source:SetShown(source)
    if source then return T.FillSources(f) end
    UI.FitBits(f.note, L["From the auction house's letters, read when you open your mailbox; deposits of what you post here. The cut is taken off what sold."])
    UI.SortRows(rows, JSORT[f.sort] or JSORT.result, f.desc, function(x) return x.id or 0 end)
    f.list:SetEmptyText(FT.Journal.Empty() and L["The journal fills from the auction house's letters: open your mailbox. What you post here writes its deposit."]
        or L["Nothing in this period."])
    f.list:SetItems(rows, true)
end

-- (Update 187, Jay's 1B) By source: what came in on the left, what went out on the right, the most first, each with a bar
-- against the biggest; what you kept under them
local SOURCES = {
    a = { "Auctions", "Auction buys and listing fees", { 1, 0.82, 0 }, { 1, 0.42, 0.353 } },
    q = { "Quests", nil, { 0.353, 0.663, 1 } },
    l = { "Coin from mobs", nil, { 0.773, 0.545, 0.227 } },
    v = { "Vendors", nil, { 0.66, 0.635, 0.58 } },
    r = { nil, "Repairs", nil, { 0.824, 0.333, 0.29 } },
    t = { nil, "Training and recipes", nil, { 0.722, 0.29, 0.478 } },
    g = { nil, "Vendor goods", nil, { 0.64, 0.353, 0.353 } },
    f = { nil, "Flights", nil, { 0.49, 0.314, 0.314 } },
    x = { "Trades with players", "Trades with players", { 0.42, 0.7, 0.55 }, { 0.6, 0.4, 0.4 } },
    o = { "Everything else", "Everything else", { 0.5, 0.48, 0.44 }, { 0.45, 0.4, 0.38 } },
}
local function SourceNote(r, went)
    local n = FT.Num(r.n)
    if r.what == "a" then return went and string.format(L["%s bought, and the fees that didn't come back"], n) or string.format(L["%s sold, after the cut"], n) end
    if r.what == "q" then return string.format(L["%s turned in"], n) end
    if r.what == "l" then return L["looted, your share in a group"] end
    if r.what == "v" then return L["what you sold them"] end
    if r.what == "r" then return string.format(r.n == 1 and L["%s time"] or L["%s times"], n) end
    if r.what == "t" then return L["trainers, and recipes from vendors"] end
    if r.what == "g" then return L["vials, thread, food and the like"] end
    if r.what == "f" then return string.format(r.n == 1 and L["%s flight"] or L["%s flights"], n) end
    if r.what == "x" then return L["gold in the trade window"] end
    return went and L["bank slots, respecs, the guild bank"] or L["what Wolf couldn't place"]
end
local SOURCE_ROWS, SOURCE_H = 7, 58
function T.BuildSources(panel)
    local b = CreateFrame("Frame", nil, panel)
    b:SetAllPoints()
    b:Hide()
    b.foot = CreateFrame("Frame", nil, b)
    b.foot:SetPoint("BOTTOMLEFT", 1, 1)
    b.foot:SetPoint("BOTTOMRIGHT", -1, 1)
    b.foot:SetHeight(UI.RowH(60))
    local rule = UI.HLine(b.foot, "line", 0.8)
    rule:SetPoint("TOPLEFT")
    rule:SetPoint("TOPRIGHT")
    b.keptL = UI.Text(b.foot, 13, "muted")
    b.keptL:SetPoint("LEFT", 18, 0)
    b.kept = UI.Text(b.foot, 22, "up")
    b.kept:SetPoint("LEFT", b.keptL, "RIGHT", 22, 0)
    b.say = UI.Text(b.foot, 13, "dim", "RIGHT")
    b.say:SetPoint("RIGHT", -18, 0)
    b.say:SetPoint("LEFT", b.kept, "RIGHT", 20, 0)
    if b.say.SetWordWrap then b.say:SetWordWrap(false) end
    b.mid = UI.Tex(b, "ARTWORK", "line", 0.6)
    b.mid:SetWidth(1)
    b.mid:SetPoint("TOP", 0, -14)
    b.mid:SetPoint("BOTTOM", b.foot, "TOP", 0, 14)
    for i, key in ipairs({ "came", "went" }) do
        local h = CreateFrame("Frame", nil, b)
        b[key] = h
        if i == 1 then
            h:SetPoint("TOPLEFT", 18, -10)
            h:SetPoint("BOTTOMRIGHT", b.foot, "TOP", -20, 0)
        else
            h:SetPoint("TOPRIGHT", -18, -10)
            h:SetPoint("BOTTOMLEFT", b.foot, "TOP", 20, 0)
        end
        h.title = UI.Text(h, 13, "accent")
        h.title:SetPoint("TOPLEFT", 0, -6)
        h.title:SetText(i == 1 and L["CAME IN"] or L["WENT OUT"])
        h.sum = UI.Text(h, 18, i == 1 and "up" or "down", "RIGHT")
        h.sum:SetPoint("TOPRIGHT", 0, -2)
        local line = UI.HLine(h, "line", 0.8)
        line:SetPoint("TOPLEFT", 0, -30)
        line:SetPoint("TOPRIGHT", 0, -30)
        h.none = UI.Text(h, 13, "dim")
        h.none:SetPoint("TOPLEFT", 0, -44)
        h.rows = {}
        for k = 1, SOURCE_ROWS do
            local r = CreateFrame("Frame", nil, h)
            r:SetHeight(SOURCE_H)
            r:SetPoint("TOPLEFT", 0, -38 - (k - 1) * SOURCE_H)
            r:SetPoint("RIGHT", 0, 0)
            r.gold = UI.Text(r, 15, "text", "RIGHT")
            r.gold:SetPoint("TOPRIGHT", 0, -8)
            r.name = UI.Text(r, 15, "text")
            r.name:SetPoint("TOPLEFT", 0, -8)
            r.name:SetPoint("RIGHT", r.gold, "LEFT", -10, 0)
            r.back = UI.Tex(r, "BACKGROUND", "bg0", 1)
            r.back:SetHeight(7)
            r.back:SetPoint("TOPLEFT", 0, -30)
            r.back:SetPoint("RIGHT", 0, 0)
            r.fill = UI.Tex(r, "ARTWORK", "accent", 1)
            r.fill:SetHeight(7)
            r.fill:SetPoint("TOPLEFT", 0, -30)
            r.note = UI.Text(r, 12, "dim")
            r.note:SetPoint("TOPLEFT", 0, -40)
            r.note:SetPoint("RIGHT", 0, 0)
            for _, t in ipairs({ r.name, r.note }) do if t.SetWordWrap then t:SetWordWrap(false) end end
            h.rows[k] = r
        end
    end
    UI.OnSize(b, function() if b:IsShown() and b.data then T.DrawSources() end end)
    return b
end
function T.DrawSources()
    local b = journal and journal.source
    local d = b and b.data
    if not d then return end
    local most = math.max(1, d.came[1] and d.came[1].copper or 0, d.went[1] and d.went[1].copper or 0)
    local room = math.max(1, math.min(SOURCE_ROWS, math.floor(((b.came:GetHeight() or 0) - 38) / SOURCE_H)))
    for i, key in ipairs({ "came", "went" }) do
        local h, list = b[key], d[key]
        h.sum:SetText(FT.Money(math.floor(d[key .. "_all"]), "short"))
        h.none:SetText(#list == 0 and (i == 1 and L["Nothing yet in this period."] or L["Nothing spent in this period."]) or "")
        for k, r in ipairs(h.rows) do
            local x = k <= room and list[k] or nil
            r:SetShown(x ~= nil)
            if x then
                -- (no room for all of them: the last line is the rest)
                local copper, what = x.copper, SOURCES[x.what]
                local name, note = L[what[i] or SOURCES.o[i]], SourceNote(x, i == 2)
                if k == room and #list > room then
                    for n = room + 1, #list do copper = copper + list[n].copper end
                    name, note = string.format(L["%d more"], #list - room + 1), ""
                end
                r.name:SetText(name)
                r.gold:SetText((i == 1 and "+" or "-") .. FT.Money(math.floor(copper), "short"))
                r.note:SetText(note)
                local c = what[i + 2] or SOURCES.o[i + 2]
                r.fill:SetVertexColor(1, 1, 1, 1)
                if r.fill.SetColorTexture then r.fill:SetColorTexture(c[1], c[2], c[3], 1) end
                r.fill:SetWidth(math.max(2, (h:GetWidth() or 0) * math.min(1, copper / most)))
            end
        end
    end
    local kept = d.came_all - d.went_all
    b.keptL:SetText(state.period == 1 and L["Kept today"] or string.format(L["Kept in %d days"], state.period))
    b.kept:SetText(Signed(kept))
    -- what isn't the auction house, in a line
    local other, play = 0, 0
    for _, x in ipairs(d.came) do if x.what ~= "a" then other = other + x.copper; if x.what == "q" or x.what == "l" then play = play + x.copper end end end
    b.say:SetText(play > 0 and d.came_all > 0 and string.format(L["Quests and mobs made %s of it, %d%% of what came in"], FT.Money(math.floor(play), "short"), math.floor(play / d.came_all * 100 + 0.5)) or "")
end
function T.SalesBy(v) state.by = v; T.RefreshJournal() end
function T.FillSources(f)
    local from = PeriodStart()
    f.source.data = FT.Journal.Sources(from)
    local first = f.source.data.first
    -- (counted from the day this version came: the auction house's letters go back further)
    local say = L["Every coin in and out, from all your play"]
    if not first then say = L["Wolf counts quests, mobs, vendors, repairs and the rest from now on"]
    elseif first > from + 3600 then say = say .. FT.C("dim", "  ·  ") .. string.format(L["outside the auction house since %s"], date("%b %d", first)) end
    UI.FitBits(f.note, say)
    T.DrawSources()
end
FT.On("FT_MONEY_CHANGED", function() if journal and journal:IsShown() and journal:IsVisible() and state.by == "source" then T.RefreshJournal() end end)

function T.View() return state.view end

-- what each view is, in a line under the bar
local VIEW_LINES = {
    portfolio = "Bags, banks and mailboxes of your characters on this server, at auction house prices",
    journal = "What you bought and sold at the auction house, and what it brought",
    chars = "Every character on this server: gold, what it holds, when it was last seen",
    sell = "Everything you own and the best way to turn each into gold",
}

function T.SetView(view)
    if view == "fund" then view = "portfolio" end -- (Update 170) the Book is Holdings now
    state.view = view
    if T.viewSeg then T.viewSeg:SetValue(view) end
    if view == "sessions" then
        FT.ShowSub("you", "sessions")
        return
    end
    if FT.GroupShows and view ~= "sell" then FT.GroupShows("you", view == "chars" and "portfolio" or view) end
    if T.byWho then
        T.byWho:SetShown(view == "portfolio" or view == "chars")
        T.byWho:SetValue(view == "chars" and "chars" or "portfolio")
    end
    -- each view's frame shown alone (the Portfolio view: its parts), and its line under the bar
    local frames = { journal = journal, chars = charsView, sell = sellView }
    for key, frame in pairs(frames) do frame:SetShown(key == view) end
    for _, x in ipairs(portfolioParts) do x:SetShown(frames[view] == nil) end
    UI.FitSize(T.sub, L[VIEW_LINES[view] or VIEW_LINES.portfolio], 11, 2)
    if T.subHit then T.subHit:SetShown(view == "portfolio") end
    T.Refresh()
end

---------------------------------------------------------------------------
-- Characters (FT.Port.Characters): your bank alt and every other character, with how fresh its numbers are
---------------------------------------------------------------------------
local function AgeText(t)
    if not t then return FT.C("down", L["never"]) end
    local days = (time() - t) / 86400
    local text = FT.Ago(t)
    return days >= STALE_DAYS and FT.C("accent", text) or text
end

function T.BuildChars(p)
    local f = CreateFrame("Frame", nil, p)
    f:SetPoint("TOPLEFT", 0, -30)
    f:SetPoint("BOTTOMRIGHT", 0, 0)
    f:Hide()
    charsView = f
    f.note = UI.Text(f, 11, "dim")
    f.note:SetPoint("TOPLEFT", 12, -12)
    f.note:SetPoint("RIGHT", -12, 0)
    if f.note.SetWordWrap then f.note:SetWordWrap(false) end
    local panel = UI.Panel(f, "bg1", "line")
    panel:SetPoint("TOPLEFT", 8, -34)
    panel:SetPoint("BOTTOMRIGHT", -8, 8)
    local cols = {
        { key = "name", title = L["Character"], width = "fill" },
        { key = "gold", title = L["Gold"], width = 110, justify = "RIGHT" },
        { key = "worth", title = L["Items"], width = 110, justify = "RIGHT" },
        { key = "total", title = L["Total"], width = 110, justify = "RIGHT" },
        { key = "bank", title = L["Bank seen"], width = 110, justify = "RIGHT" },
        { key = "mail", title = L["Mail seen"], width = 110, justify = "RIGHT" },
    }
    f.header = UI.Header(panel, cols, function() end)
    f.header:SetPoint("TOPLEFT", 1, -1)
    f.header:SetPoint("TOPRIGHT", -1, -1)
    f.list = UI.List(panel, {
        rowHeight = 28, cols = cols,
        update = function(row, x)
            local color = x.classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[x.classFile]
            local name = color and ("|c" .. color.colorStr .. x.name .. "|r") or x.name
            row.cells.name:SetText(name .. (x.current and FT.C("dim", "  " .. L["(this one)"]) or ""))
            row.cells.gold:SetText(FT.Money(x.gold, "short"))
            row.cells.worth:SetText(FT.Money(math.floor(x.worth), "short"))
            row.cells.total:SetText(FT.Money(math.floor(x.total), "short"))
            -- (Update 161) a character only Bagnon has seen: its readings are Bagnon's
            row.cells.bank:SetText(x.from and FT.C("dim", x.from) or AgeText(x.bankT))
            row.cells.mail:SetText(x.from and FT.C("dim", x.from) or AgeText(x.mailT))
        end,
        -- (Update 87) a character leads to its professions: hover for them, click for their cards
        onEnter = function(row, x)
            local c = FT.db.chars[x.guid]
            GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
            GameTooltip:AddLine(x.name, 1, 1, 1)
            local profs = c and type(c.profs) == "table" and c.profs or {}
            local any = false
            for p, n in pairs(profs) do
                if FT.Link and FT.Link.PROF_ICON[p] then
                    any = true
                    GameTooltip:AddDoubleLine(L[p] or p, tostring(n), 0.85, 0.87, 0.9, 1, 1, 1)
                end
            end
            if not any then GameTooltip:AddLine(L["Professions: read when it opens its profession windows."], 0.6, 0.64, 0.7, true)
            else GameTooltip:AddLine(L["Click: its professions' cards"], 0.6, 0.64, 0.7) end
            GameTooltip:Show()
        end,
        onClick = function(x, button, row)
            local c = FT.db.chars[x.guid]
            local items = { { x.name } }
            for p, n in pairs(c and type(c.profs) == "table" and c.profs or {}) do
                if FT.Link and FT.Link.PROF_ICON[p] then
                    items[#items + 1] = { string.format("%s  %s", L[p] or p, FT.C("dim", tostring(n))), function() FT.Link.Open("prof", p) end }
                end
            end
            -- (Update 161) a character you deleted, moved or don't play: out of what you own until it logs in again
            if c and not x.current then
                items[#items + 1] = { L["Forget this character (until it logs in again)"], function()
                    FT.Port.ForgetCharacter(x.guid)
                    T.RefreshChars()
                end }
            end
            if #items > 1 then FT.ShowMenu(row, items) end
        end,
    })
    f.list:SetPoint("TOPLEFT", f.header, "BOTTOMLEFT", 0, -2)
    f.list:SetPoint("BOTTOMRIGHT", -1, 4)
    f.list:SetEmptyText(L["No characters yet."])
end

function T.RefreshChars()
    if not charsView then return end
    local list = FT.Port.Characters()
    local old = {}
    for _, x in ipairs(list) do
        if not x.current and (not x.bankT or time() - x.bankT >= STALE_DAYS * 86400) then old[#old + 1] = x.name end
    end
    if #old > 0 then
        charsView.note:SetText(FT.C("accent", string.format(L["Out of date: %s. Log in and open the bank and mailbox to count what they hold."], table.concat(old, ", "))))
    else
        charsView.note:SetText(L["A character counts from its own logins: open its bank and mailbox now and then."])
    end
    charsView.list:SetItems(list, true)
end

FT.On("FT_JOURNAL_CHANGED", function() T.RefreshJournal() end)

-- the holdings under their groups (the most valuable group first; a closed one: its header alone), sorted
-- within them by the chosen column
function T.RefreshList()
    local rows = T.SliceRows and T.SliceRows(T.rows or {}) or (T.rows or {})
    UI.SortRows(rows, SORT_GET[state.sort] or SORT_GET.value, state.desc, function(x) return x.id end)
    local groups, heads = {}, {}
    for _, x in ipairs(rows) do
        local key = FT.Port.Group(x.id)
        local h = groups[key]
        if not h then
            h = { header = true, key = key, name = L[GROUPS[key]], n = 0, value = 0, items = {} }
            groups[key] = h
            heads[#heads + 1] = h
        end
        h.n, h.value = h.n + 1, h.value + (x.value or 0)
        h.items[#h.items + 1] = x
    end
    table.sort(heads, function(a, b) return a.value > b.value end)
    local out, closed = {}, Closed()
    for _, h in ipairs(heads) do
        h.closed = closed[h.key] and true or false
        out[#out + 1] = h
        if not h.closed then
            for _, x in ipairs(h.items) do out[#out + 1] = x end
        end
    end
    list:SetItems(out, true)
end

---------------------------------------------------------------------------
-- Sell yours (FT.Tabs.signals.SellYours): each thing you own and what to do with it - vendor it, sell it here,
-- carry it to the other house or HODL; how many to list at once
---------------------------------------------------------------------------
function T.BuildSell(p)
    local M = FT.Tabs.signals
    local f = M.ListView(p, function(x, button, row)
        -- (Update 81) a pile's plan: right-click puts today's crafts into Production. (Update 87) it's the first line
        -- of the item menu
        if button == "RightButton" then
            local extras
            if x.plan and FT.SellDown then
                extras = { { L["Put today's crafts into Production"], function()
                    local n = FT.SellDown.ToProduction(x.plan)
                    -- (Update 85) Mass craft is Make gold's: it opens there, and that says it (no chat line)
                    if n > 0 then FT.ShowSub("make", "mass") end
                end } }
            end
            if FT.Link then FT.Link.Menu(x.id, row, extras) end
            return
        end
        if UI.ItemClick(x.id) then return end
        FT.PeekItem(x.id)
    end, function(row, x)
        UI.TipItem(row, x.id)
        if x.why then
            GameTooltip:AddLine(" ")
            UI.TipWords(x.why, true)
            GameTooltip:Show()
        end
    end, true)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", 8, -36)
    f:SetPoint("BOTTOMRIGHT", -8, 8)
    f.hint:SetText(L["What each is worth and what to do with it. Post them from the auction house tab's Sell list. A character counts once it has opened its bank and mailbox."])
    f.list:SetEmptyText(L["Nothing priced yet. Log in each character once and open its bags, bank and mailbox."])
    sellView = f
end

---------------------------------------------------------------------------
-- (Update 96) The Book's view went in Update 170 (Jay): folded into Holdings - what you paid and since when are
-- Holdings' own columns already (How you got it, Since), the warning under your peak is Holdings' line (tools/archive/update-170/TabPortfolio.lua).
-- The mandate, the guard and the letter still work (Portfolio.lua's FT.Fund).
---------------------------------------------------------------------------
-- (Update 97, Jay: "the paid is fake... I farmed all of it") what a position cost, said by how it was got: "paid"
-- only for auction buys; farmed stock is its worth when looted, stock from before Wolf its worth the first day seen
function T.GotText(x)
    if not (x and x.paid and x.pct) then return nil end
    local money = FT.Money(math.floor(x.paid), "short")
    local pct = " " .. FT.C(x.pct >= 0 and "up" or "down", FT.Pct(x.pct))
    local bought, other = x.bought or 0, (x.picked or 0) > 0 or x.seeded
    if bought > 0 and not other then return string.format(L["paid %s"], money) .. pct end
    if bought > 0 then
        return string.format(L["paid %s each for %s, the rest farmed"], FT.Money(math.floor(x.boughtEach or x.paid), "short"), FT.Num(bought))
            .. FT.C("dim", " · " .. string.format(L["%s each over all"], money)) .. pct
    end
    if (x.picked or 0) > 0 then return string.format(L["farmed: worth %s when you got it"], money) .. pct end
    return string.format(L["worth %s when Wolf first saw it"], money) .. pct
end

function T.RefreshSell()
    if not (sellView and sellView:IsShown()) then return end
    -- (Update 187) what to sell now first, then the rest by worth
    local list, rest = {}, {}
    for _, x in ipairs(FT.Tabs.signals.SellYours()) do
        local to = (x.signal == "SELL" or x.signal == "TRIM") and list or rest
        to[#to + 1] = x
    end
    for _, x in ipairs(rest) do list[#list + 1] = x end
    local total = 0
    for _, x in ipairs(list) do total = total + x.sortV end
    sellView.count:SetText(#list > 0 and string.format(L["%d items, worth %s"], #list, FT.Money(math.floor(total), "short")) or "")
    sellView.list:SetItems(list, true)
end

-- (Update 170) Holdings' line: the Book's warning when what you own is well under its peak; else what it is, and what
-- you sold this week (Sales' headline)
function T.HoldingsLine()
    local F = FT.Fund
    local g, dd, peak
    if F and F.Guard then g, dd, peak = F.Guard() end
    if g == "stop" then
        return FT.C("down", string.format(L["%s under your peak of %s: Wolf holds back new buys until it recovers."], FT.Pct(dd):gsub("^%+", ""), FT.Money(math.floor(peak), "short")))
            .. FT.C("dim", "  ·  " .. L["click to go on anyway"])
    elseif g == "warn" then
        return FT.C("orange", string.format(L["%s under your peak of %s: sell what Wolf calls SELL first."], FT.Pct(dd):gsub("^%+", ""), FT.Money(math.floor(peak), "short")))
    end
    T.salesWeek = nil
    local J = FT.Journal
    if J and J.Summary then
        local ok, tot = pcall(J.Summary, time() - 7 * 86400)
        if ok and tot and (tot.income or 0) > 0 then
            T.salesWeek = tot.income
            return L["Bags, banks and mailboxes, at auction house prices"] .. FT.C("dim", "  ·  ") .. FT.C("text", string.format(L["sold %s this week"], FT.Money(math.floor(tot.income), "short")))
        end
    end
    return L["Bags, banks and mailboxes of your characters on this server, at auction house prices"]
end

function T.Refresh()
    if state.view == "fund" then state.view = "portfolio" end
    if state.view == "journal" then return T.RefreshJournal() end
    if state.view == "chars" then return T.RefreshChars() end
    if state.view == "sell" then return T.RefreshSell() end
    T.rows, T.total = FT.Port.Rows()
    T.drawnRev = FT.Port.Rev()
    if T.sub then UI.FitBits(T.sub, T.HoldingsLine()) end
    T.FillDonut()
    T.RefreshList()
end

T.OnShow = T.Refresh
-- (Update 170) SetView draws the page (Sessions is its own page)
function T.RefreshesOnView(view) return view ~= "sessions" end

-- loot, mail, a buy, a listing, gold: Holdings follows while it's open (once things settle: crafting holds it off)
local function Follow()
    if list and list:IsVisible() and state.view == "portfolio" then FT.Debounce("youFollow", 1, T.Refresh) end
end
FT.On("FT_INVENTORY_CHANGED", Follow)
FT.On("FT_OWNED_CHANGED", Follow)
FT.On("PLAYER_MONEY", Follow)
FT.On("FT_LIVE_UPDATED", function(id) if id then Follow() end end) -- (Update 190) a search of an item is a new price of it
-- (other Wolfs' prices are said to every page once in five minutes; this one draws when something you hold moved)
FT.On("FT_PEER_PRICES", function() if list and list:IsVisible() and FT.Port.Rev() ~= T.drawnRev then Follow() end end)

-- item names and colours arrived: the rows on screen show them
function T.OnItems()
    if list then list:Refresh() end
    if journal and journal:IsShown() then journal.list:Refresh() end
end

---------------------------------------------------------------------------
-- (Update 187, Jay's pick S1: "all you see is sessions, and you can't do anything with it... show me what I actually got,
-- by node") Sessions, best runs first: your best run on top; every run as a row - what it was, where, when, what it got,
-- how long, the gold and the gold an hour; a click opens it in place: each herb and vein with how many nodes, how many
-- you got and the gold, the nodes an hour, the time in each zone, how it did against your usual there, and what's still
-- in your bags. Right-click a run: rename or delete. (The list by day with its loot beside it, Update
-- 174's L1: tools/archive/update-187/UI/TabPortfolio.lua)
---------------------------------------------------------------------------
local ST = {}
FT.Tabs.sessions = ST
local sessView
local open              -- the run opened (a saved one, or the one running)
local openedOnce        -- (the best run comes opened the first time; after that it's yours)
local show, sort = "all", "rate" -- the filter and the order
local DAY = 86400
local ROW_H, PICK_H, SIDE_W = 46, 27, 226
local PICKS = 8         -- lines of loot in an opened run
local RARE = 2          -- one or two of a thing out of nodes: a rare find

-- this week's Monday, 00:00
local function WeekStart()
    local d = date("*t")
    local since = (d.wday + 5) % 7 -- days since Monday
    return time({ year = d.year, month = d.month, day = d.day - since, hour = 0, min = 0, sec = 0 })
end
local function DayStart(t)
    local d = date("*t", t)
    return time({ year = d.year, month = d.month, day = d.day, hour = 0, min = 0, sec = 0 })
end
local function Secs(s)
    if s == FT.Session.Current() then return FT.Session.Elapsed(s) or 0 end
    return s.secs or 0
end
local function Worth(s)
    if s == FT.Session.Current() then
        local sum = FT.Session.Summary(s)
        return sum and sum.worth or 0
    end
    return s.worth or 0
end
local function Rate(s)
    local secs = Secs(s)
    return secs >= FT.Session.RATE_AFTER and Worth(s) / secs * 3600 or nil
end
local function PlaceOf(s) return s.zone or s.name or "?" end
-- a run's name: yours if you gave it one, else its zone
local function NameOf(s)
    local n = s.name
    if n and s ~= FT.Session.Current() and (s.named or not n:find(", %d+ min$")) and n ~= "" then return n end
    return PlaceOf(s)
end
-- whole gold; under a gold, whole silver
local function Gold(v)
    v = math.floor(v or 0)
    if v >= 100 and v < 10000 then v = math.floor(v / 100) * 100 end
    return FT.Money(v, math.abs(v) >= 10000 and "gold" or "short")
end
-- dungeons (a run inside), herbs, mining, or mobs (the rest)
local function Kind(s)
    if s.runZone or (type(s.runs) == "table" and #s.runs > 0) then return "dungeons" end
    local k = FT.Session.KindOf and FT.Session.KindOf(s) or "mobs"
    if k == "herbs" or k == "mining" then return k end
    return "mobs"
end
-- your usual gold an hour at a run's place, for its kind, and how many runs that's from
local function Usual(s)
    local worth, secs, n = 0, 0, 0
    for _, x in ipairs(FT.Session.List()) do
        if PlaceOf(x) == PlaceOf(s) and Kind(x) == Kind(s) and Rate(x) then
            worth, secs, n = worth + (x.worth or 0), secs + x.secs, n + 1
        end
    end
    return secs > 0 and worth / secs * 3600 or nil, n
end
-- "Today, 1:42 pm" / "Wednesday, 7:20 pm" / "Friday, Dec 18"
local function Clock(t) return (date("%I:%M %p", t):gsub("^0", ""):lower()) end
local function When(t, noClock)
    if not t then return "" end
    local d0, today = DayStart(t), DayStart(time())
    if noClock and today - d0 < 7 * DAY then return d0 == today and L["today"] or d0 == today - DAY and L["yesterday"] or date("%A", t) end
    if d0 == today then return L["Today"] .. ", " .. Clock(t) end
    if d0 == today - DAY then return L["Yesterday"] .. ", " .. Clock(t) end
    if today - d0 < 7 * DAY then return date("%A", t) .. ", " .. Clock(t) end
    return date("%A", t) .. ", " .. (date("%b %d", t):gsub(" 0", " "))
end

-- what a run got, the most gold first: { id, name (a vein's), qty, gold, nodes, vein, rare, from ("12 drops") }; a vein is a row of
-- its own (two veins can give the same ore), a herb by its name. Then how many nodes in all
local kept = setmetatable({}, { __mode = "k" })
local function PicksOf(s)
    local cur = s == FT.Session.Current()
    if kept[s] and not cur then return kept[s].rows, kept[s].nodes end
    local items = s.items or {}
    local function Gave(id, qty) -- the gold of qty of an item, as it ended (an older run: when found)
        local all = items[id] or 0
        local v = not cur and ((s.vals and s.vals[id]) or (s.found and s.found[id])) or nil
        if v and all > 0 then return v * qty / all end
        return (FT.Session.UnitValue(id) or 0) * qty
    end
    local rows, byKey, byItem, extra, nodes = {}, {}, {}, {}, 0
    local objs = {}
    for obj in pairs(s.nodes or {}) do objs[#objs + 1] = obj end
    table.sort(objs)
    for _, obj in ipairs(objs) do
        local o = s.nodes[obj]
        local main, kind
        for id, q in pairs(o.items or {}) do
            local k = FT.Farm and FT.Farm.KindOf(id)
            if (k == "herb" or k == "ore") and (not main or q > o.items[main] or (q == o.items[main] and id < main)) then main, kind = id, k end
        end
        for id in pairs(o.items or {}) do if id ~= main then extra[id] = main and kind or "chest" end end
        if main then
            nodes = nodes + (o.c or 0)
            if kind == "ore" and not o.name then
                o.name = FT.SRC_O and FT.SRC_O[obj] and FT.SRC_O[obj]:match("^([^|]*)") or nil
            end
            local key = kind == "ore" and o.name or main
            local r = byKey[key]
            if not r then
                r = { id = main, name = kind == "ore" and o.name or nil, qty = 0, nodes = 0, vein = kind == "ore" }
                byKey[key] = r
                rows[#rows + 1] = r
                byItem[main] = byItem[main] or {}
                table.insert(byItem[main], r)
            end
            r.nodes, r.qty = r.nodes + (o.c or 0), r.qty + (o.items[main] or 0)
        end
    end
    for id, qty in pairs(items) do
        local mine = byItem[id]
        if mine then
            -- (what the node lines don't add up to - another way it came - goes on the first; never more than you got)
            local sum = 0
            for _, r in ipairs(mine) do sum = sum + r.qty end
            if sum < qty then mine[1].qty = mine[1].qty + qty - sum
            elseif sum > qty and sum > 0 then for _, r in ipairs(mine) do r.qty = math.floor(r.qty * qty / sum + 0.5) end end
        else
            local d = s.drops and s.drops[id]
            local r = { id = id, qty = qty }
            r.rare = extra[id] and extra[id] ~= "chest" and qty <= RARE or nil
            if not extra[id] and d and d > 1 then r.from = string.format(L["%s drops"], FT.Num(d)) end
            rows[#rows + 1] = r
        end
    end
    for _, r in ipairs(rows) do r.gold = Gave(r.id, r.qty) end
    if (s.money or 0) > 0 then rows[#rows + 1] = { name = L["Coin"], gold = s.money, coin = true } end
    if (s.trade or 0) > 0 then rows[#rows + 1] = { name = L["Gold traded"], gold = s.trade, coin = true } end
    table.sort(rows, function(a, b)
        if a.gold ~= b.gold then return a.gold > b.gold end
        return (a.id or 0) < (b.id or 0)
    end)
    if not cur then kept[s] = { rows = rows, nodes = nodes } end
    return rows, nodes
end
FT.On("FT_SESSION_CHANGED", function() wipe(kept) end)
local function PickName(r) return r.name or FT.Name(r.id) or FT.ItemText(r.id, 30) or "?" end
-- "Demonsage, Marefoil and 2 more"
local function Summary(rows)
    if #rows == 0 then return L["nothing looted"] end
    if #rows == 1 then return PickName(rows[1]) end
    if #rows == 2 then return string.format(L["%s and %s"], PickName(rows[1]), PickName(rows[2])) end
    return string.format(L["%s, %s and %d more"], PickName(rows[1]), PickName(rows[2]), #rows - 2)
end
-- a share in words: "three quarters"
local function Part(x)
    return x >= 0.93 and L["nearly all"] or x >= 0.71 and L["three quarters"] or x >= 0.58 and L["two thirds"] or x >= 0.42 and L["half"] or L["a third"]
end
-- one lucky find that made a third or more of the run: its row and its share
local function Lucky(s, rows)
    local top, worth = rows[1], Worth(s)
    if top and top.id and worth > 0 and (top.rare or (top.qty or 0) <= 1) and top.gold / worth >= 0.3 and #rows > 1 then return top, top.gold / worth end
end
-- how it did, in one line: a lucky find first, else against your usual there
local function Note(s, rows)
    local lucky, part = Lucky(s, rows)
    if lucky then
        local p = Part(part)
        return string.format((lucky.qty or 1) > 1 and L["%s of this run was %d %s"] or L["%s of this run was one %s"], p:sub(1, 1):upper() .. p:sub(2), (lucky.qty or 1) > 1 and lucky.qty or PickName(lucky), PickName(lucky))
    end
    local r = Rate(s)
    if not r then return L["Too short to say what it makes an hour"] end
    local usual, n = Usual(s)
    if not usual or (n < 2 and s ~= FT.Session.Current()) then return L["Your only run here so far"] end
    local d = r - usual
    if math.abs(d) < math.max(5000, usual * 0.02) then return L["About your average here"] end
    return string.format(d > 0 and L["%s an hour over your average here"] or L["%s an hour under your average here"], Gold(math.abs(d)))
end
-- "Mount Hyjal 52 min, Winterspring 12 min" / "Felwood the whole time"; nil: an older run (not kept then)
local function Zones(s)
    local list = {}
    for z, secs in pairs(s.zones or {}) do if secs >= 60 then list[#list + 1] = { z = z, secs = secs } end end
    if #list == 0 then return nil end
    table.sort(list, function(a, b) if a.secs ~= b.secs then return a.secs > b.secs end return a.z < b.z end)
    if #list == 1 then return string.format(L["%s the whole time"], list[1].z) end
    local out = {}
    for i = 1, math.min(3, #list) do out[i] = list[i].z .. " " .. FT.Duration(list[i].secs) end
    return table.concat(out, ", ")
end
-- how many, and how fast: nodes, kills, or a dungeon's runs
local function Count(s, nodes)
    local secs = Secs(s)
    local function Line(n, one, many)
        if secs < 600 then return FT.Num(n) .. " " .. (n == 1 and one or many) end
        return string.format(L["%s, about %s an hour"], FT.Num(n) .. " " .. (n == 1 and one or many), FT.Num(math.floor(n / secs * 3600 + 0.5)))
    end
    if type(s.runs) == "table" and #s.runs > 0 then
        local rs, rw = 0, 0
        for _, r in ipairs(s.runs) do rs, rw = rs + (r.secs or 0), rw + (r.worth or 0) end
        return string.format(#s.runs == 1 and L["%d run, %s and %s"] or L["%d runs, about %s and %s each"], #s.runs, FT.Duration(rs / #s.runs), Gold(rw / #s.runs))
    end
    if nodes > 0 then return Line(nodes, L["node"], L["nodes"]) end
    if (s.kills or 0) > 0 then return Line(s.kills, L["kill"], L["kills"]) end
end
-- what's still in your bags of it: words, the most valuable one (nil: nothing)
local function Left(s)
    local n, gold, top, topV = 0, 0, nil, 0
    for id, qty in pairs(s.items or {}) do
        local held = FT.Port and FT.Port.Count(id) or 0
        local unit = held > 0 and FT.Session.UnitValue(id) or 0
        if unit > 0 and not FT.IsGray(id) then
            local v = unit * math.min(held, qty)
            n, gold = n + 1, gold + v
            if v > topV then top, topV = id, v end
        end
    end
    if not top then return L["Nothing left in your bags"] end
    local what = FT.Num(math.min(FT.Port.Count(top), s.items[top])) .. " " .. (FT.Name(top) or FT.ItemText(top, 30) or "?")
    if n > 1 then return string.format(L["%s and %d more still in your bags, about %s"], what, n - 1, Gold(gold)), top end
    return string.format(L["%s still in your bags, about %s"], what, Gold(gold)), top
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------
-- a run's kind as a small drawing, 16 by 16 (x, y from the bottom left; a gap starts a new stroke)
local ICONS = {
    herbs = { color = { 0.498, 0.816, 0.416 }, { 3, 3, 3.4, 6.7, 5.4, 10.1, 8.7, 12.3, 13, 13, 12.3, 9, 10.2, 5.6, 7, 3.5, 3, 3 }, { 3, 3, 9, 9 } },
    mining = { color = { 0.616, 0.718, 0.839 }, { 2, 10, 4.6, 12.1, 8, 13, 11.4, 12.1, 14, 10 }, { 8, 12.5, 8, 2 } },
    dungeons = { color = { 0.875, 0.741, 0.42 }, { 3, 2, 3, 9, 4.6, 12.3, 8, 13.6, 11.4, 12.3, 13, 9, 13, 2 }, { 8, 2, 8, 13.6 } },
    mobs = { color = { 0.85, 0.55, 0.46 }, { 3, 3, 13, 13 }, { 3, 13, 13, 3 } },
}
local function DrawIcon(f, kind)
    if f.kind == kind then return end
    f.kind = kind
    local ic, k = ICONS[kind] or ICONS.mobs, 0
    for _, stroke in ipairs(ic) do
        for i = 1, #stroke - 3, 2 do
            k = k + 1
            f.lines[k] = f.lines[k] or UI.NewLine(f, "ARTWORK")
            UI.PlaceLine(f.lines[k], stroke[i], stroke[i + 1], stroke[i + 2], stroke[i + 3], 1.5, ic.color, 1)
        end
    end
    for i = k + 1, #f.lines do UI.HideLine(f.lines[i]) end
end

-- a choice on the line of filters
local function Chip(parent, text, fn)
    local b = CreateFrame("Button", nil, parent)
    b.bg = UI.Tex(b, "BACKGROUND", "bg2", 1)
    b.bg:SetAllPoints()
    UI.Border(b, "line", 1)
    b.edge = CreateFrame("Frame", nil, b)
    b.edge:SetAllPoints()
    UI.Border(b.edge, "accent", 1)
    b.text = UI.Text(b, 14, "muted")
    b.text:SetPoint("CENTER")
    b.text:SetText(text)
    b:SetSize(math.ceil(b.text:GetStringWidth() or 40) + 28, 27)
    b.hl = UI.Tex(b, "HIGHLIGHT", "accent", 0.08)
    b.hl:SetAllPoints()
    b:SetScript("OnClick", fn)
    function b:SetOn(on)
        UI.SetTexColor(self.bg, on and "bg3" or "bg2", 1)
        self.edge:SetShown(on)
        UI.SetTextColor(self.text, on and "text" or "muted")
    end
    return b
end
local function Bar(parent, h, color)
    local b = CreateFrame("Frame", nil, parent)
    b:SetHeight(h)
    b.bg = UI.Tex(b, "BACKGROUND", "bg0", 1)
    b.bg:SetAllPoints()
    -- (Update 187) dim: the whole of it; the bright part on top is what's sold (a bar with no second part: all bright)
    b.rest = UI.Tex(b, "BORDER", { 0.43, 0.353, 0.063 }, 1)
    b.rest:SetPoint("TOPLEFT")
    b.rest:SetPoint("BOTTOMLEFT")
    b.rest:Hide()
    b.fill = UI.Tex(b, "ARTWORK", color, 1)
    b.fill:SetPoint("TOPLEFT")
    b.fill:SetPoint("BOTTOMLEFT")
    function b:Set(x, part)
        self.x, self.part = x, part
        local w = (self:GetWidth() or 0) * math.max(0, math.min(1, x or 0))
        self.rest:SetShown(part ~= nil and w >= 1)
        self.rest:SetWidth(math.max(1, w))
        w = w * math.max(0, math.min(1, part or 1))
        self.fill:SetShown(w >= 1)
        self.fill:SetWidth(math.max(1, w))
    end
    b:SetScript("OnSizeChanged", function(self) if self.x then self:Set(self.x, self.part) end end)
    return b
end
local function OneLine(t) if t.SetWordWrap then t:SetWordWrap(false) end return t end

local function RunRow(parent)
    local r = CreateFrame("Button", nil, parent)
    r:SetHeight(ROW_H)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.hl = UI.Tex(r, "HIGHLIGHT", "accent", 0.05)
    r.hl:SetAllPoints()
    r.line = UI.HLine(r, "line", 0.5)
    r.line:SetPoint("BOTTOMLEFT")
    r.line:SetPoint("BOTTOMRIGHT")
    r.icon = CreateFrame("Frame", nil, r)
    r.icon:SetSize(16, 16)
    r.icon:SetPoint("LEFT", 18, 0)
    r.icon.lines = {}
    r.zone = OneLine(UI.Text(r, 17, "text"))
    r.zone:SetPoint("LEFT", 48, 0)
    r.zone:SetWidth(178)
    r.when = OneLine(UI.Text(r, 13, "dim"))
    r.when:SetPoint("LEFT", 240, 0)
    r.when:SetWidth(170)
    r.rate = OneLine(UI.Text(r, 17, "accent", "RIGHT"))
    r.rate:SetPoint("RIGHT", -18, 0)
    r.rate:SetWidth(92) -- (three figures an hour fit)
    r.bar = Bar(r, 8, "accent")
    r.bar:SetPoint("RIGHT", -122, 6)
    r.bar:SetWidth(120)
    -- (Update 187, 2) what of it is sold
    r.sold = OneLine(UI.Text(r, 11, "up"))
    r.sold:SetPoint("TOPLEFT", r.bar, "BOTTOMLEFT", 0, -4)
    r.sold:SetWidth(124)
    r.made = OneLine(UI.Text(r, 16, "text", "RIGHT"))
    r.made:SetPoint("RIGHT", -254, 0)
    r.made:SetWidth(70)
    r.dur = OneLine(UI.Text(r, 14, "dim", "RIGHT"))
    r.dur:SetPoint("RIGHT", -330, 0)
    r.dur:SetWidth(84)
    r.sum = OneLine(UI.Text(r, 14, "text"))
    r.sum:SetPoint("LEFT", 424, 0)
    r.sum:SetPoint("RIGHT", -422, 0)
    r.sum:SetAlpha(0.85)
    r:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
            if self.s ~= FT.Session.Current() then ST.Menu(self.s) end
            return
        end
        ST.Pick(open ~= self.s and self.s or nil)
    end)
    r:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(NameOf(self.s), 1, 1, 1)
        GameTooltip:AddLine(self.s == FT.Session.Current() and L["Running now. Click: what it got so far."] or L["Click: what you got, node by node. Right-click: rename or delete."], 0.6, 0.64, 0.7, true)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return r
end

-- the opened run, under its row
local function Body(parent)
    local b = CreateFrame("Frame", nil, parent)
    b.bg = UI.Tex(b, "BACKGROUND", "bg2", 1)
    b.bg:SetAllPoints()
    b.line = UI.HLine(b, "line", 0.5)
    b.line:SetPoint("BOTTOMLEFT")
    b.line:SetPoint("BOTTOMRIGHT")
    b.picks = {}
    for i = 1, PICKS do
        local p = CreateFrame("Button", nil, b)
        p:SetPoint("TOPLEFT", 48, -22 - (i - 1) * PICK_H)
        p:SetPoint("RIGHT", b, "RIGHT", -(18 + SIDE_W + 30), 0)
        p:SetHeight(PICK_H)
        p.name = OneLine(UI.Text(p, 15, "text"))
        p.name:SetPoint("LEFT", 0, 0)
        p.name:SetWidth(266) -- ("Ooze Covered Rich Thorium Vein" whole)
        p.nodes = OneLine(UI.Text(p, 14, "muted"))
        p.nodes:SetPoint("LEFT", 278, 0)
        p.nodes:SetWidth(100)
        p.got = OneLine(UI.Text(p, 14, "dim", "RIGHT"))
        p.got:SetPoint("LEFT", 390, 0)
        p.got:SetWidth(60)
        p.gold = OneLine(UI.Text(p, 15, "text", "RIGHT"))
        p.gold:SetPoint("RIGHT", -110, 0)
        p.gold:SetWidth(76)
        -- (Update 187, 2) what they sold for (a dash: nothing yet)
        p.sold = OneLine(UI.Text(p, 14, "up", "RIGHT"))
        p.sold:SetPoint("RIGHT", 0, 0)
        p.sold:SetWidth(96)
        p.bar = Bar(p, 10, { 0.725, 0.541, 0.11 })
        p.bar:SetPoint("LEFT", 464, 0)
        p.bar:SetPoint("RIGHT", -200, 0)
        p:SetScript("OnClick", function(self) if self.id and not UI.ItemClick(self.id) then FT.PeekItem(self.id) end end)
        p:SetScript("OnEnter", function(self) if self.id then UI.TipItem(self, self.id) end end)
        p:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b.picks[i] = p
    end
    -- (Update 187, 2) the three numbers' names
    b.heads = {}
    for i, h in ipairs({ { "got", L["got"] }, { "gold", L["worth then"] }, { "sold", L["sold for"] } }) do
        local t = OneLine(UI.Text(b, 11, "dim", "RIGHT"))
        t:SetPoint("BOTTOMRIGHT", b.picks[1][h[1]], "TOPRIGHT", 0, 4)
        t:SetText(h[2])
        b.heads[i] = t
    end
    b.side = {}
    for i = 1, 4 do
        local t = UI.Text(b, 14, i == 3 and "accent" or "text")
        if i ~= 3 then t:SetAlpha(0.85) end
        UI.WordWrap(t, true)
        b.side[i] = t
    end
    return b
end

function ST.Build(p)
    ST.bar = UI.GroupBar(p, "you")
    ST.bar:SetPoint("TOPLEFT", 12, -8)
    local f = CreateFrame("Frame", nil, p)
    f:SetPoint("TOPLEFT", 0, -30)
    f:SetPoint("BOTTOMRIGHT", 0, 0)
    sessView = f
    -- the top line: the week's totals; Start on the right
    f.toggle = UI.Button(p, L["Start a session"], 10, 24, "default", function()
        if FT.Session.Current() then FT.Session.Stop("you") else FT.Session.Start() end
    end)
    f.toggle:FitText(24)
    f.toggle:SetPoint("TOPRIGHT", p, "TOPRIGHT", -12, -6)
    f.note = OneLine(UI.Text(p, 14, "text"))
    f.note:SetPoint("LEFT", ST.bar, "RIGHT", 16, 0)
    f.note:SetPoint("RIGHT", f.toggle, "LEFT", -12, 0)
    -- your best run
    local best = CreateFrame("Frame", nil, f)
    best:SetPoint("TOPLEFT", 8, -12)
    best:SetPoint("TOPRIGHT", -8, -12)
    best:SetHeight(56) -- (Jay, Dec 28: "way too big. It's like cutting off the text")
    best.bg = UI.Tex(best, "BACKGROUND", "bg1", 1)
    best.bg:SetAllPoints()
    UI.Border(best, "accent", 1)
    best.lab = UI.Text(best, 11, "accent")
    best.lab:SetPoint("TOPLEFT", 18, -8)
    best.lab:SetText(L["Your best run"])
    best.name = OneLine(UI.Text(best, 17, "text"))
    best.name:SetPoint("TOPLEFT", best.lab, "BOTTOMLEFT", 0, -3)
    best.say = OneLine(UI.Text(best, 13, "text", "RIGHT"))
    best.say:SetPoint("RIGHT", -18, 9)
    -- (Update 187, 2) what it really sold for so far
    best.sold = OneLine(UI.Text(best, 13, "up", "RIGHT"))
    best.sold:SetPoint("RIGHT", -18, -9)
    best.say:SetAlpha(0.85)
    best.name:SetPoint("RIGHT", best.say, "LEFT", -22, 0)
    f.best = best
    -- the filters on the left, the order on the right
    f.chips, f.sorts = {}, {}
    local prev
    for _, c in ipairs({ { "all", "All" }, { "herbs", "Herbs" }, { "mining", "Mining" }, { "dungeons", "Dungeons" }, { "mobs", "Mobs" } }) do
        local b = Chip(f, L[c[2]], function() ST.SetShow(c[1]) end)
        if prev then b:SetPoint("LEFT", prev, "RIGHT", 6, 0) else b:SetPoint("TOPLEFT", 8, -80) end
        b.key = c[1]
        f.chips[#f.chips + 1] = b
        prev = b
    end
    prev = nil
    for _, c in ipairs({ { "new", "Newest" }, { "made", "Most gold" }, { "rate", "Best an hour" } }) do
        local b = Chip(f, L[c[2]], function() ST.SetSort(c[1]) end)
        if prev then b:SetPoint("RIGHT", prev, "LEFT", -6, 0) else b:SetPoint("TOPRIGHT", -8, -80) end
        b.key = c[1]
        f.sorts[#f.sorts + 1] = b
        prev = b
    end
    -- the runs
    local lp = UI.Panel(f, "bg1", "line")
    lp:SetPoint("TOPLEFT", 8, -117)
    lp:SetPoint("BOTTOMRIGHT", -8, 8)
    f.panel = lp
    local area, content = UI.ScrollArea(lp)
    area:SetPoint("TOPLEFT", 4, -4)
    area:SetPoint("BOTTOMRIGHT", -4, 4)
    f.area, f.content = area, content
    f.rows, f.body = {}, Body(content)
    f.empty = UI.Text(lp, 13, "dim", "CENTER")
    f.empty:SetPoint("CENTER")
    -- only the rows in view exist: they move as it scrolls
    area:HookScript("OnVerticalScroll", function() ST.Place() end)
    f:SetScript("OnSizeChanged", function() if f:IsVisible() then ST.Refresh() end end)
end

-- right-click on a session: rename it, or delete it (asked first)
function ST.Menu(s)
    FT.ShowMenu(nil, {
        { NameOf(s), nil, "dim" },
        { L["Rename"], function()
            UI.Confirm({ title = L["Rename the session"], text = L["Its new name (empty: its zone):"], input = s.named and s.name or "",
                ok = L["Rename"], onOK = function(name) FT.Session.Rename(s, name) end })
        end },
        { L["Delete"], function()
            UI.Confirm({ title = L["Delete this session?"], text = string.format(L["%s, %s. It can't be brought back."], NameOf(s),
                FT.Money(s.worth or 0, "short")), ok = L["Delete"], okStyle = "down", onOK = function()
                    if open == s then open = nil end
                    FT.Session.Delete(s)
                end })
        end, "down" },
    })
end

-- a run opened (nil: closed)
function ST.Pick(s)
    open, openedOnce = s, true
    ST.Refresh()
    -- opened near the bottom: scrolled so all of it shows (its row at the top at most)
    local f = sessView
    for _, x in ipairs(f and s and f.list or {}) do
        if x.s == s then
            local from, view = f.area:GetVerticalScroll() or 0, f.area:GetHeight() or 0
            local bottom = x.y + ROW_H + (f.body:GetHeight() or 0)
            if view > 0 and bottom > from + view then f.area.ScrollToY(math.min(x.y, bottom - view)) end
            break
        end
    end
end
function ST.Toggle(s) ST.Pick(open ~= s and s or nil) end
function ST.Picked() return open end
function ST.Show() return show end
function ST.SetShow(k) show = k; ST.Refresh() end
function ST.SetSort(k) sort = k; ST.Refresh() end

-- the opened run's lines, its height answered
local function FillBody(b, s)
    local rows, nodes = PicksOf(s)
    local top = rows[1] and rows[1].gold or 0
    local shown = math.min(#rows, PICKS)
    local so = FT.Session.Sold(s)
    -- (two veins of one ore: what sold goes on the first, as much as it gave, then the next)
    local taken = {}
    local function SoldOf(r)
        local it = r.id and so.items[r.id]
        if r.coin then return nil, nil end
        local before = taken[r.id] or 0
        taken[r.id] = before + (r.qty or 0)
        local q = it and math.max(0, math.min(r.qty or 0, it.q - before)) or 0
        return q, it and it.q > 0 and it.gold * q / it.q or 0
    end
    for _, t in ipairs(b.heads) do t:SetShown(shown > 0) end
    for i, p in ipairs(b.picks) do
        local r = rows[i]
        local more = i == PICKS and #rows > PICKS
        p:SetShown(i <= shown)
        p.id = r and not more and r.id or nil
        if more then
            local gold = 0
            for k = PICKS, #rows do gold = gold + rows[k].gold end
            p.name:SetText(FT.C("dim", string.format(L["%d more"], #rows - PICKS + 1)))
            p.nodes:SetText(""); p.got:SetText("")
            p.gold:SetText(Gold(gold))
            p.bar:Set(top > 0 and gold / top or 0)
            local rest = 0
            for k = PICKS, #rows do local _, g = SoldOf(rows[k]); rest = rest + (g or 0) end
            p.sold:SetText(rest > 0 and Gold(rest) or "")
        elseif r then
            UI.FitBits(p.name, PickName(r))
            local n = r.nodes
            UI.FitBits(p.nodes, n and n > 1 and (n .. " " .. (r.vein and L["veins"] or L["nodes"])) or r.from or "") -- (Jay: "1 vein" and "rare find" say nothing)
            p.got:SetText(r.coin and "" or r.vein and string.format(L["%s ore"], FT.Num(r.qty)) or FT.Num(r.qty or 0))
            p.gold:SetText(Gold(r.gold))
            p.bar:Set(top > 0 and r.gold / top or 0)
            local q, gold = SoldOf(r)
            p.sold:SetText(not q and "" or q > 0 and FT.Money(math.floor(gold), "short") or FT.C("dim", "-"))
        end
    end
    -- the right side: how many nodes, where, how it did, what's left
    local left = Left(s)
    -- (Update 187) and what it cost in repairs, on the same line (said, not taken off: the bill comes later)
    local count, fix = Count(s, nodes), FT.Session.Repairs and FT.Session.Repairs(s)
    if fix and fix >= 100 then
        local w = string.format(L["repairs about %s"], FT.Money(fix, "short"))
        count = count and (count .. "  ·  " .. w) or (w:sub(1, 1):upper() .. w:sub(2))
    end
    local say = { count or false, Zones(s) or false, Note(s, rows), left }
    local y = 6
    for i, t in ipairs(b.side) do
        t:SetShown(say[i] and true or false)
        if say[i] then
            t:ClearAllPoints()
            t:SetPoint("TOPLEFT", b, "TOPRIGHT", -(18 + SIDE_W), -y - 12)
            t:SetWidth(SIDE_W)
            t:SetText(say[i])
            local h = math.ceil(t:GetStringHeight() or 16)
            y = y + h + 7
        end
    end
    return math.max(22 + shown * PICK_H, y + 12) + 12
end

-- the rows in view, where they are now
function ST.Place()
    local f = sessView
    if not (f and f.list) then return end
    local from = f.area:GetVerticalScroll() or 0
    local to = from + (f.area:GetHeight() or 0)
    local cur, used = FT.Session.Current(), 0
    for _, x in ipairs(f.list) do
        if x.y + ROW_H > from and x.y < to then
            used = used + 1
            local r = f.rows[used] or RunRow(f.content)
            f.rows[used] = r
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 0, -x.y)
            r:SetPoint("TOPRIGHT", 0, -x.y)
            r:Show()
            if r.x ~= x then
                r.x, r.s = x, x.s
                local s = x.s
                DrawIcon(r.icon, x.kind)
                UI.FitBits(r.zone, NameOf(s))
                r.when:SetText(s == cur and FT.C("up", L["now"]) or When(s.start))
                UI.FitBits(r.sum, x.sum)
                r.dur:SetText(FT.Duration(x.secs))
                r.made:SetText(Gold(x.worth))
                local so = FT.Session.Sold(s)
                local coin = (s.money or 0) + (s.trade or 0)
                r.bar:Set(x.rate and f.top > 0 and x.rate / f.top or 0, x.worth > 0 and (so.est + coin) / x.worth or 0)
                r.sold:SetText(so.gold > 0 and string.format(L["%s sold"], FT.Money(math.floor(so.gold), "short")) or "")
                r.rate:SetText(x.rate and (Gold(x.rate) .. L["/hr"]) or FT.C("dim", "-"))
                r.line:SetShown(s ~= open)
            end
        end
    end
    for i = used + 1, #f.rows do f.rows[i]:Hide(); f.rows[i].x = nil end
end

local function FillBest(best, list)
    local top
    for _, x in ipairs(list) do if x.rate and x.s ~= FT.Session.Current() and (not top or x.rate > top.rate) then top = x end end
    if not top then
        best.name:SetText(#list > 0 and L["No run of 10 minutes yet"] or L["None yet"])
        best.say:SetText(L["Go farm: Wolf tracks it by itself."])
        best.sold:SetText("")
        return
    end
    local s = top.s
    local kind = top.kind ~= "dungeons" and not s.named and (" " .. L[top.kind]) or ""
    UI.FitBits(best.name, string.format(L["%s, %s an hour"], NameOf(s) .. kind, Gold(top.rate)))
    best.say:SetText(string.format(L["%s in %s, %s"], Gold(top.worth), FT.Duration(top.secs), When(s.start, true)))
    local so = FT.Session.Sold(s)
    best.say:ClearAllPoints()
    best.say:SetPoint("RIGHT", -18, so.gold > 0 and 9 or 0)
    best.sold:SetText(so.gold > 0 and string.format(L["%s sold so far"], FT.Money(math.floor(so.gold), "short")) or "")
end

function ST.Refresh()
    if not sessView then return end
    local f = sessView
    local cur = FT.Session.Current()
    f.toggle:SetLabel(cur and L["Stop the session"] or L["Start a session"])
    f.toggle:FitText(24)
    local all = {}
    if cur then all[#all + 1] = cur end
    for _, s in ipairs(FT.Session.List()) do all[#all + 1] = s end
    -- the top line: this week's time, gold and gold an hour
    local ws, secs, worth, sold = WeekStart(), 0, 0, 0
    for _, s in ipairs(all) do
        if (s.start or 0) >= ws then secs, worth, sold = secs + Secs(s), worth + Worth(s), sold + FT.Session.Sold(s).gold end
    end
    if secs > 0 then
        local dot = FT.C("dim", "  ·  ")
        UI.FitBits(f.note, FT.C("dim", L["This week"]) .. "  " .. FT.Duration(secs) .. dot .. Gold(worth)
            .. (secs >= 600 and (dot .. FT.C("accent", string.format(L["%s an hour"], Gold(worth / secs * 3600)))) or "")
            .. (sold > 0 and (dot .. FT.C("up", string.format(L["%s of it sold"], Gold(sold)))) or ""))
    else
        f.note:SetText("")
    end
    for _, b in ipairs(f.chips) do b:SetOn(b.key == show) end
    for _, b in ipairs(f.sorts) do b:SetOn(b.key == sort) end
    -- the runs, filtered and in order; the one running stays on top
    local list = {}
    for _, s in ipairs(all) do
        local kind = Kind(s)
        if show == "all" or kind == show then
            local rows = PicksOf(s)
            list[#list + 1] = { s = s, kind = kind, rows = rows, sum = Summary(rows), secs = Secs(s), worth = Worth(s), rate = Rate(s) }
        end
    end
    local function Key(x) return sort == "rate" and (x.rate or -1) or sort == "made" and x.worth or x.s.start or 0 end
    table.sort(list, function(a, b)
        if (a.s == cur) ~= (b.s == cur) then return a.s == cur end
        local ka, kb = Key(a), Key(b)
        if ka ~= kb then return ka > kb end
        if (a.s.start or 0) ~= (b.s.start or 0) then return (a.s.start or 0) > (b.s.start or 0) end
        return a.worth > b.worth
    end)
    FillBest(f.best, list)
    f.top = 0
    for _, x in ipairs(list) do f.top = math.max(f.top, x.rate or 0) end
    if not openedOnce and list[1] then open, openedOnce = list[1].s, true end
    -- where each goes, the opened one with its body under it
    local y, body = 0, false
    f.body:SetWidth(math.max(10, f.content:GetWidth() or 10))
    for _, x in ipairs(list) do
        x.y = y
        y = y + ROW_H
        if x.s == open then
            body = true
            local h = FillBody(f.body, x.s)
            f.body:ClearAllPoints()
            f.body:SetPoint("TOPLEFT", 0, -y)
            f.body:SetPoint("TOPRIGHT", 0, -y)
            f.body:SetHeight(h)
            y = y + h
        end
    end
    f.body:SetShown(body)
    f.list = list
    f.content:SetHeight(math.max(10, y))
    f.area.ScrollToY(f.area:GetVerticalScroll() or 0)
    f.empty:SetShown(#list == 0)
    f.empty:SetText(#all == 0 and L["No sessions yet: go farm something, it tracks itself."] or L["None of these yet."])
    ST.Place()
end
FT.On("FT_JOURNAL_CHANGED", function() if sessView and sessView:IsVisible() then ST.Refresh() end end)
FT.On("FT_SESSION_CHANGED", function() if sessView and sessView:IsVisible() then ST.Refresh() end end)
ST.OnShow = ST.Refresh
