-- Wolf: Craft (Update 133, Jay's C1-C3). Two questions in order: which profession (the chips on top, your skill on
-- the ones you have), then what job - Make (every recipe of it, profit as a column, what you don't know yet dimmed
-- with Learn) or Grow (the route to 300 on the left, the recipes to unlock on the right: trainer, vendor, drops,
-- Merchant's Favor; Update 136: Waylaid Crates are on the Reputation tab). Mass craft is a cart, not a page: its button in the corner opens a drawer over
-- whatever you're on, every profession's batches in it. (The old page - Profit crafts / Level it up, the recipes I
-- know / all recipes, the detail's charts, Mass craft's own page: tools/archive/update-133/UI/TabCraft.lua.)
local _, FT = ...
local UI = FT.UI
local L = FT.L
-- (Update 170, the audit: Update 135/137's lesson - "▾" and "→" draw as squares in the game's fonts) a button that opens
-- a menu ends in the game's own small down arrow
local MENU_MARK = " |TInterface\\Buttons\\Arrow-Down-Up:12:12:0:-3|t"

local T = {}
FT.Tabs.craft = T

-- (Update 135, Jay's signed Make picture) the filters: sells on the auction house, makes a profit (both on), I can
-- make it now; nothing picked at first (the right side shows the best for you)
-- (Update 170, Jay's signed Craft mock-ups: "too many options ... so much minutia") two views, Make and Train; Make
-- opens on what's best for this character right now
local state = { prof = nil, view = "make", sells = true, pays = true, canMake = false, search = "", selected = nil,
    way = "cheap", howMany = nil, to = {} }
local page, makeBox, growBox, cart
local profChips = {}
local PICK_SHARE = 0.40 -- (Update 135) the right side: four tenths of the panel
local BATCH_MAX = 20
local NEW_ID = 200000 -- Forever's own items: ids from here up
-- (Update 76) crafting professions only: gathering levels by gathering (Make gold > Farm)
local GATHERING = { Herbalism = true, Skinning = true, Mining = true, Fishing = true }
local SECONDARY = { Cooking = true, ["First Aid"] = true }
-- (Update 134, Jay: "why do you have a poisons tab") Poisons is a rogue's class skill, not a profession
local NOT_CRAFT = { Poisons = true }

local function ProfName(key) return L[key] or key end
local function Money(v) return FT.Money(math.floor((v or 0) + 0.5), "short") end
local function Gold(v) return FT.Money(math.floor(((v or 0) + 5000) / 10000) * 10000, "short") end

-- your skill in a profession: this character's (skill, true); else your best other character's on this side
-- (skill, false, their name). (Update 134, Jay: "says I have 3 levels in blacksmithing when I don't" - an alt's
-- skill on the chip read as yours)
local function SkillOf(prof)
    local mine = FT.Me and FT.Me.MyProfs and FT.Me.MyProfs() or {}
    if mine[prof] then return mine[prof], true end
    local best
    for _, c in ipairs(FT.Level and FT.Level.Who and FT.Level.Who(prof) or {}) do
        if not c.me and (not best or c.skill > best.skill) then best = c end
    end
    if best then return best.skill, false, best.name end
    return nil, false
end
T.SkillOf = SkillOf

-- every crafting profession there are recipes for: the main ones A to Z, then Cooking and First Aid
local function Professions()
    local seen, out = {}, {}
    for _, r in ipairs(FT.Craft.AllRecipes() or {}) do
        local p = r.prof
        if p and p ~= "?" and not seen[p] and not GATHERING[p] and not NOT_CRAFT[p] then
            seen[p] = true
            out[#out + 1] = p
        end
    end
    table.sort(out, function(a, b)
        if (SECONDARY[a] or false) ~= (SECONDARY[b] or false) then return not SECONDARY[a] end
        return ProfName(a) < ProfName(b)
    end)
    return out
end

-- the profession Craft opens on: this character's best crafting one, else your others', else the first
local function DefaultProf(profs)
    local best
    for _, set in ipairs({ FT.Me and FT.Me.MyProfs and FT.Me.MyProfs() or {}, FT.Me and FT.Me.Profs and FT.Me.Profs() or {} }) do
        for p, n in pairs(set) do
            if not GATHERING[p] and not SECONDARY[p] and (not best or n > best[2]) then best = { p, n } end
        end
        if best then return best[1] end
    end
    return profs[1]
end

-- a recipe's name or what it makes holds the search (folded: case and accents don't count)
local function NameHas(r, search)
    local made = FT.Fold(FT.Name(r.output) or r.name or "")
    return made:find(search, 1, true) ~= nil or FT.Fold(r.name or ""):find(search, 1, true) ~= nil
end

local function Known(r) return next(r.knownBy or {}) ~= nil end
local function IsNew(r) return (r.output or 0) >= NEW_ID end

---------------------------------------------------------------------------
-- Make: the rows
---------------------------------------------------------------------------
-- Craft for profit's numbers (FT.Craft.ProfitCrafts, worked out in the background): by recipe
local function ProfitIndex()
    local m = {}
    for _, c in ipairs(FT.Craft.ProfitCrafts() or {}) do if c.recipe then m[c.recipe.key] = c end end
    return m
end

-- where a recipe you don't know is learned, in a few words: "Learn: Meilosh, Felwood", "Learn: a trainer", the
-- auction house's price when it's listed there; "not in Wolf's sources yet" when they don't say
local function LearnLine(r)
    local src = FT.Craft.RecipeSource(r)
    if not src then return L["Learn:"] .. " " .. L["not in Wolf's sources yet"] end
    -- (Update 187: "Where it comes from isn't known yet: no..." cut off on every row)
    if src.line and src.line:find("isn't known yet", 1, true) then src.line = nil end
    local where = src.trainer and L["a trainer"] or src.line
        or (src.vendor and string.format(L["%s, %s"], src.vendor.n or "?", src.vendor.z or "?")) or nil
    local ah = src.ah and (src.ah.listed or 0) > 0 and string.format(L["the recipe's on the auction house, %s"], Money(src.ah.price)) or nil
    if not (where or ah) then return L["Learn:"] .. " " .. L["not in Wolf's sources yet"], src end
    return L["Learn:"] .. " " .. (where or "") .. ((where and ah) and "  ·  " or "") .. (ah or ""), src
end
T.LearnLine = LearnLine

-- each recipe of the profession: { r, e, known, new, profit (a craft), perDay (sells a day), listed (on the auction
-- house now), learn (where, for one you don't know) }. (Update 134, Jay: "What is gold a day?" - gone: it guessed
-- how many you'd sell and ignored everyone else selling it. What's left are numbers the market says.)
-- (Update 186) the prices each profession's recipes were last worked out at: with new ones, the page's first look at
-- them goes a little a frame (Warm, below) - not all in the frame Craft opens in
local priced, stamp = {}, 0
FT.On("FT_PRICES_CHANGED", function() stamp = stamp + 1 end)
function T.CraftsADay(r, perDay)
    local qty = math.max(1, r.outputQty or 1)
    -- (gear sells a few a day: a third of them, up to one)
    local n = math.max(math.min(1, perDay / 3), perDay * (FT.Calls and FT.Calls.DAY or 0.05)) / qty
    local cd = FT.Craft.CooldownDays and FT.Craft.CooldownDays(r)
    if cd then n = math.min(n, 1 / math.max(1, cd)) end
    return n
end
function T.MakeRows()
    local prof = state.prof
    if prof then priced[prof] = stamp end
    local search = state.search ~= "" and FT.Fold(state.search) or nil
    local pc = ProfitIndex()
    local out, total = {}, 0
    local counts = { loss = 0, never = 0, hardly = 0 }
    for _, r in ipairs(FT.Craft.AllRecipes() or {}) do
        if r.prof == prof then
            total = total + 1
            local e = FT.Craft.Eval(r)
            local c = pc[r.key]
            local rate = FT.Sales.Rate(r.output) -- (Update 167: was e.stats.sales - every recipe's full stats)
            local perDay = c and c.perDay or (rate and (rate.sold or 0) >= 3 and rate.perDay) or nil
            local profit = c and c.profit or e.profit
            -- (Update 170, the heavy-player test: 155 ms opening Craft) the price and what's listed, as the stats
            -- read them (FT.Price) - without every recipe's 60 days of history behind them
            local price, _, _, listedN = FT.Price(r.output)
            local st = price and { price = price } or nil
            local x = { r = r, e = e, known = Known(r), new = IsNew(r), profit = profit, perDay = perDay,
                listed = listedN }
            -- (Update 135) where it stands on the auction house: sells (1+ a day), hardly sells (seen, under 1 a
            -- day), never seen (no sale, no listing: bind on pickup, or nobody sells it)
            local seen = (perDay and perDay > 0) or (x.listed and x.listed > 0) or (st and st.price) or (rate and (rate.sold or 0) > 0)
            x.where = (perDay and perDay >= 1) and "sells" or (seen and "hardly" or "never")
            local sellsOk = not state.sells or x.where == "sells"
            local paysOk = not state.pays or (profit and profit > 0)
            if x.where == "sells" and not (profit and profit > 0) then counts.loss = counts.loss + 1 end
            if x.where == "never" then counts.never = counts.never + 1 end
            if x.where == "hardly" then counts.hardly = counts.hardly + 1 end
            local keep = sellsOk and paysOk and (not search or NameHas(r, search))
            if keep and state.canMake then
                local card = { r = r, e = e, crafts = 1 }
                pcall(FT.Queue.Card, card)
                x.can = card.canMake or 0
                keep = x.known and x.can >= 1
            end
            if keep then
                -- (Update 186) where one you don't know is learned: read when its row is drawn (half of what opening
                -- Craft cost)
                out[#out + 1] = x
            end
        end
    end
    -- (Update 170, Jay's mock-up) by gold a day: a craft's profit times what sells a day (the market's two numbers,
    -- no guess at how many you'd sell); then by profit a craft for what has no sales yet
    -- (Update 187, the tab audit) what one player makes of it in a day: his share of the sales (5%, as every call counts it;
    -- of what hardly sells a third), one when it has a cooldown. The whole market's sales said "11,006g a day" on Arcanite Bars - a
    -- transmute, once a day - and put it on top of every alchemist's list
    for _, x in ipairs(out) do x.day = (x.profit and x.perDay and x.profit > 0) and x.profit * T.CraftsADay(x.r, x.perDay) or nil end
    table.sort(out, function(a, b)
        local da, db = a.day or -math.huge, b.day or -math.huge
        if da ~= db then return da > db end
        local pa, pb = a.profit or -math.huge, b.profit or -math.huge
        if pa ~= pb then return pa > pb end
        return (a.r.key or "") < (b.r.key or "")
    end)
    return out, total, counts
end

-- the batch Make offers for a recipe: about a third of what sells in a day (Jay's signed picture: 16 a day, 5), 1 to 20
local function BatchOf(x)
    local per = x and x.perDay
    if not per then return 5 end
    return math.max(1, math.min(BATCH_MAX, math.floor(per / 3 / math.max(x.r.outputQty or 1, 1) + 0.5)))
end
T.BatchOf = BatchOf

---------------------------------------------------------------------------
-- The top: the professions' chips and the Mass craft cart; under them Make | Grow, the view's filters and the search;
-- then one line on what the view shows
---------------------------------------------------------------------------
local function Row(p, y, h)
    local f = CreateFrame("Frame", nil, p)
    f:SetPoint("TOPLEFT", 8, y)
    f:SetPoint("TOPRIGHT", -8, y)
    f:SetHeight(h or 26)
    return f
end

-- a small tag (NEW): its word on a soft square of its colour
local function Tag(parent, word, color)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(40, 16)
    f.bg = UI.RoundTex(f, "BACKGROUND", color, 0.18)
    f.bg:SetAllPoints()
    f.text = UI.Text(f, 9, color, "CENTER")
    f.text:SetPoint("CENTER")
    function f:Set(w, c)
        self.text:SetText(w)
        UI.SetTextColor(self.text, c)
        UI.SetTexColor(self.bg, c, 0.18)
        self:SetWidth(math.ceil(self.text:GetStringWidth()) + 12)
    end
    f:Set(word, color)
    return f
end

local function UpdateCartButton()
    local b = T.cartBtn
    if not b then return end
    local n = 0
    for _ in pairs(FT.Queue.Plan and select(1, FT.Queue.Plan()) or {}) do n = n + 1 end
    b.count:SetText(tostring(n))
    b.badge:SetShown(n > 0)
    b.count:SetShown(n > 0)
    b:SetActive(cart and cart:IsShown() or false)
end
T.UpdateCartButton = UpdateCartButton

local function BuildTop(p)
    T.bar = Row(p, -8, 26)
    T.cartBtn = UI.Button(T.bar, L["Mass craft"], 120, 26, "default", function() T.ToggleCart() end)
    T.cartBtn:SetPoint("TOPRIGHT", 0, 0)
    T.cartBtn.label:ClearAllPoints()
    T.cartBtn.label:SetPoint("CENTER", -10, 0)
    T.cartBtn.badge = UI.RoundTex(T.cartBtn, "ARTWORK", "accent", 1)
    T.cartBtn.badge:SetSize(18, 18)
    T.cartBtn.badge:SetPoint("RIGHT", -8, 0)
    T.cartBtn.count = UI.Text(T.cartBtn, 10, "bg1", "CENTER")
    T.cartBtn.count:SetPoint("CENTER", T.cartBtn.badge.base or T.cartBtn.badge, "CENTER", 0, 0)
    T.cartBtn:SetTip(L["Mass craft"], L["What you're making a lot of, every profession's: what's missing, what it brings, and one shopping list. Add to it from Make."])

    T.bar2 = Row(p, -40, 24)
    -- (Update 135, Jay: "Grow should be Train") the view is still "grow" inside; its name is Train
    -- (Update 151) Home first: the tab opens on it (UI\TabGather.lua)
    -- (Update 152) Raid gear: the old Raid & PvP tab's Gear (pre-raid BiS, raid crafts, Onyxia's fire), its own page
    -- (Update 170, Jay's mock-up) Make and Train only: Home's best is Make's top card now, Raid gear opens from
    -- Invest > Raiders (the old bar: tools/archive/update-170/UI/TabCraft.lua)
    T.viewSeg = UI.Segmented(T.bar2, { { "make", L["Make"] }, { "grow", L["Train"] } }, function(v) T.SetView(v) end, 24)
    T.viewSeg:SetPoint("LEFT")
    T.viewSeg:SetValue(state.view)
    -- one dropdown in place of the filter chips: Make's Show, Train's Route
    T.showBtn = UI.Button(T.bar2, "", 10, 24, "default", function(self) T.ShowMenu(self) end)
    T.showBtn:SetPoint("LEFT", T.viewSeg, "RIGHT", 14, 0)
    T.search = UI.Input(T.bar2, 200, 24, L["Search"], function(t)
        state.search = t or ""
        FT.Debounce("craftSearch", 0.25, function() T.Refresh() end)
    end)
    T.search:SetPoint("RIGHT")
    -- (Update 136, Jay) Waylaid Crates left Train for the Reputation tab
end

-- (Update 170, Jay: "it knows what their professions are and the character they're looking at") the chips are this
-- character's professions ("Alchemy 280"), and the one you're looking at; the rest under "other professions" (a menu)
local function Mine(profs)
    local mine = FT.Me and FT.Me.MyProfs and FT.Me.MyProfs() or {}
    local out = {}
    for _, p in ipairs(profs) do if mine[p] then out[#out + 1] = p end end
    return out
end
T.Mine = function() return Mine(Professions()) end
local function FillChips()
    local all = Professions()
    local has = false
    for _, p in ipairs(all) do if p == state.prof then has = true end end
    if not has then state.prof = DefaultProf(all) end
    local profs = Mine(all)
    if #profs == 0 then profs = all end
    local inMine = false
    for _, p in ipairs(profs) do if p == state.prof then inMine = true end end
    if not inMine and state.prof then profs[#profs + 1] = state.prof end
    T.others = #profs < #all
    local shown = {}
    for i, prof in ipairs(profs) do
        local chip = profChips[i]
        if not chip then
            chip = UI.Chip(T.bar, "", function(self)
                state.prof, state.selected = self.key, nil
                T.Refresh()
            end)
            chip:SetHeight(26)
            profChips[i] = chip
        end
        chip.key = prof
        local skill, mine, who = SkillOf(prof)
        local tail = skill and (mine and tostring(skill) or ((who or "?") .. " " .. skill)) or nil
        chip:SetLabel(ProfName(prof) .. (tail and ("  " .. FT.C(mine and (prof == state.prof and "accent" or "muted") or "dim", tail)) or ""))
        chip:SetOn(prof == state.prof)
        if not skill and prof ~= state.prof then UI.SetTextColor(chip.label, "dim") end
        chip.has = skill ~= nil
        chip:Show()
        shown[#shown + 1] = chip
    end
    UI.HideFrom(profChips, #profs + 1)
    if not T.otherBtn then
        T.otherBtn = UI.Button(T.bar, L["other professions"] .. MENU_MARK, 10, 26, "ghost", function(self)
            local items = { { L["Other professions"], nil, "dim" } }
            local mine = {}
            for _, p in ipairs(Mine(Professions())) do mine[p] = true end
            for _, p in ipairs(Professions()) do
                if not mine[p] then
                    local skill, _, who = SkillOf(p)
                    items[#items + 1] = { ProfName(p) .. (skill and FT.C("dim", "  " .. (who or "") .. " " .. skill) or ""), function()
                        state.prof, state.selected = p, nil
                        T.Refresh()
                    end }
                end
            end
            FT.ShowMenu(self, items)
        end)
        T.otherBtn:FitText(26)
    end
    T.otherBtn:SetShown(T.others)
    if T.others then shown[#shown + 1] = T.otherBtn end
    UI.RowLayout(T.bar, shown, 0, 0, 5)
end
function T.ProfChips() return profChips end
function T.SetProf(key) state.prof = key; state.selected = nil end

-- (Update 170, Jay's mock-up) the view's one dropdown: Make's Show (what the list holds), Train's Route (which way to
-- 300: the cheapest today unless you pick another). The chips it replaced: tools/archive/update-170/UI/TabCraft.lua
local SHOWS = {
    { "best", "Sells and makes a profit", { sells = true, pays = true, canMake = false } },
    { "pays", "Makes a profit", { sells = false, pays = true, canMake = false } },
    { "can", "I can make it now", { sells = false, pays = false, canMake = true } },
    { "all", "Everything", { sells = false, pays = false, canMake = false } },
}
local ROUTES = { { "cheap", "Cheapest today" }, { "guide", "The guide's route" }, { "trainer", "Trainer recipes only" }, { "back", "Least gold out" } }
local function ShowKey()
    for _, d in ipairs(SHOWS) do
        local f = d[3]
        if f.sells == state.sells and f.pays == state.pays and f.canMake == state.canMake then return d[1], d[2] end
    end
    return "best", SHOWS[1][2]
end
function T.ShowMenu(anchor)
    local items = {}
    if state.view == "grow" then
        items[1] = { L["Route"], nil, "dim" }
        for _, d in ipairs(ROUTES) do
            items[#items + 1] = { (state.way == d[1] and (UI.TICK .. " ") or "") .. L[d[2]], function() state.way = d[1]; T.Refresh() end }
        end
        -- (Update 187; Jay, 89.7: "pick what level you want to go") where to stop: each rank's end, and the next two tens
        local prof, skill = state.prof, T.routePlan and T.routePlan.skill or 1
        items[#items + 1] = { L["Stop at"], nil, "dim" }
        local seen = {}
        local first = (math.floor(skill / 10) + 1) * 10
        local stops = { first, first + 10, 75, 150, 225, 300 }
        table.sort(stops)
        for _, to in ipairs(stops) do
            if to > skill and to <= 300 and not seen[to] then
                seen[to] = true
                items[#items + 1] = { ((state.to[prof] or 300) == to and (UI.TICK .. " ") or "") .. to, function() state.to[prof] = to < 300 and to or nil; T.Refresh() end }
            end
        end
    else
        items[1] = { L["Show"], nil, "dim" }
        local cur = ShowKey()
        for _, d in ipairs(SHOWS) do
            items[#items + 1] = { (cur == d[1] and (UI.TICK .. " ") or "") .. L[d[2]], function()
                for k, v in pairs(d[3]) do state[k] = v end
                T.Refresh()
            end }
        end
    end
    FT.ShowMenu(anchor, items)
end
function T.SetShow(key)
    for _, d in ipairs(SHOWS) do if d[1] == key then for k, v in pairs(d[3]) do state[k] = v end end end
end
local function FillFilters()
    local label
    if state.view == "grow" then
        for _, d in ipairs(ROUTES) do if d[1] == state.way then label = L["Route:"] .. " " .. L[d[2]]:lower() end end
        label = label or (L["Route:"] .. " " .. L["Cheapest today"]:lower())
        if state.to[state.prof or ""] then label = label .. " " .. string.format(L["to %d"], state.to[state.prof]) end
    else
        local _, name = ShowKey()
        label = L["Show:"] .. " " .. L[name]:lower()
    end
    T.showBtn:SetLabel(label .. MENU_MARK)
    T.showBtn:FitText(24)
    local placeholder = string.format(L["Search %s..."], ProfName(state.prof or ""):lower())
    T.search.ph:SetText(placeholder)
    -- (Update 135, the Train picture) Train has no search (Update 136: its Waylaid Crates went to the Reputation tab)
    T.search:SetShown(state.view ~= "grow")
end

---------------------------------------------------------------------------
-- Make: every recipe of the profession, by gold a day; the one picked on the right
---------------------------------------------------------------------------
local function NameCell(row)
    local c = CreateFrame("Frame", nil, row)
    c:SetHeight(30)
    c.icon = UI.Icon(c, 24)
    c.icon:SetPoint("LEFT", 0, 0)
    c.text = UI.Text(c, 13, "text")
    c.text:SetPoint("LEFT", c.icon, "RIGHT", 10, 0)
    c.text:SetPoint("RIGHT", -48, 0)
    -- (Update 134) a recipe you don't know: where it's learned, under its name
    c.learn = UI.Text(c, 10, "dim")
    c.learn:SetPoint("TOPLEFT", c.icon, "TOPRIGHT", 10, -15)
    c.learn:SetPoint("RIGHT", 0, 0)
    c.tag = Tag(c, L["NEW"], "blue")
    return c
end

local function Count(n)
    if not n then return FT.C("dim", "—") end
    return n >= 10 and FT.Num(math.floor(n + 0.5)) or string.format(n == math.floor(n) and "%d" or "%.1f", n)
end

local function ProfitText(p)
    if not p then return FT.C("dim", "—") end
    return p >= 0 and FT.C("up", "+" .. Money(p)) or FT.C("down", "-" .. Money(-p))
end

local function DrawMake(row, x)
    local c = row.cells
    c.name.icon:SetItem(x.r.output)
    local name = FT.ItemText(x.r.output, 34)
    if not x.known then name = FT.C("dim", FT.Name(x.r.output) or x.r.name or "?") end
    -- one line for a recipe you know; two (the name up, where it's learned under) for one you don't
    if not x.known and x.learn == nil then x.learn = LearnLine(x.r) or false end
    local learn = not x.known and x.learn or nil
    c.name.text:ClearAllPoints()
    c.name.text:SetPoint(learn and "TOPLEFT" or "LEFT", c.name.icon, learn and "TOPRIGHT" or "RIGHT", 10, learn and 1 or 0)
    c.name.text:SetPoint("RIGHT", -48, 0)
    UI.FitBits(c.name.text, name .. ((x.r.outputQty or 1) > 1 and FT.C("dim", (" x%g"):format(x.r.outputQty)) or ""))
    c.name.learn:SetShown(learn ~= nil)
    if learn then UI.FitBits(c.name.learn, learn) end
    c.name.tag:SetShown(x.new)
    if x.new then
        local w = math.min(c.name.text:GetStringWidth(), math.max(c.name.text:GetWidth(), 1))
        c.name.tag:ClearAllPoints()
        c.name.tag:SetPoint("LEFT", c.name.text, "LEFT", w + 8, 0)
    end
    c.profit:SetText(ProfitText(x.profit))
    c.sells:SetText(Count(x.perDay))
    -- (Update 170) how many you can make now from your bags (a recipe you know), worked out for the rows on screen
    if x.can == nil and x.known then
        local card = { r = x.r, e = x.e, crafts = 1 }
        if pcall(FT.Queue.Card, card) then x.can = card.canMake or 0 else x.can = 0 end
    end
    c.can:SetText(not x.known and FT.C("dim", "—") or ((x.can or 0) >= 1 and FT.C("up", UI.TICK .. " " .. FT.Num(x.can)) or FT.C("dim", L["buy mats"])))
    c.day:SetText(x.day and FT.Money(math.floor(x.day + 0.5), "gold") or FT.C("dim", "—"))
end

-- (Update 135, Jay's signed Make picture) the right side: the best for you (nothing picked), or the picked recipe's
-- card - what it sells for after the cut, its materials at their listings, a craft's profit; what one takes; how many
-- (against what sells a day); Make N, + Mass craft, Shop.
local function BestRows(rows)
    local out = {}
    for _, x in ipairs(rows) do
        if x.known and x.profit and x.profit > 0 and x.perDay and x.perDay >= 1 then out[#out + 1] = x end
    end
    -- profit x what sells (a craft that pays a lot but never sells isn't the best for you)
    table.sort(out, function(a, b)
        local va, vb = a.profit * math.min(a.perDay, 20), b.profit * math.min(b.perDay, 20)
        if va ~= vb then return va > vb end
        return a.r.key < b.r.key
    end)
    return out
end
T.BestRows = BestRows

-- n against what sells a day, in words: "16 sell a day: 5 is about a third of a day's sales"
local function ShareWords(n, perDay)
    if not perDay or perDay <= 0 then return L["no sales seen yet"] end
    local f = n / perDay
    local word = (f <= 0.15 and L["a small share"]) or (f <= 0.29 and L["about a quarter"]) or (f <= 0.4 and L["about a third"])
        or (f <= 0.65 and L["about half"]) or (f <= 1.2 and L["about all"]) or string.format(L["%s days'"], string.format("%.1f", f))
    return string.format(L["%s sell a day: %d is %s of a day's sales"], Count(perDay), n, word)
end

local function TakeLine(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(32)
    f.n = UI.Text(f, 12, "muted", "RIGHT")
    f.n:SetPoint("LEFT", 0, 0)
    f.n:SetWidth(26)
    f.need = UI.Text(f, 12, "orange", "RIGHT")
    f.need:SetPoint("RIGHT", 0, 0)
    f.need:SetWidth(70)
    f.each = UI.Text(f, 12, "muted", "RIGHT")
    f.each:SetPoint("RIGHT", f.need, "LEFT", -8, 0)
    f.each:SetWidth(110)
    f.name = UI.Text(f, 13, "text")
    f.name:SetPoint("LEFT", f.n, "RIGHT", 10, 0)
    f.name:SetPoint("RIGHT", f.each, "LEFT", -8, 0)
    if f.name.SetWordWrap then f.name:SetWordWrap(false) end
    f.line = UI.HLine(f, "line", 0.5)
    f.line:SetPoint("BOTTOMLEFT", 0, 0)
    f.line:SetPoint("BOTTOMRIGHT", 0, 0)
    -- (Update 159) a material priced as made says how; any other shows the item
    f:EnableMouse(true)
    UI.Hover(f, function(self)
        if self.tip then UI.TipText(self, self.tip[1], self.tip[2]) elseif self.id then UI.TipItem(self, self.id) end
    end)
    return f
end
T.TakeLine = TakeLine

-- (Update 159, Jay: "Why is it showing Mooncloth at 79 silver each") how a material's price was got, after its
-- price: "each" at the auction house, "made" when it's cheaper made (with what it's made from on hover), "vendor"
local function HowWord(m)
    if m.source == "craft" then return L["made"] end
    if m.source == "vendor" or m.source == "vendor~" then return L["vendor"] end
    return L["each"]
end
local function MadeTip(m)
    local r = m.source == "craft" and m.via
    if not r then return nil end
    local e = FT.Craft.Eval(r)
    local from = {}
    for _, p in ipairs(e and e.parts or {}) do from[#from + 1] = FT.Num(p.qty or 1) .. " " .. (FT.Name(p.itemID) or "?") end
    local ah = FT.Price(m.id)
    local q = math.max(r.outputQty or 1, 1)
    return { L["Cheaper made than bought"], string.format(L["Made from %s%s, by %s. On the auction house: %s each. Shop buys what it's made from."],
        table.concat(from, ", "), q > 1 and string.format(L[" (makes %s)"], FT.Num(q)) or "", FT.Craft.KnownByText(r),
        ah and FT.Money(ah, "short") or L["none listed"]) }
end
T.HowWord = HowWord

local function BuildPick(box)
    local d = CreateFrame("Frame", nil, box)
    T.pick = d
    d.rule = UI.Tex(box, "ARTWORK", "line", 1)
    d.rule:SetWidth(1)
    d.title = UI.Text(d, 11, "accent")
    d.title:SetPoint("TOPLEFT", 0, 0)
    d.title:SetText(L["PICKED"])
    d.note = UI.Text(d, 11, "dim", "RIGHT")
    d.note:SetPoint("TOPRIGHT", 0, 0)
    d.back = UI.Button(d, L["‹ back to the best"], 120, 18, "ghost", function() state.selected = nil; T.makeList:Refresh(); T.ShowPick() end)
    d.back:SetPoint("TOPRIGHT", 0, 3)
    -- the best for you: cards
    d.best = {}
    for i = 1, 5 do
        local c = CreateFrame("Button", nil, d)
        c:SetHeight(72)
        UI.Fill(c, "bg0", 0.5)
        UI.Border(c, "accent", 0.45)
        c.icon = UI.Icon(c, 28)
        c.icon:SetPoint("TOPLEFT", 10, -10)
        c.profit = UI.Text(c, 14, "up", "RIGHT")
        c.profit:SetPoint("TOPRIGHT", -10, -15)
        c.name = UI.Text(c, 14, "text")
        c.name:SetPoint("LEFT", c.icon, "RIGHT", 10, 0)
        c.name:SetPoint("RIGHT", c.profit, "LEFT", -8, 0)
        if c.name.SetWordWrap then c.name:SetWordWrap(false) end
        c.line = UI.Text(c, 11, "dim")
        c.line:SetPoint("BOTTOMLEFT", 10, 12)
        c.add = UI.Button(c, L["+ Mass craft"], 92, 22, "default", function(self)
            local x = self.x
            if not x then return end
            FT.Queue.Add(x.r.key, BatchOf(x))
            UpdateCartButton()
        end)
        c.add:SetPoint("BOTTOMRIGHT", -10, 9)
        c.line:SetPoint("RIGHT", c.add, "LEFT", -6, 0)
        c:SetScript("OnClick", function(self) if self.x then T.Select(self.x.r.key) end end)
        d.best[i] = c
    end
    d.bestFoot = UI.Text(d, 11, "dim")
    d.bestFoot:SetPoint("BOTTOMLEFT", 0, 0)
    d.bestFoot:SetText(L["Click any recipe for what it takes and to make it."])
    d.bestEmpty = UI.Text(d, 12, "dim")
    d.bestEmpty:SetPoint("TOPLEFT", 0, -26)
    d.bestEmpty:SetPoint("RIGHT", 0, 0)
    if d.bestEmpty.SetWordWrap then d.bestEmpty:SetWordWrap(true) end
    -- the card
    local card = CreateFrame("Frame", nil, d)
    d.card = card
    card:SetPoint("TOPLEFT", 0, -22)
    card:SetPoint("BOTTOMRIGHT", 0, 0)
    d.icon = UI.Icon(card, 38)
    d.icon:SetPoint("TOPLEFT", 0, -2)
    d.icon:EnableMouse(true)
    d.icon:SetScript("OnMouseUp", function(self, button)
        if d.x and FT.Link then FT.Link.ItemClick(d.x.r.output, button, self) elseif d.x then FT.PeekItem(d.x.r.output) end
    end)
    UI.Hover(d.icon, function(self) if d.x then UI.TipItem(self, d.x.r.output) end end)
    d.name = UI.Text(card, 17, "text")
    d.name:SetPoint("TOPLEFT", d.icon, "TOPRIGHT", 10, -1)
    d.name:SetPoint("RIGHT", 0, 0)
    d.sub = UI.Text(card, 11, "dim")
    d.sub:SetPoint("TOPLEFT", d.name, "BOTTOMLEFT", 0, -3)
    d.sub:SetPoint("RIGHT", 0, 0)
    d.cols = {}
    for i, h in ipairs({ { "SELLS FOR", "after the cut" }, { "MATERIALS", "at their listings" }, { "A CRAFT", "" } }) do
        local col = {}
        col.h = UI.Text(card, 10, "accent")
        col.h:SetText(L[h[1]])
        col.v = UI.Text(card, 16, "text")
        col.v:SetPoint("TOPLEFT", col.h, "BOTTOMLEFT", 0, -2)
        col.s = UI.Text(card, 10, "dim")
        col.s:SetPoint("TOPLEFT", col.v, "BOTTOMLEFT", 0, -2)
        col.s:SetText(h[2] ~= "" and L[h[2]] or "")
        d.cols[i] = col
    end
    -- (Update 160, learned from AuctionMaster) the verdict in a line: profit against what the materials cost, and why
    -- not (loses, small, hard to sell, crowded)
    d.why = UI.Text(card, 11, "text")
    d.why:SetPoint("RIGHT", card, "RIGHT", 0, 0)
    d.takes = UI.Text(card, 10, "dim")
    d.lines = {}
    for i = 1, 8 do d.lines[i] = TakeLine(card) end
    d.more = UI.Text(card, 11, "dim")
    -- how many
    d.howLabel = UI.Text(card, 12, "muted")
    d.howLabel:SetText(L["How many"])
    d.minus = UI.Button(card, "-", 30, 26, "default", function() state.howMany = math.max(1, (d.n or 1) - 1); T.ShowPick() end)
    d.howN = UI.Text(card, 15, "text", "CENTER")
    d.howN:SetWidth(40)
    d.plus = UI.Button(card, "+", 30, 26, "default", function() state.howMany = math.min(BATCH_MAX * 5, (d.n or 1) + 1); T.ShowPick() end)
    d.howWhy = UI.Text(card, 11, "dim")
    if d.howWhy.SetWordWrap then d.howWhy:SetWordWrap(false) end
    -- Make: the game's own button laid over it under the mouse (FT.MakeOver) opens the profession and starts the
    -- crafts; this one's click is the fallback (in a fight, or where it couldn't be laid over)
    d.make = UI.Button(card, L["Make"], 10, 30, "primary", function()
        if not d.x then return end
        if not (FT.MakeInGame and FT.MakeInGame(d.x.r, d.n or 1) ~= "closed") then FT.OpenRecipeInGame(d.x.r) end
    end)
    d.make:HookScript("OnEnter", function(self) if d.x and FT.MakeOver then FT.MakeOver(self, d.x.r, d.n or 1) end end)
    d.add = UI.Button(card, L["+ Mass craft"], 10, 30, "default", function()
        local x = d.x
        if not x then return end
        if x.known then
            FT.Queue.Add(x.r.key, d.n or BatchOf(x))
            UpdateCartButton()
        else
            -- the recipe itself: its item (where it drops or who sells it, its price)
            if d.hold then return end -- (the game's button laid over it learns it)
            local src = FT.Craft.RecipeSource(x.r)
            local id = src and ((src.ah and src.ah.id) or (src.items and src.items[1]))
            if id then FT.PeekItem(id) end
        end
    end)
    -- (Update 104's Learn it, kept) the recipe in your bags: the game's button laid over Learn it uses it
    d.add:HookScript("OnEnter", function(self) if d.hold and FT.UseOver then FT.UseOver(self, d.hold) end end)
    d.shop = UI.Button(card, L["Shop ›"], 70, 30, "default", function(self)
        if not d.x then return end
        -- (Update 159) what's cheaper made goes on as what it's made from; vendor goods stay off
        local items = FT.Queue.ShopItems(FT.Queue.MatsFor({ r = d.x.r, e = d.x.e, crafts = d.n or 1 }), math.min(1.05, FT.Calls and FT.Calls.MatsOver(d.x.r, d.x.e) or 1.05))
        FT.Shop.Click(self, FT.Name(d.x.r.output) or d.x.r.name or L["Wolf"], items)
    end)
    d.howLabel:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 0, 48)
    d.minus:SetPoint("LEFT", d.howLabel, "RIGHT", 10, 0)
    d.howN:SetPoint("LEFT", d.minus, "RIGHT", 2, 0)
    d.plus:SetPoint("LEFT", d.howN, "RIGHT", 2, 0)
    d.howWhy:SetPoint("LEFT", d.plus, "RIGHT", 10, 0)
    d.howWhy:SetPoint("RIGHT", card, "RIGHT", 0, 0)
    d.empty = d.bestEmpty -- (the tests' name for what shows when nothing's picked)
end

local function ShowBest(d)
    local best = BestRows(T.makeList and T.makeList.items or {})
    d.title:SetText(L["BEST FOR YOU NOW"])
    d.note:SetText(L["recipes you know: profit × what sells"])
    local room = math.max(1, math.floor(((d:GetHeight() or 400) - 50) / 80))
    local y = -22
    for i, c in ipairs(d.best) do
        local x = i <= room and best[i]
        c.x = x or nil
        c.add.x = x or nil
        c:SetShown(x and true or false)
        if x then
            c:ClearAllPoints()
            c:SetPoint("TOPLEFT", d, "TOPLEFT", 0, y)
            c:SetPoint("RIGHT", d, "RIGHT", 0, 0)
            c.icon:SetItem(x.r.output)
            c.name:SetText(FT.ItemText(x.r.output, 30))
            c.profit:SetText(ProfitText(x.profit))
            c.line:SetText(L["a craft, after the cut"] .. "  ·  " .. string.format(L["%s sell a day"], Count(x.perDay)))
            y = y - 80
        end
    end
    d.bestEmpty:SetShown(#best == 0)
    d.bestEmpty:SetText(L["No recipe you know sells and makes a profit today."])
    d.bestFoot:Show()
end

-- (Update 160) a recipe's verdict in one line (nil: no evaluation): "Profit is 180% of what the materials cost. 72%
-- of listings sell." / "...but hard to sell: only 18% of listings sell" / "Loses 4g a craft: the materials cost more
-- than it sells for." Profit against the materials, not the sale: what the gold you put in brings back.
function T.WhyText(e)
    if not e then return nil end
    local signal = e.signal
    if signal == "NODATA" then return FT.C("dim", e.reason) end
    if signal == "AVOID" then
        return FT.C("down", string.format(L["Loses %s a craft: the materials cost more than it sells for."], FT.Money(math.floor(-(e.profit or 0)), "short")))
    end
    local pct = e.roi and math.floor(e.roi * 100 + 0.5)
    local head = pct and string.format(signal == "WATCH" and L["Profit is only %d%% of what the materials cost"]
        or L["Profit is %d%% of what the materials cost"], pct)
    if not head then return nil end
    if signal == "RISKY" and e.risks and e.risks[1] then
        local risk = e.risks[1]:gsub("^%u", string.lower)
        return FT.C("up", head) .. FT.C("orange", ", " .. L["but"] .. " " .. risk)
    end
    local g = FT.Sales.Grade and FT.Sales.Grade(e.stats and e.stats.sales, e.stats and e.stats.listed)
    local share = g and FT.Sales.ShareText(g)
    return FT.C(signal == "WATCH" and "accent" or "up", head .. ".") .. (share and ("  " .. share .. ".") or "")
end

function T.ShowPick()
    local d = T.pick
    if not d then return end
    local x
    for _, it in ipairs(T.makeList and T.makeList.items or {}) do if it.r.key == state.selected then x = it end end
    if not x and state.selected then
        -- (a recipe opened from elsewhere that the filters leave out: still its card)
        for _, it in ipairs((T.MakeRowsAll and T.MakeRowsAll()) or {}) do if it.r.key == state.selected then x = it end end
    end
    -- (Update 170, Jay's mock-up) nothing picked: the card shows the best for you if it's this profession's, else the
    -- list's top row (the old "best for you" list here doubled Make's top card)
    if not x and not state.selected then
        local hero = T.hero and T.hero.big and T.hero.big.x
        local items = T.makeList and T.makeList.items or {}
        if hero and hero.r.prof == state.prof then
            for _, it in ipairs(items) do if it.r.key == hero.r.key then x = it end end
        end
        x = x or items[1]
    end
    if d.x ~= x then state.howMany = nil end
    d.x = x
    d.card:SetShown(x ~= nil)
    d.back:Hide()
    d.note:SetShown(x == nil)
    for _, c in ipairs(d.best) do if x then c:Hide() end end
    if not x then
        d.bestFoot:Show()
        return ShowBest(d)
    end
    d.bestFoot:Hide()
    d.bestEmpty:Hide()
    d.title:SetText(L["PICKED"])
    local r, e = x.r, x.e
    d.icon:SetItem(r.output)
    UI.FitBits(d.name, FT.ItemText(r.output, 30))
    local mine = r.knownBy and r.knownBy[UnitName("player")] == true
    local at = x.known and FT.CraftNeedsText and FT.CraftNeedsText(r.name, r.prof) or nil
    if not x.known and x.learn == nil then x.learn = LearnLine(r) or false end
    UI.FitBits(d.sub, x.known and (ProfName(r.prof) .. FT.C("dim", "  ·  ") .. (mine and L["you know it"] or FT.Craft.KnownByText(r)) .. (at and FT.C("dim", "  ·  " .. at) or ""))
        or FT.C("orange", x.learn or L["Where it's learned: not in Wolf's sources yet"]))
    -- the three numbers
    local w = d:GetWidth() or 400
    for i, col in ipairs(d.cols) do
        col.h:ClearAllPoints()
        col.h:SetPoint("TOPLEFT", d.card, "TOPLEFT", (i - 1) * math.floor(w / 3), -48)
    end
    -- (what it brings after the auction house's cut, for all a craft makes - the profit's own revenue)
    d.cols[1].v:SetText(e and e.revenue and Money(e.revenue) or FT.C("dim", "—"))
    d.cols[2].v:SetText(e and e.cost and Money(e.cost) or FT.C("dim", "—"))
    d.cols[3].v:SetText(ProfitText(x.profit))
    d.cols[3].s:SetText(x.perDay and string.format(L["%s sell a day"], Count(x.perDay)) or L["no sales seen yet"])
    local why = T.WhyText(e)
    d.why:SetShown(why ~= nil)
    d.why:ClearAllPoints()
    d.why:SetPoint("TOPLEFT", d.card, "TOPLEFT", 0, -112)
    d.why:SetPoint("RIGHT", d.card, "RIGHT", 0, 0)
    UI.FitBits(d.why, why or "")
    local down = why and 20 or 0
    -- what one takes
    local mats = FT.Queue.MatsFor({ r = r, e = e, crafts = 1 }) or {}
    local holdNone = true
    for _, m in ipairs(mats) do if (m.buy or 0) < (m.need or 0) then holdNone = false end end
    d.takes:ClearAllPoints()
    d.takes:SetPoint("TOPLEFT", d.card, "TOPLEFT", 0, -114 - down)
    d.takes:SetText(L["WHAT ONE TAKES"] .. "  ·  " .. (holdNone and L["YOU HOLD NONE"] or L["YOU HOLD SOME"]))
    local room = math.max(1, math.floor(((d.card:GetHeight() or 400) - 130 - down - 110) / 32))
    room = math.min(room, #d.lines)
    local more = #mats > room and (#mats - room + 1) or 0
    local y = -130 - down
    for i, l in ipairs(d.lines) do
        local m = i <= room and mats[i] or nil
        if more > 0 and i == room then m = nil end
        l:SetShown(m ~= nil)
        if m then
            l:ClearAllPoints()
            l:SetPoint("TOPLEFT", d.card, "TOPLEFT", 0, y)
            l:SetPoint("RIGHT", d.card, "RIGHT", 0, 0)
            l.n:SetText(FT.Num(m.need))
            l.name:SetText(FT.ItemText(m.id, 26))
            l.each:SetText(m.unit and (Money(m.unit) .. FT.C("dim", " " .. HowWord(m))) or "")
            l.id, l.tip = m.id, MadeTip(m)
            l.need:SetText((m.buy or 0) > 0 and FT.C("orange", string.format(L["need %s"], FT.Num(m.buy))) or FT.C("up", L["have it"]))
            y = y - 32
        end
    end
    d.more:SetShown(more > 0)
    if more > 0 then
        d.more:ClearAllPoints()
        d.more:SetPoint("TOPLEFT", d.card, "TOPLEFT", 0, y - 6)
        d.more:SetText(string.format(L["+ %d more materials"], more))
    end
    -- how many
    local n = state.howMany or BatchOf(x)
    d.n = n
    d.howN:SetText(tostring(n))
    d.howWhy:SetText(ShareWords(n, x.perDay))
    for _, b in ipairs({ d.howLabel, d.minus, d.howN, d.plus, d.howWhy }) do b:SetShown(x.known) end
    -- a recipe you don't know whose item is in your bags: Learn it
    d.hold = nil
    if not x.known then
        local src = FT.Craft.RecipeSource(r)
        for _, id in ipairs(src and src.items or {}) do if not d.hold and (FT.ItemCount(id) or 0) > 0 then d.hold = id end end
    end
    d.add:SetLabel(x.known and L["+ Mass craft"] or (d.hold and L["Learn it"] or L["The recipe ›"]))
    -- a trainer's recipe has no item to show
    local src = not x.known and FT.Craft.RecipeSource(r) or nil
    d.add:SetShown(x.known or d.hold ~= nil or (src and src.items and src.items[1]) ~= nil)
    d.make:SetLabel(string.format(L["Make %d"], n))
    d.make:SetShown(x.known and mine and (FT.Me and FT.Me.MyProfs and FT.Me.MyProfs() or {})[r.prof] ~= nil)
    d.shop:SetShown(x.known)
    -- the buttons fill the row, whichever show: Make widest, then + Mass craft (or the recipe), then Shop
    local shown = {}
    for _, b in ipairs({ d.make, d.add, d.shop }) do if b:IsShown() then shown[#shown + 1] = b end end
    local fixed = { [d.add] = 160, [d.shop] = 70 }
    local right
    for i = #shown, 1, -1 do
        local b = shown[i]
        b:ClearAllPoints()
        if i == 1 then
            b:SetPoint("BOTTOMLEFT", d.card, "BOTTOMLEFT", 0, 0)
            if right then b:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", -8, 0) else b:SetPoint("BOTTOMRIGHT", d.card, "BOTTOMRIGHT", 0, 0) end
        else
            if right then b:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", -8, 0) else b:SetPoint("BOTTOMRIGHT", d.card, "BOTTOMRIGHT", 0, 0) end
            b:SetWidth(fixed[b] or 120)
        end
        right = b
    end
    d.howLabel:ClearAllPoints()
    d.howLabel:SetPoint("BOTTOMLEFT", d.card, "BOTTOMLEFT", 0, 48)
end

-- (Update 170, Jay: "if they go to craft, boom ... what can they instantly craft right now that's like good for
-- them") BEST FOR YOU RIGHT NOW: across this character's professions, the craft that pays most of what you can make
-- from your bags (else what pays most and sells), with Make N; two more picks beside it. Click one: it's picked below.
local HERO_H = 92
local function BuildHero(p)
    local h = CreateFrame("Frame", nil, p)
    h:SetPoint("TOPLEFT", 8, -74)
    h:SetPoint("TOPRIGHT", -8, -74)
    h:SetHeight(HERO_H)
    T.hero = h
    local big = CreateFrame("Button", nil, h)
    big.bg = UI.RoundTex(big, "BACKGROUND", "bg2", 1)
    big.bg:SetAllPoints()
    UI.Border(big, "accent", 0.9)
    big.icon = UI.Icon(big, 44)
    big.icon:SetPoint("LEFT", 16, 0)
    big.label = UI.Text(big, 10, "accent")
    big.label:SetPoint("TOPLEFT", big.icon, "TOPRIGHT", 14, 2)
    big.name = UI.Text(big, 18, "text")
    big.name:SetPoint("TOPLEFT", big.label, "BOTTOMLEFT", 0, -4)
    big.line = UI.Text(big, 11, "muted")
    big.line:SetPoint("TOPLEFT", big.name, "BOTTOMLEFT", 0, -5)
    big.gold = UI.Text(big, 18, "up", "RIGHT")
    big.gold:SetPoint("TOPRIGHT", -16, -14)
    big.make = UI.Button(big, L["Make"], 10, 26, "primary", function()
        local x = big.x
        if not x then return end
        if not (FT.MakeInGame and FT.MakeInGame(x.r, big.n or 1) ~= "closed") then FT.OpenRecipeInGame(x.r) end
    end)
    big.make:SetPoint("BOTTOMRIGHT", -16, 12)
    big.make:HookScript("OnEnter", function(self) if big.x and FT.MakeOver then FT.MakeOver(self, big.x.r, big.n or 1) end end)
    for _, t in ipairs({ big.name, big.line }) do
        t:SetPoint("RIGHT", big, "RIGHT", -150, 0)
        if t.SetWordWrap then t:SetWordWrap(false) end
    end
    big:SetScript("OnClick", function(self) if self.x then T.Open(self.x.r.key) end end)
    h.big = big
    h.small = {}
    for i = 1, 2 do
        local c = CreateFrame("Button", nil, h)
        c.bg = UI.RoundTex(c, "BACKGROUND", "bg1", 1)
        c.bg:SetAllPoints()
        UI.Border(c, "line", 0.9)
        c.hl = UI.RoundTex(c, "HIGHLIGHT", "accent", 0.06)
        c.hl:SetAllPoints()
        c.name = UI.Text(c, 12, "text")
        c.name:SetPoint("TOPLEFT", 12, -7)
        c.line = UI.Text(c, 10, "dim")
        c.line:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -3)
        c.gold = UI.Text(c, 12, "up", "RIGHT")
        c.gold:SetPoint("RIGHT", -12, 0)
        for _, t in ipairs({ c.name, c.line }) do
            t:SetPoint("RIGHT", c, "RIGHT", -64, 0)
            if t.SetWordWrap then t:SetWordWrap(false) end
        end
        c:SetScript("OnClick", function(self) if self.x then T.Open(self.x.r.key) end end)
        h.small[i] = c
    end
    h.empty = UI.Text(h, 12, "dim")
    h.empty:SetPoint("LEFT", 16, 0)
    UI.OnSize(h, function(self, w)
        local sw = math.floor(math.min(320, w * 0.27))
        big:ClearAllPoints()
        big:SetPoint("TOPLEFT", 0, 0)
        big:SetPoint("BOTTOMRIGHT", -(sw + 10), 0)
        local each = (HERO_H - 8) / 2
        for i, c in ipairs(h.small) do
            c:ClearAllPoints()
            c:SetPoint("TOPRIGHT", 0, -(i - 1) * (each + 8))
            c:SetSize(sw, each)
        end
    end)
end

-- the picks, across this character's professions (worked out at most every half minute, and on a bag change).
-- (Update 186, a player's "TabCraft.lua:442: script ran too long") Every recipe of every profession you have was worked
-- out in the frame Craft opened in, once more after the list's own. Now only the recipes you know, a little a frame: the
-- picks from before stay up until the new ones are in.
local bestAt, bestFor, bestJob
local function BestList()
    local mine, out = {}, {}
    for _, p in ipairs(Mine(Professions())) do mine[p] = true end
    for _, r in ipairs(FT.Craft.AllRecipes() or {}) do if mine[r.prof] and Known(r) then out[#out + 1] = r end end
    return out
end
-- a recipe you know that sells one a day or more and makes a profit: its row, else nil
local function BestRow(r, pc)
    local c = pc[r.key]
    local rate = not (c and c.perDay) and FT.Sales.Rate(r.output) or nil
    local perDay = c and c.perDay or (rate and (rate.sold or 0) >= 3 and rate.perDay) or nil
    if not perDay or perDay < 1 then return nil end
    local e = FT.Craft.Eval(r)
    local profit = c and c.profit or e.profit
    if not profit or profit <= 0 then return nil end
    return { r = r, e = e, known = true, profit = profit, perDay = perDay }
end
local function BestDone(rows)
    local by, all = {}, {}
    for _, x in ipairs(rows) do
        by[x.r.prof] = by[x.r.prof] or {}
        table.insert(by[x.r.prof], x)
    end
    for _, list in pairs(by) do
        for i, x in ipairs(BestRows(list)) do
            if i > 6 then break end
            local card = { r = x.r, e = x.e, crafts = 1 }
            if pcall(FT.Queue.Card, card) then x.can = card.canMake or 0 end
            local sellable = math.min(x.perDay or 0, 20)
            -- what you can make now counts first: the gold it brings now; else a day of what sells, at half weight
            x.score = (x.can or 0) >= 1 and x.profit * math.min(x.can, math.max(1, sellable)) or x.profit * sellable * 0.5
            all[#all + 1] = x
        end
    end
    table.sort(all, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return (a.r.key or "") < (b.r.key or "")
    end)
    bestFor, bestAt = all, GetTime()
    return all
end
-- done: called when newer ones are in (left out: worked out at once)
function T.BestForYou(done)
    if bestFor and bestAt and GetTime() - bestAt < 30 then return bestFor end
    local list, pc, rows = BestList(), ProfitIndex(), {}
    if not done then
        if bestJob then bestJob:Cancel(); bestJob = nil end
        for _, r in ipairs(list) do rows[#rows + 1] = BestRow(r, pc) end
        return BestDone(rows)
    end
    if not bestJob then
        bestJob = FT.Job("craft:best", #list, function(i) rows[#rows + 1] = BestRow(list[i], pc) end, function()
            bestJob = nil
            BestDone(rows)
            done()
        end)
    end
    return bestFor
end
FT.On("FT_INVENTORY_CHANGED", function() bestAt = nil end)
FT.On("FT_PRICES_CHANGED", function() bestAt = nil end)

function T.FillHero()
    local h = T.hero
    if not h then return end
    local best = T.BestForYou(function() if h:IsVisible() then T.FillHero() end end)
    local reading = best == nil -- (the first time: a moment)
    best = best or {}
    local x = best[1]
    h.big:SetShown(x ~= nil)
    h.empty:SetShown(x == nil and not reading)
    h.empty:SetText(#Mine(Professions()) == 0 and L["This character has no crafting profession: pick one above to see what pays."]
        or L["Nothing you know sells and makes a profit today."])
    if x then
        local big = h.big
        big.x = x
        local can = x.can or 0
        local n = can >= 1 and math.max(1, math.min(can, math.floor((x.perDay or 1) + 0.5), BATCH_MAX)) or 1
        big.n = n
        big.icon:SetItem(x.r.output)
        big.label:SetText(L["BEST FOR YOU RIGHT NOW"] .. "  ·  " .. ProfName(x.r.prof):upper())
        UI.FitBits(big.name, FT.ItemText(x.r.output, 34))
        local bits = {}
        if can >= 1 then bits[#bits + 1] = string.format(L["you can make %s now from your bags"], FT.Num(can)) end
        bits[#bits + 1] = FT.C("up", "+" .. Money(x.profit)) .. " " .. L["a craft after the cut"]
        bits[#bits + 1] = string.format(L["%s sell a day"], Count(x.perDay))
        UI.FitBits(big.line, table.concat(bits, FT.C("dim", "  ·  ")))
        big.gold:SetText("+" .. FT.Money(math.floor(x.profit * n + 0.5), "gold"))
        big.make:SetLabel(string.format(L["Make %d"], n))
        big.make:FitText(26)
        big.make:SetShown(can >= 1)
    end
    for i, c in ipairs(h.small) do
        local y = best[i + 1]
        c.x = y
        c:SetShown(y ~= nil)
        if y then
            UI.FitBits(c.name, FT.ItemText(y.r.output, 30))
            c.line:SetText(ProfName(y.r.prof) .. "  ·  " .. ((y.can or 0) >= 1 and string.format(L["can make %s"], FT.Num(y.can))
                or string.format(L["%s sell a day"], Count(y.perDay))))
            c.gold:SetText("+" .. Money(y.profit))
        end
    end
end

local function BuildMake(p)
    BuildHero(p)
    local box = UI.Panel(p, "bg1", "line")
    box:SetPoint("TOPLEFT", 8, -74 - HERO_H - 8)
    box:SetPoint("BOTTOMRIGHT", -8, 8)
    makeBox = box
    -- (Update 135) one line on what's shown and what isn't, with a way to see the rest
    T.makeSum = UI.Text(box, 12, "muted")
    T.makeSum:SetPoint("TOPLEFT", 14, -12)
    if T.makeSum.SetWordWrap then T.makeSum:SetWordWrap(true) end
    if T.makeSum.SetMaxLines then T.makeSum:SetMaxLines(2) end
    T.allLink = UI.Button(box, L["show ›"], 50, 18, "ghost", function()
        state.sells, state.pays = false, false
        T.Refresh()
    end)
    -- (Update 168, Jay: quiet enchanting customers) on Enchanting, when you turned it on and someone asked in the last
    -- hour for an enchant you know: "3 customers ›" at the end of the line on top; hover: who and what, click: Whisper
    T.custLink = UI.Button(box, "", 110, 18, "ghost", function(self) if FT.Customers then FT.Customers.ShowMenu(self) end end)
    T.custLink:Hide()
    T.custLink:HookScript("OnEnter", function(self)
        local CU = FT.Customers
        if not CU then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
        GameTooltip:AddLine(CU.Summary() or "", 1, 0.82, 0)
        for _, c in ipairs(CU.Recent()) do GameTooltip:AddLine(CU.Line(c), 1, 1, 1) end
        GameTooltip:AddLine(L["Click: whisper one of them the offer"], 0.52, 0.56, 0.61)
        GameTooltip:Show()
    end)
    T.custLink:HookScript("OnLeave", function() GameTooltip:Hide() end)
    local cols = {
        { key = "name", title = L["RECIPE"], width = "fill", make = NameCell, cellHeight = 30 },
        { key = "can", title = L["CAN MAKE"], width = 78, justify = "RIGHT" },
        { key = "profit", title = L["A CRAFT"], width = 84, justify = "RIGHT" },
        { key = "sells", title = L["SELL A DAY"], width = 78, justify = "RIGHT" },
        { key = "day", title = L["GOLD A DAY"], width = 84, justify = "RIGHT" },
    }
    local head = UI.Header(box, cols)
    T.makeHead = head
    local list = UI.List(box, {
        rowHeight = 34, cols = cols, update = DrawMake,
        liveID = function(x) return x.r.output end,
        isSelected = function(x) return x.r.key == state.selected end,
        rightClick = true,
        onClick = function(x, button, row)
            if UI.ItemClick(x.r.output) then return end
            if button == "RightButton" and FT.Link then
                local extras = { { L["Its price chart"], function() FT.OpenItem(x.r.output) end } }
                -- (Update 170) a recipe you don't know (a faction's, a drop): the recipe's own page on Wowhead
                local src = not x.known and FT.Craft.RecipeSource(x.r)
                local recipeItem = src and src.items and src.items[1]
                if type(recipeItem) == "table" then recipeItem = recipeItem.id or recipeItem[1] end
                if recipeItem and FT.Farm and FT.Farm.Wowhead then
                    extras[#extras + 1] = { L["Wowhead: the recipe"], function() FT.Farm.Wowhead(recipeItem) end }
                end
                return FT.Link.Menu(x.r.output, row, extras)
            end
            T.Select(x.r.key)
        end,
        onEnter = function(row, x)
            UI.TipItem(row, x.r.output)
            if x.e and x.e.reason and x.e.reason ~= "" then GameTooltip:AddLine(" "); UI.TipWords(x.e.reason, true) end
            GameTooltip:AddLine(L["Click: what it takes, on the right  ·  Right-click: more"], 0.52, 0.56, 0.61)
            GameTooltip:Show()
        end,
    })
    T.makeList = list
    BuildPick(box)
    UI.OnSize(box, function(self, w)
        local pw = math.floor(w * PICK_SHARE)
        local lw = w - pw - 14 - 28
        T.makeLW = lw
        T.makeSum:SetWidth(lw - 56 - (T.custLink:IsShown() and (T.custLink:GetWidth() + 8) or 0)) -- (Update 137: "show ›" after it, not over its last words)
        T.custLink:ClearAllPoints()
        T.custLink:SetPoint("TOPRIGHT", self, "TOPLEFT", 14 + lw, -10)
        head:ClearAllPoints()
        head:SetPoint("TOPLEFT", 14, -50)
        head:SetWidth(lw)
        list:ClearAllPoints()
        list:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -2)
        list:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 14, 10)
        list:SetWidth(lw)
        T.pick.rule:ClearAllPoints()
        T.pick.rule:SetPoint("TOPLEFT", self, "TOPLEFT", 14 + lw + 14, -12)
        T.pick.rule:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 14 + lw + 14, 12)
        T.pick:ClearAllPoints()
        T.pick:SetPoint("TOPLEFT", self, "TOPLEFT", 14 + lw + 28, -14)
        T.pick:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -14, 12)
        FT.Debounce("craftPick", 0.05, function() if T.ShowPick then T.ShowPick() end end)
    end)
end

-- every recipe of the profession, whatever the filters (a recipe opened from elsewhere)
function T.MakeRowsAll()
    local s0, p0, c0 = state.sells, state.pays, state.canMake
    state.sells, state.pays, state.canMake = false, false, false
    local rows = T.MakeRows()
    state.sells, state.pays, state.canMake = s0, p0, c0
    return rows
end

function T.RefreshMake(keep)
    if not T.makeList then return end
    local rows, total, counts = T.MakeRows()
    local none = #(FT.Craft.AllRecipes() or {}) == 0
    local empty = (state.sells or state.pays) and L["Nothing sells and makes a profit today: show › lists the rest."] or L["Nothing matches"]
    if none then
        empty = FT.RECIPE_DB == nil and FT.PUBLIC
            and FT.Feed.DenState() and FT.Feed.DenState() ~= "missing" and FT.Feed.DenSay()
            or FT.RECIPE_DB == nil and FT.PUBLIC and L["Wolf's recipe list comes with Wolf's Den: install it from CurseForge (the CurseForge app adds it with Wolf), then restart the game."]
            or L["No recipes yet. Open each profession window once and they show up here."]
    end
    T.makeList:SetEmptyText(empty)
    T.makeList:SetItems(rows, keep)
    local found
    for _, x in ipairs(rows) do if x.r.key == state.selected then found = true end end
    if state.selected and not found and not T.opening then state.selected = nil end
    -- the line on top: how many show, and what the filters leave out (each counted), "show ›" brings them back
    local hidden = {}
    if state.pays then hidden[#hidden + 1] = string.format(L["%d that sell at a loss today"], counts.loss) end
    if state.sells then
        hidden[#hidden + 1] = string.format(L["%d never seen on the auction house (bind on pickup, or nobody sells them)"], counts.never)
        hidden[#hidden + 1] = string.format(L["%d that hardly sell"], counts.hardly)
    end
    local lead = (state.sells and state.pays) and string.format(L["%d sell and make a profit today."], #rows)
        or (state.pays and string.format(L["%d make a profit today."], #rows))
        or (state.sells and string.format(L["%d sell on the auction house."], #rows))
        or string.format(L["All %d %s recipes."], total, ProfName(state.prof or ""):lower())
    local any = #hidden > 0
    T.makeSum:SetText(FT.C("text", lead) .. (any and (" " .. L["Not shown:"] .. " " .. table.concat(hidden, "  ·  ")) or ""))
    -- (Update 168) enchanting customers, on Enchanting
    local CU = FT.Customers
    local cust = CU and FT.ProfKey and state.prof and FT.ProfKey(state.prof) == "Enchanting" and #CU.Recent() or 0
    if cust > 0 then
        T.custLink:SetLabel(cust == 1 and L["1 customer ›"] or string.format(L["%d customers ›"], cust))
        T.custLink:SetWidth(math.max(90, math.ceil((T.custLink.label and T.custLink.label:GetStringWidth() or 80) + 20)))
    end
    if T.custLink:IsShown() ~= (cust > 0) then
        T.custLink:SetShown(cust > 0)
        if T.makeLW then T.makeSum:SetWidth(T.makeLW - 56 - (cust > 0 and (T.custLink:GetWidth() + 8) or 0)) end
    end
    T.allLink:SetShown(any)
    if any then
        -- "show ›" right after the line's last word
        T.allLink:ClearAllPoints()
        T.allLink:SetPoint("BOTTOMLEFT", T.makeSum, "BOTTOMRIGHT", 6, 0)
    end
    T.FillHero()
    T.ShowPick()
end

function T.Select(key)
    state.selected = key
    if state.view ~= "make" then T.SetView("make") end
    if T.makeList then
        T.makeList:Refresh()
        for i, x in ipairs(T.makeList.items or {}) do if x.r.key == key then T.makeList:ScrollTo(i) break end end
    end
    T.ShowPick()
    local x = T.pick and T.pick.x
    if x then FT.Scanner.LiveNow(x.r.output) end
end

---------------------------------------------------------------------------
-- Grow: the route to 300 on the left (the last steps you did, the one you're on, the rest with what they still cost);
-- the recipes to unlock on the right, by where they come from, Merchant's Favor and Waylaid Crates first
---------------------------------------------------------------------------
local function DotCell(row)
    local c = CreateFrame("Frame", nil, row)
    c:SetHeight(30)
    c.dot = UI.RoundTex(c, "ARTWORK", "line", 1)
    c.dot:SetSize(10, 10)
    c.dot:SetPoint("LEFT", 2, 0)
    c.range = UI.Text(c, 11, "muted")
    c.range:SetPoint("LEFT", 22, 0)
    return c
end

local function DrawStep(row, x)
    local c = row.cells
    local color = x.done and "up" or (x.now and "accent" or (x.kind == "learn" and "orange" or (x.kind == "go" and "blue" or "line")))
    UI.SetTexColor(c.dot.dot, color, x.done and 1 or (x.now and 1 or 0.9))
    c.dot.range:SetText(FT.C(x.done and "up" or (x.now and "accent" or (x.kind == "learn" and "orange" or (x.kind == "go" and "blue" or "muted"))), x.range))
    -- (Update 187) a line with nothing to pay has that room too (where to train a rank was cut short beside an empty column)
    local cw = T.growCols and T.growCols[2]._w
    if cw then c.what:SetWidth(cw + ((x.right == nil or x.right == "") and 116 or 0)) end
    UI.FitBits(c.what, x.done and FT.C("dim", x.what) or x.what)
    c.cost:SetText(x.right or "")
    -- a step done: struck through, as the signed picture has it
    local st = row.strike
    if not st then
        st = UI.Tex(row, "OVERLAY", "dim", 0.8)
        st:SetHeight(1)
        row.strike = st
    end
    st:SetShown(x.done == true)
    if x.done then
        st:ClearAllPoints()
        st:SetPoint("LEFT", c.what, "LEFT", 0, 0)
        st:SetWidth(math.max(1, math.min(c.what:GetStringWidth(), c.what:GetWidth())))
    end
end

local function StepsOf(prof, plan, check)
    local out = {}
    local skill = plan and plan.skill or 1
    -- the two steps before where you are, done: the picked route's, from 1
    local whole = FT.Level.PlanWay(prof, state.way, 1, plan and plan.key or nil, 300)
    local done = {}
    for _, r in ipairs(whole and whole.steps or {}) do
        if (r.to or r.st.to) <= skill then done[#done + 1] = r end
    end
    for i = math.max(1, #done - 1), #done do
        local r = done[i]
        out[#out + 1] = { kind = "step", done = true, range = string.format("%d–%d", r.from, r.to or r.st.to),
            what = FT.Num(r.crafts) .. " × " .. (L[r.st.name] or r.st.name), id = r.st.output, st = r.st }
    end
    local first = true
    for _, x in ipairs(check and check.rows or {}) do
        if x.kind == "go" then
            -- the guide's training notes on the way: where to train the next rank
            out[#out + 1] = { kind = "go", range = string.format(L["at %d"], x.skill),
                what = (L[x.what] or x.what) .. (x.where ~= "" and FT.C("dim", "  ·  " .. x.where) or "") }
        elseif x.kind == "learn" then
            -- (Update 134) a recipe the route needs that you don't know: its own line, saying where it's learned
            local where = x.src and FT.Craft.LearnText({ src = x.src }) or nil
            if not where or where:find(L["not in Wolf's sources yet"], 1, true) then where = x.how and (L[x.how] or x.how) or nil end
            out[#out + 1] = { kind = "learn", range = L["learn"],
                what = (L[x.name] or x.name) .. (where and where ~= "" and FT.C("dim", "  ·  " .. where) or ""),
                right = x.src and x.src.ah and (x.src.ah.listed or 0) > 0 and Money(x.src.ah.price) or "",
                id = x.icon, learn = x }
        elseif x.kind == "step" then
            local r, st = x.row, x.row.st
            out[#out + 1] = { kind = "step", now = first, range = string.format("%d–%d", r.from, r.to or st.to),
                what = FT.Num(x.makeN or r.crafts) .. " × " .. (L[st.name] or st.name),
                -- (Update 137, T1) the signed picture's money, "1g 10s" and "1s 62c": Gold() rounded a 1s 62c step to "0c"
                right = x.cost > 0 and FT.Money(x.cost, "short") or FT.C("up", L["have it all"]),
                id = st.output and st.output > 0 and st.output or (st.mats[1] and st.mats[1].id), st = st }
            first = false
        end
    end
    return out
end

-- (Update 170, Jay's Train mock-up) the next step on top: the profession and where you are, what to make next, what
-- it takes to 300 today, and the Shopping list
local TRAIN_H = 76
-- (Update 187) the route onto the Buy list: a part of its own for each profession, for the character whose route it is
local function ShopRoute(btn)
    local plan, prof = T.routePlan, T.routeProf
    FT.Shop.Click(btn, L["Wolf: Level it up"], FT.Level and plan and FT.Level.ShoppingAll(plan) or {}, plan and prof and { key = "level:" .. prof, who = plan.key,
        label = string.format(L["%s, %d to %d"], ProfName(prof), plan.skill or 1, plan.to or 300) } or nil)
end
local function BuildTrainCard(p)
    local c = CreateFrame("Frame", nil, p)
    c:SetPoint("TOPLEFT", 8, -74)
    c:SetPoint("TOPRIGHT", -8, -74)
    c:SetHeight(TRAIN_H)
    c.bg = UI.RoundTex(c, "BACKGROUND", "bg2", 1)
    c.bg:SetAllPoints()
    UI.Border(c, "accent", 0.9)
    c.label = UI.Text(c, 10, "accent")
    c.label:SetPoint("TOPLEFT", 16, -12)
    c.name = UI.Text(c, 18, "text")
    c.name:SetPoint("TOPLEFT", c.label, "BOTTOMLEFT", 0, -4)
    c.line = UI.Text(c, 11, "muted")
    c.line:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -4)
    c.shop = UI.Button(c, L["Shopping list"], 110, 26, "primary", function(self)
        ShopRoute(self)
    end)
    c.shop:SetPoint("RIGHT", -16, 14)
    -- (Update 187) the step's craft, from here: as many as your materials make; your profession window closed, it opens
    c.make = UI.Button(c, L["Craft it"], 110, 22, "default", function(self)
        if not self.x then return end
        local r = { name = self.x.st.name, prof = state.prof }
        if not (FT.MakeInGame and FT.MakeInGame(r, self.x.n) ~= "closed") then FT.OpenRecipeInGame(r) end
    end)
    c.make:SetPoint("TOPRIGHT", c.shop, "BOTTOMRIGHT", 0, -5)
    c.make:SetTip(L["Craft it"], L["Makes this step's recipe, as many as your bags have the materials for. Your profession window has to be open: if it isn't, Wolf opens it at the recipe."])
    c.shop:SetTip(L["Shopping list"], L["What the route still needs that you don't hold (bags and bank) and doesn't make on the way, and the recipes it needs that the auction house has: on the auction house tab's Buy list, first, each with how many and the most to pay, counting down as you buy. With Auctionator installed, it's an Auctionator shopping list too."])
    c.total = UI.Text(c, 18, "text", "RIGHT")
    c.total:SetPoint("RIGHT", c, "RIGHT", -146, 2)
    -- (Update 187, Jay's 3A) the cost before what your other characters hold, struck through beside it
    c.was = UI.Text(c, 12, "dim", "RIGHT")
    c.was:SetPoint("RIGHT", c.total, "LEFT", -8, 0)
    c.strike = UI.Tex(c, "OVERLAY", "dim", 0.9)
    c.strike:SetHeight(1)
    c.strike:SetPoint("LEFT", c.was, "LEFT", 0, 0)
    c.strike:SetPoint("RIGHT", c.was, "RIGHT", 0, 0)
    -- what you already own of it, or what selling the crafts brings back
    c.back = UI.Text(c, 10, "up", "RIGHT")
    c.back:SetPoint("TOPRIGHT", c.total, "BOTTOMRIGHT", 0, -3)
    c.totalSub = UI.Text(c, 10, "dim", "RIGHT")
    c.totalSub:SetPoint("BOTTOMRIGHT", c.total, "TOPRIGHT", 0, 4)
    for _, t in ipairs({ c.name, c.line }) do
        t:SetPoint("RIGHT", c, "RIGHT", -300, 0)
        if t.SetWordWrap then t:SetWordWrap(false) end
    end
    c:Hide()
    T.trainCard = c
end

local function BuildGrow(p)
    BuildTrainCard(p)
    local box = UI.Panel(p, "bg1", "line")
    box:SetPoint("TOPLEFT", 8, -74 - TRAIN_H - 8)
    box:SetPoint("BOTTOMRIGHT", -8, 8)
    box:Hide()
    growBox = box
    -- the route
    local left = CreateFrame("Frame", nil, box)
    left:SetPoint("TOPLEFT", 14, -12)
    left:SetPoint("BOTTOMLEFT", 14, 12)
    T.growLeft = left
    -- (Update 137, Jay's signed T1) the materials in route order: what to buy from the auction house, top to bottom as
    -- the route on the left first needs each, with the skill range where it starts; vendor goods apart; the mats left
    -- and the Shopping list under them (the old list with Invest's tags and a "normal" price: tools/archive/update-137)
    local burn = CreateFrame("Frame", nil, box)
    T.growBurn = burn
    burn.rule = UI.Tex(box, "ARTWORK", "line", 1)
    burn.rule:SetWidth(1)
    burn.title = UI.Text(burn, 11, "accent")
    burn.title:SetPoint("TOPLEFT", 0, 0)
    burn.title:SetText(L["MATERIALS, IN ROUTE ORDER"])
    burn.sub = UI.Text(burn, 11, "dim")
    burn.sub:SetPoint("TOPLEFT", 0, -16)
    burn.sub:SetPoint("RIGHT", 0, 0)
    UI.WordWrap(burn.sub, true)
    if burn.sub.SetMaxLines then burn.sub:SetMaxLines(2) end
    burn.sub:SetText(L["What to buy, top to bottom as the route on the left needs it. What your other characters hold is taken off."])
    local function MatCell(row)
        local c = CreateFrame("Frame", nil, row)
        c:SetHeight(26)
        c.range = UI.Text(c, 11, "dim")
        c.range:SetPoint("LEFT", 0, 0)
        c.range:SetWidth(54)
        c.icon = UI.Icon(c, 20)
        c.icon:SetPoint("LEFT", 58, 0)
        c.name = UI.Text(c, 12, "text")
        c.name:SetPoint("LEFT", c.icon, "RIGHT", 8, 0)
        -- (Update 187, 3A) "60 on Bank Petco", at the end of its room
        c.own = UI.Text(c, 11, "up", "RIGHT")
        c.own:SetPoint("RIGHT", 0, 0)
        c.name:SetPoint("RIGHT", c.own, "LEFT", -8, 0)
        for _, t in ipairs({ c.name, c.own }) do if t.SetWordWrap then t:SetWordWrap(false) end end
        return c
    end
    burn.list = UI.List(burn, {
        rowHeight = UI.RowH(30),
        cols = {
            { key = "mat", title = "", width = "fill", make = MatCell, cellHeight = 26 },
            { key = "need", title = "", width = 76, justify = "RIGHT" },
            { key = "price", title = "", width = 82, justify = "RIGHT" },
        },
        update = function(row, m, i)
            local c = row.cells
            UI.FitSize(c.mat.range, m.from and m.to and (m.from .. "–" .. m.to) or "", 11, 3)
            UI.SetTextColor(c.mat.range, m.first and "accent" or "dim")
            c.mat.icon:SetItem(m.id)
            c.mat.own:SetText((m.own or 0) > 0 and m.ownText or "")
            -- (Jay: "some of the items are cut off") a long name shrinks a little before it's cut
            UI.FitSize(c.mat.name, FT.Name(m.id) or ("item " .. m.id), 12, 2)
            if (c.mat.name:GetStringWidth() or 0) > (c.mat.name:GetWidth() or 0) + 0.5 then UI.Ellipsis(c.mat.name, FT.Name(m.id) or "?", 10) end
            local buy = m.qty - (m.own or 0)
            c.need:SetText(buy <= 0 and FT.C("up", L["have it"]) or FT.C((m.own or 0) > 0 and "text" or "dim", string.format(L["buy %s"], FT.Num(buy))))
            c.price:SetText(m.unit and Money(m.unit) or FT.C("dim", "-"))
        end,
        onClick = function(m) if UI.ItemClick(m.id) then return end FT.PeekItem(m.id) end,
        onEnter = function(row, m)
            UI.TipItem(row, m.id)
            if (m.own or 0) > 0 then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine(string.format(L["The route needs %s. Your other characters hold %s of it:"], FT.Num(m.qty), FT.Num(m.own)), 0.6, 0.9, 0.6, true)
                for name, n in pairs(m.by) do GameTooltip:AddDoubleLine(name, FT.Num(n), 0.8, 0.8, 0.8, 1, 1, 1) end
                GameTooltip:Show()
            end
        end,
    })
    -- (Update 187, 3A) what to fetch from your other characters before you buy
    burn.collect = CreateFrame("Frame", nil, burn)
    burn.collect:SetHeight(UI.RowH(46))
    burn.collect:SetPoint("BOTTOMLEFT", 0, 68)
    burn.collect:SetPoint("RIGHT", 0, 0)
    burn.collect.bg = UI.Tex(burn.collect, "BACKGROUND", "up", 0.08)
    burn.collect.bg:SetAllPoints()
    UI.Border(burn.collect, "up", 0.35)
    burn.collect.title = UI.Text(burn.collect, 11, "up")
    burn.collect.title:SetPoint("TOPLEFT", 12, -8)
    burn.collect.title:SetText(L["COLLECT FIRST"])
    burn.collect.text = UI.Text(burn.collect, 12, "text")
    burn.collect.text:SetPoint("BOTTOMLEFT", 12, 8)
    burn.collect.text:SetPoint("RIGHT", -12, 0)
    if burn.collect.text.SetWordWrap then burn.collect.text:SetWordWrap(false) end
    burn.collect:EnableMouse(true)
    burn.collect:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L["On your other characters"])
        for _, w in ipairs(burn.fetch or {}) do GameTooltip:AddLine(w.name .. ": " .. table.concat(w.bits, ", "), 0.8, 0.8, 0.8, true) end
        GameTooltip:AddLine(L["Mail them over before you buy: the Shopping list leaves them out."], 0.6, 0.64, 0.7, true)
        GameTooltip:Show()
    end)
    burn.collect:SetScript("OnLeave", function() GameTooltip:Hide() end)
    burn.collect:Hide()
    burn.list:SetPoint("TOPLEFT", 0, -48)
    burn.list:SetPoint("BOTTOMRIGHT", 0, 72)
    burn.list:SetEmptyText(L["The route needs nothing you don't hold."])
    burn.vendor = UI.Text(burn, 11, "dim")
    burn.vendor:SetPoint("BOTTOMLEFT", 0, 30)
    burn.vendor:SetPoint("RIGHT", 0, 0)
    UI.WordWrap(burn.vendor, true)
    if burn.vendor.SetMaxLines then burn.vendor:SetMaxLines(2) end
    left.matsLeft = UI.Text(burn, 12, "text")
    left.matsLeft:SetPoint("BOTTOMLEFT", 0, 6)
    left.shop = UI.Button(burn, L["Shopping list"], 110, 24, "primary", function()
        ShopRoute(left.shop)
    end)
    left.shop:SetPoint("BOTTOMRIGHT", 0, 0)
    left.shop:SetTip(L["Shopping list"], L["What the route still needs that you don't hold (bags and bank) and doesn't make on the way, and the recipes it needs that the auction house has: on the auction house tab's Buy list, first, each with how many and the most to pay, counting down as you buy. With Auctionator installed, it's an Auctionator shopping list too."])
    UI.OnSize(box, function(self, w)
        local lw = math.floor((w - 28) * 0.56)
        left:SetWidth(lw)
        burn.rule:ClearAllPoints()
        burn.rule:SetPoint("TOPLEFT", self, "TOPLEFT", 14 + lw + 16, -12)
        burn.rule:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 14 + lw + 16, 12)
        burn:ClearAllPoints()
        burn:SetPoint("TOPLEFT", self, "TOPLEFT", 14 + lw + 32, -12)
        burn:SetPoint("BOTTOMRIGHT", -14, 12)
    end)
    left.title = UI.Text(left, 11, "accent")
    left.title:SetPoint("TOPLEFT", 0, 0)
    left.title:SetText(L["LEVEL IT UP"])
    left.sub = UI.Text(left, 11, "dim")
    left.sub:SetPoint("LEFT", left.title, "RIGHT", 10, 0)
    left.sub:SetPoint("RIGHT", 0, 0)
    left.trackBg = UI.RoundTex(left, "ARTWORK", "line", 1)
    left.trackBg:SetHeight(8)
    left.trackBg:SetPoint("TOPLEFT", 0, -26)
    left.trackBg:SetPoint("TOPRIGHT", 0, -26)
    left.track = UI.RoundTex(left, "OVERLAY", "accent", 0.9)
    left.track:SetHeight(8)
    left.track:SetPoint("LEFT", left.trackBg.base or left.trackBg, "LEFT")
    local cols = {
        { key = "dot", title = "", width = 96, make = DotCell, cellHeight = 30 },
        { key = "what", title = "", width = "fill" },
        { key = "cost", title = "", width = 120, justify = "RIGHT" },
    }
    T.growCols = cols
    left.list = UI.List(left, {
        rowHeight = 32, cols = cols, update = DrawStep,
        onClick = function(x)
            if not x.id then return end
            if UI.ItemClick(x.id) then return end
            if x.st and not x.done then FT.OpenRecipeInGame({ name = x.st.name, prof = state.prof }) else FT.PeekItem(x.id) end
        end,
        onEnter = function(row, x)
            if x.id then UI.TipItem(row, x.id) else GameTooltip:SetOwner(row, "ANCHOR_RIGHT") end
            GameTooltip:AddLine(" ")
            if x.learn then UI.TipWords(string.format(L["Learn %s before the next step"], L[x.learn.name] or x.learn.name), true) end
            -- (Update 187) how often it skills up, and what the count is made of
            local up = x.st and not x.done and FT.Level.Chance and FT.Level.Chance(x.st)
            if up then
                UI.TipWords(up >= 1 and L["Every craft skills up here."]
                    or string.format(L["About %d crafts in 10 skill up here. The count has a few spare: enough 9 times in 10."], math.max(1, math.floor(up * 10 + 0.5))), true)
            end
            if x.st and FT.Level.Tip then
                local tip = FT.Level.Tip(state.prof, x.st)
                if tip then UI.TipWords(tip, true) end
                local alt = FT.Level.Instead and FT.Level.Instead(state.prof, x.st)[1]
                if alt then UI.TipWords(string.format(L["Instead: %s x%d (%d-%d)."], L[alt.name] or alt.name, alt.crafts, alt.from, alt.to), true) end
            end
            GameTooltip:AddLine(x.learn and L["Click: the recipe item"] or L["Click: the recipe in your profession window"], 0.52, 0.56, 0.61)
            GameTooltip:Show()
        end,
    })
    left.list:SetPoint("TOPLEFT", 0, -40)
    left.list:SetPoint("BOTTOMRIGHT", 0, 0)
    left.list:SetEmptyText(L["No route for this profession."])
end

-- the skill picked to stop at, while it's still ahead (nil: 300)
function T.StopAt(prof, skill)
    local to = state.to[prof or ""]
    if to and to <= skill then state.to[prof] = nil return nil end
    return to
end

-- the route for the profession: this character's if it has it, else your best other's, else from 1
function T.RefreshGrow()
    if not growBox then return end
    local prof = state.prof
    local left = T.growLeft
    local plan, check
    if prof and FT.Level and FT.Level.HasRoute(prof) then
        local who = FT.Level.Who(prof)
        local pick
        for _, c in ipairs(who) do if c.me then pick = c end end
        pick = pick or who[1]
        plan = FT.Level.PlanWay(prof, state.way, pick and pick.skill or 1, pick and pick.key or nil, T.StopAt(prof, pick and pick.skill or 1))
        check = plan and FT.Level.Checklist(plan)
    end
    T.routePlan, T.routeProf = plan, prof
    local skill = plan and plan.skill or (SkillOf(prof or "") or 1)
    local finished = skill >= 300
    left.sub:SetText(finished and FT.C("up", L["at 300: nothing left to level"]) or plan and string.format(L["%d to %d, %s"], skill, plan.to or 300,
        state.way == "cheap" and L["cheapest materials first"] or L["the guide's path"]) or "")
    local w = left.trackBg:GetWidth()
    left.track:SetShown(plan ~= nil and w > 0)
    if plan and w > 0 then left.track:SetWidth(math.max(1, w * math.min(1, skill / 300))) end
    left.list:SetItems(plan and StepsOf(prof, plan, check) or {}, true)
    left.matsLeft:SetText(plan and not finished and (L["Mats left:"] .. " " .. FT.C("accent", Gold(check and check.total or 0))) or "")
    -- (Update 170) the Shopping list is on the card on top now
    left.shop:Hide()
    local card = T.trainCard
    if card then
        local nextStep
        for _, x in ipairs(check and check.rows or {}) do if x.kind == "step" then nextStep = x break end end
        card.label:SetText(ProfName(prof or ""):upper() .. "  " .. (finished and "300" or (skill .. " " .. L["to"] .. " " .. (plan and plan.to or 300))))
        if finished then
            card.name:SetText(L["At 300: nothing left to level"])
            card.line:SetText("")
        elseif nextStep then
            local st = nextStep.row.st
            card.name:SetText(string.format(L["Next: %s × %s"], FT.Num(nextStep.makeN or nextStep.row.crafts), L[st.name] or st.name))
            card.line:SetText(string.format("%d – %d", nextStep.row.from, nextStep.row.to or st.to) .. FT.C("dim", "  ·  ")
                .. (nextStep.cost > 0 and string.format(L["its materials %s"], FT.Money(nextStep.cost, "short")) or L["you have it all"]))
        else
            card.name:SetText(plan and L["Learn the next recipe first"] or L["No route for this profession."])
            card.line:SetText("")
        end
        local total = check and check.total or 0
        card.total:SetShown(plan ~= nil and not finished)
        card.totalSub:SetShown(plan ~= nil and not finished)
        card.total:SetText(Gold(total))
        card.totalSub:SetText(string.format(L["to %d, today"], plan and plan.to or 300))
        card.shop:SetShown(plan ~= nil and not finished)
        local back = plan and not finished and FT.Level.BackOf and FT.Level.BackOf(plan) or 0
        card.back:SetText(back >= 1000 and total > 0 and string.format(L["about %s back, selling what you make"], FT.Money(math.floor(back), "short")) or "")
        -- the craft, for a recipe this character knows
        local mine = FT.Me and FT.Me.MyProfs and FT.Me.MyProfs() or {}
        local known = plan and FT.Level.Known(FT.charKey, prof)
        local st = nextStep and nextStep.row.st
        local can = st and prof and mine[prof] and known and (known[st.name] or (st.recipe and known[st.recipe])) and plan.key == FT.charKey
        card.make.x = can and { st = st, n = nextStep.makeN or nextStep.row.crafts } or nil
        card.make:SetShown(can and true or false)
        card.shop:ClearAllPoints()
        card.shop:SetPoint("RIGHT", -16, can and 14 or 0)
    end
    -- (Update 187, 3A) less what your other characters hold already
    local owned = T.FillBurn(plan, finished) or 0
    if card then
        local total = check and check.total or 0
        local some = owned >= 100 and total > 0
        card.total:SetText(Gold(math.max(0, total - owned)))
        card.was:SetText(some and Gold(total) or "")
        card.strike:SetShown(some and card.total:IsShown())
        card.was:SetShown(some and card.total:IsShown())
        local back = card.back:GetText() or ""
        left.matsLeft:SetText(plan and not finished and (L["Mats left:"] .. " " .. FT.C("accent", Gold(math.max(0, total - owned)))
            .. (some and back ~= "" and FT.C("dim", "  ·  ") .. FT.C("up", back) or "")) or "")
        if some and not finished then card.back:SetText(string.format(L["you already own %s of the materials"], FT.Money(math.floor(owned), "short"))) end
    end
    -- (Update 135: no line over the panel - the route's own title says where you are, as the signed picture has it)
end

-- (Update 137, T1) what the route still needs from the auction house, in route order; vendor goods apart
function T.FillBurn(plan, finished)
    local burn = T.growBurn
    if not burn then return end
    local items, vendor = {}, {}
    if plan and not finished and FT.Level and FT.Level.ShoppingInOrder then items, vendor = FT.Level.ShoppingInOrder(plan) end
    if items[1] then items[1].first = true end
    -- (Update 187, Jay's 3A) what your other characters hold of each, and who has what
    local owned, fetch, at = 0, {}, {}
    for _, m in ipairs(items) do
        local n, by = 0, {}
        if FT.Shop and FT.Shop.Others then n, by = FT.Shop.Others(m.id, plan.key or FT.charKey) end
        m.own, m.by = math.min(n, m.qty), by
        if m.own > 0 then
            owned = owned + (m.unit or 0) * m.own
            local who = {}
            for name, c in pairs(by) do who[#who + 1] = { name = name, n = c } end
            table.sort(who, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
            local want, from = m.own, {}
            for _, w in ipairs(who) do
                if want <= 0 then break end
                local t = math.min(w.n, want)
                want = want - t
                from[#from + 1] = w.name
                if not at[w.name] then at[w.name] = { name = w.name, bits = {} }; fetch[#fetch + 1] = at[w.name] end
                table.insert(at[w.name].bits, FT.Num(t) .. " " .. (FT.Name(m.id) or "?"))
            end
            m.ownText = #from == 1 and string.format(L["%s on %s"], FT.Num(m.own), #from[1] > 12 and from[1]:match("^%S+") or from[1]) or string.format(L["%s on %d characters"], FT.Num(m.own), #from)
        end
    end
    burn.fetch = fetch
    burn.collect:SetShown(#fetch > 0)
    burn.list:SetPoint("BOTTOMRIGHT", 0, #fetch > 0 and 68 + UI.RowH(46) + 8 or 72)
    local bits = {}
    for _, w in ipairs(fetch) do bits[#bits + 1] = w.name .. ": " .. table.concat(w.bits, ", ") end
    UI.FitBits(burn.collect.text, table.concat(bits, FT.C("dim", "  ·  ")))
    burn.list:SetItems(items, true)
    local names = {}
    for _, id in ipairs(vendor) do names[#names + 1] = FT.Name(id) or ("item " .. id) end
    table.sort(names)
    burn.vendor:SetText(#names > 0 and string.format(L["From a vendor, apart: %s."], table.concat(names, ", ")) or "")
    return owned
end

---------------------------------------------------------------------------
-- Mass craft, the cart: a drawer over the page. Each batch (its profession, who makes it when it's another of your
-- characters, how many, what it leaves, what's short), then what to buy and the profit, one shopping list for all of
-- it and the next craft to make
---------------------------------------------------------------------------
local function BatchCell(row)
    local c = CreateFrame("Frame", nil, row)
    c:SetHeight(70)
    c.bg = UI.RoundTex(c, "BACKGROUND", "bg2", 1)
    c.bg:SetAllPoints()
    UI.Border(c, "line")
    c.prof = UI.Text(c, 10, "dim")
    c.prof:SetPoint("TOPLEFT", 12, -9)
    c.remove = UI.Button(c, L["remove"], 54, 16, "ghost", function(self) if self.x then FT.Queue.Set(self.x.r.key, 0) end end)
    c.remove:SetPoint("TOPRIGHT", -6, -6)
    c.name = UI.Text(c, 12, "text")
    c.name:SetPoint("TOPLEFT", 12, -26)
    c.name:SetPoint("RIGHT", -80, 0)
    c.profit = UI.Text(c, 12, "up", "RIGHT")
    c.profit:SetPoint("TOPRIGHT", -12, -26)
    c.line = UI.Text(c, 11, "muted")
    c.line:SetPoint("BOTTOMLEFT", 12, 9)
    c.line:SetPoint("RIGHT", -12, 0)
    return c
end

local function DrawBatch(row, x)
    local c = row.cells.card
    c.remove.x = x
    local r = x.r
    local mine = r.knownBy and r.knownBy[UnitName("player")]
    c.prof:SetText((ProfName(r.prof or "")):upper() .. ((not mine and Known(r)) and ("  ·  " .. FT.Craft.KnownByText(r)) or ""))
    UI.FitBits(c.name, FT.Num(x.crafts) .. " × " .. FT.ItemText(r.output, 30))
    c.profit:SetText(x.profit and (x.profit >= 0 and FT.C("up", "+" .. Gold(x.profit)) or FT.C("down", "-" .. Gold(-x.profit))) or "")
    local short = {}
    for _, m in ipairs(FT.Queue.MatsFor(x) or {}) do
        if (m.buy or 0) > 0 then short[#short + 1] = FT.Num(m.buy) .. " " .. (FT.Name(m.id) or "?") end
    end
    local where = (not mine and Known(r)) and (L["on your other character:"] .. " ") or ""
    UI.FitBits(c.line, #short == 0 and FT.C("up", where .. L["all in your bags"])
        or FT.C("orange", where .. L["short"] .. " " .. table.concat(short, ", ")))
end

local function BuildCart(p)
    -- (C3) over the view, under the chips and Make | Grow
    local shade = CreateFrame("Button", nil, p)
    shade:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -88)
    shade:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", 0, 0)
    -- (Update 134, its picture: the page's rows showed through and over it) well above every row of the page, the
    -- page dimmed under it, the drawer itself solid
    shade:SetFrameLevel(p:GetFrameLevel() + 400)
    shade.tex = shade:CreateTexture(nil, "BACKGROUND")
    shade.tex:SetColorTexture(0.02, 0.02, 0.015, 0.62)
    shade.tex:SetAllPoints()
    shade:SetScript("OnClick", function() T.ToggleCart(false) end)
    shade:Hide()
    local d = UI.Panel(shade, "bg1", "accent")
    d:SetPoint("TOPRIGHT", shade, "TOPRIGHT", 0, 0)
    d:SetPoint("BOTTOMRIGHT", shade, "BOTTOMRIGHT", 0, 0)
    d:SetWidth(380)
    d:EnableMouse(true)
    d:SetFrameLevel(shade:GetFrameLevel() + 2)
    d.opaque = true -- (a solid drawer: the layout check knows the page under it isn't seen)
    d.solid = d:CreateTexture(nil, "BACKGROUND", nil, -8)
    d.solid:SetColorTexture(0.075, 0.065, 0.05, 1)
    d.solid:SetAllPoints()
    cart = shade
    T.cart = d
    d.title = UI.Text(d, 15, "text")
    d.title:SetPoint("TOPLEFT", 18, -16)
    d.title:SetText(L["Mass craft"])
    d.sub = UI.Text(d, 11, "dim")
    d.sub:SetPoint("LEFT", d.title, "RIGHT", 10, -1)
    d.close = UI.CloseButton(d, function() T.ToggleCart(false) end, 24)
    d.close:SetPoint("TOPRIGHT", -8, -10)
    d.list = UI.List(d, {
        rowHeight = 78,
        cols = { { key = "card", title = "", width = "fill", make = BatchCell, cellHeight = 70 } },
        update = DrawBatch,
        onClick = function(x, button, row)
            if UI.ItemClick(x.r.output) then return end
            if button == "RightButton" and FT.Link then return FT.Link.ItemClick(x.r.output, button, row) end
            FT.OpenRecipeInGame(x.r)
        end,
        onEnter = function(row, x)
            UI.TipItem(row, x.r.output)
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(L["Click: the recipe in your profession window. More of it: Add on Make."], 0.52, 0.56, 0.61, true)
            GameTooltip:Show()
        end,
    })
    d.list:SetPoint("TOPLEFT", 14, -44)
    d.list:SetPoint("BOTTOMRIGHT", -14, 150)
    d.list:SetEmptyText(L["Nothing in Mass craft yet: add a recipe from Make (+ Mass craft)."])
    d.rule = UI.HLine(d, "line", 1)
    d.rule:SetPoint("BOTTOMLEFT", 18, 140)
    d.rule:SetPoint("BOTTOMRIGHT", -18, 140)
    d.l1 = UI.Text(d, 10, "dim"); d.l1:SetPoint("BOTTOMLEFT", 18, 116); d.l1:SetText(L["MATS TO BUY"])
    d.v1 = UI.Text(d, 15, "text"); d.v1:SetPoint("TOPLEFT", d.l1, "BOTTOMLEFT", 0, -3)
    d.l2 = UI.Text(d, 10, "dim"); d.l2:SetPoint("BOTTOMLEFT", 190, 116); d.l2:SetText(L["PROFIT"])
    d.v2 = UI.Text(d, 15, "up"); d.v2:SetPoint("TOPLEFT", d.l2, "BOTTOMLEFT", 0, -3)
    d.next = UI.Button(d, "", 344, 26, "default", function()
        local x = d.nextX
        if not x then return end
        -- (the old page's Make button, kept: the profession opened at it when the game won't craft from here)
        if not (FT.MakeInGame and FT.MakeInGame(x.r, x.crafts) ~= "closed") then FT.OpenRecipeInGame(x.r) end
    end)
    d.next:SetPoint("BOTTOMLEFT", 18, 14)
    d.shop = UI.Button(d, "", 344, 26, "primary", function()
        local rows, mats = FT.Queue.Plan()
        -- (187) a tenth over today's price at most, less where a craft in it makes less than that
        local over = 1.1
        for _, x in ipairs(rows) do over = math.min(over, FT.Calls and FT.Calls.MatsOver(x.r, x.e) or 1.1) end
        -- (Update 159) a material that's cheaper made: what it's made from (before, it was left off)
        local list = FT.Queue.ShopItems(mats, over)
        FT.Shop.Click(d.shop, L["Wolf: Mass craft"], list)
    end)
    d.shop:SetPoint("BOTTOMLEFT", d.next, "TOPLEFT", 0, 8)
    d.shop:SetTip(L["Shopping list"], L["What's left to buy goes on the auction house tab's Buy list, first: how many of each, at most a tenth over today's price, counting down as you buy. With Auctionator installed, it's an Auctionator shopping list too."])
end

function T.RefreshCart()
    local d = T.cart
    if not (d and cart and cart:IsShown()) then UpdateCartButton() return end
    local rows, _, tot = FT.Queue.Plan()
    local profs = {}
    local np = 0
    for _, x in ipairs(rows) do if not profs[x.r.prof or "?"] then profs[x.r.prof or "?"] = true; np = np + 1 end end
    local batches = #rows == 1 and L["1 batch"] or string.format(L["%d batches"], #rows)
    d.sub:SetText(#rows > 0 and (batches .. ", " .. (np == 1 and L["1 profession"] or string.format(L["%d professions"], np))) or "")
    d.list:SetItems(rows, true)
    d.v1:SetText(Gold(tot.buy) .. (tot.missing > 0 and FT.C("down", "  " .. string.format(L["(%d without a price)"], tot.missing)) or ""))
    local whole = math.floor((tot.profit + 5000) / 10000) * 10000
    d.v2:SetText(whole >= 0 and ("+" .. Gold(tot.profit)) or FT.C("down", "-" .. Gold(-tot.profit)))
    d.shop:SetLabel(string.format(L["Shopping list for all %d"], #rows))
    d.shop:SetShown(#rows > 0)
    -- the next craft: the first one this character can make (its profession learned), else the first
    local nextX
    local mine = FT.Me and FT.Me.MyProfs and FT.Me.MyProfs() or {}
    for _, x in ipairs(rows) do if not nextX and mine[x.r.prof] and x.r.knownBy and x.r.knownBy[UnitName("player")] then nextX = x end end
    d.nextX = nextX
    d.next:SetShown(nextX ~= nil)
    if nextX then UI.FitBits(d.next.label, string.format(L["Craft next: %s"], FT.Name(nextX.r.output) or nextX.r.name or "?")) end
    UpdateCartButton()
end

function T.ToggleCart(on)
    if not cart then return end
    if on == nil then on = not cart:IsShown() end
    cart:SetShown(on)
    T.RefreshCart()
    UpdateCartButton()
end

---------------------------------------------------------------------------
-- Views, the page, and the ways in from the rest of Wolf
---------------------------------------------------------------------------
-- (Update 133) the old views' names still open: "recipes" and "learn" are Make, "level" is Grow, "queue" is the cart
local VIEW = { recipes = "make", learn = "make", make = "make", level = "grow", grow = "grow", home = "make" } -- (170: no home)
function T.View() return state.view == "home" and "home" or (state.view == "grow" and "level" or "recipes") end

function T.SetView(view)
    if view == "gear" then
        if T.viewSeg then T.viewSeg:SetValue(state.view) end
        FT.SelectTab("radar")
        if FT.Tabs.radar and FT.Tabs.radar.SetSection then FT.Tabs.radar.SetSection("gear") end
        return
    end
    if view == "queue" then
        if FT.currentTab ~= "craft" or not (page and page:IsVisible()) then FT.Show("craft") end
        if state.view ~= "make" and state.view ~= "grow" then T.SetView("make") end
        return T.ToggleCart(true)
    end
    state.view = VIEW[view] or "make"
    if cart and cart:IsShown() then cart:Hide() end
    if T.viewSeg then T.viewSeg:SetValue(state.view) end
    -- (Update 170) no home: Make's top card is the best for you
    if T.bar then T.bar:Show() end
    if T.bar2 then T.bar2:Show() end
    if makeBox then makeBox:SetShown(state.view == "make") end
    if T.hero then T.hero:SetShown(state.view == "make") end
    if growBox then growBox:SetShown(state.view == "grow") end
    if T.trainCard then T.trainCard:SetShown(state.view == "grow") end
    -- (Update 186) the page being built: drawn once, when it shows
    if not T.building then T.OnShow() end
end
function T.Home() T.SetView("home") end
-- (Update 170) SetView draws the page, but for Raid gear (another tab) and the cart (over the page)
function T.RefreshesOnView(view) return view ~= "gear" and view ~= "queue" end
function T.RefreshPlan() if state.view == "grow" then T.RefreshGrow() end end

function T.Refresh()
    if not page then return end
    if state.view == "home" then state.view = "make" end
    FillChips()
    FillFilters()
    if state.view == "grow" then
        T.RefreshGrow()
    else
        T.RefreshMake(true)
    end
    T.RefreshCart()
end
-- (Update 186) opening Craft: with prices its recipes haven't seen, they're worked out a little a frame first; the list
-- from before stays up meanwhile (the first time: "Reading the market...")
local warmJob
function T.OnShow()
    if not page then return end
    FillChips() -- (which profession)
    local prof = state.prof
    if state.view == "grow" or T.opening or state.selected or not prof or priced[prof] == stamp then return T.Refresh() end
    if warmJob then return end
    FillFilters()
    if #(T.makeList and T.makeList.items or {}) == 0 and T.makeList then
        T.makeList:SetEmptyText(L["Reading the market..."])
        T.makeList:SetItems({})
    end
    local list = {}
    for _, r in ipairs(FT.Craft.AllRecipes() or {}) do if r.prof == prof then list[#list + 1] = r end end
    warmJob = FT.Job("craft:list", #list, function(i) FT.Craft.Eval(list[i]) end, function()
        warmJob = nil
        if page:IsVisible() then T.Refresh() end
    end)
end

function T.Build(p)
    page, T.building = p, true
    BuildTop(p)
    BuildMake(p)
    BuildGrow(p)
    BuildCart(p)
    -- (Update 170) Craft's home went: Make's top card is the best for you (its old page: UI\TabGather.lua, unused)
    T.SetView(state.view)
    T.building = nil
end

-- (Update 74) the header's search, on this page: the recipes' filter
function T.HeaderFilter(text)
    state.search = text or ""
    if state.view ~= "make" and state.search ~= "" then T.SetView("make") end
    if T.search then T.search:SetValue(state.search) end
    FT.Debounce("craftSearch", 0.25, function() T.Refresh() end)
end

-- nothing picked (the tests: the empty panel)
function T.ClearPick()
    state.selected = nil
    T.ShowPick()
end

-- a recipe from anywhere (a card, a move): its profession, Make, it picked - shown even when it doesn't pay today
function T.Open(key)
    local r = FT.Craft.Find(key)
    if not r then
        for _, x in ipairs(FT.Craft.AllRecipes() or {}) do if x.key == key then r = x end end
    end
    if not r then return end
    state.prof = r.prof
    state.view = "make"
    if T.viewSeg then T.viewSeg:SetValue("make") end
    if T.bar then T.bar:Show() end
    if T.bar2 then T.bar2:Show() end
    if makeBox then makeBox:Show() end
    if T.hero then T.hero:Show() end
    if growBox then growBox:Hide() end
    if T.trainCard then T.trainCard:Hide() end
    state.selected = key
    T.opening = true
    T.Refresh()
    local seen
    for _, x in ipairs(T.makeList and T.makeList.items or {}) do if x.r.key == key then seen = true end end
    if not seen and (state.pays or state.sells or state.canMake) then T.SetShow("all"); state.selected = key; T.Refresh() end
    T.opening = nil
    T.Select(key)
end

-- kept live at the auction house: what the picked recipe makes, then its materials
function T.LiveItems()
    local x = T.pick and T.pick:IsVisible() and T.pick.x
    if not x then return nil end
    local list = { x.r.output }
    for _, id in ipairs(FT.Craft.MarketMaterials(x.r)) do list[#list + 1] = id end
    return list
end

-- a live price came in (id), or the auction house opened or closed (nil)
function T.OnLive(_, id)
    local x = T.pick and T.pick.x
    if not x then return end
    local mine = id == nil or id == x.r.output
    for _, rg in ipairs(x.r.reagents or {}) do if rg.itemID == id then mine = true end end
    if mine and T.makeList then
        x.e = FT.Craft.Eval(x.r)
        T.makeList:Refresh()
        T.ShowPick()
    end
end

-- item names and colours arrived
function T.OnItems()
    if T.makeList then T.makeList:Refresh() end
    if T.pick and T.pick.x then T.ShowPick() end
end

FT.On("FT_QUEUE_CHANGED", function() T.RefreshCart(); if T.pick and T.pick.x then T.ShowPick() end end)
FT.On("FT_CRAFTS_READY", function() if page and page:IsVisible() then T.Refresh() end end)
FT.On("FT_CUSTOMERS_CHANGED", function() if page and page:IsVisible() and state.view == "make" then T.RefreshMake(true) end end)
-- the bags changed (bought, crafted): what's short follows, and the route's held mats
FT.On("BAG_UPDATE_DELAYED", function()
    FT.Debounce("craftBags", 1, function()
        if not (page and page:IsVisible()) then return end
        T.RefreshCart()
        if state.view == "grow" then T.RefreshGrow() elseif T.pick and T.pick.x then T.ShowPick() end
    end)
end)
