-- Wolf: a spare file (Update 76.1; it held Wolf Lite's one-time notice - Lite is retired). The game reads the
-- addon's file list only when it starts, so new code goes in a spare and an update needs only a /reload.
local _, FT = ...

-- (Update 85, Jay) the shopping list: what you're buying at the auction house, for everyone - Auctionator or not (with it
-- installed, a list made by a button is an Auctionator shopping list too). Nothing in chat: the button says where it went.
-- (Update 187) it has its own page again, beside Snipe (UI/Snipe.lua): since Update 128 the buttons filled a list nobody could
-- see. And:
--   * lists add up: each part knows where it came from ("Alchemy, 165 to 300", "Mass craft", you), and the same button again
--     replaces only its own part. Before, a new list wiped the old one
--   * materials take off what your other characters hold ("60 on Bank Petco"): collect those first, buy the rest
--   * it's for the character who made it: made on Petco, bought on Bank Petco, it still counts right
--   * bought is bought: what the auction house has mailed you counts before you open the mailbox, and what you've used since
--     isn't asked for again
-- FT.db.shop = { t, all = true (buy it all: your other characters' aren't used), items = { { id, who (guid), max, start (what
-- who held), got (most seen come in), bought (at the auction house), parts = { { from = key, name, n, mats } } } } }
local L = FT.L
local SH = {}
FT.Shop = SH

-- what a character holds of it: bags, bank, its mailbox as last read, and what's on its way to it
local function Count(id, who)
    local n
    if not who or who == FT.charKey then
        n = FT.Port and FT.Port.Here and FT.Port.Here(id) or FT.ItemCount(id, true) or 0
    else
        local inv = FT.db.inv and FT.db.inv[who]
        n = inv and ((inv.bags and inv.bags[id] or 0) + (inv.bank and inv.bank[id] or 0) + (inv.mailT and inv.mail and inv.mail[id] or 0)) or 0
    end
    for _, x in ipairs(FT.db.transit or {}) do
        if x.to == (who or FT.charKey) then n = n + (x.items and x.items[id] or 0) end
    end
    return n
end

-- how many of it an item on the list asks for, all its parts together
local function Asked(x)
    local n = 0
    for _, p in ipairs(x.parts) do n = n + p.n end
    return n
end
-- what came in since: the most ever seen over what was there at the start (used up since: still got), or what was bought
local function Got(x)
    local now = Count(x.id, x.who) - (x.start or 0)
    if now > (x.got or 0) then x.got = now end
    return math.max(x.got or 0, x.bought or 0)
end
function SH.Left(x) return math.max(0, Asked(x) - Got(x)) end

-- the list as kept; one made before 187 (one name, plain numbers) is read as one part
local function Kept()
    local list = FT.db and FT.db.shop
    if type(list) ~= "table" or type(list.items) ~= "table" then return nil end
    for _, x in ipairs(list.items) do
        if not x.parts then
            x.parts = { { from = list.name or "?", name = (list.name or "?"):gsub("^Wolf: ", ""), n = x.qty or 0, mats = true } }
            x.who, x.qty = x.who or FT.charKey, nil
        end
    end
    return list
end
local function Make()
    local list = Kept()
    if not list then list = { t = time(), items = {} }; FT.db.shop = list end
    return list
end
local function Find(list, id, who)
    for i, x in ipairs(list.items) do if x.id == id and x.who == who then return x, i end end
end
-- what's come in so far taken off its parts, first to last, and counted afresh from now
local function Settle(x)
    local got = Got(x)
    for i = #x.parts, 1, -1 do if x.parts[i].n <= 0 then table.remove(x.parts, i) end end
    for _, p in ipairs(x.parts) do
        local t = math.min(p.n, got)
        p.n, got = p.n - t, got - t
    end
    for i = #x.parts, 1, -1 do if x.parts[i].n <= 0 then table.remove(x.parts, i) end end
    x.start, x.got, x.bought = Count(x.id, x.who), nil, nil
end
local function Put(list, id, who, from, name, n, max, mats, first)
    local x, at = Find(list, id, who)
    if not x then
        x = { id = id, who = who, parts = {}, start = Count(id, who) }
        table.insert(list.items, first and 1 or #list.items + 1, x)
    else
        Settle(x)
        if first and at > 1 then table.remove(list.items, at); table.insert(list.items, 1, x) end
    end
    for i = #x.parts, 1, -1 do if x.parts[i].from == from then table.remove(x.parts, i) end end
    x.parts[#x.parts + 1] = { from = from, name = name, n = n, mats = mats or nil }
    if max then x.max = #x.parts == 1 and max or math.max(x.max or 0, max) end
    return x
end
local function Tidy(list)
    for i = #list.items, 1, -1 do if #list.items[i].parts == 0 or SH.Left(list.items[i]) <= 0 then table.remove(list.items, i) end end
    if #list.items == 0 then FT.db.shop = nil end
end

-- a button's list: { { id, qty, max (the most to pay a unit, copper) } }, in place of what the same button (key) put there
-- before. opts: key, label (what the page calls it), who (whose it is; nil: this character)
-- -> how many items, whether Auctionator has it too
function SH.Set(name, items, opts)
    if not FT.db then return 0, false end
    opts = opts or {}
    local who, key = opts.who or FT.charKey, opts.key or name
    local label = opts.label or (name:gsub("^" .. L["Wolf: "], ""):gsub("^Wolf: ", ""))
    local list, n = Make(), 0
    for _, x in ipairs(list.items) do
        for i = #x.parts, 1, -1 do
            if x.parts[i].from == key then Settle(x) break end
        end
        for i = #x.parts, 1, -1 do if x.parts[i].from == key then table.remove(x.parts, i) end end
    end
    for _, x in ipairs(items or {}) do
        if x.id and x.qty and x.qty > 0 then
            Put(list, x.id, who, key, label, math.floor(x.qty + 0.5), x.max and math.floor(x.max) or nil, true)
            n = n + 1
        end
    end
    Tidy(list)
    local ator = n > 0 and FT.ToAuctionator and FT.ToAuctionator(name, items, true) or false
    FT.Fire("FT_SHOP_CHANGED")
    return n, ator
end

-- one item onto the list: the item card's, Invest's, the right-click menu's, and the page's own box. Again: its number is
-- changed, not added twice. first: at the top. What your other characters hold isn't taken off: you asked for this many
function SH.Add(id, qty, max, first)
    if not (id and qty and qty > 0 and FT.db) then return false end
    Put(Make(), id, FT.charKey, "you", L["Your picks"], math.floor(qty + 0.5), max and math.floor(max) or nil, false, first)
    FT.Fire("FT_SHOP_CHANGED")
    return true
end
-- off the list, whoever put it there
function SH.Remove(id)
    local list = Kept()
    if not list then return end
    for i = #list.items, 1, -1 do if list.items[i].id == id then table.remove(list.items, i) end end
    Tidy(list)
    FT.Fire("FT_SHOP_CHANGED")
end
function SH.Has(id)
    local list = Kept()
    for _, x in ipairs(list and list.items or {}) do if x.id == id and SH.Left(x) > 0 then return true end end
    return false
end

-- what your other characters hold of it: total, { [name] = n } (whose list it is: not counted)
local function Others(id, who)
    local h = FT.Port and FT.Port.Holdings and FT.Port.Holdings()[id]
    if not h then return 0, {} end
    local me = FT.db.chars and FT.db.chars[who]
    local n, by = 0, {}
    for name, c in pairs(h.chars or {}) do
        local has = (c.bags or 0) + (c.bank or 0) + (c.mail or 0) + (c.post or 0)
        if has > 0 and name ~= (me and me.name) then n, by[name] = n + has, has end
    end
    return n, by
end
SH.Others = Others

-- still to buy: { { id, qty (to buy), need (still missing), own (your others have), max, from = { names } } }, the list's name,
-- and what to collect first: { { name (a character), items = { { id, n } } } }. A list all done is gone.
function SH.Items()
    local list = Kept()
    if not list then return {}, nil, {} end
    local out, names, seen, collect, at = {}, {}, {}, {}, {}
    local open = false
    for _, x in ipairs(list.items) do
        local left = SH.Left(x)
        if left > 0 then
            open = true
            local mats, from = 0, {}
            for _, p in ipairs(x.parts) do
                if p.mats then mats = mats + p.n end
                from[#from + 1] = p.name
                if not seen[p.name] then seen[p.name] = true; names[#names + 1] = p.name end
            end
            local own = 0
            if mats > 0 and not list.all then
                local has, by = Others(x.id, x.who)
                own = math.min(has, left, mats)
                -- from whoever has the most: fewest trips
                local who = {}
                for name, n in pairs(by) do who[#who + 1] = { name = name, n = n } end
                table.sort(who, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
                local want = own
                for _, w in ipairs(who) do
                    if want <= 0 then break end
                    local t = math.min(w.n, want)
                    want = want - t
                    if not at[w.name] then at[w.name] = { name = w.name, items = {} }; collect[#collect + 1] = at[w.name] end
                    table.insert(at[w.name].items, { id = x.id, n = t })
                end
            end
            if left > own then out[#out + 1] = { id = x.id, qty = left - own, need = left, own = own, max = x.max, from = from } end
        end
    end
    if not open then FT.db.shop = nil end
    return out, #names == 1 and names[1] or #names > 1 and string.format(L["%d lists"], #names) or nil, collect
end

-- buy it all, or use what your other characters hold (the default)
function SH.UseOwn(on)
    local list = Kept()
    if list then list.all = not on and true or nil; FT.Fire("FT_SHOP_CHANGED") end
end
function SH.UsesOwn() local list = Kept() return not (list and list.all) end

function SH.Clear()
    if FT.db then FT.db.shop = nil end
    FT.Fire("FT_SHOP_CHANGED")
end

-- bought at the auction house, by any character of yours: counted now, wherever it was bought (its letter counts once)
FT.On("FT_AH_BUY", function(id, qty)
    local list = Kept()
    for _, x in ipairs(list and list.items or {}) do
        if x.id == id and qty and qty > 0 then
            -- (on another character than the list's: materials bought there are "yours to collect" now, so not here too)
            local mats = false
            for _, p in ipairs(x.parts) do mats = mats or p.mats end
            if x.who == FT.charKey or not mats or list.all then x.bought = (x.bought or 0) + qty end
            break
        end
    end
    FT.Debounce("shopBuy", 0.1, function() FT.Fire("FT_SHOP_CHANGED") end)
end)

-- the words under a Shopping list button, after a click
function SH.Said(n, ator)
    if n == 0 then return L["Nothing left to buy: you hold it all."] end
    return ator and string.format(L["%d on the auction house tab's Buy list, and in Auctionator's Shopping tab"], n)
        or string.format(L["%d on the auction house tab's Buy list"], n)
end

-- a Shopping list button's click: the list made, and the button says where it went for a few seconds (no chat)
function SH.Click(btn, name, items, opts)
    local n, ator = SH.Set(name, items, opts)
    if btn and btn.label then
        local was = btn.label:GetText()
        btn.label:SetText(n > 0 and L["On your Buy list"] or L["You hold it all"])
        btn.shopSaid = SH.Said(n, ator)
        if C_Timer and C_Timer.After then
            C_Timer.After(4, function() if btn.label:GetText() ~= was then btn.label:SetText(was) end end)
        end
    end
    return n, ator
end
