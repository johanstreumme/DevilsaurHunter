# Changelog

## v1.0.0-beta2

### Added

- Separate times for each layer
- Estimated respawn time in the tooltips after a kill
- Date and time of the last kill in the tooltips of the tracking window
- Skull on both maps for the devilsaur you target
- Tooltips on the routes of the minimap

### Changed

- King Mosh has a small red circle instead of a route
- "West" is now "North-west", and "South-west" is now "West"
- The route of a killed devilsaur is fainter
- The arrows disappear after 10 minutes, together with the "last seen" area
- The tracking window shows only the kill time after a kill, not the last seen time too
- Times over an hour are shorter, such as ">2h ago"
- The minimap paths are hidden during Eagle Eye and Far Sight

### Fixed

- The "Middle" route is corrected
- Positions use the walking speed measured in game

### Removed

- The setting for learning the walking speed, which was for development only
- The text about other devilsaurs on King Mosh's route

### Known issues

- The "North-west" route is not fully checked in game yet
- Respawn times are estimates

## v1.0.0-beta1

First version.

### Added

- Routes of the six devilsaurs and King Mosh on the minimap and the world map, with spawn points
- Warning with text and sound when a devilsaur comes into view, with its abilities
- Dock or taskbar alert when the game is in the background
- Tracking window with times, coordinates and arrows
- Position of a devilsaur while it is in view, and where it was last seen
- Tooltips on the routes of the world map
- Options under Options > AddOns, or with `/dst`
- `/dst nameplates`, which turns on enemy nameplates at 41 yards
