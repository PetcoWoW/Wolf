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
function H.Build(parent, full)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints()
    f.full = full
    local state = { filter = "all" }
    f.state = state
    local top = 0
    if not full then
        f.head = K.Title(f, L["Wolf's picks"], L["Built around what's coming: buy before an event, sell into it. Wolf gives a window, not a date, and tells you when it's time."])
        f.head:SetPoint("TOPLEFT", 0, 0)
        f.head:SetPoint("TOPRIGHT", 0, 0)
        top = 52
    end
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
    f.main:SetPoint("BOTTOMRIGHT", 0, full and 0 or 86)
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
    if not full then
        f.tiles = K.Tiles(f)
        f.tiles:SetPoint("BOTTOMLEFT", 0, 0)
        f.tiles:SetPoint("BOTTOMRIGHT", 0, 0)
    end
    return f
end


function H.Fill(f)
    local E = FT.EventPicks
    if not (f and E) then return end
    local state = f.state
    local picks, cards = E.Picks()
    -- the title's figures: your gold, and what you hold is worth
    if f.head then
        local _, worth = FT.Invest and FT.Invest.Holdings and FT.Invest.Holdings()
        local gold = GetMoney and GetMoney() or 0
        f.head.right:SetText(L["Your gold"] .. " " .. FT.C("text", FT.Money(gold, "gold"))
            .. "      " .. L["In what you hold"] .. " " .. FT.C("text", Gold(worth)))
    end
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
    -- the tiles
    if f.tiles then
        local scan = FT.Invest and FT.Invest.Scan and FT.Invest.Scan()
        local held, worth = 0, 0
        local hrows, hw = FT.Invest and FT.Invest.Holdings and FT.Invest.Holdings()
        held, worth = #(hrows or {}), hw or 0
        local evs = 0
        for _, c in ipairs(cards) do if c.ev then evs = evs + 1 end end
        f.tiles:Set({
            { "Events", string.format(#picks == 1 and L["%d coming up · %d pick"] or L["%d coming up · %d picks"], evs, #picks), function() Go("events") end },
            { "Dips", scan and string.format(L["%d clean dips today"], #(scan.buys or {})) or L["clean dips Wolf backs"], function() Go("dips") end },
            { "Levelers", L["what leveling burns, steady sellers"], function() Go("levelmats") end },
            { "Raiders", L["raid consumables · sell before raid night"], function() Go("raiders") end },
            { "Yours", held > 0 and string.format(L["%d items · %s"], held, Gold(worth)) or L["what you hold, with Wolf's call"], function() Go("yours") end },
            { "Farm", L["farms worth the time"], function() Go("spots") end },
        })
    end
end
