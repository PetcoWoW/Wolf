# Wolf's rules: who gets which prices

Every rule in Wolf and its price robot that decides which player gets which prices. Each one in Wolf's code carries a
`RULE R<n>` tag at the line that does it; `tools/test/rules.py` fails when a tag has no row here, or a row in Wolf's
code has no tag (robot rows live in PetcoWoW/WolfRobot and are checked there by hand). When Jay changes who Wolf is for
("one Wolf", "CurseForge 1:1", "US only"), that update's changelog says which rows it touched and that the rest still
hold.

| Rule | What it does | Where | Set | Why | Verdict |
| --- | --- | --- | --- | --- | --- |
| R1 | The hourly file's prices travel the channel like a scan, so a friend online keeps every Wolf on the server current | Sources/Share.lua | Update 150 (was the opposite since Update 109) | Jay: "make Curseforge 1:1 with the friends addon". Update 109 kept them off so link people benefited most; that reason ended with Update 122 | Keep |
| R2 | A CurseForge Wolf asked for other players' scans 3 hours late | Sources/Share.lua | Update 109, removed in 150 | CurseForge was the slower Wolf; no Wolf asked that way since Update 122 | Removed |
| R3 | The Den holds every US house as the hourly file has it (28 days, sales, hour by hour), an index plus a piece per realm type | robot: tools/feed/build.mjs | Update 150 (was 14 days, no sales or hour by hour, since Update 122) | CurseForge 1:1; only the player's own piece loads | Keep |
| R4 | A Wolf reads its own region's prices, by the game's region, its name or the realm's name; never another region's | Sources/Feed.lua | Update 150 (was "the only region in the file") | An EU player got US prices as if they were theirs | Keep |
| R5 | The hourly file ships PvP Alliance and Normal Horde only | robot: FEED_HOUSES | v0.68 | Jay's friends' houses; each house is about 5 MB in game | Keep |
| R6 | The companion puts the Den in once and never updates it | companion/src/AddonUpdate.cs | Update 132 (companion 1.5) | Friends without CurseForge still get recipes; R12 keeps its old prices out | Keep |
| R7 | A price 3x off what's known waits for a second Wolf to agree | Sources/Net.lua | v0.42 | One bad scan can't fool everyone | Keep |
| R8 | A newer hourly read is taken once two Wolfs say the same one | Sources/Net.lua | Update 145 | Trust | Keep |
| R9 | Prices seen at the auction house go out every 5 minutes | Sources/Net.lua | Update 146 | Stutters on a busy channel | Keep |
| R10 | Sharing stays within one server and side | Sources/Net.lua | Update 132 | Each side has its own auction house | Keep |
| R11 | Nothing from Blizzard's API is kept over 28 days | robot: tools/feed/build.mjs | Dec 6 | Blizzard's API terms | Keep |
| R12 | A Den house over a day and a half old stays out of the hourly file's prices | Data/Extra1.lua | Update 150 | The companion's Den is never updated (R6); a friend shouldn't see weeks-old prices | Keep |
| R13 | The robot follows the Americas only | robot: FEED_REGIONS | Update 150 | Jay: "Just keep it US only" | Keep |
