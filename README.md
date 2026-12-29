# Devilsaur Hunter

A World of Warcraft Classic Era addon that helps you spot and hunt the devilsaurs of Un'Goro Crater.

**Status:** early development.

## Features

- **Minimap paths:** the routes of the six devilsaurs and King Mosh on the minimap. King Mosh's route is red. Markers on the edge point to routes that are out of range.
- **World map paths:** the full routes and spawn points on the map of Un'Goro Crater.
- **Warning:** a text and a sound when a devilsaur comes into view, with what it can do, such as fear. Try it with `/dst test`.
- **Timers:** when each devilsaur was last seen and killed, in a window you can drag and resize. An arrow points to where it was seen. For King Mosh's path, it also shows when a regular devilsaur was last seen there. Times older than 8 hours are removed.
- **Position:** a see-through dot shows where a devilsaur is on its route while it is in view. It starts moving when the direction is known. When it goes out of sight, a see-through area marks where it was last seen, for 10 minutes. The route of the one you saw last pulsates.
- **Hover over a route** on the world map to see when a devilsaur was last seen there, which type it was and what it can do.
- **Options:** open them with `/dst`, or under Options > AddOns.
- **Only active in Un'Goro Crater:** the addon turns itself off in other zones. You can change this in the options.

## Good to know

- The warning works best with enemy nameplates on at 41 yards. `/dst nameplates` sets that up. Without them, a devilsaur is only noticed if you target it, point at it, or are near its fight.
- The game does not tell addons where a mob is, so a sighting is matched to the closest route. A "?" after a time means that it could have been the devilsaur of another route.
- Each layer of a realm has its own devilsaurs, so times from one layer can be wrong on another.

## Install

Copy or link this folder to `World of Warcraft/_classic_era_/Interface/AddOns/DevilsaurHunter`. The folder must have exactly that name.

## License

Devilsaur Hunter is free software under the [GNU General Public License v3](LICENSE).

The routes and spawn points come from the [CMaNGOS Classic database](https://github.com/cmangos/classic-db), also under the GPL v3.

The project logo (`Media/`) is based on "Dinosaur rex" by Lorc from [game-icons.net](https://game-icons.net), modified, and is under [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
