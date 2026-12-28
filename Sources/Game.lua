-- Wolf: what we read from the game ourselves, so it works without Mastercraft too: the recipes of your profession
-- windows, your bags and bank, your mailbox, and what merchants charge.
local ADDON, FT = ...
local L = FT.L

local G = {}
FT.Game = G

---------------------------------------------------------------------------
-- Professions by their English name, from the game's (to put Mastercraft's names and ours together)
---------------------------------------------------------------------------
local PROF_NAMES = {
    Alchemy = { "Alchemy", "Алхимия", "Alchimie", "Alquimia" },
    Blacksmithing = { "Blacksmithing", "Кузнечное дело", "Schmiedekunst" },
    Enchanting = { "Enchanting", "Наложение чар", "Verzauberkunst" },
    Engineering = { "Engineering", "Инженерное дело", "Ingenieurskunst" },
    Leatherworking = { "Leatherworking", "Кожевничество", "Lederverarbeitung" },
    Tailoring = { "Tailoring", "Портняжное дело", "Schneiderei" },
    Cooking = { "Cooking", "Кулинария", "Kochkunst" },
    ["First Aid"] = { "First Aid", "Первая помощь", "Erste Hilfe" },
    -- smelting is mining's window
    Mining = { "Mining", "Горное дело", "Bergbau", "Smelting", "Выплавка металлов", "Verhüttung" },
    Jewelcrafting = { "Jewelcrafting", "Ювелирное дело" },
    Poisons = { "Poisons", "Яды" },
    Inscription = { "Inscription", "Начертание", "Inschriftenkunde" },
    Fishing = { "Fishing", "Рыбная ловля", "Angeln" },
    Skinning = { "Skinning", "Снятие шкур", "Kürschnerei" },
    Herbalism = { "Herbalism", "Травничество", "Kräuterkunde" },
    Lockpicking = { "Lockpicking", "Взлом замков", "Вскрытие замков", "Schlossknacken" },
}
local PROF_EN = {}
for english, names in pairs(PROF_NAMES) do
    for _, name in ipairs(names) do PROF_EN[name] = english end
end

function FT.ProfKey(name)
    if not name then return "?" end
    return PROF_EN[name] or name
end

local function ItemID(link)
    return link and tonumber(link:match("item:(%d+)"))
end

local function Fighting() return InCombatLockdown and InCombatLockdown() end

-- (Update 168, Jay: "I'm not even an enchanter... I don't know why I'm getting spam with this") the character knows
-- Disenchant - every enchanter does, nobody else: the game's own answer (true or false), nil when this client can't say
local DISENCHANT = 13262
function FT.KnowsDisenchant()
    for _, fn in ipairs({ IsPlayerSpell, IsSpellKnown }) do
        if fn then
            local ok, v = pcall(fn, DISENCHANT)
            if ok and v ~= nil then return v and true or false end
        end
    end
    return nil
end
local function IsEnchanting(prof) return prof and FT.ProfKey and FT.ProfKey(prof) == "Enchanting" end
-- the character is an enchanter: Disenchant known, or the game's professions list (GetProfessions) or an open Skills
-- tab shows Enchanting - any one is enough. false only when Disenchant is unknown and neither shows it; nil: can't say
function FT.IsEnchanter()
    local knows = FT.KnowsDisenchant()
    if knows then return true end
    if GetProfessions and GetProfessionInfo then
        local ok, a, b = pcall(GetProfessions)
        for _, i in ipairs(ok and { a, b } or {}) do
            local ok2, name, _, _, _, _, _, line = pcall(GetProfessionInfo, i)
            if ok2 and (line == 333 or IsEnchanting(name)) then return true end
        end
    end
    if GetNumSkillLines and GetSkillLineInfo then
        for i = 1, GetNumSkillLines() do
            local name, header = GetSkillLineInfo(i)
            if not header and IsEnchanting(name) then return true end
        end
    end
    return knows
end

-- the player really has this profession (another player's linked window must not be saved as ours). A collapsed
-- header on the Skills tab hides its lines from the game's list: then we can't tell, and say yes.
local function HasSkill(name)
    -- (Update 168) Enchanting: Disenchant says, whatever the Skills tab shows (a collapsed header there made it "yes",
    -- and another player's enchanting window was kept as yours)
    if IsEnchanting(name) then
        local is = FT.IsEnchanter()
        if is ~= nil then return is end
    end
    if not (name and GetNumSkillLines and GetSkillLineInfo) then return true end
    local hidden = false
    for i = 1, GetNumSkillLines() do
        local line, header, open = GetSkillLineInfo(i)
        if header then
            hidden = hidden or not open
        elseif line == name then
            return true
        end
    end
    return hidden
end

---------------------------------------------------------------------------
-- Recipes, as each window gives them: { name, icon, output, outputQty, diff, reagents = { { itemID, qty } },
-- cooldown, incomplete, id (the modern window's) }. FT.db.recipes[character][profession] = { scanned, list, name }
---------------------------------------------------------------------------
-- What a list of recipes is, to tell whether a reading changed anything: every craft has the game send "recipes
-- updated" (the counts you can make changed), and working out every craft's profit again each time was the lag
-- while crafting. Cooldowns and those counts don't count; a new recipe, a reagent, a colour (skill-ups) do.
local function Fingerprint(list)
    local each = {}
    for _, r in ipairs(list or {}) do
        if type(r) == "table" then
            local reagents = {}
            for _, g in ipairs(r.reagents or {}) do reagents[#reagents + 1] = tostring(g.itemID) .. "x" .. tostring(g.qty) end
            each[#each + 1] = ("%s:%s:%s:%s:%s"):format(tostring(r.output), tostring(r.name), tostring(r.outputQty),
                tostring(r.diff), table.concat(reagents, ","))
        end
    end
    table.sort(each)
    return table.concat(each, ";")
end

local function RecipeKey(r) return tostring(r.output) .. ":" .. tostring(r.name) end

-- A window's recipes, kept for this character. complete: every recipe learned (the modern window gives them all,
-- whatever it shows). The classic windows give what they show: a search or "have materials" shows a part, so the
-- recipes read before are kept (one learned isn't lost - the poisons vanished that way once).
local function Keep(prof, list, complete)
    if not (FT.charKey and prof and list and #list > 0) then return end
    local mine = FT.db.recipes[FT.charKey] or {}
    FT.db.recipes[FT.charKey] = mine
    local key = FT.ProfKey(prof)
    local before = type(mine[key]) == "table" and mine[key] or nil
    local kept = 0
    if not complete and before and type(before.list) == "table" then
        local read = {}
        for _, r in ipairs(list) do read[RecipeKey(r)] = true end
        for _, r in ipairs(before.list) do
            if type(r) == "table" and not read[RecipeKey(r)] then
                list[#list + 1] = r
                kept = kept + 1
            end
        end
    end
    local same = before ~= nil and Fingerprint(before.list) == Fingerprint(list)
    mine[key] = { scanned = time(), list = list, name = prof }
    FT.Debug("recipes:", prof, #list - kept, "read,", kept, "kept from before", same and "(unchanged)" or "")
    if not same then FT.Debounce("recipesChanged", 0.5, function() FT.Fire("FT_RECIPES_CHANGED") end) end
end

local function NewRecipe(name, kind, link, icon)
    return { name = name, diff = kind, output = ItemID(link), icon = icon, outputQty = 1, reagents = {} }
end

-- a classic window's reagents of one recipe: qtyOf(j) its count, linkOf(j) its item; one the game hasn't loaded
-- yet leaves the recipe incomplete, and the window is read again in a moment
local function AddReagents(r, n, qtyOf, linkOf)
    for j = 1, n do
        local qty = qtyOf(j)
        local id = ItemID(linkOf(j))
        if id then
            r.reagents[#r.reagents + 1] = { itemID = id, qty = qty or 1 }
        else
            r.incomplete = true
            G.retry = true
        end
    end
end

local function NoteSkill(prof, rank)
    if FT.Craft and FT.Craft.NoteSkill then FT.Craft.NoteSkill(prof, rank) end
end

-- (Update 105) what a recipe needs to be made at (anvil, forge...): FT.db.recipeNeeds[name] = { "Anvil", ... }
local function NoteNeeds(name, needs)
    FT.db.recipeNeeds = FT.db.recipeNeeds or {}
    FT.db.recipeNeeds[name] = needs
end

-- the classic window's tools: name, have, name, have...
local function ToolNames(...)
    local names = {}
    for k = 1, select("#", ...), 2 do
        local tool = select(k, ...)
        if type(tool) == "string" and tool ~= "" then names[#names + 1] = tool end
    end
    return names
end

local function ReadTradeClassic()
    if not (GetTradeSkillLine and GetNumTradeSkills) then return end
    if IsTradeSkillLinked and IsTradeSkillLinked() then return end
    local prof, rank = GetTradeSkillLine()
    if not prof or prof == "UNKNOWN" or not HasSkill(prof) then return end
    NoteSkill(prof, rank) -- (82.1) the window says your skill: kept, whatever the Skills tab shows
    local list = {}
    for i = 1, GetNumTradeSkills() do
        local name, kind = GetTradeSkillInfo(i)
        if name and kind ~= "header" and kind ~= "subheader" then
            local r = NewRecipe(name, kind, GetTradeSkillItemLink(i), GetTradeSkillIcon and GetTradeSkillIcon(i))
            if GetTradeSkillNumMade then
                local lo, hi = GetTradeSkillNumMade(i)
                r.outputQty = math.max(1, ((lo or 1) + (hi or lo or 1)) / 2)
            end
            if GetTradeSkillCooldown then r.cooldown = GetTradeSkillCooldown(i) end
            if GetTradeSkillTools then NoteNeeds(name, ToolNames(GetTradeSkillTools(i))) end
            -- (Update 74) a cooldown craft: when it's ready again (none left: ready now)
            if FT.Craft and FT.Craft.NoteCooldown then FT.Craft.NoteCooldown(r, r.cooldown) end
            AddReagents(r, GetTradeSkillNumReagents(i),
                function(j) return (select(3, GetTradeSkillReagentInfo(i, j))) end,
                function(j) return GetTradeSkillReagentItemLink(i, j) end)
            list[#list + 1] = r
        end
    end
    Keep(prof, list)
end

-- the classic enchanting window
local function ReadCraftClassic()
    if not (GetCraftDisplaySkillLine and GetNumCrafts) then return end
    local prof = GetCraftDisplaySkillLine()
    if not prof or not HasSkill(prof) then return end
    local list = {}
    for i = 1, GetNumCrafts() do
        local name, _, kind = GetCraftInfo(i)
        if name and kind ~= "header" then
            local r = NewRecipe(name, kind, GetCraftItemLink and GetCraftItemLink(i), GetCraftIcon and GetCraftIcon(i))
            AddReagents(r, GetCraftNumReagents(i),
                function(j) return (select(3, GetCraftReagentInfo(i, j))) end,
                function(j) return GetCraftReagentItemLink(i, j) end)
            list[#list + 1] = r
        end
    end
    Keep(prof, list)
end

-- Switching windows, the game names the new profession while still listing the last one's recipes for a moment
-- (Mastercraft's author saw it too): kept under the new name they replaced its recipes, and the last profession's
-- were gone on the next read (poisons, 18 Nov 2026). True: read again in a moment (five times at most).
local function StillTheLast(T, ids, prof)
    if not (T.GetProfessionInfoByRecipeID and ids[1]) then return false end
    local ok, info = pcall(T.GetProfessionInfoByRecipeID, ids[1])
    if not (ok and type(info) == "table") then return false end
    local named, same = false, false
    for _, n in ipairs({ info.professionName or "", info.parentProfessionName or "" }) do
        if type(n) == "string" and n ~= "" then
            named = true
            same = same or n == prof or n:find(prof, 1, true) ~= nil or prof:find(n, 1, true) ~= nil
        end
    end
    if not named or same then return false end
    G.mismatch = (G.mismatch or 0) + 1
    FT.Debug("recipes: the window is", prof, "but its recipes are still", tostring(info.professionName),
        "- read again", G.mismatch <= 5 and "in a moment" or "no more")
    if G.mismatch <= 5 then G.retry = true end
    return true
end

-- (Update 105, Jay: "if a craft requires an anvil or forge or something else, it should have it next to the Make
-- button") what each of the window's recipes needs, learned or not - kept for every character of yours
local function ReadRequirements(T, ids)
    if not T.GetRecipeRequirements then return end
    for _, id in ipairs(ids) do
        local okInfo, info = pcall(T.GetRecipeInfo, id)
        local okReqs, reqs = pcall(T.GetRecipeRequirements, id)
        if okInfo and info and info.name and okReqs and type(reqs) == "table" then
            local names = {}
            for _, req in ipairs(reqs) do
                if type(req) == "table" and req.name and req.name ~= "" then names[#names + 1] = req.name end
            end
            NoteNeeds(info.name, names)
        end
    end
end

-- the profession of the modern window that's open (nil: none, or not this client's window), and what it says
local function WindowProfession(T)
    local base = T.GetBaseProfessionInfo and T.GetBaseProfessionInfo()
    local prof = base and base.professionName
    if prof == "" then prof = nil end
    return prof, base
end

-- a modern recipe's schematic, and its reagents: each slot's first, { itemID, qty, required }
local function Schematic(T, id)
    local s = T.GetRecipeSchematic and T.GetRecipeSchematic(id, false)
    local slots = {}
    for _, slot in ipairs(s and s.reagentSlotSchematics or {}) do
        local first = slot.reagents and slot.reagents[1]
        if first and first.itemID then
            slots[#slots + 1] = { itemID = first.itemID, qty = slot.quantityRequired or 1, required = slot.required ~= false }
        end
    end
    return s, slots
end

-- a learned recipe of the modern window
local function ModernRecipe(T, id, info)
    local r = { id = id, name = info.name, icon = info.icon, reagents = {}, outputQty = 1 }
    local s, slots = Schematic(T, id)
    if not s then return r end
    r.output = s.outputItemID
    if s.quantityMin and s.quantityMin > 0 then r.outputQty = (s.quantityMin + (s.quantityMax or s.quantityMin)) / 2 end
    for _, g in ipairs(slots) do r.reagents[#r.reagents + 1] = { itemID = g.itemID, qty = g.qty } end
    return r
end

-- the modern window (Forever's): true when it was this client's window (read, or rightly left alone)
local function ReadTradeModern()
    local T = C_TradeSkillUI
    if not (T and T.GetAllRecipeIDs and T.GetRecipeInfo) then return false end
    if (T.IsTradeSkillLinked and T.IsTradeSkillLinked()) or (T.IsTradeSkillGuild and T.IsTradeSkillGuild()) then return true end
    local prof, base = WindowProfession(T)
    if not prof then return false end -- not this client's window: the classic calls read it
    -- (Update 168) someone else's enchanting (no Disenchant here): left alone, as a linked window is
    if IsEnchanting(prof) and FT.IsEnchanter() == false then return true end
    local child = T.GetChildProfessionInfo and T.GetChildProfessionInfo()
    local childRank = type(child) == "table" and child.skillLevel
    NoteSkill(prof, (childRank and childRank > 0) and childRank or base.skillLevel)
    local ids = T.GetAllRecipeIDs() or {}
    if StillTheLast(T, ids, prof) then return true end
    G.mismatch = 0
    ReadRequirements(T, ids)
    local list = {}
    for _, id in ipairs(ids) do
        local info = T.GetRecipeInfo(id)
        if info and info.learned then list[#list + 1] = ModernRecipe(T, id, info) end
    end
    FT.Debug("recipes: window", prof, "-", #ids, "recipes listed,", #list, "learned")
    if #list == 0 then return false end
    Keep(prof, list, true)
    return true
end

-- (Update 168) enchanting saved on a character that isn't an enchanter (another player's window, before 168): dropped
-- once the game can say, a few seconds after login - its recipes, and the skill Craft and disenchanting read
function FT.DropStrayEnchanting()
    if FT.IsEnchanter() ~= false or not (FT.charKey and FT.db) then return false end
    local mine = FT.db.recipes and FT.db.recipes[FT.charKey]
    local key = FT.ProfKey("Enchanting")
    local c = FT.db.chars and FT.db.chars[FT.charKey]
    local had = mine and (mine[key] or mine.Enchanting)
    local skill = c and ((type(c.profs) == "table" and c.profs.Enchanting) or c.enchanting)
    if not (had or skill) then return false end
    if mine then mine[key], mine.Enchanting = nil, nil end
    if c then
        if type(c.profs) == "table" then c.profs.Enchanting = nil end
        c.enchanting = nil
    end
    FT.Debug("enchanting dropped from", FT.charKey, "- not an enchanter")
    FT.Fire("FT_RECIPES_CHANGED")
    return true
end
local cleaned
FT.On("PLAYER_ENTERING_WORLD", function()
    if cleaned then return end
    cleaned = true
    C_Timer.After(10, FT.DropStrayEnchanting)
end)

local function ReadTrade()
    G.retry = false
    local ok, done = pcall(ReadTradeModern)
    if not ok or not done then pcall(ReadTradeClassic) end
    if G.retry then FT.Debounce("tradeRetry", 2, ReadTrade) end
end

local function ReadCraft()
    G.retry = false
    pcall(ReadCraftClassic)
    if G.retry then FT.Debounce("craftRetry", 2, ReadCraft) end
end

---------------------------------------------------------------------------
-- Open a recipe in the game's profession window
---------------------------------------------------------------------------
local pending -- { name, at }: chosen as soon as a classic profession window opens
local function Pend(name) pending = { name = name, at = GetTime() } end

-- the classic windows that are open (trade skills, then enchanting), each with how to read, pick and show a line
local function ClassicWindows()
    local open = {}
    if TradeSkillFrame and TradeSkillFrame:IsShown() and GetNumTradeSkills and GetTradeSkillInfo then
        open[#open + 1] = { kind = "trade", count = GetNumTradeSkills, line = GetTradeSkillInfo,
            setSelection = TradeSkillFrame_SetSelection, select = SelectTradeSkill, update = TradeSkillFrame_Update,
            expand = ExpandTradeSkillSubClass, scroll = TradeSkillListScrollFrame, shown = TRADE_SKILLS_DISPLAYED,
            height = TRADE_SKILL_HEIGHT }
    end
    if CraftFrame and CraftFrame:IsShown() and GetNumCrafts and GetCraftInfo then
        open[#open + 1] = { kind = "craft", count = GetNumCrafts,
            line = function(i)
                local name, _, kind, avail = GetCraftInfo(i)
                return name, kind, avail
            end,
            setSelection = CraftFrame_SetSelection, select = SelectCraft, update = CraftFrame_Update,
            expand = ExpandCraftSkillLine, scroll = CraftListScrollFrame, shown = CRAFTS_DISPLAYED, height = CRAFT_SKILL_HEIGHT }
    end
    return open
end

-- the line of a recipe in a classic window: its index and how many the bags make
local function LineOf(w, name)
    for i = 1, w.count() do
        local lineName, kind, avail = w.line(i)
        if lineName == name and kind ~= "header" and kind ~= "subheader" then return i, avail or 0 end
    end
end

-- a classic window's list scrolled so that line i shows
local function ScrollTo(w, i, n)
    if not (w.scroll and FauxScrollFrame_SetOffset) then return end
    local offset = math.max(0, math.min(i - 1, n - (w.shown or 8)))
    pcall(FauxScrollFrame_SetOffset, w.scroll, offset)
    local bar = w.scroll.ScrollBar or _G[(w.scroll:GetName() or "") .. "ScrollBar"]
    if bar and bar.SetValue then pcall(bar.SetValue, bar, offset * (w.height or 16)) end
end

local function PickIn(w, name)
    if w.expand then pcall(w.expand, 0) end
    local i = LineOf(w, name)
    if not i then return false end
    if w.setSelection then pcall(w.setSelection, i) elseif w.select then pcall(w.select, i) end
    ScrollTo(w, i, w.count())
    if w.update then pcall(w.update) end
    return true
end

local function SelectPending()
    if not pending or GetTime() - pending.at > 120 then return false end
    for _, w in ipairs(ClassicWindows()) do
        if PickIn(w, pending.name) then
            pending = nil
            return true
        end
    end
    return false
end

---------------------------------------------------------------------------
-- (Update 101, Jay: "if someone in the crafting section clicks a step to make x amount of an item, clicking it would
-- make their character start crafting it") Make: one click, one batch - what the game's own Create All does. With the
-- profession's window open at it: crafted (as many as the bags make, up to the step's count). Closed: the game opens a
-- profession only from a click on its own kind of button (FT.MakeOver: one, laid over the card's Make under the
-- mouse, out of a fight), then the recipe is picked there and the next click makes them. Enchanting's window makes
-- one a click (Classic's has no Create All). Where Forever refuses the call: the recipe stays picked, Create All is yours.
---------------------------------------------------------------------------
local PROF_SPELL = { Alchemy = 2259, Blacksmithing = 2018, Cooking = 2550, Enchanting = 7411, Engineering = 4036,
    ["First Aid"] = 3273, Leatherworking = 2108, Tailoring = 3908, Mining = 2656 }
-- the spell that opens a profession's window, by its name in your game's language (nil: not one Wolf knows)
function FT.ProfSpell(prof)
    local id = PROF_SPELL[prof]
    if not id then return nil end
    -- (Update 163) Forever has no GetSpellInfo (C_Spell's since 1.60.1): this was nil there, and "Make the next
    -- leveling step" couldn't open a profession's window
    if C_Spell and C_Spell.GetSpellName then
        local ok, name = pcall(C_Spell.GetSpellName, id)
        if ok and type(name) == "string" then return name end
    end
    if GetSpellInfo then return (GetSpellInfo(id)) end
    return nil
end

-- (Update 102, Jay: "he's clicking the button but it's not working even with the profession window open") Forever's
-- profession window is the modern one (C_TradeSkillUI, recipe ids - what Wolf reads your recipes with): the recipe is
-- found there first, made with CraftRecipe. Update 101 knew only the classic window's calls.
-- a recipe's id by its name: your characters' read recipes (this one's first)
local function RecipeID(name)
    local all = FT.db and FT.db.recipes
    if not (name and type(all) == "table") then return nil end
    for _, key in ipairs({ FT.charKey or "" }) do
        for _, data in pairs(type(all[key]) == "table" and all[key] or {}) do
            for _, x in ipairs(type(data) == "table" and data.list or {}) do
                if x.name == name and x.id then return x.id end
            end
        end
    end
    return nil
end
-- how many the bags make of a modern recipe (its schematic: each slot's first reagent)
local function CanMake(T, id)
    local s, slots = Schematic(T, id)
    if not (s and s.reagentSlotSchematics) then return nil end
    local can
    for _, g in ipairs(slots) do
        if g.qty > 0 and g.required then
            local enough = math.floor(((GetItemCount and GetItemCount(g.itemID)) or 0) / g.qty)
            can = math.min(can or enough, enough)
        end
    end
    return can
end
local function FindModern(name)
    local T = C_TradeSkillUI
    if not (T and T.GetAllRecipeIDs and T.GetRecipeInfo) then return nil end
    local shown = (ProfessionsFrame and ProfessionsFrame:IsShown()) or (TradeSkillFrame and TradeSkillFrame:IsShown())
    if not shown then return nil end
    if not WindowProfession(T) then return nil end
    for _, id in ipairs(T.GetAllRecipeIDs() or {}) do
        local info = T.GetRecipeInfo(id)
        if info and info.learned and info.name == name then
            -- (Update 103, Jay: "it prompts him to get the materials but even when he has it, it doesn't do anything")
            -- Forever's window says 0 it can make with them in the bags: the bags counted too, the higher kept;
            -- nil when neither knows (the game is asked anyway: it says what's missing)
            local a, b = tonumber(info.numAvailable), CanMake(T, id)
            local avail = math.max(a or 0, b or 0)
            if avail == 0 then avail = nil end
            return "modern", id, avail
        end
    end
    return nil
end

-- the recipe in an open window: "modern", "trade" or "craft", its id or index, how many the bags make (nil: not in
-- an open one)
local function Find(name)
    if not name then return nil end
    local kind, id, avail = FindModern(name)
    if kind then return kind, id, avail end
    for _, w in ipairs(ClassicWindows()) do
        local i, n = LineOf(w, name)
        if i then return w.kind, i, n end
    end
    return nil
end

-- r: { name, prof, id }; n: how many. "made" (started), "picked" (in the window, not started: no materials, or the
-- game refused), "closed" (its window isn't open: chosen as soon as it is), "fight"
local makeWant -- { name, n, at }: what the click that opened the window was for
function FT.MakeInGame(r, n)
    if not (r and r.name) then return nil end
    if Fighting() then
        FT.Print(L["Not during a fight."])
        return "fight"
    end
    n = math.max(1, math.floor(tonumber(n) or 1))
    local kind, i, avail = Find(r.name)
    if not kind then
        makeWant = { name = r.name, n = n, at = GetTime() }
        Pend(r.name)
        return "closed"
    end
    makeWant = nil
    Pend(r.name)
    if kind == "modern" then
        pending = nil
        if C_TradeSkillUI.OpenRecipe then pcall(C_TradeSkillUI.OpenRecipe, i) end -- (picked in the window)
    else
        SelectPending()
    end
    local name = L[r.name] or r.name
    if kind ~= "modern" and (avail or 0) <= 0 then
        FT.Print(string.format(L["No materials for %s in your bags: it's picked in the window."], name))
        return "picked"
    end
    -- (Update 103) the modern window: capped where a count says how many; none does - the n asked, and the game
    -- says what's missing if anything is
    local k = avail and avail > 0 and math.min(n, avail) or n
    local ok
    if kind == "modern" then
        ok = C_TradeSkillUI.CraftRecipe and pcall(C_TradeSkillUI.CraftRecipe, i, k)
    elseif kind == "trade" then
        ok = DoTradeSkill and pcall(DoTradeSkill, i, k)
    else
        k = 1
        ok = DoCraft and pcall(DoCraft, i)
    end
    if not ok then
        FT.Print(string.format(L["%s is picked in the window: press Create All."], name))
        return "picked"
    end
    if kind == "craft" then
        FT.Print(string.format(L["Making 1 %s (enchanting makes one a click)."], name))
    elseif k < n then
        FT.Print(string.format(L["Making %d %s: your bags have the materials for %d of %d."], k, name, k, n))
    else
        FT.Print(string.format(L["Making %d %s."], k, name))
    end
    return "made", k
end

-- the window opened by a Make click: its recipe picked, and the next click makes them
local function Opened()
    if not makeWant or GetTime() - makeWant.at > 120 then return end
    local w = makeWant
    makeWant = nil
    local kind, id = Find(w.name)
    if kind then
        if kind == "modern" then
            if C_TradeSkillUI.OpenRecipe then pcall(C_TradeSkillUI.OpenRecipe, id) end
        else
            Pend(w.name)
            SelectPending()
        end
        FT.Print(string.format(L["%s is picked: click Make again to start the %d."], L[w.name] or w.name, w.n))
    end
end
FT.On("TRADE_SKILL_SHOW", function() C_Timer.After(0.35, Opened) end)
FT.On("CRAFT_SHOW", function() C_Timer.After(0.35, Opened) end)

-- The one button the game opens a profession from (a secure button, made once at load): laid over the Make under the
-- mouse - out of a fight only, as the game wants - with what it makes. Its click: the window open at the recipe, it
-- makes them (no spell cast); else it casts the profession's spell, which opens the window.
local over
local function Over()
    if over or not CreateFrame or Fighting() then return over end
    local ok, b = pcall(CreateFrame, "Button", "WolfMakeButton", UIParent, "SecureActionButtonTemplate")
    if not ok or not b then return nil end
    over = b
    b:RegisterForClicks("LeftButtonUp", "LeftButtonDown")
    b:Hide()
    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetAllPoints()
    b.hl:SetColorTexture(1, 0.82, 0.3, 0.18)
    -- (Update 102) registered for the press and the release (the game acts on the one its key-down setting says), so
    -- what Wolf does itself happens once a click: the second of a pair does nothing
    b:SetScript("PreClick", function(self)
        if Fighting() then return end
        -- (Update 104) a recipe in your bags to learn: the click uses it (the game's own item use)
        if self.use then
            self:SetAttribute("type", "item")
            self:SetAttribute("item", "item:" .. self.use)
            return
        end
        local w = self.make
        if not w then self:SetAttribute("type", nil); return end
        local now = GetTime()
        local again = self.lastPre and now - self.lastPre < 0.4
        if again then return end -- (the attributes the first set stay: the game's action is the same)
        self.lastPre = now
        if Find(w.r.name) then
            -- open at it: made here, the click casts nothing
            self:SetAttribute("type", nil)
            FT.MakeInGame(w.r, w.n)
            return
        end
        -- closed: a modern window opens at a recipe you've read (its id), no spell to cast
        local id = RecipeID(w.r.name) or w.r.id
        local T = C_TradeSkillUI
        if id and T and T.OpenRecipe and T.GetAllRecipeIDs and pcall(T.OpenRecipe, id) then
            self:SetAttribute("type", nil)
            FT.MakeInGame(w.r, w.n) -- ("closed": remembered, picked and said when the window opens)
            return
        end
        local spell = FT.ProfSpell(w.r.prof)
        if spell then
            self:SetAttribute("type", "spell")
            self:SetAttribute("spell", spell)
            FT.MakeInGame(w.r, w.n)
        else
            self:SetAttribute("type", nil)
            FT.OpenRecipeInGame(w.r)
        end
    end)
    b:SetScript("OnLeave", function(self)
        if self.under and self.under:GetScript("OnLeave") then pcall(self.under:GetScript("OnLeave"), self.under) end
        GameTooltip:Hide()
        if not Fighting() then self:ClearAllPoints(); self:Hide() end
    end)
    b:SetScript("OnEnter", function(self)
        if self.use then
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine(string.format(L["Learn %s"], FT.ItemText(self.use)), 1, 0.82, 0)
            GameTooltip:AddLine(L["Click: your character learns it from the recipe in your bags."], 0.85, 0.87, 0.9, true)
            GameTooltip:Show()
            return
        end
        local w = self.make
        if not w then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(string.format(L["Make %d %s"], w.n, L[w.r.name] or w.r.name), 1, 0.82, 0)
        GameTooltip:AddLine(Find(w.r.name) and L["Click: your character starts making them (as many as your bags have materials for)."]
            or L["Click: opens the profession at it. Click again to start making them."], 0.85, 0.87, 0.9, true)
        GameTooltip:Show()
    end)
    return b
end
FT.On("PLAYER_LOGIN", function() C_Timer.After(1, Over) end)

-- lay the button over `under` (a card's Make) for recipe r, n of it. Out of a fight; in one, the card's own button
-- says so
function FT.MakeOver(under, r, n)
    if not (under and r) or Fighting() then return false end
    local b = Over()
    if not b then return false end
    b.make, b.use, b.under = { r = r, n = n }, nil, under
    b:ClearAllPoints()
    b:SetAllPoints(under)
    b:SetFrameStrata(under:GetFrameStrata())
    b:SetFrameLevel((under:GetFrameLevel() or 1) + 5)
    b:Show()
    if b:GetScript("OnEnter") then b:GetScript("OnEnter")(b) end
    return true
end
FT.On("PLAYER_REGEN_DISABLED", function() if over then over:Hide() end end)

-- (Update 104) the same button over a Learn it: the click uses the recipe item `id` from your bags
function FT.UseOver(under, id)
    if not (under and id) or Fighting() then return false end
    local b = Over()
    if not b then return false end
    b.make, b.use, b.under = nil, id, under
    b:ClearAllPoints()
    b:SetAllPoints(under)
    b:SetFrameStrata(under:GetFrameStrata())
    b:SetFrameLevel((under:GetFrameLevel() or 1) + 5)
    b:Show()
    if b:GetScript("OnEnter") then b:GetScript("OnEnter")(b) end
    return true
end

-- (Update 105) what a recipe needs to be made at: read from a profession window (any of your characters'), else
-- what's sure without it - cooking at a fire, smelting at a forge - and the guide's own words (a Loom, a Moonwell)
local SURE = { Cooking = { L["a cooking fire"] }, Mining = { L["a forge"] }, Smelting = { L["a forge"] } }
function FT.CraftNeeds(name, prof, how)
    local read = FT.db and FT.db.recipeNeeds and name and FT.db.recipeNeeds[name]
    if read then return read end
    local out = {}
    for _, n in ipairs(SURE[prof] or {}) do out[#out + 1] = n end
    local h = type(how) == "string" and how or ""
    for w in h:gmatch("needs an? ([%a' ]+)") do out[#out + 1] = w end
    return out
end
function FT.CraftNeedsText(name, prof, how)
    local n = FT.CraftNeeds(name, prof, how)
    if not n[1] then return nil end
    return string.format(L["at: %s"], table.concat(n, ", "))
end

-- r: a recipe of FT.Craft. The modern profession window opens right at it; the classic one has it chosen
-- when it is open or as soon as you open it (the game lets only you open a profession)
function FT.OpenRecipeInGame(r)
    if not r then return false end
    if Fighting() then
        FT.Print(L["Not during a fight."])
        return false
    end
    local T = C_TradeSkillUI
    -- (Update 105) a route step has no id of its own: the one read from your window by its name
    local id = r.id or RecipeID(r.name)
    if id and T and T.OpenRecipe and pcall(T.OpenRecipe, id) then return true end
    Pend(r.name)
    if SelectPending() then return true end
    FT.Print(string.format(L["Open the %s window: the recipe is chosen there by itself."], L[r.prof] or r.prof))
    return false
end

FT.On("TRADE_SKILL_SHOW", function() C_Timer.After(0.3, SelectPending) end)
FT.On("CRAFT_SHOW", function() C_Timer.After(0.3, SelectPending) end)

FT.On("TRADE_SKILL_SHOW", function() C_Timer.After(0.5, ReadTrade) end)
FT.On("TRADE_SKILL_UPDATE", function() FT.Debounce("tradeScan", 0.6, ReadTrade) end)
FT.On("TRADE_SKILL_LIST_UPDATE", function() FT.Debounce("tradeScan", 0.6, ReadTrade) end)
FT.On("CRAFT_SHOW", function() C_Timer.After(0.5, ReadCraft) end)
FT.On("CRAFT_UPDATE", function() FT.Debounce("craftScan", 0.6, ReadCraft) end)

---------------------------------------------------------------------------
-- Bags and bank
---------------------------------------------------------------------------
local Container = C_Container
local NumSlots = (Container and Container.GetContainerNumSlots) or GetContainerNumSlots
local GetItem = (C_Item and C_Item.GetItemInfo) or GetItemInfo

-- what's in a slot: itemID, count, bound (nil: ask the item), link
local function SlotInfo(bag, slot)
    if Container and Container.GetContainerItemInfo then
        local info = Container.GetContainerItemInfo(bag, slot)
        if not info then return nil end
        return info.itemID, info.stackCount or 1, info.isBound, info.hyperlink
    end
    if GetContainerItemInfo then
        local _, count, _, _, _, _, link, _, _, itemID = GetContainerItemInfo(bag, slot)
        return itemID or ItemID(link), count or 1, nil, link
    end
end

-- the game's handle on a slot's item, for the questions only it answers (nil: this client has none)
local function Located(bag, slot)
    if not (C_Item and ItemLocation and ItemLocation.CreateFromBagAndSlot) then return nil end
    local ok, where = pcall(ItemLocation.CreateFromBagAndSlot, ItemLocation, bag, slot)
    if ok then return where end
end

local function Bound(bag, slot, said)
    if said ~= nil then return said end
    local where = C_Item and C_Item.IsBound and Located(bag, slot)
    if not where then return false end
    local ok, bound = pcall(C_Item.IsBound, where)
    return ok and bound or false
end

-- every filled slot of the bags listed: fn(bag, slot, id, count, bound, link)
local function EachSlot(bags, fn)
    for _, bag in ipairs(bags) do
        for slot = 1, NumSlots and NumSlots(bag) or 0 do
            local id, count, bound, link = SlotInfo(bag, slot)
            if id then fn(bag, slot, id, count, Bound(bag, slot, bound), link) end
        end
    end
end

-- what the bags listed hold: counts by item (unbound), and the bound items
local function Holdings(bags)
    local counts, bound = {}, {}
    EachSlot(bags, function(_, _, id, count, isBound)
        if isBound then
            bound[id] = true
        else
            counts[id] = (counts[id] or 0) + count
        end
    end)
    return counts, bound
end

local function MyInv()
    local inv = FT.db.inv[FT.charKey] or {}
    FT.db.inv[FT.charKey] = inv
    return inv
end

local function Numbers(from, to, out)
    out = out or {}
    for n = from, to do out[#out + 1] = n end
    return out
end

-- (Update 161, Jay: "it's showing 2 Arcanite Bars I don't have") Forever isn't Classic: it has five bags you carry
-- (0 to 5 - the game says how many, NUM_TOTAL_EQUIPPED_BAG_SLOTS), -1 is its keyring, and its bank is the tabs you
-- bought (6 and up; the game lists them at the banker). Wolf read Classic's numbers: bag 5 as bank (frozen at your last
-- visit, what you sold from it still counted), the keyring as bank, and never a bank tab past the fifth. The old
-- numbers stay only for a game that still has them (BANK_CONTAINER). One list for every reader (Holdings, Sell, the
-- reputation bank list), so they can't drift apart again.
local FOREVER_TABS = 9
function FT.BagIDs()
    return Numbers(0, tonumber(NUM_TOTAL_EQUIPPED_BAG_SLOTS) or tonumber(NUM_BAG_SLOTS) or 4)
end
function FT.BankIDs()
    if BANK_CONTAINER then
        local first = (tonumber(NUM_BAG_SLOTS) or 4) + 1
        return Numbers(first, first + (tonumber(NUM_BANKBAGSLOTS) or 6) - 1, { BANK_CONTAINER })
    end
    local out = {}
    -- the tabs you bought, as the banker says (nil away from it)
    local fetch = C_Bank and C_Bank.FetchPurchasedBankTabData
    local ok, tabs = false, nil
    if fetch then ok, tabs = pcall(fetch, (Enum and Enum.BankType and tonumber(rawget(Enum.BankType, "Character"))) or 0) end
    if ok and type(tabs) == "table" and #tabs > 0 then
        for _, t in ipairs(tabs) do
            if type(t) == "table" and tonumber(t.ID) then out[#out + 1] = tonumber(t.ID) end
        end
        if #out > 0 then return out end
    end
    -- else the tab numbers themselves (the ones with slots are yours)
    local index = Enum and rawget(Enum, "BagIndex")
    local first = (index and tonumber(rawget(index, "CharacterBankTab_1")))
        or ((tonumber(NUM_TOTAL_EQUIPPED_BAG_SLOTS) or 5) + 1)
    for b = first, first + FOREVER_TABS - 1 do
        if NumSlots and (NumSlots(b) or 0) > 0 then out[#out + 1] = b end
    end
    return out
end
local function Bags() return FT.BagIDs() end
local function BankBags() return FT.BankIDs() end

-- one item's own id in the game (another copy of it, another version of it, has its own)
local function ItemGUID(bag, slot)
    if not (C_Item and C_Item.GetItemGUID) then return nil end
    local where = Located(bag, slot)
    if not where then return nil end
    local ok, guid = pcall(C_Item.GetItemGUID, where)
    if ok then return guid end
end

-- What this character carries that the auction house could take (unbound): goods that stack one entry per item
-- (all its stacks together), anything else one entry per slot.
-- { id, count, gear, bag, slot (its first), link, guid (gear), slots = { { bag, slot, count }, ... } }
function FT.BagItems()
    local out, stacked = {}, {}
    EachSlot(Bags(), function(bag, slot, id, count, bound, link)
        if bound then return end
        if select(8, GetItem(id)) == 1 then
            out[#out + 1] = { id = id, count = 1, gear = true, bag = bag, slot = slot, link = link,
                guid = ItemGUID(bag, slot), slots = { { bag, slot, 1 } } }
            return
        end
        local e = stacked[id]
        if not e then
            e = { id = id, count = 0, bag = bag, slot = slot, link = link, slots = {} }
            stacked[id] = e
            out[#out + 1] = e
        end
        e.count = e.count + count
        e.slots[#e.slots + 1] = { bag, slot, count }
    end)
    return out
end

-- bags change with every craft: while a profession window is open, what's held is worked out again only once
-- crafting stops for a few seconds (each craft used to rebuild deals, holdings and the open page)
local function InvChanged()
    local crafting = (TradeSkillFrame and TradeSkillFrame:IsShown()) or (CraftFrame and CraftFrame:IsShown())
        or (ProfessionsFrame and ProfessionsFrame:IsShown())
    FT.Debounce("invChanged", crafting and 5 or 1, function() FT.Fire("FT_INVENTORY_CHANGED") end)
end
G.InvChanged = InvChanged

local bankOpen = false
function G.ScanBags()
    if not FT.charKey then return end
    local inv = MyInv()
    inv.bags, inv.bagsBound = Holdings(Bags())
    inv.t = time()
    InvChanged()
end

function G.ScanBank()
    if not (FT.charKey and bankOpen) then return end
    local inv = MyInv()
    inv.bank, inv.bankBound = Holdings(BankBags())
    -- (Update 161) read with Forever's own bank numbers (before: Classic's - see FT.BankIDs)
    inv.bankT, inv.bankV = time(), 2
    InvChanged()
end

-- (Update 161) the bank, live, away from it: the game counts your bank anywhere (GetItemCount with the bank, minus
-- what you carry - Bagnon's tooltip counts it so), but Wolf trusts that only once it's proven on this client: three or
-- more items whose live count equals the bank's reading (it can't change away from a banker, so they must agree). Then
-- the bank's reading follows the live counts - what left it since (bag 5 read as bank before 161, a stack sold) drops
-- out at once. Items with bound copies are left alone (the live count has those too). Once a log-in is enough: away
-- from a banker the bank can't change, so nothing runs on every bag change. FT.db.bankLive = { ok, t }
local function LiveBankCount(id)
    return (FT.ItemCount(id, true) or 0) - (FT.ItemCount(id, false) or 0)
end
local function Comparable(inv, id)
    return not (inv.bankBound and inv.bankBound[id]) and not (inv.bagsBound and inv.bagsBound[id])
end
function G.ProveBank()
    local inv = FT.charKey and FT.db.inv[FT.charKey]
    if not (inv and inv.bank) or bankOpen then return end
    local seen, same, none = 0, 0, 0
    for id, n in pairs(inv.bank) do
        if Comparable(inv, id) then
            local live = LiveBankCount(id)
            seen = seen + 1
            if live == n then same = same + 1 elseif live <= 0 then none = none + 1 end
        end
    end
    if same >= 3 and same * 2 >= seen then
        FT.db.bankLive = { ok = true, t = time() }
    elseif seen >= 3 and none == seen and not (FT.db.bankLive and FT.db.bankLive.ok) then
        FT.db.bankLive = { ok = false, t = time() }
    end
end
function G.LiveBank()
    local inv = FT.charKey and FT.db.inv[FT.charKey]
    if not (inv and inv.bank and FT.db.bankLive and FT.db.bankLive.ok) or bankOpen then return end
    local changed = false
    for id, n in pairs(inv.bank) do
        if Comparable(inv, id) then
            local live = math.max(0, LiveBankCount(id))
            if live ~= n then inv.bank[id] = live > 0 and live or nil; changed = true end
        end
    end
    inv.bankLiveT = time()
    if changed then InvChanged() end
end
FT.On("PLAYER_ENTERING_WORLD", function()
    C_Timer.After(3, G.ScanBags)
    C_Timer.After(6, function() pcall(G.ProveBank); pcall(G.LiveBank) end)
end)
-- (95.14, Jay: "Holding just needs a quick look") the bank read at once while it's open: half a second later it could
-- be closed already (take what you need, close it), the bank's reading stayed as it was, and what you took counted
-- twice - in your bags and still in the bank - until your next visit
FT.On("BAG_UPDATE_DELAYED", function()
    if bankOpen then G.ScanBank() end
    FT.Debounce("bagScan", 0.5, function() G.ScanBags(); G.ScanBank() end)
end)
FT.On("BANKFRAME_OPENED", function()
    bankOpen = true
    C_Timer.After(0.3, G.ScanBank)
end)
FT.On("BANKFRAME_CLOSED", function() bankOpen = false end)
FT.On("PLAYERBANKSLOTS_CHANGED", function() if bankOpen then G.ScanBank() end end)

---------------------------------------------------------------------------
-- Mailbox (what you bought waits there) and gold
---------------------------------------------------------------------------
local mailOpen = false

-- an attachment of a letter in the inbox: its item and count
local function InboxItem(i, j)
    local _, id, _, count = GetInboxItem(i, j)
    if not id and GetInboxItemLink then id = ItemID(GetInboxItemLink(i, j)) end
    return id, count
end
-- (95.14, Jay: "when people are mailing items it doubles in their holding") the senders seen since the mailbox opened:
-- "Open all" (and mail addons') empties letters faster than the inbox settles, so a letter from your other character
-- could be gone by the time it was read - its items were then counted on the way to you and in your bags
local mailFrom = {}
-- (Update 161) a letter's items as lots by the day it expires: { [itemID] = { { n, expires }, ... } } - each leaves
-- the reading the day its letter would be gone (returned or deleted), not whenever that mailbox is opened again
local MAIL_DAYS = 30
local function Expires(daysLeft, now)
    local d = tonumber(daysLeft)
    if not d or d <= 0 then d = MAIL_DAYS end
    return now + math.floor(d * 86400)
end
G.MailExpires = Expires
local mailTries = 0
function G.ScanMail()
    if not (FT.charKey and mailOpen and GetInboxNumItems and GetInboxItem) then return end
    local counts, lots, gold, from, now = {}, {}, 0, {}, time()
    local slots = ATTACHMENTS_MAX_RECEIVE or 12
    local shown, total = GetInboxNumItems()
    local missing = false -- (Update 187) a letter whose words or things haven't come from the server yet
    for i = 1, shown or 0 do
        local had, want = false, false
        local cod, exp = 0, now + MAIL_DAYS * 86400
        if GetInboxHeaderInfo then
            local _, _, sender, _, money, codAmount, daysLeft, itemCount = GetInboxHeaderInfo(i)
            if daysLeft == nil then missing = true end
            want = (tonumber(itemCount) or 0) > 0
            cod, exp = tonumber(codAmount) or 0, Expires(daysLeft, now)
            if sender then local who = sender:gsub("%-.*$", ""); from[who] = true; mailFrom[who] = true end
            if type(money) == "number" and money > 0 and not (cod > 0) then gold = gold + money end
            -- (Update 78) a letter without items isn't asked about its slots
            if itemCount == 0 then slots = 0 else slots = ATTACHMENTS_MAX_RECEIVE or 12 end
        end
        -- (Update 161) cash on delivery: not yours until you pay for it (unpaid, it goes back)
        if cod <= 0 then
            for j = 1, slots do
                local itemID, count = InboxItem(i, j)
                if type(itemID) == "number" and count and count > 0 then
                    had = true
                    counts[itemID] = (counts[itemID] or 0) + count
                    local list = lots[itemID] or {}
                    lots[itemID] = list
                    local lot
                    for _, l in ipairs(list) do if math.abs(l[2] - exp) < 3600 then lot = l break end end
                    if lot then lot[1] = lot[1] + count else list[#list + 1] = { count, exp } end
                end
            end
            if want and not had then missing = true end
        end
    end
    -- read again in a second (three times at the most) until it's all there
    mailTries = missing and mailTries + 1 or 0
    if missing and mailTries <= 3 then C_Timer.After(1, G.ScanMail) end
    local inv = MyInv()
    inv.mail, inv.mailLots, inv.mailT, inv.mailGold = counts, lots, now, gold
    -- (Update 161) the game shows 50 letters at most: the rest weren't read (said on the hover; they come into view
    -- as you empty the shown ones)
    inv.mailHidden = (tonumber(total) and shown and total > shown) and (total - shown) or nil
    G.Arrived(mailFrom)
    InvChanged()
end

-- (95.14) what you take leaves the mailbox's reading at once: "Open all" and closing the mailbox right after it left
-- the last reading in place (no reading once it's closed), and the items counted twice - in your bags and still in
-- your mail - until that character opened its mailbox again
local function Taken(i, j)
    local inv = FT.charKey and FT.db.inv and FT.db.inv[FT.charKey]
    if not (inv and inv.mail and type(i) == "number" and GetInboxItem) then return end
    -- (Update 161) a cash-on-delivery letter's items were never counted: nothing to take out
    local exp
    if GetInboxHeaderInfo then
        local _, _, _, _, _, cod, daysLeft = GetInboxHeaderInfo(i)
        if (tonumber(cod) or 0) > 0 then return end
        exp = Expires(daysLeft, time())
    end
    local from, to = j or 1, j or (ATTACHMENTS_MAX_RECEIVE or 12)
    for k = from, to do
        local itemID, count = InboxItem(i, k)
        if type(itemID) == "number" and type(count) == "number" and inv.mail[itemID] then
            local left = inv.mail[itemID] - count
            inv.mail[itemID] = left > 0 and left or nil
            -- and out of its lot: the one expiring closest to this letter
            local list = inv.mailLots and inv.mailLots[itemID]
            if list then
                local best
                for _, l in ipairs(list) do
                    if not best or math.abs(l[2] - (exp or l[2])) < math.abs(best[2] - (exp or best[2])) then best = l end
                end
                if best then
                    best[1] = best[1] - count
                    for x = #list, 1, -1 do if list[x][1] <= 0 then table.remove(list, x) end end
                    if #list == 0 then inv.mailLots[itemID] = nil end
                end
            end
        end
    end
    InvChanged()
end
-- the gold of a letter taken: out of the mailbox's reading too (it's in your purse now)
local function TakenGold(i)
    local inv = FT.charKey and FT.db.inv and FT.db.inv[FT.charKey]
    if not (inv and inv.mailGold and type(i) == "number" and GetInboxHeaderInfo) then return end
    local _, _, _, _, money, cod = GetInboxHeaderInfo(i)
    if type(money) == "number" and money > 0 and not (cod and cod > 0) then
        inv.mailGold = math.max(0, inv.mailGold - money)
        InvChanged()
    end
end
if hooksecurefunc then
    if type(TakeInboxItem) == "function" then pcall(hooksecurefunc, "TakeInboxItem", function(i, j) pcall(Taken, i, j) end) end
    if type(AutoLootMailItem) == "function" then
        pcall(hooksecurefunc, "AutoLootMailItem", function(i) pcall(Taken, i); pcall(TakenGold, i) end)
    end
    if type(TakeInboxMoney) == "function" then pcall(hooksecurefunc, "TakeInboxMoney", function(i) pcall(TakenGold, i) end) end
end

-- Mail you send to one of your own characters (a bank alt) stays yours on the way: it counts in that character's
-- mail until it opens its mailbox and the letter is there - from then its own reading has it. Mail with items can
-- take up to an hour, so a mailbox opened before that keeps it on the way; after 30 days (it would have come back)
-- it's dropped. Mail to anyone else leaves what you own, as before. FT.db.transit = { { to, toName, from, fromName,
-- side, items = { [itemID] = n }, gold, t } }
-- (Update 71) one of yours by name, on your side - whichever pile of data it was kept in (a realm name the game
-- didn't give at one log-in made Bank and Aggrend look like strangers, and mail to them left your portfolio)
local SameSide = function(side) return FT.SameSide(side) end
G.SameSide = SameSide
local function OwnChar(name)
    if not name or name == "" then return nil end
    local short = name:gsub("%-.*$", ""):lower()
    for guid, c in pairs(FT.db.chars) do
        if guid ~= FT.charKey and SameSide(c.side) and c.name and c.name:lower() == short then return guid, c end
    end
end
G.OwnChar = OwnChar

local sending
-- (v0.66) what's on the letter, read while you fill it in - by the time the game's SendMail returns (and our hook
-- runs) the client may already have cleared its money and attachments, and the letter then looked empty
local onLetter = { items = {}, gold = 0 }
local function Attachments()
    local items, any = {}, false
    for i = 1, (ATTACHMENTS_MAX_SEND or 12) do
        local id, count
        if GetSendMailItem then
            local _, itemID, _, n = GetSendMailItem(i)
            id, count = itemID, n
        end
        if not id and GetSendMailItemLink then id = ItemID(GetSendMailItemLink(i)) end
        if type(id) == "number" and type(count) == "number" and count > 0 then
            items[id] = (items[id] or 0) + count
            any = true
        end
    end
    return items, any
end
FT.On("MAIL_SEND_INFO_UPDATE", function() onLetter.items = (Attachments()) end)
if hooksecurefunc then
    pcall(hooksecurefunc, "SetSendMailMoney", function(m) onLetter.gold = tonumber(m) or 0 end)
end

local function ReadSend(to)
    sending = nil
    local guid, c = OwnChar(to)
    if not guid then return end
    if GetSendMailCOD and (GetSendMailCOD() or 0) > 0 then return end -- cash on delivery: a sale, not a move
    local items, any = Attachments()
    if not any then
        items = onLetter.items
        any = next(items) ~= nil
    end
    local gold = GetSendMailMoney and GetSendMailMoney() or 0
    if gold <= 0 then gold = onLetter.gold or 0 end
    if not any and gold <= 0 then return end
    local me = FT.db.chars[FT.charKey] or {}
    sending = { to = guid, toName = c.name, from = FT.charKey, fromName = me.name, side = FT.sideKey,
        items = items, gold = gold, t = time(), gt = GetTime and GetTime() or nil }
end
if hooksecurefunc then pcall(hooksecurefunc, "SendMail", function(to) pcall(ReadSend, to) end) end
FT.On("MAIL_SEND_SUCCESS", function()
    onLetter = { items = {}, gold = 0 }
    if not sending then return end
    FT.db.transit = FT.db.transit or {}
    -- (v0.66) every letter, even several in one second (a mail addon's); the same letter twice only in the same
    -- frame (GetTime to the millisecond)
    local last = FT.db.transit[#FT.db.transit]
    if not (last and sending.gt and last.gt == sending.gt and last.to == sending.to and last.from == sending.from) then
        table.insert(FT.db.transit, sending)
    end
    sending = nil
    InvChanged()
end)
FT.On("MAIL_FAILED", function() sending = nil end)

-- (Update 187) a letter you send back to one of yours: on its way there, as one you wrote
if hooksecurefunc and type(ReturnInboxItem) == "function" then
    pcall(hooksecurefunc, "ReturnInboxItem", function(i)
        pcall(function()
            if type(i) ~= "number" or not GetInboxHeaderInfo then return end
            local _, _, sender, _, money, cod = GetInboxHeaderInfo(i)
            local guid, c = OwnChar(sender)
            if not guid or (tonumber(cod) or 0) > 0 then return end
            local items, any = {}, (tonumber(money) or 0) > 0
            for j = 1, ATTACHMENTS_MAX_RECEIVE or 12 do
                local id, n = InboxItem(i, j)
                if type(id) == "number" and type(n) == "number" and n > 0 then items[id], any = (items[id] or 0) + n, true end
            end
            if not any then return end
            Taken(i); TakenGold(i)
            FT.db.transit = FT.db.transit or {}
            table.insert(FT.db.transit, { to = guid, toName = c.name, from = FT.charKey, fromName = (FT.db.chars[FT.charKey] or {}).name, side = FT.sideKey,
                items = items, gold = tonumber(money) or 0, t = time() })
            InvChanged()
        end)
    end)
end

-- (Update 187, Jay: "Holdings can be a bit bugged") what the auction house mails you - what you just bought, an auction taken
-- off - is yours from that moment: on its way to this character until its mailbox is opened (its reading has it then).
-- Before, 120g of bars bought made Holdings 120g poorer, bars nowhere. cost: what a buy cost each (nil: taken off)
function G.Coming(id, qty, cost)
    if not (FT.charKey and FT.db and type(id) == "number" and qty and qty > 0) then return end
    local me = FT.db.chars[FT.charKey] or {}
    FT.db.transit = FT.db.transit or {}
    table.insert(FT.db.transit, { to = FT.charKey, toName = me.name or "?", side = FT.sideKey, ah = true, items = { [id] = qty }, gold = 0,
        cost = cost, t = time() })
    InvChanged()
end
FT.On("FT_AH_BUY", function(id, qty, unit) G.Coming(id, qty, unit) end)

-- this character's mailbox was just read: letters from your characters that are there now are counted by it
function G.Arrived(from)
    local list, now = FT.db.transit, time()
    if not list then return end
    for i = #list, 1, -1 do
        local x = list[i]
        if now - (x.t or 0) > 30 * 86400
            or (x.to == FT.charKey and (x.ah or (x.fromName and from[x.fromName]) or now - (x.t or 0) > 3700)) then
            table.remove(list, i)
        end
    end
end

-- (95.14) read at once the first time the inbox shows (before anything can be taken), then once it settles (what's
-- taken in between leaves the reading as it's taken: Taken)
local readOnce = false
FT.On("MAIL_SHOW", function() mailOpen = true; readOnce = false; mailFrom = {} end)
FT.On("MAIL_CLOSED", function() mailOpen = false; onLetter = { items = {}, gold = 0 } end)
FT.On("MAIL_INBOX_UPDATE", function()
    if mailOpen and not readOnce then readOnce = true; pcall(G.ScanMail) end
    FT.Debounce("mailScan", 0.5, G.ScanMail)
end)

-- (Update 187, as Goblinomics found) the game can say 0 for a moment after a log-in and while it logs out: a 0 where there was
-- gold is asked again a few seconds later, never kept at once (that character showed as broke until its next visit)
local function SaveMoney(sure)
    local c = FT.charKey and FT.db.chars[FT.charKey]
    if c then
        if sure ~= true and (GetMoney() or 0) == 0 and (tonumber(c.money) or 0) > 0 then
            C_Timer.After(5, function() SaveMoney(true) end)
            return
        end
        c.money = GetMoney()
        c.moneyT = time()
    end
end
FT.On("PLAYER_MONEY", function() SaveMoney() end)
FT.On("FT_LOGIN", function() SaveMoney() end)

---------------------------------------------------------------------------
-- Merchants: what a vendor really charges for a material
---------------------------------------------------------------------------
-- a merchant's line i: its item, price, stack size, paid in something other than money, how many it has left (-1:
-- no end). The newer clients (Forever among them) answer with C_MerchantFrame.GetItemInfo, the older with
-- GetMerchantItemInfo.
local function MerchantLine(i)
    local id = (GetMerchantItemID and GetMerchantItemID(i)) or ItemID(GetMerchantItemLink and GetMerchantItemLink(i))
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local ok, info = pcall(C_MerchantFrame.GetItemInfo, i)
        if not (ok and type(info) == "table") then return id end
        return id, info.price, info.stackCount, info.hasExtendedCost, info.numAvailable
    end
    if not GetMerchantItemInfo then return id end
    local _, _, price, stack, left, _, _, other = GetMerchantItemInfo(i)
    return id, price, stack, other, left
end
-- (Update 163) for every reader of a vendor's lines: id, price, stack, other currency, how many left
FT.MerchantLine = MerchantLine

-- v0.43: a merchant that sells recipes - where it is, for the craft window ("Vendor: Kylanna, Ashenvale"), and
-- shared with the Wolf network so everyone learns it from whoever passes by
local function SawRecipe(id, price, limited)
    local _, _, _, _, _, classID = FT.GetItemInfoInstant(id)
    if classID ~= 9 then return end
    local npc = UnitName and UnitName("npc")
    if not npc or (FT.Secret and FT.Secret(npc)) then return end -- (a merchant in a dungeon: the game keeps its name)
    local zone = GetZoneText and GetZoneText() or ""
    FT.db.recipeVendors = FT.db.recipeVendors or {}
    local was = FT.db.recipeVendors[id]
    if was and was.n == npc and was.z == zone then return end
    FT.db.recipeVendors[id] = { n = npc, z = zone, p = price, l = limited or nil, t = time() }
    if FT.Net and FT.Net.RecipeVendor then FT.Net.RecipeVendor(id, npc, zone, price, limited) end
end

-- what this merchant sells for money: each one's price per item, for craft costs; recipes, where they're sold
local function ReadMerchant()
    if not GetMerchantNumItems then return end
    local changed = 0
    for i = 1, GetMerchantNumItems() do
        local id, price, stack, other, left = MerchantLine(i)
        local money = not other and price and price > 0 and price or nil
        if id then
            pcall(SawRecipe, id, money, (left or -1) >= 0)
            if money then
                local each = math.floor(money / math.max(1, stack or 1) + 0.5)
                if FT.db.vendor[id] ~= each then changed = changed + 1 end
                FT.db.vendor[id] = each
            end
        end
    end
    if changed == 0 then return end
    FT.Debug("merchant:", changed, "prices recorded")
    FT.Fire("FT_PRICES_CHANGED", "vendor") -- craft costs count them
end
FT.On("MERCHANT_SHOW", function() C_Timer.After(0.3, ReadMerchant) end)
FT.On("MERCHANT_UPDATE", function() FT.Debounce("merchant", 0.5, ReadMerchant) end)

---------------------------------------------------------------------------
-- (Update 109, the Forever AH addons study: AHledger values a quest's rewards and marks the best) Quest rewards: when a
-- quest offers a choice, each reward's worth to you - the auction house's price after its cut when it can be sold
-- there, else what a vendor pays (most quest rewards bind when picked: a vendor is all they're worth in gold) - and
-- the best one gets the minimap button's little wolf on its icon's corner. Quiet: no sound, nothing in chat; hover a reward for its worth.
---------------------------------------------------------------------------
local Q = {}
FT.QuestPick = Q
-- what a reward is worth in gold: { value, how ("ah"/"vendor") }; nil without a price
function Q.Worth(id)
    if not id then return nil end
    local bind = select(14, FT.GetItemInfo(id)) -- (Update 169: never the server, unpaced)
    local vendor = FT.SellPriceKnown(id) or 0
    local ah = (bind ~= 1) and FT.Tradeable(id) and FT.Price(id) or nil
    local atAH = ah and ah * (1 - FT.Cut()) or 0
    -- (Update 139) the auction counts only when it's worth listing (the tooltip's rule: a vendor's price plus the
    -- deposit, after the cut; a slow seller's likely lost deposits first)
    if atAH > vendor and (not FT.WorthListing or FT.WorthListing(id, atAH, vendor)) then return atAH, "ah" end
    if vendor > 0 then return vendor, "vendor" end
    return nil
end

local function Button(i)
    return _G["QuestInfoRewardsFrameQuestInfoItem" .. i] or _G["QuestInfoItem" .. i]
        or (QuestInfoRewardsFrame and QuestInfoRewardsFrame.RewardButtons and QuestInfoRewardsFrame.RewardButtons[i])
end

-- (Update 140, Jay's W1: "how REST XP has a little hearthstone on the corner ... a little wolf logo, whatever is on
-- the minimap button") the minimap button's wolf, small and round in its gold ring, on the picked reward's icon's
-- top-left corner: no outline, no words (on the parchment and the dark name slot words didn't show - Update 139's
-- outline and words: tools/archive/update-140/Game.lua). Hover it: what it means. Clicks go through to the reward.
local marks = {}
local function IconOf(button)
    local icon = button.Icon
    if type(icon) == "table" then return icon end
    return button.GetName and button:GetName() and _G[button:GetName() .. "IconTexture"]
end
local function Mark(button)
    local m = marks[button]
    if m then return m end
    m = CreateFrame("Frame", nil, button)
    m:SetSize(13, 13)
    m:SetFrameLevel(button:GetFrameLevel() + 5)
    local icon = IconOf(button)
    m:SetPoint("CENTER", icon or button, "TOPLEFT", 1, -1)
    m.badge = FT.UI.Portrait(m, 11, FT.LOGO)
    m.badge:SetPoint("CENTER")
    m:EnableMouse(true)
    if m.SetMouseClickEnabled then m:SetMouseClickEnabled(false) end
    m:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L["Wolf's pick"], 1, 0.82, 0)
        GameTooltip:AddLine(L["The reward worth the most gold: sold at the auction house or to a vendor."], 0.9, 0.9, 0.9, true)
        GameTooltip:Show()
    end)
    m:SetScript("OnLeave", function() GameTooltip:Hide() end)
    m:Hide()
    marks[button] = m
    return m
end
function Q.MarkOf(button) return marks[button] end -- (for the tests)

-- the choices of the quest open now: the best one's index and each one's worth ({ i, id, worth, how })
function Q.Pick()
    local n = GetNumQuestChoices and GetNumQuestChoices() or 0
    if n < 2 then return nil, {} end
    local list, best = {}, nil
    for i = 1, n do
        local link = GetQuestItemLink and GetQuestItemLink("choice", i)
        local id = link and tonumber(link:match("item:(%d+)"))
        local _, _, count = GetQuestItemInfo("choice", i)
        local worth, how = Q.Worth(id)
        local x = { i = i, id = id, worth = worth and worth * math.max(1, count or 1) or nil, how = how }
        list[#list + 1] = x
        if x.worth and (not best or x.worth > best.worth) then best = x end
    end
    return best and best.i or nil, list
end

function Q.Show()
    for _, m in pairs(marks) do m:Hide() end
    if FT.S and FT.S.questPick == false then return end
    local pick = Q.Pick()
    if not pick then return end
    local b = Button(pick)
    if b then Mark(b):Show() end
end

FT.On("QUEST_COMPLETE", function() C_Timer.After(0.1, Q.Show) end)
FT.On("QUEST_ITEM_UPDATE", function() if QuestFrame and QuestFrame:IsShown() then Q.Show() end end)
FT.On("QUEST_FINISHED", function() for _, m in pairs(marks) do m:Hide() end end)
