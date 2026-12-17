-- Wolf: the faction study, in the game (Update 151; this file was a spare). Jay: "finish your study on the rest of the
-- reputations" - every faction whose standing unlocks something, priced at your house today:
--   what its unlocks make and whether that pays (the best: profit a craft x how many sell a day, 3+ a day),
--   what the grind costs from where you stand (turn-ins bought on the auction house; "farmed" when its turn-ins don't
--   trade), and the turn-ins grinders buy (sell to grinders: up since the price file's first week).
-- The data: the game's own (ForeverDB's item standings, Dec 17, 2026; tools/study/reps2) and Wowhead's Forever quest
-- pages for the turn-ins (Economic Warfare: 5 Carved Centaur Totems, 750; Blackmaw Pouches: 5, 100; Encrypted
-- Twilight Texts: 10, 100; Favor Amongst the Brotherhood: 10 Dark Iron Ore, 50, or 1 Blood of the Mountain, 200).
-- Merchant's Favor (the supply camps) has its own model: FT.Reps (Extra\Logic9.lua).
local _, FT = ...
local L = FT.L

-- { ids (one, or both rival clans), name, side (nil: both), recipes { { recipe item, makes, standing 1-4 } },
--   buy = turn-ins on the auction house { { item, count, reputation } }, farm = what's farmed when none trade, tile }
FT.FACTIONS = {
    { ids = { 92, 93 }, name = "Gelkis or Magram", short = "Centaur clans", rival = true,
        recipes = { {250979,250935,1}, {250985,250941,1}, {251390,250538,1}, {251458,250606,1}, {252833,252462,1}, {252883,252480,1}, {253974,253973,1}, {254682,10011,1}, {269901,269900,1}, {269903,269902,1}, {274491,274490,1} },
        buy = { { 254432, 5, 750 } }, tile = "totems, 12 recipes" },
    { ids = { 576 }, name = "Timbermaw Hold",
        recipes = { {13484,7080,1}, {19202,19043,2}, {19204,19048,3}, {19215,19047,2}, {19218,19050,3}, {19326,19044,2}, {19327,19049,3}, {20253,15064,1}, {20254,15065,1}, {251469,250617,3}, {251470,250618,3} },
        buy = { { 273050, 5, 100 } }, tile = "pouches, feathers, 14 patterns" },
    { ids = { 609 }, name = "Cenarion Circle",
        recipes = { {22219,22198,3}, {22221,22191,4}, {22310,22251,1}, {22312,22252,3}, {22683,22660,3}, {22772,22758,1}, {22773,22757,2}, {22774,22756,3}, {275580,275604,1}, {275581,275605,2}, {275582,275606,2}, {275583,275607,1}, {275584,275608,2}, {275585,275609,2}, {275586,275610,1}, {275587,275611,2}, {275588,275612,2}, {275589,275613,1}, {275590,275614,2}, {275591,275615,2}, {275592,275616,1}, {275593,275617,2}, {275594,275618,2}, {275595,275619,1}, {275596,275620,2}, {275597,275621,2}, {275598,275622,1}, {275599,275623,2}, {275600,275624,2}, {275601,275625,1}, {275602,275626,2}, {275603,275627,2} },
        buy = { { 20404, 10, 100 } }, tile = "twilight texts, 34 patterns" },
    { ids = { 529 }, name = "Argent Dawn",
        recipes = { {12698,12625,3}, {13482,7078,2}, {19203,19051,2}, {19205,19057,3}, {19216,19056,2}, {19217,19059,3}, {19328,19052,2}, {19329,19058,3}, {19442,19440,2}, {22703,22669,4}, {22704,22670,3} },
        farm = "scourgestones", tile = "scourgestones, the Dawn patterns" },
    { ids = { 2747 }, name = "Barkskin Burrow",
        recipes = { {254134,254133,2}, {274415,267341,1} },
        farm = "Deadwood Tribal Beads", tile = "beads, 3 recipes" },
    { ids = { 2740 }, name = "Kirin Tor", side = "Alliance",
        recipes = { {276984,277048,1}, {276985,277049,1}, {276986,277050,1}, {276987,277051,1}, {276988,277052,1}, {276989,277053,1}, {276990,277054,1}, {276991,277055,1} },
        farm = "Motes of Unstable Magic", tile = "unstable magic, 8 patterns" },
    { ids = { 2787 }, name = "Earthen Ring", side = "Horde",
        recipes = { {276976,277040,1}, {276977,277041,1}, {276978,277042,1}, {276979,277043,1}, {276980,277044,1}, {276981,277045,1}, {276982,277046,1}, {276983,277047,1} },
        farm = "Motes of Unstable Magic", tile = "unstable magic, 8 patterns" },
    { ids = { 2758 }, name = "Nightclaw Druids",
        recipes = { {276928,276992,2}, {276929,276993,1}, {276930,276994,1}, {276931,276995,1}, {276932,276996,2}, {276933,276997,1}, {276934,276998,2}, {276935,276999,1}, {276936,277000,1}, {276937,277001,1}, {276938,277002,2}, {276939,277003,1}, {276940,277004,2}, {276941,277005,1}, {276942,277006,1}, {276943,277007,1}, {276944,277008,2}, {276945,277009,1}, {276946,277010,2}, {276947,277011,1}, {276948,277012,1}, {276949,277013,1}, {276950,277014,2}, {276951,277015,1}, {276952,277016,2}, {276953,277017,1}, {276954,277018,1}, {276955,277019,1}, {276956,277020,2}, {276957,277021,1}, {276958,277022,2}, {276959,277023,1}, {276960,277024,1}, {276961,277025,1}, {276962,277026,2}, {276963,277027,1}, {276964,277028,2}, {276965,277029,1}, {276966,277030,1}, {276967,277031,1}, {276968,277032,2}, {276969,277033,1}, {276970,277034,2}, {276971,277035,1}, {276972,277036,1}, {276973,277037,1}, {276974,277038,2}, {276975,277039,1} },
        farm = "Al'Aketh ears", tile = "leveling greens, 48 patterns" },
    { ids = { 59 }, name = "Thorium Brotherhood",
        recipes = { {17017,16980,2}, {17018,16979,1}, {17022,16982,1}, {17023,16983,1}, {17025,16984,2}, {17049,16989,2}, {17051,17014,1}, {17052,17013,3}, {17053,16988,3}, {17059,17015,2}, {17060,17016,2}, {19206,19148,2}, {19207,19164,3}, {19208,19166,3}, {19209,19167,3}, {19210,19170,4}, {19211,19168,4}, {19212,19169,4}, {19219,19156,2}, {19220,19165,3}, {19330,19149,2}, {19331,19157,3}, {19332,19162,3}, {19333,19163,3}, {20040,20039,4}, {20761,7068,1} },
        buy = { { 11382, 1, 200 }, { 11370, 10, 50 } }, tile = "Dark Iron, 31 plans" },
}

local F = {}
FT.Factions = F
local STAND = { [0] = "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
local AT = { [0] = 0, 3000, 9000, 21000, 42000 }
F.STAND, F.AT = STAND, AT
local MIN_PER_DAY = 3
local BUSY = 10 -- crafts a day counted at most (what one player can sell)

local function PerDay(id)
    local r = FT.Feed and FT.Feed.Rate and FT.Feed.Rate(id)
    if r and r.perDay then return r.perDay end
    r = FT.Sales and FT.Sales.Rate and FT.Sales.Rate(id)
    return r and r.perDay or 0
end
F.PerDay = PerDay

local function Side()
    local s = UnitFactionGroup and UnitFactionGroup("player")
    return (s == "Horde" or s == "Alliance") and s or nil
end

-- your reputation from Neutral 0 (the best of rival clans), and the standing it's at (0..4; under Neutral: 0)
function F.Standing(x)
    local best
    for _, id in ipairs(x.ids) do
        if GetFactionInfoByID then
            local ok, name, _, _, _, _, value = pcall(GetFactionInfoByID, id)
            if ok and name and type(value) == "number" and (not best or value > best) then best = value end
        end
    end
    best = best or 0
    local st = 0
    for i = 4, 1, -1 do if best >= AT[i] then st = i break end end
    return best, st
end

-- what one craft of a recipe's product brings over its materials, and how many sell a day
local function Value(makes)
    local r = FT.Craft and FT.Craft.RecipeFor and FT.Craft.RecipeFor(makes)
    local e = r and FT.Craft.Eval(r)
    if not (e and e.complete and e.profit and e.via == "ah") then return nil end
    return e.profit, PerDay(makes), e, FT.Craft.CooldownDays and FT.Craft.CooldownDays(r) or nil
end

-- the cheapest way to buy reputation here (gold a reputation point), and the turn-in it is
function F.Buy(x)
    local best, how
    for _, b in ipairs(x.buy or {}) do
        local p = FT.Price(b[1])
        if p and PerDay(b[1]) >= 1 then
            local per = p * b[2] / b[3]
            if not best or per < best then best, how = per, b end
        end
    end
    return best, how
end

-- every faction for this side: { x, value, standing, best = { recipe, makes, standing, profit, perDay }, unlocks
-- (by standing: tradeable recipes that pay), need (reputation to the best's standing), cost (gold; nil: farmed),
-- done (already there) }
local memo, memoAt
local function Stamp() return tostring(FT.Feed and FT.Feed.ReadT and FT.Feed.ReadT() or 0) .. ":" .. math.floor(time() / 600) end
function F.Rows()
    local s = Stamp()
    if memo and memoAt == s then return memo end
    local side = Side()
    local out = {}
    for _, x in ipairs(FT.FACTIONS) do
        if not x.side or not side or x.side == side then
            local value, st = F.Standing(x)
            local row = { x = x, value = value, standing = st, pays = {} }
            for _, r in ipairs(x.recipes) do
                local profit, per, e, cd = Value(r[2])
                if profit and profit > 0 and per >= MIN_PER_DAY then
                    -- (a transmute or Mooncloth: one craft every cooldown, however many sell)
                    local crafts = math.min(per, BUSY, cd and (1 / cd) or BUSY)
                    local y = { recipe = r[1], makes = r[2], standing = r[3], profit = profit, perDay = per, cost = e.cost, revenue = e.revenue,
                        cooldown = cd, score = profit * crafts }
                    row.pays[#row.pays + 1] = y
                    if not row.best or y.score > row.best.score then row.best = y end
                end
            end
            table.sort(row.pays, function(a, b) return a.score > b.score end)
            if row.best then
                row.need = math.max(0, AT[row.best.standing] - value)
                row.done = row.need == 0
                local per = F.Buy(x)
                row.perRep = per
                row.cost = row.done and 0 or (per and per * row.need or nil)
                out[#out + 1] = row
            end
        end
    end
    -- the supply camps (Merchant's Favor): the best camp recipe, its Favor and the writs to its standing
    local R = FT.Reps
    if R and FT.REPS and R.Recipes then
        local best
        for _, skill in ipairs(R.PROFS or {}) do
            for _, y in ipairs(R.Recipes(skill) or {}) do
                if y.kind == "p" and y.profit and (y.perDay or 0) >= MIN_PER_DAY then
                    local score = y.profit * math.min(y.perDay, BUSY)
                    if not best or score > best.score then best = { recipe = y.id, makes = y.makes, standing = y.standing, profit = y.profit, perDay = y.perDay, score = score, favor = y.unlock } end
                end
            end
        end
        if best then
            local total, st = R.Standing()
            local need, gold = R.ToStanding(best.standing)
            local row = { camp = true, x = { name = "Merchant's Favor", short = "Merchant's Favor", tile = "crates, writs, camp recipes" },
                value = total, standing = st, best = best, pays = { best }, need = need or 0, done = (need or 0) <= 0 }
            row.cost = (gold or 0) + (best.favor or 0)
            if not gold and not row.done then row.cost = nil end
            out[#out + 1] = row
        end
    end
    -- the cheapest to unlock first; farmed ones last
    table.sort(out, function(a, b)
        local ca, cb = a.cost or math.huge, b.cost or math.huge
        if ca ~= cb then return ca < cb end
        return a.best.score > b.best.score
    end)
    memo, memoAt = out, s
    return out
end

-- the three cards: the biggest craft, the one that sells the most, the cheapest to unlock - three different factions
function F.Heroes(rows)
    rows = rows or F.Rows()
    local picked, out = {}, {}
    local function Pick(better, why)
        local b
        for _, r in ipairs(rows) do if not picked[r] and (not b or better(r, b)) then b = r end end
        if b then picked[b] = true; out[#out + 1] = { row = b, why = why } end
    end
    Pick(function(a, b) return a.best.profit > b.best.profit end, "biggest")
    -- (a cooldown craft sells by the thousand but makes one a day: not "the one that sells the most")
    local function Busy(r) return r.best.cooldown and 0 or r.best.perDay end
    Pick(function(a, b) return Busy(a) > Busy(b) end, "busiest")
    Pick(function(a, b) return (a.cost or math.huge) < (b.cost or math.huge) end, "cheapest")
    return out
end

-- turn-ins grinders buy, up since the price file's first week: { id, now, was, rise, perDay, who }, rising first
function F.Grinders(n)
    local cand = {}
    for _, x in ipairs(FT.FACTIONS) do
        for _, b in ipairs(x.buy or {}) do cand[#cand + 1] = { id = b[1], who = string.format(L["%s turn-ins"], L[x.short or x.name] or x.short or x.name) } end
    end
    for _, c in ipairs(FT.Crates and FT.Crates.DATA or {}) do
        cand[#cand + 1] = { id = c[1], who = L["Merchant's Favor grinders"] }
    end
    local today = FT.Day(time())
    local out = {}
    for _, c in ipairs(cand) do
        local now = FT.Price(c.id)
        local per = PerDay(c.id)
        local d = FT.Feed and FT.Feed.Daily and FT.Feed.Daily(c.id, today - 40)
        if now and per >= 50 and d then
            local days = {}
            for k in pairs(d) do days[#days + 1] = k end
            table.sort(days)
            local first = {}
            for i = 1, math.min(7, #days) do first[#first + 1] = d[days[i]].low end
            table.sort(first)
            local was = #first >= 3 and first[math.floor((#first + 1) / 2)] or nil
            if was and was > 0 and #days >= 10 then
                c.now, c.was, c.rise, c.perDay = now, was, now / was - 1, per
                out[#out + 1] = c
            end
        end
    end
    table.sort(out, function(a, b) return a.rise > b.rise end)
    local top = {}
    for i = 1, math.min(n or 4, #out) do if out[i].rise > 0.05 then top[#top + 1] = out[i] end end
    return top
end

-- your standing with the factions you've met: { name, standing, share of the way to the next, next words }
function F.Yours(n)
    local out = {}
    for _, r in ipairs(F.Rows()) do
        if r.value > 0 and r.standing < 4 then
            local lo, hi = AT[r.standing], AT[r.standing + 1]
            local nextN = 0
            for _, y in ipairs(r.x.recipes or {}) do if y[3] == r.standing + 1 then nextN = nextN + 1 end end
            out[#out + 1] = { name = r.x.name, standing = r.standing, share = (r.value - lo) / (hi - lo),
                next = nextN > 0 and string.format(L["%s: %d recipes"], L[STAND[r.standing + 1]], nextN) or L[STAND[r.standing + 1]] }
        end
    end
    table.sort(out, function(a, b) if a.standing ~= b.standing then return a.standing > b.standing end return a.share > b.share end)
    while #out > (n or 3) do table.remove(out) end
    return out
end

FT.On("FT_PRICES_CHANGED", function() memo = nil end)
FT.On("UPDATE_FACTION", function() memo = nil end)
FT.On("FT_RECIPES_CHANGED", function() memo = nil end)
