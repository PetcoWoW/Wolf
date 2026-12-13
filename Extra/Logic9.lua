-- Wolf: a spare file (Update 136: the Reputation tab, Jay's signed R1 - "make reputation its own tab", "you can put
-- crates in there with it too"). It held the Outlook (Updates 81-130; archived in tools/archive/update-131/).
-- Two sections: the camp path (Attune's way: every step as a box, green done, gold where you are, grey to do, each
-- priced at your server) and the Waylaid Crates (Extra\Logic8.lua's list, moved here from Craft > Train).
-- The data: FT.REPS (Extra\Logic25.lua, the Merchant's Favor study: tools/study/reps). The UI files load after this
-- one: FT.UI is read when the page is built.
local _, FT = ...
local L = FT.L
local UI

---------------------------------------------------------------------------
-- The model: where you stand, what each step costs today
---------------------------------------------------------------------------
local R = {}
FT.Reps = R

R.STAND = { [0] = "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
R.AT = { [0] = 0, 3000, 9000, 21000, 42000 } -- reputation from Neutral 0 to each standing
local PROF = { [171] = "Alchemy", [164] = "Blacksmithing", [333] = "Enchanting", [202] = "Engineering",
    [165] = "Leatherworking", [197] = "Tailoring", [185] = "Cooking" }
R.PROFS = { 171, 164, 333, 202, 165, 197, 185 }
R.PROF = PROF

function R.Side()
    local f = UnitFactionGroup and UnitFactionGroup("player")
    return (f == "Horde" or f == "Alliance") and f or "Horde"
end
function R.Camp() return FT.REPS and FT.REPS.camps[R.Side()] end

-- reputation with the camp from Neutral 0 (a camp never met: 0), and its standing (0 Neutral .. 4 Exalted)
function R.Standing()
    local camp = R.Camp()
    local total = 0
    if camp and GetFactionInfoByID then
        local ok, name, _, _, _, _, value = pcall(GetFactionInfoByID, camp.fac)
        if ok and name and type(value) == "number" then total = math.max(0, value) end
    end
    local st = 0
    for i = 4, 1, -1 do if total >= R.AT[i] then st = i break end end
    return total, st
end

function R.Done(q)
    if not q then return false end
    if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
        local ok, v = pcall(C_QuestLog.IsQuestFlaggedCompleted, q)
        if ok then return v and true or false end
    end
    if IsQuestFlaggedCompleted then return IsQuestFlaggedCompleted(q) and true or false end
    return false
end

-- a quest in your log: how far along ("1 of 3"), else nil
function R.Progress(q)
    if not (C_QuestLog and C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetQuestObjectives) then return nil end
    local ok, idx = pcall(C_QuestLog.GetLogIndexForQuestID, q)
    if not (ok and idx) then return nil end
    local ok2, objs = pcall(C_QuestLog.GetQuestObjectives, q)
    local o = ok2 and objs and objs[1]
    if o and o.numRequired then return o.numFulfilled or 0, o.numRequired end
    return 0, nil
end

-- the price of the market's Favor: buying a crate and its cheapest bundle (the best), a crate that drops for you
-- (its bundle only: the best and that crate), and the cheapest empty crate (a receipt's crate)
local cache = {}
local function Clear() cache = {} end
FT.On("FT_MARKET_READY", Clear)
FT.On("FT_SCAN_DONE", Clear)
FT.On("UPDATE_FACTION", function() cache.plan = nil end)
FT.On("QUEST_TURNED_IN", Clear)

function R.Favor()
    if cache.favor then return cache.favor end
    local out = {}
    for _, r in ipairs(FT.Crates and FT.Crates.Rows() or {}) do
        if r.perFavor and (not out.buy or r.perFavor < out.buy) then out.buy, out.buyName = r.perFavor, r.name end
        local c = r.cheapest
        local have = c and c.cost and c.cost / r.favor
        if have and (not out.have or have < out.have) then out.have, out.haveName = have, r.name end
        if r.cratePrice and (not out.crate or r.cratePrice < out.crate) then out.crate = r.cratePrice end
    end
    cache.favor = out
    return out
end

-- a reputation through a receipt: 15 Favor and an empty crate for 50 (nil: no Favor price yet)
function R.ReceiptPerRep()
    local f, rc = R.Favor(), FT.REPS.receipt
    if not (f.buy and f.crate) then return nil end
    return (rc.favor * f.buy + f.crate) / rc.rep
end

-- every writ priced: { quest, writ, item, rep, writPrice, itemCost, how ("craft", "ah", "vendor"), cost, per,
-- done (today) }; cheapest reputation first. The ones with no price at the end.
function R.Writs()
    if cache.writs then return cache.writs end
    local out = {}
    for _, w in ipairs(FT.REPS.writs) do
        local x = { quest = w[1], writ = w[2], item = w[3], rep = w[4] }
        x.writPrice = FT.Price(w[2])
        if FT.Craft and FT.Craft.UnitCost then x.itemCost, x.how = FT.Craft.UnitCost(w[3], 1) else x.itemCost = FT.Price(w[3]) end
        if x.writPrice and x.itemCost then
            x.cost = x.writPrice + x.itemCost
            x.per = x.cost / x.rep
        end
        x.done = R.Done(w[1])
        out[#out + 1] = x
    end
    table.sort(out, function(a, b)
        if (a.per ~= nil) ~= (b.per ~= nil) then return a.per ~= nil end
        return (a.per or 0) < (b.per or 0)
    end)
    cache.writs = out
    return out
end

-- the writs that beat a receipt (each once a day), and the ones of them open today
function R.Beat()
    if cache.beat then return cache.beat, cache.beatToday end
    local rc = R.ReceiptPerRep()
    local all, today = {}, {}
    for _, x in ipairs(R.Writs()) do
        if x.per and (not rc or x.per <= rc) then
            all[#all + 1] = x
            if not x.done then today[#today + 1] = x end
        end
    end
    cache.beat, cache.beatToday = all, today
    return all, today
end
function R.RepADay()
    local n = 0
    for _, x in ipairs((R.Beat())) do n = n + x.rep end
    return n
end

-- to a standing: the reputation to go, its gold (cheapest writs first, each once a day: today's left, then every
-- day's) and the days. Writs that run short of it: receipts for the rest
function R.ToStanding(st)
    local total = R.Standing()
    local need = R.AT[st] - total
    if need <= 0 then return 0, 0, 0 end
    local all, today = R.Beat()
    local left, gold, days = need, 0, 0
    if #all == 0 then
        local rc = R.ReceiptPerRep()
        return need, rc and rc * need or nil, 1
    end
    while left > 0 and days < 60 do
        days = days + 1
        for _, x in ipairs(days == 1 and today or all) do
            if left <= 0 then break end
            gold, left = gold + x.cost, left - x.rep
        end
    end
    return need, gold, days
end

-- the camp's recipes for one profession: { id (recipe item), standing, favor, makes, profit, payback (crafts),
-- tradeable } - the ones that pay back first, then what binds
function R.Recipes(skill)
    local key = "rec" .. tostring(skill)
    if cache[key] then return cache[key] end
    local favorGold = R.Favor().buy
    local out = {}
    for id, s in pairs(FT.REPS.sells[R.Side()] or {}) do
        if s[1] == skill then
            local x = { id = id, standing = s[2], favor = s[3], makes = s[4] }
            if x.makes > 0 then
                x.tradeable = FT.Price(x.makes) ~= nil
                local r = FT.Craft and FT.Craft.RecipeFor and FT.Craft.RecipeFor(x.makes)
                local e = r and FT.Craft.Eval(r)
                x.profit = e and e.profit
                if x.tradeable and x.profit and x.profit > 0 and x.favor > 0 and favorGold then
                    x.unlock = x.favor * favorGold
                    x.payback = x.unlock / x.profit
                end
            end
            out[#out + 1] = x
        end
    end
    table.sort(out, function(a, b)
        if (a.payback ~= nil) ~= (b.payback ~= nil) then return a.payback ~= nil end
        if a.payback and b.payback and a.payback ~= b.payback then return a.payback < b.payback end
        if a.standing ~= b.standing then return a.standing > b.standing end
        return a.id < b.id
    end)
    cache[key] = out
    return out
end

-- the unlocks row: the three that pay back first (what binds when fewer do), by standing, then the Pack Kodo
function R.Unlocks(skill)
    local pick = {}
    for _, x in ipairs(R.Recipes(skill)) do
        if #pick < 3 then pick[#pick + 1] = x end
    end
    table.sort(pick, function(a, b)
        if a.standing ~= b.standing then return a.standing < b.standing end
        return (a.payback or math.huge) < (b.payback or math.huge)
    end)
    pick[#pick + 1] = { id = FT.REPS.kodo.item, standing = FT.REPS.kodo.need, favor = FT.REPS.kodo.favor, kodo = true }
    return pick
end

function R.FavorTotal(skill)
    local n = 0
    for _, x in ipairs(R.Recipes(skill)) do n = n + (x.favor or 0) end
    return n
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------
local T = {}
FT.Tabs = FT.Tabs or {}
FT.Tabs.reps = T
local state = { section = "path", prof = nil, right = "writs" }
local page, pathBox, cratesHolder, profChips = nil, nil, nil, {}

local function Money(c) return c and FT.Money(math.floor(c + 0.5), "short") or "-" end
local function Gold(c) return c and FT.Money(math.floor((c + 5000) / 10000) * 10000, "short") or "-" end
local function Num(n) return FT.Num(math.floor(n + 0.5)) end
local function Silver(c) return c and FT.Money(math.floor((c + 50) / 100) * 100, "short") or "-" end

local function SkillOf(prof)
    local C = FT.Tabs.craft
    if C and C.SkillOf then return C.SkillOf(prof) end
    local mine = FT.Me and FT.Me.MyProfs and FT.Me.MyProfs() or {}
    return mine[prof], mine[prof] ~= nil
end

-- the profession the unlocks follow: yours with a camp (highest skill), else Engineering
local function DefaultProf()
    local best, bs
    for _, id in ipairs(R.PROFS) do
        local s, mine = SkillOf(PROF[id])
        if s and mine and (not bs or s > bs) then best, bs = id, s end
    end
    return best or 202
end

-- the box styles: done (green), now (gold, where you are), todo (grey), alt (the receipt: a branch)
local STY = {
    done = { "up", 0.07, "up", 0.75, "text", "muted" },
    now = { "accent", 0.10, "accent", 0.9, "text", "muted" },
    todo = { "bg2", 1, "line", 1, "text", "dim" },
    alt = { "bg2", 1, "line", 0.6, "muted", "dim" },
}

local function NewBox(parent)
    local b = CreateFrame("Button", nil, parent)
    b.fill = UI.RoundTex(b, "BACKGROUND", "bg2", 1)
    b.fill:SetAllPoints()
    UI.Border(b, "line")
    b.tick = UI.Text(b, 12, "up")
    b.tick:SetPoint("TOPLEFT", 7, -6)
    b.dot = UI.Dot(b, 7, "accent")
    b.dot:SetPoint("TOPLEFT", 8, -10)
    b.title = UI.Text(b, 12, "text")
    b.title:SetPoint("TOPLEFT", 7, -6)
    b.title:SetPoint("RIGHT", -6, 0)
    b.lines = {}
    for i = 1, 3 do
        local t = UI.Text(b, 11, "dim")
        t:SetPoint("TOPLEFT", 7, -6 - 15 - (i - 1) * 13)
        t:SetPoint("RIGHT", -6, 0)
        if t.SetWordWrap then t:SetWordWrap(false) end
        b.lines[i] = t
    end
    b.tag = CreateFrame("Frame", nil, b)
    b.tag:SetSize(40, 14)
    b.tag.bg = UI.RoundTex(b.tag, "BACKGROUND", "up", 0.16)
    b.tag.bg:SetAllPoints()
    b.tag.text = UI.Text(b.tag, 9, "up", "CENTER")
    b.tag.text:SetPoint("CENTER")
    b:SetScript("OnEnter", function(self)
        if not self.tip then return end
        if self.itemID then UI.TipItem(self, self.itemID) else GameTooltip:SetOwner(self, "ANCHOR_RIGHT") end
        if self.itemID then GameTooltip:AddLine(" ") else GameTooltip:AddLine(self.tipTitle or "", 1, 0.82, 0) end
        UI.TipWords(self.tip, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self)
        if self.onClick then return self.onClick(self) end
        if self.itemID then
            if UI.ItemClick(self.itemID) then return end
            FT.PeekItem(self.itemID)
        end
    end)
    function b:Set(kind, title, lines, tag, tagColor)
        local s = STY[kind] or STY.todo
        UI.SetTexColor(self.fill, s[1], s[2])
        self:SetBorderColor(s[3], s[4])
        self.tick:SetText(kind == "done" and UI.TICK or "")
        self.tick:SetShown(kind == "done")
        self.dot:SetShown(kind == "now")
        local pad = (kind == "done" or kind == "now") and 18 or 0
        self.title:SetPoint("TOPLEFT", 7 + pad, -6)
        UI.SetTextColor(self.title, s[5])
        -- (Update 137, Jay: "when there's too much text in a box... everything gets cut off") each line shrinks a
        -- little before anything is cut, the title a little more
        UI.FitSize(self.title, title, 12, 3)
        for i, t in ipairs(self.lines) do
            UI.SetTextColor(t, s[6])
            UI.FitSize(t, lines[i] or "", 11, 2)
            if (t:GetStringWidth() or 0) > (t:GetWidth() or 0) + 0.5 then UI.FitBits(t, lines[i] or "") end
            t:SetShown(lines[i] ~= nil)
        end
        self.tag:SetShown(tag ~= nil)
        if tag then
            self.tag.text:SetText(tag)
            UI.SetTextColor(self.tag.text, tagColor or "up")
            UI.SetTexColor(self.tag.bg, tagColor or "up", 0.16)
            self.tag:SetWidth(math.ceil(self.tag.text:GetStringWidth()) + 10)
            self.tag:ClearAllPoints()
            self.tag:SetPoint("TOPLEFT", 7, -6 - 15 - #lines * 13 - 3)
        end
    end
    return b
end

-- a connector: straight pieces of 2 px (dashed: short ones); a chevron at the end of an arrow
local function Seg(parent)
    local t = UI.Tex(parent, "ARTWORK", "line", 1)
    return t
end
local function Lines(tree)
    tree.segs = tree.segs or {}
    tree.used = 0
    tree.chev = tree.chev or {}
    tree.chevUsed = 0
end
local function Piece(tree, x1, y1, x2, y2, color, alpha)
    tree.used = tree.used + 1
    local t = tree.segs[tree.used]
    if not t then t = Seg(tree); tree.segs[tree.used] = t end
    t:ClearAllPoints()
    local x, y = math.min(x1, x2), math.min(y1, y2)
    t:SetPoint("TOPLEFT", tree, "TOPLEFT", x - (x1 == x2 and 1 or 0), -(y - (y1 == y2 and 1 or 0)))
    t:SetSize(math.max(2, math.abs(x2 - x1)), math.max(2, math.abs(y2 - y1)))
    UI.SetTexColor(t, color, alpha)
    t:Show()
end
local function Path(tree, pts, color, alpha, dashed)
    for i = 1, #pts - 2, 2 do
        local x1, y1, x2, y2 = pts[i], pts[i + 1], pts[i + 2], pts[i + 3]
        if dashed then
            local len = math.abs(x2 - x1) + math.abs(y2 - y1)
            local dx, dy = (x2 - x1) / math.max(len, 1), (y2 - y1) / math.max(len, 1)
            for s = 0, len - 1, 8 do
                local e = math.min(len, s + 4)
                Piece(tree, x1 + dx * s, y1 + dy * s, x1 + dx * e, y1 + dy * e, color, alpha)
            end
        else
            Piece(tree, x1, y1, x2, y2, color, alpha)
        end
    end
end
local function Arrow(tree, x, y, color, alpha)
    tree.chevUsed = tree.chevUsed + 1
    local c = tree.chev[tree.chevUsed]
    if not c then c = UI.Chevron(tree, 8, color); tree.chev[tree.chevUsed] = c end
    c:ClearAllPoints()
    c:SetPoint("CENTER", tree, "TOPLEFT", x - 4, -y)
    c:SetDir("right", color)
    c:SetAlpha(alpha or 1)
    c:Show()
end
local function DoneLines(tree)
    for i = tree.used + 1, #tree.segs do tree.segs[i]:Hide() end
    for i = tree.chevUsed + 1, #tree.chev do tree.chev[i]:Hide() end
end

-- the left: the camp you're with (its bar), the reputations coming in the next study
local NEXT = { "Thorium Brotherhood", "Timbermaw Hold", "Cenarion Circle", "Argent Dawn", "Darkspear Raiders", "Zandalar Tribe" }
local function BuildLeft(box)
    local left = UI.Panel(box, "bg1", "line")
    left.title = UI.Text(left, 11, "accent")
    left.title:SetPoint("TOPLEFT", 12, -12)
    left.title:SetText(L["REPUTATIONS"])
    left.card = UI.Panel(left, "bg2", "accent")
    left.card:SetPoint("TOPLEFT", 10, -32)
    left.card:SetPoint("TOPRIGHT", -10, -32)
    left.card:SetHeight(76)
    UI.SetTexColor(left.card.bg, "accent", 0.10)
    left.card.name = UI.Text(left.card, 12, "text")
    left.card.name:SetPoint("TOPLEFT", 10, -9)
    left.card.name:SetPoint("RIGHT", -10, 0)
    UI.WordWrap(left.card.name, true)
    left.card.track = UI.RoundTex(left.card, "ARTWORK", "line", 1)
    left.card.track:SetHeight(7)
    left.card.track:SetPoint("BOTTOMLEFT", 10, 26)
    left.card.track:SetPoint("BOTTOMRIGHT", -10, 26)
    left.card.bar = UI.RoundTex(left.card, "OVERLAY", "up", 1)
    left.card.bar:SetHeight(7)
    left.card.bar:SetPoint("LEFT", left.card.track, "LEFT")
    left.card.sub = UI.Text(left.card, 11, "muted")
    left.card.sub:SetPoint("BOTTOMLEFT", 10, 9)
    left.card.sub:SetPoint("RIGHT", -8, 0)
    left.next = UI.Text(left, 10, "dim")
    left.next:SetPoint("TOPLEFT", left.card, "BOTTOMLEFT", 2, -16)
    left.next:SetText(L["NEXT STUDY"])
    left.rows = {}
    for i, name in ipairs(NEXT) do
        local r = CreateFrame("Frame", nil, left)
        r:SetHeight(34)
        r:SetPoint("TOPLEFT", left.next, "BOTTOMLEFT", -2, -6 - (i - 1) * 34)
        r:SetPoint("RIGHT", left, "RIGHT", -10, 0)
        r.line = UI.HLine(r, "line", 0.5)
        r.line:SetPoint("TOPLEFT")
        r.line:SetPoint("TOPRIGHT")
        r.name = UI.Text(r, 12, "dim")
        r.name:SetPoint("TOPLEFT", 10, -5)
        r.name:SetPoint("RIGHT", -4, 0)
        if r.name.SetWordWrap then r.name:SetWordWrap(false) end
        r.name.word = L[name]
        r.name:SetText(r.name.word)
        r.sub = UI.Text(r, 10, "dim")
        r.sub:SetPoint("TOPLEFT", 10, -20)
        r.sub:SetText(L["not studied yet"])
        UI.SetTextColor(r.sub, "line")
        left.rows[i] = r
    end
    return left
end

-- the right: today's writs (cheapest reputation first, writ and item), then the Favor
local function WRIT_H() return UI.RowH(42) end
local function WritRow(parent)
    local r = CreateFrame("Button", nil, parent)
    r:SetHeight(WRIT_H())
    r.line = UI.HLine(r, "line", 0.5)
    r.line:SetPoint("TOPLEFT")
    r.line:SetPoint("TOPRIGHT")
    r.per = UI.Text(r, 12, "accent", "RIGHT")
    r.per:SetPoint("TOPRIGHT", 0, -5)
    r.rep = UI.Text(r, 11, "muted", "RIGHT")
    r.rep:SetPoint("BOTTOMRIGHT", 0, 5)
    r.name = UI.Text(r, 12, "text")
    r.name:SetPoint("TOPLEFT", 0, -5)
    r.name:SetPoint("RIGHT", r, "RIGHT", -74, 0)
    r.how = UI.Text(r, 11, "dim")
    r.how:SetPoint("BOTTOMLEFT", 0, 5)
    r.how:SetPoint("RIGHT", r, "RIGHT", -60, 0)
    for _, t in ipairs({ r.name, r.how }) do if t.SetWordWrap then t:SetWordWrap(false) end end
    r:SetScript("OnEnter", function(self)
        if not self.x then return end
        UI.TipItem(self, self.x.item)
        GameTooltip:AddLine(" ")
        UI.TipWords(string.format(L["%s: hand in %s and its writ for %d reputation. Once a day."], FT.Name(self.x.writ) or "?", FT.Name(self.x.item) or "?", self.x.rep), true)
        GameTooltip:AddLine(L["Click: the item"], 0.52, 0.56, 0.61)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self)
        if not self.x then return end
        if UI.ItemClick(self.x.item) then return end
        FT.PeekItem(self.x.item)
    end)
    function r:Set(x)
        self.x = x
        UI.FitBits(self.name, FT.Name(x.item) or ("item " .. x.item))
        local word = x.how == "craft" and L["make"] or L["buy"]
        UI.FitBits(self.how, string.format(L["%s %s + writ %s"], word, Money(x.itemCost), Money(x.writPrice)))
        self.per:SetText(string.format(L["%s a rep"], Money(x.per)))
        self.rep:SetText(string.format(L["+%d rep"], x.rep))
    end
    return r
end

-- the writs and their items onto the Buy list: the writ, and the item when buying it is the cheapest way (a made one:
-- its materials from the auction house)
local function ShopWrits(list)
    local items = {}
    local function Add(id, qty, max)
        for _, it in ipairs(items) do if it.id == id then it.qty = it.qty + qty; return end end
        items[#items + 1] = { id = id, qty = qty, max = max }
    end
    for _, x in ipairs(list) do
        Add(x.writ, 1, x.writPrice and x.writPrice * 1.02)
        if x.how == "ah" then
            Add(x.item, 1, x.itemCost and x.itemCost * 1.02)
        elseif x.how == "craft" and FT.Craft.RecipeFor then
            local r = FT.Craft.RecipeFor(x.item)
            for _, id in ipairs(r and FT.Craft.MarketMaterials(r) or {}) do
                local p = FT.Price(id)
                Add(id, FT.Craft.QtyIn(r, id), p and p * 1.02)
            end
        end
    end
    return items
end

local function BuildRight(box)
    local right = UI.Panel(box, "bg1", "line")
    right.title = UI.Text(right, 11, "accent")
    right.title:SetPoint("TOPLEFT", 14, -12)
    right.title:SetText(L["TODAY'S WRITS"])
    right.sub = UI.Text(right, 11, "dim")
    right.sub:SetPoint("LEFT", right.title, "RIGHT", 8, 0)
    right.sub:SetText(L["cheapest rep first"])
    right.note = UI.Text(right, 11, "dim")
    right.note:SetPoint("TOPLEFT", 14, -30)
    right.note:SetPoint("RIGHT", -14, 0)
    UI.WordWrap(right.note, true)
    right.note:SetText(L["Each writ once a day. Buy the writ, make or buy its item, hand it in."])
    right.rows = {}
    for i = 1, 5 do
        local r = WritRow(right)
        r:SetPoint("TOPLEFT", right, "TOPLEFT", 14, -60 - (i - 1) * WRIT_H())
        r:SetPoint("RIGHT", right, "RIGHT", -14, 0)
        right.rows[i] = r
    end
    right.shop = UI.Button(right, L["Add to shopping list"], 120, 26, "primary", function()
        local _, today = R.Beat()
        local five = {}
        for i = 1, math.min(5, #today) do five[i] = today[i] end
        FT.Shop.Click(right.shop, L["Wolf: Today's writs"], ShopWrits(five))
    end)
    right.shop:SetTip(L["Add to shopping list"], L["The five writs above and what they ask for (or, for what you'd make, its materials): on the auction house tab's Buy list, each with the most to pay."])
    right.all = UI.Button(right, L["All ›"], 70, 26, "default", function() T.ShowAll(true) end)
    right.all:SetPoint("TOPRIGHT", right, "TOPRIGHT", -14, -60 - 5 * WRIT_H() - 10)
    right.shop:SetPoint("TOPLEFT", right, "TOPLEFT", 14, -60 - 5 * WRIT_H() - 10)
    right.shop:SetPoint("RIGHT", right.all, "LEFT", -8, 0)
    right.favTitle = UI.Text(right, 11, "accent")
    right.favTitle:SetPoint("TOPLEFT", right.shop, "BOTTOMLEFT", 0, -18)
    right.favTitle:SetText(L["FAVOR"])
    right.fav = UI.Panel(right, "bg2", "line")
    right.fav:SetPoint("TOPLEFT", right.favTitle, "BOTTOMLEFT", 0, -6)
    right.fav:SetPoint("RIGHT", right, "RIGHT", -14, 0)
    right.fav:SetHeight(86)
    right.fav.lines = {}
    for i = 1, 4 do
        local t = UI.Text(right.fav, i == 1 and 12 or 11, i == 1 and "text" or "muted")
        t:SetPoint("TOPLEFT", 10, -9 - (i - 1) * 18)
        t:SetPoint("RIGHT", right.fav, "RIGHT", -10, 0)
        right.fav.lines[i] = t
    end
    -- every writ that beats a receipt (All ›), in the writs' place
    right.allBox = CreateFrame("Frame", nil, right)
    right.allBox:SetPoint("TOPLEFT", 14, -30)
    right.allBox:SetPoint("BOTTOMRIGHT", -14, 12)
    right.allBox:Hide()
    right.back = UI.Button(right.allBox, L["‹ Back"], 70, 22, "default", function() T.ShowAll(false) end)
    right.back:SetPoint("TOPRIGHT", 0, 0)
    right.allNote = UI.Text(right.allBox, 11, "dim")
    right.allNote:SetPoint("LEFT", right.allBox, "TOPLEFT", 0, -11)
    right.allNote:SetPoint("RIGHT", right.back, "LEFT", -8, 0)
    right.list = UI.List(right.allBox, {
        rowHeight = WRIT_H(),
        setup = function(row)
            local w = WritRow(row)
            w:SetAllPoints()
            w:EnableMouse(false)
            row.w = w
        end,
        update = function(row, x) row.w:Set(x) end,
        onClick = function(x) if UI.ItemClick(x.item) then return end FT.PeekItem(x.item) end,
        onEnter = function(row, x) UI.TipItem(row, x.item) end,
    })
    right.list:SetPoint("TOPLEFT", 0, -30)
    right.list:SetPoint("BOTTOMRIGHT", 0, 0)
    right.list:SetEmptyText(L["No writ has a price yet: they come with the next price update."])
    return right
end

-- the middle: the camp's path as Attune draws a chain
local function BuildTree(box)
    local mid = UI.Panel(box, "bg1", "accent")
    mid:SetBorderColor("accent", 0.35)
    mid.title = UI.Text(mid, 11, "accent")
    mid.title:SetPoint("TOPLEFT", 16, -12)
    mid.legend = {}
    local keys = { { "done", L["done"] }, { "now", L["you are here"] }, { "todo", L["to do"] } }
    local last
    for i = #keys, 1, -1 do
        local k = keys[i]
        local s = STY[k[1]]
        local t = UI.Text(mid, 11, "muted")
        if last then t:SetPoint("RIGHT", last, "LEFT", -22, 0) else t:SetPoint("TOPRIGHT", -16, -12) end
        t:SetText(k[2])
        local sq = CreateFrame("Frame", nil, mid)
        sq:SetSize(10, 10)
        sq:SetPoint("RIGHT", t, "LEFT", -5, 0)
        local f = UI.RoundTex(sq, "BACKGROUND", s[1], s[2])
        f:SetAllPoints()
        UI.Border(sq, s[3], s[4])
        mid.legend[i] = t
        last = sq
    end
    mid.tree = CreateFrame("Frame", nil, mid)
    mid.tree:SetPoint("TOPLEFT", 16, -36)
    mid.tree:SetPoint("BOTTOMRIGHT", -16, 28)
    mid.note = UI.Text(mid, 11, "dim")
    mid.note:SetPoint("BOTTOMLEFT", 16, 10)
    mid.note:SetPoint("RIGHT", -16, 0)
    if mid.note.SetWordWrap then mid.note:SetWordWrap(false) end
    mid.note:SetText(L["Costs: cheapest writs first, each once a day, left out the one-time quests."])
    local tree = mid.tree
    tree.labels = {}
    local LABELS = { { L["GET"], L["STARTED"] }, { L["ONE-TIME"], L["QUESTS"] }, { L["DAILY"], L["WRITS"] }, { L["IF WRITS"], L["RUN OUT"] }, { L["UNLOCKS"] } }
    for i, w in ipairs(LABELS) do
        local pair = {}
        for j, word in ipairs(w) do
            local t = UI.Text(tree, 9, "dim")
            t.word = word
            pair[j] = t
        end
        tree.labels[i] = pair
    end
    tree.box = {}
    for i = 1, 14 do tree.box[i] = NewBox(tree) end
    UI.OnSize(tree, function() if page and page:IsVisible() and state.section == "path" then T.DrawTree() end end)
    return mid
end

local function BuildTop(p)
    T.bar = CreateFrame("Frame", nil, p)
    T.bar:SetPoint("TOPLEFT", 8, -8)
    T.bar:SetPoint("TOPRIGHT", -8, -8)
    T.bar:SetHeight(26)
    T.side = UI.Panel(T.bar, "bg2", "line")
    T.side:SetHeight(26)
    T.side:SetPoint("TOPRIGHT")
    T.side.text = UI.Text(T.side, 11, "text", "CENTER")
    T.side.text:SetPoint("CENTER")
    T.bar2 = CreateFrame("Frame", nil, p)
    T.bar2:SetPoint("TOPLEFT", 8, -40)
    T.bar2:SetPoint("TOPRIGHT", -8, -40)
    T.bar2:SetHeight(24)
    T.seg = UI.Segmented(T.bar2, { { "path", L["Camp path"] }, { "crates", L["Waylaid Crates"] } }, function(v) T.SetSection(v) end, 24)
    T.seg:SetPoint("LEFT")
    T.sub = UI.Text(T.bar2, 11, "dim")
    T.sub:SetPoint("LEFT", T.seg, "RIGHT", 12, 0)
    T.sub:SetPoint("RIGHT", 0, 0)
    if T.sub.SetWordWrap then T.sub:SetWordWrap(false) end
end

local function FillChips()
    if not state.prof then state.prof = DefaultProf() end
    local shown = {}
    for i, id in ipairs(R.PROFS) do
        local chip = profChips[i]
        if not chip then
            chip = UI.Chip(T.bar, "", function(self)
                state.prof = self.key
                T.Refresh()
            end)
            chip:SetHeight(26)
            profChips[i] = chip
        end
        chip.key = id
        local s, mine = SkillOf(PROF[id])
        local on = id == state.prof
        chip:SetLabel(L[PROF[id]] .. ((on and s and mine) and ("  " .. FT.C("accent", tostring(s))) or ""))
        chip:SetOn(on)
        shown[#shown + 1] = chip
    end
    UI.RowLayout(T.bar, shown, 0, 0, 5)
    local rs = FT.Feed and FT.Feed.Ruleset and FT.Feed.Ruleset()
    local RULES = { normal = L["Normal"], pvp = L["PvP"], roleplay = L["RP"], ["roleplay-pvp"] = L["RP-PvP"] }
    T.side.text:SetText(L[R.Side()] .. (rs and RULES[rs] and ("  ·  " .. RULES[rs]) or ""))
    T.side:SetWidth(math.ceil(T.side.text:GetStringWidth()) + 24)
end

function T.Build(p)
    UI = FT.UI
    page = p
    BuildTop(p)
    pathBox = CreateFrame("Frame", nil, p)
    pathBox:SetPoint("TOPLEFT", 8, -74)
    pathBox:SetPoint("BOTTOMRIGHT", -8, 24)
    T.left = BuildLeft(pathBox)
    T.mid = BuildTree(pathBox)
    T.right = BuildRight(pathBox)
    T.foot = UI.Text(p, 11, "dim")
    T.foot:SetPoint("BOTTOMLEFT", 8, 6)
    T.foot:SetPoint("RIGHT", -8, 0)
    if T.foot.SetWordWrap then T.foot:SetWordWrap(false) end
    UI.OnSize(pathBox, function(self, w)
        -- (the smallest window: the chain keeps its boxes wide enough, the sides give way)
        local lw = w >= 1180 and 200 or 150
        local rw = w >= 1180 and 320 or 250
        T.left:ClearAllPoints()
        T.left:SetPoint("TOPLEFT", 0, 0)
        T.left:SetPoint("BOTTOMLEFT", 0, 0)
        T.left:SetWidth(lw)
        T.right:ClearAllPoints()
        T.right:SetPoint("TOPRIGHT", 0, 0)
        T.right:SetPoint("BOTTOMRIGHT", 0, 0)
        T.right:SetWidth(rw)
        T.mid:ClearAllPoints()
        T.mid:SetPoint("TOPLEFT", lw + 16, 0)
        T.mid:SetPoint("BOTTOMRIGHT", -(rw + 16), 0)
    end)
    -- the crates: Extra\Logic8.lua's list (Update 136: from Craft > Train)
    cratesHolder = CreateFrame("Frame", nil, p)
    cratesHolder:SetPoint("TOPLEFT", 8, -68)
    cratesHolder:SetPoint("BOTTOMRIGHT", -8, 8)
    cratesHolder:Hide()
    if FT.CratesView then
        T.crates = FT.CratesView.Build(cratesHolder)
        T.crates:ClearAllPoints()
        T.crates:SetPoint("TOPLEFT", 0, 0)
        T.crates:SetPoint("BOTTOMRIGHT", 0, 0)
    end
    T.SetSection(state.section)
end

function T.SetSection(v)
    state.section = (v == "crates") and "crates" or "path"
    if not page then return end
    T.seg:SetValue(state.section)
    pathBox:SetShown(state.section == "path")
    T.foot:SetShown(state.section == "path")
    cratesHolder:SetShown(state.section == "crates")
    if state.section == "crates" and FT.CratesView then FT.CratesView.Show(true) end
    T.Refresh()
end
function T.Section() return state.section end

function T.ShowAll(on)
    state.right = on and "all" or "writs"
    T.FillRight()
end

-- the chain's boxes, where they go and what they say, then the connectors between them
function T.DrawTree()
    local tree = T.mid.tree
    local W, H = tree:GetWidth(), tree:GetHeight()
    if not (W and W > 0 and H and H > 0) then return end
    local REPS = FT.REPS
    local camp = R.Camp()
    local total, st = R.Standing()
    local gutter = W >= 640 and 56 or 46
    local step = math.floor((W - gutter) / 4)
    local bw = step - 16
    local X = {}
    for i = 1, 4 do X[i] = gutter + (i - 1) * step end
    local h1, hd, he = 52, 66, 84
    local gap = math.max(20, math.floor((H - (3 * h1 + hd + he)) / 4))
    local Y = { 0 }
    Y[2] = Y[1] + h1 + gap
    Y[3] = Y[2] + h1 + gap
    Y[4] = Y[3] + h1 + gap
    Y[5] = Y[4] + hd + gap
    -- (Update 137, Jay: "the text on the left... is very inconsistent") one size for every row's label: the
    -- largest that fits the longest word
    local size = 9
    for _ = 1, 4 do
        local fits = true
        for _, pair in ipairs(tree.labels) do
            for _, t in ipairs(pair) do
                t:SetFont(UI.FONT, UI.Size(size), "")
                t:SetText(t.word)
                if (t:GetStringWidth() or 0) > gutter - 6 then fits = false end
            end
        end
        if fits then break end
        size = size - 0.5
    end
    for i, pair in ipairs(tree.labels) do
        for j, t in ipairs(pair) do
            t:ClearAllPoints()
            t:SetPoint("TOPLEFT", tree, "TOPLEFT", 0, -(Y[i] + 6 + (j - 1) * 12))
            t:SetWidth(gutter - 4)
        end
    end
    local B = tree.box
    local n = 0
    local function Box(col, row, h, kind, title, lines, tag, tagColor)
        n = n + 1
        local b = B[n]
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", tree, "TOPLEFT", X[col], -Y[row])
        b:SetSize(bw, h)
        b:Set(kind, title, lines, tag, tagColor)
        b.itemID, b.tip, b.tipTitle, b.onClick = nil, nil, nil, nil
        b:Show()
        return b
    end
    -- getting started: the first crate, the Shipping Label, Friendly
    local labelDone = R.Done(camp.label)
    local anyRep = total > 0
    local b1 = Box(1, 1, h1, (labelDone or anyRep) and "done" or "now", L["Fill a crate"], { L["your first Waylaid"], L["Crate"] })
    b1.tipTitle, b1.tip = L["Fill a crate"], L["Fill any Waylaid Crate with one of its bundles and hand it in at the camp: the first one starts the Shipping Label."]
    local b2 = Box(2, 1, h1, labelDone and "done" or ((anyRep or R.Progress(camp.label)) and "now" or "todo"), L["Shipping Label"],
        { "+" .. Num(REPS.questRep.label) .. " " .. L["rep"], "+50 " .. L["Favor"] })
    b2.tipTitle, b2.tip = L["Shipping Label"], L["Once: the label in your first crate is a quest for 2,000 reputation and 50 Favor."]
    local b3 = Box(3, 1, h1, st >= 1 and "done" or "todo", L["Friendly"], { Num(R.AT[1]) .. " " .. L["rep"], L["receipts unlock"] })
    b3.tipTitle, b3.tip = L["Friendly"], L["At Friendly the camp sells the Forged Delivery Receipt: 15 Favor turns an empty crate into 50 reputation."]
    -- the one-time quests
    local hiredDone, specialDone = R.Done(camp.hired), R.Done(camp.special)
    local hf, hr = R.Progress(camp.hired)
    local hiredLine = hiredDone and L["done"] or (hr and string.format(L["%d of %d crates"], hf, hr) or L["3 crates"])
    local b4 = Box(1, 2, h1, hiredDone and "done" or (labelDone and "now" or "todo"), L["You're Hired!"],
        { hiredLine, "+" .. Num(REPS.questRep.hired) .. " " .. L["rep"] })
    b4.tipTitle, b4.tip = L["You're Hired!"], L["Once, after the Shipping Label: fill and hand in three more crates."]
    local sf, sr = R.Progress(camp.special)
    local specLine = specialDone and L["done"] or (sr and string.format(L["%d of %d writs"], sf, sr) or L["3 writs"])
    local b5 = Box(2, 2, h1, specialDone and "done" or (hiredDone and "now" or "todo"), L["Special Deliveries"],
        { specLine, "+" .. Num(REPS.questRep.special) .. " " .. L["rep"] })
    b5.tipTitle, b5.tip = L["Special Deliveries"], L["Once, after You're Hired!: complete three Craftsman's Writs."]
    -- the daily writs, then each standing with its gold and days
    local beat = R.Beat()
    local b6 = Box(1, 3, h1, st >= 4 and "done" or "now", L["Today's writs"],
        { string.format(L["%d beat a receipt"], #beat), string.format(L["%s rep a day"], Num(R.RepADay())) })
    b6.onClick = function() T.ShowAll(false) end
    b6.tipTitle, b6.tip = L["Today's writs"], L["Every Craftsman's Writ priced at your server: the writ, and its item made or bought, by gold per reputation. Each can be handed in once a day."]
    for i, s in ipairs({ 2, 3, 4 }) do
        local need, gold, days = R.ToStanding(s)
        local lines
        if need <= 0 then lines = { L["reached"] }
        else
            lines = { string.format(L["%s to go"], Num(need)),
                gold and (Gold(gold) .. "  ·  " .. (days <= 1 and L["today"] or string.format(L["%d days"], days))) or L["no writ prices yet"] }
        end
        local b = Box(i + 1, 3, h1, need <= 0 and "done" or "todo", L[R.STAND[s]], lines)
        b.tipTitle, b.tip = L[R.STAND[s]], L["Cheapest writs first, each once a day (today's left, then every day's), at your server's prices now."]
    end
    -- the branch: receipts, when writs run out
    local rc = R.ReceiptPerRep()
    local b10 = Box(1, 4, hd, "alt", L["Forged Receipt"], { L["15 Favor + a crate"], "= 50 " .. L["rep"], rc and string.format(L["%s a rep"], Money(rc)) or L["no Favor price yet"] })
    b10.itemID, b10.tip = REPS.receipt.item, L["At Friendly: 15 Favor and an empty Waylaid Crate become 50 reputation, as often as you like. Cheaper than any writ left once the cheap ones are done."]
    -- what it unlocks for the profession chosen
    local un = R.Unlocks(state.prof)
    local cols = {}
    for i, x in ipairs(un) do
        if i > 4 then break end
        local col = i
        cols[i] = col
        local tag, tc
        if x.kodo then
            local b = Box(col, 5, he, "todo", L["Pack Kodo"], { Num(x.favor) .. " " .. L["Favor"], L["a mount"], L["binds, no auction"] }, L["EXALTED"], "purple")
            b.itemID = x.id
            b.tip = L["The camp's mount, at Exalted."]
        else
            local name = x.makes > 0 and FT.Name(x.makes) or FT.Name(x.id) or "?"
            local fg = x.unlock or (R.Favor().buy and x.favor * R.Favor().buy)
            local lines = { x.favor > 0 and string.format(L["%s Favor (%s)"], Num(x.favor), bw >= 136 and Silver(fg) or Gold(fg)) or L["Favor cost not known yet"] }
            if x.payback then
                lines[2] = string.format(bw >= 136 and L["profit %s each"] or L["profit %s"], Money(x.profit))
                lines[3] = string.format(L["pays back: %d crafts"], math.ceil(x.payback - 0.05))
            elseif x.makes == 0 then
                lines[2] = L["an enchant: a service"]
            else
                lines[2] = L["binds: for you"]
            end
            local s = x.standing
            if s <= st then tag, tc = bw >= 136 and ((s == 0 and L["NO STANDING"] or L[R.STAND[s]]:upper()) .. " · " .. L["BUY NOW"]) or L["BUY NOW"], "up"
            else tag, tc = L[R.STAND[s]]:upper(), "accent" end
            local b = Box(col, 5, he, "todo", name, lines, tag, tc)
            b.itemID = x.id
            b.tip = L["Click: the recipe. Profit is one craft's, after the auction house's cut; pays back is how many crafts its Favor takes."]
        end
    end
    for i = n + 1, #B do B[i]:Hide() end
    -- connectors: along each row, down from one row to the next, the receipt dashed, standings to their unlocks
    Lines(tree)
    local function Cx(c) return X[c] + bw / 2 end
    local function Along(row, c, h, done)
        local y = Y[row] + h / 2
        local col = done and "up" or "line"
        Path(tree, { X[c] + bw, y, X[c + 1] - 2, y }, col, done and 0.7 or 1)
        Arrow(tree, X[c + 1], y, done and "up" or "muted", 0.8)
    end
    Along(1, 1, h1, labelDone or anyRep)
    Along(1, 2, h1, st >= 1)
    Along(2, 1, h1, hiredDone)
    Along(3, 1, h1, false)
    Along(3, 2, h1, false)
    Along(3, 3, h1, false)
    local mid12 = Y[2] - gap / 2
    Path(tree, { Cx(3), Y[1] + h1, Cx(3), mid12, Cx(1), mid12, Cx(1), Y[2] - 2 }, st >= 1 and "up" or "line", st >= 1 and 0.7 or 1)
    local mid23 = Y[3] - gap / 2
    Path(tree, { Cx(2), Y[2] + h1, Cx(2), mid23, Cx(1), mid23, Cx(1), Y[3] - 2 }, specialDone and "up" or "line", specialDone and 0.7 or 1)
    Path(tree, { Cx(1), Y[3] + h1, Cx(1), Y[4] - 2 }, "line", 1, true)
    -- a standing box (Honored, Revered, Exalted: columns 2-4) down to the unlocks that need it
    local mid45 = Y[5] - gap / 2
    for i, x in ipairs(un) do
        if i > 4 then break end
        local s = x.standing
        if s >= 2 then
            local from = s + 0 -- Honored (2) is column 2, Revered column 3, Exalted column 4
            local c = cols[i]
            if from == c then
                Path(tree, { Cx(from), Y[3] + h1, Cx(from), Y[5] - 2 }, "line", 1)
            else
                Path(tree, { Cx(from), Y[3] + h1, Cx(from), mid45, Cx(c), mid45, Cx(c), Y[5] - 2 }, "line", 1)
            end
        end
    end
    DoneLines(tree)
end

function T.FillLeft()
    local camp = R.Camp()
    local total, st = R.Standing()
    local left = T.left
    left.card.name:SetText(L[camp.name])
    local lo, hi = R.AT[st], R.AT[math.min(4, st + 1)]
    local frac = st >= 4 and 1 or (total - lo) / math.max(1, hi - lo)
    local w = left.card.track:GetWidth()
    left.card.bar:SetShown(w and w > 0 and frac > 0)
    if w and w > 0 then left.card.bar:SetWidth(math.max(1, w * math.min(1, frac))) end
    UI.FitSize(left.card.sub, st >= 4 and L["Exalted"] or string.format(L["%s · %s / %s"], L[R.STAND[st]], Num(total - lo), Num(hi - lo)), 11, 3)
    for _, r in ipairs(left.rows) do UI.FitSize(r.name, r.name.word, 12, 2) end
end

function T.FillRight()
    local right = T.right
    local all = state.right == "all"
    right.allBox:SetShown(all)
    for _, k in ipairs({ "title", "sub", "note", "shop", "all", "favTitle", "fav" }) do right[k]:SetShown(not all) end
    local beat, today = R.Beat()
    if all then
        for _, r in ipairs(right.rows) do r:Hide() end
        UI.FitBits(right.allNote, string.format(L["%d beat a receipt"], #beat))
        right.list:SetItems(today, true)
        return
    end
    for i, r in ipairs(right.rows) do
        local x = today[i]
        r:SetShown(x ~= nil)
        if x then r:Set(x) end
    end
    right.all:SetLabel(string.format(L["All %d ›"], #today))
    right.shop:SetEnabled(#today > 0)
    local f = R.Favor()
    local pn = L[PROF[state.prof]]
    local fav = R.FavorTotal(state.prof)
    -- (the signed picture's three lines, the first in two: the panel is narrower in the game's font)
    local fl = right.fav.lines
    UI.FitBits(fl[1], f.buy and (FT.C("accent", Money(f.buy)) .. " " .. L["a Favor buying a crate"]) or L["No crate prices yet."])
    UI.FitBits(fl[2], f.buy and L["+ its cheapest bundle"] or "")
    UI.FitBits(fl[3], f.have and string.format(L["A crate that drops for you: from %s a Favor (%s)"], Money(f.have), L[f.haveName]) or "")
    UI.FitBits(fl[4], string.format(L["Every %s camp recipe: %s Favor, about %s"], pn, Num(fav), Gold(f.buy and fav * f.buy)))
end

function T.Refresh()
    if not (page and FT.REPS) then return end
    FillChips()
    T.sub:SetShown(state.section == "path")
    T.sub:SetText(L["the camp's path, step by step, priced at your server today"])
    if state.section == "crates" then
        if FT.CratesView then FT.CratesView.Refresh() end
        return
    end
    T.mid.title:SetText(L[R.Camp().name]:upper())
    T.FillLeft()
    T.DrawTree()
    T.FillRight()
    local ft = FT.Feed and FT.Feed.Time and FT.Feed.Time()
    T.foot:SetText(ft and string.format(L["Your standing and quests: this character. Prices: your server's, %s."], FT.Ago(ft))
        or L["Your standing and quests: this character. Prices: your server's."])
end
T.OnShow = T.Refresh

FT.On("UPDATE_FACTION", function() if page and page:IsVisible() then FT.Debounce("repsFaction", 0.5, T.Refresh) end end)
FT.On("QUEST_TURNED_IN", function() if page and page:IsVisible() then FT.Debounce("repsQuest", 0.5, T.Refresh) end end)
FT.On("FT_MARKET_READY", function() if page and page:IsVisible() then T.Refresh() end end)
