-- Wolf: Invest's pages (Update 135, built to Jay's signed pictures; this file was a spare). Invest took Make gold's
-- place on the tab row: Dips · Levelers · Raiders · Yours · Farm (Farm is the Farm page, as before).
--   Dips: when hundreds of items fall at once, a banner says it's the market moving; the clean dips Wolf backs (fell
--     on their own, sell over 100 a day, the cheapest listing agrees), each with + Buy list; the groups the news holds
--     back; the early signs (listings thinning at a steady price).
--   Levelers (R1, split view): a tight list with tag dots on the left; Wolf's picks on the right until a row is
--     clicked, then that item's card ("‹ back to the picks"). While the picks show, the buys aren't repeated on the left.
--   Raiders: the raid consumables with Wolf's call; when raiders buy (by weekday); what you hold in it.
--   Yours: what your items are worth, each with the market's call and Sell ›; your watchlist.
-- The numbers are FT.Invest's (Extra\Logic24.lua). (Update 187, Jay: every buy with its sell) each buy has its plan.
local _, FT = ...
local UI = FT.UI
local L = FT.L
local I = FT.Invest
local T = FT.Tabs and FT.Tabs.signals
if not (T and I) then return end

local PAD = 18
local function Pct(v)
    if not v then return "" end
    -- (Update 135) rounded half away from zero: −18.2% is −18% (it read −19% before)
    local p = math.floor(math.abs(v) * 100 + 0.5) * (v < 0 and -1 or 1)
    if p == 0 then return "±0%" end
    return (p > 0 and "+" or "-") .. math.abs(p) .. "%"
end
local function PctColor(v) return (v or 0) <= -0.005 and "down" or ((v or 0) >= 0.005 and "up" or "dim") end
local function Money(c) return c and FT.Money(math.floor(c + 0.5), "short") or "" end

-- a tag: its word on a soft square of its colour
local function Chip(parent, w, h)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(w or 64, h or 18)
    f.bg = UI.RoundTex(f, "BACKGROUND", "muted", 0.2)
    f.bg:SetAllPoints()
    f.text = UI.Text(f, 10, "muted", "CENTER")
    f.text:SetPoint("CENTER")
    function f:Set(word, color)
        color = color or I.TAG_COLOR[word] or "dim"
        self.text:SetText(L[word] or word)
        UI.SetTextColor(self.text, color)
        UI.SetTexColor(self.bg, color, 0.2)
    end
    return f
end

local function Label(parent, text, size)
    local t = UI.Text(parent, size or 11, "accent")
    t:SetText(text)
    return t
end

-- a panel with a title on the left and a quiet line on the right
local function Box(parent, title, note)
    local b = UI.Panel(parent, "bg1", "line")
    b.title = Label(b, title)
    b.title:SetPoint("TOPLEFT", PAD, -12)
    b.note = UI.Text(b, 11, "dim", "RIGHT")
    b.note:SetPoint("TOPRIGHT", -PAD, -12)
    b.note:SetText(note or "")
    b.rule = UI.HLine(b, "line", 0.8)
    b.rule:SetPoint("TOPLEFT", PAD, -30)
    b.rule:SetPoint("TOPRIGHT", -PAD, -30)
    return b
end

local function BuyListButton(parent, w, h)
    local b = UI.Button(parent, L["+ Buy list"], w or 92, h or 26, "default", function(self)
        local x = self.x
        if not x then return end
        if FT.Shop and FT.Shop.Add and FT.Shop.Add(x.id, x.plan and x.plan.n or 1, x.plan and x.plan.max or x.max and math.floor(x.max * 1.02) or nil, true) then
            self:SetLabel(L["On the Buy list"])
        end
    end)
    function b:For(id, max, plan)
        self.x = { id = id, max = max, plan = plan }
        self:SetLabel(FT.Shop and FT.Shop.Has and FT.Shop.Has(id) and L["On the Buy list"] or L["+ Buy list"])
    end
    return b
end

local view = CreateFrame("Frame", nil, T.page or UIParent)
local pages = {}
I.view = view

---------------------------------------------------------------------------
-- Dips
---------------------------------------------------------------------------
local function BuildDips(p)
    local f = CreateFrame("Frame", nil, p)
    f:SetAllPoints()
    -- the wide drop
    local wide = CreateFrame("Frame", nil, f)
    f.wide = wide
    wide:SetPoint("TOPLEFT", 0, 0)
    wide:SetPoint("TOPRIGHT", 0, 0)
    wide:SetHeight(56)
    UI.Fill(wide, "down", 0.08)
    UI.Border(wide, "down", 0.35)
    wide.tag = Chip(wide, 82)
    wide.tag:Set("WIDE DROP", "down")
    wide.tag:SetPoint("TOPLEFT", 16, -12)
    wide.text = UI.Text(wide, 13, "text")
    wide.text:SetPoint("TOPLEFT", wide.tag, "TOPRIGHT", 14, 2)
    wide.text:SetPoint("RIGHT", -16, 0)
    wide.text:SetJustifyV("TOP")
    if wide.text.SetWordWrap then wide.text:SetWordWrap(true) end
    if wide.text.SetMaxLines then wide.text:SetMaxLines(2) end

    local left = Box(f, L["BUYS WOLF BACKS"], L["best first"])
    f.left = left
    left.foot = UI.Text(left, 10, "dim")
    left.foot:SetPoint("BOTTOMLEFT", PAD, 12)
    left.foot:SetText(L["+ Buy list: on the auction house tab's Buy list, first, with the most to pay. Hover a buy for its whole plan."])
    left.list = UI.List(left, {
        rowHeight = UI.RowH(53),
        setup = function(row)
            row.tag = Chip(row, 62)
            row.tag:SetPoint("LEFT", 0, 0)
            row.icon = UI.Icon(row, 30)
            row.icon:SetPoint("LEFT", row.tag, "RIGHT", 12, 0)
            row.buy = BuyListButton(row)
            row.buy:SetPoint("RIGHT", 0, 0)
            row.perDay = UI.Text(row, 12, "text", "RIGHT")
            row.perDay:SetPoint("TOPRIGHT", row.buy, "TOPLEFT", -12, -1)
            row.perDayWord = UI.Text(row, 10, "dim", "RIGHT")
            row.perDayWord:SetPoint("TOPRIGHT", row.perDay, "BOTTOMRIGHT", 0, -2)
            row.perDayWord:SetText(L["sell a day"])
            row.price = UI.Text(row, 13, "up", "RIGHT")
            row.price:SetPoint("TOPRIGHT", row.buy, "TOPLEFT", -100, -1)
            row.normal = UI.Text(row, 10, "dim", "RIGHT")
            row.normal:SetPoint("TOPRIGHT", row.price, "BOTTOMRIGHT", 0, -2)
            row.name = UI.Text(row, 13, "text")
            row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 12, 1)
            row.name:SetPoint("RIGHT", row.price, "LEFT", -10, 0)
            row.why = UI.Text(row, 11, "dim")
            row.why:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -3)
            row.why:SetPoint("RIGHT", row.price, "LEFT", -10, 0)
            for _, t in ipairs({ row.name, row.why }) do if t.SetWordWrap then t:SetWordWrap(false) end end
            row.line = UI.HLine(row, "line", 0.6)
            row.line:SetPoint("TOPLEFT", 0, 0)
            row.line:SetPoint("TOPRIGHT", 0, 0)
            -- (Update 145, F2) a buy the newest read added: a thin gold edge and NEW after its name
            row.edge = row:CreateTexture(nil, "ARTWORK")
            row.edge:SetPoint("TOPLEFT", -8, -2)
            row.edge:SetPoint("BOTTOMLEFT", -8, 2)
            row.edge:SetWidth(3)
            UI.SetTexColor(row.edge, "accent", 1)
            row.new = Chip(row, 34, 14)
            row.new:Set("NEW", "accent")
        end,
        update = function(row, x)
            row.icon:SetItem(x.id)
            UI.FitBits(row.name, FT.Name(x.id) or FT.ItemText(x.id, 40))   -- (a long name ends in "..." at any text size)
            row.normal:SetText(L["normal"] .. " " .. Money(x.usual))
            row.perDay:SetText(FT.Num(math.floor((x.perDay or 0) + 0.5)))
            if x.over then
                -- (Update 145, F2) a buy the newest read ended: once, dimmed, then it goes
                row.tag:Set("OVER", "dim")
                local was = x.wasT and FT.Tabs.today and FT.Tabs.today.Clock and FT.Tabs.today.Clock(x.wasT)
                row.why:SetText(L["the dip is over: back at its usual price"] .. (was and FT.C("dim", "  ·  " .. string.format(L["was a buy at %s"], was)) or ""))
                row.price:SetText(FT.C("dim", Money(x.usual)))
                row.buy:Hide()
                row:SetAlpha(0.55)
            elseif x.own then
                -- (Update 188) not a pick: yours to judge, and why Wolf doesn't back it
                row.tag:Set(x.tag)
                row.why:SetText((I.OwnWhy(x):gsub("^%l", string.upper)))
                row.price:SetText(FT.C("text", Money(x.now)) .. "  " .. FT.C(I.TAG_COLOR[x.tag] or "dim", Pct(x.dev)))
                row.normal:SetText(L["sells for"] .. " " .. Money(x.usual))
                row.buy:Show()
                row.buy:For(x.id, math.floor(x.now * 1.05), { n = (FT.Calls.Amount(x.id, x.now, x.perDay)), max = math.floor(x.now * 1.05) })
                row:SetAlpha(1)
            else
                row.tag:Set("BUY")
                row.why:SetText(x.m and x.m.plan and FT.Calls.PlanShort(x.m.plan) or I.Why(x.c, "BUY"))
                row.price:SetText(Money(x.now) .. "  " .. FT.C("up", Pct(x.dev)))
                row.buy:Show()
                row.buy:For(x.id, x.now, x.m and x.m.plan)
                row:SetAlpha(1)
            end
            local new = not x.over and I.FreshNew and I.FreshNew(x.id)
            row.edge:SetShown(new and true or false)
            row.new:SetShown(new and true or false)
            if new then
                row.new:ClearAllPoints()
                row.new:SetPoint("LEFT", row.name, "LEFT", math.min(row.name:GetStringWidth(), row.name:GetWidth()) + 8, 0)
            end
        end,
        onClick = function(x) if x and x.id then FT.PeekItem(x.id) end end,
        onEnter = function(row, x)
            if not (x and x.id) then return end
            UI.TipItem(row, x.id)
            if x.own then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine((I.OwnWhy(x):gsub("^%l", string.upper)) .. ".", 0.85, 0.87, 0.9, true)
                GameTooltip:AddLine(I.OwnRecord(x.own), 0.6, 0.64, 0.7, true)
                GameTooltip:Show()
            end
        end,
    })
    left.list:SetPoint("TOPLEFT", PAD, -32)
    left.list:SetPoint("BOTTOMRIGHT", -PAD, 30)

    local right = Box(f, L["HELD BACK"], L["moved by the news"])
    f.right = right
    right.rows = {}
    for i = 1, 6 do
        local r = CreateFrame("Button", nil, right)
        r:SetHeight(30)
        r.tag = Chip(r, 54)
        r.tag:SetPoint("LEFT", 0, 0)
        r.tag:Set("HELD")
        r.name = UI.Text(r, 13, "text")
        r.name:SetPoint("LEFT", r.tag, "RIGHT", 10, 0)
        r.count = UI.Text(r, 11, "dim", "RIGHT")
        r.count:SetPoint("RIGHT", 0, 0)
        r.line = UI.HLine(r, "line", 0.6)
        r.line:SetPoint("BOTTOMLEFT", 0, 0)
        r.line:SetPoint("BOTTOMRIGHT", 0, 0)
        r:SetScript("OnClick", function(self)
            if self.key and FT.Tabs.market and FT.Tabs.market.OpenGroup then FT.Show("market"); FT.Tabs.market.OpenGroup(self.key) end
        end)
        right.rows[i] = r
    end
    right.about = UI.Text(right, 11, "dim")
    if right.about.SetWordWrap then right.about:SetWordWrap(true) end
    right.none = UI.Text(right, 11, "dim")
    if right.none.SetWordWrap then right.none:SetWordWrap(true) end
    right.none:SetText(L["Nothing held back: no group the news touched is still falling."])
    right.signsTitle = Label(right, L["EARLY SIGNS"])
    right.signsNote = UI.Text(right, 11, "dim", "RIGHT")
    right.signsNote:SetText(L["not buys yet"])
    right.signsRule = UI.HLine(right, "line", 0.8)
    right.signs = {}
    for i = 1, 4 do
        local r = CreateFrame("Button", nil, right)
        r:SetHeight(29)
        r.tag = Chip(r, 54)
        r.tag:SetPoint("LEFT", 0, 0)
        r.tag:Set("SIGN")
        r.name = UI.Text(r, 13, "text")
        r.name:SetPoint("LEFT", r.tag, "RIGHT", 10, 0)
        if r.name.SetWordWrap then r.name:SetWordWrap(false) end
        r.what = UI.Text(r, 12, "text", "RIGHT")
        r.what:SetPoint("RIGHT", 0, 0)
        r.name:SetPoint("RIGHT", r.what, "LEFT", -8, 0)
        r.line = UI.HLine(r, "line", 0.6)
        r.line:SetPoint("BOTTOMLEFT", 0, 0)
        r.line:SetPoint("BOTTOMRIGHT", 0, 0)
        r:SetScript("OnClick", function(self) if self.id then FT.PeekItem(self.id) end end)
        r:SetScript("OnEnter", function(self) if self.id then UI.TipItem(self, self.id) end end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        right.signs[i] = r
    end
    right.signsAbout = UI.Text(right, 11, "dim")
    if right.signsAbout.SetWordWrap then right.signsAbout:SetWordWrap(true) end
    right.signsAbout:SetText(L["Listings thinning while the price holds: a mild up sign (27% rose 5%+, against 16%)."])

    function f:Lay()
        local w = self:GetWidth() or 900
        local top = self.wide:IsShown() and -(56 + 10) or 0
        local rw = math.floor(w * 0.30)
        self.left:ClearAllPoints()
        self.left:SetPoint("TOPLEFT", 0, top)
        self.left:SetPoint("BOTTOMRIGHT", -(rw + 16), 0)
        self.right:ClearAllPoints()
        self.right:SetPoint("TOPRIGHT", 0, top)
        self.right:SetPoint("BOTTOMRIGHT", 0, 0)
        self.right:SetWidth(rw)
    end
    UI.OnSize(f, function(self) self:Lay() end)
    return f
end

local function FillDips(f)
    local buys, acc = I.Buys(function() if f:IsVisible() then FillDips(f) end end)
    local held = I.Held()
    -- the wide drop: the story's own words where there is one
    local story = held[1] and held[1].story
    if acc and acc.wide then
        local after = story and (" " .. string.format(L["after %s's story \"%s\""], (FT.Intel and FT.Intel.Source(story.e.src) or {}).name or L["the news"],
            FT.Tabs.today and FT.Tabs.today.Headline and FT.Tabs.today.Headline(story.e) or (story.e.title or story.e.text or ""))) or ""
        f.wide.text:SetText(string.format(L["%s items are under their normal price at once%s. That's the market moving, not %s bargains: Wolf holds buys back in the groups the story touched until they settle, and backs only dips that happened on their own."],
            FT.Num(acc.dips), after, FT.Num(acc.dips)))
        if not held[1] then
            f.wide.text:SetText(string.format(L["%s items are under their normal price at once. That's the market moving, not %s bargains: Wolf backs only what still makes gold after the fees."],
                FT.Num(acc.dips), FT.Num(acc.dips)))
        end
        f.wide:Show()
    else
        f.wide:Hide()
    end
    f:Lay()
    local left = f.left
    if acc then
        left.title:SetText(L["BUYS WOLF BACKS"] .. FT.C("dim", "  ·  " .. #buys))
        left.list:SetEmptyText(L["No buy worth it right now: nothing is listed cheap while selling over 100 a day, or its kind hasn't been paying."])
        -- (Update 145, F2) the buys the newest read ended follow, once
        local ended = I.FreshEnded and I.FreshEnded() or {}
        local rows = buys
        if #ended > 0 then
            rows = {}
            for _, x in ipairs(buys) do rows[#rows + 1] = x end
            for _, x in ipairs(ended) do rows[#rows + 1] = x end
            if f:IsVisible() and I.FreshSeen then I.FreshSeen() end
        end
        -- (Update 188) and everything else that's cheap: yours to judge
        if #acc.own > 0 then
            local all = {}
            for _, x in ipairs(rows) do all[#all + 1] = x end
            if #rows > 0 then all[#all + 1] = { divider = true, text = L["Cheap too, but not Wolf's picks: your call"] } end
            for _, x in ipairs(acc.own) do all[#all + 1] = x end
            rows = all
        end
        left.note:SetText(#acc.own > 0 and string.format(L["%s more under their normal, your call"], FT.Num(#acc.own)) or L["best first"])
        left.list:SetItems(rows, true)
    else
        left.title:SetText(L["BUYS WOLF BACKS"])
        left.list:SetEmptyText(L["Reading the market..."])
        left.list:SetItems({})
    end
    -- held back, then the early signs, stacked down the right
    local right = f.right
    local y = -34
    for i, r in ipairs(right.rows) do
        local g = held[i]
        r.key = g and g.key or nil
        r:SetShown(g ~= nil)
        if g then
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", right, "TOPLEFT", PAD, y)
            r:SetPoint("RIGHT", right, "RIGHT", -PAD, 0)
            r.name:SetText(g.name or "")
            local n = acc and acc.heldCount[g.key]
            r.count:SetText((n and string.format(L["%s items under normal"], FT.Num(n)) or L["counting..."]) .. "  ›")
            y = y - 31
        end
    end
    right.none:SetShown(#held == 0)
    right.none:ClearAllPoints()
    right.none:SetPoint("TOPLEFT", right, "TOPLEFT", PAD, y - 4)
    right.none:SetPoint("RIGHT", right, "RIGHT", -PAD, 0)
    if #held == 0 then y = y - 22 end
    right.about:ClearAllPoints()
    right.about:SetPoint("TOPLEFT", right, "TOPLEFT", PAD, y - 8)
    right.about:SetPoint("RIGHT", right, "RIGHT", -PAD, 0)
    right.about:SetShown(#held > 0)
    if #held > 0 then
        local src = story and FT.Intel and FT.Intel.Source(story.e.src)
        right.about:SetText(string.format(L["The groups %s's story touched (Wolf reads which from the story)."], (src and src.name) or L["the news"]) .. "\n\n"
            .. L["A group comes off this list once its price stops falling for 6 hours: its items get calls again, at the new normal."])
        y = y - 8 - (right.about:GetStringHeight() or 60)
    end
    y = y - 18
    right.signsTitle:ClearAllPoints()
    right.signsTitle:SetPoint("TOPLEFT", right, "TOPLEFT", PAD, y)
    right.signsNote:ClearAllPoints()
    right.signsNote:SetPoint("TOPRIGHT", right, "TOPRIGHT", -PAD, y)
    right.signsRule:ClearAllPoints()
    right.signsRule:SetPoint("TOPLEFT", right, "TOPLEFT", PAD, y - 18)
    right.signsRule:SetPoint("TOPRIGHT", right, "TOPRIGHT", -PAD, y - 18)
    y = y - 20
    local signs = acc and acc.signs or {}
    for i, r in ipairs(right.signs) do
        local x = signs[i]
        r.id = x and x.id or nil
        r:SetShown(x ~= nil)
        if x then
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", right, "TOPLEFT", PAD, y)
            r:SetPoint("RIGHT", right, "RIGHT", -PAD, 0)
            r.name:SetText(FT.Name(x.id) or FT.ItemText(x.id, 30))
            r.what:SetText(L["listings"] .. " " .. Pct(x.l24 - 1))
            y = y - 30
        end
    end
    right.signsAbout:ClearAllPoints()
    right.signsAbout:SetPoint("TOPLEFT", right, "TOPLEFT", PAD, y - 8)
    right.signsAbout:SetPoint("RIGHT", right, "RIGHT", -PAD, 0)
    if #signs == 0 then right.signsAbout:SetText(acc and L["No listings thinning at a steady price right now."] or L["Reading the market..."])
    else right.signsAbout:SetText(L["Listings thinning while the price holds: a mild up sign (27% rose 5%+, against 16%)."]) end
end

---------------------------------------------------------------------------
-- Levelers (R1: split view)
---------------------------------------------------------------------------
local LV_PICKS = 5
local LV_ORDER = { BUY = 1, CLOSE = 2, CHEAP = 3, LOW = 4, HELD = 5, RISKY = 6, ["HOLD OFF"] = 7, FALLING = 7 }
local LV_LOW = 0.05 -- LOW: this far under its normal price, and not a buy Wolf backs (it was left out, and the page said "every material is at its normal price")
-- (Update 151) an item under its normal is information: blue (LOW). (Update 187) green is only what Wolf backs
local function LvColor(tag) return I.TAG_COLOR[tag] or "dim" end

-- the rows: what the leveling routes burn, each with the engine's tag; Normal ones aren't listed (the picture: what to
-- act on first). prof: one profession, "yours", or "all" / nil (every route)
local function LevelRows(prof)
    if prof == "all" then prof = nil end
    local B, E = FT.Brain, FT.Engine
    local out, rest = {}, {} -- (Update 188) rest: at or over their normal, the busiest first
    if not (B and B.Candidates and E and E.Call) then return out, rest end
    local mine = {}
    for name, lv in pairs(FT.Me and FT.Me.Profs and FT.Me.Profs() or {}) do if (lv or 0) > 0 then mine[FT.ProfKey(name)] = true end end
    local anyMine = next(mine) ~= nil
    for _, id in ipairs(B.Candidates()) do
        local profs = B.Profs(id)
        local raidDriven = false
        local imp = B.Importance and B.Importance(id, nil)
        for _, t in ipairs(imp and imp.tags or {}) do if t == "raid" or t == "tier" then raidDriven = true end end
        local fits = next(profs) ~= nil and not raidDriven
        if fits and prof == "yours" and anyMine then
            fits = false
            for p in pairs(profs) do if mine[p] then fits = true end end
        elseif fits and prof and prof ~= "yours" then
            fits = profs[prof] and true or false
        end
        if fits then
            local c = E.Call(id)
            local mk = c and c.market
            -- the price the call was made on (the trading price), so the row and its tag agree
            local now = (mk and (mk.vwap or mk.now)) or FT.Price(id)
            local normal = mk and mk.normal
            local tag = I.Tag(c)
            local own
            if tag == "NORMAL" and now and normal and normal > 0 then
                local t, o = I.Own(id, mk and mk.now or now, normal, mk and mk.vwap, c)
                if t then tag, own = t, o; now = mk and mk.now or now
                elseif now / normal - 1 <= -LV_LOW then tag = "LOW" end
            end
            if LV_ORDER[tag] and now and normal and normal > 0 and not FT.VendorSkip(id, now) then
                local names = {}
                for p in pairs(profs) do names[#names + 1] = L[p] or p end
                table.sort(names)
                local rate = FT.Sales and FT.Sales.Rate and FT.Sales.Rate(id)
                out[#out + 1] = { id = id, c = c, tag = tag, own = own, now = now, normal = normal, dev = now / normal - 1, profs = names,
                    perDay = (rate and rate.perDay) or (mk and mk.perDay) or 0 }
            elseif now and normal and normal > 0 and not FT.VendorSkip(id, now) then
                local rate = FT.Sales and FT.Sales.Rate and FT.Sales.Rate(id)
                local names = {}
                for p in pairs(profs) do names[#names + 1] = L[p] or p end
                table.sort(names)
                rest[#rest + 1] = { id = id, c = c, tag = now / normal - 1 >= I.HIGH_AT and "HIGH" or "NORMAL", now = now, normal = normal, dev = now / normal - 1,
                    profs = names, perDay = (rate and rate.perDay) or (mk and mk.perDay) or 0 }
            end
        end
    end
    table.sort(rest, function(a, b) if a.perDay ~= b.perDay then return a.perDay > b.perDay end return a.id < b.id end)
    table.sort(out, function(a, b)
        if LV_ORDER[a.tag] ~= LV_ORDER[b.tag] then return LV_ORDER[a.tag] < LV_ORDER[b.tag] end
        if a.dev ~= b.dev then return a.dev < b.dev end
        return a.id < b.id
    end)
    return out, rest
end
I.LevelRows = LevelRows

-- since your last visit: new buys, what turned Falling, groups held back after the news. The tags seen are kept on
-- the way out (the page hidden), so the next visit compares against them.
-- a visit: more than an hour since you last looked (moving between Invest's pages isn't a new one)
local VISIT = 3600
local UNDER = { BUY = true, CLOSE = true, CHEAP = true, LOW = true }
local function Since(rows)
    local db = FT.db
    if not db then return nil end
    if db.lvNow and time() - (db.lvNow.t or 0) > VISIT then db.lvSeen, db.lvNow = db.lvNow, nil end
    local was = db.lvSeen
    local bits = {}
    if was and was.tags then
        local newBuys, turned = {}, {}
        for _, x in ipairs(rows) do
            local before = was.tags[x.id]
            if UNDER[x.tag] and not UNDER[before or ""] then newBuys[#newBuys + 1] = FT.Name(x.id) or "?" end
            if x.tag == "FALLING" and before and before ~= "FALLING" then turned[#turned + 1] = FT.Name(x.id) or "?" end
        end
        if #newBuys > 0 then
            bits[#bits + 1] = FT.C("blue", string.format(L["%d newly under their normal"], #newBuys)) .. ": "
                .. table.concat(newBuys, ", ", 1, math.min(2, #newBuys)) .. (#newBuys > 2 and (" +" .. (#newBuys - 2)) or "")
        end
        for i = 1, math.min(1, #turned) do bits[#bits + 1] = FT.C("down", turned[i]) .. " " .. L["turned Falling"] end
    end
    local held = I.Held()
    if held[1] then bits[#bits + 1] = FT.C("orange", held[1].name or "") .. " " .. L["held back after the news"] end
    return bits, was and was.t
end
local function SaveSeen(rows)
    if not FT.db then return end
    local tags = {}
    for _, x in ipairs(rows or {}) do tags[x.id] = x.tag end
    FT.db.lvNow = { t = time(), tags = tags }
end

local LV_PROFS = { "Alchemy", "Blacksmithing", "Cooking", "Enchanting", "Engineering", "Leatherworking", "Tailoring" }
local function BuildLevelers(p)
    local f = CreateFrame("Frame", nil, p)
    f:SetAllPoints()
    local box = UI.Panel(f, "bg1", "line")
    box:SetAllPoints()
    f.box = box
    local opts = { { "yours", L["Yours"] } }
    for _, name in ipairs(LV_PROFS) do opts[#opts + 1] = { FT.ProfKey and FT.ProfKey(name) or name, L[name] } end
    f.prof = UI.Segmented(box, opts, function(v) I.lvProf = v; I.lvPick = nil; I.FillLevelers() end, 22)
    f.prof:SetPoint("TOPLEFT", PAD, -12)
    -- since your last visit
    local since = CreateFrame("Frame", nil, box)
    f.since = since
    since:SetPoint("TOPLEFT", PAD, -42)
    since:SetPoint("TOPRIGHT", -PAD, -42)
    since:SetHeight(34)
    UI.Fill(since, "accent", 0.05)
    UI.Border(since, "accent", 0.35)
    since.label = Label(since, L["SINCE YOUR LAST VISIT"])
    since.label:SetPoint("LEFT", 12, 0)
    since.ago = UI.Text(since, 11, "dim")
    since.ago:SetPoint("LEFT", since.label, "RIGHT", 12, 0)
    since.text = UI.Text(since, 12, "text")
    since.text:SetPoint("LEFT", since.ago, "RIGHT", 14, 0)
    since.text:SetPoint("RIGHT", -12, 0)
    if since.text.SetWordWrap then since.text:SetWordWrap(false) end
    -- the left: a tight list
    f.list = UI.List(box, {
        rowHeight = UI.RowH(27),
        setup = function(row)
            row.sel = UI.Tex(row, "BACKGROUND", "accent", 0)
            row.sel:SetAllPoints()
            row.edge = UI.Border(row, "accent", 0)
            row.dot = UI.Dot(row, 7, "up")
            row.dot:SetPoint("LEFT", 6, 0)
            row.pct = UI.Text(row, 12, "up", "RIGHT")
            row.pct:SetPoint("RIGHT", -6, 0)
            row.pct:SetWidth(46)
            row.price = UI.Text(row, 11, "dim", "RIGHT")
            row.price:SetPoint("RIGHT", row.pct, "LEFT", -10, 0)
            row.name = UI.Text(row, 13, "text")
            row.name:SetPoint("LEFT", 22, 0)
            row.name:SetPoint("RIGHT", row.price, "LEFT", -8, 0)
            if row.name.SetWordWrap then row.name:SetWordWrap(false) end
            row.line = UI.HLine(row, "line", 0.5)
            row.line:SetPoint("BOTTOMLEFT", 0, 0)
            row.line:SetPoint("BOTTOMRIGHT", 0, 0)
        end,
        update = function(row, x)
            local sel = I.lvPick == x.id
            UI.SetTexColor(row.sel, "accent", sel and 0.10 or 0)
            if row.SetBorderColor then row:SetBorderColor("accent", sel and 0.6 or 0) end
            if x.more then
                row.dot:Hide()
                row.name:SetText(FT.C("blue", string.format(L["%d worth buying: on the right"], x.more)) .. FT.C("dim", "  ›"))
                row.price:SetText("")
                row.pct:SetText("")
                return
            end
            row.dot:Show()
            UI.SetTexColor(row.dot, LvColor(x.tag), 1)
            UI.FitBits(row.name, FT.Name(x.id) or FT.ItemText(x.id, 36))   -- (a long name ends in "..." at any text size)
            row.price:SetText((x.tag ~= "LOW" and x.tag ~= "NORMAL" and FT.C(LvColor(x.tag), L[x.tag]) .. "   " or "") .. Money(x.now))
            row.pct:SetText(Pct(x.dev))
            UI.SetTextColor(row.pct, LvColor(x.tag))
        end,
        onClick = function(x)
            if x.more then return end
            I.lvPick = x.id
            I.FillLevelers()
        end,
        onEnter = function(row, x) if x and x.id then UI.TipItem(row, x.id) end end,
    })
    -- the right: Wolf's picks, or the picked item's card
    local side = CreateFrame("Frame", nil, box)
    f.side = side
    side.rule = UI.Tex(box, "ARTWORK", "line", 1)
    side.rule:SetWidth(1)
    side.title = Label(side, L["UNDER THEIR NORMAL"])
    side.title:SetPoint("TOPLEFT", 0, 0)
    side.note = UI.Text(side, 11, "dim", "RIGHT")
    side.note:SetPoint("TOPRIGHT", 0, 0)
    side.back = UI.Button(side, L["‹ back to the picks"], 120, 18, "ghost", function() I.lvPick = nil; I.FillLevelers() end)
    side.back:SetPoint("TOPRIGHT", 0, 3)
    side.cards = {}
    for i = 1, LV_PICKS do
        local c = CreateFrame("Button", nil, side)
        c:SetHeight(72)
        UI.Fill(c, "bg0", 0.5)
        UI.Border(c, "accent", 0.45)
        c.icon = UI.Icon(c, 28)
        c.icon:SetPoint("TOPLEFT", 10, -10)
        c.name = UI.Text(c, 14, "text")
        c.name:SetPoint("LEFT", c.icon, "RIGHT", 10, 0)
        c.pct = UI.Text(c, 15, "blue", "RIGHT")
        c.pct:SetPoint("TOPRIGHT", -10, -14)
        c.name:SetPoint("RIGHT", c.pct, "LEFT", -8, 0)
        if c.name.SetWordWrap then c.name:SetWordWrap(false) end
        c.line = UI.Text(c, 11, "dim")
        c.line:SetPoint("BOTTOMLEFT", 10, 12)
        -- (Update 151) no + Buy list: Levelers is information, not buy calls (the replays: leveling demand showed no edge)
        c.line:SetPoint("RIGHT", -10, 0)
        c:SetScript("OnClick", function(self) if self.id then I.lvPick = self.id; I.FillLevelers() end end)
        side.cards[i] = c
    end
    side.more = UI.Button(side, "", 140, 18, "ghost", function()
        I.lvAllBuys = true
        I.FillLevelers()
    end)
    side.empty = UI.Text(side, 12, "dim")
    side.empty:SetPoint("TOPLEFT", 0, -28)
    side.empty:SetPoint("RIGHT", 0, 0)
    if side.empty.SetWordWrap then side.empty:SetWordWrap(true) end
    -- the card
    local card = CreateFrame("Frame", nil, side)
    side.card = card
    card:SetPoint("TOPLEFT", 0, -24)
    card:SetPoint("BOTTOMRIGHT", 0, 0)
    card.icon = UI.Icon(card, 38)
    card.icon:SetPoint("TOPLEFT", 0, -4)
    card.name = UI.Text(card, 16, "text")
    card.name:SetPoint("TOPLEFT", card.icon, "TOPRIGHT", 10, -1)
    card.prof = UI.Text(card, 11, "dim")
    card.prof:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -3)
    card.tag = Chip(card, 54)
    card.tag:SetPoint("TOPRIGHT", 0, -8)
    card.cols = {}
    for i, word in ipairs({ "NOW", "NORMAL", "SELL A DAY" }) do
        local h = UI.Text(card, 10, "dim")
        h:SetText(L[word])
        h:SetPoint("TOPLEFT", (i - 1) * 90, -52)
        local v = UI.Text(card, 16, "text")
        v:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -3)
        card.cols[i] = v
    end
    card.chartLabel = UI.Text(card, 10, "dim")
    card.chartLabel:SetPoint("TOPLEFT", 0, -98)
    card.chartLabel:SetText(L["ITS PRICE, LAST DAY"])
    card.chart = UI.GlowChart(card, { compact = false })
    card.chart.canvas:SetPoint("TOPLEFT", 0, -112)
    card.chart.canvas:SetPoint("RIGHT", 0, 0)
    card.chart.canvas:SetHeight(80)
    card.why = UI.Text(card, 12, "text")
    card.why:SetPoint("TOPLEFT", card.chart.canvas, "BOTTOMLEFT", 0, -10)
    card.why:SetPoint("RIGHT", 0, 0)
    if card.why.SetWordWrap then card.why:SetWordWrap(true) end
    card.hold = UI.Text(card, 11, "dim")
    card.hold:SetPoint("TOPLEFT", card.why, "BOTTOMLEFT", 0, -10)
    card.hold:SetPoint("RIGHT", 0, 0)
    if card.hold.SetWordWrap then card.hold:SetWordWrap(true) end
    card.buy = BuyListButton(card, 10, 30)
    card.buy:SetPoint("BOTTOMLEFT", 0, 0)
    card.buy:SetPoint("BOTTOMRIGHT", 0, 0)

    UI.OnSize(box, function(self, w, h)
        local lw = math.floor((w - 2 * PAD) * 0.6)
        f.list:ClearAllPoints()
        f.list:SetPoint("TOPLEFT", PAD, -84)
        f.list:SetPoint("BOTTOMLEFT", PAD, 12)
        f.list:SetWidth(lw)
        side.rule:ClearAllPoints()
        side.rule:SetPoint("TOPLEFT", self, "TOPLEFT", PAD + lw + 16, -88)
        side.rule:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", PAD + lw + 16, 12)
        side:ClearAllPoints()
        side:SetPoint("TOPLEFT", self, "TOPLEFT", PAD + lw + 32, -88)
        side:SetPoint("BOTTOMRIGHT", -PAD, 12)
    end)
    f:HookScript("OnHide", function() SaveSeen(I.lvRows) end)
    return f
end

local function FillCard(card, x)
    card.icon:SetItem(x.id)
    card.name:SetText(FT.Name(x.id) or FT.ItemText(x.id, 30))
    card.prof:SetText(table.concat(x.profs or {}, ", "))
    card.tag:Set(x.tag)
    card.cols[1]:SetText(FT.C(LvColor(x.tag), Money(x.now)))
    card.cols[2]:SetText(Money(x.normal))
    card.cols[3]:SetText(FT.Num(math.floor((x.perDay or 0) + 0.5)))
    -- its last day: the hourly prices against its normal
    local hr = FT.Feed and FT.Feed.Hourly and FT.Feed.Hourly(x.id)
    local vals, times, n = {}, {}, 0
    for i, h in ipairs(hr and hr.hours or {}) do
        n = i
        times[i] = h.t
        if h.p and h.p > 0 then vals[i] = h.p / x.normal end
    end
    local any = 0
    for i = 1, n do if vals[i] then any = any + 1 end end
    if any >= 2 then
        card.chart:SetData({ values = vals, n = n, times = times, usual = 1, usualWord = L["normal"],
            fmt = function(v) return Pct(v - 1) end, range = "1D", nowWord = L["now"],
            timeFmt = function(t) return t and date("%I %p", t):gsub("^0", ""):lower() or "" end })
        card.chartLabel:SetText(L["ITS PRICE, LAST DAY"])
    else
        card.chart:Clear()
        card.chartLabel:SetText(L["ITS PRICE, LAST DAY"] .. FT.C("dim", "  ·  " .. L["no hourly prices for it yet"]))
    end
    -- (Update 151) information, not a call: Wolf's replays found leveling demand gave no edge on its own
    local why = x.own and (I.OwnWhy(x):gsub("^%l", string.upper)) .. ". " .. I.OwnRecord(x.own) or x.tag == "LOW" and L["Under its normal price today, and levelers buy it every day. That's information, not a buy call: in Wolf's tests leveling demand alone didn't move prices. Event picks are on Invest's home."]
        or I.Why(x.c, x.tag)
    card.why:SetText(why:gsub("^%l", string.upper))
    local held = FT.Port and FT.Port.Count and FT.Port.Count(x.id) or 0
    card.hold:SetText((held > 0 and string.format(L["You hold %s."], FT.Num(held)) or L["You hold none."]) .. " "
        .. string.format(L["Levelers use it in %s."], table.concat(x.profs or {}, ", ")))
    card.buy:Hide()
end

function I.FillLevelers()
    local f = pages.level
    if not (f and f:IsVisible()) then return end
    f.prof:SetValue(I.lvProf or "yours")
    local rows, others = LevelRows(I.lvProf or "yours")
    I.lvRows = rows
    local bits, at = Since(rows)
    f.since.ago:SetText(at and FT.Ago(at) or "")
    f.since.text:SetText(bits and #bits > 0 and table.concat(bits, FT.C("dim", "   |   ")) or FT.C("dim", at and L["nothing new"] or L["your first visit: Wolf keeps what it showed, to compare next time"]))
    local buys, picked = {}, nil
    for _, x in ipairs(rows) do
        if x.tag == "BUY" then buys[#buys + 1] = x end
        if x.id == I.lvPick then picked = x end
    end
    for _, x in ipairs(others) do if x.id == I.lvPick then picked = x end end
    if I.lvPick and not picked then I.lvPick = nil end
    -- the left: while the picks show, the buys are one line ("6 buys: on the right"), not repeated
    local left = {}
    if not picked and #buys > 0 then
        left[1] = { more = #buys }
        for _, x in ipairs(rows) do if x.tag ~= "BUY" then left[#left + 1] = x end end
    else
        for _, x in ipairs(rows) do left[#left + 1] = x end
    end
    f.list:SetEmptyText(L["No prices for these yet: they come with the next price update."])
    left = FT.Steady and FT.Steady("invest:lv:" .. (I.lvProf or "yours") .. ":" .. tostring(picked ~= nil), left) or left
    local all = {}
    for _, x in ipairs(left) do all[#all + 1] = x end
    if #others > 0 then
        if #all > 0 then all[#all + 1] = { divider = true, text = L["At their normal price or over it"] } end
        for _, x in ipairs(others) do all[#all + 1] = x end
    end
    f.list:SetItems(all, true)
    local side = f.side
    side.card:SetShown(picked ~= nil)
    side.back:SetShown(picked ~= nil)
    side.note:SetShown(picked == nil)
    if picked then
        side.title:SetText(L["PICKED"])
        for _, c in ipairs(side.cards) do c:Hide() end
        side.more:Hide()
        side.empty:Hide()
        FillCard(side.card, picked)
        return
    end
    side.title:SetText(L["WORTH BUYING NOW"])
    side.note:SetText(L["click any row for its card"])
    local h = side:GetHeight() or 500
    local fit = math.max(1, math.min(LV_PICKS, math.floor((h - 50) / 80)))
    local y = -24
    for i, c in ipairs(side.cards) do
        local x = i <= fit and buys[i]
        c.id = x and x.id or nil
        c:SetShown(x and true or false)
        if x then
            c:ClearAllPoints()
            c:SetPoint("TOPLEFT", side, "TOPLEFT", 0, y)
            c:SetPoint("RIGHT", side, "RIGHT", 0, 0)
            c.icon:SetItem(x.id)
            c.name:SetText(FT.Name(x.id) or FT.ItemText(x.id, 30))
            c.pct:SetText(Pct(x.dev))
            c.line:SetText(Money(x.now) .. FT.C("dim", "  " .. L["normal"] .. " " .. Money(x.normal) .. "  ·  " .. string.format(L["%s a day"], FT.Num(math.floor(x.perDay + 0.5)))))
            y = y - 80
        end
    end
    local more = #buys - math.min(#buys, fit)
    side.more:SetShown(more > 0)
    if more > 0 then
        side.more:SetLabel(string.format(L["+%d more ›"], more))
        side.more:ClearAllPoints()
        side.more:SetPoint("TOPLEFT", side, "TOPLEFT", 0, y - 2)
    end
    side.empty:SetShown(#buys == 0)
    side.empty:SetText(L["Nothing these routes burn is cheap enough right now to pay for the fees and still make gold. What's under its normal price is on the left."])
end

---------------------------------------------------------------------------
-- Raiders
---------------------------------------------------------------------------
local RAID_KINDS = { { "all", "All" }, { "flask", "Flasks" }, { "elixir", "Elixirs" }, { "potion", "Potions" }, { "food", "Food" }, { "mats", "Their materials" } }
local DAYS = { "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun" }
local DAY_NAMES = { "Mondays", "Tuesdays", "Wednesdays", "Thursdays", "Fridays", "Saturdays", "Sundays" }

local function BuildRaiders(p)
    local f = CreateFrame("Frame", nil, p)
    f:SetAllPoints()
    local left = Box(f, L["RAID CONSUMABLES"], "")
    f.left = left
    -- (Update 170, Jay's Craft mock-up: Craft's bar is Make and Train) the raid gear page opens from here: crafted
    -- pre-raid gear is raid prep too
    left.gear = UI.Button(left, L["Raid gear ›"], 10, 20, "ghost", function()
        FT.SelectTab("radar")
        if FT.Tabs.radar and FT.Tabs.radar.SetSection then FT.Tabs.radar.SetSection("gear") end
    end)
    left.gear:FitText(20)
    left.gear:SetPoint("TOPRIGHT", -PAD, -8)
    left.gear:SetTip(L["Raid gear"], L["The crafted pre-raid gear worth making, and what it takes."])
    local opts = {}
    for _, k in ipairs(RAID_KINDS) do opts[#opts + 1] = { k[1], L[k[2]] } end
    left.kind = UI.Segmented(left, opts, function(v) I.raidKind = v; I.FillRaiders() end, 22)
    left.kind:SetPoint("TOPLEFT", PAD, -38)
    left.heads = {}
    for i, h in ipairs({ { "CONSUMABLE", "LEFT" }, { "NOW", "RIGHT" }, { "NORMAL", "RIGHT" }, { "SELL A DAY", "RIGHT" } }) do
        local t = UI.Text(left, 10, "dim", h[2])
        t:SetText(L[h[1]])
        left.heads[i] = t
    end
    left.foot = UI.Text(left, 10, "dim")
    left.foot:SetPoint("BOTTOMLEFT", PAD, 12)
    left.foot:SetPoint("RIGHT", -PAD, 0)
    left.list = UI.List(left, {
        rowHeight = UI.RowH(45),
        setup = function(row)
            row.tag = Chip(row, 64)
            row.tag:SetPoint("LEFT", 0, 0)
            row.icon = UI.Icon(row, 26)
            row.icon:SetPoint("LEFT", row.tag, "RIGHT", 12, 0)
            row.perDay = UI.Text(row, 12, "text", "RIGHT")
            row.perDay:SetPoint("RIGHT", 0, 0)
            row.perDay:SetWidth(70)
            row.pct = UI.Text(row, 12, "down", "RIGHT")
            row.pct:SetPoint("RIGHT", row.perDay, "LEFT", -14, 0)
            row.pct:SetWidth(52)
            row.normal = UI.Text(row, 11, "dim", "RIGHT")
            row.normal:SetPoint("RIGHT", row.pct, "LEFT", -12, 0)
            row.normal:SetWidth(84)
            row.now = UI.Text(row, 12, "text", "RIGHT")
            row.now:SetPoint("RIGHT", row.normal, "LEFT", -12, 0)
            row.now:SetWidth(90)
            row.name = UI.Text(row, 13, "text")
            row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 12, 2)
            row.name:SetPoint("RIGHT", row.now, "LEFT", -8, 0)
            row.why = UI.Text(row, 10, "dim")
            row.why:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -2)
            row.why:SetPoint("RIGHT", row.now, "LEFT", -8, 0)
            for _, t in ipairs({ row.name, row.why }) do if t.SetWordWrap then t:SetWordWrap(false) end end
            row.line = UI.HLine(row, "line", 0.6)
            row.line:SetPoint("BOTTOMLEFT", 0, 0)
            row.line:SetPoint("BOTTOMRIGHT", 0, 0)
        end,
        update = function(row, x)
            row.tag:Set(x.tag)
            row.icon:SetItem(x.id)
            UI.FitBits(row.name, FT.Name(x.id) or FT.ItemText(x.id, 40))   -- (a long name ends in "..." at any text size)
            row.why:SetText(x.why)
            row.now:SetText(Money(x.now))
            row.normal:SetText(Money(x.normal))
            row.pct:SetText(Pct(x.dev))
            UI.SetTextColor(row.pct, PctColor(x.dev))
            row.perDay:SetText(FT.Num(math.floor(x.perDay + 0.5)))
        end,
        onClick = function(x) if x and x.id then FT.PeekItem(x.id) end end,
        onEnter = function(row, x) if x and x.id then UI.TipItem(row, x.id) end end,
    })
    local right = Box(f, L["WHEN RAIDERS BUY"], "")
    f.right = right
    right.rule:Hide()
    right.about = UI.Text(right, 11, "dim")
    right.about:SetPoint("TOPLEFT", PAD, -34)
    right.about:SetPoint("RIGHT", -PAD, 0)
    if right.about.SetWordWrap then right.about:SetWordWrap(true) end
    right.bars = {}
    for i = 1, 7 do
        local b = { bar = UI.Tex(right, "ARTWORK", "accent", 0.45), day = UI.Text(right, 11, "muted", "CENTER"), pct = UI.Text(right, 10, "dim", "CENTER") }
        b.day:SetText(L[DAYS[i]])
        right.bars[i] = b
    end
    right.say = UI.Text(right, 13, "text")
    right.say:SetPoint("RIGHT", -PAD, 0)
    if right.say.SetWordWrap then right.say:SetWordWrap(true) end
    right.caveat = UI.Text(right, 11, "dim")
    right.caveat:SetPoint("RIGHT", -PAD, 0)
    if right.caveat.SetWordWrap then right.caveat:SetWordWrap(true) end
    -- (Update 151, the replays: on Jay's house, consumables sold on raid day returned +24% against +7% held) the
    -- timing: sell before raid night (the text is set in the fill, with the next reset's day)
    right.yoursTitle = Label(right, L["YOURS IN IT"])
    right.yours = {}
    for i = 1, 4 do
        local r = CreateFrame("Frame", nil, right)
        r:SetHeight(26)
        r.tag = Chip(r, 64)
        r.tag:SetPoint("LEFT", 0, 0)
        r.worth = UI.Text(r, 12, "text", "RIGHT")
        r.worth:SetPoint("RIGHT", 0, 0)
        r.name = UI.Text(r, 13, "text")
        r.name:SetPoint("LEFT", r.tag, "RIGHT", 10, 0)
        r.name:SetPoint("RIGHT", r.worth, "LEFT", -8, 0)
        if r.name.SetWordWrap then r.name:SetWordWrap(false) end
        right.yours[i] = r
    end
    right.none = UI.Text(right, 11, "dim")
    right.none:SetText(L["You hold none of them."])

    UI.OnSize(f, function(self, w, h)
        local rw = math.floor(w * 0.30)
        left:ClearAllPoints()
        left:SetPoint("TOPLEFT", 0, 0)
        left:SetPoint("BOTTOMRIGHT", -(rw + 16), 0)
        right:ClearAllPoints()
        right:SetPoint("TOPRIGHT", 0, 0)
        right:SetPoint("BOTTOMRIGHT", 0, 0)
        right:SetWidth(rw)
        local lw = w - rw - 16 - 2 * PAD
        left.heads[1]:ClearAllPoints(); left.heads[1]:SetPoint("TOPLEFT", left, "TOPLEFT", PAD + 64 + 12 + 26 + 12, -68)
        left.heads[4]:ClearAllPoints(); left.heads[4]:SetPoint("TOPRIGHT", left, "TOPRIGHT", -PAD, -68)
        left.heads[3]:ClearAllPoints(); left.heads[3]:SetPoint("TOPRIGHT", left, "TOPRIGHT", -PAD - 70 - 14 - 52 - 12, -68)
        left.heads[2]:ClearAllPoints(); left.heads[2]:SetPoint("TOPRIGHT", left, "TOPRIGHT", -PAD - 70 - 14 - 52 - 12 - 84 - 12, -68)
        left.list:ClearAllPoints()
        left.list:SetPoint("TOPLEFT", left, "TOPLEFT", PAD, -84)
        left.list:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", -PAD, 30)
        if lw then I.raidW = lw end
        FT.Debounce("investRaiders", 0.05, function() if I.FillRaiders then I.FillRaiders() end end)
    end)
    return f
end

function I.FillRaiders()
    local f = pages.raiders
    if not (f and f:IsVisible()) then return end
    local kind = I.raidKind or "all"
    f.left.kind:SetValue(kind)
    local all = I.RaidRows()
    local rows, held = {}, 0
    for _, x in ipairs(all) do
        if (kind == "all" and x.kind ~= "mats") or x.kind == kind then
            rows[#rows + 1] = x
            if x.tag == "HELD" then held = held + 1 end
        end
    end
    f.left.list:SetEmptyText(L["No prices for these yet: they come with the next price update."])
    f.left.list:SetItems(FT.Steady and FT.Steady("invest:raid:" .. kind, rows) or rows, true)
    f.left.foot:SetText(held * 2 > #rows and #rows > 0 and L["Today most are HELD: consumables fell together after the news, and Wolf waits for them to settle before calling buys."] or "")
    -- when raiders buy
    local right = f.right
    local share, days = I.Weekdays()
    local w = right:GetWidth() or 300
    local cw = w - 2 * PAD
    local bw = math.floor(cw / 7 * 0.72)
    local top, ch = -34 - 40, 70
    -- (Update 151 audit: a short price file kept days = 0, and 0 is true in Lua: "The last 0 weeks")
    right.about:SetText(days and days >= 7 and string.format(L["Raid consumables sold against their week's average, by day. The last %d weeks on your auction house."], math.floor(days / 7))
        or L["Raid consumables sold against their week's average, by day: it comes once the price file has two weeks of sales."])
    local hi = 0
    for i = 1, 7 do if share and share[i] and share[i] > hi then hi = share[i] end end
    local best, worst
    for i = 1, 7 do
        local b = right.bars[i]
        local v = share and share[i]
        local x = PAD + (i - 1) * cw / 7 + (cw / 7 - bw) / 2
        b.day:ClearAllPoints()
        b.day:SetPoint("TOP", right, "TOPLEFT", x + bw / 2, top - ch - 22 - 4)
        b.bar:SetShown(v ~= nil)
        b.pct:SetShown(v ~= nil)
        if v then
            local bh = math.max(3, v / math.max(hi, 0.01) * ch)
            b.bar:ClearAllPoints()
            b.bar:SetPoint("BOTTOMLEFT", right, "TOPLEFT", x, top - ch - 22)
            b.bar:SetSize(bw, bh)
            b.pct:ClearAllPoints()
            b.pct:SetPoint("BOTTOM", b.bar, "TOP", 0, 3)
            b.pct:SetText(Pct(v - 1))
            UI.SetTextColor(b.pct, PctColor(v - 1))
            if not best or v > share[best] then best = i end
            if not worst or v < share[worst] then worst = i end
        end
    end
    for i = 1, 7 do if share and share[i] then UI.SetTexColor(right.bars[i].bar, "accent", i == best and 0.85 or 0.45) end end
    local y = top - ch - 22 - 26
    right.say:ClearAllPoints()
    right.say:SetPoint("TOPLEFT", right, "TOPLEFT", PAD, y)
    right.say:SetPoint("RIGHT", right, "RIGHT", -PAD, 0)
    right.say:SetText(best and string.format(L["%s sell the most (%s), %s the least (%s)."], L[DAY_NAMES[best]], FT.C("up", Pct(share[best] - 1)),
        L[DAY_NAMES[worst]], FT.C("down", Pct(share[worst] - 1))) or "")
    y = y - (best and ((right.say:GetStringHeight() or 30) + 10) or 0)
    local rn = FT.EventPicks and FT.EventPicks.RaidNight(time())
    local rnText = rn and (date("%a, ", rn) .. FT.EventPicks.Md(rn)) or nil
    right.caveat:ClearAllPoints()
    right.caveat:SetPoint("TOPLEFT", right, "TOPLEFT", PAD, y)
    right.caveat:SetPoint("RIGHT", right, "RIGHT", -PAD, 0)
    right.caveat:SetText(rnText and string.format(L["Sell before raid night (%s, the reset): in Wolf's tests, raid consumables sold on raid day made +24%%, held ones +7%%. A day, never a price."], rnText)
        or L["Sell before raid night: in Wolf's tests, raid consumables sold on raid day made +24%, held ones +7%. A day, never a price."])
    right.caveat:Show()
    y = y - ((right.caveat:GetStringHeight() or 28) + 22)
    -- yours in it
    right.yoursTitle:ClearAllPoints()
    right.yoursTitle:SetPoint("TOPLEFT", right, "TOPLEFT", PAD, y)
    right.yoursTitle:SetText(L["YOURS IN IT"] .. (rnText and FT.C("dim", "  ·  " .. string.format(L["sell by %s"], rnText)) or ""))
    y = y - 22
    local mine = {}
    for _, x in ipairs(all) do
        local n = FT.Port and FT.Port.Count and FT.Port.Count(x.id) or 0
        if n > 0 then mine[#mine + 1] = { x = x, n = n, worth = (FT.Port.UnitValue and FT.Port.UnitValue(x.id) or x.now) * n } end
    end
    table.sort(mine, function(a, b) return a.worth > b.worth end)
    for i, r in ipairs(right.yours) do
        local m = mine[i]
        r:SetShown(m ~= nil)
        if m then
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", right, "TOPLEFT", PAD, y)
            r:SetPoint("RIGHT", right, "RIGHT", -PAD, 0)
            r.tag:Set(m.x.tag)
            r.name:SetText(FT.Num(m.n) .. " " .. (FT.Name(m.x.id) or "?"))
            r.worth:SetText(Money(m.worth))
            y = y - 28
        end
    end
    right.none:ClearAllPoints()
    right.none:SetPoint("TOPLEFT", right, "TOPLEFT", PAD, y)
    right.none:SetShown(#mine == 0)
end

---------------------------------------------------------------------------
-- Yours
---------------------------------------------------------------------------
local function SellIt(id)
    if FT.ahOpen and FT.SnipePanel and FT.SnipePanel.SetView then
        FT.SnipePanel.SetView("sell")
    else
        FT.ShowSub("you", "portfolio")
        local P = FT.Tabs.portfolio
        if P and P.SetView then P.SetView("sell") end
    end
    if FT.SellFocus then FT.SellFocus(id) end
end
FT.SellIt = SellIt -- (Update 146) the sell alerts' click

local function BuildYours(p)
    local f = CreateFrame("Frame", nil, p)
    f:SetAllPoints()
    local top = UI.Panel(f, "bg1", "line")
    f.top = top
    top:SetPoint("TOPLEFT", 0, 0)
    top:SetPoint("TOPRIGHT", 0, 0)
    top:SetHeight(64)
    top.label = Label(top, L["IN THE MARKET"])
    top.label:SetPoint("TOPLEFT", PAD, -12)
    top.value = UI.Text(top, 22, "text")
    top.value:SetPoint("TOPLEFT", top.label, "BOTTOMLEFT", 0, -4)
    top.line = UI.Text(top, 12, "muted")
    top.line:SetPoint("LEFT", top, "LEFT", 160, -4)
    top.line:SetPoint("RIGHT", -PAD, 0)

    local left = Box(f, L["WHAT YOU HOLD  ·  WOLF'S CALL"], L["the ones with something to say first"])
    f.left = left
    left.foot = UI.Text(left, 10, "dim")
    left.foot:SetPoint("BOTTOMLEFT", PAD, 12)
    left.foot:SetPoint("RIGHT", -PAD, 0)
    left.foot:SetText(L["Sell › opens it on the auction house tab's Sell list. Holdings has everything you own; this page is the market's view of it."])
    left.list = UI.List(left, {
        rowHeight = UI.RowH(55),
        setup = function(row)
            row.tag = Chip(row, 64)
            row.tag:SetPoint("LEFT", 0, 0)
            row.icon = UI.Icon(row, 30)
            row.icon:SetPoint("LEFT", row.tag, "RIGHT", 12, 0)
            row.sell = UI.Button(row, L["Sell ›"], 86, 26, "default", function(self) if self.id then SellIt(self.id) end end)
            row.sell:SetPoint("RIGHT", 0, 0)
            row.worth = UI.Text(row, 13, "text", "RIGHT")
            row.worth:SetPoint("TOPRIGHT", row.sell, "TOPLEFT", -14, 0)
            row.worthWord = UI.Text(row, 10, "dim", "RIGHT")
            row.worthWord:SetPoint("TOPRIGHT", row.worth, "BOTTOMRIGHT", 0, -2)
            row.worthWord:SetText(L["worth now"])
            row.group = UI.Text(row, 12, "down", "RIGHT")
            row.group:SetPoint("RIGHT", row.sell, "LEFT", -130, 0)
            row.name = UI.Text(row, 14, "text")
            row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 12, 1)
            row.name:SetPoint("RIGHT", row.group, "LEFT", -8, 0)
            row.why = UI.Text(row, 11, "dim")
            row.why:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -3)
            row.why:SetPoint("RIGHT", row.group, "LEFT", -8, 0)
            for _, t in ipairs({ row.name, row.why }) do if t.SetWordWrap then t:SetWordWrap(false) end end
            row.rest = UI.Text(row, 12, "muted")
            row.rest:SetPoint("LEFT", 76, 0)
            row.show = UI.Text(row, 12, "accent", "RIGHT")
            row.show:SetPoint("RIGHT", 0, 0)
            row.line = UI.HLine(row, "line", 0.6)
            row.line:SetPoint("BOTTOMLEFT", 0, 0)
            row.line:SetPoint("BOTTOMRIGHT", 0, 0)
        end,
        update = function(row, x)
            local restRow = x.rest ~= nil
            for _, k in ipairs({ "tag", "icon", "sell", "worth", "worthWord", "group", "name", "why" }) do row[k]:SetShown(not restRow) end
            row.rest:SetShown(restRow)
            row.show:SetShown(restRow)
            if restRow then
                row.rest:SetText(x.all and string.format(L["All %d at their normal price: nothing to do"], x.rest) or string.format(x.rest == 1 and L["%d more at its normal price: nothing to do"] or L["%d more at their normal price: nothing to do"], x.rest))
                row.show:SetText(I.yoursAll and L["Hide ‹"] or L["Show ›"])
                return
            end
            row.tag:Set(x.tag)
            row.icon:SetItem(x.id)
            row.name:SetText(FT.Num(x.n) .. " " .. (FT.Name(x.id) or FT.ItemText(x.id, 36)))
            local c = x.c
            local words = c and (c.have and (c.have .. ((c.short and c.short ~= "") and (" - " .. c.short) or "")) or c.plain) or L["at its normal price"]
            row.why:SetText(x.sell and x.sell.line or x.tag == "HOLD" and L["at its normal price: nothing to do"] or words)
            local g = c and c.group
            local gk = g and FT.Engine and FT.Engine.Group and FT.Engine.Group(x.id)
            local day = gk and FT.Engine.Series and FT.Engine.Series(gk, "1D")
            row.group:SetText((g and (x.tag == "HELD" or x.tag == "FALLING") and g.name and day and day.day) and (g.name .. " " .. Pct(day.day) .. " " .. L["today"]) or "")
            -- (Update 137, the cut-off once-over) no group line: the name takes its room; a long one shrinks a little
            local to = (row.group:GetText() or "") ~= "" and row.group or row.worth
            for _, t in ipairs({ row.name, row.why }) do
                t:SetPoint("RIGHT", to, "LEFT", to == row.group and -8 or -16, 0)
            end
            UI.FitSize(row.name, row.name:GetText(), 14, 2)
            UI.FitBits(row.name, row.name:GetText())   -- (and "..." if even that's too long, now or on a resize)
            row.worth:SetText(Money(x.worth))
            row.sell.id = x.id
        end,
        onClick = function(x)
            if x and x.rest then I.yoursAll = not I.yoursAll; I.FillYours() return end
            if x and x.id then FT.PeekItem(x.id) end
        end,
        onEnter = function(row, x) if x and x.id then UI.TipItem(row, x.id) end end,
    })
    left.list:SetPoint("TOPLEFT", PAD, -32)
    left.list:SetPoint("BOTTOMRIGHT", -PAD, 30)

    local right = Box(f, L["YOUR WATCHLIST"], "")
    f.right = right
    right.note:Hide()
    right.add = UI.Button(right, L["+ Add"], 60, 18, "ghost", function()
        FT.AskText(L["Watch an item"], L["Its name (or the start of it):"], "", function(text)
            local id = I.FindItem(text)
            if id then
                FT.Market.Watch(id)
                I.FillYours()
            else
                right.foot:SetText(FT.C("down", string.format(L["No item called \"%s\" on the market."], text)))
            end
        end)
    end)
    right.add:SetPoint("TOPRIGHT", -PAD + 6, -8)
    right.foot = UI.Text(right, 10, "dim")
    right.foot:SetPoint("BOTTOMLEFT", PAD, 12)
    right.foot:SetPoint("RIGHT", -PAD, 0)
    if right.foot.SetWordWrap then right.foot:SetWordWrap(true) end
    right.foot:SetText(L["A watched item that turns into a clean buy shows on Dips too."])
    right.list = UI.List(right, {
        rowHeight = UI.RowH(31),
        setup = function(row)
            row.tag = Chip(row, 64)
            row.tag:SetPoint("LEFT", 0, 0)
            row.x = UI.Button(row, "×", 18, 18, "ghost", function(self) if self.id then FT.Market.Unwatch(self.id); I.FillYours() end end)
            row.x:SetPoint("RIGHT", 0, 0)
            row.pct = UI.Text(row, 12, "dim", "RIGHT")
            row.pct:SetPoint("RIGHT", row.x, "LEFT", -6, 0)
            row.pct:SetWidth(46)
            row.price = UI.Text(row, 12, "text", "RIGHT")
            row.price:SetPoint("RIGHT", row.pct, "LEFT", -8, 0)
            row.name = UI.Text(row, 13, "text")
            row.name:SetPoint("LEFT", row.tag, "RIGHT", 10, 0)
            row.name:SetPoint("RIGHT", row.price, "LEFT", -6, 0)
            if row.name.SetWordWrap then row.name:SetWordWrap(false) end
            row.line = UI.HLine(row, "line", 0.6)
            row.line:SetPoint("BOTTOMLEFT", 0, 0)
            row.line:SetPoint("BOTTOMRIGHT", 0, 0)
        end,
        update = function(row, x)
            row.tag:Set(x.tag)
            UI.FitBits(row.name, FT.Name(x.id) or FT.ItemText(x.id, 30))   -- (a long name ends in "..." at any text size)
            row.price:SetText(Money(x.now))
            row.pct:SetText(x.dev and Pct(x.dev) or "")
            UI.SetTextColor(row.pct, PctColor(x.dev))
            row.x.id = x.id
        end,
        onClick = function(x) if x and x.id then FT.PeekItem(x.id) end end,
        onEnter = function(row, x) if x and x.id then UI.TipItem(row, x.id) end end,
    })
    right.list:SetPoint("TOPLEFT", PAD, -32)
    right.list:SetPoint("BOTTOMRIGHT", -PAD, 44)

    UI.OnSize(f, function(self, w)
        local rw = math.floor(w * 0.31)
        left:ClearAllPoints()
        left:SetPoint("TOPLEFT", 0, -(64 + 12))
        left:SetPoint("BOTTOMRIGHT", -(rw + 16), 0)
        right:ClearAllPoints()
        right:SetPoint("TOPRIGHT", 0, -(64 + 12))
        right:SetPoint("BOTTOMRIGHT", 0, 0)
        right:SetWidth(rw)
    end)
    return f
end

-- an item on the market by its name (the whole name first, then the start of one)
function I.FindItem(text)
    text = (text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return nil end
    local starts
    for _, r in ipairs(FT.Market and FT.Market.Rows and FT.Market.Rows() or {}) do
        local n = FT.Name(r.id)
        if n then
            local ln = n:lower()
            if ln == text then return r.id end
            if not starts and ln:sub(1, #text) == text then starts = r.id end
        end
    end
    return starts
end

function I.FillYours()
    local f = pages.yours
    if not (f and f:IsVisible()) then return end
    local rows, total, falling = I.Holdings()
    local listed = 0
    for _ in ipairs(FT.Owned and FT.Owned.List and FT.Owned.List() or {}) do listed = listed + 1 end
    f.top.value:SetText(FT.Money(math.floor(total), "gold"))
    local bits = { L["what your items are worth at today's prices"] }
    if falling > 0 then bits[#bits + 1] = string.format(falling == 1 and L["%d of them falling"] or L["%d of them falling"], falling) end
    bits[#bits + 1] = listed > 0 and string.format(L["%d listed"], listed) or L["nothing listed"]
    f.top.line:SetText(table.concat(bits, "  ·  "))
    if I.yoursAll == nil then I.yoursAll = true end -- (Update 188: all of it; a click on the last line leaves the quiet ones out)
    local shown, rest = {}, 0
    for _, x in ipairs(rows) do
        if x.say or I.yoursAll then shown[#shown + 1] = x else rest = rest + 1 end
    end
    if rest > 0 or I.yoursAll then
        local n = 0
        for _, x in ipairs(rows) do if not x.say then n = n + 1 end end
        if n > 0 then shown[#shown + 1] = { rest = n, all = n == #rows and n > 1 } end
    end
    f.left.list:SetEmptyText(L["Nothing in your bags, bank or mail has a price on the market yet."])
    f.left.list:SetItems(shown, true)
    -- the watchlist
    local E = FT.Engine
    local watch = {}
    for id in pairs(FT.db and FT.db.watch or {}) do
        local c = E and E.Call and E.Call(id)
        local now = (c and c.market and (c.market.vwap or c.market.now)) or FT.Price(id)
        local normal = c and c.market and c.market.normal
        local tag, m = I.Tag(c), c and c.market
        if tag == "NORMAL" then tag = m and I.Own(id, m.now or now, normal, m.vwap, c) or "HOLD" end
        watch[#watch + 1] = { id = id, c = c, tag = tag, now = now, dev = (now and normal and normal > 0) and (now / normal - 1) or nil }
    end
    local rank = { BUY = 0, CLOSE = 1, CHEAP = 2, FALLING = 3, ["HOLD OFF"] = 3, HELD = 3, RISKY = 4, HOLD = 5 }
    table.sort(watch, function(a, b)
        if rank[a.tag] ~= rank[b.tag] then return rank[a.tag] < rank[b.tag] end
        return (FT.Name(a.id) or "") < (FT.Name(b.id) or "")
    end)
    f.right.list:SetEmptyText(L["Nothing watched yet: + Add, or Watch on any item's card."])
    f.right.list:SetItems(watch, true)
end


---------------------------------------------------------------------------
-- Farm (split view, Jay's signed pictures): kind tags (MOBS, HERBS, MINING, SKIN, PATTERN), NEW (from the last spot
-- refresh) and ROUGH (Forever's own mobs, few kills recorded), "+ chase" where a rare drop isn't counted; gold an hour
-- as a range - the high is the spot to yourself, the low others on your loop (60% of it: Wolf can't see who's there;
-- an hour of your own sessions there replaces both). Hot right now counts what sold, never what's listed.
---------------------------------------------------------------------------
local FARM_KINDS = { { "all", "All" }, { "MOBS", "Mobs" }, { "HERBS", "Herbs" }, { "MINING", "Mining" }, { "SKIN", "Skinning" }, { "PATTERN", "Patterns" } }
local KIND_COLOR = { MOBS = "accent", HERBS = "up", MINING = "blue", SKIN = "orange", PATTERN = "purple" }
local LOW_SHARE = 0.6
local LOW_LEVELS = 10
local function FarmFloor()
    local lv = (FT.Me and FT.Me.FarmLevel and FT.Me.FarmLevel()) or (UnitLevel and UnitLevel("player")) or 60
    return lv >= 55 and 50000 or lv >= 40 and 20000 or 5000
end

local function FarmKind(x, hour)
    local sp = x.spot
    local need = sp.needs and sp.needs:match("^(%a+)")
    local top = x.rareParts and x.rareParts[1]
    if sp.kind == "mobs" and top and FT.ItemClass and FT.ItemClass(top.id) == 9 and (x.rare or 0) >= (hour or 0) then return "PATTERN" end
    if sp.kind == "nodes" then return need == "Mining" and "MINING" or "HERBS" end
    if need == "Skinning" then return "SKIN" end
    return "MOBS"
end

-- whose level the farms are for: Farm's "For", else the character you're on - a bank alt under 10 isn't who farms:
-- your highest then
local BANK_ALT = 10
function I.FarmFor()
    local Me = FT.Me
    if not Me then return nil end
    local lv = Me.FarmLevel and Me.FarmLevel()
    if lv then return lv end
    lv = Me.Level and Me.Level()
    if lv and lv < BANK_ALT and Me.MainLevel then return Me.MainLevel() end
    return lv
end
-- the lowest level the farms really start at (a lone early one aside: the third lowest)
function I.FarmFrom()
    local all = {}
    for _, x in ipairs(FT.Spots and FT.Spots.All() or {}) do
        local lo = x.spot.lv and tonumber(tostring(x.spot.lv):match("^(%d+)"))
        if lo then all[#all + 1] = lo end
    end
    table.sort(all)
    return all[3] or all[1]
end
-- (Update 187, the tab audit: Farm was an empty page under level 30) until then, what's worth picking up on the way: what
-- the zones of your level give, by what each sells for here today
local PICKUPS = {
    { 1, 14, { 2447, 765, 2449, 785, 2450, 2770, 2835, 2318, 2589 } },          -- Peacebloom ... Copper Ore, Light Leather, Linen
    { 15, 24, { 785, 2450, 2452, 2453, 3820, 3355, 2771, 2775, 2836, 2319, 2592 } }, -- Bruiseweed ... Tin and Silver Ore, Wool
    { 25, 60, { 3355, 3356, 3357, 3818, 3821, 2772, 2776, 2838, 4234, 4306 } }, -- Kingsblood ... Iron and Gold Ore, Silk
}
function I.PickUps(lv)
    local out = {}
    for _, b in ipairs(PICKUPS) do
        if lv >= b[1] and lv <= b[2] then
            for _, id in ipairs(b[3]) do
                local p = FT.Price(id)
                local s = FT.Sales and FT.Sales.Rate and FT.Sales.Rate(id)
                if p and p > 0 and (s and s.perDay or 0) >= 20 then out[#out + 1] = { id = id, price = p } end
            end
        end
    end
    table.sort(out, function(a, b) return a.price > b.price end)
    return out
end
function I.PickUpText(lv)
    local bits = {}
    for i, x in ipairs(I.PickUps(lv)) do
        if i > 5 then break end
        bits[#bits + 1] = FT.C("text", FT.Name(x.id) or "?") .. " " .. Money(x.price)
    end
    if #bits == 0 then return "" end
    return "\n\n" .. FT.C("accent", L["Worth picking up at your level, each:"]) .. "\n" .. table.concat(bits, "\n")
        .. "\n\n" .. L["Sell them at the auction house, not to a vendor."]
end
local function NoSpot()
    local lv, from = I.FarmFor(), I.FarmFrom()
    if lv and from and lv + 2 < from then
        return string.format(L["Nothing here pays at level %d yet: most farms start around level %d. Every spot › shows them."], lv, from) .. I.PickUpText(lv)
    end
    return L["No spot for that here: every spot › shows the rest."]
end

-- the spots: for your levels (and worth the trip), or every spot
function I.FarmRows()
    local S = FT.Spots
    if not S then return {}, 0 end
    -- (Update 187, the check-up: a level 12 saw level 56 farms under "for your levels") the character you're on, unless
    -- Farm's "For" picked another
    local lv = I.FarmFor()
    local floor = FarmFloor()
    local out, newN = {}, 0
    for _, x in ipairs(I.farmAll and S.All() or S.List()) do
        local sp = x.spot
        local hour, missing = S.Hour(x)
        local skip = false
        if not I.farmAll then
            if lv and x.hi and x.hi < lv - LOW_LEVELS then skip = true end
            local lo = sp.lv and tonumber(tostring(sp.lv):match("^(%d+)"))
            if lv and lo and lo > lv + 2 then skip = true end
            if not missing and hour < floor then skip = true end
        end
        -- (Update 160: the farm scout refreshes daily, FT.SPOTS_REFRESH a UTC day - a find is new for three days)
        local isNew = sp.added and FT.SPOTS_REFRESH and FT.SPOTS_REFRESH - sp.added >= 0 and FT.SPOTS_REFRESH - sp.added <= 3
        if isNew then newN = newN + 1 end
        if not skip then
            local kind = FarmKind(x, hour)
            local yours = S.Yours(x)
            local mine = yours and yours.secs and yours.secs >= 3600 and yours.perHour or nil
            local high = mine or hour
            out[#out + 1] = { x = x, sp = sp, kind = kind, high = high, low = mine or high * LOW_SHARE, mine = mine, yours = yours,
                missing = missing, new = isNew, rough = sp.rough, chase = kind ~= "PATTERN" and x.rareParts and x.rareParts[1] and (x.rare or 0) >= 10000 }
        end
    end
    table.sort(out, function(a, b) return a.high > b.high end)
    return out, newN
end

local function Gold(c) return FT.Money(math.floor((c or 0) / 10000 + 0.5) * 10000, "gold") end
local function Range(r)
    if r.mine then return Gold(r.mine) end
    local lo, hi = math.floor(r.low / 10000 + 0.5), math.floor(r.high / 10000 + 0.5)
    if hi <= lo then return Gold(r.high) end
    return FT.Num(lo) .. "–" .. Gold(r.high)
end

-- the world map at a zone (Wolf has no spot coordinates in game: the zone, no pin)
function I.OpenZoneMap(zone)
    if not (zone and C_Map and C_Map.GetMapChildrenInfo) then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    local want = (L[zone] or zone):lower()
    for _, root in ipairs({ 947, 1414, 1415 }) do
        local ok, kids = pcall(C_Map.GetMapChildrenInfo, root, Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3, true)
        for _, m in ipairs(ok and kids or {}) do
            if m.name and m.name:lower() == want then
                if WorldMapFrame then
                    if not WorldMapFrame:IsShown() and ShowUIPanel then ShowUIPanel(WorldMapFrame) end
                    if WorldMapFrame.SetMapID then WorldMapFrame:SetMapID(m.mapID) end
                    return true
                end
            end
        end
    end
    return false
end

-- (Update 160) the newest drop worth a look: first listed this week, a mob drops it (Wolf's sources), sold the most
-- gold - "NEW: Recipe: Flank au Poivre, about 50g · Ghostfang Alpha drops it (1 kill recorded)"; nil: none
function I.FreshLead()
    local F = FT.Feed
    if not (F and F.FreshList) then return nil end
    for _, x in ipairs(F.FreshList()) do
        local _, best = F.FreshWords(x.id)
        if best then
            return FT.C("blue", L["NEW"] .. ": ") .. FT.C("text", (FT.Name(x.id) or "?") .. ", " .. string.format(L["about %s"], Gold(x.avg)))
                .. FT.C("dim", "  ·  " .. F.DropPhrase(best))
        end
    end
    return nil
end

local function BuildFarm(p)
    local f = CreateFrame("Frame", nil, p)
    f:SetAllPoints()
    local box = UI.Panel(f, "bg1", "line")
    box:SetAllPoints()
    local opts = {}
    for _, k in ipairs(FARM_KINDS) do opts[#opts + 1] = { k[1], L[k[2]] } end
    f.kind = UI.Segmented(box, opts, function(v) I.farmKind = v; I.FillFarm() end, 22)
    f.kind:SetPoint("TOPLEFT", PAD, -12)
    f.levels = UI.Button(box, "", 160, 20, "ghost", function() I.farmAll = not I.farmAll; I.farmPick = nil; I.FillFarm() end)
    f.levels:SetPoint("TOPRIGHT", -PAD + 6, -12)
    -- hot right now
    local hot = CreateFrame("Frame", nil, box)
    f.hot = hot
    hot:SetPoint("TOPLEFT", PAD, -42)
    hot:SetPoint("TOPRIGHT", -PAD, -42)
    hot:SetHeight(34)
    UI.Fill(hot, "orange", 0.05)
    UI.Border(hot, "accent", 0.35)
    hot.label = Label(hot, L["HOT RIGHT NOW"])
    hot.label:SetPoint("LEFT", 12, 0)
    hot.newSpots = UI.Button(hot, "", 180, 20, "ghost", function() I.farmNewOnly = not I.farmNewOnly; I.FillFarm() end)
    hot.newSpots:SetPoint("RIGHT", -6, 0)
    hot.text = UI.Text(hot, 12, "text")
    hot.text:SetPoint("LEFT", hot.label, "RIGHT", 12, 0)
    hot.text:SetPoint("RIGHT", hot.newSpots, "LEFT", -10, 0)
    if hot.text.SetWordWrap then hot.text:SetWordWrap(false) end
    -- the list
    f.list = UI.List(box, {
        rowHeight = UI.RowH(28),
        setup = function(row)
            row.sel = UI.Tex(row, "BACKGROUND", "accent", 0)
            row.sel:SetAllPoints()
            row.edge = UI.Border(row, "accent", 0)
            row.tag = Chip(row, 62)
            row.tag:SetPoint("LEFT", 6, 0)
            row.range = UI.Text(row, 12, "text", "RIGHT")
            row.range:SetPoint("RIGHT", -6, 0)
            row.range:SetWidth(76)
            row.rough = Chip(row, 50, 16)
            row.rough:SetPoint("RIGHT", row.range, "LEFT", -10, 0)
            row.new = Chip(row, 40, 16)
            row.new:SetPoint("RIGHT", row.rough, "LEFT", -8, 0)
            row.chase = UI.Text(row, 11, "purple", "RIGHT")
            row.chase:SetPoint("RIGHT", row.new, "LEFT", -8, 0)
            row.name = UI.Text(row, 13, "text")
            row.name:SetPoint("LEFT", row.tag, "RIGHT", 10, 0)
            row.name:SetPoint("RIGHT", row.chase, "LEFT", -8, 0)
            if row.name.SetWordWrap then row.name:SetWordWrap(false) end
            row.line = UI.HLine(row, "line", 0.5)
            row.line:SetPoint("BOTTOMLEFT", 0, 0)
            row.line:SetPoint("BOTTOMRIGHT", 0, 0)
        end,
        update = function(row, r)
            local sel = I.farmPick == r.sp.n
            UI.SetTexColor(row.sel, "accent", sel and 0.10 or 0)
            if row.SetBorderColor then row:SetBorderColor("accent", sel and 0.6 or 0) end
            row.tag:Set(r.kind, KIND_COLOR[r.kind])
            UI.FitBits(row.name, (L[r.sp.n] or r.sp.n) .. FT.C("dim", "  " .. (L[r.sp.zone] or r.sp.zone) .. " · " .. r.sp.lv))
            row.new:SetShown(r.new and true or false)
            row.new:Set("NEW", "blue")
            row.rough:SetShown(r.rough and true or false)
            row.rough:Set("ROUGH", "dim")
            -- (the badges sit from the right: a missing one leaves no gap)
            row.new:ClearAllPoints()
            row.new:SetPoint("RIGHT", r.rough and row.rough or row.range, "LEFT", r.rough and -8 or -10, 0)
            row.chase:ClearAllPoints()
            row.chase:SetPoint("RIGHT", r.new and row.new or (r.rough and row.rough or row.range), "LEFT", -8, 0)
            row.chase:SetText(r.chase and L["+ chase"] or "")
            row.range:SetText(Range(r))
            UI.SetTextColor(row.range, r.missing and "dim" or "text")
        end,
        onClick = function(r) I.farmPick = r.sp.n; I.FillFarm() end,
    })
    -- the right: the picks, or the picked spot's card
    local side = CreateFrame("Frame", nil, box)
    f.side = side
    side.rule = UI.Tex(box, "ARTWORK", "line", 1)
    side.rule:SetWidth(1)
    side.title = Label(side, L["PICKED"])
    side.title:SetPoint("TOPLEFT", 0, 0)
    side.back = UI.Button(side, L["‹ back to the picks"], 120, 18, "ghost", function() I.farmPick = nil; I.FillFarm() end)
    side.back:SetPoint("TOPRIGHT", 0, 3)
    side.picks = {}
    for i = 1, 5 do
        local c = CreateFrame("Button", nil, side)
        c:SetHeight(58)
        UI.Fill(c, "bg0", 0.5)
        UI.Border(c, "accent", 0.45)
        c.tag = Chip(c, 62)
        c.tag:SetPoint("TOPLEFT", 10, -10)
        c.range = UI.Text(c, 15, "up", "RIGHT")
        c.range:SetPoint("TOPRIGHT", -10, -10)
        c.name = UI.Text(c, 14, "text")
        c.name:SetPoint("LEFT", c.tag, "RIGHT", 10, 0)
        c.name:SetPoint("RIGHT", c.range, "LEFT", -8, 0)
        if c.name.SetWordWrap then c.name:SetWordWrap(false) end
        c.line = UI.Text(c, 11, "dim")
        c.line:SetPoint("BOTTOMLEFT", 10, 9)
        c.line:SetPoint("RIGHT", -10, 0)
        c:SetScript("OnClick", function(self) if self.n then I.farmPick = self.n; I.FillFarm() end end)
        side.picks[i] = c
    end
    side.empty = UI.Text(side, 12, "dim")
    side.empty:SetPoint("TOPLEFT", 0, -28)
    side.empty:SetPoint("RIGHT", 0, 0)
    if side.empty.SetWordWrap then side.empty:SetWordWrap(true) end
    -- the card
    local card = CreateFrame("Frame", nil, side)
    side.card = card
    card:SetPoint("TOPLEFT", 0, -20)
    card:SetPoint("BOTTOMRIGHT", 0, 0)
    card.tag = Chip(card, 62)
    card.tag:SetPoint("TOPLEFT", 0, -6)
    card.new = Chip(card, 40, 16)
    card.new:SetPoint("TOPRIGHT", 0, -6)
    card.new:Set("NEW", "blue")
    card.name = UI.Text(card, 17, "text")
    card.name:SetPoint("TOPLEFT", card.tag, "TOPRIGHT", 10, 2)
    card.name:SetPoint("RIGHT", card.new, "LEFT", -8, 0)
    card.where = UI.Text(card, 11, "dim")
    card.where:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -3)
    card.where:SetPoint("RIGHT", 0, 0)
    card.hourLabel = Label(card, L["AN HOUR, TODAY'S PRICES"], 10)
    card.hourLabel:SetPoint("TOPLEFT", 0, -50)
    card.hour = UI.Text(card, 22, "up")
    card.hour:SetPoint("TOPLEFT", card.hourLabel, "BOTTOMLEFT", 0, -4)
    card.hourNote = UI.Text(card, 11, "dim")
    card.hourNote:SetPoint("TOPLEFT", card, "TOPLEFT", 180, -50)
    card.hourNote:SetPoint("RIGHT", 0, 0)
    if card.hourNote.SetWordWrap then card.hourNote:SetWordWrap(true) end
    card.whatLabel = UI.Text(card, 10, "dim")
    card.parts = {}
    for i = 1, 6 do
        local r = CreateFrame("Frame", nil, card)
        r:SetHeight(30)
        r.name = UI.Text(r, 12, "text")
        r.name:SetPoint("LEFT", 0, 0)
        r.gold = UI.Text(r, 12, "text", "RIGHT")
        r.gold:SetPoint("RIGHT", 0, 0)
        r.gold:SetWidth(56)
        r.each = UI.Text(r, 11, "dim", "RIGHT")
        r.each:SetPoint("RIGHT", r.gold, "LEFT", -10, 0)
        r.each:SetWidth(96)
        r.n = UI.Text(r, 11, "dim", "RIGHT")
        r.n:SetPoint("RIGHT", r.each, "LEFT", -8, 0)
        r.n:SetWidth(64)
        r.name:SetPoint("RIGHT", r.n, "LEFT", -8, 0)
        if r.name.SetWordWrap then r.name:SetWordWrap(false) end
        r.line = UI.HLine(r, "line", 0.5)
        r.line:SetPoint("BOTTOMLEFT", 0, 0)
        r.line:SetPoint("BOTTOMRIGHT", 0, 0)
        card.parts[i] = r
    end
    card.chaseLabel = UI.Text(card, 10, "purple")
    card.chaseLabel:SetText(L["CHASE  ·  NOT COUNTED ABOVE"])
    card.chase = {}
    for i = 1, 3 do
        local r = CreateFrame("Frame", nil, card)
        r:SetHeight(28)
        r.name = UI.Text(r, 12, "text")
        r.name:SetPoint("LEFT", 0, 0)
        r.each = UI.Text(r, 12, "text", "RIGHT")
        r.each:SetPoint("RIGHT", 0, 0)
        r.each:SetWidth(70)
        r.odds = UI.Text(r, 11, "dim", "RIGHT")
        r.odds:SetPoint("RIGHT", r.each, "LEFT", -10, 0)
        r.odds:SetWidth(120)
        r.name:SetPoint("RIGHT", r.odds, "LEFT", -8, 0)
        if r.name.SetWordWrap then r.name:SetWordWrap(false) end
        card.chase[i] = r
    end
    card.whoLabel = UI.Text(card, 10, "dim")
    card.whoLabel:SetText(L["WHO'S FARMED IT"])
    card.who = UI.Text(card, 12, "muted")
    card.note = UI.Text(card, 11, "dim")
    if card.note.SetWordWrap then card.note:SetWordWrap(true) end
    card.session = UI.Button(card, L["Start a session here"], 10, 30, "default", function()
        local S = FT.Session
        if not S then return end
        if FT.db.session and not FT.db.session.auto then S.Stop() else S.Start() end
        I.FillFarm()
    end)
    card.map = UI.Button(card, L["Map ›"], 64, 30, "default", function(self)
        if not I.OpenZoneMap(self.zone) then self:SetLabel(L["Map: not here"]) end
    end)
    card.map:SetPoint("BOTTOMRIGHT", 0, 0)
    card.session:SetPoint("BOTTOMLEFT", 0, 0)
    card.session:SetPoint("BOTTOMRIGHT", card.map, "BOTTOMLEFT", -8, 0)

    UI.OnSize(box, function(self, w)
        local lw = math.floor((w - 2 * PAD) * 0.57)
        f.list:ClearAllPoints()
        f.list:SetPoint("TOPLEFT", PAD, -84)
        f.list:SetPoint("BOTTOMLEFT", PAD, 12)
        f.list:SetWidth(lw)
        side.rule:ClearAllPoints()
        side.rule:SetPoint("TOPLEFT", self, "TOPLEFT", PAD + lw + 16, -88)
        side.rule:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", PAD + lw + 16, 12)
        side:ClearAllPoints()
        side:SetPoint("TOPLEFT", self, "TOPLEFT", PAD + lw + 32, -84)
        side:SetPoint("BOTTOMRIGHT", -PAD, 12)
    end)
    FT.On("FT_SESSION_CHANGED", function() if f:IsVisible() and I.farmPick then I.FillFarm() end end)
    return f
end

local function FillFarmCard(card, r)
    local sp, x = r.sp, r.x
    card.tag:Set(r.kind, KIND_COLOR[r.kind])
    card.new:SetShown(r.new and true or false)
    card.name:SetText(L[sp.n] or sp.n)
    local bits = { L[sp.zone] or sp.zone, string.format(L["level %s"], sp.lv) }
    if sp.needs then bits[#bits + 1] = (r.missing and FT.C("orange", L["needs"] .. " " .. sp.needs)) or (L["needs"] .. " " .. sp.needs) end
    card.where:SetText(table.concat(bits, " · "))
    card.hour:SetText(Range(r))
    UI.SetTextColor(card.hour, r.missing and "dim" or "up")
    card.hourNote:SetText(r.mine and string.format(L["your own sessions here: %s an hour over %s"], Gold(r.mine), FT.Duration and FT.Duration(r.yours.secs) or "")
        or L["low: others on your loop · high: the spot to yourself. Wolf can't see who's there; your own sessions replace this."])
    -- what an hour is
    local per = sp.kind == "nodes" and string.format(L["%d nodes an hour"], sp.kph) or string.format(L["%d kills an hour"], sp.kph)
    card.whatLabel:SetText(L["WHAT AN HOUR IS"] .. "  ·  " .. per)
    local y = -112
    card.whatLabel:ClearAllPoints()
    card.whatLabel:SetPoint("TOPLEFT", card, "TOPLEFT", 0, y)
    y = y - 16
    local parts = {}
    for _, pt in ipairs(x.parts or {}) do parts[#parts + 1] = pt end
    if sp.kind == "mobs" and (x.coin or 0) >= 10000 then parts[#parts + 1] = { coin = true, v = x.coin } end
    if not r.missing and sp.kind == "mobs" and (x.skin or 0) > 0 and FT.Me and FT.Me.FarmHas and FT.Me.FarmHas("Skinning") then
        for _, pt in ipairs(x.skinParts or {}) do parts[#parts + 1] = pt end
    end
    table.sort(parts, function(a, b) return a.v > b.v end)
    local shown = 0
    for i, row in ipairs(card.parts) do
        local pt = parts[i]
        row:SetShown(pt ~= nil and pt.v >= 5000)
        if pt and pt.v >= 5000 then
            shown = shown + 1
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", card, "TOPLEFT", 0, y)
            row:SetPoint("RIGHT", card, "RIGHT", 0, 0)
            if pt.coin then
                row.name:SetText(L["Coin"])
                row.n:SetText("")
                row.each:SetText("")
            else
                row.name:SetText(FT.Name(pt.id) or FT.ItemText(pt.id, 30))
                row.n:SetText(string.format(L["%s/hour"], pt.n >= 10 and FT.Num(math.floor(pt.n + 0.5)) or string.format("%.1f", pt.n)))
                row.each:SetText(pt.n > 0 and (Money(pt.v / pt.n) .. FT.C("dim", " " .. L["each"])) or "")
            end
            row.gold:SetText(Gold(pt.v))
            y = y - 31
        end
    end
    -- the chase
    local rare = x.rareParts or {}
    card.chaseLabel:SetShown(#rare > 0)
    if #rare > 0 then
        card.chaseLabel:ClearAllPoints()
        card.chaseLabel:SetPoint("TOPLEFT", card, "TOPLEFT", 0, y - 8)
        y = y - 24
    end
    for i, row in ipairs(card.chase) do
        local c = rare[i]
        row:SetShown(c ~= nil)
        if c then
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", card, "TOPLEFT", 0, y)
            row:SetPoint("RIGHT", card, "RIGHT", 0, 0)
            row.name:SetText(FT.C("purple", "• ") .. (FT.Name(c.id) or FT.ItemText(c.id, 30)))
            row.odds:SetText(c.per and c.per > 0 and string.format(L["about 1 in %s kills"], FT.Num(math.floor(1 / c.per + 0.5))) or "")
            row.each:SetText(Gold(c.each))
            y = y - 29
        end
    end
    -- who's farmed it: your own sessions (other Wolfs' sessions aren't shared yet)
    card.whoLabel:ClearAllPoints()
    card.whoLabel:SetPoint("TOPLEFT", card, "TOPLEFT", 0, y - 10)
    card.who:ClearAllPoints()
    card.who:SetPoint("TOPLEFT", card.whoLabel, "BOTTOMLEFT", 0, -5)
    card.who:SetPoint("RIGHT", card, "RIGHT", 0, 0)
    local yours = r.yours
    card.who:SetText(yours and string.format(L["You: %s an hour over %s (%d sessions)"], Gold(yours.perHour), FT.Duration and FT.Duration(yours.secs) or "", yours.n or 1)
        or L["You: no sessions here yet"])
    card.note:ClearAllPoints()
    card.note:SetPoint("TOPLEFT", card.who, "BOTTOMLEFT", 0, -10)
    card.note:SetPoint("RIGHT", card, "RIGHT", 0, 0)
    local note = L[sp.note] or sp.note or ""
    if r.kind == "PATTERN" then note = L["A pattern farm: most of its gold is the chase, so an hour here is streaky."] .. " " .. note end
    -- (Update 160) its best drop falling since it was found: others are farming it too
    local crowd = FT.Spots.Crowded and FT.Spots.Crowded(r)
    if crowd then note = FT.C("orange", crowd) .. " " .. note end
    card.note:SetText(note)
    local on = FT.db and FT.db.session and not FT.db.session.auto
    card.session:SetLabel(on and L["Stop the session"] or L["Start a session here"])
    card.map.zone = sp.zone
    card.map:SetLabel(L["Map ›"])
end

function I.FillFarm()
    local f = pages.farm
    if not (f and f:IsVisible()) then return end
    local kind = I.farmKind or "all"
    f.kind:SetValue(kind)
    f.levels:SetLabel(I.farmAll and (L["every spot"] .. FT.C("dim", " · ") .. L["for your levels ›"]) or (FT.C("dim", L["for your levels"] .. " · ") .. L["every spot ›"]))
    f.levels:FitText(16) -- (Update 137: as wide as its words, at every text size)
    local all, newN = I.FarmRows()
    local rows = {}
    for _, r in ipairs(all) do
        if (kind == "all" or r.kind == kind) and (not I.farmNewOnly or r.new) then rows[#rows + 1] = r end
    end
    -- hot right now: on what sold
    local H = FT.Hot
    local list = H and H.List and H.List() or {}
    local hotText
    if #list > 0 then
        local h = list[1]
        local w = h.what and h.what[1]
        hotText = FT.C("up", (h.who and h.who.name or "?") .. (w and (": " .. (FT.Name(w.id) or "?") .. " " .. Pct(w.rise)) or ""))
            .. FT.C("dim", "  ·  " .. string.format(L["about %s an hour, usually %s"], Gold(h.now), Gold(h.usual)))
            .. (#list > 1 and FT.C("dim", "  ·  " .. string.format(L["+%d more"], #list - 1)) or "")
    else
        hotText = L["nothing's jumped on real sales today"] .. FT.C("dim", "   " .. L["(what sold, not what's listed)"])
    end
    -- (Update 160) a new drop: the item first listed this week that sold the most gold and a mob drops - first, ahead
    -- of what jumped (nothing new: as before)
    local lead = I.FreshLead and I.FreshLead()
    if lead then hotText = lead .. (#list > 0 and (FT.C("dim", "   ·   ") .. hotText) or "") end
    f.hot.text:SetText(hotText)
    f.hot.newSpots:SetShown(newN > 0)
    f.hot.newSpots:SetLabel(I.farmNewOnly and L["every spot ›"] or string.format(newN == 1 and L["%d new spot from the refresh"] or L["%d new spots from the refresh"], newN))
    f.hot.newSpots:FitText(16) -- (Update 137: as wide as its words, at every text size)
    f.list:SetEmptyText((NoSpot():gsub("\n.*$", ""))) -- (the picks' side has the rest)
    f.list:SetItems(rows, true)
    local picked
    for _, r in ipairs(all) do if r.sp.n == I.farmPick then picked = r end end
    if I.farmPick and not picked then I.farmPick = nil end
    local side = f.side
    side.card:SetShown(picked ~= nil)
    side.back:SetShown(picked ~= nil)
    if picked then
        side.title:SetText(L["PICKED"])
        for _, c in ipairs(side.picks) do c:Hide() end
        side.empty:Hide()
        FillFarmCard(side.card, picked)
        return
    end
    side.title:SetText(I.FarmFor() and string.format(L["WOLF'S PICKS  ·  FOR LEVEL %d"], I.FarmFor()) or L["WOLF'S PICKS"])
    local y = -22
    local n = 0
    for _, r in ipairs(rows) do
        if not r.missing then
            n = n + 1
            local c = side.picks[n]
            if not c then break end
            c.n = r.sp.n
            c:ClearAllPoints()
            c:SetPoint("TOPLEFT", side, "TOPLEFT", 0, y)
            c:SetPoint("RIGHT", side, "RIGHT", 0, 0)
            c.tag:Set(r.kind, KIND_COLOR[r.kind])
            c.name:SetText(L[r.sp.n] or r.sp.n)
            c.range:SetText(Range(r))
            c.line:SetText((L[r.sp.zone] or r.sp.zone) .. " · " .. r.sp.lv .. (r.new and ("  ·  " .. FT.C("blue", L["NEW"])) or "")
                .. (r.chase and ("  ·  " .. FT.C("purple", L["+ chase"])) or ""))
            c:Show()
            y = y - 66
        end
    end
    for i = n + 1, #side.picks do side.picks[i]:Hide() end
    side.empty:SetShown(n == 0)
    side.empty:SetText(NoSpot())
end

---------------------------------------------------------------------------
-- (Update 170, Jay's signed Crates mock-up) Crates: moved here from the Reputation tab (which went) - where you stand
-- at the camp, the cheapest Favor today with a button for what you're missing, then every crate, cheapest Favor first
-- (FT.CratesView, Extra\Logic8.lua)
---------------------------------------------------------------------------
local function BuildCrates(p)
    local f = CreateFrame("Frame", nil, p)
    f:SetAllPoints()
    local camp = UI.Panel(f, "bg1", "line")
    camp:SetPoint("TOPLEFT", 0, 0)
    camp:SetPoint("TOPRIGHT", 0, 0)
    camp:SetHeight(54)
    camp.lab = UI.Text(camp, 10, "dim")
    camp.lab:SetPoint("TOPLEFT", PAD, -10)
    camp.lab:SetText(L["The camp"])
    camp.stand = UI.Text(camp, 15, "text")
    camp.stand:SetPoint("TOPLEFT", camp.lab, "BOTTOMLEFT", 0, -4)
    camp.track = UI.RoundTex(camp, "ARTWORK", "bg2", 1)
    camp.track:SetHeight(10)
    camp.track:SetPoint("LEFT", camp, "LEFT", 130, 6)
    camp.track:SetPoint("RIGHT", camp, "RIGHT", -PAD, 6)
    camp.fill = UI.RoundTex(camp, "OVERLAY", "accent", 0.9)
    camp.fill:SetHeight(10)
    camp.fill:SetPoint("LEFT", camp.track.base or camp.track, "LEFT")
    camp.line = UI.Text(camp, 10, "dim")
    camp.line:SetPoint("TOPLEFT", camp.track.base or camp.track, "BOTTOMLEFT", 0, -6)
    camp.line:SetPoint("RIGHT", camp, "RIGHT", -PAD, 0)
    f.camp = camp
    local card = CreateFrame("Frame", nil, f)
    card:SetPoint("TOPLEFT", 0, -66)
    card:SetPoint("TOPRIGHT", 0, -66)
    card:SetHeight(76)
    card.bg = UI.RoundTex(card, "BACKGROUND", "bg2", 1)
    card.bg:SetAllPoints()
    UI.Border(card, "accent", 0.9)
    card.lab = UI.Text(card, 10, "accent")
    card.lab:SetPoint("TOPLEFT", PAD, -12)
    card.lab:SetText(L["CHEAPEST FAVOR TODAY"])
    card.name = UI.Text(card, 17, "text")
    card.name:SetPoint("TOPLEFT", card.lab, "BOTTOMLEFT", 0, -4)
    card.line = UI.Text(card, 11, "muted")
    card.line:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -4)
    card.buy = UI.Button(card, L["+ Buy list"], 10, 26, "primary", function(self)
        local x = self.x
        if x and FT.Shop and FT.Shop.Add and FT.Shop.Add(x.id, x.qty, x.unit and math.floor(x.unit * 1.05) or nil, true) then
            self:SetLabel(L["On the Buy list"])
            self:FitText(26)
        end
    end)
    card.buy:SetPoint("RIGHT", -PAD, 0)
    card.per = UI.Text(card, 20, "up", "RIGHT")
    card.per:SetPoint("RIGHT", card.buy, "LEFT", -18, -6)
    card.perLab = UI.Text(card, 10, "dim", "RIGHT")
    card.perLab:SetPoint("BOTTOMRIGHT", card.per, "TOPRIGHT", 0, 3)
    card.perLab:SetText(L["a Favor costs"])
    for _, t in ipairs({ card.name, card.line }) do
        t:SetPoint("RIGHT", card, "RIGHT", -260, 0)
        if t.SetWordWrap then t:SetWordWrap(false) end
    end
    f.card = card
    local holder = CreateFrame("Frame", nil, f)
    holder:SetPoint("TOPLEFT", -8, -(66 + 76 + 2))
    holder:SetPoint("BOTTOMRIGHT", 8, 0)
    f.list = FT.CratesView and FT.CratesView.Build(holder)
    return f
end

function I.FillCrates()
    local f = pages.crates
    if not f then return end
    local R = FT.Reps
    local total, st = 0, 0
    if R and R.Standing then total, st = R.Standing() end
    local AT, NAMES = R and R.AT or { [0] = 0, 3000, 9000, 21000, 42000 }, R and R.STAND or {}
    local lo, hi = AT[st] or 0, AT[math.min(4, st + 1)] or 42000
    f.camp.stand:SetText(L[NAMES[st] or "Neutral"])
    local w = f.camp.track:GetWidth() or 0
    local share = st >= 4 and 1 or math.max(0, math.min(1, (total - lo) / math.max(1, hi - lo)))
    f.camp.fill:SetShown(w > 0 and share > 0)
    if w > 0 then f.camp.fill:SetWidth(math.max(1, w * share)) end
    f.camp.line:SetText(st >= 4 and L["Exalted: the Pack Kodo is yours to buy with Favor"]
        or string.format(L["%s / %s to %s  ·  Exalted: the Pack Kodo"], FT.Num(total - lo), FT.Num(hi - lo), L[NAMES[st + 1] or "Exalted"]))
    -- the cheapest Favor: the crate whose cheapest fill makes a Favor cost least
    local best
    for _, r in ipairs(FT.Crates and FT.Crates.Rows() or {}) do
        if r.perFavor and r.cheapest and (not best or r.perFavor < best.perFavor) then best = r end
    end
    local card = f.card
    for _, t in ipairs({ card.name, card.line, card.per, card.perLab, card.buy }) do t:SetShown(best ~= nil) end
    if best then
        local c = best.cheapest
        UI.FitBits(card.name, L[best.name] .. FT.C("dim", "  ·  ") .. FT.Num(c.qty) .. " " .. (FT.Name(c.id) or FT.ItemText(c.id, 30)))
        local miss = math.max(0, c.qty - (best.held or 0))
        UI.FitBits(card.line, string.format(L["%s at your house today for %d Favor"], FT.Money(math.floor(c.cost), "short"), best.favor)
            .. ((best.held or 0) > 0 and ("  ·  " .. string.format(L["you hold %s"], FT.Num(best.held))) or ""))
        card.per:SetText(FT.Money(math.floor(best.perFavor), "short"))
        card.buy.x = miss > 0 and { id = c.id, qty = miss, unit = c.unit } or nil
        card.buy:SetShown(miss > 0)
        card.buy:SetLabel(FT.Shop and FT.Shop.Has and FT.Shop.Has(c.id) and L["On the Buy list"] or string.format(L["Add %s to the Buy list"], FT.Num(miss)))
        card.buy:FitText(26)
    else
        card.name:Show()
        card.name:SetText(FT.C("dim", L["No crate fills with prices yet: they come with the next price update."]))
    end
    if FT.CratesView then FT.CratesView.Show(true) end
end

---------------------------------------------------------------------------
-- The view: one of the five, the hint beside the section bar
---------------------------------------------------------------------------
local HINT = {
    dips = "Clean buys the price study backs, and what's held back.",
    level = "What the leveling routes burn: what to act on first.",
    raiders = "What raiders buy for raid night, and when to sell: before it.",
    yours = "What you hold and watch, with the market's call on each.",
    farm = "Where to farm, and what an hour there is worth at today's prices.",
    events = "Every event pick: buy before the event, sell into it.",
    crates = "Fill a Waylaid Crate and hand it in at the camp: Favor buys recipes, receipts and a mount.",
}
local filled -- (the page filled this frame, by Show)
local FILL = {
    dips = function() FillDips(pages.dips) end,
    level = function() I.FillLevelers() end,
    raiders = function() I.FillRaiders() end,
    yours = function() I.FillYours() end,
    farm = function() I.FillFarm() end,
    -- (Update 151) the home and the Events page: UI\TabEvents.lua
    home = function() if FT.InvestHome then FT.InvestHome.Fill(pages.home) end end,
    events = function() if FT.InvestHome then FT.InvestHome.Fill(pages.events) end end,
    crates = function() I.FillCrates() end,
}

function I.Build(p)
    view:SetParent(p)
    view:SetPoint("TOPLEFT", 8, -40)
    view:SetPoint("BOTTOMRIGHT", -8, 8)
    view:Hide()
    view.hint = UI.Text(p, 12, "dim")
    view.hint:Hide()
    local body = CreateFrame("Frame", nil, view)
    body:SetAllPoints()
    pages.dips = BuildDips(body)
    pages.level = BuildLevelers(body)
    pages.raiders = BuildRaiders(body)
    pages.yours = BuildYours(body)
    pages.farm = BuildFarm(body)
    pages.crates = BuildCrates(body)
    if FT.InvestHome then
        pages.home = FT.InvestHome.Build(body)
        pages.events = FT.InvestHome.Build(body, true)
    end
    for _, pg in pairs(pages) do pg:Hide() end
    view:HookScript("OnShow", function()
        if FT.Brain and FT.Brain.WantWarm then FT.Brain.WantWarm() end -- (Update 171: Levelers read ahead from here on)
        if I.lane then I.Show(I.lane) end
    end)
    view:HookScript("OnHide", function() view.hint:Hide() end)
    FT.On("FT_INVEST_READY", function() if view:IsVisible() and (I.lane == "dips" or I.lane == "home") then FILL[I.lane]() end end)
    FT.On("FT_PRICES_CHANGED", function() if view:IsVisible() and (I.lane == "home" or I.lane == "events") then FT.Debounce("investHome", 1, FILL[I.lane]) end end)
    FT.On("FT_ITEMS_LOADED", function() if view:IsVisible() and (I.lane == "home" or I.lane == "events") then FT.Debounce("investHome", 0.5, FILL[I.lane]) end end)
    FT.On("FT_READ_CHANGED", function() if view:IsVisible() and I.lane == "dips" then FT.Debounce("investFill", 1, FILL.dips) end end)
    FT.On("FT_HOT_READY", function() if view:IsVisible() and I.lane == "farm" then I.FillFarm() end end)
    FT.On("FT_PRICES_CHANGED", function() if view:IsVisible() and I.lane == "farm" then FT.Debounce("investFarm", 1, I.FillFarm) end end)
    FT.On("FT_WATCH_CHANGED", function() if view:IsVisible() and I.lane == "yours" then FT.Debounce("investYours", 0.2, I.FillYours) end end)
    FT.On("FT_GROUPS_CHANGED", function() if view:IsVisible() and I.lane then FT.Debounce("investFill", 1, function() I.Show(I.lane) end) end end)
    return view
end

function I.Show(lane)
    I.lane = lane
    if not view:IsShown() then return end
    for k, pg in pairs(pages) do pg:SetShown(k == lane) end
    -- (Update 172, Jay's Invest A) the section bar on Home too: Home is a tab like the rest (it had none, and its
    -- tiles were the only way around - Jay: "you can't really get to the home page")
    local home = lane == "home"
    if T.viewSeg then T.viewSeg:Show() end
    view:ClearAllPoints()
    view:SetPoint("TOPLEFT", 8, -40)
    view:SetPoint("BOTTOMRIGHT", -8, 8)
    view.hint:SetShown(not home)
    if T.viewSeg and not home then
        view.hint:ClearAllPoints()
        view.hint:SetPoint("LEFT", T.viewSeg, "RIGHT", 14, 0)
        view.hint:SetText(L[HINT[lane] or ""])
    end
    -- (the view's OnShow and the page switch both show it: one fill a frame)
    if filled and filled.lane == lane and filled.at == GetTime() then return end
    if FILL[lane] then FILL[lane]() end
    filled = { lane = lane, at = GetTime() }
end

-- (Update 170) opening a page showed it (filled) twice - the view's OnShow, then the switch - and refreshed it: the
-- same frame's second and third fills are skipped (every Invest page was filled three times per click)
function I.Refresh()
    if not (view:IsVisible() and I.lane and FILL[I.lane]) then return end
    if filled and filled.lane == I.lane and filled.at == GetTime() then return end
    FILL[I.lane]()
    filled = nil
end
I.pages = pages
