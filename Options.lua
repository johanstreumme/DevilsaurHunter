-- The page under Options > AddOns, and the slash command that opens it.
local _, ns = ...

function ns.SetupOptions()
	local category = Settings.RegisterVerticalLayoutCategory("Devilsaur Tracker")

	local function addCheckbox(key, name, tooltip)
		local setting = Settings.RegisterAddOnSetting(category, "DevilsaurTracker_" .. key, key,
			ns.db.settings, Settings.VarType.Boolean, name, ns.defaults.settings[key])
		setting:SetValueChangedCallback(function()
			ns.RefreshModules()
		end)
		Settings.CreateCheckbox(category, setting, tooltip)
	end

	addCheckbox("onlyInUngoro", "Only active in Un'Goro Crater",
		"Turns the addon off while you are in any other zone.")
	addCheckbox("minimapPaths", "Show paths on the minimap",
		"Draws the routes of the devilsaurs and King Mosh on the minimap. King Mosh's route is red. Routes that are out of range get a marker on the edge that points to them.")
	addCheckbox("worldMapPaths", "Show paths on the world map",
		"Draws the routes and spawn points on the map of Un'Goro Crater. The dots are the spawn points.")

	Settings.RegisterAddOnCategory(category)

	SLASH_DEVILSAURTRACKER1 = "/dst"
	SLASH_DEVILSAURTRACKER2 = "/devilsaurtracker"
	SlashCmdList.DEVILSAURTRACKER = function(message)
		if strtrim(message):lower() == "status" then
			ns.PrintStatus()
			return
		end
		if InCombatLockdown() then
			print("Devilsaur Tracker: the options can't be opened in combat.")
			return
		end
		Settings.OpenToCategory(category:GetID())
	end
end
