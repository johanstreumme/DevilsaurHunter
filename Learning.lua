-- For development, and off unless "/dst learn" turns it on. Learns the walking
-- speed from what the player sees, and logs the sightings so that the routes can
-- be checked and corrected later.
--
-- A sighting is tested against many speeds. Each speed gets a score for how
-- well it explains the sighting, and the scores of all sightings are added up.
local _, ns = ...

local SLOWEST, FASTEST, STEP = 3, 8, 0.1 -- yards per second
local START_ERROR = 1 -- how far off the speed from the database can easily be
local WORST_SCORE = -6 -- so that one odd sighting cannot decide everything
local MEMORY = 0.9 -- older sightings slowly count less
local OTHER_ROUTES = 0.5 -- how much sightings on other routes count
local MIN_TIME = 20 -- seconds that a sighting must cover
local MIN_SAMPLES = 6
local MIN_FIT = -5
local LOG_SIZE = 5000

local jobs = {}
local worker

local function getScores(key)
	local all = ns.db.speedScores
	all[key] = all[key] or { count = 0 }
	return all[key]
end

local speeds = {} -- route key -> learned speed; cleared when there is more to learn from

function ns.ClearSpeeds()
	wipe(speeds)
end

local function findSpeed(key, normal)
	local best, bestScore
	for index = 0, math.floor((FASTEST - SLOWEST) / STEP + 0.5) do
		local speed = SLOWEST + index * STEP
		local score = -((speed - normal) / START_ERROR) ^ 2 / 2
		for other, scores in pairs(ns.db.speedScores) do
			score = score + (scores[index + 1] or 0) * (other == key and 1 or OTHER_ROUTES)
		end
		if not best or score > bestScore then
			best, bestScore = speed, score
		end
	end
	return best
end

-- Returns the walking speed on a route, in yards per second.
function ns.GetWalkSpeed(key, npcID)
	local normal = ns.walkSpeeds[npcID]
	if key == "kingMosh" or not ns.db.settings.learning then
		return normal
	end
	speeds[key] = speeds[key] or findSpeed(key, normal)
	return speeds[key]
end

local function finish(job)
	local best = -math.huge
	for _, fit in ipairs(job.fits) do
		best = math.max(best, fit)
	end
	if best < MIN_FIT then
		return -- not walking on this route
	end
	local scores = getScores(job.key)
	scores.count = scores.count + 1
	for index, fit in ipairs(job.fits) do
		scores[index] = (scores[index] or 0) * MEMORY + math.max(WORST_SCORE, fit - best)
	end
	wipe(speeds)
end

-- Tests one speed per frame, so that the game does not stutter.
local function work()
	local job = jobs[1]
	if not job then
		worker:Hide()
		return
	end
	local speed = SLOWEST + #job.fits * STEP
	if speed > FASTEST + STEP / 2 then
		table.remove(jobs, 1)
		finish(job)
		return
	end
	table.insert(job.fits, ns.GetBestFit(job.key, job.history, speed))
end

-- Learns from the samples of one devilsaur on one route.
function ns.Learn(key, history)
	if not ns.db.settings.learning or key == "kingMosh" or #history < MIN_SAMPLES
		or history[#history].clock - history[1].clock < MIN_TIME then
		return
	end
	local copy = {}
	for i, sample in ipairs(history) do
		copy[i] = { clock = sample.clock, north = sample.north, west = sample.west,
			shortest = sample.shortest, longest = sample.longest,
			behind = sample.behind, facing = sample.facing }
	end
	table.insert(jobs, { key = key, history = copy, fits = {} })
	if not worker then
		worker = CreateFrame("Frame")
		worker:SetScript("OnUpdate", work)
	end
	worker:Show()
end

local function addToLog(line)
	local log = ns.db.log
	if not ns.db.settings.learning then
		return
	end
	if #log >= LOG_SIZE then
		table.remove(log, 1)
	end
	table.insert(log, line)
end

-- One line per sample: time, NPC ID, spawn, the player's x and y on the map,
-- and the shortest and longest distance.
function ns.LogSample(track, sample, fighting)
	addToLog(string.format("%d;%d;%s;%.2f;%.2f;%d;%d%s", GetServerTime(), track.npcID,
		track.guid:match("[^-]+$"), track.x or 0, track.y or 0, sample.shortest, sample.longest, fighting and ";fight" or ""))
end

-- One line when a devilsaur is found again: how long it was out of sight, how
-- much of that it was taken to walk, and how far the player is from the place
-- where it should be. Shows whether it really stays put when nobody is near.
function ns.LogFound(track, unseen)
	local place = ns.GetPlaceOfTrack(track)
	local north, west = UnitPosition("player")
	local last = track.history[#track.history]
	if place and north and last then
		addToLog(string.format("%d;found;%s;%d;%d;%d", GetServerTime(), track.guid:match("[^-]+$"), unseen,
			track.clock - last.clock, math.sqrt((place.north - north) ^ 2 + (place.west - west) ^ 2)))
	end
end

function ns.GetLearningStatus()
	if not ns.db.settings.learning then
		return "learning off"
	end
	local parts = {}
	for _, key in ipairs(ns.routeOrder) do
		local scores = ns.db.speedScores[key]
		if key ~= "kingMosh" then
			table.insert(parts, string.format("%s %.1f (%d)", ns.routeNames[key], ns.GetWalkSpeed(key, 6498), scores and scores.count or 0))
		end
	end
	return "yards a second (times learned): " .. table.concat(parts, ", ") .. "; " .. #ns.db.log .. " log lines"
end
