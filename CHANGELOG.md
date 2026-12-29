# Wolf

## Update 190 - Holdings follows every scan

- **Holdings counts again after every scan** (a player: "i updated ah scan and its showing value of an item lower than its
  selling on ah"). What it had worked out was only made again when the market's list was a new one, and a scan of your items, a
  search or another Wolf's prices change that list in place: the item and the total could keep an old value. Now they
  follow every kind of new price within a few seconds, with the page open too. (A full scan was already right.)
- **Its hover says why an item counts for less than it's listed at**, however small the gap: "Listed at 16s 77c, but it has been
  selling for 14s 92c: Wolf counts the lower one." It was said only from a fifth under.
- The Craftsman's Writs' reputation after Blizzard's hotfix of Dec 8 (175, 225 or 300, each once and no longer daily) in the
  supply camps' model. No page shows it today.

## Update 189 - Wolf says when Wolf's Den is the problem

- **CurseForge's Wolf says when Wolf's Den is the problem** (a player's Wolf tip: "prices aren't loading: no price file"). With the
  Den itself off or not installed Wolf had no prices and said nothing in chat; whoever looked was told to get the companion.
  Now one chat line a login says which it is and what to do: not installed, off, out of date for the game, or empty.
- A Den that's turned off is turned back on, once for each character, and Wolf asks for one /reload. Turned off again, it's left alone.
- Wolf tips say which one it was, and no longer send a second tip about materials without a price for the same thing.
- tools/test/dentest.py logs in with each of those (noden, denoff, denstay, denold, denempty).

## Update 188 - More to choose from beside Wolf's picks

- **Every Invest page is a full list again** (Jay: "it just looks like it's completely dead ... it's good to have Wolf's picks,
  but there should also be other options for them to invest into. Some people just want to make their own investments").
  Wolf's picks come first; under a line, "your call": CLOSE (just missed being a pick), CHEAP (10%+ under what it sells for,
  and whether it may go up) and, on Dips, HOLD OFF (cheap and still falling). None of it is green or promises gold: bought on
  paper on eight auction houses by the picks' own strict rules, 100g came back as 105g, 93g or 87g, and 76g (the picks: 113g).
  Each row's hover says so.
- Home filters by Wolf's picks, close, cheap, or what you can afford. Levelers and Raiders tag their items the same way, Levelers
  lists what's at its normal price too, and an item 15% over its normal says HIGH, not "at its normal price". Yours says HOLD.
- Small picks show too: anything that makes 1s or more (5s before), crafts 2s or more (10s before).

## Update 187 - Calls that pay for their fees, a plan with every buy, Sessions by node

Jay: "wolf calls aren't actually making people gold at all", "a buy call without a sell call loses people gold". Three weeks
of real prices played back in a virtual auction house (other buyers, undercutters, bots, the cut, the deposits) said
the same: on his house the old buys turned 500g into 317g. Everything below was built on that playback. On Dec 28 five
people with a story, a purse and a goal each (new to the game with 25g, a Classic veteran, a crafter, a raider with five
minutes, a spreadsheet flipper) played those two weeks on Wolf's calls, four rounds, everyone's memory wiped each time,
and said what made them take a call or pass on it.

- **A new call engine.** The robot reads every busy item each hour (its last days, its hours, its group, the other auction
  houses) and says where its price is likely going in a day. A buy is only what should still make gold after the cut,
  the undercut and the deposits it'll lose. Fewer buys, and some hours none: Invest says so.
- **It reads the whole market.** About 1,400 items on a big auction house, not the 500 that sell the most units: the other
  half of the gold (flasks, Mooncloth, Arcanite Bars) was never looked at. And nothing is a buy over 90% of what it
  really sold for. Played back day by day on the eight US faction houses (Dec 13 to 28), each day knowing only the days
  before: 1,147 buys done, 775 made gold, 100g in, 114g back after fees (107g on his house). 1,460 crafts, 1,240 made gold,
  114g back (109g on his). On paper; real play makes less, with other people reading the same prices.
- **Its buys go through while their market falls.** Wolf refused every buy in a falling market and said to sell what you'd just
  bought: graded, those buys did best (120g back for 100g, 113g in a calm market). A story that an item was nerfed still stops them.
- **The same calls for everyone, and smaller where a lot of Wolf users are around** (over 200 heard from on your auction house
  in three days; one in twenty is counted as on the same call). A hundred people on the same calls at the full amounts lost gold.
- **Fixed the same day (Jay: "Is this supposed to be this empty"):** that rule first counted everybody heard from as on every
  call. His server has about 235 of them, so each amount was cut to a 24th and most crafts went under the least worth showing.
  And Levelers left out every material under its normal that Wolf didn't back, then said all were at their normal price.
- **Fixed the same day: Holdings' total** (Jay: "the items I have don't add up to what it's saying I have"). Gold from sold auctions
  was counted as waiting in the mail again after each visit to the auction house, though it was in your coins already. What the
  total is made of is always said in full under it, and its hover names what sold.
- **Sessions, tidied** (Jay, Dec 28): the best run in one small box with its text whole; no Sell button; a dash where nothing has
  sold; no "rare find", "1 vein" or "from the veins"; long vein names whole.
- **A buy is checked while you're at the auction house.** Wolf searches its buys first when you open it. The cheap ones gone:
  it's off the list. Fewer left: a smaller buy. Buy one past the price it's worth and the question says so. The listing
  fee is the auction house's own.
- **Every buy comes with its whole plan:** how many, what to sell at, the price to get out at (half of what you paid,
  and what that loses), the last day. All five asked for a way out: "keep it (-45%)" just made them stare at it. What you bought keeps
  that plan, and the item card, the tooltip, Holdings and the alert bar all say that one. The bar says when it's time.
- **Crafts are calls.** What your characters can make that pays 2%+ after every fee, how many really sell, beside the buys
  on Invest, the most gold first. No disenchant calls any more: they made next to nothing.
  A craft says the most its materials may cost, and the Buy list won't pay more than the craft can take.
- **One silly listing isn't a price.** Somebody asking 99g for a 1s item said "sell now, +926,069%". What to sell at is never
  over 1.6 times what it really sold for.
- **Your own record under Wolf's:** what you got back from its buys, and from your crafts.
- **Fixed:** right-clicking a player whose name the game hides (dungeons, battlegrounds) made an error each time (Jay's 11x).
- **Scored in gold, strictly.** "134 of 166 made gold. 100g in, 122g back after fees." Every call is bought on paper at
  what was really listed, sold by its plan, the cut and the deposits off. (It counted "right" before, at prices nobody
  could buy at.) STRONG is a call of the kind that gave 131g back for 100g.
- **Small bets, many of them:** 5% of your gold a buy (8% under 200g), a little kept back for listing fees.
- **Events:** buy 2 to 4 weeks ahead, sell as it opens. In the last two weeks Wolf says it's too late to buy for it.
- **Two new alerts:** a story in the news about something in your bags, and items listed under what a vendor pays.
- **Holdings stays true whatever you do** (Jay: "Holdings can be a bit bugged"). What you buy counts the moment you buy it, not
  when you open the mailbox: 120g of bars used to make you 120g poorer until then, enough for "under your peak" to hold back
  Wolf's buys. The same for auctions you take off, ones that run out and ones that sold. What you've listed stays in the table
  ("40 listed"), so the table, the left side and your characters all add up to the same total. Posting and closing the
  auction house at once no longer loses the listing. "% of your worth" counts your other characters' gold.
- **A Buy list you can see** (Jay's 3B), beside Snipe on the auction house's Wolf tab. Since Update 128 every "+ Buy list" and
  "Shopping list" button filled a list without a page: only Auctionator users ever saw it. One row an item, how many, its price
  against normal, the next one marked, one Buy for all of them; one dear today waits. Type an item and a number to add your
  own, or shift-click it. Lists add up (a new one wiped the old), the same button again replaces only its part. What you
  bought counts before you open the mailbox. The tab opens there when there's something to buy, else on Snipe.
- **Don't buy what you own** (3A): Craft's Train and the Buy list take off what your other characters hold ("60 on Bank Petco,
  buy 24"), say who to collect from, and the route costs that much less. One click buys it all anyway.
- **Sessions: what a run really sold for** (2): beside what Wolf said it was worth, item by item, and what's left. Two runs of
  the same herb share its sales oldest first; herbs you bought or used in crafts aren't a run's.
- **Sales, By source** (1B): every coin in and out - auctions, quests, mobs, vendors; buys, repairs, training, flights - and what
  you kept. Outside the auction house it counts from this update on.
- **Every tab checked** (Jay: "go to each individual tab, make sure it's doing what it's supposed to do"), as a rich, a middling
  and a brand-new player, beside about twenty open-source add-ons of the same kinds:
  - **Craft:** "gold a day" is what one maker really sells, not the whole auction house (Arcanite said 11,006g a day). Train says where to stop, what selling
    the results brings back, the chance of a skill-up, and has a Craft it button. Herbs and dust are no longer "from a vendor".
  - **Sales:** what you make costs what its materials cost you (an elixir from bought herbs was all profit). Opening a full
    mailbox writes each letter once, not the last 90 days again for every one.
  - **Sell list and Yours:** what to sell now stands first, and Yours has the alerts' sell calls ("nothing to do" stood beside
    a STRONG SELL). A stack that sells every day isn't sent to a vendor for less.
  - **Raiders, Levelers, Yours:** FALLING only for what is falling: a tip like "usually cheaper Monday" was tagged FALLING at +35%.
  - **Dips:** the red WIDE DROP banner needs a quarter of the market down, not 100 items.
  - **Market:** no full scans of your own: the chart is the whole market day by day, not one dot. Most traded leaves out
    vendor goods and one odd price, and "today" is measured against everything you own.
  - **Farm and Invest for new characters:** under the first farms it lists what's worth picking up at your level.
  - **Sessions:** what a run cost in repairs.
  - **Notices:** sold and expired auctions count wherever you are, not only at the auction house.
  - One craft call is 200 crafts at most (one said "Make 568" for 3g).
- **"Not now"** in place of "Don't buy".
- **Sessions, best runs first** (Jay's pick S1). Your best run on top; every run with what it got; click one for each herb
  and vein - how many nodes, how many you got, the gold - the nodes an hour, the time in each zone, how it did against
  your average there, and what's still in your bags. The best run of each place is never deleted.
- **A card for every market** (Jay: "make a card to open up when they click one of these markets"): what its state means,
  its line for a day or a week, what moved most, what you hold in it, Wolf's buys in it.
- **One list everywhere.** Invest, Dips and the alert bar show the same buys in the same order, never more than is really
  up at that price, and one normal price everywhere (an item's page said "24% under" and "5% under" at once).
- **Farm follows your level.** "For your levels" showed level 56 farms to a level 12.
- **New hours come in sooner:** within seconds of leaving a dungeon, a fight or the auction house, and when the Wolf prices
  helper started after the game did. The helper (1.8) checks the moment the game starts.
- **Ready for patch 1.60.2:** Wolf, Wolf's Den and Wolf Data say they run on it, so the game won't call them out of date.

## Update 186 - Craft opens without stalling

- **"TabCraft.lua:442: script ran too long"** (a player's Wolf tip, Dec 27). Opening Craft right after new prices worked
  out every recipe of every profession you have in that one frame - 1,669 of them with four professions. On a slower
  computer the game cut it off. Now the list and "Best for you" are worked out a little a frame, "Best for you" looks
  only at recipes you know, and where an unknown recipe is learned is read when its row is drawn. The first opening went
  from 93 ms to 12 ms here; the list fills in a moment later.

## Update 185 - New prices with no /reload

Jay: "we should make it so no one has to reload if they don't want to."

- **New hourly prices load while you play.** With the Wolf prices companion, each hour's prices come in by themselves,
  once you're out of a fight, an instance and the auction house (20 minutes there at most): prices, dips, buy calls and
  alerts, the same as after a /reload. 24 hours of play before a /reload is needed; `/wolf build` says how many are
  left. It starts after one full restart of the game (the companion puts 24 small folders beside Wolf, and the game
  only sees new folders when it starts). A new version of Wolf itself still needs a /reload.
- **Everyone else gets them from those Wolfs.** The first Wolf with a new hour tells your guild and up to 40 Wolf users;
  a Wolf with older prices takes them. Prices over 80 minutes old are asked for every 10 minutes, not once an hour.
  The dips come along from one Wolf when they fit your own prices; anything off still waits for a second Wolf.
- **"You're up to date."** `/wolf share` says so when nobody has anything newer, instead of sounding like it failed.
- **Fixed on the way:** an item that just sold out could still be a "cheap listing" buy call; a price or listing you saw
  could be undone by an older hourly list; prices could land on the wrong auction house if you switched while they
  came in; the craft list no longer rebuilds while you're at the auction house because an hour came in.

## Update 184 - Wolf tips: problems report themselves

Jay: "anytime there's an error on someone else's Wolf, it automatically just sends me the report of it."

- **Wolf tells its maker when something's wrong.** An error, prices that don't load (and why), prices over 3 days old, or
  a well-known material without an auction price: a short hidden message to Petco's characters - what went wrong,
  Wolf's version, where its prices come from and how old they are. Never your gold, items or chat. Each problem once
  a version, never in a fight or an instance, kept until it's been received. Settings > Exchange > Send problems to
  Wolf's maker turns it off.
- **On the maker's Wolf:** one chat line for a new problem, however many have it, and `/wolf tips` for the list, each
  with details to copy. Guildmates, friends and Wolf Pack members by name; anyone else is "a Wolf user".
- **Reaches Alliance on US PvP**, where Petco plays: the game's whispers stay on one server and side. Elsewhere nothing
  is sent.
- **CurseForge's notes are up to date** again (they had stopped at Update 150), and the release tests check them.

## Update 183 - Always an auction price; the Den fixes itself; sessions, memory and lag

Jay: "There should always be an auction house price" / "You shouldn't need the companion app to make this function."
A friend with only Wolf's Den saw Black Lotus at 10 silver (what a vendor pays) while it sold for 6 gold.

- **Always an auction price.** What isn't listed this hour shows its last listing ("sold out, last 5g 75s"), else what it
  sold for, else your region's typical price. Before, an item sold out at the hour of Blizzard's snapshot had no price at
  all (55 busy items on PvP Alliance at the time) and Wolf fell back to the vendor's.
- **A price for every item, always loaded.** The Den's main file (and the hourly one) carries the region's price for all
  ~8,000 items, so even with a realm's folder missing Wolf shows real auction prices, marked "typical".
- **The Den fixes itself.** Its realm folder was tried once a login. Now one that's turned off is turned back on, one that
  didn't load is tried again (5, 15, 45 seconds, 2 minutes, then every 5), and Wolf says in chat, once a login, what's
  missing. A realm type Wolf can't tell is asked there: click PvP, Normal, RP or RP-PvP.
- **Green materials are materials.** Wolf only trusted a sale, never a listing, for anything green or better: meant for
  gear and patterns, it caught Black Lotus, Arcanite Bars and flasks too (179 of 1,213 with no sales known).
- **Nothing to buy when none is listed:** a sold-out item is never a BUY, and its last price isn't sent to other Wolfs.
- **A session is one character's.** Logging in on another character ends it (it went on with whoever logged in next); one
  you started yourself ends after an hour logged out, and a mistyped `/wolf session ...` no longer starts one.
- **Old sessions end.** One from before a logout ends at the time you logged out, and opening a box no longer brings it
  back with its old hours. 15 minutes AFK ends a farming session. `/wolf sessions why` works like `/wolf session why`.
- **Lighter while you farm.** The session window works out its rows when something changed, not every second (88 KB a second
  -> under 1); the once-a-day learner reuses its tables and waits until you're not farming.
- **No hitch when another Wolf asks for prices:** the answer is put together over many frames (45 ms in one -> under 10).
- **Tested as a CurseForge player.** tools/test/dentest.py logs in with only the Den - loading, turned off, late, missing,
  realm unknown, sold out - and fails the check if any item is without an auction price. It fails 182 in all six.

## Update 182 - Wolf's record, graded by the gold it makes; crafts get a record too

Jay: "is the ledger even worth it" - no: the robot's hourly grader already grades the calls Wolf makes, so the paper
ledger is off and the grader got what it was missing.

- **Dip buys graded by the gold they make.** A dip buy used to count as right when the price was up 5% three days on -
  but the auction house's 5% cut eats exactly that. Now it's right only when selling then, after the cut, beats what it
  cost by 2% or more (and wrong when it's 2% or more under). On the last 28 days: right 63% -> 60%, wrong 23% -> 34%.
  The "Calls like this" line on every dip call, and the strong and quiet words, follow the honest number. (The robot's
  side: it reaches every Wolf with the next prices.)
- **Crafts that pay have a record.** The robot replays Wolf's craft rule (10%+ of what it sells for after the cut, 20s
  or more a craft, an item selling 5+ a day) on the last 28 days and grades each craft 3 days on: did what it made sell
  for more than its materials cost? Hover the Craft line in Market: "Crafts that pay like this one: sold for more than
  they cost 30 of 40 times these 4 weeks (7 at a loss)". On the US houses: right 76%, wrong 20%.
- **Sell the mats raw, or craft them?** Jay: "its profit is assuming you're buying the material when you have the
  material itself." In the profession window, by the Create button, once you carry any of the picked recipe's
  materials: how many you can make with what this character has (bags and bank: what Create All makes), what those
  materials bring sold raw (after the cut; a vendor's thread or vials at the vendor's price), what the crafts bring,
  and the verdict - green "craft +14g" or red "sell raw +3g". Short of a material: one craft with yours, and what it
  buys. The item tooltip says the same under "To craft": "With yours: craft +1g 18s vs selling them raw".

## Update 181 - A better Wolf network: friends, changes only, live prices by whisper

Jay: "how can we make the network as good as possible?"

- **Friends first.** At login, and when a friend comes online, your character and Battle.net friends playing on your
  server and side get a hidden hello. A friend with Wolf answers and becomes a Wolf user you know; anyone else sees
  nothing. Once per friend every 6 hours.
- **Only what changed.** A Wolf asked for prices sends only what changed since the asker's newest (usually the same
  Blizzard hourly file) - an hour's changes instead of ~7,400 items, the most traded first. The asker still counts
  it as the whole market. Older Wolfs taking one read what comes, as before.
- **Live prices reach more Wolfs.** Your searches and your scan's changes went to your guild, group and the server's
  hidden channel; where there's no channel (Forever often blocks it), they now also go by hidden whisper to up to 5
  Wolf users heard from in the last hour.
- **Who's reliable.** A Wolf user whose prices the bait guard held back a third of the time (over 200 or more) is
  picked only when nobody else offers, and their scan news isn't followed. Two weeks later: a clean slate.
- **How it's going, in Settings.** Under "Share prices": how many Wolf users you know and whose prices came last.

## Update 180 - The tracker can't get stuck after town

- **Sessions stopped tracking after a town visit** (Jay: "Session tracker no longer tracks anything", after
  Stormwind). Since Update 170 no loot counts while the mailbox, a vendor or a trade is open - and Wolf waited for the
  game to say it closed. One close never heard and nothing counted again until a reload. Now a window counts as open
  only while it's on screen.
- **`/wolf session why` starts with "Right now:"** - what's holding loot back at the moment (a window open, resting, a
  battleground, farming sessions off, a session paused, or nothing), the last loot line and what became of it, and a
  window that was stuck open and cleared.

## Update 179 - Craft vs. cost at a glance, tooltips while you fight, a Market web that doesn't pile up

- **Craft vs. cost in Market** (Jay's pick A: "Market should show very clearly the price of craft vs. cost"). Under
  the price's first line, anything with a recipe gets a Craft line: what one costs to make, what it sells for after
  the 5% cut, and what you keep - green, "+2g 84s each" - or red, "-25s · buy it" when it's cheaper to buy. A material
  with no price says which, in grey. "Crafted from" no longer repeats it and opens with the recipe. In a narrow window
  the words get shorter (no "each", then whole gold) before anything is cut.

- **Tooltips in a fight** (Jay's debug: every hover "in a fight"): Wolf works nothing out for a tooltip in a fight, to keep fights
smooth - so while grinding there was nothing at all. Now in a fight the cheap part shows: Vendor and the Wolf line,
its price, where it came from and how old (looked up, no history read). The word and the rest come after the fight.

- **The Market's web** (Jay's screenshot: boxes on top of each other). In columns now, not an oval: made from | the
  item (like it above and below) | goes into and crates; in a narrow box, the item with made from and like it on the
  left and goes into on the right. Boxes as wide as their column, lines edge to edge, "+N more" for what doesn't fit.
  A test draws 72 webs from 300 to 900 wide and measures every box.
- **"Script ran too long" after login** (hot (done), History.lua:71): the mobs behind rising prices were all worked
  out in one step; a job of their own now, a mob at a time.

## Update 178 - Finding why tooltips went quiet (GitHub only)

Jay: "No wolf tooltips show up" on Update 177, on any item, with the setting on. It doesn't happen in Wolf's test world,
so this update is for finding out:

- **A tooltip error goes to /wolf errors.** It was said only in debug chat, and the tooltip just went quiet.
- **With /wolf debug on, each hover says what Wolf did:** the lines it added (and which went over Auctionator's), or
  why it added none - read as soulbound, the buyer view, no price or recipe, in a fight, off in Settings, or another
  tooltip than the game's own.
- "To craft" and the other lines go under the Wolf line, not between it and Vendor.

## Update 177 - A tooltip that says it once (Jay's pick D1)

- **One Wolf line.** Auctionator's Auction line becomes Wolf's: gold "Wolf", its word beside it ("about normal", "12%
  under normal", "SELL 14 of 20", "BUY", "not worth listing"), then the price and where it came from and how old -
  "Blizzard 42m", "your scan 5m", "a Wolf 3m" - grey, orange past 2 hours. The separate call line under it is gone
  (Shift still says why).
- **Auctionator's Vendor line keeps its words** ("Vendor x20"), with Wolf's sum for the stack and no empty silver or
  copper.
- Green now only marks a vendor or disenchant that pays more than the auction house; the word says the rest.
- **Memory after the auction house** (Jay: "hitting 140 - 170 when in AH, then maintains that even once AH terminal is
  closed"). What the game's memory list showed was what Wolf holds (~39 MB) plus the garbage a scan leaves (~40 MB a
  visit), which the game sweeps up only slowly. Once you've left the auction house and Wolf's work after it is done,
  the game's clean-up runs in small slices (about a millisecond a frame, never in combat) until it's done twice, so the
  number falls back to what Wolf holds.

## Update 176 - The price network hears only your own auction house, and three ideas from Umbral Market

**The price network** (Jay: "wildly different prices for the Wolf scans from other players... the actual AH prices are
completely different")

- **Only your auction house's prices.** Wolf told auction houses apart by server and side ("Forever-Alliance"), not
  by realm type - and Forever's hidden channel can reach players on the other realm types. A PvE or RP player's scan
  came in as yours, as the newest price. Every message now carries Blizzard's number for the auction house (PvP
  Alliance is 110) and Wolf takes only its own. A Wolf before Update 176 sends no number and isn't heard until it
  updates (and doesn't take yours).
- **Cleared once.** Whole markets received before are forgotten, so Blizzard's next hourly prices always come in;
  wrong prices are gone within the hour (a chart's past days can keep an odd low for up to a week).
- **A guard on every shared price** (Jay: "what if the price is incorrect, or it's like a bait price?"). Another Wolf's
  price more than about 30% from Blizzard's newest price for that item (2x when Blizzard's is over 3 hours old - a
  CurseForge file can be days old) waits until a second Wolf says the same; until then the item keeps Blizzard's price,
  or your own. The robot's December hours on PvP Alliance: 9% of items move that much in an hour, while PvE's and PvP's
  differ that much on 48%. One wrong first sender can't block two right ones; 50x off is dropped whoever agrees; the
  thin-listing check reads a shared price however many it says are listed.
- **A shared price never makes a call on its own.** A snipe (BUY) only fires on a price Wolf saw itself - your scan
  or search, Blizzard's file, Auctionator - and Selling out only on a count Wolf saw itself.

**From Umbral Market**

- **Selling out.** Something you hold with under 12 hours of its sales left on the auction house and under half of
  what's usually listed: a SELL alert (and its SELL call in Holdings) - list now, while there's little to undercut.
  Only a real market (5+ sold a day).
- **A cheap listing's gold, as it resells.** A snipe is bought to put back up: its gold is worked out at one copper
  under the next listing above it (when the listings are 3 hours old or newer), never over its usual. A dip still
  waits for its usual.
- **Honest buy gold.** The deposits a buy will likely lose before it sells come off, and a buy that brings under 50
  silver, or under 10% on what it costs, isn't listed.

## Update 175 - Hotfix: Sessions opens again, sessions keep their time, and the network hears everyone

- **Sessions opens again.** Update 174's page broke as soon as it showed a session ("Part of this page broke ·
  attempt to call a nil value"): the edge around the session you picked was drawn on something that can't hold one.
  Wolf's test world now refuses that the way the game does.
- **A session keeps its time.** A session that went quiet had the quiet taken off its whole time, hours logged out
  included: Jay's 10-hour session was saved as 15 minutes, with a gold an hour far too high. A pause now counts up to
  your last loot and keeps everything before it - your own sessions, farming and trading ones.
- **Your own session in a battleground.** It pauses there (time and loot not counted) and comes back on once you're
  out; Start a session doesn't start one inside. A battleground's session is never "your best".
- **The price network hears everyone.** A Wolf that couldn't read the server's name asks as "?-Alliance" - many on
  Forever do - and was turned away as another server, both ways. "?" on your side is your server now (the hidden
  channel only reaches it); Wolf also asks the game for the name again for 10 minutes after log-in.
- A page that breaks now points to /wolf errors (it said /wolf debug).

## Update 174 - A session tracker that counts right, and a simpler Sessions page

**The tracker** (Jay: "it's not accurate and it's not counting the different zones I'm going")

- **A session is one zone.** Loot twice in a new zone within 3 minutes and the session closes and the next one starts
  there (one loot over the border doesn't count). The tracker always shows the zone you're farming.
- **Never in a battleground or arena.** Inside one, the game can hide where you are, and Update 170 read that as "out in
  the world": a session started in Alterac Valley and ran on for hours. A session from a battleground that's still on
  ends once you're out.
- **Your own sessions pause when you go quiet** (a quarter hour with no loot or trade): the quiet time isn't counted,
  and the next loot puts it back on. They still never end on their own.
- **One size: Full.** The Strip and the size switch are gone; Put it away sends it to the minimap button.

**Sessions** (Jay's L1)

- No more calendar: every session on the left, newest first by day (where, when, how long, what it made, gold an
  hour), filtered by All, Dungeons, Herbs, Mining or Mobs; the one you click on the right: made, per hour, your usual
  there, what it's worth today, its loot with what to do with each, and a button to sell the SELLs.

## Update 173 - Blizzard's newest prices reach every item again

- **Fix: items stuck on an old scan while the window said "Prices 30m old".** When another Wolf sent you a few prices
  (their search, or what changed), Wolf took it as a scan of the whole auction house and skipped the newer Blizzard
  prices for everything else, so those items stayed on your last scan (2 hours old in Jay's case). Now only your own
  full scan, or a whole market from another Wolf, does that; otherwise the Blizzard prices load as usual, and an item
  another Wolf saw more recently keeps that newer price.

## Update 172 - Invest lists every buy, a neater Sessions calendar, tracker buttons you can tell apart

**Invest** (Jay's Invest A)

- **Every buy Wolf backs right now, in one list** under the best buy and Also worth a look: the call, now, usual, how
  far under, sells a day, the gold if you buy, its track record, and a Buy button on each row. Best first by the gold
  it should make you. Show: all, strong only, or what you can afford.
- **The section bar shows on Home too** (Home, Dips, Levelers, Raiders, Events, Yours, Farm, Crates): Home is a tab
  like the rest. The More ways tiles and Your buys on Wolf's calls are gone.

**Sessions** (closer to the C1 picture)

- Every block is its day's full width and says where and how much an hour. Sessions back to back stack down the day
  instead of squeezing side by side; a day too full ends in "+9 more" (hover: all of them; click: the next one).
  Nothing runs past an edge. The calendar takes half the page.

**The session tracker** (Fix A)

- Each control has its own box: pause and stop, a gap, then the size switch as a little window (a title bar when it
  goes to Full, a slim one for Strip) and Put it away as a chevron. They no longer look alike.

## Update 171 - Levelers opens instantly

- **Invest > Levelers** worked out every leveling material's read the first time you opened it after each hourly price
  file: a 100-150 ms stutter. Once you've opened Invest, Wolf reads them ahead in the background a little each frame,
  so the page opens in a few milliseconds. Nothing changes at login if you never open Invest.

## Update 170 - Calls with a record, a quieter alert bar, simpler tabs, and an audit of every update

**Calls you can check**

- **Every call shows its track record on your house:** "Calls like this: right 25 of 34 these 4 weeks". 70% or better
  is STRONG; a kind of call under 55% (20 or more graded) goes quiet until it recovers. When in doubt, no call.
- **Every buy says the gold behind it, worked out one way everywhere** (Invest, Today, the alerts): what it sells back
  for at its usual after the auction house's cut, times how often calls like it have been right.
- **One call for what you hold,** the same in the tooltip, Holdings, Sell yours and Sessions: SELL (with why), VENDOR,
  DISENCHANT, SELL DOWN, FALLING, else KEEP. Sell yours no longer says SELL on everything.
- **The tooltip says SELL** on something you hold that's worth selling now, with the gold. Optional: a small mark on
  it in your bags (Settings).
- **No price targets anywhere:** the Book's "take the profit over your X target" plan is gone.

**The alert bar** (your T1)

- One line at the top when new prices come in: "WOLF new prices · 2 SELL · 1 BUY", the gold beside it. Hover: the
  list; click a row: that item; right-click: not today.
- Once per price update, only what's new or got stronger; sells of what you hold worth 1g+ after the cut and the
  deposits it'll likely lose; buys STRONG BUY only, and your watch list. Never in combat, an instance or while typing.

**Simpler tabs**

- **Settings** opens on a short list, with a quick off switch for anything that pops up or talks. Everything else is
  under All settings.
- **Sessions** (was Your runs): your week as a calendar, each session a block shaded against your usual; click one for
  its loot and what to do with each, and a button to sell the SELLs.
- **Holdings** holds what Saved to sell later had (what you paid and since when); **Trades is Sales**.
- **Invest opens on Wolf's best buy right now,** with the gold and a Buy button. **Crates** moved here; the Reputation
  tab is gone (a Wowhead link on any item has its rep details).
- **Craft is Make and Train.** Make opens on the best thing this character can craft right now; Train is one card to
  300. Other professions are under one menu.

**Fixes from your games**

- **"History.lua: script ran too long" opening Wolf:** Today's market charts read 60 days of history for 240 items in
  the frame Wolf opened in, after every hourly price file. They read the 8 days they use now, kept for the day.
- **Wolf's list of what you hold** (every character's bags, banks and mail) was worked out again by each of a dozen
  pages; it's kept until what you hold or the prices change.
- **The chat box error** ("Secret values are only allowed during untainted execution"): Wolf never opens the chat box
  itself any more.
- **Craft opens much faster** with lots of items and history; every page draws once per click (some drew twice or
  three times).

**The update audit** (every update since the first, checked against 170)

- Every page link Wolf ever wrote still lands on a page that's there (the Book, Reputation, Raid & PvP, the Desk...).
- The Sessions calendar and the Invest tiles fit at every window size.
- Squares instead of arrows on the new Craft buttons, fixed - and the checks that catch squares, missing helpers and
  dungeon secret values now run with every test.

## Update 169 - No "too fast" on new zones; running low and Blackwater on the item card

**Fix: "You're doing that too fast" whenever you entered a new zone**

- **Bind-on-pickup loot** (new in 168) asked the game about an item it hadn't loaded yet every second, straight to
  the server. It goes through Wolf's paced questions now, like everything else.
- **Wolf's network channel** keeps up when a new zone moves its number (the game joins and leaves General, Trade and
  LocalDefense around it). Before, Wolf thought it lost the channel and left and joined it again, on top of the
  zone's own channel changes. Wolf's channel changes also wait half a minute after a zone change or loading screen,
  and never leave and join at the same moment.
- **If the game says it anyway,** `/wolf errors` gets a note (never a pop-up) of what Wolf did in the 10 seconds
  before: items asked, channel changes, messages sent.

**New, where you already look** (learned from classicwowforever.com's weekly economy report)

- **Running low:** under two days of stock at the rate it sells, the item card's Listed and the Market side box say
  "runs out in ~2h".
- **Blackwater against yours:** the item card and the Market side box say "Blackwater -18%" (or +) when the two houses
  are 10% or more apart and Blackwater sold 5 or more this week.
- **Movers are real ones:** 10 listed or more (was 5), and nothing under a third or over three times the price before
  (a stray listing, not a market).

## Update 168 - A clearer session tracker, a quieter Wolf, and a tidy-up

**The session tracker**

- **Each number says what it is.** The strip reads `12:40  made 48g 20s · 31g /hr`. Full shows the zone and time on
  top, then MADE and AN HOUR in two boxes the same size, then what the run found.
- **Put it away:** the new **–** button hides the tracker and the session keeps running. A small green dot on the
  minimap button says a session is still going.
- **Right-click the minimap button:** shows or hides the tracker (or starts a session when none runs). No menu any
  more: newer prices and a newer Wolf stay on the button's glow and tooltip (/reload loads them).
- **Bind-on-pickup loot counts at what you'll really get:** the vendor's price, or disenchanting when your character
  can disenchant it and that pays more. It never reaches the auction house, so its auction price no longer counts.
- **A redraw that fails is logged and tried again,** not left frozen until a /reload.

**Quieter**

- **Enchanting customers are off unless you turn them on** (Settings > General, "Find me enchanting customers"), and
  never write in chat: who asked in the last hour is on Craft > Enchanting. A character that can't disenchant hears
  nobody, and enchants saved by mistake for one are dropped.
- **Undercuts are a row in the sell alert**, first in the list, once a day an item ("Tell me when I'm undercut").
- **Gone, with their settings:** the wolf's notes in chat, the line after an auction house visit, farm tips in chat
  and other Wolf users' deals in chat. They went to a quiet log nobody read.

**Tidier**

- **History is kept 28 days at most**, per Blizzard's terms of Dec 6 (day candles and intraday: 7, 14, 21 or 28
  days). A longer saved choice comes down to 28.
- **Each setting is in Settings once** (Look, sizes, ticker and tooltip in Basics; the memes in Alerts).
- **The guided start is gone** (retired in Update 146), and so are old tab names (The Desk, Raid & PvP, Closed beta).
- **Order books are stored flat**, one table per item instead of one per price: a little less memory held after a
  visit to the auction house.

## Update 167 - Lighter on memory, at the auction house and away from it

Measured on a login, a visit to the auction house with a full scan of 40,000 listings, and a minute of sniping
(Update 166 / Update 167):

- **What Wolf holds after login: 39 MB / 32 MB.**
- **What it makes and throws away in those three minutes: 140 MB / 96 MB** - what the game's memory list shows
  climbing, and what it stops to clean up (the frame drops). A full scan's burst: 50 MB / 31 MB. Sniping: 0.22 MB a
  second / 0.13. A login: 64 MB / 46 MB.

What changed (nothing you see; the numbers are the same):

- **The crafting list reads only what it uses:** each recipe's price and whether that price is a spike. It worked out
  everything about every one of ~2,300 items after each scan - 60 days of candles, trends - to read those two.
  Everything else is worked out when you open a recipe.
- **The fair price builds only its last 5 days**, not all 60, and reuses what's already built.
- **Deals don't keep the full stats of every item they look at** (~4.7 MB held all session), and skip them for items
  that aren't under their fair price by enough.
- **The sniper reads listings only up to the most you'll pay** (and at least 20), not all of them: the game makes a
  table for every row read, and an answer was ~130 KB of throwaway; it's ~25 KB. It also stopped copying them.

## Update 166 - A session tracker that stays put, and layer hops that don't end your session

- **Layer hops don't end your session any more** (Jay: "it just ends as soon as I hop into another layer"). The game
  can say you're "inside" while the world reloads around a hop, and Wolf took that for walking into a dungeon. Now
  only a real dungeon, raid, battleground or arena ends a session that way, and for 3 minutes after you join or leave
  a group or see a loading screen, only your hearth, a flight, a real instance or your Stop can end it.
- **A backstop:** a farming session that ended less than 15 minutes ago for any other reason is picked back up by
  your next loot in the same zone - the same totals, the minutes between not counted.
- **/wolf session why** says why your last sessions ended, so if one ever ends when it shouldn't, we'll know what did.
- **Two sizes, Strip and Full** (Jay: "the trackers just have two sizes"). The switch sits in the corner of both, and
  a right-click anywhere on the tracker flips between them. Top 3, the strip's hover drop-down and the mouse wheel
  changing the size are gone; the wheel still scrolls Full's finds.
- **It stays put:** pinned by its top-right corner, so pause, stop and the switch never move when the size changes
  (it was pinned by its middle and jumped out from under your mouse).
- **The minimap icon is the default again:** hover it for your session's gold and gold an hour; right-click for the
  menu - Show or Hide the tracker, Stop the session. The old session card is gone.
- **Fixed: a farming session that ended while running (a hearth, a flight, an inn) was saved with its minutes counted
  twice**, so Sessions showed half its real gold an hour. Old sessions where it shows are halved once.

## Update 165 - The sniper stays on a hit (lessons from Midas)

- **A hit gets the line to itself.** Whoever lists one cheap usually lists more at that price within seconds, so for
  6 seconds after a hit, a buy or a miss only that item is searched - no checks of your recent items or a group in
  between - at most once a second while Buy shows it, so your press finds the server free. (It used to go quiet for
  3 seconds after a hit.) Every search still counts towards Wolf's 90 a minute.
- **Buy goes dark on an old answer.** A hit more than 5 seconds old no longer lights Buy or the green rows: the
  listings stay shown until the next answer is in, so Buy never offers what may already be gone.
- **A miss shows on Buy, not in chat.** When someone else gets the listings first, Buy says "Someone got there first"
  (or "Didn't go through") for a few seconds, and that item is searched again next. Wolf's other windows still tell it
  in chat as before.

## Update 164 - Smoother at the auction house, and a simple snipe terminal

- **No more lost frames at the auction house** (Jay: "feels like I'm losing frames there"). Every search you made, and
  every one the sniper made, had Wolf work out its crafting profits and rare finds again from scratch - a few hundred
  ms of work and a pile of memory each time. At the auction house they now wait: at most every 5 minutes, and once
  when you leave. A full scan and the hourly prices still bring them at once. Disenchant odds heard from other Wolfs,
  and your own disenchants, change the crafting list at most once an hour.
- **Snipe is a simple terminal** (the Snipe tab at the auction house): type an item (typos are fine; each match shows
  its normal price and how many sell a day), check the most you'll pay (Wolf fills in a snipe price), Snipe. Its
  listings show as a table - each one's total, how far from normal, who listed it - the ones at your price in green,
  and Buy says what it takes: "Buy 3 for 52g 20s", with your gold after it. Your last four items sit under the box,
  one click each, at the price you gave them; a quiet check now and then lights one up when it's listed under your
  price. The "area" watch is gone.
- **The sniper paces itself the way the snipers that work on Forever do:** every request to the auction house counts
  towards the server's minute (buys, posts and cancels too), the next search goes the moment the game is ready, a
  search the server dropped goes again half a second later (only drops that keep coming slow it down), a "ready"
  signal stuck for five seconds isn't waited on, and after a buy it waits 1.5 seconds before searching that item
  again. The mouse wheel or your key presses Buy only once it has shown what it buys for half a second.
- **/wolf perf** tells what ran during your last visit to the auction house, and how the server treated your
  requests (sent, queued, dropped, how fast the sniper's searches were answered).

## Update 163 - The leveling helpers, the Forever way

- **"attempt to call a nil value" at a vendor** is fixed: buying your route's recipes asked the vendor the Classic way,
  which Forever doesn't have.
- **Buying vendor goods for your next rank works again** - the same old call left that list empty on Forever, so it
  quietly bought nothing.
- **"Make the next leveling step" opens your profession's window again** when it's closed - it looked up the
  profession's spell the Classic way.

## Update 162 - Two errors fixed

- **"attempt to compare number with string"**, which could show over and over: Wolf's market-crash watch kept an
  item's group and a group's name in one list, and a group's number (709, herbs) can also be an item's - an item could
  come out grouped under "Herb", and the list of groups couldn't be sorted. Kept apart now. An error from Wolf's
  background work now also says which part of Wolf it came from.
- **"tried to call the protected function"** (the game's "interface action failed"): Forever blocks joining or leaving
  a chat channel in a fight, a dungeon, a raid or a battleground. Wolf's channel now waits until you're out, as its
  messages already did.

## Update 161 - Holdings you can trust: Forever's real bags and bank, mail that expires, Bagnon fills the gaps

- **Your bags and bank, read the way Forever lays them out** (Jay: "it's showing 2 Arcanite Bars I don't have"). Wolf
  read Classic's bag numbers: Forever's fifth bag counted as bank - frozen at your last bank visit, so what you sold or
  used from it kept counting - your keyring counted as bank, and bank tabs past the fifth were never read. Now your
  five bags are bags, the bank is read tab by tab, and the keyring is left out. The same fix reaches Sell (items in
  your fifth bag show to sell) and Reputation's "in your bank".
- **Your bank checks itself.** At log-in Wolf compares the bank it read with the game's own live count; once three or
  more items agree, the live count wins - anything that left your bank drops out without a bank visit.
- **Mail that expires stops counting** the day its letter would be gone; items on a cash-on-delivery letter aren't
  yours until you pay; past the 50 letters the mailbox shows, the hover says how many it didn't. Mail sent to an alt
  that hasn't arrived in 30 days stops counting as "on its way".
- **Your alts' auctions count** in what you own (each at that character's last visit to the auction house).
- **Bagnon fills the gaps:** a character Wolf has never seen, a place Wolf hasn't read yet, an alt's bank Wolf read
  the old way. Wolf's own readings always come first; only items the auction house trades count from it, marked "from
  Bagnon". Settings > Sources to turn it off.
- **Every holding's hover says where it is first, and how old each reading is** ("Jayfarm · mail 2 · read 9 days
  ago"); counts that only come from week-old readings show dimmer. Right-click: **Not there any more** clears a wrong
  reading. Click a character in By character: **Forget this character** (until it logs in again).
- **Hover the total for "If you sold it all this week":** of each item no more than the whole server buys in 7 days,
  the rest at what a vendor pays - and the item that makes most of the gap ("2,400 Plaguebloom is 13 days of sales").
- **Market's Web** shows for every item again (it came up empty for some, like Nexus Crystal), and its boxes stay clear
  of the item in the middle.
- A market check that could stop on a sales rate without its hours is fixed.

## Update 160 - A cleaner session tracker, pickpocket and dungeon runs, farm finds nobody names, smarter prices

- **The session tracker, redone** (Jay's pick: S1 open, S2's strip folded, T2's sizes). Three sizes - Strip (one line:
  time, what it's made, gold an hour, pause, stop), Top 3 and Full - with one three-bar switch in the same corner on
  each; the mouse wheel over the top steps between them, and hovering the strip drops your top 3 under it. Full shows
  what it's made large with gold an hour beside it, the finds with their icons, and lights the newest one for a moment.
- **Pickpocket runs:** each Pick Pocket counts, and what came out of it - "84 pockets · 1g 65s a pocket".
- **Junkboxes and lockboxes** count at what they hold on average until you open them; then the box comes off and its
  coin and contents count instead - nothing counted twice. Opening them in town within 3 hours goes back into the run
  they came from, and the run doesn't end while you open them.
- **Dungeon runs:** each time you go back in after leaving (not a corpse run), the run before is closed - "3 runs ·
  17 min a run · 101g a run". Gear counts at what a vendor pays unless the auction house was seen selling it; hover a
  piece for vendor, auction house and disenchanting side by side.
- **One line in chat when a session ends:** where, how long, what it made, gold an hour. Settings > Alerts to turn off.
- **Disenchant odds from every Wolf.** Each Wolf shares what its disenchants gave on the Wolf channel; the odds are
  Classic's corrected by everyone's - checked, and no one Wolf can count for more than 300 a band.
- **Farm finds nobody names** (Jay: "coming up with the alpha on a lot of different lucrative farms"). Every day Wolf
  scores every mob at today's prices and adds up to 15 finds to Farm's spots, NEW for three days - each says whether a
  farm guide or addon Wolf checks already names it. A spot whose key drop is falling says so ("others are likely
  farming it"). New on the auction house: an item first listed this week, with who drops it.
- **Learned from AuctionMaster:** Wolf asks the game which realm type you're on (no more guessing from the name); the
  Market box says what share of listings sell and turns "days to sell out" orange when two weeks of sales are already
  listed; your own sell rate shows when it's far from the house's ("priced too high?"); a picked recipe says its profit
  against what the materials cost, and why not ("hard to sell", "crowded"); a material's listing over 6 hours old
  counts at its usual price; a deep scan that gets no answer reads the browse list after 30 seconds instead of
  stopping; with AuctionMaster installed, its prices fill in where they're an hour newer than Wolf's.
- **Picks charts:** each row's chart stays clear of its price and "sell in...", and the card's chart is one smooth line
  with its shade under it.
- For bug reports: /wolf taint on records what Wolf tainted and what the game blocked, for this session only.

## Update 159 - Real prices for cooldown materials, new normals, item sources back

- **"Why is it showing Mooncloth at 79 silver each"** (Jay, on Gloves of Spell Mastery). With "cheapest way" on, a
  material counts at whichever is less, buying it or crafting it - and Mooncloth "crafted" from 2 Felcloth came to 80s
  against its 38g on the auction house. But Mooncloth has a cooldown: no one makes 8 for a craft. A craft with a
  cooldown (Mooncloth, Arcanite Bar, Refined Deeprock Salt, the transmutes) is never a way to get a material now. On
  real prices that changed 123 recipes, and 17 of the top 40 crafts were fake picks (Lionheart Helm, Mantle of the
  Timbermaw, Mooncloth Shoulders...).
- **Shop buys what a made material is made from.** The craft card's Shop put made materials on the Buy list at their
  craft cost (nothing ever bought); Mass craft's left them off. Now what they're made from goes on, counting off what
  you hold. Vendor goods stay off the auction house list.
- **A material row says how it's priced:** "each" (the auction house), "made" (hover: what from, who knows it, its
  auction house price) or "vendor". An item's "Craft it" line says when the craft has a cooldown.
- **Timers in whole days.** Mooncloth's 95 hours said "every 3 days", Arcanite "every 1 days", a transmute "every 0
  days": now every 4 days, every 2 days, once a day.
- **New normals** (Jay: "when an item settles at a new price, it's important to know how many sell at that price and
  what the volatility is"). The robot flags an item whose price moved 15% or more: settled at a new normal, or still
  finding its price. The lines already there say so: the item's header ("at a new normal, was 59g"), the Market box's
  first line ("New normal since Dec 10") and its sales line ("sells 611 a day (was 279) · consistent"), the item card's
  Usual and Sells a day, the tooltip's Shift line. Sales are consistent, variable or volatile.
- **The brain:** a settled price is the item's usual - Mooncloth at 40g isn't "38% under normal" ten days after it
  settled. A fallen price that's still finding its level is "Don't buy", and if you hold it, Today warns you. The
  tooltip's "against its normal" now uses the call's normal.
- **Item sources back.** Dec 19's automatic update took Wolf's code file for the prices and dropped 5,000 items' sources
  (drops, farm spots, world drops, some vendor goods). Rebuilt with the real prices, and the job now stops if a file
  has no prices in it.

## Update 158 - Wolf's Den's pieces, one line each in the AddOns list

- **Turning off one of Wolf's Den's pieces turned them all off** (Jay: "when people are picking what server AH info
  they want, disabling one seems to disable them all"). The game groups addons whose names share a start - WolfDen,
  WolfDen_US_PvP, WolfDen_EU_RP... - under one entry in its AddOns list, so the pieces moved together. Each piece now
  names itself as its own group: its own line, on or off by itself. Their notes also say what's true: Wolf's Den loads
  only your realm type's piece, so there's no need to turn any off.

## Update 157 - Invest's card fits, Reputation opens on its home

- **Invest's call card never runs under its buttons** (Jay's screenshot: the track record overflowed). What doesn't fit
  above the buttons goes, from the bottom: the track record first, then Wolf watches it; the call and why always
  show. A new test checks every window size with the longest words Wolf writes.
- **Reputation opens on its home page the first time** (Jay: "Reputation doesn't land us on our main reputation page
  instantly"). On the tab's first click of a session the page wasn't built yet, and asking for its home fell back to
  Recipes; now home is kept for it to open on. Craft was fine; both are tested on their first opening.

## Update 156 - A fix for the calendar in dungeons

- **"Extra/Logic12.lua:281: attempt to compare field 'sequenceType' (a secret string value...)"** (Jay's error, in
  Scholomance). Forever's client hides the game calendar's fields as secret values at times - in a dungeon - and Wolf
  compared one while reading the holidays and battleground weeks. A reading with secrets in it is now skipped: Wolf
  keeps the last calendar it read, and the next reading outside takes its place.
- **Fewer pop-ups in dungeons** (Jay: "why are we suddenly popping with all these errors?"). Inside a dungeon the game
  hides more from addons. Every game event's hidden values now reach Wolf as nothing (it was only chat's), the loot
  log skips a loot whose item or source is hidden, and an error from a hidden value is kept in Wolf's own log
  (/wolf errors) instead of popping up - Wolf skips what it can't read, and there's nothing a player can do about it.

## Update 155 - A fix for players with a lot of Auctionator history

- **"Sources/Auctionator.lua:90: script ran too long"** (a player's error). With Auctionator installed, Wolf counts the
  days Auctionator scanned the whole market. It walked Auctionator's entire price database in one go - every item,
  every day it keeps - and with a big database that ran past the game's limit on one script. It's now counted a slice
  each frame, like Wolf's other big jobs, the last count answering meanwhile (kept between sessions).
- **Less after every loading screen** (Jay: "every zone I go into, it keeps saying you're doing too much"). The count
  above was redone whenever other Wolfs' prices came in (at most every five minutes) - and right after a loading
  screen they always do - so with a long-used Auctionator the error came zone after zone. And four of Wolf's
  once-a-day chores ran again after every loading screen, not just at login: the recipe check against the news (every
  recipe Wolf knows), grading the news, grading the item web's leans, and tidying the alerts. They now run once a
  session (log in or /reload). A new test zones in with a 30,000-item Auctionator and checks nothing stalls.

## Update 154 - Europe is back

- **Wolf's Den follows Europe again**, every EU auction house and realm type, beside the US (asked for on CurseForge;
  Jay: "Switch it on"). Each player's Wolf still loads only its own region and realm type, so US players load nothing
  more. Europe's history starts today: for its first week Wolf is still learning what's normal there, so its calls
  are thin until then. The event picks (the Faire, the holidays) come from the US houses' record - the events are the
  same everywhere. The hourly companion file stays US. RULES.md R2 says so; R3 (a Wolf reads only its own region's
  prices) and the rest still hold.

## Update 153 - Picks that check the history: windows not dates, alerts for what you hold or watch, the news card

- **Wolf's picks check what an event really did** (Jay: "if it picks for that reason, it should check the price
  history"). The robot keeps an event record: every hour it measures each event's first two days against the week
  before it, the market's own drift taken out, all 12 US houses. At the Darkmoon Faire (Dec 7) 15 of its 17 turn-ins
  rose 20%+; at Winter Veil (Dec 15) Small Egg did, and none of its cloth or leather. Only what moved is picked.
- **No picks for battleground weeks.** A Call to Arms runs every week, back to back, so there's no quiet week to buy
  in, and last month the potions moved with the raids' opening, not the battlegrounds. That's what made Greater Fire
  Protection Potion a Warsong Gulch buy. The card stays and says why. The old battleground-week sell alerts are gone.
- **Why it fell, before it's a buy** (Jay: "it needs to know why it can't go back up"). For anything well off a recent
  peak with its sales gone, Wolf looks for the cause: the event it rose for (that comes back: the pick stands), a news
  story that week, or its whole group peaking together (a rush that's over: Skip, with why). No cause found: no buy.
- **Windows, not dates** (Jay's K1: "short-term holdings ... sell between 1 to 7 days"). The picks sit in two lanes,
  Short-term and Hold 1-3 weeks, each row saying "sell in 1-7 days" or "sell in 1-3 weeks" and whether you hold or
  watch it. The windows are measured: Faire turn-ins sold highest the day it opened and the day after; Winter Veil's
  items rose 3 days before it and were gone 2 days after. The call card gains Wolf watches it.
- **Alerts for Invest's picks and your watch list** (Jay: "it should notify them with the pop-ups ... and their watch
  list"). The same slim pop-up: a pick you hold when its sell window opens, on its last day, and when Wolf's call on it
  turns to Skip; something you watch when it's a Buy 10%+ under its usual, or its call turns.
- **The news card** (Jay's NC3, "chart first"). A click on a story in Today's news opens a card over Wolf instead of
  opening inside the tile (which clipped and led nowhere): the group it hit hardest with its chart and the moment the
  story landed marked, what else it moved, what you hold in it with Wolf's call, the link, and the group in Market.
  Drag it by its bar; X or Esc closes it.

## Update 152 - Wolf opens on Today again

- **Wolf opens on Today, every time** (Jay: "Today should be the main landing page on the addon open, not Invest").
  It used to come back to the page you left; with Invest moved up that read as Wolf opening on Invest. A link to a
  page (a card, an alert) still goes to that page.
- **Today is the first tab again, Invest right after it** (Jay: "change the order of it so Today comes first").
- **The Raid & PvP tab is gone** (Jay: "does Raid/PvP tab matter if it's weaved into Invest anyways"). Raid
  consumables are Invest's Raiders (with when to sell), PvP's are the event picks around each battleground week. Its
  raid gear (pre-raid BiS, the raid crafts, Onyxia's fire) is Craft > Raid gear. The raid night kit and Twinks went
  with it (Forever has no twink market). Old links land on the new places; the code is archived.
- **The Wolf count on Today is real now** (Jay: "it shows only 9 wolves on the server, there should be way more").
  A Wolf only counted when it shared something, so quiet ones never did. Every Wolf now sends a tiny hidden "here"
  at login and every 50 minutes (never in a fight or an instance, nothing in chat), and the count survives a /reload.
  It fills in over the next hour as friends update.

## Update 151 - Every tab gets a home: Invest on the event engine, Craft, Reputation with every faction

- **Invest is Wolf's first tab, and it opens on its home** (Jay's signed I1 on the event engine: "buy before an event,
  sell into it"). Coming up: the next battleground week, the next Darkmoon Faire, the holiday that's on or next, and
  raid night. Picks: each event's items and the inputs it moves, tagged BUY (the event opens within three weeks and the
  price isn't up yet), HOLD (you hold it), SELL (the event is on) or SKIP (already up 25%+ on its usual, or its market
  is falling), each with its event, why, its two weeks and a sell-by day - never a price. The picked one's card: the
  call, why, Wolf's track record, Add to buy list and Watch. Dig deeper: Events (the whole list), Dips, Levelers,
  Raiders, Yours, Farm. What it rests on: Wolf's replays and the Dec 2 lock-in on Jay's house (event picks rose 25%+ in
  the week before 40% of the time, any item 19%; most gave it back after).
- **Craft opens on its home** (Jay: "this is perfect"): the three crafts that bring the most gold a day, profit
  crafts across every profession (or yours), and what Wolf's route to 300 costs today for each profession. Dig deeper:
  Make, Train, Mass craft, Reputation.
- **Reputation opens on its home, with every faction** (the faction study): what each faction's unlocks make and
  whether it pays at your house, the gold to unlock it from where you stand (turn-ins bought on the auction house, or
  farmed), the turn-ins grinders are buying, and your standing. A new Factions page: every faction's unlocks that pay,
  and its turn-in priced. Centaur clans, Timbermaw, Cenarion Circle, Argent Dawn, Barkskin Burrow, Kirin Tor (Earthen
  Ring for the Horde), Nightclaw Druids, Thorium Brotherhood, and the supply camps.
- **Levelers is information, not buy calls.** The replays found leveling demand alone gave no edge: what's under its
  normal shows blue, no Buy list buttons.
- **Raiders says when to sell: before raid night** (the reset), with the day. On Jay's house, consumables sold on raid
  day made +24%, held ones +7%.
- **RULES.md trimmed** from 13 rules to 8 (doubles merged; R1, every hour, added).
- Fixed: Raiders said "The last 0 weeks" on a short price file.

## Update 150 - Every US realm type for CurseForge players, with everything friends get

- **Every US realm type** (Jay: "make sure curseforge users get AH support from any realm"; then "Just keep it US
  only"). Wolf's Den carries every auction house of every realm type in the Americas: Normal, PvP, RP, RP-PvP. The
  companion's hourly file stays the US houses Jay ships.
- **CurseForge 1:1 with the companion's Wolf** (Jay: "make Curseforge 1:1 with the friends addon"). Each house in the
  Den is now exactly as the hourly file has it: 28 days of lows (was 14), what sold day by day and hour by hour, the
  supply pressure, the read. Plus the news, Intel, the web's weights and the newest version, which only the hourly
  file had. CurseForge players get the same calls, charts and alerts.
- **Blizzard's hourly prices now travel the Wolf channel** (Jay: the channel was built "to bridge the gap", AMT-style).
  Since Update 109 only players' scans went Wolf to Wolf, never the hourly file's prices; that rule outlived its
  reason (Update 122 made prices hourly for everyone). Now a Wolf whose newest prices are the hourly file's - a friend
  with the companion, or anyone who loaded a newer Den - offers them like a scan, and everyone on the server and side
  who's behind takes them, with no /reload. A Wolf asks at once when it hears a newer hourly read on the channel,
  not at the next hour. Today says where they came from: "Blizzard prices 25m ago from Bravo".
- **Lighter sharing, since it now runs every hour.** Packing a transfer made a small list for every number (some
  20 MB thrown away per whole market sent); it reuses two lists now, the characters sent exactly the same. And prices
  from other Wolfs rebuild the "crafts that pay" list at most once an hour (it goes through every recipe: about 30 MB
  made and thrown away); your own scan, a /reload and the hourly file read at login rebuild it as before. Measured
  with a whole hourly transfer sent and taken mid-session: peak 84 MB before, 70.5 MB now (login budget 75 MB).
- **Prices received from other Wolfs aren't said in chat any more** ("Received 150 prices from..."), unless you
  pressed Exchange: with hourly prices coming every hour it would have been a line an hour.
- **RULES.md:** every rule that decides who gets which prices - where it lives, when and why it was set, whether it
  still holds - with a RULE tag at the line that does it; a test fails when the two disagree. The dead
  "3 hours late" ask of Update 109 is removed.
- **Only your own prices are loaded.** The Den is an index plus a piece per region and realm type (WolfDen_US_PvP and
  so on: load-on-demand addons beside it). The Den loads only yours as the game loads, before Wolf; Wolf lets go of the
  other side's house after login as ever, so in game you hold what a friend's Wolf holds.
- **Fixed: a player outside the Americas got the US prices as if they were theirs.** Wolf picked "the only region
  in the file" when the game's region id wasn't one it knew. It goes by the game's region, its region name, or the
  region in the realm's name now, and shows nothing rather than another region's prices.
- The Den and the hourly file are merged house by house (was: the newer file whole, the other thrown away), but a Den
  house over a day and a half old stays out: the companion puts the Den in once and never updates it, and a friend
  shouldn't see weeks-old prices for a realm type Jay doesn't ship.
- **A realm that doesn't tell its type learns it** (Abisynth's "it can't tell my realm type"). Blizzard's realm list
  doesn't carry Forever's realms, so: another Wolf on the server tells it (one that read it off its realm's name or id,
  or two that agree); Settings > Basics > Realm type still wins. Wolf keeps it for the realm, and tells the Den, which
  loads the right prices at the next login before the loading screen ends. A realm Wolf can't tell is no longer
  worked out again at every price read (the Auctionator list was searched each time).
- Realm names in other languages are read too ("JcJ", "Rollenspiel"...).
- The Den's CurseForge page text says every US realm type (tools/curseforge/den-description.md).
- Tests changed because their feature changed: the price exchange's wire record (each transfer's opening now says
  whose prices they are, "s" or "h", and the three unasked-for "Received ... prices" chat lines are gone); the robot's
  Den test (was "14 days, nothing hour by hour", now "an index,
  a piece per realm type with every house as the hourly file has it"); new: every region, the load test's "every
  region" step, "hourly prices on the channel" (a friend with only the hourly file answers a CurseForge Wolf a day
  behind; a Wolf 10 minutes behind gets nothing; taken quietly, labelled; an older Wolf's transfer still reads as a
  scan; a newer read asks at once), and in the full suite a whole transfer sent and taken mid-session within the
  login budgets (measured: 186 messages over 67 s, slowest frame 20 ms when sending starts, peak 70.5 MB).
- Archived: tools/archive/update-150 (Data/Extra1.lua, Sources/Feed.lua, Sources/Net.lua, Sources/Share.lua,
  History.lua, Craft.lua, Extra/UI19.lua, WolfDen/WolfDen.toc,
  tools/den/pack.sh, tools/curseforge/den-description.md, WolfDen/Prices.lua).

## Update 149 - Today's opened news story fits; the cost to craft in tooltips

- **Fixed: an opened news story on Today ran out of the window** (Jay's screenshot: over the footer and the game,
  lines on top of each other). It always fits the news tile now. Where the window is too short for the signed layout,
  the story's link moves up beside its source and Close; if it's still too short, fewer groups show, with "+N more" on
  their label. Nothing in the tile can draw outside it any more. The tests open a story at every window size.
- **The cost to craft, in item tooltips** (Jay: "hard to tell the price of a crafted item in terms of how much it is to
  craft it"). Under Vendor and Auction: **To craft**, what one costs from its materials, and beside it what crafting one
  leaves after the cut (green, or red at a loss) - for every crafted item, whether or not you know the recipe (yours
  if you do). On today's prices: Flask of Distilled Wisdom, Auction 35g 95s, To craft 31g 37s, +2g 78s.
- The opened story's "what you hold" line says what one costs to craft, too.
- **Fixed: the Settings tab was empty but for About** (a CurseForge player: "When I go to the settings tab there are no
  settings or options at all"). Since Update 117, laying out the right column hid every section of the left one -
  Basics (with Realm type), Alerts, General, Scanning, Sources, Prices - in both views. Both columns show again, and a
  test opens Settings both ways and looks for them.
- Archived: tools/archive/update-149 (Extra/UI19.lua, UI/Extras.lua, UI/TabSettings.lua).

## Update 148 - Move the sell alert anywhere; a fix for an AFK error

- **The sell alert moves easily.** Drag it with the mouse - no Shift - and it stays there from then on. It doesn't fade
  while you hold it, and letting go isn't a click. To place it without waiting for an alert: Settings > Alerts >
  "Where the sell alert shows" > **Move it** puts up a sample that stays until you click it; **Reset** puts it back over
  your bags.
- **Fixed: "attempt to perform boolean test on local 'afk' (a secret boolean value)"** (Jay's error, Portfolio.lua).
  Forever's client sometimes answers "are you AFK?" with a secret an addon can't read; the session pause now leaves the
  session as it is then. The sell alerts' combat check is guarded the same way.
- **Fixed: recipes lost which recipe item teaches them** (since this morning's robot run, companion builds only).
  Blizzard's API answered the robot's recipe search with "too many requests" (HTTP 429) once, and the robot wrote and
  committed Data/Recipes.lua without that list: "Recipe: not in Wolf's sources yet" on recipe lines, recipe bets and the
  Intel's "recipe not found yet" judged without it. The list is back, and the robot now waits and retries a 429 - and if
  the search still fails, keeps the list the file already has instead of dropping it.
- Hyjal Berries has a source: looted from Hyjal Bears on Mount Hyjal (Wowhead Forever; players also report the Deadwood
  furbolgs' cave, and say it's bugged for now). It was the one auction house item with none.
- The calendar test checks the next Faire on Forever's calendar instead of Dec 7's, which left the list once it was over.
- Archived: tools/archive/update-148 (Portfolio.lua, Extra/UI20.lua, UI/TabSettings.lua).

## Update 147 - The audit: fixes from checking every function

- **"Sell it" now points at the item.** Today's and Invest's "Sell it", and the sell alerts' click, opened the Sell list
  but never picked the item: the piece that does it had never been written. At the auction house the Sell list now
  picks it (the one Next posts) and looks up its price.
- **Bars and badges in the modern look were placed against a rounded shape the game can't anchor to**: the Mass craft
  button's count, Craft > Train's progress bar, and the Reputation tab's three bars (each camp, your camp, the card).
  They're placed against the shape's own frame now. A new check fails the tests if anything does it again.
- **Where to farm: a mob's name ran past its row** ("Red Wyrmkin · Wetlands · 58-59 elite") - it was fitted before the
  drop chance beside it was filled in. Filled first now.
- **At the largest text on the smallest window, nothing is cut any more**: an item's call on Market takes the whole
  width under its buttons when they'd leave it about 110 px (long reasons were cut mid-word); the market cards' small
  line steps down a point before cutting; a tag like OVERPRICED uses its chip's margin before it's cut; the search
  list's tag column fits it.
- **Settings > Signals: "Outlook: floor, craft cost, supply, chart" is gone.** The Outlook it switched was removed in
  Update 131, so the box did nothing.
- **The Outlook's leftovers are cleared out (Jay: "clear out the Outlook clutter").** Every place that still asked the
  removed Outlook - the item page's call and its hover, the Buy list, recipe bets, the sell-down plan, the market's
  mood line, the web's reasons, and "the brain's week" on drops, spots and recipes - asked something that was never
  there, so none of it showed. Taken out; nothing you see changes. One piece comes back working: the sell-down plan
  sells what goes as it is first "while a spike lasts" again, the spike now by the sell alerts' tested rule.
- **The release checks are honest again.** The brain's buys and Invest's lists were judged on a test price file from
  before the robot's read (Update 131): it can't make buys, so "0 buys" failed every release. They're judged on the
  newest released prices now (downloaded for the run, never kept: Blizzard's 28 days). The Levelers bar matches the
  signed picture (only what to act on: 11 rows, 4 buys on Dec 16's prices). The layout check knows the Mass craft
  drawer is solid (the page under it isn't seen), and the audit knows the game's own issecretvalue.
- Checked on Jay's real save and the newest prices: every tab, Invest lane, Holdings view, Craft view, the cart, item
  cards, market pages and farm windows open without an error; login's slowest frame 10 ms.
- Archived: tools/archive/update-147 (Ahead.lua, Core.lua, Data/Extra4.lua, UI/TabCraft.lua, UI/Farm.lua,
  UI/TabSettings.lua, UI/Snipe.lua, UI/TabMarket.lua, UI/Widgets.lua, Extra/Logic9.lua, Logic11, Logic12, Logic14,
  Logic17, Logic19, UI2, UI8, UI15, UI20).

## Update 146 - Sell alerts, every Invest lane for everyone, smoother with a busy Wolf channel

- **Sell alerts (your pick, P1a).** A slim line over your bags when something you hold is worth selling: the item,
  SELL, and how far over its usual. Hover for why and how many ("sell 13 of your 26": only what the market takes in
  about a day); click opens the Sell list at the auction house, or the item's card elsewhere; right-click: not today.
  Silent, never in combat or a dungeon, raid or battleground (it waits until you're out), one at a time, each item
  once a day, worth 1g or more. Shift-drag moves it; Settings > Alerts > Sell alerts turns it off. It says sell when:
  - **the market spikes**: it trades 15%+ over its usual and sells at its usual pace or more. Checked on the robot's
    history (12 US houses, 28 days, both halves agreeing): the next 3 days averaged 16% under such a spike, and a day
    later 7 in 10 were still 5%+ over the usual - sell into it, and the next day still pays. A live price back at its
    usual ends it; a group piling up listings holds it back.
  - **its week is on**: raid week, Onyxia's first week, battleground week, the Black Market's ceiling (Futures' calls).
  - **a Wolf buy bounced**: what you buy at the auction house while Wolf's call says BUY is now remembered (any
    window). Back at its usual, or 10%+ up on what you paid after the cut: sell. Or **it isn't bouncing**: 3 days on
    and still 10%+ down, or its group falling (of dips that far down on day 3, 3 in 4 hadn't recovered by day 7).
  On Jay's own save with the newest prices: 4 of 82 held items alert. Each check is about 2 ms; the event lists are
  read in the background, one a frame, every half hour.
- **The guided ladder is gone.** New installs had "Guided: one step at a time" on, which hid Dips, Levelers, Raiders
  and Yours until a step nobody could reach anymore (its first-flip card left in 135), so new players - CurseForge
  ones most of all - saw only Farm in Invest. Every lane shows from the start now, and the setting is cleared on login.
- **No more stutters from other Wolfs' prices.** On a busy server, other Wolfs' live prices came in every few seconds
  and each batch made Wolf redo every list. Now a batch only marks things for an update, and the full redo runs at most
  once every 5 minutes. Measured on the real hourly file with a busy channel: frames over 16 ms went from 14 to 1, and
  the memory Wolf churns through fell by about two thirds.
- **Today draws in a fraction of the time.** Its price lines kept being rebuilt from scratch (56 ms and 10 MB a draw);
  the file part is now kept until new prices come in, and each draw only adds the live point (about 9 ms and 1 MB).
- **Today says where your newest prices came from.** When prices newer than the hourly file reach you from another
  Wolf, the Right now line says so, quietly: "prices just now from Bravo's scan", or "from 3 Wolfs". No chat, no sound.
- Archived: tools/archive/update-146 (AHSession.lua, Core.lua, Data/Extra5.lua, UI/TabSettings.lua, Sources/Net.lua,
  Sources/Share.lua, Extra/Logic21.lua, Extra/UI19.lua, Extra/UI20.lua, Extra/UI21.lua).

## Update 145 - Calls from the newest prices, without a /reload

- **The hourly read now travels Wolf to Wolf.** The price file only comes in at login or a /reload, so a long session
  made its calls from an old read. Now any Wolf that has a newer read (someone who logged in or reloaded after the
  robot's last one) says so on the hidden Wolf channel; once two Wolfs say the same read, the Wolfs behind ask for it
  and one sends it: the items in a dip with their numbers, and every group's state - about 15 KB, a message a second or
  so, never in chat. Each Wolf checks it against the fingerprint the two said, goes by it, and can pass it on.
  Tested on two real hourly files: a Wolf on the older one, sent the newer read this way, then matched the newer
  file's calls on 729 of 732 items (the 3 left are cheap-listing snipes, which come from the listings themselves).
- **What changed, marked (your pick, F2).** On Invest > Dips, a buy the newer read added has a thin gold edge and NEW
  for that hour; a buy it ended stays once, dimmed - "the dip is over: back at its usual price · was a buy at 12:32" -
  then goes. Today's Right now line says which read the calls are from: "calls from the 1:32 read".
- When no Wolf with a newer read is around, nothing changes: the /reload note from 144 still shows.
- Archived: tools/archive/update-145 (Sources/Feed.lua, Sources/Net.lua, Extra/Logic21.lua, Extra/Logic24.lua,
  Extra/UI19.lua, Extra/UI21.lua).

## Update 144 - Calls that keep up, news that counts, routes that add up

- **A dip that's over stops saying BUY.** Wolf's dip calls come from the hourly prices, read at login or a /reload, so a
  dip bought out during your session used to stay a BUY until then. Now a fresh price seen live - your search or scan,
  or another Wolf's - back near its usual ends it: "back near its usual price: the dip is over".
- **News that says an item is going down turns its dip into a Trap.** Replayed on every US auction house after the
  Dec 9-11 hotfixes: dips on items a story said would fall (crafting costs cut, vendor prices cut, flasks needing fewer
  herbs) bounced back half as often as other dips (36% against 63%) and three in four stayed down - the same in both
  halves of the houses. A dip on an item with a "down" story this week now says why: "news: Crafting costs cut on
  ~190 recipes".
- **News reaches Today and your buys.** A story that names items (Intel's) is tied to their groups: it shows on
  Today's news when its group moves, and a "down" story holds back buys in its falling group, like the news watcher's.
- **Leveling routes add up again.** The routes now take the game's own recipes: since the Dec 9 cuts Superior Mana
  Potion needs 1 Sungrass and 1 Blindweed, not 2 and 2, so the Alchemy route no longer asks you to buy twice the herbs
  (six steps changed).
- **Today says when newer prices are waiting.** The hourly prices come in at login or a /reload; once yours are over
  70 minutes old, Right now's line ends with "/reload for the newest hourly prices". Nothing in chat.
- The login test can start at the price file's own time (--at-feed) and run Lua first (WOLF_PRE), for live tests on
  real data.
- Archived: tools/archive/update-144 (Extra/Logic3.lua, Extra/Logic21.lua, Extra/Logic24.lua, Extra/UI19.lua).

## Update 143 - easier on your CPU at login, and a network check

- **Logging in and reloading are lighter on your computer.** Wolf works out its lists (crafts, market, farming,
  search) a little each frame after you log in. Each of those jobs used to take its own slice of every frame, so the
  half dozen that start together took most of each frame, and at a high frame rate even more each second. Now they
  share one slice: a quarter of a frame at most (under 2 ms at 144 fps, 4 ms at 60), split fairly between them, so a
  scan you start isn't kept waiting. The lists take a few seconds longer to be ready; the game keeps its frames.
- **/wolf share test now tells you whether the server's Wolf network works for you**: whether you're in the server's
  hidden Wolf channel (and if not, why), whether the game carries Wolf's messages each way, and how many other Wolf
  users you've heard this last hour on the server channel, in your guild and in your group.
- The login test (tools/test/memtest.py) plays at any frame rate (--fps) and shows Wolf's busiest seconds.
- Archived: tools/archive/update-143 (Core.lua, Sources/Share.lua).

## Update 142 - trades start a session

- **A trade that brings you gold starts a session by itself** when none is running: a trading session ("Orgrimmar ·
  trading"). It counts every trade after, doesn't end because you're in town, pauses after a quiet quarter hour and
  wakes with the next trade; after 15 minutes paused it's over and saved (kept when trades brought gold). Out looting
  again, it gives way to a farming session. A farming session sitting paused gives way to it. A trade you pay into
  starts nothing. Settings > "Track farming by itself" turned off stops this too.
- Archived: tools/archive/update-142.

## Update 141 - sessions count traded gold

- **A session counts the gold you trade**, for selling summons, portals and enchants in town: each finished trade
  adds what they gave you less what you gave (a cancelled trade adds nothing). It counts in the session's worth and
  gold an hour, shows as "Gold traded" with how many trades in the session window, next to the coin on its page, and
  in a saved session's details. Start a session (right-click the minimap button) before you open shop.
- Archived: tools/archive/update-141.

## Update 140 - the little wolf on Wolf's pick

- **Wolf's pick on quest rewards** is now the minimap button's wolf, small and round in its gold ring, on the picked
  reward's icon corner (your W1, like rest XP's hearthstone). No outline, no words - on the dark name box the words
  didn't show. Hover the wolf: what it means. Clicking it still picks the reward.
- Archived: tools/archive/update-140 (Update 139's outline and words).

## Update 139 - Wolf's pick you can see, and no auction for a few copper

- **Wolf's pick on quest rewards** (your Q2): a thin dark outline around the reward Wolf picks, and "Wolf's pick" in
  small brown words under its name, in the quest frame's own look. (Was: small yellow words above the icon.)
- **Not worth listing** (your V2): when the auction house pays barely more than a vendor, the tooltip's Vendor line
  goes green and the Auction line gray with "not worth listing". The auction now has to beat a vendor by more than the
  deposit you put down (about 15% of the vendor's price), after its 5% cut, and a slow seller first loses the deposits
  of the times it'll likely come back unsold. Your example, vendor 5s 20c and auction 5s 80c: vendor it. The quest pick
  uses the same rule.
- Archived: tools/archive/update-139 (the old tooltip block and the yellow pick).

## Update 138 - Alt-click stays quiet

- **Alt-clicking an item no longer puts its price card in your chat box** (a CurseForge comment). It's off for
  everyone now; Settings > Interface > "Alt-click: price card to chat" turns it back on. Shift-clicking a chat link
  still opens the item's card in Wolf.

## Update 137 - Recipes, honest Holdings, raid sources

- **Reputation > Recipes** (new, first in the tab), built to your signed picture R2: pick a profession and see every
  recipe the supply camp sells, grouped under the standing it needs - green learned, gold you can buy it now, grey
  locked. Best value first in each standing: what pays back first, then what makes a profit. Each shows its Favor and
  what one earns; "PAYS BACK IN N" on the quick ones. The picked recipe on the right: what it needs, costs, sells for,
  sells a day, materials, profit a craft and how many crafts it pays back in; how to unlock it (the reputation and the
  gold in today's cheapest writs, then the Favor); who sells it and where, Writs to the standing ›, Show on map. On the
  left: each profession with how many of the camp's recipes you know, and your camp's standing.
- **Craft > Train: materials in route order** (your signed picture T1): the auction house list now runs top to bottom
  as the route on the left needs it, each with the skill where it starts, and vendor goods apart. Cheap steps show
  silver and copper ("1s 62c"), not "0".
- **Holdings counts what really sells:** a gray counts at what a vendor pays, never someone's 30g listing; everything
  else at what it sold for, a listing only where the market is real. Holdings and Today now show the same worth. The
  calls are off Holdings (Invest's Yours has them).
- **Where things come from** (the game's data of Dec 13): every supply-camp item has its line (33 more Merchant's
  Favor recipes); the Barrow Deeps recipes say they drop from its raid trash; Hyjal's ammo schematics name their quest;
  Scale of Onyxia says skin her.
- **Fits at every size:** the camp path's boxes and labels grow with the text size, Train's ranges and prices fit,
  long item names on Invest end in "...", the spot buttons and "no change today" fit their space, no arrow or minus
  squares, "pays back: 1 craft".

## Update 136 - Reputation

- **A new tab, Reputation** (after Craft), built to your signed picture R1:
  - **Camp path:** the supply camp of your side as a chain, Attune's way: green done, gold where you are, grey to do.
    Your first crate, the Shipping Label and Friendly; You're Hired! and Special Deliveries (how far along); today's
    writs, then Honored, Revered and Exalted, each with the gold and days it takes buying the cheapest writs first; the
    Forged Delivery Receipt for when cheap writs run out; and what it unlocks for the profession you pick - the camp
    recipes that pay back first, how many crafts that takes, and the Pack Kodo.
  - **Today's writs:** the five cheapest reputation, writ and item (made or bought), each once a day; Add to shopping
    list; every writ that beats a receipt.
  - **Favor:** what one costs buying a crate and its cheapest bundle, from a crate that drops for you, and every camp
    recipe of your profession.
  - **Waylaid Crates** moved here from Craft > Train.
- The camps' data: 150 Craftsman's Writs and every camp recipe, from the game's own data and the Merchant's Favor
  study (Favor costs from wow-professions.com).

## Update 135 - Invest; Today's news; Craft, as drawn

- **Invest replaces Make gold.** Five pages, built to your signed pictures:
  - **Dips:** when hundreds of items fall together, a banner says it's the market moving, not bargains. Wolf backs
    only clean dips (fell on their own, sell over 100 a day, the cheapest listing agrees), each with + Buy list. Beside
    them: the groups the news holds back until they settle, and early signs (listings thinning at a steady price).
  - **Levelers:** a tight list with tag dots (Buy, Held, Risky, Falling); Wolf's picks on the right, or the clicked
    item's card with its last day. "Since your last visit" says what changed.
  - **Raiders:** the raid consumables with Wolf's call, when raiders buy by weekday (your auction house's last two
    weeks), and what you hold in it.
  - **Yours:** what your items are worth, each with the market's call and Sell ›; your watchlist.
  - **Farm:** a split view. Kind tags, NEW spots from the refresh, ROUGH for Forever's own mobs, gold an hour as a
    range (others on your loop to the spot to yourself), the chase not counted, your sessions, Start a session, Map.
- **Today:** the big three (Herb, Leather, Metal & Stone) always, then the groups moving most today ("you hold 26").
  1D and 1W. One "today" number everywhere. RISING. Your moves is now the news: only stories that moved a market. A
  click opens one in place: what it moved, what you hold, Wolf's call, and the link ready to copy (Ctrl+C says so
  beside it). Today opens about four times faster (the "script ran too long" error).
- **Craft > Make:** Sells on the auction house and Makes a profit (on), I can make it now. One line says what's not
  shown and why (sells at a loss, never seen on the auction house, hardly sells). The best for you on the right; the
  picked recipe's card says what it sells for, its materials, what one takes, and how many against a day's sales.
- **Craft > Train** (was Grow): the route, and what it still burns with Invest's tags.
- **Tooltip with Auctionator:** Wolf's Vendor, Auction and Disenchant written over Auctionator's lines, the best
  green, said once. Without Auctionator, as before.
- **Fixes:** Hot right now counts what sold, never a listing (no more farms made hot by a green at a silly price).
  Falling items say FALLING, never OVERPRICED. The item card's call isn't cut off. Percentages round right (−18.2% is
  −18%).
- **An item never on the auction house** (bind on pickup, or nobody sells it): its card says where it's from instead
  of four dashes, and says why there's no price.
- **No more squares:** Make's filter ticks, Today's "Copied" and the sold-bar key use the game's own marks (its font
  has no ✓). A test now catches any character the game's fonts can't draw.

## Update 134 - Today to the picture; Craft, fixed

- **Today, rebuilt to your signed picture (C2).** Built fresh, not laid over the old page (the old one is archived):
  your money, then Right now - the moving group's chart (a smoothed 3-hour line, 1D / 1W / 1M, the turn marked, hover
  for the numbers) with the other two groups beside it on the same scale, the news under them - then your two moves,
  each a title and one reason. Money and coins line up.
- **Your money, in gold leaf (your pick).** A brushed gold sheen on the right of the money strip, and your money's last
  day as a line across it: green on an up day, red on a down one, a dot at now. Fewer than 3 readings: the sheen alone.
- **Craft, Make: numbers the market says.** Gold a day is gone (it guessed how many you'd sell and ignored everyone
  else selling). Each recipe shows profit a craft, sells a day and listed now, by profit. A recipe you don't know says
  where it's learned right on its row. The picked card fits, makes the batch with one click, says what it's made at,
  and says Learn it when the recipe's in your bags.
- **Craft, Grow: your route.** The steps done (struck through), the one you're on, the recipes it needs to learn and
  where to train the next rank as their own lines, mats left and the shopping list. Cheapest route or the guide's.
  Waylaid Crates by the title. At 300: nothing left to level.
- **Profession chips:** an alt's skill shows with the alt's name ("Blacksmithing  Aggrend 3"). Poisons is gone (a
  rogue's skill, not a profession).
- **Make gold:** Crafts that pay went back to Craft. Invest opens on Markets to watch. Levelers is one list, cheapest
  against its normal price first, Buy only where the price study backs it, said once. Steady no longer reads Careful.
  Every list has a scroll bar and a faster wheel.
- **Mass craft's drawer** is solid in the Classic look (the page showed through it).

## Update 133 - Craft, rebuilt; prices side by side

- **Tooltips: Vendor, Auction, Disenchant, side by side.** Every item's prices sit together, and the one that pays most
  is green (the auction house counts after its cut). After a dungeon: disenchant the green Disenchants, vendor the
  green Vendors, auction the rest. A slow seller says "slow" by its price. The game's own Sell Price line is folded
  into Wolf's, so the vendor price shows once, next to the auction price. Soulbound gear gets Vendor and Disenchant.
  (A player's request.)
- **Craft, rebuilt (your picks, C1-C3).** Pick a profession on top - yours show your skill - then **Make** or **Grow**.
  **Make**: every recipe of it by the gold it makes a day, profit a craft and how many sell a day; recipes you don't
  know yet are dimmed with Learn; Pays, Can make now and New in Forever filter it; pick one for what it takes for a
  day's batch, what you're short of and at what price, Add to Mass craft and Make 1 now. **Grow**: your route to 300 -
  the steps done, the one you're on, the rest with what they still cost, mats left and the shopping list, cheapest or
  fastest - and the recipes to unlock, by where they come from: Merchant's Favor and Waylaid Crates, vendors, drops,
  quests, trainers. The crate route (every crate's cheapest fill) opens from there.
- **Mass craft is a cart.** Its button sits in Craft's corner with a count; it opens over whatever you're on: every
  profession's batches (your other characters' too), what's short, the mats to buy and the profit, one shopping list
  for all of it, and the next craft to make.
- **Make gold > Crafts that pay (your pick, G1)**, first: the four best crafts in WoW Forever right now as cards, then
  the rest - every profession's, by gold a day, with which you know and which are new in Forever. A click opens the
  recipe in Craft; Learn it opens where to get it. Make gold is now Crafts that pay, Invest and Farm.
- **Today's fix reaches everyone:** Update 132's Today (your money, Right now, two moves, no old tiles, no chat
  lines) came to the companion the same night; this update brings it to CurseForge.

## Update 132 - The market, live

- **Every Wolf on your server, together.** Wolf joins one hidden channel with every other Wolf on your server and
  side - nothing ever shows in chat. Prices anyone sees at the auction house (their searches, scans, another addon's
  scans) reach everyone within a minute, so everyone's prices are minutes old without anyone scanning more. Settings >
  Exchange can keep it to your guild and group. Every message is checked: one the game holds back waits and goes
  again, never lost.
- **Crashes caught live.** When Wolfs see five or more items of a group (herbs, ore, cloth...) sitting 8%+ under
  their last day, the group turns Falling at once - an hour sooner than the price robot's read - and Wolf stops calling
  buys in it. Today's Right now shows it; nothing is said in chat.
- **Today, simpler and live (your pick, C2).** Your money across the top; **Right now**: the moving group's chart -
  a smooth gold line with a soft glow, what sold under it, its usual as a dashed line, where the fall began, 1D / 1W /
  1M and a read-out on hover - with every moving group beside it (a tap charts it), how many Wolfs are on your server
  and how fresh the prices are, and the news that moves prices under them; then your moves. Coming up and Your
  auctions left Today.
- **News every 10 minutes.** Wolf reads Wowhead's WoW: Forever news every 10 minutes for what moves prices -
  hotfixes, nerfs, recipes, drops, vendors, consumables - and ties each story to the groups it touches; Wolfs pass new
  stories to each other.
- **Make gold:** no more Keep, Pass or Not yet - rows say what the market is doing: Falling, Watch, Settled, Steady or
  Buy. **Markets to watch** grew: the day's biggest moves, what's selling far faster than usual at a steady price, and
  books thinning under a steady price. **Levelers** lists everything the leveling routes burn again. **Crafts that
  pay** moved to the Craft tab: ready cooldowns first, marked READY.
- **Raid & PvP:** a click on a flask or any consumable opens its card (the web) again.
- **Your money, honest:** what vendors sell counts at what a vendor pays, unless your own sales prove more; your
  listings count by how likely they are to sell.
- **Clicks:** Alt-click an item (bags, chat links, the auction house): its price card in your chat box, for you to
  send. Shift-click an item link in chat: its card in Wolf. Settings > General turns them off.
- **Snipe:** one press of yours a minute also reads the whole group that's moving, for the live crash line.
- **Steadier:** a page that breaks says so in a small card at its foot and the rest of Wolf works. The companion puts
  Wolf's Den in beside Wolf.
- Charts drawn the way Midas draws them (Rebo's Midas, MIT: its smooth line, credited in media/).
- **Fixed the same night:** Today is C2 as drawn - the money line, Right now (chart, groups, one news card), your two
  moves - with no old tiles; no chat lines from Update 132 (the crash line and the parts check are gone); the live
  crash check reads materials and consumables only, and not night-time lows; a falling holding says what it's worth,
  not a "+".

## Update 131 - Calls you can trust

- **A new engine behind every call.** The old brain, the Outlook and their guesses are gone. Every call now comes from a
  short list of rules tested on four weeks of every US WoW Forever auction house's real prices:
  - **Buy** a clean dip: an item trading 15% or more under its usual price while it's still selling normally. Dips like
    that bounced 10%+ within three days 71% of the time.
  - **Buy** a lone cheap listing: one listing far under its usual low while the item trades normally (a snipe).
  - **Trap**: a dip with two or more warning signs - most listings aren't selling, buyers have gone quiet, it's being
    dumped, a far bigger drop than its usual swings, an item that rarely moves this much, or its whole group is down.
    Wolf says which, in plain words.
  - **No buys while a group crashes.** When a whole group (herbs, cloth...) falls, or listings pile up while prices
    hold, Wolf stops calling buys in it until it settles, then calls again at the new price.
  - No price targets and no sell-by dates. Old chart signals like RSI are gone: they didn't predict anything here.
- **Your next moves:** what you hold that's falling for a reason comes first, then the buys the rules back, sized to
  what sells and to your gold, then the crafts your materials cover. A cooldown craft (Mooncloth, Arcanite, salt) only
  shows when it's ready, on the character who has it.
- **Make gold:** three lanes - **Crafts that pay** (ready cooldowns, and what your characters make for more than its
  materials), **Markets to watch** (groups on the move, your watchlist, the buys the rules back right now) and
  **Levelers**. Hold is gone.
- **Holdings:** one tag per item instead of three that could disagree.
- **Farm:** farms paying under 5g an hour (less for low levels) are hidden until you ask for them, and each spot shows
  its best drop's odds and how many an hour.
- **News:** an opened story stays inside its tile, with "< All news" at the top to go back.
- **Enchanting (and every profession):** what the recipe you picked costs in materials, by the Create button, and a
  **Search mats** button while the auction house is open. An enchant's tooltip shows its materials' cost too.
- **Lighter:** about a quarter less memory, and no more stutters at login. Old saved data nothing used (3 MB on a big
  install) is cleared.
- **Fixed:** bars were treated as ore; text like "But down -22%".

## Update 130 - A cleaner Today

- **Your money:** your total, with its change since yesterday under it. On the right, gold, items and what's listed as
  three numbers over one bar split the same way. On an alt, what it made today sits in the small line under the change.
- **Your next moves:** one panel. The best move right now leads - bigger, its gold big, marked BEST NOW - and the
  others are a line each: the tag, the item, what to do, the gold with how long it takes and how sure Wolf is, and a
  button that does it. Nothing gets cut off mid-sentence any more.
- **News that moves prices:** the story that moved prices most leads, with its moves shown big. The rest are a line
  each, their moves as small pills. Click a story and it opens right there: what it said, each item it moved (its price
  then and now, how much you hold, Wolf's call) and its source to copy. Close folds it back.

## Update 129 - A smarter sniper

- **An area.** On the Snipe tab, pick "An area" and one of Cloth, Herbs, Metal and stone, Leather, Enchanting,
  Elemental, Meat and fish, Potions/elixirs/food, or All trade goods. Wolf watches up to 300 of that area's busiest
  items at once - one search asks the cheapest price of 100 of them. When one is listed well under its normal price,
  Wolf searches its listings straight away; whatever is at or under Wolf's price is a hit, and Buy takes it. Wolf's
  price is a deep cut under the item's normal price, and only for items with a few days of prices it trusts (one seller
  can't fake a normal price to trigger it).
- **Stays inside the server's search limit.** The game takes 100 searches a minute. Wolf now counts every search - yours,
  other add-ons', its own - stays under 90, and keeps the last 15 for the sniper. Searches go fast while there's room,
  then spread out evenly, so none get dropped. Wolf's own price checks wait while you snipe.
- **Waits for your Buy.** After a new hit, the sniper pauses a moment so the server is free when you press Buy.
- **Press or scroll to search.** With nothing to buy, pressing Buy (or your Next key, or turning the mouse wheel over Buy)
  sends the next search right away. If the server stops answering Wolf's own timed searches, the tab says so and your
  presses keep it going.
- **Fixed:** item names on the Wolf tab's rows had no room to show.

## Update 128 - Calls that follow the market, and a Snipe tab

- **Calls follow the live market.** Your own searches, live checks and scans now update Wolf's calls for those items
  right away, not once a day. Each call says how old its price is once that's over an hour. A call doesn't flip back
  and forth on small moves, and a list re-sorts at most once a minute, so rows don't jump around while you read.
  - Wolf still never scans by itself. When the hourly prices are the newest you have and over an hour old, the Scan
    bar says a /reload brings newer ones.
  - Live checks look at the items Today is telling you to buy or sell first, and wait 30 seconds after a search of
    yours.
- **Snipe tab** (the Wolf tab at the auction house): type an item (typos are fine, or shift-click it), set the most
  you'll pay, press Snipe. Wolf searches that one item several times a second, shows its listings cheapest first, and
  marks anything at your price. Each press of Buy (or your Next key) buys one listing; the game asks for a press per
  purchase. Stop, or leaving the auction house, ends it.
- **Today**:
  - "My calls last week" and "Sell from your bags" are gone. Your auctions take the bags' spot.
  - Your money shows what you have: gold, items and what's listed, plus what happened while you were away.
  - News grows to fill its space, up to seven stories.
- **Market**: item names have more room. Clicking an item's icon opens its card; clicking anywhere else on the row
  shows its graph.
- **Invest**:
  - Levelers says each price once: how far under or over normal it is, not a second "buy under" price.
  - Hold now lists only what's worth keeping, and says why first: it's selling out, its outlook, or how many levelers
    use it. Then its vendor floor and how many sell a week.
  - Hold for later is gone.
- **Farm**:
  - Hot cards use today's prices, need a second look 30 minutes later to show, and drop off after a day.
  - Gold an hour is honest: kills an hour at a normal pace, spawns shared with other mobs, and other players tagging.
    "1 in 32 kills" says what a drop really takes.
  - Herb routes don't list ores, mining routes don't list herbs, and gear isn't counted as a gathering drop.
- **Crates**: one row per crate - what fills it, what that costs, and what a Favor costs. Cheapest first.
- **Tags** are bigger and easier to read.
- **Item tooltip**: shows "Vendor" and "Auction" lines. When the game or another add-on already shows a vendor price,
  Wolf doesn't add a second one, and its auction price is labelled Wolf.
- **The "How X works" boxes** are gone from every section.
- **Fixed**: the Scan bar no longer jumps between "sent to 5" and "sent to 6" Wolf users; it says "sending..." until
  it's done.
- A /reload is enough for this one.

## Update 127 - Back to Update 123

- Updates 124, 125 and 126 are undone. Wolf is as it was in Update 123: its tabs, Today, Make gold, Invest and Raid &
  PvP as they were then, with Update 123's Scan bar on the auction house window (every scan shared with every Wolf
  user).
- Kept, as fixes only:
  - Your first flip says "post them" or "it's up" once you've bought or posted (it always said "buy").
  - Lines that came out blank are filled in: a held item's exit call, the skill a disenchant needs, your class, and a
    sell line's colour.
- Where items come from (drops, vendors, quests) keeps its newer data.
- A /reload is enough for this one.

## Update 126 - Five tabs, and Invest as your money manager

- **Five tabs**: Today · Market · Invest · Make · Holdings. Each one opens into its own sections.
  - Invest: Picks · Raid · Yours · Events.
  - Make: Farm · Craft · Level · Batch · Services.
- **Today**:
  - One big card, your best move right now.
  - Under it, four doors (Market, Invest, Make, Holdings), each with a live number: this week's biggest riser, how
    many things are worth investing in, your best gold an hour, and how many things you hold need watching.
  - A line for what happened while you were away.
  - Your money is one small line at the top. It now counts your items too (it always said 0 in items).
- **Invest is a money manager, not a forecaster**: only facts you can check, meaning today's price, the item's own
  normal price over 30 days, how many sell a day, and what a vendor pays.
  - A health line tells you whether your gold is mostly in your bags, slow to sell, or healthy, with a bar.
  - "Worth investing in" lists items under their normal price that sell, safest first. Each comes with a size: a
    share of your gold above 100g, no more than four days of sales and half of what's listed.
  - Filters: Low risk, Leveling, Crafting. Raid has its own section.
  - Yours judges what you hold: too much of it, down a lot this month, high (a good time to sell), under its normal
    price (keep it), or not sold in a week (a vendor pays this much).
- **Make**: Farm and Craft are together. Each farm route shows its best use, sold raw or made into something your
  recipes pay more for ("Smelt it into X, raw: Y an hour"), and Best use covers all four things a route brings.
  Level it up's materials read plainly: "84 X to make: they take 336 Y to buy, 42 Z at a vendor".
- **Raid & PvP is gone**. What raiders buy is Invest's Raid section. The old code is kept safe in the project.
- **Fixes**:
  - A first flip that you've bought or posted says so (it always said "buy").
  - A held item's own exit call shows in full, and a disenchant shows the skill it needs.
  - Wolf knows your class.
  - A sell call's price line has its colour.
- A /reload is enough for this one.

## Update 125 - Fixes to Make gold and Today

- **Gathering**: nothing is written over the route's drawing any more; the top line is two short ones (gold an hour,
  then nodes, the loop and where it starts) instead of one cut off. "What I'd do with it after" gives each item two
  lines (the call, then why), written for someone selling: HOLD only when the price really is low ("6g now, usually
  9g: sell when it's back"), else SELL with how many sell a day, or SMELT / CRAFT when your recipe pays more. No more
  "Buy under". A route you can't pick yet shows what it brings once you can (it said "no prices"). No Both: the
  Herbs / Ore switch shows only if you have both professions, or neither. Show on my map draws the route in gold, the
  same thickness at any zoom, and again once the map has opened.
- **Mass craft, This week**: never more than the materials you hold and half of what's listed can make, 100 crafts
  at most, and a fifth of your gold above the floor in materials to buy (it asked for thousands of Thorium Bars).
  The plan is gone; My recipes is back (it went missing in 124).
- **Events**: the button puts the event's item on the Wolf tab's Buy list, and says so ("On your Buy list").
- **Invest**: the fund bar, the link to the Book and the old lanes are gone; ideas say why in plain words ("Buy"),
  never "Buy under". More to come here.
- **Today**: My calls last week and Coming up are gone (Events has what's coming). The news tile is This week's
  market: what went up and what went down this week, each a click from its card, with the week's newest story on one
  line over them (a click opens it whole).
- **Cleaner words everywhere**: Wolf's calls never say "Buy under" a price any more (it said it in about twenty
  places): a buy is at today's price, and a wait says what the item usually costs. What Invest likes, Gathering tells
  you to keep, so no item is a buy on one page and a sell on another. Moves over +200% in a week (one odd listing)
  aren't shown as the market's. How fresh your prices are is said once, at the top. Empty pages don't show buttons or
  column names over nothing.
- A /reload is enough for this one.

## Update 124 - Make gold, rebuilt: from lists to loops

**Restart the game for this one** (not just /reload): it adds new files.

- **Invest is a fund now.** "What I'd add this week": each idea is a position with a reason (raid week, leveling
  wave, enchant demand, rising demand, under its cost, a recipe bet, near the vendor floor, an event), how many to
  buy at today's price, the way out, the worst case (what a vendor pays), and how often calls like it were right.
  Take it puts it on the Wolf tab's Buy list; Not for me hides it. Sizes follow your mandate from The Book (Steady,
  Balanced, Aggressive), never more than about four days of sales or half of what's listed, and nothing new while
  your loss guard is on. "Your positions": each with one status (needs a look, ready to sell, on plan) and one line;
  a click opens its story: paid, worth, its price since, what Wolf is watching, Sell some now. Along the bottom, the
  record by reason. The old Levelers, Futures and Hold lanes are a click away.
- **Gathering**: 75 herb and mining routes, every zone, drawn from the game's own node spawns, each a loop with what
  an hour brings at today's prices for your skill, and what to do with it after (sell, hold, smelt or craft). Start
  run counts what you pick; a quiet line under the minimap follows the run (right-click it: a line, the old panel or
  off; minimap and world map dots on or off; how faint), and the session tracker is part of it. When it ends, a run
  card: what you got, what each is worth, what to do with each. Mob farms and dungeons are a link at the top.
- **Services** (it was Enchanting): what trade asks for this week, counted while you're online - any enchant,
  transmutes, portals, opening lockboxes, "LF tailor" and other crafters - with who on your side can do each, the
  mats and the tip. Your customers and tips (a trade with their item in the "will not be traded" slot). For an
  enchanter, the disenchant loop: greens listed under what they break into, to the Buy list in one click. Learn
  next: the most-asked enchant nobody on your side knows.
- **Events** (it was Crates): the next month on one line - the Faire, holiday weeks, Winter Veil, the raids, the
  crates - and a card for each with what it moves and what to do now; Add to Invest takes an event's item as a
  position. The raid card lists your positions timed for it; the crates card shows today's cheapest fill.
- **Mass craft opens on This week**: an order book of your recipes that pay, each made only as far as it sells
  (under half a day's sales), with where every material comes from (yours from Invest, a gathering run, one you
  make, the auction house), the cooldowns of all your characters, and Make it all: the book into Mass craft and
  what's to buy onto the Buy list.
- Memory on a full price file: about 50 MB held after login, peak about 81 MB.

## Update 123 - One Scan button, shared with everyone

- **Scan, on the auction house window itself**: a slim bar on top of the game's window, whichever tab is open, with
  how fresh your prices are and a Scan button. No tab to open first. Pressed, it fills in gold as the house is read:
  the items so far, the time, and how far along. Done, it says how many items in how long. Press it again while it
  runs to stop. Wolf still never scans unless you press it (Settings > Scanning to change that).
- **Your scan goes to every Wolf user**: when it's done, Wolf tells your guild, your group and the Wolf users it has
  met on your server and side, and anyone whose prices are older takes yours right away. Each one who takes it
  passes the word on. The 3-hour wait CurseForge players had on others' scans is gone.
- **The shelf and the sniper are gone**, with Wolf Flip, its Snipe button and its settings. The Wolf tab at the
  auction house is Buy, Sell and Your auctions again, with one Next.
- **No more mailbox buttons**: "Take your auction house mail" and "Take all mail" are gone; the game's Open All does
  it. The warning when a character's mail is about to run out, and Today's mailbox gold, stay.

## Update 122 - Prices every hour, for everyone

- **Wolf's Den brings new prices every hour** (it was every 6 hours): every US WoW Forever auction house, this
  hour's prices. Keep it updated in the CurseForge app.
- **New Wolf versions reach CurseForge right away**, with no hour's wait.
- **Lighter again: about 3 MB less held after login** (about 53 MB to 50 MB on a full price file; peak about 84 MB to
  82 MB). The Craft tab, Wolf's calls and the raid lists each kept their own copy of every recipe; now they share one.

## Update 121 - Your tip, your words

- **Enchanting customers: your own tip and message** (Settings > General). The tip: worked out (about a tenth of the
  mats, as before), your own amount, or none. The offer the Whisper link writes: your own words, with {enchant},
  {tip} and {price} filled in; a second one for someone after any enchanter. Empty: Wolf's words.
- Whispers say their money properly now ("3g 50s"): the coin icons were stripped and left "a 3 tip".

## Update 120 - Lighter: what Wolf keeps, rebuilt

- **What Wolf holds after login: about 64 MB down to about 52 MB**, on a full-size price file. Its peak (what memory
  lists show) went from about 107 MB to about 83 MB - about 148 MB two updates ago.
- Today's price of every item (7,000+) is kept as a small list instead of a table of named fields; each item's stats
  leave out the flags that are off; a market row keeps 7 fields, with each item's class and quality kept beside it.
- The brain keeps each item's three weeks of lows as one short list; the item search keeps its names as three
  lists side by side; the price feed keeps fewer leftover lookups.
- Throwaway memory in the first two minutes: about 127 MB (276 MB two updates ago).

## Update 119 - Smoother: less lag, less memory

- **Half the throwaway memory at login**: Wolf's first two minutes made about 276 MB of garbage for the game to
  sweep up; now about 132 MB. That sweeping is what made the game stutter.
- **Lower peak**: on a full-size price file, Wolf's peak memory (what memory lists show) went from about 148 MB to
  about 105 MB in testing.
- **No long frames**: the longest single frame Wolf takes went from about 52 ms to about 30 ms. The deal finder reads
  each item's last two weeks without building a table per day; the brain reads the items a call needs before the
  calls, a few each frame; the biggest movers and the names still missing are worked out a few each frame.
- Price lows, hourly lows and sales are read straight from the price text, with nothing copied.

## Update 118 - Invest is back

- **Make gold > Invest** again, with its three lanes: **Levelers** (what the leveling routes burn, each with Wolf's
  call, buys first), **Futures** (what a recipe nobody has found yet will need, and what's coming) and **Hold** (what
  the brain expects to rise past the cut and what you own that's still climbing, then items near their vendor floor).
- Items only: no crafts, no market essay on top, no "Loading..." lines.
- No "buy under" prices: a row says its call at today's price.
- Best right now's list stays on Today.

## Update 117 - One brain

- **Every suggestion scored by the whole brain**: Today's cards and Make gold's Best right now are one list now,
  each move scored from every pathway together - the item's outlook (the market's week, the item's own week, its
  vendor floor, the calendar, the web of what moves it, the news, the phase playbook), the item's own call, Wolf's
  record on your server (its calls graded against real prices), and the raid weeks. Nothing switches a kind of move
  off; a weak case just needs more behind it. Hover a move for its two strongest reasons and how sure Wolf is.
- **Replayed on the last 10 days of real prices**: the brain's top buys rose 19.7% on average within three days after
  the cut (72% made money), against 16.3% (64%) for the old ranking and 1.8% (37%) for the market as a whole.
- **Keep it**: what you hold that's still climbing gets a KEEP card - how far it's come since you got it and why the
  brain says it isn't done - so a riser isn't sold early. One call per item you own: keep or sell, whichever the
  brain scores higher.
- **The Eye's moves are in it**: your holdings, your watchlist, your crafts and gathering, the deals, the raids ahead.
- **Cooldowns start when you craft**: make a Mooncloth and Wolf knows that character's next one is 4 days off, no
  profession window needed. Coming up shows the day each character's cooldown comes back.
- **Alive**: every page, and an open item card, redraws when new prices land, after a scan, and when your bags,
  auctions, cooldowns or the news change (spaced out so it never lags). The brain's memory clears on new prices.
- Wolf's paper lab is out of the addon: it's for testing changes before they ship, never for scoring your moves.

## Update 116 - Coming up and the news, redone; Hold fixed

- **Coming up**: four days (three when narrow), each with its own event - the raids opening, a reset, a holiday's
  first day - and what runs all week said once under them ("Darkmoon Faire until Sun"), not on every day. The next
  big thing in plain words: "Raids open today, 3 pm". The calendar link sits in the title line; nothing overlaps.
- **News that moves prices**: each story is two lines - its headline with where it's from and when, then the items
  it moved most since, full names and their moves. Hover a story for all of it; click it for its source's link.
- **Hold shows the holds**: it was showing Best right now's list (the section button reset itself).
- **Best right now**: two of this character's crafts at most; the rest, and other characters', one line to the Craft
  tab. Crafting won most often in Wolf's lab, so it was crowding out everything else.
- **This week**: one short line (the phase, the market's week, what's paying); the whole read on hover.

## Update 115 - Make gold, made to make gold

- **Best right now**: Make gold opens on one list of every way to make gold Wolf sees this minute, ranked by what it
  should bring: cooldowns ready on any character, crafts (this character's first, others named), selling raid stock
  in its week, what's in your bags, flips, and holds. Each says what to do now, the gold, how sure, and how long.
  Nothing to wait for: no "buy under" prices that never come.
- **This week's market**, in plain English on top: where the market is, which way prices are going, and what's paying
  best lately (Wolf's lab grades every kind of call each day; the record decides how sure each one is).
- **Hold**: what's worth buying to hold - only when an item's outlook beats the market's own drift by enough to pay
  the auction house's cut, each with how many, the price now and a sell-by day. Enchanting materials are in it.
- **Raid & PvP**: an "Everyone" view, the whole list unfiltered; every row has a tag (FAIR PRICE when it's at its
  usual price).
- Off Make gold's bar: Enchanting (its materials are in Hold) and Dungeons.
- Waylaid Crates checked against Blizzard's own item data: all 30 crates and every bundle match.

## Update 114 - Today, for the character you're on

- **Your moves, this character's**: crafts only from recipes this character knows. A better craft on an alt is one
  line under the cards ("On Agrand: make 3 Thorium Tubes"), not a card you can't act on.
- **Cooldowns first**: every cooldown ready on any of your characters (Mooncloth, transmutes, the Salt Shaker) leads
  Today, with the character, how long it's been ready and what it's worth today.
- **The top row**: your money, then Coming up. What sold while you were away, or your auctions, show only when
  there's something to show.
- **News as headlines**: three short headlines, each with the item it moved most since; the whole story on hover.
- **Sell from your bags**: how many items are worth selling and what they'd fetch at the auction house.
- Gone from Today: the "recipe found" card and Raid night (it's on the Raid & PvP tab).

## Update 113 - News that moves prices

- **Blizzard's crafting cost cuts (9 December hotfix), in Wolf now**: about 190 recipes need far fewer materials
  (Golden Pearls down to 1, Mageweave 28 to 8, dyes halved). Blizzard's recipe data hasn't caught up, so Wolf patches
  the 84 recipes Wowhead's list pins down, and the recipes you saved before the hotfix too; the patch steps aside on
  its own once Blizzard's data has the new amounts. Opening a profession window reads the rest.
- **The brain reads recipe changes**: a material a recipe now needs (Thorium Widgets and Dense Blasting Powder in
  Stealthman 52) leans up in Wolf's outlook; ones crafters need less of lean down, by how much the crafts sell.
- **News on Today**: a "News that moves prices" tile between your bags and your raid night: the week's hotfixes,
  datamines and discoveries (Wowhead, Blizzard, MaxDPS), what each touches and how those items have moved since.
  Click for the next story; shift-click for the source.
- Wolf checks the news twice a day now, and Blizzard's recipe data twice a day too.

## Update 112 - Raid night

- **Today, as tiles**: your money across the top with what happened while you were away and your auctions beside
  it; tonight's moves as cards (what it takes, why, how sure); the days coming up; what's in your bags; your raid
  night. Every tile opens the page with the rest.
- **Invest, as cases**: instead of "buy at 33", the raid consumables worth making to sell - the ones that sell 15%+
  over their materials after the auction house's cut, sized to what the market takes and a tenth of your gold.
  Each case says why, how to get in, how to get out, and what happens if it's wrong. Which part of the raid market
  to sell into depends on the week (holding through the opening, selling into the first week, the rest after).
  Wolf's paper lab grades these calls every day on real prices; its record sits beside them.
- **Raids, your role first**: tell Wolf what you raid as (Tank, Melee, Rogue, Hunter, Caster, Healer) and your kit
  comes first - what the night costs, what you have, what you're missing - then everyone else's list.
- **Kits from Wowhead's Forever pages**: each role's kit follows Wowhead's spec guides and its stacking rules - one
  flask, one food, one elixir per stat and one 2% crit, one oil or stone per weapon, one potion cooldown - with
  durations from its tooltips (food lasts 15 minutes now). Only what the auction house sells (Juju and R.O.I.D.S.
  don't reach it, so their stand-ins are listed). The Natural flasks join the Hyjal kits once they're on the auction
  house (their recipes drop in the raids). Items only some of a role use say so.
- **The game's calendar**: Wolf reads the in-game calendar - raid resets, PvP weekends and Call to Arms, holidays -
  and plans around them (Winter Veil's cookies want Small Eggs). The raids open 9 December at 3 pm Pacific.
- **Holdings**: "How you got it" (bought, farmed, made, had it), what each cost, and since when - things you made
  now count at their materials' cost.
- **Pages keep up**: the page you're on redraws itself when new prices come in (at most every 15 seconds), with
  how fresh they are.

## Update 111 - Hotfix: secret chat

- **No more error from chat**: Forever's client hides some chat details from addons (a sender's name, a message)
  while they're "secret". The enchanting customer finder tried to compare one and erred; Wolf now skips what it
  can't read, everywhere it listens to chat (and on item tooltips).
- Where items come from: the last 14 items without a source say what's known (starting gear, an unused item) or
  that nobody knows yet - Wolf's loot log names them when someone loots one.

## Update 110 - The cleanup

- **One Wolf, inside too**: the old Wolf Beta code is gone - its switches, the list limiter, the closed beta's
  sign-ups (`/wolf signups`), the tip and invite - along with code nothing used any more (the old Snipe lists, the
  other auction house's readers, old charts and helpers): about 1,100 lines lighter.
- **The gold floor holds everywhere**: recipe bets and the Desk's plans and dip buys keep it too.
- **Auctionator's data read safely**: a damaged count in Auctionator's saved prices can't break Wolf's prices.
- **The largest text and the smallest window**: lines that ran past their boxes end in "...", the item card and
  the Wolf Pack page grow with the text size, the Craft page's Price chart button sits inside its chart.

## Update 109 - The Trust update (and the Automation update)

- **One Wolf.** Wolf on CurseForge has everything now - no Beta, nothing held back. Its prices and recipes come from
  Wolf's Den, refreshed every 6 hours. The tip tab is gone: a small **Support** page says who made Wolf and points to
  its CurseForge page (bottom bar, Settings > About, `/wolf support`).
- **Today, simpler**: your money (it counts up when it grows), what happened while you were away, and **what I'd do
  tonight** - none to a few moves, never filler. Every move's hover answers four questions: what, why, how sure, and
  the worst case.
- **How my calls did**: Wolf keeps score of its own calls, misses included (the record button on Today).
- **Plain words everywhere** ("Your money", "Careful / Balanced / Bold", "Saved to sell later"); Settings > Trader
  words keeps the old ones.
- **Guide and list in one**: each list is a short line once, then compact rows that open in place.
- **A gold floor** (Settings > Basics): no buy Wolf suggests takes you under it - Today, flips, the Buy list, the
  auction house's budget, the vendor.
- **Does it sell at that price?** Every sell price comes with its proof: "31 of 40 sold at 4g 80s or more this
  week" - and says so when few sold that high.
- **Search that forgives typos**, and finds recipes and enchants: what it does, where to learn it, the materials,
  the cheapest way to get them, and what it sells for.
- **Quest rewards**: the one worth the most gold gets a gold mark.
- **Enchanting customers**: someone in trade asks for an enchant you know - one line with what to charge, and a
  Whisper link with the offer written for you. Enchant cards say what to charge.
- **Wolf's keys** (Esc > Key Bindings > Wolf): open Wolf, search, the card of the item under your mouse, Next at the
  auction house, make the next leveling step. Escape closes a card first, then Wolf. Wolf opens on Today after a
  break of half an hour.
- **Errands**: at a vendor, the vendor goods your next rank takes in one click, and your junk sold; at the bank, the
  materials your next rank takes, to your bags.
- **Mail**: take all mail, a warning when a character's mail is about to run out, each character's mailbox gold
  (`/wolf mail`).
- **Share prices**, one switch: your scans and other Wolf users' - guild, group and Wolf users you've met on your
  server. Only what someone saw at the auction house travels.
- **For other addons**: Wolf's prices through WolfAPI, and - when Auctionator isn't installed - through
  Auctionator's price lookup, so addons that ask Auctionator for a price get Wolf's.

## Update 108 - Wolf, all its own

- **Every part of Wolf is its own now.** What came from ForeverTrading, the addon Wolf grew out of, has been
  rewritten from scratch - the scanner's books, the market, crafting costs, the deals journal, your holdings,
  Production, the Auctionator link and the rest. It all works as before: each part was checked against what the
  old one did, line by line.
- **Wolf Data**: where items come from, what dungeons drop and the farm spots now come as their own small addon,
  Wolf Data, in the same download (it's built from open game databases, under their own licence). **Restart the
  game once after this update** so it loads; until then those details stay quiet. The prices companion puts it in
  for you (companion 1.4.0).
- **Most traded** shows the new prices as soon as they come in (it could show the old ones for up to 10 minutes).
- Wolf's licence is now all rights reserved (Wolf Data stays free software). The repository is
  github.com/PetcoWoW/Wolf.

## Update 107 - The tip, fixed (Wolf Beta's page)

- **Wolf Beta's Full version tab always names who to mail**: Petco Forever (Alliance, PvP realm), with the 50g tip
  and the Fill in the mail button. Since Forever's Nov 20 patch the game gives addons no realm name, so the tab's
  realm check sent every player to the comments instead. The check is gone.
- The repository's old Sponsor button (ForeverTrading's) is removed.

## Update 106 - The full Wolf by a tip (Wolf Beta's page)

- **Wolf Beta's Full version tab**: no more daily random invite. The full Wolf comes from a tip: mail Petco
  Forever 50g with your Discord name in the subject, and Jay sets you up on Discord. At a mailbox, the tab's button
  fills the letter in (to, subject, the 50g); you press Send. Anyone picked
  before keeps their link. The full Wolf itself doesn't change.

## Update 105 - Where it's made, and a click opens it

- **What a craft needs, under its Make button** (Jay's idea): "at: Anvil", "at: a forge", "at: Loom". Read from your
  profession windows - every recipe in one, learned or not, kept for all your characters - and, before you've
  opened one, what's sure without it: cooking at a fire, smelting at a forge, and the guide's own notes.
- **A step's card opens its profession at the recipe** (left click; right click: the item's menu as before), in
  Level it up and Mass craft - Make or not.

## Update 104 - The route's recipes, learned for you (full Wolf)

- **At the trainer:** open your profession trainer and Wolf learns the recipes your Level it up route needs next
  (the character you're on, every profession under 300), one after another, each said in chat with its cost.
  Only the route's: nothing else the trainer teaches, nothing it can't teach you yet.
- **At a recipe vendor:** a recipe your route needs is bought (one). Learning from the item takes one click - the
  game's rule - so the route's step shows Learn it in Make's place until it's learned.
- Settings > General > Learn the route's recipes for you (on). Not in Wolf Beta.

## Update 103 - Make: your materials count

- **Make no longer says "no materials" with them in your bags.** Forever's profession window can say it makes 0 of
  a recipe with everything it takes in your bags, and Make believed it. Now Wolf counts your bags against the
  recipe too and goes by the higher; where neither knows, it asks the game to craft and the game says what's
  missing, if anything.

## Update 102 - Make works in Forever's profession window

- **Make crafts in Forever's window.** Forever's profession window is the modern one; Update 101's Make knew only the
  classic window's calls, so with the window open it found nothing (and tried to open it again). Now it finds the
  recipe there by its id and makes them with the modern call. Closed, it opens the window at the recipe - and when
  the window's ready at once, makes them in the same click.
- **A click makes once.** The button hears the press and the release: what Wolf does happens on the first only.

## Update 101 - Make it: one click crafts

- **Make on every step** (Jay's idea): Craft > Level it up's steps and Mass craft's cards have a Make button with
  the step's count, for a profession the character you're on has. Its profession's window closed: the first click
  opens it at the recipe, the next makes them. Open: one click makes them - as many as your bags have the materials
  for ("Making 18: materials for 18 of 25"). One batch a click, like the game's own Create All; never in a fight.
  Enchanting's window makes one a click. Where the game refuses the call, the recipe stays picked: press Create All.

## Update 100 - Leveling mats that add up

- **Your alt's route counts your alt's bags.** Craft > Level it up shows the route for the character you pick, but
  counted the bags of the one you're on: an alt's route, looked at from your main, asked for everything the alt
  already holds. Now the picked character's bags, bank and mail count.
- **What you made for later counts.** Where the guide makes something beside another step to use later
  (Engineering's Heavy Blasting Powder at 135, for the Explosive Sheep at 160; the Gyromatic Micro-Adjustor at 193),
  what you already hold of it is taken off: no Heavy Stone bought again for powder you made.
- **Venomspew Gloves** (Tailoring 285-300) take 80 Bolts of Runecloth, not 102.
- Checked: every route step's materials against the game's recipe (164 steps), and every profession played from 1
  to 300 on the list it gives at the start - re-planned at each step, it never asks again for what you got.

## Update 99 - Happy holidays

- **Festive touches, December 1 to January 6** (Jay's idea): a candy-cane stripe under Wolf's header, a little snow
  drifting in it, and one holiday line in chat a day (with how long until the Feast of Winter Veil opens). The look
  stays the same otherwise, and nothing shows outside Wolf's window. Settings > General > Festive touches in December.

## Update 98 - "Paid" on a farmed stack

- **A farmed stack with one buy says farmed.** Holdings' Paid column showed the price of the one you bought (Jay's
  Death Lotus: 1 sniped at 6g 99s on 11/25, 37 farmed) as if it were the whole stack's. Now it says "farmed*", and
  the item page says "37 farmed, 1 bought" instead of an average over what cost nothing.
- **The buys behind it, on the hover**: "Bought 1 on 11/25 at 6g 99s each", from the auction house's "won" letters
  (any of your characters on that server and side).
- **Right-click > That wasn't a buy**: forget what Wolf says you paid for it (a buy after that counts again).
- Sell's "ready: up X% on what you paid" and its price floor leave a mostly farmed stack alone.

## Update 97 - A smoother login, honest numbers in the Book, watch just the item

- **No more stutter after login.** Wolf made ~440 MB of throwaway memory in its first 25 seconds; since 95.14 kept
  less around, the game cleaned it up over and over (memory 100, 150, 90, 200, 100 MB for several seconds). Now
  ~190 MB: the market list reads only the closing prices it needs (186 MB → 17 MB), the farm list reads each item's
  sources straight from the text (53 → 9 MB), and price history, typical prices and the feed's days are read
  without a table for every day. Frames over 16 ms at login: 17 → 7. Every number is the same: checked against the
  old reading on every item.
- **The Book says "paid" only for what you bought.** Farmed stock said "paid", priced at its worth when looted (and
  stock from before Wolf at its worth the first day Wolf saw it). Now: real auction buys say "paid 30g"; farmed
  stock "farmed: worth 30g when you got it"; stock from before Wolf "worth 30g when Wolf first saw it"; a mix says
  what you paid each for the ones you bought and that the rest was farmed.
- **And priced from the loot you hold.** What you farmed is priced from your most recent loots, like buys are, not
  the average of every one you ever looted (and long since sold). Holdings' hover reads the same way.
- **Watch just the item** (a fan's request). Watching a Mana Potion watches the Mana Potion. When one of your
  characters can craft it, Wolf asks once whether to watch its materials too, and keeps your answer: Settings >
  Alerts > Watching what you craft.

## Update 96 - Your gold, managed: a guided start, goals and the Book

From now on every release, a fix too, is the next whole update (no more 95.15, 95.16...).

- **Sell smart** (everyone): Today's first card adds up what's in your bags that the auction house pays clearly more
  for than a vendor, at the pace it sells: "312g at the auction house. A vendor pays 48g. Post these first: ..." A
  click opens Sell yours with the prices. No risk: it's gold from what you already have.
- **Every move says what it takes**: "SELL SMART · 13 MIN", "FLIP IT · 5 MIN", "FARM IT · AN HOUR"; buys say their
  worst case ("worst case -1s": what it costs less what a vendor pays for it).
- **A gold goal** (everyone): epic riding, riding at 40, a raid night's kit (your role's consumables), or a sum. It
  shows on Today in the calendar's place: how far along you are, how long at your pace (from a daily gold log Wolf now
  keeps), and what selling smart tonight would add. Right-click the calendar, or Settings > Pick a goal.
- **A guided start** (full Wolf; on for new installs, off for anyone who had Wolf before): four steps, each opening
  once the one before has paid off - sell smart, your first flip, invest (Invest and Crates open), run the Book. The
  step you're on shows on Today's moves. Settings > Guided: everything now.
- **Welcome**: the first time Wolf opens, three lines - what it is, pick a goal, your first step.
- **The Book** (full Wolf, You > The Book): everything you hold as a fund sees it - what kind of position it is (near
  the floor, an event, raid stock, Wolf's buy, a craft material), what you paid, the plan to get out, how long you've
  held it, and a flag when one item is a quarter of what you own or more than a week of the server's sales.
  - **Your mandate**: Steady, Balanced or Aggressive - how much of your gold new buys may take (a quarter, half, three
    quarters), each position's plan, and Steady leaves flagged deals out.
  - **The drawdown guard**: Wolf watches what you own against its peak. Under it by your mandate's line (Balanced:
    15%), it says what to trim; further (25%), it holds back new buys until you recover - or you say go on anyway.
  - **The letter**: once a month, your month in a few lines - what you own against the market, what worked and what
    didn't, Wolf's record, what's coming. Share it in guild chat in percentages only.
- **Plain words**: "Sell a few a day for 9 days" for "Sell down over 9 days", and the like.

## Update 95.15 - The season book

- **Wolf knows what each event moves** (full Wolf). Forever's calendar already showed the Darkmoon Faire, Winter Veil
  and the other holidays; now Winter Veil has its shopping list from Forever's own game files: Small Eggs, Gingerbread
  Cookies and Egg Nog for Greatfather Winter (five of each a character), and the cloth and leather of Forever's new
  Winter Clothes and Winter Boots. Click its day on Coming up for its items; an item's call says why ("Winter Veil
  Dec 15: five a character: Greatfather Winter's cookies").
- **A heads-up as its buying begins** (Winter Veil: about ten days before), the usual reminder the day before, and on
  its last day a line when you hold what it called for: sell while it's still wanted.
- **Fish of one half of the year**: Winter Squid is caught only from about Sep 23 to Mar 23 (Summer Bass the other
  half). Its page says when its season turns.
- **Graded before it moves the numbers**: Forever is a month old, so there's no past Winter Veil to learn from. Every
  call the book makes is written down and checked later (the price the day after the event opens against the day its
  buying began; a week after it ends). Until 20 are graded and 60% are right, the calls say "untested" and don't change
  the forecast's numbers. Settings > Signals > "Outlook: floor, craft cost, supply, chart" turns it off.

## Update 95.14 - A lighter login; Holdings counts once

- **Holdings no longer counts mailed items twice.** Three ways it could:
  - A letter from your other character taken with "Open all" (or a mail addon's) before Wolf read the inbox was
    still counted on its way, and in your bags. The inbox is now read the moment it shows.
  - Taking everything and closing the mailbox right away left the mailbox's last reading in place, so items (and
    gold) counted in your bags and still in the mail until that character opened its mailbox again. What you take
    now leaves the mail's count as you take it.
  - The same with the bank: take what you need and close it at once, and it counted in your bags and still in the
    bank. The bank is now read the moment your bags change while it's open.

- **Wolf takes less memory and no longer freezes after login.** Measured on a returning player with a month of
  history and today's prices: what Wolf holds after login went from about 94 MB to 70 MB, its peak from about 187 MB
  to 143 MB, and the throwaway work it makes in the first half minute from 560 MB to 440 MB.
  - The price file is read where it lies instead of copied (5 MB less).
  - The Market's two-week sparklines are worked out only for the rows you look at (8 MB less).
  - Days of price history are let go once read (24 MB less a month in).
  - The daily tidy of your saved history no longer reads every item's days (140 MB less throwaway).
- **No more half-second freeze 20 s after login**: "Today's best move" built the whole farm list in one frame; it's
  worked out in the background now, a few milliseconds a frame, like the rest of Wolf's work. The brain's warm-up and
  the best farm spot for your level are spread out the same way.

## Update 95.13 - The farm anchor, on trial

- **The Outlook starts trying a new idea in the background: where farming puts a price.** A raw material settles
  near what farming it pays against the best farm you could do instead: if an hour on its best mob (or in a zone of
  your own loot log) pays more than your level's best farm, farmers come and its price falls; less, and it climbs.
  It can't be tested on the price robot's record (farming isn't in it), so Wolf writes its calls down quietly and
  grades them 5-9 days later, like the Outlook's own. You'll only see it once it has earned it: 30+ calls one way,
  right 60% of the time or more. Settings > Signals > "Outlook: floor, craft cost, supply, chart" turns it off too.

## Update 95.12 - Every scan counts; Blizzard's prices by Blizzard's rules

- **Another addon's full scan is Wolf's too**: when TSM, Goonberg, Hammerprice, Auctionator or any other addon scans
  the whole auction house, the game hands the same list to every addon - Wolf now reads it as well, as a full scan
  of its own, quietly in the background. It also counts as the account's scan for the next 15 minutes (the game
  allows one), so Wolf never wastes one. No other addon: Wolf's own Scan, as before.
- **Blizzard's prices kept 28 days at most in your saved data too** (their API terms): a day only the price feed saw
  is marked and goes after 28 days; a day you scanned yourself is yours, kept as long as Settings > Data says. The
  feed's prices are no longer kept hour by hour in your saved data either (your own scans are).

## Update 95.11 - Hold, honest flips, your own disenchanting odds

- **Make gold > Invest > Hold** (new, full Wolf): items selling close to what a vendor pays for them. A vendor's
  price is a floor nobody sells under for long, so a slow or wrong call costs time, not gold. On the price robot's
  record, within 1.5x of the vendor price the bad case over 3 days was -15% (against -84% for items at 10x), and 28%
  rose 10% or more within 3 days while 11% fell that much. Oversupplied items (yesterday 5x more expired than sold)
  lose that edge and are left out. Stocks first: selling out, the Outlook leaning up, levelers using it. Each row
  says how much a week of its sales is.
- **Honest flips** (ideas from Goonberg Terminal, rebuilt for Wolf): each flip says how many of what's listed under
  its most to pay Wolf buys ("buy 6 of 200 listed": what one seller moves in about three days), its hover shows the
  whole math step by step, and a deal that needs a closer look gets an orange "!" with why: falling 15%+ this week,
  swings 25%+ a day, under 6 days of prices, under 1 sold a day, or an odd price. Settings > Signals > "Flip: hide
  flagged deals" leaves those out.
- **Disenchanting odds learned from your own disenchants**: Wolf's odds are Classic's (nobody has published
  Forever's). Every disenchant you do is now written down - what went in, what came out - and blended in: after 20
  of one kind of gear the odds are half yours, after 100 mostly yours. A disenchant deal says how many of yours
  back it.
- **Gear priced by its suffix in Flip**: "of the Owl" and "of the Bear" each keep their own lowest price from your
  reads of the auction house. A suffixed piece is only a flip against its own suffix's usual price, and a suffix
  seen on under 3 days isn't one at all (no more cheap "of the Monkey" judged on an "of the Owl" price).
- **Share your trades**: Holdings > Trades has a Share button - one line in guild chat with what your trades made
  over the period you picked, how many sold and your best item. Nothing is sent unless you press it.
- **"Sells N a day" counts real sales**: the price robot now counts a vanished listing as sold only when it was
  among the cheapest (sellers taking theirs off no longer look like sales). Some numbers drop: they were too high.

## Update 95.10 - Blizzard's prices, by Blizzard's rules

- **Blizzard credited**: Settings > About and the price feed's setting say where the prices and recipes come from
  ("Auction data and recipes from Blizzard Entertainment's Game Data API. Not affiliated with or endorsed by
  Blizzard Entertainment."), as Blizzard's API terms ask.
- **30 days at most for Blizzard's data** (their API terms): the price feed keeps and ships the last 28 days of
  prices (it was 90 kept, 30 shipped), and Wolf never sends Blizzard's prices to other players (they have them
  already): sharing sends your own scans and the ones you received, as before.

## Update 95.9 - The Outlook reads what the market can't get past

- **The Outlook (where an item is headed this week) reads four new things**, each tested first on the price
  robot's record and kept only because it beat "the price stays where it is":
  - **What a vendor pays for it.** Listed under that, 91% of items rose within 3 days. Within 1.5x of it, the bad
    case over 3 days was -15% (against -84% for items selling at 10x their vendor price): little room to fall.
  - **What it costs to make.** Far over the cost of its materials, prices came down; under it, they rose.
  - **Yesterday's supply.** 5x or more expired unsold than sold: 65% of those fell over the next 3 days. Under half
    as much expired as sold: they tend to rise.
  - **Its last 12 hours, as a chart.** Up 10% or more in 12 hours: 75% of jumps like it faded within 6 hours (and
    dips mostly don't bounce, so a dip alone says nothing).
- **Coming up's calls are the Outlook's now**, with how sure from the Outlook's own graded record.
- **One switch puts it all back**: Settings > Signals > "Outlook: floor, craft cost, supply, chart". Off, the
  Outlook and Coming up's calls work as they did.

## Update 95.8 - No more "you're doing that too fast"

- **Fix: the game saying "you're doing that too fast" out of nowhere** (on a flight path, standing still): Wolf asks
  the server about items it hasn't loaded, a few a second. An item that never loads - one the server doesn't have -
  was asked again every 30 seconds for the whole session, and the questions never stopped. Now an item the server
  says it doesn't have is never asked again, each item gets three tries at most, and Wolf asks 2 a second (1 at the
  auction house) instead of 4. `/wolf perf` says how many it asked.

## Update 95.7 - A Wolf Beta invite every day

- **Wolf Beta's invite to the full Wolf is drawn every day now** (it was weekly): each Wolf Beta account rolls once a
  day, 1 in 200 - about one player a day across Wolf Beta. Picked, the Closed beta tab says so and the minimap
  button glows, as before.

## Update 95.6 - Copy an item's name, search it at the auction house

- **Copy an item's name** (a CurseForge request): click the name at the top of an item in the Market - it turns
  into a box with the name selected; Ctrl+C copies it, Ctrl+V pastes it anywhere (the game lets no addon write the
  clipboard itself). Esc, Enter or a click away puts it back.
- **Search the AH**: at the auction house, the item's page has a button that puts its name in the auction house's
  search and searches it - no copying at all.
- **Shift-click any item in Wolf at the auction house**: its name goes in the auction house's search, searched (as
  a shift-click on an item in your bags does). Typing in a chat, shift-click still links it there.

## Update 95.5 - A sniper that works, light at the auction house, your listings stay, the tags back

- **The sniper, rebuilt on the wheel that works.** Before building, Wolf read the code of the snipers that work on
  this auction house: Point Blank Sniper (TSM's own sniper works like it now), ForeverFlip, ForeverSniper, MarketWall,
  AnS. They all run one loop, and Wolf runs it now:
  - **Snipe** on the shelf (top right) reads the whole house - every item's cheapest, about 8 seconds on Forever -
    then again after a short pause, until you press **Stop**. Between rounds it reads your watch and shopping lists
    and its hits again, 100 items a request.
  - **The most to pay for each item is worked out beforehand**, the best of: reselling it (the companion's price on
    the buy-under curve, when it sells at least once a day), what a vendor pays, or what disenchanting it gives (when
    one of your characters can). A listing at or under it is a deal **the moment its row is read**.
  - **No wall of rules any more.** Flip took the top 6 finds of a Scan, searched each a few seconds apart (only with
    the old Wolf tab open - since the shelf, never), and needed five rules to pass at once; it found next to nothing.
    Now every find shows, sorted by what it makes; the top 3 get their listings checked, one bought out is dropped,
    and Next buys only at or under the most to pay (the purchase checks the price once more).
  - **It keeps out of your way**: it waits half a minute after a search of yours, gives way to a purchase or a post,
    slows down when the server drops a request, and a light veil over the game's list says it's sniping (a click
    stops it and brings your list back). Stopping, or leaving the auction house, brings your list back too.
  - **Light**: a round saves nothing and rebuilds nothing (its read goes into the price history once an hour), and
    its rows are read a few milliseconds a frame. A test runs it against a house of 9,000 listings.
- **Wolf's lines are back on item tooltips - everywhere**: bags, the auction house, vendors, loot, mail, chat links,
  the profession window. Since Update 89.8 the tooltip asked a helper written below it and failed, silently, for
  every priced item that isn't a craft or disenchanted - herbs, ore, cloth, potions: most of the market showed no
  Wolf lines at all. A test now hovers every priced item, and a new check finds that kind of mistake anywhere in Wolf.
- **Hover says what the unclear buttons do**: Invest's Levelers and Futures, Most traded and Market Makers, Holdings'
  How liquid, Wolf Pack's, Level it up's Steps and Everything, Today's buttons (where they take you), the cheat
  sheet's Wipe, the shelf's Next and Skip - and the shelf's Stop says Stop.
- **Make gold's pages refresh fast again**: the guide drew every card anew at each refresh (and Invest worked out the
  brain's read of every leveling material again), so a page could hitch for half a second. It redraws only what
  changed now: Invest's refresh went from about half a second to 30 ms in the test's market.
- **Holdings is its table again**: no Guide | List switch there, just the list.
- **Vendor and disenchant snipes**: a listing under what a vendor pays says "a vendor pays 1s 22c each"; one worth
  more as enchanting materials says "disenchant it". Neither is posted again.

- **Light at the auction house again**: reading your own auctions (at every visit and after each post) counted as a
  finished scan, and a dozen parts of Wolf rebuilt everything on it - the market list, every brain call, the alerts -
  and the Farm list was worked out again in the background whatever page was open. Your own auctions don't move
  prices, so they don't now, and the Farm list waits for its page. About 1.7 MB a second of work at the auction
  house down to about 0.1 (the test's market); a test keeps it there.
- **Your listings stay**: after Wolf reads the house, the list the game's window showed comes back - your last
  search, or your favorites when you hadn't searched yet.
- **No Wolf tab in the full Wolf**: the shelf is Wolf's place at the auction house (one Snipe, one Next). It sits
  tucked under the auction house's border now, and folds to a small tab on its edge.
- **The shelf shows what the sniper is doing**: a bar under the header and a line - "Sniping: reading the house 40%
  · 3 deals · round 4 took 8.2s", or why it waits. (Wolf Beta's Scan says the same: how far, then what it found.)
- **The tags are back** on Invest, Enchanting and Crates: Update 91's guide cards said the call in plain words and left
  the BUY / SELL / STOCK tag behind. Every card carries its row's tag now, and a test checks every card and row has
  one, so a redrawn page can't drop them again.
- **Level it up, Raid night and recipes count what this character has**: its bags, bank and mailbox. What your other
  characters hold was counted as yours, so a route said "have them" for what wasn't in your bags. It's said apart
  now: "(40 on your other characters)". Holdings still counts everything you own.
- **What you paid, right**: Forever's sale letters say 0 for a stack sold whole, and each was written as one sold, so
  the buys you'd sold stayed on the books and Paid priced what you hold from them. A letter's count now comes from
  its subject's "(20)", the auction Wolf saw, or its gold against the price; the letters already written are put
  right once.

## Update 91 - One look everywhere, the Wolf shelf, calls that earned it

- **One look everywhere.** Enchanting, Invest, Crates, Farm, Dungeons, Mass craft's lists and Holdings read like Level
  it up: a "Best move right now" box, then a card for each thing, in sections by what to do with it (buy now, stock
  up, sell, keep, not yet). The guide is drawn from each page's own list, so the two never disagree. **Guide | List**,
  top right, brings the list back; your pick is kept per page.
- **The Wolf shelf** (full Wolf). A list on the auction house's right edge, in the order the paper-trading lab found
  makes gold: 1 post and repost what you hold, 2 buy the deals, 3 the mailbox, 4 come back later (dips last 8-14
  hours). A click on a row searches it in the game's own window, lights the listings Wolf would buy ("Wolf buys
  these") and where it posts, with a line between the two. Next and Skip are Flip's. The gold handle folds it away.
- **Scan says what it does**: "Scanning..." while it reads, and why when it can't start.
- **Calls that earned it** (the lab, tools/study/lab: 12 houses, Dec 1-3):
  - The brain's small buys were right 49% of 33,679 times (-0.7% after the cut). They're a watch now, with the reason
    and no button.
  - Flip's "Sure" was "sells twenty a day" and did no better than the rest, so every deal is Likely until Wolf's
    record says otherwise.
- **The price robot keeps more for the lab** (the archive only, nothing in the addon): a strict sales count that leaves
  out sellers taking theirs off, and the 500 busiest items' order book every hour.

## Update 90 - Guides in Wolf's skin

- **Level it up reads like the guide** (wow-professions.com's Forever guides, inside Wolf): each rank its own section
  with what's left to get in it; a "before you start" box with the trainer to go to - your side's, with what the other
  trainers don't teach - and the vendor goods that part takes, held against what you have; then a card for every step:
  what it takes (have, missing, make - every material, wrapped, nothing cut), what it costs, the guide's tip and its
  alternative. Notes like "at 230: Qia, Winterspring" sit between the cards. Everything stays the list.
- **Raid & PvP: Raid night.** Your role's kit for the raid you pick as a prep plan - to buy (what's missing and what it
  costs), to craft (when crafting is cheaper: how many, and what they take, held against what you have), and what
  you have already. The shopping list puts what's missing on your Buy list.
- **Mass craft: The plan.** What's in Mass craft as a guide: 1 Buy (what's missing, vendor goods marked), 2 Craft (each
  recipe, how many, what what you hold already makes), 3 Sell (what it sells for after the cut, how many sell a day,
  how long it takes, and when the market takes less than you're making).
- **Today: your next moves as cards.** Each move's why in full (it wraps, never cut), its first step, the gold and its
  button.
- Where to farm and Dungeons already lead with their answer card (since the farm windows' redesign), so they stay.

## Update 89.14 - Level it up says where to go

- **The guide's "go here first" notes, right before the step they're for:** rank training (where, what level, what it
  costs), the trainers only some of whom teach a step's recipe, and the recipe vendors and quests - with your side's
  names only. Black Mageweave Shoulders at 200 now comes with "Learn Artisan Tailoring: only from these - the Expert
  trainers don't teach it: Timothy Worthington (Theramore)" / "Daryl Stack (Tarren Mill)". Annora in Uldaman for
  Artisan Enchanting, Brikk Keencraft for Artisan Blacksmithing, Triage for First Aid, the Clamlette Surprise quest for
  Cooking, and the rest, for all eight professions. A note you've passed isn't shown; one ahead of where you stop isn't
  either. A recipe to learn that a note already covers isn't listed twice.
- **Routes checked against wow-professions.com's current Forever guides:** Alchemy 56-90 and 225-235, Blacksmithing
  126-140 (Silvered Bronze Boots first) and 235-240 (Big Black Mace), and Engineering 75-105 follow the guides' new
  ranges and craft counts.

## Update 89.13 - Level it up sees your bags

- **What you hold counts again:** Level it up asked the game how many of each material you have with a call the
  client has since moved (to C_Item), got nothing back and counted 0 for everything - bolts in your bags included.
  It now asks the way the rest of Wolf does, counts all your characters (bags, bank, mail) when that's more, and
  refreshes when your bags change. The shopping list's count-down as you buy, and the vendor flips' "still in your
  bags" check, had the same problem and the same fix.

## Update 89.12 - Level it up: a row for every material

- **Every material of a step gets its own row under it:** what the step takes, what you have, what's missing (in red)
  or how many more to make, and what it costs. A step's materials used to share one line, and the last ones fell off
  it: Crimson Silk Vest showed the bolts and the dye but not the Fine Thread. What crafts still to make take is listed
  right under what they make. The step's own line now says how it stands: "you have everything for it", or how many
  materials are missing.
- **What you hold counts from the top step down:** bolts you bought show as held on the first step that uses them
  (its tooltip says so).

## Update 89.11 - Level it up counts what you'll really have, and what's missing

- **No more "made on the way" for what never shows up.** Anything a step of the route made counted as made on the way
  in full, before or after it, steps you're already past included, however many it made. Bolt of Runecloth (205-215)
  makes about 30 bolts; the steps after it take over 700, and the other 670 just never appeared. Now the checklist
  walks the route in order: your bags and bank first, then what the steps before really made, and when that runs
  short, "make N more" with the materials for them counted in to get (on the step, in Everything, in the cost and on
  the shopping list). Starting past a step, its bolts aren't counted as made. A full Tailoring route's list now shows
  the 4,300 Runecloth it takes.
- **The shopping list is built from the checklist itself,** so the two can never disagree again.
- **Every material says what you have and what's missing:** on each step "have 12, missing 28" (missing in red),
  "have them" when you hold it all, "make 57" for what the route doesn't make enough of. Everything shows what you
  hold and what's missing for each material, and a step's tooltip lists them all.

## Update 89.10 - Vendor materials stay at the vendor; spare crafts; shift-click links

- **Crafting never sends you to the auction house for what a vendor sells.** Thread, dyes, flux, vials, salt, spices,
  water, copper rods - anything a vendor sells that nobody gathers - were going on Level it up's shopping list, the
  auction house panel's buy rows and an item card's Shopping list whenever a few were listed a little under the
  vendor's price. Then the buy walked up the listings and you paid gold for what a vendor sells for copper. Now
  they're never bought on the auction house: Level it up and Mass craft show them as "vendor", priced at the vendor,
  and no buy list carries them. Before, the leveling routes had 33 vendor materials on their shopping lists; now none.
- **Herbs, ore and leather that some vendor also sells** (a few at a time) still come from the auction house when it's
  cheaper there.
- **Level it up buys a little extra:** the guides' craft counts are averages, so buying exactly that came up short
  about half the time once a recipe turned yellow and green. Each step now carries spare crafts, worked out from how
  often it skills up, so its materials are enough about 9 times in 10 (Bolt of Woolen Cloth: 43 instead of 37). Steps
  that stay orange (a point every craft) get none. The checklist, Everything, the cost and the shopping list all count
  them.
- **Shift-click links any item Wolf shows:** anything in a Wolf window that shows an item's tooltip now links the item in
  the chat you're typing in on a shift-click. Many lists had their own click and never passed it on.
- **Vendor detection got wider:** any vendor of your side the sources name, and anything a merchant has sold you,
  not only Wolf's short list of everyday reagents.

## Update 89.9 - Scanning when you choose, like Auctionator; Up to that works

- **Wolf no longer scans the auction house by itself.** Opening it starts nothing, Wolf Flip doesn't read the house
  every minute, and the item you have open isn't searched over and over. A **Scan** button on Wolf's panel beside the
  auction house reads it when you want: on Flip, one read for deals, then each deal it found searched once to confirm
  it. Wolf Beta's Scan is a quick read of the whole house for fresh prices.
- **Settings, Scanning: "Scan by itself at the auction house"** brings back the old way for whoever wants it (the
  arrival check, the live price of the open item, Flip reading once a minute). It's off unless you turn it on, and it
  replaces the three separate scanning switches.
- **Level it up's "Up to" follows as you type:** it only took the number on Enter, so changing it looked like it did
  nothing. Now the route, its checklist and what to buy change a moment after you stop typing, or when you click away.

## Update 89.8 - A disenchant line on every piece of gear

- **Soulbound gear says what it disenchants for:** a soulbound item showed no Wolf line at all - and dungeon blues are
  bind on pickup, like many greens (quest rewards, what you wear), so blues never had a disenchant and greens only
  sometimes. Now a soulbound piece gets one line: what disenchanting it is worth (or that a vendor pays more). Still no
  auction price on it - it can't go there.
- **Gear past Classic's item levels** (Forever's new pieces) disenchants as the top row does, instead of showing
  nothing; a piece whose materials have no price yet says what it breaks into.
- **Disenchant values follow new prices:** worked out before the hourly prices were read, one stayed "none" all
  session.

## Update 89.7 - Light again at the auction house; Holdings you can trust; Level it up to the skill you want

- **Light again at the auction house:** with Flip open, Wolf was throwing away hundreds of MB every few minutes (the
  game's memory climbing to 250 MB, and the clean-ups lagging the game). Flip's read of the house now reuses its tables,
  works out the candidates once per read (not again on every price that came back), remembers prices between reads,
  runs once a minute (it was every 30 seconds), and goes into the price history once an hour instead of every 15
  minutes (each save rebuilds every list in Wolf). About 20 times less thrown away at the auction house on the same
  test; away from it nothing changed.
- **Paid is first in, first out:** your buys are lots in the order you made them, and a sale takes the oldest first -
  so what you still hold is priced at the buys it came from (100 bought at 1g and sold, then 50 at 3g: you paid 3g for
  the 50, not the 1g 67s average of everything). What's up on the auction house still counts as held.
- **Paid shows what you paid each for what you bought:** a stack topped up by farming no longer drags it down (a * marks
  one with farmed ones in it; its hover has both: what you paid each, and the average over all of it).
- **Trades: a sale against what those units cost you**, not the period's gold in and out - buying 100 and selling 10
  this week is the 10's profit, with 90 still held; a sale of something bought before the period still counts its cost.
  Flip's "today" line counts the same way.
- **Level it up: Up to.** Type the skill you want to stop at (a recipe you want to make, the next trainer rank) and the
  route, the checklist and what to buy all stop there, from wherever you are now. Empty is 300, as before. Every way
  (the guide, cheapest today, trainer recipes only, least gold out) follows it.

## Update 89.6 - Mass craft's materials follow the recipe

- **Mass craft's materials are the recipe you picked:** picking another recipe shows its materials (they were every
  recipe's in Mass craft added up). What all of it costs stays in the line under the list.

## Update 89.5 - Flip that works start to finish; one Today

- **Wolf Flip, stripped to one loop that works:** buy, collect from the mail, post, repost, sold.
  - **A deal is the whole trade:** a few listed far under the next seller, on something that sells at least five a
    day, confirmed by an exact search before it shows - "buy 3 at 2g -> post at 3g 80s, +5g". The post price is the next
    seller's, right there in the listing: no guessing from history. Sure or Likely only: no bets.
  - **Wolf keeps that price** once you buy. On Forever purchases come by mail: the row says IN MAIL, and what it posts
    at.
  - **At the mailbox, one button** - "Take your auction house mail" - collects what you bought, what came back and the
    gold of what sold, a letter at a time (never cash-on-delivery or GM mail, a bag slot kept free; click again to
    stop).
  - **One list, top to bottom:** REPOST (beaten, when it pays), POST (your bags; a flip at the price Wolf kept, never
    under what you paid), IN MAIL, BUY. Next walks it from the top.
  - Gone: Pull out, the two half-empty boxes, the bets, the status chatter. The line on top is today's spent, sold and
    profit.
- **One Today for every character:** the main's, on every character (the bank alt, leveling and main chips are gone).
- **The top tabs:** no gold underline; the tab you're on is the white one.

## Update 89 - Wolf Flip, one Today, and a lighter start

- **Wolf Flip: the auction house tab is a flipping terminal now.** One setting - how much of your gold flipping may
  use (25, 50 or 100%) - and everything else baked in from a study of what successful TradeSkillMaster flippers set:
  buy under a sliding share of the usual price (a deep cut on cheap items, a small one on dear ones), only what one
  seller moves in about three days, no single item over a fifth of your flipping gold, at least 15% over the price
  after the cut, never a bait price or a staircase; post at the lowest listing (on Forever the newest at a price sells
  first), never under what you paid after the cut; repost when beaten only when the fee pays for itself.
  - **Deals now** (your shopping list first, then the sniper's deals, each Sure, Likely or A bet), **Yours** (what's in
    your bags worth posting, your auctions up, beaten or sold) and **one Next** for all of it: buy the deal, post, repost.
  - **The sniper** reads the auction house about every 30 seconds while Flip is open, waits a minute after anything
    you search, buy or post, slows down when the server is busy, and stops when Flip closes.
  - **Pull out** makes it wide beside the auction house; today's spent, sold and profit sit on top.
  - Undercut-or-match moved to Settings (match stays the usual).
  - **You can retire Auctionator:** with the companion's prices and Flip, Wolf covers its jobs (prices, shopping
    lists, posting priced, reposting what's beaten). Nothing breaks if you keep it.
- **Today and the Desk are one page.** Today keeps your gold on top; under it, Your next moves is the book for the
  character you're on:
  - **Wolf reads the character:** a bank alt (low level, holding the account's goods or usually at the auction house)
    gets sell calls on everything the account holds, reposts, dip buys and what to mail the main; a leveling alt a
    farm and gathering loop for its level, what to sell or mail from the trip, and its riding goal on the strip; your
    main farms, the best dungeon, crafts from what you hold, ready cooldowns, the raid and battleground calendar and
    what to learn. Chips on the panel (Auto, Bank alt, Leveling, Main) set it yourself.
  - **The account book:** lines cross your characters ("Mail 100 Linen to Bankie: it sells there").
  - **Every line:** its gold, how sure Wolf is (Sure, Likely, A bet), a button to act, the steps on a click. Ranked by
    gold weighed by how sure, eight at most. Your first flip is its first line until your first sale.
  - The Desk tab is gone; In your bags went into the book.
- **Mass craft's card, three numbers:** Buy everything, With what you hold, If you held it all - one Short line under
  them, the rest in the bar's hover.
- **A lighter start:** only the recipes that can pay are priced at login (the rest when you open them), each item's
  price history is read once, and the daily study waits until login has settled - about 175 MB at the peak after
  login on the same test, down from 234 (88) and 186 (88.1), and 70 MB kept.
- **Your search comes back:** when a Wolf scan replaced the list the game's auction house window shows, your last
  search goes out again when the scan ends.
- **Arriving at the auction house** checks what Today and Flip act on, item by item - never the whole house's list.

## Update 88.1 - Mass craft, clearer; crisper webs; lighter

- **Mass craft moves to the end of Make gold**, after Dungeons, and gets three lists: In Mass craft, My recipes (every
  recipe of yours that pays today) and Wolf Pack's. The box on the right still finds any recipe; a click on one puts it
  in Mass craft and shows it there.
- **The production card, without the number salad:** one bar for the batch - the materials you hold, what you'd buy,
  and what crafting adds - then three lines (make it with what you hold; buy everything; or sell your materials raw)
  and one sentence saying whether it's worth it. Crafting that adds little over selling your herbs raw says so.
- **The webs' lines are crisp:** every strand the same width, the gold it carries shown as brightness and a soft glow,
  and small lights running out along the strongest links while a card is open.
- **Lighter:** each item's stats no longer keep 60 days of price candles in memory (they're read when needed) - about a
  fifth less memory after login.

## Update 88 - The brain reads the connections

- **New links in the brain's web**, from the connectivity update's map: a farm spot's or a dungeon's drop jumping
  sends farmers there, so its other drops dip; a leveling route's material moving pulls the next steps' materials
  after it. The learner tests each against every day of prices kept on every auction house, and a link counts only
  once its record clearly beats a coin flip - until then it stays silent. Its reasons read plainly on the call ("Elemental
  Air jumped at Whirlwinds: farmers head there, more of this comes up").
- **The brain on the cards:** the webs of a spot, a dungeon and a profession show each item's week where it leans
  apart from the market, and a line on the biggest moves.
- **The Desk reads the week:** farms rank by this week's prices too - a spot whose drops lean down ranks lower - and
  its line says which way.
- **The Wolf Pack shares recipes:** once you've added each other, Mass craft lists what your packmates can make (with
  who), the cards say who in your pack makes an item, and Mass craft shows when each packmate last shared.
- Percentages round the right way when they're down (-12% showed as -13%).

## Update 87 - Everything leads somewhere (the connectivity update)

- **One click rule, everywhere.** Every thing in Wolf has one home - an item, a recipe, a profession, a farm spot, a
  dungeon, a character, a run - and every mention of it opens that home. Click: its home. Right-click an item: one
  menu everywhere (its card, Market, watch, the Buy list, craft it, where it drops, link it in chat). Shift and ctrl
  stay the game's. Every hover ends with where a click goes; the card's back arrow says where it goes back to.
- **A web on every card.** The item card's window now shows farm spots (their drops around them, thicker for more
  gold an hour), dungeons (their best loot) and professions (what pays at them today, or for a gathering profession
  the spots that pay). A node walks the card there; the big button opens the thing's page.
- **An item's card says where it comes from:** the spot to farm it, the dungeon it drops in, what makes it, which of
  your characters hold it, and The Desk's line about it today - each a click.
- **Spots and dungeons on Make gold open their cards.** A recipe's profession opens its card; a material you're short
  on says where to farm it; a character in Holdings leads to its professions.
- **Names in sentences are clicks** (on The Desk's card and the cards' lines), where the game allows clicking text;
  elsewhere they show as small tags under the sentence.
- **The Desk knows where you are:** two farms that pay about the same - the one in your zone wins, marked "you're
  here"; one across the sea counts the trip. The Desk links to Today and your professions; Today's moves link to The
  Desk.
- **No dead ends, checked every build:** every item on every page must show its tooltip and lead somewhere when
  clicked.
- **Market has its own search box again**, over its list (the top one hides on Market: one box on screen).
- **Market's items open their card too:** the page behind, the web on top - like everywhere else.
- **Craft: a click on a recipe opens its card** (what it's made from in the web), its details filling in behind it.
- **Mass craft lists your recipes that pay today** under the ones in it - a click puts one in. And a recipe added
  before Wolf read your profession window no longer says "none of yours knows it" once it has.
- **The top tabs really fit now:** the fit ran only when the window changed size, so when the light by the name grew
  ("New prices: click") Holdings slid under the arrows again. It fits whenever anything in the bar changes.

## Update 86.2 - Every item has its tooltip, and a realistic Desk

- Hovering an item shows the game's own tooltip everywhere: Craft's recipe list (it showed only the name), The Desk's
  lines about an item (the item first, then the steps) and the Desk card's icon, and the calculator's picked item and
  its suggestions. Farm spots and dungeons keep their own hover: it's about the spot, not one item.
- **The Desk only suggests a profession climb that pays:** "Level your Blacksmithing: 3 to 300" showed even when
  Blacksmithing pays badly and the climb cost more than you carry. Now a climb is suggested only when the best recipe
  up there (by what the market takes a day) earns it back within a week, and it costs no more than 60% of the gold
  on you. The line says what you carry and how many days it takes to earn back.

## Update 86.1 - The Desk card, the market on Today, tabs that fit

- **The Desk card:** a line of today's money list, clicked, opens a small card: what it pays, why, the steps one to a
  line with room to read them, and a button that takes you there. The list itself is two lines a row now (the steps
  were cut off).
- **The right icons and colours on The Desk:** a profession's own icon for learning or leveling it, and the teal
  words show as teal (they showed as code).
- **The market, on Today:** one line under your gold - how the 25 busiest goods moved today and this week, and
  whether it's a selling or a buying day. Hover it for what it means. (The bare index number went: the moves say it.)
- **The top tabs fit:** with The Desk in the row, Holdings ran into the back and forward arrows. The tabs now take
  less room around each name, and a size smaller if they still don't fit; on a narrow window the search box gives up
  a little width so it's never hidden under the tabs (Market's search is that box).

## Update 86 - The Desk (the Advisor update)

- **The Desk:** a new tab right after Today, for anyone who just wants to be told how to make gold. Wolf is the
  fund manager holding your gold: today's market in one line (the index, a buying or selling day, what's climbing),
  then **today's money list** for the character you're on - its level, gold and professions. Varied, in plain words,
  each line with its steps and a click that opens where it's done:
  - **First:** a profession window Wolf hasn't read yet (until then, it can't tell you what you can make).
  - **Quick wins:** sell what's in your bags, a cooldown that's ready, a vendor flip.
  - **Wolf's pick:** the session that pays most - a farm, a gathering route or a craft - with gold an hour, and the
    other kinds beside it ("Or"). A farm or route opens Make gold > Farm with that spot picked out.
  - **Flip:** a buy to relist or a rare find. **Spare gold?** positions from the Buy list, only with 50g or more.
  - **Make more:** a gathering profession that would pay more where you farm, the skill your gathering needs for a
    better spot, or a crafting profession that makes nothing today - what leveling it costs, the recipe that pays up
    there and how many crafts pay the climb back.
  - **Wolf's record:** the calls you followed, how many worked, what they made.
- **Rare finds** (an idea from Goonberg Terminal's code): seldom-listed items worth 5g+, up now 20% under their usual
  and under the cheapest they normally go for. On the Buy list and The Desk.
- **The market index:** one number for the whole market - the 25 busiest trade goods, weighted by gold traded - on
  the Market overview and The Desk, with what it means ("a selling day").
- **One restart:** this update adds files (and a fresh set of spare ones), so the game needs a restart, not just a
  /reload.

## Update 85.6 (rolled into 86) - Bait prices, how long it takes to sell, dips that pay

- **Bait prices skipped:** a few cheap ones put up far under the rest (one cloth at 2s over forty at 3s 95c) are a
  trap: the game's own window matches them, the next seller posts a stack at half price, and a sniper takes it. The
  Sell list now posts at the real price where the rest start and says "skipped 1 at 2s". A staircase (each price a
  little under the next) or a real drop (plenty listed) is still matched. Too few listed to tell, or the cheap ones at
  the usual price: matched as before.
- **Your auctions:** a bait price under yours no longer counts as beating yours (Next would have taken yours off to
  post it at the bait price). The row says "1 bait at 2s ignored".
- **How long it takes to sell:** every Sell row says "sells in hours / about a day / about 3 days / about a week" at
  its price - what's listed under it sells first, then yours, at the pace it sells now. Two weeks or more: in red.
- **Dips that pay:** a dip on what you hold has to be deeper the cheaper the item - half its usual up to 10s, 70% at
  1g, 80% at 10g, 85% from 50g (and always a tenth left after the house's cut: 76% on Blackwater). Cheap mats a few
  coppers under stop crowding the Buy list. The watchlist, leveling, kits and crates keep 85%.
- **Only one at that price:** a Buy row whose cheap ones are a few under a cliff says "only 1 at this price, the
  rest from 3s 95c".
- **Crafted blues you've never seen:** craft-and-disenchant needs a piece's quality and item level, and the game only
  gives those for items it has loaded - so a blue nobody's shown you (Mender's Leather Shoes) had no value and never
  made Make gold > Craft. Wolf now knows every crafted armor and weapon piece itself (1,278 of them, from ForeverDB):
  the leatherworking blues show, each with the shard it breaks into (level 30 helms: Large Glimmering; 45 shoes:
  Small Radiant; 47 shoulders: Large Radiant).
- **As many as the shard sells:** a craft-and-disenchant counted 5 a day for every recipe. It's now a tenth of what
  its shard (or dust) sells a day, 5 to 100, and the row says so: "Small Radiant Shard, sells 4,787 a day · room for
  about 100 a day". Those loops rank by what they really make a day.

## Update 85.5 - STOCK, the cheapest way for you, farms that pay now

- **STOCK:** a new call for what's worth building a position in - a steady buyer behind it (raid potions, levelers,
  raid crafts) but no dip today. It says the price to pick it up under (where its dips come back); at that price it's
  a BUY. To someone who holds it, it's the "buy more" in place of HOLD. Recipe bets stay out (they didn't pay).
- **What you hold, said plainly:** "You have 40 · paid 12s · now +25% · 6 days" on the item, Holdings and lists.
  Holding with nothing to do is no call any more - just the position. HOLD stays only for a reason with a date
  (raid week).
- **The cheapest way for you:** when something's overpriced or worth stocking and you can get it for less yourself,
  the call says so: GATHER (your professions pick it, with your spots), FARM (an everyday mob of your level that
  drops it often enough to make 5 gold an hour or more - "Farm it: Scorching Elemental in Un'Goro Crater, about 6 an
  hour"), or CRAFT (a recipe of yours makes it 15% or more under buying). On the card, Invest and Stock ahead.
- **Farms that pay now:** Make gold > Farm puts the drops that sell high right now first, marked "selling high now".
- **Every mob that drops it:** Wolf's item sources kept only the four likeliest droppers - often a rare and raid
  bosses (Heart of Fire's were Baron Charr and Molten Core). They now keep the everyday mobs too.
- **At the auction house:** the Buy list has STOCK picks (bought only from what's listed under the pickup price, so
  they show the moment there's one to get); the Sell list marks what you're stocking STOCK instead of offering to
  sell it.

## Update 85.4 - Every row a call, no error floods, the card's lines

- **No more error floods:** a friend's game was flooded by one Wolf error firing over and over. Now a repeating error
  reaches the game's error handler (BugSack, the error sound) only twice a session; a timer, a page's update or a
  background job that keeps erroring stops itself; a background job skips an item that errors instead of retrying
  it every frame; and a handler that keeps erroring is switched off for the session. /wolf errors still lists them.
- **Every row a call:** BUY, SELL, HOLD (what you own - with the price to sell at), OVERPRICED (with the price to buy
  under), CRAFT, GATHER, MAIL. No "Not yet" section: an item at its usual price with nothing behind it comes off the
  investing lists (Invest, Futures, Enchanting, Stock ahead) unless you own it. Raid & PvP's consumables and gear say
  BUY at their usual price (a fine time to buy what you need) and OVERPRICED when they've climbed; Crates say FILL.
- **The item card:** strands drawn with the game's own flight-path line (smooth at any angle); the web spread to the
  edges; the middle's price on its own tag, clear of the strands; the call in one plain sentence ("Buy 12 under
  18s 40c - raid potions need it") with an Add to Buy list button on a buy; a shorter line under the web.
- **Hotfix numbers:** the footer and Settings say "Update 85.4", so you can tell which one you have.

## Update 85.3 - Smoother strands, a web that always leads somewhere

- **Strands:** a faint wider line under each one softens its edges, so it reads smooth instead of stepped.
- **Every enchantment in the web:** the recipe list now keeps the game's enchantments (they make no item, so they
  were left out); an enchanting material's card shows the enchants it goes into - raid ones first, then the ones
  raiders and PvPers buy, then the leveling route's - with how many each takes and who wants it. A material with no
  priced craft shows the professions' other crafts with it, so the web always leads somewhere. Who buys it counts
  enchanters too.
- **The price to get in at:** rows that aren't a buy say "buy under X" again (85.1-85.2 said "wait for X or less").

## Update 85.2 - The item card's icons and strands

- **Icons:** the card's nodes and middle showed the question mark for every item (one line kept only the first of
  what an item lookup returns); they show the item now. The threads past each node end in a soft glow, not a square.
- **Strands:** 2 to 4 pixels, brighter with the gold (85.1 drew one thick strand and hairlines); a craft that loses
  against selling raw is a faint red line.
- **Enchanting:** an enchanting material's raid enchants read by their own name, with the slot under it ("Mighty
  Intellect", "Weapon, x15 a raider"); the Enchanting page and Invest say "wait for X or less" on rows that aren't a
  buy (they said "buy under", with no BUY tag over it).
- **Same kind of slip, fixed elsewhere:** the alt's trip line now counts vendor prices; the raids' opening reaches the
  calendar and phases again; closed-beta sign-ups send your class.

## Update 85.1 - Buys at a price, tags you act on, the item card fixed

- **The calls, tuned on what prices did next:** every release since 68 was run on the same prices and scored on what
  each BUY did 1, 3 and 7 days later. Update 77's brain made the best calls; Update 82's recipe bets were where they
  slipped (0% three days on, 26% up). Now a reason alone - a recipe nobody has found, raid crafts need it, up and
  people are buying - is a BUY only on a dip; the rulebook's dip buys (dumped under its usual and it sells, sliding for
  weeks, its cheapest day) are BUYs again, bigger with the brain's reasons behind them; and a high the rulebook would
  sell, with no buyer ahead, says SELL to holders (those fell 7% in three days while the market rose).
- **Holders hear BUY:** a buy says "add more" to someone who already has some, instead of KEEP.
- **Tags are actions only:** BUY, SELL, CRAFT, GATHER, MAIL. Something you hold with nothing to do shows how many
  (x20) where the tag was; what's not time yet has no tag and says the price to wait for ("Wait for 1g 20s or less"),
  never "buy". Vendor goods get no call (vendor water no longer said "pushed up").
- **The item card (Jay's notes):** muted dark grey with a grey edge; soft round glows behind the icons instead of
  squares; straight strands as thick as their share of the best gold; brighter labels that stay inside the web; the
  name further left and a bigger tag; under the web a grid - now, usual, a day, listed, what you hold and paid, the
  week - then the call's reason and who buys it. An enchanting material (Greater Nether Essence) shows the raid
  enchants it goes into.

## Update 85 - Every row says something, the item card as drawn, Today on your alt

- **Tags:** WAIT is back for what's not time yet (the old WAIT and NOT NOW), grey words with no chip; tooltips stay
  quiet on it. Every list runs BUY, SELL, CRAFT, KEEP, then the best ten not-yets under a thin "Not yet" line with the
  price to get in at. "N to buy now" counts only rows that show BUY. Raid & PvP's chips use the same words (they had
  BUY NOW, STOCK UP, HOLD, STEADY, CLIMBING).
- **The buy size:** sized from the market, not the gold on the character you're on (a buy on a low-gold character read
  "too small to be worth the trip"); when your gold is what limits it, the call says "buy what you can afford".
- **The item card, built to the mock-up:** its own window in the middle of the screen over a dimmed Wolf, moved by its
  title bar and kept where you leave it; the web of round icons with curved strands that thicken with the gold, faint
  rings and spokes; three short lines and Open in Market / Watch. Wolf Beta has it too.
- **Mass craft** is Make gold's, after Invest, with one Pack button (the window's). Craft is Profit crafts and Level it
  up.
- **Shopping lists, Auctionator or not:** Level it up, Mass craft, raid night, a recipe's card and your first flip put
  what's left to buy first on the auction house tab's Buy list (how many, the most to pay), counting down as it comes
  into your bags; with Auctionator installed, an Auctionator shopping list too. No chat: the button says where it
  went. Level it up has Steps / Everything: each material once, what the route takes, what you hold, what's left.
- **Today:** the art pass - your zone's map faint behind the gold strip, an icon on each panel, item icons in their
  quality's frame, rows with a line of why. Your next moves are three cards. On a leveling alt: this session's gold
  and gold an hour, the riding goal (WoW Forever: 100 gold at 40, 1,000 at 60), On your way (a farm near you, what to
  gather on your route, what to mail your main), Picked up this session, and From this trip tagged SELL or MAIL.

## Update 84 - The item card, Level it up as one list, Invest, raid enchants in the brain

- **The item card:** a click on an item anywhere but Market opens its card beside the page you're on, instead of
  taking you to Market. Its web: the item in the middle and what it crafts into around it, the lines thicker the more
  gold each craft earns per unit over selling it raw (for something crafted, what it's made from); click one to walk
  there, with a back arrow. Under it the mini market: price, today, the week's range, the call, who buys it, what you
  hold and paid. Open in Market for the full page; Esc, the X or another tab closes it.
- **Level it up, one list:** one total (what's left to buy, after what you hold), every step with its materials under it
  (what you hold counted step by step), a line to learn a recipe right before the step that needs it (the vendor and
  zone, or its auction house price); trainer recipes after a quest like Triage aren't recipes to find; Search on AH has
  the recipes and manuals too. Icons that were question marks load properly everywhere.
- **Raid & PvP:** what nobody can get yet (Malleable Essence before the raids) stays out until it shows up; the
  materials panel is Stock ahead: what raid consumables and raid enchants are made of.
- **Make gold:** Invest (was Deals and Sells to levelers): Levelers - what the leveling routes burn, nothing raiders
  drive, every row with the price to buy under - and Futures - what a recipe nobody has found yet needs, and what a
  coming change lifts. Vendor flips moved to the auction house's Buy list. Enchanting is one view: each material with
  the listed gear that disenchants into it cheaper. Your runs went back to Holdings, shown once you've recorded one.
- **The sell gate:** grays, a vendor's goods, quest items and conjured items never get a call (Today, Holdings, the
  auction house's Sell list, the tooltip); Today sums your grays in one line. No ~ on numbers anywhere.
- **The brain:** the raid enchants (23 enchants, their materials by role) as raid demand that comes once, before an
  opening; recipe items tied to what they teach (the learner found they don't follow its moves, so that link weighs
  nothing); every traded item's name, kind and stats fetched from Blizzard daily; the dial - the share of the auction
  house's gold Wolf has a reason for (72.7%, from 67.7%) - in Settings > About.

## Update 83 - The second brain: a living web, four verbs, Wolf's buys followed through, Craft rebuilt

- **A living web under every call:** items connect through recipes, Intel and the Classic phase playbook, and a move
  at one reaches the items around it. Each kind of route weighs what its record has earned: a learner in the hourly
  feed re-tests them on every day of prices kept (a material's move passes on to what it makes; crafting turning
  profitable lifts its materials; crafts sharing a material move together; a craft's spike pulling its materials back
  and same-kind crafts moving together are coin flips, so they say nothing). Every lean the web adds is graded a
  week later, and a route wrong on your server most of the time weighs half. It shows only as the Outlook's range and a
  plain reason on the call.
- **The phase playbook:** how Classic's auction houses moved around raid openings (forums, Reddit, Almar's and Bitts'
  phase guides), as directions and timing, never gold amounts: consumables climb before an opening and through the
  first two raid weeks; resistance holds until the bosses are on farm, then falls; a raid date lifts the rare raid
  materials - unless the Black Market's cap holds them.
- **Every day of prices kept for good:** the feed's history is written monthly to its own branch, never shrinking.
- **Four verbs:** BUY, SELL, CRAFT, KEEP - the same for everyone, everywhere. Nothing to do shows no word.
- **Wolf's buys, followed through:** a buy you make after Wolf says BUY is Wolf's; it calls the exit (take the
  profit, cut it, free the gold) and keeps an honest score on Today. A kind of call that's been wrong here more than
  right stays quiet. The same numbers under every call: price, margin after the cut, how fast it sells, what your
  buying does to the price, the record.
- **Craft:** Profit crafts (the ones you know, or every recipe - its materials and total on the right either way),
  Mass craft (was Production), Level it up with what the route needs on the right: total, every material with what
  you hold, the recipes to learn and where (the auction house or the vendor). No trading words in Craft.
- **Cleaner pages:** Today's bags list only what wants doing; the tag filter and Intel's surfaces are gone (Intel
  feeds the brain); Make gold says Vendor flips and Under price, Dungeons once, and Your runs (was Sessions) beside
  the farming; the auction house's Buy list says BUY with its reason; an item's page shows what it makes against
  selling it raw; soulbound items get no Wolf lines.
- **Out of chat:** one command (/wolf opens the window); Wolf says nothing in chat unless you asked or an action of
  yours needs it.

## Update 82.2 - What you paid, averaged; Wolf Beta's feedback

- **What you paid, averaged over what you hold** (a request from CurseForge's comments): what you bought at the
  auction house counts at what you paid; what you farmed, looted or had from before counts as free, so topping up a
  stack from farming brings the average down. Mail between your characters changes nothing: they're one pile. The
  line on an item's page says it ("average cost ~1g 05s, 40 farmed count free").
- **Type what you paid:** click that line on an item's page (when you hold some): "1g 20s", "1.5" or "45s". Leave it
  empty to go back to your buys' average. Holdings' Paid column and the profit lines follow it.
- **Wolf Beta's Closed beta tab:** feedback and closed beta requests go to the comments on Wolf Beta's CurseForge
  page - what you'd like to see, what's off, and your character's name if you'd like the closed beta (testers are
  picked at random).

## Update 82.1 - Forever's names, a skill under a collapsed header

- **Forever's two names:** a hidden message to another player now goes to "First Surname" - Forever reads whatever
  follows a "-" as the surname, so "Name-Realm" never arrived. The Wolf Pack's invites, checks and shares, and the
  closed beta's sign-ups (now to Petco Forever, not Petco) reach their player. Names keep both capitals ("Kev Smith",
  not "Kev smith"); a first name typed alone finds its one match among the Wolfs that answered, your friends and your
  guild, else Wolf asks for the full name.
- **A profession's skill from its own window:** opening First Aid (or any profession) keeps its skill, so Level it up
  starts from where you are. A collapsed header on the Skills tab (Secondary Skills) hid First Aid from the list,
  and what was read before was lost; it's kept now.

## Update 82 - Intel, recipe bets, the Wolf Pack, one call per item

- **Intel:** what Wolf can't see in prices - rule changes, what's coming, meta shifts, discoveries and recipes nobody
  has found yet - in one shape, from several inputs, merged before anything reads it. What ships with the addon, and a
  file the hourly feed carries (a daily look through Blizzard's hotfixes and the sites that cover and datamine
  Forever, approved before it goes out, written to its own branch so it never makes a new Wolf). Switches in the feed
  turn a feature, a kind or a single entry on or off without an update. Sites that sell gold, boosts or carries are
  never taken. Every entry that leans an item is checked 5-9 days later and its source earns (or loses) trust by it.
  On an item page: in the call's hover, with its source. On Today's calendar: what's new, and what's coming on its
  day. /wolf intel lists it all.
- **Recipes nobody has found yet:** Wolf works them out from its own data - no source with a real chance, never seen
  on the auction house, no vendor seen, nobody of yours knows it (about 135 on today's prices) - and Intel adds the
  ones it knows of (the four Hyjal flasks, Frozen Heart of the Mountain). One turning up on the auction house (your
  scans or the feed), or one of your characters learning it, marks it found, and Today says so: its materials just
  got a buyer.
- **Waiting-on-a-recipe bets:** a material such a recipe needs has a buyer coming its price can't show. It's held,
  not called a falling knife: the Outlook says "Hold: waiting on a recipe", the sell-down keeps a few days of the
  demand to come, a fall isn't news on Today. Cheap against its floor and done falling, it's a small buy - a flask or
  potion (bought every raid week) above a one-time rush, thin supply above plenty - capped at a few days of the
  demand expected and a twentieth of your gold. Confidence fades the longer a recipe stays unfound. The auction
  house's Buy list has them (RECIPE BET); the brain's scorecard grades them.
- **The Wolf Pack** (what was Crew): a Pack button in the window's header. Wolfs you know: one quiet check of your
  guild, group and online friends shows whose Wolf is there (nobody else is asked; no server-wide channel), each with
  Invite. Their Pack page shows your invite with Accept / Not now and a dot on the button - no pop-up. Accepting adds
  you back, and the shares start, as before only once both have added each other. Right-click a name: Invite to Wolf
  Pack, where the game's menus allow it. Each member says where it stands: sharing (and since when), or waiting for
  them. /wolf pack.
- **One call per item:** every page says the same thing about an item. What the brain holds for a reason (the raids,
  the raid crafts, rising demand) is no longer sold down on Holdings while Today and Raid & PvP say hold; a pile's
  sell-down shows on Today and Holdings too; the Raid page's buy calls are the brain's (Flask of the Titans read
  BUY NOW there and WAIT on its page).
- **One tag filter:** Market (in Filter), Sells to levelers, Holdings and the auction house's Buy list share the same
  tags - yours, raid crafts, raid demand, waiting on a recipe, turn-ins and writs, leaning up, Intel.
- **Less said twice:** Sells to levelers is leveling materials only (raid-only ones are in Raid & PvP and under the
  raid tag); the Outlook's range is on the call's line and not again in the hover; Best crafts shows the profit chart,
  the price chart a click away.

## Update 81.1 - fix

- **PASS says what it means: NOT NOW.** On something you don't hold, a call on the selling side (priced high, or
  likely to come down) used to read PASS; it reads NOT NOW, with its reason beside it as before.
- **"Flooded" asks how fast it sells:** far more listed than usual counts as a flood only when the extra is more than a
  day of its sales. A pile that sells by tomorrow (Essence of Water, reported by a player) no longer turns a call
  against it.

## Update 81 - the Outlook, sell-down plans, turn-ins, Wolf Beta

- **The Outlook:** every item's week, as intelligence for the rest of Wolf rather than a price target. Which way it
  leans, a likely range and why, from four things: the market's tide (on a young server most things slide - the
  typical item lost about 6% a week in November), what its own price just did (a spike comes back: 78% of +10-20%
  weeks, 96% of doublings - Forever's feed, 30,370 calls checked a week on), what's coming at the end of its web (the
  raids' consumables before the raids, the raid crafts, turn-ins, crates), and its own record (each lean is written
  down and checked 5-9 days later; how sure it says it is comes from that). On each item page: a short "week" on the
  call's line, the whole of it in the call's hover. The Buy list no longer buys into a spike it expects back down;
  a holder of one with no reason ahead is told to sell some.
- **Sell-down plans** (Holdings > Sell yours): more of something than sells in three days at a seller's share (a
  fifth of what sells a day) gets a plan - every outlet it has, sold as it is and each recipe that turns it into
  something that sells, each taking what its market takes a day, best-paying first; never under its usual price;
  sold first while a spike lasts; a share held when the Outlook leans up for a reason. The line says today's slice and
  what it brings over dumping it; the hover, the whole plan. Right-click: today's crafts go into Production. At the
  auction house, Sell posts today's slice, not the whole stack.
- **Turn-ins as demand:** who hands an item in and how many at a time (capital cities' and the Skyborne factions'
  Runecloth, the Thorium Brotherhood, Forever's Carved Centaur Totems, Timbermaw), and Forever's 150 Craftsman's
  Writs: each is an order for the item it names, sold on the auction house - writs that sell count as buyers for that
  item, on its page and in the brain. (Forever's motes, beads, ears and owl statuette bind to you: not auction house
  demand. Guardians of Hyjal: no turn-in known yet.)
- **Holdings: Paid and Now.** What you paid for an item (bought through Wolf or the auction house, from your
  journal, or set by hand) sits beside where its price is now, with the gain or loss in green or red.
- **Wolf Beta:** CurseForge's Wolf Lite is now Wolf Beta, the open part of Wolf's beta - prices, the auction house's
  posting, and a taste of the tools (Production a recipe at a time; crates and raid crafts, their best few). Its last
  tab, Closed beta, says what the full Wolf adds and takes a sign-up: who you are and a note, handed to Petco's Wolf
  in a hidden addon message the next time you're both online (Alliance; Horde goes through a friend). No whispers.
  Petco's Wolf keeps them: /wolf signups.

## Update 80.2

- **Production, simpler and right:** the card says what it sells for and how fast the batch sells, then the profit
  two ways - buying every material at today's prices, and with what you hold (only the missing part bought). The
  list, the card and the totals use the same numbers now (what it sells for was counted two ways before).
- **Type how many crafts:** the number between - and + is a box: type it and press Enter.
- **To sell** now counts one seller's share of what sells a day, in hours under a day ("~4 h", not "0.0 d"), and
  grows with the batch. Make that many sizes the batch the same way.

## Update 80.1

- **Production: add any recipe.** A box over Production finds any recipe of any profession by its name (yours
  first): pick it and it's in production, not only what Best crafts lists.
- **Room to grow:** 18 more spare files (Extra/Logic9-16, Extra/UI7-12, Data/Extra6-9), so the next updates need
  only a /reload. Restart the game once after this one.

## Update 80 - make it, compare it, crates

- **Production** (Craft, in the Craft queue's place): press Make it on any recipe and it gets a card - how many you
  can make from what all your characters hold and what runs out first, the cost a craft (what you'd still buy), what
  it sells for after the cut and the listing, profit a craft and for the batch, what crafting adds over selling the
  materials raw, and the batch the market takes in about three days (Make that many). What's missing goes on the
  auction house tab's Buy list.
- **Crew:** you and a friend who make things together add each other (Production > Crew, or /wolf crew add Name):
  your Wolfs share what you hold of materials, Production counts theirs ("can make 340 with your crew's") and says
  how a batch splits - their materials back at market value, then the profit 50/50.
  Kept apart: a crew member is that character on that realm, nothing moves until both of you have added each other,
  their numbers count only in Production (never your holdings, prices or Wolf's network), and a share over a week old
  is dropped.
- **Fixed:** Best crafts lost its profession buttons after Level it up (Blacksmithing alone). Every crafting
  profession is there, yours first; one none of yours knows shows the game's recipes for it.
- **Compare:** an item's page has Compare with (the same thing in other strengths, its stronger or weaker twin, the
  other flasks - price, against usual, sales, Wolf's call) and a Price / Web switch: the item in the middle, what it
  goes into, what it's made from, what's like it and the crates it fills. Click one to walk the web.
- **Waylaid Crates** (Make gold > Crates): all 30 crates with every bundle, each crate's cheapest fill, how far crate
  fillers can push it before the next fill is cheaper, gold per Favor and what you hold. The brain counts crate
  fillers as buyers; when empty crates jump on the auction house, Today and the Buy list say crates are filling again.
  Crate data: CrateValue by MrHi6hway2 (MIT); Wolf reads each crate's tooltip in game too.
- **Raid crafts** (Raid & PvP > Gear > Raid crafts): every recipe that takes Malleable Essence of Nature - the
  crafted tier pieces, the raid epics, enchanting's relics - found from the recipes (97 today). Each with what its
  materials cost now (the Malleable part priced once it's listed) and who of yours makes it; beside them, their
  materials to stock: most needed and cheapest against their past first, the cooldown-capped ones (Cured Rugged Hide,
  Arcanite, Mooncloth, Legionite) marked. The brain knows their demand starts the day the raids open: stock before,
  hold rather than sell, sell into the first two weeks. Before Dec 9 the Buy list can offer the cheap ones, within
  your budget. Raid crafts show in their materials' webs.
- **Alt tiles:** on an alt Today says what it made today and this session; a bank alt shows as one. Gold mailed
  between your characters isn't counted. Settings > Basics > This character.
- **Tidier:** long numbers on the Craft page no longer run out of their boxes at the smallest window.
- **Removes:** the Craft queue (Production), its Search materials on AH button (the Buy list does it).

## Update 79.1 - fix

- **The price check at the auction house no longer holds you up.** Wolf checks prices as you arrive only when they're
  over an hour old (not 15 minutes), and once an hour at most, so opening and closing the auction house no longer
  starts a new one each time. It also stops the moment you do anything yourself: post, search, buy, or open Sell or
  Your auctions in the Wolf tab. On Buy, "Not now" skips it and buys on the prices Wolf has. Settings > Scanning >
  "Fresh prices at the auction house" turns it off entirely.
- **The Buy list holds still.** Rows keep their places for the visit, and one whose price moved over its most to pay
  stays in the list, greyed at the bottom, instead of disappearing while you read it.

## Update 79 - safer buys, fresh prices

- **Buy size:** 25 · 50 · 75 · 100% of what Wolf would buy, or your own number, right beside Next (50% to start).
  The bar says what it comes to and the gold you'll have left.
- **Fresh prices first:** prices over 15 minutes old when you reach the auction house, and Wolf scans as you
  arrive - a slim gold strip on top of the game's window shows how far along. The Buy list waits for it; the price
  age is always over the Next bar.
- **Ready to sell:** what you bought through Wolf that's now worth selling (a tenth over what you paid, after the
  cut) is counted on Sell and listed first.
- **A gold edge** on a Buy row listed well under its price right now, at the top.
- **Listings as long as they need:** 12 hours for what sells fast, 48 for what sells slowly.
- **Take off only when it pays:** when the fee and a new deposit would eat the gain, the auction waits to come back
  by mail instead.
- **No "doing that too much" at the auction house:** Wolf asks the server about items half as fast while you're
  there, and never about the same item twice in ten seconds; a new test counts every question over two minutes at
  the auction house.
- **Tidier:** labels fit their boxes; nothing to do shows an empty bag slot, not a question mark.
- **Removes:** "Full scan when the auction house opens" (hourly, off) - the price check replaces it.

## Update 78.1 - fix

- **Buying from the Wolf tab no longer says "The item is still loading".** Wolf waited on the game to load each item
  before buying it, and an item it had asked about once and never got stayed "loading" all session. Now the kind of
  item answers right away (gear is bought one at a time; herbs, cloth, potions and gems by the stack), and an item the
  game didn't send is asked for again.

## Update 78 - Wolf at the counter

- **The auction house's Wolf tab does the work now: Buy, Sell and Your auctions,** each a list Wolf fills, and one
  Next button that stays in the same spot under them. Each press does one thing: buys the row, posts it, or takes it
  off. The next row moves up under your mouse. Tested in game first: Forever lets an addon's button buy, post and
  cancel, so nothing sends you to the game's window any more (if the game ever stops a button, its window takes
  over, the item searched).
- **Buy:** Wolf's buys, what your holdings go into, dips on what you hold or watch, your Level it up route and your
  raid night kit (the ones you looked at last), each with how many and the most to pay. A stackable buy takes two
  presses on the same spot: the server's price, then the buy, in the bar - no window.
- **Spam-proof:** Next never pays over a row's most (the button turns into "Let it go"), and one visit spends at most
  a share of the gold you came with (25%; Settings > Basics). Bind a key to a macro `/click WolfOfBootyBayNext` and a
  key press is a Next.
- **Sell:** your bags with Wolf's call for whoever has it. Posted at the lowest listing - on Forever the newest at a
  price sells first, so matching sells as fast as undercutting and keeps prices up (Undercut is a switch, off) - and
  never under its floor: what you paid, what it costs to make, the vendor's price. Holds stay in the list, greyed,
  with the reason.
- **Your auctions:** what's beaten, what taking it off costs; Next takes off the ones that won't sell, and Sell puts
  them up again first.
- **Wolf beside the auction house:** while you're there, Wolf's window sits next to the game's, smaller to fit, and
  the one you click comes to the front - no more closing Wolf to use the auction house (Settings > Basics).
- **Fixed: "You're doing that too much" at the mailbox.** Wolf asked about every auction letter at once; now a few a
  second until it has read them all.
- **Removes:** the tab's Yours, Buy next and Watchlist views (Buy, Sell and Your auctions in their place), its
  Shopping list button, posting under the lowest by default, and the "Forever only lets its own window..." messages
  (it doesn't).

## Update 77.1 - fixes

- **No more "You're doing that too much":** Wolf's brain, working out its lists in the background, asked the game
  about items it hadn't loaded yet, hundreds at a time. It doesn't ask the server at all now.
- **Market's top gainers say "propped up"**, not "pushed up?": Wolf has checked (a jump with few listings left by a
  few sellers), so it says so.
- **"Hold off"** where a call said "No buy now".
- **Wolf Lite:** the Full version tab, today's look and fixes; its Enchanting button opens Enchanting (it opened Dips).

## Update 77 - Wolf's brain

- **Every call knows why an item matters.** Wolf used to judge an item only against its own last three weeks, so it
  helped only players who already knew how a Classic launch plays out. Now it reads two things and joins them: the
  market (where the price sits against normal, which way it moves, whether buyers come or go) and why it matters
  (raid prep, what the leveling routes burn, turn-ins, everything it goes into and which way those are moving, what
  crafters make on it, stronger and weaker versions of the same potion, new Forever recipes nobody makes yet). Tested
  on Forever's own history before it went in: raid prep bought on a dip beat the market 75% of the time over ten days;
  a spike with real buyers behind it, 67%; any dip with no knowledge, 50%.
- **One short call, said to you:** buy, buy a few, hold, wait, sell or don't buy, a price and a two- or three-word
  reason ("Buy a few under 1g 08s · raids soon"). If you have it you get the selling side, if not the buying side; the
  other is in the hover, with the reasons.
- **Sells need a reason.** A spike with nothing behind it is a sell (74% fell back); a spike with real buyers is "buy a
  few and hold", and "add more" while the price and the buyers keep rising. When an item could go higher for a reason
  nobody can price yet and sits near what it costs to make, it's a small buy rather than a wait.
- **Sells to levelers is the investing list:** every material the leveling routes burn, what raid potions and flasks
  are made of, turn-ins and smelting skill-ups, each with Wolf's call. Buys first, then the price to buy in at.
- **Fixed: ~500 items treated as sold by a vendor.** Wolf priced anything some vendor sells at four times its vendor
  value, Darkmoon Faire and quartermaster stock included: Dreamfoil was costed at 3s 52 (35s on the AH), so craft
  costs came out far too low, and Dreamfoil, Thick and Rugged Leather, Gromsblood, Major Mana and the rest were left
  off every buy list. A vendor now counts only when the market agrees. New "truth checks" run Wolf on a real price feed
  before every release and fail on mistakes like this one.
- **Crafting:** Level it up starts at your skill (or your alt's who levels it), opens on your profession (no "Next to
  level" chip), and prices big material lists up the listings for the full amount.
- **One search box:** the header's stays on every page, Market included (its own second box went); opening an item
  shows it there and the x clears it. Clicking an item in Enchanting opens its page, as everywhere else.

## Update 76.1 - updates without a restart again

- The game reads an addon's file list only when it starts. Wolf keeps spare, empty files in its list so new code can
  go in them and an update needs only a /reload - but they had filled up, and Updates 74 and 75 added files, so each
  waited for the game to close. Twelve fresh spares are in now (this update needs one last restart), and the tests
  fail whenever the file list changes, so it doesn't happen by accident again.

## Update 76 - Buys you can get into, a classic-meets-modern look

- **Normal is last week's typical price**, not the 14-day average. On a young server almost everything slides off its
  launch prices (85% of what sells is down over 30 days), so the old normal called 72% of the market cheap, and that
  call was a coin flip. Tested on three weeks of Forever's own prices: 15% under last week's typical price was up a
  median 11% five days later; 15% under the old normal, 0%.
- **No more waiting on everything that's still sliding.** "Dips like this kept falling: wait" and "still falling this
  week: wait" held back half the market; on Forever's prices those days were up a median 7% five days later. Sliding
  for weeks with lower lows is still a buy, a smaller one (half the amount).
- **Every item has a price to get in at** ("buy under 1g 20s"): a wait says when it would be a buy.
- **A buy has to be worth the trip:** the suggested amount must make a gold or more back, after the cut.
- **"Nobody's buying" only counts under last week's price** (it called things over their normal a buy).
- **Sells to levelers leaves out anything a vendor sells** (levelers buy it there).
- **Level it up > This route's mats:** everything the route eats, each a buy now or the price to get in at.
- **Craft lists crafting professions only:** Herbalism, Skinning and Mining level by gathering (Make gold > Farm).
- **The buy rules' records start again** (they were graded on the old normal).
- **A new look:** flat tabs with a thin gold edge and a gold line under the chosen one; engraved buttons (a dark face
  with a gold edge; the main one red and gold); a green or red edge on rows that say buy or sell; items' icons edged
  in their quality colour.

## Update 75 - Enchanting for everyone, Raid & PvP, a simpler Wolf

Every feature added now names what it replaces; this one removes as much as it adds.

- **Fixed: Make gold looked empty.** Typing in the search box filters the page you're on; picking an item from its
  drop-down cleared the box but left the page filtered, invisibly, so Cheap right now said "Nothing matches" and
  Dungeons "No dungeon found". A pick clears it now, the box has an x, and a filtered page says what it's filtered by.
- **Fixed: sales numbers too high.** The price feed counted a cancel-and-repost (a stack back a little cheaper within
  the hour) as a sale. Reposts aren't sales now; the numbers settle over the coming week as the old days roll off.
- **Enchanting** (was Disenchant) is for everyone. I'm investing: the dust, essences and shards worth buying now, who
  wants them (raid and PvP enchants, levelers) and how many. I'm disenchanting: the gear listed now that gives the
  material you want cheaper than buying it (Classic's odds). Click a material to see where it comes from. No
  enchanter? It says what level of enchanter a piece needs: hand the list to a guildie.
- **Raid & PvP: one tab.** Raid: Consumables (your raid night's kit on top: its cost, what you have) and Gear
  (pre-raid BiS or Onyxia's fire). PvP: Consumables (the kit and the engineering goods together) and Twinks. Items
  with no price yet come last, unranked; what nobody has listed is one line; vendor goods (Noggenfogger) are out.
  Click an item: how it's made, right there, in place of the key materials. The holiday weeks are on Today's calendar.
- **The item page:** the price, how it's made (every material at today's price, no estimates), what it goes into and
  where to get it, all on one page. Paid, Sell math, the Details fold, the order book section and the Breakdown
  window went. New: How many? - type 5000 and it says what buying 5,000 costs and what selling them brings.
- **Make gold, five sections:** Cheap right now, Sells to levelers, Enchanting, Farm, Dungeons. Farm is Spots, Drops
  and Gathering in one: its Show picks mob grinding, herbs, mining, skinning or mob drops. Check order books went.
- **Back and Forward:** the game's page arrows, bigger, on the right by the search box.
- **Today:** the red line went (two days of data drew one meaningless diagonal); the next three days sit there
  instead, each with what's on - click them for the calendar. The week's change starts fresh.
- **Each tab says what it's for** on its hover.
- **The tour went:** Your first flip on Today teaches by doing.
- **Companion 1.3.1:** a new Wolf waiting for the game to close goes in within seconds of closing it (it looked
  once a minute, so a quick restart missed it).

## Update 74 - Wolf's brain, a calmer Wolf, your first flip

Built on two studies: how the auction house really works (what goldmakers agree on, as rules Wolf checks with its
own data), and why people bounce off busy tools (and what gets a newcomer to a first win).

- **One call per item, everywhere:** the item page, the tooltip, search and the lists read the same decision, with
  one line of why.
- **Dumps:** something dumped 15%+ under normal on an item that really sells is a BUY ("buy in pieces"). Being
  dumped but not cheap yet: wait. Cheaper for weeks with lower lows (more supply, not a dip): wait. A week of slow
  stock listed: wait (it would sit in your bags). Yours, dumped in a panic: hold, don't sell into it.
- **Every buy says how many** (a share of a few days' sales, a slice of your gold) and its cheapest and best day.
- **Never posts under what you paid**, after the cut: wait for the cheap ones to sell.
- **Holdings flags one item over a quarter of your worth.** Slow-selling crafts count lost deposits.
- The new rules grade themselves like the others: one that keeps being wrong switches itself off.
- **Today shows your gold first:** what you own, today's and this week's change, a line of the last two weeks, and
  "sold 5 today, +42g". Under it, at most three next moves. The calendar is one "Coming up" line; a click opens it.
- **Your first flip:** for anyone who has never sold, four steps (the first already done) on a fast seller worth a few
  gold: buy 5, post them at the normal price, the first sale. It goes away for good after that.
- **Navigation:** Back and Forward are big, at the start of the tab row. One search box: on Make gold and Craft it
  filters the list too (their own boxes went). The ticker is off (Settings turns it on). The status bar is one line:
  how fresh the prices are, the sources on its hover.
- **The item page:** At a glance (price against normal, sells a day, listed now) and the crafts; When it sells,
  Market, Price history and Where to get it under Details (it remembers once you open it).
- **Plain words:** Cheap right now, Sells to levelers, Buy & resell, BUY NOW, "normal" for "usual". A row's line keeps
  three short bits; the rest is in its hover. Make gold's "Best move right now" line and the estimates footer went.
- **Spots for a character with no professions** leaves the mining and herb loops out (Dane's Gollum); Show picks one
  kind (Mob grinding, Herbs, Mining, Skinning); spots far under the character's level are left out, counted.
- **Leveling mats says why** its list is as long as it is, and how many of each to buy. It finds buys with the
  brain's questions, not a plain "15% under": cheap lots that resold before, demand climbing ahead of the price, its
  cheapest day of the week, dumps on fast sellers - and skips what keeps sliding.

From the methods study (every way to make gold):

- **Disenchant** is its own section in Make gold: greens and blues listed under what they disenchant into, after the
  cut, for your enchanter (with none, it says what would unlock it).
- **Your cooldowns on Today:** Arcanite, Mooncloth, the Salt Shaker and the essence transmutes, with WoW Forever's
  timers (47h, 95h, 71h, 23h): when one of yours is ready and pays, it's one of your next moves. Open the profession
  window once and Wolf knows its timer.
- **Waylaid Crates:** what each crate is filled with and the Merchant's Favor it brings; a crate in your bags is one of
  your next moves (what fills it, what that costs now). Items crates ask for say so on their page.
- **Reputation turn-ins:** Runecloth, Thorium Brotherhood's materials and the Darkmoon Faire's say so on their page,
  and count as demand in Leveling mats.
- **Limited-stock vendor recipes** that resell join Cheap right now (bought from the vendor, sold here).
- **Fix:** Craft's panel with nothing picked showed its labels and buttons under "Pick a recipe".

## Update 73 - Raids and PvP get their own tabs, sales over listings, a two-tab AH

- **Top tabs:** Today · Market · Make gold · Craft · **Raids** · **PvP** · Holdings (Holdings is always last). Make
  gold is Flip (Dips, Leveling mats) and Farm.
- **Sales over listings, everywhere:** something listed cheap that isn't selling is "listed, not selling", never a
  buy. Every recommendation needs sales behind it.
- **Words for what you hold:** BUY / WAIT / PASS on what you don't hold, SELL / HOLD only on what you do. Craft's
  panel asks "Sell now?" only when you hold it ("Craft now?" otherwise).
- **Vendor mats stay out:** an item a vendor sells is left out of every list unless the auction house is at least a
  tenth cheaper and it sells 3 or more a day.
- **Leveling mats: only the best dips:** how far under usual, times how much sells, the leveling routes it's in;
  15 at most.
- **The Wolf tab at the auction house:** two tabs. **Yours** has what you hold on the left and your live watchlist on
  the right. **Buy next** is full width, now with your watched dips, leveling-mat dips and raid and battleground
  demand. "This visit" is gone.
- **Raids:**
  - Consumables, Gear, Onyxia's fire (the fire-resistance basket) and a Raid night kit by role, with what a night
    costs, where crafting is cheaper, and a one-click shopping list.
  - Pick the raid: the Natural flasks (confirmed) work only in Hyjal Summit and the Barrow Deeps.
  - The line under it shows the phase (run-up, raid week, the rush, settling) and the raid basket's price and week.
  - Black Lotus and Arcane Crystal have the Black Market's 50g ceiling: nothing to hold for at it, and no craft costs
    more.
  - Death Lotus, Demonsage and Marefoil say where they come from. Malleable Essence of Nature (raid-only) is watched
    from the day it's listed.
- **PvP:**
  - The kit by level bracket (with the lower potions under 60).
  - Twinks: gear of a bracket that sells here.
  - Holiday weeks: how each item sold in each battleground's week, from our own sales.
  - Engineering: bombs and grenades against their materials.
  - The line under it shows this week's and next week's battleground, the PvP basket and Field of Honor.
- **Fixes:** Watch and "Find on the AH" no longer overlap in Craft's panel. Farm's section bar shows the right section
  on Drops.
- **Fix (same day): Spots for a character with no professions.** Wolf never saved "no professions" as an answer,
  so it read as "not known yet" and every mining and herb loop showed (Dane's Gollum). Now none is known too, and a
  loop that needs Herbalism 270 is left out for an herbalist under 270.
- **Spots: Show** - All farms, Mob grinding, Herbs, Mining or Skinning. For a picked character, spots more than ten
  levels under it are left out too, counted, and shown in one click.
- **Leveling mats says why:** the line on top counts every leveling material at your auction house - how many are on
  a dip, near their usual, selling under 3 a day, cheaper at a vendor, or have no price history yet. Two players'
  lists differ by their own auction house, scans and price feed; now each can see why.

## Update 72 - Craft gets its own tab, Make gold in one row, one-click Watch, a tracker that ends

- **Craft is its own tab**, always there, and opens on **Level it up**: pick a profession (every one with a route,
  one you haven't started too), pick **for** which of your characters (with their skill) or from 1, and a **way to
  300** - the guide (with today's cheaper steps), **cheapest today** (each stretch on the cheapest recipe a trainer
  or vendor sells, or one you know), **trainer recipes only** (what needs a recipe says so), or **least gold out**
  (what your crafts sell back comes off). Each step says "you know it" or what it needs; one shopping list; a link
  to Leveling mats. Then **Best crafts** (what was Make gold > Craft it), **Worth learning**, the **Craft queue**.
- **Make gold in one row, two clicks to anything:** Flip: Dips, Leveling mats · Farm: Spots, Drops, Dungeons,
  Gathering · Raids · PvP. Flip it's "what your professions use" and "All" are gone (the Craft tab has the first);
  Leveling mats has a way to the routes.
- **Watch is one click:** the item with its materials and its recipe or plan, together under its name (folds in
  the watchlist); again, all of it off (what you watched on its own stays). Right-clicking a Market row does the
  same.
- **The farming tracker ends when you're done:** it pauses at your own pace (four of your usual gaps between loots,
  3 to 10 minutes), one stray loot doesn't wake it (two within 3 minutes do), and it ends after 15 minutes paused,
  2 minutes in a city or inn, a flight, your hearthstone, a dungeon or battleground, or 10 minutes logged out. After
  a pause, loot in another zone or of another kind starts a new session. It shows "active 48m of 2h30".
- **Craft it's costs:** one odd cheap stack (Frilled Lichen at 1s20 among hundreds at 35s) no longer sets what a
  craft's materials cost - the same rule the prices use (Dane's Cerulean Dye).
- **The companion's chat line** says it's about the prices companion app, not Wolf, and how to restart it.
- **Prices companion 1.3:** a click (left or right) is a small menu by the clock - "Wolf: Update 72, the newest" and
  "Prices: 3:05 pm, in game" - with the window under Details; its "/reload" dot clears once you have; installing
  says which version replaced which. Older companions update themselves.

## Update 71 - your AH tab, Hot right now, a quieter Wolf

- **The Wolf tab at the auction house is about you now.** Left: what you hold, the auction house's way - how many,
  its price against what you got it at, and the move (SELL INTO IT, UNDERCUT with the price to post at, HOLD); click
  one to search it. Right: **Buy next**, five at most, each tied to your stock - the other mats for what your
  holdings go into when its raid or battleground demand climbs, the same family on a dip, a Dip on something you
  hold - with how many and the most to pay, and one Shopping list. A finished item gets its mats checked: "cheaper
  as mats" when someone of yours makes it for less, "its mats climb too" when they're worth holding. Past visits and
  the after-scan deals are gone (Flip it has the market-wide finds); This visit and the Watchlist stay.
- **Hot right now:** Farm it's top rows (Spots, Drops), up to three - farms whose loot the market lifted 25% and
  more, held on two price reads in a row, counting only what the market takes. Gone when the rise is.
- **No more "You're doing that too much"** while flying around: Wolf's background work never asks the server about
  items any more, and the asks it needs are paced.
- **Two lines at log-in:** your portfolio (with your biggest holding), and the one thing that matters most today.
- **Mail between your characters** stays yours in Holdings, alts on either side of the realm-name split included.
- **No "~" on every number:** one quiet line under a list says they're estimates; hover a row for how it's made.
- **Fix (same day): Holdings and gold whole again, for good.** Some Forever log-ins gave a character's own name as the
  realm's ("Petco", "Greenfield"), so alts were filed under realms that don't exist. Wolf now knows your characters
  by the server number in their ID and keeps one pile per server and faction, whatever name a log-in gives;
  the stray piles are merged back.
- **Fix: "doing that too fast" while gathering:** Holdings no longer asks the game about alts' items it hasn't
  loaded; those asks go out slowly.
- **Hot right now says where it stands:** the bottom line of Spots and Drops - how many items it's watching rise,
  until a farm shows on top.

## Update 70 - your Holdings back, Spots for the character you pick

- **Holdings and price history whole again:** WoW Forever gives addons the realm's name at some log-ins and not at
  others, so Wolf kept two piles of data per faction ("?" and the realm's name) and characters landed in either;
  Update 69 made the second win every time, so alts' items vanished from Holdings. Now there's one pile per realm:
  at log-in the "?" one is merged in (scans, history, trades - none twice) and every character moves with it.
- **Spots for the character you pick:** with one picked in "For", spots that need a profession it hasn't (ore and
  herb loops for one who doesn't mine or pick herbs) are left out - "5 more need Mining or Herbalism: show them"
  brings them back - and skins only count for a skinner.
- **No more "update available" on the newest Wolf:** a later hourly price build of the same Update isn't a newer
  Wolf; only a new Update (70, 71...) is.
- **The minimap button's "something's waiting"** is a soft round glow that breathes slowly (gold: a new Wolf, green:
  fresh prices), not a square.

## Update 69 - honest numbers, Holdings, leveling to 300

- **Honest prices:** an item's price is what the cheapest 5% of what's listed goes for, so one cheap stack (Frilled
  Lichen at 1s20 instead of ~34s) or one odd listing doesn't set it. Values everywhere (Drops, Spots, Dungeons, Craft
  it, Today, the session tracker) come from what really sold; a listing counts only when that market is real, else
  a vendor's price. Gear and patterns: this week's sale, else the month's, else what they disenchant into. Grays are
  always vendor trash. Under a day of watching, sales say "sold 5 in the last 2h" instead of a made-up day.
- **Prices for every realm type:** the price robot follows all twelve auction houses (Normal Horde and PvP Alliance
  ship); a house new to it starts from a similar one's sales, marked "est.". Checked before every release.
- **The "?" realm** some log-ins showed is fixed: your prices move to the right realm.
- **Drops:** steady drops apart from jackpots, each capped by what the market really takes, with why on every row.
  Mobs with one spawn sink; rates from a handful of kills say so. **Dips** (Flip it): the best five, a gold or more
  each after the cut. **PvP** marks the kit you craft.
- **Level it up:** the route from your skill to 300 for every crafting profession, Cooking and First Aid, at today's
  prices - the path most players follow (wow-professions.com), a cheaper step on the days there is one (Wowhead's
  Forever guides), the total and one shopping list. **Leveling mats** (Flip it > Materials): BUY THE DIP / FAIR /
  WAIT / SELL INTO THE RUSH on what the guides use.
- **Holdings** (was You): by item or by character, your listings and undercuts on each row, and on hover what it
  cost you, what it's gained since, days of demand you hold and how to sell out. A chat line when raids are a week or
  two out and you hold what their consumables are made of. **Trades** (was Journal): made from sales, on paper, your
  best trade; what you gathered is in too.
- **Market:** what you hold and what you craft are marked on every row (Owned, My recipes, Rising and Falling
  folded away; Market mood has the movers). The Calculator is **Sell math** on an item's page.
- **Wolf opens where you left off.** The window is made in the background, so the first open is instant.
- Smaller: the double "+" on Coming up; reading a full mailbox no longer makes the game say "too fast"; a weekly
  recap line; guild page counts with no names (Settings > Exchange, /wolf usage); /wolf errors.

## v0.68 - Normal Horde's prices, spots that learn from you, today's move

- **Normal (PvE) Horde's prices** come with every update now, beside PvP Alliance's: each character uses its own
  realm type and faction's, and lets the other go at login (no extra memory).
- **Spots learn from your farming:** your sessions in a spot's zone show on it ("you: 42g an hour"), and from an hour
  of them the spot ranks by your own gold an hour. A session that beats your week says so in its chat line ("your
  best spot this week").
- **Today's best move:** once a day, a while after login, one chat line with the first of Your best moves ([See
  all] opens Today); on Today it's lit.
- **Shopping lists with your numbers:** Auctionator shopping lists from a craft, the craft queue (new button) or
  Flip it now carry how many to buy and the most to pay (a tenth over today's price; for a flip, where half its
  margin is still yours) - Auctionator stops there.

## v0.67 - profits after the auction house's cut, a calmer tracker

- **Every profit is after the auction house's cut**, always (the switch is gone): crafts, flips, disenchants. A
  letter that said "no cut" could teach Wolf a cut of nothing, so a 700g sale counted whole; now a learned cut is
  only taken when it's believable (2-30%), else 5%. Craft it says what the auction house keeps ("after the AH's
  35g"), and the tooltip's craft line says "after the cut".
- **The session tracker:** the gold is a size over the rest, not three; the session card's too.

## v0.66 - the right read at the auction house, mail to your alts

- **BUY NOW / FAIR / WAIT only on the auction house's own listings** (the game's window, Auctionator's tabs, Wolf's
  panel). Your bags read as a seller's while the auction house is open too - with any bag addon - so a price 57% over
  its usual says sell, not wait.
- **Your auctions away from the auction house** drop the ones that have surely ended: their time ran out, or the
  auction house's letter about them (sold, expired, cancelled) was read. No more "undercut" on an auction long gone,
  and Today's third box shows what you picked up when nothing of yours is up.
- **Your buys and sales on the price chart** are a green **B** under the line and a red **S** over it, like a trading
  chart's signals, each pinned to its exact point; the letters of one buy (several sellers) are one mark. The old dots
  could show twice.
- **Gold and items mailed to your own characters stay in what you own on the way**, now read while you fill in the
  letter: the game could clear it before Wolf looked, and the gold dropped until the alt opened its mailbox.

## v0.65 - a calmer reload signal

- **The minimap button:** what's waiting is now a thin ring around the wolf, inside the button's own circle (green:
  newer prices, /reload; gold: a newer Wolf). The old dot spilled onto the buttons next to it.
- **When it says newer prices are waiting:** an hour and 20 minutes after the loaded ones were built (when the robot
  and the companion have both had their turn); after a /reload that brought the same prices, it waits half an hour
  before saying so again.
- **The prices companion 1.2.1:** one **Update now** (prices and Wolf together); a dot on the tray wolf (green all
  good, gold /reload in game, red it needs you) that turns green again right after your /reload; a click on the
  wolf opens its status window. Running the download again no longer shows the setup: it updates itself quietly
  and opens the status window.

## v0.64 - Wolf Lite for CurseForge

- **Wolf Lite** is the CurseForge build: prices in every tooltip, BUY NOW / FAIR / WAIT on the auction hover, the
  Market tab and your worth on Today - and a taste of the gold tools (each list's best few, then one line for the
  rest). The farm study isn't in it (two well-known spots stay as a sample), nor undercut alerts or the session
  tracker. Lite users' scans still share prices with the guild.
- **The full Wolf** comes with the prices companion, as before. If CurseForge or WowUp ever puts Lite over it, the
  companion puts the full one back within 15 minutes - nothing to switch off.

## v0.63 - farms for every character, Spots, a Today that fits you

- **Farms for all your characters:** Farm it shows every farm, each with its level - a level-1 bank alt no longer
  empties Solo or Today's Coming up. **For** (Farm it, on the right) picks one character: then only what its level
  can do.
- **Spots** (in place of Next week, whose calls stay on Today's Coming up): the open-world farms, with and without
  professions, by what an hour pays at today's prices - from the loot and spawn data first, then judged against the
  guides. Each says what pays, what it needs, and where it came from: the guides' spots the numbers back, and
  **Wolf's finds** the guides don't name (Desolace's Whirlwinds and Thousand Needles' Swirling Vortexes for
  Elemental Air at 32-37, Westfall's Dust Devils for Magic Dust at 18, Silithus' air elementals and Eastern
  Plaguelands' horrors for essences). Skinners see the skins counted in; others see "+12g with Skinning".
- **Solo dungeons say who solos them and how:** ZF's graveyard for mages, DM East's lashers, Maraudon for hunters
  and warlocks, the Ring of Law, DM North's mastiffs for skinners - your class in green.
- **Grays out of Drops:** vendor trash never ranks as a drop; gray vendor farms are Spots.
- **Flip it > Materials** shows all materials first; your professions' when you pick it.
- **Today:** the line of the last updates is now one bar of where the day's change came from (the prices, or
  you). Your movers: a bar behind each by its gold move, the day's ups and downs in the title. The third box fits
  how you play: **Your auctions** if you sell, **Picked up (24h)** with each item's move if you gather. Item names
  are one size everywhere: a long one ends in "...".

## v0.62 - what things really sell for, shopping verdicts, materials to buy

- **What sells, not what's listed:** the prices are listings, and on a thin market a listing can sit at 30g for
  weeks while what sells goes for 12g. Wolf now values items at what they sold for (the price robot compares the
  auction house hour by hour; your scans and your guild's too), never above the listing. A pattern or piece of gear
  no one's been seen buying counts at a careful share of its listing and says so ("listed 30g, no sale seen yet").
  Drops, Dungeons, Where to farm it and sessions all use it; Drops rows say "listed 30g · sells ~12g".
- **Shopping at the auction house:** hovering a listing reads as a buyer would - BUY NOW (under its usual by your
  Buy-below setting), FAIR, or WAIT - for that listing's own price, with what it usually goes for. Your own bags
  still say SELL / HOLD.
- **Flip it > Materials:** herbs, ore, cloth, leather, enchanting and elemental materials, each with today's
  price, a buy-below line, and BUY NOW / FAIR / WAIT; what your professions use first (or all).
- **What you paid:** from your auction house buys (the mail), or typed once on the item's page (Paid); shown on
  Materials and the item's page with how it stands now ("you paid ~1g 05s for 80 · now +12%").

## v0.61 - getting around, honest dungeons, your auctions in place

- **Back and Forward** by the search box, like a browser (the mouse's side buttons too): every page, section,
  Farm it mode and item you open is a step; their hover says where they go.
- **The search box doesn't jump:** what you type shows the items it finds right under it, with price and verdict;
  only picking one opens it.
- **Right-click the wolf by the minimap:** a session running (yours or one tracking itself) shows its card - where
  and what, the gold, gold an hour, its best loot - with Show on screen and Stop and save. Nothing running: Start a
  session.
- **Farm it:** the sections on one row, the mode's own choice on its own row below ("How you run it: Full clear ·
  Trash only · Solo"). A click on a dungeon opens its card: gold each a run and an hour, what a run is made of
  (coin, vendor loot, what sells, rare drops), its best loot, your own runs there.
- **Dungeon gold checked:** world greens no longer count (Maraudon had ~80g a run of them: 54 Brutish Gauntlets),
  loot from cMaNGOS's full tables, clear times at least a minute for every 5 mobs, and stacks past what the auction
  house buys count at a vendor. Maraudon: ~43g a run, ~8.6g each in a group (the guides: ~8g).
- **Skinning and gathering** in Where to farm it: items and gold an hour like drops, with what they need; only a
  profession one of your characters has can be the answer.
- **Your auctions where you look:** an item's page says "your 5 listed at 12g, undercut by 40s since 2 pm" (or the
  cheapest); Holdings has an "undercut" badge to My auctions; after a login, one line for listings undercut since
  the last prices.
- **Your buys and sales on the chart:** a green dot where you bought, gold where you sold, and under the mouse how
  many at what (from the auction house's mail).
- **Two lanes:** every build reaches the prices companion's friends at once; CurseForge gets a version when it's
  released there. Wolf no longer points to the companion, and a CurseForge user isn't told about a friend's newer
  build. The companion updates only when Wolf's own files change.
- Make gold's list box says "Filter this list...", apart from the search at the top.

## v0.60 - a test update (not on CurseForge)

- Only for testing the prices companion's updates: a new version number and a line in a spare file
  (Extra\Logic1.lua) that /wolf build shows. Nothing else changed; it came to companion users only.

## v0.59 - room to grow without a restart

- **Spare files:** six empty code files (Extra\Logic1-4, Extra\UI1-2) and two data files (Data\Extra1-2) in the
  TOC. The game reads its list of files only at launch, so new code goes into a spare one and the prices
  companion's update still comes in with a /reload. (This version adds them: it's the one that waits for a restart.)
- **/wolf build:** which build runs, and what the prices companion last put in (or what waits for a restart).
- **Prices companion 1.1.1:** setup run while it's by the clock closes the running one first (an older one that
  doesn't answer is closed for it) instead of failing; it waits for a restart only when Wolf's files or saved data
  change, not its description.

## v0.58 - Wolf updates itself

- **The prices companion (1.1) keeps Wolf up to date:** a new Wolf - a version or a fix - is swapped in while you
  play, checked against its fingerprint; the next /reload (the same one that loads new prices) loads it. Your prices
  and settings stay. A version with new files waits until the game is closed (the game reads its file list only at
  launch), and chat says so. Off in the companion's tray menu: "Keep Wolf updated".
- In game: "Wolf v0.59 is ready (the prices companion brought it): [Reload]", the minimap dot's menu loads it, and
  once it's in, one line with what's new.
- Release builds carry their commit (the TOC's X-Commit) and their version in the code, so a reload-loaded Wolf
  knows which it is.

## v0.57 - worth at a glance, solo dungeons, quiet alerts, farming tracked by itself

- **You > Holdings:** no ring to read. The total, then each part biggest first - its gold, its share (a bar of it
  behind the row) and its top items. **What it is** (herbs, ore, cloth, leather, enchanting, consumables, gear,
  recipes) is the new default; Where it is and How liquid stay. Click a part: just that in the table.
- **Dungeons > Solo:** the whole run's loot is yours, at a slower clear (smaller pulls), only dungeons well under
  your level; 3 to 7 levels under is marked HARD SOLO. The caveat says it plainly: for a geared class that holds big
  pulls (warrior, paladin, druid, warlock, mage).
- **Quiet alerts:** a small dot on the minimap button - green when newer prices are waiting, gold when a newer Wolf
  is out - and both in its right-click menu ([Load the fresh prices], [Get v...]). The chat line comes at a natural
  pause (opening the auction house or a mailbox), once an hour at most. A newer Wolf is said at login once, and once
  more three days on if you're still on the old one. Settings > Alerts: load fresh prices by itself when the
  auction house opens (off by default).
- **Farming tracked by itself:** your first gather or loot out of town starts a session quietly (nothing on screen);
  5 minutes without loot pauses it and those minutes don't count; 30 ends it. Saved in You > Sessions as where and
  what ("Felwood · herbs, 42 min") with one chat line; tiny ones aren't kept; your own session takes over. Settings >
  Alerts.

## v0.56 - honest drops, a cozier farm window

- **Drops lists real farms only.** World drops (epics any mob of a level can give, 1 in thousands) are gone from it:
  1,118 of its 1,706 entries were those. What's left is loot a mob is worth killing for.
- **Ranked by steady gold an hour:** each mob's coin, vendor loot and common trade drops, at how many you can kill an
  hour (its spawns and respawn, elites slower). Rare drops are counted apart ("+12g in rare drops"), never mixed in.
  Priciest or Per hour; rare spawns say so.
- **Dungeons per wing** (Dire Maul East/West/North, Stratholme Live/Undead, Lower/Upper Blackrock Spire, the four
  Scarlet Monastery wings): the steady gold of a run split five ways, rare drops apart.
- **Where to farm it, redesigned:** one answer first - the best way for you to get it, at your level - with its odds,
  gold an hour, spawns, solo or group; then a few other spots with odds bars; your own loot in one line. As tall as
  what it says. A world drop says so: any mob of the level, about 1 in N, and your level's best farm instead.
- The daily sources build reads cMaNGOS classic-db (GPL-3) too: spawns, respawns, coin and full loot tables.

## v0.55 - Drops and Dungeons

- **Farm it > Drops:** what mobs drop that sells for a gold or more - patterns, gear, rare reagents (the gathered
  staples stay in Materials) - each with the mob that drops it best, its zone, level and odds ("1 in 60"), and
  **rate unknown** for new Forever loot no one has counted yet (it still shows: being early is where it pays).
  Priciest first, or gold a kill. Tagged SOLO or GROUP (a dungeon or an elite). No world bosses, raids or
  battlegrounds; mobs well above your level sink. A price down 15% in a week says so: others found it.
- **Farm it > Dungeons:** every 5-man dungeon's average full clear (or the trash only) - its every mob, their loot
  tables and coin, from ForeverDB - priced with today's market (loot that can't be traded at what a vendor pays) and
  split five ways. The tooltip has what pays in it, the coin and a rough hour; run it with the session tracker on
  and your own gold an hour there replaces the guess. Click a dungeon: Drops, that dungeon only.
- Farm it's bar: Materials (their kind in a dropdown), Drops, Dungeons, Next week.
- The daily sources build (tools/sources/build.py) also writes Data/Dungeons.lua, and creatures carry their rank.

## v0.54 - small fixes

- **Calculator:** the item box suggests items as you type (the busiest first; Enter takes the top one). Buying and
  selling use today's price: when a newer price came since your last scan (the hourly prices, the Wolf network),
  your scan's listings are shifted to it before Wolf walks up them, and selling starts a copper under today's
  cheapest.
- **You:** the donut is a solid ring (no stripes or gaps), of your items only - where they are or how fast they
  sell. Your coins sit in the middle under the total of everything you own. Hover a slice: its gold and share show
  in the middle (no tooltip).
- **The folded tracker:** fold, pause and stop are one size and one look.
- **The logo:** the black wolf, brightened and its dark border trimmed, so it reads on the minimap.

## v0.53 - a new face

- **The logo is the game's own black wolf** (the Black Wolf mount icon), on the minimap button, in the window's
  header and in the addon list. Wolf ships no logo file of its own any more.
- **No banner over the window:** the header with the logo is the top of the window (it still drags it).

## v0.52 - Today about you, a cozier, lighter Wolf

- **Today is about you:** **Your movers** (what you own that moved with the last prices, and what it did in gold)
  and **While you were away** (what sold, what came back, what you bought since you last played, with the total
  sold) in place of Going up / Going down today. The market's gainers and losers stay on Market. The calendar shows
  the top three farms for next week (all of them in Farm it).
- **Market's home:** the value chart, and under it two lists, each on a switch: Top gainers / Top losers, and
  **Most traded** (where the most gold changes hands a day) / **Market Makers** (who lists the most).
- **Compact by default:** Wolf opens compact; Standard and Full screen are in Settings > Window size (the three
  buttons in the header are gone). Every page was checked at all three sizes and both text sizes: no text ends in
  "..." any more - long lines wrap, long verdicts take a third line.
- **The folded session tracker:** three short rows, about 160 wide; bigger pause and stop.
- **Lighter:** the old Sell page and the item window (unreachable since v0.42) and the hidden Radar list (worked out
  every hour, shown nowhere) are gone; the Wolf network's loot keeps 60 days and is looked up from an index; your
  node and chest log keeps the 300 you loot most; next week's calls are kept half an hour instead of worked out
  again on every price.

## v0.51 - the Calculator page, Raids and PvP, truer sources

- **Calculator**, its own page next to You: an item or none, how many, buying or selling, a price each. Buying an
  item walks up its listings; selling takes home what's left after the real cut. Beside it a **cheat sheet** of your
  last sums with running totals (buying, selling, net), kept between sessions: click a line to load it again, x to
  drop it, Wipe (click twice) to clear it. Item pages have a Calculator button.
- **Make gold is Flip it, Craft it, Farm it, Raids, PvP.** The Coming up page came apart: next week's best farms
  are Farm it's **Next week**; the raids' calls (how sure) are on **Raids**; **PvP** is new - the PvP kit studied
  like the raids (Forever's own sources first, each item says how sure), what to do around the battleground weeks
  (stock up the week before, sell into it) and the materials behind it. Today's calendar stays.
- **Today's calendar:** click an event for its page (a battleground week opens PvP, raid night Raids, the Faire
  its turn-ins); All of it shows four weeks.
- **Your best moves** add two rows: your listings someone undercut, and what to post tonight (what you hold that
  sells best in the next few hours).
- **How to learn it:** every craftable item's Craft it section says where its recipe is (a trainer, a vendor and
  where, a drop, Merchant's Favor) and its price on the auction house - or who of yours knows it.
- **Truer, shorter sources:** no chests or containers unless nothing else gives it; no vendors that aren't in the
  world; bosses and instance vendors say their instance; BoE gear says "World drop" first with Wowhead for the best
  rates; made items show only drops worth farming. Long lines wrap; hover a section for every line.
- **The session tracker, folded,** is small: the zone, the timer, the gold and gold an hour, with pause and stop
  on it. No "Session".
- **Fixed:** the craft window's last row ("Need it yourself?") sat lower than its label.

## v0.50 - Coming up, where everything comes from, the buy/sell calculator

- **Coming up** (Make gold, in place of Raid prep): this week's events (the Darkmoon Faire, a battleground's holiday
  week, the raids, the holidays), next week's best farms, what to hold or sell for the raids, the PvP kit in a
  battleground week, and Forever's content phases. Every call says how sure Wolf is - High from 75%, Medium from
  55%, Low below, the colour fading as it drops - from how often the same call was right on that item over its
  last 30 days (the hover shows the record). Calls under 40% aren't shown.
- **Today, redone:** a seven-day calendar on the left (click a day for what it pulls on; again for next week's
  farms) and one scrolling card on the right - your best asset first, then your best moves - in place of the three
  top cards. One chat line the day before an event.
- **Where everything comes from:** an item's page says where it's from - your loot, Wolf users' loot, mobs with
  their drop chance, nodes, skinning, vendors (your side), Merchant's Favor (Three Corners, the Crossroads),
  containers, quests, world drops - from ForeverDB and Wolf's own notes on Forever's new items. Every item that
  trades has a source. Crafted materials (Cured Rugged Hide, bars, bolts) say Craft it, with their timers: "needs
  Refined Deeprock Salt: every 3 days". The loot log now counts nodes and chests too, pooled over the Wolf network.
- **Buy/sell calculator** (the Market section's button): buying N walks up the listings - the total, the average,
  the dearest you'd pay; selling N takes home what's left after the auction house's real cut (read from your own
  sale letters) with the deposit, how fast yours sell, and what your N do to the price while they sit.
- **Smarter:** the vendor price floor ("a vendor sells it for 2s: never pay over that"), a propped-up price warning
  (a few listings by one seller holding it far over its usual), a PvP tag on what battlegrounds burn through, and
  farms that fit you (no skinning farm without a skinner, no mobs far over your level).
- **Craft it: Level it up** (the cheapest skill point first, from each recipe's colour) **and Worth learning**
  (recipes none of your characters know, for your professions, that profit and sell - with where to get each and
  how many crafts pay it back). Season of Discovery leftovers are gone from the recipes.
- **The bar:** Make gold and You keep their section bar in the same spot top left on every page.
- **A newer Wolf:** one chat line per new version, then quiet. Every Wolf network message carries its version, so
  the news gets round the guild.
- **Licence:** Wolf is now GPL v3, to carry ForeverDB's data. Credits in NOTICE and /wolf credits.

## v0.43 - search from anywhere, what you own live, where recipes come from

- **Search from any page:** a search box at the top of the window. The first letter takes you to Market and the
  typing goes on there. Wolf now always opens on Today.
- **What you own, live:** loot, mail, AH buys, crafts and gold show on Today and You (Holdings, the donut) as they
  happen. Listings on the auction house count in "Everything you own".
- **Picked up vs prices:** Today's "+12g with the last prices" is what the prices did, only; a second line says what
  you picked up (or spent) today. The first days, before a few updates are in, the line shows 14 days of what you
  hold and since yesterday comes from it.
- **Where a recipe comes from:** a craft's window says if the recipe is from a trainer, a merchant (name and zone,
  seen by you or a Wolf user in your guild or group) or a drop or quest, and whether it's on the auction house now and
  at what price. Click it for the recipe's Market page.
- **Market has its home back:** the Market tab opens on the overview (market mood, value listed, the week, top
  gainers and losers), and "< Market" on an item page goes back to it. The "I own" filter is "Owned".
- **Fixed:** a two-line verdict on an item page ran under When it sells. An item's Craft it section (its materials)
  shows again for anything craftable, not only recipes your characters know.

## v0.42 - Simple Wolf and the Wolf network

Wolf slimmed down for first-timers, tried out first in Wolf Lab.

- **Four tabs:** Today, Market, Make gold (Flip it, Craft it, Farm it, Raid prep) and You (Holdings, Sessions,
  Characters, Journal). Settings is behind the gear.
- **Today:** what everything you own is worth and what the last price update did to it ("+12g with the last
  prices"), since yesterday, a line of the last 24 updates; Your top 3; then In your bags, Going down today and
  Going up today, each scrolling.
- **Six verdicts everywhere:** BUY, SELL, HOLD, WAIT, CRAFT, FARM, one colour each. CASH OUT, HODL, APE IN and the
  rest only with Settings > Meme mode (now off to start).
- **Item pages read top to bottom:** the verdict and its reason first, one clean chart (7D / 30D / 90D), and beside
  it sections that fit the item - When it sells, Market, Price history, then Best crafts (it's made into things),
  Craft it (it's made: materials, cost, profit) and Where to farm (it's gathered). Watch, Wowhead and Share.
- **When it sells at a glance:** when to sell, when to buy, the busiest day and a 24-hour strip; the charts on
  request.
- **One freshness light:** "Prices 20 min old"; your scan and Blizzard's prices in its hover.
- **Where your gold sits:** a donut on You > Holdings - where it is, or how liquid. Click a slice for just that.
- **Session panel folds** to the gold and gold an hour.
- **A reminder** in chat when a newer Wolf or prices companion is out.
- **Gone:** the Pro chart, candles and averages, Market Makers, the stat cards, Search on AH, the second Wowhead and
  Where to farm entries in menus, Chart buttons in popups, the old item window. Long hold is in the Watch menu.
- **The Wolf network:** Wolf users in your guild and group share the prices that changed after a scan (taken at
  once, no /reload), what sold ("Wolf users sold 5 this week at ~20s" on the item page), farm rates per mob ("Wolf
  users: 0.33 a corpse") and watchlist deals (one chat line). A price far from what's known waits until a second
  user agrees. Settings > Exchange.

## v0.41 - when it sells: its price by the hour

- **Price by hour of the day** in When it sells: each hour's price against the item's usual, your clock, the
  priciest three hours in gold and the cheapest in blue, the hour it is now marked.
- **When to buy and post**, on its own line: "Cheapest 7p-10p (-4%): buy then · priciest 10a-1p (+5%): post just
  before 10a" - or that its price hardly moves through the day. The line above: when it sells most, the best day,
  the quietest hours.
- The price robot now keeps each item's price by the hour: the last 48 hours, and a running profile of every hour
  of the day (about two weeks each). It needs five looks at an hour before it shows it, so the price section fills
  in over the next few days.

## v0.40 - smarter sell or hold, Best crafts, Wowhead on the chart

- **Sell or hold reads history now.** In a weeks-old economy a steady climber always looked "higher than usual",
  so Wolf said sell. Now:
  - **Its climb:** a line through its daily prices. A new high where the line says it should be: HOLD ("On its
    climb, +15% a week for 20 days: let it ride"). Above even its climb: TRIM, sell a third, keep the rest. A climb
    that cracks (it fell, floods, stops selling): sell, as before.
  - **The raids ahead:** what the pre-raid list needs, what it's made of and what that's made of (Arcane Crystal ->
    Arcanite Bar -> the crafted raid gear). High before the raids: HOLD, sell into the run-up (Dec 5-8); in raid
    week: SELL into the demand.
  - **Endgame or leveling material:** in a young economy endgame materials (thorium, arcane crystals, runecloth,
    the high herbs) climb as more players reach 60 - sell a third, hold the rest; leveling materials fall as
    everyone levels past them - sell.
  - Each new rule is graded like the others (the price 5-9 days later) and switches itself off if it's wrong more
    often than right.
- **Best crafts** (was Best use): every finished product a material goes into, by what one of it brings or by the
  **best sellers** (what it's worth through the product times how many sell a day), with a Sold a day column.
  From an item's chart (Crafts when the row is tight) and from Where to farm.
- **Wowhead on the chart** where More was. The item popup showed nothing the Market page doesn't, so every item
  now opens on the Market page.

## v0.39 - where to farm

- **Raw mats** (Money page, was Farm): raw materials by what one farmer could sell of them a day. Click one for
  **Where to farm**: its price and how it sells, the spots for your level first (cloth from humanoids of the
  level with the thick camps named, leather from skinning beasts of the level, herbs and ore by zone with the
  skill they need, fire and earth elementals), your own numbers in each spot, the mobs you looted it from (per
  corpse, 5 corpses or more), and a Wowhead button. Click a spot or a mob for its Wowhead page.
- **Wolf learns your farming.** Every loot window is noted: the zone, what dropped, and the mob or node it came
  from (a skinned corpse isn't counted twice). Your time in a zone counts while you loot. Where to farm shows
  how many an hour you got there and your gold an hour, at today's prices.
- **Farm tips in chat** (Settings > Alerts, on): when a raw material for your level sells well (up 15%+ this
  week, 20+ sold a day) and you can get it (herbs, ore and leather only with the profession at its skill): one
  line with the zones and [Where to farm]. One tip in two hours at most, never in a dungeon, the same item not
  again for a day.
- **Wowhead links** to WoW Forever's pages (they were Classic's, which miss Forever's own items): a Wowhead button
  on the item window, Wowhead link in the right-click menu, Where to farm on a raw material's chart and on the
  overview's FARM IT card.
- The spots are how Classic hands materials out; Forever may differ, so what you loot yourself shows beside them.

## v0.38 - smarter lists, sharper charts, faster

- **Junk stays out.** Grey items, and white weapons, armor and odds and ends, no longer show in the Market list
  (All, Rising, Falling), the busiest list, the market mood or the most valuable listings. Search one by name, or
  watch or own it, and it's there.
- **TO THE MOON / RUG PULL need real sales.** A move counts only when the item sells: gear (the green items people
  list at random prices to test) needs 3+ listed, 4+ sales seen, about one sold every two days, and no more than
  double in a day; goods need 5+ listed and 3+ sold a day.
- **Charts:** crisp price labels that never run past the chart's edge or onto each other (at every text size), the
  high and low on small plates, no "-0".
- **Nothing cut short.** Long lines (the Market header, an item's tags, its sales line, the AH visit, When it
  sells) drop whole parts that don't fit instead of ending in "...". At the larger text sizes the side panel is a
  little wider and a material's name shrinks a point or two before it's ever cut. Tested at every size and look.
- **Faster.** Opening an item went from ~0.5 s to under 10 ms (the list no longer looks through all 7,000 items
  for the one you clicked, and draws once, not twice); the Market page ~1 s to ~10 ms; the watchlist ~0.3 s to a
  few ms. The sorted list, the market mood, your top 3 and the farm list are kept until something they're made of
  changes; new prices are read in the background a few ms a frame, and the list and overview redraw in separate
  frames. A millisecond test now times every page and job and fails anything over its budget.

## v0.37 - fix

- The "When it sells" button stayed on the screen after closing Wolf: it now belongs to the item's chart. The
  tests now look for any button left loose on the screen.

## v0.36 - watchlist groups, the AH visit, when it sells

- **Watchlist groups.** Watched items are grouped on the Market list's Watchlist: your own groups first (make,
  rename, remove them), the rest by kind (herbs, ore, consumables...). Click a group to fold it.
- **Watch materials.** An item's Watch button opens a menu: watch it, watch it with its materials (a group named
  after it), put it in a group, move it, remove it. The craft breakdown has a star on each material and Watch all.
- **Right-click** on the Market list opens that menu now; Settings > General can make it add/remove straight away
  again (off by default).
- **The Wolf tab at the auction house** (was Snipe): This visit - what you bought, posted and took off, each
  against its usual price, and the totals; Watchlist - your watched items as the live searches see them, with Buy
  on a deal; Deals - the snipe lists; Past visits - your last 30. One chat line when you walk away.
- **Watchlist deals, live.** While the auction house is open your watched items take turns in the live searches;
  one listed 15% or more under its usual price is said in chat with how many and [Buy them] (Settings > Alerts).
- **Buy under your price.** Posting: when some are listed under the price you're about to post at, a button buys
  them out first (stackable goods all at once; gear the cheapest, a click each).
- **When it sells.** On an item's chart: the last 48 hours hour by hour, the time of day it sells most (your clock)
  and the best day of the week, from the price robot's hourly looks. The hourly picture fills up over the next days.

## v0.35 - the breakdown beside the chart

- The craft breakdown shows on the item's page in every window size: beside the chart, or under it in the
  smallest window (where it used to take a click on More).
- The More window: solid, so the window under it no longer shows through its text; the breakdown gets the room
  it needs under the order book (or drops its last tips when there isn't any); wider, so material names fit;
  the line under the price is shorter and fits.

## v0.34 - the craft breakdown

- An item's page (click it in Futures, Market or anywhere) now has a **Craft breakdown** beside the chart for
  anything that's crafted - also when none of your characters knows the recipe (Flask of the Titans): each
  material with what it adds to one craft and its move this week; what one craft costs, what it sells for after
  the auction house's cut, the profit. Then what to do: worth crafting or not, which of your materials to hold
  (rising) or sell (falling), dips to buy, how many crafts your materials make, and the raid timing for raid
  consumables.

## v0.33 - the notes follow what's yours

- At login and /reload, chat starts with your portfolio and its change since last time (no more "The wolf"
  in front), then what moved in what you hold most and what you watch since you were last told: "Dreamfoil
  +12% · you hold 400 (+1,020g)", "Black Lotus -9% · on your watchlist, now 48g". Then the moves. Five lines at
  most. Nothing moved: your three biggest positions, steady, on the same line.
- After a scan of yours: "Fresh AH prices", what moved in yours - only if something did.
- A position is followed when it's one of your 8 biggest (50g or more); it's said when it moves 5% and 20g or
  more. Watched items: 8% or more.
- Futures > Key materials, Money lists, Snipe: the two lines of each row have more room (and grow with bigger
  text); stat cards stack their lines; the item page's price age sits clear of the price.

## v0.32 - tidy-up

- Futures > Key materials: "you hold" no longer runs into the 7-day change; the rows give bigger text room.
- Your top 3: each card's sentence gets two lines instead of being cut off.
- Charts: the axis numbers stay clear of the last-price tag, and the H / L marks of the dates.
- Market list: wider price and 24h columns (big prices and big moves fit).
- Shorter wording where it was cut off (market mood, "no one knows its recipe yet").
- /wolf curseforge: the link to the newest version.
- Behind the scenes: the tests now lay out every page, in both looks, at the smallest window and the largest text,
  and flag any text that runs into another or gets cut.

## v0.31 - Wolf, with a new face

- The addon is now just **Wolf**, with its own logo: in the header, the minimap button, the addon list and the
  prices companion. Nothing to redo: your settings, history and portfolio carry over (the folder is still
  WolfOfBootyBay), and /wolf works as before.

## v0.30 - mail to your bank alt, and the new prices companion

- Portfolio: what you mail to one of your own characters (a bank alt) stays in your net worth on the way, counted
  in that character's mail until it opens its mailbox. Gold in mailboxes and on the way counts too. Mail to anyone
  else leaves, as before.
- The prices companion is now a real Windows app: WolfPricesSetup.exe, a setup window, installs without admin
  rights, starts with Windows, uninstalls from Settings > Apps, updates itself. It never shows a notification
  (safe on stream). Installing it stops and removes the old script version.
- In game: when you open the auction house and the companion has newer prices waiting, chat says so with a
  [Load them] link. The API chip reads "API: new" then (click: load them). No companion yet: one line, once, on
  where to get it.

## v0.29 - on CurseForge

- The addon is on CurseForge: search "Wolf of Booty Bay" in the CurseForge app. Each new version goes there by
  itself; CurseForge checks every file before it shows up.
- Hourly prices come from the prices companion (Settings > About > Prices companion), whatever installed the
  addon. The hints no longer send you to WowUp.

## v0.28 - your faction's auction house only

- Blackwater, the neutral auction house, isn't followed any more: its prices arrive too late to act on (whoever is
  standing there snipes first). No switching to it, no AH TO AH deals, no "sell it at the other house", and the
  price robot no longer fetches it. At a neutral auctioneer Wolf of Booty Bay stays offline and says so once.
- Buying to hold for a rise (Futures, buy the dip) is unchanged: it's about your own house.

## v0.27 - clearer words, buy the dip

- Terminal cards: the label no longer runs into the gold; the gold is just the number.
- SLIDING is now DROPPING, CARRY IT is now AH TO AH (buy at one auction house, sell at the other).
- The wolf always says what it sees: no more "Still getting to know you" - its best guess from whatever is there
  (gatherer, crafter, trader, collector, saver), worked out in the background after login, plus what you're into.
- Futures: the construction tape sits on the title now, not across the page. WAIT is gone: moves read STEADY,
  NO RECIPE, NONE LISTED - and BUY THE DIP when something on the raid list (or a key material in several of its
  consumables) fell this week with the raids still ahead. HOLD (HODL) stays for what you hold.

## v0.26 - Futures: what raiders will need

- The Radar becomes Futures (still under construction): the pre-raid study as a ranked list of what raiders across
  every class are expected to use before the 9 December raids, against today's market.
- Consumables: 34 items ranked by how many raiders use how much (Major Mana first, Greater Fire Protection for
  Onyxia, the role elixirs, the new Natural flasks...), each with who uses it, how sure the study is, price and
  7-day change, what it's made of, and your move: craft it (a character of yours knows it), hold what you have
  for raid week, buy it while it's cheap, or watch it (no one makes the Natural flasks yet).
- Key materials beside it: what most of the list is made of (Dreamfoil goes into 12), with your move - hold what
  you gathered, sell in raid week, stock up if you craft with it, gather it if your profession picks it.
- Gear: the crafted pre-raid BiS pieces by how many specs want them (Dawn Armor: 8), and whether you can make them.
- The wolf's top 3 always keeps one raid move before the raids: hold your herbs, or the best raid craft you know.

## v0.25 - the Eye: the wolf knows what you've got

- The wolf works out what kind of player you are, with no questions: every character's professions and skill,
  what you hold everywhere, what you gather (all the time now, not only in sessions), what you bought and sold at
  the auction house, your watchlist. "The wolf sees" on the Terminal says it in one line.
- Your top 3 on the Terminal: moves about you, each with its reason in the hover - sell what's high (how many, at
  what), what's sliding, a big move on something you hold, a watched item under its usual price, what your own
  characters can craft from what you hold (a miner's ore into bars too), the best thing to gather for your
  professions, a flip your gold covers if you trade. Nothing you can't do: no craft no character of yours knows.
  Short of three, today's market moves fill in.
- In chat, rarely: once after login (when prices, bags and crafts are known) and after a real auction house visit,
  up to three moves, each once a day. Replaces the old recap, sell pings and market banners.
- No more pop-up alerts on screen, ever (the setting is gone).

## v0.24 - smoother, cleaner Terminal

- Search: every word you type is matched as a part of the name, in any order ("thor ore" finds Thorium Ore).
  Item names load quietly in the background after login and are kept, so a search finds them the first time.
- The Terminal list: category, subcategory and sort moved into the Filter popup; what's set shows as chips
  under the list's top row (× clears it), and the Filter button counts them. Column titles still sort.
- Ticker: no longer jumps back to the start when prices refresh; it stops under the mouse so an item is easy to
  click (Settings: "Keep the ticker moving under the mouse").
- Crafting no longer lags the window: a craft used to re-read every recipe and rebuild every profit; now only a
  real recipe change does, and bag changes wait until you stop crafting.
- To the moon / Rug pulls never come up empty: checked again once sales are known, and the looser list shows
  meanwhile.
- Farm it: what each sells for and how many sell a day, ranked by what one farmer could make (not the whole
  market's trade).
- Radar moved to the last tab, marked work in progress, with a construction sign.
- Classic look: the title banner's text sits in the middle of the banner.

## v0.23 - the classic auction house look

- New look, the default: the game's own auction house style everywhere. Windows and dialogs get the game's
  stone-and-gold dialog edge and its title banner, panels the gold tooltip edge, buttons are the game's red ones
  (gold label, white under the mouse), the pages are the game's tabs, inputs and check boxes the game's own, labels
  gold, the wolf in a round portrait, the red X to close. Square corners, the game's green and red.
- The dark terminal stays: Settings > General (and Basics) > Look > Dark terminal, after a reload.
- Each piece falls back to the dark look's own if this client lacks the game's version of it.

## v0.22 - Radar, Snipe, a cleaner chart

- Radar (new page, between Money and Portfolio): demand forming, from the market itself. Sales speeding up (the
  last 3 days against the week before) while the price holds and supply doesn't pile up - Early before the price
  moves, Moving, Late; Chains: what a rising craft is made of (every recipe of the game) while its own price
  hasn't moved; Cooling: what's slowing down. The next announced event on top (raids open 12/9: consumables
  usually climb before). Early calls are written down and graded 5-9 days later (its record in the header).
  The price robot now ships what sold each day for the last two weeks (a day's worth each, days watched under
  6 hours left out) - the Radar needs a few days of them.
- Snipe: the auction house tab is Snipe now (inside the auction house with Auctionator's tab library, beside it
  without). After a scan: Underpriced now (fresh prices under their real price less the deal margin, not being
  dumped or pushed up, gear and what hardly sells left out unless a vendor pays more; over 80% off says "check the
  listing"), each Safe / Good / Gamble with why, and Buy (the cheap ones of a fresh order book, up to two days of
  sales; the server's price, your click). Often underpriced: items whose deep dips came back most times (from the
  daily learning). Re-check searches both lists again without a full scan; To Auctionator.
- Chart (simple): 7D / 30D / 90D, one smooth line with a soft glow and finer fill, its high and low marked, a dot
  following the mouse, no vertical lines or dashed last-price line. Pro chart unchanged.
- Dates the American way everywhere: 11/25/26, 11/25 3 pm.
- Price card: 7 days, 30 days and vs usual on their own lines (no more "..."), one record under them.
- Money and Craft for profit: the lists made ahead (Craft for profit now too) take half the frame time (2 ms);
  only a page waiting for its list gets the full share.
- Session gold an hour: from 10 minutes in (a lucky first minute made it huge); its hover shows the rate without
  your single best find.

## v0.21.1 - tooltip under Auctionator's

- Our tooltip lines sit right under Auctionator's (Vendor / Auction / Disenchant), above other addons' lines (bag
  counts, drop sources): "Wolf API  8g 05s  1h", then what to do (CASH OUT, HODL...) with today's move, then a
  craft's profit or what it disenchants for. Moved only when it's safe (Auctionator's lines found, no icons in the
  lines that move down); otherwise at the bottom as before.
- No more "Best use" line in tooltips (the Best use button on an item's page stays).

## v0.21 - the prices companion, tidier sessions

- Wolf prices companion (companion/, Windows): a tray app. Every 15 minutes it reads a small note of when the
  newest prices are from (releases/latest/download/latest.json) and, when they're newer than the addon's, downloads
  the price file into the addon folder and says so ("/reload to load them"); its hover shows what the game has
  loaded (from the addon's saved data) and what's ready. Finds World of Warcraft by itself (else asks once),
  offers to start with Windows, one copy at a time, a log in %APPDATA%\WolfPrices. Every release now carries
  Feed.lua, latest.json and WolfPrices.zip. Settings > About > Prices companion links it.
- Tooltips say where our price is from and how old: "8g · API 1h", "· your scan 12m", "· Auctionator 2d" - so it
  can't be taken for Auctionator's own line. A saved Blizzard price read back after a /reload still says API.
- TO THE MOON: a jump with what's listed thinned out (the cheap ones bought to be relisted) is tagged "pushed up?",
  and its banner says it may not hold.
- Money: deals are worked out in the background a minute after login (never in a fight), disenchant deals too, so
  the page isn't blank when opened; while looking it says "Finding deals... 40%".
- Sessions: an opened session shows Qty, Then, Now and Change (what the stack gained or lost since it was found);
  right-click a session to rename or delete it (asked first). Questions can take a typed answer (UI.Confirm input).

## v0.20.1 - fixes from the first in-game pass

- Portfolio: clicking a group's header didn't close it (the click called a function defined further down the
  file: an error, quietly). Fixed; the load test clicks a header.
- The right-click menu's two frames had lost their `local` in v0.17.4 and were globals named `menu` and
  `menuBlock` (a name another addon could use). Local again. The static audit now fails on a name read as a
  global that its own file declares as a local, and on any global written but the saved data and slash commands.
- The ticker tape keeps moving under the mouse.

## v0.20 - one price everywhere

- The session panel valued loot after the auction house's 5% cut (or at a vendor's price when that was higher),
  while tooltips and the Portfolio show the market price: the same item read two ways. Now every place uses the
  market price; a vendor's only when the auction house has none, and an item with no price anywhere says so
  ("2 items have no price yet") instead of counting as nothing.
- The price is the newest one known: your scans and the Blizzard API, and now Auctionator's too when its day is
  newer than ours (it used to count only when we had nothing).
- Where a price is from, in the same words everywhere: Shift on a tooltip and a hover on a session row say
  "Blizzard API, 3:05 pm (1h ago)", "your AH scan", "Auctionator scan" or "saved prices".
- Session panel: scroll with the mouse wheel (a thin bar shows there's more), drag the corner for 3 to 14 rows
  (remembered), hover a row for worth each when found and now, click it for the item; the newest loot shows
  as "+3 Thorium Ore" for a few seconds and lights up in the list.
- Settings > Chat commands: every /wolf command and what it does (the rare way: all have a button somewhere).
  /wolf help prints the same list.

## v0.19 - a pickier engine, a calmer item page

Engine (the broker's checks):
- Every flip is replayed on the item's price history (its own, else its kind's): did a dip this deep come back
  within 3 days? Across the market only 30% did (3,146 of 10,450), so flips of kinds where it mostly didn't are
  no longer shown. Flips also need 2+ sales a day seen for a day or more, sell at the lower of the fair price and
  the recent average, and no more than two days of sales are suggested.
- New checks: pushed up (a jump with the cheap ones bought out: a reset) and dumped (a pile of new listings with
  the price falling). Neither is shown as a deal or a buy.
- Carries need sales seen at the other house; disenchant deals value the materials at their average when that's
  lower (a spike doesn't count), skip materials that hardly sell and need 20% over the price.
- Every deal shows its worst case (what you'd lose if it doesn't sell and goes at its 30-day low, or to a vendor)
  and its record ("worked 9/11").
- Buying: a cheap price on an item whose dips kept falling, or that is still sliding, says WAIT (was BUY): on the
  test prices, 1,726 of 3,000 buy calls became 47.
- Sell yours: a lone lot or two far under the next price is treated as bait: list at the real wall instead.

Screens:
- Item page: under the chart, Market (healthy / thin / stagnant / flooded / pushed up / dumped, sales a day, days
  to sell out), Price (where it's going, 7 and 30 days, its record) and The call (what to do, how sure, its
  record), with Long hold, Share and Recipe on it. Price alerts and the order book are gone; the materials of a
  craft stay on the right.
- Portfolio: holdings in groups (Materials, Crafted, BoE gear, Other) with count, worth and share; click to open
  or close (remembered).
- Sessions: click a past session for what you found: how many, worth each then and now, gold looted. Prices when
  found are kept from this update on.
- Money: the empty Cash out now / Worth crafting columns (left over from an old view) are gone.
- Craft for profit: no "recipe needed" on every line; the ones you know say so.
- Signal badges shrink their text to fit (DIAMOND HANDS no longer spills out).

## v0.18 - fresher Blizzard prices, honest messages

- The price robot kept the newest 12 releases by a date that is the same for every hourly build, so it deleted
  new releases at random, often the one it had just made: WowUp never saw those prices. Fixed (by publish time).
- The robot looks at Blizzard every 15 minutes and publishes only when Blizzard has refreshed its data (about
  hourly). GitHub often ran the hourly check 1-2 hours late; now a late run costs minutes.
- No more reload reminder: the addon can't see what's been downloaded until a reload, so it was guessing.
  After a login or /reload, one chat line: "New prices loaded: Blizzard, 3:05 pm", or, when newer ones could
  exist, "Same prices as last time". The API chip shows the time of your prices (yellow past two hours).
- The prices last loaded are kept in the saved data (for the coming companion app).

## v0.17.4 - right-click menu

- Right-clicking the minimap button only offers Start a session, or Stop the session while one runs. The page
  links are gone (a left-click opens the window); pause is on the session panel and /wolf farm pause.

## v0.17.3 - names, not tickers

- Items go by their names again everywhere: the TO THE MOON / RUG PULLS lists, the market list, the item page,
  the tooltip, the craft window, shared tips, the login recap and sell pings. The $THOR-style tickers stay on the
  scrolling tape at the top, as decoration.
- A small 7-day trend line beside each item in the two mover lists and in Portfolio holdings, green or red by
  the week's move.

## v0.17.2 - minimap button

- Click: open / close the window. Right-click: the session tracker menu (start, pause, stop, its worth so far).
  The same on broker bars.

## v0.17.1 - Terminal fixes

- Today's 3 moves: the texts were drawn under the card's own background (only the icon showed); empty slots
  showed a red "?" icon. The card is its own background now, an empty slot has no icon, and a slot without a
  carry, flip or farm move takes the best craft, buy-to-disenchant or vendor deal.
- Market Makers: no list of its own; the top sellers by gold listed are in the hover of the Listed value card.
  The two mover lists get the room back and show the ticker and the name again.

## v0.17 - performance pass

Measured in the fake WoW with real prices (tools/test), longest single frame of each piece of work at login:
- TO THE MOON / RUG PULL check: 192 ms -> 3.5 ms. The biggest movers are worked out once per market build, in
  the background (M.PrepareMovers: cheap tests first, the costly real-market check only until 40 are found each
  way), not on every redraw of the Terminal and the tape.
- Blizzard prices: read lazily. One quick pass keeps each item's text; an item is decoded when asked for and
  forgotten when nothing holds it; daily lows only when a chart asks. Was ~100 ms in one frame and ~7 MB parsed;
  the take into history reads them a little each frame.
- Background work gets 4 ms of each frame (2 in a fight), down from 8: loading in stays smooth. Market build's
  worst frame 23 -> 9.5 ms.
- The scorecard's daily calls are written down a little each frame; the "its kind" learning starts 2 minutes
  after login and never in a fight.
- Disenchant values: weapon/armor told without asking the server; only items the game already has are looked
  at (no flood of item requests when Make gold opens).
- Delayed tasks report what they cost in /wolf perf.
- Memory after login: 26.9 MB -> 23.7 MB (and far less garbage while loading in).

## v0.16.2 - Sessions on its own

- Sessions is a tab of its own (Terminal, Money, Portfolio, Sessions); Portfolio's Sessions view is gone.
- The minimap button: a click opens the menu (start, pause or stop a session - with its worth so far - open or
  close the window, the pages); a right-click opens or closes the window right away. The same for broker bars.
- /wolf sessions opens it; /wolf farm still starts and stops one.

## v0.16.1 - fixes from the game

- Fixed: Craft for profit and disenchant values threw errors ("Craft.lua:545: attempt to call a nil value"):
  WoW Forever has no global GetItemInfo / GetItemInfoInstant, only C_Item's. Every call goes through
  FT.GetItemInfo / FT.GetItemInfoInstant now. The same fix makes the "its kind" learning (herbs, ore...) work in
  game: it quietly never did. The fake WoW the tests run in has only the C_Item ones too now.
- Terminal lists (TO THE MOON / RUG PULLS / Market Makers): the ticker in place of the name (the name is in the
  hover), one-unit prices ("20s"), whole-number changes, columns that grow with the text size; nothing past the
  box's edge.
- A list's "nothing here" text stays inside a narrow list (wrapped).

## v0.16 - Blizzard prices fixed, Craft for profit for every profession

- Fixed: Blizzard's prices didn't load when the game's region id or realm wasn't one the feed knew. The house is
  now found by: Settings > Basics > Realm type (new, Auto by default), the realm's name, its id, Auctionator's
  name for its price list ("PvP Alliance"), and last the one house of your side the feed carries. A region id the
  feed doesn't know falls back to the only region in it.
- When they still can't load: the API chip says why (and opens Settings), and one chat line at login.
- API chip: how old the prices are and when they were taken, how old this copy is; the status bar shows both
  ages (Blizzard API, your AH scan), the one in use green.
- Craft for profit: every profession's recipes whoever knows them, the best of selling the product or
  disenchanting it (CRAFT + DE, with the enchanting skill it needs); products whose sales aren't watched yet count
  at half, tagged. A profession picker and Every recipe / Ones you know. Your crafters' professions and skills on
  the line above (read at each character's login).

## v0.15.1 - our own branding

- A wolf for the minimap button, the header, item windows and the AddOns list (was the original's gold coin).
- Every on-screen trace of ForeverTrading gone (the Credits button and link, the welcome note, the AddOns-list
  notes and author); the original's credit stays in NOTICE and LICENSE in the addon's folder, and /wolf credits.
- Guild price sharing and version news on our own addon channels (the old ones were the original addon's).

## v0.15 - sessions and a scorecard

- Sessions: start from the minimap button's right-click menu (or Portfolio > Sessions, /wolf farm). Counts your
  own loot lines (loot, items pushed into your bags, gold looted; not mail, trades, auction buys or crafts), valued
  at today's prices (AH after its cut, else a vendor). A small movable panel: time, worth, gold an hour, the best
  loot; pause, stop. AFK pauses it; a /reload or relog keeps it (time logged out doesn't count). Portfolio >
  Sessions lists your runs by gold an hour, the loot on hover.
- Minimap (and broker) right-click: a menu - start/pause/stop a session, the pages, settings.
- Scorecard: every day the calls on what you own, your watchlist and the busiest 400 markets are written down
  with their price, and graded 5-9 days later (sold before a drop, held through a rise, waited for a dip that came
  back...). A rule's record sets how sure its calls are and shows on the item ("Likely, right 7 of 10"); an
  optional rule under 35% over 10+ calls switches off. Market history seeds the first records.
- Market recap at login; Good day to sell pings (once a day per item, 3 at most); Share (a line for guild chat,
  sent by you); To Auctionator (Make gold deals, a craft's materials) as an Auctionator shopping list; This week on
  the Terminal (kinds whose items peak on the same weekday).

## v0.14 - disenchanting

- Classic's disenchant odds (greens by item level: dust, essence, a shard; blues: a shard, Nexus Crystal at
  56+; purples: Nexus Crystal), weapons giving more essence than armor. Forever's may differ.
- Value of disenchanting an item: its materials at auction house prices after the cut, when the likely ones are
  priced.
- Gear tooltips: "Disenchant it: ~1.2g (sells for 40s)" or "Sell it: 2.1g beats disenchanting (~1.2g)".
- Make gold: DE IT deals, gear listed under what it breaks into (15%+ profit), for the best enchanting skill
  among your characters (read at login); the odds on hover.

## v0.13 - Craft for profit

- Money > Craft for profit: every recipe (known and not) whose product sells every day (3+ sales seen, 1+ a day),
  by profit x crafts a day (up to 20; cooldown crafts like Mooncloth and transmutes once every few days). Worked
  out in the background, kept until new prices. "Ones you know" filter; recipes you don't know say so.
- Craft window: every material (AH, vendor or crafted yourself), cost, sells for, profit, and crafting vs buying
  it ready-made.
- Make gold rows in plain words: buy for X, sell for Y, +Z each, how many, how fast it sells ("sells in ~2 days",
  "slow: ~9 days"), what it costs against your gold (over a third: yellow; more than you have: red, and last).
- The audit fails on lowercase globals (a local used before it's declared).

## v0.12 - tickers

- Ticker symbols for every item ($THOR, $ACRY, $RUGG...), made from the name; on the tape, the Terminal's lists, the
  item's title and its tooltip.
- The tape: your watchlist, then what you own (most valuable first), then the day's movers.
- Terminal overview: Today's 3 moves (best carry, flip and farm, with the gold each should make) and Your
  portfolio (worth and today's change) in place of Last scan.

## v0.11 - simpler: an extension of Auctionator

- Header: AH and API chips (your last scan, Auctionator's included; Blizzard's hourly prices) in place of
  "AH: offline"; the one in use lit, old ones yellow. AH click: take Auctionator's last scan again; right-click:
  the game's AH window (when it's hidden). API click when newer prices are out: /reload.
- Auctionator's last scan (AUCTIONATOR_SAVEDVARS.TimeOfLastBrowseScan + its price database) is taken at login when
  it's newer than what we have.
- Cut what Auctionator does: the Sell tab (posting, My auctions), Full scan, My items, Exchange (off by default).
- Money: Make gold (carry, flip, vendor in one ranked list) and Farm. Portfolio: Holdings, Sell yours, Characters,
  Journal. The old links (What's new, the tour) lead to the new places.
- Signals in plain words ("Higher than usual (+20%), and jumps like this fade fast: sell now") with Sure / Likely /
  Guess; the numbers behind them on a hover of the badge.
- Tooltips: two lines (signal and price; craft profit, best use or disenchant value), Shift for more. Cached
  10 seconds per item, nothing worked out in combat, no redraw of the tooltip: bag addons aren't slowed.
- Best use counts only products that really sell (3+ sales seen, one a day or more) first; others are marked.
- Settings: Basics first, the rest behind Show all settings. The last page you used opens next time.
- A shorter tour.

## v0.10 - bug pass

- Fixed: Money > Sell yours and Farm Board weren't shown or hidden by the view switch (their frames were looked up
  before they were declared, so the switch never found them).
- Biggest movers (Terminal lists, banners) count only real markets: 3+ sold a day from 5+ known sales, 1g+ a day
  changing hands, 5+ listed, and yesterday's price in line with the week before (no "down 85%" from one
  overpriced day, no "up 300%" on a 4-silver item).
- A note in chat when the original ForeverTrading is also turned on (both would scan and fill tooltips).
- tools/test: a static audit and a load test that runs the whole addon in a fake WoW.

## v0.9 - quiet alerts

- No pop-ups by default: price alerts, TO THE MOON / RUG PULL and WHALE ALERT go to chat, the banners of one
  scan grouped into one line per kind. Settings > Alerts > Pop-up alerts brings the pop-ups (and their sound) back.

## v0.8 - signals that learn

- Each item's own record, from up to 60 days of daily prices: after a jump (10%+ over its 14-day average), did it
  still hold 95% of it 5-9 days later; after a dip, was it back within 3% of the average; which weekday closes
  highest. Shrunk toward a cautious guess while cases are few.
- Its kind's record (item class and subclass: herbs, ore, cloth, potions...), worked out once a day in the
  background over every item, stands in until the item has 3 cases of its own (30+ cases for the kind).
- Sell: jumps that hold -> HODL; jumps that fade -> CASH OUT; its best weekday 1-3 days away and 5%+ higher ->
  HOLD till then. Low: dips that come back -> wait; dips that don't -> no point waiting. Buy: dips that come back
  -> APE IN, dips that don't -> careful.
- Long hold: mark an item on its chart; it says HODL until you unmark it.
- The item's glance line shows what it learned (jumps held, best day).

## v0.7 - hold what's climbing

- The sell signal tells a jump from a climb. Climbing for weeks (this week's average 5%+ over the two weeks
  before, up 15%+ in 30 days, higher lows) and still selling: HODL (DIAMOND HANDS in meme mode). Stretched far
  above its average (3x the sell threshold, or RSI 80+): SELL HALF. The climb cracking (fell since the last
  check, under its fair price, flooded, more sellers, hardly selling): CASH OUT.
- Settings > Signals > Hold what's climbing turns it off (back to selling anything above average).

## v0.6 - Best use of a material

- Every crafting recipe of WoW Forever (2,302, from the Blizzard API's `static-forever-us` professions) ships in
  `Data/Recipes.lua`; a weekly workflow keeps it current.
- Best use: every recipe a material goes into, ranked by what one of it brings (the product's price minus the
  other materials, per one), against selling it as it is; recipes your characters know are marked.
- Opens from a Farm Board row (click), the Best use button on an item's chart, and a line in a material's tooltip.

## v0.5 - batch 4: the meme layer

- TO THE MOON / RUG PULL banners: something you own or watch up or down 30%+ in a day, plus the market's single
  biggest move each way; once a day per item.
- Market Makers on the Terminal: the 20 sellers with the most gold listed, from your last Full scan (the Blizzard
  feed has no seller names). Click one to open their biggest item.
- WHALE ALERT: one seller holding half or more of an item you own or watch (50g+ of it); the item's glance line
  names the whale.
- APE IN on the strongest buys. Settings > Alerts > Meme mode turns it all off.

## v0.4 - batch 3: money and portfolio

- The Money tab: Carry it (between your faction's auction house and Blackwater, the other house's prices from the
  price feed when you haven't been there), Flip it, Vendor it, Sell yours (each thing you own: vendor, this house or
  the other, how many at a time), the Farm Board, and Signals. The best move right now sits under the title.
- Farm Board: ore, herbs, leather, cloth, elemental and gems ranked by price x how many sell a day, with the week's
  move; right-click for a Wowhead link.
- Portfolio > Characters: gold, items, total and when the bank and mailbox were last seen, for every character;
  out-of-date ones named at the top.

## v0.3 - batch 2: slim and readable

- Four tabs: Terminal, Money, Portfolio, Sell. The Craft tab is off by default (Settings > General > Craft tab).
- Simple view (on by default): each item shows Normal price, 7-day low, Listed and Sells a day; what to do gets
  the big card with hype, how fast it sells and vs normal price in one line; no indicators card.
- Simple chart: one line, green when it went up over the period, red when down, with the room of both charts.
  "Pro chart" brings back candles, the averages and the second chart.
- Shorter texts in the tour and on the Money page; the header says Wolf of Booty Bay.

## v0.2 - batch 1: data and freshness

- Signals count only the days the market was really seen: the feed's real days plus the days Auctionator scanned
  (your old Auctionator history counts from the start).
- The feed keeps 90 days and ships 30; its record is saved in the repository's feed-history branch every run.
- Status bar: Blizzard vs Your scan, the newer one in green, Blizzard in yellow once newer prices are likely out.
- A chat reminder, at most hourly and never in combat, when newer prices are likely out: /reload.
- A note in chat when Auctionator's scan was taken: no need to scan twice.
- Full scan runs Auctionator's scan when it is installed, so one scan feeds both (Settings > Sources).
- A merged change is released at once, not at the next hourly run.

## v0.1 - the price feed

- Every release now carries the prices of every WoW Forever auction house, built hourly from Blizzard's own
  auction data: lowest price, listed, sold over the last 7 days, daily lows. Prices before your first scan,
  charts for the days you didn't scan, and "sells ~N a day" from a whole week of watching. Settings > Sources.
- Releases are published hourly (version 0.1.<date and time>), so WowUp keeps the prices fresh.

## v0.1.0

First version, built on ForeverTrading 1.1.4 by thewoolfi.

- New name, its own saved data and the `/wolf` commands. ForeverTrading's data isn't carried over: run a
  full scan, and Auctionator's history fills the charts.
- Easier to read: the game's own wide font by default, a Text size setting, window scale up to 150%.
- Plain English: trader terms (RSI, liquidity, volatility, moving averages, fair price) swapped for plain
  words, and the signals read CASH OUT / BUY DIP / HODL / FLIP IT. Settings > General > Words switches back.
- Removed: the Russian translation, the light and classic styles, the Mastercraft link.
- The price exchange still works with ForeverTrading users.
