# The other reputations study (Update 137 work)

Every reputation outside the two supply camps that takes items you can repeat: what each costs in gold, which can
only be farmed, which turn-in items nobody sells, and what the rewards' recipes earn. Not used by the addon or the
robots. The write-up is `study.md`.

    python3 catalog.py /tmp/forever-db <ClassicDB_1_12_1_*.sql.gz> > /tmp/reps2/catalog.json
    python3 price.py /tmp/reps2/catalog.json <Feed.lua> > /tmp/reps2/prices.json
    python3 study.py /tmp/reps2/catalog.json /tmp/reps2/prices.json > study.md

- `catalog.py`: repeatable quests that give reputation for items (ForeverDB qrep, qx, iinfo), with the item counts and
  standing limits from the cMaNGOS classic-db dump (github.com/cmangos/classic-db, Full_DB), Forever-only counts from
  Wowhead's Forever pages; each faction's quartermaster rewards and what their recipes make (Data/Recipes.lua).
- `price.py`: gold per reputation per turn-in, the gold to each standing buying the cheapest turn-in that still
  counts, and reward recipes' profit, at houses 114 and 110 (same price rule as tools/study/reps).
- `study.py`: the write-up.
