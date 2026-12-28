-- Wolf's Den: loads this realm's prices. (Update 150, Jay: "make Curseforge 1:1 with the friends addon" and "make sure
-- curseforge users get AH support from any realm") Prices.lua is the index: every region Forever runs in, and for each
-- the name of its piece per realm type (WolfDen_US_PvP and so on: load-on-demand addons beside this one, each holding
-- that realm type's auction houses with the same detail as the hourly file). Only this realm's piece is loaded, here,
-- before Wolf loads (Wolf names the Den an optional dependency), so even a Wolf from before Update 150 finds its
-- prices. When the realm type can't be told from the realm, Wolf loads the piece itself once it knows (Settings >
-- Basics > Realm type, or another Wolf on the server).
WolfDen = WolfDen or {}
local Den = WolfDen

local LOAD = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
local REGION_IDS = { US = 1, NA = 1, KR = 2, EU = 3, TW = 4 }
-- the realm's ruleset by its id (the id in a character's GUID, modulo 16384), as Wolf's Sources/Feed.lua has it
local REALM_RULESET = {
    [366] = "pvp", [369] = "pvp", [372] = "pvp", [623] = "normal", [626] = "normal", [629] = "normal",
    [887] = "roleplay", [888] = "roleplay", [889] = "roleplay",
    [3963] = "roleplay-pvp", [3964] = "roleplay-pvp", [3965] = "roleplay-pvp",
    [8558] = "pvp", [8561] = "pvp", [8564] = "pvp", [8815] = "normal", [8818] = "normal", [8821] = "normal",
    [9079] = "roleplay", [9080] = "roleplay", [9081] = "roleplay",
    [12155] = "roleplay-pvp", [12156] = "roleplay-pvp", [12157] = "roleplay-pvp",
}

-- "CAMWOW EU5 Realm 8 PvP" -> "EU", "pvp" (an empty kind: Normal)
local function FromName(name)
    if type(name) ~= "string" then return nil, nil end
    local region, kind = name:match("%f[%a](%a%a)%d*%s+[Rr]ealm%s+%d+%s*(.-)%s*$")
    if not region then return nil, nil end
    kind = kind:lower():gsub("[^%w]+", "")
    local rs = (kind == "" or kind == "pve" or kind == "normal") and "normal" or kind == "pvp" and "pvp"
        or (kind == "rp" or kind == "roleplay") and "roleplay" or (kind == "rppvp" or kind == "roleplaypvp") and "roleplay-pvp" or nil
    return region:upper(), rs
end

-- this client's region in the index (nil: none of its regions)
function Den.RegionOf(feed)
    if type(feed) ~= "table" or type(feed.regions) ~= "table" then return nil end
    local id = GetCurrentRegion and GetCurrentRegion()
    if id and feed.regions[id] then return id end
    local name = GetCurrentRegionName and GetCurrentRegionName()
    local byName = type(name) == "string" and REGION_IDS[name:upper()]
    if byName and feed.regions[byName] then return byName end
    local fromRealm = REGION_IDS[FromName(GetRealmName and GetRealmName()) or ""]
    if fromRealm and feed.regions[fromRealm] then return fromRealm end
    return nil
end

-- this realm's ruleset when the game or the realm tells it (game mode, its name, its id): nil when it doesn't
-- (Update 160) first what the game says: its game mode's record id, as Wolf's Sources/Feed.lua reads it
local GAME_MODE_RULESET = { [14] = "pvp", [15] = "normal", [16] = "roleplay", [18] = "roleplay-pvp" }
function Den.RulesetOf()
    local gr = C_GameRules
    if gr and gr.GetCurrentGameModeRecordID then
        local ok, mode = pcall(gr.GetCurrentGameModeRecordID)
        if ok and GAME_MODE_RULESET[mode or 0] then return GAME_MODE_RULESET[mode] end
    end
    local _, rs = FromName(GetRealmName and GetRealmName())
    if rs then return rs end
    local id = GetRealmID and GetRealmID()
    if not id then
        local guid = UnitGUID and UnitGUID("player")
        id = guid and tonumber(guid:match("^Player%-(%d+)"))
    end
    return id and REALM_RULESET[id % 16384] or nil
end

-- a loaded piece's houses (WolfDen.PIECE) into a feed's region: a house only where the feed has none or an older one
function Den.Merge(feed)
    local p = Den.PIECE
    Den.PIECE = nil
    if type(p) ~= "table" or type(p.houses) ~= "table" or not p.region or type(feed) ~= "table" then return 0 end
    feed.regions = type(feed.regions) == "table" and feed.regions or {}
    local r = feed.regions[p.region]
    if type(r) ~= "table" then r = {}; feed.regions[p.region] = r end
    if type(r.houses) ~= "table" then r.houses = {} end
    local n = 0
    for hid, h in pairs(p.houses) do
        local cur = r.houses[hid]
        if type(h) == "table" and (type(cur) ~= "table" or (tonumber(cur.t) or 0) < (tonumber(h.t) or 0)) then
            r.houses[hid] = h
            n = n + 1
        end
    end
    return n
end

-- a folder turned off in the game's AddOns list, turned back on (true: it's on now). (Update 187, a player's tip:
-- "WolfDen_US_PvP: disabled") Forever knows a character by its GUID: EnableAddOn with a name does nothing and says
-- nothing. So by the GUID, and when the game still calls it off, for the whole account
function Den.TurnOn(name)
    local on = (C_AddOns and C_AddOns.EnableAddOn) or EnableAddOn
    if not on then return false end
    local state = C_AddOns and C_AddOns.GetAddOnEnableState
    local me = UnitGUID and UnitGUID("player")
    if type(me) ~= "string" or (issecretvalue and issecretvalue(me)) then me = nil end
    local function On()
        if not state then return nil end
        local ok, n = pcall(state, name, me)
        return ok and type(n) == "number" and n > 0 or false
    end
    if me then pcall(on, name, me) end
    if not me or On() == false then pcall(on, name) end
    return On() ~= false
end

-- the piece of a region and ruleset, loaded once, into the feed (true: its houses are in)
Den.loaded = Den.loaded or {}
function Den.LoadPiece(feed, regionID, rs)
    local r = type(feed) == "table" and type(feed.regions) == "table" and feed.regions[regionID]
    local name = r and type(r.pieces) == "table" and r.pieces[rs]
    if type(name) ~= "string" or not LOAD then return false end
    if Den.loaded[name] then return true end
    -- (Update 183) a folder turned off in the game's AddOns list is turned back on and loaded (it's the Den's own, read
    -- only for its realm type); one that didn't load isn't remembered as failed: Wolf tries it again
    local function Try()
        return pcall(LOAD, name) and (C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(name)
            or IsAddOnLoaded and IsAddOnLoaded(name)) and true or false
    end
    local ok = Try()
    if not ok then
        if Den.TurnOn(name) then
            ok = Try()
            Den.woke = not ok and name or nil -- (on again, but not loaded: it takes a /reload; Wolf says so)
        end
    end
    if ok then ok = Den.Merge(feed) > 0 or type(r.houses) == "table" and next(r.houses) ~= nil end
    Den.loaded[name] = ok or nil
    return ok
end

-- now, when the realm tells its ruleset; else when the Den's saved data loads (right after this file, before Wolf),
-- by what Wolf found out last time on this realm (Settings, another Wolf): WolfDenDB.realms[realm name], which Wolf
-- writes. So the piece is in before the loading screen ends, every login
do
    local feed = Den.FEED
    local rid = Den.RegionOf(feed)
    local rs = rid and Den.RulesetOf()
    if rs then
        Den.LoadPiece(feed, rid, rs)
    elseif rid and CreateFrame then
        local f = CreateFrame("Frame")
        f:RegisterEvent("ADDON_LOADED")
        f:SetScript("OnEvent", function(self, _, name)
            if name ~= "WolfDen" then return end
            self:UnregisterAllEvents()
            local db = WolfDenDB
            local realm = GetRealmName and GetRealmName()
            local known = type(db) == "table" and type(db.realms) == "table" and realm and db.realms[realm]
            if type(known) == "string" and Den.FEED == feed then Den.LoadPiece(feed, rid, known) end
        end)
    end
end
