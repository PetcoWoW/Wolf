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
local HERO_H, CARD_H = 144, 72

-- (Update 187: one buy's numbers are FT.Invest.BuyMath's, Extra\Logic24.lua: one list, one maths everywhere)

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

local function CraftSay(x)
    return string.format(L["Make %s: %s each to make, %s at the auction house"], FT.Num(x.m.n), Money(x.now), Money(x.m.sell))
end
local function DipWhy(x)
    local c = x.c
    return (c and c.plain) or string.format(L["%d%% under its usual"], math.floor((1 - x.now / x.usual) * 100 + 0.5))
end

-- (Update 172, Jay's signed Invest A) the page: the best buy, also worth a look, then every buy Wolf backs right now
-- (the long list Jay asked for: "way more items that they can buy"), best first by the gold it should make. Your buys
-- on Wolf's calls and the More ways tiles went: the section bar above is the way to the rest
local LIST_ROW = 26
-- the list's columns, right to left from the Buy button: { key, header, width, justify }
local COLS = { { "buy", "", 52 }, { "rec", "Made gold", 76 }, { "gain", "Should make", 78 }, { "per", "Sells/day", 56 },
    { "under", "Under", 44 }, { "sell", "Sell at", 72 }, { "now", "Cost", 72 }, { "call", "Call", 108, "LEFT" } }
local COL_GAP = 10
local function PlaceCols(row, cells, header)
    local right = -10
    for _, c in ipairs(COLS) do
        local t = cells[c[1]]
        if t then
            t:ClearAllPoints()
            t:SetPoint("RIGHT", row, "RIGHT", right, 0)
            t:SetWidth(c[3])
            if t.SetJustifyH then t:SetJustifyH(c[4] or "RIGHT") end
            if t.SetWordWrap then t:SetWordWrap(false) end
        end
        right = right - c[3] - COL_GAP
    end
    return right -- (where Item ends)
end

-- (Update 187) the crafts are worked out in the background: the page fills in when they are
local homePage
FT.On("FT_CRAFTS_READY", function() if homePage and homePage:IsVisible() then H.FillHome(homePage) end end)

function H.BuildHome(parent)
    local f = CreateFrame("Frame", nil, parent)
    homePage = f
    f:SetAllPoints()
    f.home = true
    -- your gold and Wolf's share, on the section bar's line (right of it)
    f.gold = UI.Text(f, 13, "dim", "RIGHT")
    f.gold:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -4, 10)
    -- the best buy
    local hero = CreateFrame("Frame", nil, f)
    hero:SetPoint("TOPLEFT", 0, 0)
    hero:SetPoint("TOPRIGHT", 0, 0)
    hero:SetHeight(HERO_H)
    hero.bg = UI.RoundTex(hero, "BACKGROUND", "bg2", 1)
    hero.bg:SetAllPoints()
    UI.Border(hero, "accent", 0.9)
    hero.icon = UI.Icon(hero, 64)
    hero.icon:SetPoint("TOPLEFT", 18, -16)
    hero.tag = K.Tag(hero, 84, 20)
    hero.tag:SetPoint("TOPLEFT", hero.icon, "TOPRIGHT", 20, 0)
    hero.kind = UI.Text(hero, 12, "dim")
    hero.kind:SetPoint("LEFT", hero.tag, "RIGHT", 10, 0)
    hero.name = UI.Text(hero, 24, "text")
    hero.name:SetPoint("TOPLEFT", hero.tag, "BOTTOMLEFT", 0, -8)
    hero.figs = UI.Text(hero, 13, "text")
    hero.figs:SetPoint("TOPLEFT", hero.name, "BOTTOMLEFT", 0, -8)
    hero.rec = UI.Text(hero, 12, "dim")
    hero.rec:SetPoint("TOPLEFT", hero.figs, "BOTTOMLEFT", 0, -7)
    for _, t in ipairs({ hero.name, hero.figs, hero.rec, hero.kind }) do
        t:SetPoint("RIGHT", hero, "RIGHT", -250, 0)
        if t.SetWordWrap then t:SetWordWrap(false) end
    end
    -- right: how many, the gold if it does what dips do, Buy and Watch
    hero.side = UI.Text(hero, 12, "dim")
    hero.side:SetPoint("TOPLEFT", hero, "TOPRIGHT", -228, -16)
    hero.side:SetPoint("RIGHT", -18, 0)
    UI.WordWrap(hero.side, true)
    if hero.side.SetMaxLines then hero.side:SetMaxLines(2) end
    hero.buy = UI.Button(hero, L["Buy"], 210, 30, "primary", function(self)
        local x = hero.x
        if x and x.craft then FT.OpenRecipe(x.craft.key) return end
        if not (x and FT.Shop and FT.Shop.Add) then return end
        if FT.Shop.Add(x.id, hero.n or 1, x.m.plan and x.m.plan.max or x.now and math.floor(x.now * 1.05) or nil, true) then
            self:SetLabel(L["On the Buy list"])
            if FT.ahOpen and FT.SnipePanel and FT.SnipePanel.SetView then FT.SnipePanel.SetView("shop") end
        end
    end)
    hero.buy:SetPoint("TOPRIGHT", -18, -54)
    hero.buy:SetTip(L["Buy"], L["Goes on the auction house tab's Buy list, first, with how many and the most to pay: one click there buys it."])
    hero.watch = UI.Button(hero, L["Watch it instead"], 210, 22, "default", function(self)
        local x = hero.x
        if x and FT.Market and FT.Market.Watch then FT.Market.Watch(x.id); self:SetLabel(L["Watching"]) end
    end)
    hero.watch:SetPoint("TOPRIGHT", hero.buy, "BOTTOMRIGHT", 0, -8)
    hero.empty = UI.Text(hero, 13, "dim")
    hero.empty:SetPoint("LEFT", 18, 0)
    hero.empty:SetPoint("RIGHT", -18, 0)
    UI.WordWrap(hero.empty, true)
    f.hero = hero
    -- also worth a look
    f.alsoLab = K.Label(f, L["Also worth a look"])
    f.alsoLab:SetPoint("TOPLEFT", 2, -(HERO_H + 12))
    f.also = CreateFrame("Frame", nil, f)
    f.also:SetPoint("TOPLEFT", 0, -(HERO_H + 28))
    f.also:SetPoint("TOPRIGHT", 0, -(HERO_H + 28))
    f.also:SetHeight(CARD_H)
    f.cards3 = {}
    for i = 1, 3 do f.cards3[i] = Card3(f.also) end
    UI.OnSize(f.also, function()
        local w = ((f.also:GetWidth() or 0) - 24) / 3
        for i, c3 in ipairs(f.cards3) do
            c3:ClearAllPoints()
            c3:SetPoint("TOPLEFT", f.also, "TOPLEFT", (i - 1) * (w + 12), 0)
            c3:SetSize(math.max(10, w), CARD_H)
        end
    end)
    -- every buy Wolf backs right now
    local top = HERO_H + 28 + CARD_H + 12
    f.listLab = K.Label(f, L["Wolf's picks"])
    f.listLab:SetPoint("TOPLEFT", 2, -top)
    f.listHint = UI.Text(f, 11, "dim")
    f.listHint:SetPoint("LEFT", f.listLab, "RIGHT", 12, 0)
    f.listHint:SetText("")
    -- (Update 188) all · Wolf's picks · close · cheap · what you can afford
    f.show = "all"
    f.showBtns = {}
    local prev
    for i = 5, 1, -1 do
        local key = ({ "all", "picks", "close", "cheap", "afford" })[i]
        local b = CreateFrame("Button", nil, f)
        b.text = UI.Text(b, 11, "dim")
        b.text:SetPoint("CENTER")
        b.text:SetText(L[({ "all", "Wolf's picks", "close", "cheap", "what you can afford" })[i]])
        b:SetSize(math.ceil(b.text:GetStringWidth() or 40) + 4, 16)
        if prev then b:SetPoint("RIGHT", prev, "LEFT", -12, 0) else b:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -(top - 1)) end
        b.key = key
        b:SetScript("OnClick", function(self) f.show = self.key; H.FillHome(f) end)
        f.showBtns[key] = b
        prev = b
    end
    f.showLab = UI.Text(f, 11, "dim", "RIGHT")
    f.showLab:SetPoint("RIGHT", prev, "LEFT", -6, 0)
    f.showLab:SetText(L["Show:"])
    f.listBox = UI.Panel(f, "bg1", "line")
    f.listBox:SetPoint("TOPLEFT", 0, -(top + 18))
    f.listBox:SetPoint("BOTTOMRIGHT", 0, 0)
    -- its column heads
    local headRow = CreateFrame("Frame", nil, f.listBox)
    headRow:SetPoint("TOPLEFT", 0, 0)
    headRow:SetPoint("TOPRIGHT", 0, 0)
    headRow:SetHeight(24)
    headRow.line = UI.HLine(headRow, "line", 1)
    headRow.line:SetPoint("BOTTOMLEFT", 0, 0)
    headRow.line:SetPoint("BOTTOMRIGHT", 0, 0)
    local heads = {}
    for _, c in ipairs(COLS) do heads[c[1]] = UI.Text(headRow, 11, "dim"); heads[c[1]]:SetText(L[c[2]] ~= nil and c[2] ~= "" and L[c[2]] or c[2]) end
    PlaceCols(headRow, heads)
    headRow.item = UI.Text(headRow, 11, "dim")
    headRow.item:SetPoint("LEFT", 42, 0)
    headRow.item:SetText(L["Item"])
    f.list = UI.List(f.listBox, {
        rowHeight = LIST_ROW,
        setup = function(row)
            row.icon = UI.Icon(row, 22)
            row.icon:SetPoint("LEFT", 10, 0)
            row.cells = {}
            for _, c in ipairs(COLS) do
                if c[1] ~= "buy" then row.cells[c[1]] = UI.Text(row, c[1] == "call" and 10 or (c[1] == "rec" and 11 or 13), "text") end
            end
            row.cells.buy = UI.Button(row, L["Buy"], 44, 18, "primary", function(self)
                local x = self.x
                if x and x.craft then FT.OpenRecipe(x.craft.key) return end
                if not (x and FT.Shop and FT.Shop.Add) then return end
                if FT.Shop.Add(x.id, x.m and x.m.n or x.own and (FT.Calls.Amount(x.id, x.now, x.perDay)) or 1, x.m and x.m.plan and x.m.plan.max or x.now and math.floor(x.now * 1.05) or nil, true) then self:SetLabel(L["On list"]) end
            end)
            local itemEnd = PlaceCols(row, row.cells)
            row.cells.buy:SetWidth(44)
            row.name = UI.Text(row, 13, "text")
            row.name:SetPoint("LEFT", row.icon, "RIGHT", 10, 0)
            row.name:SetPoint("RIGHT", row, "RIGHT", itemEnd, 0)
            if row.name.SetWordWrap then row.name:SetWordWrap(false) end
            row.bg2 = UI.Tex(row, "BACKGROUND", "bg2", 0.5)
            row.bg2:SetAllPoints()
        end,
        update = function(row, x, idx)
            local c, m = x.c, x.m
            row.icon:SetItem(x.id)
            UI.FitBits(row.name, FT.Name(x.id) or FT.ItemText(x.id, 30))
            row.cells.buy.x = x
            row.bg2:SetShown(idx % 2 == 0)
            row.cells.per:SetText(FT.C("dim", FT.Num(math.floor((x.perDay or 0) + 0.5))))
            row.cells.now:SetText(Money(x.now))
            if x.own then
                -- (Update 188) not a pick: no gold promised; how many like it made gold, and never green
                local I, color = FT.Invest, FT.Invest.TAG_COLOR[x.tag] or "dim"
                row.cells.call:SetText(FT.C(color, L[x.tag]) .. " " .. FT.C("dim", L[I.OWN_SAY[x.own]]))
                row.cells.gain:SetText(FT.C("dim", "-"))
                row.cells.sell:SetText(FT.C("dim", Money(x.usual)))
                row.cells.under:SetText(FT.C(color, math.floor(-x.dev * 100 + 0.5) .. "%"))
                row.cells.rec:SetText(FT.C("dim", string.format(L["%d of %d"], I.OWN[x.own].made, 100)))
                row.cells.buy:SetLabel(FT.Shop and FT.Shop.Has and FT.Shop.Has(x.id) and L["On list"] or L["Buy"])
                return
            end
            row.cells.gain:SetText(FT.C("up", "+" .. FT.Money(math.floor(m.expected), m.expected >= 100000 and "gold" or "short")))
            if x.craft then
                local rec = FT.Calls.Record("craft")
                row.cells.call:SetText(FT.C("up", L["CRAFT"]) .. " " .. FT.C("dim", x.who))
                row.cells.sell:SetText(FT.C("dim", Money(m.sell)))
                row.cells.under:SetText(FT.C("dim", "-"))
                row.cells.rec:SetText(FT.C("dim", rec and string.format(L["%d of %d"], rec.made, rec.n) or "-"))
                row.cells.buy:SetLabel(L["Craft"])
                return
            end
            local strong = c and c.strong
            row.cells.call:SetText(FT.C("up", strong and L["STRONG BUY"] or L["BUY"]) .. " " .. FT.C("dim", c and c.tag == "snipe" and L["cheap listing"] or x.now <= x.usual * 0.95 and L["clean dip"] or L["good price"]))
            row.cells.sell:SetText(FT.C("dim", Money(m.plan and m.plan.sell or x.usual))) -- (Update 187) what to sell it at, not its usual
            row.cells.under:SetText(x.now < x.usual * 0.995 and FT.C("up", math.floor((1 - x.now / x.usual) * 100 + 0.5) .. "%") or FT.C("dim", "-"))
            row.cells.rec:SetText(FT.C("dim", c and c.record and string.format(L["%d of %d"], c.record.right, c.record.n) or "-"))
            row.cells.buy:SetLabel(FT.Shop and FT.Shop.Has and FT.Shop.Has(x.id) and L["On list"] or L["Buy"])
        end,
        onClick = function(x) if UI.ItemClick(x.id) then return end FT.PeekItem(x.id) end,
        onEnter = function(row, x)
            UI.TipItem(row, x.id)
            local E = FT.Engine
            GameTooltip:AddLine(" ")
            if x.own then
                local I = FT.Invest
                GameTooltip:AddLine((I.OwnWhy(x):gsub("^%l", string.upper)) .. ".", 0.85, 0.87, 0.9, true)
                GameTooltip:AddLine(I.OwnRecord(x.own), 0.6, 0.64, 0.7, true)
                GameTooltip:Show()
                return
            end
            if x.craft then
                GameTooltip:AddLine(CraftSay(x) .. ". " .. string.format(L["+%s after the cut and the listing fee, for all %s."], FT.Money(math.floor(x.m.expected), "short"), FT.Num(x.m.n)), 0.25, 0.81, 0.43, true)
                local qty = x.craft.outputQty or 1
                GameTooltip:AddLine(string.format(L["Only while the materials for one cost %s or less."], Money(math.floor(x.k.top / qty))), 1, 0.82, 0, true)
                local rec, own = FT.Calls.RecordText("craft"), FT.Calls.YoursText("craft")
                if rec then GameTooltip:AddLine(rec, 0.6, 0.64, 0.7, true) end
                if own then GameTooltip:AddLine(own, 0.6, 0.64, 0.7, true) end
                GameTooltip:Show()
                return
            end
            GameTooltip:AddLine(DipWhy(x), 0.85, 0.87, 0.9, true)
            if x.c and x.c.record and E and E.RecordText then GameTooltip:AddLine(E.RecordText(x.c.record), 0.6, 0.64, 0.7, true) end
            local own = FT.Calls and FT.Calls.YoursText("buy")
            if own then GameTooltip:AddLine(own, 0.6, 0.64, 0.7, true) end
            GameTooltip:AddLine(string.format(L["Buy %s (%s): if it does what calls like it did, +%s after the cut"], FT.Num(x.m.n),
                FT.Money(math.floor(x.m.spend), "short"), FT.Money(math.floor(x.m.expected), "short")), 0.25, 0.81, 0.43, true)
            if x.m.plan then
                GameTooltip:AddLine(" ")
                for _, l in ipairs(FT.Calls.PlanLines(x.m.plan)) do GameTooltip:AddLine(l, 1, 0.82, 0, true) end
            end
            GameTooltip:Show()
        end,
    })
    f.list:SetPoint("TOPLEFT", 0, -24)
    f.list:SetPoint("BOTTOMRIGHT", 0, 2)
    f.list:SetEmptyText(L["No other buy worth it right now. New prices come in every hour."])
    return f
end


-- (Update 187, Jay: the best call by your gold and your professions) the crafts your characters can make now, as rows beside the
-- buys: one list, the most gold first
local function CraftRows(fn)
    local CL = FT.Calls
    if not (CL and CL.On()) then return {} end
    local out = {}
    for i, x in ipairs(CL.Crafts(fn) or {}) do
        if i > 12 then break end
        local r, k = x.c.recipe, x.k
        local qty = r.outputQty or 1
        out[#out + 1] = { id = x.id, craft = r, k = k, now = k.cost / qty, usual = k.sell, perDay = x.c.perDay, who = FT.Craft.KnownByText(r) or "",
            m = { n = k.n * qty, spend = k.cost * k.n, expected = k.expected, sell = k.sell } }
    end
    return out
end

function H.FillHome(f)
    local hero = f.hero
    local gold = GetMoney and GetMoney() or 0
    local share = FT.Fund and FT.Fund.BuyShare and FT.Fund.BuyShare() or 0.5
    f.gold:SetText(L["your gold"] .. " " .. FT.C("text", FT.Money(gold, "gold")) .. "    " .. L["Wolf would put in"] .. " "
        .. FT.C("text", FT.Money(math.floor(gold * share / 10000) * 10000, "gold")))
    -- the buys Wolf backs, best first (Update 187: FT.Invest.Buys)
    local buys, scan = nil, nil
    if FT.Invest and FT.Invest.Buys then buys, scan = FT.Invest.Buys(function() if f:IsVisible() then H.FillHome(f) end end) end
    local acc = buys
    local theirs = scan and scan.own or {}
    local crafts = CraftRows(function() if f:IsVisible() then H.FillHome(f) end end)
    if #crafts > 0 and acc then
        local both = {}
        for _, b in ipairs(buys) do both[#both + 1] = b end
        for _, b in ipairs(crafts) do both[#both + 1] = b end
        table.sort(both, function(a, b) if a.m.expected ~= b.m.expected then return a.m.expected > b.m.expected end return a.id < b.id end)
        buys = both
    end
    buys = buys or {}
    local x = buys[1]
    hero.x = x
    for _, w in ipairs({ hero.icon, hero.tag, hero.kind, hero.name, hero.figs, hero.rec, hero.side, hero.buy, hero.watch }) do w:SetShown(x ~= nil) end
    hero.empty:SetShown(x == nil)
    if not x then
        hero.empty:SetText(acc and L["No call worth it right now: nothing is cheap enough to pay for the fees and still make gold. Prices come in every hour, and Wolf's alert bar tells you when one comes up."] .. ((FT.Calls and FT.Calls.On() and FT.Craft.AnyKnown and not FT.Craft.AnyKnown()) and " " .. L["Open your profession window once and the crafts that pay show here too."] or "")
            .. ((FT.Calls and FT.Calls.On() and (GetMoney and GetMoney() or 0) < 100000) and "\n\n" .. string.format(L["With little gold, farming is the surest start: Farm (above) has what pays at level %d."], UnitLevel and UnitLevel("player") or 1) or "")
            or L["Reading the market..."])
    elseif x.craft then
        local m, CL = x.m, FT.Calls
        hero.n = m.n
        hero.icon:SetItem(x.id)
        hero.tag:Set(L["CRAFT"], "up")
        hero.kind:SetText(L["Wolf's best call right now"] .. "  ·  " .. (x.who ~= "" and string.format(L["%s knows it"], x.who) or L["you know it"]))
        UI.FitBits(hero.name, FT.Name(x.id) or FT.ItemText(x.id, 40))
        local dot = "      "
        hero.figs:SetText(FT.C("dim", L["to make"] .. " ") .. Money(x.now) .. dot .. FT.C("dim", L["sells for"] .. " ") .. Money(m.sell)
            .. dot .. FT.C("dim", L["sells a day"] .. " ") .. FT.Num(math.floor((x.perDay or 0) + 0.5)))
        hero.rec:SetText(CL.RecordText("craft") or L["No track record on your server yet: Wolf grades every call 3 days later."])
        hero.side:SetText(string.format(L["Make %s (%s of materials), sell at %s"], FT.Num(m.n), FT.Money(math.floor(m.spend), "short"), Money(m.sell))
            .. "  ·  " .. FT.C("up", "+" .. FT.Money(math.floor(m.expected), "short")))
        hero.buy:SetLabel(L["Open the recipe"])
        hero.watch:SetLabel(FT.Market and FT.Market.IsWatched and FT.Market.IsWatched(x.id) and L["Watching"] or L["Watch it instead"])
    else
        local m, c = x.m, x.c
        hero.n = m.n
        hero.icon:SetItem(x.id)
        hero.tag:Set(c and c.strong and L["STRONG BUY"] or L["BUY"], "up")
        hero.kind:SetText(L["Wolf's best call right now"] .. "  ·  " .. (c and c.tag == "snipe" and L["a cheap listing"] or x.now <= x.usual * 0.95 and L["a clean dip"] or L["a good price"]))
        UI.FitBits(hero.name, FT.Name(x.id) or FT.ItemText(x.id, 40))
        local dot = "      "
        hero.figs:SetText(FT.C("dim", L["now"] .. " ") .. Money(x.now) .. dot .. FT.C("dim", L["usual"] .. " ") .. Money(x.usual)
            .. dot .. FT.C("dim", (x.now <= x.usual and L["under"] or L["over"]) .. " ") .. FT.C("up", math.floor(math.abs(1 - x.now / x.usual) * 100 + 0.5) .. "%")
            .. dot .. FT.C("dim", L["sells a day"] .. " ") .. FT.Num(math.floor((x.perDay or 0) + 0.5)))
        local E, CL = FT.Engine, FT.Calls
        hero.rec:SetText(c and c.record and E and E.RecordText and E.RecordText(c.record) or L["No track record on your server yet: Wolf grades every call 3 days later."])
        -- (Update 187) the whole plan: how many, what to sell at, the last day
        hero.side:SetText(m.plan and (CL.PlanShort(m.plan, true) .. "  ·  " .. FT.C("up", "+" .. FT.Money(math.floor(m.expected), "short"))) or string.format(L["Buy %s (%s) · if it does what buys like it did:"], FT.Num(m.n), FT.Money(math.floor(m.spend), "short"))
            .. " " .. FT.C("up", "+" .. FT.Money(math.floor(m.expected), "short")))
        hero.buy:SetLabel(FT.Shop and FT.Shop.Has and FT.Shop.Has(x.id) and L["On the Buy list"] or string.format(L["Buy %s"], FT.Num(m.n)))
        hero.watch:SetLabel(FT.Market and FT.Market.IsWatched and FT.Market.IsWatched(x.id) and L["Watching"] or L["Watch it instead"])
    end
    -- also worth a look: another dip, an event pick to buy, a sell on what you hold
    local cards = {}
    local y = buys[2]
    if y then
        cards[#cards + 1] = y.craft and { id = y.id, tag = L["CRAFT"], color = "up", kind = y.who, line = CraftSay(y), gold = "+" .. FT.Money(math.floor(y.m.expected), "short") }
            or { id = y.id, tag = L["BUY"], color = "up", kind = y.c and y.c.tag == "snipe" and L["a cheap listing"] or L["a clean dip"], line = DipWhy(y),
            gold = "+" .. FT.Money(math.floor(y.m.expected), "short") }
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
    -- (the picture's three equal cards: one or two keep their third of the row)
    local w = ((f.also:GetWidth() or 0) - 24) / 3
    for i, c3 in ipairs(f.cards3) do
        c3:ClearAllPoints()
        c3:SetPoint("TOPLEFT", f.also, "TOPLEFT", (i - 1) * (w + 12), 0)
        c3:SetSize(math.max(10, w), CARD_H)
    end
    -- every buy Wolf backs right now (but the one above): all, the strong ones, or what your gold buys one of
    local list = {}
    for i, b in ipairs(buys) do
        local ok = i > 1
        if f.show == "close" or f.show == "cheap" then ok = false end
        if ok and f.show == "afford" then ok = b.now and b.now <= gold end
        if ok then list[#list + 1] = b end
    end
    -- (Update 188, Jay: "it just looks like it's completely dead ... there should also be other options for them to invest
    -- into") and what Wolf doesn't back, for who picks their own: what just missed, then what's cheap. Not what's still falling
    -- (that's on Dips)
    local own, first = 0, true
    for _, b in ipairs(theirs) do
        if b.own ~= "DOWN" then
            own = own + 1
            local ok = f.show == "all" or f.show == "afford" and b.now <= gold or f.show == "close" and b.own == "CLOSE" or f.show == "cheap" and b.own ~= "CLOSE"
            if ok then
                if first and #list > 0 then list[#list + 1] = { divider = true, text = L["Not Wolf's picks: your call"] } end
                first = false
                list[#list + 1] = b
            end
        end
    end
    f.listLab:SetText((L["Wolf's picks"] .. "  ·  " .. FT.Num(#buys) .. (own > 0 and ("      " .. L["Your call"] .. "  ·  " .. FT.Num(own)) or "")):upper())
    for key, b in pairs(f.showBtns) do UI.SetTextColor(b.text, f.show == key and "accent" or "dim") end
    f.list:SetItems(list, true)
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
