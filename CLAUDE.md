# Devilsaur Tracker

A World of Warcraft Classic Era addon that makes it easy to spot and hunt the devilsaurs roaming Un'Goro Crater.

## Status

Features 1 to 4 are built, and the routes show in game. The accuracy of the routes is not verified yet. The rest are not built.

## Features (v1), in build order

1. **Zone check.** With the setting "Only active in Un'Goro Crater" (default on), the addon turns itself off in other zones: it hides its frames, unregisters its events and stops its timers. Only the zone check keeps running.
2. **Options window**, opened from the game's Options > AddOns or with `/dst`. It gets a setting for each feature below as that feature is built.
3. **Paths on the minimap**, with a setting (default on). King Mosh's route is red. All 7 must be visible the whole time in the zone, so a route that is out of range gets a marker on the minimap's edge that points to its closest part.
4. **Paths and spawn points on the world map** of Un'Goro, for the 6 devilsaurs and King Mosh, with a setting (default on).
5. **Sightings and warning.** The player gets a warning when a devilsaur is close.
6. **Last seen timer** for each devilsaur.
7. **Last killed timer** for each devilsaur, only shown if a kill has been recorded.

Both timers expire after 8 hours: stop showing them, and delete the saved time. This goes for King Mosh too, unless I say otherwise.

King Mosh, the rare elite devilsaur, is included in every feature. He is very dangerous and rarely killed, so sightings and the warning matter more for him than the kill timer. Make him easy to tell apart from the other 6.

### Open questions (ask me, do not guess)

- What the warning looks and sounds like, and where the timers are shown.

### Not in v1

- Sharing sightings with other players
- Other game versions. WoW Forever blocks the combat log for addons, so it would need its own approach.

## Folder layout

The repo's top folder is the addon. Link the game's `AddOns/DevilsaurTracker` to it.

- `DevilsaurTracker.toc`: addon info and load order. Add every new Lua file here.
- `Core.lua`: startup and saved variables (`DevilsaurTrackerDB`), route colors and the module list
- `Segments.lua`: turns the routes into lines, shared by both maps
- `Zone.lua`: turns modules on and off, depending on the zone and the settings, and prints `/dst status`
- `Options.lua`: the options page and `/dst`
- `MinimapPaths.lua`: the routes on the minimap
- `WorldMapPaths.lua`: the routes and spawn points on the world map
- `Routes.lua`: route and spawn point of each devilsaur, in `ns.routes`
- `.pkgmeta`, `.github/workflows/release.yml`: packaging and release. List files that players don't need under `ignore` in `.pkgmeta`.

Give each feature its own file, and register it with `ns.RegisterModule`. Add its setting to `ns.defaults` in `Core.lua` and to `Options.lua`. Files share the private table `ns` (`local addonName, ns = ...`).

## Technical rules

- Target Classic Era only: `## Interface: 11509` (patch 1.15.9). Confirm in game with `/dump (select(4, GetBuildInfo()))`.
- Use Lua 5.1. Avoid globals, except SavedVariables, slash commands and frames that need a name.
- API reference: https://warcraft.wiki.gg/wiki/World_of_Warcraft_API
- Blizzard's UI source for this version: https://github.com/Gethe/wow-ui-source, branch `classic_era`. The wiki covers several game versions, so check there that a function exists. If that is unclear, ask me to test it in game.
- Do not change protected frames during combat.
- Identify devilsaurs by NPC ID, never by name, so the addon works in every game language.
- Do not call protected functions such as `TargetUnit` to scan for mobs.

## What the game allows

**The game never gives an addon a mob's position.** `C_Map.GetPlayerMapPosition` only works for the player and party members. So:

- Paths and spawn points are fixed data shipped with the addon, not live positions.
- A sighting is saved at the *player's* position, and is only accurate to about nameplate range.
- "Close" means that the game has shown us the devilsaur. The addon cannot warn about one that it has not detected.

Ways to detect a devilsaur:

- `NAME_PLATE_UNIT_ADDED`: the main one. Enemy nameplates must be on. The range is the CVar `nameplateMaxDistance`, 20 to 41 yards in the game's options.
- `UPDATE_MOUSEOVER_UNIT` and `PLAYER_TARGET_CHANGED`
- `COMBAT_LOG_EVENT_UNFILTERED`: also catches other players' fights nearby. `UNIT_DIED` gives kills.

`UnitGUID` returns `Creature-0-server-instance-zoneUID-npcID-spawnUID`. The NPC ID tells the type, and the full GUID identifies one living devilsaur until it dies.

Things to handle:

- A GUID does not say which of the 6 a devilsaur is. Match it by the closest path. Do not rely on the NPC ID for this, because the sources disagree on which type walks which path. Paths overlap, so handle uncertain matches. King Mosh has his own NPC ID, so he is always certain.
- Realms can have layers, each with its own devilsaurs. A timer from one layer is wrong on another. `zoneUID` in the GUID should tell layers apart; test this in game.
- Save timers per realm, and use `GetServerTime()` so they survive a `/reload` or logout.
- Kills out of combat log range are missed. Do not show "alive" as a fact.

## Game data

- Un'Goro Crater's `uiMapID` should be 1449. Confirm in game with `/dump C_Map.GetBestMapForUnit("player")`.

| NPC ID | Name | Level | Number |
| --- | --- | --- | --- |
| 6498 | Devilsaur | 54-55 | 3 |
| 6499 | Ironhide Devilsaur | 54-56 | 1 |
| 6500 | Tyrant Devilsaur | 54-55 | 2 |
| 6584 | King Mosh (rare elite) | 60 | 1 |

The table comes from the CMaNGOS Classic database, a community rebuild of the 1.12 game, not from Blizzard. It lists respawn times of 10 to 15 minutes, and 48 to 72 hours for King Mosh. Treat all of this as unconfirmed for Classic Era until tested in game.

### Path data

`Routes.lua` has the spawn point and full route of all 7, taken from the CMaNGOS Classic database (https://github.com/cmangos/classic-db). The file explains the format. The routes do not have to be exact, but I will verify them in game.

RestedXP Guides (https://github.com/RestedXP/RXPGuides, `DB/classic/dangerousMobs.lua`) also has routes for the 6 devilsaurs, but not for King Mosh. Its license is CC BY-NC-SA 4.0 (non-commercial, share alike), which does not fit MIT or the GPL. Use it to compare, not to copy.

How the two compare:

- `northEast`, `east` and `southWest` match closely.
- `west`, `south` and `central` overlap, but RestedXP's routes go further. Check these first in game: `west` further south, `south` further south, and `central` further north and south.
- They disagree on which type of devilsaur walks which route, so `npcID` in `Routes.lua` is a hint, not a fact.

## License

The addon is under the GPL v3, because `Routes.lua` contains CMaNGOS data. I want to go back to MIT later. To keep that possible:

- Keep everything from CMaNGOS in `Routes.lua`, and do not copy other GPL code or data into the addon.
- Checking or adjusting the CMaNGOS routes is not enough. `Routes.lua` must be replaced with routes and spawn points recorded in game by me.
- Anyone else who has contributed code must agree to the change.
- When that is done, change `LICENSE`, `X-License` in the `.toc`, and the README. Versions already released stay under the GPL.

## Workflow

1. Plan before writing code, and wait for my approval.
2. Build one small feature at a time, in the order listed under Features.
3. After each change, tell me what to click in game and what I should see.
4. I test in game with `/reload`, with errors turned on by `/console scriptErrors 1`.
5. Commit after I confirm that it works. Never tag or push without my approval.

## Releasing

Same setup as the ExpandedTradeSkills addon in the folder next to this one.

Before the first release, the project needs:

- a GitHub repo, with a CurseForge API key saved as the secret `CF_API_KEY`
- a CurseForge project, with its ID in the `.toc` as `## X-Curse-Project-ID: <id>`. Without the ID, the release only goes to GitHub.

For each release:

1. Add the new version and its changes to `CHANGELOG.md`, and commit. The first release replaces the "Unreleased" section.
2. Create an annotated tag, for example `git tag -a v1.0.0 -m "v1.0.0"`, and push it. Use a name like `v1.1.0-beta1` for a beta.
3. GitHub Actions builds the zip with the BigWigs packager and uploads it. The version in the `.toc` is filled in from the tag, so leave `@project-version@` as it is.

## Done when

- The paths and spawn points of all 6 devilsaurs and King Mosh show on the Un'Goro map.
- The minimap always shows a line or an edge marker for each of the 7 routes in Un'Goro.
- Walking up to a devilsaur gives one warning, not a stream of them.
- The timers are right after a sighting, a kill, a `/reload` and a relog.
- Every feature can be turned on and off in the options window.
- Outside Un'Goro, with "Only active in Un'Goro Crater" on, nothing is shown and only the zone check runs.
- No Lua errors appear.
