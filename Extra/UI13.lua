-- Wolf: The Desk (Update 86, the Advisor update) - the tab after Today. For someone who has never made gold: Wolf,
-- the fund manager with your gold, gives today's market in a line and then one plain list of what this character
-- should do - varied (a quick win, a farm or a gathering route, a craft, a flip, what to learn), each with the steps
-- to do it, and a click that opens the part of Wolf that has it. Its brain is Extra/Logic17.lua (FT.Desk).
-- No pop-ups, no sounds: a page you open.
local _, FT = ...
local UI = FT.UI
local L = FT.L

local T = {}
FT.Tabs.desk = T


local KIND_WORD = { FARM = "FARM", GATHER = "GATHER", SELL = "SELL", BUY = "BUY", CRAFT = "CRAFT", DE = "CRAFT + DE",
    FLIP = "FLIP", WATCH = "BUY", LEARN = "LEARN", LEVEL = "LEVEL UP", RARE = "RARE FIND", ERRAND = "TO DO",
    MAIL = "MAIL", REPOST = "REPOST", HOLD = "HOLD", GOAL = "GOAL", DUNGEON = "DUNGEON" }
local KIND_COLOR = { FARM = "orange", GATHER = "orange", SELL = "up", BUY = "blue", CRAFT = "accent", DE = "accent",
    FLIP = "blue", WATCH = "blue", LEARN = "teal", LEVEL = "teal", RARE = "purple", ERRAND = "muted",
    MAIL = "teal", REPOST = "orange", HOLD = "blue", GOAL = "teal", DUNGEON = "orange" }
local KIND_ICON = { FARM = "Interface\\Icons\\Ability_Hunter_Pathfinding", GATHER = "Interface\\Icons\\INV_Misc_Flower_02",
    SELL = "Interface\\Icons\\INV_Misc_Coin_02", BUY = "Interface\\Icons\\INV_Misc_Bag_08",
    LEARN = "Interface\\Icons\\INV_Misc_Book_09", LEVEL = "Interface\\Icons\\INV_Misc_Note_01",
    ERRAND = "Interface\\Icons\\INV_Letter_15", MAIL = "Interface\\Icons\\INV_Letter_15",
    REPOST = "Interface\\Icons\\INV_Misc_Coin_02", GOAL = "Interface\\Icons\\Ability_Mount_RidingHorse",
    DUNGEON = "Interface\\Icons\\INV_Misc_Key_03", HOLD = "Interface\\Icons\\INV_Misc_Bag_08" }
-- (86.1, Jay: "the icon is wrong") a profession's own icon for learning or leveling one
local PROF_ICON = { Blacksmithing = "Interface\\Icons\\Trade_BlackSmithing", Leatherworking = "Interface\\Icons\\Trade_LeatherWorking",
    Tailoring = "Interface\\Icons\\Trade_Tailoring", Alchemy = "Interface\\Icons\\Trade_Alchemy",
    Engineering = "Interface\\Icons\\Trade_Engineering", Enchanting = "Interface\\Icons\\Trade_Engraving",
    Mining = "Interface\\Icons\\Trade_Mining", Herbalism = "Interface\\Icons\\Spell_Nature_NatureTouchGrow",
    Skinning = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01" }
function T.IconFor(x)
    return (x.prof and PROF_ICON[x.prof]) or KIND_ICON[x.kind] or FT.LOGO
end
-- the list's groups: the word in front of each line, and its colour
local GROUP = { setup = { "First", "muted" }, quick = { "Quick win", "up" }, pick = { "Wolf's pick", "accent" },
    ["or"] = { "Or", "orange" }, flip = { "Flip", "purple" }, invest = { "Spare gold?", "blue" }, more = { "Make more", "teal" },
    -- (Update 89) the book's lines
    sell = { "Sell call", "up" }, craft = { "From your bags", "accent" }, dip = { "Dip buy", "blue" },
    calendar = { "Timing", "teal" }, repost = { "Undercut", "orange" }, rare = { "Rare find", "purple" },
    farm = { "Farm", "orange" }, goal = { "Goal", "teal" }, first = { "Start here", "up" } }
T.KIND_WORD, T.KIND_COLOR, T.GROUP = KIND_WORD, KIND_COLOR, GROUP

-- where a line takes you: the part of Wolf that has it
function T.Go(step)
    local go = step and step.go
    if not go then return end
    if go.page == "spots" then
        -- (Update 87) the spot's own card: its drops in the web, what it needs, where it is - and Make gold a click on
        if go.spot and FT.Link then FT.Link.Open("spot", go.spot.n) return end
        FT.ShowSub("make", "spots")
        -- the spot itself, picked out on the page (its name in the header's search)
        if go.spot and FT.FilterPage then FT.FilterPage(L[go.spot.n] or go.spot.n) end
    elseif go.page == "ah" then
        -- the auction house tab, on the line's job (Buy, Sell or Your auctions)
        local P = FT.SnipePanel
        if FT.ahOpen and P and P.SetView then
            if FT.OpenAHPanel then FT.OpenAHPanel() end
            P.SetView(go.view)
        end
    elseif go.page == "craft" and go.recipe and FT.ShowCraft then
        FT.ShowCraft(go.recipe)
    elseif go.page == "level" then
        -- (Update 87) on the profession it's about
        if FT.Link then FT.Link.Open("level", go.prof or true) return end
        FT.SelectTab("craft")
        if FT.Tabs.craft and FT.Tabs.craft.SetView then FT.Tabs.craft.SetView("level") end
    elseif go.page == "item" and go.id and FT.PeekItem then
        FT.PeekItem(go.id)
    elseif go.page == "dungeon" and go.name and FT.Link then
        FT.Link.Open("dungeon", go.name)
    end
end

-- (Update 89) one click to act: the line's button. Where the act needs the auction house and it isn't open, or the
-- line has no place to go (mail it, hold it), the Desk card with the steps
local ACT = { SELL = "Sell", REPOST = "Repost", BUY = "Buy", FLIP = "Buy", RARE = "Buy", WATCH = "Buy", CRAFT = "Craft",
    DE = "Craft", FARM = "Go", GATHER = "Go", DUNGEON = "Go", MAIL = "Steps", HOLD = "Why", LEARN = "Plan", LEVEL = "Plan",
    ERRAND = "Steps", GOAL = "Steps" }
function T.ActWord(x)
    local go = x and x.go
    if go and go.page == "ah" and not FT.ahOpen then return L["Steps"] end
    if not go then return L[ACT[x.kind] == "Why" and "Why" or "Steps"] end
    return L[ACT[x.kind] or "Open"]
end
function T.Act(x)
    local go = x and x.go
    if (not go or (go.page == "ah" and not FT.ahOpen)) and FT.DeskCard then FT.DeskCard.Show(x) return end
    T.Go(x)
end

-- the Desk card's button: where it takes you
function T.GoButton(step)
    local go = step and step.go
    if not go then return L["Got it"] end
    if go.page == "ah" then return FT.ahOpen and L["Open it at the auction house"] or L["Got it: to the auction house"] end
    if go.page == "spots" then return L["Open the spot's card"] end
    if go.page == "level" then return L["Open Level it up"] end
    if go.page == "craft" then return L["Open the recipe"] end
    if go.page == "dungeon" then return L["Open the dungeon's card"] end
    return L["Open the item"]
end


-- the gold on a line's right, and the word under it
local function GoldText(x)
    if x.offer then return FT.C("teal", FT.Money(math.floor(x.offer), "short") .. L["/h"]), L["once learned"] end
    if x.rate then return "+" .. FT.Money(math.floor(x.rate), "short") .. L["/h"], L["an hour"] end
    if (x.gold or 0) > 0 then return "+" .. FT.Money(math.floor(x.gold), "short"), x.later and L["when it sells"] or "" end
    if x.kind == "GOAL" then return x.cost and FT.C("teal", FT.Money(math.floor(x.cost), "short")) or FT.C("up", L["ready"]), x.cost and L["to go"] or "" end
    if x.cost then return FT.C("blue", FT.Money(math.floor(x.cost), "short")), L["goes in"] end
    return "", ""
end
T.GoldText = GoldText



-- (old callers: the Desk's refresh is Today's)
function T.Refresh()
    local today = FT.Tabs.today
    if today and today.Refresh then today.Refresh() end
end
