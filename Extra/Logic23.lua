-- Wolf: what a recipe's materials cost, in the profession window (Update 131; this file was a spare). A player's
-- feedback: "Auctionator was showing me how much an enchantment would cost in materials, and a little search button
-- when you view it with the auction house open - it made finding enchantment mats really easy."
--   * the Enchanting window (and every other profession's): under the recipe you picked, what its materials cost now
--     (Wolf's prices; a vendor's goods at the vendor's price), and "Search mats" while the auction house is open -
--     it searches them (Auctionator's Shopping tab when it's there, else Wolf's own search: FT.SearchItems)
--   * an enchant's tooltip anywhere (the spell, a chat link): the same cost, one line
-- Nothing pops up and nothing searches on its own: the button is the player's press.
local _, FT = ...
local L = FT.L

local EM = {}
FT.EnchantMats = EM

-- a recipe's materials { { id, n }, ... } from the open window's own API ("craft": Enchanting's window, "trade": the
-- others'); nil when nothing is picked
local API = {
    craft = { sel = "GetCraftSelectionIndex", num = "GetCraftNumReagents", info = "GetCraftReagentInfo", link = "GetCraftReagentItemLink" },
    trade = { sel = "GetTradeSkillSelectionIndex", num = "GetTradeSkillNumReagents", info = "GetTradeSkillReagentInfo", link = "GetTradeSkillReagentItemLink" },
}
function EM.Selected(kind)
    local a = API[kind]
    local sel, num, info, link = a and _G[a.sel], a and _G[a.num], a and _G[a.info], a and _G[a.link]
    if not (sel and num and info and link) then return nil end
    local i = sel()
    if not i or i <= 0 then return nil end
    local out = {}
    for r = 1, num(i) or 0 do
        local _, _, count = info(i, r)
        local id = FT.ItemIDFromLink(link(i, r))
        if id and count then out[#out + 1] = { id, count } end
    end
    return #out > 0 and out or nil
end

-- what a list of materials costs now: total (copper), complete (every one priced), the ones to search (not a vendor's)
function EM.Cost(mats)
    local total, complete, search = 0, true, {}
    for _, m in ipairs(mats or {}) do
        local id, n = m[1], m[2]
        local each = FT.VendorOnly and FT.VendorOnly(id) and FT.VendorBuy and FT.VendorBuy(id) or nil
        if not each then
            each = FT.Price(id)
            search[#search + 1] = id
        end
        if each then total = total + each * n else complete = false end
    end
    return total, complete, search
end

-- an enchant by its spell (FT.ENCHANT_DB: [spell] = { name, material, count, ... }): its materials
function EM.OfSpell(spellID)
    local d = spellID and FT.ENCHANT_DB and FT.ENCHANT_DB[spellID]
    if not d then return nil end
    local out = {}
    for k = 2, #d - 1, 2 do if d[k] and d[k + 1] then out[#out + 1] = { d[k], d[k + 1] } end end
    return #out > 0 and out or nil
end

local function CostText(total, complete)
    return FT.Money(math.floor(total), "short") .. (complete and "" or (" " .. L["(some not priced yet)"]))
end

---------------------------------------------------------------------------
-- The window: one line by the Create button, and the button
---------------------------------------------------------------------------
local strips = {}
local function AtTheHouse()
    return FT.ahOpen or (AuctionHouseFrame and AuctionHouseFrame:IsShown()) or false
end

-- (Update 182) what the picked recipe makes: { item, how many a craft } from the window's API; nil for an enchant
local MADE = {
    craft = { link = "GetCraftItemLink" },
    trade = { link = "GetTradeSkillItemLink", num = "GetTradeSkillNumMade" },
}
function EM.Made(kind)
    local a, sa = MADE[kind], API[kind]
    local sel, link = sa and _G[sa.sel], a and _G[a.link]
    if not (sel and link) then return nil end
    local i = sel()
    if not i or i <= 0 then return nil end
    local id = FT.ItemIDFromLink(link(i))
    if not id then return nil end
    local lo, hi = 1, 1
    if a.num and _G[a.num] then lo, hi = _G[a.num](i) end
    local n = math.floor((((lo or 1) + (hi or lo or 1)) / 2) + 0.5)
    return id, math.max(n, 1)
end

-- (Update 182, Jay: "it should give you the profit of selling something raw vs. crafting with the raw mats it detects
-- you have") the picked recipe as Wolf's craft maths takes it: the window's own materials and what it makes
function EM.Recipe(kind, mats)
    local id, n = EM.Made(kind)
    if not (id and mats) then return nil end
    local reagents, key = {}, { "window", id, n }
    for _, m in ipairs(mats) do
        reagents[#reagents + 1] = { itemID = m[1], qty = m[2] }
        key[#key + 1] = m[1] .. "x" .. m[2]
    end
    return { key = table.concat(key, ":"), output = id, outputQty = n, reagents = reagents, name = FT.Name(id) }
end

-- the two lines: "Materials 4g 20s · you have enough for 12", and with what you carry "Sell raw 47g · crafted 61g ·
-- craft +14g" (green) or "... · sell raw +3g" (red); nothing held: the first line alone
function EM.Lines(kind, mats)
    local total, complete, search = EM.Cost(mats)
    local first = FT.C("dim", L["Materials"] .. ": ") .. CostText(total, complete)
    local r = EM.Recipe(kind, mats)
    local y = r and FT.Craft and FT.Craft.WithYours and FT.Craft.WithYours(r) or nil
    local second
    if y and y.complete then
        if y.n >= 1 then first = first .. FT.C("dim", "  ·  " .. string.format(L["you have enough for %s"], FT.Num(y.n))) end
        second = (y.n >= 1 and "" or FT.C("dim", L["1 with yours"] .. ": "))
            .. FT.C("dim", L["Sell raw"] .. " ") .. FT.Money(math.floor(y.raw), "short")
            .. FT.C("dim", "  ·  " .. L["crafted"] .. " ") .. FT.Money(math.floor(y.crafted), "short")
            .. FT.C("dim", "  ·  ") .. FT.Craft.YoursVerdict(y)
        if #y.buys > 0 then
            local b = y.buys[1]
            second = second .. FT.C("dim", "  ·  " .. string.format(L["buys %s %s"], FT.Num(b[2]), FT.Name(b[1]) or "?")
                .. (#y.buys > 1 and (" +" .. (#y.buys - 1)) or ""))
        end
    end
    return first, second, search, y
end

local function Refresh(kind)
    local s = strips[kind]
    if not (s and s.parent:IsShown()) then return end
    local mats = EM.Selected(kind)
    if not mats then s.text:SetText(""); s.text2:SetText(""); s.go:Hide(); s.mats = nil return end
    local first, second, search = EM.Lines(kind, mats)
    s.mats = search
    s.text:SetText(first)
    s.text2:SetText(second or "")
    s.go:SetShown(AtTheHouse() and #search > 0)
end
EM.Refresh = Refresh

function EM.Attach(kind)
    local parent = kind == "craft" and CraftFrame or TradeSkillFrame
    local create = kind == "craft" and CraftCreateButton or TradeSkillCreateButton
    if not (parent and create) then return nil end
    if strips[kind] and strips[kind].parent == parent then return strips[kind] end
    local s = { parent = parent }
    s.go = FT.UI.Button(parent, L["Search mats"], 10, 22, "default", function()
        if s.mats and #s.mats > 0 then FT.SearchItems(s.mats) end
    end)
    if s.go.FitText then s.go:FitText(12) end
    s.go:SetPoint("RIGHT", create, "LEFT", -6, 0)
    if s.go.SetTip then s.go:SetTip(L["Search mats"], L["Searches this recipe's materials at the auction house (Auctionator's Shopping tab when it's installed)."]) end
    s.go:Hide()
    s.text = FT.UI.Text(parent, 11, "text", "RIGHT")
    s.text:SetPoint("BOTTOMRIGHT", s.go, "TOPRIGHT", 0, 4)
    -- (Update 182) with the materials you carry: sell them raw, or craft (over the materials' line)
    s.text2 = FT.UI.Text(parent, 11, "text", "RIGHT")
    s.text2:SetPoint("BOTTOMRIGHT", s.text, "TOPRIGHT", 0, 3)
    strips[kind] = s
    local setSel = kind == "craft" and "CraftFrame_SetSelection" or "TradeSkillFrame_SetSelection"
    if _G[setSel] then hooksecurefunc(setSel, function() Refresh(kind) end) end
    parent:HookScript("OnShow", function() Refresh(kind) end)
    Refresh(kind)
    return s
end

local function TryAttach()
    if CraftFrame then EM.Attach("craft") end
    if TradeSkillFrame then EM.Attach("trade") end
end
FT.On("ADDON_LOADED", function(name) if name == "Blizzard_CraftUI" or name == "Blizzard_TradeSkillUI" then TryAttach() end end)
FT.On("FT_READY", TryAttach)
FT.On("FT_AH_CHANGED", function() Refresh("craft"); Refresh("trade") end)
FT.On("FT_PRICES_CHANGED", function() Refresh("craft"); Refresh("trade") end)
-- (Update 182) what you carry changed (a craft used the materials, the bank opened): "enough for" and the sums again
-- (only while a window is open: Refresh returns at once otherwise)
FT.On("BAG_UPDATE_DELAYED", function() Refresh("craft"); Refresh("trade") end)

---------------------------------------------------------------------------
-- An enchant's tooltip: its materials' cost
---------------------------------------------------------------------------
local function AddSpell(tt, spellID)
    local mats = EM.OfSpell(spellID)
    if not mats then return end
    local total, complete = EM.Cost(mats)
    if total <= 0 then return end
    tt:AddDoubleLine("|cfff0b90bWolf|r " .. L["materials"], CostText(total, complete), 0.8, 0.82, 0.86, 1, 1, 1)
    tt:Show()
end
EM.AddSpell = AddSpell

FT.On("FT_READY", function()
    local post = TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
    if post and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Spell then
        post(Enum.TooltipDataType.Spell, function(tt, data)
            local id = data and data.id
            if FT.Secret and FT.Secret(id) then return end
            if id and (tt == GameTooltip or tt == ItemRefTooltip) then pcall(AddSpell, tt, id) end
        end)
        return
    end
    for _, tt in ipairs({ GameTooltip, ItemRefTooltip }) do
        if tt and tt.HookScript then
            tt:HookScript("OnTooltipSetSpell", function(self)
                local _, id = self:GetSpell()
                if id then pcall(AddSpell, self, id) end
            end)
        end
    end
end)
