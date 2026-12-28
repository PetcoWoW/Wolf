-- Wolf: minimap button, the button on the auction house, item tooltip lines.
local ADDON, FT = ...
local UI = FT.UI
local L = FT.L

local ICON = FT.LOGO

---------------------------------------------------------------------------
-- Minimap button (and a launcher for broker bars when one is loaded)
---------------------------------------------------------------------------
local mb

-- on the minimap's rim at its saved angle (degrees from the right, counterclockwise; 205: lower left)
local function PlaceMinimap()
    local angle = math.rad(FT.S.minimapAngle or 205)
    local rim = (Minimap:GetWidth() or 140) / 2 + 8
    mb:ClearAllPoints()
    mb:SetPoint("CENTER", Minimap, "CENTER", rim * math.cos(angle), rim * math.sin(angle))
end

-- dragged: the angle from the minimap's middle to the cursor
local function FollowCursor()
    local cx, cy = Minimap:GetCenter()
    local x, y = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    FT.S.minimapAngle = math.deg(math.atan2(y / scale - cy, x / scale - cx))
    PlaceMinimap()
end

-- the last scan, in a tooltip's grey
local function ScanLine(tt)
    local last = FT.Hist.LastScan()
    tt:AddLine(L["Scan"] .. ": " .. (last and FT.Ago(last) or L["never"]), 0.6, 0.64, 0.7)
end

local function MinimapTooltip(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("|cfff0b90bWolf|r")
    ScanLine(GameTooltip)
    GameTooltip:AddLine(" ")
    local s = FT.Session.Current()
    if s then
        local sum = FT.Session.Summary(s)
        GameTooltip:AddLine(string.format(s.auto and L["Farming (by itself): %s, %s an hour"] or L["Session: %s, %s an hour"], FT.Money(math.floor(sum.worth), "short"),
            sum.perHour and FT.Money(math.floor(sum.perHour), "short") or "..."), 0.05, 0.8, 0.5)
    end
    local fresh, newer = FT.Alerts()
    if fresh then GameTooltip:AddLine(L["Newer prices are waiting: /reload loads them."], 0.12, 1, 0.12, true) end
    if newer then
        local C = FT.Companion
        GameTooltip:AddLine((string.format((C and C.Updates()) and (C.Pending() and L["Wolf v%s is ready: it goes in when you restart the game."] or L["Wolf v%s is ready: /reload loads it."])
            or L["Wolf v%s is out: update it in the CurseForge app or WowUp."], newer):gsub("Wolf v%S+", "Wolf " .. FT.UpdateName(newer))), 1, 0.82, 0, true)
    end
    if fresh or newer then GameTooltip:AddLine(" ") end
    for _, line in ipairs({ L["Click: open / close the window"],
        s and (FT.Session.OnScreen(s) and L["Right-click: hide the tracker"] or L["Right-click: show the tracker"]) or L["Right-click: start a session"],
        L["Drag: move"] }) do
        GameTooltip:AddLine(line, 0.8, 0.8, 0.8)
    end
    GameTooltip:Show()
end

local menu, menuBlock -- the right-click menu and the click-anywhere-to-close layer under it

-- (Update 168, Jay: "you used to be able to right click on the wolf minimap icon... it would just allow you to open up
-- the actual tracker") a right-click on the minimap button: the tracker, nothing else - on screen or off when a session
-- runs (stop and pause are on the tracker), a session started when none does. No menu: fresh prices and a newer Wolf
-- are the button's glow and its tooltip (/reload loads them); enchanting customers are on Craft > Enchanting.
function FT.MinimapRight()
    local S = FT.Session
    if S.Current() then S.SetOnScreen(not S.OnScreen()) else S.Start() end
end

-- (v0.57) what's waiting, quietly: newer prices on disk (green ring), a newer Wolf (gold ring); nothing else
function FT.Alerts()
    local fresh = FT.Companion and FT.Companion.FreshReady() or false
    local newer = FT.Ver and FT.Ver.Outdated and FT.Ver.Outdated() or nil
    return fresh, newer
end
function FT.UpdateMinimapLive()
    if not (mb and mb.live) then return end
    local S = FT.Session
    local s = S and S.Current()
    mb.live:SetShown(s ~= nil and not S.OnScreen(s))
end
FT.On("FT_SESSION_CHANGED", function() FT.UpdateMinimapLive() end)
function FT.UpdateMinimapDot()
    FT.UpdateMinimapLive()
    if not (mb and mb.ring) then return end
    local fresh, newer = FT.Alerts()
    local on = fresh or newer ~= nil
    mb.ring:SetShown(on)
    -- (Update 85, Dane) tinted, never filled: SetColorTexture swapped the soft glow for a solid square
    local c = UI.C[fresh and "up" or "accent"] or UI.C.accent
    mb.ring:SetVertexColor(c[1], c[2], c[3], 1)
    if mb.breathe then
        if on and not mb.breathe:IsPlaying() then mb.breathe:Play() elseif not on then mb.breathe:Stop() end
    end
end

-- items: { { label, fn, color } or { "-" } }
function FT.ShowMenu(anchor, given)
    UI.ResolveFont()
    if not menuBlock then
        menuBlock = CreateFrame("Button", nil, UIParent)
        menuBlock:SetAllPoints(UIParent)
        menuBlock:SetFrameStrata("FULLSCREEN_DIALOG")
        menuBlock:RegisterForClicks("AnyUp")
        menuBlock:SetScript("OnClick", function() menu:Hide(); menuBlock:Hide() end)
        menu = CreateFrame("Frame", nil, UIParent)
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu:SetFrameLevel(menuBlock:GetFrameLevel() + 5)
        menu:SetClampedToScreen(true)
        UI.Skin(menu, "popup", "bg2")
        menu.rows = {}
        tinsert(UISpecialFrames, "WolfOfBootyBayMenu")
    end
    local items = given or {}
    if #items == 0 then return end
    local y, w = -6, 170
    for i, it in ipairs(items) do
        local row = menu.rows[i]
        if not row then
            row = CreateFrame("Button", nil, menu)
            row.hl = UI.RoundTex(row, "BACKGROUND", "hl", 1)
            row.hl:SetAllPoints()
            row.hl:Hide()
            row.text = UI.Text(row, 12, "text")
            row.text:SetPoint("LEFT", 10, 0)
            row.line = UI.HLine(row, "line")
            row.line:SetPoint("LEFT", 8, 0)
            row.line:SetPoint("RIGHT", -8, 0)
            row:SetScript("OnEnter", function(self) if self.fn then self.hl:Show() end end)
            row:SetScript("OnLeave", function(self) self.hl:Hide() end)
            row:SetScript("OnClick", function(self)
                menu:Hide()
                menuBlock:Hide()
                if self.fn then self.fn() end
            end)
            menu.rows[i] = row
        end
        local sep = it[1] == "-"
        row:SetHeight(sep and 9 or 22)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 4, y)
        row:SetPoint("RIGHT", menu, "RIGHT", -4, 0)
        row.fn = not sep and it[2] or nil
        row:EnableMouse(row.fn ~= nil)
        row.text:SetShown(not sep)
        row.line:SetShown(sep)
        if not sep then
            row.text:SetText(it[1])
            UI.SetTextColor(row.text, it[3] or "text")
            w = math.max(w, math.ceil(row.text:GetStringWidth()) + 30)
        end
        row:Show()
        y = y - row:GetHeight()
    end
    for i = #items + 1, #menu.rows do menu.rows[i]:Hide() end
    menu:SetSize(w, -y + 6)
    menu:ClearAllPoints()
    local x, cy = GetCursorPosition()
    local sc = UIParent:GetEffectiveScale()
    menu:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", x / sc, cy / sc)
    menuBlock:Show()
    menu:Show()
end

-- a square of art on the button, centred or at a corner
local GLOW = "Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight"
local function Art(button, layer, file, size, point)
    local t = button:CreateTexture(nil, layer)
    t:SetSize(size, size)
    t:SetTexture(file)
    t:SetPoint(point)
    return t
end

local function BuildMinimap()
    mb = CreateFrame("Button", "WolfOfBootyBayMinimapButton", Minimap)
    mb:SetSize(31, 31)
    mb:SetFrameStrata("MEDIUM")
    mb:SetFrameLevel(8)
    mb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    mb:RegisterForDrag("LeftButton")
    mb:SetHighlightTexture(GLOW)
    Art(mb, "BACKGROUND", "Interface\\Minimap\\UI-Minimap-Background", 22, "CENTER")
    -- (Update 70) what's waiting: a soft round glow around the wolf, kept inside the button's own circle, breathing
    -- slowly - green: newer prices, /reload; gold: a newer Wolf. (The ring before showed as a square on Forever:
    -- its round mask isn't in this game's files.) The minimap button's own hover glow, tinted and added on.
    mb.ring = Art(mb, "BORDER", GLOW, 36, "CENTER")
    mb.ring:SetBlendMode("ADD")
    mb.ring:Hide()
    local breathe = mb.ring:CreateAnimationGroup()
    breathe:SetLooping("BOUNCE")
    local fade = breathe:CreateAnimation("Alpha")
    fade:SetFromAlpha(0.2)
    fade:SetToAlpha(0.6)
    fade:SetDuration(2.2)
    fade:SetSmoothing("IN_OUT")
    mb.breathe = breathe
    local icon = Art(mb, "ARTWORK", ICON, 20, "CENTER")
    -- (Update 168) a session running with its tracker put away: a small green dot on the button
    mb.live = UI.Dot(mb, 7, "up", 1, "OVERLAY")
    mb.live:SetPoint("BOTTOMRIGHT", -7, 7)
    mb.live:Hide()
    -- (Update 85) the round mask from the minimap's own files (TempPortraitAlphaMask isn't in Forever's)
    if icon.SetMask then icon:SetMask("Interface\\Minimap\\UI-Minimap-Background") end
    Art(mb, "OVERLAY", "Interface\\Minimap\\MiniMap-TrackingBorder", 52, "TOPLEFT")
    FT.Ticker(60, FT.UpdateMinimapDot)
    FT.On("FT_NEWER_VERSION", FT.UpdateMinimapDot)
    C_Timer.After(5, FT.UpdateMinimapDot)
    -- a click: the window; right-click: the tracker (Update 168: FT.MinimapRight)
    mb:SetScript("OnClick", function(self, button)
        if button ~= "RightButton" then FT.Toggle() return end
        FT.MinimapRight()
    end)
    -- (Update 85.4: FT.Safe - an error stops it instead of repeating every frame)
    mb:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", FT.Safe(FollowCursor)) end)
    mb:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    UI.Hover(mb, MinimapTooltip)
end

function FT.UpdateMinimap()
    if not FT.S.minimap then
        if mb then mb:Hide() end
        return
    end
    if not mb then BuildMinimap() end
    PlaceMinimap()
    mb:Show()
end

local function MakeBroker()
    local ldb = LibStub and LibStub("LibDataBroker-1.1", true)
    if not (ldb and ldb.NewDataObject) then return end
    ldb:NewDataObject("Wolf", {
        type = "launcher", label = "Wolf", text = "Wolf", icon = ICON,
        OnClick = function(self, button)
            if button == "RightButton" then FT.MinimapRight() else FT.Toggle() end
        end,
        OnTooltipShow = function(tt)
            if not (tt and tt.AddLine) then return end
            tt:AddLine("Wolf")
            ScanLine(tt)
        end,
    })
end

---------------------------------------------------------------------------
-- Auction house: a button that opens Wolf right next to it
---------------------------------------------------------------------------
local ahButton

local function AHFrame()
    return AuctionFrame or AuctionHouseFrame
end

-- the auction house's Wolf tab: without a tab library, the panel docks beside the auction house
local function ToggleFromAH()
    local ah = AHFrame()
    local p = FT.SnipePanel.Get(UIParent)
    if p:IsShown() then p:Hide() return end
    p:SetParent(UIParent)
    p:ClearAllPoints()
    if ah then p:SetPoint("TOPLEFT", ah, "TOPRIGHT", 6, 0) else p:SetPoint("CENTER") end
    p:SetSize(660, 440)
    p:SetFrameStrata("HIGH")
    p:Show()
end

-- open the Wolf tab's panel beside the auction house (a line on Today acting on something there)
function FT.OpenAHPanel()
    local p = FT.SnipePanel.Panel()
    if not (p and p:IsShown()) then ToggleFromAH() end
end

local function TipAH(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(FT.C("accent", "Wolf"))
    local what = L["Buy, Sell and Your auctions: one Next button does each, one press at a time."]
    GameTooltip:AddLine(what, 0.8, 0.8, 0.8, true)
    GameTooltip:Show()
end

-- the text of the tab: Wolf (Update 123: a scan's progress is the Scan bar's, on top of the window)
local function AHLabel() return L["Wolf"] end

-- With Auctionator, its tab library: our tab after its own, the Snipe panel inside the auction house when picked
local function LibraryTab(ah)
    local lib = LibStub and LibStub("LibAHTab-1-0", true)
    if not (lib and lib.CreateTab) then return nil end
    local ok, tab = pcall(function()
        if not lib:DoesIDExist("Wolf") then
            local holder = CreateFrame("Frame", nil, ah)
            holder:SetPoint("TOPLEFT", ah, "TOPLEFT", 4, -60)
            holder:SetPoint("BOTTOMRIGHT", ah, "BOTTOMRIGHT", -4, 28)
            local p = FT.SnipePanel.Get(holder)
            p:SetParent(holder)
            p:SetAllPoints(holder)
            p:Show()
            lib:CreateTab("Wolf", holder, L["Wolf"])
        end
        return lib:GetButton("Wolf")
    end)
    return ok and tab or nil
end

-- the game's rightmost shown tab, other than ours (the template may have put ours in that list already)
local function LastTab(ah, ours)
    local tabs = ah.Tabs or {}
    for i = #tabs, 1, -1 do
        local t = tabs[i]
        if t and t ~= ours and t.IsShown and t:IsShown() then return t end
    end
end

-- Without it: a tab of the game's own look after the game's last one; a click opens the panel beside the house
local function GameTab(ah)
    local ok, tab = pcall(CreateFrame, "Button", "WolfOfBootyBayAHTab", ah, "AuctionHouseFrameDisplayModeTabTemplate")
    if not (ok and tab) then return nil end
    tab:SetText("Wolf")
    local last = LastTab(ah, tab)
    tab:ClearAllPoints()
    if not (last and pcall(tab.SetPoint, tab, "TOPLEFT", last, "TOPRIGHT", 3, 0)) then
        tab:SetPoint("TOPRIGHT", ah, "BOTTOMRIGHT", -4, 2)
    end
    local Deselect = PanelTemplates_DeselectTab or function() end
    tab:SetScript("OnClick", function(self)
        ToggleFromAH()
        Deselect(self)
    end)
    Deselect(tab)
    return tab
end

-- The modern auction house: a tab in the row of its tabs, sized to its text as the game's are
local function BuildAHTab(ah)
    local tab = LibraryTab(ah) or GameTab(ah)
    if not tab then return nil end
    local Resize = PanelTemplates_TabResize or function() end
    tab:HookScript("OnEnter", TipAH)
    tab:HookScript("OnLeave", UI.HideTip)
    Resize(tab, 20, nil, 70)
    function tab:SetLabel(text)
        self:SetText(text)
        Resize(self, 20, nil, 70)
    end
    function tab:GetLabel() return self:GetText() end
    return tab
end

-- The classic auction house (or no tab template): our own button
local function BuildAHPlainButton(ah)
    local b = UI.Button(ah, L["Wolf"], 10, 22, "default", ToggleFromAH)
    b.style = { bg = "bg0", bgA = 0.92, hover = "bg2", hoverA = 1, text = "accent", border = "line" }
    b:SetActive(false)
    b:FitText(24)
    b:SetFrameStrata("HIGH")
    -- the classic house: in its title bar; the modern one without a tab: under its bottom right corner
    local classic = ah == AuctionFrame
    b:SetPoint("TOPRIGHT", ah, classic and "TOPRIGHT" or "BOTTOMRIGHT", classic and -40 or -4, classic and -13 or -2)
    b:SetTip("Wolf", L["This visit (what you bought and posted, against usual), your watchlist live, deals after a scan, past visits."])
    local setLabel = b.SetLabel
    function b:SetLabel(text)
        setLabel(self, text)
        self:FitText(24)
    end
    function b:GetLabel() return self.label:GetText() end
    return b
end

local function BuildAHButton()
    local ah = AHFrame()
    if not ah or ahButton then return end
    ahButton = ah == AuctionHouseFrame and BuildAHTab(ah) or BuildAHPlainButton(ah)
    -- while Wolf scans, the button shows how far it got
    UI.Every(ahButton, 0.3, function()
        local label = AHLabel()
        if ahButton:GetLabel() ~= label then ahButton:SetLabel(label) end
    end)
end

FT.On("AUCTION_HOUSE_SHOW", function()
    -- a moment later: Auctionator adds its tabs first, ours goes after them
    C_Timer.After(0.4, function()
        -- (Update 123) the shelf is gone: the Wolf tab is back (Buy, Sell, Your auctions)
        if not FT.S.ahButton then
            if ahButton then ahButton:Hide() end
            return
        end
        BuildAHButton()
        if ahButton then ahButton:Show() end
    end)
end)

-- the Snipe panel beside the auction house goes with it
FT.On("AUCTION_HOUSE_CLOSED", function()
    local p = FT.SnipePanel and FT.SnipePanel.Panel()
    if p and p:GetParent() == UIParent then p:Hide() end
end)

---------------------------------------------------------------------------
-- Item tooltips
---------------------------------------------------------------------------
-- Two lines on an item's tooltip (bags, Bagnon, chat links...):
--   Wolf  HODL                               2.1g  +4% today
--   Best use: Thorium Bar, 2.6g each (+24%)   - or: Craft profit, or what it disenchants for
-- Shift: the reason in plain words, how much sells a day, the week's move.
-- The game refreshes a bag item's tooltip many times a second while you hover it: the lines are worked out once
-- and kept (10 seconds, or until new prices come), and in combat only kept lines are shown - nothing is worked
-- out there. Nothing of the bag addon is touched: lines are added after the game (or the bag addon) has set the
-- tooltip, and the tooltip isn't redrawn by us.
local tipCache = {}
function FT.TooltipCacheClear() wipe(tipCache) end -- (Update 177, for the tests)
local TIP_FRESH = 10
FT.On("FT_PRICES_CHANGED", function() wipe(tipCache) end)
FT.On("FT_SCAN_DONE", function(mode) if mode == "mine" then return end wipe(tipCache) end)
FT.On("FT_LEARNED", function() wipe(tipCache) end)

-- (v0.62) Shopping: at the auction house, hovering a listing (not something in your bags) reads as a buyer would
-- - BUY NOW (under its usual by your Buy-below setting), FAIR, or WAIT (over it) - for that listing's own price when
-- the game's auction list says it (Blizzard's window), or today's lowest
-- (v0.66) only what's inside the auction house's own windows (the game's, Auctionator's tabs in it, Wolf's panel):
-- the thing hovered, or one of its parents, is one of them. Your bags - any bag addon's - read as a seller's, as
-- always (CASH OUT / HODL)
local function InAuctionHouse(frame)
    for _ = 1, 25 do
        if not frame then return false end
        if frame == AuctionFrame or frame == AuctionHouseFrame then return true end
        local name = frame.GetName and frame:GetName()
        if name and (name:find("^Auctionator") or name == "WolfOfBootyBaySnipe") then return true end
        frame = frame.GetParent and frame:GetParent()
    end
    return false
end

local function BuyerView(tt)
    if not FT.ahOpen then return nil end
    local owner = tt.GetOwner and tt:GetOwner()
    if not InAuctionHouse(owner) then return nil end
    local name = owner and owner.GetName and owner:GetName() or ""
    local unit
    local n = name:match("^BrowseButton(%d+)Item$") or name:match("^BrowseButton(%d+)$")
    if n and GetAuctionItemInfo then
        local offset = (FauxScrollFrame_GetOffset and BrowseScrollFrame) and FauxScrollFrame_GetOffset(BrowseScrollFrame) or 0
        local _, _, count, _, _, _, _, _, _, buyout = GetAuctionItemInfo("list", offset + tonumber(n))
        if buyout and buyout > 0 then unit = buyout / math.max(1, count or 1) end
    end
    return { unit = unit }
end

local function BuyerLines(itemID, view)
    local s = FT.An.Stats(itemID)
    local price = view.unit or s.price
    if not price then return false end
    local out = {}
    local _, pname, age = FT.PriceTag(s.source, s.t)
    out[#out + 1] = { "|cfff0b90bWolf|r " .. (view.unit and L["this listing"] or pname), FT.Money(math.floor(price), "short") .. ((not view.unit and age) and FT.C("dim", "  " .. age) or "") }
    local usual = FT.Normal(itemID, s)
    if usual and usual > 0 then
        local th = (FT.S.buyBelow or 15) / 100
        local dev = (price - usual) / usual
        local sig, color, why
        if dev <= -th then
            sig, color, why = L["BUY"], "up", string.format(L["%d%% under its usual"], math.floor(-dev * 100 + 0.5))
        elseif dev >= th then
            sig, color, why = "", "orange", string.format(L["%d%% over its usual"], math.floor(dev * 100 + 0.5))
        else
            sig, color, why = "", "muted", L["about its usual"]
        end
        -- (Update 83) the four verbs: only a buy says a word here
        out[#out + 1] = { (sig ~= "" and (FT.C(color, sig) .. "  ") or "") .. FT.C(sig ~= "" and "dim" or color, why), FT.C("dim", L["usually"] .. " ") .. FT.Money(math.floor(usual), "short") }
    end
    local note = FT.WorthNote(itemID)
    if note then out[#out + 1] = { FT.C("orange", note) } end
    return out
end

FT.BuyerTip, FT.BuyerView = BuyerLines, BuyerView -- (for the tests)

-- (95.5, Jay: tooltips "not showing at all") what an item disenchants into - above TipLines, which asks it: written
-- below it, TipLines asked a global Into (nil) and errored for every priced item that isn't a craft or disenchanted
-- (no Wolf lines at all on most items, since Update 89.8). tools/test/latelocal.js finds the like.
-- (89.8, Jay: "blues don't have a disenchant but greens do randomly") a soulbound item had no lines at all - and
-- dungeon blues are bind on pickup, like many greens (quest rewards, what you wear). It can't go to the auction
-- house, but it can be disenchanted or sold to a vendor: that line, and only that.
local function Into(itemID)
    local out = FT.Enchant and FT.Enchant.Outcome and FT.Enchant.Outcome(itemID)
    if not out then return nil end
    local best
    for _, o in ipairs(out) do if not best or o[2] > best[2] then best = o end end
    return best and best[1]
end
-- (Update 133) the price block: { label, value, kind = "vendor" | "auction" | "de", best = true on the one that pays
-- most }. The auction house counts after its cut; an item that sells under one a day says "slow" by its price.
local SLOW_PER_DAY = 1
-- (Update 139, Jay: "the vendor is 5s 20c and the auction 5s 80c, so it tells you to auction ... you've got to think
-- about the cost of putting it in the auction, and does it even sell that close to vendor price?") the auction is
-- worth listing only when, after its cut, it pays a vendor's price plus the deposit you put down (about 15% of what a
-- vendor pays, a day's listing) - and a slow seller (under one sale a day) first loses the deposits of the times it'll
-- likely come back unsold (three at most). Both the tooltip and the quest pick ask it.
-- (Update 170) one rule with the sell advice (Sales.Expect, the Holdings call): the auction house after its cut and
-- the deposits it'll likely lose before it sells, at least 1 silver over a vendor. The Update 139 guess below only
-- where Sales isn't loaded.
function FT.WorthListing(itemID, net, vendor)
    if not net or net <= 0 then return false end
    if not vendor or vendor <= 0 then return true end
    local Sa = FT.Sales
    if Sa and Sa.Expect and Sa.MIN_GAIN then
        local cut = FT.Cut()
        local x = Sa.Expect(itemID, net / (1 - cut), 1)
        return x.ah ~= nil and x.ah - vendor >= Sa.MIN_GAIN
    end
    local deposit = vendor * 0.15
    local rate = FT.Sales and FT.Sales.Rate and FT.Sales.Rate(itemID)
    if rate and (rate.hours or 0) >= 12 and (rate.perDay or 0) < SLOW_PER_DAY then
        local again = math.min(3, math.max(1, math.ceil(1 / math.max(rate.perDay or 0, 0.05)) - 1))
        net = net - deposit * again
    end
    return net >= vendor + deposit
end

-- (Update 177, Jay's tooltip pick D1: "show if it's from API refresh or from another Wolf so we can see how updated it
-- is") where Wolf's price came from and how old, after it: "Blizzard 42m", "your scan 5m", "a Wolf 3m" - grey, orange
-- past 2 hours
local SRC_WORD = { feed = "Blizzard", full = "your scan", mine = "your scan", live = "your scan", search = "your scan",
    snipe = "your scan", peer = "a Wolf", auctionator = "Auctionator", auctionmaster = "AuctionMaster", history = "saved",
    soldout = "sold out, last", soldfor = "sold for", typical = "typical" } -- (Update 183)
local SRC_OLD = 2 * 3600
function FT.TipSource(source, t)
    local word = L[SRC_WORD[source or ""] or "scan"]
    if not t or source == "typical" then return FT.C("dim", word) end -- (the region's price: an age would mislead)
    local d = math.max(0, time() - t)
    local age
    if d < 3600 then age = math.floor(d / 60) .. "m"
    elseif d < 86400 then
        local h, m = math.floor(d / 3600), math.floor((d % 3600) / 60)
        age = h .. "h" .. (m > 0 and (" " .. m .. "m") or "")
    else age = math.floor(d / 86400) .. "d" end
    return FT.C(d > SRC_OLD and "orange" or "dim", word .. " " .. age)
end

function FT.TipPriceBlock(itemID, s, de, noAuction)
    local out = {}
    local vendor = FT.VendorSell and FT.VendorSell(itemID) or 0
    local price = not noAuction and s and s.price or nil
    local net = price and price * (1 - FT.Cut()) or 0
    -- (Update 139, V2) barely over a vendor: the vendor's line goes green, the auction's gray, "not worth listing"
    local weak = price and vendor > 0 and not FT.WorthListing(itemID, net, vendor)
    local best, bestV = nil, 0
    if vendor > bestV then best, bestV = "vendor", vendor end
    if net > bestV and not weak then best, bestV = "auction", net end
    if de and de > bestV then best, bestV = "de", de end
    if vendor > 0 then out[#out + 1] = { L["Vendor"], FT.Money(math.floor(vendor), "short"), kind = "vendor", best = best == "vendor", unit = vendor } end
    if price then
        local rate = FT.Sales and FT.Sales.Rate and FT.Sales.Rate(itemID)
        -- (Update 170) "slow" by the same word as the item card when the house's week knows it ("sells poorly")
        local word = FT.Sales and FT.Sales.Word and FT.Sales.Word(itemID)
        local slow
        if word and word ~= "rarely" then slow = word == "poorly"
        else slow = rate and (rate.hours or 0) >= 12 and (rate.perDay or 0) < SLOW_PER_DAY end
        -- (Update 177, D1) the Wolf line: Wolf's price, then where it came from and how old (the call's word goes on the
        -- left beside "Wolf", TipLines)
        out[#out + 1] = { "Wolf", FT.Money(price, "short") .. ((slow and not weak) and FT.C("down", "  " .. L["slow"]) or "")
            .. FT.C("dim", "  ·  ") .. FT.TipSource(s.source, s.t), kind = "auction", price = true, best = best == "auction",
            weak = weak or nil }
    end
    if de then out[#out + 1] = { L["Disenchant"], FT.Money(math.floor(de), "short"), kind = "de", best = best == "de" } end
    -- one option alone isn't a choice: nothing green
    if #out < 2 then for _, l in ipairs(out) do l.best = nil end end
    return out
end

local function TipLines(itemID, detail)
    local s = FT.An.Stats(itemID)
    local rs = FT.Craft.ByOutput(itemID)
    local de = FT.Enchant and FT.Enchant.Value and FT.Enchant.Value(itemID)
    if not s.price and not rs and not de and not Into(itemID) and not (FT.Craft.ByOutputAll and FT.Craft.ByOutputAll(itemID)) then return false end
    local out = {}
    local call = FT.Call(itemID)
    local sig, reason = call and call.kind or "NODATA", call and call.text
    -- (Update 133, a player: "if all of the info on price was grouped up next to each other ... and then you make the
    -- most profitable option GREEN") Vendor, Auction and Disenchant, one under the other; the best one green (the
    -- auction house after its cut). After a dungeon: disenchant the green Disenchants, vendor the green Vendors,
    -- auction the rest. (The old "Sell it: X beats disenchanting (Y)" line: tools/archive/update-133.)
    local block = FT.TipPriceBlock(itemID, s, de)
    local wolfLine
    for _, l in ipairs(block) do
        out[#out + 1] = l
        if l.kind == "auction" then wolfLine = l end
    end
    -- (Update 170) yours, in your bags: the sell alerts' call (SELL, SELL?) in place of the market's word, so the two
    -- never disagree on one item (a dip's BUY over a stack that should go)
    local mine = FT.SellAlerts and FT.SellAlerts.CallFor and FT.SellAlerts.CallFor(itemID)
    -- (Update 177, D1) the word rides on the Wolf line, beside "Wolf": the sell call ("SELL 14 of 20"), a call to act
    -- (BUY, CRAFT, OVERPRICED...), else where the price stands ("about normal", "12% under normal"); one not worth
    -- listing says so. No line of its own (Shift still says why)
    if wolfLine then
        local word
        if wolfLine.weak then
            word = FT.C("dim", L["not worth listing"])
        elseif mine and not mine.buy then
            local q, held = mine.qty or mine.held or 0, mine.held or 0
            word = FT.C("up", mine.tag .. ((q > 0 and q < held) and (" " .. FT.Num(q)) or ""))
                .. FT.C("dim", (q > 0 and q < held) and (" " .. string.format(L["of %s"], FT.Num(held))) or (held > 0 and (" " .. string.format(L["your %s"], FT.Num(held))) or ""))
        else
            local tv = FT.Verdict(sig)
            local w = (sig ~= "NODATA" and tv ~= "WAIT" and tv ~= "HOLD") and FT.SignalText(sig) or ""
            if w ~= "" then
                word = FT.C(FT.SIGNAL_COLORS[sig] or "muted", w)
            elseif s.price and (FT.Normal(itemID, s) or 0) > 0 then
                local d = s.price / FT.Normal(itemID, s) - 1
                local pc = math.floor(math.abs(d) * 100 + 0.5)
                word = FT.C("dim", pc < 5 and L["about normal"] or string.format(d < 0 and L["%d%% under normal"] or L["%d%% over normal"], pc))
            end
        end
        wolfLine.word = word
        if detail and mine and not mine.buy and mine.line and mine.line ~= "" then out[#out + 1] = { FT.C("dim", mine.line) } end
    elseif mine then
        out[#out + 1] = { FT.C("up", mine.tag) .. FT.C("dim", "  " .. string.format(L["your %s"], FT.Num(mine.held or 0))),
            FT.C("up", mine.right or "") }
        if detail and mine.line and mine.line ~= "" then out[#out + 1] = { FT.C("dim", mine.line) } end
    elseif s.price then
        -- what to do with it (CASH OUT, HODL...), today's move beside it (Update 83/85: no quiet WAIT in a tooltip)
        local tv = FT.Verdict(sig)
        local word = (sig ~= "NODATA" and tv ~= "WAIT") and FT.SignalText(sig) or ""
        if word ~= "" then
            out[#out + 1] = { FT.C(FT.SIGNAL_COLORS[sig] or "muted", word),
                s.ch1 and (FT.Pct(s.ch1) .. FT.C("dim", " " .. L["today"])) or "" }
        end
    end
    -- (Update 149, Jay: "hard to tell the price of a crafted item in terms of how much it is to craft it") what one
    -- costs to craft, under Vendor and Auction, and beside it what crafting one leaves after the cut (green or red);
    -- yours if a character knows one (the best of them), else the game's. Or (its materials not priced yet) what it
    -- disenchants into
    local second
    local recipe = (rs and rs[1] and (FT.Craft.Best(itemID) or rs[1])) or (FT.Craft.RecipeFor and FT.Craft.RecipeFor(itemID))
    if recipe then
        local e = FT.Craft.Eval(recipe)
        if e.cost and e.cost > 0 and e.complete ~= false then
            local p = e.profit
            out[#out + 1] = { L["To craft"], FT.Money(math.floor(e.cost), "short")
                .. (p and (FT.C("dim", "  ·  ") .. FT.C(p >= 0 and "up" or "down", (p >= 0 and "+" or "-") .. FT.Money(math.floor(math.abs(p)), "short"))) or "") }
            -- (Update 182, Jay: "its profit is assuming you're buying the material when you have the material itself")
            -- with the materials you carry: craft them, or sell them raw - what one craft gains over selling them
            local y = FT.Craft.WithYours and FT.Craft.WithYours(recipe)
            if y and y.complete and y.crafts and y.crafts > 0 then
                local one = { gain = y.gain / y.crafts }
                out[#out + 1] = { FT.C("dim", L["With yours"]), FT.Craft.YoursVerdict(one) .. FT.C("dim", " " .. L["vs selling them raw"]) }
            end
        elseif e.profit then
            second = string.format(L["Craft it: profit %s"], FT.C(e.profit >= 0 and "up" or "down", FT.Money(e.profit, "short")))
                .. FT.C("dim", " " .. L["after the cut"])
        end
    end
    if not second and not de and Into(itemID) then
        second = string.format(L["Disenchants into %s"], FT.Name(Into(itemID)) or "?")
    end
    if second then out[#out + 1] = { second } end
    -- (Update 187, Jay: every buy with its sell) what you bought on Wolf's call: its plan, or that it's time to sell. A buy
    -- you don't hold yet: how many, and what to sell them at
    local PL = FT.SellAlerts and FT.SellAlerts.PlanOf and FT.SellAlerts.PlanOf(itemID)
    if PL and PL.how then
        out[#out + 1] = { FT.C("up", L["Sell now"]), PL.why }
    elseif PL then
        out[#out + 1] = { L["Your plan"], string.format(L["sell at %s, by %s"], FT.Money(PL.sell, "short"), FT.Calls.By(PL.last)) }
    elseif FT.Calls then
        local p = FT.Calls.PlanFor(itemID)
        if p then out[#out + 1] = { string.format(L["Buy up to %s"], FT.Num(p.n)), string.format(L["sell at %s, by %s"], FT.Money(p.sell, "short"), FT.Calls.By(p.last)) } end
    end
    -- (Update 170) a recipe for it none of your characters knows, worth learning: where, and how many crafts pay it back
    local learn = recipe and FT.Craft.LearnCall and FT.Craft.LearnCall(recipe)
    if learn then
        local where = FT.Craft.LearnText(learn)
        out[#out + 1] = { FT.C("accent", L["Worth learning"]) .. FT.C("dim", "  ·  " .. where),
            learn.payback and FT.C("dim", string.format(L["pays back in %d"], learn.payback)) or "" }
    end
    -- Shift: the reason, how much sells, the week
    if detail then
        if reason and sig ~= "NODATA" then out[#out + 1] = { FT.C("muted", reason) } end
        -- (Update 83) the same numbers as under every call
        for _, line in ipairs(FT.Trust and FT.Trust.Proof(itemID, call) or {}) do out[#out + 1] = { FT.C("dim", line) } end
        local bits = {}
        if s.sales and s.sales.perDay and not FT.Trust then bits[#bits + 1] = FT.Sales.PerDayText(s.sales) end
        if s.ch7 then bits[#bits + 1] = L["7d"] .. " " .. FT.Pct(s.ch7) end
        -- (Update 159) a price that moved: its new normal, or still finding its price
        local nn = FT.Feed and FT.Feed.NewNormalWords and FT.Feed.NewNormalWords(itemID)
        if nn then bits[#bits + 1] = nn.tip end
        -- (Update 83, plain words) no Hype number: the call and its reasons say what it means
        if #bits > 0 then out[#out + 1] = { FT.C("dim", table.concat(bits, "  ·  ")) } end
        out[#out + 1] = { FT.C("dim", L["Price from"] .. ": " .. FT.PriceFrom(itemID)) }
    elseif FT.S.tooltipHint ~= false then
        -- (the hint fits on line 2 when there's room)
    end
    return out
end
local function BoundLines(itemID)
    local de = FT.Enchant and FT.Enchant.Value and FT.Enchant.Value(itemID)
    -- (Update 133) soulbound: the same block, Vendor and Disenchant, the better one green
    if de then return FT.TipPriceBlock(itemID, nil, de, true) end
    local into = Into(itemID)
    if into then return { { string.format(L["Disenchants into %s"], FT.Name(into) or "?") } } end
    return false
end
FT.TooltipLines = function(id, detail) return TipLines(id, detail) end -- (Update 85, for the tests)
FT.TooltipBound = BoundLines -- (89.8, for the tests)

-- Our lines go right under Auctionator's (Vendor / Auction / Disenchant), not after every other addon's (bag counts,
-- drop sources): the lines between move down. Only when it's safe: Auctionator's lines are found, and no line in
-- that stretch carries an icon (an icon belongs to its line and wouldn't move with the text).
local ATR_LABELS = { "^Auction", "^Vendor", "^Disenchant", "^Wolf" } -- (Update 178: "Wolf" is the Auction line now)
local function Plain(t) return (t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end
local function UnderAuctionator(tt, first, last)
    local name = tt.GetName and tt:GetName()
    if not name or first <= 2 then return end
    local after
    for i = first - 1, 2, -1 do
        local fs = _G[name .. "TextLeft" .. i]
        local t = fs and Plain(fs:GetText())
        for _, pat in ipairs(ATR_LABELS) do
            if t and t:find(pat) then after = i break end
        end
        if after then break end
    end
    if not after or after == first - 1 then return end
    for i = 1, 30 do
        local tex = _G[name .. "Texture" .. i]
        if tex and tex.IsShown and tex:IsShown() then return end
    end
    -- read every line from under Auctionator's to the end, then write them back: ours first
    local lines = {}
    for i = after + 1, last do
        local l, r = _G[name .. "TextLeft" .. i], _G[name .. "TextRight" .. i]
        if not l then return end
        local lr, lg, lb = l:GetTextColor()
        local rr, rg, rb = 1, 1, 1
        if r then rr, rg, rb = r:GetTextColor() end
        lines[#lines + 1] = { l:GetText(), { lr, lg, lb }, r and r:IsShown() and r:GetText() or nil, { rr, rg, rb } }
    end
    local n = last - first + 1
    local order = {}
    for k = #lines - n + 1, #lines do order[#order + 1] = lines[k] end
    for k = 1, #lines - n do order[#order + 1] = lines[k] end
    for k, x in ipairs(order) do
        local i = after + k
        local l, r = _G[name .. "TextLeft" .. i], _G[name .. "TextRight" .. i]
        l:SetText(x[1] or "")
        l:SetTextColor(x[2][1], x[2][2], x[2][3])
        if r then
            if x[3] then
                r:SetText(x[3])
                r:SetTextColor(x[4][1], x[4][2], x[4][3])
                r:Show()
            else
                r:SetText("")
                r:Hide()
            end
        end
    end
    tt:Show() -- the size again
end

-- (Update 83, Jay) a soulbound item never goes to the auction house: no price, no call. Read off the tooltip itself
-- (the same item can be bound in one bag and not in another), and quest items and pick-up-binds by their bind type
local BOUND = {}
local function Bound(tt, itemID)
    -- (only an item the game has loaded: hovering it means it has)
    local info = C_Item and C_Item.GetItemInfo
    if info and (not C_Item.IsItemDataCachedByID or C_Item.IsItemDataCachedByID(itemID)) then
        local bindType = select(14, info(itemID))
        if bindType == 1 or bindType == 4 then return true end
    end
    local name = tt.GetName and tt:GetName()
    if not name then return false end
    if not BOUND[1] then
        for _, k in ipairs({ "ITEM_SOULBOUND", "ITEM_ACCOUNTBOUND", "ITEM_BNETACCOUNTBOUND", "ITEM_BIND_ON_PICKUP", "ITEM_BIND_QUEST" }) do
            if type(_G[k]) == "string" then BOUND[#BOUND + 1] = _G[k] end
        end
        if not BOUND[1] then BOUND[1] = "Soulbound" end
    end
    for i = 2, math.min(tt:NumLines(), 8) do
        local fs = _G[name .. "TextLeft" .. i]
        local t = fs and fs:GetText()
        if t then for _, b in ipairs(BOUND) do if t == b then return true end end end
    end
    return false
end

-- the lines for this item on this tooltip, worked out once and kept (see above); nil or false: none
-- (Update 178) the tooltip in a fight: Vendor, and the Wolf line - its price, where from, how old - with no word (the
-- call reads the item's history: after the fight). Kept a few seconds, like the rest
local fightCache = {}
local function FightLines(itemID)
    local kept = fightCache[itemID]
    if kept and GetTime() - kept.t < TIP_FRESH then return kept.lines end
    local price, t, source = FT.Price(itemID)
    local vendor = FT.VendorSell and FT.VendorSell(itemID) or 0
    local out = {}
    if vendor > 0 then out[#out + 1] = { L["Vendor"], FT.Money(math.floor(vendor), "short"), kind = "vendor", unit = vendor } end
    if price and price > 0 then
        out[#out + 1] = { "Wolf", FT.Money(price, "short") .. FT.C("dim", "  ·  ") .. FT.TipSource(source, t), kind = "auction", price = true }
    end
    if #out == 0 then out = false end
    fightCache[itemID] = { t = GetTime(), lines = out }
    return out
end
FT.TooltipFight = FightLines -- (for the tests)

local function LinesFor(tt, itemID)
    local bound = Bound(tt, itemID)
    local detail = IsShiftKeyDown and IsShiftKeyDown() or false
    local view = not bound and BuyerView(tt)
    local key = itemID .. (bound and "!" or "") .. (detail and "+" or "") .. (view and ("b" .. math.floor(view.unit or 0)) or "")
    local kept, now, fight = tipCache[key], GetTime(), InCombatLockdown()
    if kept and (fight or now - kept.t < TIP_FRESH) then return kept.lines end
    -- (Update 178, Jay's debug: every hover "in a fight", grinding) nothing heavy is worked out in a fight, but the
    -- cheap part still shows - Vendor and Wolf's price with where it came from and how old, looked up, no history read
    if fight then
        if bound or view then return nil end
        local ok, lines = pcall(FightLines, itemID)
        return ok and lines or nil
    end
    local ok, lines
    if bound then
        ok, lines = pcall(BoundLines, itemID)
    elseif view then
        ok, lines = pcall(BuyerLines, itemID, view)
    else
        ok, lines = pcall(TipLines, itemID, detail)
    end
    -- (Update 178, Jay: "Tooltip doesn't work for anything") with /wolf debug on, why an item got no lines
    if FT.debug and ok and not (lines and #lines > 0) then
        local st = FT.An and FT.An.Stats and FT.An.Stats(itemID)
        FT.Debug("tooltip:", itemID, "nothing to add -", bound and "read as soulbound" or view and "the buyer view" or "no price or recipe",
            "| price", tostring(st and st.price), "source", tostring(st and st.source))
    end
    if not ok then
        -- (Update 178, Jay: "No wolf tooltips show up") an error here took Wolf's lines off quietly - said only in debug
        -- chat: now in /wolf errors too (once, its count after), and tried again in a few seconds, not kept
        FT.Debug(lines)
        FT.Error("tooltip: " .. tostring(lines), true)
        tipCache[key] = { t = now - TIP_FRESH + 5, lines = false }
        return false
    end
    tipCache[key] = { t = now, lines = lines }
    return lines
end

-- (Update 128) what the tooltip already says: the game's "Sell Price" (or another addon's Vendor line), another
-- addon's Auction line. Wolf's own lines never repeat them: no Vendor line when the vendor price is there, and
-- "Wolf" in place of "Auction" when another addon already has an Auction line
local function Already(tt)
    local name = tt.GetName and tt:GetName()
    local vendor, auction = false, false
    if not name then return vendor, auction end
    local sell = type(_G.SELL_PRICE) == "string" and _G.SELL_PRICE or "Sell Price"
    for i = 2, tt:NumLines() do
        local fs = _G[name .. "TextLeft" .. i]
        local t = fs and Plain(fs:GetText())
        if t then
            if t:find(sell, 1, true) == 1 or t:find("^Vendor") then vendor = true end
            if t:find("^Auction") then auction = true end
        end
    end
    -- (the game's sell price can be a money line of its own, with no words to read)
    if not vendor and tt.shownMoneyFrames and tt.shownMoneyFrames > 0 then vendor = true end
    return vendor, auction
end
FT.TooltipAlready = Already -- (for the tests)
-- (Update 133) another addon's Vendor line (not the game's Sell Price)
local function AddonVendor(tt)
    local name = tt.GetName and tt:GetName()
    if not name then return false end
    for i = 2, tt:NumLines() do
        local fs = _G[name .. "TextLeft" .. i]
        local t = fs and Plain(fs:GetText())
        if t and t:find("^Vendor") then return true end
    end
    return false
end

-- (Update 135, Jay's pick T2) Auctionator's Vendor / Auction / Disenchant lines, by kind: Wolf writes its own over
-- them, in place (its numbers, the best one green), so the block is said once and no line is left blank. Without
-- Auctionator (Jay's friend) nothing changes.
local ATR_KIND = { { "^Vendor", "vendor" }, { "^Auction Age", nil }, { "^Auction", "auction" }, { "^Disenchant", "de" } }
local function AuctionatorLines(tt)
    local name = tt.GetName and tt:GetName()
    local out = {}
    if not name then return out end
    for i = 2, tt:NumLines() do
        local fs = _G[name .. "TextLeft" .. i]
        local t = fs and Plain(fs:GetText())
        if t then
            for _, k in ipairs(ATR_KIND) do
                if t:find(k[1]) then
                    if k[2] and not out[k[2]] then out[k[2]] = i end
                    break
                end
            end
        end
    end
    return out
end
FT.TooltipAuctionatorLines = AuctionatorLines -- (for the tests)
local function Overwrite(tt, i, label, value, lc, vc)
    local name = tt:GetName()
    local l, r = _G[name .. "TextLeft" .. i], _G[name .. "TextRight" .. i]
    if not l then return false end
    l:SetText(label)
    l:SetTextColor(lc[1], lc[2], lc[3])
    if r then
        r:SetText(value or "")
        r:SetTextColor(vc[1], vc[2], vc[3])
        r:Show()
    end
    return true
end

local GREEN = { 0.25, 0.85, 0.35 }
-- (Update 139, V2) an auction price barely over a vendor's: gray (Update 177: "not worth listing" is its word)
local WEAK = { 0.54, 0.55, 0.6 }
local function AddLines(tt, itemID)
    if not itemID or not FT.S or not FT.S.tooltip then FT.Debug("tooltip: off in Settings") return end
    if tt.IsForbidden and tt:IsForbidden() then FT.Debug("tooltip: the game holds this tooltip") return end
    local folded = tt.wolfSellPrice -- (Update 133) the game's Sell Price line, held back to sit in Wolf's block
    tt.wolfSellPrice = nil
    local lines = LinesFor(tt, itemID)
    if lines == nil then FT.Debug("tooltip:", itemID, "in a fight, nothing to look up") end
    if (not lines or #lines == 0) and not folded then return end
    -- another addon's own Vendor line (Auctionator's) stays the one; the game's Sell Price, where the client wouldn't
    -- let Wolf hold it back, is said again in the block: the numbers side by side matter more
    local hasVendor = AddonVendor(tt)
    -- (Update 135, T2) Auctionator's lines of the same kinds: Wolf's written over them in place
    local atr = AuctionatorLines(tt)
    local first = tt:NumLines() + 1
    local saidVendor = false
    for _, l in ipairs(lines or {}) do
        -- (Update 177, Jay's pick D1) the auction line is Wolf's: gold "Wolf", its word beside it, its price with where
        -- it came from and how old. Green only for a vendor or disenchant that pays more than the auction house (the
        -- word says the rest); a price not worth listing, grey
        local lc, vc = l.best and l.kind ~= "auction" and GREEN or { 0.8, 0.82, 0.86 }, l.best and l.kind ~= "auction" and GREEN or { 1, 1, 1 }
        if l.weak then lc, vc = WEAK, WEAK end
        local label = l[1]
        if l.kind == "auction" then label = "|cfff0b90bWolf|r" .. (l.word and (FT.C("dim", "  ·  ") .. l.word) or "") end
        if l.kind and atr[l.kind] then
            local value = l[2]
            -- Auctionator's own Vendor line keeps its words ("Vendor x20"): its count, Wolf's sum
            if l.kind == "vendor" and l.unit then
                local fs = _G[tt:GetName() .. "TextLeft" .. atr.vendor]
                local was = fs and Plain(fs:GetText())
                local n = was and tonumber(was:match("x(%d+)"))
                if was and was ~= "" then label = was end
                if n and n > 1 then value = FT.Money(math.floor(l.unit * n), "short") end
                lc = l.best and GREEN or { 1, 0.82, 0 }
            end
            Overwrite(tt, atr[l.kind], label, value, lc, vc)
            if l.kind == "vendor" then saidVendor = true end
        elseif l.kind then
            local skip = l.kind == "vendor" and hasVendor
            if not skip then
                tt:AddDoubleLine(label, l[2], lc[1], lc[2], lc[3], vc[1], vc[2], vc[3])
                if l.kind == "vendor" then saidVendor = true end
            end
        elseif l[2] then tt:AddDoubleLine(l[1], l[2], 0.8, 0.82, 0.86, 1, 1, 1)
        else tt:AddLine(l[1], 0.8, 0.82, 0.86) end
    end
    -- the game's sell price was held back and Wolf had nothing to say about the item: say it here, as it was
    if folded and not saidVendor and not hasVendor and folded > 0 then
        tt:AddDoubleLine(L["Vendor"], FT.Money(folded, "short"), 0.8, 0.82, 0.86, 1, 1, 1)
    end
    UnderAuctionator(tt, first, tt:NumLines())
    if FT.debug and lines and #lines > 0 then
        local kinds = {}
        for _, l in ipairs(lines) do kinds[#kinds + 1] = (l.kind or "line") .. ((l.kind and atr[l.kind]) and "(over Auctionator's)" or "") end
        FT.Debug("tooltip:", itemID, #lines, "lines -", table.concat(kinds, ", "))
    end
end
FT.TooltipAdd = AddLines -- (for the tests)

-- (Update 133) the game's "Sell Price" line is held back on Wolf's tooltips: Wolf says it in its own block, next to the
-- auction price (with Wolf's tooltip lines off, the game's line stays). Only where the client lets an addon skip a line.
local function FoldSellPrice()
    local pre = TooltipDataProcessor and TooltipDataProcessor.AddLinePreCall
    local kind = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.SellPrice
    if not (pre and kind) then return end
    pre(kind, function(tt, data)
        if not (FT.S and FT.S.tooltip and FT.S.tipSellInBlock ~= false) then return end
        if tt ~= GameTooltip and tt ~= ItemRefTooltip then return end
        if tt.IsForbidden and tt:IsForbidden() then return end
        tt.wolfSellPrice = data and tonumber(data.price) or 0
        return true
    end)
end
FT.TooltipFoldSell = FoldSellPrice -- (for the tests)

-- the game's item tooltip and the one a chat link opens: our lines after the game has set them
local function HookTooltips()
    local post = TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
    if post and Enum and Enum.TooltipDataType then
        post(Enum.TooltipDataType.Item, function(tt, data)
            local id = data and data.id
            -- (Update 111: a secret id - Forever's client, in a fight or a tainted frame - can't be read: nothing added)
            if FT.Secret(id) then return end
            if FT.debug and id and tt ~= GameTooltip and tt ~= ItemRefTooltip then
                FT.Debug("tooltip:", id, "on another tooltip:", tostring(tt and tt.GetName and tt:GetName()))
            end
            if id and (tt == GameTooltip or tt == ItemRefTooltip) then
                -- (Update 178) an error drawing the lines goes to /wolf errors, never a pop-up over your tooltip
                local ok, err = pcall(AddLines, tt, id)
                if not ok then FT.Error("tooltip: " .. tostring(err), true) end
            end
        end)
        return
    end
    -- older clients: when a tooltip is set to an item
    local function OnSet(tt)
        local id = FT.ItemIDFromLink(select(2, tt:GetItem()))
        if id then
            local ok, err = pcall(AddLines, tt, id)
            if not ok then FT.Error("tooltip: " .. tostring(err), true) end
        end
    end
    for _, tt in ipairs({ GameTooltip, ItemRefTooltip }) do tt:HookScript("OnTooltipSetItem", OnSet) end
end

---------------------------------------------------------------------------
-- Start and /wolf debug
---------------------------------------------------------------------------
FT.On("FT_READY", function()
    UI.ResolveFont()
    FT.UpdateMinimap()
    pcall(MakeBroker)
    pcall(HookTooltips)
    pcall(FoldSellPrice)
end)

-- /wolf debug: one chat line per part of Wolf - where you are, the data it has, what its pages hold
local function Counts(list, keyOf)
    local n = {}
    for _, x in ipairs(list or {}) do
        local k = keyOf(x)
        n[k] = (n[k] or 0) + 1
    end
    return n
end

-- the recipes of each profession: on the Craft page, and read by Wolf itself (Mastercraft brings the rest)
local function RecipeLine()
    local all = Counts(FT.Craft.List(), function(r) return r.prof end)
    local own = {}
    for _, profs in pairs(FT.db.recipes or {}) do
        if type(profs) == "table" then
            for prof, data in pairs(profs) do
                local list = type(data) == "table" and data.list
                own[prof] = (own[prof] or 0) + (type(list) == "table" and #list or 0)
                all[prof] = all[prof] or 0
            end
        end
    end
    local parts = {}
    for prof, n in pairs(all) do parts[#parts + 1] = ("%s %d (own %d)"):format(L[prof] or prof, n, own[prof] or 0) end
    table.sort(parts)
    return "by profession: " .. table.concat(parts, ", ")
end

local function DealLines()
    local list, at, building = FT.Deals.List()
    local kinds = Counts(list, function(d) return d.kind end)
    local out = {
        ("deals %d (vendor %d, resell %d), looked %s%s"):format(#list, kinds.VENDOR or 0, kinds.RESELL or 0,
            at and FT.Ago(at) or "never", building and ", looking now" or ""),
    }
    local info = FT.Deals.Info()
    if info then
        out[2] = ("deals: items %d, newest price %s, 3+ days %d, under the minimum %d, vendor prices to load %d, errors %d%s"):format(
            info.items, FT.Ago(info.newest), info.history, info.small, FT.Deals.Loading(), info.errors,
            info.firstError and " (" .. info.firstError .. ")" or "")
    end
    return out
end

function FT.DebugReport()
    local s = tostring
    local items, size = FT.Hist.Footprint()
    local rows, M = FT.Market.Rows(), FT.Market
    local lines = {
        ("side %s, house %s (%s), cut %.1f%%, char %s"):format(s(FT.sideKey), s(FT.house), s(FT.houseKey), FT.Cut() * 100, s(FT.charKey)),
        ("Auctionator %s, days %s"):format(s(FT.Atr.Loaded()), s(FT.Atr.HistoryDays())),
        ("feed: %s (ruleset %s, house %s)"):format(FT.Feed.Describe(), s(FT.Feed.Ruleset()), s(FT.Feed.HouseID(FT.house))),
        ("recipes %d, tracked %s"):format(#FT.Craft.List(), s(FT.Hist.UniverseSize())),
        RecipeLine(),
        ("history items %s, saved %s chars, font %s"):format(s(items), s(size), s(UI.FONT)),
        ("market rows %s%s%s"):format(s(rows and #rows), M.Building() and ", building" or "",
            (M.errors or 0) > 0 and (", errors %d (%s)"):format(M.errors, s(M.firstError)) or ""),
    }
    for _, line in ipairs(DealLines()) do lines[#lines + 1] = line end
    lines[#lines + 1] = FT.Scanner.LiveState()
    for _, line in ipairs(lines) do FT.Print(line) end
end

---------------------------------------------------------------------------
-- Two small dialogs of one look: a title, a line under it, a text box and buttons at the bottom right
---------------------------------------------------------------------------
local function InputDialog(name, w, opts)
    opts.strata, opts.y = "FULLSCREEN_DIALOG", 120
    local d = UI.Dialog(name, w, 150, opts)
    d.title = UI.Text(d, 14, "text")
    d.title:SetPoint("TOPLEFT", 16, -16)
    d.body = UI.Text(d, 11, "muted")
    d.body:SetPoint("TOPLEFT", 16, -40)
    d.body:SetPoint("RIGHT", -16, 0)
    d.input = UI.Input(d, w - 32, 26, "")
    d.input:SetPoint("TOPLEFT", 16, -64)
    local function Close() d:Hide() end
    d.input:SetScript("OnEscapePressed", Close)
    -- the buttons, right to left
    local last
    function d:AddButton(label, kind, onClick)
        local b = UI.Button(self, label, 10, 24, kind, onClick or Close)
        b:FitText(28)
        if last then b:SetPoint("RIGHT", last, "LEFT", -8, 0) else b:SetPoint("BOTTOMRIGHT", -16, 14) end
        last = b
        return b
    end
    function d:Open(title, body, text)
        self.title:SetText(title)
        self.body:SetText(body or "")
        self.input:SetText(text or "")
        self:Show()
        self:Raise()
        self.input:SetFocus()
        self.input:HighlightText()
    end
    d:Hide()
    return d, Close
end

-- A link to copy (the game can't open a browser): support the author, the project on GitHub
local linkDialog

-- (Update 170, Jay's "ChatFrameEditBox.lua:171: bad argument #1 to 'SetText' ... Secret values are only allowed during
-- untainted execution", 40x) Wolf never opens the chat box itself any more: ChatFrame_OpenChat run by an add-on taints the
-- game's chat box for the rest of the session (the box it remembers as the last one used), and later the game's own
-- updates of it - a whisper reply, a channel change in an instance - fail on the secret names there. The words go in a
-- chat box you're typing in; with none open, in Wolf's copy box (Ctrl+C, then paste in chat).
function FT.ToChat(text, title)
    if type(text) ~= "string" or text == "" or (FT.Secret and FT.Secret(text)) then return false end
    local box = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
    if box and box.Insert then box:Insert(text) return true end
    if FT.ShowLink then
        FT.ShowLink(title or L["For chat"], L["Copy it (Ctrl+C), then paste it in chat (Ctrl+V)."], text)
        return true
    end
    return false
end

function FT.ShowLink(title, body, url)
    if not linkDialog then
        local d, Close = InputDialog("WolfOfBootyBayLinkDialog", 440, { bar = true })
        -- read only: whatever is typed, the link comes back, selected
        d.input:SetScript("OnTextChanged", function(self, typed)
            if not typed then return end
            self:SetText(d.url or "")
            self:HighlightText()
        end)
        d.input:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
        d.input:SetScript("OnEnterPressed", Close)
        d.hint = UI.Text(d, 11, "dim")
        d.hint:SetPoint("TOPLEFT", 16, -100)
        d.hint:SetText(L["Ctrl+C to copy"])
        d.close = d:AddButton(L["Close"], "default")
        linkDialog = d
    end
    linkDialog.url = url
    linkDialog:Open(title, body, url)
end

-- A name to type (a new watchlist group, a rename): onOK(text), when it isn't blank
local askDialog

function FT.AskText(title, body, default, onOK)
    if not askDialog then
        local d = InputDialog("WolfOfBootyBayAskText", 400, {})
        local function OK()
            local text = d.input:GetText()
            d:Hide()
            if d.onOK and text and text:match("%S") then d.onOK(text) end
        end
        d.input:SetScript("OnEnterPressed", OK)
        d.ok = d:AddButton(L["OK"], "primary", OK)
        d.cancel = d:AddButton(L["Cancel"], "default")
        askDialog = d
    end
    askDialog.onOK = onOK
    askDialog:Open(title, body, default)
end

---------------------------------------------------------------------------
-- The watchlist menu of one item: watch it (alone, with its materials, in a group of yours), move it, remove it
---------------------------------------------------------------------------
function UI.WatchMenu(id, anchor)
    local M = FT.Market
    local items = {}
    local function NewGroupThen(fn)
        FT.AskText(L["New watchlist group"], L["A name for it (Flask mats, Flips, Raid night...)"], "", function(name)
            local g = M.NewGroup(name)
            if g then fn(g) end
        end)
    end
    if not M.IsWatched(id) then
        items[#items + 1] = { L["Watch it"], function() M.Watch(id) end }
        if UI.RecipeOf and UI.RecipeOf(id) then
            items[#items + 1] = { L["Watch it and its materials"], function()
                local g, n = M.WatchWithMaterials(id)
                FT.Print(string.format(L["Watching %s and its %d materials, in the group %s."], FT.ItemText(id), n, g))
            end }
        end
        items[#items + 1] = { "-" }
        for _, g in ipairs(M.WatchGroups()) do
            items[#items + 1] = { string.format(L["Watch it in: %s"], g), function() M.Watch(id, g) end }
        end
        items[#items + 1] = { L["Watch it in a new group..."], function() NewGroupThen(function(g) M.Watch(id, g) end) end }
    else
        local cur, own = M.GroupOf(id)
        items[#items + 1] = { FT.C("dim", string.format(L["In the group: %s"], cur)) }
        for _, g in ipairs(M.WatchGroups()) do
            if g ~= cur then items[#items + 1] = { string.format(L["Move to: %s"], g), function() M.Watch(id, g) end } end
        end
        items[#items + 1] = { L["Move to a new group..."], function() NewGroupThen(function(g) M.Watch(id, g) end) end }
        if own then
            items[#items + 1] = { string.format(L["Back to: %s"], M.AutoGroup(id)), function() M.Watch(id, false) end }
        end
        items[#items + 1] = { "-" }
        items[#items + 1] = { L["Remove from the watchlist"], function() M.Unwatch(id) end, "down" }
    end
    items[#items + 1] = { "-" }
    -- a long hold: you know it'll be worth more later (a raid or phase coming) - it never says SELL until unmarked
    local hold = FT.db.longHold and FT.db.longHold[id]
    items[#items + 1] = { hold and L["Long hold: on (click to stop)"] or L["Long hold (never say SELL)"], function()
        FT.db.longHold = FT.db.longHold or {}
        FT.db.longHold[id] = (not FT.db.longHold[id]) or nil
        FT.Fire("FT_SETTINGS_CHANGED")
        FT.Fire("FT_WATCH_CHANGED", id)
    end }
    FT.ShowMenu(anchor, items)
end

-- a group of yours: rename it, or let it go (its items stay watched)
function UI.WatchGroupMenu(name, anchor)
    local M = FT.Market
    FT.ShowMenu(anchor, {
        { L["Rename the group..."], function()
            FT.AskText(L["Rename the group"], name, name, function(new) M.RenameGroup(name, new) end)
        end },
        { L["Remove the group (its items stay watched)"], function() M.DeleteGroup(name) end, "down" },
    })
end

---------------------------------------------------------------------------
-- Best use: every recipe a material goes into, ranked by what one of it brings (FT.Craft.BestUse)
---------------------------------------------------------------------------
local bestUse

local function BestUseWindow()
    if bestUse then return bestUse end
    local ts = tonumber(FT.S and FT.S.textSize) or 0
    local d = UI.Dialog("WolfOfBootyBayBestUse", 720 + 30 * ts, 460, { y = 60, bar = true })
    UI.DialogHead(d)
    d.raw = UI.Text(d, 11, "muted")
    d.raw:SetPoint("TOPLEFT", d.title, "BOTTOMLEFT", 0, -4)
    d.raw:SetPoint("RIGHT", d, "RIGHT", -16, 0)
    d.close = UI.Button(d, L["Close"], 10, 22, "default", function() d:Hide() end)
    d.close:FitText(24)
    d.close:SetPoint("TOPRIGHT", -14, -14)
    d.chart = UI.Button(d, L["Chart"], 10, 22, "default", function()
        if d.itemID then FT.OpenItem(d.itemID) end
    end)
    d.chart:FitText(24)
    d.chart:SetPoint("RIGHT", d.close, "LEFT", -6, 0)
    d.chart:Hide() -- v0.42: one way to each thing (the item's name opens its page)
    -- the order: the most each one of it brings, or what sells most (the gold a day it moves through that product)
    d.sort = UI.Segmented(d, { { "each", L["Most per one"] }, { "sells", L["Best sellers"] } }, function(v)
        d.sortBy = v
        if d.itemID then FT.ShowBestUse(d.itemID) end
    end, 22)
    d.sort:SetPoint("TOPLEFT", 16, -62)
    d.sortBy = "each"
    d.sort:SetValue("each")
    local panel = UI.Panel(d, "bg0", "line")
    panel:SetPoint("TOPLEFT", 12, -92)
    panel:SetPoint("BOTTOMRIGHT", -12, 30)
    local cols = {
        { key = "name", title = L["Makes"], width = "fill" },
        { key = "prof", title = L["Profession"], width = 104 + 8 * ts },
        { key = "need", title = L["Uses"], width = 40 + 4 * ts, justify = "RIGHT" },
        { key = "each", title = L["Worth each"], width = 90 + 8 * ts, justify = "RIGHT" },
        { key = "sold", title = L["Sold a day"], width = 76 + 8 * ts, justify = "RIGHT" },
        { key = "vs", title = L["vs selling it"], width = 84 + 8 * ts, justify = "RIGHT" },
    }
    d.header = UI.Header(panel, cols, function() end)
    d.header:SetPoint("TOPLEFT", 1, -1)
    d.header:SetPoint("TOPRIGHT", -1, -1)
    d.list = UI.List(panel, {
        rowHeight = 24, cols = cols,
        update = function(row, x)
            local r = x.recipe
            row.cells.name:SetText(FT.ItemText(r.output, 34) .. (x.known and FT.C("up", "  " .. L["known"]) or "")
                .. ((not x.sells and x.each) and FT.C("down", "  " .. L["hardly sells"]) or ""))
            row.cells.prof:SetText(FT.C("dim", L[r.prof or "?"]))
            row.cells.need:SetText(FT.Num(x.need))
            row.cells.sold:SetText(x.perDay and FT.Num(math.floor(x.perDay + 0.5)) or FT.C("dim", "-"))
            if x.each then
                row.cells.each:SetText(FT.C(x.each > 0 and "text" or "down", FT.Money(math.floor(x.each), "short")))
                row.cells.vs:SetText(d.raw_ and d.raw_ > 0 and FT.Pct(x.each / d.raw_ - 1) or "")
            else
                row.cells.each:SetText(FT.C("dim", L["no price"]))
                row.cells.vs:SetText("")
            end
        end,
        itemOf = function(x) return x.recipe and x.recipe.output end,
        onClick = function(x, button, row) if FT.Link then FT.Link.ItemClick(x.recipe.output, button, row) elseif not UI.ItemClick(x.recipe.output) then FT.OpenItem(x.recipe.output) end end,
        onEnter = function(row, x)
            local r, e = x.recipe, x.eval
            GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
            GameTooltip:AddLine(r.name or FT.ItemText(r.output), 1, 1, 1)
            for _, part in ipairs(e.parts or {}) do
                GameTooltip:AddDoubleLine(part.qty .. " x " .. FT.ItemText(part.itemID),
                    part.total and FT.Money(part.total, "short") or L["no price"], 0.8, 0.82, 0.86, 0.8, 0.82, 0.86)
            end
            if e.revenue then
                GameTooltip:AddDoubleLine(L["Sells for"] .. (e.via == "vendor" and (" (" .. L["vendor"] .. ")") or ""),
                    FT.Money(math.floor(e.revenue), "short"), 0.6, 0.64, 0.7, 1, 1, 1)
            end
            if x.known then
                local who = {}
                for name in pairs(r.knownBy) do who[#who + 1] = name end
                GameTooltip:AddLine(L["Known by"] .. " " .. table.concat(who, ", "), 0.3, 0.8, 0.4, true)
            end
            GameTooltip:AddLine(L["Click: its chart"], 0.6, 0.64, 0.7)
            GameTooltip:Show()
        end,
    })
    d.list:SetPoint("TOPLEFT", d.header, "BOTTOMLEFT", 0, -2)
    d.list:SetPoint("BOTTOMRIGHT", -1, 2)
    d.list:SetEmptyText(L["Not a material of any recipe."])
    d.foot = UI.Text(d, 10, "dim")
    d.foot:SetPoint("BOTTOMLEFT", 16, 10)
    d.foot:SetPoint("RIGHT", d, "RIGHT", -16, 0)
    d.foot:SetText(L["Worth each: what the product sells for, minus the other materials, per one of this. Best sellers: that times how many sell a day."])
    d:Hide()
    bestUse = d
    return d
end

function FT.ShowBestUse(itemID)
    if not itemID then return end
    local d = BestUseWindow()
    d.itemID = itemID
    d.icon:SetItem(itemID)
    d.title:SetText(L["Best crafts from"] .. " " .. FT.ItemText(itemID, 40))
    local list, raw, via = FT.Craft.BestUse(itemID)
    if d.sortBy == "sells" then
        -- best sellers: what this material is worth through each product, times how many of it sell a day
        list = { unpack(list) }
        local function V(x) return (x.each and x.perDay) and x.each * x.need * x.perDay or -1 end
        table.sort(list, function(a, b)
            local va, vb = V(a), V(b)
            if va ~= vb then return va > vb end
            return (a.recipe.name or "") < (b.recipe.name or "")
        end)
    end
    d.raw_ = raw
    local best = list[1] and list[1].sells and list[1].each
    local line
    if raw then
        line = string.format(L["Sold as it is: %s each%s."], FT.Money(math.floor(raw), "short"),
            via == "vendor" and (" (" .. L["vendor"] .. ")") or "")
    else
        line = L["No price for it as it is yet."]
    end
    if best and raw and best > raw then
        line = line .. "  " .. FT.C("up", string.format(L["Best: make %s, %s more each."], FT.ItemText(list[1].recipe.output, 24), FT.Pct(best / raw - 1, true)))
    elseif best and raw then
        line = line .. "  " .. FT.C("accent", L["Selling it as it is beats every recipe."])
    end
    d.raw:SetText(line .. "  " .. FT.C("dim", string.format(L["%d recipes"], #list)))
    d.list:SetItems(list)
    d:Show()
    d:Raise()
end

---------------------------------------------------------------------------
-- When it sells: the last 48 hours hour by hour, the time of day it sells most (your clock, four weeks) and the
-- day of the week (two weeks) - from the price robot's hourly looks at the whole auction house (FT.Feed.Hourly)
---------------------------------------------------------------------------
local whenWin
local WHEN_H, WHEN_H_SHORT = 790, 240 -- with the charts / the answers only

-- a row of bars: values (nil: not watched, drawn faint), a label under some of them, the best ones in gold
local function Bars(parent, n)
    local f = CreateFrame("Frame", nil, parent)
    f.bars, f.labels = {}, {}
    for i = 1, n do
        local b = UI.Tex(f, "ARTWORK", "accent", 1)
        f.bars[i] = b
        local l = UI.Text(f, 10, "dim", "CENTER")
        f.labels[i] = l
    end
    f.max = UI.Text(f, 10, "dim", "RIGHT")
    f.max:SetPoint("TOPRIGHT", f, "TOPLEFT", -4, 2)
    f.base = UI.HLine(f, "line")
    f.base:SetPoint("BOTTOMLEFT", 0, 14)
    f.base:SetPoint("BOTTOMRIGHT", 0, 14)
    -- the hour it is now: a faint line behind its bar
    f.now = UI.Tex(f, "BACKGROUND", "text", 0.12)
    f.now:Hide()
    -- values, labels (by index), best: indexes in gold; fmt: the top value's text; opts: { low = indexes in blue,
    -- floor = the value at the bottom (differences of a few percent show), now = an index to mark }
    f:SetScript("OnSizeChanged", function(self) if self.args then self:Set(unpack(self.args)) end end)
    function f:Set(values, labels, best, fmt, opts)
        self.args = { values, labels, best, fmt, opts }
        local w, h = self:GetWidth(), self:GetHeight() - 16
        if not w or w <= 0 then return end
        opts = opts or {}
        local floor = opts.floor or 0
        local top = floor
        for i = 1, n do if values[i] and values[i] > top then top = values[i] end end
        local bw = w / n
        for i = 1, n do
            local b, v = self.bars[i], values[i]
            b:ClearAllPoints()
            local bh = (v and top > floor) and math.max(1, math.floor(h * (v - floor) / (top - floor) + 0.5)) or 2
            b:SetPoint("BOTTOMLEFT", (i - 1) * bw + 1, 15)
            b:SetSize(math.max(1, bw - 2), bh)
            if v == nil then UI.SetTexColor(b, "line", 0.6)
            elseif best and best[i] then UI.SetTexColor(b, "accent", 1)
            elseif opts.low and opts.low[i] then UI.SetTexColor(b, "blue", 1)
            else UI.SetTexColor(b, "muted", 0.55) end
            local l = self.labels[i]
            l:ClearAllPoints()
            l:SetPoint("TOP", self, "BOTTOMLEFT", (i - 0.5) * bw, 13)
            l:SetText(labels[i] or "")
        end
        self.now:ClearAllPoints()
        if opts.now then
            self.now:SetPoint("BOTTOMLEFT", (opts.now - 1) * bw, 15)
            self.now:SetSize(bw, h)
            self.now:Show()
        else
            self.now:Hide()
        end
        self.max:SetText(top > floor and (fmt and fmt(top) or FT.Num(top)) or "")
    end
    return f
end

local function HourLabel(h)
    h = h % 24
    if h == 0 then return "12a" elseif h == 12 then return "12p" end
    return h < 12 and (h .. "a") or ((h - 12) .. "p")
end

-- the 3 hours in a row (around the day) that sell the most, and the 3 that sell the least
local function Window(tod)
    local best, bestAt, low, lowAt
    for start = 0, 23 do
        local sum, ok = 0, true
        for k = 0, 2 do
            local v = tod[(start + k) % 24]
            if v == nil then ok = false break end
            sum = sum + v
        end
        if ok then
            if not best or sum > best then best, bestAt = sum, start end
            if not low or sum < low then low, lowAt = sum, start end
        end
    end
    return bestAt, lowAt
end

-- the answer of When it sells, for the item page and the window (v0.42): nil while there are too few sales seen.
-- { sell = "7p-10p" (priciest: post just before), buy = cheapest hours, busy = the hours it sells most, day = its
--   busiest day, timed = the price moves enough through the day to time it, sellAt / buyAt / busyAt (hours), hr }
local DAY_NAMES = { [0] = "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
function FT.WhenSummary(itemID)
    local hr = FT.Feed and FT.Feed.Hourly and FT.Feed.Hourly(itemID)
    if not hr then return nil end
    local out = { hr = hr }
    local bestAt = Window(hr.tod)
    if bestAt then out.busyAt, out.busy = bestAt, HourLabel(bestAt) .. "-" .. HourLabel(bestAt + 3) end
    if hr.todPrice then
        local dearAt, cheapAt = Window(hr.todPrice)
        local function Avg(at)
            if not at then return nil end
            local sum = 0
            for k = 0, 2 do sum = sum + hr.todPrice[(at + k) % 24] end
            return sum / 3 - 1
        end
        local dp, cp = Avg(dearAt), Avg(cheapAt)
        out.timed = dp and cp and (dp - cp) >= 0.02 or false
        out.sellAt, out.buyAt, out.sellPct, out.buyPct = dearAt, cheapAt, dp, cp
        if dearAt then out.sell = HourLabel(dearAt) .. "-" .. HourLabel(dearAt + 3) end
        if cheapAt then out.buy = HourLabel(cheapAt) .. "-" .. HourLabel(cheapAt + 3) end
    end
    local days = FT.Feed.SoldDays and FT.Feed.SoldDays(itemID) or {}
    local sum, cnt = {}, {}
    for day, n in pairs(days) do
        local wd = tonumber(date("!%w", day * 86400))
        sum[wd] = (sum[wd] or 0) + n
        cnt[wd] = (cnt[wd] or 0) + 1
    end
    local bestV
    for wd = 0, 6 do
        local v = cnt[wd] and sum[wd] / cnt[wd]
        if v and (not bestV or v > bestV) then bestV, out.dayAt = v, wd end
    end
    if out.dayAt then out.day = L[DAY_NAMES[out.dayAt]] end
    return out
end

local function WhenWindow()
    if whenWin then return whenWin end
    local d = UI.Dialog("WolfOfBootyBayWhenSells", 660, WHEN_H)
    if d.bg then d.bg:SetAlpha(0.92) end
    UI.DialogHead(d)
    d.sum = UI.Text(d, 11, "muted")
    d.sum:SetPoint("TOPLEFT", d.title, "BOTTOMLEFT", 0, -4)
    d.sum:SetPoint("RIGHT", d, "RIGHT", -16, 0)
    -- when to buy and to post, from its price by the hour
    d.advice = UI.Text(d, 11, "text")
    d.advice:SetPoint("TOPLEFT", d.sum, "BOTTOMLEFT", 0, -4)
    d.advice:SetPoint("RIGHT", d, "RIGHT", -16, 0)
    d.close = UI.Button(d, L["Close"], 10, 22, "default", function() d:Hide() end)
    d.close:FitText(24)
    d.close:SetPoint("TOPRIGHT", -12, -12)
    local function Section(y, title)
        local t = UI.Text(d, 12, "text")
        t:SetPoint("TOPLEFT", 16, y)
        t:SetText(title)
        local sub = UI.Text(d, 10, "dim")
        sub:SetPoint("LEFT", t, "RIGHT", 10, 0)
        sub:SetPoint("RIGHT", d, "RIGHT", -16, 0)
        return t, sub
    end
    d.t1, d.s1 = Section(-234, L["The last 48 hours"])
    d.hours = Bars(d, 48)
    d.hours:SetPoint("TOPLEFT", 64, -254)
    d.hours:SetPoint("RIGHT", d, "RIGHT", -16, 0)
    d.hours:SetHeight(96)
    d.t2, d.s2 = Section(-368, L["By hour of the day"])
    d.tod = Bars(d, 24)
    d.tod:SetPoint("TOPLEFT", 64, -388)
    d.tod:SetPoint("RIGHT", d, "RIGHT", -16, 0)
    d.tod:SetHeight(96)
    d.t4, d.s4 = Section(-502, L["Price by hour of the day"])
    d.price = Bars(d, 24)
    d.price:SetPoint("TOPLEFT", 64, -522)
    d.price:SetPoint("RIGHT", d, "RIGHT", -16, 0)
    d.price:SetHeight(96)
    d.priceNone = UI.Text(d, 11, "dim", "CENTER")
    d.priceNone:SetPoint("TOPLEFT", 64, -548)
    d.priceNone:SetPoint("RIGHT", d, "RIGHT", -16, 0)
    if d.priceNone.SetWordWrap then d.priceNone:SetWordWrap(true) end
    d.priceNone:SetText(L["Its price by the hour comes with the next days of the price robot: it needs five looks at every hour of the day."])
    d.t3, d.s3 = Section(-636, L["By day of the week"])
    d.days = Bars(d, 7)
    d.days:SetPoint("TOPLEFT", 64, -656)
    d.days:SetPoint("RIGHT", d, "RIGHT", -280, 0)
    d.days:SetHeight(80)
    -- v0.42, at a glance: when to sell, when to buy, the busiest day; one strip of the day's hours (blue cheaper,
    -- gold pricier, now marked); the charts below only on "Show the charts"
    d.answers = {}
    for i = 1, 3 do
        local r = UI.Panel(d, "bg2", "line")
        r:SetPoint("TOPLEFT", 16, -60 - (i - 1) * 32)
        r:SetPoint("RIGHT", d, "RIGHT", -16, 0)
        r:SetHeight(28)
        r.badge = UI.Badge(r, 58, 18)
        r.badge:SetPoint("LEFT", 8, 0)
        r.text = UI.Text(r, 13, "text")
        r.text:SetPoint("LEFT", r.badge, "RIGHT", 10, 0)
        r.text:SetPoint("RIGHT", -8, 0)
        d.answers[i] = r
    end
    d.strip = CreateFrame("Frame", nil, d)
    d.strip:SetPoint("TOPLEFT", 16, -162)
    d.strip:SetPoint("RIGHT", d, "RIGHT", -16, 0)
    d.strip:SetHeight(22)
    d.cells = {}
    for h = 1, 24 do d.cells[h] = d.strip:CreateTexture(nil, "ARTWORK") end
    d.nowMark = UI.Tex(d.strip, "OVERLAY", "text", 0.9)
    d.stripLabels = {}
    for k = 1, 4 do d.stripLabels[k] = UI.Text(d, 10, "dim") end
    d.toggle = UI.Button(d, L["Show the charts"], 10, 22, "default", function()
        FT.db.ui = FT.db.ui or {}
        FT.db.ui.whenCharts = not FT.db.ui.whenCharts or nil
        if d.itemID then FT.ShowWhenSells(d.itemID) end
    end)
    d.toggle:FitText(24)
    d.toggle:SetPoint("TOPLEFT", 16, -204)
    -- the old summary lines: the three answers say it now
    d.sum:Hide()
    d.advice:Hide()
    d.empty = UI.Text(d, 12, "muted", "CENTER")
    d.empty:SetPoint("CENTER", 0, -20)
    d.empty:SetWidth(520)
    if d.empty.SetWordWrap then d.empty:SetWordWrap(true) end
    d:Hide()
    whenWin = d
    return d
end

function FT.ShowWhenSells(itemID)
    if not itemID then return end
    local d = WhenWindow()
    d.itemID = itemID
    d.icon:SetItem(itemID)
    d.title:SetText(L["When it sells"] .. ": " .. FT.ItemText(itemID, 40))
    d:Show()
    d:Raise()
    local hr = FT.Feed and FT.Feed.Hourly and FT.Feed.Hourly(itemID)
    local any = hr ~= nil
    local charts = any and FT.db.ui and FT.db.ui.whenCharts and true or false
    for _, x in ipairs({ d.t1, d.s1, d.hours, d.t2, d.s2, d.tod, d.t3, d.s3, d.days, d.t4, d.s4 }) do x:SetShown(charts) end
    d.price:SetShown(charts and hr.todPrice ~= nil)
    d.priceNone:SetShown(charts and hr.todPrice == nil)
    for _, r in ipairs(d.answers) do r:SetShown(any) end
    d.strip:SetShown(any)
    for _, l in ipairs(d.stripLabels) do l:SetShown(any) end
    d.toggle:SetShown(any)
    d:SetHeight(charts and WHEN_H or WHEN_H_SHORT)
    if any then
        local w = FT.WhenSummary(itemID)
        local a1, a2, a3 = d.answers[1], d.answers[2], d.answers[3]
        a1.badge:Set("SELL")
        a1.text:SetText(w.sell and (FT.C("text", w.sell) .. FT.C("muted", "  ·  " .. (w.sellPct and string.format(L["priciest (%s): post just before"], FT.Pct(w.sellPct)) or L["priciest: post just before"])))
            or (w.busy and (FT.C("text", w.busy) .. FT.C("muted", "  ·  " .. L["sells most: post a little before"])) or FT.C("dim", L["its price by the hour comes in a few days"])))
        a2.badge:Set("BUY")
        a2.text:SetText(w.buy and (FT.C("text", w.buy) .. FT.C("muted", "  ·  " .. (w.buyPct and string.format(L["cheapest (%s)"], FT.Pct(w.buyPct)) or L["cheapest"])))
            or FT.C("dim", L["its price by the hour comes in a few days"]))
        a3.badge:Set("WAIT", L["DAY"])
        a3.text:SetText(w.day and (FT.C("text", w.day) .. FT.C("muted", "  ·  " .. L["busiest day of the week"])) or FT.C("dim", L["two weeks of sales first"]))
        -- the strip: its price by the hour when known (blue cheaper, gold pricier), else how much it sells
        local vals = hr.todPrice or hr.tod
        local lo, hi
        for h = 0, 23 do local x = vals[h]; if x then lo, hi = math.min(lo or x, x), math.max(hi or x, x) end end
        local sw = d.strip:GetWidth()
        if not sw or sw <= 0 then sw = 628 end
        local cw = (sw - 23 * 2) / 24
        local blue, mid, gold = { UI.RGB("blue") }, { UI.RGB("bg3") }, { UI.RGB("accent") }
        for h = 0, 23 do
            local c = d.cells[h + 1]
            c:ClearAllPoints()
            c:SetPoint("TOPLEFT", d.strip, "TOPLEFT", h * (cw + 2), 0)
            c:SetSize(cw, 22)
            local x = vals[h]
            local t = (x and hi and hi > lo) and (x - lo) / (hi - lo) or nil
            if not t then c:SetColorTexture(0.2, 0.2, 0.2, 0.6)
            elseif t < 0.45 then
                local k = t / 0.45
                c:SetColorTexture(blue[1] + (mid[1] - blue[1]) * k, blue[2] + (mid[2] - blue[2]) * k, blue[3] + (mid[3] - blue[3]) * k, 1)
            else
                local k = (t - 0.45) / 0.55
                c:SetColorTexture(mid[1] + (gold[1] - mid[1]) * k, mid[2] + (gold[2] - mid[2]) * k, mid[3] + (gold[3] - mid[3]) * k, 1)
            end
        end
        local nowH = tonumber(date("%H")) or 0
        d.nowMark:ClearAllPoints()
        d.nowMark:SetPoint("TOPLEFT", d.strip, "BOTTOMLEFT", nowH * (cw + 2), -1)
        d.nowMark:SetSize(cw, 2)
        for k, h in ipairs({ 0, 6, 12, 18 }) do
            local l = d.stripLabels[k]
            l:ClearAllPoints()
            l:SetPoint("TOPLEFT", d.strip, "BOTTOMLEFT", h * (cw + 2), -4)
            l:SetText(HourLabel(h))
        end
        d.toggle:SetLabel(charts and L["Hide the charts"] or L["Show the charts"])
        d.toggle:FitText(24)
    end
    if not hr then
        UI.FitBits(d.sum, "")
        UI.FitBits(d.advice, "")
        d.empty:SetText(L["Not enough sales seen yet for an hour-by-hour picture: the price robot needs 10 or more sold in four weeks. It looks at the whole auction house every hour."])
        d.empty:Show()
        return
    end
    d.empty:Hide()
    -- the last 48 hours, your clock under every 6th
    local vals, labels, total, watched = {}, {}, 0, 0
    for i, x in ipairs(hr.hours) do
        vals[i] = x.n
        if x.n then total, watched = total + x.n, watched + 1 end
        local hh = tonumber(date("%H", x.t))
        if hh % 6 == 0 then labels[i] = HourLabel(hh) end
    end
    d.hours:Set(vals, labels, nil)
    d.s1:SetText(string.format(L["%s sold in the %d hours watched; each bar an hour (faint: not watched)"], FT.Num(total), watched))
    -- the time of day, your clock
    local tv, tl = {}, {}
    for h = 0, 23 do
        tv[h + 1] = hr.tod[h]
        if h % 3 == 0 then tl[h + 1] = HourLabel(h) end
    end
    local bestAt, lowAt = Window(hr.tod)
    local best = {}
    if bestAt then for k = 0, 2 do best[(bestAt + k) % 24 + 1] = true end end
    local nowH = tonumber(date("%H")) + 1
    d.tod:Set(tv, tl, best, function(v) return string.format(L["%s/h"], FT.Num(math.floor(v + 0.5))) end, { now = nowH })
    d.s2:SetText(L["your clock, the last four weeks: sold an hour, on average"])
    -- its price by the hour: when it's cheapest (buy then) and priciest (post then)
    local dearAt, cheapAt, dearPct, cheapPct
    if hr.todPrice then
        local pv, lo, hi = {}, nil, nil
        for h = 0, 23 do
            local x = hr.todPrice[h]
            pv[h + 1] = x
            if x then lo, hi = math.min(lo or x, x), math.max(hi or x, x) end
        end
        dearAt, cheapAt = Window(hr.todPrice)
        local function Avg(at)
            if not at then return nil end
            local s = 0
            for k = 0, 2 do s = s + hr.todPrice[(at + k) % 24] end
            return s / 3 - 1
        end
        dearPct, cheapPct = Avg(dearAt), Avg(cheapAt)
        local dear, cheap = {}, {}
        if dearAt then for k = 0, 2 do dear[(dearAt + k) % 24 + 1] = true end end
        if cheapAt then for k = 0, 2 do cheap[(cheapAt + k) % 24 + 1] = true end end
        local span = (hi or 1) - (lo or 1)
        d.price:Set(pv, tl, dear, function(v) return FT.Pct(v - 1) end,
            { low = cheap, floor = (lo or 1) - math.max(span * 0.3, 0.005), now = nowH })
        UI.FitBits(d.s4, table.concat({ L["against its usual, your clock, two weeks"], FT.C("accent", L["gold: priciest"]),
            FT.C("blue", L["blue: cheapest"]) }, FT.C("dim", "  ·  ")))
    else
        UI.FitBits(d.s4, "")
    end
    -- the days of the week, from the two weeks of daily sales
    local days = FT.Feed.SoldDays and FT.Feed.SoldDays(itemID) or {}
    local sum, cnt = {}, {}
    for day, n in pairs(days) do
        local wd = tonumber(date("!%w", day * 86400)) -- 0 = Sunday (UTC days)
        sum[wd] = (sum[wd] or 0) + n
        cnt[wd] = (cnt[wd] or 0) + 1
    end
    local dv, dl, order = {}, {}, { 1, 2, 3, 4, 5, 6, 0 }
    local NAMES = { [0] = L["Sun"], L["Mon"], L["Tue"], L["Wed"], L["Thu"], L["Fri"], L["Sat"] }
    local bestDay, bestDayV
    for i, wd in ipairs(order) do
        dv[i] = cnt[wd] and sum[wd] / cnt[wd] or nil
        dl[i] = NAMES[wd]
        if dv[i] and (not bestDayV or dv[i] > bestDayV) then bestDay, bestDayV = i, dv[i] end
    end
    d.days:Set(dv, dl, bestDay and { [bestDay] = true } or nil)
    d.s3:SetText(L["the last two weeks, sold a day"])
    -- the summary, what to do first (a long line drops its last parts): when it sells, when to buy and to post
    local bits = {}
    local timed = cheapPct and dearPct and (dearPct - cheapPct) >= 0.02 -- a dip worth timing: 2%+ through the day
    if bestAt then
        bits[#bits + 1] = FT.C("accent", string.format(L["Sells most %s-%s"], HourLabel(bestAt), HourLabel(bestAt + 3)))
            .. FT.C("dim", " " .. L["your time"])
    end
    if bestDay then bits[#bits + 1] = string.format(L["best day: %s"], dl[bestDay]) end
    if lowAt then bits[#bits + 1] = string.format(L["quietest %s-%s"], HourLabel(lowAt), HourLabel(lowAt + 3)) end
    -- the line under it: when to buy and when to post
    local adv = {}
    if timed then
        adv[#adv + 1] = FT.C("blue", string.format(L["Cheapest %s-%s (%s): buy then"], HourLabel(cheapAt), HourLabel(cheapAt + 3), FT.Pct(cheapPct)))
        adv[#adv + 1] = FT.C("accent", string.format(L["priciest %s-%s (%s): post just before %s"], HourLabel(dearAt), HourLabel(dearAt + 3), FT.Pct(dearPct), HourLabel(dearAt)))
    elseif hr.todPrice then
        adv[#adv + 1] = L["Its price hardly moves through the day: post when it sells most"]
    else
        adv[#adv + 1] = FT.C("dim", L["Post a little before the busy hours (its price by the hour comes in a few days)"])
    end
    -- (the old summary lines stay hidden: the three answers say it)
end

---------------------------------------------------------------------------
-- A craft, laid out: every material and what it costs (bought, from a vendor, or crafted yourself), what the
-- product sells for, the profit - and against buying the product ready-made
---------------------------------------------------------------------------
local craftWin

local function CraftWindow()
    if craftWin then return craftWin end
    local d = UI.Dialog("WolfOfBootyBayCraft", 520, 400, { x = 40 })
    UI.DialogHead(d)
    -- (Update 87) the profession is a link: its card (what pays at it, the climb to 300, Level it up)
    d.subBtn = CreateFrame("Button", nil, d)
    d.subBtn:SetPoint("TOPLEFT", d.title, "BOTTOMLEFT", 0, -2)
    d.subBtn:SetPoint("RIGHT", d, "RIGHT", -16, 0)
    d.subBtn:SetHeight(16)
    d.sub = UI.Text(d.subBtn, 11, "muted")
    d.sub:SetPoint("LEFT", 0, 0)
    d.sub:SetPoint("RIGHT", 0, 0)
    d.subBtn:SetScript("OnClick", function() if d.prof and FT.Link then d:Hide(); FT.Link.Open("prof", d.prof) end end)
    d.subBtn:SetScript("OnEnter", function(self) if d.prof and FT.Link then FT.Link.Tip(self, "prof", d.prof) end end)
    d.subBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    d.close = UI.Button(d, L["Close"], 10, 22, "default", function() d:Hide() end)
    d.close:FitText(24)
    d.close:SetPoint("TOPRIGHT", -14, -14)
    d.chart = UI.Button(d, L["Chart"], 10, 22, "default", function() if d.itemID then FT.OpenItem(d.itemID) end end)
    d.chart.Show = d.chart.Hide -- v0.42: no Chart button in popups
    d.chart:Hide()
    d.chart:FitText(24)
    d.chart:SetPoint("RIGHT", d.close, "LEFT", -6, 0)
    d.shop = UI.Button(d, L["Shopping list"], 10, 22, "default", function()
        local ids = {}
        -- (v0.68) how many one craft takes, and the most to pay: a tenth over today's price (187: less where the craft makes less)
        local over = FT.Calls and d.made and FT.Calls.MatsOver(d.made) or 1.1
        for _, p in ipairs(d.parts or {}) do
            -- (89.10) only what comes from the auction house: not a vendor's (vendor~ was let through), nor what you craft
            if p.source == "ah" then ids[#ids + 1] = { id = p.itemID, qty = p.qty, max = p.unit and p.unit * over } end
        end
        FT.Shop.Click(d.shop, L["Wolf: "] .. (FT.Item(d.itemID) or "craft"), ids)
    end)
    d.shop:FitText(24)
    d.shop:SetPoint("RIGHT", d.chart, "LEFT", -6, 0)
    d.shop:SetTip(L["Shopping list"], L["The materials to buy (not the vendor ones) on the auction house tab's Buy list, and an Auctionator shopping list too when it's installed."])
    -- v0.43: where the recipe comes from, and whether it's on the auction house (click: the recipe in Market)
    d.recipe = CreateFrame("Button", nil, d)
    d.recipe:SetPoint("TOPLEFT", 16, -56)
    d.recipe:SetPoint("RIGHT", d, "RIGHT", -16, 0)
    d.recipe:SetHeight(20)
    d.recipe.icon = UI.Icon(d.recipe, 16)
    d.recipe.icon:SetPoint("LEFT", 0, 0)
    d.recipe.text = UI.Text(d.recipe, 12, "text")
    d.recipe.text:SetPoint("LEFT", d.recipe.icon, "RIGHT", 8, 0)
    d.recipe.text:SetPoint("RIGHT", 0, 0)
    d.recipe:SetScript("OnClick", function(self)
        if self.itemID and not UI.ItemClick(self.itemID) then FT.OpenItem(self.itemID) end
    end)
    d.recipe:SetScript("OnEnter", function(self)
        local src = self.src
        if not src then return end
        if self.itemID then UI.TipItem(self, self.itemID) else GameTooltip:SetOwner(self, "ANCHOR_RIGHT") end
        GameTooltip:AddLine(" ")
        if src.trainer then
            GameTooltip:AddLine(L["No recipe item teaches it: a profession trainer does."], 0.75, 0.78, 0.82, true)
        else
            local v = src.vendor
            if v then
                GameTooltip:AddLine(string.format(L["Sold by %s in %s"], v.n or "?", v.z or "?"), 1, 0.82, 0, true)
                if v.p then GameTooltip:AddLine(string.format(L["for %s"], FT.Money(v.p, "short")) .. (v.l and ("  ·  " .. L["limited stock: it comes back over time"]) or ""), 0.75, 0.78, 0.82, true) end
                GameTooltip:AddLine(v.by and string.format(L["Seen by %s (Wolf network)"], v.by) or L["Seen by you"], 0.58, 0.55, 0.5)
            end
            if src.line then GameTooltip:AddLine(src.line, 0.75, 0.78, 0.82, true) end
            local lines = FT.Where and src.items[1] and FT.Where.Lines(src.items[1], 5) or {}
            for i = 2, #lines do GameTooltip:AddLine(lines[i], 0.75, 0.78, 0.82, true) end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(L["Click: the recipe on the Market page."], 0.58, 0.55, 0.5)
        end
        GameTooltip:Show()
    end)
    d.recipe:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local panel = UI.Panel(d, "bg0", "line")
    d.panel = panel
    panel:SetPoint("TOPLEFT", 12, -60)
    panel:SetPoint("BOTTOMRIGHT", -12, 92)
    local cols = {
        { key = "name", title = L["Material"], width = "fill" },
        { key = "qty", title = L["Qty"], width = 40, justify = "RIGHT" },
        { key = "unit", title = L["Each"], width = 80, justify = "RIGHT" },
        { key = "total", title = L["Total"], width = 80, justify = "RIGHT" },
        { key = "from", title = L["From"], width = 70, justify = "RIGHT" },
    }
    d.header = UI.Header(panel, cols, function() end)
    d.header:SetPoint("TOPLEFT", 1, -1)
    d.header:SetPoint("TOPRIGHT", -1, -1)
    local FROM = { ah = "AH", vendor = "Vendor", craft = "Craft it" }
    d.list = UI.List(panel, {
        rowHeight = 24, cols = cols,
        update = function(row, p)
            row.cells.name:SetText(FT.ItemText(p.itemID, 30))
            row.cells.qty:SetText(FT.Num(p.qty))
            row.cells.unit:SetText(p.unit and FT.Money(math.floor(p.unit), "short") or FT.C("dim", L["no price"]))
            row.cells.total:SetText(p.total and FT.Money(math.floor(p.total), "short") or "")
            row.cells.from:SetText(FT.C("dim", FROM[p.source or ""] and L[FROM[p.source]] or ""))
        end,
        -- (Update 87) a material: its card (where it comes from is on it)
        onClick = function(p, button, row) if FT.Link then FT.Link.ItemClick(p.itemID, button, row) elseif not UI.ItemClick(p.itemID) then FT.OpenItem(p.itemID) end end,
        onEnter = function(row, p)
            UI.TipItem(row, p.itemID)
            -- (Update 87) where you'd farm it instead of buying it
            local farm = p.source ~= "vendor" and FT.Link and FT.Link.SpotsWith(p.itemID)[1]
            if farm then
                local sp = farm.x.spot
                GameTooltip:AddLine(string.format(L["Or farm it: %s, %s (about %s an hour)"], L[sp.n] or sp.n, L[sp.zone] or sp.zone,
                    FT.Num(math.floor(farm.n + 0.5))), 0.4, 0.9, 0.4, true)
                GameTooltip:Show()
            end
        end,
    })
    d.list:SetPoint("TOPLEFT", d.header, "BOTTOMLEFT", 0, -2)
    d.list:SetPoint("BOTTOMRIGHT", -1, 2)
    d.sum = {}
    -- (v0.51) each row one line, label and answer on its middle (money icons made the answer sit lower), clear of
    -- the window's bottom edge
    for i = 1, 4 do
        local row = CreateFrame("Frame", nil, d)
        row:SetPoint("BOTTOMLEFT", 18, 86 - i * 18)
        row:SetPoint("RIGHT", d, "RIGHT", -18, 0)
        row:SetHeight(18)
        local l = UI.Text(row, 12, "muted")
        l:SetPoint("LEFT", 0, 0)
        local r = UI.Text(row, 12, "text", "RIGHT")
        r:SetPoint("RIGHT", 0, 0)
        r:SetPoint("LEFT", l, "RIGHT", 12, 0)
        if r.SetWordWrap then r:SetWordWrap(false) end
        d.sum[i] = { l, r }
    end
    d:Hide()
    craftWin = d
    return d
end

function FT.ShowCraft(r)
    if not r then return end
    local d = CraftWindow()
    local e = FT.Craft.Eval(r)
    d.itemID = r.output
    d.icon:SetItem(r.output)
    d.title:SetText(FT.ItemText(r.output, 34) .. ((r.outputQty or 1) > 1 and FT.C("dim", "  x" .. r.outputQty) or ""))
    local known = next(r.knownBy or {}) ~= nil
    local who = {}
    for name in pairs(r.knownBy or {}) do who[#who + 1] = name end
    d.prof = r.prof
    d.sub:SetText(FT.C("accent", L[r.prof or "?"]) .. (known and ("  ·  " .. FT.C("up", L["Known by"] .. " " .. table.concat(who, ", "))) or ""))
    d.parts, d.made = e.parts, r
    d.list:SetItems(e.parts or {})
    -- the recipe: a trainer, a merchant, a drop - and on the auction house or not
    local src = FT.Craft.RecipeSource and FT.Craft.RecipeSource(r)
    d.recipe.src = src
    d.recipe:SetShown(src ~= nil)
    d.panel:SetPoint("TOPLEFT", 12, src and -82 or -60)
    d:SetHeight(src and 422 or 400)
    if src then
        local ah = src.ah
        d.recipe.itemID = ah and ah.id or src.items[1]
        d.recipe.icon:SetShown(d.recipe.itemID ~= nil)
        if d.recipe.itemID then d.recipe.icon:SetItem(d.recipe.itemID) end
        local parts = {}
        local from
        if src.trainer then
            from = L["a trainer"]
        elseif src.line and src.how ~= "drop" and src.how ~= "world" and src.how ~= "box" then
            from = src.line -- Merchant's Favor, a vendor, a quest, Wolf's note: what the sources say
        elseif src.vendor then
            from = string.format(L["%s (vendor), %s"], src.vendor.n or "?", src.vendor.z or "?")
        elseif src.line then
            from = src.line
        else
            from = L["not in Wolf's sources yet"]
        end
        parts[1] = FT.C("accent", L["Recipe:"]) .. " " .. from
        if not src.trainer then
            if ah and ah.listed > 0 then
                parts[2] = FT.C("up", string.format(L["on the AH %s"], FT.Money(ah.price, "short"))) .. FT.C("dim", ", " .. string.format(L["%s listed"], FT.Num(ah.listed)))
            elseif ah then
                parts[2] = FT.C("dim", string.format(L["not on the AH (last %s)"], FT.Money(ah.price, "short")))
            else
                parts[2] = FT.C("dim", L["never seen on the AH"])
            end
        end
        UI.FitBits(d.recipe.text, table.concat(parts, FT.C("dim", "  ·  ")))
    end
    local qty = r.outputQty or 1
    local buyReady = FT.Price(r.output)
    local rows = {
        { L["Materials cost"], e.cost and FT.Money(math.floor(e.cost), "short") or FT.C("dim", L["no price"]) },
        { L["Sells for"] .. (e.via == "vendor" and (" (" .. L["vendor"] .. ")") or ""), e.revenue and FT.Money(math.floor(e.revenue), "short") or FT.C("dim", L["no price"]) },
        { L["Profit"], e.profit and FT.C(e.profit >= 0 and "up" or "down", FT.Money(math.floor(e.profit), "short")) or "" },
    }
    if buyReady and e.cost then
        local ready = buyReady * qty
        local diff = ready - e.cost
        rows[#rows + 1] = { L["Need it yourself?"], diff > 0
            and FT.C("up", string.format(L["craft it: saves %s"], FT.Money(math.floor(diff), "short")))
            or FT.C("accent", string.format(L["buy it: %s cheaper"], FT.Money(math.floor(-diff), "short"))) }
    end
    for i, s in ipairs(d.sum) do
        local row = rows[i]
        s[1]:SetText(row and row[1] or "")
        s[2]:SetText(row and row[2] or "")
    end
    d:Show()
    d:Raise()
end

---------------------------------------------------------------------------
-- The session panel: small, movable, on screen only while a session runs
---------------------------------------------------------------------------
-- (Update 160, Jay's picks: H1 - S1 open, S2's strip folded - with T2's sizes and one size switch)
-- (Update 166, Jay: "the trackers just have two sizes... it shouldn't be anything more than that") Two sizes, the
-- switch in the same corner on both; a right-click anywhere on the tracker flips between them too:
--   Strip  one line: the time, what it's made, gold an hour, pause, stop
--   Full   where and how long, what it's made large with gold an hour beside it, the kind of run in a line (pockets,
--          boxes opened, dungeon runs), the finds with their icons (the newest lit for a moment), N more · Details
-- It's pinned by its top-right corner, so the switch, pause and stop never move when it changes size (it was pinned
-- by its middle, and Top 3, the strip's hover drop-down and the mouse wheel changing the size made it jump out from
-- under the mouse - all three gone). The wheel scrolls Full's finds. The bottom corner of Full drags more or fewer
-- rows. Size, place and rows are kept after /reload.
local hud
local HUD_MIN, HUD_MAX, HUD_DEFAULT, ROW_H = 3, 14, 6, 18
local JUST_LOOTED = 6 -- seconds the newest find stays lit
local FULL_W = 270

local function HudRows()
    local n = FT.db.ui and FT.db.ui.hudRows
    return math.max(HUD_MIN, math.min(HUD_MAX, tonumber(n) or HUD_DEFAULT))
end
-- (Update 174, Jay: "remove the slim version too. It should just be a full version... then it goes back into the
-- minimap icon") one size: Full. The Strip (and Top 3, folded before it) went; Put it away sends it to the minimap
-- button. A size saved from before is let go
local function HudSize() return "full" end
FT.HudSize = HudSize

local function HudRowTip(self)
    local it = self.item
    if not it then return end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    if GameTooltip.SetItemByID then GameTooltip:SetItemByID(it.id) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine(L["Found"], "x" .. FT.Num(it.qty), 0.8, 0.82, 0.86, 1, 1, 1)
    if FT.Session.IsBound(it.id) then
        -- (Update 168) bound when picked up: the vendor or disenchanting, whichever pays more
        local vendor, de = FT.VendorSell(it.id), FT.Session.DEFor(it.id)
        GameTooltip:AddDoubleLine(L["A vendor pays"], vendor and FT.Money(vendor, "short") or L["nothing"], 0.8, 0.82, 0.86, 1, 1, 1)
        if de then GameTooltip:AddDoubleLine(L["Disenchanted"], FT.Money(math.floor(de), "short"), 0.8, 0.82, 0.86, 1, 1, 1) end
        GameTooltip:AddLine(L["Binds when picked up: counted at the vendor's price or disenchanted, whichever pays more."], 0.6, 0.64, 0.7, true)
    elseif it.via == "box" then
        GameTooltip:AddLine(L["Counted at what one holds on average: its coin and what's inside, at their prices. Open it and what comes out counts instead."], 0.6, 0.64, 0.7, true)
    elseif FT.Session.IsGear(it.id) then
        -- (Update 160) gear: each way it pays
        local vendor, sold, de = FT.Session.GearWays(it.id)
        if vendor then GameTooltip:AddDoubleLine(L["A vendor pays"], FT.Money(vendor, "short"), 0.8, 0.82, 0.86, 1, 1, 1) end
        GameTooltip:AddDoubleLine(L["The auction house sold one for"], sold and FT.Money(math.floor(sold), "short") or L["no sale seen"], 0.8, 0.82, 0.86, 1, 1, 1)
        if de then GameTooltip:AddDoubleLine(L["Disenchanted"], FT.Money(math.floor(de), "short"), 0.8, 0.82, 0.86, 1, 1, 1) end
        GameTooltip:AddLine(L["Counted at the vendor's price unless the auction house was seen selling it."], 0.6, 0.64, 0.7, true)
    end
    if it.thenUnit and it.via ~= "box" then
        GameTooltip:AddDoubleLine(L["Worth each when found"], FT.Money(math.floor(it.thenUnit), "short"), 0.8, 0.82, 0.86, 1, 1, 1)
    end
    if it.unit then
        local ch = it.thenUnit and it.thenUnit > 0 and (it.unit / it.thenUnit - 1) or nil
        GameTooltip:AddDoubleLine(L["Worth each now"], FT.Money(math.floor(it.unit), "short") .. (ch and ("  " .. FT.Pct(ch)) or ""), 0.8, 0.82, 0.86, 1, 1, 1)
        GameTooltip:AddDoubleLine(L["All of them"], FT.Money(math.floor(it.value), "short"), 0.8, 0.82, 0.86, 1, 1, 1)
    end
    if it.via ~= "box" then GameTooltip:AddLine(L["Price from"] .. ": " .. FT.PriceFrom(it.id), 0.6, 0.64, 0.7, true) end
    GameTooltip:Show()
end

-- a text's size, changed with the panel's (one font: the theme's)
local function HudFont(fs, n)
    if fs.hudSize ~= n then fs.hudSize = n; fs:SetFont(UI.FONT, UI.Size(n), "") end
end

local function ItemIcon(id)
    if C_Item and C_Item.GetItemIconByID then
        local ok, icon = pcall(C_Item.GetItemIconByID, id)
        if ok and icon then return icon end
    end
    return GetItemIcon and GetItemIcon(id) or nil
end

-- a small glyph button (pause, stop): no frame, just the glyph, brighter on hover
-- (Update 172, Jay's tracker Fix A: "make sure the icons are easier to read and you can differentiate between them")
-- every control in a small box of its own; pause gold, stop red, then a gap, then the two window controls
local CTRL_W, CTRL_H, CTRL_GAP, CTRL_SPLIT = 22, 20, 3, 8
local function CtrlBox(b)
    b:SetSize(CTRL_W, CTRL_H)
    b.box = UI.Tex(b, "BACKGROUND", "bg2", 1)
    b.box:SetAllPoints()
    b.edge = UI.Border(b, "line", 1)
end
local function Glyph(parent, glyph, tip, onClick, color)
    local b = CreateFrame("Button", nil, parent)
    CtrlBox(b)
    b:SetFrameLevel(parent:GetFrameLevel() + 10)
    b.color = color or "muted"
    b.tex = b:CreateTexture(nil, "OVERLAY")
    b.tex:SetSize(11, 11)
    b.tex:SetPoint("CENTER")
    b.tex:SetTexture(FT.MEDIA .. glyph)
    b.tex:SetVertexColor(UI.RGB(b.color))
    b.tip = tip
    b:SetScript("OnClick", function() onClick() end)
    b:SetScript("OnEnter", function(self) self.tex:SetVertexColor(UI.RGB("text")); UI.TipText(self, self.tip) end)
    b:SetScript("OnLeave", function(self) self.tex:SetVertexColor(UI.RGB(self.color)); GameTooltip:Hide() end)
    function b:SetGlyph(g, t) self.tex:SetTexture(FT.MEDIA .. g); self.tip = t end
    return b
end

local function BuildHUD()
    UI.ResolveFont()
    local h = CreateFrame("Frame", "WolfOfBootyBaySession", UIParent)
    h:SetSize(FULL_W, 120)
    h:SetFrameStrata("MEDIUM")
    h:SetClampedToScreen(true)
    h:EnableMouse(true)
    h:SetMovable(true)
    h:RegisterForDrag("LeftButton")
    h:SetScript("OnDragStart", h.StartMoving)
    -- (Update 166) pinned by its top-right corner wherever it's put: changing size grows it down and to the left
    local function PinTopRight(self)
        local r, t = self:GetRight(), self:GetTop()
        if not (r and t) then return end
        self:ClearAllPoints()
        self:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", r, t)
        FT.db.ui = FT.db.ui or {}
        FT.db.ui.hud = { "TOPRIGHT", "BOTTOMLEFT", r, t }
    end
    h:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        PinTopRight(self)
    end)
    local pos = FT.db.ui and FT.db.ui.hud
    if pos then h:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else h:SetPoint("RIGHT", UIParent, "RIGHT", -60, 80) end
    if not (pos and pos[1] == "TOPRIGHT" and pos[2] == "BOTTOMLEFT") then PinTopRight(h) end
    -- (Update 166, Jay: "if they want to right click and expand past that, they can") a right-click: the other size
    UI.Skin(h, "popup", "bg1", 0.92)
    h.dot = UI.Dot(h, 7, "up", 1, "OVERLAY")
    -- Full's top line: where and how long (the newest find for a moment instead)
    h.title = UI.Text(h, 11, "muted")
    -- (Update 168, Jay's S1 + F2) put it away: the session keeps running (a green dot on the minimap button says so;
    -- its right-click brings the tracker back)
    -- (Update 172, Fix A) a chevron down in its own box (it was a "-", the same as the size switch's bar)
    h.hide = CreateFrame("Button", nil, h)
    CtrlBox(h.hide)
    h.hide:SetFrameLevel(h:GetFrameLevel() + 10)
    h.hide:SetPoint("TOPRIGHT", -5, -5)
    h.hide.dots = {}
    for i, xy in ipairs({ { -4, 2 }, { -2, 0 }, { 0, -2 }, { 2, 0 }, { 4, 2 } }) do
        local t = UI.Tex(h.hide, "OVERLAY", "muted", 1)
        t:SetSize(2, 2)
        t:SetPoint("CENTER", xy[1], xy[2])
        h.hide.dots[i] = t
    end
    local function HideInk(self, c) for _, t in ipairs(self.dots) do UI.SetTexColor(t, c, 1) end end
    h.hide:SetScript("OnClick", function() FT.Session.SetOnScreen(false) end)
    h.hide:SetScript("OnEnter", function(self)
        HideInk(self, "text")
        UI.TipText(self, L["Put it away"], L["The session keeps running. Right-click the minimap button to bring the tracker back."])
    end)
    h.hide:SetScript("OnLeave", function(self) HideInk(self, "muted"); GameTooltip:Hide() end)
    h.stop = Glyph(h, "stop", L["Stop the session"], function() FT.Session.Stop() end, "down")
    h.stop:SetPoint("RIGHT", h.hide, "LEFT", -CTRL_SPLIT, 0)
    h.pause = Glyph(h, "pause", L["Pause"], function() FT.Session.Pause() end, "accent")
    h.pause:SetPoint("RIGHT", h.stop, "LEFT", -CTRL_GAP, 0)
    -- the strip's time
    h.time = UI.Text(h, 11, "dim")
    -- what it's made, and gold an hour beside it (T2: a size apart, both read at a glance)
    h.worth = UI.Text(h, 25, "text")
    h.rate = UI.Text(h, 17, "up")
    -- (Update 168) each number says what it is: "made" and "/hr" on the strip, MADE and AN HOUR over Full's two tiles
    h.madeLbl = UI.Text(h, 10, "muted")
    h.hourLbl = UI.Text(h, 10, "muted")
    h.sep = UI.Text(h, 11, "dim")
    h.sep:SetText("·")
    h.tileA = UI.RoundTex(h, "BACKGROUND", "bg2", 0.9, nil, nil, 4)
    h.tileB = UI.RoundTex(h, "BACKGROUND", "bg2", 0.9, nil, nil, 4)
    h.rateHit = CreateFrame("Frame", nil, h)
    h.rateHit:SetAllPoints(h.rate)
    h.rateHit:EnableMouse(true)
    h.rateHit:SetScript("OnEnter", function(self)
        local sm = h.sum
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(L["Gold an hour"], 1, 1, 1)
        if sm and sm.perHour then
            GameTooltip:AddDoubleLine(L["Everything you found"], FT.Money(math.floor(sm.perHour), "short"), 0.8, 0.82, 0.86, 1, 1, 1)
            if sm.perHourNoBest and sm.bestItem then
                GameTooltip:AddDoubleLine(string.format(L["Without your best find (%s)"], FT.ItemText(sm.bestItem.id, 20)),
                    FT.Money(math.floor(sm.perHourNoBest), "short"), 0.8, 0.82, 0.86, 1, 1, 1)
            end
        end
        GameTooltip:AddLine(L["At market prices. Shown from 10 minutes in: a lucky first minute would make it look far bigger than it is."], 0.6, 0.64, 0.7, true)
        GameTooltip:Show()
    end)
    h.rateHit:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- (Update 170, KiraFarm) over MADE: market and vendor worth side by side, as totals and an hour (the floor and the
    -- hopeful number), and how many prices are from when it was found (the price went missing since)
    h.worthHit = CreateFrame("Frame", nil, h)
    h.worthHit:SetAllPoints(h.worth)
    h.worthHit:EnableMouse(true)
    h.worthHit:SetScript("OnEnter", function(self)
        local sm = h.sum
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(L["Made"], 1, 1, 1)
        if sm then
            GameTooltip:AddDoubleLine(L["At market prices"], FT.Money(math.floor(sm.worth), "short")
                .. (sm.perHour and FT.C("dim", "  " .. FT.Money(math.floor(sm.perHour), "short") .. L["/hr"]) or ""), 0.8, 0.82, 0.86, 1, 1, 1)
            GameTooltip:AddDoubleLine(L["At a vendor"], FT.Money(math.floor(sm.vendorWorth or 0), "short")
                .. (sm.vendorPerHour and FT.C("dim", "  " .. FT.Money(math.floor(sm.vendorPerHour), "short") .. L["/hr"]) or ""), 0.8, 0.82, 0.86, 1, 1, 1)
            if (sm.stale or 0) > 0 then
                GameTooltip:AddLine(string.format(L["%d priced as when you found them: their price went missing since."], sm.stale), 0.6, 0.64, 0.7, true)
            end
        end
        GameTooltip:Show()
    end)
    h.worthHit:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- Full: the kind of run in a line
    h.kind = UI.Text(h, 11, "muted")
    h.kindBg = UI.RoundTex(h, "BACKGROUND", "bg2", 0.9, nil, nil, 4)
    h.kindBg:SetPoint("TOPLEFT", h.kind, "TOPLEFT", -6, 4)
    h.kindBg:SetPoint("BOTTOMRIGHT", h.kind, "BOTTOMRIGHT", 6, -4)
    h.rule = UI.Tex(h, "ARTWORK", "line", 0.9)
    h.rule:SetHeight(1)
    -- the finds: a frame each, so a hover shows the item, then and now
    h.rows = {}
    for i = 1, HUD_MAX do
        local r = CreateFrame("Button", nil, h)
        r:SetHeight(ROW_H)
        r.hl = UI.Tex(r, "BACKGROUND", "up", 0.12)
        r.hl:SetAllPoints()
        r.hl:Hide()
        r.hover = UI.Tex(r, "BACKGROUND", "text", 0.06)
        r.hover:SetAllPoints()
        r.hover:Hide()
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(13, 13)
        r.icon:SetPoint("LEFT", 4, 0)
        r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.l = UI.Text(r, 11, "text")
        r.l:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
        r.l:SetPoint("RIGHT", r, "RIGHT", -58, 0)
        r.r = UI.Text(r, 11, "text", "RIGHT")
        r.r:SetPoint("RIGHT", -3, 0)
        r:SetScript("OnEnter", function(self) self.hover:Show(); HudRowTip(self) end)
        r:SetScript("OnLeave", function(self) self.hover:Hide(); GameTooltip:Hide() end)
        r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        r:SetScript("OnClick", function(self, button)
            if button == "RightButton" then return end
            if self.item and not UI.ItemClick(self.item.id) then FT.OpenItem(self.item.id) end
        end)
        r:EnableMouseWheel(true)
        r:SetScript("OnMouseWheel", function(_, d)
            if HudSize() ~= "full" then return end
            h.offset = math.max(0, math.min((h.total or 0) - HudRows(), (h.offset or 0) - d))
            FT.UpdateHUD()
        end)
        h.rows[i] = r
    end
    -- the scrollbar: a thin track and a thumb, only when there is more than fits
    h.track = UI.Tex(h, "ARTWORK", "line", 0.8)
    h.track:SetWidth(2)
    h.thumb = UI.Tex(h, "OVERLAY", "muted", 0.9)
    h.thumb:SetWidth(2)
    h.offset = 0
    -- N more · Details
    h.more = CreateFrame("Button", nil, h)
    h.more:SetHeight(16)
    h.more.t = UI.Text(h.more, 11, "accent")
    h.more.t:SetPoint("LEFT", 0, 0)
    h.more:SetScript("OnClick", function() FT.Show("sessions") end)
    h.more:SetScript("OnEnter", function(self) UI.TipText(self, L["Details"], L["Everything this session found, then and now, in You > Sessions."]) end)
    h.more:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- the corner to drag: more or fewer rows (Full)
    h.grip = CreateFrame("Button", nil, h)
    h.grip:SetSize(12, 12)
    h.grip:SetPoint("BOTTOMRIGHT", -2, 2)
    h.grip.tex = h.grip:CreateTexture(nil, "OVERLAY")
    h.grip.tex:SetAllPoints()
    h.grip.tex:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    h.grip:SetScript("OnEnter", function(self) UI.TipText(self, L["More rows"], L["Drag down for more rows, up for fewer."]) end)
    h.grip:SetScript("OnLeave", function() GameTooltip:Hide() end)
    h.grip:SetScript("OnMouseDown", function(self)
        local _, y = GetCursorPosition()
        self.startY, self.startRows = y / UIParent:GetEffectiveScale(), HudRows()
    end)
    h.grip:SetScript("OnMouseUp", function(self) self.startY = nil end)
    h.grip:SetScript("OnUpdate", FT.Safe(function(self)
        if not self.startY then return end
        local _, y = GetCursorPosition()
        y = y / UIParent:GetEffectiveScale()
        local rows = math.max(HUD_MIN, math.min(HUD_MAX, self.startRows + math.floor((self.startY - y) / ROW_H + 0.5)))
        if rows ~= HudRows() then
            FT.db.ui = FT.db.ui or {}
            FT.db.ui.hudRows = rows
            FT.UpdateHUD()
        end
    end)) -- (Update 85.4: FT.Safe - an error stops it instead of repeating every frame)
    h.elapsed = 0
    -- (Update 168) a redraw that fails is logged once a minute at most and tried again the next second: before, three
    -- in a row stopped it (FT.Safe) and the tracker froze until a /reload
    h:SetScript("OnUpdate", function(self, e)
        self.elapsed = self.elapsed + e
        if self.elapsed < 1 then return end
        self.elapsed = 0
        local ok, err = pcall(FT.TickHUD)
        if not ok and GetTime() - (self.errAt or -60) >= 60 then
            self.errAt = GetTime()
            FT.Error("tracker: " .. tostring(err))
        end
    end)
    hud = h
    return h
end

-- the kind of run, in a line (Full): a dungeon's runs, boxes opened, pockets picked (nil: an ordinary session)
local function KindLine(sum)
    if sum.boxesOpened then
        return string.format(L["Boxes opened: %d of %d"], sum.boxesOpened, sum.boxesOpened + (sum.boxesLeft or 0))
            .. FT.C("dim", "  ·  ") .. string.format(L["each one %s"], FT.C("up", FT.Money(math.floor(sum.boxEach), "short")))
    end
    if sum.runs then
        return string.format(sum.runs == 1 and L["%d run"] or L["%d runs"], sum.runs) .. FT.C("dim", "  ·  ")
            .. string.format(L["%d min a run"], math.floor(sum.runSecs / 60 + 0.5)) .. FT.C("dim", "  ·  ")
            .. FT.C("up", string.format(L["%s a run"], FT.Money(math.floor(sum.runWorth), "short")))
            .. FT.C("dim", "  ·  " .. string.format(L["this one %s"], FT.Money(math.floor(math.max(0, sum.thisRun or 0)), "short")))
    end
    if sum.pockets and sum.pockets >= 3 then
        return string.format(L["%d pockets"], sum.pockets) .. FT.C("dim", "  ·  ")
            .. string.format(L["%s a pocket"], FT.C("up", FT.Money(math.floor(sum.pocketEach), "short")))
    end
    return nil
end
FT.HudKindLine = KindLine

-- the finds as rows: gold first when it's among them (looted, traded, from pockets and boxes, one row), then items
local function HudLines(s, sum)
    local lines = {}
    local gold = (sum.money or 0) + (sum.trade or 0)
    if gold ~= 0 then
        local parts = {}
        if (s.pocketGold or 0) > 0 then parts[#parts + 1] = string.format(L["pockets %s"], FT.Money(s.pocketGold, "short")) end
        if (s.boxGold or 0) > 0 then parts[#parts + 1] = string.format(L["boxes %s"], FT.Money(s.boxGold, "short")) end
        local rest = (sum.money or 0) - (s.pocketGold or 0) - (s.boxGold or 0)
        if rest > 0 and #parts > 0 then parts[#parts + 1] = string.format(L["looted %s"], FT.Money(rest, "short")) end
        if #parts == 0 and (sum.money or 0) > 0 then parts[#parts + 1] = string.format(L["looted %s"], FT.Money(sum.money, "short")) end
        if (sum.trade or 0) ~= 0 then parts[#parts + 1] = string.format(L["traded %s"], ((sum.trade < 0) and "-" or "") .. FT.Money(math.abs(sum.trade), "short")) end
        lines[#lines + 1] = { gold = true, value = gold, text = L["Gold"] .. "  " .. FT.C("dim", table.concat(parts, " · ")) }
    end
    for _, it in ipairs(sum.items) do
        local tag = it.via == "box" and FT.C("dim", "  " .. L["box"])
            or (it.via == "de" and FT.C("dim", "  " .. L["disenchant"]))
            or (it.via == "vendor" and (FT.Session.IsGear(it.id) or FT.Session.IsBound(it.id)) and FT.C("dim", "  " .. L["vendor"])) or ""
        lines[#lines + 1] = { item = it, value = it.value, text = FT.ItemText(it.id, 22) .. FT.C("dim", " " .. FT.Num(it.qty)) .. tag }
    end
    -- by worth: the gold row where its worth puts it
    table.sort(lines, function(a, b)
        if (a.value or 0) ~= (b.value or 0) then return (a.value or 0) > (b.value or 0) end
        return (a.item and a.item.id or 0) < (b.item and b.item.id or 0)
    end)
    return lines
end

local HudDrawn
local function HudClock(secs)
    secs = math.floor(secs)
    return secs >= 3600 and string.format("%d:%02d", math.floor(secs / 3600), math.floor(secs % 3600 / 60))
        or string.format("%d:%02d", math.floor(secs / 60), secs % 60)
end
function FT.UpdateHUD()
    local S = FT.Session
    local s = S.Current()
    -- (v0.57) a farming session (it ran by itself) shows nothing on screen; (v0.61) unless it's pinned from the
    -- minimap's session card - and a session of yours can be taken off the screen there too
    if not s or not FT.Session.OnScreen(s) then
        if hud then hud:Hide() end
        return
    end
    local h = hud or BuildHUD()
    h:Show()
    local sum = S.Summary(s)
    h.sum = sum
    local size = HudSize() -- (Update 174: always Full)
    local rowsShown = HudRows()
    UI.SetTexColor(h.dot, s.paused and "accent" or "up", 1)
    h.pause:SetGlyph(s.paused and "play" or "pause", s.paused and L["Resume"] or L["Pause"])
    local clock = HudClock(sum.secs)
    local rateIn = string.format(L["in %dm"], math.ceil((sum.rateIn or 0) / 60))
    local rateText = sum.perHour and FT.Money(math.floor(sum.perHour), "short") or FT.C("dim", rateIn)
    h.worth:SetText(FT.Money(math.floor(sum.worth), "short"))
    h.rate:SetText(rateText)
    -- the newest find, lit for a moment
    local fresh = s.lastT and time() - s.lastT <= JUST_LOOTED and s.lastLoot or nil
    h.fresh, h.ofSession = fresh, s
    -- layout
    for _, x in ipairs({ h.dot, h.title, h.time, h.worth, h.rate, h.kind, h.kindBg, h.rule, h.more, h.grip, h.track, h.thumb,
        h.madeLbl, h.hourLbl, h.sep, h.tileA, h.tileB }) do x:ClearAllPoints() end
    local y
    do
        -- F2: the top line, then MADE and AN HOUR in two tiles the same size
        HudFont(h.worth, 18)
        HudFont(h.rate, 18)
        h.dot:SetPoint("LEFT", h, "TOPLEFT", 11, -16)
        h.title:SetPoint("LEFT", h.dot, "RIGHT", 7, 0)
        h.title:SetPoint("RIGHT", h.pause, "LEFT", -4, 0)
        if fresh then
            h.title:SetText(FT.C("up", "+" .. FT.Num(s.lastN or 1) .. " " .. FT.ItemText(fresh, 20)))
        else
            h.titleText = s.paused and FT.C("accent", s.afk and L["paused (AFK)"] or L["paused"]) or (S.Label(s) or s.zone or "")
            h.title:SetText(h.titleText .. FT.C("dim", " · " .. clock))
        end
        h.title:Show(); h.time:Hide(); h.sep:Hide()
        local tw = math.floor((FULL_W - 16 - 6) / 2)
        h.tileA:SetPoint("TOPLEFT", h, "TOPLEFT", 8, -30)
        h.tileA:SetPoint("BOTTOMRIGHT", h, "TOPLEFT", 8 + tw, -76)
        h.tileB:SetPoint("TOPLEFT", h, "TOPLEFT", 14 + tw, -30)
        h.tileB:SetPoint("BOTTOMRIGHT", h, "TOPLEFT", 14 + 2 * tw, -76)
        h.madeLbl:SetText(L["MADE"]); h.hourLbl:SetText(L["AN HOUR"])
        h.madeLbl:SetPoint("TOPLEFT", h, "TOPLEFT", 17, -37)
        h.hourLbl:SetPoint("TOPLEFT", h, "TOPLEFT", 23 + tw, -37)
        h.worth:SetPoint("TOPLEFT", h.madeLbl, "BOTTOMLEFT", 0, -4)
        h.rate:SetPoint("TOPLEFT", h.hourLbl, "BOTTOMLEFT", 0, -4)
        h.madeLbl:Show(); h.hourLbl:Show(); h.tileA:Show(); h.tileB:Show()
        y = -80
        local kind = KindLine(sum)
        h.kind:SetShown(kind ~= nil); h.kindBg:SetShown(kind ~= nil)
        if kind then
            h.kind:SetPoint("TOPLEFT", 16, y - 4)
            h.kind:SetPoint("RIGHT", h, "RIGHT", -16, 0)
            h.kind:SetText(kind)
            -- (Update 168) its background was cleared with the rest each second and never put back
            h.kindBg:SetPoint("TOPLEFT", h.kind, "TOPLEFT", -6, 4)
            h.kindBg:SetPoint("BOTTOMRIGHT", h.kind, "BOTTOMRIGHT", 6, -4)
            y = y - 26
        end
        -- (F2: no rule under the tiles)
        h.rule:Hide()
        y = y - 2
    end
    local rowsTop = y
    -- the rows
    local lines = HudLines(s, sum)
    if #lines == 0 and size == "full" then lines[1] = { text = FT.C("dim", L["Loot something: it shows here."]) } end
    h.total = #lines
    h.offset = size == "full" and math.max(0, math.min(h.offset or 0, #lines - rowsShown)) or 0
    local shown = 0
    for i, r in ipairs(h.rows) do
        local x = i <= rowsShown and lines[i + h.offset] or nil
        r:SetShown(x ~= nil)
        r.item = x and x.item or nil
        if x then
            shown = shown + 1
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 6, y - (i - 1) * ROW_H)
            r:SetPoint("RIGHT", h, "RIGHT", size == "full" and -12 or -8, 0)
            local icon = x.item and ItemIcon(x.item.id) or (x.gold and "Interface\\Icons\\INV_Misc_Coin_01") or nil
            r.icon:SetTexture(icon)
            r.icon:SetShown(icon ~= nil)
            local isNew = x.item and fresh and x.item.id == fresh
            r.l:SetText(x.text .. (isNew and FT.C("up", " +" .. FT.Num(s.lastN or 1)) or ""))
            r.r:SetText(x.item and (x.item.unit and FT.Money(math.floor(x.item.value), "short") or FT.C("dim", L["no price"]))
                or (x.value and FT.Money(math.floor(x.value), "short") or ""))
            r.hl:SetShown(isNew and true or false)
        end
    end
    y = y - shown * ROW_H
    -- N more · Details (Full)
    local more = #lines - shown
    h.more:SetShown(size == "full")
    h.grip:SetShown(size == "full")
    h.grip:SetPoint("BOTTOMRIGHT", -2, 2)
    if size == "full" then
        local bits = {}
        if more > 0 then bits[#bits + 1] = string.format(L["%d more"], more) end
        if (sum.unpriced or 0) > 0 then bits[#bits + 1] = string.format(L["%d without a price"], sum.unpriced) end
        bits[#bits + 1] = L["Details ›"]
        h.more.t:SetText(table.concat(bits, "  ·  "))
        h.more:SetPoint("TOPLEFT", 12, y - 6)
        h.more:SetWidth(math.max(60, (h.more.t:GetStringWidth() or 100) + 4))
        y = y - 28
    end
    -- the scrollbar (Full, more than fits)
    local scroll = size == "full" and #lines > rowsShown
    h.track:SetShown(scroll); h.thumb:SetShown(scroll)
    if scroll then
        local top = rowsTop
        local railH = rowsShown * ROW_H
        h.track:SetPoint("TOPRIGHT", -5, top)
        h.track:SetHeight(railH)
        local thumbH = math.max(10, railH * rowsShown / #lines)
        h.thumb:SetHeight(thumbH)
        h.thumb:SetPoint("TOPRIGHT", -5, top - (railH - thumbH) * (h.offset / math.max(1, #lines - rowsShown)))
    end
    -- the size of the panel: a fixed width, as tall as its rows
    local height = math.max(math.floor(-y + 0.5), 110)
    local width = FULL_W
    if math.abs((h:GetWidth() or 0) - width) > 1 then h:SetWidth(width) end
    if math.abs((h:GetHeight() or 0) - height) > 1 then h:SetHeight(height) end
    if HudDrawn then HudDrawn() end
end
-- (Update 183, Jay: "Wolf is running at 125 mb solid") the second's tick: the clock and gold an hour only. The rows, their
-- names and worths were all worked out again every second (~88 KB of throwaway a second, a third of what Wolf made
-- while farming) though nothing had changed; now on a loot, new prices, a pause, the "+1" going out, and each 15 s
local HUD_WHOLE = 15
local hudAt, hudDirty = 0, true
function FT.TickHUD()
    local s = FT.Session.Current()
    local h = hud
    if not (s and h and h:IsShown() and h.sum and h.ofSession == s) or hudDirty or GetTime() - hudAt >= HUD_WHOLE
        or (h.fresh and time() - (s.lastT or 0) > JUST_LOOTED) then return FT.UpdateHUD() end
    if s.paused then return end
    local secs = FT.Session.Elapsed(s)
    if (secs >= FT.Session.RATE_AFTER) ~= (h.sum.perHour ~= nil) then return FT.UpdateHUD() end
    if h.sum.perHour then h.rate:SetText(FT.Money(math.floor(h.sum.worth / secs * 3600), "short")) end
    if not h.fresh then h.title:SetText((h.titleText or "") .. FT.C("dim", " · " .. HudClock(secs))) end
end
FT.On("FT_PRICES_CHANGED", function() hudDirty = true end)
FT.On("FT_MARKET_READY", function() hudDirty = true end)
HudDrawn = function() hudAt, hudDirty = GetTime(), false end
FT.On("FT_SESSION_CHANGED", function() FT.UpdateHUD() end)
FT.On("FT_SESSION_LOOT", function() FT.Debounce("hud", 0.3, FT.UpdateHUD) end)
FT.On("FT_READY", function() C_Timer.After(2, FT.UpdateHUD) end)

-- /wolf credits: whose Wolf is, and where Wolf Data's tables come from (its NOTICE and licence ship in its folder)
function FT.ShowSupport()
    FT.ShowLink(L["Credits"], L["Wolf: copyright PetcoWoW, all rights reserved. Where items come from is Wolf Data, a separate free addon (GNU GPL v3) built from ForeverDB, with QuestieDB, VMaNGOS, cMaNGOS, AllTheThings, pfQuest and the Drop Tables contributors (CC BY-SA 4.0): its NOTICE, in its folder, names them all. Wolf's page:"],
        FT.PUBLIC and FT.URL_CURSEFORGE or FT.URL_GITHUB) -- (the CurseForge build's page is CurseForge's)
end

function FT.ShowCurseForge()
    FT.ShowLink(L["Wolf on CurseForge"], L["The newest version, for the CurseForge app. Copy the link and open it in your browser:"],
        FT.URL_CURSEFORGE)
end

function FT.ShowGitHub()
    if FT.PUBLIC then FT.ShowCurseForge() return end -- (the CurseForge build's home is CurseForge)
    FT.ShowLink(L["Wolf on GitHub"], L["Source code, releases and bug reports. Copy the link and open it in your browser:"],
        FT.URL_GITHUB)
end

-- A tip for guild chat, in the chat box for you to send: "[Thorium Bar] is cheap today: 2.1g (usually 2.6g)"
function FT.ShareTip(itemID)
    local s = FT.An.Stats(itemID)
    if not s.price then return end
    local _, _, _, _, link = FT.Item(itemID)
    local name = link or FT.ItemText(itemID)
    local function G(c) return FT.MoneyPlain(math.floor(c)) end
    local text
    if s.avg and s.dev and s.dev <= -0.1 then
        text = string.format(L["%s is cheap today: %s (usually %s)"], name, G(s.price), G(s.avg))
    elseif s.avg and s.dev and s.dev >= 0.1 then
        text = string.format(L["%s is high today: %s (usually %s), good time to sell"], name, G(s.price), G(s.avg))
    else
        text = string.format(L["%s is at its usual price: %s"], name, G(s.price))
    end
    text = text .. " - Wolf"
    local prefix = (IsInGuild and IsInGuild()) and "/g " or ""
    FT.ToChat(prefix .. text, L["Share the price"]) -- (Update 170: never ChatFrame_OpenChat)
end
