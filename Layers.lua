-- Finds out which layer of the realm the player is on. Each layer has its own
-- devilsaurs, so the times are saved for each layer (see Sightings.lua).
--
-- A creature's GUID is "Creature-0-server-instance-zoneUID-npcID-spawnUID". All
-- creatures of a zone share the zoneUID, and it is different on each layer. It
-- also changes when the server restarts, which resets the devilsaurs anyway.
local _, ns = ...

local candidate, candidateGUID

local function getZoneUID(guid)
	local kind, _, _, _, zoneUID = strsplit("-", guid)
	return kind == "Creature" and zoneUID or nil
end

-- The key of the saved times. It is only the realm until a layer is known.
function ns.GetLayerKey()
	local realm = GetRealmName()
	local layer = ns.db.layers[realm]
	return layer and realm .. " " .. layer or realm
end

local function setLayer(layer)
	candidate, candidateGUID = nil, nil
	local realm = GetRealmName()
	local old = ns.db.layers[realm]
	if layer == old then
		return
	end
	local all = ns.db.sightings
	ns.db.layers[realm] = layer
	if old then
		print("Devilsaur Hunter: you are on another layer now, so the times are the ones from this layer.")
	elseif all[realm] then
		-- Times from before the layer was known, or from an older version.
		all[realm .. " " .. layer], all[realm] = all[realm], nil
	end
end

function ns.SetLayerOfDevilsaur(guid)
	setLayer(getZoneUID(guid))
end

-- Checks any other creature that the player sees. Two different ones must
-- agree, because a single one can come from a neighboring zone.
function ns.CheckLayer(unit, guid)
	if not guid or UnitPlayerControlled(unit) or C_Map.GetBestMapForUnit("player") ~= ns.UNGORO_MAP_ID then
		return
	end
	local layer = getZoneUID(guid)
	if not layer then
		return
	end
	if layer == ns.db.layers[GetRealmName()] then
		candidate, candidateGUID = nil, nil
	elseif layer == candidate and guid ~= candidateGUID then
		setLayer(layer)
	elseif layer ~= candidate then
		candidate, candidateGUID = layer, guid
	end
end
