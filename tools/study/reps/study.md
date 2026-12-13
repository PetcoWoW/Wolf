# Merchant's Favor and the supply camps: the study

For review before anything is built. Prices: Normal Horde (114, Durotar Supply and Logistics) and PvP Alliance (110, Azeroth Commerce Authority), robot feed of 2026-12-13 01:30 UTC. Each item's price is what it really sold for over 7 days (3+ sales), else the cheapest listing. Vendor materials left out.

Sources: wow-professions.com (recipe tables, Favor costs, read 2026-12-13), ForeverDB 2026-12-12 (the game's own items, vendors, standings and quest reputation), Wolf's Data/Recipes.lua (what recipes make), Icy Veins (writ drops, Nov 19 2026), warcraft.wiki.gg (rewards, Oct 20 2026). No gold or boost sellers.

## 1. How Favor and reputation work (game data checked)

- **Favor comes from crates only.** Fill a Waylaid Crate with one bundle, hand it in: Apprentice 5 / Journeyman 10 / Expert 15 / Artisan 20 Favor, double for crafted-goods crates (Fabrics, Ingots, Parts). First crate ever: Shipping Label, +50 Favor. Favor is per character.
- **Crates give no reputation.** In the game data only four things give camp reputation:
  - Shipping Label (once): 2,000.
  - Craftsman's Writs: 150 different writs per side, 45 give 75, 60 give 125, 45 give 200. Each one starts a quest to deliver one crafted item (Azure Silk Hood, Big Bronze Bomb, Wicked Leather Bracers...). Each writ can be done once a day (Icy Veins). wow-professions says 175/225/300 and "once ever": the game data says otherwise.
  - Crate Return with a Forged Delivery Receipt (15 Favor, Friendly): an empty crate becomes 50 reputation. No limit.
  - "You're Hired!" and "Special Deliveries" (once each) exist in the game; their reputation (3,000 and 4,000) is from wow-professions only.
- **Writs trade.** Both the opened writs (Craftsman's Writ: X) and the items they ask for are on the auction house, all 150 at both houses.
- **Recipes bind on pickup**, and so does almost everything they make. What reaches the auction house is in section 5.

## 2. What a Merchant's Favor costs

**Normal Horde**: buying an empty crate plus its cheapest bundle costs **4s 77c per Favor** at best. Every crate sits within a few copper of that, so the market has already priced crates to the Favor they give.

| Crate | Favor | Empty crate | Cheapest bundle | Per Favor (buy crate) | Per Favor (crate dropped) |
| --- | --- | --- | --- | --- | --- |
| Earthly Expert Herbs | 15 | 9s 77c | 61s 83c | 4s 77c | 4s 12c |
| Expert Textiles | 15 | 16s 55c | 57s 88c | 4s 96c | 3s 86c |
| Journeyman Herbs | 10 | 41s 73c | 7s 94c | 4s 97c | 79c |
| Journeyman Ingots | 20 | 41s 53c | 58s 53c | 5s 00c | 2s 93c |
| Expert Parts | 30 | 50s 08c | 1g 01s | 5s 06c | 3s 39c |
| Journeyman Textiles | 10 | 26s 48c | 24s 67c | 5s 11c | 2s 47c |
| Expert Fabrics | 30 | 1g 22s | 30s 48c | 5s 11c | 1s 02c |
| Apprentice Ingots | 10 | 27s 31c | 24s 10c | 5s 14c | 2s 41c |

**PvP Alliance**: buying an empty crate plus its cheapest bundle costs **4s 73c per Favor** at best. Every crate sits within a few copper of that, so the market has already priced crates to the Favor they give.

| Crate | Favor | Empty crate | Cheapest bundle | Per Favor (buy crate) | Per Favor (crate dropped) |
| --- | --- | --- | --- | --- | --- |
| Journeyman Herbs | 10 | 36s 18c | 11s 14c | 4s 73c | 1s 11c |
| Expert Parts | 30 | 55s 29c | 89s 22c | 4s 82c | 2s 97c |
| Expert Fabrics | 30 | 1g 09s | 38s 04c | 4s 90c | 1s 27c |
| Earthly Expert Herbs | 15 | 2s 86c | 71s 49c | 4s 96c | 4s 77c |
| Journeyman Parts | 20 | 57s 10c | 42s 80c | 5s 00c | 2s 14c |
| Expert Ingots | 30 | 10s 43c | 1g 40s | 5s 03c | 4s 68c |
| Artisan Fabrics | 40 | 1g 78s | 25s 17c | 5s 09c | 63c |
| Artisan Ingots | 40 | 4s 10c | 2g 00s | 5s 12c | 5s 02c |

A crate that drops for you is the cheap Favor: Journeyman Herbs is about 1s per Favor to fill. Selling dropped crates you won't fill returns roughly the same as filling them, since crates trade at the Favor rate.

## 3. What camp reputation costs

**Normal Horde**: a receipt turn-in costs 1s 44c per reputation (15 Favor plus the cheapest empty crate). Buying a writ and its item costs 46c per reputation at the cheapest, 1s 05c in the middle. 109 writs beat the receipt; done once each they give 13,525 reputation a day.

| Standing | Reputation after the Shipping Label | Cheapest writs first | Receipts only |
| --- | --- | --- | --- |
| Friendly | 1,000 | 7g 71s (1 day) | 14g 35s |
| Honored | 7,000 | 56g 68s (1 day) | 100g 45s |
| Revered | 19,000 | 171g 64s (2 days) | 272g 65s |
| Exalted | 40,000 | 377g 11s (3 days) | 574g 00s |

Cheapest writs right now (writ + item, per reputation):

| Writ asks for | Rep | Item | Made yourself | Writ | Writs sold a day | Per rep |
| --- | --- | --- | --- | --- | --- | --- |
| Gnomish Universal Remote | 75 | 81s 09c | 21s 95c | 12s 57c | 20.0 | 46c |
| Craftsman's Monocle | 125 | 82s 89c | 38s 26c | 22s 89c | 38.0 | 49c |
| Minor Recombobulator | 75 | 78s 58c | 28s 69c | 11s 11c | 25.0 | 53c |
| Comfortable Leather Hat | 125 | 1g 02s | 57s 50c | 15s 95c | 32.4 | 59c |
| Steel Weapon Chain | 125 | 1g 91s | 68s 07c | 9s 55c | 16.6 | 62c |
| Moonsteel Broadsword | 125 | 2g 26s | 86s 86c | 4s 30c | 14.6 | 73c |
| Orange Martial Shirt | 125 | 1g 23s | 77s 96c | 15s 69c | 20.9 | 75c |
| Frostsaber Boots | 200 | 2g 47s | 1g 43s | 6s 17c | 22.3 | 75c |
| Green Lens | 200 | 1g 87s | 1g 32s | 17s 47c | 28.7 | 75c |
| Pearl-handled Dagger | 75 | 57s 99c | 22s 63c | 34s 25c | 21.0 | 76c |
| Advanced Target Dummy | 125 | 57s 63c | 38s 57c | 56s 55c | 30.4 | 76c |
| Fire Protection Potion | 125 | 30s 03c | 21s 73c | 73s 77c | 26.0 | 76c |

**PvP Alliance**: a receipt turn-in costs 1s 42c per reputation (15 Favor plus the cheapest empty crate). Buying a writ and its item costs 39c per reputation at the cheapest, 87c in the middle. 115 writs beat the receipt; done once each they give 14,150 reputation a day.

| Standing | Reputation after the Shipping Label | Cheapest writs first | Receipts only |
| --- | --- | --- | --- |
| Friendly | 1,000 | 5g 68s (1 day) | 14g 24s |
| Honored | 7,000 | 50g 51s (1 day) | 99g 68s |
| Revered | 19,000 | 157g 05s (2 days) | 270g 56s |
| Exalted | 40,000 | 340g 01s (3 days) | 569g 60s |

Cheapest writs right now (writ + item, per reputation):

| Writ asks for | Rep | Item | Made yourself | Writ | Writs sold a day | Per rep |
| --- | --- | --- | --- | --- | --- | --- |
| Craftsman's Monocle | 125 | 77s 37c | 42s 45c | 6s 79c | 23.1 | 39c |
| Wildvine Potion | 125 | 16s 90c | 10s 77c | 50s 81c | 28.6 | 49c |
| Pearl-handled Dagger | 75 | 59s 81c | 22s 75c | 16s 68c | 19.3 | 53c |
| Mechanical Repair Kit | 125 | 24s 32c | 19s 85c | 49s 66c | 42.1 | 56c |
| Wild Leather Helmet | 125 | 97s 45c | 64s 08c | 6s 25c | 20.1 | 56c |
| Colorful Kilt | 75 | 43s 37c | 26s 49c | 15s 79c | 32.6 | 56c |
| Wild Leather Shoulders | 125 | 97s 88c | 63s 21c | 9s 32c | 18.4 | 58c |
| Herbalist's Gloves | 75 | 65s 69c | 36s 88c | 6s 95c | 20.6 | 58c |
| Frostsaber Boots | 200 | 2g 01s | 1g 06s | 13s 70c | 29.4 | 60c |
| Iridescent Hammer | 75 | 89s 56c | 39s 17c | 5s 98c | 15.9 | 60c |
| Unstable Trigger | 125 | 28s 83c | 19s 85c | 56s 78c | 30.0 | 61c |
| Shadow Goggles | 75 | 27s 04c | 17s 26c | 28s 98c | 28.3 | 62c |

## 4. Profession by profession

Favor totals are for every recipe the profession's camp vendor sells. Gold is at the cheapest Favor price above.

### Alchemy

- 28 recipes (8 no standing, 5 Friendly, 15 Honored). All of them: 3,780 Favor, about 180g 30s / 178g 79s (Horde / Alliance house).
- 28 make things that trade:

| Makes | Standing | Favor | Price H / A | Sold a day H / A | Profit each H / A | Crafts to pay the Favor back H / A |
| --- | --- | --- | --- | --- | --- | --- |
| Major Frenzy Potion | Honored | 240 | 2g 04s / 2g 49s | 1152 / 1549 | 48s 44c / 63s 49c | 23.6 / 17.9 |
| Major Spellblasting Potion | Honored | 180 | 1g 93s / 2g 02s | 1738 / 1190 | 51s 67c / 46s 14c | 16.6 / 18.5 |
| Potion of Elemental Purging | Honored | 180 | 1g 35s / 1g 31s | 367 / 569 | 34s 19c / 24s 10c | 25.1 / 35.3 |
| Elixir of the Owl | Honored | 180 | 3g 05s / 3g 38s | 947 / 848 | 26s 17c / 29s 16c | 32.8 / 29.2 |
| Elixir of Sages | Honored | 180 | 3g 09s / 3g 55s | 403 / 351 | 16s 74c / 26s 81c | 51.3 / 31.8 |
| Dragonfire Potion | Friendly | 120 | 99s 08c / 96s 25c | 452 / 662 | 21s 93c / 18s 51c | 26.1 / 30.7 |
| Caustic Smog Potion | Honored | 180 | 2g 09s / 2g 17s | 195 / 191 | 15s 69c / 18s 25c | 54.7 / 46.7 |
| Elixir of Greater Fortitude | Friendly | 120 | 1g 25s / 1g 53s | 980 / 1090 | 17s 75c / 17s 39c | 32.2 / 32.6 |
| Greater Cleric's Elixir | Friendly | 120 | 1g 62s / 2g 08s | 1267 / 1016 | 7s 43c / 17s 20c | 77.0 / 33.0 |
| Greater Mageblood Elixir | Friendly | 120 | 2g 30s / 2g 80s | 2075 / 1753 | 5s 48c / 15s 74c | 104.5 / 36.1 |
| Elixir of Nature Power | Honored | 180 | 1g 61s / 1g 82s | 479 / 393 | 15s 73c / 9s 37c | 54.6 / 90.9 |
| Elixir of the Phalanx | Honored | 180 | 1g 67s / 2g 00s | 1385 / 1116 | 14s 43c / 12s 14c | 59.5 / 70.1 |
| Frenzy Potion | Neutral | 45 | 25s 25c / 37s 31c | 480 / 566 | 6s 89c / 11s 98c | 31.2 / 17.8 |
| Lesser Cleric's Elixir | Neutral | 45 | 25s 67c / 34s 96c | 1315 / 708 | 8s 39c / 10s 46c | 25.6 / 20.3 |
| Spellblasting Potion | Neutral | 45 | 17s 70c / 24s 99c | 292 / 427 | 54c / 7s 57c | 397.5 / 28.1 |
| Lesser Mageblood Elixir | Neutral | 45 | 17s 27c / 26s 96c | 2763 / 2860 | 4s 43c / 7s 01c | 48.5 / 30.4 |
| Elixir of Lesser Spirit | Neutral | 45 | 5s 85c / 12s 14c | 1002 / 726 | 2s 97c / 6s 66c | 72.3 / 32.0 |
| Elixir of Lesser Intellect | Neutral | 45 | 15s 18c / 17s 60c | 296 / 299 | 2s 45c / -1s 88c | 87.6 / - |
| Elixir of the Whale | Honored | 180 | 2g 53s / 2g 70s | 521 / 506 | -3s 08c / -7s 11c | - / - |
| Elixir of Greater Spirit | Friendly | 120 | 1g 42s / 1g 93s | 197 / 151 | -22s 71c / -7s 04c | - / - |
| Elixir of the Grizzly | Honored | 240 | 2g 47s / 2g 54s | 1139 / 1184 | -11s 60c / -8s 30c | - / - |
| Elixir of Cunning | Honored | 180 | 2g 99s / 3g 33s | 251 / 269 | -27s 72c / -15s 09c | - / - |
| Elixir of Wicked Regeneration | Honored | 180 | 1g 73s / 1g 97s | 252 / 170 | -17s 10c / -17s 96c | - / - |
| Major Mender's Potion | Honored | 180 | 1g 68s / 2g 07s | 195 / 126 | -40s 09c / -31s 15c | - / - |
| Mender's Potion | Neutral | 45 | 40s 59c / 66s 00c | 17 / 24 | -56s 32c / -38s 32c | - / - |
| Elixir of Ferocity | Honored | 180 | 2g 25s / 2g 54s | 348 / 230 | -67s 83c / -42s 29c | - / - |
| Potion of Venomous Blood | Honored | 180 | 1g 32s / 1g 86s | 31 / 34 | -1g 23s / -82s 32c | - / - |
| Lesser Arcane Elixir | Neutral | 45 | ? / ? | 0 (thin) / 0 (thin) | ? / ? | - / - |

### Blacksmithing

- 64 recipes (33 no standing, 10 Friendly, 21 Honored). All of them: 3,510 Favor, about 167g 42s / 166g 02s (Horde / Alliance house).
- 64 make gear or items that bind on pickup: no auction house, only material demand.

Data notes:

- Plans: Arcanite Blacksmith Hammer: sold at the camp in the game data, not on wow-professions (no Favor cost yet).
- Plans: Cracked Blacksmith Hammer: sold at the camp in the game data, not on wow-professions (no Favor cost yet).
- Plans: Mithril Blacksmith Hammer: sold at the camp in the game data, not on wow-professions (no Favor cost yet).
- Plans: Officer's Wristguard: Wolf's sources don't list the camp vendor yet.
- Plans: Prefect's Wristguard: Wolf's sources don't list the camp vendor yet.
- Plans: Sentinel's Wristguard: Wolf's sources don't list the camp vendor yet.
- Plans: Warder's Wristguard: Wolf's sources don't list the camp vendor yet.

### Cooking

- 8 recipes (8 no standing). All of them: 300 Favor, about 14g 31s / 14g 19s (Horde / Alliance house).
- 8 make things that trade:

| Makes | Standing | Favor | Price H / A | Sold a day H / A | Profit each H / A | Crafts to pay the Favor back H / A |
| --- | --- | --- | --- | --- | --- | --- |
| Wicked Smoothie | - | 90 | 16s 86c / 16s 10c | 2442 / 3239 | 6s 39c / 5s 47c | 67.2 / 77.8 |
| Calcified Smoothie | - | 60 | 6s 83c / 7s 52c | 653 / 1046 | 4s 17c / 3s 93c | 68.6 / 72.2 |
| Venomous Smoothie | - | 30 | 5s 49c / 4s 60c | 297 / 197 | 3s 82c / 2s 87c | 37.5 / 49.4 |
| Slimy Smoothie | - | 30 | 2s 01c / 2s 76c | 252 / 770 | 1s 66c / 2s 38c | 86.2 / 59.6 |
| Mrrggl Smrrthle | - | 30 | 3s 57c / 3s 85c | 502 / 540 | 1s 71c / 2s 31c | 83.7 / 61.4 |
| Smoked Sagefish | - | ? | 93c / 3s 35c | 3249 / 3539 | 28c / 99c | - / - |
| Sagefish Delight | - | ? | 1s 72c / 2s 93c | 1562 / 1790 | 4c / 39c | - / - |
| Spicy Smoothie | - | 60 | 23s 95c / 43s 44c | 615 / 404 | -1s 57c / -16s 79c | - / - |

Data notes:

- Recipe: Sagefish Delight: sold at the camp in the game data, not on wow-professions (no Favor cost yet).
- Recipe: Smoked Sagefish: sold at the camp in the game data, not on wow-professions (no Favor cost yet).
- Recipe: Calcified Smoothie (Horde): site says Friendly, the game none.
- Recipe: Spicy Smoothie (Horde): site says Friendly, the game none.
- Recipe: Wicked Smoothie (Horde): site says Honored, the game none.

### Enchanting

- 40 recipes (10 no standing, 13 Friendly, 17 Honored). All of them: 5,790 Favor, about 276g 18s / 273g 86s (Horde / Alliance house).
- 18 make gear or items that bind on pickup: no auction house, only material demand.
- 22 are enchants: sold as a service, not on the auction house.

Data notes:

- Formula: Enchant 2H Weapon - Mighty Healing Power: Wolf's sources don't list the camp vendor yet.
- Formula: Enchant 2H Weapon - Mighty Spell Power: Wolf's sources don't list the camp vendor yet.
- Formula: Enchant 2H Weapon - Spellblasting: Wolf's sources don't list the camp vendor yet.
- Formula: Enchant Boots - Speed: sold at the camp in the game data, not on wow-professions (no Favor cost yet).
- Formula: Enchant Bracer - Greater Spellpower: Wolf's sources don't list the camp vendor yet.
- Formula: Enchant Bracer - Superior Deflection: Wolf's sources don't list the camp vendor yet.
- Formula: Enchant Bracer - Superior Intellect: Wolf's sources don't list the camp vendor yet.
- Formula: Enchant Chest - Absorption: Wolf's sources don't list the camp vendor yet.
- Formula: Enchant Cloak - Agility: Wolf's sources don't list the camp vendor yet.
- Formula: Enchant Gloves - Arcane Power: Wolf's sources don't list the camp vendor yet.
- Formula: Enchant Gloves - Holy Power: Wolf's sources don't list the camp vendor yet.
- Formula: Enchant Gloves - Natural Power: Wolf's sources don't list the camp vendor yet.
- and 10 more like these.

### Engineering

- 28 recipes (7 no standing, 10 Friendly, 11 Honored). All of them: 4,905 Favor, about 233g 96s / 232g 00s (Horde / Alliance house).
- 13 make gear or items that bind on pickup: no auction house, only material demand.
- 15 make things that trade:

| Makes | Standing | Favor | Price H / A | Sold a day H / A | Profit each H / A | Crafts to pay the Favor back H / A |
| --- | --- | --- | --- | --- | --- | --- |
| Stealthman 52 | Honored | 360 | 37g 83s / 9g 20s | 2.1 (thin) / 4.1 (thin) | 33g 90s / 7g 07s | 0.5 / 2.4 |
| Ultrasafe Rechargeable Battery | Honored | 360 | 12g 56s / 14g 88s | 17 / 10 | 4g 39s / 5g 85s | 3.9 / 2.9 |
| SAF-T Disposable Parachute | Honored | 270 | 5g 58s / 4g 53s | 3.0 (thin) / 8 | 3g 59s / 2g 15s | 3.6 / 5.9 |
| Ultralight Goblin Glider | Honored | 360 | 12g 93s / 11g 34s | 8 / 11 | 3g 50s / 2g 98s | 4.9 / 5.7 |
| Compact Critter Carrier | Honored | 270 | 7g 49s / 8g 32s | 9 / 3.0 (thin) | -37s 84c / 44s 10c | - / 29.0 |
| SAF-T Bell | Friendly | 180 | 31s 09c / 47s 33c | 36 / 23 | 13s 21c / 31s 61c | 65.0 / 26.9 |
| SAF-T Tabs | Neutral | 45 | 23s 83c / 2g 02s | 6 / 14 | -70s 35c / 25s 51c | - / 8.3 |
| No Slip SAF-T Padding | Neutral | 45 | 49s 87c / 74s 48c | 23 / 22 | 15s 92c / 20s 38c | 13.5 / 10.4 |
| EZ-Thro Fireproof Fuse | Friendly | 180 | 18s 03c / 15s 13c | 261 / 928 | 14s 19c / 11s 23c | 60.5 / 75.8 |
| EZ-Thro Copper Bomb XL | Neutral | 45 | 28s 63c / 45s 59c | 23 / 25 | -40c / 7s 03c | - / 30.3 |
| SAF-T Dynamite | Neutral | 45 | 2s 45c / 3s 52c | 1607 / 734 | 1s 90c / 2s 82c | 113.0 / 75.5 |
| EZ-Thro Wrap | Neutral | 45 | 16s 74c / 24s 84c | 139 / 83 | 11c / -9s 45c | 1951.4 / - |
| SAF-T Copper Bomb | Neutral | 45 | 5s 45c / 29s 92c | 77 / 21 | -46s 88c / -3g 20s | - / - |
| Gnomish Army Knife | Honored | ? | ? / ? | 0 (thin) / 0 (thin) | ? / ? | - / - |
| Loot-A-Rang | Honored | ? | ? / ? | 0 (thin) / 0 (thin) | ? / ? | - / - |

Data notes:

- Schematic: Gnomish Army Knife: sold at the camp in the game data, not on wow-professions (no Favor cost yet).
- Schematic: Loot-A-Rang: sold at the camp in the game data, not on wow-professions (no Favor cost yet).

### Leatherworking

- 81 recipes (36 no standing, 17 Friendly, 28 Honored). All of them: 4,620 Favor, about 220g 37s / 218g 52s (Horde / Alliance house).
- 79 make gear or items that bind on pickup: no auction house, only material demand.
- 2 make things that trade:

| Makes | Standing | Favor | Price H / A | Sold a day H / A | Profit each H / A | Crafts to pay the Favor back H / A |
| --- | --- | --- | --- | --- | --- | --- |
| Mystic Rugged Armor Kit | Honored | 90 | 11g 78s / 12g 55s | 699 / 488 | 1g 03s / 39s 91c | 4.1 / 10.7 |
| Forceful Thick Armor Kit | Friendly | 60 | 69s 54c / 78s 54c | 1344 / 1856 | 16s 40c / 19s 16c | 17.5 / 14.8 |

Data notes:

- Pattern: Skulker's Leather Shoulder: Wolf's sources don't list the camp vendor yet.

### Tailoring

- 67 recipes (36 no standing, 25 Friendly, 6 Honored). All of them: 3,120 Favor, about 148g 82s / 147g 57s (Horde / Alliance house).
- 65 make gear or items that bind on pickup: no auction house, only material demand.
- 2 make things that trade:

| Makes | Standing | Favor | Price H / A | Sold a day H / A | Profit each H / A | Crafts to pay the Favor back H / A |
| --- | --- | --- | --- | --- | --- | --- |
| Mageweave Reagent Bag | Friendly | 60 | 2g 65s / 4g 10s | 37 / 26 | 76s 77c / 1g 20s | 3.7 / 2.4 |
| Runecloth Reagent Bag | Friendly | 60 | 2g 55s / 2g 51s | 192 / 126 | 97s 41c / 97s 82c | 2.9 / 2.9 |

## 5. What this puts on the auction house (the investor view)

**Normal Horde**

- Crate fillers buy the cheapest bundle of each crate. The busiest crates and what they pull on:
  - Artisan Textiles, 2,350 crates sold a day: 20 Thick Leather (the next bundle costs 66% more, so this one has room to climb)
  - Expert Ore, 1,979 crates sold a day: 10 Gold Ore (the next bundle costs 35% more, so this one has room to climb)
  - Artisan Curiosities, 1,975 crates sold a day: 20 Dream Dust
  - Flowering Artisan Herbs, 1,573 crates sold a day: 20 Mountain Silversage (the next bundle costs 37% more, so this one has room to climb)
  - Artisan Ore, 1,463 crates sold a day: 10 Truesilver Ore (the next bundle costs 73% more, so this one has room to climb)
  - Artisan Parts, 1,207 crates sold a day: 2 Thorium Tube
- Writ items: every writ sold is one more of its item wanted. Busiest: Ghostweave Vest (64.4 writs a day), Mithril Spurs (50.6 writs a day), Darkrune Gauntlets (49.7 writs a day), Red Mageweave Pants (46.1 writs a day), Dreamless Sleep Potion (44.9 writs a day), Felcloth Boots (43.7 writs a day).

**PvP Alliance**

- Crate fillers buy the cheapest bundle of each crate. The busiest crates and what they pull on:
  - Expert Ore, 2,156 crates sold a day: 10 Gold Ore (the next bundle costs 50% more, so this one has room to climb)
  - Journeyman Ore, 1,162 crates sold a day: 20 Iron Ore
  - Artisan Curiosities, 1,114 crates sold a day: 6 Small Brilliant Shard
  - Artisan Ore, 1,106 crates sold a day: 10 Truesilver Ore (the next bundle costs 43% more, so this one has room to climb)
  - Earthly Artisan Herbs, 1,076 crates sold a day: 10 Golden Sansam (the next bundle costs 83% more, so this one has room to climb)
  - Journeyman Curiosities, 1,052 crates sold a day: 6 Small Glowing Shard (the next bundle costs 41% more, so this one has room to climb)
- Writ items: every writ sold is one more of its item wanted. Busiest: Dreamless Sleep Potion (56.0 writs a day), Mithril Spurs (51.3 writs a day), Draught of Detect Demon (49.6 writs a day), Green Lens (42.7 writs a day), Mechanical Repair Kit (42.1 writs a day), Cindercloth Robe (41.0 writs a day).

- Camp recipe outputs that trade are in section 4: the Alchemy potions and elixirs, Cooking smoothies, Engineering bombs and gadgets, two armor kits and two reagent bags.

## 6. Other turn-in reputations (next part, not studied yet)

Factions whose standing gates items in the game data, by how many items:

Theramore Expeditionary Force 58, Darkspear Raiders 58, Nightclaw Druids 50, Cenarion Circle 39, Thorium Brotherhood 31, Argent Dawn 28, Zandalar Tribe 23, Gelkis Clan Centaur 22, Timbermaw Hold 19, The Watchers 18, Magram Clan Centaur 18, Brood of Nozdormu 15, Kirin Tor 9, Barkskin Burrow 9, Earthen Ring 8, Powderfuse 6, Hydraxian Waterlords 2.
