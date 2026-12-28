-- Wolf: Today (Update 134, built to Jay's signed picture of C2 with real numbers; this file was a spare). Two panels.
-- Your money: one line - the total, the day's change, gold / items / listed - and nothing on its right. Right now: one
-- group's line big on the left (the moving one first; smoothed over three hours; usual as a dashed line with its
-- word on the right; where a fall began, with how much listings grew; five times along the bottom ending "now"; a
-- read-out on hover), three groups on the right on one scale (a tap charts one) and the news that moves prices under
-- them; then your two moves inside the same panel, each its item once as a title, one reason, what it's worth or
-- brings, and a button. (The page before, which hid the old tiles instead of removing them: tools/archive/update-134.)
local _, FT = ...
local UI = FT.UI
local L = FT.L
local T = FT.Tabs and FT.Tabs.today
if not T then return end

local STATE = {
    falling = { "FALLING", "down" }, watching = { "WATCH", "orange" }, settling = { "SETTLED", "up" }, quiet = { "STEADY", "dim" },
    rising = { "RISING", "up" }, -- (Update 135, Jay: "rising tag would be good") a group 15%+ up on the day
}
-- what a group shows: the robot's state, but a group that climbed 15%+ in a day says so
local function Shown(m, ch)
    if not m then return "quiet" end
    if m.state ~= "falling" and m.state ~= "watching" and (ch or m.change or 0) >= 0.15 then return "rising" end
    return m.state
end
local RANGES = { "1D", "1W" } -- (Update 135, Jay: "1 month is kind of pointless... you can remove it")

local function Pct(v)
    if not v then return "" end
    -- (Update 135) rounded half away from zero: −18.2% is −18% (it read −19% before)
    local p = math.floor(math.abs(v) * 100 + 0.5) * (v < 0 and -1 or 1)
    if p == 0 then return "+0%" end
    return (p > 0 and "+" or "-") .. math.abs(p) .. "%"
end
local function ChangeColor(state, ch)
    if state == "falling" then return "down" end
    if state == "watching" then return "orange" end
    if state == "rising" then return "up" end
    if ch and ch <= -0.03 then return "down" elseif ch and ch >= 0.03 then return "up" end
    return "dim"
end

-- a tag: its word on a soft square of its colour
local function Chip(parent, w)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(w or 74, 18)
    f.bg = UI.RoundTex(f, "BACKGROUND", "muted", 0.22)
    f.bg:SetAllPoints()
    f.text = UI.Text(f, 10, "muted", "CENTER")
    f.text:SetPoint("CENTER", 0, 0)
    function f:Paint(word, color)
        self.text:SetText(L[word] or word)
        UI.SetTextColor(self.text, color)
        UI.SetTexColor(self.bg, color, 0.18)
    end
    function f:Set(state) local s = STATE[state] or STATE.quiet; self:Paint(s[1], s[2]) end
    return f
end

-- gold as the picture draws it: the number, then a small coin centred on it (the game's coin icons in the text sit
-- low and big next to large numbers - Jay's screenshot). Up to two coins: "5● 85●".
local SILVER = { 0.78, 0.80, 0.83 }
local GOLDC = { 0.89, 0.66, 0.15 }
local function Coins(parent, size, color, justify)
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(size + 6)
    f.parts = {}
    for i = 1, 2 do
        local t = UI.Text(f, size, color)
        local d = parent:CreateTexture(nil, "OVERLAY")
        d:SetTexture(FT.MEDIA .. "round.tga")
        f.parts[i] = { t = t, d = d }
    end
    f.tail = UI.Text(f, size, color)
    f.justify = justify or "LEFT"
    function f:Set(copper, prefix, tail, colorKey)
        copper = math.floor(math.abs(copper or 0) + 0.5)
        local g, s = math.floor(copper / 10000), math.floor((copper % 10000) / 100)
        local bits = {}
        if g > 0 then bits[#bits + 1] = { FT.Num(g), GOLDC } end
        if s > 0 and g < 1000 then bits[#bits + 1] = { tostring(s), SILVER } end
        if #bits == 0 then bits[1] = { "0", GOLDC } end
        local dot = math.max(6, math.floor(size * 0.55))
        local x, pieces = 0, {}
        for i, p in ipairs(self.parts) do
            local b = bits[i]
            p.t:SetShown(b ~= nil); p.d:SetShown(b ~= nil)
            if b then
                p.t:SetText((i == 1 and prefix or "") .. b[1])
                if colorKey then UI.SetTextColor(p.t, colorKey) end
                p.d:SetVertexColor(b[2][1], b[2][2], b[2][3], 1)
                p.d:SetSize(dot, dot)
                pieces[#pieces + 1] = { p.t, p.d }
            end
        end
        self.tail:SetText(tail or "")
        if colorKey then UI.SetTextColor(self.tail, colorKey) end
        -- laid out left to right, then the whole moved to its side
        local widths, total = {}, 0
        for i, pc in ipairs(pieces) do
            widths[i] = math.ceil(pc[1]:GetStringWidth())
            total = total + widths[i] + 3 + dot + (i < #pieces and 5 or 0)
        end
        local tw = (tail and tail ~= "") and math.ceil(self.tail:GetStringWidth()) + 4 or 0
        total = total + tw
        local start = self.justify == "RIGHT" and -total or 0
        x = start
        for i, pc in ipairs(pieces) do
            pc[1]:ClearAllPoints()
            pc[1]:SetPoint(self.justify == "RIGHT" and "RIGHT" or "LEFT", self, self.justify == "RIGHT" and "RIGHT" or "LEFT",
                self.justify == "RIGHT" and (x + widths[i]) or x, 0)
            x = x + widths[i] + 3
            pc[2]:ClearAllPoints()
            pc[2]:SetPoint("CENTER", self, self.justify == "RIGHT" and "RIGHT" or "LEFT", x + dot / 2, 0)
            x = x + dot + 5
        end
        self.tail:ClearAllPoints()
        self.tail:SetPoint("LEFT", self, self.justify == "RIGHT" and "RIGHT" or "LEFT", x - 1, 0)
        self.width = total
        self:SetWidth(math.max(1, total))
    end
    return f
end
T.Coins = Coins

---------------------------------------------------------------------------
-- Your money
---------------------------------------------------------------------------
local function BuildMoney(p)
    local own = UI.Panel(p, "bg1", "line")
    own:SetPoint("TOPLEFT", 12, -12)
    own:SetPoint("TOPRIGHT", -12, -12)
    own:SetHeight(UI.RowH(64))
    own.label = UI.Text(own, 11, "muted")
    own.label:SetPoint("TOPLEFT", 18, -12)
    own.label:SetText(L["YOUR MONEY"])
    own.worth = Coins(own, 24, "text")
    own.worth:SetPoint("TOPLEFT", own.label, "BOTTOMLEFT", 0, -4)
    own.change = Coins(own, 14, "up")
    own.change:SetPoint("TOPLEFT", own, "TOPLEFT", 190, -14)
    own.parts = UI.Text(own, 12, "dim")
    own.parts:SetPoint("TOPLEFT", own, "TOPLEFT", 190, -36)
    own.parts:SetPoint("RIGHT", -18, 0)
    if own.parts.SetWordWrap then own.parts:SetWordWrap(false) end
    T.BuildMoneyArt(own)
    T.BuildCalls(own)
    T.own, T.moneyLine = own, own
    return own
end

-- (Update 186, the check-up: Today said nothing to do; Jay's pick B) Wolf's calls on the money card: the sell and the buy
-- worth most, by name, and the way to the rest. Sells are the alert bar's, buys Invest's (FT.Invest.Buys): the same
-- calls, never a list of its own. A click opens the item (at the auction house, a sell opens its listing)
local CALLS_W = 410
function T.BuildCalls(own)
    local f = CreateFrame("Frame", nil, own)
    f:SetPoint("TOPRIGHT", -10, -7)
    f:SetPoint("BOTTOMRIGHT", -10, 7)
    f:SetWidth(CALLS_W)
    f:SetFrameLevel(own:GetFrameLevel() + 6)
    f.bg = UI.RoundTex(f, "BACKGROUND", "bg0", 0.82)
    f.bg:SetAllPoints()
    f.none = UI.Text(f, 13, "muted", "CENTER")
    f.none:SetPoint("CENTER", 0, 0)
    f.more = CreateFrame("Button", nil, f)
    f.more:SetPoint("TOPRIGHT", 0, 0)
    f.more:SetPoint("BOTTOMRIGHT", 0, 0)
    f.more:SetWidth(76)
    f.more.text = UI.Text(f.more, 12, "accent", "RIGHT")
    f.more.text:SetPoint("RIGHT", -10, 0)
    f.more:SetScript("OnClick", function() FT.ShowSub("make", "home") end)
    f.rows = {}
    for i = 1, 2 do
        local r = CreateFrame("Button", nil, f)
        r:SetPoint("LEFT", 0, i == 1 and 12 or -12)
        r:SetPoint("RIGHT", f.more, "LEFT", 0, i == 1 and 12 or -12)
        r:SetHeight(22)
        r.hl = UI.RoundTex(r, "HIGHLIGHT", "accent", 0.10)
        r.hl:SetAllPoints()
        r.chip = Chip(r, 46)
        r.chip:SetPoint("LEFT", 8, 0)
        r.gold = UI.Text(r, 13, "up", "RIGHT")
        r.gold:SetPoint("RIGHT", -6, 0)
        r.name = UI.Text(r, 13, "text")
        r.name:SetPoint("LEFT", r.chip, "RIGHT", 10, 0)
        r.name:SetPoint("RIGHT", r.gold, "LEFT", -8, 0)
        if r.name.SetWordWrap then r.name:SetWordWrap(false) end
        r:SetScript("OnClick", function(self)
            local c = self.call
            if not c or UI.ItemClick(c.id) then return end
            if not c.buy and FT.ahOpen and FT.SellIt then FT.SellIt(c.id) else FT.PeekItem(c.id) end
        end)
        r:SetScript("OnEnter", function(self)
            local c = self.call
            if not c then return end
            UI.TipItem(self, c.id)
            GameTooltip:AddLine(" ")
            for _, l in ipairs(c.tip) do GameTooltip:AddLine(l[1], l[2], l[3], l[4], true) end
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        f.rows[i] = r
    end
    own.calls = f
    return f
end

-- the calls: { sells, buys } as rows { id, buy, tag, n, gold (copper, or nil), right (a word instead), tip }, the ones
-- worth most first; nil: the market is still being read
function T.TodayCalls(fn)
    local I, SA, E = FT.Invest, FT.SellAlerts, FT.Engine
    local list = I and I.Buys and I.Buys(fn)
    local sells, buys = {}, {}
    for _, a in pairs(SA and SA.Calls and SA.Calls() or {}) do
        if not a.buy and a.kind ~= "undercut" then
            sells[#sells + 1] = { id = a.id, tag = "SELL", n = a.qty or a.held or 1, gold = a.gold, right = a.right, worth = a.worth or a.gold or 0,
                tip = { { a.line or "", 0.85, 0.87, 0.9 } } }
        end
    end
    table.sort(sells, function(a, b) if a.worth ~= b.worth then return a.worth > b.worth end return a.id < b.id end)
    for _, x in ipairs(list or {}) do
        local tip = { { x.c and x.c.say or "", 0.85, 0.87, 0.9 } }
        if x.c and x.c.record and E and E.RecordText then tip[2] = { E.RecordText(x.c.record), 0.6, 0.64, 0.7 } end
        tip[#tip + 1] = { string.format(L["Buy %s (%s): if it does what calls like it did, +%s after the cut"], FT.Num(x.m.n),
            FT.Money(math.floor(x.m.spend), "short"), FT.Money(math.floor(x.m.expected), "short")), 0.25, 0.81, 0.43 }
        buys[#buys + 1] = { id = x.id, buy = true, tag = "BUY", n = x.m.n, gold = x.m.expected, tip = tip }
    end
    return sells, buys, list ~= nil
end

function T.FillCalls()
    local m = T.moneyLine
    local f = m and m.calls
    if not f then return end
    local sells, buys, read = T.TodayCalls(function() if f:IsVisible() then T.FillCalls() end end)
    -- one of each; two of the same when there's only that
    local show = { sells[1] or buys[1], buys[1] }
    if not sells[1] then show[2] = buys[2] elseif not buys[1] then show[2] = sells[2] end
    local left = #sells + #buys - (show[1] and 1 or 0) - (show[2] and 1 or 0)
    for i, r in ipairs(f.rows) do
        local c = show[i]
        r.call = c
        r:SetShown(c ~= nil)
        if c then
            r.chip:Paint(c.tag, c.buy and "up" or "accent")
            r.gold:SetText(c.gold and c.gold > 0 and ("+" .. FT.Money(math.floor(c.gold), "short")) or (c.right or ""))
            UI.FitBits(r.name, FT.Num(c.n) .. " " .. (FT.Name(c.id) or FT.ItemText(c.id, 30) or ""))
            -- (one call alone: in the middle)
            local y = show[2] and (i == 1 and 12 or -12) or 0
            r:SetPoint("LEFT", 0, y)
            r:SetPoint("RIGHT", f.more, "LEFT", 0, y)
        end
    end
    f.more:SetShown(show[1] ~= nil)
    f.more.text:SetText((left > 0 and (FT.Num(left) .. " " .. L["more"]) or L["Invest"]) .. " ›")
    f.none:SetShown(show[1] == nil)
    if not show[1] then f.none:SetText(read and L["Nothing to buy or sell right now"] or L["Reading the market..."]) end
end

-- (Update 134, Jay's pick: "5", gold leaf) the strip's right side: a brushed gold sheen fading in from the left, and
-- your money today as a line over it - green on an up day, red on a down one, a dot at now. Fewer than 3 readings
-- today (Wolf reads your worth when new prices come in): the sheen alone, no line made up
local GOLD_LEAF = { 0.886, 0.663, 0.145 }
local GRAIN = { 1, 0.82, 0.47 }
function T.BuildMoneyArt(own)
    local art = CreateFrame("Frame", nil, own)
    art:SetPoint("TOPRIGHT", -1, -1)
    art:SetPoint("BOTTOMRIGHT", -1, 1)
    art:SetFrameLevel(own:GetFrameLevel())
    own.art = art
    -- the sheen: nothing on the left fifth, gold by the middle, a paler band, gold again to the edge
    local PALE = { 1, 0.88, 0.59 }
    local stops = { { 0, 0, GOLD_LEAF }, { 0.20, 0, GOLD_LEAF }, { 0.55, 0.25, GOLD_LEAF }, { 0.70, 0.10, PALE },
        { 0.90, 0.28, GOLD_LEAF }, { 1, 0.28, GOLD_LEAF } }
    art.sheen = {}
    for i = 2, #stops - 1 do
        local a, b = stops[i], stops[i + 1]
        local t = art:CreateTexture(nil, "BORDER")
        art.sheen[#art.sheen + 1] = { t = t, x1 = a[1], x2 = b[1] }
        UI.Gradient(t, "HORIZONTAL", a[3], a[2], b[2], b[3])
    end
    -- the grain: fine slanted strokes, stronger to the right
    art.grain = {}
    art.line = UI.GlowChart(art, { compact = true })
    art:SetScript("OnSizeChanged", function() T.LayMoneyArt() end)
    return art
end

function T.LayMoneyArt()
    local own = T.moneyLine
    local art = own and own.art
    if not art then return end
    local W = math.floor((own:GetWidth() or 0) * 0.62)
    local H = math.max(1, (own:GetHeight() or 0) - 2)
    if W < 40 then return end
    if art._w == W and art._h == H then return end
    art._w, art._h = W, H
    art:SetWidth(W)
    for _, s in ipairs(art.sheen) do
        s.t:ClearAllPoints()
        s.t:SetPoint("TOPLEFT", art, "TOPLEFT", W * s.x1, 0)
        s.t:SetSize(math.max(1, W * (s.x2 - s.x1)), H)
    end
    -- a stroke every 7 pixels, leaning right 25 degrees off upright; fading in from the left fifth
    local k, slant = 0, H * 0.47
    for x = W * 0.2 - slant, W, 7 do
        k = k + 1
        local l = art.grain[k] or UI.NewLine(art, "BORDER")
        art.grain[k] = l
        local a = 0.06 * math.max(0, math.min(1, (x + slant / 2 - W * 0.2) / (W * 0.4)))
        -- kept inside the strip: the stroke from (x, 0) to (x + slant, H), cut where it leaves 0..W
        local t0, t1 = math.max(0, -x / slant), math.min(1, (W - x) / slant)
        UI.PlaceLine(l, x + slant * t0, H * t0, x + slant * t1, H * t1, 1.5, GRAIN, a)
    end
    for i = k + 1, #art.grain do UI.HideLine(art.grain[i]) end
    -- the line from where the sheen starts, clear of the breakdown's words
    art.line.frame:SetPoint("TOPLEFT", art, "TOPLEFT", W * 0.2, -8)
    -- (Update 186) it ends where Wolf's calls begin; no room between them (a small window): no line
    local room = W * 0.8 - CALLS_W - 24
    art.line.frame:SetPoint("BOTTOMRIGHT", art, "BOTTOMRIGHT", -(CALLS_W + 24), 8)
    art.line.frame:SetShown(room >= 60)
    T.FillMoneyArt()
end

-- the line: your worth's readings of the last day (FT.Port.Snaps), its colour by the day's change
function T.FillMoneyArt(change)
    local own = T.moneyLine
    local art = own and own.art
    if not art then return end
    if change ~= nil then art.change = change end
    local list = FT.Port and FT.Port.Snaps and FT.Port.Snaps() or {}
    local last = list[#list]
    local values = {}
    if last then
        for _, s in ipairs(list) do
            if s.t and last.t - s.t <= 24 * 3600 and s.v then values[#values + 1] = s.v end
        end
    end
    if #values < 3 then art.line:Clear() return end
    local up = (art.change or 0) >= 0
    art.line:SetData({ n = #values, values = values, halo = true, fadeIn = 0.4,
        color = up and { UI.RGBA("up") } or { UI.RGBA("down") } })
end

function T.FillMoneyLine()
    local m = T.moneyLine
    if not m then return end
    local P = FT.Port
    local worth = P.Worth()
    m.worth:Set(worth)
    -- the day's change and the breakdown sit right of the total, however wide it is
    local x = 18 + math.max(120, m.worth.width or 0) + 26
    m.change:ClearAllPoints(); m.change:SetPoint("TOPLEFT", m, "TOPLEFT", x, -14)
    m.parts:ClearAllPoints(); m.parts:SetPoint("TOPLEFT", m, "TOPLEFT", x, -38); m.parts:SetPoint("RIGHT", -(CALLS_W + 18), 0)
    T.FillCalls()
    local lastMove, dayMove = P.WorthMoves()
    local today = dayMove or lastMove
    T.LayMoneyArt()
    T.FillMoneyArt(today or 0)
    if today and today ~= 0 then
        m.change:Set(today, today > 0 and "+" or "-", " " .. L["today"], today > 0 and "up" or "down")
    else
        m.change:Set(0, "", "", "dim")
        local t = m.change.parts[1].t
        t:SetText(L["no change today"]); m.change.parts[1].d:Hide()
        -- (laid out for a "0": it and its line as wide as the words now)
        t:SetWidth(math.ceil(t:GetStringWidth() or 0) + 2)
        m.change:SetWidth(math.ceil(t:GetStringWidth() or 0) + 4)
    end
    local gold = P.Gold and P.Gold() or 0
    local listed = P.ListedWorth and P.ListedWorth() or 0
    local items = math.max(0, worth - gold - listed)
    local function G(v) return FT.Num(math.floor(v / 10000)) end
    UI.FitBits(m.parts, string.format(L["gold %s  ·  items %s  ·  listed %s"], G(gold), G(items), G(listed)))
    return worth
end

---------------------------------------------------------------------------
-- Right now, with your moves inside it
---------------------------------------------------------------------------
-- (Update 135, Jay's signed picture) Right now: the big three pinned (Herbs, Leather, Metal & Stone), the groups moving
-- most under them (yours marked), the chart of the one picked; then the news where Your moves was
local BIG = { 709, 706, 707 }
-- (their names when the robot has nothing on one yet: the game's own subcategory names)
local BIG_NAME = { [709] = L["Herb"], [706] = L["Leather"], [707] = L["Metal & Stone"] }
local MOVERS = 3
local function GroupRow(parent)
    local r = CreateFrame("Button", nil, parent)
    r:SetHeight(28)
    r.bg = UI.RoundTex(r, "BACKGROUND", "accent", 0)
    r.bg:SetAllPoints()
    r.edge = UI.Border(r, "line")
    r.chip = Chip(r, 70)
    r.chip:SetPoint("LEFT", 6, 0)
    r.go = UI.Text(r, 12, "dim", "RIGHT")
    r.go:SetPoint("RIGHT", -6, 0)
    r.go:SetText("›")
    r.pct = UI.Text(r, 13, "dim", "RIGHT")
    r.pct:SetPoint("RIGHT", r.go, "LEFT", -8, 0)
    r.pct:SetWidth(46)
    r.spark = UI.GlowChart(r, { compact = true })
    r.spark.canvas:SetSize(84, 20)
    r.spark.canvas:SetPoint("RIGHT", r.pct, "LEFT", -8, 0)
    r.hold = UI.Text(r, 10, "accent")
    r.name = UI.Text(r, 13, "text")
    r.name:SetPoint("LEFT", r.chip, "RIGHT", 10, 0)
    if r.name.SetWordWrap then r.name:SetWordWrap(false) end
    r.hold:SetPoint("LEFT", r.name, "RIGHT", 8, 0)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(self, button)
        if not self.key then return end
        -- (the signed picture) a click charts it here; the › opens it in Market
        if button == "RightButton" or (self.goHit and self.go:IsMouseOver()) then
            if FT.Tabs.market and FT.Tabs.market.OpenGroup then FT.Show("market"); FT.Tabs.market.OpenGroup(self.key) end
            return
        end
        T.heroKey = self.key; T.FillRightNow()
        -- (Update 186, Jay) and its card opens: what it means, what moved in it, yours, Wolf's buys in it
        if FT.MarketCard and self.m then FT.MarketCard.Open(self.m) end
    end)
    r.goHit = true
    return r
end

function T.BuildPage(p)
    BuildMoney(p)
    local box = UI.Panel(p, "bg1", "line")
    box:SetPoint("TOPLEFT", T.own, "BOTTOMLEFT", 0, -10)
    box:SetPoint("RIGHT", -12, 0)
    box:SetHeight(UI.RowH(300))
    T.rightNow = box
    box.label = UI.Text(box, 11, "muted")
    box.label:SetPoint("TOPLEFT", 18, -12)
    box.label:SetText(L["RIGHT NOW"])
    box.net = UI.Text(box, 11, "dim", "RIGHT")
    box.net:SetPoint("TOPRIGHT", -18, -12)
    box.netDot = UI.Dot(box, 7, "up")
    box.netDot:SetPoint("RIGHT", box.net, "LEFT", -6, 0)

    -- the left: one group's line
    local hero = CreateFrame("Frame", nil, box)
    box.hero = hero
    hero.chip = Chip(hero, 74)
    hero.chip:SetPoint("TOPLEFT", 0, 0)
    hero.name = UI.Text(hero, 15, "text")
    hero.name:SetPoint("LEFT", hero.chip, "RIGHT", 12, 0)
    hero.change = UI.Text(hero, 14, "down")
    hero.change:SetPoint("LEFT", hero.name, "RIGHT", 10, 0)
    hero.market = UI.Button(hero, L["Open in Market ›"], 120, 20, "ghost", function()
        if T.heroKey and FT.Tabs.market and FT.Tabs.market.OpenGroup then FT.Show("market"); FT.Tabs.market.OpenGroup(T.heroKey) end
    end)
    hero.market:SetPoint("TOPRIGHT", 0, 0)
    hero.ranges = {}
    for i = #RANGES, 1, -1 do
        local r = RANGES[i]
        local b = CreateFrame("Button", nil, hero)
        b:SetSize(32, 20)
        b.bg = UI.RoundTex(b, "BACKGROUND", "bg2", 1)
        b.bg:SetAllPoints()
        UI.Border(b, "line")
        b.text = UI.Text(b, 10, "dim", "CENTER")
        b.text:SetPoint("CENTER")
        b.text:SetText(r)
        if i == #RANGES then b:SetPoint("RIGHT", hero.market, "LEFT", -10, 0) else b:SetPoint("RIGHT", hero.ranges[i + 1], "LEFT", -4, 0) end
        b:SetScript("OnClick", function() T.heroRange = r; T.FillRightNow() end)
        hero.ranges[i] = b
    end
    hero.chart = UI.GlowChart(hero)
    hero.chart.canvas:SetPoint("TOPLEFT", 0, -28)
    hero.chart.canvas:SetPoint("BOTTOMRIGHT", 0, 18)
    hero.legend = UI.Text(hero, 10, "dim")
    hero.legend:SetPoint("BOTTOMLEFT", 0, 2)
    hero.empty = UI.Text(hero, 12, "muted", "CENTER")
    hero.empty:SetPoint("CENTER", hero.chart.canvas, "CENTER")
    hero.empty:SetText(L["The group lines come with the next price file."])

    -- the right: the big three, then the groups moving most
    local side = CreateFrame("Frame", nil, box)
    box.side = side
    side.bigLabel = UI.Text(side, 10, "dim")
    side.bigLabel:SetPoint("TOPLEFT", 0, 0)
    side.bigLabel:SetText(L["THE BIG THREE"])
    side.moveLabel = UI.Text(side, 10, "dim")
    side.moveLabel:SetText(L["MOVING MOST TODAY"])
    side.hint = UI.Text(side, 10, "dim")
    side.hint:SetText(L["Click a market: its card  ·  › opens it in Market"])
    side.rows = {}
    for i = 1, #BIG + MOVERS do side.rows[i] = GroupRow(side) end

    UI.OnSize(box, function(self, w, h)
        local heroW = math.floor((w - 36 - 22) * 0.57)
        local topH = h - 34 - 14
        hero:ClearAllPoints()
        hero:SetPoint("TOPLEFT", 18, -34)
        hero:SetSize(heroW, topH)
        side:ClearAllPoints()
        side:SetPoint("TOPLEFT", hero, "TOPRIGHT", 22, 0)
        side:SetPoint("RIGHT", -18, 0)
        side:SetHeight(topH)
        local y = -16
        for i, r in ipairs(side.rows) do
            if i == #BIG + 1 then
                side.moveLabel:ClearAllPoints()
                side.moveLabel:SetPoint("TOPLEFT", side, "TOPLEFT", 0, y - 8)
                y = y - 24
            end
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", side, "TOPLEFT", 0, y)
            r:SetPoint("RIGHT", side, "RIGHT", 0, 0)
            y = y - 32
        end
        side.hint:ClearAllPoints()
        side.hint:SetPoint("TOPLEFT", side, "TOPLEFT", 0, y - 6)
        FT.Debounce("todayRightNow", 0.05, function() if T.FillRightNow then T.FillRightNow() end end)
    end)
    T.BuildNews(p, box)
end

-- the newest price anyone saw (yours, a Wolf's, the feed's)
local seenAt = 0
FT.On("FT_SCAN_DONE", function() seenAt = time() end)
FT.On("FT_PRICES_CHANGED", function(source) if source and source ~= "feed" and source ~= "clear" and source ~= "de" then seenAt = time() end end)
FT.On("FT_PEER_PRICES", function() seenAt = time() end)
local function Fresh()
    local t = seenAt
    if FT.Net and FT.Net.lastLive and FT.Net.lastLive.t and FT.Net.lastLive.t > t then t = FT.Net.lastLive.t end
    local F = FT.Feed
    local h = F and F.House and F.House()
    if h and h.t and h.t > t then t = h.t end
    return t > 0 and t or nil
end

-- the hour's line, smoothed over three hours (Jay signed off on it): each point the mean of itself and its neighbours
-- that were seen; the newest stays as it is, so the line ends where the price is
local function Smooth(s)
    if not s or s.range ~= "1D" then return s end
    local v, out = s.values, {}
    for i = 1, s.n do
        if v[i] then
            if i == s.n then out[i] = v[i]
            else
                local sum, k = 0, 0
                for j = i - 1, i + 1 do if v[j] then sum, k = sum + v[j], k + 1 end end
                out[i] = sum / k
            end
        end
    end
    local c = {}
    for key, val in pairs(s) do c[key] = val end
    c.values = out
    return c
end

local function TimeFmt(t, d, short)
    if not t then return "" end
    if d and d.range == "1D" then
        local s = date("%a %I %p", t):gsub(" 0", " "):gsub("AM", "am"):gsub("PM", "pm")
        return short and s or date("%a %I:%M %p", t):gsub(" 0", " "):gsub("AM", "am"):gsub("PM", "pm")
    end
    return date("%b %d", t):gsub(" 0", " ")
end
local function Since(sec)
    if sec < 3600 then return string.format(L["in %d min"], math.max(1, math.floor(sec / 60))) end
    local h = math.floor(sec / 3600 + 0.5)
    return h == 1 and L["in an hour"] or string.format(L["in %d hours"], h)
end

-- the groups on the right: the big three (always, in their order), then the three others that moved most today.
-- (Update 135) "today" is one number everywhere - the 1D line's own change over its last 24 hours, so the rows, the
-- title and the chart agree (Jay saw them disagree). Working out a group's line is heavy, so the movers' are worked
-- out one group a frame after the page opens (the page opens on what's known; the order settles a moment later).
-- Moving most: trade goods and consumables (class 7 and 0) - what Wolf's reads were tested on, and armour's
-- "Leather" isn't the leather market.
local dayOf, dayAt, queue, working = {}, nil, {}, false
local function DayOf(m)
    local v = dayOf[m.key]
    if v ~= nil then return v or nil end
    return nil
end
T.DayOf = function(key) local v = dayOf[key]; return v or nil end
local function Work()
    local E = FT.Engine
    local k = table.remove(queue, 1)
    if not k then
        working = false
        if T.FillRightNow then T.FillRightNow() end
        return
    end
    local sr = E and E.Series and E.Series(k, "1D")
    dayOf[k] = (sr and sr.day) or false
    C_Timer.After(0.03, Work)
end
function T.Groups()
    local E = FT.Engine
    local all = E and E.Movers and E.Movers() or {}
    local h = FT.Feed and FT.Feed.House and FT.Feed.House()
    local stamp = (h and h.t or 0) .. ":" .. #all
    if stamp ~= dayAt then wipe(dayOf); wipe(queue); dayAt = stamp end
    local byKey, big, rest = {}, {}, {}
    for _, m in ipairs(all) do byKey[m.key] = m end
    for _, k in ipairs(BIG) do big[#big + 1] = byKey[k] or { key = k, name = BIG_NAME[k], state = "quiet", missing = true } end
    local isBig = {}
    for _, k in ipairs(BIG) do isBig[k] = true end
    local todo = false
    for _, m in ipairs(all) do
        local cls = math.floor(m.key / 100)
        if not isBig[m.key] and (cls == 0 or cls == 7) and m.change then
            rest[#rest + 1] = m
            if dayOf[m.key] == nil then
                local queued = false
                for _, q in ipairs(queue) do if q == m.key then queued = true end end
                if not queued then queue[#queue + 1] = m.key end
                todo = true
            end
        end
    end
    if todo and not working then working = true; C_Timer.After(0.03, Work) end
    local function Ch(m) return DayOf(m) or m.change or 0 end
    table.sort(rest, function(a, b) return math.abs(Ch(a)) > math.abs(Ch(b)) end)
    for i = #rest, MOVERS + 1, -1 do rest[i] = nil end
    return big, rest
end

-- how many of a group's items you hold (your holdings, by the engine's groups)
local function Held()
    local E, out = FT.Engine, {}
    if not (E and E.Group and FT.Port and FT.Port.Holdings) then return out end
    for id, h in pairs(FT.Port.Holdings()) do
        local g = E.Group(id)
        if g and (h.total or 0) > 0 then out[g] = (out[g] or 0) + h.total end
    end
    return out
end
T.Held = Held

-- a series with no week of its own (every day at its usual, a flat line): no line drawn, a word instead
local function Flat(s)
    if not s then return true end
    local lo, hi, k = nil, nil, 0
    for i = 1, s.n or 0 do
        local v = s.values[i]
        if v then k = k + 1; lo = lo and math.min(lo, v) or v; hi = hi and math.max(hi, v) or v end
    end
    return k < 2 or (hi - lo) < 0.002
end

-- (Update 146) the line on its own: drawn with Right now, and again when prices come from another Wolf (cheap: the
-- charts aren't touched)
local function NetLine(box)
    local n = FT.Net and FT.Net.WolfsHere and FT.Net.WolfsHere() or 1
    local onChan = FT.Net and FT.Net.ChanID and FT.Net.ChanID()
    local t = Fresh()
    local bits = {}
    if onChan then bits[#bits + 1] = n == 1 and L["you're the first Wolf on your server this hour"] or string.format(L["%d Wolfs on your server"], n) end
    if t then
        -- (Update 146, Jay) where the newest prices came from, when it wasn't Blizzard's hourly read: another Wolf's
        -- scan, or the live prices Wolfs send as they play
        local pn = FT.priceNews
        local hf = FT.Feed and FT.Feed.House and FT.Feed.House()
        if pn and time() - pn.t <= 3600 and pn.t >= (hf and hf.t or 0) then
            if pn.kind == "scan" then
                bits[#bits + 1] = string.format(L["prices %s from %s's scan"], FT.Ago(pn.t), pn.who or "?")
            elseif pn.kind == "hourly" then
                -- (Update 150) Blizzard's hourly prices, passed on by another Wolf
                bits[#bits + 1] = string.format(L["Blizzard prices %s from %s"], FT.Ago(pn.t), pn.who or "?")
            else
                local k = FT.PriceSenders and FT.PriceSenders(600) or 1
                bits[#bits + 1] = k > 1 and string.format(L["prices %s from %d Wolfs"], FT.Ago(pn.t), k)
                    or string.format(L["prices %s from %s"], FT.Ago(pn.t), pn.who or "?")
            end
        else
            bits[#bits + 1] = string.format(L["prices %s"], FT.Ago(t))
        end
    end
    -- (Update 144, Jay: "a big part of the whole Wolf thing was to keep the prices fresh") the hourly file is only read
    -- at login or a /reload: once it's over 70 minutes old a newer one is waiting (the companion and the Den both
    -- bring one an hour), so the line says so - quietly, no chat, no pop-up
    local h = FT.Feed and FT.Feed.House and FT.Feed.House()
    local o = FT.Feed and FT.Feed.Overlay and FT.Feed.Overlay()
    if o and time() - o.t <= 70 * 60 then
        -- (Update 145, Jay's pick F2) a newer read came over the Wolf network: the calls are from it
        local clock = T.Clock and T.Clock(o.t) or date("%H:%M", o.t)
        bits[#bits + 1] = string.format(L["calls from the %s read"], clock)
    elseif h and h.t and h.t > 0 and time() - (o and o.t or h.t) > 70 * 60 and not (FT.Feed.HourAuto and FT.Feed.HourAuto()) then
        bits[#bits + 1] = L["/reload for the newest hourly prices"]
    end
    box.net:SetText(table.concat(bits, "  ·  "))
    UI.SetTexColor(box.netDot, onChan and "up" or "dim", 1)
    box.netDot:SetShown(#bits > 0)
end
FT.On("FT_PRICE_NEWS", function()
    FT.Debounce("todayNetLine", 2, function()
        local box = T.rightNow
        if box and box:IsVisible() then NetLine(box) end
    end)
end)

function T.FillRightNow()
    local box = T.rightNow
    if not (box and box:IsVisible()) then return end
    local E = FT.Engine
    local big, rest = T.Groups()
    NetLine(box)

    -- the chart: the one picked, else the big three's biggest mover
    local shown = {}
    for _, m in ipairs(big) do shown[#shown + 1] = m end
    for _, m in ipairs(rest) do shown[#shown + 1] = m end
    local pick
    for _, m in ipairs(shown) do if m.key == T.heroKey and not m.missing then pick = m end end
    if not pick then
        local most
        for _, m in ipairs(big) do
            if not m.missing then
                local sr = E.Series(m.key, "1D")
                local ch = math.abs((sr and sr.day) or m.change or 0)
                if not most or ch > most then pick, most = m, ch end
            end
        end
    end
    T.heroKey = pick and pick.key or nil
    local range = T.heroRange or "1D"
    local hero = box.hero
    for i, b in ipairs(hero.ranges) do
        local on = RANGES[i] == range
        UI.SetTexColor(b.bg, on and "accent" or "bg2", on and 0.22 or 1)
        UI.SetTextColor(b.text, on and "accent" or "dim")
    end
    hero.legend:SetText(FT.C("accent", "—") .. " " .. L["group price"] .. "    " .. FT.C("purple", "- -") .. " " .. L["normal"] .. "    "
        .. UI.Swatch(111, 143, 208) .. " " .. (range == "1D" and L["sold an hour"] or L["sold a day"]))
    if pick then
        local raw = E.Series(pick.key, range)
        local sm = Smooth(raw)
        local d1 = E.Series(pick.key, "1D")
        local ch = (d1 and d1.day) or pick.change
        local st = Shown(pick, ch)
        hero.chip:Set(st)
        hero.chip:Show()
        hero.name:SetText(pick.name or "")
        local headline = Pct(ch) .. " " .. L["today"]
        local turnText
        if d1 and d1.turn and d1.values[d1.turn] and d1.times[d1.turn] then
            local lastV, lastT
            for i = d1.n, 1, -1 do if d1.values[i] then lastV, lastT = d1.values[i], d1.times[i] break end end
            if lastV and lastT then
                headline = Pct(lastV / d1.values[d1.turn] - 1) .. " " .. Since(lastT - d1.times[d1.turn])
                local at = (T.Clock and T.Clock(d1.times[math.min(d1.n, d1.turn + 1)] or d1.times[d1.turn])) or ""
                local up = pick.l24 and pick.l24 >= 1.15 and math.floor((pick.l24 - 1) * 100 + 0.5)
                turnText = up and string.format(L["listings up %d%%  ·  %s"], up, at) or string.format(L["fell from %s"], at)
            end
        end
        hero.change:SetText(headline)
        UI.SetTextColor(hero.change, ChangeColor(st, ch))
        if sm and not Flat(sm) then
            -- (Update 135, Jay's pick) the line's end says it's against the usual: the title is the day's change
            hero.chart:SetData({ values = sm.values, n = sm.n, times = sm.times, sold = sm.sold, usual = 1,
                turn = range == "1D" and sm.turn or nil, turnText = range == "1D" and turnText or nil,
                fmt = function(v) return Pct(v - 1) end, endWord = L["vs normal"], usualWord = L["normal"], timeFmt = TimeFmt, range = range, nowWord = L["now"],
                name = pick.name, soldUnit = range == "1D" and L["an hour"] or L["a day"] })
            hero.empty:Hide()
        else
            hero.chart:Clear()
            hero.empty:SetText(range == "1W" and L["No week of prices for this group yet."] or L["The group lines come with the next price file."])
            hero.empty:Show()
        end
    else
        hero.chip:Hide()
        hero.name:SetText(L["The market"])
        hero.change:SetText("")
        hero.chart:Clear()
        hero.empty:Show()
    end

    -- the rows: the big three, then the movers - each its own day on one shared scale
    local held = Held()
    local lines, lo, hi = {}, nil, nil
    for i, m in ipairs(shown) do
        local sr = not m.missing and Smooth(E.Series(m.key, "1D")) or nil
        lines[i] = sr
        for j = 1, sr and sr.n or 0 do
            local v = sr.values[j]
            if v then lo = lo and math.min(lo, v) or v; hi = hi and math.max(hi, v) or v end
        end
    end
    if lo then local pad = math.max(0.01, (hi - lo) * 0.1); lo, hi = lo - pad, hi + pad end
    for i, r in ipairs(box.side.rows) do
        local m = shown[i]
        r.key = m and not m.missing and m.key or nil
        r.m = r.key and m or nil
        if m then
            local sr = lines[i]
            local ch = (sr and sr.day) or DayOf(m) or m.change
            local st = Shown(m, ch)
            r.chip:Set(st)
            r.name:SetText(m.name or "")
            r.pct:SetText(m.missing and FT.C("dim", "—") or Pct(ch))
            UI.SetTextColor(r.pct, ChangeColor(st, ch))
            if sr then r.spark:SetData({ values = sr.values, n = sr.n, lo = lo, hi = hi }) else r.spark:Clear() end
            local h = i > #BIG and held[m.key]
            r.hold:SetText(h and string.format(L["you hold %s"], FT.Num(h)) or "")
            local nameW = math.max(40, (r:GetWidth() or 300) - 70 - 16 - 84 - 46 - 30 - (h and (r.hold:GetStringWidth() + 10) or 0))
            r.name:SetWidth(nameW)
            local sel = m.key == T.heroKey
            UI.SetTexColor(r.bg, "accent", sel and 0.08 or 0)
            r:SetBorderColor(sel and "line" or "bg1", sel and 1 or 0)
            r:Show()
        else
            r:Hide()
        end
    end
    box.side.moveLabel:SetShown(#rest > 0)
    T.FillNews()
end

function T.FillPage()
    T.FillMoneyLine()
    T.FillRightNow()
end

for _, ev in ipairs({ "FT_GROUPS_CHANGED", "FT_NET_CHANNEL", "FT_PRICES_CHANGED", "FT_READ_CHANGED" }) do
    FT.On(ev, function() FT.Debounce("todayRightNow", 2, function() if T.FillRightNow then T.FillRightNow() end end) end)
end

---------------------------------------------------------------------------
-- (Update 135, Jay's signed picture) the news, where Your moves was: only stories that moved a market. The one that
-- moved it most leads - its groups as pills with today's change, what you hold in them beside it; a click opens it in
-- place (each group before it and now, against usual; what you hold and Wolf's call; the story's link in a box,
-- selected - Ctrl+C copies it, and the box says so). The others are a line each, newest first.
---------------------------------------------------------------------------
local OTHERS = 3
local function Pill(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(18)
    UI.Border(f, "line")
    f.text = UI.Text(f, 11, "text")
    f.text:SetPoint("LEFT", 6, 0)
    function f:Set(word)
        self.text:SetText(word)
        self:SetWidth(math.ceil(self.text:GetStringWidth()) + 12)
    end
    return f
end
local function Pills(parent, n)
    local t = {}
    for i = 1, n do t[i] = Pill(parent) end
    return t
end
local function LayPills(pills, anchor, words, x, y, rightAlign)
    local prev
    for i, p in ipairs(pills) do
        local w = words[i]
        p:SetShown(w ~= nil)
        if w then
            p:Set(w)
            p:ClearAllPoints()
            if rightAlign then
                if prev then p:SetPoint("RIGHT", prev, "LEFT", -6, 0) else p:SetPoint("RIGHT", anchor, "RIGHT", x, y) end
            else
                if prev then p:SetPoint("LEFT", prev, "RIGHT", 6, 0) else p:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", x, y) end
            end
            prev = p
        end
    end
end

function T.BuildNews(p, above)
    local box = UI.Panel(p, "bg1", "line")
    box:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -10)
    box:SetPoint("BOTTOMRIGHT", -12, 12)
    T.newsBox = box
    -- (Update 149) nothing in it draws outside it, whatever the window's size
    if box.SetClipsChildren then box:SetClipsChildren(true) end
    box.label = UI.Text(box, 11, "muted")
    box.label:SetPoint("TOPLEFT", 18, -12)
    box.label:SetText(L["NEWS"])
    box.hint = UI.Text(box, 10, "dim", "RIGHT")
    box.hint:SetPoint("TOPRIGHT", -18, -12)
    box.hint:SetText(L["stories that moved a market  ·  Wowhead, checked every 10 minutes"])
    box.empty = UI.Text(box, 12, "dim")
    box.empty:SetPoint("TOPLEFT", 18, -40)
    box.empty:SetText(L["No story moved a market this week."])

    local lead = CreateFrame("Button", nil, box)
    box.lead = lead
    lead:SetPoint("TOPLEFT", 18, -32)
    lead:SetPoint("RIGHT", -18, 0)
    lead.bg = UI.RoundTex(lead, "BACKGROUND", "accent", 0.06)
    lead.bg:SetAllPoints()
    lead.edge = UI.Border(lead, "line")
    lead.tag = Chip(lead, 46)
    lead.tag:Paint("NEWS", "accent")
    lead.tag:SetPoint("TOPLEFT", 10, -10)
    lead.ago = UI.Text(lead, 10, "dim")
    lead.ago:SetPoint("LEFT", lead.tag, "RIGHT", 10, 0)
    lead.close = UI.Button(lead, L["Close"], 60, 18, "ghost", function() T.newsOpen = false; T.FillNews() end)
    lead.close:SetPoint("TOPRIGHT", -10, -8)
    lead.head = UI.Text(lead, 14, "text")
    lead.head:SetPoint("TOPLEFT", lead.tag, "BOTTOMLEFT", 0, -8)
    lead.head:SetPoint("RIGHT", lead, "RIGHT", -290, 0)
    lead.head:SetJustifyV("TOP")
    if lead.head.SetWordWrap then lead.head:SetWordWrap(true) end
    if lead.head.SetMaxLines then lead.head:SetMaxLines(2) end
    lead.pills = Pills(lead, 4)
    -- beside it: what you hold in it
    lead.rule = UI.Tex(lead, "ARTWORK", "line", 1)
    lead.rule:SetWidth(1)
    lead.rule:SetPoint("TOPRIGHT", -270, -10)
    lead.rule:SetPoint("BOTTOMRIGHT", -270, 10)
    lead.holdLabel = UI.Text(lead, 10, "dim")
    lead.holdLabel:SetPoint("TOPLEFT", lead, "TOPRIGHT", -256, -12)
    lead.holdLabel:SetText(L["WHAT YOU HOLD IN IT"])
    lead.hold = {}
    for i = 1, 3 do
        local t = UI.Text(lead, i == 1 and 13 or 11, i == 1 and "text" or "muted")
        t:SetPoint("TOPLEFT", lead.holdLabel, "BOTTOMLEFT", 0, -6 - (i - 1) * 18)
        t:SetPoint("RIGHT", lead, "RIGHT", -12, 0)
        if t.SetWordWrap then t:SetWordWrap(false) end
        lead.hold[i] = t
    end
    -- opened: each group before and now, and the link
    lead.movedLabel = UI.Text(lead, 10, "dim")
    lead.movedLabel:SetText(L["WHAT IT MOVED  ·  BEFORE IT › NOW, VS NORMAL"])
    lead.moved = {}
    for i = 1, 4 do
        local t = UI.Text(lead, 12, "text")
        if t.SetWordWrap then t:SetWordWrap(false) end
        lead.moved[i] = t
    end
    lead.linkLabel = UI.Text(lead, 10, "dim")
    lead.linkLabel:SetText(L["THE STORY"])
    local link = CreateFrame("EditBox", nil, lead)
    lead.link = link
    link:SetHeight(UI.ControlH(22))
    link:SetAutoFocus(false)
    link:SetFont(UI.FONT, UI.Size(11), "")
    link:SetTextColor(UI.RGB("text"))
    link:SetTextInsets(6, 6, 0, 0)
    UI.Fill(link, "bg2")
    UI.Border(link, "accent", 0.7)
    lead.copied = UI.Text(lead, 11, "up")
    -- read only: whatever is typed, the link comes back, selected; Ctrl+C: said beside it (nothing in chat)
    link:SetScript("OnTextChanged", function(self, typed)
        if typed then self:SetText(self.url or ""); self:HighlightText() end
    end)
    link:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    link:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    link:SetScript("OnKeyDown", function(self, key)
        if key == "C" and IsControlKeyDown and IsControlKeyDown() then
            T.newsCopied = self.url
            C_Timer.After(0, function() lead.copied:SetText(UI.TICK .. " " .. L["Copied - paste it in your browser"]) end)
        end
    end)
    -- (Update 153, Jay's NC3) a click opens the story's card over Wolf (UI/TabFund.lua): nothing opens inside the tile
    lead:SetScript("OnClick", function(self) if self.x and FT.NewsCard then FT.NewsCard.Open(self.x) end end)

    box.rows = {}
    for i = 1, OTHERS do
        local r = CreateFrame("Button", nil, box)
        r:SetHeight(26)
        r.rule = UI.HLine(r, "line", 0.7)
        r.rule:SetPoint("TOPLEFT", 0, 0)
        r.rule:SetPoint("TOPRIGHT", 0, 0)
        r.ago = UI.Text(r, 10, "dim")
        r.ago:SetPoint("LEFT", 0, 0)
        r.ago:SetWidth(64)
        r.head = UI.Text(r, 12, "text")
        r.head:SetPoint("LEFT", 70, 0)
        if r.head.SetWordWrap then r.head:SetWordWrap(false) end
        r.pills = Pills(r, 3)
        r:SetScript("OnClick", function(self) if self.x and FT.NewsCard then FT.NewsCard.Open(self.x) end end)
        box.rows[i] = r
    end
end

-- the stories this week that touched a group Wolf reads (by today's move, biggest first: that one leads)
function T.BigStories()
    local E = FT.Engine
    local byKey = {}
    for _, m in ipairs(E and E.Movers and E.Movers() or {}) do byKey[m.key] = m end
    local out = {}
    for _, x in ipairs(T.NewsRows and T.NewsRows(7) or {}) do
        local moved, most = {}, 0
        -- (Update 144) a story naming items, not groups (the Intel writer's): its items' groups
        local gs = FT.Invest and FT.Invest.GroupsOf and FT.Invest.GroupsOf(x.e) or (type(x.e.groups) == "table" and x.e.groups)
        for _, gk in ipairs(gs or {}) do
            local m = byKey[gk]
            if m and m.change then moved[#moved + 1] = m; most = math.max(most, math.abs((T.DayOf(m.key)) or m.change)) end
        end
        if #moved > 0 then
            table.sort(moved, function(a, b) return math.abs(a.change) > math.abs(b.change) end)
            out[#out + 1] = { e = x.e, seen = x.seen, moved = moved, most = most }
        end
    end
    return out
end

-- how long ago: from when it was posted (the news watcher stamps it, Update 135), else from the day it was seen.
-- short: "12 min", "4 hr" (the lines); long: "3 hours ago" (the lead)
local function Ago(x, short)
    local at = tonumber(x.e.at)
    local sec = at and (time() - at)
    if sec and sec >= 0 and sec < 2 * 86400 then
        if sec < 3600 then
            local m = math.max(1, math.floor(sec / 60))
            return short and string.format(L["%d min"], m) or string.format(L["%d min ago"], m)
        end
        local h = math.floor(sec / 3600)
        if short then return string.format(L["%d hr"], h) end
        return h == 1 and L["an hour ago"] or string.format(L["%d hours ago"], h)
    end
    local d = FT.Day() - (x.seen or FT.Day())
    if d <= 0 then return L["today"] end
    if d == 1 then return L["yesterday"] end
    return string.format(short and L["%d days"] or L["%d days ago"], d)
end
T.NewsAgo = function(x) return Ago(x) end
local function DayChange(m)
    local sr = FT.Engine.Series(m.key, "1D")
    return (sr and sr.day) or m.change or 0, sr
end
local function PillWord(m)
    local ch = DayChange(m)
    return (m.name or "") .. "  " .. FT.C(ch >= 0.005 and "up" or (ch <= -0.005 and "down" or "dim"), Pct(ch))
end

function T.FillNews()
    local box = T.newsBox
    if not (box and box:IsVisible()) then return end
    local stories = T.BigStories()
    local lead
    for _, x in ipairs(stories) do if T.newsLead and x.e == T.newsLead then lead = x end end
    if not lead then
        for _, x in ipairs(stories) do if not lead or x.most > lead.most then lead = x end end
    end
    box.empty:SetShown(lead == nil)
    local L_ = box.lead
    L_:SetShown(lead ~= nil)
    for _, r in ipairs(box.rows) do r:Hide() end
    if not lead then return end
    -- (153) the story opens in its own card now (FT.NewsCard): the tile stays closed
    local open = false
    L_.x = lead
    local src = FT.Intel and FT.Intel.Source and FT.Intel.Source(lead.e.src)
    L_.ago:SetText(((src and src.name) or "") .. "  ·  " .. Ago(lead))
    L_.head:SetText(lead.e.text or (T.Headline and T.Headline(lead.e)) or "")
    local words = {}
    for i = 1, math.min(4, #lead.moved) do words[i] = PillWord(lead.moved[i]) end
    if open then words = {} end
    LayPills(L_.pills, L_.head, words, 0, -8)
    L_.close:SetShown(open)
    -- what you hold in its groups: the biggest by worth
    local E, P = FT.Engine, FT.Port
    local best, bestV
    local inGroup = {}
    for _, m in ipairs(lead.moved) do inGroup[m.key] = m end
    for id, h in pairs(P and P.Holdings and P.Holdings() or {}) do
        local g = E and E.Group and E.Group(id)
        if g and inGroup[g] and (h.total or 0) > 0 then
            local v = (P.UnitValue and P.UnitValue(id) or 0) * h.total
            if not bestV or v > bestV then best, bestV = { id = id, n = h.total, g = inGroup[g] }, v end
        end
    end
    if best then
        L_.hold[1]:SetText(FT.Num(best.n) .. " " .. (FT.Name(best.id) or "?"))
        -- (Update 149) and, made by a recipe, what one costs to craft
        local craftCost
        local r = FT.Craft and ((FT.Craft.Best and FT.Craft.Best(best.id)) or (FT.Craft.RecipeFor and FT.Craft.RecipeFor(best.id)))
        if r then
            local e = FT.Craft.Eval(r)
            if e.cost and e.cost > 0 and e.complete ~= false then craftCost = e.cost end
        end
        -- (fitted: on a narrow window the last bit goes rather than the line being cut)
        UI.FitBits(L_.hold[2], L["worth"] .. " " .. FT.C("text", FT.Money(math.floor(bestV or 0), "short")) .. " " .. L["now"]
            .. (craftCost and (FT.C("dim", "  ·  ") .. string.format(L["%s each to craft"], FT.C("text", FT.Money(math.floor(craftCost), "short")))) or "")
            .. (open and "" or ("  ·  " .. PillWord(best.g) .. " " .. L["today"])))
        local c = open and E and E.Call and E.Call(best.id)
        if open then
            L_.hold[3]:SetText(c and c.have and (L["Wolf:"] .. " " .. FT.C(c.verdict == "BUY" and "up" or (c.verdict == "WAIT" and "down" or "accent"), c.have)
                .. ((c.short and c.short ~= "") and FT.C("muted", " - " .. c.short) or "")) or "")
        else
            L_.hold[3]:SetText(FT.C("accent", L["Click: the story's card"]))
        end
    else
        L_.hold[1]:SetText(FT.C("dim", L["Nothing of yours in it."]))
        L_.hold[2]:SetText("")
        L_.hold[3]:SetText(open and "" or FT.C("accent", L["Click: the story's card"]))
    end
    -- opened: before and now for each group, and the link.
    -- (Update 149, Jay's screenshot: the opened story ran out of the window, over the footer and the game) it fits the
    -- news box: room is the box's height. When the signed layout (the link under the groups) doesn't fit, the link
    -- moves up beside the source and Close; if it still doesn't, fewer groups show ("+N more" on their label)
    local url = lead.e.url
    local headH = L_.head:GetStringHeight() or 16
    local top = 10 + 18 + 8 + headH                       -- the tag row and the headline
    local room = math.max(80, (box:GetHeight() or 0) - 32 - 12)
    local holdH = 12 + 6 + 18 * 3                          -- what you hold in it: its label and three lines
    -- tight: what you hold moves up beside the headline (under the tag row, clear of Close)
    local holdUp = open and (top + 10 + holdH + 10 > room)
    local holdTop = holdUp and (10 + 18 + 8) or (top + 10)
    -- the link's row, when it's under the groups, runs the whole width: under both columns
    local function Need(rows, linkUp)
        local left = top + 10 + 14 + rows * 17
        return math.max(left, holdTop + holdH) + ((url and not linkUp) and 36 or 0) + 10
    end
    local movedShown = open and math.min(4, #lead.moved) or 0
    local linkUp = false
    if open then
        if url and Need(movedShown, false) > room then linkUp = true end
        while movedShown > 1 and Need(movedShown, linkUp) > room do movedShown = movedShown - 1 end
    end
    -- and if even that column runs past the bottom, its last lines go (the call first, then the worth)
    local holdLines = 3
    if open then
        while holdLines > 1 and holdTop + 12 + 6 + 18 * holdLines + 10 > room do holdLines = holdLines - 1 end
    end
    for i = 1, 3 do L_.hold[i]:SetShown(i <= holdLines) end
    L_.movedLabel:SetShown(open)
    if open then
        local more = #lead.moved - movedShown
        L_.movedLabel:SetText(L["WHAT IT MOVED  ·  BEFORE IT › NOW, VS NORMAL"] .. (more > 0 and ("  ·  " .. string.format(L["+%d more"], more)) or ""))
    end
    for i, t in ipairs(L_.moved) do
        local m = i <= movedShown and lead.moved[i]
        t:SetShown(m and true or false)
        if m then
            -- before: the line a day back; now: its end - both against normal; then the day's change (the same numbers the
            -- rows and the chart show)
            local ch, d1 = DayChange(m)
            local before, now
            if d1 and d1.n then
                local li
                for j = d1.n, 1, -1 do if d1.values[j] then now, li = d1.values[j], j break end end
                if li then for j = li - 24, 1, -1 do if d1.values[j] then before = d1.values[j] break end end end
            end
            t:SetText((m.name or "") .. "   " .. (before and (FT.C("dim", Pct(before - 1)) .. FT.C("dim", "  ›  ")) or "") .. (now and Pct(now - 1) or "")
                .. "   " .. FT.C(ch >= 0 and "up" or "down", "(" .. Pct(ch) .. ")"))
        end
    end
    L_.linkLabel:SetShown(open and url ~= nil and not linkUp)
    L_.link:SetShown(open and url ~= nil)
    L_.copied:SetShown(open and url ~= nil)
    if open and url then
        L_.link.url = url
        L_.link:SetText(url)
        L_.copied:SetText(T.newsCopied == url and (UI.TICK .. " " .. L["Copied - paste it in your browser"]) or FT.C("dim", L["Ctrl+C to copy"]))
    end
    -- the lead's height: closed, its headline and pills; opened, the groups and the link under them
    local y = -top - (open and 0 or (8 + 18))
    L_.holdLabel:ClearAllPoints()
    L_.holdLabel:SetPoint("TOPLEFT", L_, "TOPRIGHT", -256, open and -holdTop or -12)
    L_.rule:ClearAllPoints()
    L_.rule:SetPoint("TOPRIGHT", L_, "TOPRIGHT", -270, open and -holdTop or -10)
    if open then
        L_.movedLabel:ClearAllPoints()
        L_.movedLabel:SetPoint("TOPLEFT", L_, "TOPLEFT", 10, y - 10)
        L_.movedLabel:SetPoint("RIGHT", L_, "RIGHT", -280, 0)
        for i = 1, movedShown do
            L_.moved[i]:ClearAllPoints()
            L_.moved[i]:SetPoint("TOPLEFT", L_.movedLabel, "BOTTOMLEFT", 0, -4 - (i - 1) * 17)
            L_.moved[i]:SetPoint("RIGHT", L_, "RIGHT", -280, 0)
        end
        local yHold = -holdTop - (12 + 6 + 18 * holdLines)
        y = y - 10 - 14 - movedShown * 17
        -- (under the groups, the link's row starts below both columns)
        if url and not linkUp then y = math.min(y, yHold) end
        local ruleY = math.min(y, yHold) -- the divider stops above the link's row
        if url and linkUp then
            -- up top: the box between the source and Close, "Ctrl+C to copy" beside Close
            L_.copied:ClearAllPoints()
            L_.copied:SetPoint("RIGHT", L_.close, "LEFT", -10, 0)
            L_.link:ClearAllPoints()
            L_.link:SetPoint("LEFT", L_.ago, "RIGHT", 12, 0)
            L_.link:SetPoint("RIGHT", L_.copied, "LEFT", -10, 0)
        elseif url then
            L_.linkLabel:ClearAllPoints()
            L_.linkLabel:SetPoint("TOPLEFT", L_, "TOPLEFT", 10, y - 14)
            L_.link:ClearAllPoints()
            L_.link:SetPoint("LEFT", L_.linkLabel, "RIGHT", 10, 0)
            L_.link:SetPoint("RIGHT", L_, "RIGHT", -240, 0)
            L_.copied:ClearAllPoints()
            L_.copied:SetPoint("LEFT", L_.link, "RIGHT", 10, 0)
            L_.copied:SetPoint("RIGHT", L_, "RIGHT", -10, 0)
            y = y - 14 - 22
        end
        y = math.min(y, yHold)
        L_.rule:SetPoint("BOTTOMRIGHT", L_, "TOPRIGHT", -270, ruleY - 2)
    end
    local leadH = math.max(open and 120 or 76, -y + 10)
    if open then leadH = math.min(leadH, room) end
    L_:SetHeight(leadH)
    if not open then L_.rule:SetPoint("BOTTOMRIGHT", L_, "BOTTOMRIGHT", -270, 10) end
    -- the other stories, a line each, newest first (as many as fit)
    local others = {}
    for _, x in ipairs(stories) do if x ~= lead then others[#others + 1] = x end end
    table.sort(others, function(a, b) return a.seen > b.seen end)
    local room = math.floor(((box:GetHeight() or 0) - 32 - leadH - 8) / 28)
    for i, r in ipairs(box.rows) do
        local x = i <= room and others[i]
        r.x = x or nil
        r:SetShown(x and true or false)
        if x then
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", L_, "BOTTOMLEFT", 0, -6 - (i - 1) * 28)
            r:SetPoint("RIGHT", box, "RIGHT", -18, 0)
            r.ago:SetText(Ago(x, true))
            local w = {}
            for k = 1, math.min(3, #x.moved) do w[k] = PillWord(x.moved[k]) end
            LayPills(r.pills, r, w, 0, 0, true)
            local pillsW = 0
            for k, pp in ipairs(r.pills) do if w[k] then pillsW = pillsW + pp:GetWidth() + 6 end end
            r.head:SetText(x.e.text or "")
            r.head:SetWidth(math.max(60, (r:GetWidth() or 600) - 70 - pillsW - 12))
        end
    end
end
