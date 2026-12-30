-- Startup, saved variables, and the list of features ("modules").
local addonName, ns = ...

-- Raise this when saved tracks or speeds no longer fit the code. They are
-- deleted then, with the log; settings and times are kept.
local DATA_VERSION = 3

ns.defaults = {
	settings = {
		onlyInUngoro = true,
		minimapPaths = true,
		worldMapPaths = true,
		warning = true,
		warningSound = true,
		noIconFlash = false,
		timers = true,
		noEstimates = false,
		learning = false, -- for development, see Learning.lua; toggled with "/dst learn"
	},
	sightings = {}, -- by realm and layer, see Sightings.lua
	layers = {}, -- the last known layer by realm, see Layers.lua
	tracks = {}, -- by GUID, see Sightings.lua
	speedScores = {}, -- by route, see Learning.lua
	log = {}, -- see Learning.lua
}

-- Red, green, blue. The keys match ns.routes.
ns.routeColors = {
	west = { 0.35, 0.70, 1.00 },
	southWest = { 1.00, 0.85, 0.20 },
	south = { 0.40, 0.90, 0.40 },
	central = { 1.00, 0.55, 0.15 },
	east = { 0.80, 0.50, 1.00 },
	northEast = { 0.30, 0.95, 0.90 },
	kingMosh = { 1.00, 0.15, 0.15 },
}

-- The color of a route's name. Red text is hard to read, so King Mosh is lighter.
function ns.GetTextColor(key)
	return key == "kingMosh" and { 1, 0.5, 0.5 } or ns.routeColors[key]
end

-- Some names differ from the keys ("west" is North-west, "southWest" is West).
-- The keys are in the saved times, so they keep their old spelling.
ns.routeNames = {
	west = "North-west",
	southWest = "West",
	south = "South",
	central = "Middle",
	east = "East",
	northEast = "North-east",
	kingMosh = "King Mosh",
}

ns.routeOrder = { "northEast", "east", "central", "south", "southWest", "west", "kingMosh" }

-- A module has a settingKey and the functions Enable and Disable. It runs
-- while the addon is active and its setting is on (see Zone.lua). A module
-- without a settingKey has a name, and always runs while the addon is active.
-- GetStatus returns a text for "/dst status".
ns.modules = {}

function ns.RegisterModule(module)
	table.insert(ns.modules, module)
end

local function applyDefaults(target, defaults)
	for key, value in pairs(defaults) do
		if type(value) == "table" then
			if type(target[key]) ~= "table" then
				target[key] = {}
			end
			applyDefaults(target[key], value)
		elseif target[key] == nil then
			target[key] = value
		end
	end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, event, loadedAddon)
	if loadedAddon ~= addonName then
		return
	end
	self:UnregisterEvent(event)

	DevilsaurHunterDB = DevilsaurHunterDB or {}
	if DevilsaurHunterDB.dataVersion ~= DATA_VERSION then
		DevilsaurHunterDB.tracks, DevilsaurHunterDB.speedScores, DevilsaurHunterDB.log = nil, nil, nil
		if DevilsaurHunterDB.settings then
			DevilsaurHunterDB.settings.learning = nil -- it was on for everyone in the first beta
		end
		DevilsaurHunterDB.dataVersion = DATA_VERSION
	end
	applyDefaults(DevilsaurHunterDB, ns.defaults)
	ns.db = DevilsaurHunterDB
	ns.db.timerPosition, ns.db.settings.estimates, ns.db.eagleTest = nil, nil, nil -- from older versions

	ns.SetupOptions()
	ns.SetupZone()
end)
