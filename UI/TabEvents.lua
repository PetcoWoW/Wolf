-- Wolf: Invest's home and its Events page (Update 151; this file was a spare). Jay's signed I1 on the event engine
-- (the Invest-Home artboard): "Wolf's picks - built around what's coming: buy before an event, sell into it".
--   Home: the title with your gold and what you hold; COMING UP (the next battleground week, the next Faire, the
--   holiday on or next, raid night); PICKS (each tagged BUY / HOLD / SELL / SKIP, its event, why, its two weeks, its
--   price and its sell-by) with the picked one's card beside it (the call, why, the track record, + Buy list, Watch,
--   what you hold); DIG DEEPER into Events, Dips, Levelers, Raiders, Yours and Farm.
--   Events: the same calendar and picks, the whole list, no title or tiles.
-- The numbers are the engine's (Events.lua). No price targets.
-- (Update 153, Jay's K1: "instead of telling people sell this within a week ... short-term holdings, sell between 1 to 7
-- days ... hold this for 2 to 3 weeks") No dates: the picks in two lanes - SHORT-TERM (its sell window opens within a
-- week, or is open) and HOLD 1-3 WEEKS - each row saying "sell in 1-7 days" / "sell in 1-3 weeks" and whether you hold
-- or watch it; the card adds WOLF WATCHES IT (the pop-ups for what you hold or watch, Extra/UI20.lua).
local _, FT = ...
local UI = FT.UI
local L = FT.L
local K = FT.HomeKit

local H = {}
FT.InvestHome = H
local PAD = 16
local FILTERS = { { "all", "All" }, { "BUY", "Buy" }, { "HOLD", "Hold" }, { "SELL", "Sell" }, { "SKIP", "Skip" } }

local function Money(c) return c and FT.Money(math.floor(c + 0.5), "short") or "" end
-- whole gold ("3,180g"); under a gold: "none"
local function Gold(c) return (c or 0) >= 10000 and FT.Money(c, "gold") or L["none"] end
H.Gold = Gold
local function Go(sub) if FT.ShowSub then FT.ShowSub("make", sub) end end

-- what Wolf does about a pick you hold or watch (the pop-ups)
function H.WatchText(p)
    local watched = FT.Market and FT.Market.IsWatched and FT.Market.IsWatched(p.id)
    if p.tag == "SKIP" then
        return (p.held or 0) > 0 and L["You hold it: Wolf pops up if this call changes."]
            or L["Nothing to watch: Wolf doesn't back it."]
    end
    if (p.held or 0) > 0 or watched then
        return string.format(L["You %s it: Wolf pops up when its window opens, closes, or this call changes."],
            (p.held or 0) > 0 and L["hold"] or L["watch"])
    end
    return L["Hold or watch it: Wolf pops up when its window opens, closes, or this call changes."]
end

-- the picked item's card: tag, name, price, chart, the call, why, Wolf watches it, track record, buttons
local function BuildCard(f)
    local c = K.Box(f, "", "")
    c.title:Hide()
    c.tag = K.Tag(c, 46, 20)
    c.tag:SetPoint("TOPLEFT", PAD, -16)
    c.price = UI.Text(c, 18, "text", "RIGHT")
    c.price:SetPoint("TOPRIGHT", -PAD, -15)
    c.name = UI.Text(c, 16, "text")
    c.name:SetPoint("LEFT", c.tag, "RIGHT", 12, 0)
    c.name:SetPoint("RIGHT", c.price, "LEFT", -10, 0)
    if c.name.SetWordWrap then c.name:SetWordWrap(false) end
    c.chart = K.Chart(c, 300, 54)
    c.chart:SetPoint("TOPLEFT", PAD, -46)
    c.chart:SetPoint("TOPRIGHT", -PAD, -46)
    local y = -110
    local function Part(word)
        local lab = K.Label(c, word)
        lab:SetPoint("TOPLEFT", PAD, y)
        local t = UI.Wrap(UI.Text(c, 11, "muted"))
        t:SetPoint("TOPLEFT", lab, "BOTTOMLEFT", 0, -5)
        t:SetPoint("RIGHT", -PAD, 0)
        t:SetJustifyV("TOP")
        return lab, t
    end
    c.callLab, c.call = Part(L["The call"])
    c.whyLab, c.why = Part(L["Why"])
    c.watchLab, c.watching = Part(L["Wolf watches it"])
    c.recLab, c.rec = Part(L["Track record"])
    c.buy = UI.Button(c, L["Add to buy list"], 120, 26, "primary", function(self)
        local x = self.x
        if x and FT.Shop and FT.Shop.Add and FT.Shop.Add(x.id, 1, x.now and math.floor(x.now * 1.02) or nil, true) then
            self:SetLabel(L["On the Buy list"])
        end
    end)
    c.buy:SetPoint("BOTTOMLEFT", PAD, 14)
    c.watch = UI.Button(c, L["Watch"], 70, 26, "default", function(self)
        local x = self.x
        if x and FT.Market and FT.Market.ToggleWatch then
            FT.Market.ToggleWatch(x.id)
            self:SetLabel(FT.Market.IsWatched(x.id) and L["Watching"] or L["Watch"])
            local card = self:GetParent()
            if card and card.watching then card.watching:SetText(H.WatchText(x)) end
        end
    end)
    c.watch:SetPoint("LEFT", c.buy, "RIGHT", 8, 0)
    c.hold = UI.Text(c, 10, "dim", "RIGHT")
    c.hold:SetPoint("BOTTOMRIGHT", -PAD, 21)
    c.empty = UI.Wrap(UI.Text(c, 12, "dim", "CENTER"))
    c.empty:SetPoint("CENTER")
    c.empty:SetWidth(240)
    c.empty:SetText(L["Pick a row to see Wolf's call on it."])
    -- the three parts flow down: each starts under the one before
    function c:Flow()
        self.whyLab:ClearAllPoints()
        self.whyLab:SetPoint("TOPLEFT", self.call, "BOTTOMLEFT", 0, -12)
        self.watchLab:ClearAllPoints()
        self.watchLab:SetPoint("TOPLEFT", self.why, "BOTTOMLEFT", 0, -12)
        self.recLab:ClearAllPoints()
        self.recLab:SetPoint("TOPLEFT", self.watching, "BOTTOMLEFT", 0, -12)
    end
    -- (Update 157, Jay's screenshot: the track record ran under the buttons) what doesn't fit above the buttons goes,
    -- from the bottom: the track record first, then Wolf watches it - never text under the buttons
    function c:Fit()
        local h0 = self:GetHeight() or 0
        if h0 <= 0 then return end -- (not laid out yet: OnSizeChanged fits it)
        local room = h0 - 110 - (14 + 26 + 10)
        local function H_(lab, t) return (lab:GetStringHeight() or 12) + 5 + (t:GetStringHeight() or 0) + 12 end
        local parts = { { self.callLab, self.call }, { self.whyLab, self.why }, { self.watchLab, self.watching }, { self.recLab, self.rec } }
        local used = 0
        for i, part in ipairs(parts) do
            local h = H_(part[1], part[2])
            local fits = used + h <= room or i <= 2
            part[1]:SetShown(fits); part[2]:SetShown(fits)
            if fits then used = used + h else
                for k = i + 1, #parts do parts[k][1]:Hide(); parts[k][2]:Hide() end
                break
            end
        end
    end
    c:HookScript("OnSizeChanged", function(self) if self.shown1 then self:Fit() end end)
    function c:Show1(p)
        local has = p ~= nil
        self.shown1 = p
        for _, w in ipairs({ self.tag, self.name, self.price, self.chart, self.callLab, self.call, self.whyLab, self.why, self.watchLab, self.watching, self.recLab, self.rec, self.buy, self.watch, self.hold }) do w:SetShown(has) end
        self.empty:SetShown(not has)
        if not p then return end
        local _, long, call = FT.EventPicks.Text(p)
        self.tag:Set(p.tag)
        UI.FitBits(self.name, FT.Name(p.id) or FT.ItemText(p.id, 40))
        self.price:SetText(Money(p.now))
        local sp = FT.EventPicks.Spark(p.id)
        self.chart:SetValues(sp, K.TAG_COLOR[p.tag] == "down" and "down" or (p.tag == "SELL" and "blue" or "up"))
        self.chart:SetShown(#sp >= 2)
        -- the call: the first sentence bright
        local first, rest = call:match("^(.-%.)%s+(.*)$")
        self.call:SetText(first and (FT.C("text", first) .. " " .. rest) or call)
        self.why:SetText(long)
        self.watching:SetText(H.WatchText(p))
        self.rec:SetText(FT.EventPicks.Record(p))
        self:Flow()
        self:Fit()
        self.buy.x, self.watch.x = p, p
        self.buy:SetLabel(FT.Shop and FT.Shop.Has and FT.Shop.Has(p.id) and L["On the Buy list"] or L["Add to buy list"])
        self.buy:SetShown(p.tag == "BUY")
        self.watch:SetLabel(FT.Market and FT.Market.IsWatched and FT.Market.IsWatched(p.id) and L["Watching"] or L["Watch"])
        self.watch:ClearAllPoints()
        if p.tag == "BUY" then self.watch:SetPoint("LEFT", self.buy, "RIGHT", 8, 0) else self.watch:SetPoint("BOTTOMLEFT", PAD, 14) end
        self.hold:SetText(p.held > 0 and string.format(L["you hold %s"], FT.Num(p.held)) or L["you hold none"])
    end
    return c
end

-- the picks: a header with the filter chips, then the list
local function BuildPicks(f, state)
    local b = K.Box(f, L["Picks"], "")
    b.chips = {}
    local x = PAD + 44
    for i, d in ipairs(FILTERS) do
        local chip = UI.Chip(b, L[d[2]], function()
            state.filter = d[1]
            H.Fill(f)
        end)
        chip:SetHeight(20)
        chip.key = d[1]
        chip:SetPoint("LEFT", b, "TOPLEFT", x, -18)
        x = x + chip:GetWidth() + 6
        b.chips[i] = chip
    end
    b.list = UI.List(b, {
        rowHeight = UI.RowH(48),
        setup = function(row)
            row.tag = K.Tag(row, 44, 20)
            row.tag:SetPoint("LEFT", 2, 0)
            row.price = UI.Text(row, 13, "text", "RIGHT")
            row.price:SetPoint("TOPRIGHT", -8, -8)
            row.sell = UI.Text(row, 10, "up", "RIGHT")
            row.sell:SetPoint("TOPRIGHT", row.price, "BOTTOMRIGHT", 0, -4)
            -- (Update 160, Jay: "the lines are crowding the text") smooth, and kept clear of the price and its
            -- "sell in 1-3 weeks" (anchored to the left of whichever is wider, in Refresh)
            row.spark = UI.Sparkline(row, 56, 18, true)
            row.spark:SetPoint("RIGHT", -110, 0)
            row.name = UI.Text(row, 13, "text")
            row.name:SetPoint("TOPLEFT", row.tag, "TOPRIGHT", 12, 4)
            row.name:SetPoint("RIGHT", row.spark, "LEFT", -12, 0)
            row.why = UI.Text(row, 10, "dim")
            row.why:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -4)
            row.why:SetPoint("RIGHT", row.spark, "LEFT", -12, 0)
            for _, t in ipairs({ row.name, row.why }) do if t.SetWordWrap then t:SetWordWrap(false) end end
            row.line = UI.HLine(row, "line", 0.6)
            row.line:SetPoint("BOTTOMLEFT", 0, 0)
            row.line:SetPoint("BOTTOMRIGHT", 0, 0)
        end,
        update = function(row, p)
            local short = FT.EventPicks.Text(p)
            row.tag:Set(p.tag)
            UI.FitBits(row.name, FT.Name(p.id) or FT.ItemText(p.id, 40))
            local yours = (p.held or 0) > 0 and string.format(L["you hold %s"], FT.Num(p.held))
                or (FT.Market and FT.Market.IsWatched and FT.Market.IsWatched(p.id) and L["watching"]) or nil
            -- (Update 160) a point smaller before it's cut, at the smallest window (Winter Veil's long reason)
            UI.FitBits(row.why, FT.C("accent", FT.EventPicks.EventName(p.ev)) .. FT.C("dim", " · " .. short)
                .. (yours and FT.C("muted", "   ·   " .. yours) or ""))
            row.price:SetText(Money(p.now))
            row.sell:SetText(p.tag == "SKIP" and L["no window"] or p.sellText)
            UI.SetTextColor(row.sell, p.tag == "SKIP" and "dim" or (p.tag == "SELL" and "blue" or (p.lane == "hold" and "muted" or "up")))
            -- the chart left of the wider of the price and its "sell in..." (both right-aligned), 12 px clear
            local wide = math.max(row.price:GetStringWidth() or 0, row.sell:GetStringWidth() or 0)
            row.spark:ClearAllPoints()
            row.spark:SetPoint("RIGHT", row, "RIGHT", -(8 + math.ceil(wide) + 12), 0)
            row.spark:SetValues(FT.EventPicks.Spark(p.id), "accent")
        end,
        isSelected = function(p) return state.picked == p.id end,
        onClick = function(p)
            if not p then return end
            state.picked = p.id
            f.card:Show1(p)
            b.list:Refresh()
        end,
        onEnter = function(row, p) if p and p.id then UI.TipItem(row, p.id) end end,
    })
    b.list:SetPoint("TOPLEFT", PAD - 4, -38)
    b.list:SetPoint("BOTTOMRIGHT", -PAD + 4, 8)
    return b
end

-- a home (full = nil) or the Events page (full = true)
---------------------------------------------------------------------------
-- (Update 170, Jay's signed Invest mock-up: "if they click invest, they need to be able to see ... let me buy into
-- this right now, Wolf says this is good") the home: WOLF'S BEST BUY RIGHT NOW (the call, now against its usual, why,
-- how calls like it have done, how many your gold and mandate buy, the gold it should bring, Buy and Watch); ALSO
-- WORTH A LOOK (another dip, an event pick to buy, a sell on something you hold); YOUR BUYS ON WOLF'S CALLS (what each
-- did and what to do now); MORE WAYS TO MAKE GOLD (the sections, Crates among them). The picks list is the Events
-- page's. (The I1 home: tools/archive/update-170/UI/TabEvents.lua)
---------------------------------------------------------------------------
local HERO_H, CARD_H, BUY_ROWS = 150, 70, 3
local DIP_RATE = 0.71 -- (the Dec 11 study: clean dips got 10%+ back within 3 days) when the house has no record yet

-- one buy's numbers: how many your gold buys (Wolf's share of it, by your mandate; a day's sales at most), the gold
-- it should bring after the cut if it acts like calls of its kind did
function H.BuyMath(x)
    local gold = GetMoney and GetMoney() or 0
    local share = FT.Fund and FT.Fund.BuyShare and FT.Fund.BuyShare() or 0.5
    local budget = gold * share
    local now, usual = x.now, x.usual
    if not (now and now > 0 and usual) then return nil end
    local n = math.floor(budget / now)
    n = math.min(n, math.max(1, math.floor((x.perDay or 1) + 0.5)))
    n = math.max(1, n)
    local rate = x.c and x.c.record and x.c.record.rate or DIP_RATE
    local each = usual * (1 - FT.Cut()) - now
    return { n = n, spend = n * now, budget = budget, rate = rate, expected = each > 0 and n * each * rate or 0 }
end

local function Card3(parent)
    local c = CreateFrame("Button", nil, parent)
    c.bg = UI.RoundTex(c, "BACKGROUND", "bg1", 1)
    c.bg:SetAllPoints()
    UI.Border(c, "line", 0.9)
    c.hl = UI.RoundTex(c, "HIGHLIGHT", "accent", 0.06)
    c.hl:SetAllPoints()
    c.tag = UI.Text(c, 10, "up")
    c.tag:SetPoint("TOPLEFT", 12, -10)
    c.kind = UI.Text(c, 10, "dim")
    c.kind:SetPoint("LEFT", c.tag, "RIGHT", 8, 0)
    c.gold = UI.Text(c, 12, "up", "RIGHT")
    c.gold:SetPoint("TOPRIGHT", -12, -9)
    c.name = UI.Text(c, 15, "text")
    c.name:SetPoint("TOPLEFT", c.tag, "BOTTOMLEFT", 0, -6)
    c.line = UI.Text(c, 11, "dim")
    c.line:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -5)
    for _, t in ipairs({ c.name, c.line, c.kind }) do
        t:SetPoint("RIGHT", c, "RIGHT", -12, 0)
        if t.SetWordWrap then t:SetWordWrap(false) end
    end
    c:SetScript("OnClick", function(self) if self.id and FT.ItemCard then FT.ItemCard.Show(self.id) end end)
    c:SetScript("OnEnter", function(self) if self.id then UI.TipItem(self, self.id) end end)
    c:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return c
end

function H.BuildHome(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints()
    f.home = true
    f.head = K.Title(f, L["Invest"], L["Wolf's best buy right now, from today's prices and its track record"])
    f.head:SetPoint("TOPLEFT", 0, 0)
    f.head:SetPoint("TOPRIGHT", 0, 0)
    -- the best buy
    local hero = CreateFrame("Frame", nil, f)
    hero:SetPoint("TOPLEFT", 0, -52)
    hero:SetPoint("TOPRIGHT", 0, -52)
    hero:SetHeight(HERO_H)
    hero.bg = UI.RoundTex(hero, "BACKGROUND", "bg2", 1)
    hero.bg:SetAllPoints()
    UI.Border(hero, "accent", 0.9)
    hero.icon = UI.Icon(hero, 60)
    hero.icon:SetPoint("TOPLEFT", 18, -18)
    hero.tag = K.Tag(hero, 84, 20)
    hero.tag:SetPoint("TOPLEFT", hero.icon, "TOPRIGHT", 18, 0)
    hero.kind = UI.Text(hero, 11, "dim")
    hero.kind:SetPoint("LEFT", hero.tag, "RIGHT", 10, 0)
    hero.name = UI.Text(hero, 22, "text")
    hero.name:SetPoint("TOPLEFT", hero.tag, "BOTTOMLEFT", 0, -8)
    hero.figs = UI.Text(hero, 13, "text")
    hero.figs:SetPoint("TOPLEFT", hero.name, "BOTTOMLEFT", 0, -8)
    hero.why = UI.Text(hero, 11, "muted")
    hero.why:SetPoint("TOPLEFT", hero.figs, "BOTTOMLEFT", 0, -8)
    UI.WordWrap(hero.why, true)
    if hero.why.SetMaxLines then hero.why:SetMaxLines(2) end
    hero.rec = UI.Text(hero, 11, "dim")
    hero.rec:SetPoint("TOPLEFT", hero.why, "BOTTOMLEFT", 0, -6)
    for _, t in ipairs({ hero.name, hero.figs, hero.why, hero.rec, hero.kind }) do t:SetPoint("RIGHT", hero, "RIGHT", -300, 0) end
    for _, t in ipairs({ hero.name, hero.figs, hero.rec, hero.kind }) do if t.SetWordWrap then t:SetWordWrap(false) end end
    hero.side = UI.Text(hero, 11, "dim", "RIGHT")
    hero.side:SetPoint("TOPRIGHT", -18, -18)
    hero.exp = UI.Text(hero, 18, "up", "RIGHT")
    hero.exp:SetPoint("TOPRIGHT", hero.side, "BOTTOMRIGHT", 0, -6)
    hero.expSub = UI.Text(hero, 10, "dim", "RIGHT")
    hero.expSub:SetPoint("TOPRIGHT", hero.exp, "BOTTOMRIGHT", 0, -4)
    hero.buy = UI.Button(hero, L["Buy"], 250, 30, "primary", function(self)
        local x = hero.x
        if not (x and FT.Shop and FT.Shop.Add) then return end
        if FT.Shop.Add(x.id, hero.n or 1, x.now and math.floor(x.now * 1.05) or nil, true) then
            self:SetLabel(L["On the Buy list"])
            if FT.ahOpen and FT.SnipePanel and FT.SnipePanel.SetView then FT.SnipePanel.SetView("buy") end
        end
    end)
    hero.buy:SetPoint("BOTTOMRIGHT", -18, 46)
    hero.buy:SetTip(L["Buy"], L["Goes on the auction house tab's Buy list, first, with how many and the most to pay: one click there buys it."])
    hero.watch = UI.Button(hero, L["Watch it instead"], 250, 24, "default", function(self)
        local x = hero.x
        if x and FT.Market and FT.Market.Watch then FT.Market.Watch(x.id); self:SetLabel(L["Watching"]) end
    end)
    hero.watch:SetPoint("BOTTOMRIGHT", -18, 14)
    hero.empty = UI.Text(hero, 13, "dim")
    hero.empty:SetPoint("LEFT", 18, 0)
    hero.empty:SetPoint("RIGHT", -18, 0)
    UI.WordWrap(hero.empty, true)
    f.hero = hero
    -- also worth a look
    f.alsoLab = K.Label(f, L["Also worth a look"])
    f.alsoLab:SetPoint("TOPLEFT", 2, -(52 + HERO_H + 14))
    f.also = CreateFrame("Frame", nil, f)
    f.also:SetPoint("TOPLEFT", 0, -(52 + HERO_H + 30))
    f.also:SetPoint("TOPRIGHT", 0, -(52 + HERO_H + 30))
    f.also:SetHeight(CARD_H)
    f.cards3 = {}
    for i = 1, 3 do f.cards3[i] = Card3(f.also) end
    UI.OnSize(f.also, function() K.Spread(f.also, f.cards3, 12, 0, CARD_H) end)
    -- your buys on Wolf's calls
    local top = 52 + HERO_H + 30 + CARD_H + 14
    f.buysLab = K.Label(f, L["Your buys on Wolf's calls"])
    f.buysLab:SetPoint("TOPLEFT", 2, -top)
    f.buys = UI.Panel(f, "bg1", "line")
    f.buys:SetPoint("TOPLEFT", 0, -(top + 16))
    f.buys:SetPoint("TOPRIGHT", 0, -(top + 16))
    f.buys:SetHeight(BUY_ROWS * 26 + 10)
    f.buys.rows = {}
    for i = 1, BUY_ROWS do
        local r = CreateFrame("Button", nil, f.buys)
        r:SetHeight(26)
        r:SetPoint("TOPLEFT", 14, -5 - (i - 1) * 26)
        r:SetPoint("TOPRIGHT", -14, -5 - (i - 1) * 26)
        r.name = UI.Text(r, 12, "text")
        r.name:SetPoint("LEFT", 0, 0)
        r.status = UI.Text(r, 10, "accent", "RIGHT")
        r.status:SetPoint("RIGHT", 0, 0)
        r.status:SetWidth(90)
        r.pct = UI.Text(r, 12, "up", "RIGHT")
        r.pct:SetPoint("RIGHT", r.status, "LEFT", -12, 0)
        r.name:SetPoint("RIGHT", r.pct, "LEFT", -12, 0)
        if r.name.SetWordWrap then r.name:SetWordWrap(false) end
        r:SetScript("OnClick", function(self) if self.id and FT.SellIt then FT.SellIt(self.id) end end)
        r:SetScript("OnEnter", function(self) if self.id then UI.TipItem(self, self.id) end end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        f.buys.rows[i] = r
    end
    f.buys.empty = UI.Text(f.buys, 11, "dim")
    f.buys.empty:SetPoint("LEFT", 14, 0)
    f.buys.empty:SetPoint("RIGHT", -14, 0)
    UI.WordWrap(f.buys.empty, true)
    f.buys.empty:SetText(L["Buys you make on Wolf's BUY calls show here, with what each did since and what to do now."])
    -- the sections
    f.tiles = K.Tiles(f)
    f.tiles.label:SetText(L["More ways to make gold"]:upper())
    f.tiles:SetPoint("BOTTOMLEFT", 0, 0)
    f.tiles:SetPoint("BOTTOMRIGHT", 0, 0)
    return f
end

local function DipWhy(x)
    local c = x.c
    return (c and c.plain) or string.format(L["%d%% under its usual"], math.floor((1 - x.now / x.usual) * 100 + 0.5))
end

function H.FillHome(f)
    local hero = f.hero
    local gold = GetMoney and GetMoney() or 0
    local share = FT.Fund and FT.Fund.BuyShare and FT.Fund.BuyShare() or 0.5
    f.head.right:SetText(L["your gold"] .. " " .. FT.C("text", FT.Money(gold, "gold")) .. "      " .. L["Wolf would put in"] .. " "
        .. FT.C("text", FT.Money(math.floor(gold * share / 10000) * 10000, "gold")))
    -- the dips Wolf backs: the strongest call first, then the most gold expected
    local acc = FT.Invest and FT.Invest.Scan and FT.Invest.Scan(function() if f:IsVisible() then H.FillHome(f) end end)
    local buys = {}
    for _, x in ipairs(acc and acc.buys or {}) do
        local m = H.BuyMath(x)
        if m and m.expected > 0 then x.m = m; buys[#buys + 1] = x end
    end
    table.sort(buys, function(a, b)
        local sa, sb = a.c and a.c.strong or false, b.c and b.c.strong or false
        if sa ~= sb then return sa end
        return a.m.expected > b.m.expected
    end)
    local x = buys[1]
    hero.x = x
    for _, w in ipairs({ hero.icon, hero.tag, hero.kind, hero.name, hero.figs, hero.why, hero.rec, hero.side, hero.exp, hero.expSub, hero.buy, hero.watch }) do w:SetShown(x ~= nil) end
    hero.empty:SetShown(x == nil)
    if not x then
        hero.empty:SetText(acc and L["No buy Wolf backs right now: nothing fell on its own while selling well. Dips, Events and Farm below have the rest; Wolf's alert bar tells you when one comes up."]
            or L["Reading the market..."])
    else
        local m, c = x.m, x.c
        hero.n = m.n
        hero.icon:SetItem(x.id)
        hero.tag:Set(c and c.strong and L["STRONG BUY"] or L["BUY"], "up")
        hero.kind:SetText(L["a clean dip"])
        UI.FitBits(hero.name, FT.Name(x.id) or FT.ItemText(x.id, 40))
        local dot = "      "
        hero.figs:SetText(FT.C("dim", L["now"] .. " ") .. Money(x.now) .. dot .. FT.C("dim", L["its usual"] .. " ") .. Money(x.usual)
            .. dot .. FT.C("dim", L["under usual"] .. " ") .. FT.C("up", math.floor((1 - x.now / x.usual) * 100 + 0.5) .. "%")
            .. dot .. FT.C("dim", L["sells a day"] .. " ") .. FT.Num(math.floor((x.perDay or 0) + 0.5)))
        hero.why:SetText(L["Why:"] .. " " .. DipWhy(x))
        local E = FT.Engine
        hero.rec:SetText(c and c.record and E and E.RecordText and E.RecordText(c.record) or L["No track record on your server yet: Wolf grades every call 3 days later."])
        hero.side:SetText(string.format(L["Buy %s (%s of your gold)"], FT.Num(m.n), FT.Money(math.floor(m.spend), "short")))
        hero.exp:SetText(string.format(L["expected +%s"], FT.Money(math.floor(m.expected), "gold")))
        hero.expSub:SetText(L["after the cut, if it acts like past calls"])
        hero.buy:SetLabel(FT.Shop and FT.Shop.Has and FT.Shop.Has(x.id) and L["On the Buy list"] or string.format(L["Buy %s at the auction house"], FT.Num(m.n)))
        hero.watch:SetLabel(FT.Market and FT.Market.IsWatched and FT.Market.IsWatched(x.id) and L["Watching"] or L["Watch it instead"])
    end
    -- also worth a look: another dip, an event pick to buy, a sell on what you hold
    local cards = {}
    local y = buys[2]
    if y then
        cards[#cards + 1] = { id = y.id, tag = L["BUY"], color = "up", kind = L["another clean dip"], line = DipWhy(y),
            gold = "+" .. FT.Money(math.floor(y.m.expected), "gold") }
    end
    local EP = FT.EventPicks
    if EP and EP.Picks then
        local ok, picks = pcall(EP.Picks)
        for _, p in ipairs(ok and picks or {}) do
            if p.tag == "BUY" then
                local short = EP.Text and select(1, EP.Text(p)) or ""
                cards[#cards + 1] = { id = p.id, tag = L["BUY BEFORE"], color = "accent", kind = EP.EventName and EP.EventName(p.ev) or "", line = short }
                break
            end
        end
    end
    local SA = FT.SellAlerts
    for _, a in pairs(SA and SA.Calls and SA.Calls() or {}) do
        if not a.buy and a.kind ~= "undercut" and #cards < 3 then
            cards[#cards + 1] = { id = a.id, tag = a.tag, color = "accent", kind = string.format(L["you hold %s"], FT.Num(a.held or 0)),
                line = a.line or "", gold = a.gold and ("+" .. FT.Money(math.floor(a.gold), "gold")) or a.right }
            break
        end
    end
    for i, c3 in ipairs(f.cards3) do
        local d = cards[i]
        c3:SetShown(d ~= nil)
        if d then
            c3.id = d.id
            c3.tag:SetText(d.tag)
            UI.SetTextColor(c3.tag, d.color)
            c3.kind:SetText(d.kind or "")
            UI.FitBits(c3.name, FT.Name(d.id) or FT.ItemText(d.id, 30))
            UI.FitBits(c3.line, d.line or "")
            c3.gold:SetText(d.gold or "")
        end
    end
    f.alsoLab:SetShown(#cards > 0)
    K.Spread(f.also, f.cards3, 12, 0, CARD_H)
    -- your buys on Wolf's calls
    local mine = SA and SA.WolfBuys and SA.WolfBuys() or {}
    for i, r in ipairs(f.buys.rows) do
        local b = mine[i]
        r.id = b and b.id or nil
        r:SetShown(b ~= nil)
        if b then
            UI.FitBits(r.name, (FT.Name(b.id) or FT.ItemText(b.id, 30)) .. FT.C("dim", " ×" .. FT.Num(b.qty) .. "  ·  "
                .. string.format(L["bought %s"], date("%a", b.t))))
            r.pct:SetText(b.pct and (FT.C(b.pct >= 0 and "up" or "down", FT.Pct(b.pct)) .. (b.why and FT.C("dim", " · " .. b.why) or "")) or "")
            r.status:SetText(b.status == "SELL NOW" and FT.C("accent", L["SELL NOW"]) or b.status == "SELL?" and FT.C("orange", L["SELL?"]) or FT.C("dim", L["KEEP"]))
        end
    end
    f.buys.empty:SetShown(#mine == 0)
    -- the sections
    local scan = acc
    local evs, npicks = 0, 0
    if EP and EP.Picks then
        local ok, allPicks, evCards = pcall(EP.Picks)
        if ok then
            npicks = #(allPicks or {})
            for _, c0 in ipairs(evCards or {}) do if c0.ev then evs = evs + 1 end end
        end
    end
    local best = FT.Crates and FT.Crates.Rows and FT.Crates.Rows() or {}
    local cheapest
    for _, r0 in ipairs(best) do if r0.perFavor and (not cheapest or r0.perFavor < cheapest) then cheapest = r0.perFavor end end
    f.tiles:Set({
        { "Events", string.format(npicks == 1 and L["%d coming up · %d pick"] or L["%d coming up · %d picks"], evs, npicks), function() Go("events") end },
        { "Dips", scan and string.format(L["%d clean dips today"], #(scan.buys or {})) or L["clean dips Wolf backs"], function() Go("dips") end },
        { "Levelers", L["what leveling burns"], function() Go("levelmats") end },
        { "Raiders", L["sell before raid night"], function() Go("raiders") end },
        { "Farm", L["where to farm now"], function() Go("spots") end },
        { "Crates", cheapest and string.format(L["best crate: %s a Favor"], FT.Money(math.floor(cheapest), "short")) or L["Waylaid Crates, cheapest Favor first"], function() Go("crates") end },
    })
end

function H.Build(parent, full)
    if not full then return H.BuildHome(parent) end
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints()
    f.full = full
    local state = { filter = "all" }
    f.state = state
    local top = 0 -- (Update 170: the Events page alone builds this way; the home is H.BuildHome)
    f.comingLab = K.Label(f, L["Coming up"])
    f.comingLab:SetPoint("TOPLEFT", 2, -top)
    f.coming = CreateFrame("Frame", nil, f)
    f.coming:SetPoint("TOPLEFT", 0, -(top + 16))
    f.coming:SetPoint("TOPRIGHT", 0, -(top + 16))
    f.coming:SetHeight(66)
    f.cards = {}
    for i = 1, 4 do
        f.cards[i] = K.Card(f.coming, function(self)
            if self.kind == "raid" then Go("raiders") return end
            state.event = state.event ~= self.key and self.key or nil
            state.picked = nil
            H.Fill(f)
        end)
    end
    UI.OnSize(f.coming, function() K.Spread(f.coming, f.cards, 10, 0, 66) end)
    local mainTop = top + 16 + 66 + 12
    f.main = CreateFrame("Frame", nil, f)
    f.main:SetPoint("TOPLEFT", 0, -mainTop)
    f.main:SetPoint("BOTTOMRIGHT", 0, 0)
    f.picks = BuildPicks(f, state)
    f.card = BuildCard(f)
    f.picks:SetParent(f.main)
    f.card:SetParent(f.main)
    UI.OnSize(f.main, function(self, w)
        local cw = math.max(300, math.min(380, math.floor(w * 0.36)))
        f.card:ClearAllPoints()
        f.card:SetPoint("TOPRIGHT", 0, 0)
        f.card:SetPoint("BOTTOMRIGHT", 0, 0)
        f.card:SetWidth(cw)
        f.picks:ClearAllPoints()
        f.picks:SetPoint("TOPLEFT", 0, 0)
        f.picks:SetPoint("BOTTOMRIGHT", -(cw + 12), 0)
    end)
    return f
end


function H.Fill(f)
    if f and f.home then return H.FillHome(f) end
    local E = FT.EventPicks
    if not (f and E) then return end
    local state = f.state
    local picks, cards = E.Picks()
    -- the cards
    for i, card in ipairs(f.cards) do
        local c = cards[i]
        card:SetShown(c ~= nil)
        if c then
            card.key, card.kind = c.key, c.kind
            card.t1:SetText(c.title)
            card.t2:SetText(c.sub)
            card.t3:SetText(c.foot or "")
            card:SetPicked(state.event == c.key)
        end
    end
    K.Spread(f.coming, f.cards, 10, 0, 66)
    -- the list: the filter and the event picked
    -- (153, K1) the two lanes, each under its line
    local rows, lane = {}, nil
    local LANES = { short = { "Short-term", "sell within about 1 to 7 days" }, hold = { "Hold 1-3 weeks", "buy now, sell as its event gets close" } }
    for _, p in ipairs(picks) do
        if (state.filter == "all" or p.tag == state.filter) and (not state.event or p.card == state.event) then
            if p.lane ~= lane then
                lane = p.lane
                local w = LANES[lane]
                rows[#rows + 1] = { divider = true, text = FT.C("accent", L[w[1]]:upper()) .. FT.C("dim", "   ·   " .. L[w[2]]) }
            end
            rows[#rows + 1] = p
        end
    end
    for _, chip in ipairs(f.picks.chips) do chip:SetOn(chip.key == state.filter) end
    local ev
    for _, c in ipairs(cards) do if c.key == state.event then ev = c end end
    f.picks.note:SetText(ev and string.format(L["%s only · click it again for all"], ev.title) or "")
    local none = ev and ev.none
    f.picks.list.empty:SetText(none == "bg" and L["No picks for battleground weeks: one runs every week, so there's no quiet week to buy in, and last month the potions moved with the raids, not the battlegrounds."]
        or none == "new" and L["No picks yet: Wolf picks only what an event moved the last time it ran, and it hasn't measured this one."]
        or none == "over" and L["Its rush is over: last time its items sold high around the day it opened and fell back after."]
        or #picks == 0 and L["No event on Forever's calendar in the next three weeks moved anything that sells the last time it ran. The picks come back with the next one."]
        or L["Nothing with this tag right now."])
    f.picks.list:SetItems(rows, true)
    local picked
    for _, p in ipairs(rows) do if not p.divider and p.id == state.picked then picked = p end end
    if not picked then
        for _, p in ipairs(rows) do if not p.divider then picked = p break end end
        state.picked = picked and picked.id
    end
    f.card:Show1(picked)
    f.picks.list:Refresh()
end
