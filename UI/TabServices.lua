-- Wolf: Reputation's home and its Factions page (Update 151; this file was a spare). Jay's signed Reps-Home picture -
-- "that's perfect":
--   Which reputation pays: what each faction unlocks is worth at your house's prices, against what the grind costs.
--   BEST TO GRIND NOW: the biggest craft, the one that sells the most, the cheapest to unlock.
--   WORTH GRINDING: each faction's best unlock (profit a craft) against the gold to unlock it from where you stand.
--   SELL TO GRINDERS: turn-ins grinders buy, up since the price file's first week. YOUR STANDING: the factions
--   you've met, and what the next standing opens. DIG DEEPER: the camps, and a faction's own page.
--   Factions: every faction on the left; the picked one's unlocks by standing (what pays) and its turn-ins.
-- The numbers: FT.Factions (Services.lua) and the camps' model (Extra\Logic9.lua).
local _, FT = ...
local UI = FT.UI
local L = FT.L
local K = FT.HomeKit

local H = {}
FT.RepsHome = H
local PAD = 16

local function Gold(c) return c and FT.Money(math.floor(c + 0.5), "short") or "" end
-- a grind's gold: whole gold over 10g ("293g"), else exact
local function GrindGold(c)
    if not c then return L["farmed"] end
    if c <= 0 then return L["unlocked"] end
    if c >= 100000 then return FT.Money(math.floor(c / 10000 + 0.5) * 10000, "gold") end
    return FT.Money(math.floor(c + 0.5), "short")
end
local function Stand(i) return L[FT.Factions.STAND[i]] or FT.Factions.STAND[i] end
local function Reps() return FT.Tabs.reps end
local function OpenFaction(name)
    local T = Reps()
    if not T then return end
    if FT.currentTab ~= "reps" then FT.SelectTab("reps") end
    if name == "Merchant's Favor" then T.SetSection("recipes") return end
    T.pickFaction = name
    T.SetSection("factions")
end
H.OpenFaction = OpenFaction

-- what a faction's unlocks make, in a few words: the best two products
local function Makes(r)
    local names = {}
    for i = 1, math.min(2, #r.pays) do names[#names + 1] = FT.Name(r.pays[i].makes) or FT.ItemText(r.pays[i].makes, 30) end
    return table.concat(names, ", ")
end

-- how a grind is done, under a card
local function HowLine(r)
    local x = r.x
    if r.done then return string.format(L["you're %s: it's open"], Stand(r.standing)) end
    local from = Stand(r.standing)
    local to = Stand(r.best.standing)
    if r.camp then return string.format(L["%s to %s: %s in writs and Favor"], from, to, GrindGold(r.cost)) end
    local _, how = FT.Factions.Buy(x)
    if how and r.cost then
        local turns = math.ceil(r.need / how[3])
        return string.format(L["%s to %s: %s %s, %s"], from, to, FT.Num(turns * how[2]), FT.Name(how[1]) or FT.ItemText(how[1], 30), GrindGold(r.cost))
    end
    return string.format(L["%s to %s: farmed (%s)"], from, to, L[x.farm or ""] or x.farm or "")
end

local function HeroCard(parent)
    local b = CreateFrame("Button", nil, parent)
    b.bg = UI.RoundTex(b, "BACKGROUND", "bg2", 1)
    b.bg:SetAllPoints()
    UI.Border(b, "line", 0.9)
    b.hl = UI.RoundTex(b, "HIGHLIGHT", "text", 0.04)
    b.hl:SetAllPoints()
    b.fac = UI.Text(b, 10, "accent")
    b.fac:SetPoint("TOPLEFT", 14, -12)
    b.what = UI.Text(b, 14, "text")
    b.what:SetPoint("TOPLEFT", b.fac, "BOTTOMLEFT", 0, -6)
    b.what:SetPoint("RIGHT", -14, 0)
    b.gold = UI.Text(b, 20, "up")
    b.gold:SetPoint("TOPLEFT", b.what, "BOTTOMLEFT", 0, -6)
    b.per = UI.Text(b, 11, "muted")
    b.per:SetPoint("BOTTOMLEFT", b.gold, "BOTTOMRIGHT", 8, 2)
    b.how = UI.Text(b, 10, "dim")
    b.how:SetPoint("BOTTOMLEFT", 14, 10)
    b.how:SetPoint("RIGHT", -14, 0)
    for _, t in ipairs({ b.what, b.how }) do if t.SetWordWrap then t:SetWordWrap(false) end end
    b:SetScript("OnClick", function(self) if self.r then OpenFaction(self.r.x.name) end end)
    b:SetScript("OnEnter", function(self) if self.r then UI.TipItem(self, self.r.best.makes) end end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    function b:Set(h, first)
        self.r = h and h.row
        if not h then self:Hide() return end
        self:Show()
        local r = h.row
        self.fac:SetText(L[r.x.name] or r.x.name)
        UI.FitBits(self.what, Stand(r.best.standing) .. ": " .. (FT.Name(r.best.makes) or FT.ItemText(r.best.makes, 30)))
        self.gold:SetText("+" .. Gold(r.best.profit))
        self.per:SetText(string.format(L["a craft · %s sell a day"], FT.Num(math.floor(r.best.perDay + 0.5))))
        self.how:SetText(HowLine(r))
        UI.SetTexColor(self.bg, first and "bg3" or "bg2", 1)
        if self.SetBorderColor then self:SetBorderColor(first and "accent" or "line", first and 1 or 0.9) end
    end
    return b
end

function H.Build(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints()
    f.head = K.Title(f, L["Which reputation pays"], L["What each faction unlocks is worth at your house's prices, against what the grind costs."])
    f.head:SetPoint("TOPLEFT", 0, 0)
    f.head:SetPoint("TOPRIGHT", 0, 0)
    f.bestLab = K.Label(f, L["Best to grind now"])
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

    local box = K.Box(f.main, L["Worth grinding"], L["best unlock, against the grind from where you stand"])
    f.box = box
    box.list = UI.List(box, {
        rowHeight = UI.RowH(44),
        setup = function(row)
            row.cost = UI.Text(row, 13, "text", "RIGHT")
            row.cost:SetPoint("TOPRIGHT", -8, -7)
            row.cost:SetWidth(80)
            row.costW = UI.Text(row, 9, "dim", "RIGHT")
            row.costW:SetPoint("TOPRIGHT", row.cost, "BOTTOMRIGHT", 0, -3)
            row.costW:SetText(L["to unlock it"])
            row.gold = UI.Text(row, 13, "up", "RIGHT")
            row.gold:SetPoint("TOPRIGHT", row.cost, "TOPLEFT", -18, 0)
            row.gold:SetWidth(84)
            row.goldW = UI.Text(row, 9, "dim", "RIGHT")
            row.goldW:SetPoint("TOPRIGHT", row.gold, "BOTTOMRIGHT", 0, -3)
            row.goldW:SetText(L["a craft, best"])
            row.name = UI.Text(row, 13, "text")
            row.name:SetPoint("TOPLEFT", 4, -6)
            row.name:SetPoint("RIGHT", row.gold, "LEFT", -12, 0)
            row.what = UI.Text(row, 11, "muted")
            row.what:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -4)
            row.what:SetPoint("RIGHT", row.gold, "LEFT", -12, 0)
            for _, t in ipairs({ row.name, row.what }) do if t.SetWordWrap then t:SetWordWrap(false) end end
            row.line = UI.HLine(row, "line", 0.6)
            row.line:SetPoint("BOTTOMLEFT", 0, 0)
            row.line:SetPoint("BOTTOMRIGHT", 0, 0)
        end,
        update = function(row, r)
            UI.FitBits(row.name, (L[r.x.name] or r.x.name) .. FT.C("dim", " · " .. string.format(L["at %s"], Stand(r.best.standing))))
            row.what:SetText(Makes(r))
            row.gold:SetText("+" .. Gold(r.best.profit))
            row.cost:SetText(GrindGold(r.cost))
            UI.SetTextColor(row.cost, r.done and "up" or "text")
        end,
        onClick = function(r) if r then OpenFaction(r.x.name) end end,
        onEnter = function(row, r) if r then UI.TipItem(row, r.best.makes) end end,
    })
    box.list:SetPoint("TOPLEFT", PAD - 4, -32)
    box.list:SetPoint("BOTTOMRIGHT", -PAD + 4, 8)

    local side = UI.Panel(f.main, "bg1", "line")
    f.side = side
    side.lab = K.Label(side, L["Sell to grinders"])
    side.lab:SetPoint("TOPLEFT", PAD, -12)
    side.rows = {}
    for i = 1, 4 do
        local r = CreateFrame("Button", nil, side)
        r:SetHeight(40)
        r.name = UI.Text(r, 12, "text")
        r.name:SetPoint("TOPLEFT", 0, -3)
        r.who = UI.Text(r, 10, "dim")
        r.who:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -3)
        r.price = UI.Text(r, 12, "text", "RIGHT")
        r.price:SetPoint("TOPRIGHT", 0, -3)
        r.was = UI.Text(r, 9, "dim", "RIGHT")
        r.was:SetPoint("TOPRIGHT", r.price, "BOTTOMRIGHT", 0, -3)
        r.name:SetPoint("RIGHT", r.price, "LEFT", -8, 0)
        r.who:SetPoint("RIGHT", r.price, "LEFT", -8, 0)
        for _, t in ipairs({ r.name, r.who }) do if t.SetWordWrap then t:SetWordWrap(false) end end
        r.line = UI.HLine(r, "line", 0.6)
        r.line:SetPoint("BOTTOMLEFT", 0, 0)
        r.line:SetPoint("BOTTOMRIGHT", 0, 0)
        r:SetPoint("TOPLEFT", PAD, -30 - (i - 1) * 44)
        r:SetPoint("RIGHT", -PAD, 0)
        r:SetScript("OnClick", function(self) if self.id and FT.OpenItem then FT.OpenItem(self.id) end end)
        r:SetScript("OnEnter", function(self) if self.id then UI.TipItem(self, self.id) end end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        side.rows[i] = r
    end
    side.none = UI.Wrap(UI.Text(side, 11, "dim"))
    side.none:SetPoint("TOPLEFT", PAD, -32)
    side.none:SetPoint("RIGHT", -PAD, 0)
    side.none:SetText(L["No turn-in is climbing on your house right now."])
    side.standLab = K.Label(side, L["Your standing"])
    side.bars = {}
    for i = 1, 3 do
        local s = CreateFrame("Frame", nil, side)
        s:SetHeight(26)
        s.name = UI.Text(s, 11, "text")
        s.name:SetPoint("TOPLEFT", 0, 0)
        s.next = UI.Text(s, 10, "dim", "RIGHT")
        s.next:SetPoint("TOPRIGHT", 0, 0)
        s.track = UI.RoundTex(s, "BACKGROUND", "line", 0.5)
        s.track:SetPoint("BOTTOMLEFT", 0, 2)
        s.track:SetPoint("BOTTOMRIGHT", 0, 2)
        s.track:SetHeight(6)
        s.bar = UI.RoundTex(s, "ARTWORK", "accent", 0.9)
        s.bar:SetPoint("BOTTOMLEFT", 0, 2)
        s.bar:SetHeight(6)
        side.bars[i] = s
    end
    side.noStand = UI.Wrap(UI.Text(side, 11, "dim"))
    side.noStand:SetText(L["The factions you've met show here, with what the next standing opens."])

    UI.OnSize(f.main, function(self, w)
        local rw = math.max(300, math.min(370, math.floor(w * 0.35)))
        side:ClearAllPoints()
        side:SetPoint("TOPRIGHT", 0, 0)
        side:SetPoint("BOTTOMRIGHT", 0, 0)
        side:SetWidth(rw)
        box:ClearAllPoints()
        box:SetPoint("TOPLEFT", 0, 0)
        box:SetPoint("BOTTOMRIGHT", -(rw + 12), 0)
    end)

    f.tiles = K.Tiles(f)
    f.tiles:SetPoint("BOTTOMLEFT", 0, 0)
    f.tiles:SetPoint("BOTTOMRIGHT", 0, 0)
    return f
end

function H.Fill(f)
    local Fa = FT.Factions
    if not (f and Fa) then return end
    local rows = Fa.Rows()
    for i, h in ipairs(Fa.Heroes(rows)) do f.heroes[i]:Set(h, i == 1) end
    for i = #Fa.Heroes(rows) + 1, 3 do f.heroes[i]:Set(nil) end
    K.Spread(f.best, f.heroes, 10, 0, 114)
    f.box.list.empty:SetText(L["No faction's unlocks sell 3+ a day at a profit on your house yet."])
    f.box.list:SetItems(rows, true)
    -- sell to grinders
    local side = f.side
    -- as many turn-ins as leave room for your standing under them (the smallest window: three)
    local fit = math.max(1, math.min(4, math.floor(((side:GetHeight() or 400) - 30 - 110) / 44)))
    local g = Fa.Grinders(fit)
    for i, r in ipairs(side.rows) do
        local x = g[i]
        r:SetShown(x ~= nil)
        if x then
            r.id = x.id
            UI.FitBits(r.name, FT.Name(x.id) or FT.ItemText(x.id, 36))
            r.who:SetText(x.who)
            r.price:SetText(Gold(x.now))
            r.was:SetText(string.format(L["was %s"], Gold(x.was)))
        end
    end
    side.none:SetShown(#g == 0)
    local below = #g > 0 and (-30 - #g * 44 - 14) or -62
    side.standLab:ClearAllPoints()
    side.standLab:SetPoint("TOPLEFT", PAD, below)
    local yours = Fa.Yours(3)
    local w = (side:GetWidth() or 300) - PAD * 2
    for i, s in ipairs(side.bars) do
        local y = yours[i]
        s:SetShown(y ~= nil)
        if y then
            s:ClearAllPoints()
            s:SetPoint("TOPLEFT", PAD, below - 18 - (i - 1) * 34)
            s:SetPoint("RIGHT", -PAD, 0)
            s.name:SetText((L[y.name] or y.name) .. " " .. FT.C("dim", Stand(y.standing)))
            s.next:SetText(string.format(L["next: %s"], y.next))
            s.bar:SetWidth(math.max(2, w * math.max(0, math.min(1, y.share))))
        end
    end
    side.noStand:ClearAllPoints()
    side.noStand:SetPoint("TOPLEFT", PAD, below - 18)
    side.noStand:SetPoint("RIGHT", -PAD, 0)
    side.noStand:SetShown(#yours == 0)
    -- the tiles: the camps, then the factions that pay most, then all of them
    local defs = { { "Merchant's Favor", L["crates, writs, camp recipes"], function() OpenFaction("Merchant's Favor") end } }
    for _, r in ipairs(rows) do
        if not r.camp and #defs < 4 then
            local x = r.x
            local nm = x.short or x.name
            local what = x.farm and (L[x.farm] or x.farm) or (x.buy and (FT.Name(x.buy[1][1]) or FT.ItemText(x.buy[1][1], 30))) or ""
            defs[#defs + 1] = { nm, string.format(L["%s, %d recipes"], what, #x.recipes), function() OpenFaction(x.name) end }
        end
    end
    defs[#defs + 1] = { "All factions", L["every one, by gold"], function() OpenFaction(nil) end }
    f.tiles:Set(defs)
end

---------------------------------------------------------------------------
-- Factions: every faction on the left; the picked one's unlocks and turn-ins on the right
---------------------------------------------------------------------------
function H.BuildFactions(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints()
    local left = K.Box(f, L["Factions"], "")
    f.left = left
    left:SetPoint("TOPLEFT", 0, 0)
    left:SetPoint("BOTTOMLEFT", 0, 0)
    left:SetWidth(240)
    left.list = UI.List(left, {
        rowHeight = UI.RowH(40),
        setup = function(row)
            row.name = UI.Text(row, 13, "text")
            row.name:SetPoint("TOPLEFT", 4, -5)
            row.name:SetPoint("RIGHT", -6, 0)
            row.sub = UI.Text(row, 10, "dim")
            row.sub:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -4)
            row.sub:SetPoint("RIGHT", -6, 0)
            for _, t in ipairs({ row.name, row.sub }) do if t.SetWordWrap then t:SetWordWrap(false) end end
        end,
        update = function(row, x)
            row.name:SetText(L[x.name] or x.name)
            local _, st = FT.Factions.Standing(x)
            row.sub:SetText(string.format(L["you're %s · %d recipes"], Stand(st), #x.recipes))
        end,
        isSelected = function(x) return f.pick == x.name end,
        onClick = function(x) if x then f.pick = x.name; H.FillFactions(f) end end,
    })
    left.list:SetPoint("TOPLEFT", 8, -32)
    left.list:SetPoint("BOTTOMRIGHT", -8, 8)
    local right = K.Box(f, "", "")
    f.right = right
    right:SetPoint("TOPLEFT", left, "TOPRIGHT", 12, 0)
    right:SetPoint("BOTTOMRIGHT", 0, 0)
    right.buy = UI.Text(right, 11, "muted")
    right.buy:SetPoint("TOPLEFT", PAD, -34)
    right.buy:SetPoint("RIGHT", -PAD, 0)
    UI.Wrap(right.buy)
    right.list = UI.List(right, {
        rowHeight = UI.RowH(32),
        setup = function(row)
            row.st = UI.Text(row, 10, "accent")
            row.st:SetPoint("LEFT", 4, 0)
            row.st:SetWidth(70)
            row.profit = UI.Text(row, 13, "up", "RIGHT")
            row.profit:SetPoint("RIGHT", -8, 0)
            row.profit:SetWidth(96)
            row.per = UI.Text(row, 10, "dim", "RIGHT")
            row.per:SetPoint("RIGHT", row.profit, "LEFT", -12, 0)
            row.per:SetWidth(70)
            row.name = UI.Text(row, 13, "text")
            row.name:SetPoint("LEFT", row.st, "RIGHT", 8, 0)
            row.name:SetPoint("RIGHT", row.per, "LEFT", -10, 0)
            if row.name.SetWordWrap then row.name:SetWordWrap(false) end
            row.line = UI.HLine(row, "line", 0.6)
            row.line:SetPoint("BOTTOMLEFT", 0, 0)
            row.line:SetPoint("BOTTOMRIGHT", 0, 0)
        end,
        update = function(row, y)
            row.st:SetText(Stand(y.standing))
            UI.FitBits(row.name, FT.Name(y.makes) or FT.ItemText(y.makes, 40))
            row.per:SetText(string.format(L["%s a day"], FT.Num(math.floor(y.perDay + 0.5))))
            row.profit:SetText("+" .. Gold(y.profit))
        end,
        onClick = function(y) if y and FT.Tabs.craft and FT.Tabs.craft.Open then
            local r = FT.Craft.RecipeFor(y.makes)
            if r then FT.SelectTab("craft"); FT.Tabs.craft.Open(r.key) end
        end end,
        onEnter = function(row, y) if y then UI.TipItem(row, y.makes) end end,
    })
    right.list:SetPoint("TOPLEFT", PAD - 4, -72)
    right.list:SetPoint("BOTTOMRIGHT", -PAD + 4, 8)
    return f
end

function H.FillFactions(f)
    local Fa = FT.Factions
    if not (f and Fa) then return end
    local side = UnitFactionGroup and UnitFactionGroup("player")
    local list = {}
    for _, x in ipairs(FT.FACTIONS) do if not x.side or x.side == side then list[#list + 1] = x end end
    if f.pick == nil or f.pick == true then f.pick = list[1] and list[1].name end
    f.left.list:SetItems(list, true)
    local x
    for _, y in ipairs(list) do if y.name == f.pick then x = y end end
    if not x then return end
    local row
    for _, r in ipairs(Fa.Rows()) do if r.x == x then row = r end end
    local value, st = Fa.Standing(x)
    f.right.title:SetText(((L[x.name] or x.name) .. " · " .. string.format(L["you're %s"], Stand(st))):upper())
    f.right.note:SetText(L["what its unlocks make that pays, 3+ sold a day"])
    local per, how = Fa.Buy(x)
    if how then
        f.right.buy:SetText(string.format(L["Turn-in: %s %s for %s reputation, %s on your house: %s a 1,000 reputation."],
            FT.Num(how[2]), FT.Name(how[1]) or FT.ItemText(how[1], 30), FT.Num(how[3]), Gold(FT.Price(how[1]) * how[2]), Gold(per * 1000)))
    else
        f.right.buy:SetText(string.format(L["Its turn-ins (%s) don't trade: the reputation is farmed."], L[x.farm or ""] or x.farm or ""))
    end
    f.right.list.empty:SetText(L["None of its unlocks sells 3+ a day at a profit on your house today."])
    f.right.list:SetItems(row and row.pays or {}, true)
    local _ = value
end
