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

---------------------------------------------------------------------------
-- (Update 184, Jay: "anytime there's an error on someone else's Wolf, it automatically just sends me the report of it")
-- Wolf tips: a Wolf with a problem tells Wolf's maker, by hidden whisper. Friends rarely say when something's off, and a
-- friend's Den that didn't load (Update 183) was found by luck.
--   what     an error Wolf caught; prices that don't load, and why; prices over 3 days old; well-known materials with
--            no auction price. Each with Wolf's version, where its prices come from and how old they are. Never gold,
--            items owned, or anything said in chat
--   to       the maker's characters only (MAKER): Alliance, US PvP. Kept until one of them has answered "got it"
--   how much each problem once per version (again after two weeks); never in a fight or an instance
--   off      Settings > Exchange > Send problems to Wolf's maker; and with Share prices off nothing goes out either
-- On the maker's own Wolf: one chat line a new problem (ten people with the same one are one tip), and /wolf tips.
-- A guildmate, friend or Wolf Pack member shows by name; anyone else is "a Wolf user", and their name isn't kept.
---------------------------------------------------------------------------
do
    local P = {}
    FT.Tips = P
    local PREFIX, PROTO = "WOLFTIPS", "1"
    local MAKER = { "Petco Forever", "Aggrend Greenfield", "Bank Petco" }
    local AGAIN, OUT_MAX, GOT_MAX, GOT_DAYS = 14 * 86400, 10, 60, 30
    local PROBE, PART, BODY_MAX = 1800, 190, 540
    local OLD_PRICES = 3 * 86400
    -- the materials everyone trades: none of them is ever without an auction price (RULE R14 stands on it)
    local KNOWN = { 13468, 12359, 12360, 14047, 4338, 4306, 14344, 13463, 13465, 12363, 8170, 2589 }
    local L = FT.L

    local function Key(name)
        if type(name) ~= "string" or (FT.Secret and FT.Secret(name)) then return "" end
        return (name:gsub("%-.*$", ""):gsub("%s+", " "):lower())
    end
    local maker = {}
    for _, n in ipairs(MAKER) do maker[Key(n)] = n end
    local function Me() return FT.Crew and FT.Crew.Me and Key(FT.Crew.Me()) or Key(UnitName("player")) end
    -- a character with the same name on the other side or another realm isn't the maker
    local function MakersHouse()
        local F = FT.Feed
        return UnitFactionGroup and UnitFactionGroup("player") == "Alliance" and F and F.Ruleset() == "pvp"
            and (F.RegionID() or 1) == 1
    end
    function P.IsMaker() return maker[Me()] ~= nil and MakersHouse() and true or false end
    local function Sharing()
        local s = FT.S
        return s and s.shareTips ~= false and s.sharePrices ~= false and s.net ~= false
    end
    local function DB()
        local d = FT.db.tips
        if type(d) ~= "table" then d = {}; FT.db.tips = d end
        d.out, d.sent, d.got = d.out or {}, d.sent or {}, d.got or {}
        return d
    end
    local function Locked() return FT.Net and FT.Net.ChatLocked and FT.Net.ChatLocked() end

    -- plain words only: no colors, links or line breaks (it's shown in the maker's chat)
    local function Plain(s, max)
        s = tostring(s or ""):gsub("|", "/"):gsub("[%c~]", " "):gsub("%s+", " ")
        return s:sub(1, max)
    end
    -- the same problem said with other numbers is the same problem (an error's file and line stay)
    local function Same(kind, text)
        local at, rest = text:match("^([%w_%-/\\]+%.lua:%d+:)(.*)$")
        return kind .. (at or "") .. (rest or text):gsub("%d+", "#"):sub(1, 120)
    end
    local function Hash(s)
        local h = 5381
        for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
        return string.format("%08x", h)
    end

    -- where this Wolf's prices come from, and how old they are (hours; -1: none)
    local function Prices()
        local F = FT.Feed
        local src = not F.Loaded() and "none" or FT.FEED.daily and "Den" or FT.Companion and FT.Companion.Note() and "Companion" or "file"
        local t = F.On() and F.Time and F.Time()
        return src, t and math.max(0, math.floor((time() - t) / 3600)) or -1
    end

    -----------------------------------------------------------------------
    -- A Wolf with a problem
    -----------------------------------------------------------------------
    local lastTry, target, targetAt = -PROBE, nil, 0
    local function Send(text, to)
        if FT.Share and FT.Share.NoteWhisper then FT.Share.NoteWhisper(to) end -- ("no such player" stays out of chat)
        FT.NoteCall("msg")
        pcall(C_ChatInfo.SendAddonMessage, PREFIX, text, "WHISPER", to)
    end
    local function Oldest()
        local id, e
        for k, x in pairs(DB().out) do if not e or x.t < e.t then id, e = k, x end end
        return id, e
    end
    -- the oldest one, to the character that answered or was heard this last hour; else to each of the three, at most
    -- every half hour. Its "got it" (below) crosses it off and sends the next
    function P.Try(now)
        if not (FT.db and Sharing() and MakersHouse()) or P.IsMaker() or Locked() then return false end
        local id, e = Oldest()
        if not id then return false end
        local to = target and GetTime() - targetAt < 3600 and { target } or nil
        if not to then
            if not now and GetTime() - lastTry < PROBE then return false end
            to = MAKER
        end
        lastTry = GetTime()
        local src, age = Prices()
        local body = table.concat({ e.kind, FT.Net.VerTag() or "?", src, age, e.n, e.text }, "~"):sub(1, BODY_MAX)
        local parts = math.ceil(#body / PART)
        local k = 0
        for _, name in ipairs(to) do
            for i = 1, parts do
                local text = table.concat({ "T", PROTO, id, i .. "/" .. parts, body:sub((i - 1) * PART + 1, i * PART) }, "\t")
                C_Timer.After(k * 1.2, function() if not Locked() then Send(text, name) end end)
                k = k + 1
            end
        end
        return true
    end

    function P.Note(kind, text)
        if not (FT.db and Sharing()) or P.IsMaker() then return end
        text = Plain(text, 420):gsub("^.*WolfOfBootyBay[/\\]", "", 1)
        local d = DB()
        local id = Hash(Same(kind, text) .. tostring(FT.Net.VerTag()))
        if d.sent[id] and time() - d.sent[id] < AGAIN then return end
        local e = d.out[id]
        if e then e.n = e.n + 1 return end
        d.out[id] = { kind = kind, text = text, n = 1, t = time() }
        local n = 0
        for _ in pairs(d.out) do n = n + 1 end
        if n > OUT_MAX then d.out[(Oldest())] = nil end
        if P.checked then FT.Debounce("tipsTry", 20, P.Try) end
    end

    -- what can be wrong with no error at all: looked at once a login, after the Den's own tries (two minutes)
    local DEN = { missing = "Wolf's Den not installed", off = "Wolf's Den off", reload = "Wolf's Den was off, turned back on (needs a /reload)",
        wait = "Wolf's Den on, not loaded", old = "Wolf's Den out of date for the game", broken = "Wolf's Den has no prices in it" }
    function P.Check()
        local F = FT.Feed
        P.checked = true
        if not (FT.db and F) or (FT.S and FT.S.useFeed == false) then return end
        for _, e in ipairs(type(FT.db.errors) == "table" and FT.db.errors or {}) do
            if e.ver == FT.VERSION and not e.quiet and not tostring(e.msg):find("secret %a+ value") then P.Note("E", e.msg) end
        end
        if F.WhyOff() then
            -- (Update 189) with no prices at all, which it is: the Den off, or not there
            local den = F.DenState()
            local why = den and DEN[den] or not F.Loaded() and "no price file" or not F.RegionID() and "no prices for this region"
                or not F.Ruleset() and ("realm type unknown: " .. tostring(GetRealmName and GetRealmName() or "?"))
                or ((F.PieceName and F.PieceName() or "auction house") .. ": " .. tostring(F.pieceWhy or "not in the file"))
            P.Note("D", why)
        else
            local t = F.Time()
            if t and time() - t > OLD_PRICES then P.Note("O", math.floor((time() - t) / 86400) .. " days old") end
        end
        -- (Update 185) the companion's hourly folders are there but none would load
        local hs = F.hourState
        if hs and hs.why and hs.why:find("didn't load", 1, true) then P.Note("D", hs.why) end
        local none = {}
        for _, id in ipairs(KNOWN) do if not FT.Price(id) then none[#none + 1] = id end end
        if #none > 0 and F.Loaded() then P.Note("P", #none .. " of " .. #KNOWN .. " common materials: items " .. table.concat(none, ", ")) end
        P.Try()
    end

    -----------------------------------------------------------------------
    -- The maker's Wolf
    -----------------------------------------------------------------------
    local SAY = { E = "hit an error", D = "prices aren't loading", O = "prices are old", P = "items without an auction price" }
    local SRC = { none = true, Den = true, Companion = true, file = true }
    local parts, count, fresh = {}, {}, {}

    local function KnownName(sender)
        local key = Key(sender)
        if FT.Pack and FT.Pack.Friends then for n in pairs(FT.Pack.Friends()) do if Key(n) == key then return true end end end
        if FT.Crew and FT.Crew.Members then for _, n in ipairs(FT.Crew.Members()) do if Key(n) == key then return true end end end
        if IsInGuild and IsInGuild() and GetNumGuildMembers and GetGuildRosterInfo then
            for i = 1, GetNumGuildMembers() or 0 do if Key((GetGuildRosterInfo(i))) == key then return true end end
        end
        return false
    end
    -- "Sarge Stone", "Sarge Stone and 2 more", "3 Wolf users"
    local function Who(g)
        local names, n = {}, 0
        for k, v in pairs(g.who) do n = n + 1; if v ~= true then names[#names + 1] = v end end
        table.sort(names)
        if #names == 0 then return n == 1 and "a Wolf user" or n .. " Wolf users" end
        return n == 1 and names[1] or names[1] .. " and " .. (n - 1) .. " more"
    end
    local function Line(g, max)
        local text = g.text
        if max and #text > max then text = text:sub(1, max) .. "..." end
        return Who(g) .. ": " .. SAY[g.kind] .. " (" .. text .. ")  ·  " .. g.ver
    end
    local function Flush()
        if #fresh == 0 or Locked() then return end
        local g = fresh[1]
        local open = FT.ChatLink("tip", "details", "/wolf tips", g.id)
        if #fresh == 1 then FT.Tell(FT.C("accent", "Wolf tip") .. "  " .. Line(g, 110) .. "  " .. open)
        else FT.Tell(FT.C("accent", "Wolf tips") .. "  " .. #fresh .. " new problems, the first: " .. Line(g, 80) .. "  ·  /wolf tips") end
        wipe(fresh)
    end
    P.Flush = Flush

    -- another Wolf's report, whole
    local function Take(sender, body)
        local kind, ver, src, age, n, text = strsplit("~", body, 6)
        if not (SAY[kind or ""] and text and text ~= "") then return false end
        text, ver = Plain(text, 420), tostring(ver):match("^v%d+%.%d+$") or "?"
        local d = DB()
        local id = Hash(Same(kind, text))
        local g
        for _, x in ipairs(d.got) do if x.id == id then g = x break end end
        if not g then
            g = { id = id, kind = kind, text = text, first = time(), who = {}, n = 0 }
            table.insert(d.got, 1, g)
            while #d.got > GOT_MAX do table.remove(d.got) end
            fresh[#fresh + 1] = g
            FT.Debounce("tipsSay", 6, Flush)
        end
        local w = Hash(Key(sender))
        g.who[w] = KnownName(sender) and Plain((sender:gsub("%-.*$", "")), 40) or g.who[w] or true
        g.n = g.n + math.min(1000, math.max(1, tonumber(n) or 1))
        g.last, g.ver, g.src, g.age = time(), ver, SRC[src] and src or "?", tonumber(age) or -1
        return true
    end

    function P.Details(id)
        for _, g in ipairs(DB().got) do
            if g.id == id then
                local names = {}
                for _, v in pairs(g.who) do names[#names + 1] = v == true and "a Wolf user" or v end
                table.sort(names)
                local text = string.format("Wolf tip %s: %s: %s | %s, prices from %s%s | %s | %d times, first %s, last %s", g.id, SAY[g.kind], g.text,
                    g.ver, g.src, g.age >= 0 and " (" .. g.age .. " h old)" or "", table.concat(names, ", "), g.n, date("%b %d %H:%M", g.first), date("%b %d %H:%M", g.last))
                FT.ShowLink("Wolf tip", Who(g) .. ": " .. SAY[g.kind], (text:gsub("|", "·")))
                return text
            end
        end
    end
    -- /wolf tips (the maker's Wolf only: anywhere else it's the window, as any other word)
    function P.Report(rest)
        if not P.IsMaker() then return false end
        local d = DB()
        if rest == "clear" then wipe(d.got); wipe(fresh); FT.Print("Wolf tips emptied.") return end
        for i = #d.got, 1, -1 do if time() - (d.got[i].last or 0) > GOT_DAYS * 86400 then table.remove(d.got, i) end end
        if #d.got == 0 then FT.Print("No Wolf tips: nobody's Wolf has reported a problem.") return end
        table.sort(d.got, function(a, b) return a.last > b.last end)
        FT.Print(string.format("%d Wolf tip%s, newest first (/wolf tips clear empties the list):", #d.got, #d.got == 1 and "" or "s"))
        for i = 1, math.min(12, #d.got) do
            local g = d.got[i]
            FT.Print("  " .. Line(g, 90) .. FT.C("dim", "  ·  " .. FT.Ago(g.last)) .. "  " .. FT.ChatLink("tip", "details", "", g.id))
        end
        wipe(fresh)
    end

    -----------------------------------------------------------------------
    -- The wire
    -----------------------------------------------------------------------
    FT.On("CHAT_MSG_ADDON", function(prefix, text, channel, sender)
        if type(text) ~= "string" or type(sender) ~= "string" then return end
        if prefix ~= PREFIX then
            -- the maker is on (any message of their Wolf): what's waiting goes in a moment, not all Wolfs at once
            if (prefix == "WOLFNET1" or prefix == "WOLFBBD") and maker[Key(sender)] and FT.db and next(DB().out) and Sharing() and not P.IsMaker()
                and not (target and GetTime() - targetAt < 600) then
                target, targetAt = maker[Key(sender)], GetTime()
                C_Timer.After(5 + math.random() * 55, P.Try)
            end
            return
        end
        if channel ~= "WHISPER" then return end
        local kind, proto, id, part, chunk = strsplit("\t", text)
        if proto ~= PROTO or type(id) ~= "string" or not id:match("^%x%x%x%x%x%x%x%x$") then return end
        if kind == "A" then
            -- "got it", from the maker only: crossed off, the next one
            if not (maker[Key(sender)] and FT.db and DB().out[id]) then return end
            DB().out[id], DB().sent[id] = nil, time()
            for k, t in pairs(DB().sent) do if time() - t > AGAIN then DB().sent[k] = nil end end
            target, targetAt = maker[Key(sender)], GetTime()
            C_Timer.After(3, P.Try)
        elseif kind == "T" and FT.db and P.IsMaker() then
            local key = Key(sender)
            local c = count[key]
            if not c or GetTime() - c.at > 3600 then c = { at = GetTime(), n = 0 }; count[key] = c end
            local i, m = tostring(part):match("^(%d)/(%d)$")
            i, m = tonumber(i), tonumber(m)
            if not (chunk and i and i >= 1 and i <= m and m <= 3) or c.n >= 30 then return end -- (30 messages an hour each)
            c.n = c.n + 1
            local slot = key .. id
            local p = parts[slot]
            if not p or p.m ~= m or GetTime() - p.at > 60 then p = { m = m, at = GetTime() }; parts[slot] = p end
            p[i] = chunk
            for k = 1, m do if not p[k] then return end end
            parts[slot] = nil
            if Take(sender, table.concat(p, "", 1, m)) then
                local to = sender:gsub("%-.*$", "")
                C_Timer.After(1, function() Send(table.concat({ "A", PROTO, id }, "\t"), to) end)
            end
        end
    end)
    FT.On("FT_LOGIN", function()
        if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
    end)
    FT.On("FT_READY", function()
        FT.ChatAction("tip", P.Details)
        C_Timer.After(150, P.Check)
        FT.Ticker(PROBE + 5, function() P.Try() end)
    end)
    FT.On("PLAYER_REGEN_ENABLED", function() if #fresh > 0 then FT.Debounce("tipsSay", 6, Flush) end end)
    FT.On("PLAYER_ENTERING_WORLD", function() if #fresh > 0 then FT.Debounce("tipsSay", 6, Flush) end end)
end
