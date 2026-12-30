-- Works out where a devilsaur is on its route while it is in view, and where it
-- was when it went out of sight. Also makes the route of the one last seen pulsate.
local _, ns = ...

local MAX_ESTIMATE_AGE = 10 * 60 -- seconds; a lap takes 4-8 minutes, so errors grow fast
local GRID = 10 -- yards between the places that are tried on a route
local ROUTE_ERROR = 10 -- yards that the route or the range can be off
local SPEED_ERROR = 0.05 -- share of the walked distance that can be off
local FULL_SAMPLES = 10
local CAMERA_DISTANCE = 12 -- yards that the camera is behind the player
local CAMERA_ERROR = 12
local CAMERA_WORST = 2 -- the camera can be turned away from where the player faces

-- How well a place fits is 0 at best, and lower when it is worse.
local WORST_FIT = -12
local PEAK_EDGE = 2
local OTHER_FIT = 1 -- another place this much worse is still possible
local KNOW_POSITION = 40 -- yards
local LOSE_POSITION = 60 -- yards
local MIN_WATCH = 3 -- seconds before the position can be known
local KEEP_FIT = 1.5 -- how much worse the expected place may be
local SAME_SPOT = 40 -- yards around the expected place
local IN_VIEW = 2 -- seconds since it was seen
local TARGET_RANGE = 60 -- yards
local AREA_ALPHA = 0.5
ns.DOT_ALPHA = 0.5 -- of devilsaurs in view
local OUTLINE_PARTS = 16
local PULSE_TIME = 1.6 -- seconds
local PULSE_LOW = 0.45
local KILLED_ALPHA = 0.75

local enabled = false
local paths -- built the first time they are needed

-- Returns the place on a route that is "progress" yards from its first point.
local function getPlace(path, progress)
	progress = progress % path.length
	local low, high = 1, #path
	while high - low > 1 do
		local middle = math.floor((low + high) / 2)
		if path[middle].start <= progress then
			low = middle
		else
			high = middle
		end
	end
	local from, to = path[low], path[high]
	local length = to.start - from.start
	local t = length > 0 and (progress - from.start) / length or 0
	return from.north + t * (to.north - from.north), from.west + t * (to.west - from.west),
		from.x + t * (to.x - from.x), from.y + t * (to.y - from.y)
end

local function buildPaths()
	local result = {}
	for key, route in pairs(ns.routes) do
		local corners, total = {}, 0
		for i = 1, #route.points, 2 do
			local x, y = route.points[i], route.points[i + 1]
			local _, position = C_Map.GetWorldPosFromMapPos(ns.UNGORO_MAP_ID, CreateVector2D(x / 100, y / 100))
			if not position then
				return nil
			end
			local north, west = position:GetXY()
			corners[#corners + 1] = { x = x, y = y, north = north, west = west }
		end
		corners[#corners + 1] = corners[1] -- the route is a loop
		for i, corner in ipairs(corners) do
			local before = corners[i - 1]
			if before then
				total = total + math.sqrt((corner.north - before.north) ^ 2 + (corner.west - before.west) ^ 2)
			end
			-- "start" is the distance from the first point, in yards.
			corners[i] = { x = corner.x, y = corner.y, north = corner.north, west = corner.west, start = total }
		end
		corners.length = total
		corners.oneWay = route.oneWay
		corners.grid = {}
		for progress = 0, total - GRID / 2, GRID do
			local north, west, x, y = getPlace(corners, progress)
			table.insert(corners.grid, { north = north, west = west, x = x, y = y })
		end
		local _, position = C_Map.GetWorldPosFromMapPos(ns.UNGORO_MAP_ID, CreateVector2D(route.spawn[1] / 100, route.spawn[2] / 100))
		if not position then
			return nil
		end
		local north, west = position:GetXY()
		corners.spawn = { x = route.spawn[1], y = route.spawn[2], north = north, west = west }
		result[key] = corners
	end
	return result
end

-- Tries every place on the route: had the devilsaur been there at the time of
-- the last sample, would it have been at the right distance in each sample?
-- "way" is 1, or -1 for the other way around. Returns how well each place
-- fits, and the number of the best one.
local function getFits(path, history, speed, speedError, way)
	local now = history[#history].clock
	local grid = path.grid
	local size = #grid
	-- Samples in a row are much alike, so many of them do not count in full.
	local weight = math.min(1, FULL_SAMPLES / #history) / 2
	local fits = {}
	local best = 1
	for i = 1, size do
		local sum = 0
		for _, sample in ipairs(history) do
			local walked = speed * (now - sample.clock)
			local place = grid[(i - 1 - way * math.floor(walked / GRID + 0.5)) % size + 1]
			local distance = math.sqrt((place.north - sample.north) ^ 2 + (place.west - sample.west) ^ 2)
			local off = math.max(sample.shortest - distance, distance - sample.longest, 0)
			-- The speed is not exact, so old samples count less.
			sum = sum + (off / (ROUTE_ERROR + speedError * walked)) ^ 2
			if sample.behind ~= nil and sample.facing then
				-- How far in front of the camera this place is.
				local ahead = (place.north - sample.north) * math.cos(sample.facing)
					+ (place.west - sample.west) * math.sin(sample.facing) + CAMERA_DISTANCE
				local wrong = sample.behind and ahead or -ahead
				if wrong > 0 then
					sum = sum + math.min(CAMERA_WORST, (wrong / CAMERA_ERROR) ^ 2)
				end
			end
		end
		fits[i] = -sum * weight
		if fits[i] > fits[best] then
			best = i
		end
	end
	return fits, best
end

-- Returns how well a speed explains the samples, for Learning.lua.
function ns.GetBestFit(key, history, speed)
	paths = paths or buildPaths()
	if not paths then
		return -math.huge
	end
	local path = paths[key]
	local fits, best = getFits(path, history, speed, 0, 1)
	local result = fits[best]
	if path.oneWay then
		fits, best = getFits(path, history, speed, 0, -1)
		result = math.max(result, fits[best])
	end
	return result
end

-- Finds how far along the route a devilsaur is, and in which direction it
-- walks. The points of a route are in walking order, so a place on it also has
-- a direction; most routes go back the same way, with other points.
--
-- "history" has samples from while it was in view: the clock, the player's
-- position, and the shortest and longest distance it could be at. "expected"
-- is where it should be if the last estimate was right, or nil. Returns the
-- most likely place, in yards from the first point, or nil. Also returns
-- whether the position is known (no place further away fits as well),
-- whether the place still agrees with "expected", and the way around: 1, or
-- -1 when it walks the points in the opposite order.
function ns.FindProgress(key, npcID, history, expected, expectedWay, wasKnown)
	paths = paths or buildPaths()
	local path = paths and key ~= "kingMosh" and paths[key]
	if not path or #history == 0 then
		return nil
	end
	local speed = ns.GetWalkSpeed(key, npcID)
	local way = 1
	local fits, best = getFits(path, history, speed, SPEED_ERROR, way)
	local size = #fits
	local otherFits, otherBest
	if path.oneWay then
		otherFits, otherBest = getFits(path, history, speed, SPEED_ERROR, -1)
	end
	local function switchWay()
		fits, best, otherFits, otherBest = otherFits, otherBest, fits, best
		way = -way
	end
	if otherFits and otherFits[otherBest] > fits[best] then
		switchWay()
	end
	if fits[best] < WORST_FIT then
		return nil -- it is not on this route, or not walking
	end

	-- Two directions often fit about as well. Then the place that was expected
	-- is kept, so that the dot does not jump back and forth.
	local kept = false
	local expectedFits = expectedWay == way and fits or otherFits
	if expected and expectedFits then
		local reach = math.floor(SAME_SPOT / GRID)
		local middle = math.floor(expected / GRID + 0.5)
		local near
		for offset = -reach, reach do
			local i = (middle + offset) % size + 1
			if not near or expectedFits[i] > expectedFits[near] then
				near = i
			end
		end
		if expectedFits[near] >= fits[best] - KEEP_FIT then
			if expectedWay ~= way then
				switchWay()
			end
			best = near
			kept = true
		end
	end

	-- The position is known when every place that is still possible is close to
	-- the best one. It takes a bit more doubt to lose it again.
	local known = history[#history].clock - history[1].clock >= MIN_WATCH
	local limit = wasKnown and kept and LOSE_POSITION or KNOW_POSITION
	local place = path.grid[best]
	local function check(someFits)
		for i, fit in ipairs(someFits or {}) do
			if fit >= fits[best] - OTHER_FIT then
				local other = path.grid[i]
				if (other.north - place.north) ^ 2 + (other.west - place.west) ^ 2 > limit * limit then
					known = false
					return
				end
			end
		end
	end
	check(fits)
	check(otherFits)

	-- Takes the average of the best place and the ones next to it.
	local sum, total = 0, 0
	local function add(step, from)
		for offset = from, size / 2 - 1 do
			local fit = fits[(best - 1 + step * offset) % size + 1]
			if fit < fits[best] - PEAK_EDGE then
				return
			end
			local share = math.exp(fit - fits[best])
			sum, total = sum + share * step * offset, total + share
		end
	end
	add(1, 0)
	add(-1, 1)
	return ((best - 1 + sum / total) * GRID) % path.length, known, kept, way
end

-- Returns the place where the devilsaur of a record should be now.
local function getRecordPlace(key, record)
	local track = ns.GetTrack(record.guid)
	local walked = track and record.clock and track.clock - record.clock or 0
	return getPlace(paths[key], record.progress + (record.way or 1) * walked * ns.GetWalkSpeed(key, record.npcID))
end

-- Returns the place of a slot's devilsaur on its route: at "progress" if that
-- is known, and otherwise the part of the route that is closest to the player.
function ns.GetRoutePlace(slot, progress, playerNorth, playerWest)
	paths = paths or buildPaths()
	local path = paths and paths[slot]
	if not path then
		return nil
	end
	if path == paths.kingMosh then
		return path.spawn -- he stays close to it
	elseif progress and not ns.db.settings.noEstimates then
		local north, west, x, y = getPlace(path, progress)
		return { north = north, west = west, x = x, y = y }
	end
	local closest, shortest
	for _, place in ipairs(path.grid) do
		local distance = (place.north - playerNorth) ^ 2 + (place.west - playerWest) ^ 2
		if not closest or distance < shortest then
			closest, shortest = place, distance
		end
	end
	return closest
end

-- Returns the place where a tracked devilsaur should be now, or nil.
function ns.GetPlaceOfTrack(track)
	paths = paths or buildPaths()
	if not paths then
		return nil
	end
	for key in pairs(ns.routes) do
		local record = ns.GetRecord(key)
		if record and record.guid == track.guid and record.progress then
			local north, west = getRecordPlace(key, record)
			return { north = north, west = west }
		end
	end
end

-- Adds the place of a devilsaur to the list: where it is while it is in view,
-- and where it was last seen after that. Returns when it was last seen, or nil
-- if that is too long ago or it was killed. King Mosh has no
-- route, so his exact place is never estimated.
local function addEstimate(list, key)
	local record = ns.GetRecord(key)
	if not record or not record.seen then
		return nil
	end
	local age = GetServerTime() - record.seen
	if age > MAX_ESTIMATE_AGE or (record.killed and record.killed >= record.seen) then
		return nil
	end
	local inView = age <= IN_VIEW
	local spot = { key = key, slot = key, inView = inView }
	local place
	if not inView then
		place = record -- where it was on its route when it was last seen
	elseif key == "kingMosh" or not record.known or ns.db.settings.noEstimates then
		return record.seen -- no dot at all is better than a guess
	else
		local north, west, x, y = getRecordPlace(key, record)
		place = { north = north, west = west, x = x, y = y }
	end
	if not place.north then
		return record.seen
	end
	spot.north, spot.west, spot.x, spot.y = place.north, place.west, place.x, place.y
	list[#list + 1] = spot
	return record.seen
end

-- Returns a list of places with key (of the route), slot, inView, x, y, north and
-- west, never more than one for each route. Also returns the key of the route
-- whose devilsaur was seen last: that is the one the player is tracking.
function ns.GetEstimates()
	local list = {}
	if not enabled then
		return list
	end
	paths = paths or buildPaths()
	if not paths then
		return list
	end

	local tracked, trackedSeen
	local function add(key)
		local seen = addEstimate(list, key)
		if seen and (not trackedSeen or seen > trackedSeen) then
			tracked, trackedSeen = key, seen
		end
	end

	for _, key in ipairs(ns.routeOrder) do
		add(key)
	end
	return list, tracked
end

-- Returns the place of the devilsaur that the player has targeted, or nil. It has
-- north, west, x, y, and isCertain. If the position is not certain, it is the
-- part of the route that is closest to the player, so only when it is near.
function ns.GetTargetPlace()
	local guid = UnitGUID("target")
	if not guid or UnitIsDead("target") or ns.IsLookingAway() then
		return nil
	end
	local found
	for _, slot in ipairs(ns.routeOrder) do
		local record = ns.GetRecord(slot)
		if record and record.guid == guid and record.seen and GetServerTime() - record.seen <= IN_VIEW then
			found = slot
		end
	end
	if not found then
		return nil
	end
	local record = ns.GetRecord(found)
	paths = paths or buildPaths()
	if paths and record.known and not ns.db.settings.noEstimates then
		local north, west, x, y = getRecordPlace(found, record)
		return { north = north, west = west, x = x, y = y, isCertain = true }
	end
	local _, longest = ns.GetRange("target")
	local playerNorth, playerWest = UnitPosition("player")
	if not longest or longest > TARGET_RANGE or not playerNorth then
		return nil
	end
	local place = ns.GetRoutePlace(found, nil, playerNorth, playerWest)
	return place and { north = place.north, west = place.west, x = place.x, y = place.y, isCertain = false }
end

-- Whether the devilsaur of a route was killed and cannot be back for sure yet.
local function isKilled(key)
	local record = ns.GetRecord(key)
	if not record or not record.killed or (record.seen and record.seen > record.killed) then
		return false
	end
	local range = ns.respawnTimes[key] or ns.respawnTimes.devilsaur
	return GetServerTime() - record.killed < range[2]
end

-- Returns the opacity of every route right now, by key: pulsating for the one
-- that the player is tracking, and fainter while its devilsaur is dead.
function ns.GetRouteAlphas(tracked)
	local wave = (1 + math.cos(GetTime() / PULSE_TIME * 2 * math.pi)) / 2
	local alphas = {}
	for _, key in ipairs(ns.routeOrder) do
		if key == tracked then
			alphas[key] = PULSE_LOW + (1 - PULSE_LOW) * wave
		else
			alphas[key] = isKilled(key) and KILLED_ALPHA or 1
		end
	end
	return alphas
end

local DOT_TEXTURE = "Interface\\CharacterFrame\\TempPortraitAlphaMask" -- a white circle

-- Creates a colored dot with a black outline.
function ns.CreateDot(parent, alpha, outlineAlpha)
	local dot = { outline = {} }
	dot.fill = parent:CreateTexture(nil, "OVERLAY", nil, 6)
	dot.fill:SetTexture(DOT_TEXTURE)
	-- The outline is made of short lines. A black circle behind the dot would
	-- shine through when the dot is see-through.
	for i = 1, OUTLINE_PARTS do
		dot.outline[i] = parent:CreateLine(nil, "OVERLAY", nil, 7)
		dot.outline[i]:SetColorTexture(0, 0, 0, outlineAlpha)
	end

	function dot:Place(key, size, lineWidth, point, x, y)
		local color = ns.routeColors[key]
		self.fill:SetVertexColor(color[1], color[2], color[3], alpha)
		self.fill:SetSize(size, size)
		self.fill:ClearAllPoints()
		self.fill:SetPoint("CENTER", parent, point, x, y)
		self.fill:Show()
		local radius = (size + lineWidth) / 2
		local function corner(i)
			local angle = i / OUTLINE_PARTS * 2 * math.pi
			return x + radius * math.cos(angle), y + radius * math.sin(angle)
		end
		for i, line in ipairs(self.outline) do
			local fromX, fromY = corner(i - 1)
			local toX, toY = corner(i)
			line:SetThickness(lineWidth)
			line:SetStartPoint(point, parent, fromX, fromY)
			line:SetEndPoint(point, parent, toX, toY)
			line:Show()
		end
	end

	function dot:Hide()
		self.fill:Hide()
		for _, line in ipairs(self.outline) do
			line:Hide()
		end
	end
	return dot
end

-- Creates the skull that marks the targeted devilsaur. It is see-through when the
-- position is not certain.
function ns.CreateTargetTag(parent)
	local tag = CreateFrame("Frame", nil, parent) -- a frame of its own, to be on top
	local icon = tag:CreateTexture(nil, "OVERLAY")
	icon:SetAllPoints()
	icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_8")

	function tag:Place(place, size, point, x, y)
		self:SetSize(size, size)
		self:ClearAllPoints()
		self:SetPoint("CENTER", parent, point, x, y)
		self:SetAlpha(place.isCertain and 1 or 0.6)
		self:Show()
	end
	return tag
end

-- Creates a see-through area.
function ns.CreateArea(parent)
	local area = parent:CreateTexture(nil, "OVERLAY", nil, 5)
	area:SetTexture(DOT_TEXTURE)

	function area:Place(key, size, point, x, y)
		local color = ns.routeColors[key]
		self:SetVertexColor(color[1], color[2], color[3], AREA_ALPHA)
		self:SetSize(size, size)
		self:ClearAllPoints()
		self:SetPoint("CENTER", parent, point, x, y)
		self:Show()
	end
	return area
end

ns.RegisterModule({
	name = "estimates", -- no setting of its own: the pulsating route always works
	Enable = function()
		enabled = true
	end,
	Disable = function()
		enabled = false
	end,
	GetStatus = function()
		local list, tracked = ns.GetEstimates()
		return string.format("%d positions, tracking %s", #list, tracked or "nothing")
	end,
})
