# Devilsaur Hunter

A World of Warcraft Classic Era addon that makes it easy to spot and hunt the devilsaurs roaming Un'Goro Crater.

## Status

All features are built and show in game. v1.0.0-beta1 is released. Still to verify: the routes that are not checked yet (see "What the game allows"), and that devilsaurs stay put when no player is near. Three cases speak against it: devilsaurs that were 307 to 318 yards from the estimate after 5 to 12 minutes, but other players may have been near them.

## Features (v1), in build order

1. **Zone check.** With the setting "Only active in Un'Goro Crater" (default on), the addon turns itself off in other zones: it hides its frames, unregisters its events and stops its timers. Only the zone check keeps running.
2. **Options window**, opened from the game's Options > AddOns or with `/dst`. It gets a setting for each feature below as that feature is built.
3. **Paths on the minimap**, with a setting (default on). King Mosh stays close to his spawn point (35.3, 36.0) in game, so he has no route, only a small red circle around it. All 7 must be visible the whole time in the zone, so a route or circle that is out of range gets a marker on the minimap's edge that points to its closest part.
4. **Paths and spawn points on the world map** of Un'Goro, for the 6 devilsaurs and King Mosh, with a setting (default on).
5. **Sightings and warning.** When a devilsaur comes into view, the player gets a text and a sound, with the abilities of that devilsaur (such as fear). Each one warns once, then stays quiet until it has been out of sight for 5 minutes. King Mosh has his own color and sound. If the game is in the background, its Dock or taskbar icon asks for attention (`FlashClientIcon`), unless the setting "Do not alert me outside the game" is on (default off). `/dst test` shows the warning.
6. **Last seen timer** for each devilsaur, in a window that can be dragged and resized, with a cog that opens the settings. Each row has the name of the route ("East") and a text like "Tyrant 4m ago at 34.5, 28.1". The place is always on the route, never where I stood: the estimated place of the devilsaur, or else the part of the route that was closest to me. An arrow points to the dot or the "last seen" area on the maps, and is only there when one of those is (so for 10 minutes after a sighting), and turns as I move, in steps of 22.5 degrees. Hovering over a row shows the abilities (such as fear).
7. **Last killed timer** for each devilsaur, only shown if a kill has been recorded.
8. **Position.** While a devilsaur is in view, a dot in the color of the route (50% opacity, black outline) shows where it is. The dot and the arrow are hidden while the position is not certain (`known`): nothing is better than a confusing guess. The row then says "Tyrant in view". When it goes out of sight, the dot becomes a slightly larger area with 50% opacity. It only says "Last seen here" in a tooltip, on both maps. The area does not move, and disappears after 10 minutes or when a kill is recorded. There is never more than one dot or area on a route. The route of the devilsaur seen last pulsates, so I can see which one I am tracking. After a kill, the route has 75% of its normal opacity, until a devilsaur is seen there again or the longest respawn time has passed. King Mosh has no route, so he gets no dot, only the area, in the middle of his circle. The setting "Do not estimate position of devilsaurs" (default off) does the same for the others.

A devilsaur that I have targeted gets a skull on both maps. If its position is not certain, the skull is see-through and sits on the part of the route that is closest to me, but only when it is within 60 yards.

Hovering over a route on the world map or the minimap (also its marker on the edge) shows its times, and the type and abilities of the devilsaur last seen there.

A row in the tracking window shows either the sighting or the kill, not both: the kill if there is one, unless the devilsaur is in view. The tooltip has the other one. The tooltip of a row in the tracking window shows the time of the kill in the player's own time ("Last killed: 2026-12-30 02:15"). After a kill, the tooltips show when it should respawn ("Respawns in about 6-11m"), from `ns.respawnTimes` in `Routes.lua`. The regular ones use what players report (13-18 minutes, `west` from 10), because the 10-15 from CMaNGOS was too early. Not measured yet: on 2026-12-30, `southWest` had not been seen again 25 minutes after a kill, but another player may have killed it.

**Always 4 of the 6 are up, and each death makes one new one spawn on another route.** The spawn ID in a GUID holds the spawn time (`bit.band(tonumber(id:sub(5), 16), 0x7fffff)` is the server time modulo 2^23 seconds). On layer 161, from the server start at 03:19:10 on 2026-12-30 to 02:26 on 2026-12-31, all 23 devilsaurs that I met fit in one chain:

- 4 had the time of the server start (`east`, `northEast`, `south`, `southWest`).
- 10 spawned within 3 seconds of a recorded kill, and 7 more 28 to 126 seconds after I last saw the one before (those kill times are overwritten).
- 2 came late, 1:37 and 3:12 after the kill. The reason is not known.
- None spawned on the route of the kill before it.
- From 18:11 to 02:02 nobody killed any. Then exactly 4 were still there. `west` and `southWest` only had the ones that spawned after the kills of that night.

This is from one realm and two layers, and differs from what most players say. A new one mostly stands still at its spawn point until somebody is near.

Decided on 2026-12-31: keep the 13-18 minutes in the tooltips anyway. It is what the community uses, and roughly right for somebody who farms them. The finding is not a secret and may go in the CurseForge description, but keep it out of the addon itself, and do not predict where the next one comes.

Both timers expire after 8 hours: stop showing them, and delete the saved time. This goes for King Mosh too.

King Mosh, the rare elite devilsaur, is included in every feature. He is very dangerous and rarely killed, so sightings and the warning matter more for him than the kill timer. Make him easy to tell apart from the other 6.

### Open questions (ask me, do not guess)

- None right now.

### Not in v1

- Sharing sightings with other players
- Other game versions. WoW Forever blocks the combat log for addons, so it would need its own approach.

## Folder layout

The repo's top folder is the addon. Link the game's `AddOns/DevilsaurHunter` to it.

- `DevilsaurHunter.toc`: addon info and load order. Add every new Lua file here.
- `Core.lua`: startup and saved variables (`DevilsaurHunterDB`), route colors and the module list
- `Abilities.lua`: what each type of devilsaur can do
- `Segments.lua`: turns the routes into lines, shared by both maps
- `Zone.lua`: turns modules on and off, depending on the zone and the settings, and prints `/dst status`
- `Options.lua`: the options page and `/dst`
- `Ranges.lua`: roughly how far away a unit is, with item range checks (item IDs from LibRangeCheck-3.0, MIT license)
- `Learning.lua`: learns the walking speed and logs samples, for development
- `Layers.lua`: finds out which layer I am on
- `Sightings.lua`: detects devilsaurs, matches them to a route and saves the times
- `Estimates.lua`: estimated positions and the pulsating route
- `Warning.lua`: the warning
- `Timers.lua`: the timer window
- `MinimapPaths.lua`: the routes on the minimap
- `WorldMapPaths.lua`: the routes and spawn points on the world map
- `Routes.lua`: route and spawn point of each devilsaur, in `ns.routes`
- `Textures/Arrow.tga`: the arrow in the tracking window, our own drawing, in grey so that the addon can color it
- `Media/`: the logo for the CurseForge page, not packaged. Based on an icon by Lorc (CC BY 3.0), so keep the credit in the README and on CurseForge. The addon list uses a game icon.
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

- `NAME_PLATE_UNIT_ADDED`: the main one. Enemy nameplates must be on; `/dst nameplates` turns them on at 41 yards. The range is the CVar `nameplateMaxDistance`, 20 to 41 yards in the game's options.
- `UPDATE_MOUSEOVER_UNIT` and `PLAYER_TARGET_CHANGED`
- `COMBAT_LOG_EVENT_UNFILTERED`: also catches other players' fights nearby. `UNIT_DIED` gives kills.

`UnitGUID` returns `Creature-0-server-instance-zoneUID-npcID-spawnUID`. The NPC ID tells the type, and the full GUID identifies one living devilsaur until it dies.

Things to handle:

- The names on screen (`ns.routeNames`) differ from some keys: `west` is "North-west", `southWest` is "West" and `central` is "Middle". The keys are in the saved times, so do not rename them. This file uses the keys.
- A GUID does not say which of the 6 a devilsaur is. Match it by the closest path. Do not rely on the NPC ID for this, because the sources disagree on which type walks which path. Paths overlap, so handle uncertain matches. King Mosh has his own NPC ID, so he is always certain. A regular devilsaur near his circle belongs to another route, usually `west`. The records know that they are uncertain (`seenMaybe`), but I do not want a "?" in the texts. While a devilsaur is in view, show only the coordinates, not "seen 0s ago".
- Realms have layers, each with its own devilsaurs. `Layers.lua` reads the layer from the `zoneUID` in the GUID of any creature in Un'Goro (two must agree, one devilsaur is enough), and the times are saved for each realm and layer. After a switch the window starts empty, and going back to a layer brings its times back. Reading the layer works in game; a switch is not tested yet.
- Save timers per realm, and use `GetServerTime()` so they survive a `/reload` or logout.
- During Eagle Eye and similar spells the minimap shows another place, and the game does not say where (`ns.IsLookingAway` in `Zone.lua`). So the minimap paths are hidden, and only the time is saved for a devilsaur whose route is already known, and for King Mosh. Tested in game on 2026-12-30: a minimap ping (`Minimap:GetPingPosition()`) does not help, because it is measured from my character, not from the middle of the minimap. `UnitPosition` and `C_Map.GetPlayerMapPosition` do not change either, and `GetPlayerFacing` is 0. No other function gives the position (searched the API of 1.15.9 on 2026-12-30; the camera functions are for spectators). Also tested that day: a click on the minimap no longer aims Eagle Eye as it did in 1.12, it only makes a ping, and the area name above the minimap did not change while looking. So there is no known way left.
- Kills out of combat log range are missed. Do not show "alive" as a fact.

To find the place and direction, `Estimates.lua` tries every place on the route against samples of my position and the range to the devilsaur. With a nameplate, the game also says whether it is behind the camera (`C_NamePlateManager.IsNamePlateUnitBehindCamera`), which together with my facing rules out half of the places. The game never gives the direction to a target, not even with Hunter's Mark. Range alone cannot give the direction while I stand still on a straight stretch, so then the position can stay unknown. Only the last 30 seconds count, and it starts from scratch after 8 seconds out of view, so that a turn shows quickly. A route that is a one-way loop can be marked with `oneWay`, and then both ways around are tried. None has it now. A fight pauses the walk. The samples are saved for 10 minutes (`ns.db.tracks`), so they survive a `/reload`.

Devilsaurs seem to stay put when no player is near: I saw it in game, my log shows it (a Tyrant was 5 to 37 yards from the estimate after 3 to 8 minutes out of sight, in three of four cases), and community-made WoW servers work that way, with a distance of about 100 yards. So the clock that is used to compare samples only runs while I am in the game and within 100 yards of the devilsaur (`ACTIVE_RANGE` in `Sightings.lua`). Other players can still make it walk without me knowing. The `found` lines in the log show how far off an estimate was when I found the devilsaur again; use them to check this.

The walking speed in `Routes.lua` (5.8 yards a second) is measured from my sightings on 2026-12-29. On the same day, sightings on `south`, `southWest` and `northEast` fitted the routes to within 3 yards, and `central` was adjusted to a sighting of 4 minutes (within 7 yards now, its northern end not seen). On 2026-12-30, `east` fitted over its whole length, both ways (158 sightings). Not checked yet: `west`.

For development, the hidden command `/dst learn` turns learning and logging on and off (`Learning.lua`, default off). It adjusts the speed for each route from what I see, and logs every sample to `DevilsaurHunterDB.log` (saved in `WTF/Account/<account>/SavedVariables/DevilsaurHunter.lua`, after a `/reload`). Use the log to check and correct the routes. `/dst status` shows the learned speeds.

## Game data

- Un'Goro Crater's `uiMapID` should be 1449. Confirm in game with `/dump C_Map.GetBestMapForUnit("player")`.

| NPC ID | Name | Level | Number |
| --- | --- | --- | --- |
| 6498 | Devilsaur | 54-55 | 3 |
| 6499 | Ironhide Devilsaur | 54-56 | 1 |
| 6500 | Tyrant Devilsaur | 54-55 | 2 |
| 6584 | King Mosh (rare elite) | 60 | 1 |

The table comes from the CMaNGOS Classic database, a community rebuild of the 1.12 game, not from Blizzard. It lists respawn times of 10 to 15 minutes, and 48 to 72 hours for King Mosh. Treat all of this as unconfirmed for Classic Era until tested in game.

Abilities: the Tyrant and King Mosh cast Terrifying Roar (fear), and the regular Devilsaur casts Mighty Blow (knockback). For the Ironhide, "high armor" and "can stun" come from guides; the CMaNGOS database lists no ability for it. Confirm in game.

### Path data

`Routes.lua` has the spawn point and full route of all 7, taken from the CMaNGOS Classic database (https://github.com/cmangos/classic-db). The file explains the format. The routes do not have to be exact, but I will verify them in game.

RestedXP Guides (https://github.com/RestedXP/RXPGuides, `DB/classic/dangerousMobs.lua`) also has routes for the 6 devilsaurs, but not for King Mosh. Its license is CC BY-NC-SA 4.0 (non-commercial, share alike), which does not fit MIT or the GPL. Use it to compare, not to copy.

How the two compare:

- `northEast`, `east` and `southWest` match closely.
- `west` overlaps, but RestedXP's route goes further south. The map on https://devilsaur.com agrees with ours.
- `south` and `central` were small loops in CMaNGOS. RestedXP, the VMaNGOS database and devilsaur.com all show long lines that go back the same way, so we drew our own rough lines for these two. Both are confirmed in game.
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

The addon was called "Devilsaur Tracker" at first. The CurseForge project ID is 1917027 and is set in the `.toc`.

The CurseForge API key is saved in the GitHub repo as the secret `CF_API_KEY`.

For each release:

1. Add the new version and its changes to `CHANGELOG.md`, and commit.
2. Create an annotated tag, for example `git tag -a v1.0.0 -m "v1.0.0"`, and push it. Use a name like `v1.1.0-beta1` for a beta.
3. GitHub Actions builds the zip with the BigWigs packager and uploads it. The version in the `.toc` is filled in from the tag, so leave `@project-version@` as it is.

## Done when

- The paths and spawn points of all 6 devilsaurs, and King Mosh's circle, show on the Un'Goro map.
- The minimap always shows a line or an edge marker for each of the 7 routes in Un'Goro.
- Walking up to a devilsaur gives one warning, not a stream of them.
- The timers are right after a sighting, a kill, a `/reload` and a relog.
- Every feature can be turned on and off in the options window.
- Outside Un'Goro, with "Only active in Un'Goro Crater" on, nothing is shown and only the zone check runs.
- No Lua errors appear.
