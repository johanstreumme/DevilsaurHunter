-- The window with the time since each devilsaur was last seen and killed, and
-- an arrow to where it was seen.
local _, ns = ...

local MIN_WIDTH = 220
local KING_MOSH = 6584
local HEADER_HEIGHT = 20
local ROW_HEIGHT = 15
local PADDING = 8
local COLUMN_GAP = 14
local ARROW_SIZE = 12
local ARROW_THICKNESS = 2
local ARROW_INTERVAL = 0.05 -- seconds
local ARRIVED = 5 -- yards; no arrow when this close
local MIN_SCALE, MAX_SCALE = 0.6, 2.5
local COG_TEXTURE = "Interface\\WorldMap\\GEAR_64GREY"
local GRIP_TEXTURE = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-"

local frame
local rows = {}
local textTime, arrowTime = 0, 0

local function formatAge(seconds)
	if seconds < 60 then
		return seconds .. "s ago"
	elseif seconds < 3600 then
		return math.floor(seconds / 60) .. "m ago"
	end
	return string.format("%dh %dm ago", math.floor(seconds / 3600), math.floor(seconds % 3600 / 60))
end

-- Whether the devilsaur was killed after it was last seen, or at that moment.
local function isDead(record)
	return record.killed and record.killed >= record.seen
end

-- For example "Seen 4m ago at 34.5, 28.1, killed 12m ago?", or "Tyrant seen 4m
-- ago" with a name. A "?" means that it could have been the devilsaur of
-- another route.
function ns.GetTimesText(slot, name)
	local seen, seenMaybe, killed, killedMaybe = ns.GetTimes(slot)
	local record = ns.GetRecord(slot)
	local parts = {}
	if seen and not isDead(record) then
		local place = record.x and string.format(" at %.1f, %.1f", record.x, record.y) or ""
		table.insert(parts, "seen " .. formatAge(seen) .. place .. (seenMaybe and "?" or ""))
	end
	if killed then
		table.insert(parts, "killed " .. formatAge(killed) .. (killedMaybe and "?" or ""))
	end
	local text = #parts > 0 and table.concat(parts, ", ") or "not seen"
	if name then
		return name .. " " .. text
	end
	return text:sub(1, 1):upper() .. text:sub(2)
end

local function updateText()
	local width = MIN_WIDTH
	for _, row in ipairs(rows) do
		local npcID = ns.GetLastType(row.slot)
		-- King Mosh's own row does not need his name twice.
		local name = npcID and row.slot ~= "kingMosh" and ns.abilities[npcID].name or nil
		row.times:SetText(ns.GetTimesText(row.slot, name))
		width = math.max(width, PADDING * 2 + ARROW_SIZE + 4 + row.label:GetStringWidth() + COLUMN_GAP
			+ row.times:GetStringWidth())
	end
	frame:SetWidth(math.ceil(width / 10) * 10)
end

-- Creates an arrow from three lines: the shaft and both sides of the head.
local function createArrow(x, y, color)
	local arrow = {}
	for i = 1, 3 do
		arrow[i] = frame:CreateLine(nil, "OVERLAY")
		arrow[i]:SetColorTexture(color[1], color[2], color[3], 1)
		arrow[i]:SetThickness(ARROW_THICKNESS)
		arrow[i]:Hide()
	end

	-- "angle" is counterclockwise, and 0 is up.
	function arrow:Point(angle)
		local radius = ARROW_SIZE / 2
		local upX, upY = -math.sin(angle), math.cos(angle)
		local tipX, tipY = x + upX * radius, y + upY * radius
		local function draw(line, toX, toY)
			line:SetStartPoint("TOPLEFT", frame, tipX, tipY)
			line:SetEndPoint("TOPLEFT", frame, toX, toY)
			line:Show()
		end
		draw(self[1], x - upX * radius, y - upY * radius)
		draw(self[2], x + upY * radius * 0.7, y - upX * radius * 0.7)
		draw(self[3], x - upY * radius * 0.7, y + upX * radius * 0.7)
	end

	function arrow:Hide()
		for i = 1, 3 do
			self[i]:Hide()
		end
	end
	return arrow
end

-- Points each arrow to the devilsaur while it is in view, and to where it was
-- last seen after that, as seen from the direction the player is facing.
local function updateArrows()
	local north, west = UnitPosition("player")
	local facing = GetPlayerFacing()
	local spots = {}
	for _, spot in ipairs(ns.GetEstimates()) do
		spots[spot.slot] = spot
	end
	for _, row in ipairs(rows) do
		local record = ns.GetRecord(row.slot)
		local show = false
		if north and facing and record and ns.GetTimes(row.slot) and not isDead(record) then
			local place = spots[row.slot] or record
			if place.north then
				local dNorth, dWest = place.north - north, place.west - west
				if dNorth * dNorth + dWest * dWest > ARRIVED * ARRIVED then
					show = true
					row.arrow:Point(math.atan2(dWest, dNorth) - facing)
				end
			end
		end
		if not show then
			row.arrow:Hide()
		end
	end
end

local function showRowTooltip(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
	local npcID, name = ns.GetLastType(self.slot)
	if self.slot == "kingMosh" then
		npcID = npcID or KING_MOSH
	end
	GameTooltip:AddLine(npcID and ns.GetTypeText(npcID, name) or "No devilsaur seen here yet", 1, 1, 1)
	GameTooltip:Show()
end

local function hideRowTooltip()
	GameTooltip:Hide()
end

local function addRow(slot, name, color)
	local y = -PADDING - HEADER_HEIGHT - ROW_HEIGHT * #rows
	local arrow = createArrow(PADDING + ARROW_SIZE / 2, y - 5, color)
	local label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	label:SetPoint("TOPLEFT", PADDING + ARROW_SIZE + 4, y)
	label:SetTextColor(color[1], color[2], color[3])
	label:SetText(name)
	local times = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	times:SetPoint("TOPRIGHT", -PADDING, y)

	local hover = CreateFrame("Frame", nil, frame)
	hover.slot = slot
	hover:SetPoint("TOPLEFT", 0, y + 2)
	hover:SetPoint("TOPRIGHT", 0, y + 2)
	hover:SetHeight(ROW_HEIGHT)
	hover:EnableMouse(true)
	hover:SetMouseClickEnabled(false) -- so that the window can still be dragged
	hover:SetScript("OnEnter", showRowTooltip)
	hover:SetScript("OnLeave", hideRowTooltip)

	table.insert(rows, { slot = slot, arrow = arrow, label = label, times = times })
end

-- Keeps the top left corner in place. "left" and "top" are in the units of
-- the whole screen, so that they stay the same when the scale changes.
local function place(left, top, scale)
	frame:SetScale(scale)
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left / scale, top / scale)
end

local function getCorner()
	local scale = frame:GetScale()
	return frame:GetLeft() * scale, frame:GetTop() * scale, scale
end

local function savePlace()
	local left, top, scale = getCorner()
	place(left, top, scale)
	ns.db.timerWindow = { left = left, top = top, scale = scale }
end

-- Dragging the grip makes the whole window larger or smaller, text included.
local function createGrip()
	local grip = CreateFrame("Button", nil, frame)
	grip:SetSize(14, 14)
	grip:SetPoint("BOTTOMRIGHT", -1, 1)
	grip:SetNormalTexture(GRIP_TEXTURE .. "Up")
	grip:SetHighlightTexture(GRIP_TEXTURE .. "Highlight")
	grip:SetPushedTexture(GRIP_TEXTURE .. "Down")

	local left, top
	local function resize()
		local cursorX = GetCursorPosition() / UIParent:GetEffectiveScale()
		local scale = (cursorX - left) / frame:GetWidth()
		place(left, top, math.max(MIN_SCALE, math.min(MAX_SCALE, scale)))
	end
	local function stop()
		if left then
			left, top = nil, nil
			grip:SetScript("OnUpdate", nil)
			savePlace()
		end
	end
	grip:SetScript("OnMouseDown", function()
		left, top = getCorner()
		grip:SetScript("OnUpdate", resize)
	end)
	grip:SetScript("OnMouseUp", stop)
	grip:SetScript("OnHide", stop)
end

local function createCog()
	local cog = CreateFrame("Button", nil, frame)
	cog:SetSize(16, 16)
	cog:SetPoint("TOPRIGHT", -PADDING + 2, -PADDING + 2)
	cog:SetNormalTexture(COG_TEXTURE)
	cog:SetHighlightTexture(COG_TEXTURE, "ADD")
	cog:SetScript("OnClick", ns.OpenOptions)
	cog:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Settings")
		GameTooltip:Show()
	end)
	cog:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
end

local function createWindow()
	frame = CreateFrame("Frame", nil, UIParent)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", function()
		frame:StopMovingOrSizing()
		savePlace()
	end)

	local background = frame:CreateTexture(nil, "BACKGROUND")
	background:SetAllPoints()
	background:SetColorTexture(0, 0, 0, 0.5)

	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", PADDING, -PADDING)
	title:SetText("Devilsaur hunter")

	for _, key in ipairs(ns.routeOrder) do
		addRow(key, ns.routeNames[key], ns.routeColors[key])
	end
	addRow(ns.MOSH_REGULAR_SLOT, "Regular on his path", { 0.8, 0.8, 0.8 })
	frame:SetSize(MIN_WIDTH, PADDING * 2 + HEADER_HEIGHT + ROW_HEIGHT * #rows)
	createGrip()
	createCog()

	local saved = ns.db.timerWindow
	if saved then
		place(saved.left, saved.top, saved.scale)
	else
		frame:SetPoint("RIGHT", UIParent, "RIGHT", -40, 0)
	end

	frame:SetScript("OnUpdate", function(_, elapsed)
		textTime, arrowTime = textTime + elapsed, arrowTime + elapsed
		if textTime >= 1 then
			textTime = 0
			updateText()
		end
		if arrowTime >= ARROW_INTERVAL then
			arrowTime = 0
			updateArrows()
		end
	end)
end

ns.RegisterModule({
	settingKey = "timers",
	Enable = function()
		if not frame then
			createWindow()
		end
		updateText()
		frame:Show()
	end,
	Disable = function()
		frame:Hide()
	end,
	GetStatus = function()
		return #rows .. " rows"
	end,
})
