-- Draws the routes on the minimap. A route that is out of range gets a marker
-- on the minimap's edge, pointing to the closest part of the route.
local _, ns = ...

local UPDATE_INTERVAL = 0.04 -- seconds
local LINE_THICKNESS = 2
local LINE_ALPHA = 0.8
local MARKER_THICKNESS = 5
local MARKER_LENGTH = 9

-- Yards from the middle of the minimap to its edge, by zoom level (0-5).
local OUTDOOR_RADIUS = { [0] = 233.33, 200, 166.67, 133.33, 100, 66.67 }
local INDOOR_RADIUS = { [0] = 150, 120, 90, 60, 40, 25 }

local canvas
local continent -- set when the world positions are known
local lines = {}
local used = 0
local elapsedTime = 0
local last = {}

-- Returns the part of a line that is inside the minimap, or nil.
local function clipToCircle(x1, y1, x2, y2, radius)
	local dx, dy = x2 - x1, y2 - y1
	local a = dx * dx + dy * dy
	if a == 0 then
		return nil
	end
	local b = x1 * dx + y1 * dy
	local c = x1 * x1 + y1 * y1 - radius * radius
	local root = b * b - a * c
	if root <= 0 then
		return nil
	end
	root = math.sqrt(root)
	local from = math.max(0, (-b - root) / a)
	local to = math.min(1, (-b + root) / a)
	if from >= to then
		return nil
	end
	return x1 + from * dx, y1 + from * dy, x1 + to * dx, y1 + to * dy
end

local function drawLine(key, thickness, alpha, x1, y1, x2, y2)
	used = used + 1
	local line = lines[used]
	if not line then
		line = canvas:CreateLine(nil, "OVERLAY")
		lines[used] = line
	end
	local color = ns.routeColors[key]
	line:SetColorTexture(color[1], color[2], color[3], alpha)
	line:SetThickness(thickness)
	line:SetStartPoint("CENTER", canvas, x1, y1)
	line:SetEndPoint("CENTER", canvas, x2, y2)
	line:Show()
end

local function hideUnusedLines()
	for i = used + 1, #lines do
		lines[i]:Hide()
	end
end

local function draw(north, west, facing, yards, pixels)
	local scale = pixels / yards
	local cos, sin = math.cos(facing), math.sin(facing)
	local radius = pixels - LINE_THICKNESS
	local inRange, closest = {}, {}
	used = 0

	local function toMinimap(corner)
		local x = (west - corner.west) * scale
		local y = (corner.north - north) * scale
		return x * cos + y * sin, y * cos - x * sin
	end

	for _, segment in ipairs(ns.segments) do
		local key = segment.key
		local fromX, fromY = toMinimap(segment.from)
		local toX, toY = toMinimap(segment.to)
		local x1, y1, x2, y2 = clipToCircle(fromX, fromY, toX, toY, radius)
		if x1 then
			inRange[key] = true
			drawLine(key, LINE_THICKNESS, LINE_ALPHA, x1, y1, x2, y2)
		end
		local distance = math.sqrt(fromX * fromX + fromY * fromY)
		if not closest[key] or distance < closest[key].distance then
			closest[key] = { distance = distance, x = fromX, y = fromY }
		end
	end

	for key, point in pairs(closest) do
		if not inRange[key] then
			local x, y = point.x / point.distance, point.y / point.distance
			local inner = radius - MARKER_LENGTH
			drawLine(key, MARKER_THICKNESS, 1, x * inner, y * inner, x * radius, y * radius)
		end
	end
	hideUnusedLines()
end

local function update()
	continent = continent or ns.AddWorldPositions()
	local north, west, _, playerContinent = UnitPosition("player")
	if not continent or not north or playerContinent ~= continent then
		used = 0
		hideUnusedLines()
		last.north = nil
		return
	end

	local facing = 0
	if GetCVarBool("rotateMinimap") then
		facing = GetPlayerFacing() or 0
	end
	local yards = (IsIndoors() and INDOOR_RADIUS or OUTDOOR_RADIUS)[Minimap:GetZoom()] or OUTDOOR_RADIUS[0]
	local pixels = Minimap:GetWidth() / 2

	if north == last.north and west == last.west and facing == last.facing
		and yards == last.yards and pixels == last.pixels then
		return
	end
	last.north, last.west, last.facing, last.yards, last.pixels = north, west, facing, yards, pixels
	draw(north, west, facing, yards, pixels)
end

local function createCanvas()
	canvas = CreateFrame("Frame", nil, Minimap)
	canvas:SetAllPoints(Minimap)
	canvas:SetScript("OnUpdate", function(_, elapsed)
		elapsedTime = elapsedTime + elapsed
		if elapsedTime >= UPDATE_INTERVAL then
			elapsedTime = 0
			update()
		end
	end)
end

ns.RegisterModule({
	settingKey = "minimapPaths",
	Enable = function()
		if not canvas then
			createCanvas()
		end
		canvas:Show()
	end,
	Disable = function()
		canvas:Hide() -- also stops OnUpdate
	end,
	GetStatus = function()
		return string.format("%d lines drawn, map data %s", used, continent and "ready" or "missing")
	end,
})
