# The Merchant's Favor study (after Update 135)

How Merchant's Favor and the two supply camps (Durotar Supply and Logistics, Azeroth Commerce Authority) work, what
Favor and camp reputation cost in gold, and what the camp recipes put on the auction house. Not used by the addon or
the robots. The write-up is `study.md`.

    python3 catalog.py /tmp/forever-db > /tmp/reps/catalog.json
    python3 price.py /tmp/reps/catalog.json <Feed.lua> > /tmp/reps/prices.json
    python3 study.py /tmp/reps/catalog.json /tmp/reps/prices.json > study.md

- `wp_raw.txt`: wow-professions.com's recipe tables (recipe, level, skill, Favor, standing), read 2026-12-13.
- `wp_rep.md`: how the site says Favor and reputation are earned; `study.md` section 1 says where the game data differs.
- `crates.py`: the 30 crates and their bundles, as Extra/Logic8.lua has them (CrateValue, MIT).
- `names.json`: item names for the crates and bundles (ForeverDB).
- `catalog.py`: every item the camp vendors sell (ForeverDB vend + repitem), what each recipe makes and how it binds,
  checked against the site and Wolf's sources; reputation per quest (writs, Shipping Label, Crate Return).
- `price.py`: gold per Favor (crate + cheapest bundle), gold per reputation (writ + its item, or a Forged Delivery
  Receipt), and profit and payback for every camp recipe that makes something tradeable, at houses 114 and 110.
