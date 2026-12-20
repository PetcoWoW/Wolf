-- Wolf: reputation turn-ins and Craftsman's Writs as demand (Update 81; this file was one of 80.1's spares); what your bag add-on knows (Update 161).
local _, FT = ...
local L = FT.L

---------------------------------------------------------------------------
-- The turn-ins (Data/Extra6.lua, the 81 study): what each takes and for whom, joined into the labels every item
-- page reads (FT.TURNINS), and the Craftsman's Writs: an order for a crafted item, sold on the auction house - so a
-- writ that sells is buyers for the item it names.
---------------------------------------------------------------------------
local T = {}
FT.TurnIns = T

FT.TURNINS = FT.TURNINS or {}
local byItem = {}
for _, r in ipairs(FT.REP_TURNINS or {}) do
    local id, per, rep, who, note = r[1], r[2], r[3], r[4], r[5]
    byItem[id] = byItem[id] or {}
    table.insert(byItem[id], { per = per, rep = rep, who = who, note = note })
    if not FT.TURNINS[id] then
        FT.TURNINS[id] = string.format("%s: %d a turn-in (%s)", who, per, note)
    end
end

-- what the writs ask for: item -> { writ ids }
local writFor = {}
for writ, item in pairs(FT.WRITS or {}) do
    writFor[item] = writFor[item] or {}
    table.insert(writFor[item], writ)
end

-- the turn-ins that take an item: { { per, rep, who, note } }, or nil
function T.For(id) return id and byItem[id] or nil end

-- the writs that ask for an item, and how many of them sell a day (all together): ids, perDay
function T.Writs(id)
    local w = id and writFor[id]
    if not w then return nil, 0 end
    local perDay = 0
    for _, writ in ipairs(w) do
        local r = FT.Sales and FT.Sales.Rate(writ)
        perDay = perDay + (r and r.perDay or 0)
    end
    return w, perDay
end

-- the item a writ asks for (for the writ's own page)
function T.WritItem(writ) return writ and FT.WRITS and FT.WRITS[writ] or nil end

-- one line for an item's page: who hands it in, or which writs ask for it
function T.Line(id)
    local t = T.For(id)
    if t then
        local bits = {}
        for _, x in ipairs(t) do bits[#bits + 1] = string.format(L["%s takes %d a turn-in"], x.who, x.per) end
        return table.concat(bits, "  ·  ")
    end
    local w, perDay = T.Writs(id)
    if w then
        return perDay >= 0.5 and string.format(L["Craftsman's Writs ask for it: %s writs sell a day"], FT.Num(math.floor(perDay + 0.5)))
            or L["A Craftsman's Writ asks for it"]
    end
    local item = T.WritItem(id)
    if item then return string.format(L["An order for %s: whoever holds it needs one"], FT.ItemText(item, 30)) end
    return nil
end

-- the item page's "who buys it" lines: the writs too
local baseLines = FT.DemandLines
function FT.DemandLines(id)
    local out = baseLines and baseLines(id) or {}
    if not (FT.TURNINS and FT.TURNINS[id]) then
        local line = T.Line(id)
        if line then out[#out + 1] = line end
    end
    return out
end

---------------------------------------------------------------------------
-- (Update 161) What your bag add-on already knows (Jay: "my Bagnon shows all my characters, bags and banks").
-- Bagnon keeps every character's bags, bank and mail in one saved table (BrotherBags), read the same moments Wolf
-- reads its own (bags live, the bank at the banker, mail at the mailbox) - it's no more live than Wolf, and it keeps
-- no dates. So it only fills gaps, never overrides: a character Wolf has never seen, a place Wolf has no reading of,
-- and an alt's bank Wolf read before 161 (Classic's bank numbers, see FT.BankIDs; Bagnon reads Forever's tabs).
-- Only items the auction house has seen count from it (Bagnon doesn't say what's soulbound). Read once a session,
-- quietly, never written to; anything that doesn't look like Bagnon's format switches it off for the session.
-- Altoholic (DataStore) isn't read: it counts Forever's fifth bag as bank, as Wolf did. Baganator's data isn't
-- public to read.
---------------------------------------------------------------------------

local B = {}
FT.BagAddons = B

local parsed = {}   -- Bagnon's owner id -> { bags, bank, mail, hasBank, hasMail, money }, this session
local off = false   -- its data didn't look right: left alone until the next reload

local function Its()
    local bb = rawget(_G, "BrotherBags")
    return type(bb) == "table" and bb or nil
end

function B.Loaded() return Its() ~= nil end
function B.On() return FT.S ~= nil and FT.S.useBagAddons ~= false and not off and Its() ~= nil end

-- an item as Bagnon writes it: "id", "id;count", "id:bonus:...;count" (a pet: "battlepet:..." - no item)
local function Parse(s)
    if type(s) == "number" then return s, 1 end
    if type(s) ~= "string" then return nil end
    local head, count = s:match("^([^;]+);?(%d*)$")
    local id = head and tonumber(head:match("^(%d+)"))
    return id, tonumber(count) or 1
end
B.Parse = Parse

-- which of Bagnon's bags is which: carried (0 to the last bag you carry), the bank (past it; Classic's -1 too where
-- the game still has it); the keyring and anything else, nowhere
local function PlaceOf(bag)
    local last = tonumber(NUM_TOTAL_EQUIPPED_BAG_SLOTS) or tonumber(NUM_BAG_SLOTS) or 4
    if bag >= 0 and bag <= last then return "bags" end
    if bag > last then return "bank" end
    if BANK_CONTAINER and bag == BANK_CONTAINER then return "bank" end
    return nil
end

local function Bad()
    off = true
    wipe(parsed)
    FT.Debug("bag add-on data not as expected: left alone")
end

local function Add(t, id, n)
    if id and n and n > 0 then t[id] = (t[id] or 0) + n end
end

local function Read(id, cache)
    if parsed[id] then return parsed[id] end
    local out = { bags = {}, bank = {}, mail = {}, hasBank = false, hasMail = false, money = tonumber(cache.money) }
    for bag, data in pairs(cache) do
        if type(bag) == "number" then
            if type(data) ~= "table" or (data.items ~= nil and type(data.items) ~= "table") then return Bad() end
            local place = PlaceOf(bag)
            if place == "bank" then out.hasBank = true end
            if place then
                for _, s in pairs(data.items or {}) do Add(out[place], Parse(s)) end
            end
        end
    end
    if cache.mail ~= nil then
        if type(cache.mail) ~= "table" then return Bad() end
        out.hasMail = true
        for _, s in pairs(cache.mail) do Add(out.mail, Parse(s)) end
    end
    parsed[id] = out
    return out
end

-- this character as Bagnon names it ("Name Surname" on Forever) and its pile (Bagnon keeps Forever's by ruleset)
local function MyPile(bb)
    local ok, name, second = false, nil, nil
    if UnitFullName then ok, name, second = pcall(UnitFullName, "player") end
    if not (ok and name) then return nil end
    local ids = { name }
    if type(second) == "string" and second ~= "" then table.insert(ids, 1, name .. " " .. second) end
    for key, pile in pairs(bb) do
        if type(key) == "string" and type(pile) == "table" then
            for _, id in ipairs(ids) do
                if type(pile[id]) == "table" then return pile, id end
            end
        end
    end
end

-- Bagnon's characters of this side: { { id, name, cache } }; name is the first word of its id (Wolf's name)
local owners, ownersOK = nil, false
function B.Owners()
    if ownersOK then return owners or {} end
    ownersOK = true
    owners = {}
    local bb = B.On() and Its()
    if not bb then return owners end
    local pile, me = MyPile(bb)
    if not pile then return owners end
    local alliance = (UnitFactionGroup and UnitFactionGroup("player")) == "Alliance"
    for id, cache in pairs(pile) do
        if type(id) == "string" and type(cache) == "table" and id ~= me and not id:find("%*$") then
            -- the same faction only (Bagnon: true for the Alliance)
            if cache.faction == nil or (cache.faction == true) == alliance then
                owners[#owners + 1] = { id = id, name = id:match("^(%S+)") or id, cache = cache }
            end
        end
    end
    return owners
end

-- name (lower case) -> what Bagnon has of that character
function B.ByName()
    local out = {}
    for _, o in ipairs(B.Owners()) do
        local data = Read(o.id, o.cache)
        if off then return {} end
        local key = o.name:lower()
        -- two of Bagnon's characters with that first name: can't tell which is Wolf's
        if out[key] then out[key] = false else out[key] = data and { name = o.name, data = data } or nil end
    end
    for k, v in pairs(out) do if v == false then out[k] = nil end end
    return out
end

-- only what the auction house has seen (Bagnon doesn't say what's soulbound)
function B.Tradable(id)
    local row = FT.Market and FT.Market.Row and FT.Market.Row(id)
    return row ~= nil
end

local function Again()
    wipe(parsed)
    owners, ownersOK = nil, false
end
B.Again = Again
-- mail sent to an alt: Bagnon puts it in that alt's mail at once
FT.On("MAIL_SEND_SUCCESS", function() C_Timer.After(0.5, function() Again(); FT.Fire("FT_INVENTORY_CHANGED") end) end)
FT.On("FT_SOURCES_CHANGED", Again)
