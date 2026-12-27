-- Wolf: the Wolf network (v0.42). Wolf users in your guild and group share, in small hidden addon messages, beside
-- the full-scan exchange (Share.lua):
--   L  live prices: after your own scan, the prices that changed (not the whole scan) - others take them at once,
--      no /reload
--   F  farm rates: what your farm log saw per mob (corpses, items) - pooled into Forever's real drops
--   S  sale prices: what sold of yours (the auction house mail) - "Wolf users sold N lately at ~X"
--   G  deal calls: a watchlist deal you found at the auction house - one chat line for the others
--   V  recipe merchants (v0.43): a vendor selling a recipe, where it stands - the craft window says it
--   O  nodes and chests (v0.50): which one gave what - with F, Wolf's own Forever loot table
-- The junk guard: a price far from what we know (3x or more either way) is held until a second user agrees (within
-- 10%, inside two hours); anything 50x off is dropped. Only guild and group: Forever refuses addon messages in chat
-- channels. Nothing is sent in a fight; at most a message a second, queued.
local ADDON, FT = ...
local L = FT.L

local N = {}
FT.Net = N

local PREFIX = "WOLFNET1"
local PROTO = "1"
local SEND_EVERY = 1.2
local MSG_MAX = 236          -- (and the version, a few more)
local MAX_LIVE = 400          -- prices in one round of live updates
local CHANGED = 0.03          -- a price counts as changed from 3% on
local DROP = 50               -- 50x: dropped
local AGREE = 0.10
local AGREE_WITHIN = 2 * 3600
local FARM_EVERY = 30 * 60
local QUEUE_MAX = 300         -- (Update 132) messages waiting to go, at most

local queue = {}
local bestOf = {} -- (v0.51) the pooled loot's index: "F" / "O" -> item -> { key, per, c } (Index below)
local pending = {} -- id -> { { p, from, t }, ... } prices waiting for a second user (Update 176: the last few Wolfs)

-- (Update 109) under the one switch, Share prices
local function On() return FT.S and FT.S.net ~= false and FT.S.sharePrices ~= false end
local function Enc(n) return FT.Hist.Enc(math.floor(n + 0.5)) end
local function Dec(s) return FT.Hist.Dec(s) end
-- times go over the wire as server time: clocks differ
local function Skew() return (GetServerTime and GetServerTime() or time()) - time() end
local function Wire(t) return t + Skew() end
local function Local(w) return w - Skew() end
local function Short(name) return name and (name:gsub("%-.*$", "")) or "?" end
local function IsMe(sender)
    local me = UnitName and UnitName("player")
    return me and Short(sender) == me
end
local function Fighting() return InCombatLockdown and InCombatLockdown() end
-- (Update 162, Jay's error: "tried to call the protected function" joining the channel) Forever has Blizzard's chat
-- lockdown: in a fight, a dungeon, a raid or a battleground, joining or leaving a channel is blocked. The channel
-- waits until you're out (the same as Wolf's messages); a hidden answer counts as locked.
local function ChatLocked()
    if Fighting() then return true end
    local info = C_ChatInfo and C_ChatInfo.InChatMessagingLockdown
    if info then
        local ok, locked = pcall(info)
        if not ok or (FT.Secret and FT.Secret(locked)) or locked then return true end
    end
    local inside, kind = false, nil
    if IsInInstance then inside, kind = IsInInstance() end
    if FT.Secret and (FT.Secret(inside) or FT.Secret(kind)) then return true end
    return inside and kind ~= "none" and kind ~= nil
end
N.ChatLocked = ChatLocked

---------------------------------------------------------------------------
-- (Update 132) The realm's Wolf channel: every Wolf on this server joins one unlisted channel with a password,
-- hidden from every chat window (its notices filtered out), so the network reaches every Wolf user on the server and
-- side, not only your guild and group (Jay checked in game that Forever carries addon messages in a custom channel).
-- A name that can't be joined moves us to the next; every 10 minutes one on a later name tries the first again, so
-- the network comes back together. Settings > Exchange "Share with every Wolf on the server" turns it off (guild and
-- group only, as before). Nothing is shown or said in chat, ever.
---------------------------------------------------------------------------
local CHAN_NAMES = { "WolfPackNetA", "WolfPackNetB", "WolfPackNetC" }
local CHAN_PASS = "howl131"
local chan = { index = 0, name = nil, id = nil, tries = 0, failed = nil }
N.chan = chan
local function RealmOn() return On() and FT.S.netRealm ~= false end
local function OurChannel(name)
    if type(name) ~= "string" or (FT.Secret and FT.Secret(name)) then return false end
    return name:find("WolfPackNet", 1, true) ~= nil
end
N.OurChannel = OurChannel
local function HideChannel(name)
    for i = 1, (NUM_CHAT_WINDOWS or 10) do
        local frame = _G["ChatFrame" .. i]
        if frame and ChatFrame_RemoveChannel then pcall(ChatFrame_RemoveChannel, frame, name) end
    end
end
local filtered
local function Filter(_, _, _, _, _, channelString, _, _, _, _, baseName)
    -- (Update 170) a secret name (in an instance's chat lockdown) isn't read: it can't be ours, we don't join there
    if FT.Secret and (FT.Secret(baseName) or FT.Secret(channelString)) then return false end
    return OurChannel(baseName) or OurChannel(channelString)
end
local function LiveID(name)
    if not (name and GetChannelName) then return nil end
    local ok, id = pcall(GetChannelName, name)
    return ok and type(id) == "number" and id > 0 and id or nil
end
function N.ChanID()
    if not RealmOn() then return nil end
    -- (Update 169) a new zone joins and leaves its General, Trade and LocalDefense around ours, and our channel's
    -- number can move: followed to its new number. Before, it was dropped, and every 10 minutes Wolf left and joined
    -- the channel again (two more channel changes, on top of the zone's - the game's "you're doing that too fast")
    if chan.name and chan.tries == 0 then chan.id = LiveID(chan.name) end
    return chan.id
end
-- RULE R7: the channel is one server and side
function N.JoinChannel()
    if not RealmOn() or chan.failed or chan.id then return end
    if ChatLocked() then chan.waiting = true return end
    if not filtered and ChatFrame_AddMessageEventFilter then
        filtered = true
        -- (Update 170) only the notices of joining and leaving it: our channel carries add-on messages, never chat, and a
        -- filter on every Trade and General line ran Wolf inside each one the game showed
        for _, ev in ipairs({ "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER" }) do pcall(ChatFrame_AddMessageEventFilter, ev, Filter) end
    end
    chan.index = chan.index + 1
    local name = CHAN_NAMES[chan.index]
    if not name then chan.failed = true return end
    chan.name, chan.tries = name, chan.tries + 1
    local join = JoinTemporaryChannel or JoinChannelByName
    if join then FT.NoteCall("join"); pcall(join, name, CHAN_PASS) end
    C_Timer.After(3 * chan.tries, function()
        if chan.name ~= name then return end
        chan.id = LiveID(name)
        if chan.id then
            chan.tries = 0
            HideChannel(name)
            FT.Fire("FT_NET_CHANNEL")
        elseif chan.tries < 3 then
            chan.index = chan.index - 1 -- (a slow login: the same name again)
            N.JoinChannel()
        else
            chan.tries = 0
            N.JoinChannel() -- (taken: the next name)
        end
    end)
end
function N.LeaveChannel()
    -- (Update 162) locked: the game forgets an unused channel on its own; Wolf just stops counting on it
    if chan.name and LeaveChannelByName and not ChatLocked() then FT.NoteCall("leave"); pcall(LeaveChannelByName, chan.name) end
    chan.index, chan.name, chan.id, chan.tries, chan.failed = 0, nil, nil, 0, nil
end
-- (Update 169) a loading screen or a new zone: the game changes its own channels then; Wolf's waits half a minute
local zonedAt = 0
local function Zoned() zonedAt = GetTime() end
FT.On("PLAYER_ENTERING_WORLD", Zoned)
FT.On("ZONE_CHANGED_NEW_AREA", Zoned)
local function JustZoned() return GetTime() - zonedAt < 30 end
N.JustZoned = JustZoned
FT.On("FT_READY", function()
    C_Timer.After(15, N.JoinChannel)
    -- on a later name, or out of it: back to the first now and then
    FT.Ticker(600, function()
        if not RealmOn() then if chan.name then N.LeaveChannel() end return end
        if ChatLocked() or JustZoned() then return end -- (Update 162) not in a fight or an instance; (169) nor just zoned
        -- (Update 169) one channel change at a time: leave, then join 10 seconds later
        if not N.ChanID() or chan.index > 1 then N.LeaveChannel(); C_Timer.After(10, N.JoinChannel) end
    end)
end)
-- (Update 162) a join that waited for a fight or an instance to end: now
local function Unlocked()
    if not chan.waiting then return end
    C_Timer.After(30, function() -- (Update 169: 5 seconds was while the game still changed a new zone's channels)
        if chan.waiting and not ChatLocked() then chan.waiting = nil; N.JoinChannel() end
    end)
end
FT.On("PLAYER_REGEN_ENABLED", Unlocked)
FT.On("PLAYER_ENTERING_WORLD", Unlocked)
FT.On("FT_SETTINGS_CHANGED", function()
    if RealmOn() and not chan.name then N.JoinChannel() elseif not RealmOn() and chan.name then N.LeaveChannel() end
end)

-- where a message goes: the realm's channel when we're in it (it reaches the guild and group too); else the guild,
-- then the group. Each entry: { chatType, target }
local function Channels()
    local out = {}
    local id = N.ChanID()
    if id then out[1] = { "CHANNEL", id } return out end
    if IsInGuild and IsInGuild() then out[#out + 1] = { "GUILD" } end
    if IsInRaid and IsInRaid() then out[#out + 1] = { "RAID" } elseif IsInGroup and IsInGroup() then out[#out + 1] = { "PARTY" } end
    return out
end
N.Channels = Channels
-- (dungeons, battlegrounds, raids: the channel waits, as in a fight)
local function Held()
    if InCombatLockdown and InCombatLockdown() then return true end
    local inInst, kind = false, nil
    inInst, kind = FT.Instance()
    return inInst and kind ~= "none" and kind ~= nil
end

-- v0.50: every message ends with the sender's Wolf version ("v0.50"): a newer one heard means one chat line
-- (FT.Ver.Heard). Older Wolfs read the fields they know and leave the rest.
local function VerTag()
    local a, b = tostring(FT.VERSION or ""):match("^v?(%d+)%.(%d+)")
    return a and ("v" .. a .. "." .. b) or nil
end
N.VerTag = VerTag

local function Push(...)
    if not On() then return end
    local parts = { ... }
    local tag = VerTag()
    if tag then parts[#parts + 1] = tag end
    local text = table.concat(parts, "\t")
    if #text > 250 then return end
    for _, ch in ipairs(Channels()) do queue[#queue + 1] = { ch[1], text, ch[2] } end
    -- (a busy realm: the oldest go first, the queue never grows past QUEUE_MAX)
    while #queue > QUEUE_MAX do table.remove(queue, 1) end
end

-- (Update 181, Jay: "how can we make the network as good as possible?") live prices - your search, the prices that
-- changed in your scan - reach the Wolf users heard from in the last hour by hidden whisper too, when there's no server
-- channel (Forever often refuses addon messages there): 5 at most, each a copy of the guild's message
local LIVE_WHISPER_MAX, LIVE_WHISPER_WITHIN = 5, 3600
local function Reach()
    if N.ChanID() or not (FT.Share and FT.Share.Recent) then return {} end
    return FT.Share.Recent(LIVE_WHISPER_MAX, LIVE_WHISPER_WITHIN)
end
N.Reach = Reach
local function PushLive(...)
    Push(...)
    if not On() then return end
    local parts = { ... }
    local tag = VerTag()
    if tag then parts[#parts + 1] = tag end
    local text = table.concat(parts, "\t")
    if #text > 250 then return end
    for _, name in ipairs(Reach()) do queue[#queue + 1] = { "WHISPER", text, name } end
    while #queue > QUEUE_MAX do table.remove(queue, 1) end
end

-- (Update 132, Midas's lesson) every send is checked: one the game refused or throttled goes back to the front of the
-- queue and the pump waits, 2 seconds, then 4, 8 and at most 16, until one goes through again - so a busy channel
-- never shows the game's "messages limited" error and nothing is lost to it
local pause = { until_ = 0, wait = 0 }
N.pause = pause
local function Sent(ok, res)
    if not ok or res == false then return false end
    local success = Enum and Enum.SendAddonMessageResult and Enum.SendAddonMessageResult.Success or 0
    return not (type(res) == "number" and res ~= success)
end
local function Pump()
    if #queue == 0 or Fighting() or Held() or not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return end
    if GetTime() < pause.until_ then return end
    local m = table.remove(queue, 1)
    -- (a channel left since it was queued: the guild instead)
    if m[1] == "CHANNEL" and not N.ChanID() then
        if IsInGuild and IsInGuild() then m[1], m[3] = "GUILD", nil else return end
    end
    FT.NoteCall("msg")
    if m[1] == "WHISPER" and FT.Share and FT.Share.NoteWhisper then FT.Share.NoteWhisper(m[3]) end
    if Sent(pcall(C_ChatInfo.SendAddonMessage, PREFIX, m[2], m[1], m[3])) then
        pause.wait = 0
        return
    end
    m.tries = (m.tries or 0) + 1
    if m.tries <= 4 then table.insert(queue, 1, m) end
    pause.wait = math.min(16, math.max(2, pause.wait * 2))
    pause.until_ = GetTime() + pause.wait
end
N.Pump = Pump

-- what's in the queue (for the Settings line and the tests)
function N.Queued() return #queue end

---------------------------------------------------------------------------
-- The junk guard
---------------------------------------------------------------------------
-- "take": use it now; "hold": far off, waiting for a second user; "drop"
-- RULE R6: a price far off what we know waits for a second Wolf.
-- (Update 176, Jay: "what if the price is incorrect, or it's like a bait price? Do we have a guard against it
-- overriding Wolf's Blizzard API data?") "Far off" is ~30% from Blizzard's newest low for it - 2x when that's over 3
-- hours old, below - (was 3x what we knew - and
-- what we knew could be another Wolf's price already). Until a second Wolf says the same (within 10%, within 2
-- hours), the item keeps Blizzard's price, or your own. 50x off: dropped. An item Blizzard's file doesn't have:
-- your own price for it, else taken (nothing to judge it by)
-- (Update 176, the robot's December hours on PvP Alliance: an item's lowest moved 30%+ in an hour 9% of the time, in
-- a day 33%; PvE's and PvP's differed 30%+ at the same hour on 48% of items) the band follows how old Blizzard's
-- price is: ~30% either way when it's 3 hours old or newer; 2x either way when older (a CurseForge Wolf's file can be
-- days old - at 30% a third of the right prices would wait; at 2x, 9%)
local PEER_BAND, PEER_BAND_OLD, PEER_FRESH = 0.30, 1.0, 3 * 3600
N.PEER_BAND, N.PEER_BAND_OLD, N.PEER_FRESH = PEER_BAND, PEER_BAND_OLD, PEER_FRESH
local OWN_SOURCES = { full = true, mine = true, live = true, search = true, snipe = true, feed = true, auctionator = true }
N.OWN_SOURCES = OWN_SOURCES
-- Blizzard's newest low for it and when (else your own price, seen by Wolf itself); nil: nothing to judge by
function N.Anchor(id)
    local F = FT.Feed
    local h = F and F.On and F.On() and F.House and F.House()
    local e = h and h.items and h.items[id]
    if e and e.p and e.p > 0 then return e.p, h.t end
    local own, t, src = FT.Price(id)
    if own and own > 0 and OWN_SOURCES[src or ""] then return own, t end
    return nil
end
function N.Band(anchorT)
    return (anchorT and time() - anchorT <= PEER_FRESH) and PEER_BAND or PEER_BAND_OLD
end
N.TYPICAL_BAND = 5
local pendingN = 0
local PENDING_PER = 4 -- (Update 176) the last few Wolfs' prices for an item, so one wrong first sender can't stop two right ones agreeing
local function Guard(id, p, from, t)
    if not (id and p and p > 0 and p < math.huge) then return "drop" end
    t = t or time()
    local known, knownT = N.Anchor(id)
    local band
    if not known or known <= 0 then
        -- (Update 183) nothing of our own to judge by (this realm's prices didn't load): the region's typical price - far
        -- off it (5x either way: realms differ) waits for a second Wolf like any other
        known = FT.Feed and FT.Feed.Typical and FT.Feed.Typical(id)
        if not known then return "take" end
        band = N.TYPICAL_BAND
    end
    local r = p / known
    if r > DROP or r < 1 / DROP then return "drop" end
    band = band or 1 + N.Band(knownT)
    if r <= band and r >= 1 / band then return "take" end
    local list = pending[id]
    if not list then
        list = {}
        pending[id] = list
        pendingN = pendingN + 1
        -- (a whole market from somewhere wrong can hold thousands: the old ones go when there are many)
        if pendingN > 8000 then
            local now = time()
            for k, l in pairs(pending) do
                local fresh = false
                for _, x in ipairs(l) do if now - x.t <= AGREE_WITHIN then fresh = true break end end
                if not fresh and k ~= id then pending[k] = nil; pendingN = pendingN - 1 end
            end
        end
    end
    local me = Short(from)
    for i = #list, 1, -1 do
        local w = list[i]
        if math.abs(w.t - t) > AGREE_WITHIN then
            table.remove(list, i)
        elseif Short(w.from) ~= me and math.abs(w.p - p) <= AGREE * math.max(w.p, p) then
            pending[id] = nil
            pendingN = pendingN - 1
            return "take", (w.p + p) / 2
        end
    end
    -- (the same Wolf saying it again doesn't make it agreed: its newest price replaces its last)
    for i = #list, 1, -1 do if Short(list[i].from) == me then table.remove(list, i) end end
    list[#list + 1] = { p = p, from = from, t = t }
    while #list > PENDING_PER do table.remove(list, 1) end
    return "hold"
end
function N.Held() return pendingN end
N.Guard = Guard

---------------------------------------------------------------------------
-- L: live prices
---------------------------------------------------------------------------
local function SentDB()
    FT.db.netSent = FT.db.netSent or {}
    local k = FT.houseKey or "?"
    FT.db.netSent[k] = FT.db.netSent[k] or {}
    return FT.db.netSent[k]
end

-- the prices of our scan that changed since we last said them: the busiest first, MAX_LIVE at most
function N.Changed()
    local rows = FT.Market.Rows() or {}
    local sent = SentDB()
    local out = {}
    for _, r in ipairs(rows) do
        if r.id and r.price and r.price > 0 and not r.gone then -- (Update 183: a sold-out item's last price isn't news)
            local was = sent[r.id]
            if not was or math.abs(r.price - was) > was * CHANGED then out[#out + 1] = r end
        end
    end
    table.sort(out, function(a, b) return (a.price * (a.qty or 1)) > (b.price * (b.qty or 1)) end)
    while #out > MAX_LIVE do table.remove(out) end
    return out
end

function N.SendLive(t)
    if not On() or (#Channels() == 0 and #Reach() == 0) then return 0 end
    local list = N.Changed()
    if #list == 0 then return 0 end
    local sent = SentDB()
    local head = { "L", PROTO, FT.WireKey(), Enc(Wire(t or time())) }
    local parts, len, n = {}, 0, 0
    local function Flush()
        if #parts == 0 then return end
        local h = table.concat(head, "\t")
        PushLive(h, table.concat(parts, ";"))
        parts, len = {}, 0
    end
    local base = #table.concat(head, "\t") + 1
    for _, r in ipairs(list) do
        local rec = Enc(r.id) .. "," .. Enc(r.price)
        if base + len + #rec + 1 > MSG_MAX then Flush() end
        parts[#parts + 1] = rec
        len = len + #rec + 1
        sent[r.id] = r.price
        n = n + 1
    end
    Flush()
    return n
end

local function OnLive(sender, side, tWire, payload)
    if not FT.OurWire(side) or type(payload) ~= "string" then return end
    local t = math.min(Local(Dec(tWire) or 0), time())
    if time() - t > 3 * 3600 then return end
    local took = 0
    for rec in payload:gmatch("[^;]+") do
        local a, b = rec:match("^(%w+),(%w+)$")
        local id, p = Dec(a), Dec(b)
        if id and p and id > 0 and p > 0 and p < 1e10 then
            local verdict, agreed = Guard(id, p, sender, t)
            if verdict == "take" then
                FT.Hist.Observe(id, agreed or p, nil, nil, t, "peer")
                took = took + 1
            end
        end
    end
    if took > 0 then
        N.lastLive = { from = Short(sender), n = took, t = t }
        FT.PricesCameFrom("live", Short(sender), took, t)
        FT.Debounce("netLive", 2, FT.PeerPricesChanged)
    end
end

-- (Update 132, Midas's lesson: what the auction house shows you is a price) every price you see at the auction
-- house - your own searches, Wolf's, another addon's - goes to the other Wolfs on the server too: gathered, then
-- said at most once every LIVE_EVERY seconds, LIVE_BATCH prices a message, only when it moved CHANGED or more
-- since we last said it (or wasn't said for half an hour). With a hundred Wolfs searching, everyone's prices are
-- minutes old, and nobody scans more for it.
local LIVE_EVERY, LIVE_BATCH, LIVE_SAY_AGAIN = 30, 10, 1800
local seen, seenN = {}, 0
local saidAt = {}
local LIVE_SOURCES = { search = true, live = true, mine = true, snipe = true, auctionator = true }
function N.Seen(id, p, t, source)
    if not (LIVE_SOURCES[source] and id and p and p > 0) then return end
    if not seen[id] then seenN = seenN + 1 end
    seen[id] = { p = p, t = t or time() }
end
-- RULE R7: prices seen at the auction house go out every 5 minutes
function N.SendSeen()
    if seenN == 0 or not On() or (#Channels() == 0 and #Reach() == 0) then return 0 end
    local sent = SentDB()
    local list = {}
    for id, x in pairs(seen) do
        local was = sent[id]
        if not was or math.abs(x.p - was) > was * CHANGED or time() - (saidAt[id] or 0) > LIVE_SAY_AGAIN then
            list[#list + 1] = { id = id, p = x.p, t = x.t }
        end
    end
    wipe(seen); seenN = 0
    if #list == 0 then return 0 end
    table.sort(list, function(a, b) return a.t > b.t end)
    local n = 0
    for i = 1, #list, LIVE_BATCH do
        local parts = {}
        local tNew = 0
        for k = i, math.min(#list, i + LIVE_BATCH - 1) do
            local r = list[k]
            parts[#parts + 1] = Enc(r.id) .. "," .. Enc(r.p)
            sent[r.id], saidAt[r.id] = r.p, time()
            if r.t > tNew then tNew = r.t end
            n = n + 1
        end
        PushLive("L", PROTO, FT.WireKey(), Enc(Wire(tNew)), table.concat(parts, ";"))
        if n >= LIVE_BATCH * 3 then break end -- (the rest waits for the next round)
    end
    return n
end

-- (Update 132) W: the news. A story the news watcher found (Wowhead, every 10 minutes) reaches a Wolf with its hourly
-- price file; that Wolf passes it on - its headline, day and the groups it touches - so Wolfs without the hourly file
-- (CurseForge's) see it too. Once a story per session; stories heard are kept 7 days, 30 at most. The full story (its
-- link) comes with the next price file.
local NEWS_KEEP, NEWS_MAX = 7 * 86400, 30
local told = {}
function N.SendNews()
    if not On() or #Channels() == 0 or not (FT.Intel and FT.Intel.Entries) then return 0 end
    local n, today = 0, FT.Day()
    for _, e in ipairs(FT.Intel.Entries()) do
        local day = FT.Intel.DayOf and FT.Intel.DayOf(e.seen)
        if e.from == "feed" and e.src == "wowhead" and day and day >= today - 1 and not told[e.id] and type(e.id) == "string" and #e.id <= 40 then
            told[e.id] = true
            local groups = {}
            for _, g in ipairs(type(e.groups) == "table" and e.groups or {}) do if tonumber(g) then groups[#groups + 1] = Enc(g) end end
            local title = tostring(e.title or e.text or ""):gsub("[\t\n]", " "):sub(1, 140)
            Push("W", PROTO, e.id, e.seen or "", table.concat(groups, ","), title)
            n = n + 1
            if n >= 5 then break end
        end
    end
    return n
end
local function OnNews(sender, id, seen, groupsText, title)
    if type(id) ~= "string" or not id:match("^[a-z0-9][a-z0-9-]*$") or #id > 40 then return end
    if type(title) ~= "string" or title == "" or type(seen) ~= "string" or not seen:match("^%d%d%d%d%-%d%d%-%d%d$") then return end
    FT.db.netNews = FT.db.netNews or {}
    local store = FT.db.netNews
    if store[id] then return end
    local groups = {}
    for g in tostring(groupsText or ""):gmatch("[^,]+") do local v = Dec(g) if v then groups[#groups + 1] = v end end
    store[id] = { id = id, kind = "rule", src = "wowhead", seen = seen, text = title:sub(1, 140), groups = groups, scope = "all", strength = 2, heard = time() }
    told[id] = true -- (heard: not said again by us)
    local list = {}
    for k, e in pairs(store) do
        if time() - (e.heard or 0) > NEWS_KEEP then store[k] = nil else list[#list + 1] = e end
    end
    if #list > NEWS_MAX then
        table.sort(list, function(a, b) return (a.heard or 0) < (b.heard or 0) end)
        for i = 1, #list - NEWS_MAX do store[list[i].id] = nil end
    end
    if FT.Intel and FT.Intel.Changed then FT.Debounce("netNews", 3, FT.Intel.Changed) end
end
function N.NewsEntries()
    local out = {}
    for _, e in pairs(FT.db and FT.db.netNews or {}) do out[#out + 1] = e end
    return out
end
FT.On("FT_INTEL_CHANGED", function() FT.Debounce("netNewsSend", 30, function() pcall(N.SendNews) end) end)

-- the Wolfs heard on the server this last hour (Today's "N Wolfs on your server"), you counted
-- (Update 152, Jay: "it shows only 9 wolves on the server, there should be way more than that right?") a Wolf with
-- nothing new to share never spoke, so it never counted: every Wolf now says a tiny "here" (H) at login and every 50
-- minutes - hidden, never in a fight or an instance (the queue waits). And who was heard is kept across a /reload.
local heard = {}
local HERE_EVERY = 50 * 60
-- (kept by server and side: another character elsewhere hears its own channel)
local function HeardDB()
    if not FT.db then return heard end
    local key = (GetRealmName and GetRealmName() or "") .. "|" .. (UnitFactionGroup and UnitFactionGroup("player") or "")
    FT.db.netHeard = type(FT.db.netHeard) == "table" and FT.db.netHeard or {}
    for k in pairs(FT.db.netHeard) do if k ~= key then FT.db.netHeard[k] = nil end end
    FT.db.netHeard[key] = FT.db.netHeard[key] or heard
    heard = FT.db.netHeard[key]
    return heard
end
function N.Heard(sender) if sender then HeardDB()[Short(sender)] = time() end end
function N.WolfsHere()
    local n, now = 1, time()
    local h = HeardDB()
    for k, t in pairs(h) do if now - t <= 3600 then n = n + 1 else h[k] = nil end end
    return n
end
function N.SayHere() if On() then Push("H", PROTO) end end

---------------------------------------------------------------------------
-- (Update 160) Disenchant results: each Wolf tells what its own disenchants gave, a row of the odds a message
-- ("D", row, disenchants, "material:times:how many,..."), so every Wolf learns Forever's odds from everyone's (Craft.lua,
-- FT.Enchant.Heard). All its rows once a session (90 seconds after login), then the rows that changed, every half hour.
---------------------------------------------------------------------------
local DE_EVERY, DE_FIRST, DE_MOST = 1800, 90, 40
local deAll = true
function N.SayDisenchants()
    local E = FT.Enchant
    if not (On() and E and E.ToSend) then return 0 end
    local rows = E.ToSend(deAll)
    deAll = false
    local n = 0
    for _, r in ipairs(rows) do
        if n >= DE_MOST then break end
        Push("D", PROTO, r[1], tostring(r[2]), r[3])
        E.Sent(r[1], r[2])
        n = n + 1
    end
    return n
end
function N.OnDisenchant(sender, row, n, mats)
    local E = FT.Enchant
    if not (E and E.Heard) then return end
    if E.Heard(Short(sender), row, n, mats) then FT.Debug("net: disenchants of", row, "from", Short(sender), n) end
end

-- our own scan done: say what changed (a few seconds after, the market list first)
FT.On("FT_SCAN_DONE", function(kind)
    -- (Update 185) Blizzard's hour isn't sent price by price: every Wolf with the companion has it in the same minutes,
    -- and one of them tells the others of it (Sources/Share.lua, X.AnnounceHour)
    if kind == "peer" or kind == "feed" or not On() then return end
    C_Timer.After(5, function() N.SendLive(time()) end)
end)

---------------------------------------------------------------------------
-- F: farm rates - per mob, what our farm log saw
---------------------------------------------------------------------------
function N.SendFarm(force)
    if not On() or #Channels() == 0 then return 0 end
    local mobs = FT.db.farm and FT.db.farm.mobs or {}
    FT.db.netFarmSent = FT.db.netFarmSent or {}
    local n = 0
    for npc, m in pairs(mobs) do
        if (m.c or 0) >= 5 and (force or FT.db.netFarmSent[npc] ~= m.c) then
            local items = {}
            for id, got in pairs(m.items or {}) do
                items[#items + 1] = Enc(id) .. ":" .. Enc(got)
                if #items >= 12 then break end
            end
            if #items > 0 then
                local name = (m.n or "?"):gsub("[\t;:,]", " "):sub(1, 30)
                Push("F", PROTO, Enc(tonumber(npc) or 0), name, Enc(m.c), table.concat(items, ","))
                FT.db.netFarmSent[npc] = m.c
                n = n + 1
                if n >= 20 then break end
            end
        end
    end
    return n
end

-- O (v0.50): the same for nodes and chests - which one gave what, so Forever's new things find their source
function N.SendObjects(force)
    if not On() or #Channels() == 0 then return 0 end
    local objs = FT.db.farm and FT.db.farm.objs or {}
    FT.db.netObjSent = FT.db.netObjSent or {}
    local n = 0
    for obj, o in pairs(objs) do
        if (o.c or 0) >= 3 and (force or FT.db.netObjSent[obj] ~= o.c) then
            local items = {}
            for id, got in pairs(o.items or {}) do
                items[#items + 1] = Enc(id) .. ":" .. Enc(got)
                if #items >= 12 then break end
            end
            if #items > 0 then
                local zone = (o.z or "?"):gsub("[\t;:,]", " "):sub(1, 30)
                Push("O", PROTO, Enc(tonumber(obj) or 0), zone, Enc(o.c), table.concat(items, ","))
                FT.db.netObjSent[obj] = o.c
                n = n + 1
                if n >= 20 then break end
            end
        end
    end
    return n
end

local function OnObjects(sender, objText, zone, cText, itemsText)
    local obj, c = Dec(objText), Dec(cText)
    if not (obj and c and c > 0 and c < 1e6 and type(itemsText) == "string") then return end
    FT.db.netObj = FT.db.netObj or {}
    local o = FT.db.netObj[obj] or { by = {} }
    o.z = zone
    local items = {}
    for a, b in itemsText:gmatch("(%w+):(%w+)") do
        local id, got = Dec(a), Dec(b)
        if id and got and got >= 0 and got <= c * 20 then items[id] = got end
    end
    o.by[Short(sender)] = { c = c, items = items, t = time() }
    FT.db.netObj[obj] = o
    bestOf.O = nil
end

-- (v0.51) the pooled loot, kept light: what a Wolf user said more than 60 days ago goes, and an index item -> the
-- best mob / node is made once (again when something new is heard), not a walk through all of it per item
local OLD = 60 * 86400
local function PruneBy(t)
    local now = time()
    for key, m in pairs(t or {}) do
        local any = false
        for who, b in pairs(m.by or {}) do
            if (b.t or 0) < now - OLD then m.by[who] = nil else any = true end
        end
        if not any then t[key] = nil end
    end
end
local function Index(kind)
    if bestOf[kind] then return bestOf[kind] end
    local t = FT.db and (kind == "F" and FT.db.netFarm or FT.db.netObj) or {}
    local sums = {}
    for key, m in pairs(t) do
        local per = {}
        for _, b in pairs(m.by or {}) do
            for id, got in pairs(b.items or {}) do
                local x = per[id] or { c = 0, got = 0 }
                x.c, x.got = x.c + (b.c or 0), x.got + got
                per[id] = x
            end
        end
        for id, x in pairs(per) do
            if x.c >= 10 and x.got > 0 then
                local cur = sums[id]
                if not cur or x.got / x.c > cur.per then sums[id] = { key = key, per = x.got / x.c, c = x.c } end
            end
        end
    end
    bestOf[kind] = sums
    return sums
end
N.PruneBy = PruneBy
FT.On("FT_READY", function()
    if FT.db then PruneBy(FT.db.netFarm); PruneBy(FT.db.netObj) end
    -- sales heard: a month at most
    local now = time()
    for id, list in pairs(FT.db and FT.db.netSales or {}) do
        for i = #list, 1, -1 do if (list[i].t or 0) < now - 30 * 86400 then table.remove(list, i) end end
        if #list == 0 then FT.db.netSales[id] = nil end
    end
end)

-- the best node or chest for an item, pooled: "Wolf users: <node> 0.12 a node (340 nodes) · <zone>"
function N.LootText(id)
    local x = Index("O")[id]
    if not x then return nil end
    local best, bestPer, bestC, bestObj = FT.db.netObj[x.key], x.per, x.c, x.key
    if not best then return nil end
    local name = FT.SRC_O and FT.SRC_O[bestObj] and FT.SRC_O[bestObj]:match("^([^|]*)") or L["a node"]
    return FT.C("text", name) .. FT.C("dim", "  ·  " .. string.format(L["Wolf users: %s a node (%s nodes)"], string.format("%.2f", bestPer), FT.Num(bestC))
        .. (best.z and ("  ·  " .. best.z) or ""))
end

local function OnFarm(sender, npcText, name, cText, itemsText)
    local npc, c = Dec(npcText), Dec(cText)
    if not (npc and c and c > 0 and c < 1e6 and type(itemsText) == "string") then return end
    FT.db.netFarm = FT.db.netFarm or {}
    local m = FT.db.netFarm[npc] or { by = {} }
    m.n = name
    local items = {}
    for a, b in itemsText:gmatch("(%w+):(%w+)") do
        local id, got = Dec(a), Dec(b)
        -- a drop rate over 20 a corpse is a mistake
        if id and got and got >= 0 and got <= c * 20 then items[id] = got end
    end
    m.by[Short(sender)] = { c = c, items = items, t = time() }
    FT.db.netFarm[npc] = m
    bestOf.F = nil
end

-- the best mob for an item, pooled over every Wolf user heard: "Wolf users: <mob> 0.35 a corpse (120 corpses)"
function N.FarmText(id)
    local x = Index("F")[id]
    if not x then return nil end
    local best, bestPer, bestC = FT.db.netFarm[x.key], x.per, x.c
    if not best then return nil end
    return FT.C("text", best.n or "?") .. FT.C("dim", "  ·  " .. string.format(L["Wolf users: %s a corpse (%s corpses)"], string.format("%.2f", bestPer), FT.Num(bestC)))
end

---------------------------------------------------------------------------
-- S: sale prices
---------------------------------------------------------------------------
function N.Sold(id, unit, qty, t)
    if not (id and unit and unit > 0) then return end
    Push("S", PROTO, FT.WireKey(), Enc(id), Enc(unit), Enc(qty or 1), Enc(Wire(t or time())))
end

local function OnSold(sender, side, a, b, c, d)
    if not FT.OurWire(side) then return end
    local id, unit, qty, w = Dec(a), Dec(b), Dec(c), Dec(d)
    if not (id and unit and unit > 0 and qty and qty > 0 and w) then return end
    if Guard(id, unit, sender, Local(w)) == "drop" then return end
    FT.db.netSales = FT.db.netSales or {}
    local list = FT.db.netSales[id] or {}
    list[#list + 1] = { u = unit, q = qty, t = Local(w), by = Short(sender) }
    while #list > 20 do table.remove(list, 1) end
    FT.db.netSales[id] = list
end

-- "Wolf users sold 12 in the last week at ~38g" (nil: none heard)
function N.SoldText(id)
    local list = FT.db and FT.db.netSales and FT.db.netSales[id]
    if not list then return nil end
    local q, v, from = 0, 0, time() - 7 * 86400
    for _, x in ipairs(list) do
        if x.t >= from then q, v = q + x.q, v + x.u * x.q end
    end
    if q == 0 then return nil end
    return string.format(L["Wolf users sold %s this week at %s"], FT.Num(q), FT.Money(math.floor(v / q), "short"))
end

-- our sales, from the journal (the auction house mail)
if FT.Journal and FT.Journal.Add then
    local realAdd = FT.Journal.Add
    FT.Journal.Add = function(k, itemID, qty, value, fee, t)
        realAdd(k, itemID, qty, value, fee, t)
        if k == "S" and itemID and (qty or 0) > 0 and (value or 0) > 0 then N.Sold(itemID, value / qty, qty, t) end
    end
end

---------------------------------------------------------------------------
-- G: deal calls
---------------------------------------------------------------------------
function N.Deal(id, price, under)
    if not (id and price) then return end
    Push("G", PROTO, FT.WireKey(), Enc(id), Enc(price), Enc(math.floor(math.abs(under or 0) * 100)))
end

-- (Update 168) other users' deals in chat are gone, with their setting: heard and dropped (older Wolfs still send them)
local function OnDeal() end

---------------------------------------------------------------------------
-- V: a merchant that sells a recipe (v0.43)
---------------------------------------------------------------------------
local function Clean(t) return (tostring(t or ""):gsub("[\t|]", " "):sub(1, 40)) end
function N.RecipeVendor(id, npc, zone, price, limited)
    if not (id and npc) then return end
    Push("V", PROTO, FT.WireKey(), Enc(id), Clean(npc), Clean(zone), Enc(price or 0), limited and "1" or "0")
end

local function OnVendor(sender, side, a, npc, zone, b, lim)
    local id = Dec(a)
    if not (id and npc and npc ~= "") then return end
    local _, _, _, _, _, classID = FT.GetItemInfoInstant(id)
    if classID and classID ~= 9 then return end
    FT.db.recipeVendors = FT.db.recipeVendors or {}
    if FT.db.recipeVendors[id] then return end -- your own sighting (or the first one heard) stays
    local price = Dec(b)
    FT.db.recipeVendors[id] = { n = Clean(npc), z = Clean(zone), p = (price and price > 0) and price or nil, l = lim == "1" or nil,
        t = time(), by = Short(sender) }
end

---------------------------------------------------------------------------
-- R: the newest hourly read, Wolf to Wolf (Update 145, Jay's pick F2: "keep the prices fresh, and the add-on ever
-- changing with the prices"). The price file comes in at login or a /reload, so a Wolf playing for hours made its
-- calls from an old read. Now a Wolf that has a newer read says so (H: its time and fingerprint, one short message);
-- a Wolf behind asks (Q) once two Wolfs have said the same read; one Wolf that has it sends it (D, in pieces: the
-- items in a dip and every group's state, about 16 KB, a piece a second or so); the Wolf that asked puts it
-- together, checks it against the fingerprint the two said, and goes by it (Sources\Feed.lua, F.Overlay) - then it
-- has the read too, and answers the next one who asks. Never in chat; waits in fights and instances like the rest.
---------------------------------------------------------------------------
local R_PIECE = 180            -- characters of the read in a message
local R_MAX_PIECES = 200       -- a read of more pieces than this isn't one
local R_SAY_EVERY = 20 * 60    -- say what read we have, at most this often (and when it changes)
local R_ASK_GAP = 5 * 60       -- ask for the same read at most this often
local R_SENT_GAP = 10 * 60     -- a read someone sent in the last 10 minutes isn't sent again for a while
local R_KEEP = 15 * 60         -- pieces of a read not finished in 15 minutes are let go
local R_AGREE = 2              -- Wolfs that must say the same read before it's used
local rHeard = {}              -- "t:sig" -> { t, sig, who = { name = true }, n }
local rParts = {}              -- "t:sig" -> { n, got, parts = {}, at }
local rAsked, rSent, rWait = {}, {}, {}
local rSaidAt, rSaidKey = 0, nil
N.read = { heard = rHeard, parts = rParts }

local function RKey(t, sig) return tostring(t) .. ":" .. tostring(sig) end
-- the read we have and can send: this file's (once packed) or the newer one we were sent
local function OurRead()
    local F = FT.Feed
    local o = F and F.Overlay and F.Overlay()
    if o then return o.t, o.sig, o.payload end
    local h = F and F.House and F.House()
    if not h then return nil end
    local payload, sig = F.ReadPayload()
    if payload then return h.t, sig, payload end
    return nil
end
N.OurRead = OurRead

local function SayRead(force)
    local t, sig = OurRead()
    if not (t and sig) or #Channels() == 0 then return end
    local key = RKey(t, sig)
    if not force and key == rSaidKey and time() - rSaidAt < R_SAY_EVERY then return end
    rSaidKey, rSaidAt = key, time()
    Push("R", PROTO, FT.WireKey(), "H", Enc(t), sig)
end
N.SayRead = SayRead

local function SendRead(t, sig)
    local ot, osig, payload = OurRead()
    if ot ~= t or osig ~= sig or not payload then return end
    local key = RKey(t, sig)
    if rSent[key] and time() - rSent[key] < R_SENT_GAP then return end
    rSent[key] = time()
    local n = math.ceil(#payload / R_PIECE)
    if n > R_MAX_PIECES then return end
    for i = 1, n do
        Push("R", PROTO, FT.WireKey(), "D", Enc(t), sig, Enc(i), Enc(n), payload:sub((i - 1) * R_PIECE + 1, i * R_PIECE))
    end
end
N.SendRead = SendRead

local function Use(t, sig, payload, from)
    local F = FT.Feed
    if not (F and F.ReadFromPayload and F.Fingerprint) or F.Fingerprint(payload) ~= sig then return false end
    local items, groups, n = F.ReadFromPayload(payload)
    if not items then return false end
    if (F.ReadT and F.ReadT() or 0) >= t then return false end
    local was = FT.Fresh and FT.Fresh.Before and FT.Fresh.Before() or nil
    F.SetOverlay({ t = t, sig = sig, items = items, groups = groups, payload = payload, from = Short(from), at = time(), n = n })
    FT.Fire("FT_READ_CHANGED", t)
    FT.Fire("FT_PRICES_CHANGED", "read")
    if FT.Fresh and FT.Fresh.After then FT.Fresh.After(was, t) end
    SayRead(true)
    return true
end
N.UseRead = Use

-- (Update 185) one Wolf's read is enough when it fits what our own file says: the items' usual prices (a week's middle:
-- an hour doesn't move them) within 30% of ours for 17 of 20, on 20 items or more - and its prices held up so far
local FIT_MIN, FIT_SHARE, FIT_BAND = 20, 0.85, 0.30
local function FitsOurs(payload)
    local F = FT.Feed
    if not (F and F.ReadFromPayload and F.BaseRead) then return false end
    local items, _, n = F.ReadFromPayload(payload)
    if not items then return false end
    local known, same = 0, 0
    for id, part in pairs(items) do
        local ours = F.BaseRead(id)
        if ours then
            known = known + 1
            local usual = Dec(part:match("^([^,]*)") or "")
            if usual and usual > 0 and math.abs(usual / ours.usual - 1) <= FIT_BAND then same = same + 1 end
        end
    end
    return known >= FIT_MIN and known >= n * 0.7 and same >= known * FIT_SHARE
end
N.FitsOurs = FitsOurs

-- RULE R6: a newer hourly read is taken once two Wolfs say the same one (Update 185: or one, when it fits our own)
local function Agreed(key)
    local h = rHeard[key]
    return h and h.n >= R_AGREE
end

local function TryFinish(key, from)
    local p = rParts[key]
    if not (p and p.got == p.n) then return end
    local payload = table.concat(p.parts)
    if not Agreed(key) and ((FT.Share and FT.Share.Doubtful and FT.Share.Doubtful(from)) or not FitsOurs(payload)) then return end
    rParts[key] = nil
    Use(p.t, p.sig, payload, from)
end

-- (Update 185) after another Wolf's hourly prices came by whisper (no guild or channel in common), its read is asked for
-- the same way ("G": what we have); the one asked whispers it back: once per Wolf in 10 minutes, two in 5 minutes
local G_GAP, G_MOST, G_WITHIN = 600, 2, 300
local gAsked, gSent, gLately = {}, {}, {}
local function Whisper(to, ...)
    local parts = { ... }
    local tag = VerTag()
    if tag then parts[#parts + 1] = tag end
    local text = table.concat(parts, "\t")
    if #text <= 250 then queue[#queue + 1] = { "WHISPER", text, to } end
end
function N.AskRead(name)
    local readT = FT.Feed and FT.Feed.ReadT and FT.Feed.ReadT() or 0
    if not On() or readT <= 0 or type(name) ~= "string" or name == "" then return false end
    if gAsked[name] and time() - gAsked[name] < G_GAP then return false end
    gAsked[name] = time()
    Whisper(name, "R", PROTO, FT.WireKey(), "G", Enc(readT), "--")
    return true
end
local function Give(name, theirT)
    local t, sig, payload = OurRead()
    if not (t and payload) or t < theirT + 1200 or #queue > QUEUE_MAX / 3 then return end
    if gSent[name] and time() - gSent[name] < G_GAP then return end
    for i = #gLately, 1, -1 do if time() - gLately[i] > G_WITHIN then table.remove(gLately, i) end end
    local n = math.ceil(#payload / R_PIECE)
    if #gLately >= G_MOST or n > R_MAX_PIECES then return end
    gSent[name] = time()
    gLately[#gLately + 1] = time()
    for i = 1, n do
        Whisper(name, "R", PROTO, FT.WireKey(), "D", Enc(t), sig, Enc(i), Enc(n), payload:sub((i - 1) * R_PIECE + 1, i * R_PIECE))
    end
end

local function OnRead(sender, side, what, tw, sig, a, b, piece, whispered)
    if not FT.OurWire(side) or type(sig) ~= "string" or #sig < 2 or #sig > 16 then return end
    local t = Dec(tw)
    if not t or t <= 0 or t > time() + 900 then return end
    local key = RKey(t, sig)
    local readT = FT.Feed and FT.Feed.ReadT and FT.Feed.ReadT() or 0
    if what == "G" then return whispered and Give(Short(sender), t) or nil end
    if what == "H" then
        local h = rHeard[key]
        if not h then h = { t = t, sig = sig, who = {}, n = 0 }; rHeard[key] = h end
        local who = Short(sender)
        if not h.who[who] then h.who[who] = true; h.n = h.n + 1 end
        -- (Update 150) a newer read means a newer hourly file somewhere: its prices are asked for too (Share.lua)
        -- (Update 185) with the companion here, our own copy of it is on the disk: that one instead
        if t > readT and FT.Feed.HourHint and FT.Feed.HourHint(t) then return end
        if t > readT and FT.Share and FT.Share.AskSoon then FT.Share.AskSoon() end
        -- newer than ours: ask (once in a while), unless it's on its way
        if t > readT and not rParts[key] and (not rAsked[key] or time() - rAsked[key] >= R_ASK_GAP) then
            rAsked[key] = time()
            Push("R", PROTO, FT.WireKey(), "Q", Enc(t), sig)
        end
        TryFinish(key, sender)
    elseif what == "Q" then
        -- someone behind: one Wolf that has it sends it - each waits a few seconds, and whoever hears another start stays out
        local ot, osig = OurRead()
        if ot ~= t or osig ~= sig or rWait[key] then return end
        if rSent[key] and time() - rSent[key] < R_SENT_GAP then return end
        rWait[key] = true
        C_Timer.After(3 + math.random() * 12, function()
            rWait[key] = nil
            if rSent[key] and time() - rSent[key] < R_SENT_GAP then return end
            SendRead(t, sig)
        end)
    elseif what == "D" then
        if not whispered then rSent[key] = rSent[key] or time() end -- (someone is sending it: the others stay out)
        if t <= readT then return end
        local i, n = Dec(a), Dec(b)
        if not (i and n and n >= 1 and n <= R_MAX_PIECES and i >= 1 and i <= n and type(piece) == "string") then return end
        local p = rParts[key]
        if not p then p = { t = t, sig = sig, n = n, got = 0, parts = {}, at = time() }; rParts[key] = p end
        if p.n ~= n then return end
        if not p.parts[i] then p.parts[i] = piece; p.got = p.got + 1 end
        -- (the one sending it has it: that counts as one Wolf saying it)
        local h = rHeard[key]
        if not h then h = { t = t, sig = sig, who = {}, n = 0 }; rHeard[key] = h end
        local who = Short(sender)
        if not h.who[who] then h.who[who] = true; h.n = h.n + 1 end
        TryFinish(key, sender)
    end
end
N.OnRead = OnRead

-- old pieces go; what we have is said now and then
local function RTick()
    local now = time()
    for k, p in pairs(rParts) do if now - p.at > R_KEEP then rParts[k] = nil end end
    for k, h in pairs(rHeard) do if now - h.t > 6 * 3600 then rHeard[k] = nil end end
    SayRead(false)
end
N.RTick = RTick
FT.On("FT_SCAN_DONE", function(mode)
    if mode ~= "feed" then return end
    -- this file packed in the background, then said (a minute after login: the channel has joined by then)
    C_Timer.After(60, function()
        if FT.Feed and FT.Feed.ReadPayload then FT.Feed.ReadPayload(function() SayRead(true) end) end
    end)
end)

---------------------------------------------------------------------------
-- (Update 150, Jay: "make sure curseforge users get AH support from any realm") the realm's type, for a Wolf whose
-- realm's name and id don't tell it (Blizzard's prices are by realm type): one that doesn't know asks once after
-- login ("K" "?"); one that knows answers (a few seconds' wait, one answer every few minutes). Taken from one
-- Wolf that read it off its realm (its name or id), or from two that agree otherwise (picked in Settings, learned).
-- Kept by the realm's id (Sources/Feed.lua, F.Learn); Settings > Basics > Realm type still wins.
---------------------------------------------------------------------------
local KIND_GAP = 300
local kindSaid, kindWait, kindHeard = 0, false, {}
local function KnownKind()
    local F = FT.Feed
    if not (F and F.Ruleset) then return nil end
    local rs, how = F.Ruleset()
    if not rs or how == "only" then return nil end -- (a guess: not passed on)
    return rs, how
end
local function SayKind()
    local rs, how = KnownKind()
    if not rs or time() - kindSaid < KIND_GAP then return end
    kindSaid = time()
    Push("K", PROTO, rs, how or "?")
end
function N.AskKind()
    if KnownKind() or not (FT.Feed and FT.Feed.Ruleset) or FT.Feed.Ruleset() then return end
    Push("K", PROTO, "?")
end
local function OnKind(sender, rs, how)
    local F = FT.Feed
    if not (F and F.Ruleset and F.Learn and F.HOUSE_IDS) then return end
    if rs == "?" then
        if kindWait or not KnownKind() then return end
        kindWait = true
        C_Timer.After(2 + math.random() * 8, function() kindWait = false; SayKind() end)
        return
    end
    if not F.HOUSE_IDS[rs or ""] or F.Ruleset() then return end
    local who = kindHeard[rs] or {}
    kindHeard[rs] = who
    who[Short(sender)] = true
    local n = 0
    for _ in pairs(who) do n = n + 1 end
    if how == "name" or how == "id" or n >= 2 then
        if F.Learn(rs) then FT.Debug("net: realm type", rs, "from", Short(sender), how) end
    end
end
N.OnKind = OnKind

---------------------------------------------------------------------------
-- Messages
---------------------------------------------------------------------------
FT.On("CHAT_MSG_ADDON", function(prefix, text, channel, sender)
    if prefix ~= PREFIX or type(text) ~= "string" or not sender or IsMe(sender) or not On() then return end
    local kind, proto, a, b, c, d, e = strsplit("\t", text)
    -- (Update 181) a hidden whisper carries live prices only (Update 185: and the hourly read, asked for)
    if channel ~= "GUILD" and channel ~= "PARTY" and channel ~= "RAID" and channel ~= "CHANNEL" and not (channel == "WHISPER" and (kind == "L" or kind == "R")) then return end
    if proto ~= PROTO then return end
    if FT.Share and FT.Share.Met then FT.Share.Met(sender) end
    N.Heard(sender)
    local ver = text:match("\t(v%d+%.%d+)$")
    if ver and FT.Ver and FT.Ver.Heard then FT.Ver.Heard(ver) end
    if kind == "L" then OnLive(sender, a, b, c)
    elseif kind == "F" then OnFarm(sender, a, b, c, d)
    elseif kind == "O" then OnObjects(sender, a, b, c, d)
    elseif kind == "S" then OnSold(sender, a, b, c, d, e)
    elseif kind == "G" then OnDeal(sender, a, b, c, d)
    elseif kind == "V" then OnVendor(sender, a, b, c, d, e, select(8, strsplit("\t", text)))
    elseif kind == "U" then N.OnUsage(sender, a, b)
    elseif kind == "W" then OnNews(sender, a, b, c, d)
    elseif kind == "R" then OnRead(sender, a, b, c, d, e, (select(8, strsplit("\t", text))), (select(9, strsplit("\t", text))), channel == "WHISPER")
    elseif kind == "K" then OnKind(sender, a, b)
    elseif kind == "D" then N.OnDisenchant(sender, a, b, c)
    end
end)

---------------------------------------------------------------------------
-- (Update 69) Usage: how many times each page was opened, by day - no names kept, ever. Each Wolf sends the days
-- before today once (guild only); each one hears the others: per day, how many Wolfs (a hash of who, so one
-- person isn't counted twice) and the pages' totals. /wolf usage. Settings > Exchange > Share which pages I use.
---------------------------------------------------------------------------
local USAGE_KEEP = 14
local function UsageDB()
    local u = FT.db and FT.db.usage
    if type(u) ~= "table" then
        u = { mine = {}, guild = {}, sent = 0 }
        if FT.db then FT.db.usage = u end
    end
    u.mine, u.guild = u.mine or {}, u.guild or {}
    return u
end
local function Hash(s)
    local h = 5381
    for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
    return string.format("%08x", h)
end
local function Prune(t, today)
    for d in pairs(t) do if tonumber(d) and tonumber(d) < today - USAGE_KEEP then t[d] = nil end end
end

function N.CountPage(key)
    if not (FT.db and key) then return end
    local u = UsageDB()
    local d = FT.Day()
    local day = u.mine[d]
    if not day then day = {}; u.mine[d] = day; Prune(u.mine, d); Prune(u.guild, d) end
    day[key] = (day[key] or 0) + 1
end

-- the finished days not sent yet, one message each (the busiest pages first, as many as fit)
function N.SendUsage()
    if not (FT.S and FT.S.shareUsage ~= false and On() and IsInGuild and IsInGuild()) then return end
    if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return end
    local u = UsageDB()
    local today = FT.Day()
    for d, pages in pairs(u.mine) do
        if d < today and d > (u.sent or 0) then
            local list = {}
            for k, n in pairs(pages) do list[#list + 1] = { k, n } end
            table.sort(list, function(a, b) return a[2] > b[2] end)
            local bits, len = {}, 0
            for _, x in ipairs(list) do
                local s = Clean(x[1]):gsub("[,=]", "") .. "=" .. Enc(x[2])
                if len + #s > 180 then break end
                bits[#bits + 1] = s
                len = len + #s + 1
            end
            -- (to the guild only: a group of strangers isn't who reads it)
            queue[#queue + 1] = { "GUILD", table.concat({ "U", PROTO, Enc(d), table.concat(bits, ","), VerTag() or "" }, "\t") }
            u.sent = math.max(u.sent or 0, d)
        end
    end
end

function N.OnUsage(sender, dText, pagesText)
    if not (FT.db and type(pagesText) == "string") then return end
    local d = Dec(dText or "")
    if not d then return end
    local u = UsageDB()
    local g = u.guild[d]
    if not g then g = { who = {}, pages = {} }; u.guild[d] = g end
    local who = Hash(Short(sender))
    if g.who[who] then return end -- that one's day is counted already
    g.who[who] = true
    for k, v in pagesText:gmatch("([^,=]+)=([^,]+)") do
        local n = Dec(v)
        if n and n > 0 and n < 10000 then g.pages[k] = (g.pages[k] or 0) + n end
    end
end

-- /wolf usage: the guild's last 7 days (yours in)
function N.UsageReport()
    local u = UsageDB()
    local today = FT.Day()
    local pages, people, days = {}, {}, 0
    for d = today - 7, today - 1 do
        local g = u.guild[d]
        local mine = u.mine[d]
        if g or mine then days = days + 1 end
        if g then
            for h in pairs(g.who) do people[h] = true end
            for k, n in pairs(g.pages) do pages[k] = (pages[k] or 0) + n end
        end
        if mine then
            people.me = true
            for k, n in pairs(mine) do pages[k] = (pages[k] or 0) + n end
        end
    end
    local n = 0
    for _ in pairs(people) do n = n + 1 end
    local list = {}
    for k, v in pairs(pages) do list[#list + 1] = { k, v } end
    table.sort(list, function(a, b) return a[2] > b[2] end)
    FT.Print(string.format(L["Wolf in your guild, the last 7 days: %d people (you too), pages opened:"], n))
    if #list == 0 then FT.Print(FT.C("dim", L["Nothing counted yet: the counts come in a day at a time."])) end
    for i = 1, math.min(#list, 20) do FT.Print("  " .. list[i][1] .. "  " .. FT.C("accent", FT.Num(list[i][2]))) end
end

FT.On("FT_LOGIN", function()
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
end)

FT.On("FT_READY", function()
    FT.Ticker(SEND_EVERY, Pump)
    FT.Ticker(LIVE_EVERY, function() if not Fighting() and not Held() then N.SendSeen() end end)
    C_Timer.After(90, function() N.SendFarm(false); N.SendObjects(false) end)
    C_Timer.After(120, function() pcall(N.SendUsage) end)
    C_Timer.After(150, function() pcall(N.SendNews) end)
    C_Timer.After(75, function() pcall(N.AskKind) end)
    C_Timer.After(40, function() pcall(N.SayHere) end) -- (Update 152) "here": the channel joined by then
    C_Timer.After(DE_FIRST, function() pcall(N.SayDisenchants) end) -- (Update 160) your disenchants' results
    FT.Ticker(DE_EVERY, function() pcall(N.SayDisenchants) end)
    if FT.Enchant and FT.Enchant.ForgetOld then pcall(FT.Enchant.ForgetOld) end
    FT.Ticker(HERE_EVERY, function() pcall(N.SayHere) end)
    FT.Ticker(20 * 60, function() if On() then pcall(N.AskKind) end end) -- (still not known: asked again now and then)
    FT.Ticker(FARM_EVERY, function() N.SendFarm(false); N.SendObjects(false) end)
    FT.Ticker(60, function() if On() then pcall(RTick) end end)
end)
