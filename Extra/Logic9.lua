-- Wolf: (Update 136: the Reputation tab, its page gone in Update 170, Jay's signed R1 - "make reputation its own tab", "you can put
-- crates in there with it too"). It held the Outlook (Updates 81-130; archived in tools/archive/update-131/).
-- Two sections: the camp path (Attune's way: every step as a box, green done, gold where you are, grey to do, each
-- priced at your server) and the Waylaid Crates (Extra\Logic8.lua's list, moved here from Craft > Train).
-- The data: FT.REPS (Extra\Logic25.lua, the Merchant's Favor study: tools/study/reps). The UI files load after this
-- one: FT.UI is read when the page is built.
local _, FT = ...
local L = FT.L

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
            local x = { id = id, standing = s[2], favor = s[3], makes = s[4], skill = s[5], name = s[6] }
            x.known = R.Known(skill, x)
            if x.favor > 0 and favorGold then x.unlock = x.favor * favorGold end
            if x.makes > 0 then
                x.tradeable = FT.Price(x.makes) ~= nil
                local r = FT.Craft and FT.Craft.RecipeFor and FT.Craft.RecipeFor(x.makes)
                local e = r and FT.Craft.Eval(r)
                x.profit = e and e.profit
                x.cost = e and e.complete and e.cost or nil
                x.price = e and e.sellUnit or FT.Price(x.makes)
                local rate = FT.Sales and FT.Sales.Rate(x.makes)
                x.perDay = rate and rate.perDay
                if x.tradeable and x.profit and x.profit > 0 and x.unlock then x.payback = x.unlock / x.profit end
                -- (Update 137, R2) the value in a word: p pays, l sells at a loss, b binds, n no price yet
                if not x.tradeable then x.kind = (FT.Tradeable and FT.Tradeable(x.makes) and x.favor == 0) and "n" or "b"
                elseif x.profit and x.profit > 0 then x.kind = "p"
                elseif x.profit then x.kind = "l"
                else x.kind = "n" end
            else
                x.kind = "e" -- an enchant: a service, never an item
            end
            if x.favor == 0 then x.kind = (x.kind == "p" or x.kind == "l") and x.kind or "n" end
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

-- (Update 137, R2) the recipes a character of yours knows (by name, per profession: enchants make no item)
local knownIdx
FT.On("FT_RECIPES_CHANGED", function() knownIdx = nil; cache = {} end)
function R.Known(skill, x)
    if not knownIdx then
        knownIdx = {}
        for _, r in ipairs(FT.Craft and FT.Craft.AllRecipes and FT.Craft.AllRecipes() or {}) do
            if r.name and next(r.knownBy or {}) ~= nil then
                knownIdx[(r.prof or "") .. "|" .. r.name] = true
                if r.output then knownIdx["#" .. r.output] = true end
            end
        end
    end
    return (x.makes > 0 and knownIdx["#" .. x.makes]) or knownIdx[(PROF[skill] or "") .. "|" .. (x.name or "")] or false
end

-- (Update 137, R2) a profession's book: every camp recipe under the standing it needs, the best value first in each -
-- what pays back first, then what pays, then what sells at a loss, an enchant, what binds, what has no price yet
local KIND_ORDER = { p = 1, l = 2, e = 3, b = 4, n = 5 }
function R.Book(skill)
    local key = "book" .. tostring(skill)
    if cache[key] then return cache[key] end
    local groups = {}
    for _, x in ipairs(R.Recipes(skill)) do
        local g = groups[x.standing]
        if not g then g = {}; groups[x.standing] = g end
        g[#g + 1] = x
    end
    local out = {}
    for st = 0, 4 do
        local g = groups[st]
        if g then
            table.sort(g, function(a, b)
                local ka, kb = KIND_ORDER[a.kind] or 9, KIND_ORDER[b.kind] or 9
                if ka ~= kb then return ka < kb end
                if (a.payback ~= nil) ~= (b.payback ~= nil) then return a.payback ~= nil end
                if a.payback and b.payback and a.payback ~= b.payback then return a.payback < b.payback end
                if (a.profit or 0) ~= (b.profit or 0) then return (a.profit or 0) > (b.profit or 0) end
                return (a.name or "") < (b.name or "")
            end)
            out[#out + 1] = { standing = st, items = g }
        end
    end
    cache[key] = out
    return out
end

-- how many of a profession's camp recipes you know, of how many
function R.KnownCount(skill)
    local k, n = 0, 0
    for _, x in ipairs(R.Recipes(skill)) do n = n + 1; if x.known then k = k + 1 end end
    return k, n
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


---------------------------------------------------------------------------
-- (Update 170, Jay: "anything that we have on here should be dedicated towards making gold") the Reputation tab went:
-- its crates are Invest's Crates (Extra\UI21.lua), a recipe that needs rep says where it's learned in Craft, with a
-- Wowhead link. The model above stays (Crates' camp strip reads it). The page: tools/archive/update-170/Logic9.lua.
---------------------------------------------------------------------------
