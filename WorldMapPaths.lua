-- Draws the routes and spawn points on the world map of Un'Goro Crater.
local _, ns = ...

local LINE_THICKNESS = 2.5
local LINE_ALPHA = 0.85
local OUTLINE_WIDTH = 1 -- on each side of a line
local OUTLINE_ALPHA = 0.25
local HOVER_DISTANCE = 6 -- how close the mouse must be to a line
local HOVER_INTERVAL = 0.1 -- seconds
local DOT_SIZE = 6
local ESTIMATE_SIZE = 12
local AREA_SIZE = 26
local TAG_SIZE = 22
local PULSE_INTERVAL = 0.05 -- seconds

local canvas
local lines = {}
local outlines = {}
local dots = {} -- spawn points
local estimateDots = {} -- devilsaurs in view
local areas = {} -- where they were last seen
local tag -- marks the targeted devilsaur
local enabled = false

-- For example "Last seen: Tyrant Devilsaur (fear)" and "4m ago at 74.0, 47.7".
-- "isHere" is true when the mouse is on the place where it was last seen.
function ns.AddTimesToTooltip(slot, title, color, isHere)
	GameTooltip:AddLine(title, color[1], color[2], color[3])
	local npcID, name = ns.GetLastType(slot)
	if npcID then
		GameTooltip:AddLine((isHere and "Last seen here: " or "Last seen: ") .. ns.GetTypeText(npcID, name), 1, 1, 1)
	end
	GameTooltip:AddLine(ns.GetTimesText(slot), 1, 1, 1)
	local respawn = ns.GetRespawnText(slot)
	if respawn then
		GameTooltip:AddLine(respawn, 0.6, 1, 0.6) -- light green
	end
end

-- Returns the routes under the mouse as key -> true, how many there are, and
-- the slots that were last seen under the mouse as slot -> true.
local function getHoveredRoutes()
	local cursorX, cursorY = GetCursorPosition()
	local effectiveScale = canvas:GetEffectiveScale()
	local left, top = canvas:GetLeft(), canvas:GetTop()
	if not left or not WorldMapFrame:GetCanvasContainer():IsMouseOver() then
		return {}, 0, {}
	end
	local x, y = cursorX / effectiveScale - left, top - cursorY / effectiveScale
	local width, height = canvas:GetSize()
	local reach = HOVER_DISTANCE / WorldMapFrame:GetCanvasScale()

	local hovered, count = {}, 0
	for _, segment in ipairs(ns.segments) do
		if not hovered[segment.key] then
			local fromX, fromY = segment.from.x / 100 * width, segment.from.y / 100 * height
			local dx, dy = segment.to.x / 100 * width - fromX, segment.to.y / 100 * height - fromY
			local t = ((x - fromX) * dx + (y - fromY) * dy) / (dx * dx + dy * dy)
			t = math.max(0, math.min(1, t))
			local offX, offY = fromX + t * dx - x, fromY + t * dy - y
			if offX * offX + offY * offY <= reach * reach then
				hovered[segment.key] = true
				count = count + 1
			end
		end
	end

	-- The spawn points, which also covers the middle of King Mosh's circle.
	for key, route in pairs(ns.routes) do
		local offX, offY = route.spawn[1] / 100 * width - x, route.spawn[2] / 100 * height - y
		if not hovered[key] and offX * offX + offY * offY <= reach * reach then
			hovered[key] = true
			count = count + 1
		end
	end

	local here = {}
	local radius = AREA_SIZE / 2 / WorldMapFrame:GetCanvasScale()
	for _, spot in ipairs(ns.GetEstimates()) do
		local offX, offY = spot.x / 100 * width - x, spot.y / 100 * height - y
		if not spot.inView and offX * offX + offY * offY <= radius * radius then
			here[spot.slot] = true
			if not hovered[spot.key] then
				hovered[spot.key] = true
				count = count + 1
			end
		end
	end
	return hovered, count, here
end

-- Runs while the map is open. Lines do not react to the mouse by themselves.
local function updateTooltip()
	local hovered, count, here = getHoveredRoutes()
	local isOurs = GameTooltip:IsOwned(canvas)
	if count == 0 then
		if isOurs then
			GameTooltip:Hide()
		end
		return
	end
	if GameTooltip:IsShown() and not isOurs then
		return -- another icon on the map is showing its tooltip
	end

	GameTooltip:SetOwner(canvas, "ANCHOR_CURSOR")
	for _, key in ipairs(ns.routeOrder) do
		if hovered[key] then
			ns.AddTimesToTooltip(key, ns.routeNames[key], ns.GetTextColor(key), here[key])
		end
	end
	GameTooltip:Show()
end

local function drawEstimates()
	local estimates, tracked = ns.GetEstimates()
	local alphas = ns.GetRouteAlphas(tracked)
	for i, segment in ipairs(ns.segments) do
		lines[i]:SetAlpha(alphas[segment.key])
	end

	local width, height = canvas:GetSize()
	local scale = WorldMapFrame:GetCanvasScale()
	local dotCount, areaCount = 0, 0
	for _, estimate in ipairs(estimates) do
		local x, y = estimate.x / 100 * width, -estimate.y / 100 * height
		if estimate.inView then
			dotCount = dotCount + 1
			estimateDots[dotCount] = estimateDots[dotCount] or ns.CreateDot(canvas, ns.DOT_ALPHA, ns.DOT_ALPHA)
			estimateDots[dotCount]:Place(estimate.key, ESTIMATE_SIZE / scale, 2 / scale, "TOPLEFT", x, y)
		else
			areaCount = areaCount + 1
			areas[areaCount] = areas[areaCount] or ns.CreateArea(canvas)
			areas[areaCount]:Place(estimate.key, AREA_SIZE / scale, "TOPLEFT", x, y)
		end
	end
	for i = dotCount + 1, #estimateDots do
		estimateDots[i]:Hide()
	end
	for i = areaCount + 1, #areas do
		areas[i]:Hide()
	end

	local target = ns.GetTargetPlace()
	if target then
		tag = tag or ns.CreateTargetTag(canvas)
		tag:Place(target, TAG_SIZE / scale, "TOPLEFT", target.x / 100 * width, -target.y / 100 * height)
	elseif tag then
		tag:Hide()
	end
end

local function createCanvas()
	local mapCanvas = WorldMapFrame:GetCanvas()
	canvas = CreateFrame("Frame", nil, mapCanvas)
	canvas:SetAllPoints(mapCanvas)
	-- Above the map itself, below the player and other icons.
	canvas:SetFrameLevel(WorldMapFrame:GetPinFrameLevelsManager():GetValidFrameLevel("PIN_FRAME_LEVEL_DIG_SITE"))

	for i, segment in ipairs(ns.segments) do
		local color = ns.routeColors[segment.key]
		outlines[i] = canvas:CreateLine(nil, "BORDER") -- below every line
		outlines[i]:SetColorTexture(0, 0, 0, OUTLINE_ALPHA)
		lines[i] = canvas:CreateLine(nil, "ARTWORK")
		lines[i]:SetColorTexture(color[1], color[2], color[3], LINE_ALPHA)
	end
	for key, route in pairs(ns.routes) do
		table.insert(dots, { key = key, spawn = route.spawn, dot = ns.CreateDot(canvas, 1, OUTLINE_ALPHA) })
	end

	local elapsedTime, pulseTime = 0, 0
	canvas:SetScript("OnUpdate", function(_, elapsed)
		elapsedTime, pulseTime = elapsedTime + elapsed, pulseTime + elapsed
		if pulseTime >= PULSE_INTERVAL then
			pulseTime = 0
			drawEstimates()
		end
		if elapsedTime >= HOVER_INTERVAL then
			elapsedTime = 0
			updateTooltip()
		end
	end)
	canvas:SetScript("OnHide", function()
		if GameTooltip:IsOwned(canvas) then
			GameTooltip:Hide()
		end
	end)
end

local function refresh()
	if not enabled or WorldMapFrame:GetMapID() ~= ns.UNGORO_MAP_ID then
		if canvas then
			canvas:Hide()
		end
		return
	end
	if not canvas then
		createCanvas()
	end

	-- The canvas is scaled when the map zooms. Dividing by the scale keeps the
	-- lines and dots the same size on the screen.
	local mapCanvas = WorldMapFrame:GetCanvas()
	local width, height = mapCanvas:GetSize()
	local scale = WorldMapFrame:GetCanvasScale()

	for i, segment in ipairs(ns.segments) do
		local from, to = segment.from, segment.to
		lines[i]:SetThickness(LINE_THICKNESS / scale)
		outlines[i]:SetThickness((LINE_THICKNESS + 2 * OUTLINE_WIDTH) / scale)
		for _, line in ipairs({ outlines[i], lines[i] }) do
			line:SetStartPoint("TOPLEFT", canvas, from.x / 100 * width, -from.y / 100 * height)
			line:SetEndPoint("TOPLEFT", canvas, to.x / 100 * width, -to.y / 100 * height)
		end
	end
	for _, spawnPoint in ipairs(dots) do
		spawnPoint.dot:Place(spawnPoint.key, DOT_SIZE / scale, 1.5 / scale, "TOPLEFT",
			spawnPoint.spawn[1] / 100 * width, -spawnPoint.spawn[2] / 100 * height)
	end
	canvas:Show()
end

local provider

ns.RegisterModule({
	settingKey = "worldMapPaths",
	Enable = function()
		enabled = true
		if not provider then
			provider = CreateFromMixins(MapCanvasDataProviderMixin)
			provider.RefreshAllData = refresh
			provider.OnCanvasScaleChanged = refresh
			provider.OnCanvasSizeChanged = refresh
			WorldMapFrame:AddDataProvider(provider)
		end
		if WorldMapFrame:IsShown() then
			refresh()
		end
	end,
	Disable = function()
		enabled = false
		refresh()
	end,
	GetStatus = function()
		return string.format("%d lines created", #lines)
	end,
})
