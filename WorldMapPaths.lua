-- Draws the routes and spawn points on the world map of Un'Goro Crater.
local _, ns = ...

local LINE_THICKNESS = 2.5
local LINE_ALPHA = 0.85
local DOT_SIZE = 12
local DOT_TEXTURE = "Interface\\CharacterFrame\\TempPortraitAlphaMask" -- a white circle

local canvas
local lines = {}
local dots = {}
local enabled = false

local function createDot(size, color, layer)
	local dot = canvas:CreateTexture(nil, layer)
	dot:SetTexture(DOT_TEXTURE)
	dot:SetVertexColor(color[1], color[2], color[3])
	dot.size = size
	return dot
end

local function createCanvas()
	local mapCanvas = WorldMapFrame:GetCanvas()
	canvas = CreateFrame("Frame", nil, mapCanvas)
	canvas:SetAllPoints(mapCanvas)
	-- Above the map itself, below the player and other icons.
	canvas:SetFrameLevel(WorldMapFrame:GetPinFrameLevelsManager():GetValidFrameLevel("PIN_FRAME_LEVEL_DIG_SITE"))

	for i, segment in ipairs(ns.segments) do
		local color = ns.routeColors[segment.key]
		lines[i] = canvas:CreateLine(nil, "ARTWORK")
		lines[i]:SetColorTexture(color[1], color[2], color[3], LINE_ALPHA)
	end
	for key, route in pairs(ns.routes) do
		table.insert(dots, { spawn = route.spawn, outline = createDot(DOT_SIZE + 4, { 0, 0, 0 }, "ARTWORK"),
			fill = createDot(DOT_SIZE, ns.routeColors[key], "OVERLAY") })
	end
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
		lines[i]:SetStartPoint("TOPLEFT", canvas, from.x / 100 * width, -from.y / 100 * height)
		lines[i]:SetEndPoint("TOPLEFT", canvas, to.x / 100 * width, -to.y / 100 * height)
	end
	for _, dot in ipairs(dots) do
		for _, texture in ipairs({ dot.outline, dot.fill }) do
			texture:SetSize(texture.size / scale, texture.size / scale)
			texture:ClearAllPoints()
			texture:SetPoint("CENTER", canvas, "TOPLEFT", dot.spawn[1] / 100 * width, -dot.spawn[2] / 100 * height)
		end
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
