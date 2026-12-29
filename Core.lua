-- Startup, saved variables, and the list of features ("modules").
local addonName, ns = ...

ns.defaults = {
	settings = {
		onlyInUngoro = true,
		minimapPaths = true,
		worldMapPaths = true,
	},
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

-- A module has a settingKey and the functions Enable and Disable. It runs
-- while the addon is active and its setting is on (see Zone.lua). GetStatus
-- returns a text for "/dst status".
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

	DevilsaurTrackerDB = DevilsaurTrackerDB or {}
	applyDefaults(DevilsaurTrackerDB, ns.defaults)
	ns.db = DevilsaurTrackerDB

	ns.SetupOptions()
	ns.SetupZone()
end)
