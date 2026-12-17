-- Wolf's Den: the hourly prices. Empty here: the price robot writes this file every hour (Wolf's price robot,
-- tools/feed/build.mjs, FEED_DEN_OUT) from Blizzard's Game Data API, every WoW Forever auction house
-- of every region (the index; each realm type's houses are in its own piece, WolfDen_US_PvP and so on).
WolfDen = WolfDen or {}
