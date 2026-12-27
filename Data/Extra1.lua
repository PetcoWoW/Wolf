-- Wolf: Wolf's Den (its own addon, WolfDen - Wolf Beta's companion on CurseForge, updated once a day): the daily
-- prices of every US auction house and every crafting recipe. (This file was a spare in the file list.)
--  * the recipes: Wolf's own when it carries them (the full Wolf does), else the Den's (Wolf Beta leaves its own out)
--  * the prices: the Den's file or Wolf's own (the hourly one the full Wolf gets): whichever was built later.
--    Chosen once, here; the other is let go so it doesn't sit in memory.
--  * (Update 150, Jay: "make Curseforge 1:1 with the friends addon" / "AH support from any realm") the Den carries
--    every region, and each region's houses in a piece per realm type (loaded by the Den, or by Sources/Feed.lua):
--    the newer file is the base, and the other's regions and houses it lacks (or has older) go into it, so the
--    companion's hourly houses and the Den's every-realm pieces both count. Houses this character can't use are
--    let go after login as ever (Sources/Feed.lua, Prune).
local _, FT = ...

-- the recipe file's tables (Data/Recipes.lua: the recipes, the enchants, the recipe items)
local RECIPES = { "RECIPE_DB", "ENCHANT_DB", "RECIPE_ITEMS" }

-- (Update 150) a house of the Den taken into the hourly file only while it's this fresh: the companion puts the Den
-- in once and never updates it, so a friend's copy can be weeks old - better no Blizzard prices than those
-- RULE R4: a Den house over a day and a half old stays out of the hourly file's prices
local DEN_FRESH = 36 * 3600

-- what only the hourly file carries, kept when the Den's prices are the newer ones
local KEEP = { "release", "companion", "intel", "web", "dial", "ev" } -- (153) ev: the event record

local function Usable(f)
    return type(f) == "table" and type(f.regions) == "table"
end

local function Take()
    local den = WolfDen
    if type(den) ~= "table" then return false end
    for _, name in ipairs(RECIPES) do
        if FT[name] == nil and type(den[name]) == "table" then FT[name] = den[name] end
        -- (Update 132: the companion puts the Den beside the full Wolf too) Wolf's own recipes are the ones used: the
        -- Den's copy is let go, so it isn't held twice
        if FT[name] ~= den[name] then den[name] = nil end
    end
    local daily = den.FEED
    local mine = FT.FEED
    -- (the hourly file's own region, when it has one: where a client whose region Wolf can't tell is)
    if Usable(mine) and mine.home == nil then
        local only, n = nil, 0
        for rid in pairs(mine.regions) do only, n = rid, n + 1 end
        if n == 1 then mine.home = only end
    end
    if Usable(daily) then
        local base, other = mine, daily
        if not Usable(mine) or (tonumber(daily.built) or 0) > (tonumber(mine.built) or 0) then
            base, other = daily, mine
            FT.denPrices = true
        end
        if Usable(other) then
            local denIsOther = other == daily
            local now = time and time() or 0
            for _, k in ipairs(KEEP) do
                if base[k] == nil then base[k] = other[k] end
            end
            if base.home == nil then base.home = other.home end
            for rid, ro in pairs(other.regions) do
                local rb = base.regions[rid]
                if type(ro) == "table" then
                    if type(rb) ~= "table" then
                        base.regions[rid] = ro
                    else
                        if rb.pieces == nil then rb.pieces = ro.pieces end
                        -- (Update 183) the region's typical prices: the newer of the two
                        if type(ro.base) == "string" and ro.base ~= "" and (type(rb.base) ~= "string" or rb.base == ""
                            or (tonumber(ro.baseT) or 0) > (tonumber(rb.baseT) or 0)) then rb.base, rb.baseT = ro.base, ro.baseT end
                        if type(rb.houses) ~= "table" then rb.houses = {} end
                        for hid, h in pairs(type(ro.houses) == "table" and ro.houses or {}) do
                            local cur = rb.houses[hid]
                            local fresh = not denIsOther or now - (tonumber(h.t) or 0) <= DEN_FRESH
                            if fresh and type(h) == "table" and (type(cur) ~= "table" or (tonumber(cur.t) or 0) < (tonumber(h.t) or 0)) then
                                rb.houses[hid] = h
                            end
                        end
                    end
                end
            end
        end
        FT.FEED = base
    end
    den.FEED = nil
    return true
end
FT.TakeDen = Take

-- (it loads first, when it's there: Wolf's TOC names it an optional dependency)
if not Take() then
    local f = CreateFrame("Frame")
    f:RegisterEvent("ADDON_LOADED")
    f:SetScript("OnEvent", function(self, _, name)
        if name == "WolfDen" and Take() then
            self:UnregisterAllEvents()
            if FT.Fire then FT.Fire("FT_SOURCES_CHANGED") end
        end
    end)
end
