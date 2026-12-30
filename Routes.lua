-- Routes and spawn points of the devilsaurs in Un'Goro Crater.
--
-- Data from the CMaNGOS Classic database, GPL v3:
-- https://github.com/cmangos/classic-db (commit c68b2b7, tables creature,
-- creature_movement and creature_template). Changed: converted from world to
-- map coordinates and rounded, 2026-12-29.
--
-- The CMaNGOS routes for "south" and "central" were small loops that no other
-- source has. Ours are rough lines, drawn after comparing several maps.
--
-- Checked against sightings in Classic Era: "south", "southWest", "northEast", "east"
-- and "central". "central" is adjusted to them, except for its northern end.
--
-- Keep all CMaNGOS data in this file, so it can be replaced with our own
-- recordings (see "License" in CLAUDE.md).
--
-- Coordinates are map percentages (0-100). "points" is a flat list: x1, y1,
-- x2, y2 and so on. Each route is a loop: the last point leads to the first.
-- They go back the same way.
local _, ns = ...

ns.routes = {
	-- Shown as "North-west"
	west = {
		npcID = 6498,
		spawn = { 34.60, 22.37 },
		points = {
			34.71, 23.76, 34.72, 25.20, 34.67, 26.58, 34.63, 27.69, 35.28, 28.26, 35.59, 29.32,
			35.72, 30.73, 35.82, 31.99, 36.38, 32.95, 36.53, 34.54, 36.39, 35.67, 35.70, 36.91,
			34.58, 37.47, 33.93, 38.24, 33.15, 39.52, 32.93, 41.09, 32.78, 42.51, 32.64, 43.99,
			31.90, 45.28, 31.06, 45.36, 31.90, 45.28, 32.64, 43.99, 32.78, 42.51, 32.93, 41.09,
			33.15, 39.52, 33.93, 38.24, 34.58, 37.47, 35.70, 36.91, 36.39, 35.67, 36.53, 34.55,
			36.38, 32.95, 35.82, 31.99, 35.72, 30.73, 35.59, 29.32, 35.28, 28.26, 34.63, 27.69,
			34.67, 26.60, 34.72, 25.20, 34.71, 23.76, 34.66, 22.17,
		},
	},
	-- Shown as "West"
	southWest = {
		npcID = 6498,
		spawn = { 31.19, 36.42 },
		points = {
			32.10, 37.11, 33.04, 37.39, 33.82, 38.27, 34.68, 39.46, 35.40, 40.17, 36.29, 41.12,
			36.95, 42.27, 37.61, 43.30, 38.22, 44.27, 38.41, 45.40, 38.50, 46.40, 39.18, 47.26,
			39.11, 48.64, 39.10, 49.74, 39.15, 51.07, 39.27, 52.34, 39.77, 53.58, 39.71, 54.56,
			38.95, 56.11, 38.94, 57.20, 39.27, 58.79, 39.54, 60.52, 39.88, 61.88, 40.79, 63.18,
			41.69, 63.82, 40.79, 63.18, 39.88, 61.88, 39.54, 60.52, 39.27, 58.79, 38.94, 57.20,
			38.95, 56.11, 39.71, 54.56, 39.77, 53.58, 39.27, 52.34, 39.15, 51.07, 39.10, 49.74,
			39.11, 48.64, 39.18, 47.26, 38.50, 46.40, 38.41, 45.40, 38.22, 44.27, 37.61, 43.30,
			36.95, 42.27, 36.29, 41.12, 35.40, 40.17, 34.68, 39.46, 33.82, 38.27, 33.04, 37.39,
			32.10, 37.11, 31.15, 36.41,
		},
	},
	-- South. Not CMaNGOS data: drawn by us.
	south = {
		npcID = 6500,
		spawn = { 43.60, 80.00 },
		points = {
			43.60, 80.00, 44.30, 77.80, 45.00, 75.20, 46.00, 72.50, 46.20, 69.00, 46.00, 66.00,
			47.00, 63.20, 49.00, 61.70, 51.00, 60.00, 52.80, 59.00, 54.00, 60.20, 54.20, 62.50,
			53.00, 65.50, 52.60, 69.00, 52.80, 71.80, 53.60, 74.00, 52.80, 71.80, 52.60, 69.00,
			53.00, 65.50, 54.20, 62.50, 54.00, 60.20, 52.80, 59.00, 51.00, 60.00, 49.00, 61.70,
			47.00, 63.20, 46.00, 66.00, 46.20, 69.00, 46.00, 72.50, 45.00, 75.20, 44.30, 77.80,
		},
	},
	-- Middle, from the center of the crater to the south. Not CMaNGOS data: drawn by us.
	central = {
		npcID = 6499,
		spawn = { 58.40, 77.00 },
		points = {
			56.60, 33.80, 57.50, 38.00, 58.10, 41.00, 58.20, 44.00, 57.40, 47.00, 57.10, 50.00,
			56.50, 53.00, 57.40, 56.00, 58.00, 59.00, 57.30, 62.00, 57.60, 65.00, 58.10, 68.00,
			57.50, 71.00, 58.10, 74.00, 58.40, 77.00, 58.10, 74.00, 57.50, 71.00, 58.10, 68.00,
			57.60, 65.00, 57.30, 62.00, 58.00, 59.00, 57.40, 56.00, 56.50, 53.00, 57.10, 50.00,
			57.40, 47.00, 58.20, 44.00, 58.10, 41.00, 57.50, 38.00,
		},
	},
	-- East to south-east
	east = {
		npcID = 6500,
		spawn = { 74.20, 33.04 },
		points = {
			74.30, 34.70, 74.42, 35.69, 74.22, 36.94, 73.64, 38.53, 74.21, 38.76, 74.46, 39.95,
			75.23, 41.08, 75.33, 42.53, 75.22, 43.88, 75.35, 45.19, 74.57, 46.48, 74.01, 47.73,
			73.92, 49.25, 73.22, 49.62, 72.42, 49.71, 71.68, 50.44, 71.35, 51.18, 71.04, 52.08,
			70.78, 53.28, 70.39, 54.58, 70.15, 55.48, 69.82, 56.45, 69.72, 57.36, 69.14, 57.69,
			68.66, 57.81, 67.98, 57.95, 67.17, 58.29, 66.36, 58.89, 65.50, 59.36, 64.82, 60.40,
			63.92, 60.07, 63.38, 59.29, 62.46, 59.06, 63.38, 59.29, 63.92, 60.07, 64.82, 60.40,
			65.50, 59.36, 66.36, 58.89, 67.17, 58.29, 67.98, 57.95, 68.66, 57.81, 69.14, 57.69,
			69.72, 57.36, 69.82, 56.45, 70.15, 55.48, 70.39, 54.58, 70.78, 53.28, 71.04, 52.08,
			71.35, 51.18, 71.68, 50.44, 72.42, 49.71, 73.22, 49.62, 73.92, 49.25, 74.01, 47.73,
			74.57, 46.48, 75.35, 45.19, 75.22, 43.88, 75.33, 42.53, 75.23, 41.08, 74.46, 39.95,
			74.21, 38.76, 73.64, 38.53, 74.22, 36.94, 74.42, 35.69, 74.30, 34.70, 74.31, 33.08,
		},
	},
	-- North-east
	northEast = {
		npcID = 6498,
		spawn = { 57.26, 23.68 },
		points = {
			57.48, 24.93, 58.07, 26.49, 58.06, 27.42, 58.65, 28.35, 59.63, 27.99, 60.79, 27.46,
			61.74, 26.83, 62.62, 26.05, 63.60, 26.14, 64.56, 26.28, 65.38, 26.44, 66.14, 26.77,
			66.87, 26.40, 67.40, 25.15, 67.97, 24.93, 68.82, 25.01, 69.68, 25.32, 70.10, 26.57,
			70.64, 28.06, 70.60, 29.30, 69.92, 30.79, 68.95, 31.23, 68.15, 32.14, 67.28, 31.40,
			66.51, 31.42, 65.48, 31.76, 64.54, 33.17, 64.66, 34.46, 65.10, 35.03, 64.66, 34.46,
			64.53, 33.19, 65.48, 31.76, 66.51, 31.42, 67.28, 31.40, 68.13, 32.14, 68.95, 31.23,
			69.92, 30.79, 70.60, 29.30, 70.64, 28.06, 70.10, 26.57, 69.68, 25.32, 68.82, 25.01,
			67.97, 24.93, 67.40, 25.15, 66.87, 26.40, 66.14, 26.77, 65.38, 26.44, 64.56, 26.28,
			63.60, 26.14, 62.62, 26.05, 61.74, 26.83, 60.79, 27.46, 59.63, 27.99, 58.65, 28.35,
			58.06, 27.42, 58.07, 26.49, 57.48, 24.93, 57.28, 23.89,
		},
	},
}

-- King Mosh stays close to his spawn point, so he gets a small circle around it
-- instead of a route. In the CMaNGOS data he walks a long one, but not in game.
local MOSH_RADIUS = 35 -- yards
local MOSH_CORNERS = 16
local YARDS_WIDE, YARDS_HIGH = 37, 24.67 -- of one percent of the map

ns.routes.kingMosh = { npcID = 6584, spawn = { 35.30, 35.99 }, points = {} }
for i = 1, MOSH_CORNERS do
	local angle = i / MOSH_CORNERS * 2 * math.pi
	local spawn, points = ns.routes.kingMosh.spawn, ns.routes.kingMosh.points
	points[#points + 1] = spawn[1] + math.cos(angle) * MOSH_RADIUS / YARDS_WIDE
	points[#points + 1] = spawn[2] + math.sin(angle) * MOSH_RADIUS / YARDS_HIGH
end

-- Walking speed in yards per second, by NPC ID. They do not stop on the way.
-- 5.8 is measured in game; CMaNGOS has 6. King Mosh's 4 is from CMaNGOS.
ns.walkSpeeds = { [6498] = 5.8, [6499] = 5.8, [6500] = 5.8, [6584] = 4 }

-- Shortest and longest respawn time in seconds. For the regular ones, this is
-- what players report for Classic (13-18 minutes, "west" from 10). King Mosh's
-- is from CMaNGOS (creature). Not measured in game yet.
ns.respawnTimes = {
	devilsaur = { 13 * 60, 18 * 60 },
	west = { 10 * 60, 18 * 60 },
	kingMosh = { 48 * 60 * 60, 72 * 60 * 60 },
}
