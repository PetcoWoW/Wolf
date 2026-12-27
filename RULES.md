# Wolf's rules: who gets which prices, and how often

Every rule in Wolf and its price robot that decides which player gets which prices. Each one in Wolf's code carries a
`RULE R<n>` tag at the line that does it; `tools/test/rules.py` fails when a tag has no row here, or a row in Wolf's
code has no tag (robot rows live in PetcoWoW/WolfRobot and are checked there by hand). When Jay changes who Wolf is for
("one Wolf", "CurseForge 1:1", "US only"), that update's changelog says which rows it touched and that the rest still
hold.

Update 151 trimmed 13 rules to 8: rules that said the same thing twice became one, and the removed one (CurseForge
asking 3 hours late) left the table. The old numbers are in "Was".

| Rule | What it does | Where | Set | Why | Was | Verdict |
| --- | --- | --- | --- | --- | --- | --- |
| R1 | Every hour, new prices: two clocks (the doorbell every 15 minutes, GitHub's own schedule) wake the robot whenever Blizzard has a new read, and every Wolf gets it by the companion, the Den or the channel | robot: .github/workflows/feed.yml | Update 151 (hourly since v0.68) | Jay: "we need to consistently be giving Wolf data every hour" | new | Keep |
| R2 | The Americas and Europe, every realm type: the robot follows both; the hourly file ships PvP Alliance and Normal Horde (US), the Den every US and EU house in full (28 days, sales, hour by hour, a piece per region and realm type) | robot: tools/feed/build.mjs, .github/workflows/feed.yml | Update 150 (Europe back in Update 154) | Jay: "Just keep it US only" (Update 150), then "Switch it on" after an EU player asked on CurseForge (Update 154); CurseForge 1:1 with the friends' Wolf; each house is about 5 MB in game, so only the player's piece loads | R3, R5, R13 | Keep |
| R3 | A Wolf reads its own region's prices (by the game's region, its name or the realm's name), never another region's | Sources/Feed.lua | Update 150 | An EU player got US prices as if they were theirs | R4 | Keep |
| R4 | Freshest wins: the Den, the hourly file and the channel merge house by house, and a Den house over a day and a half old stays out | Data/Extra1.lua | Update 150 | The companion puts the Den in once and never updates it; nobody should see weeks-old prices | R6, R12 | Keep |
| R5 | The hourly file's prices travel the channel like a scan, so one friend online keeps every Wolf on the server current | Sources/Share.lua | Update 150 (the opposite since Update 109) | Jay: "make Curseforge 1:1 with the friends addon" | R1 | Keep |
| R6 | One Wolf can't move prices alone: a price 3x off what's known, or a newer hourly read, waits for a second Wolf to agree (a read that fits our own file is taken from one, Update 185) | Sources/Net.lua | v0.42, Update 145 | One bad scan or one bad file can't fool everyone | R7, R8 | Keep |
| R7 | The channel stays within one server and side, and prices seen at the auction house go out at most every 5 minutes | Sources/Net.lua | Update 132, Update 146 | Each side has its own auction house; a busy channel stuttered | R9, R10 | Keep |
| R8 | Blizzard's terms, kept in one place: today nothing from Blizzard's API is kept over 28 days. When the terms change, this row and that one setting change, nothing else | robot: tools/feed/build.mjs | Dec 6 | Blizzard's API terms change over time | R11 | Keep |
| R14 | An item the auction house trades always has an auction price: listed now, else its last listing, else what it sold for, else its region's typical price. A vendor's price never stands in for it (also History.lua, Portfolio.lua) | Sources/Feed.lua | Update 183 | Jay: "there should always be an auction house price" - a Den that didn't load showed Black Lotus at a vendor's 10s | new | Keep |
| R15 | Prices that make no sense never go out: each build is checked against the last good one (best sellers gone or 3x off, half a house, no typical prices) and run in the game's own Lua; held, the last good prices stay up and Jay gets an email | robot: tools/feed/guard.mjs, tools/feed/loads.py | Dec 27, 2026 | Jay: "prices for items are wrong at times", found by friends before us | new | Keep |
| R16 | Players only get a Wolf that passed every test; the undo button puts the one before back (the live branch) | robot: tools/release/live.mjs, .github/workflows/tests.yml, .github/workflows/undo.yml | Dec 27, 2026 | Update 182 went out with a Den login that failed | new | Keep |
| R17 | An hour of prices comes in whole or not at all: checked, into the history, then laid over the file's house; everything that reads prices hears of it once, after it's in; a price or listing seen since then stands | Sources/Feed.lua | Dec 27, 2026 (Update 185) | Jay: "make sure none of them are impacted negatively... on the order of operations" | new | Keep |
| R18 | An hour is told once: the first Wolf with it tells the others, a Wolf that heard of it doesn't tell everyone again | Sources/Share.lua | Dec 27, 2026 (Update 185) | every Wolf with the companion has it in the same minutes | new | Keep |
