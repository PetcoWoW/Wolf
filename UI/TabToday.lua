-- Wolf: Today, the first page (v0.42). What everything you own is worth and what the last price update did to it;
-- then the calendar and your best moves, and under them In your bags, Your movers and While you were away (each
-- scrolls). Tried first in Wolf Lab.
local ADDON, FT = ...
local UI = FT.UI
local L = FT.L

local T = {}
FT.Tabs.today = T

local built

---------------------------------------------------------------------------
-- Your top 3: the wolf's moves for you (FT.Eye); short of three, today's market fills in (a flip, the best thing to
-- farm, a craft, a disenchant, a vendor deal). Also what the Market page's old overview showed.
---------------------------------------------------------------------------
function FT.TopMoves(n)
    n = n or 3
    local cards, shown = {}, {}
    local okEye, moves = pcall(FT.Eye.Moves, n)
    if okEye then
        for _, m in ipairs(moves or {}) do
            cards[#cards + 1] = { id = m.id, kind = m.kind, label = m.label, gold = m.value or "", what = m.text, tip = m.why,
                amount = type(m.gold) == "number" and m.gold or nil }
            shown[m.id] = true
        end
    end
    local personal = #cards
    local best = {}
    -- (Update 109) a buy past your gold floor isn't a move
    local spend = FT.Spendable()
    for _, d in ipairs(FT.Deals.List() or {}) do
        if (d.cost or 0) <= spend and (not best[d.kind] or d.profit > best[d.kind].profit) then best[d.kind] = d end
    end
    local flip = best.RESELL
    if #cards < n and flip and not shown[flip.id] then
        cards[#cards + 1] = { id = flip.id, kind = "RESELL", label = "FLIP IT", gold = "+" .. FT.Money(math.floor(flip.profit), "gold"), amount = flip.profit,
            what = string.format(L["%s: under its usual price, sells every day"], FT.ItemText(flip.id, 24)), worst = flip.worst }
        shown[flip.id] = true
    end
    local farm = FT.Tabs.signals and FT.Tabs.signals.FarmRows and FT.Tabs.signals.FarmRows(true)
    local f1 = farm and farm[1]
    if #cards < n and f1 and not shown[f1.id] then
        cards[#cards + 1] = { id = f1.id, kind = "FARM", label = "FARM IT", gold = FT.Money(f1.price or 0, "short") .. FT.C("dim", " " .. L["each"]),
            what = string.format(L["%s: sells %s a day"], FT.ItemText(f1.id, 24), FT.Num(math.floor((f1.perDay or 0) + 0.5))),
            tip = string.format(L["One farmer selling a share of each day's sales makes about %s a day from it."], FT.Money(math.floor(f1.yours or 0), "gold")) }
        shown[f1.id] = true
    end
    if #cards < n then
        local crafts = FT.Craft.ProfitCrafts and FT.Craft.ProfitCrafts()
        local c = crafts and crafts[1]
        if c and not shown[c.id] then
            cards[#cards + 1] = { id = c.id, kind = "CRAFT", label = c.mode == "de" and "CRAFT + DE" or "CRAFT IT",
                gold = "+" .. FT.Money(math.floor(c.profit), "gold"), amount = c.profit, what = string.format(L["%s: %s"], FT.ItemText(c.id, 24), L[c.recipe.prof or "?"]) }
            shown[c.id] = true
        end
    end
    if #cards < n then
        local de = FT.Enchant and FT.Enchant.Deals()
        local d
        for _, x in ipairs(de or {}) do if (x.cost or x.price or 0) <= spend then d = x break end end
        if d and not shown[d.id] then
            cards[#cards + 1] = { id = d.id, kind = "DE", label = "DE IT", gold = "+" .. FT.Money(math.floor(d.profit), "gold"),
                what = string.format(L["%s: buy it, disenchant it"], FT.ItemText(d.id, 24)) }
            shown[d.id] = true
        end
    end
    if #cards < n and best.VENDOR and not shown[best.VENDOR.id] then
        cards[#cards + 1] = { id = best.VENDOR.id, kind = "VENDOR", label = "VENDOR IT", gold = "+" .. FT.Money(math.floor(best.VENDOR.profit), "gold"),
            what = string.format(L["%s: a vendor pays more than it costs"], FT.ItemText(best.VENDOR.id, 24)) }
    end
    return cards, personal > 0, personal
end

-- (Update 85, the art pass) each panel's title with one small game icon beside it, and a thin gold rule under it
local ICONS = { bags = "Interface\\Icons\\INV_Misc_Bag_08", purse = "Interface\\Icons\\INV_Misc_Coin_02",
    moves = "Interface\\Icons\\INV_Misc_Map_01", mail = "Interface\\Icons\\INV_Letter_15", loot = "Interface\\Icons\\INV_Misc_Gem_Pearl_04",
    cal = "Interface\\Icons\\INV_Misc_Note_01", road = "Interface\\Icons\\Ability_Hunter_Pathfinding" }
T.ICONS = ICONS
local function TitleIcon(b, icon)
    b.ticon = b:CreateTexture(nil, "ARTWORK")
    b.ticon:SetSize(14, 14)
    b.ticon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.ticon:SetPoint("TOPLEFT", 12, -10)
    b.ticon:SetTexture(icon or ICONS.bags)
    b.title:ClearAllPoints()
    b.title:SetPoint("LEFT", b.ticon, "RIGHT", 7, 0)
    b.rule = UI.Tex(b, "BORDER", "line", 0.5)
    b.rule:SetHeight(1)
    b.rule:SetPoint("TOPLEFT", 8, -31)
    b.rule:SetPoint("TOPRIGHT", -8, -31)
    function b:SetIcon(i) self.ticon:SetTexture(i) end
end
T.TitleIcon = TitleIcon


---------------------------------------------------------------------------
-- Today's moves, from the brain (the page itself is at the end)
---------------------------------------------------------------------------


-- (Update 74, the methods study) a cooldown of yours that's ready and pays: the closest thing to free gold
local function Cooldown()
    local list = FT.Craft and FT.Craft.ReadyCooldowns and FT.Craft.ReadyCooldowns() or {}
    local x = list[1]
    if not x then return nil end
    local r = x.recipe
    return { id = r.output, kind = "CRAFT", label = L["CRAFT IT"], gold = "+" .. FT.Money(math.floor(x.profit), "short"), amount = 1e8, from = "cooldown",
        what = string.format(L["%s's %s is ready: about +%s"], x.who, L[x.name] or x.name, FT.Money(math.floor(x.profit), "short")),
        tip = string.format(L["A cooldown craft: once every %s, so each one counts. What it makes sells for more than its materials at today's prices."],
            x.days >= 1.5 and string.format(L["%d days"], math.floor(x.days + 0.5)) or L["day"]) }
end
T.Cooldown = Cooldown

-- (Update 74) a Waylaid Crate in your bags (WoW Forever): what fills it, what that costs now, the Favor it brings
local function Crate()
    if not FT.CrateNamed then return nil end
    for id, h in pairs(FT.Port and FT.Port.Holdings and FT.Port.Holdings() or {}) do
        local c = FT.CrateNamed(FT.Name(id))
        if c then
            local have = FT.Port.Count(c[3]) or 0
            local price = FT.Price(c[3])
            local need = math.max(0, c[4] - have)
            local cost = price and need * price or nil
            return { id = c[3], kind = "FARM", label = L["FILL IT"], gold = string.format(L["%d Favor"], c[5]), amount = 5e7,
                what = need == 0 and string.format(L["Your Waylaid Crate (%s): you have the %d %s, hand it in for %d Merchant's Favor"], L[c[1]], c[4], FT.ItemText(c[3], 20), c[5])
                    or string.format(L["Your Waylaid Crate (%s): %d %s fills it%s, for %d Merchant's Favor"], L[c[1]], c[4], FT.ItemText(c[3], 20),
                        cost and string.format(L[", about %s to buy"], FT.Money(math.floor(cost), "short")) or "", c[5]),
                tip = L["Waylaid Crates drop in the world: fill one with its bundle and hand it in at your faction's supply depot for Merchant's Favor and reputation."] }
        end
    end
    return nil
end
T.Crate = Crate

-- (v0.51) what to post tonight: what you hold that sells best in the next few hours (its price by the hour)
local function PostTonight()
    local now = tonumber(date("%H")) or 0
    local best
    for _, r in ipairs(FT.Port and FT.Port.Rows and (FT.Port.Rows()) or {}) do
        if r.value and r.value >= 10000 and r.signal ~= "HOLD" then
            local w = FT.WhenSummary and FT.WhenSummary(r.id)
            local at = w and (w.timed and w.sellAt or w.busyAt)
            if at then
                local wait = (at - now) % 24
                if wait >= 1 and wait <= 6 and (not best or r.value > best.r.value) then best = { r = r, w = w, at = at } end
            end
        end
    end
    if not best then return nil end
    local w = best.w
    return { id = best.r.id, kind = "SELL", label = L["POST"], gold = FT.Money(math.floor(best.r.value), "gold"), amount = best.r.value,
        what = string.format(L["%s: post before %s, it sells best %s"], FT.ItemText(best.r.id, 22), date("%I%p", time() + ((best.at - now) % 24) * 3600):gsub("^0", ""):lower(),
            w.timed and w.sell or w.busy),
        tip = L["From its price by the hour: post a little before its best hours."] }
end

T.PostTonight = PostTonight

-- (Update 80) crates filling again (their empty crates up a quarter this week): the cheapest fill with the most room
local function CrateBuzz()
    local CR = FT.Crates
    if not (CR and CR.SignalOn()) then return nil end
    for _, r in ipairs(CR.Rows()) do
        if r.signal and r.gap and r.gap >= 0.3 and r.cheapest then
            -- (Update 128, Jay: crates "room to rise +934%" read as a forecast) what's happening, not how far it could go:
            -- the crates' own week, and what a Favor costs with the cheapest fill
            return { id = r.cheapest.id, kind = "BUY", label = L["CRATES"],
                gold = r.buzz and ("+" .. math.floor(r.buzz * 100 + 0.5) .. "%") or "", amount = 4e7,
                what = string.format(L["Empty crates are up this week. %s fills %s for %s a Favor."], FT.ItemText(r.cheapest.id, 20), L[r.name],
                    FT.Money(math.floor(r.perFavor or 0), "short")),
                tip = L["Empty Waylaid Crates are up this week: players are filling them, and they buy each crate's cheapest bundle. Make gold > Crates has every crate."] }
        end
    end
    return nil
end
T.CrateBuzz = CrateBuzz

-- (Update 82) a recipe nobody could learn has been found: its materials just got a buyer (Intel, Extra\Logic13.lua)
local function RecipeFound()
    local I = FT.Intel
    if not (I and I.On("bets")) then return nil end
    for _, f in ipairs(I.NewlyFound()) do
        local r = f.r
        local mat, held = nil, 0
        for _, rg in ipairs(r.reagents or {}) do
            local n = FT.Port and FT.Port.Count(rg.itemID) or 0
            if rg.itemID and not (FT.VendorItem and FT.VendorItem(rg.itemID)) and (not mat or n > held) then mat, held = rg.itemID, n end
        end
        if mat then
            return { id = mat, kind = "BUY", label = L["RECIPE FOUND"], gold = "", amount = 5e7,
                what = string.format(held > 0 and L["%s can be made now: your %s just got a buyer"] or L["%s can be made now: %s just got a buyer"],
                    FT.ItemText(r.output, 22), FT.ItemText(mat, 20)),
                tip = f.how == "learned" and L["One of your characters learned it."] or f.how == "feed" and L["It turned up on the auction house (the price feed)."]
                    or L["It turned up in your auction house scan."] }
        end
    end
    return nil
end
T.RecipeFound = RecipeFound

-- (Update 96) about how long a move takes at the auction house or out in the world, said on its card: busy players weigh
-- gold against their evening. A move's own estimate (mins), else its kind's
local MINUTES = { SELL = 5, POST = 5, UNDERCUT = 3, RESELL = 5, BUY = 5, VENDOR = 5, DE = 10, CRAFT = 10, FARM = 60 }
function T.Minutes(x)
    if not x then return nil end
    local m = x.mins
    if not m then
        local label = x.label and tostring(x.label):upper() or ""
        m = (label == "UNDERCUT" and MINUTES.UNDERCUT) or (label == "POST" and MINUTES.POST) or MINUTES[x.kind or ""]
    end
    if not m then return nil end
    if m >= 60 then return L["an hour"] end
    return string.format(L["%d min"], m)
end

-- (Update 96, Jay: "your average WoW player... they're used to buying gold, not earning it") the first step, and the
-- safest: what's in your bags, sold where it pays. What the auction house pays clearly more for than a vendor (half
-- again, after its cut), at the pace it sells (two days of sales at most), and not something Wolf says to keep. No
-- risk: it's gold from what you already have
local function SellSmart()
    local inv = FT.charKey and FT.db and FT.db.inv and FT.db.inv[FT.charKey]
    local bags = inv and inv.bags
    if type(bags) ~= "table" then return nil end
    local cut = FT.Cut()
    local ah, vendor, rows = 0, 0, {}
    for id, n in pairs(bags) do
        if type(id) == "number" and type(n) == "number" and n > 0 and (not FT.Tradeable or FT.Tradeable(id)) then
            local s = FT.An.Stats(id)
            local p = s and (s.listAt or s.price)
            local rate = FT.Sales.Rate(id)
            local perDay = rate and rate.perDay or 0
            local v = FT.SellPriceKnown(id) or 0
            local call = FT.Call(id)
            local keep = call and FT.Verdict(call.kind) == "HOLD"
            if p and perDay >= 1 and not keep and p * (1 - cut) >= math.max(v * 1.5, v + 100) then
                local q = math.min(n, math.max(1, math.floor(perDay * 2 + 0.5)))
                local net = p * (1 - cut) * q
                ah, vendor = ah + net, vendor + v * q
                rows[#rows + 1] = { id = id, net = net }
            end
        end
    end
    if #rows == 0 or ah - vendor < 10000 then return nil end -- (under a gold more than a vendor: not worth the trip)
    table.sort(rows, function(a, b) return a.net > b.net end)
    local names = {}
    for i = 1, math.min(3, #rows) do names[#names + 1] = FT.ItemText(rows[i].id, 16) end
    return { id = rows[1].id, kind = "SELL", label = L["SELL SMART"], mins = 3 + 2 * math.min(#rows, 10), amount = 3e9,
        -- (Update 130: the gold is the number alone; where it's paid, in the line)
        gold = FT.Money(math.floor(ah), "gold"),
        what = string.format(L["The auction house pays this, a vendor %s. Post these first: %s"], FT.Money(math.floor(vendor), "gold"), table.concat(names, ", ")),
        tip = L["What's in your bags that the auction house pays clearly more for than a vendor, at the pace it sells. No risk: it's gold from what you already have. Click: what to sell and at what price."],
        click = function() FT.Show("sell") end, sellSmart = { ah = ah, vendor = vendor, n = #rows } }
end
T.SellSmart = SellSmart


-- (Update 85, Jay) Today on a leveling alt (Extra\UI6.lua: FT.CharGold): nil on your main, a bank alt or an alt at
-- the level cap - those keep the usual Today
function T.Alt()
    -- (89.5, Jay: "the main should just be the default... for everybody") with the book, one Today for all
    if FT.Book and FT.Book.Mode then return FT.Book.Mode() == "level" end
    local CG = FT.CharGold
    return CG and CG.Leveling and CG.Leveling() or false
end

-- (v0.68) today's best move, once a day in chat (a while after login, when the prices are in): the first of Your
-- best moves, so it's there without opening Wolf
local function SayTodaysMove()
    if not FT.db or FT.db.moveSaid == FT.Day() then return end
    -- the first one to do (your best asset is a fact, not a move), worth a gold or more
    local ok, cards = pcall(MoveCards)
    local m
    for _, c in ipairs(ok and cards or {}) do
        if c.amount and c.amount >= 10000 then m = c break end
    end
    if not m then return end
    if FT.ChatAction then FT.ChatAction("today", function() FT.Show("today") end) end
    local what = (m.what or FT.ItemText(m.id) or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local day = FT.Day()
    FT.Say(4, string.format(L["Today's best move: %s%s"], (m.label and (FT.C("accent", m.label) .. " ") or "") .. what,
        m.gold and m.gold ~= "" and (" (" .. m.gold .. ")") or "")
        .. "  " .. (FT.ChatLink and FT.ChatLink("today", L["See all"], "") or ""), function() FT.db.moveSaid = day end)
end
T.SayTodaysMove = SayTodaysMove
FT.LoginOffer(function() SayTodaysMove() end)


-- (Update 74) Your first flip: for someone who has never sold through Wolf - one small, safe flip on a fast seller,
-- four steps (the first already done), and gone for good after the first sale. Picked once, kept.
local FLIP_QTY = 5
local function EverSold()
    for _, e in ipairs(FT.Journal and FT.Journal.Events() or {}) do if e.k == "S" then return true end end
    return false
end
function T.FirstFlipPick()
    local best, bestV
    local cut = FT.Cut()
    for _, r in ipairs(FT.Market.Rows() or {}) do
        local p = r.price
        if p and p >= 2000 and p <= 50000 then
            local rate = FT.Sales.Rate(r.id)
            if rate and (rate.perDay or 0) >= 20 and not FT.VendorSkip(r.id, p) then
                local st = FT.An.Stats(r.id)
                local usual = st.avg or st.fair
                if usual and usual > 0 and p <= usual and not st.sinking and not st.pumped then
                    local post = math.floor(usual)
                    local gain = post * (1 - cut) - p
                    if gain > 0 then
                        local v = gain * math.min(rate.perDay, 200)
                        if not bestV or v > bestV then best, bestV = { id = r.id, buyAt = p, postAt = post, gain = gain }, v end
                    end
                end
            end
        end
    end
    return best
end
function T.FirstFlip()
    if not FT.db then return nil end
    local ff = FT.db.firstFlip
    if ff and ff.done then return nil end
    if not ff and EverSold() then FT.db.firstFlip = { done = true } return nil end
    if not ff or not ff.id then
        local pick = T.FirstFlipPick()
        if not pick then return nil end
        ff = { id = pick.id, qty = FLIP_QTY, buyAt = pick.buyAt, postAt = pick.postAt, t = time() }
        FT.db.firstFlip = ff
    end
    -- where it stands: bought, posted, sold
    local bought, sold, income = (FT.Port.Count(ff.id) or 0) > 0, false, 0
    for _, e in ipairs(FT.Journal and FT.Journal.Events() or {}) do
        if e.t >= ff.t and e.id == ff.id then
            if e.k == "B" then bought = true end
            if e.k == "S" then sold, income = true, income + (e.v or 0) end
        end
    end
    local mine = FT.Owned and FT.Owned.Mine and FT.Owned.Mine(ff.id)
    local posted = sold or (mine and (mine.qty or 0) > 0) or false
    if sold then ff.done, ff.income = true, income end
    return ff, bought or posted, posted, sold
end

---------------------------------------------------------------------------
-- (Update 109, the Trust update. Jay: "I really don't like the full list of stuff... keep it simple") Today in three
-- parts: your money (the strip at the top), what happened while you were away, and what I'd do tonight - only what's
-- worth your time, and some days that's nothing (no filler). The old middle (the book, the calendar, your first flip)
-- and In your bags stay built for whoever calls them, hidden.
---------------------------------------------------------------------------
local TONIGHT = 4          -- moves at most
local WORTH_IT = 100000    -- a market move that isn't yours (a flip, a farm, a craft...) only from 10g
local SURE_WORD = { sure = "Sure", likely = "Likely", guess = "Long shot" }

-- how sure Wolf is of its call on an item, in plain words (nil: no call)
function T.Sure(id)
    local ok, c = pcall(FT.Call, id)
    return ok and c and c.conf and L[SURE_WORD[c.conf] or "Likely"] or nil
end

-- what I'd do tonight: your own moves (the wolf's for you, a cooldown, a crate, what's in your bags, what to post
-- tonight), then the market's only where it pays 10g or more; under the drawdown guard no new buys
function T.Tonight()
    local okTop, cards, _, personal = pcall(FT.TopMoves, 8)
    if not okTop then cards, personal = {}, 0 end
    local out, seen = {}, {}
    local function Add(x)
        if x and not (x.id and seen[x.id]) and #out < TONIGHT then
            out[#out + 1] = x
            if x.id then seen[x.id] = true end
        end
    end
    -- (Update 114, Jay: "It says recipe found. I don't know what that even means") the recipe-found card is gone
    for _, x in ipairs({ SellSmart() or false, Cooldown() or false, Crate() or false,
        CrateBuzz() or false, PostTonight() or false }) do
        if x then Add(x) end
    end
    for i, x in ipairs(cards or {}) do
        if i <= (personal or 0) or (x.amount or 0) >= WORTH_IT then Add(x) end
    end
    if FT.Fund and FT.Fund.Paused and FT.Fund.Paused() then
        local BUYS = { BUY = true, RESELL = true, DE = true, VENDOR = true }
        for i = #out, 1, -1 do if BUYS[out[i].kind or ""] then table.remove(out, i) end end
    end
    for _, x in ipairs(out) do
        if x.sure == nil and x.id then x.sure = T.Sure(x.id) or false end
    end
    return out
end



-- the cases (crafting the spread, selling raid stock at the right time) as tonight's moves: the lab's winners first
-- the character you're on, by name
function T.MyName()
    local c = FT.db and FT.db.chars and FT.charKey and FT.db.chars[FT.charKey]
    return c and c.name or (UnitName and UnitName("player")) or nil
end



-- a time of day, plainly: "3 pm", "11:30 am"
local function Clock(t)
    local h, m = tonumber(date("%H", t)), tonumber(date("%M", t))
    local ap = h >= 12 and L["pm"] or L["am"]
    h = h % 12; if h == 0 then h = 12 end
    return m == 0 and string.format("%d %s", h, ap) or string.format("%d:%02d %s", h, m, ap)
end
T.Clock = Clock


-- (Update 113) the news: this week's Intel that moves prices (rule changes, what's coming, discoveries, recipes
-- found), newest first; what it touches, and how each has moved since the day it came out
local NEWS_KINDS = { rule = true, coming = true, discovery = true, recipe = true }
function T.NewsRows(days)
    local I = FT.Intel
    if not (I and I.On("intel")) then return {} end
    local today, out = FT.Day(), {}
    for _, e in ipairs(I.Entries()) do
        local seen = I.DayOf(e.seen)
        if NEWS_KINDS[e.kind or ""] and not e.shift and seen and seen >= today - (days or 7) and (e.kind ~= "recipe" or e.status == "found") then
            out[#out + 1] = { e = e, seen = seen, w = (tonumber(e.strength) or 1) * I.Trust(e.src) }
        end
    end
    table.sort(out, function(a, b) if a.seen ~= b.seen then return a.seen > b.seen end return a.w > b.w end)
    return out
end

-- a story's headline: its own short title (the news run writes one), else the start of its text, cut at a word
function T.Headline(e)
    local h = type(e.title) == "string" and e.title or nil
    if not h then
        local text = type(e.text) == "string" and e.text or ""
        local colon = text:find(":", 1, true)
        if colon and colon <= 32 then text = text:sub(colon + 1) end
        text = text:gsub("^%s+", "")
        h = text:match("^(.-)[%.;%(]") or text
    end
    if #h > 60 then h = h:sub(1, 58):gsub("%s+%S*$", "") .. "..." end
    return h
end

-- (Update 130, Jay's picks M1 and E2) the week's news: the story that moved prices most leads, its moves shown big;
-- the others are a line each, their moves as small pills. A click opens a story in place - what it said, each item it
-- moved (then and now, how much you hold, Wolf's call), its source to copy - and Close folds it back.


-- (Update 117, Jay: "Everything should be connected") Today's cards are the brain's best moves: the same scored list
-- as Make gold's Best right now (FT.Best), this character's, the top three - one brain, so the two pages agree
local CARD = { READY = { "CRAFT", "READY", "Make it" }, CRAFT = { "CRAFT", "CRAFT IT", "Make it" }, SELL = { "SELL", "SELL", "Sell it" },
    FLIP = { "BUY", "FLIP IT", "Show me" }, HOLD = { "BUY", "HOLD", "Show me" }, BUY = { "BUY", "BUY", "Show me" }, FARM = { "FARM", "FARM", "Show me" },
    KEEP = { "HOLD", "KEEP IT", "Show me" }, WARN = { "SELL", "FALLING", "Show me" } }
function T.BestMoves(n)
    local out = {}
    for _, x in ipairs(FT.Best and FT.Best.Rows() or {}) do
        if #out >= n then break end
        if not x.pointer then
            local c = CARD[x.kind] or CARD.BUY
            local item = x.id and FT.ItemText(x.id, 30) or nil
            out[#out + 1] = { id = x.id, kind = c[1], label = L[c[2]], best = x, case = x.case, amount = x.score,
                name = (x.kind == "READY" or not item) and x.title or item,
                price = (x.kind == "READY" or not item) and nil or x.title,
                what = (x.reasons and x.reasons[1]) and table.concat(x.reasons, ". ") or x.why,
                -- (Update 132.1) a warning about what you hold says what it's worth now, not a "+" like a gain
                gold = x.kind == "WARN" and (FT.C("muted", L["worth"] .. " ") .. FT.C("text", FT.Money(math.floor(x.shown or x.gold or 0), "short")))
                    or ("+" .. FT.Money(math.floor(x.shown or x.gold or 0), "short")), warn = x.kind == "WARN" or nil, go = L[c[3]], mins = x.mins,
                sure = L[x.sure or "maybe"],
                click = x.click or (x.case and x.case.recipe and FT.Make and FT.Make.Open and function() FT.Make.Open(x.case.recipe) end) or nil,
                -- (Update 134) the row's own words: a title, one reason, what it's worth now (a warning) or brings
                head = x.head or x.title, short = x.short, worth = x.worth, raw = x.shown or x.gold, tag = c[2] }
        end
    end
    -- an alt's better craft: the line under the cards
    T.altMove = nil
    local me = T.MyName()
    for _, c in ipairs(FT.Cases and FT.Cases.Crafts() or {}) do
        if me and c.recipe and c.recipe.knownBy and not c.recipe.knownBy[me] then T.altMove = c break end
    end
    return out
end

-- (v0.52) while you were away: what your auction mail said since you last played (sold, came back, bought);
-- the total sold for the title
local awayFrom
FT.On("FT_READY", function()
    local last = FT.db and FT.db.lastSeen
    awayFrom = (last and last > time() - 14 * 86400) and last or (time() - 86400)
    -- remembered as you play (a crash keeps the last), so next time knows when you left
    FT.Ticker(300, function() FT.db.lastSeen = time() end)
end)
FT.On("PLAYER_LOGOUT", function() if FT.db then FT.db.lastSeen = time() end end)

-- what this character carries, priced, the most valuable first, with what to do with each
-- (Update 83) what in your bags wants doing (sell it, sell some down, take a profit, vendor it): the rest is kept and
-- only counts in the total
local function BagRows()
    local out, total, kept = {}, 0, 0
    local inv = FT.charKey and FT.db.inv and FT.db.inv[FT.charKey]
    for id, n in pairs(inv and inv.bags or {}) do
        if type(id) == "number" and type(n) == "number" and n > 0 then
            local s = FT.An.Stats(id)
            if s.price then
                local signal, strength, reason, label = FT.Port.HeldCall(id, s)
                local v = s.price * n
                local verb = FT.Verdict(label or signal)
                if verb == "SELL" or verb == "CRAFT" then
                    out[#out + 1] = { id = id, qty = n, value = v, signal = signal, strength = strength, reason = reason, label = label }
                elseif not FT.Tradeable or FT.Tradeable(id) then
                    kept = kept + 1
                end
                total = total + v
            end
        end
    end
    table.sort(out, function(a, b) return a.value > b.value end)
    return out, total, kept
end
T.BagRows = BagRows

-- (v0.63) the last day's change, split: what the prices did (each update's move) and what you did (the rest: what
-- you picked up, made, bought, spent). nil until there are two readings.
local function Split()
    local list = FT.Port.Snaps()
    local n = #list
    local played = FT.Port.Played()
    -- (one reading so far: no price move yet, what you did today is all of it)
    if n < 2 then if played ~= 0 then return 0, played end return nil end
    local now, from = list[n], 1
    for i = n - 1, 1, -1 do
        from = i
        if now.t - list[i].t >= 20 * 3600 then break end
    end
    local prices = 0
    for i = from + 1, n do prices = prices + (list[i].move or 0) end
    local you = (now.v - list[from].v) - prices
    if prices == 0 and you == 0 then you = played end
    return prices, you
end
T.Split = Split

-- (Update 74) what sold today (the mail read): the reward, said quietly on the gold line
local function SoldToday()
    local from = FT.DayStart and FT.DayStart(FT.Day()) or (time() - 86400)
    local n, v = 0, 0
    for _, e in ipairs(FT.Journal and FT.Journal.Events() or {}) do
        if e.k == "S" and e.t >= from then n, v = n + (e.q or 1), v + (e.v or 0) end
    end
    return n, v
end
T.SoldToday = SoldToday


---------------------------------------------------------------------------
-- (Update 134) The page: Jay's signed picture of C2, built fresh (the old Today - its tiles, the calendar, the bags,
-- the book, the first flip, the news tile, the money card's parts - is in tools/archive/update-134, not hidden). Two
-- panels: your money as one line, then Right now with your moves inside it (Extra/UI19.lua builds both).
---------------------------------------------------------------------------
function T.Build(p)
    T.page = p
    T.BuildPage(p)
    built = true
end

function T.Refresh()
    if not built then return end
    T.FillPage()
end
T.OnShow = T.Refresh
T.FillWorth = function() if built and T.FillMoneyLine then return T.FillMoneyLine() end end

function T.OnItems() if built and T.moveRows then T.FillMoves2() end end

local function IfShown() if built and T.page:IsVisible() then T.Refresh() end end
FT.On("FT_WORTH_CHANGED", function() if built and T.page:IsVisible() then T.FillWorth() end end)
FT.On("PLAYER_MONEY", function() if built and T.page:IsVisible() then FT.Debounce("todayWorth", 1, T.FillWorth) end end)
for _, ev in ipairs({ "FT_DEALS_READY", "FT_CRAFTS_READY", "FT_MOVERS_READY", "FT_OWNED_CHANGED", "FT_MARKET_READY" }) do
    FT.On(ev, function() FT.Debounce("todayPage", 1, IfShown) end)
end
FT.On("FT_INVENTORY_CHANGED", function() FT.Debounce("todayPage", 1, IfShown) end)
