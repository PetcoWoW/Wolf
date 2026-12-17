-- Wolf: Craft's home (Update 151; this file was a spare). Jay's signed Craft-Home picture - "this is perfect":
--   What pays to craft today: every profession, at your house's prices, yours marked.
--   BEST RIGHT NOW: the three crafts that bring the most gold a day, each with its profession, the profit a craft and
--     how many sell a day, what it costs and sells for, and whether you can make it.
--   PROFIT CRAFTS: every profession (or yours), the profit a craft after the 5% cut, best sellers first; all of them in
--     Make. CHEAPEST TO TRAIN TO 300, TODAY: Wolf's route for each profession at today's prices; step by step in Train.
--   DIG DEEPER: Make, Train, Mass craft, Reputation.
-- The numbers: FT.Craft.ProfitCrafts (every recipe whose product really sells, worked out in the background) and the
-- leveling routes (FT.Level.Plan, the guide's route with today's cheaper steps).
local _, FT = ...
local UI = FT.UI
local L = FT.L
local K -- FT.HomeKit (UI\RunLine.lua loads after this file: taken when the page is built)

local H = {}
FT.CraftHome = H
local PAD = 16
local MIN_PER_DAY = 3   -- a craft on the home sells at least this many a day

local function Gold(c) return FT.Money(math.floor((c or 0) + 0.5), "short") end
local function Mine() return FT.Me and FT.Me.MyProfs and FT.Me.MyProfs() or {} end

-- the crafts worth showing: sold (not disenchanted), selling 3+ a day, with a profit; best gold a day first
function H.Rows(yours)
    local mine = Mine()
    local out = {}
    for _, c in ipairs(FT.Craft and FT.Craft.ProfitCrafts and FT.Craft.ProfitCrafts() or {}) do
        if c.mode == "sell" and c.profit and c.profit > 0 and (c.perDay or 0) >= MIN_PER_DAY and not c.cooldown
            and (not yours or mine[c.prof]) then
            out[#out + 1] = c
        end
    end
    return out
end

-- every profession with a route: what Wolf's route costs from 1 to 300 today, the cheapest first
local trainMemo, trainAt
function H.Train()
    local at = FT.Feed and FT.Feed.ReadT and FT.Feed.ReadT() or 0
    if trainMemo and trainAt == at then return trainMemo end
    local out = {}
    for prof in pairs(FT.LEVEL_ROUTES or {}) do
        local ok, plan = pcall(FT.Level.Plan, prof, 1, 300)
        if ok and plan and (plan.best or plan.total) then out[#out + 1] = { prof = prof, cost = plan.best or plan.total } end
    end
    table.sort(out, function(a, b) if a.cost ~= b.cost then return a.cost < b.cost end return a.prof < b.prof end)
    trainMemo, trainAt = out, at
    return out
end

local function Go(view) if FT.Tabs.craft and FT.Tabs.craft.SetView then FT.Tabs.craft.SetView(view) end end

-- a BEST RIGHT NOW card
local function HeroCard(parent)
    local b = CreateFrame("Button", nil, parent)
    b.bg = UI.RoundTex(b, "BACKGROUND", "bg2", 1)
    b.bg:SetAllPoints()
    UI.Border(b, "line", 0.9)
    b.hl = UI.RoundTex(b, "HIGHLIGHT", "text", 0.04)
    b.hl:SetAllPoints()
    b.prof = UI.Text(b, 10, "accent")
    b.prof:SetPoint("TOPLEFT", 14, -12)
    b.mark = K.Tag(b, 110, 18)
    b.mark:SetPoint("TOPRIGHT", -12, -9)
    b.note = UI.Text(b, 10, "dim", "RIGHT")
    b.note:SetPoint("TOPRIGHT", -14, -12)
    b.name = UI.Text(b, 14, "text")
    b.name:SetPoint("TOPLEFT", b.prof, "BOTTOMLEFT", 0, -6)
    b.name:SetPoint("RIGHT", -14, 0)
    b.profit = UI.Text(b, 20, "up")
    b.profit:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -6)
    b.per = UI.Text(b, 11, "muted")
    b.per:SetPoint("BOTTOMLEFT", b.profit, "BOTTOMRIGHT", 8, 2)
    b.cost = UI.Text(b, 10, "dim")
    b.cost:SetPoint("BOTTOMLEFT", 14, 10)
    b.cost:SetPoint("RIGHT", -14, 0)
    for _, t in ipairs({ b.name, b.cost }) do if t.SetWordWrap then t:SetWordWrap(false) end end
    b:SetScript("OnClick", function(self) if self.c and FT.Tabs.craft.Open then FT.Tabs.craft.Open(self.c.recipe.key) end end)
    b:SetScript("OnEnter", function(self) if self.c then UI.TipItem(self, self.c.id) end end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    function b:Set(c, first)
        self.c = c
        if not c then self:Hide() return end
        self:Show()
        local mine = Mine()
        self.prof:SetText(L[c.prof] or c.prof)
        local mark, note
        if c.known then mark = L["YOU CAN MAKE IT"]
        elseif mine[c.prof] then note = L["not learned yet"]
        else note = L["not your profession"] end
        self.mark:SetShown(mark ~= nil)
        self.note:SetShown(note ~= nil)
        if mark then self.mark:Set(mark, "up"); self.mark:SetWidth(math.ceil(self.mark.text:GetStringWidth()) + 16) end
        self.note:SetText(note or "")
        UI.FitBits(self.name, FT.Name(c.id) or FT.ItemText(c.id, 40))
        self.profit:SetText("+" .. Gold(c.profit))
        self.per:SetText(string.format(L["a craft · %s sell a day"], FT.Num(math.floor(c.perDay + 0.5))))
        local e = c.eval
        self.cost:SetText(e and e.cost and e.revenue and string.format(L["costs %s · sells %s"], Gold(e.cost), Gold(e.revenue)) or "")
        UI.SetTexColor(self.bg, first and "bg3" or "bg2", 1)
        if self.SetBorderColor then self:SetBorderColor(first and "accent" or "line", first and 1 or 0.9) end
    end
    return b
end

function H.Build(parent)
    K = FT.HomeKit
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints()
    f.yours = false
    f.head = K.Title(f, L["What pays to craft today"], "")
    f.head:SetPoint("TOPLEFT", 0, 0)
    f.head:SetPoint("TOPRIGHT", 0, 0)
    f.bestLab = K.Label(f, L["Best right now"])
    f.bestLab:SetPoint("TOPLEFT", 2, -52)
    f.best = CreateFrame("Frame", nil, f)
    f.best:SetPoint("TOPLEFT", 0, -68)
    f.best:SetPoint("TOPRIGHT", 0, -68)
    f.best:SetHeight(114)
    f.heroes = { HeroCard(f.best), HeroCard(f.best), HeroCard(f.best) }
    UI.OnSize(f.best, function() K.Spread(f.best, f.heroes, 10, 0, 114) end)
    f.main = CreateFrame("Frame", nil, f)
    f.main:SetPoint("TOPLEFT", 0, -194)
    f.main:SetPoint("BOTTOMRIGHT", 0, 86)

    -- profit crafts
    local box = K.Box(f.main, L["Profit crafts"], L["profit a craft after the 5% cut · best sellers first"])
    f.box = box
    box.every = UI.Chip(box, L["Every profession"], function() f.yours = false; H.Fill(f) end)
    box.every:SetHeight(20)
    box.every:SetPoint("LEFT", box.title, "RIGHT", 12, 0)
    box.yoursChip = UI.Chip(box, L["Yours"], function() f.yours = true; H.Fill(f) end)
    box.yoursChip:SetHeight(20)
    box.yoursChip:SetPoint("LEFT", box.every, "RIGHT", 6, 0)
    box.list = UI.List(box, {
        rowHeight = UI.RowH(32),
        setup = function(row)
            row.prof = UI.Text(row, 10, "dim")
            row.prof:SetPoint("LEFT", 4, 0)
            row.prof:SetWidth(110)
            row.profit = UI.Text(row, 13, "up", "RIGHT")
            row.profit:SetPoint("RIGHT", -8, 0)
            row.profit:SetWidth(96)
            row.per = UI.Text(row, 10, "dim", "RIGHT")
            row.per:SetPoint("RIGHT", row.profit, "LEFT", -14, 0)
            row.per:SetWidth(70)
            row.name = UI.Text(row, 13, "text")
            row.name:SetPoint("LEFT", row.prof, "RIGHT", 6, 0)
            row.name:SetPoint("RIGHT", row.per, "LEFT", -10, 0)
            if row.name.SetWordWrap then row.name:SetWordWrap(false) end
            row.line = UI.HLine(row, "line", 0.6)
            row.line:SetPoint("BOTTOMLEFT", 0, 0)
            row.line:SetPoint("BOTTOMRIGHT", 0, 0)
        end,
        update = function(row, c)
            local mine = Mine()[c.prof]
            row.prof:SetText(L[c.prof] or c.prof)
            UI.SetTextColor(row.prof, mine and "accent" or "dim")
            local nm = FT.Name(c.id) or FT.ItemText(c.id, 40)
            UI.FitBits(row.name, nm .. (c.known and FT.C("up", "  · " .. L["YOURS"]) or ""))
            row.per:SetText(string.format(L["%s a day"], FT.Num(math.floor(c.perDay + 0.5))))
            row.profit:SetText("+" .. Gold(c.profit))
        end,
        onClick = function(c) if c and FT.Tabs.craft.Open then FT.Tabs.craft.Open(c.recipe.key) end end,
        onEnter = function(row, c) if c then UI.TipItem(row, c.id) end end,
    })
    box.list:SetPoint("TOPLEFT", PAD - 4, -36)
    box.list:SetPoint("BOTTOMRIGHT", -PAD + 4, 34)
    box.more = UI.Button(box, L["All profit crafts in Make"] .. " ›", 180, 22, "ghost", function() Go("make") end)
    box.more:SetPoint("BOTTOMLEFT", PAD - 6, 8)

    -- cheapest to train
    local tr = K.Box(f.main, L["Cheapest to train to 300, today"], "")
    f.train = tr
    tr.intro = UI.Wrap(UI.Text(tr, 11, "muted"))
    tr.intro:SetPoint("TOPLEFT", PAD, -34)
    tr.intro:SetPoint("RIGHT", -PAD, 0)
    tr.intro:SetText(L["Materials for Wolf's route, at your house's prices right now. Selling what you make on the way back gets some of it back."])
    tr.rows = {}
    tr.more = UI.Button(tr, L["Step by step in Train"] .. " ›", 160, 22, "ghost", function() Go("grow") end)
    tr.more:SetPoint("BOTTOMLEFT", PAD - 6, 8)
    UI.OnSize(f.main, function(self, w)
        local rw = math.max(300, math.min(380, math.floor(w * 0.36)))
        tr:ClearAllPoints()
        tr:SetPoint("TOPRIGHT", 0, 0)
        tr:SetPoint("BOTTOMRIGHT", 0, 0)
        tr:SetWidth(rw)
        box:ClearAllPoints()
        box:SetPoint("TOPLEFT", 0, 0)
        box:SetPoint("BOTTOMRIGHT", -(rw + 12), 0)
        if f:IsVisible() then H.FillTrain(f) end
    end)

    f.tiles = K.Tiles(f)
    f.tiles:SetPoint("BOTTOMLEFT", 0, 0)
    f.tiles:SetPoint("BOTTOMRIGHT", 0, 0)
    f.tiles:Set({
        { "Make", L["every recipe: profit, what sells, what you can make now"], function() Go("make") end },
        { "Train", L["level a profession, cheapest route first"], function() Go("grow") end },
        { "Mass craft", L["your cart: one shopping list for everything"], function() Go("queue") end },
        { "Reputation", L["recipes you can unlock, and what they're worth"], function() FT.SelectTab("reps"); if FT.Tabs.reps.Home then FT.Tabs.reps.Home() end end },
    })
    return f
end

-- the bars: each profession's cost against the dearest
function H.FillTrain(f)
    local tr = f.train
    local list = H.Train()
    local top = 1
    for _, x in ipairs(list) do top = math.max(top, x.cost) end
    local w = tr:GetWidth() or 300
    local barW = math.max(60, w - PAD * 2 - 110 - 80)
    local fit = math.floor(((tr:GetHeight() or 300) - 34 - 44 - 14 - 40) / 23)
    for i, x in ipairs(list) do
        local r = tr.rows[i]
        if not r then
            r = CreateFrame("Frame", nil, tr)
            r:SetHeight(18)
            r.name = UI.Text(r, 11, "text")
            r.name:SetPoint("LEFT", 0, 0)
            r.track = UI.RoundTex(r, "BACKGROUND", "line", 0.5)
            r.track:SetPoint("LEFT", 110, 0)
            r.track:SetHeight(8)
            r.bar = UI.RoundTex(r, "ARTWORK", "accent", 0.85)
            r.bar:SetPoint("LEFT", r.track, "LEFT", 0, 0)
            r.bar:SetHeight(8)
            r.cost = UI.Text(r, 11, "text", "RIGHT")
            r.cost:SetPoint("RIGHT", 0, 0)
            tr.rows[i] = r
        end
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", tr.intro, "BOTTOMLEFT", 0, -14 - (i - 1) * 23)
        r:SetPoint("RIGHT", -PAD, 0)
        r.name:SetText(L[x.prof] or x.prof)
        r.track:SetWidth(barW)
        r.bar:SetWidth(math.max(3, barW * x.cost / top))
        UI.SetTexColor(r.bar, "accent", i <= 5 and 0.9 or 0.55)
        r.cost:SetText(Gold(x.cost))
        r:SetShown(i <= fit)
    end
    UI.HideFrom(tr.rows, #list + 1)
end

function H.Fill(f)
    if not f then return end
    local mine = Mine()
    local profs = {}
    for prof, skill in pairs(mine) do if FT.LEVEL_ROUTES and FT.LEVEL_ROUTES[prof] then profs[#profs + 1] = { prof, skill } end end
    table.sort(profs, function(a, b) return a[2] > b[2] end)
    local yours = {}
    for _, p in ipairs(profs) do yours[#yours + 1] = (L[p[1]] or p[1]) .. " " .. p[2] end
    f.head.sub:SetText(L["Every profession, at your house's prices."] .. (#yours > 0 and (" " .. string.format(L["Yours are marked: %s."], table.concat(yours, ", "))) or ""))
    -- (the list is worked out in the background: FT_CRAFTS_READY refreshes the page when it's there)
    local busy = FT.Craft.ProfitCrafts() == nil
    local all = H.Rows(false)
    for i, card in ipairs(f.heroes) do card:Set(all[i], i == 1) end
    K.Spread(f.best, f.heroes, 10, 0, 114)
    local rows = f.yours and H.Rows(true) or all
    f.box.every:SetOn(not f.yours)
    f.box.yoursChip:SetOn(f.yours)
    f.box.list.empty:SetText(busy and L["Working out what every recipe pays..."]
        or (f.yours and L["None of your professions has a craft that sells 3+ a day at a profit today. Every profession shows what does."]
        or L["No craft sells 3+ a day at a profit on your house today."]))
    f.box.list:SetItems(rows, true)
    H.FillTrain(f)
end
