-- Wolf: the price feed. Every release carries Data/Feed.lua, built hourly outside the game from
-- Blizzard's own auction data for every WoW Forever auction house (tools/feed/build.mjs): the lowest price of each
-- item, how many are listed and in how many auctions, what sold over the last 7 days and the daily lows of the
-- last 30 days (FT.FEED.days). So prices are there before your first scan, and for the house you aren't standing at.
--
-- How it is used:
--  * at login (and when the house you look at changes) the feed's prices go into the history as a scan of the
--    whole market - unless a scan of your own (or one received from another player) is newer;
--  * the days you didn't scan get the feed's daily lows on the charts (History.lua, like Auctionator's days);
--  * "sells ~N a day" uses the feed's 7 days of sales when they cover more hours than what you watched yourself
--    (Sales.lua).
-- Settings > Sources turns it off.
local ADDON, FT = ...
local L = FT.L

local F = {}
FT.Feed = F

-- Blizzard's auction houses by ruleset and side (the same ids in every region)
local HOUSE_IDS = {
    pvp = { Alliance = 110, Horde = 113, Neutral = 116 },
    normal = { Alliance = 111, Horde = 114, Neutral = 117 },
    roleplay = { Alliance = 119, Horde = 120, Neutral = 121 },
    ["roleplay-pvp"] = { Alliance = 123, Horde = 124, Neutral = 125 },
}
-- The realm's ruleset when its name doesn't tell it: by realm id (the id the game gives, modulo 16384)
local REALM_RULESET = {
    -- US and TW
    [366] = "pvp", [369] = "pvp", [372] = "pvp", [623] = "normal", [626] = "normal", [629] = "normal",
    [887] = "roleplay", [888] = "roleplay", [889] = "roleplay",
    [3963] = "roleplay-pvp", [3964] = "roleplay-pvp", [3965] = "roleplay-pvp",
    -- EU and KR
    [8558] = "pvp", [8561] = "pvp", [8564] = "pvp", [8815] = "normal", [8818] = "normal", [8821] = "normal",
    [9079] = "roleplay", [9080] = "roleplay", [9081] = "roleplay",
    [12155] = "roleplay-pvp", [12156] = "roleplay-pvp", [12157] = "roleplay-pvp",
}

local parsed = {} -- house id -> { t, items = { [itemID] = entry } }
local reading = {} -- house id -> a read under way in the background (F.Warm)
local region     -- the feed's data of this client's region

local function Dec(s)
    if s == nil or s == "" then return nil end
    return tonumber(s, 36)
end
-- (Update 119, the lag) the base-36 number at s[i..j] without making a string of it (nil: empty or not a number):
-- reading an item's 30 daily lows made 30 little strings for the game to sweep up
local byte = string.byte
local function DecAt(s, i, j)
    if j < i then return nil end
    local v = 0
    for k = i, j do
        local b = byte(s, k)
        if b >= 48 and b <= 57 then v = v * 36 + b - 48
        elseif b >= 97 and b <= 122 then v = v * 36 + b - 87
        elseif b >= 65 and b <= 90 then v = v * 36 + b - 55
        else return nil end
    end
    return v
end
F.DecAt = DecAt

function F.Loaded()
    return type(FT.FEED) == "table" and type(FT.FEED.regions) == "table"
end

-- loaded and allowed in Settings
function F.On()
    return F.Loaded() and not (FT.S and FT.S.useFeed == false)
end

-- (Update 150) the feed carries every region Forever runs in (Wolf's Den): this client's, by the game's region id,
-- its region name, or the region in the realm's name ("CAMWOW EU5 Realm 8 PvP"). Was: the only region in the
-- feed when the id wasn't one it knew - an EU player got the US prices as if they were theirs.
local REGION_IDS = { US = 1, NA = 1, KR = 2, EU = 3, TW = 4 }
-- RULE R3: the client's own region, never another region's prices
local function RegionID()
    local regs = FT.FEED.regions
    local id = GetCurrentRegion and GetCurrentRegion()
    if id and regs[id] then return id end
    local name = GetCurrentRegionName and GetCurrentRegionName()
    local n = type(name) == "string" and REGION_IDS[name:upper()]
    if n and regs[n] then return n end
    local server = FT.ServerOf and FT.ServerOf(FT.RealmName and FT.RealmName() or (GetRealmName and GetRealmName()) or "")
    n = type(server) == "string" and REGION_IDS[(server:match("^(%a%a)%-") or ""):upper()]
    if n and regs[n] then return n end
    -- none of those: an id the game made up (WoW Forever may give its own) and a realm name without a region - the
    -- only region in the feed, else the hourly file's own (FT.FEED.home: the region the companion's prices are of)
    if id and id >= 1 and id <= 4 then return nil end
    local only, count = nil, 0
    for k in pairs(regs) do only, count = k, count + 1 end
    if count == 1 then return only end
    return FT.FEED.home and regs[FT.FEED.home] and FT.FEED.home or nil
end
local regionID
local function Region()
    if region ~= nil then return region or nil end
    region = false
    if not F.Loaded() then return nil end
    regionID = RegionID()
    region = regionID and FT.FEED.regions[regionID] or false
    return region or nil
end
function F.RegionID() Region(); return regionID end

-- "PvP", "us-pvp", "RP-PvP Alliance"... -> a ruleset (nil: no clue in it)
local function KindIn(text)
    if type(text) ~= "string" then return nil end
    local t = text:lower()
    if t:find("rp%-?pvp") or t:find("roleplay%-?pvp") then return "roleplay-pvp" end
    if t:find("pvp") then return "pvp" end
    if t:find("%f[%a]rp%f[%A]") or t:find("roleplay") then return "roleplay" end
    if t:find("normal") or t:find("pve") then return "normal" end
    -- (Update 150) other languages' words for them ("JcJ": joueur contre joueur, jugador contra jugador)
    if (t:find("rollenspiel") or t:find("%f[%a]rsp%f[%A]") or t:find("%f[%a]jdr%f[%A]") or t:find("%f[%a]rol%f[%A]"))
        and (t:find("jcj") or t:find("pvp")) then return "roleplay-pvp" end
    if t:find("jcj") then return "pvp" end
    if t:find("rollenspiel") or t:find("%f[%a]rsp%f[%A]") or t:find("%f[%a]jdr%f[%A]") or t:find("%f[%a]rol%f[%A]") then return "roleplay" end
    if t:find("jce") or t:find("%f[%a]jcm%f[%A]") then return "normal" end
    return nil
end

-- this realm's ruleset: "pvp", "normal", "roleplay" or "roleplay-pvp" (nil: not told), and how it was told.
-- In order: your choice (Settings > Basics > Realm type), the game's own rule set (Update 160), the realm's name, its id, Auctionator's name for its
-- price list ("PvP Alliance"), and last: the one ruleset the feed carries a house of your side for.
-- (Update 119, the lag) asked ~90,000 times in the first minute (every feed read asks which house): worked out once,
-- again when the settings change or a new character loads
-- (Update 150) a realm Wolf couldn't tell is remembered as not told (it was asked again at every price read, the
-- Auctionator list searched each time), until something changes: the settings, a new character, another Wolf telling
local rulesetMemo, rulesetHow
local Ruleset
-- (Update 150) a realm type the realm itself doesn't tell (Settings, another Wolf, Auctionator) is written where Wolf's
-- Den reads it at the next login (WolfDenDB, its saved data), so the Den loads this realm's prices before Wolf loads
local function TellDen(rs, how)
    if not rs or how == "name" or how == "id" or how == "game" or how == "only" or type(WolfDen) ~= "table" then return end
    local realm = GetRealmName and GetRealmName()
    if type(realm) ~= "string" or realm == "" then return end
    if type(WolfDenDB) ~= "table" then WolfDenDB = {} end
    if type(WolfDenDB.realms) ~= "table" then WolfDenDB.realms = {} end
    WolfDenDB.realms[realm] = rs
end
function F.Ruleset()
    if rulesetMemo ~= nil then return rulesetMemo or nil, rulesetHow end
    local rs, how = Ruleset()
    rulesetMemo, rulesetHow = rs or false, how
    TellDen(rs, how)
    return rs, how
end
local function Forget() rulesetMemo = nil end
FT.On("FT_SETTINGS_CHANGED", Forget)
FT.On("PLAYER_ENTERING_WORLD", Forget)
FT.On("FT_SOURCES_CHANGED", Forget)

-- (Update 150, Jay: "AH support from any realm") a realm whose name and id don't tell its type: what another Wolf on
-- the server says (Sources/Net.lua, "K"), kept by the realm's id so it's known at every login after
local function RealmKey()
    local guid = UnitGUID and UnitGUID("player")
    local id = guid and tonumber(guid:match("^Player%-(%d+)")) or (GetRealmID and GetRealmID())
    return id and tostring(id) or nil
end
function F.Learned()
    local key, t = RealmKey(), FT.db and FT.db.realmRuleset
    local rs = key and type(t) == "table" and t[key]
    return HOUSE_IDS[rs or ""] and rs or nil
end
function F.Learn(rs)
    local key = RealmKey()
    if not (key and FT.db and HOUSE_IDS[rs or ""]) or F.Learned() == rs then return false end
    FT.db.realmRuleset = type(FT.db.realmRuleset) == "table" and FT.db.realmRuleset or {}
    FT.db.realmRuleset[key] = rs
    Forget()
    FT.Fire("FT_SOURCES_CHANGED")
    return true
end
-- (Update 160) the game itself says which ruleset this realm plays by: its game mode's record id. Only the ids known
-- for certain; another id (or 0 before the world loads) tells nothing and the old clues follow.
local GAME_MODE_RULESET = { [14] = "pvp", [15] = "normal", [16] = "roleplay", [18] = "roleplay-pvp" }
F.GAME_MODE_RULESET = GAME_MODE_RULESET
function F.GameModeRuleset()
    local gr = C_GameRules
    local ok, id = false, nil
    if gr and gr.GetCurrentGameModeRecordID then ok, id = pcall(gr.GetCurrentGameModeRecordID) end
    return ok and GAME_MODE_RULESET[id or 0] or nil
end
Ruleset = function()
    local pick = FT.S and FT.S.realmType
    if pick and pick ~= "auto" and HOUSE_IDS[pick] then return pick, "setting" end
    local mode = F.GameModeRuleset()
    if mode then return mode, "game" end
    local name = FT.RealmName and FT.RealmName() or (GetRealmName and GetRealmName()) or ""
    local server = FT.ServerOf(name)
    local kind = server and server:match("^%a%a%-(.+)$")
    if kind and HOUSE_IDS[kind] then return kind, "name" end
    local id = GetRealmID and GetRealmID()
    if not id then
        local guid = UnitGUID and UnitGUID("player")
        id = guid and tonumber(guid:match("^Player%-(%d+)"))
    end
    if id and REALM_RULESET[id % 16384] then return REALM_RULESET[id % 16384], "id" end
    kind = KindIn(name)
    if kind then return kind, "name" end
    kind = F.Learned()
    if kind then return kind, "learned" end
    if type(AUCTIONATOR_PRICE_DATABASE) == "table" then
        local side = UnitFactionGroup and UnitFactionGroup("player") or ""
        for key in pairs(AUCTIONATOR_PRICE_DATABASE) do
            if type(key) == "string" and key:find(side, 1, true) then
                kind = KindIn(key)
                if kind then return kind, "auctionator" end
            end
        end
    end
    -- the feed carries one house of your side: that one
    local r = Region()
    if r and r.houses then
        local side = UnitFactionGroup and UnitFactionGroup("player") or ""
        local found
        for rs, ids in pairs(HOUSE_IDS) do
            if r.houses[ids[side]] then
                if found then found = nil; break end
                found = rs
            end
        end
        if found then return found, "only" end
    end
    return nil, nil
end
F.HOUSE_IDS = HOUSE_IDS

-- why the feed isn't on, in a sentence (nil: it is)
function F.WhyOff()
    if not F.Loaded() and FT.PUBLIC then return F.DenSay() end
    if not F.Loaded() then return L["This copy has no Blizzard prices in it: update the addon, or get the prices companion (Settings > About)."] end
    if FT.S and FT.S.useFeed == false then return L["Turned off: Settings > Show all settings > Sources."] end
    if not Region() then return L["The prices in this copy are for another region."] end
    if F.Pruned(F.HouseID(FT.house)) then return L["Realm type changed: /reload to load its prices."] end
    if not F.Ruleset() then
        return string.format(L["Couldn't tell your realm type (realm \"%s\", id %s). Pick it: Settings > Basics > Realm type. (Another Wolf on your server tells it too.)"],
            GetRealmName and GetRealmName() or "?", tostring(GetRealmID and GetRealmID() or "?"))
    end
    if not F.House() then
        -- (Update 183) why, and what to do; typical prices stand in meanwhile
        local name = F.PieceName()
        if name and F.pieceWhy == "missing" then
            return string.format(L["Wolf's Den is missing its %s folder: install Wolf's Den again from the CurseForge app. Until then Wolf shows your region's typical prices."], name)
        elseif name and F.pieceWhy == "reload" then
            return L["Their folder was turned off in the game's AddOns list. Wolf turned it back on: type /reload once to load them. Until then Wolf shows your region's typical prices."]
        elseif name and F.pieceWhy then
            return string.format(L["Wolf's Den couldn't load its %s folder (%s): turn it on in the game's AddOns list, then /reload. Until then Wolf shows your region's typical prices."], name, F.pieceWhy)
        end
        return L["No Blizzard prices for your auction house in this copy."]
    end
    return nil
end

-- Blizzard's id of one of our two auction houses ("faction" or "neutral")
function F.HouseID(house)
    local rs = F.Ruleset()
    local ids = rs and HOUSE_IDS[rs]
    if not ids then return nil end
    if house == "neutral" then return ids.Neutral end
    return ids[UnitFactionGroup and UnitFactionGroup("player") or ""]
end

-- "7911=p,q,n,sold,value,hours,expired,low0,...,low29;" - read lazily: one quick pass keeps each item's text
-- (h.raw), an item is decoded the first time it's asked for (h.items[id]) and forgotten again when nothing holds
-- it; its daily lows only when they're asked for (F.Daily). Decoding all 7,000+ items at once took ~100 ms in one
-- frame (a stutter at login) and ~4 MB.
local function Decode(rest)
    local p, q, n, sold, value, hours, expired, lows = rest:match("^([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),?(.*)$")
    if not p then return nil end
    return {
        p = Dec(p), q = Dec(q), n = Dec(n), sold = Dec(sold) or 0, value = Dec(value) or 0, hours = Dec(hours) or 0,
        expired = Dec(expired) or 0, lowsRaw = lows or "",
    }
end
F.Decode = Decode

-- Reading a house's feed: one pass over its text keeps each item's part (h.raw). That pass is ~15 ms for 7,000+
-- items - done in the background a little each frame right after login (Warm), so nothing waits for it in one
-- frame; whatever asks before it's done finishes the rest at once.
local FIELDS = { "data", "sold", "hourly", "month", "press", "at", "rd", "nn", "fr", "bt" } -- (159) nn: the new normals; (160) fr: new on the AH; (170) bt: when it's usually cheapest
-- (95.14, Jay: "on login Wolf takes up too much memory") each item's part is kept as where it starts in the feed's
-- own text, not as a copy of it: the copies were ~5 MB a house on top of the text (the hourly lines alone ~3 MB).
-- An item's part: F.Piece(text, where) (a string there - put in by hand, the tests - is the part itself)
local function Piece(text, at)
    if type(at) ~= "number" then return at end
    return text and text:match("^([^;]*)", at) or nil
end
F.Piece = Piece
local function NewRead(h)
    return { h = h, field = 1, pos = 1, n = 0, raw = {}, sold = {}, hourly = {}, month = {}, press = {}, at = {}, rd = {}, nn = {}, fr = {}, bt = {} }
end

-- read on until done (true) or the clock passes stopAt (false)
local function ReadOn(st, stopAt)
    local clock = FT.Clock
    while st.field <= #FIELDS do
        local key = FIELDS[st.field]
        local text = st.h[key]
        local into = key == "data" and st.raw or st[key]
        if type(text) == "string" then
            local pos, k = st.pos, 0
            local keep = key == "press" -- (one letter: kept as it is)
            while true do
                local _, b, id, at = text:find("(%d+)=()[^;]*;", pos)
                if not b then break end
                into[tonumber(id)] = keep and text:sub(at, b - 1) or at
                if key == "data" then st.n = st.n + 1 end
                pos = b + 1
                k = k + 1
                if stopAt and k % 250 == 0 and clock() >= stopAt then
                    st.pos = pos
                    return false
                end
            end
        end
        st.field, st.pos = st.field + 1, 1
    end
    return true
end

-- (Update 185) an item's price, how many are listed and in how many auctions in a newer hour laid over the file
-- (F.HourTick, below); nothing: not listed that hour
local function HourPrice(o, id)
    local p, q, n = (Piece(o.data, o.raw[id]) or ""):match("^([^,]*),([^,]*),(.*)$")
    return Dec(p), Dec(q), Dec(n)
end
local hours = {} -- house id -> the newest hour loaded this session: { t, n, data, raw = {}, rd..., rdRaw... }
-- lay it over a house read from the file: its time, its prices, its read. The week behind them (sales, daily lows,
-- hours of the day) stays the file's. Kept in `hours`, so a house read again (a setting changed) gets it again
local function Lay(p, hid)
    local o = hours[hid]
    if not (p and o and (p.t or 0) < o.t) then return p end
    p.fileT = p.fileT or p.t
    p.t, p.hour = o.t, o
    for id in pairs(p.items) do p.items[id] = nil end -- (read again as they're asked for, at the new prices)
    for key, at in pairs({ rd = "rdRaw", nn = "nnRaw", fr = "frRaw", bt = "btRaw" }) do
        if o[key] then p.text[key], p[at] = o[key], o[at] end
    end
    p.rec = o.rec or p.rec
    p.fc, p.fcOf, p.er = o.fc, nil, o.er or p.er -- (Update 187: a forecast is this hour's own, never an older hour's)
    return p
end

local function Finish(st, hid)
    local h, raw = st.h, st.raw
    local out
    local items = setmetatable({}, {
        __mode = "v",
        __index = function(t, id)
            local rest = Piece(h.data, raw[id])
            local o = out and out.hour
            if not rest and not (o and o.raw[id]) then return nil end
            -- (an item only the newer hour has: a price, and nothing known of its week)
            local e = rest and Decode(rest) or { sold = 0, value = 0, hours = 0, expired = 0, lowsRaw = "" }
            if o and e then e.p, e.q, e.n = HourPrice(o, id) end
            rawset(t, id, e)
            return e
        end,
    })
    -- the UTC days the house was really downloaded on (older feeds don't say: none counted)
    local seen = {}
    for d in (type(h.seen) == "string" and h.seen or ""):gmatch("(%d+)") do seen[#seen + 1] = tonumber(d) end
    -- what sold each day (the Radar) and hour by hour (the item page's timeline): kept as text, an item read
    -- when asked for (F.SoldDays, F.Hourly)
    -- text: the feed's own texts the parts are read from (raw: id -> where its part starts in text.data)
    out = { t = h.t, firstDay = h.firstDay, items = items, raw = raw, count = st.n, seen = seen, est = h.est, own = h.own,
        text = { data = h.data, sold = h.sold, hourly = h.hourly, month = h.month, at = h.at, rd = h.rd, nn = h.nn, fr = h.fr, bt = h.bt },
        soldRaw = st.sold, soldFirst = h.soldFirst, hourRaw = st.hourly, hourFirst = h.hourFirst, monthRaw = st.month, pressRaw = st.press, atRaw = st.at, rdRaw = st.rd,
        nnRaw = st.nn, frRaw = st.fr, btRaw = st.bt, rec = h.rec, fc = h.fc, er = h.er }
    return Lay(out, hid)
end

local function Parse(h, st, hid)
    st = st or NewRead(h)
    ReadOn(st)
    return Finish(st, hid)
end
F.Parse = Parse

-- your clock against UTC, in whole hours (Pacific: -8)
function F.UTCOffsetHours()
    local now = time()
    return math.floor((now - time(date("!*t", now))) / 3600 + 0.5)
end

-- An item's sales hour by hour: { hours = { { t = start of the hour (unix), n = sold or nil when not watched,
-- p = its lowest price that hour or nil } x48, oldest first }, tod = { [0..23] = sold an hour at that hour of YOUR
-- day, nil: not watched enough }, todPrice = { [0..23] = its price then against its usual (0.95: 5% under), nil:
-- not known yet } (todPrice nil: a feed from before the robot kept prices by the hour) }; nil when the feed has
-- none (older feeds, too few sales)
function F.Hourly(itemID, house)
    local h = F.House(house)
    local rest = h and h.hourRaw and Piece(h.text.hourly, h.hourRaw[itemID])
    if not (rest and h.hourFirst) then return nil end
    local last, tod, lastP, todP = rest:match("^([^/]*)/([^/]*)/?([^/]*)/?([^/]*)$")
    if not last then return nil end
    local out = { hours = {}, tod = {} }
    local k = 0
    for v in (last .. ","):gmatch("([^,]*),") do
        out.hours[#out.hours + 1] = { t = (h.hourFirst + k) * 3600, n = Dec(v) }
        k = k + 1
    end
    local off = F.UTCOffsetHours()
    local u = 0
    for v in (tod .. ","):gmatch("([^,]*),") do
        local x = Dec(v)
        if u <= 23 then out.tod[(u + off) % 24] = x and x / 10 or nil end
        u = u + 1
    end
    if lastP and lastP ~= "" then
        local i = 0
        for v in (lastP .. ","):gmatch("([^,]*),") do
            i = i + 1
            if out.hours[i] then out.hours[i].p = Dec(v) end
        end
    end
    if todP and todP ~= "" then
        out.todPrice = {}
        local any = false
        u = 0
        for v in (todP .. ","):gmatch("([^,]*),") do
            local x = Dec(v)
            if u <= 23 and x then
                out.todPrice[(u + off) % 24] = x / 1000
                any = true
            end
            u = u + 1
        end
        if not any then out.todPrice = nil end
    end
    return out
end

-- (Update 119, the lag) an item's hourly lows alone, no tables: the last 24 hours' into `a`, the hours before into `b`
-- (both emptied first). The brain wants only these two medians; F.Hourly built 48 tables an item for them (~16 KB).
-- false: no hourly lows for it
function F.HourLowsInto(itemID, a, b, house)
    for k = #a, 1, -1 do a[k] = nil end
    for k = #b, 1, -1 do b[k] = nil end
    local h = F.House(house)
    local text, at = h and h.text and h.text.hourly, h and h.hourRaw and h.hourRaw[itemID]
    if not (at and h.hourFirst) then return false end
    if type(at) ~= "number" then text, at = at, 1 end -- (a part put in by hand: the tests)
    if type(text) ~= "string" then return false end
    local stop = text:find(";", at, true)
    stop = (stop or #text + 1) - 1
    local s1 = text:find("/", at, true)
    if not s1 or s1 > stop then return false end
    local s2 = text:find("/", s1 + 1, true)
    if not s2 or s2 > stop then return false end
    local s3 = text:find("/", s2 + 1, true)
    local pEnd = (s3 and s3 <= stop) and s3 - 1 or stop
    if s2 + 1 > pEnd then return false end
    local n = 1
    for k = at, s1 - 1 do if byte(text, k) == 44 then n = n + 1 end end
    local pos, i = s2 + 1, 0
    while true do
        i = i + 1
        local c = text:find(",", pos, true)
        if not c or c > pEnd then c = pEnd + 1 end
        local p = DecAt(text, pos, c - 1)
        if p then
            if i > n - 24 then a[#a + 1] = p else b[#b + 1] = p end
        end
        if c > pEnd then break end
        pos = c + 1
    end
    return true
end

-- (Dec 6) supply pressure on the robot's last whole day: "down" (5x or more expired unsold than sold: the price fell
-- over the next 3 days 65% of the time), "up" (under half as much expired as sold: rose 58%), nil (neither, or a
-- feed from before)
function F.Pressure(itemID, house)
    local h = F.House(house)
    local v = h and h.pressRaw and h.pressRaw[itemID]
    if v == "d" then return "down" elseif v == "u" then return "up" end
    return nil
end

-- (Update 131) the robot's read of an item (tools/feed/build.mjs readHouse; the price study of Dec 11): { usual, swing,
-- vwap, thru, salesx, p24, l24, p6, fell } - usual and vwap in copper, the rest as fractions (1 = its usual); a field
-- the robot couldn't fill is nil. nil for an item it doesn't read (sells under 10 a day) or a feed from before.
-- (Update 187) low: how many are up at the lowest price
local READ_KEYS = { "usual", "swing", "vwap", "thru", "salesx", "p24", "l24", "p6", "fell", "low" }
local function ReadPart(part, out)
    local i = 0
    for v in (part .. ","):gmatch("([^,]*),") do
        i = i + 1
        local k = READ_KEYS[i]
        if not k then break end
        local n = v ~= "" and tonumber(v, 36) or nil
        if n and i > 1 and k ~= "vwap" and k ~= "low" then n = n / 1000 end
        out[k] = n
    end
    return out
end

---------------------------------------------------------------------------
-- (Update 145, Jay's pick F2: calls from the newest read without a /reload) The robot's read of an hour later, passed
-- Wolf to Wolf (Sources\Net.lua, "R"): the items in a dip then, with their numbers, and every group's state. While
-- it's newer than this file's, it's the read: an item in it takes its numbers; an item this file has in a dip that the
-- newer read doesn't is a dip no more (its trading price back at its usual); the groups are the newer read's.
---------------------------------------------------------------------------
local DIP_LINE = 0.85
local overlay = nil -- { t, sig, items = { id = "part" }, groups = { g = "part" }, payload, from, at }
function F.Overlay()
    local o = overlay
    if not o then return nil end
    local h = F.House()
    if not h or (h.t or 0) >= o.t then return nil end
    return o
end
function F.SetOverlay(o) overlay = o end
-- the read the calls are from: its time
function F.ReadT()
    local o = F.Overlay()
    if o then return o.t end
    local h = F.House()
    return h and h.t or 0
end

local function BaseRead(itemID, house)
    local h = F.House(house)
    local at = h and h.rdRaw and h.rdRaw[itemID]
    if not at then return nil end
    local part = Piece(h.text.rd, at)
    if not part then return nil end
    local out = ReadPart(part, {})
    if not out.usual or out.usual <= 0 then return nil end
    return out
end
F.BaseRead = BaseRead

-- (Update 159, Jay: "when an item settles at a new price, it's important to know how many sell at that price and
-- what the volatility is") the robot's new normal for an item (tools/feed/normal.mjs): nil when its price hasn't
-- moved. { state = "settled" | "moving", since (unix time, the UTC day it began), old, now (prices), before, after
-- (sales a day, the robot's count), word = "consistent" | "variable" | "volatile" | nil (settled only) }
local NN_STATE = { s = "settled", m = "moving" }
local NN_WORD = { c = "consistent", v = "variable", x = "volatile" }
function F.NewNormal(itemID, house)
    local h = F.House(house)
    local at = h and h.nnRaw and h.nnRaw[itemID]
    if not at then return nil end
    local part = Piece(h.text.nn, at)
    local st, since, old, now, before, after, word = (part or ""):match("^(%a),(%w*),(%w*),(%w*),(%w*),(%w*),(%a*)$")
    if not (NN_STATE[st] and Dec(since) and Dec(old) and Dec(now)) then return nil end
    return { state = NN_STATE[st], since = Dec(since) * 86400, old = Dec(old), now = Dec(now), before = Dec(before),
        after = Dec(after), word = NN_WORD[word] }
end

-- ... in words, for the lines that are already there (no new box: Jay, "enhance what is already on the add-on"):
--   head  the Market box's first line ("New normal since Dec 10", "Fell 67% since Dec 18": the item's header line
--         says what it was - the box's first line shares the top with a button), usual (after the card's Usual: "since Dec 10" / "still moving"), tip (the tooltip's line),
--   sells (after "sells N a day": "(was 300) · consistent"), word (the card's Sells a day: "consistent")
-- perDay: the sales a day the line shows - "was" is the robot's before against after, on the same count
local SALES_MOVED = 0.15
local WORD_COLOR = { consistent = "up", variable = "accent", volatile = "orange" }
function F.NewNormalWords(itemID, perDay)
    local n = F.NewNormal(itemID)
    if not n then return nil end
    local day = date("!%b %d", n.since):gsub(" 0", " ")
    local old = FT.Money(math.floor(n.old), "short")
    local w = {}
    if n.state == "settled" then
        w.head = FT.C("accent", string.format(L["New normal since %s"], day))
        w.usual = string.format(L["since %s"], day)
        w.tip = string.format(L["new normal since %s, was %s"], day, old)
    else
        local fell = n.now < n.old
        local pct = math.floor(math.abs(n.now / n.old - 1) * 100 + 0.5)
        w.head = FT.C("orange", string.format(fell and L["Fell %d%% since %s"] or L["Rose %d%% since %s"], pct, day))
        w.usual = L["still moving"]
        w.tip = string.format(fell and L["fell %d%% since %s, still finding its price"] or L["rose %d%% since %s, still finding its price"], pct, day)
    end
    local bits = {}
    if perDay and perDay > 0 and n.before and n.after and n.after > 0 and n.before > 0
        and math.abs(n.after / n.before - 1) >= SALES_MOVED then
        bits[#bits + 1] = FT.C("dim", string.format(L["(was %s)"], FT.Num(math.floor(perDay * n.before / n.after + 0.5))))
    end
    if n.word then
        w.word = FT.C(WORD_COLOR[n.word], L[n.word])
        bits[#bits + 1] = w.word
    end
    -- (after "sells N a day": "(was 279)" follows with a space, a word alone after a dot)
    w.sells = #bits > 0 and ((w.word and #bits == 1) and FT.C("dim", " ·  ") or "") .. table.concat(bits, FT.C("dim", "  ·  ")) or nil
    return w, n
end

-- (Update 160, Jay: "dig around... you might be surprised") new on the auction house: first listed in the last 7
-- days on a house the robot has watched for three weeks (tools/feed/normal.mjs) - Forever hides 40% of its items until
-- someone finds one, so a new listing is often a new drop. { since (unix time, its first day), sold, avg } or nil
-- (Update 170) Wolf's record on this house: each call type replayed on the last 28 days and graded 3 days on (the
-- robot, tools/feed/calls.mjs): kind ("dip", "trap", "high", "cheap") -> { n, right, even, wrong }; nil: an older feed
function F.Record(kind, house)
    local h = F.House(house)
    local text = h and h.rec
    if type(text) ~= "string" or not kind then return nil end
    local n, r, e, w = text:match(kind .. "=(%w+),(%w+),(%w+),(%w+);")
    if not n then return nil end
    return { n = Dec(n) or 0, right = Dec(r) or 0, even = Dec(e) or 0, wrong = Dec(w) or 0 }
end

-- (Update 187) the call engine's read (the robot, tools/feed/engine.py): what an item's price will likely do in a day from
-- this file's own price, a natural log (0.1: about +10%), and that price. nil: not read (it sells under 30 a day, a
-- vendor sells it), or an older feed. The house's line of it (about 480 items) is read once, when first asked
function F.Forecast(itemID, house)
    local h = F.House(house)
    if not (h and type(h.fc) == "string" and h.fc ~= "") then return nil end
    if not h.fcOf then
        -- (what could be a buy has two more: ",the most to pay for it,what a vendor pays")
        local t, top, vendor = {}, {}, {}
        for id, sign, v, rest in h.fc:gmatch("(%w+)=(%-?)(%w+)([,%w]*);") do
            local n = Dec(v)
            id = Dec(id)
            if id and n then
                t[id] = (sign == "-" and -n or n) / 100
                if rest ~= "" then
                    local m, p = rest:match("^,(%w+),(%w+)$")
                    top[id], vendor[id] = m and Dec(m), p and Dec(p)
                end
            end
        end
        h.fcOf, h.fcTop, h.fcVendor = t, top, vendor
    end
    local f = h.fcOf[itemID]
    if not f then return nil end
    local e = h.items[itemID]
    return f, e and e.p or nil, h.fcTop[itemID], h.fcVendor[itemID]
end
-- when it was made (nil: none here)
function F.ForecastT(house)
    local h = F.House(house)
    return h and type(h.fc) == "string" and h.fc ~= "" and h.t or nil
end
-- its own calls, graded in gold: { buy = { n, made, into, back }, craft (both this house's), strong, plain (every house of
-- the region) }; nil: an older feed
function F.EngineRecord(house)
    local h = F.House(house)
    if not (h and type(h.er) == "string") then return nil end
    if h.erText ~= h.er then
        local v = {}
        for x in h.er:gmatch("%-?%d+") do v[#v + 1] = tonumber(x) end
        local out = nil
        if #v >= 16 then
            out = {}
            for i, k in ipairs({ "buy", "craft", "strong", "plain" }) do
                local at = (i - 1) * 4
                out[k] = { n = v[at + 1], made = v[at + 2], into = v[at + 3], back = v[at + 4] }
            end
        end
        h.erText, h.erOf = h.er, out
    end
    return h.erOf
end

-- (Update 187) the buys' record by kind of item (the robot's tools/feed/buys.mjs: each buy graded at the listing that
-- was there when Wolf showed it, over every auction house of the region): type "d" (a dip) or "c" (a cheap listing),
-- the item's group (class x 100 + subclass) and what it usually sells for -> { n, right, even, wrong, typical (the
-- middle result after the cut, a share of the cost: 0.12 = +12%), kind (true: this group's own, false: every item in
-- its price band, or every buy of the type) }; nil: an older feed
local buyRec, buyRecOf = nil, nil
local BUY_KIND_N = 20
function F.BuyRecord(kind, group, usual, house)
    local h = F.House(house)
    local text = h and h.rec
    if type(text) ~= "string" then return nil end
    if buyRecOf ~= text then
        buyRec, buyRecOf = {}, text
        for k, n, r, e, w, t in (";" .. text):gmatch("%f[^;]b([cd]%w*)=(%w+),(%w+),(%w+),(%w+),(%w+)%f[;]") do
            n, r, e, w, t = Dec(n), Dec(r), Dec(e), Dec(w), Dec(t)
            if n and r and e and w and t and n > 0 and r + e + w == n then buyRec[k] = { n = n, right = r, even = e, wrong = w, typical = t / 1000 - 1 } end
        end
    end
    local band = (usual or 0) < 10000 and "a" or "b"
    local r = group and buyRec[kind .. group .. band]
    local own = r and r.n >= BUY_KIND_N
    if not own then r = buyRec[kind .. band] or buyRec[kind] end
    if not (r and r.n >= BUY_KIND_N) then return nil end
    return { n = r.n, right = r.right, even = r.even, wrong = r.wrong, typical = r.typical, kind = own or false }
end

-- (Update 170) when the item is usually cheapest on this house (the robot's, only where it beat "the price stays flat"
-- on the last week): { { slot = hour of the week (UTC, hours since 1970 mod 168), pct = 0.07 }, ... } or nil
function F.CheapHours(itemID, house)
    local h = F.House(house)
    local at = h and h.btRaw and h.btRaw[itemID]
    if not at then return nil end
    local out = {}
    for slot, pct in (Piece(h.text.bt, at) or ""):gmatch("(%w+)%.(%w+)") do
        local sl, pc = Dec(slot), Dec(pct)
        if sl and pc then out[#out + 1] = { slot = sl, pct = pc / 100 } end
    end
    return #out > 0 and out or nil
end

function F.Fresh(itemID, house)
    local h = F.House(house)
    local at = h and h.frRaw and h.frRaw[itemID]
    if not at then return nil end
    local since, sold, avg = (Piece(h.text.fr, at) or ""):match("^(%w+),(%w+),(%w+)$")
    if not (Dec(since) and Dec(sold) and Dec(avg)) then return nil end
    return { since = Dec(since) * 86400, sold = Dec(sold), avg = Dec(avg) }
end
-- every one, the most gold sold first: { { id, since, sold, avg } }
function F.FreshList(house)
    local h = F.House(house)
    local out = {}
    for id in pairs(h and h.frRaw or {}) do
        local x = F.Fresh(id, house)
        if x then x.id = id; out[#out + 1] = x end
    end
    table.sort(out, function(a, b) return a.sold * a.avg > b.sold * b.avg end)
    return out
end
-- in words: "new on the auction house since Dec 17", and who drops it (its best drop in Wolf's sources, with
-- "1 kill recorded" for a Forever mob seen a few times) - nil when it isn't new
function F.FreshWords(itemID)
    local x = F.Fresh(itemID)
    if not x then return nil end
    local day = date("!%b %d", x.since):gsub(" 0", " ")
    local text = string.format(L["New on the auction house since %s"], day)
    local g = FT.Where and FT.Where.Get and FT.Where.Get(itemID)
    local best
    for _, d in ipairs(g and g.drops or {}) do
        if d.who and d.who.name and (not best or (d.chance or 0) > (best.chance or 0)) then best = d end
    end
    if best then text = text .. ": " .. F.DropPhrase(best) end
    return text, best, x
end
-- "Ghostfang Alpha drops it (1 kill recorded)"; a record at no rate (one seen among many kills): "Mage Hunter dropped one"
function F.DropPhrase(d)
    local kills = FT.SRC_FEW and d.who.id and FT.SRC_FEW[d.who.id]
    if (d.chance or 0) <= 0 then return string.format(L["%s dropped one"], d.who.name) end
    return string.format(L["%s drops it"], d.who.name)
        .. (kills and (" " .. (kills == 1 and L["(1 kill recorded)"] or string.format(L["(%d kills recorded)"], kills))) or "")
end

function F.Read(itemID, house)
    local out = BaseRead(itemID, house)
    local o = (house == nil or house == FT.house) and F.Overlay()
    if o and out then
        local part = o.items[itemID]
        if part then
            ReadPart(part, out)
        elseif out.vwap and out.vwap <= out.usual * DIP_LINE then
            out.vwap = math.floor(out.usual + 0.5)
        end
    end
    return out
end

-- what this file's read says, as Wolfs pass it on: the items in a dip (their first five numbers, as the file has
-- them) and the groups (FT.Engine's read of this file), in id order, and its fingerprint. Built once a file, in the
-- background; cb(payload, sig) when done.
local function Fingerprint(text)
    local hsh, n = 0, #text
    for i = 1, n, 64 do
        local bytes = { text:byte(i, math.min(n, i + 63)) }
        for j = 1, #bytes do hsh = (hsh * 31 + bytes[j]) % 2147483629 end
    end
    return FT.Hist.Enc(hsh) .. FT.Hist.Enc(n)
end
F.Fingerprint = Fingerprint
local built = nil -- { t, payload, sig }
function F.ReadPayload(cb)
    local h = F.House()
    if not (h and h.rdRaw and h.text and h.text.rd) then return nil end
    if built and built.t == h.t then if cb then cb(built.payload, built.sig) end return built.payload, built.sig end
    local ids = {}
    for id in pairs(h.rdRaw) do ids[#ids + 1] = id end
    table.sort(ids)
    local parts = {}
    FT.Job("read:pack", #ids, function(k)
        local id = ids[k]
        local part = Piece(h.text.rd, h.rdRaw[id])
        local r = part and ReadPart(part, {})
        if r and r.usual and r.usual > 0 and r.vwap and r.vwap <= r.usual * DIP_LINE then
            local five = part:match("^([^,]*,[^,]*,[^,]*,[^,]*,[^,]*)") or part
            parts[#parts + 1] = FT.Hist.Enc(id) .. "=" .. five
        end
    end, function()
        local gs = {}
        local E = FT.Engine
        local list = E and E.RobotGroups and E.RobotGroups() or {}
        local keys = {}
        -- (Update 162) group numbers only (a word among them couldn't be sorted - Jay's error)
        for g in pairs(list) do if type(g) == "number" then keys[#keys + 1] = g end end
        table.sort(keys)
        local function N(v) return v and FT.Hist.Enc(math.floor(v * 1000 + 0.5)) or "" end
        for _, g in ipairs(keys) do
            local x = list[g]
            gs[#gs + 1] = FT.Hist.Enc(g) .. "=" .. (x.state or "quiet"):sub(1, 1) .. "," .. N(x.p24) .. "," .. N(x.l24) .. ","
                .. N(x.day) .. "," .. N(x.p6) .. "," .. N(x.fell) .. "," .. (x.sample and FT.Hist.Enc(x.sample) or "")
        end
        local payload = table.concat(parts, ";") .. "|" .. table.concat(gs, ";")
        built = { t = h.t, payload = payload, sig = Fingerprint(payload) }
        if cb then cb(built.payload, built.sig) end
    end)
end

-- a payload back to a read: nil when it isn't one
function F.ReadFromPayload(payload)
    if type(payload) ~= "string" then return nil end
    local a, b = payload:match("^(.*)|(.*)$")
    if not a then return nil end
    local items, groups, n = {}, {}, 0
    for k, v in a:gmatch("([%w]+)=([^;]*)") do
        local id = FT.Hist.Dec(k)
        if id and id > 0 then items[id] = v; n = n + 1 end
    end
    for k, v in b:gmatch("([%w]+)=([^;]*)") do
        local g = FT.Hist.Dec(k)
        if g then groups[g] = v end
    end
    return items, groups, n
end
-- every item the robot read, for walking a group (id -> true while iterating: pairs over the house's index)
function F.ReadIDs(house)
    local h = F.House(house)
    return h and h.rdRaw or {}
end

-- (Update 109, "does it sell at that price?") the week's sales by price band (5% wide: a band's price is 1.05 ^ band),
-- from the robot: { { price, n }, ... } cheapest first, and the week's total; nil when the feed has none (an item
-- with under 3 sales in the week, or a feed from before)
local BAND = math.log(1.05)
function F.SoldBands(itemID, house)
    local h = F.House(house)
    local v = h and h.atRaw and Piece(h.text and h.text.at, h.atRaw[itemID])
    if not v or v == "" then return nil end
    local out, total = {}, 0
    for b, q in v:gmatch("([%w]+):([%w]+)") do
        local band, n = tonumber(b, 36), tonumber(q, 36)
        if band and n then
            out[#out + 1] = { price = math.floor(math.exp(band * BAND) + 0.5), band = band, n = n }
            total = total + n
        end
    end
    if total == 0 then return nil end
    return out, total
end

-- how many of the week's sales went at this price or more: n, of total (nil: not known). Same band counts: a sale
-- 2% under your price is your price, as far as a buyer is concerned
function F.SoldAtOrAbove(itemID, price, house)
    local bands, total = F.SoldBands(itemID, house)
    if not bands or not price or price <= 0 then return nil end
    local mine = math.floor(math.log(price) / BAND + 0.5)
    local n = 0
    for _, x in ipairs(bands) do if x.band >= mine then n = n + x.n end end
    return n, total
end

-- An item's sales day by day, as a day's worth each (the robot's watched hours scaled to 24): { [utcDay] = n }
-- for the last two weeks, days watched too little left out; nil when the feed has none (older feeds, no sales)
function F.SoldDays(itemID, house)
    local h = F.House(house)
    local rest = h and h.soldRaw and Piece(h.text.sold, h.soldRaw[itemID])
    if not (rest and h.soldFirst) then return nil end
    local out, k = {}, 0
    for v in (rest .. ","):gmatch("([^,]*),") do
        local x = Dec(v)
        if x then out[h.soldFirst + k] = x / 10 end
        k = k + 1
    end
    return out
end

-- (Update 150) Wolf's Den's piece of this region and realm type (WolfDen_US_PvP...), loaded when the feed has no house
-- of it yet: the Den loads it itself when the realm tells its type; otherwise here, once Wolf knows (Settings, another
-- Wolf). Its houses go into the feed; those this character can't use are let go as ever (Prune)
-- (Update 183, Jay: his friend's Den never loaded: no price, no sales, Black Lotus at a vendor's 10s) it was tried
-- once, and a folder that didn't load that time was out until the next login. Now: one that's turned off in the
-- game's AddOns list is turned back on (it's Wolf's own, and loads only for its realm type), and one that didn't load
-- is tried again (F.Heal below); F.pieceWhy says what stood in the way
local pruned = {}
local tried = {} -- key -> when it was last tried
local RETRY_GAP = 4
function F.PieceName()
    local r, rs = Region(), F.Ruleset()
    return r and rs and type(r.pieces) == "table" and r.pieces[rs] or nil
end
local function Info(name)
    local fn = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
    if not fn then return nil end
    local ok, known, _, _, loadable, reason = pcall(fn, name)
    if not ok then return nil end
    return known, loadable, reason
end
-- (Update 187, a player's tip: "WolfDen_US_PvP: disabled") Forever knows a character by its GUID: EnableAddOn with a
-- name did nothing and said nothing, so 183's fix never turned anything on. By the GUID now, and when the game still
-- calls it off, for the whole account. true: it's on
local function TurnOn(name)
    local fn = (C_AddOns and C_AddOns.EnableAddOn) or EnableAddOn
    if not fn then return false end
    local state = C_AddOns and C_AddOns.GetAddOnEnableState
    local me = UnitGUID and UnitGUID("player")
    if FT.Secret(me) or type(me) ~= "string" then me = nil end
    local function On()
        if not state then return nil end
        local ok, n = pcall(state, name, me)
        return ok and type(n) == "number" and n > 0 or false
    end
    if me then pcall(fn, name, me) end
    if not me or On() == false then pcall(fn, name) end
    return On() ~= false
end
-- (Update 189, a player's tip: "prices aren't loading: no price file") CurseForge's Wolf has no prices of its own: with
-- Wolf's Den itself off or not there it had none, said nothing in chat, and told who looked to get the companion.
-- What's wrong with the Den: "missing" (not installed), "off" (in the AddOns list), "old" (the game calls it out of date),
-- "reload" (Wolf turned it on again, not loaded yet), "wait" (on, not loaded yet), "broken" (loaded, no prices in it); nil: nothing is
local denWoke = false
function F.DenState()
    if F.Loaded() or not FT.PUBLIC then return nil end
    local is = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if type(WolfDen) == "table" or is and is("WolfDen") then return "broken" end
    if denWoke then return "reload" end
    local known, _, reason = Info("WolfDen")
    if not known or reason == "MISSING" then return "missing" end
    if reason == "INTERFACE_VERSION" then return "old" end
    if reason == "DISABLED" then return "off" end
    return "wait" -- (on, and not loaded: the player turned it on since the login)
end
function F.DenSay()
    local s = F.DenState()
    if s == "missing" then return L["Wolf's Den isn't installed, so there are no prices. Get it from CurseForge, then restart the game."] end
    if s == "off" then return L["Wolf's Den is turned off, so there are no prices. Tick it in the game's AddOns list, then /reload."] end
    if s == "old" then return L["The game calls Wolf's Den out of date and didn't load it, so there are no prices. Update it in CurseForge, or tick \"Load out of date AddOns\" in the AddOns list."] end
    if s == "reload" then return L["Wolf's Den was turned off, so there are no prices. Wolf turned it back on: type /reload once to load them."] end
    if s == "wait" then return L["Wolf's Den is on but not loaded yet, so there are no prices: type /reload once."] end
    return L["Wolf's Den has no prices in it: install it again from CurseForge, then restart the game."]
end
-- off: turned back on, once for each character (who turns it off again means it, and is told where it is)
function F.WakeDen()
    if F.DenState() ~= "off" or not FT.db or (FT.S and FT.S.useFeed == false) then return false end
    local me = UnitGUID and UnitGUID("player")
    if FT.Secret(me) or type(me) ~= "string" then me = "?" end
    if type(FT.db.denWoke) ~= "table" then FT.db.denWoke = {} end
    if FT.db.denWoke[me] or not TurnOn("WolfDen") then return false end
    FT.db.denWoke[me], denWoke = time(), true
    FT.Debug("feed: Wolf's Den was off, turned back on")
    return true
end
FT.On("FT_READY", function() C_Timer.After(3, F.WakeDen) end)
local function LoadPiece(r, hid)
    if not (r and hid) or (r.houses and r.houses[hid]) then return false end
    local rs = F.Ruleset()
    local rid = regionID
    local key = rs and rid and (rid .. ":" .. rs)
    if not key then return false end
    local now = GetTime and GetTime() or 0
    if tried[key] and now - tried[key] < RETRY_GAP then return false end
    tried[key] = now
    local den = WolfDen
    if not (type(den) == "table" and type(den.LoadPiece) == "function") then F.pieceWhy = "noden" return false end
    local name = type(r.pieces) == "table" and r.pieces[rs]
    if not name then F.pieceWhy = "nopiece" return false end
    -- (the Den keeps a failed try: forgotten, so it's really tried)
    if type(den.loaded) == "table" and den.loaded[name] == false then den.loaded[name] = nil end
    local ok, got = pcall(den.LoadPiece, FT.FEED, rid, rs)
    if not (ok and got) then
        local _, _, reason = Info(name)
        local wasOff = reason == "DISABLED" or den.woke == name
        if reason ~= "MISSING" and TurnOn(name) then
            if type(den.loaded) == "table" then den.loaded[name] = nil end
            ok, got = pcall(den.LoadPiece, FT.FEED, rid, rs)
            _, _, reason = Info(name)
        end
        if not (ok and got) then
            -- (it's on again, and the game only loads it after a reload)
            F.pieceWhy = reason == "MISSING" and "missing" or wasOff and reason ~= "DISABLED" and "reload"
                or tostring(reason or "failed"):lower()
            FT.Debug("feed: Wolf's Den piece didn't load:", name, F.pieceWhy)
            return false
        end
    end
    F.pieceWhy = nil
    for id in pairs(r.houses or {}) do pruned[id] = nil; parsed[id] = nil; reading[id] = nil end
    FT.Debug("feed: Wolf's Den piece loaded for", rid, rs)
    return r.houses and r.houses[hid] ~= nil
end
F.LoadPiece = LoadPiece

-- the feed's data of one of our auction houses (default: the one you look at)
function F.House(house)
    if not F.On() then return nil end
    local r = Region()
    local hid = F.HouseID(house or FT.house)
    if not (r and hid) then return nil end
    local p = parsed[hid]
    -- (the piece's houses are new prices: everything that read the feed reads it again; then this house is read)
    if p == nil and not (r.houses and r.houses[hid]) and LoadPiece(r, hid) then FT.Fire("FT_SOURCES_CHANGED") end
    if p == nil then
        local h = r.houses and r.houses[hid]
        local st = reading[hid]
        if st and st.h ~= h then st = nil end
        reading[hid] = nil
        p = (type(h) == "table" and type(h.data) == "string") and Parse(h, st, hid) or false
        parsed[hid] = p
    end
    return p or nil
end

-- the houses you'll look at, read in the background (a few ms a frame) before anything asks
-- (v0.68) the feed carries more than one ruleset's and faction's houses (PvP Alliance, Normal Horde...): the ones
-- this character can't use are let go once its own are known, so they cost no memory
local function Prune(r)
    if next(pruned) or not (r and r.houses) then return end
    local mine, neutral = F.HouseID("faction"), F.HouseID("neutral")
    if not mine then return end
    for hid in pairs(r.houses) do
        if hid ~= mine and hid ~= neutral then pruned[hid] = true; r.houses[hid] = nil end
    end
end
function F.Pruned(hid) return hid ~= nil and pruned[hid] == true end

function F.Warm()
    if not F.On() then return end
    local r = Region()
    if not r then return end
    LoadPiece(r, F.HouseID("faction"))
    Prune(r)
    for _, side in ipairs({ FT.house, "neutral" }) do
        local hid = F.HouseID(side)
        local h = hid and r.houses and r.houses[hid]
        if hid and parsed[hid] == nil and not reading[hid] and type(h) == "table" and type(h.data) == "string" then
            local st = NewRead(h)
            reading[hid] = st
            local ticker
            local spent, frames, worst, began = 0, 0, 0, GetTime()
            ticker = FT.Ticker(0, function()
                -- asked for meanwhile (F.House finished it), or the sources changed: nothing left to do
                if reading[hid] ~= st then ticker:Cancel() return end
                local t0 = FT.Clock()
                local done = ReadOn(st, t0 + 3)
                if done then
                    ticker:Cancel()
                    reading[hid] = nil
                    if parsed[hid] == nil then parsed[hid] = Finish(st, hid) end
                end
                local d = FT.Clock() - t0
                spent, frames, worst = spent + d, frames + 1, math.max(worst, d)
                if done then FT.PerfNote("feed:warm", st.n, spent, frames, worst, GetTime() - began) end
            end)
        end
    end
end

-- when the feed's prices of a house were taken (nil: no feed for it)
function F.Time(house)
    local h = F.House(house)
    return h and h.t or nil
end

-- the feed's daily lows of an item from `fromDay` on (our days, FT.Day): day -> { low }
-- (Update 88.1) the same item's days asked for again and again at login: one copy while anything holds it
-- (95.14) kept by house, then item (then the start day): the text keys made two strings at every ask
local feedMemo = setmetatable({}, { __mode = "k" })
local WEAK_V = { __mode = "v" }
function F.Daily(itemID, fromDay, house)
    local h = F.House(house)
    local e = h and h.items[itemID]
    if not e then return nil end
    -- (89) the item's whole run of days, read once while anything holds it; a later start: only those days (a small
    -- table of the same rows, no text read again)
    local memo = feedMemo[h]
    if not memo then memo = { all = setmetatable({}, WEAK_V), from = {} }; feedMemo[h] = memo end
    local all = memo.all[itemID]
    if not all then
        all = F.DailyBuild(e, h, nil)
        if not all then return nil end
        memo.all[itemID] = all
    end
    if not fromDay then return all end
    local byDay = memo.from[fromDay]
    if not byDay then
        -- (Update 120, the memory) a few start days kept at once: each kept map holds a slot for every item it ever
        -- held (thousands), long after the items themselves are let go
        memo.fromN = (memo.fromN or 0) + 1
        if memo.fromN > 4 then memo.from, memo.fromN = {}, 1 end
        byDay = setmetatable({}, WEAK_V)
        memo.from[fromDay] = byDay
    end
    local m = byDay[itemID]
    if m then return m end
    local out, any = {}, false
    for d, row in pairs(all) do if d >= fromDay then out[d] = row; any = true end end
    if not any then return nil end
    byDay[itemID] = out
    return out
end
-- (Update 97, Jay: "the game stutters at login") the feed's lows from `fromDay` on into the caller's map (day -> low),
-- the days it already has kept: for the market's build, which reads every item once - no table made, no text joined
function F.LowsInto(itemID, fromDay, map, house)
    local h = F.House(house)
    local e = h and h.items[itemID]
    local s = e and e.lowsRaw
    if not (s and s ~= "") then return false end
    local pos, k, any = 1, 0, false
    local day0 = FT.Day0()
    while true do
        k = k + 1
        local c = s:find(",", pos, true)
        local d = math.floor(((h.firstDay + k - 1) * 86400 + 43200 - day0) / 86400)
        if d >= fromDay and not map[d] then
            local low = DecAt(s, pos, (c or #s + 1) - 1)
            if low then map[d], any = low, true end
        end
        if not c then break end
        pos = c + 1
    end
    return any
end
-- (Update 119, the lag) no joined copy of the text, no day worked out through FT.Day, and one { low = x } row per price
-- shared by every item and day that has it (rows are only read): ~9 KB of garbage an item before, at every read
local lowRow = setmetatable({}, WEAK_V)
function F.DailyBuild(e, h, fromDay)
    local s = e.lowsRaw
    if not (s and s ~= "") then return nil end
    local out, any, k, pos = {}, false, 0, 1
    local day0 = FT.Day0()
    while true do
        k = k + 1
        local c = s:find(",", pos, true)
        local low = DecAt(s, pos, (c or #s + 1) - 1)
        if low then
            -- the feed's days are UTC days: each counts for the day its middle falls on here
            local d = math.floor(((h.firstDay + k - 1) * 86400 + 43200 - day0) / 86400)
            if not fromDay or d >= fromDay then
                local row = lowRow[low]
                if not row then row = { low = low }; lowRow[low] = row end
                out[d] = row
                any = true
            end
        end
        if not c then break end
        pos = c + 1
    end
    return any and out or nil
end

-- the days the feed really saw the whole market (our days), for "how long it has been watched"
function F.Days(house)
    local h = F.House(house)
    if not h then return nil end
    local out = {}
    for _, d in ipairs(h.seen) do out[#out + 1] = FT.Day(d * 86400 + 43200) end
    return out
end

-- What sold over the feed's 7 days, in the shape FT.Sales.Rate gives (nil: watched under an hour)
-- (Update 119, the lag) one table per item while anything holds it: the brain asked ~20,000 times in its first pass,
-- a new table each time (callers only read it)
local rateMemo = setmetatable({}, { __mode = "k" })
function F.Rate(itemID, house)
    local h = F.House(house)
    local e = h and h.items[itemID]
    if not e or (e.hours or 0) < 1 then return nil end
    local memo = rateMemo[h]
    if not memo then memo = setmetatable({}, WEAK_V); rateMemo[h] = memo end
    local kept = memo[itemID]
    if kept then return kept end
    -- (Update 69) under a day watched: what sold, not stretched to a day. A house new to the feed has its first
    -- days started from a similar house's sales (h.est hours of them): marked, so the pages say "est."
    local r = {
        perDay = e.sold / (math.max(e.hours, 24) / 24), sold = e.sold, avgPrice = e.sold > 0 and e.value / e.sold or nil,
        hours = e.hours, relisted = 0, expired = e.expired, added = 0, feed = true,
        short = e.hours < 24, est = (h.est or 0) > 0 or nil,
    }
    memo[itemID] = r
    return r
end

-- (Update 69) an item with no sale this week but some this month (gear, patterns): what they sold for on
-- average, and how many. nil: none this month either (or an older feed)
function F.Month(itemID, house)
    local h = F.House(house)
    local rest = h and h.monthRaw and Piece(h.text.month, h.monthRaw[itemID])
    if not rest then return nil end
    local a, n = rest:match("^([^,]*),([^,]*)$")
    a, n = Dec(a), Dec(n)
    if not (a and n and n > 0) then return nil end
    return a, n
end

---------------------------------------------------------------------------
-- Into the history: the feed as a scan of the whole market
---------------------------------------------------------------------------
local taking = false

-- (Update 181) one item's price and how many were listed in this hourly file, and the file's time: nil when it doesn't
-- have the item. No tables made (the network's "changed since yours" reads it for every item it might send)
function F.PriceOf(itemID, house)
    local h = F.House(house)
    if h and h.hour then
        local p, q = HourPrice(h.hour, itemID)
        if not (p and p > 0) then return nil end
        return p, q, h.t
    end
    local at = h and h.raw and h.raw[itemID]
    if not at then return nil end
    local p, q = (Piece(h.text.data, at) or ""):match("^([^,]*),([^,]*),")
    p = Dec(p)
    if not (p and p > 0) then return nil end
    return p, Dec(q), h.t
end

---------------------------------------------------------------------------
-- (Update 183, Jay: "there should always be an auction house price ... how exactly is an addon designed around auction
-- house not pulling prices") what an item goes for when it isn't listed right now, or this realm's prices didn't load.
-- RULE R14: an item the auction house trades always has an auction price; a vendor's never stands in for it.
--   F.LastKnown  its newest daily low in the file (sold out this hour), else what it sold for this week, else this month
--   F.Typical    the region's price for it (the robot's middle of every realm), carried where it always loads
---------------------------------------------------------------------------
-- price, when, source ("soldout": its last listing's day; "soldfor": what it went for); nil: nothing in the file
function F.LastKnown(itemID, house)
    if not F.On() then return nil end
    local h = F.House(house)
    local e = h and h.items[itemID]
    if not e then return nil end
    local s = e.lowsRaw
    if s and s ~= "" and h.firstDay then
        local k, pos, low, at = 0, 1, nil, nil
        while true do
            k = k + 1
            local c = s:find(",", pos, true)
            local v = DecAt(s, pos, (c or #s + 1) - 1)
            if v and v > 0 then low, at = v, k end
            if not c then break end
            pos = c + 1
        end
        if low then return low, math.min(h.t or time(), (h.firstDay + at - 1) * 86400 + 86399), "soldout" end
    end
    if (e.sold or 0) > 0 and (e.value or 0) > 0 then return math.floor(e.value / e.sold + 0.5), h.t, "soldfor" end
    local m = F.Month(itemID, house)
    if m and m > 0 then return math.floor(m + 0.5), h.t, "soldfor" end
    return nil
end

-- the region's prices are read once, the first time an item needs one: id -> copper
local baseOf, baseText
function F.Typical(itemID)
    if not F.On() then return nil end
    local r = Region()
    local text = r and r.base
    if type(text) ~= "string" or text == "" then return nil end
    if baseText ~= text then
        for _, other in pairs(FT.FEED.regions) do if other ~= r then other.base = nil end end -- (another region's: never used)
        baseOf, baseText = {}, text
        for id, p in text:gmatch("(%d+)=(%w+);") do baseOf[tonumber(id)] = Dec(p) end
    end
    local p = baseOf[tonumber(itemID) or 0]
    if not (p and p > 0) then return nil end
    return p, tonumber(r.baseT) or tonumber(FT.FEED.built)
end

-- (Update 185) hour: a newer hour just read (F.HourTick) - its prices go into the history first, and only then does the
-- feed turn to it and everything hear of it, once: nothing works with half of each. done(said): the prices are in, said() tells everyone
local takingAt = 0
function F.Taking() return taking and GetTime() - takingAt < 120 end
local function Taken() taking = false end
function F.Take(hour, done, gone)
    if F.Taking() or not F.On() then return end
    if FT.Scanner and FT.Scanner.mode then return end -- a scan of our own is running: it wins anyway
    local h = F.House()
    if hour then h = { t = hour.t, count = hour.n, hour = hour } end
    if not (h and h.t and h.count > 0) then return end
    -- (Update 173) skipped only for a newer scan of the whole market: your own full scan, or a whole market another
    -- Wolf sent. A small transfer doesn't count (it left everything else on an older price); the items it brought keep
    -- theirs, since a price only replaces a newer one of the same item - never
    local meta = FT.R().meta
    local own = math.max(meta.lastFull or 0, meta.lastPeerWhole or 0)
    if own >= h.t then return end
    if FT.Hist.HasScan(h.t) then return end         -- taken before
    taking, takingAt = true, GetTime()
    local house = FT.houseKey
    -- (Update 185) another auction house looked at meanwhile: these prices aren't its - the rest is let go
    local function Mine()
        if FT.houseKey == house then return true end
        Taken()
        if gone then gone() end
        return false
    end
    local sum = FT.Scanner.NewSummary()
    local ids = {}
    local from, text = h.raw, h.text and h.text.data
    if h.hour then from, text = h.hour.raw, h.hour.data end
    for id in pairs(from) do ids[#ids + 1] = id end
    -- a little each frame (only the price and how many are listed are read)
    FT.Job("feed:read", #ids, function(k)
        if not Mine() then return false end
        local id = ids[k]
        local p, q = (Piece(text, from[id]) or ""):match("^([^,]*),([^,]*),")
        p, q = Dec(p), Dec(q)
        if p and p > 0 and q and q > 0 then
            sum.items[id] = { p = p, q = q }
            sum.count = sum.count + 1
        end
    end, function()
        FT.Scanner.SaveSummary(sum, h.t, "feed", function(items)
            FT.Debug("feed: taken", items, "items of", FT.Ago(h.t))
            local function Said() Taken(); FT.Fire("FT_SCAN_DONE", "feed") end
            if done then done(Said) else Said() end
        end, Mine)
    end)
    return true
end

FT.On("FT_READY", function() C_Timer.After(2, F.Take) end)
FT.On("FT_HOUSE_CHANGED", function() C_Timer.After(0.5, F.Take) end)
FT.On("FT_SOURCES_CHANGED", function() wipe(parsed); wipe(reading); region = nil end)
FT.On("FT_SETTINGS_CHANGED", function() wipe(parsed); wipe(reading); region = nil end)
-- (Update 183) prices that came in after the login (the Den's folder on a later try, the realm type just picked): taken
-- in like the login's, and the houses this character can't use let go
FT.On("FT_SOURCES_CHANGED", function() FT.Debounce("feedCameIn", 1, function() F.Warm(); F.Take() end) end)
FT.On("FT_READY", function() F.Warm() end)
-- (Update 183) this realm's prices didn't come in: tried again at 5, 15, 45 seconds, 2 minutes, then every 5 - as they
-- load, everything that read prices reads them again. true: they're in
local HEAL_AT = { 5, 10, 30, 75, 300 }
function F.Heal()
    if not F.On() or (FT.S and FT.S.useFeed == false) then return true end
    if F.House() then return true end
    -- (a realm type that couldn't be told yet: asked again - the game may know now)
    if not F.Ruleset() then Forget() end
    local hid = F.HouseID(FT.house)
    -- (a house worked out as "none" is kept so: forgotten, so this look is a real one)
    if hid and parsed[hid] == false and not pruned[hid] then parsed[hid] = nil end
    if F.House() then
        FT.Debug("feed: this realm's prices came in on a later try")
        F.Take()
        return true
    end
    return false
end
local function HealSoon(k)
    C_Timer.After(HEAL_AT[math.min(k, #HEAL_AT)], function()
        local ok, done = pcall(F.Heal)
        if not (ok and done) then HealSoon(k + 1) end
    end)
end
FT.On("FT_READY", function() HealSoon(1) end)
-- not on: said once a login in chat, with what to do (it was in the quiet log: nobody saw it). A realm type Wolf can't
-- tell is asked for there, a click each; it's kept, so it's asked once
local KINDS = { { "pvp", "PvP" }, { "normal", "Normal" }, { "roleplay", "RP" }, { "roleplay-pvp", "RP-PvP" } }
function F.OffLine()
    local why = F.WhyOff()
    if not why or (FT.S and FT.S.useFeed == false) then return nil end
    if not F.Loaded() then return FT.PUBLIC and FT.C("accent", why) or nil end
    if Region() and not F.Ruleset() then
        local picks = {}
        for _, k in ipairs(KINDS) do picks[#picks + 1] = FT.ChatLink and FT.ChatLink("realmtype", L[k[2]], L[k[2]], k[1]) or L[k[2]] end
        return L["Which kind of realm is this? Wolf needs it to load your auction house's prices:"] .. " " .. table.concat(picks, " ")
    end
    return FT.C("accent", L["Your auction house's prices aren't loading"]) .. ": " .. why
end
function F.PickRealm(rs)
    if not HOUSE_IDS[rs or ""] then return end
    FT.S.realmType = rs
    FT.Fire("FT_SETTINGS_CHANGED")
    if F.Heal() then FT.Tell(L["Got it: your auction house's prices are in."]) else FT.Tell(F.OffLine() or "") end
end
FT.On("FT_READY", function()
    if FT.ChatAction then FT.ChatAction("realmtype", F.PickRealm) end
    C_Timer.After(20, function()
        local line = F.OffLine()
        if line then FT.Tell(line) end
    end)
end)

---------------------------------------------------------------------------
-- What the login or /reload brought: new prices, or the same ones
---------------------------------------------------------------------------
-- The game reads the price file only at login or /reload, and the addon can't see the disk in between: it can't
-- know when newer prices have been downloaded (by the companion app or an addon update), so it doesn't guess. It says, once
-- after loading, whether these are newer than the ones it had last time - and remembers them (the saved data is
-- written at every reload: the companion app reads it to tell what the game has).
local OLD = 2 * 3600
local OLD_DAILY = 36 * 3600 -- (Wolf's Den) daily prices: old after a day and a half

-- the prices are over two hours old (Blizzard's own time; daily ones, a day and a half): shown in yellow
function F.Stale()
    local t = F.On() and F.Time()
    return t ~= nil and time() - t > (FT.FEED.daily and OLD_DAILY or OLD)
end

local function Report()
    if not F.On() or not FT.db then return end
    local h = F.House()
    if not h or not h.t then return end
    local key = tostring(F.HouseID(FT.house) or "?")
    local seen = FT.db.feedLoaded
    if type(seen) ~= "table" then seen = {}; FT.db.feedLoaded = seen end
    local last = tonumber(seen[key])
    seen[key] = h.t
    FT.db.feedBuilt = FT.FEED.built
    -- (Update 71) no line of its own: the login's portfolio line says the prices' age when they're old
    F.loadedNew = last and h.t > last or nil
end

FT.On("FT_READY", function() C_Timer.After(4, Report) end)

-- for the status bar and /wolf debug
function F.Describe()
    if not F.Loaded() then return L["no price feed in this version"] end
    local r = Region()
    if not r then return L["the price feed has no prices for your region"] end
    local hid = F.HouseID(FT.house)
    if not hid then return L["the price feed doesn't know your realm's auction house"] end
    local h = F.House()
    if not h then return L["the price feed has no prices for this auction house"] end
    return string.format(L["price feed: %s items, %s"], FT.Num(h.count), FT.Ago(h.t))
end

---------------------------------------------------------------------------
-- (Update 185, Jay: "we should make it so no one has to reload if they don't want to") The next hour, with no /reload.
-- The game reads the add-on's files at login and /reload only - but an add-on that loads on demand is read from the disk
-- when it's loaded, once a session (tried in the game, Dec 27, 2026). So the companion (1.7) keeps 24 small ones beside
-- Wolf, WolfHour_01..24, each hour's prices in all of them, and Wolf loads the next one not loaded yet when a newer hour
-- should be there: 24 hours of play without a /reload (which starts the count over).
--   when     an hour and 25 minutes after the prices it has (Blizzard's hour + the robot + the companion), or as soon as
--            another Wolf says it has newer ones; not newer after all: 5, 10, 15, 30, then 60 minutes later
--   not in   a fight, an instance, a scan of yours, the first 20 minutes at an open auction house
--   what     checked first (whole, this region's and realm type's, newer, about as many items as the file), read a little
--            each frame, into the history, then laid over the file's house (Lay, above) - then said, once
-- RULE R17: an hour comes in whole or not at all, and everything hears of it once, after it's in
---------------------------------------------------------------------------
do
    local SLOTS = 24
    local FIRST, WAITS, HINT_GAP = 3600 + 1500, { 300, 600, 900, 1800, 3600 }, 180
    local AH_WAIT = 1200
    -- (Update 187) SETTLE: the companion can start after the game does (a PC just started): looked for as usual this long
    -- after the login, whatever its note says. AFTER: out of a dungeon, a fight or the auction house, looked at this soon
    local SETTLE, AFTER = 1800, 4
    -- spent: the folders loaded (or not loadable) this session; nextAt: not before; misses: tries in a row with nothing
    -- newer; lastTry, dueSince: when (GetTime); reading: one on its way in; why: what stood in the way last (Wolf tips)
    local st = { spent = {}, misses = 0, lastTry = -HINT_GAP, loginAt = GetTime() }
    F.hourState = st
    F.hourLog = {}            -- the last few: what came of each
    local function Say(text)
        local l = F.hourLog
        l[#l + 1] = date("%H:%M") .. " " .. text
        if #l > 12 then table.remove(l, 1) end
        FT.Debug("hour:", text)
    end
    local function Now() return GetServerTime and GetServerTime() or time() end
    local function SlotName(i) return string.format("WolfHour_%02d", i) end
    local function LoadedAlready(name)
        local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
        local ok, a, b = pcall(fn or function() end, name)
        return ok and (a or b) and true or false
    end
    local function NextSlot()
        for i = 1, SLOTS do
            if not st.spent[i] then
                local name = SlotName(i)
                local known, _, reason = Info(name)
                if known and reason ~= "MISSING" and not LoadedAlready(name) then return i, name end
                st.spent[i] = true
            end
        end
        return nil
    end
    -- folders left this session (0: none there, or all used)
    function F.HourSlots()
        local n = 0
        for i = 1, SLOTS do
            if not st.spent[i] then
                local known, _, reason = Info(SlotName(i))
                if known and reason ~= "MISSING" and not LoadedAlready(SlotName(i)) then n = n + 1 end
            end
        end
        return n
    end
    -- the new prices come by themselves here: folders left, and the companion there to fill them
    -- the companion is there: its note says so, or (187) an hour of its came in since the login
    local function Filling()
        return st.alive == true or (FT.Companion ~= nil and FT.Companion.Running())
    end
    function F.HourAuto()
        return F.On() and NextSlot() ~= nil and Filling() and st.misses < 4
    end

    -- the house of it that's ours, checked: nil, why not
    local function Ours(w)
        if type(w) ~= "table" or w.v ~= 1 or w.done ~= true or type(w.houses) ~= "table" then return nil, "not a whole hour file" end
        local rid, hid = F.RegionID(), F.HouseID("faction")
        if not (rid and hid) then return nil, "realm type not known" end
        local x = w.houses[rid .. ":" .. hid]
        if type(x) ~= "table" then return nil, "not this auction house's" end
        if type(x.t) ~= "number" or type(x.data) ~= "string" or type(x.n) ~= "number" or #x.data ~= x.len then return nil, "cut short" end
        for _, k in ipairs({ "rd", "nn", "fr", "bt", "rec", "fc", "er" }) do if x[k] ~= nil and type(x[k]) ~= "string" then return nil, "broken " .. k end end
        if x.t > Now() + 3600 then return nil, "from the future" end
        local r = Region()
        local h = F.House("faction")
        if not (r and h) then return nil, "no price file to lay it over" end
        if x.t <= h.t then return nil, "same" end
        if x.n < 300 or x.n < (h.count or 0) * 0.3 then return nil, "too few items (" .. x.n .. ")" end
        return x, nil, hid
    end

    local function Wait(newHour)
        if newHour then st.misses, st.nextAt = 0, nil return end
        st.misses = st.misses + 1
        st.nextAt = Now() + WAITS[math.min(st.misses, #WAITS)]
    end

    -- in the history (or a newer scan of yours stands): the feed turns to it, and everything hears of it
    local function Turn(o, hid, built, said)
        local was = FT.Fresh and FT.Fresh.Before and FT.Fresh.Before() or nil
        hours[hid] = o
        if parsed[hid] then Lay(parsed[hid], hid) end
        if built and built > (tonumber(FT.FEED.built) or 0) then FT.FEED.built = built end
        if FT.db then
            if type(FT.db.feedLoaded) ~= "table" then FT.db.feedLoaded = {} end
            FT.db.feedLoaded[tostring(hid)] = o.t
            FT.db.feedBuilt = FT.FEED.built
        end
        F.hourAt = Now()
        if FT.Fresh and FT.Fresh.After then FT.Fresh.After(was, o.t) end
        Say("in: " .. o.n .. " items of " .. date("%H:%M", o.t))
        local function Tell()
            FT.Fire("FT_READ_CHANGED", o.t)
            if said then said() else FT.Fire("FT_PRICES_CHANGED", "read") end
        end
        if FT.Engine and FT.Engine.WarmGroups then FT.Engine.WarmGroups(Tell) else Tell() end
    end

    -- read a little each frame, then into the history
    local function Read(x, hid, built)
        local rd = NewRead({ data = x.data, rd = x.rd, nn = x.nn, fr = x.fr, bt = x.bt })
        st.reading = rd
        local ticker
        ticker = FT.Ticker(0, function()
            if not ReadOn(rd, FT.Clock() + 3) then return end
            ticker:Cancel()
            local o = { t = x.t, n = rd.n, data = x.data, raw = rd.raw, rec = x.rec, fc = x.fc, er = x.er }
            for _, k in ipairs({ "rd", "nn", "fr", "bt" }) do
                if x[k] then o[k], o[k .. "Raw"] = x[k], rd[k] end
            end
            if rd.n ~= x.n then st.reading = nil; Say("not taken: " .. rd.n .. " items read of " .. x.n) return Wait(false) end
            local tries = 0
            local function Go()
                -- (a scan or the login's own prices going in: a moment later; a newer hour is on the way in two minutes)
                if (F.Taking() or (FT.Scanner and FT.Scanner.mode)) and tries < 60 then
                    tries = tries + 1
                    return C_Timer.After(10, Go)
                end
                st.reading = nil
                Wait(true)
                local function In(said) Turn(o, hid, built, said) end
                local function Gone() Turn(o, hid, built) end -- (another house on screen: laid over this one all the same)
                -- the neutral house on screen, or a newer scan of yours or another Wolf's: nothing for the history
                if F.HouseID(FT.house) == hid and F.Take(o, In, Gone) then return end
                Gone()
            end
            Go()
        end)
    end

    -- load the next folder now: true when a newer hour was in it. (Its file runs here: it only sets WolfHour)
    function F.HourLoad()
        if st.reading or not F.On() then return false end
        st.lastTry = GetTime()
        for _ = 1, 3 do
            local i, name = NextSlot()
            if not i then st.why = "no folder left" return false end
            st.spent[i] = true
            _G.WolfHour = nil
            local fn = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
            local ok, got, reason = pcall(fn, name)
            if ok and not got and reason ~= "MISSING" and TurnOn(name) then ok, got, reason = pcall(fn, name) end
            local w = _G.WolfHour
            _G.WolfHour = nil
            if ok and got then
                local x, no, hid = Ours(w)
                if x then st.why = nil; st.alive = true; Read(x, hid, tonumber(w.built)) return true end
                st.why = no
                Say(name .. ": " .. tostring(no))
                Wait(false)
                return false
            end
            st.why = name .. " didn't load: " .. tostring(reason or got)
            Say(st.why)
        end
        Wait(false)
        return false
    end

    local function Held()
        if InCombatLockdown and InCombatLockdown() then return true end
        local inside, kind = FT.Instance()
        if inside and kind ~= "none" then return true end
        if st.reading or F.Taking() or (FT.Scanner and FT.Scanner.mode) then return true end
        -- (at the auction house you're buying and posting: the hour waits until you leave, 20 minutes at most)
        return FT.ahOpen == true and st.dueSince ~= nil and GetTime() - st.dueSince < AH_WAIT
    end
    function F.HourDue()
        local t = F.On() and F.Ruleset() and F.Time("faction")
        if not t then return false end
        return Now() >= (st.nextAt or t + FIRST)
    end
    function F.HourTick()
        if not F.HourDue() then st.dueSince = nil return end
        if not NextSlot() then return end
        -- (the companion wasn't running at the login: its folders may hold old hours - looked at now and then only)
        if not Filling() and GetTime() - st.loginAt > SETTLE and GetTime() - st.lastTry < 2 * 3600 and st.lastTry > 0 then return end
        st.dueSince = st.dueSince or GetTime()
        if Held() then return end
        F.HourLoad()
    end
    -- another Wolf has prices of t: newer than ours, so our companion has them too, or in a moment
    function F.HourHint(t)
        local mine = F.On() and F.Ruleset() and F.Time("faction")
        if not (mine and tonumber(t)) or t < mine + 1200 or t > Now() + 3600 or not F.HourAuto() then return false end
        if GetTime() - st.lastTry < HINT_GAP then return false end
        st.nextAt = math.min(st.nextAt or (mine + FIRST), Now() + 30)
        return true
    end
    F.hours = hours
    -- (Update 187) what held it is over (a dungeon, a fight, the auction house): the hour that waited comes in now, not at a later
    -- look. Out of a dungeon, a wait after a try with nothing new ends too: the folders have been filled since
    local wasIn
    local function Over(out)
        if not st.dueSince and not out then return end
        FT.Debounce("hourOver", AFTER, function()
            local t = F.On() and F.Ruleset() and F.Time("faction")
            if out and t and st.nextAt and st.nextAt > Now() and Now() >= t + FIRST and GetTime() - st.lastTry > 300 then st.nextAt = Now() end
            F.HourTick()
        end)
    end
    FT.On("PLAYER_REGEN_ENABLED", function() Over() end)
    FT.On("AUCTION_HOUSE_CLOSED", function() Over() end)
    FT.On("PLAYER_ENTERING_WORLD", function()
        local inside, kind = FT.Instance()
        inside = inside and kind ~= "none" or false
        local out = wasIn == true and not inside
        wasIn = inside
        if out then Over(true) end
    end)

    FT.On("FT_READY", function() FT.Ticker(20, function() F.HourTick() end) end)
end
