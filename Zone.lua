-- Turns the modules on and off, depending on the zone and the settings.
local _, ns = ...

ns.UNGORO_MAP_ID = 1449

local function isActive()
	return not ns.db.settings.onlyInUngoro
		or C_Map.GetBestMapForUnit("player") == ns.UNGORO_MAP_ID
end

function ns.RefreshModules()
	local active = isActive()
	for _, module in ipairs(ns.modules) do
		local shouldRun = active and ns.db.settings[module.settingKey]
		if shouldRun and not module.running then
			module.running = true
			module.Enable()
		elseif not shouldRun and module.running then
			module.running = false
			module.Disable()
		end
	end
end

-- Printed by "/dst status", to find out why something does not show.
function ns.PrintStatus()
	print("Devilsaur Tracker: map", tostring(C_Map.GetBestMapForUnit("player")), "- active:", tostring(isActive()))
	print("  Position:", tostringall(UnitPosition("player")))
	for _, module in ipairs(ns.modules) do
		print(string.format("  %s: setting %s, running %s, %s", module.settingKey,
			tostring(ns.db.settings[module.settingKey]), tostring(module.running or false), module.GetStatus()))
	end
end

function ns.SetupZone()
	local frame = CreateFrame("Frame")
	frame:RegisterEvent("PLAYER_ENTERING_WORLD")
	frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
	frame:SetScript("OnEvent", function(_, event)
		ns.RefreshModules()
		if event == "PLAYER_ENTERING_WORLD" then
			-- The player's map can be unknown right after a loading screen.
			C_Timer.After(2, ns.RefreshModules)
		end
	end)
end
