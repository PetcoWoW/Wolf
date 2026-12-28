Wolf prices - the companion of Wolf
=====================================================

Download WolfPricesSetup.exe from the "companion" release and run it. It finds World of Warcraft and the addon,
installs for your Windows user only (no admin rights), and sits by the clock.

Every 15 minutes it fetches Blizzard's newest prices into the addon folder. No notifications, no sounds, no
windows. (1.7) It also puts the hour's prices into 24 small folders beside Wolf (WolfHour_01 to _24), and Wolf loads
them while you play: no /reload for new prices. The game sees those folders from its next start on.
(1.8) It checks the moment the game starts, so you log in with the newest hour.

This folder is its source (C#, .NET Framework 4.8). .github/workflows/companion.yml builds it on Windows, tests it
against a pretend game folder, and publishes it. Settings and log: %APPDATA%\WolfPrices.
