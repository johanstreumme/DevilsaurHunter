-- Draws the routes on the minimap. A route that is out of range gets a marker
-- on the minimap's edge, pointing to the closest part of the route.
local _, ns = ...

local UPDATE_INTERVAL = 0.04 -- seconds
local LINE_THICKNESS = 2
local LINE_ALPHA = 0.8
local OUTLINE_WIDTH = 1 -- on each side of a line
local OUTLINE_ALPHA = 0.25
local MARKER_THICKNESS = 5
local MARKER_LENGTH = 9
local DOT_SIZE = 8
local TAG_SIZE = 16
local AREA_RADIUS = 45 -- yards
local KING_MOSH_RADIUS = 35 -- yards; his circle in Routes.lua
local HOVER_DISTANCE = 5 -- pixels; how close the mouse must be to a line

-- Yards from the middle of the minimap to its edge, by zoom level (0-5).
local OUTDOOR_RADIUS = { [0] = 233.33, 200, 166.67, 133.33, 100, 66.67 }
local INDOOR_RADIUS = { [0] = 150, 120, 90, 60, 40, 25 }

local canvas
local lines = {}
local outlines = {} -- one for each line
local dots = {} -- devilsaurs in view
local areas = {} -- where they were last seen
local hoverSpots = {} -- the areas that show a tooltip
local tag -- marks the targeted devilsaur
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
		outlines[used] = canvas:CreateLine(nil, "ARTWORK") -- below every line
		outlines[used]:SetColorTexture(0, 0, 0, OUTLINE_ALPHA)
	end
	local color = ns.routeColors[key]
	line:SetColorTexture(color[1], color[2], color[3], alpha)
	line.key = key
	line.x1, line.y1, line.x2, line.y2 = x1, y1, x2, y2
	line:SetThickness(thickness)
	outlines[used]:SetThickness(thickness + 2 * OUTLINE_WIDTH)
	for _, part in ipairs({ outlines[used], line }) do
		part:SetStartPoint("CENTER", canvas, x1, y1)
		part:SetEndPoint("CENTER", canvas, x2, y2)
		part:Show()
	end
end

local function hideUnusedLines()
	for i = used + 1, #lines do
		lines[i]:Hide()
		outlines[i]:Hide()
	end
end

-- Returns a function that turns a world position into minimap pixels.
local function getConverter(north, west, facing, yards, pixels)
	local scale = pixels / yards
	local cos, sin = math.cos(facing), math.sin(facing)
	return function(place)
		local x = (west - place.west) * scale
		local y = (place.north - north) * scale
		return x * cos + y * sin, y * cos - x * sin
	end
end

local function draw(toMinimap, pixels)
	local radius = pixels - LINE_THICKNESS
	local inRange, closest = {}, {}
	used = 0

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

local function hideDots(firstDot, firstArea)
	for i = firstDot, #dots do
		dots[i]:Hide()
	end
	for i = firstArea, #areas do
		areas[i]:Hide()
	end
end

-- Runs on every update, because the estimates move and the routes pulsate
-- even when the player stands still.
local function drawEstimates(toMinimap, pixels, yards)
	local estimates, tracked = ns.GetEstimates()
	local alphas = ns.GetRouteAlphas(tracked)
	for i = 1, used do
		lines[i]:SetAlpha(alphas[lines[i].key])
	end

	local areaSize = 2 * AREA_RADIUS * pixels / yards
	local dotCount, areaCount = 0, 0
	wipe(hoverSpots)
	local x, y = toMinimap(ns.GetRoutePlace("kingMosh")) -- also inside his circle
	if x * x + y * y <= pixels * pixels then
		hoverSpots[1] = { slot = "kingMosh", key = "kingMosh", x = x, y = y, radius = KING_MOSH_RADIUS * pixels / yards }
	end
	for _, estimate in ipairs(estimates) do
		local x, y = toMinimap(estimate)
		local distance = math.sqrt(x * x + y * y)
		local size = DOT_SIZE
		local fits = distance <= pixels - areaSize / 2
		if not estimate.inView and fits then
			size = areaSize
		end
		local radius = pixels - DOT_SIZE / 2
		if distance > radius then -- out of range, so keep it on the edge
			x, y = x / distance * radius, y / distance * radius
		end
		if estimate.inView then
			dotCount = dotCount + 1
			dots[dotCount] = dots[dotCount] or ns.CreateDot(canvas, ns.DOT_ALPHA, ns.DOT_ALPHA)
			dots[dotCount]:Place(estimate.key, size, 1.5, "CENTER", x, y)
		else
			areaCount = areaCount + 1
			areas[areaCount] = areas[areaCount] or ns.CreateArea(canvas)
			areas[areaCount]:Place(estimate.key, size, "CENTER", x, y)
			table.insert(hoverSpots,
				{ slot = estimate.slot, key = estimate.key, x = x, y = y, radius = size / 2, isHere = fits })
		end
	end
	hideDots(dotCount + 1, areaCount + 1)

	local target = ns.GetTargetPlace()
	if target then
		local x, y = toMinimap(target)
		local distance = math.sqrt(x * x + y * y)
		local radius = pixels - TAG_SIZE / 2
		if distance > radius then
			x, y = x / distance * radius, y / distance * radius
		end
		tag = tag or ns.CreateTargetTag(canvas)
		tag:Place(target, TAG_SIZE, "CENTER", x, y)
	elseif tag then
		tag:Hide()
	end
end

-- Returns the routes under the mouse as key -> true, and the slots that were
-- last seen under the mouse as slot -> true.
local function getHovered()
	local hovered, here = {}, {}
	if not Minimap:IsMouseOver() then
		return hovered, here
	end
	local cursorX, cursorY = GetCursorPosition()
	local scale = canvas:GetEffectiveScale()
	local centerX, centerY = canvas:GetCenter()
	local x, y = cursorX / scale - centerX, cursorY / scale - centerY
	for i = 1, used do -- the markers on the edge are lines too
		local line = lines[i]
		if not hovered[line.key] then
			local dx, dy = line.x2 - line.x1, line.y2 - line.y1
			local length = dx * dx + dy * dy
			local t = length > 0 and ((x - line.x1) * dx + (y - line.y1) * dy) / length or 0
			t = math.max(0, math.min(1, t))
			local offX, offY = line.x1 + t * dx - x, line.y1 + t * dy - y
			if offX * offX + offY * offY <= HOVER_DISTANCE * HOVER_DISTANCE then
				hovered[line.key] = true
			end
		end
	end
	for _, spot in ipairs(hoverSpots) do
		local offX, offY = spot.x - x, spot.y - y
		if offX * offX + offY * offY <= spot.radius * spot.radius then
			hovered[spot.key] = true
			here[spot.slot] = spot.isHere
		end
	end
	return hovered, here
end

-- Runs all the time. Lines do not react to the mouse by themselves.
local function updateTooltip()
	local hovered, here = getHovered()
	local isOurs = GameTooltip:IsOwned(canvas)
	if not next(hovered) then
		if isOurs then
			GameTooltip:Hide()
		end
	elseif isOurs or not GameTooltip:IsShown() then -- the game's own icons go first
		GameTooltip:SetOwner(canvas, "ANCHOR_CURSOR")
		for _, key in ipairs(ns.routeOrder) do
			if hovered[key] then
				ns.AddTimesToTooltip(key, ns.routeNames[key], ns.GetTextColor(key), here[key])
			end
		end
		GameTooltip:Show()
	end
end

local function update()
	local continent = ns.GetRouteContinent()
	local north, west, _, playerContinent = UnitPosition("player")
	if not continent or not north or playerContinent ~= continent or ns.IsLookingAway() then
		used = 0
		hideUnusedLines()
		hideDots(1, 1)
		wipe(hoverSpots)
		if tag then
			tag:Hide()
		end
		last.north = nil
		return
	end

	local facing = 0
	if GetCVarBool("rotateMinimap") then
		facing = GetPlayerFacing() or 0
	end
	local yards = (IsIndoors() and INDOOR_RADIUS or OUTDOOR_RADIUS)[Minimap:GetZoom()] or OUTDOOR_RADIUS[0]
	local pixels = Minimap:GetWidth() / 2

	local toMinimap = getConverter(north, west, facing, yards, pixels)

	if north ~= last.north or west ~= last.west or facing ~= last.facing
		or yards ~= last.yards or pixels ~= last.pixels then
		last.north, last.west, last.facing, last.yards, last.pixels = north, west, facing, yards, pixels
		draw(toMinimap, pixels)
	end
	drawEstimates(toMinimap, pixels, yards)
end

local function createCanvas()
	canvas = CreateFrame("Frame", nil, Minimap)
	canvas:SetAllPoints(Minimap)
	canvas:SetScript("OnUpdate", function(_, elapsed)
		elapsedTime = elapsedTime + elapsed
		if elapsedTime >= UPDATE_INTERVAL then
			elapsedTime = 0
			update()
			updateTooltip()
		end
	end)
	canvas:SetScript("OnHide", function()
		if GameTooltip:IsOwned(canvas) then
			GameTooltip:Hide()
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
		return string.format("%d lines drawn, map data %s", used, ns.GetRouteContinent() and "ready" or "missing")
	end,
})
