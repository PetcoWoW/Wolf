-- Wolf: the tab homes' parts (Update 151; this file was a spare). Jay: "I kind of want this for every single section" -
-- Invest, Craft and Reputation each open on a home page built from the same pieces (his signed pictures on the design
-- canvas: Invest-Home, Craft-Home, Reps-Home): a title with one quiet line under it, small gold section labels, cards
-- across the top, and a DIG DEEPER row of tiles into the tab's own pages.
local _, FT = ...
local UI = FT.UI
local L = FT.L

local K = {}
FT.HomeKit = K
K.PAD = 16

-- the page's title and the line under it; a right-hand slot for a figure or two
function K.Title(parent, title, sub)
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(44)
    f.title = UI.Text(f, 20, "text")
    f.title:SetPoint("TOPLEFT", 2, 0)
    f.title:SetText(title or "")
    f.sub = UI.Text(f, 11, "dim")
    f.sub:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -6)
    f.sub:SetPoint("RIGHT", -2, 0)
    if f.sub.SetWordWrap then f.sub:SetWordWrap(false) end
    f.sub:SetText(sub or "")
    f.right = UI.Text(f, 12, "dim", "RIGHT")
    f.right:SetPoint("BOTTOMRIGHT", -2, 4)
    return f
end

-- a section label: small gold capitals
function K.Label(parent, text)
    local t = UI.Text(parent, 10, "accent")
    t:SetText(text and text:upper() or "")
    return t
end

-- a tag: its word on a soft square of its colour (BUY green, HOLD gold, SELL blue, SKIP red)
K.TAG_COLOR = { BUY = "up", HOLD = "accent", SELL = "blue", SKIP = "down", YOURS = "up" }
function K.Tag(parent, w, h)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(w or 44, h or 20)
    f.bg = UI.RoundTex(f, "BACKGROUND", "muted", 0.2)
    f.bg:SetAllPoints()
    f.text = UI.Text(f, 10, "muted", "CENTER")
    f.text:SetPoint("CENTER")
    function f:Set(word, color)
        color = color or K.TAG_COLOR[word] or "dim"
        self.text:SetText(L[word] or word)
        UI.SetTextColor(self.text, color)
        UI.SetTexColor(self.bg, color, 0.2)
    end
    return f
end

-- a card: a raised box with up to three lines; the picked one has a gold edge
function K.Card(parent, onClick)
    local b = CreateFrame("Button", nil, parent)
    b.bg = UI.RoundTex(b, "BACKGROUND", "bg2", 1)
    b.bg:SetAllPoints()
    b.edge = UI.Border(b, "line", 0.9)
    b.t1 = UI.Text(b, 13, "text")
    b.t1:SetPoint("TOPLEFT", 12, -10)
    b.t1:SetPoint("RIGHT", -12, 0)
    b.t2 = UI.Text(b, 11, "accent")
    b.t2:SetPoint("TOPLEFT", b.t1, "BOTTOMLEFT", 0, -5)
    b.t2:SetPoint("RIGHT", -12, 0)
    b.t3 = UI.Text(b, 10, "dim")
    b.t3:SetPoint("TOPLEFT", b.t2, "BOTTOMLEFT", 0, -5)
    b.t3:SetPoint("RIGHT", -12, 0)
    for _, t in ipairs({ b.t1, b.t2, b.t3 }) do if t.SetWordWrap then t:SetWordWrap(false) end end
    b.hl = UI.RoundTex(b, "HIGHLIGHT", "text", 0.04)
    b.hl:SetAllPoints()
    function b:SetPicked(on)
        UI.SetTexColor(self.bg, on and "bg3" or "bg2", 1)
        if self.SetBorderColor then self:SetBorderColor(on and "accent" or "line", on and 1 or 0.9) end
        self.picked = on
    end
    if onClick then b:SetScript("OnClick", function(self) onClick(self) end) end
    return b
end

-- cards side by side, as wide as the row allows (gap between)
function K.Spread(parent, frames, gap, top, height)
    local w = parent:GetWidth() or 0
    local n = 0
    for _, f in ipairs(frames) do if f:IsShown() then n = n + 1 end end
    if n == 0 or w <= 0 then return end
    local each = (w - gap * (n - 1)) / n
    local x = 0
    for _, f in ipairs(frames) do
        if f:IsShown() then
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", parent, "TOPLEFT", math.floor(x + 0.5), -(top or 0))
            f:SetSize(math.floor(each), height or f:GetHeight())
            x = x + each + gap
        end
    end
end

-- DIG DEEPER: a label and a row of tiles, each "Name ›" with a line under it; defs { { name, line, onClick } }
function K.Tiles(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(72)
    f.label = K.Label(f, L["Dig deeper"])
    f.label:SetPoint("TOPLEFT", 2, 0)
    f.row = CreateFrame("Frame", nil, f)
    f.row:SetPoint("TOPLEFT", 0, -16)
    f.row:SetPoint("BOTTOMRIGHT", 0, 0)
    f.tiles = {}
    function f:Set(defs)
        self.defs = defs
        for i, d in ipairs(defs) do
            local t = self.tiles[i]
            if not t then
                t = CreateFrame("Button", nil, self.row)
                t.bg = UI.RoundTex(t, "BACKGROUND", "bg2", 1)
                t.bg:SetAllPoints()
                UI.Border(t, "line", 0.9)
                t.hl = UI.RoundTex(t, "HIGHLIGHT", "accent", 0.06)
                t.hl:SetAllPoints()
                t.name = UI.Text(t, 13, "text")
                t.name:SetPoint("TOPLEFT", 12, -9)
                t.name:SetPoint("RIGHT", -10, 0)
                t.line = UI.Text(t, 10, "dim")
                t.line:SetPoint("TOPLEFT", t.name, "BOTTOMLEFT", 0, -5)
                t.line:SetPoint("RIGHT", -10, 0)
                if t.name.SetWordWrap then t.name:SetWordWrap(false) end
                UI.Wrap(t.line)
                if t.line.SetMaxLines then t.line:SetMaxLines(2) end
                t:SetScript("OnClick", function(me) if me.fn then me.fn() end end)
                self.tiles[i] = t
            end
            t.name:SetText((L[d[1]] or d[1]) .. " " .. FT.C("accent", "›"))
            t.line:SetText(d[2] or "")
            t.fn = d[3]
            t:Show()
        end
        UI.HideFrom(self.tiles, #defs + 1)
        self:Layout()
    end
    function f:Layout()
        local shown = {}
        for i = 1, #(self.defs or {}) do shown[#shown + 1] = self.tiles[i] end
        K.Spread(self.row, shown, 10, 0, self.row:GetHeight())
    end
    UI.OnSize(f.row, function() f:Layout() end)
    return f
end

-- a panel with a gold label on the left and a quiet line on the right
function K.Box(parent, title, note)
    local b = UI.Panel(parent, "bg1", "line")
    b.title = K.Label(b, title)
    b.title:SetPoint("TOPLEFT", K.PAD, -12)
    b.note = UI.Text(b, 10, "dim", "RIGHT")
    b.note:SetPoint("TOPRIGHT", -K.PAD, -12)
    b.note:SetText(note or "")
    return b
end

-- a small line chart with the area under it: the item's last two weeks (values oldest first)
-- (Update 160, Jay: "the lines on the right hand big card are not smoothed out compared to the chart bars") the line
-- is the sparkline's smooth curve, and the shade under it thin slices of that same curve (was: one flat block a step,
-- at the step's average - a staircase under a zigzag)
local FILL_SLICE = 2 -- px a slice
function K.Chart(parent, w, h)
    local f = UI.Sparkline(parent, w, h, true)
    f.fills = {}
    local set = f.SetValues
    function f:SetValues(values, color)
        set(self, values, color)
        local W = self:GetWidth()
        local cols = 0
        if self.Curve then
            local slices = math.max(1, math.floor(W / FILL_SLICE))
            local sw = W / slices
            for i = 1, slices do
                local y = self.Curve((i - 0.5) * sw)
                cols = cols + 1
                local t = self.fills[cols] or self:CreateTexture(nil, "BACKGROUND")
                self.fills[cols] = t
                t:ClearAllPoints()
                t:SetPoint("BOTTOMLEFT", (i - 1) * sw, 0)
                t:SetSize(sw + 0.5, math.max(y, 1))
                UI.SetTexColor(t, color or "muted", 0.12)
                t:Show()
            end
        end
        UI.HideFrom(self.fills, cols + 1)
    end
    return f
end
