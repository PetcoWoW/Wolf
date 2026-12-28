# Wolf

Buy and sell calls for the WoW Forever auction house. Wolf reads your auction house every hour, knows what your characters own
and can craft, and says plainly what to buy (how many, what to sell them at, by when), what to sell and what to craft,
with its record in gold beside every call.

Copyright (c) 2026 PetcoWoW. All rights reserved: you're welcome to use Wolf and read its code, not to copy it
(see `LICENSE`). Where items come from ships beside it as **Wolf Data**, a separate addon under the GNU GPL v3, built
from [ForeverDB](https://github.com/foreverfraddons/forever-db) (QuestieDB, VMaNGOS, cMaNGOS, AllTheThings, pfQuest and
the [Drop Tables](https://github.com/valcheffnet/DropTables) contributors, CC BY-SA 4.0): see `WolfData/NOTICE`.

## Install

1. **The addon:** [Wolf on CurseForge](https://www.curseforge.com/wow/addons/wolf-auction-house) - install it with the CurseForge app
   (Wolf and Wolf Data, its item-source tables, come together). New versions arrive through CurseForge.
2. Wolf works with Auctionator: its scans and yours keep the prices fresh, and Wolf users in your guild share theirs.

3. **Prices:** Wolf's Den brings every auction house's prices and installs with
   Wolf. On US PvP Alliance or US Normal Horde, the optional
   [Wolf prices helper](https://github.com/PetcoWoW/Wolf/releases/download/companion/WolfPricesSetup.exe) (Windows)
   loads each new hour while you play, with no `/reload`.

Restart the game fully the first time (new addon files load at launch, not on `/reload`), then type `/wolf`.

## What's in it

- **Today:** your worth, what moved, the markets (click one for its card) and what's coming up.
- **Invest:** Wolf's calls right now, buys and crafts in one list, the most gold first. Every buy has its plan.
- **Market:** any item: its call, its chart, when it sells, what it makes and costs to make, where it comes from.
- **Craft:** what pays at today's prices, a route from 1 to 300, your materials raw or crafted.
- **Farm:** spots, dungeons and raids for your level, by gold an hour.
- **Holdings, Sales, Sessions:** what you own and where, what sold, and every farming run node by node.
- **At the auction house:** Wolf's panel sells and buys with you. You press every button; nothing happens by itself.

## How a call is made and scored

Once an hour the price robot reads every busy item: its last days and hours, its group, the other auction houses. A buy is
one that should still make gold after the cut, the undercut and the deposits it'll likely lose. Each call is then bought
on paper at what was really listed and sold by its own plan, and the record you see is that: how many made gold, and what
100g came back as. A call is not a promise.

**The Wolf network:** Wolf users in your guild and group share the prices that changed after a scan (no `/reload`),
what sold, farm rates per mob and watchlist deals, in hidden addon messages; a price far from what's known waits
until a second user agrees. Settings > Exchange.

## The price feed

Every release carries the prices of every WoW Forever auction house, built hourly from Blizzard Entertainment's Game
Data API by Wolf's price robot (kept in its own private repository): the lowest price, how many are listed, what sold over the last 7 days and the daily lows
of the last 28 days.

Auction data and recipes from Blizzard Entertainment's Game Data API. Not affiliated with or endorsed by Blizzard
Entertainment. Blizzard's API terms (section 2(s)) allow 30 days for anything from their API: the robot keeps 28 days
of prices and its archive is a rolling 28 days; what the lab learns is kept as findings, not as prices.
So the addon has prices before your first scan, charts for the days you didn't scan, and "sells ~N a day" from
a whole week of watching. Your own scans and prices from other players still win when they are newer. Fresh
feed: Wolf's Den in the CurseForge app, then `/reload`, or the prices helper. Settings > Sources turns it off.

Don't run ForeverTrading at the same time: two scanners do the same work twice.

## Recipes (Best use)

`Data/Recipes.lua` holds every crafting recipe of WoW Forever (about 2,300), read from the Blizzard API by
`tools/recipes/build.mjs`. The `recipes` workflow refreshes it every Monday and commits it when something changed.
It's what **Best use** ranks: every recipe a material goes into, and what one of it brings in each. You'll find it
on an item's page (Best crafts) and in Where to farm.

## Settings that matter (Settings > General)

- **Words**: Plain English (default) swaps trader terms for plain ones - "Hype meter" instead of RSI,
  "How fast it sells" instead of liquidity. Trader terms brings the originals back.
- **Meme mode** (Settings > Alerts, off to start): CASH OUT / HODL / APE IN in place of SELL / HOLD / BUY.
- **Font**: the game's own wide font (default) or the narrow condensed one.
- **Text size** and **Window scale** (up to 150%).

## Commands

`/wolf` window · `/wolf scan` full scan · `/wolf scan mine` your items · `/wolf stop` ·
`/wolf share` ask guild and group for prices · `/wolf words plain | trader` · `/wolf reset` · `/wolf credits`

## Prices from other players

The price exchange speaks ForeverTrading's protocol, so you swap prices with ForeverTrading users in your
guild or group as well as with other Wolf users.

## Inspired by

Wolf began as a reworking of [ForeverTrading](https://github.com/thewoolfi/ForeverTrading) by thewoolfi, a WoW Forever
auction house addon, and grew from there into its own addon, written anew. Thanks for showing the way.
