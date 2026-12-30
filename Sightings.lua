-- Detects devilsaurs, works out which route they belong to, and saves when
-- each one was last seen and killed.
--
-- The game does not tell addons where a mob is, so a devilsaur is placed at
-- the player's position. While it stays in view, the position is sampled once
-- a second and the average distance to each route decides which one it is on.
local _, ns = ...

local KING_MOSH = 6584
local DEVILSAURS = { [6498] = true, [6499] = true, [6500] = true, [KING_MOSH] = true }

local MARGIN = 40 -- yards; routes this close to the best match are possible too
local HISTORY_INTERVAL = 3 -- seconds
local HISTORY_SIZE = 40
local LEARN_INTERVAL = 45 -- seconds of watching between lessons, see Learning.lua
local ACTIVE_RANGE = 100 -- yards; further away from the player, it is taken to stand still
local MAX_TICK = 5 -- seconds; longer steps mean that the player was not in the game
local RECENT = 30 -- seconds; only these samples decide the place and direction
local NEW_SIGHTING = 8 -- seconds out of view before it starts from scratch
local FAR = 100 -- yards; the longest distance when the game gives no range
local TRACK_AGE = 10 * 60 -- seconds that positions are remembered
local MAX_AGE = 8 * 60 * 60 -- seconds; older times are deleted

local frame
local ticker
local visible = {} -- nameplate unit -> GUID
local tracks -- GUID -> what is known about that devilsaur; saved in ns.db.tracks
local npcIDs = {} -- GUID -> NPC ID of a devilsaur, or false
local listeners = {}
local detections = 0

-- The function gets the GUID, the NPC ID, the name, and the seconds since this
-- devilsaur was last seen (nil the first time).
function ns.OnDevilsaurSeen(listener)
	table.insert(listeners, listener)
end

local function getDevilsaurID(guid)
	if not guid then
		return nil
	end
	local npcID = npcIDs[guid]
	if npcID == nil then
		local kind, _, _, _, _, id = strsplit("-", guid)
		id = kind == "Creature" and tonumber(id)
		npcID = id and DEVILSAURS[id] and id or false
		npcIDs[guid] = npcID
	end
	return npcID or nil
end

-- The saved times of this realm and layer, by slot. A record can have:
--   seen, killed: times; seenMaybe, killedMaybe: whether they are uncertain
--   guid, npcID, name: of the one last seen; killedGUID
--   progress, way: its place and way around on the route (see ns.FindProgress)
--   known: whether its position is known well enough to show it
--   clock, seenClock: the clock of its track at that place, and when last seen
--   x, y (map percent), north, west (yards): its place on the route then
local function getStore()
	local all = ns.db.sightings
	local key = ns.GetLayerKey()
	all[key] = all[key] or {}
	return all[key]
end

function ns.GetRecord(slot)
	return getStore()[slot]
end

local function copy(record)
	local result = {}
	for key, value in pairs(record or {}) do
		result[key] = value
	end
	return result
end

local function deleteOldTimes()
	local now = GetServerTime()
	for realm, store in pairs(ns.db.sightings) do
		for slot, record in pairs(store) do
			if record.seen and now - record.seen > MAX_AGE then
				record.seen, record.seenMaybe, record.guid = nil, nil, nil
				record.npcID, record.name, record.progress, record.clock, record.seenClock = nil, nil, nil, nil, nil
				record.known, record.way = nil, nil
				record.x, record.y, record.north, record.west = nil, nil, nil, nil
			end
			if record.killed and now - record.killed > MAX_AGE then
				record.killed, record.killedMaybe, record.killedGUID = nil, nil, nil
			end
			if slot == "kingMoshRegular" or (not record.seen and not record.killed) then -- the first is from older versions
				store[slot] = nil
			end
		end
		if not next(store) then
			ns.db.sightings[realm] = nil
		end
	end
end

-- Returns seconds since it was last seen, whether that is uncertain, and the
-- same two for the last kill. Unknown or old times are nil.
function ns.GetTimes(slot)
	local record = getStore()[slot]
	if not record then
		return
	end
	local now = GetServerTime()
	local function age(time)
		local seconds = time and math.max(0, now - time)
		return seconds and seconds <= MAX_AGE and seconds or nil
	end
	return age(record.seen), record.seenMaybe, age(record.killed), record.killedMaybe
end

-- Returns the NPC ID and name of the devilsaur last seen there, or nil.
function ns.GetLastType(slot)
	local record = getStore()[slot]
	if record and record.npcID and ns.GetTimes(slot) then
		return record.npcID, record.name
	end
end

-- Tracks are saved, so that a /reload or a relog does not lose them.
local function loadTracks()
	tracks = ns.db.tracks
	local now = GetServerTime()
	for guid, track in pairs(tracks) do
		if now - (track.lastSeen or 0) > TRACK_AGE then
			tracks[guid] = nil
		end
	end
end

local function distanceToSegment(north, west, from, to)
	local dNorth, dWest = to.north - from.north, to.west - from.west
	local length = dNorth * dNorth + dWest * dWest
	local t = 0
	if length > 0 then
		t = ((north - from.north) * dNorth + (west - from.west) * dWest) / length
		t = math.max(0, math.min(1, t))
	end
	local offNorth = from.north + t * dNorth - north
	local offWest = from.west + t * dWest - west
	return math.sqrt(offNorth * offNorth + offWest * offWest)
end

-- Each track has a clock with the seconds that the devilsaur has been walking.
-- It seems to stay put when no player is near it, so the clock only runs while
-- it is in view, or while the player is near the place where it should be. It
-- also stops during a fight.
local function updateClock(track, inView, fighting)
	local now = GetServerTime()
	local passed = math.min(MAX_TICK, now - (track.clockTime or now))
	track.clockTime = now
	track.clock = track.clock or 0
	if passed <= 0 or fighting or track.dead then
		return
	end
	if not inView then
		local north, west = UnitPosition("player")
		local place = ns.GetPlaceOfTrack(track) or track
		if not north or not place.north
			or math.sqrt((place.north - north) ^ 2 + (place.west - west) ^ 2) > ACTIVE_RANGE then
			return
		end
	end
	track.clock = track.clock + passed
end

function ns.GetTrack(guid)
	return tracks and tracks[guid]
end

-- Returns whether the devilsaur is behind the camera, or nil if it has no
-- nameplate.
local function isBehindCamera(guid)
	for unit, visibleGUID in pairs(visible) do
		if visibleGUID == guid then
			return C_NamePlateManager.IsNamePlateUnitBehindCamera(unit)
		end
	end
end

-- Remembers where the player is and how far away the devilsaur is, to find out
-- where it is on its route. "unit" is nil if it was only in the combat log.
local function addToHistory(track, unit, north, west)
	local fighting = unit and UnitAffectingCombat(unit)
	updateClock(track, true, fighting)
	if fighting then
		track.fought = true -- it can be away from its route, so do not learn from it
	end
	local history = track.history
	local previous = history[#history]
	if previous and (fighting or not unit) then
		return
	end

	local shortest, longest = 0, nil
	if unit then
		shortest, longest = ns.GetRange(unit)
	end
	longest = longest or math.max(FAR, shortest * 2)
	local behind = isBehindCamera(track.guid)
	if not previous or track.clock - previous.clock >= HISTORY_INTERVAL
		or shortest ~= previous.shortest or longest ~= previous.longest or behind ~= previous.behind then
		local sample = { clock = track.clock, north = north, west = west, shortest = shortest, longest = longest,
			behind = behind, facing = GetPlayerFacing() }
		table.insert(history, sample)
		if #history > HISTORY_SIZE then
			table.remove(history, 1)
		end
		ns.LogSample(track, sample, fighting)
	end
end

local function addSample(track, unit)
	local continent = ns.GetRouteContinent()
	local north, west, _, playerContinent = UnitPosition("player")
	if not continent or not north or playerContinent ~= continent then
		return
	end
	local position = C_Map.GetPlayerMapPosition(ns.UNGORO_MAP_ID, "player")
	if position then
		local x, y = position:GetXY()
		track.x, track.y = x * 100, y * 100
	end
	track.north, track.west = north, west

	addToHistory(track, unit, north, west)

	local closest = {}
	for _, segment in ipairs(ns.segments) do
		local distance = distanceToSegment(north, west, segment.from, segment.to)
		if not closest[segment.key] or distance < closest[segment.key] then
			closest[segment.key] = distance
		end
	end
	track.samples = track.samples + 1
	for key, distance in pairs(closest) do
		track.distance[key] = (track.distance[key] or 0) + distance
	end
end

-- Returns the slots that a devilsaur belongs to, as slot -> uncertain or not.
local function getSlots(track)
	if track.npcID == KING_MOSH then
		return { kingMosh = false }
	end
	if track.samples == 0 then
		return {}
	end

	-- King Mosh has a place of his own, so only the other routes count.
	local best
	for key, total in pairs(track.distance) do
		if key ~= "kingMosh" then
			best = math.min(best or total, total)
		end
	end
	local limit = best + MARGIN * track.samples

	local route, possible = nil, 0
	for key, total in pairs(track.distance) do
		if key ~= "kingMosh" and total <= limit then
			possible = possible + 1
			if not route or total < track.distance[route] then
				route = key
			end
		end
	end
	return { [route] = possible > 1 }
end

-- An unexpected turn must show quickly, so older samples are left out.
local function getRecentSamples(history)
	local recent = {}
	for _, sample in ipairs(history) do
		if history[#history].clock - sample.clock <= RECENT then
			table.insert(recent, sample)
		end
	end
	return recent
end

-- Saves the time in the right slots. If a better position shows that an
-- earlier guess was wrong, that slot gets its old times back.
local function save(track, killed)
	local store = getStore()
	local slots = getSlots(track)
	local now = GetServerTime()

	for slot, before in pairs(track.before) do
		if slots[slot] == nil then
			if store[slot] and store[slot].guid == track.guid then
				store[slot] = next(before) and before or nil
			end
			track.before[slot] = nil
		end
	end
	for slot, maybe in pairs(slots) do
		track.before[slot] = track.before[slot] or copy(store[slot])
		local before = store[slot]
		local record = copy(before)
		record.progress2 = nil -- from an older version
		record.guid, record.seen, record.seenMaybe = track.guid, now, maybe
		record.npcID, record.name = track.npcID, track.name
		if #track.history > 0 then
			local speed = ns.GetWalkSpeed(slot, track.npcID)
			local expected
			local sameOne = before and before.guid == track.guid and not track.isNew
			if sameOne and before.progress and before.clock then
				expected = before.progress + (before.way or 1) * speed * (track.history[#track.history].clock - before.clock)
			end
			local known, _
			record.progress, known, _, record.way = ns.FindProgress(slot, track.npcID, getRecentSamples(track.history),
				expected, before and before.way or 1, sameOne and before.known)
			record.known = known or nil
			record.hold = nil -- from an older version
			record.clock = track.history[#track.history].clock
			record.seenClock = track.clock
		end
		if track.north then
			local progress = record.progress
			if progress then
				progress = progress + (record.way or 1) * (track.clock - record.clock) * ns.GetWalkSpeed(slot, track.npcID)
			end
			local place = ns.GetRoutePlace(slot, progress, track.north, track.west)
			if place then
				record.north, record.west, record.x, record.y = place.north, place.west, place.x, place.y
			end
		end
		if killed then
			record.killedGUID, record.killed, record.killedMaybe = track.guid, now, maybe
		end
		store[slot] = record
	end
end

-- Learns the walking speed while a devilsaur is watched, and when it is gone.
local function learnFromTracks()
	local now = GetServerTime()
	for _, track in pairs(tracks) do
		local last = track.history[#track.history]
		local learned = track.learnedUntil or -1
		local isNew = last and last.clock > learned
		local isGone = now - (track.lastSeen or now) >= 5
		if isNew and not track.fought and not track.dead
			and (isGone or last.clock - math.max(learned, track.history[1].clock) >= LEARN_INTERVAL) then
			track.learnedUntil = last.clock
			for slot, maybe in pairs(getSlots(track)) do
				if not maybe then
					ns.Learn(slot, track.history)
				end
			end
		end
	end
end

local function getTrack(guid, npcID)
	if not tracks[guid] then
		tracks[guid] = { guid = guid, npcID = npcID, samples = 0, distance = {}, before = {}, history = {} }
	end
	return tracks[guid]
end

-- At most one sighting a second for each devilsaur.
local function onSeen(guid, npcID, name, unit)
	local track = getTrack(guid, npcID)
	local now = GetServerTime()
	if track.dead or track.lastSeen == now then
		return
	end
	ns.SetLayerOfDevilsaur(guid)
	if ns.IsLookingAway() then
		-- The player is somewhere else, so there is no telling which route this is.
		-- King Mosh has only one, so at least the time can be saved.
		if npcID == KING_MOSH then
			local store = getStore()
			local old = store.kingMosh
			store.kingMosh = { guid = guid, npcID = npcID, name = name, seen = now, seenMaybe = false,
				killed = old and old.killed, killedMaybe = old and old.killedMaybe, killedGUID = old and old.killedGUID }
		else
			-- One that was seen before is still on the same route.
			for _, record in pairs(getStore()) do
				if record.guid == guid then
					record.seen, record.known = now, nil
				end
			end
		end
		return
	end
	local sinceLastSeen = track.lastSeen and now - track.lastSeen
	if sinceLastSeen and sinceLastSeen >= 20 then
		ns.LogFound(track, sinceLastSeen)
	end
	-- It can come back from the other side, so the old samples say nothing.
	track.isNew = sinceLastSeen and sinceLastSeen >= NEW_SIGHTING
	if track.isNew then
		track.history, track.learnedUntil, track.fought = {}, nil, nil
	end
	track.lastSeen = now
	track.name = name or track.name
	detections = detections + 1
	addSample(track, unit)
	save(track)
	for _, listener in ipairs(listeners) do
		listener(guid, npcID, name, sinceLastSeen)
	end
end

local function onKilled(guid, npcID)
	local track = getTrack(guid, npcID)
	if track.dead or (ns.IsLookingAway() and track.samples == 0 and npcID ~= KING_MOSH) then
		return
	end
	track.dead = true
	ns.SetLayerOfDevilsaur(guid)
	for _, record in pairs(getStore()) do
		if record.killedGUID == guid then
			return -- a corpse that was already saved before a /reload
		end
	end
	if track.samples == 0 and not ns.IsLookingAway() then
		addSample(track)
	end
	save(track, true)
end

local function checkUnit(unit)
	local guid = UnitGUID(unit)
	local npcID = getDevilsaurID(guid)
	if not npcID then
		ns.CheckLayer(unit, guid)
		return nil
	end
	if UnitIsDead(unit) then
		onKilled(guid, npcID)
	else
		onSeen(guid, npcID, UnitName(unit), unit)
	end
	return guid
end

local function onCombatLog()
	local getInfo = C_CombatLog and C_CombatLog.GetCurrentEventInfo or CombatLogGetCurrentEventInfo
	local _, event, _, sourceGUID, sourceName, _, _, destGUID, destName = getInfo()
	local sourceID, destID = getDevilsaurID(sourceGUID), getDevilsaurID(destGUID)
	if destID then
		if event == "UNIT_DIED" or event == "PARTY_KILL" then
			onKilled(destGUID, destID)
		else
			onSeen(destGUID, destID, destName)
		end
	elseif sourceID then
		onSeen(sourceGUID, sourceID, sourceName)
	end
end

local function onEvent(_, event, unit)
	if event == "COMBAT_LOG_EVENT_UNFILTERED" then
		onCombatLog()
	elseif event == "NAME_PLATE_UNIT_ADDED" then
		visible[unit] = getDevilsaurID(UnitGUID(unit)) and UnitGUID(unit) or nil
		checkUnit(unit)
	elseif event == "NAME_PLATE_UNIT_REMOVED" then
		visible[unit] = nil
	elseif event == "UPDATE_MOUSEOVER_UNIT" then
		checkUnit("mouseover")
	elseif event == "PLAYER_TARGET_CHANGED" then
		checkUnit("target")
	end
end

local EVENTS = { "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UPDATE_MOUSEOVER_UNIT", "PLAYER_TARGET_CHANGED",
	"COMBAT_LOG_EVENT_UNFILTERED" }
local NAMEPLATE_DISTANCE = 41 -- yards, the most that the game allows

local hintShown = false

-- Without nameplates, a devilsaur is only noticed when the player points at
-- it, targets it or is near its fight.
local function checkNameplates()
	local shown = GetCVarBool("nameplateShowEnemies")
	local distance = tonumber(GetCVar("nameplateMaxDistance")) or 0
	if hintShown or (shown and distance >= NAMEPLATE_DISTANCE) then
		return
	end
	hintShown = true
	print(string.format("Devilsaur Hunter: enemy nameplates are %s. Type /dst nameplates to turn them on at %d yards, so that devilsaurs are noticed from further away.",
		shown and "limited to " .. distance .. " yards" or "off", NAMEPLATE_DISTANCE))
end

-- "/dst nameplates"
function ns.SetupNameplates()
	SetCVar("nameplateShowEnemies", 1)
	SetCVar("nameplateMaxDistance", NAMEPLATE_DISTANCE)
	print("Devilsaur Hunter: enemy nameplates are on, at up to " .. tostring(GetCVar("nameplateMaxDistance")) .. " yards.")
end

ns.RegisterModule({
	name = "sightings", -- no setting: the warning and the timers both need it
	Enable = function()
		if not frame then
			frame = CreateFrame("Frame")
			frame:SetScript("OnEvent", onEvent)
		end
		deleteOldTimes()
		loadTracks()
		ns.LoadRangeItems()
		for _, event in ipairs(EVENTS) do
			pcall(frame.RegisterEvent, frame, event) -- the combat log could be blocked
		end
		ticker = C_Timer.NewTicker(1, function()
			for unit in pairs(visible) do
				checkUnit(unit)
			end
			checkUnit("target")
			checkUnit("mouseover")
			local now = GetServerTime()
			for _, track in pairs(tracks) do
				if track.lastSeen and track.lastSeen < now then
					updateClock(track, false)
				end
			end
			learnFromTracks()
		end)
		checkNameplates()
	end,
	Disable = function()
		frame:UnregisterAllEvents()
		ticker:Cancel()
		wipe(visible)
		wipe(npcIDs)
	end,
	GetStatus = function()
		return string.format("%d detections, enemy nameplates %s, distance %s, combat log %s", detections,
			GetCVarBool("nameplateShowEnemies") and "on" or "off", tostring(GetCVar("nameplateMaxDistance")),
			frame and frame:IsEventRegistered("COMBAT_LOG_EVENT_UNFILTERED") and "on" or "off")
	end,
})
