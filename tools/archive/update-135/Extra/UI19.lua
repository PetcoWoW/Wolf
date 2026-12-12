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

local ROWS, MOVES = 3, 2
local STATE = {
    falling = { "FALLING", "down" }, watching = { "WATCH", "orange" }, settling = { "SETTLED", "up" }, quiet = { "STEADY", "dim" },
}
local KIND = { WARN = { "FALLING", "down" }, READY = { "READY", "purple" }, CRAFT = { "CRAFT", "purple" }, SELL = { "SELL", "up" },
    BUY = { "BUY", "up" }, FLIP = { "BUY", "up" }, FARM = { "FARM", "orange" }, HOLD = { "HOLD", "dim" }, KEEP = { "KEEP", "dim" } }
local RANGES = { "1D", "1W", "1M" }

local function Pct(v)
    if not v then return "" end
    local p = math.floor(v * 100 + (v < 0 and -0.5 or 0.5))
    if p == 0 then return "+0%" end
    return (p > 0 and "+" or "−") .. math.abs(p) .. "%"
end
local function ChangeColor(state, ch)
    if state == "falling" then return "down" end
    if state == "watching" then return "orange" end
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
    T.own, T.moneyLine = own, own
    return own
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
    art.line.frame:SetPoint("BOTTOMRIGHT", art, "BOTTOMRIGHT", -14, 8)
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
    m.parts:ClearAllPoints(); m.parts:SetPoint("TOPLEFT", m, "TOPLEFT", x, -38); m.parts:SetPoint("RIGHT", -18, 0)
    local lastMove, dayMove = P.WorthMoves()
    local today = dayMove or lastMove
    T.LayMoneyArt()
    T.FillMoneyArt(today or 0)
    if today and today ~= 0 then
        m.change:Set(today, today > 0 and "+" or "-", " " .. L["today"], today > 0 and "up" or "down")
    else
        m.change:Set(0, "", "", "dim")
        m.change.parts[1].t:SetText(L["no change today"]); m.change.parts[1].d:Hide()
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
local function MoveRow(parent)
    local m = CreateFrame("Button", nil, parent)
    m:SetHeight(UI.RowH(52))
    m.sep = UI.HLine(m, "line", 0.7)
    m.sep:SetPoint("TOPLEFT", 0, 0)
    m.sep:SetPoint("TOPRIGHT", 0, 0)
    m.hl = UI.RoundTex(m, "BACKGROUND", "bg2", 0)
    m.hl:SetAllPoints()
    m.chip = Chip(m, 78)
    m.chip:SetPoint("LEFT", 0, 0)
    m.icon = UI.Icon(m, 30)
    m.icon:SetPoint("LEFT", 92, 0)
    m.go = UI.Button(m, L["Show me"], 96, 26, "default", function() m:Do() end)
    m.go:SetPoint("RIGHT", 0, 0)
    m.value = Coins(m, 15, "up", "RIGHT")
    m.value:SetPoint("TOPRIGHT", m.go, "TOPLEFT", -16, 2)
    m.meta = UI.Text(m, 10, "dim", "RIGHT")
    m.meta:SetPoint("TOPRIGHT", m.go, "BOTTOMLEFT", -16, 2)
    m.meta:SetWidth(150)
    m.title = UI.Text(m, 14, "text")
    m.title:SetPoint("TOPLEFT", m.icon, "TOPRIGHT", 12, 1)
    m.title:SetPoint("RIGHT", m, "RIGHT", -290, 0)
    m.line = UI.Text(m, 11, "muted")
    m.line:SetPoint("TOPLEFT", m.title, "BOTTOMLEFT", 0, -4)
    m.line:SetPoint("RIGHT", m, "RIGHT", -290, 0)
    for _, t in ipairs({ m.title, m.line }) do if t.SetWordWrap then t:SetWordWrap(false) end end
    function m:Do()
        local x = self.move
        if not x then return end
        if FT.Trust and FT.Trust.Took then FT.Trust.Took(x) end
        if x.click then return x.click() end
        if x.id and not UI.ItemClick(x.id) then
            if FT.Trust and FT.Trust.ShowCall and not x.case then FT.Trust.ShowCall(x) else FT.PeekItem(x.id) end
        end
    end
    m:SetScript("OnClick", function(self) self:Do() end)
    m:SetScript("OnEnter", function(self)
        UI.SetTexColor(self.hl, "bg2", 0.6)
        local x = self.move
        if not x then return end
        -- the whole case on hover: every reason, the proof (the old row's long line lives here now)
        if FT.Trust and FT.Trust.CallTip and not x.case then return FT.Trust.CallTip(self, x) end
        if x.id then UI.TipItem(self, x.id) else GameTooltip:SetOwner(self, "ANCHOR_RIGHT") end
        if x.what and x.what ~= "" then GameTooltip:AddLine(" "); UI.TipWords(x.what, true) end
        GameTooltip:Show()
    end)
    m:SetScript("OnLeave", function(self) UI.SetTexColor(self.hl, "bg2", 0); GameTooltip:Hide() end)
    function m:Fill(x)
        self.move = x
        local k = KIND[x.best and x.best.kind or ""] or { x.label or x.tag or "MOVE", "accent" }
        self.chip:Paint(k[1], k[2])
        if x.id then self.icon:SetItem(x.id) elseif x.icon then self.icon:SetIcon(x.icon) end
        self.icon:SetShown(x.id ~= nil or x.icon ~= nil)
        local head = tostring(x.head or x.name or (x.id and FT.Name(x.id)) or ""):gsub("|H.-|h", ""):gsub("|h", "")
        UI.FitBits(self.title, head)
        local line = x.short or tostring(x.what or ""):match("^[^.]+") or ""
        UI.FitBits(self.line, line)
        local bits = {}
        if x.warn then
            self.value:Show()
            self.value:Set(x.worth or x.raw or 0, "", "", "up")
            bits[1] = L["worth now"]
        else
            local raw = x.raw or (type(x.amount) == "number" and x.amount) or nil
            self.value:SetShown(raw ~= nil and raw > 0)
            if raw then self.value:Set(raw, "+", "", "up") end
            local mins = T.Minutes and T.Minutes(x)
            if mins then bits[#bits + 1] = mins end
        end
        if x.sure and x.sure ~= "" then bits[#bits + 1] = x.sure end
        self.meta:SetText(table.concat(bits, "  ·  "))
        self.go:SetLabel(x.go or L["Show me"])
        self.go:SetActive(x.best and x.best.kind == "READY" or false)
    end
    return m
end

function T.BuildPage(p)
    BuildMoney(p)
    local box = UI.Panel(p, "bg1", "line")
    box:SetPoint("TOPLEFT", T.own, "BOTTOMLEFT", 0, -10)
    box:SetPoint("BOTTOMRIGHT", -12, 12)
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
        if i == #RANGES then b:SetPoint("TOPRIGHT", 0, 0) else b:SetPoint("RIGHT", hero.ranges[i + 1], "LEFT", -4, 0) end
        b:SetScript("OnClick", function() T.heroRange = r; T.FillRightNow() end)
        hero.ranges[i] = b
    end
    hero.chart = UI.GlowChart(hero)
    hero.chart.canvas:SetPoint("TOPLEFT", 0, -28)
    hero.chart.canvas:SetPoint("BOTTOMRIGHT", 0, 18)
    hero.legend = UI.Text(hero, 10, "dim")
    hero.legend:SetPoint("BOTTOMLEFT", 0, 2)
    hero.legend:SetText(FT.C("accent", "—") .. " " .. L["group price"] .. "    " .. FT.C("purple", "- -") .. " " .. L["usual"] .. "    " .. FT.C("blue", "▮") .. " " .. L["sold"])
    hero.empty = UI.Text(hero, 12, "muted", "CENTER")
    hero.empty:SetPoint("CENTER", hero.chart.canvas, "CENTER")
    hero.empty:SetText(L["The group lines come with the next price file."])

    -- the right: three groups on one scale, then the news
    local side = CreateFrame("Frame", nil, box)
    box.side = side
    side.hint = UI.Text(side, 10, "dim")
    side.hint:SetPoint("TOPLEFT", 0, 0)
    side.hint:SetText(L["Tap a group to chart it"])
    side.rows = {}
    for i = 1, ROWS do
        local r = CreateFrame("Button", nil, side)
        r:SetHeight(32)
        r.bg = UI.RoundTex(r, "BACKGROUND", "accent", 0)
        r.bg:SetAllPoints()
        r.edge = UI.Border(r, "line")
        r.chip = Chip(r, 74)
        r.chip:SetPoint("LEFT", 8, 0)
        r.pct = UI.Text(r, 13, "dim", "RIGHT")
        r.pct:SetPoint("RIGHT", -8, 0)
        r.pct:SetWidth(46)
        r.spark = UI.GlowChart(r, { compact = true })
        r.spark.canvas:SetSize(90, 22)
        r.spark.canvas:SetPoint("RIGHT", r.pct, "LEFT", -8, 0)
        r.name = UI.Text(r, 13, "text")
        r.name:SetPoint("LEFT", r.chip, "RIGHT", 10, 0)
        r.name:SetPoint("RIGHT", r.spark.canvas, "LEFT", -6, 0)
        if r.name.SetWordWrap then r.name:SetWordWrap(false) end
        r:SetScript("OnClick", function(self) if self.key then T.heroKey = self.key; T.FillRightNow() end end)
        side.rows[i] = r
    end
    local card = CreateFrame("Button", nil, side)
    side.news = card
    UI.Fill(card, "bg0", 0.6)
    UI.Border(card, "line")
    card.tag = Chip(card, 46)
    card.tag:Paint("NEWS", "accent")
    card.tag:SetPoint("TOPLEFT", 10, -10)
    card.head = UI.Text(card, 12, "text")
    card.head:SetPoint("TOPLEFT", card.tag, "TOPRIGHT", 10, 1)
    card.head:SetPoint("RIGHT", -10, 0)
    card.head:SetJustifyV("TOP")
    if card.head.SetWordWrap then card.head:SetWordWrap(true) end
    if card.head.SetMaxLines then card.head:SetMaxLines(2) end
    card.means = UI.Text(card, 11, "muted")
    card.means:SetPoint("BOTTOMLEFT", 10, 9)
    card.means:SetPoint("RIGHT", -10, 0)
    if card.means.SetWordWrap then card.means:SetWordWrap(true) end
    if card.means.SetMaxLines then card.means:SetMaxLines(2) end
    card:SetScript("OnClick", function(self)
        local e = self.e
        if e and e.url and FT.ShowLink then FT.ShowLink(T.Headline and T.Headline(e) or e.text or "", e.text or "", e.url) end
    end)

    -- your moves, inside the panel
    box.movesLabel = UI.Text(box, 11, "muted")
    box.movesLabel:SetText(L["YOUR MOVES"])
    T.moveRows = {}
    for i = 1, MOVES do T.moveRows[i] = MoveRow(box) end
    box.quiet = UI.Text(box, 12, "dim")
    box.quiet:SetText(L["No move worth making right now."])

    UI.OnSize(box, function(self, w, h)
        local rowH = UI.RowH(52)
        local movesH = 22 + MOVES * (rowH + 4)
        local topH = math.max(120, h - 36 - movesH - 18)
        local heroW = math.floor((w - 36 - 22) * 0.6)
        hero:ClearAllPoints()
        hero:SetPoint("TOPLEFT", 18, -34)
        hero:SetSize(heroW, topH)
        side:ClearAllPoints()
        side:SetPoint("TOPLEFT", hero, "TOPRIGHT", 22, 0)
        side:SetPoint("RIGHT", -18, 0)
        side:SetHeight(topH)
        for i, r in ipairs(side.rows) do
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", side, "TOPLEFT", 0, -(18 + (i - 1) * 38))
            r:SetPoint("RIGHT", side, "RIGHT", 0, 0)
        end
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", side, "TOPLEFT", 0, -(18 + ROWS * 38 + 8))
        card:SetPoint("RIGHT", side, "RIGHT", 0, 0)
        card:SetHeight(UI.RowH(70))
        self.movesLabel:ClearAllPoints()
        self.movesLabel:SetPoint("TOPLEFT", hero, "BOTTOMLEFT", 0, -14)
        for i, m in ipairs(T.moveRows) do
            m:ClearAllPoints()
            m:SetPoint("TOPLEFT", self, "TOPLEFT", 18, -(34 + topH + 14 + 18 + (i - 1) * (rowH + 4)))
            m:SetPoint("RIGHT", self, "RIGHT", -18, 0)
        end
        self.quiet:ClearAllPoints()
        self.quiet:SetPoint("TOPLEFT", self.movesLabel, "BOTTOMLEFT", 0, -12)
        FT.Debounce("todayRightNow", 0.05, function() if T.FillRightNow then T.FillRightNow() end end)
    end)
end

-- the newest price anyone saw (yours, a Wolf's, the feed's)
local seenAt = 0
FT.On("FT_SCAN_DONE", function() seenAt = time() end)
FT.On("FT_PRICES_CHANGED", function(source) if source and source ~= "feed" and source ~= "clear" then seenAt = time() end end)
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

function T.FillRightNow()
    local box = T.rightNow
    if not (box and box:IsVisible()) then return end
    local E = FT.Engine
    local movers = E and E.Movers and E.Movers(ROWS) or {}
    local n = FT.Net and FT.Net.WolfsHere and FT.Net.WolfsHere() or 1
    local onChan = FT.Net and FT.Net.ChanID and FT.Net.ChanID()
    local t = Fresh()
    local bits = {}
    if onChan then bits[#bits + 1] = n == 1 and L["you're the first Wolf on your server this hour"] or string.format(L["%d Wolfs on your server"], n) end
    if t then bits[#bits + 1] = string.format(L["prices %s"], FT.Ago(t)) end
    box.net:SetText(table.concat(bits, "  ·  "))
    UI.SetTexColor(box.netDot, onChan and "up" or "dim", 1)
    box.netDot:SetShown(#bits > 0)

    local pick
    for _, m in ipairs(movers) do if m.key == T.heroKey then pick = m end end
    pick = pick or movers[1]
    T.heroKey = pick and pick.key or nil
    local range = T.heroRange or "1D"
    local hero = box.hero
    for i, b in ipairs(hero.ranges) do
        local on = RANGES[i] == range
        UI.SetTexColor(b.bg, on and "accent" or "bg2", on and 0.22 or 1)
        UI.SetTextColor(b.text, on and "accent" or "dim")
    end
    if pick then
        hero.chip:Set(pick.state)
        hero.chip:Show()
        hero.name:SetText(pick.name or "")
        local raw = E.Series(pick.key, range)
        local s = Smooth(raw)
        local d1 = E.Series(pick.key, "1D")
        local ch = (d1 and d1.day) or pick.change
        local headline = Pct(ch) .. " " .. L["today"]
        local turnText
        -- falling: how far since the fall began, and over how long ("−18% in 9 hours"); the mark says when, and how much
        -- listings grew when they did
        if d1 and d1.turn and d1.values[d1.turn] and d1.times[d1.turn] then
            local lastV, lastT
            for i = d1.n, 1, -1 do if d1.values[i] then lastV, lastT = d1.values[i], d1.times[i] break end end
            if lastV and lastT then
                headline = Pct(lastV / d1.values[d1.turn] - 1) .. " " .. Since(lastT - d1.times[d1.turn])
                -- (the turn is the last point at its level: the fall shows from the next hour)
                local at = (T.Clock and T.Clock(d1.times[math.min(d1.n, d1.turn + 1)] or d1.times[d1.turn])) or ""
                local up = pick.l24 and pick.l24 >= 1.15 and math.floor((pick.l24 - 1) * 100 + 0.5)
                turnText = up and string.format(L["listings up %d%%  ·  %s"], up, at) or string.format(L["fell from %s"], at)
            end
        end
        hero.change:SetText(headline)
        UI.SetTextColor(hero.change, ChangeColor(pick.state, ch))
        local ok = s and s.n and s.n >= 2
        if ok then
            local any = 0
            for i = 1, s.n do if s.values[i] then any = any + 1 end end
            ok = any >= 2
        end
        if ok then
            hero.chart:SetData({ values = s.values, n = s.n, times = s.times, sold = s.sold, usual = 1,
                turn = range == "1D" and s.turn or nil, turnText = range == "1D" and turnText or nil,
                fmt = function(v) return Pct(v - 1) end, timeFmt = TimeFmt, range = range, nowWord = L["now"],
                name = pick.name, soldUnit = range == "1D" and L["an hour"] or L["a day"] })
            hero.empty:Hide()
        else
            hero.chart:Clear()
            hero.empty:Show()
        end
    else
        hero.chip:Hide()
        hero.name:SetText(L["The market"])
        hero.change:SetText("")
        hero.chart:Clear()
        hero.empty:Show()
    end

    -- three groups, one scale: a group's 2% wiggle looks small beside another's 25% fall
    local lines, lo, hi = {}, nil, nil
    for i = 1, ROWS do
        local m = movers[i]
        local s = m and Smooth(E.Series(m.key, "1D"))
        lines[i] = s
        for j = 1, s and s.n or 0 do
            local v = s.values[j]
            if v then lo = lo and math.min(lo, v) or v; hi = hi and math.max(hi, v) or v end
        end
    end
    if lo then local pad = math.max(0.01, (hi - lo) * 0.1); lo, hi = lo - pad, hi + pad end
    for i, r in ipairs(box.side.rows) do
        local m = movers[i]
        r.key = m and m.key or nil
        if m then
            r.chip:Set(m.state)
            r.name:SetText(m.name or "")
            local s = lines[i]
            local ch = (s and s.day) or m.change
            r.pct:SetText(Pct(ch))
            UI.SetTextColor(r.pct, ChangeColor(m.state, ch))
            if s then r.spark:SetData({ values = s.values, n = s.n, lo = lo, hi = hi }) else r.spark:Clear() end
            local sel = m.key == T.heroKey
            UI.SetTexColor(r.bg, "accent", sel and 0.08 or 0)
            r:SetBorderColor(sel and "line" or "bg1", sel and 1 or 0)
            r:Show()
        else
            r:Hide()
        end
    end
    box.side.hint:SetShown(#movers > 1)

    -- the news card: the story that touches the charted group, else the newest this week
    local story, first
    for _, x in ipairs(T.NewsRows and T.NewsRows(7) or {}) do
        first = first or x
        for _, gk in ipairs(type(x.e.groups) == "table" and x.e.groups or {}) do
            if pick and gk == pick.key then story = x break end
        end
        if story then break end
    end
    local card = box.side.news
    local x = story or first
    card.e = x and x.e or nil
    if x then
        local src = FT.Intel and FT.Intel.Source(x.e.src)
        local ago = x.seen == FT.Day() and L["today"] or x.seen == FT.Day() - 1 and L["yesterday"] or string.format(L["%d days ago"], FT.Day() - x.seen)
        card.head:SetText((T.Headline and T.Headline(x.e) or x.e.text or "") .. FT.C("dim", "  ·  " .. ((src and src.name) or "") .. ", " .. ago))
        if story and pick and pick.state == "falling" then
            card.means:SetText(FT.C("down", L["Not a dip: a new price."]) .. " " .. L["Crashes like this grind for a day or two."])
        else
            card.means:SetText("")
        end
    else
        card.head:SetText(FT.C("dim", L["No news that moves prices this week."]))
        card.means:SetText("")
    end
end

function T.FillMoves2()
    -- the brain's best moves first; room left: Wolf's other moves (a crate to fill, a listing to post) - as before
    local moves = T.BestMoves and T.BestMoves(MOVES) or {}
    local seen = {}
    for _, x in ipairs(moves) do if x.id then seen[x.id] = true end end
    for _, x in ipairs(T.Tonight and T.Tonight() or {}) do
        if #moves >= MOVES then break end
        if x.from ~= "cooldown" and not (x.id and seen[x.id]) then
            moves[#moves + 1] = x
            if x.id then seen[x.id] = true end
        end
    end
    T.tonightMoves = moves
    for i, m in ipairs(T.moveRows or {}) do
        local x = moves[i]
        if x then m:Fill(x); m:Show() else m:Hide() end
    end
    T.rightNow.quiet:SetShown(#moves == 0)
    if FT.Trust and FT.Trust.Shown then
        for _, x in ipairs(moves) do if not x.case then FT.Trust.Shown(x) end end
    end
end

function T.FillPage()
    T.FillMoneyLine()
    T.FillMoves2()
    T.FillRightNow()
end

for _, ev in ipairs({ "FT_GROUPS_CHANGED", "FT_NET_CHANNEL", "FT_PRICES_CHANGED" }) do
    FT.On(ev, function() FT.Debounce("todayRightNow", 2, function() if T.FillRightNow then T.FillRightNow() end end) end)
end
