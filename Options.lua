-- The page under Options > AddOns, and the slash command that opens it.
local _, ns = ...

function ns.SetupOptions()
	local category = Settings.RegisterVerticalLayoutCategory("Devilsaur Hunter")

	local function addCheckbox(key, name, tooltip)
		local setting = Settings.RegisterAddOnSetting(category, "DevilsaurHunter_" .. key, key,
			ns.db.settings, Settings.VarType.Boolean, name, ns.defaults.settings[key])
		setting:SetValueChangedCallback(function()
			ns.ClearSpeeds()
			ns.RefreshModules()
		end)
		Settings.CreateCheckbox(category, setting, tooltip)
	end

	addCheckbox("onlyInUngoro", "Only active in Un'Goro Crater",
		"Turns the addon off while you are in any other zone.")
	addCheckbox("minimapPaths", "Show paths on the minimap",
		"Draws the routes of the devilsaurs on the minimap. King Mosh has a small red circle instead. Routes that are out of range get a marker on the edge that points to them.")
	addCheckbox("worldMapPaths", "Show paths on the world map",
		"Draws the routes and spawn points on the map of Un'Goro Crater. The dots are the spawn points.")

	addCheckbox("noEstimates", "Do not estimate position of devilsaurs",
		"Normally, a dot shows where a devilsaur is on its route while it is in view (as soon as its position is certain), and a see-through area shows where it was last seen for 10 minutes after that. Tick this to only show the area, at the part of the route that was closest to you.")
	addCheckbox("warning", "Warn when a devilsaur is close",
		"Shows a text on the screen when a devilsaur comes into view, with what it can do, such as fear. Works best with enemy nameplates on.")
	addCheckbox("warningSound", "Play a sound with the warning",
		"King Mosh has a sound of his own.")
	addCheckbox("noIconFlash", "Do not alert me outside the game",
		"Normally, the game's icon in the Dock or taskbar jumps or flashes when a devilsaur is spotted while you are in another application.")
	addCheckbox("timers", "Show the timer window",
		"Shows when each devilsaur was last seen and killed. The arrow points to where it was seen. Drag the window to move it, and its bottom right corner to resize it.")

	Settings.RegisterAddOnCategory(category)

	function ns.OpenOptions()
		if InCombatLockdown() then
			print("Devilsaur Hunter: that does not work in combat.")
			return
		end
		Settings.OpenToCategory(category:GetID())
	end

	SLASH_DEVILSAURHUNTER1 = "/dst"
	SLASH_DEVILSAURHUNTER2 = "/devilsaurhunter"
	SlashCmdList.DEVILSAURHUNTER = function(message)
		local command = strtrim(message):lower()
		if command == "status" then
			ns.PrintStatus()
			return
		elseif command == "nameplates" and not InCombatLockdown() then
			ns.SetupNameplates()
			return
		elseif command == "learn" then -- hidden: for development, see Learning.lua
			ns.db.settings.learning = not ns.db.settings.learning
			ns.ClearSpeeds()
			print("Devilsaur Hunter: learning and logging are " .. (ns.db.settings.learning and "on." or "off."))
			return
		elseif command == "test" then
			ns.TestWarning()
			return
		end
		ns.OpenOptions()
	end
end
