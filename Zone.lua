-- Turns the modules on and off, depending on the zone and the settings.
local _, ns = ...

ns.UNGORO_MAP_ID = 1449

local function isActive()
	return not ns.db.settings.onlyInUngoro
		or C_Map.GetBestMapForUnit("player") == ns.UNGORO_MAP_ID
end

-- An error in one module is reported, but does not stop the others.
local function run(func)
	xpcall(func, geterrorhandler())
end

function ns.RefreshModules()
	local active = isActive()
	for _, module in ipairs(ns.modules) do
		local shouldRun = active and (not module.settingKey or ns.db.settings[module.settingKey])
		if shouldRun and not module.running then
			module.running = true
			run(module.Enable)
		elseif not shouldRun and module.running then
			module.running = false
			run(module.Disable)
		end
	end
end

-- Printed by "/dst status", to find out why something does not show.
function ns.PrintStatus()
	print("Devilsaur Hunter: map", tostring(C_Map.GetBestMapForUnit("player")), "- active:", tostring(isActive()))
	print("  Position:", tostringall(UnitPosition("player")))
	if UnitExists("target") then
		local shortest, longest = ns.GetRange("target")
		print(string.format("  Target: between %d and %s yards away", shortest, longest or "?"))
	end
	print("  Speed: " .. ns.GetLearningStatus())
	for _, module in ipairs(ns.modules) do
		print(string.format("  %s: %s, %s", module.settingKey or module.name,
			module.running and "running" or "off", module.GetStatus()))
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
