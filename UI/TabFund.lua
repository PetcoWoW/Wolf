-- Wolf: the news card (Update 153; this file was a spare). Jay (Dec 17): "the pullout still doesn't work properly. It's
-- clipping ... It doesn't actually lead anywhere ... instead of dropping down into something, it can just show a small
-- news card, similar to how we do the web". His pick, NC3 "chart first": a click on a story in Today's news opens a
-- card over Wolf - movable by its bar, Esc or X closes it:
--   the source and when · the headline · the group it hit hardest, before › now and its day, with its chart and the
--   moment the story landed marked · the story in words, what else it moved · what you hold in it and Wolf's call ·
--   the link (Ctrl+C) · "<group> in Market ›" and Close.
-- The numbers are the ones Today's tile shows (FT.Engine's groups: their 1D line, against their normal).
local _, FT = ...
local UI = FT.UI
local L = FT.L

local N = {}
FT.NewsCard = N
local W, H = 680, 560
local PAD = 20
local CHART_W, CHART_H = W - 2 * PAD - 20, 132
local card

local function Pct(v)
    if not v then return "" end
    local p = v * 100
    local s = string.format(math.abs(p) >= 10 and "%+.0f%%" or "%+.1f%%", p)
    return s
end
local function T() return FT.Tabs and FT.Tabs.today end

-- a group's day: its 1D line, its change, and before (a day back) and now, both against its normal
local function Day(m)
    local sr = FT.Engine and FT.Engine.Series and FT.Engine.Series(m.key, "1D")
    local ch = (sr and sr.day) or m.change or 0
    local before, now
    if sr and sr.n then
        local li
        for j = sr.n, 1, -1 do if sr.values[j] then now, li = sr.values[j], j break end end
        if li then for j = li - 24, 1, -1 do if sr.values[j] then before = sr.values[j] break end end end
    end
    return ch, before, now, sr
end

local function Build()
    local win = _G.WolfOfBootyBayFrame
    local f = CreateFrame("Frame", "WolfOfBootyBayNewsCard", UIParent)
    f:SetSize(W, H)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(30)
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f.fill = f:CreateTexture(nil, "BACKGROUND")
    f.fill:SetColorTexture(0.082, 0.067, 0.047, 1)
    f.fill:SetAllPoints()
    UI.Border(f, "accent", 0.9)
    f:Hide()
    tinsert(UISpecialFrames, "WolfOfBootyBayNewsCard")
    if FT.EscFirst then FT.EscFirst(f) end
    if win then win:HookScript("OnHide", function() f:Hide() end) end
    -- the bar: source · when, "drag to move", X; dragged to move the card (kept for next time)
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", -1, -1)
    bar:SetHeight(36)
    bar.fill = bar:CreateTexture(nil, "BACKGROUND")
    bar.fill:SetColorTexture(0.102, 0.082, 0.055, 1)
    bar.fill:SetAllPoints()
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function() f:StartMoving() end)
    bar:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        local p, _, rp, x, y = f:GetPoint(1)
        if FT.db then FT.db.ui = FT.db.ui or {}; FT.db.ui.newsPos = { p, rp, math.floor(x + 0.5), math.floor(y + 0.5) } end
    end)
    f.bar = bar
    local edge = UI.HLine(bar, "line", 1)
    edge:SetPoint("BOTTOMLEFT")
    edge:SetPoint("BOTTOMRIGHT")
    f.src = UI.Text(bar, 11, "accent")
    f.src:SetPoint("LEFT", PAD - 4, 0)
    f.when = UI.Text(bar, 11, "dim")
    f.when:SetPoint("LEFT", f.src, "RIGHT", 10, 0)
    f.close = UI.Button(bar, "X", 24, 22, "default", function() f:Hide() end)
    f.close:SetPoint("RIGHT", -10, 0)
    f.drag = UI.Text(bar, 10, "dim", "RIGHT")
    f.drag:SetPoint("RIGHT", f.close, "LEFT", -12, 0)
    f.drag:SetText(L["drag to move"])
    -- the headline
    f.head = UI.Wrap(UI.Text(f, 17, "text"))
    f.head:SetPoint("TOPLEFT", PAD, -52)
    f.head:SetPoint("RIGHT", -PAD, 0)
    if f.head.SetMaxLines then f.head:SetMaxLines(2) end
    -- the group it hit hardest: label, before › now, its day
    f.groupLab = UI.Text(f, 10, "accent")
    f.big = UI.Text(f, 20, "down", "RIGHT")
    f.big:SetPoint("RIGHT", f, "TOPRIGHT", -PAD, 0)
    f.span = UI.Text(f, 12, "muted", "RIGHT")
    f.span:SetPoint("RIGHT", f.big, "LEFT", -10, 0)
    -- its chart, the story's moment marked
    f.chartBox = UI.Panel(f, "bg0", "line")
    f.chartBox:SetSize(W - 2 * PAD, CHART_H + 20)
    f.chart = FT.HomeKit.Chart(f.chartBox, CHART_W, CHART_H)
    f.chart:SetPoint("TOPLEFT", 10, -10)
    f.mark = f.chartBox:CreateTexture(nil, "OVERLAY")
    f.mark:SetWidth(1)
    UI.SetTexColor(f.mark, "accent", 0.85)
    f.markText = UI.Text(f.chartBox, 10, "accent")
    -- two columns: the story and what else it moved · what you hold in it
    local colW = math.floor((W - 2 * PAD - 18) / 2)
    f.words = UI.Wrap(UI.Text(f, 12, "muted"))
    f.words:SetWidth(colW)
    if f.words.SetMaxLines then f.words:SetMaxLines(4) end
    f.tooLab = UI.Text(f, 10, "accent")
    f.tooLab:SetText(L["IT MOVED TOO"])
    f.too = {}
    for i = 1, 3 do
        local r = CreateFrame("Frame", nil, f)
        r:SetSize(colW, 20)
        r.name = UI.Text(r, 12, "text")
        r.name:SetPoint("LEFT", 0, 0)
        r.pct = UI.Text(r, 12, "up", "RIGHT")
        r.pct:SetPoint("RIGHT", 0, 0)
        r.line = UI.HLine(r, "line", 0.6)
        r.line:SetPoint("BOTTOMLEFT")
        r.line:SetPoint("BOTTOMRIGHT")
        f.too[i] = r
    end
    f.hold = UI.Panel(f, "bg2", "line")
    f.hold:SetWidth(colW)
    f.hold.lab = UI.Text(f.hold, 10, "accent")
    f.hold.lab:SetPoint("TOPLEFT", 12, -10)
    f.hold.lab:SetText(L["YOU HOLD"])
    f.hold.lines = {}
    for i = 1, 3 do
        local t = UI.Wrap(UI.Text(f.hold, i == 1 and 13 or 11, i == 1 and "text" or "muted"))
        t:SetPoint("TOPLEFT", i == 1 and f.hold.lab or f.hold.lines[i - 1], "BOTTOMLEFT", 0, -6)
        t:SetPoint("RIGHT", -12, 0)
        f.hold.lines[i] = t
    end
    -- the link: read only, Ctrl+C said beside it (nothing in chat)
    f.linkLab = UI.Text(f, 10, "dim")
    f.linkLab:SetText(L["SOURCE"])
    local link = CreateFrame("EditBox", nil, f)
    f.link = link
    link:SetHeight(UI.ControlH(22))
    link:SetAutoFocus(false)
    link:SetFont(UI.FONT, UI.Size(11), "")
    link:SetTextColor(UI.RGB("muted"))
    link:SetTextInsets(6, 6, 0, 0)
    UI.Fill(link, "bg0")
    UI.Border(link, "line", 0.9)
    f.copied = UI.Text(f, 10, "dim")
    link:SetScript("OnTextChanged", function(self, typed)
        if typed then self:SetText(self.url or ""); self:HighlightText() end
    end)
    link:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    link:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    link:SetScript("OnKeyDown", function(self, key)
        if key == "C" and IsControlKeyDown and IsControlKeyDown() then
            C_Timer.After(0, function() f.copied:SetText(FT.C("up", UI.TICK .. " " .. L["Copied - paste it in your browser"])) end)
        end
    end)
    -- the way on
    f.market = UI.Button(f, L["in Market ›"], 170, 26, "primary", function()
        if f.key and FT.Tabs.market and FT.Tabs.market.OpenGroup then
            f:Hide()
            FT.Show("market")
            FT.Tabs.market.OpenGroup(f.key)
        end
    end)
    f.done = UI.Button(f, L["Close"], 80, 26, "default", function() f:Hide() end)
    return f
end

local function Place(f)
    f:ClearAllPoints()
    local p = FT.db and FT.db.ui and FT.db.ui.newsPos
    if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else f:SetPoint("CENTER", _G.WolfOfBootyBayFrame or UIParent, "CENTER", 0, 0) end
end

-- what you hold in the story's groups, the biggest by worth: { id, n, worth, m }
local function Yours(x)
    local E, P = FT.Engine, FT.Port
    local inGroup, best, bestV = {}, nil, nil
    for _, m in ipairs(x.moved) do inGroup[m.key] = m end
    for id, h in pairs(P and P.Holdings and P.Holdings() or {}) do
        local g = E and E.Group and E.Group(id)
        if g and inGroup[g] and (h.total or 0) > 0 then
            local v = (P.UnitValue and P.UnitValue(id) or 0) * h.total
            if not bestV or v > bestV then best, bestV = { id = id, n = h.total, worth = v, m = inGroup[g] }, v end
        end
    end
    return best
end

-- open the card on a story ({ e, seen, moved = { group, ... } }, as Today's tile has it)
function N.Open(x)
    if not (x and x.e and x.moved and x.moved[1]) then return end
    card = card or Build()
    local f = card
    f.x = x
    local e = x.e
    local src = FT.Intel and FT.Intel.Source and FT.Intel.Source(e.src)
    f.src:SetText((src and src.name) or (e.src or ""))
    f.when:SetText(T() and T().NewsAgo and T().NewsAgo(x) or "")
    local headline = e.title or e.text or (T() and T().Headline and T().Headline(e)) or ""
    f.head:SetText(headline)
    local y = -52 - math.max(20, f.head:GetStringHeight() or 20) - 16
    -- the group it hit hardest
    local m = x.moved[1]
    f.key = m.key
    local ch, before, now, sr = Day(m)
    f.groupLab:ClearAllPoints()
    f.groupLab:SetPoint("TOPLEFT", PAD, y)
    f.groupLab:SetText(string.format(L["%s, THE GROUP IT HIT HARDEST"], (m.name or ""):upper()))
    f.big:ClearAllPoints()
    f.big:SetPoint("RIGHT", f, "TOPRIGHT", -PAD, y - 6)
    f.big:SetText(Pct(ch))
    UI.SetTextColor(f.big, ch >= 0 and "up" or "down")
    f.span:SetText(now and ((before and (Pct(before - 1) .. "  ›  ") or "") .. FT.C("text", Pct(now - 1)) .. "  " .. FT.C("dim", L["vs normal"])) or "")
    y = y - 26
    -- the chart, and the story's moment on it
    f.chartBox:ClearAllPoints()
    f.chartBox:SetPoint("TOPLEFT", PAD, y)
    local vals, times = {}, {}
    if sr and sr.n then
        for j = 1, sr.n do if sr.values[j] then vals[#vals + 1] = sr.values[j]; times[#times + 1] = sr.times and sr.times[j] end end
    end
    f.chart:SetValues(vals, ch >= 0 and "up" or "down")
    -- (no line yet for the group - the hours come in with the next prices: no empty box)
    local hasChart = #vals >= 2
    f.chartBox:SetShown(hasChart)
    local at = tonumber(e.at)
    local t0, t1 = times[1], times[#times]
    f.mark:Hide(); f.markText:Hide()
    if hasChart and at and t0 and t1 and t1 > t0 then
        local frac = (at - t0) / (t1 - t0)
        local x0 = 10 + CHART_W * math.max(0, math.min(1, frac))
        f.mark:ClearAllPoints()
        f.mark:SetPoint("TOPLEFT", f.chartBox, "TOPLEFT", x0, -6)
        f.mark:SetPoint("BOTTOMLEFT", f.chartBox, "BOTTOMLEFT", x0, 6)
        f.markText:ClearAllPoints()
        if frac <= 0.7 then f.markText:SetPoint("TOPLEFT", f.chartBox, "TOPLEFT", x0 + 5, -8)
        else f.markText:SetPoint("TOPRIGHT", f.chartBox, "TOPLEFT", x0 - 5, -8) end
        f.markText:SetText(frac < 0 and L["the story landed before this day"] or (L["the story"] .. " · " .. date("%b %d, %H:%M", at)))
        f.mark:SetShown(frac >= 0)
        f.markText:Show()
    end
    if hasChart then y = y - (CHART_H + 20) - 16 else y = y - 6 end
    -- the story in words (an Intel entry's; the news watcher's has only its headline) and what else it moved
    local words = (e.title and e.text and e.text ~= e.title) and e.text or nil
    f.words:ClearAllPoints()
    f.words:SetPoint("TOPLEFT", PAD, y)
    f.words:SetText(words or FT.C("dim", L["The headline is the whole story here: the link has the rest."]))
    local yl = y - math.max(16, f.words:GetStringHeight() or 16) - 12
    local others = #x.moved - 1
    f.tooLab:SetShown(others > 0)
    f.tooLab:ClearAllPoints()
    f.tooLab:SetPoint("TOPLEFT", PAD, yl)
    for i, r in ipairs(f.too) do
        local o = x.moved[i + 1]
        r:SetShown(o ~= nil)
        if o then
            local och = Day(o)
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", PAD, yl - 16 - (i - 1) * 22)
            r.name:SetText(o.name or "")
            r.pct:SetText(Pct(och))
            UI.SetTextColor(r.pct, och >= 0 and "up" or "down")
        end
    end
    -- what you hold in it
    local yours = Yours(x)
    f.hold:ClearAllPoints()
    f.hold:SetPoint("TOPRIGHT", -PAD, y + 2)
    local E = FT.Engine
    if yours then
        f.hold.lines[1]:SetText(FT.Num(yours.n) .. " " .. (FT.Name(yours.id) or "?"))
        f.hold.lines[2]:SetText(L["worth"] .. " " .. FT.C("text", FT.Money(math.floor(yours.worth), "short")) .. " " .. L["now"])
        local c = E and E.Call and E.Call(yours.id)
        f.hold.lines[3]:SetText(c and c.have and (L["Wolf:"] .. " " .. FT.C(c.verdict == "BUY" and "up" or (c.verdict == "WAIT" and "down" or "accent"), c.have)
            .. ((c.short and c.short ~= "") and (" - " .. c.short) or "")) or "")
    else
        f.hold.lines[1]:SetText(FT.C("dim", L["Nothing of yours in it."]))
        f.hold.lines[2]:SetText("")
        f.hold.lines[3]:SetText("")
    end
    local hh = 10 + 12
    for _, t in ipairs(f.hold.lines) do hh = hh + 6 + math.max(0, (t:GetText() or "") ~= "" and (t:GetStringHeight() or 14) or 0) end
    f.hold:SetHeight(math.max(64, hh + 10))
    -- the link and the buttons, under the lower of the two columns
    local yBottom = math.min(yl - 16 - math.max(0, math.min(3, others)) * 22, y - f.hold:GetHeight()) - 14
    local url = e.url
    f.linkLab:SetShown(url ~= nil); f.link:SetShown(url ~= nil); f.copied:SetShown(url ~= nil)
    if url then
        f.linkLab:ClearAllPoints()
        f.linkLab:SetPoint("TOPLEFT", PAD, yBottom - 6)
        f.link:ClearAllPoints()
        f.link:SetPoint("LEFT", f.linkLab, "RIGHT", 10, 0)
        f.link:SetPoint("RIGHT", f, "RIGHT", -PAD - 120, 0)
        f.link.url = url
        f.link:SetText(url)
        f.copied:ClearAllPoints()
        f.copied:SetPoint("LEFT", f.link, "RIGHT", 10, 0)
        f.copied:SetText(L["click, then Ctrl+C"])
        yBottom = yBottom - 30
    end
    f.market:SetLabel((m.name or "") .. " " .. L["in Market ›"])
    f.market:SetWidth(math.max(140, math.floor((f.market.label and f.market.label:GetStringWidth() or 120) + 28)))
    f.market:ClearAllPoints()
    f.market:SetPoint("TOPLEFT", PAD, yBottom - 6)
    f.done:ClearAllPoints()
    f.done:SetPoint("LEFT", f.market, "RIGHT", 8, 0)
    f:SetHeight(-yBottom + 6 + 26 + PAD)
    Place(f)
    f:Show()
    f:Raise()
end

function N.Shown() return card ~= nil and card:IsShown() end
function N.Frame() return card end
function N.Hide() if card then card:Hide() end end

---------------------------------------------------------------------------
-- (Update 186, Jay: "in the today section, can we make a card to open up when they click one of these markets") the
-- market card: a click on a market in Today's Right now opens it over Wolf, as the news card does (moved by its bar,
-- Esc or X closes it):
--   the market, its state and its day · its line, a day or a week, against its normal · in a sentence what that means ·
--   what moved most in it · what you hold in it, with Wolf's call · Wolf's buys in it, or how buys in it have done ·
--   "<market> in Market ›" and Close.
-- One read of the market: FT.Engine's groups, Invest's buys (FT.Invest.Buys), the holdings' own calls.
---------------------------------------------------------------------------
local M = {}
FT.MarketCard = M
local mcard
local ROWS_MOVED, ROWS_SIDE = 5, 3
local COL_W = math.floor((W - 2 * PAD - 18) / 2)
local BUSY = 50 -- an item in "moved most" sells this many a day or more: one odd sale of a slow item isn't a move
local STATE_WORD = { falling = { "FALLING", "down" }, watching = { "WATCH", "accent" }, settling = { "SETTLED", "up" }, quiet = { "STEADY", "muted" } }
local function Say(state, ch)
    if state == "falling" then return L["Its prices are falling. Falls like this keep going for hours: Wolf holds its buys back until it settles."] end
    if state == "watching" then return L["Many more are listed than usual while the price holds. That often comes before a fall: sell sooner, buy later."] end
    if state == "settling" and (ch or 0) >= 0.05 then return L["It fell earlier, and it's coming back up."] end
    if state == "settling" then return L["It fell and has held steady for 6 hours or more: this is its new normal."] end
    if math.abs(ch or 0) >= 0.08 then return (ch > 0) and L["It's up today with nothing unusual behind it: a good day to sell what you have."] or L["It's down today, but not falling: single dips in it can be worth a look."] end
    return L["Nothing unusual: prices and listings are about where they were yesterday."]
end

local function ItemRow(parent, w)
    local r = CreateFrame("Button", nil, parent)
    r:SetSize(w, 24)
    r.hl = UI.RoundTex(r, "HIGHLIGHT", "accent", 0.08)
    r.hl:SetAllPoints()
    r.icon = UI.Icon(r, 18)
    r.icon:SetPoint("LEFT", 0, 0)
    r.right = UI.Text(r, 12, "text", "RIGHT")
    r.right:SetPoint("RIGHT", -2, 0)
    r.mid = UI.Text(r, 11, "muted", "RIGHT")
    r.mid:SetPoint("RIGHT", -62, 0)
    r.name = UI.Text(r, 12, "text")
    r.name:SetPoint("LEFT", r.icon, "RIGHT", 8, 0)
    r.name:SetPoint("RIGHT", r.mid, "LEFT", -8, 0)
    if r.name.SetWordWrap then r.name:SetWordWrap(false) end
    r:SetScript("OnClick", function(self) if self.id and not UI.ItemClick(self.id) then FT.PeekItem(self.id) end end)
    r:SetScript("OnEnter", function(self) if self.id then UI.TipItem(self, self.id) end end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    function r:Set(id, mid, right, color)
        self.id = id
        self:SetShown(id ~= nil)
        if not id then return end
        self.icon:SetItem(id)
        UI.FitBits(self.name, FT.Name(id) or FT.ItemText(id, 30) or "")
        self.mid:SetText(mid or "")
        self.right:SetText(right or "")
        UI.SetTextColor(self.right, color or "text")
    end
    return r
end

local function BuildMarket()
    local win = _G.WolfOfBootyBayFrame
    local f = CreateFrame("Frame", "WolfOfBootyBayMarketCard", UIParent)
    f:SetSize(W, H)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(28)
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f.fill = f:CreateTexture(nil, "BACKGROUND")
    f.fill:SetColorTexture(0.082, 0.067, 0.047, 1)
    f.fill:SetAllPoints()
    UI.Border(f, "accent", 0.9)
    f:Hide()
    tinsert(UISpecialFrames, "WolfOfBootyBayMarketCard")
    if FT.EscFirst then FT.EscFirst(f) end
    if win then win:HookScript("OnHide", function() f:Hide() end) end
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", -1, -1)
    bar:SetHeight(36)
    bar.fill = bar:CreateTexture(nil, "BACKGROUND")
    bar.fill:SetColorTexture(0.102, 0.082, 0.055, 1)
    bar.fill:SetAllPoints()
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function() f:StartMoving() end)
    bar:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        local p, _, rp, x, y = f:GetPoint(1)
        if FT.db then FT.db.ui = FT.db.ui or {}; FT.db.ui.newsPos = { p, rp, math.floor(x + 0.5), math.floor(y + 0.5) } end
    end)
    local edge = UI.HLine(bar, "line", 1)
    edge:SetPoint("BOTTOMLEFT")
    edge:SetPoint("BOTTOMRIGHT")
    f.lab = UI.Text(bar, 11, "accent")
    f.lab:SetPoint("LEFT", PAD - 4, 0)
    f.lab:SetText(L["MARKET"])
    f.when = UI.Text(bar, 11, "dim")
    f.when:SetPoint("LEFT", f.lab, "RIGHT", 10, 0)
    f.close = UI.Button(bar, "X", 24, 22, "default", function() f:Hide() end)
    f.close:SetPoint("RIGHT", -10, 0)
    f.drag = UI.Text(bar, 10, "dim", "RIGHT")
    f.drag:SetPoint("RIGHT", f.close, "LEFT", -12, 0)
    f.drag:SetText(L["drag to move"])
    -- its name, its state, its day
    f.name = UI.Text(f, 20, "text")
    f.name:SetPoint("TOPLEFT", PAD, -50)
    f.chip = CreateFrame("Frame", nil, f)
    f.chip:SetSize(76, 18)
    f.chip:SetPoint("LEFT", f.name, "RIGHT", 12, 0)
    f.chip.bg = UI.RoundTex(f.chip, "BACKGROUND", "muted", 0.18)
    f.chip.bg:SetAllPoints()
    f.chip.text = UI.Text(f.chip, 10, "muted", "CENTER")
    f.chip.text:SetPoint("CENTER", 0, 0)
    f.big = UI.Text(f, 20, "up", "RIGHT")
    f.big:SetPoint("TOPRIGHT", -PAD, -50)
    f.span = UI.Text(f, 12, "muted", "RIGHT")
    f.span:SetPoint("RIGHT", f.big, "LEFT", -12, 0)
    f.say = UI.Wrap(UI.Text(f, 12, "muted"))
    f.say:SetPoint("TOPLEFT", PAD, -78)
    f.say:SetWidth(W - 2 * PAD)
    -- its line
    f.chartBox = UI.Panel(f, "bg0", "line")
    f.chartBox:SetSize(W - 2 * PAD, CHART_H + 20)
    f.chart = FT.HomeKit.Chart(f.chartBox, CHART_W, CHART_H)
    f.chart:SetPoint("TOPLEFT", 10, -10)
    f.range = UI.Segmented(f.chartBox, { { "1D", L["1D"] }, { "1W", L["1W"] } }, function(v) M.rangePick = v; M.Fill() end, 20)
    f.range:SetPoint("TOPRIGHT", -8, -8)
    f.range:SetFrameLevel(f.chartBox:GetFrameLevel() + 8)
    -- left: what moved most in it
    f.movedLab = UI.Text(f, 10, "accent")
    f.movedLab:SetText(L["MOVED MOST TODAY"])
    f.movedNone = UI.Wrap(UI.Text(f, 12, "dim"))
    f.movedNone:SetWidth(COL_W)
    f.moved = {}
    for i = 1, ROWS_MOVED do f.moved[i] = ItemRow(f, COL_W) end
    -- right: yours in it, then Wolf's buys in it
    f.holdLab = UI.Text(f, 10, "accent")
    f.holdLab:SetText(L["YOU HOLD"])
    f.holdNone = UI.Text(f, 12, "dim")
    f.holdNone:SetText(L["Nothing of yours in it."])
    f.hold, f.buys = {}, {}
    for i = 1, ROWS_SIDE do f.hold[i] = ItemRow(f, COL_W) end
    f.buyLab = UI.Text(f, 10, "accent")
    f.buyLab:SetText(L["WOLF'S BUYS IN IT"])
    f.buyNone = UI.Wrap(UI.Text(f, 12, "dim"))
    f.buyNone:SetWidth(COL_W)
    for i = 1, ROWS_SIDE do f.buys[i] = ItemRow(f, COL_W) end
    f.market = UI.Button(f, L["in Market ›"], 170, 26, "primary", function()
        if f.key and FT.Tabs.market and FT.Tabs.market.OpenGroup then
            f:Hide()
            FT.Show("market")
            FT.Tabs.market.OpenGroup(f.key)
        end
    end)
    f.done = UI.Button(f, L["Close"], 80, 26, "default", function() f:Hide() end)
    return f
end

-- the market's items that moved most against the last 24 hours, on ones that sell: { { id, now, ch, perDay } }
local function MovedIn(g)
    local E, F = FT.Engine, FT.Feed
    local out = {}
    for id in pairs(E and E.Group and F and F.ReadIDs and F.ReadIDs() or {}) do
        local r = E.Group(id) == g and F.Read(id)
        local rate = r and r.p24 and FT.Sales and FT.Sales.Rate and FT.Sales.Rate(id)
        if r and r.p24 and rate and (rate.perDay or 0) >= BUSY then
            local now = FT.Price(id)
            if now and math.abs(r.p24 - 1) >= 0.03 then out[#out + 1] = { id = id, now = now, ch = r.p24 - 1 } end
        end
    end
    table.sort(out, function(a, b) if math.abs(a.ch) ~= math.abs(b.ch) then return math.abs(a.ch) > math.abs(b.ch) end return a.id < b.id end)
    return out
end
local function HeldIn(g)
    local E, P = FT.Engine, FT.Port
    local out = {}
    for id, h in pairs(P and P.Holdings and P.Holdings() or {}) do
        if (h.total or 0) > 0 and E and E.Group and E.Group(id) == g then
            out[#out + 1] = { id = id, n = h.total, worth = (P.UnitValue and P.UnitValue(id) or 0) * h.total }
        end
    end
    table.sort(out, function(a, b) if a.worth ~= b.worth then return a.worth > b.worth end return a.id < b.id end)
    return out
end

function M.Fill()
    local f, m = mcard, mcard and mcard.m
    if not m then return end
    local E = FT.Engine
    local g = m.key
    f.key = g
    local range = M.rangePick or "1D"
    f.range:SetValue(range)
    local ch, _, now = Day(m)
    f.name:SetText(m.name or "")
    local st = STATE_WORD[m.state] or STATE_WORD.quiet
    f.chip.text:SetText(L[st[1]])
    UI.SetTextColor(f.chip.text, st[2])
    UI.SetTexColor(f.chip.bg, st[2], 0.18)
    f.big:SetText(Pct(ch) .. " " .. L["today"])
    UI.SetTextColor(f.big, ch >= 0 and "up" or "down")
    f.span:SetText(now and (FT.C("text", Pct(now - 1)) .. " " .. FT.C("dim", L["vs normal"])) or "")
    local pt = FT.Feed and FT.Feed.ReadT and FT.Feed.ReadT()
    f.when:SetText(pt and pt > 0 and string.format(L["prices %s"], FT.Ago(pt)) or "")
    f.say:SetText(Say(m.state, ch))
    local y = -78 - math.max(14, f.say:GetStringHeight() or 14) - 12
    -- the line
    local sr = E and E.Series and E.Series(g, range)
    local vals = {}
    for j = 1, sr and sr.n or 0 do if sr.values[j] then vals[#vals + 1] = sr.values[j] end end
    f.chart:SetValues(vals, (range == "1D" and ch or ((vals[#vals] or 1) - (vals[1] or 1))) >= 0 and "up" or "down")
    f.chartBox:ClearAllPoints()
    f.chartBox:SetPoint("TOPLEFT", PAD, y)
    y = y - (CHART_H + 20) - 16
    -- left
    f.movedLab:ClearAllPoints()
    f.movedLab:SetPoint("TOPLEFT", PAD, y)
    local moved = MovedIn(g)
    for i, r in ipairs(f.moved) do
        local x = moved[i]
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", PAD, y - 16 - (i - 1) * 25)
        r:Set(x and x.id, x and FT.Money(math.floor(x.now), "short"), x and Pct(x.ch), x and (x.ch >= 0 and "up" or "down"))
    end
    f.movedNone:SetShown(#moved == 0)
    f.movedNone:ClearAllPoints()
    f.movedNone:SetPoint("TOPLEFT", PAD, y - 18)
    f.movedNone:SetText(L["No busy item in it moved 3% or more since yesterday."])
    local yl = y - 16 - math.max(1, math.min(ROWS_MOVED, #moved)) * 25
    -- right: yours
    local rx = PAD + COL_W + 18
    f.holdLab:ClearAllPoints()
    f.holdLab:SetPoint("TOPLEFT", rx, y)
    local held = HeldIn(g)
    for i, r in ipairs(f.hold) do
        local x = held[i]
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", rx, y - 16 - (i - 1) * 25)
        local a = x and FT.SellAlerts and FT.SellAlerts.CallFor and FT.SellAlerts.CallFor(x.id)
        local sell = a and not a.buy and a.kind ~= "undercut"
        r:Set(x and x.id, x and (FT.Num(x.n) .. "  ·  " .. FT.Money(math.floor(x.worth), "short")), x and (sell and L["SELL"] or L["KEEP"]), sell and "accent" or "muted")
    end
    f.holdNone:SetShown(#held == 0)
    f.holdNone:ClearAllPoints()
    f.holdNone:SetPoint("TOPLEFT", rx, y - 18)
    local yr = y - 16 - math.max(1, math.min(ROWS_SIDE, #held)) * 25 - 10
    -- right: Wolf's buys in it
    f.buyLab:ClearAllPoints()
    f.buyLab:SetPoint("TOPLEFT", rx, yr)
    local list = FT.Invest and FT.Invest.Buys and FT.Invest.Buys(function() if f:IsShown() then M.Fill() end end)
    local mine = {}
    for _, x in ipairs(list or {}) do if E.Group(x.id) == g then mine[#mine + 1] = x end end
    for i, r in ipairs(f.buys) do
        local x = mine[i]
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", rx, yr - 16 - (i - 1) * 25)
        r:Set(x and x.id, x and (FT.Num(x.m.n) .. " " .. L["at"] .. " " .. FT.Money(math.floor(x.now), "short")), x and Pct(x.dev), "up")
    end
    f.buyNone:SetShown(#mine == 0)
    f.buyNone:ClearAllPoints()
    f.buyNone:SetPoint("TOPLEFT", rx, yr - 18)
    local rec = FT.Feed and FT.Feed.BuyRecord and FT.Feed.BuyRecord("d", g, 0)
    f.buyNone:SetText(not list and L["Reading the market..."] or ((rec and rec.kind)
        and string.format(L["None right now. Dips in it have been right %d of %d these 4 weeks."], rec.right, rec.n) or L["None right now."]))
    local yb = yr - 16 - math.max(1, math.min(ROWS_SIDE, #mine)) * 25
    if #mine == 0 then yb = math.min(yb, yr - 18 - (f.buyNone:GetStringHeight() or 14)) end
    -- the way on
    local yBottom = math.min(yl, yb) - 12
    f.market:SetLabel((m.name or "") .. " " .. L["in Market ›"])
    f.market:SetWidth(math.max(140, math.floor((f.market.label and f.market.label:GetStringWidth() or 120) + 28)))
    f.market:ClearAllPoints()
    f.market:SetPoint("TOPLEFT", PAD, yBottom)
    f.done:ClearAllPoints()
    f.done:SetPoint("LEFT", f.market, "RIGHT", 8, 0)
    f:SetHeight(-yBottom + 26 + PAD)
end

-- m: a market as Right now has it ({ key, name, state, change })
function M.Open(m)
    if not (m and m.key) then return end
    mcard = mcard or BuildMarket()
    mcard.m = m
    M.Fill()
    Place(mcard)
    mcard:Show()
    mcard:Raise()
end
function M.Shown() return mcard ~= nil and mcard:IsShown() end
function M.Frame() return mcard end
function M.Hide() if mcard then mcard:Hide() end end
-- new prices while it's open: its numbers again
FT.On("FT_READ_CHANGED", function() if M.Shown() then M.Fill() end end)
