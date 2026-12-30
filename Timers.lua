-- The window with the time since each devilsaur was last seen and killed, and
-- an arrow to where it was seen.
local _, ns = ...

local MIN_WIDTH = 220
local KING_MOSH = 6584
local HEADER_HEIGHT = 20
local ROW_HEIGHT = 15
local PADDING = 8
local COLUMN_GAP = 14
local ARROW_SIZE = 14
local ARROW_TEXTURE = "Interface\\AddOns\\DevilsaurHunter\\Textures\\Arrow" -- points up
local ARROW_STEP = math.pi / 8 -- 22.5 degrees
local ARROW_INTERVAL = 0.05 -- seconds
local IN_VIEW = 3 -- seconds since it was seen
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
	return ">" .. math.floor(seconds / 3600) .. "h ago"
end

-- Whether the devilsaur was killed after it was last seen, or at that moment.
local function isDead(record)
	return record.killed and record.killed >= record.seen
end

-- When and where the devilsaur was seen, or nil if it was killed after that. For
-- example "4m ago at 34.5, 28.1". While it is in view: "at 34.5, 28.1", or "in
-- view" as long as the position is not known.
local function getSeenText(slot)
	local seen = ns.GetTimes(slot)
	local record = ns.GetRecord(slot)
	if not seen or isDead(record) then
		return nil
	end
	local place = record.x and string.format("at %.1f, %.1f", record.x, record.y)
	if seen < IN_VIEW then
		return record.known and place or "in view", true
	end
	return formatAge(seen) .. (place and " " .. place or "")
end

-- For example "4m ago at 34.5, 28.1, killed 12m ago", or "Tyrant 4m ago" with a
-- name. The list ("isShort") only has one of the two: the kill, unless there is
-- none or the devilsaur is in view.
function ns.GetTimesText(slot, npcID, isShort)
	local _, _, killed = ns.GetTimes(slot)
	local seenText, inView = getSeenText(slot)
	local killedText = killed and "killed " .. formatAge(killed)
	local text
	if seenText and killedText then
		text = isShort and (inView and seenText or killedText) or seenText .. ", " .. killedText
	else
		text = seenText or killedText or "not seen"
	end
	if npcID then
		return ns.ColorName(npcID, ns.abilities[npcID].name) .. " " .. text
	end
	return text:sub(1, 1):upper() .. text:sub(2)
end

-- Returns when a killed devilsaur should be back, for example "Respawns in about
-- 6-11m", or nil if it was not killed or has been seen since then.
function ns.GetRespawnText(slot)
	local seen, _, killed = ns.GetTimes(slot)
	if not killed or (seen and not isDead(ns.GetRecord(slot))) then
		return nil
	end
	local range = ns.respawnTimes[slot] or ns.respawnTimes.devilsaur
	local from, to = range[1] - killed, range[2] - killed
	if to <= 0 then
		return "May be back, if nobody killed it again"
	elseif from <= 0 then
		return "Can respawn any moment"
	end
	local unit, letter = 60, "m"
	if from >= 2 * 3600 then
		unit, letter = 3600, "h"
	end
	return string.format("Respawns in about %d-%d%s", math.ceil(from / unit), math.ceil(to / unit), letter)
end

local function updateText()
	local width = MIN_WIDTH
	for _, row in ipairs(rows) do
		local npcID = ns.GetLastType(row.slot)
		-- King Mosh's own row does not need his name twice.
		row.times:SetText(ns.GetTimesText(row.slot, row.slot ~= "kingMosh" and npcID or nil, true))
		width = math.max(width, PADDING * 2 + ARROW_SIZE + 4 + row.label:GetStringWidth() + COLUMN_GAP
			+ row.times:GetStringWidth())
	end
	frame:SetWidth(math.ceil(width / 10) * 10)
end

-- Points each arrow to the dot or the "last seen" area on the maps, as seen from
-- the direction the player is facing. Without one of those, there is no arrow.
local function updateArrows()
	local north, west = UnitPosition("player")
	local facing = GetPlayerFacing()
	local spots = {}
	for _, spot in ipairs(ns.GetEstimates()) do
		spots[spot.slot] = spot
	end
	for _, row in ipairs(rows) do
		local spot = spots[row.slot]
		local show = false
		if north and facing and spot then
			local dNorth, dWest = spot.north - north, spot.west - west
			if dNorth * dNorth + dWest * dWest > ARRIVED * ARRIVED then
				show = true
				local angle = math.atan2(dWest, dNorth) - facing
				row.arrow:SetRotation(math.floor(angle / ARROW_STEP + 0.5) * ARROW_STEP)
			end
		end
		row.arrow:SetShown(show)
	end
end

local function showRowTooltip(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
	local npcID, name = ns.GetLastType(self.slot)
	if self.slot == "kingMosh" then
		npcID = npcID or KING_MOSH
	end
	GameTooltip:AddLine(npcID and ns.GetTypeText(npcID, name) or "No devilsaur seen here yet", 1, 1, 1)
	local respawn = ns.GetRespawnText(self.slot)
	if respawn then
		GameTooltip:AddLine(respawn, 0.6, 1, 0.6)
	end
	local record = ns.GetRecord(self.slot)
	if record and record.killed then
		local seenText, inView = getSeenText(self.slot)
		if seenText and not inView then -- the list only shows the kill
			GameTooltip:AddLine("Last seen: " .. seenText, 1, 1, 1)
		end
		-- The player's own clock, not the realm's
		GameTooltip:AddLine("Last killed: " .. date("%Y-%m-%d %H:%M", record.killed), 1, 1, 1)
	end
	GameTooltip:Show()
end

local function hideRowTooltip()
	GameTooltip:Hide()
end

local function addRow(slot, name, color)
	local y = -PADDING - HEADER_HEIGHT - ROW_HEIGHT * #rows
	local arrow = frame:CreateTexture(nil, "OVERLAY")
	arrow:SetTexture(ARROW_TEXTURE)
	arrow:SetVertexColor(color[1], color[2], color[3])
	arrow:SetSize(ARROW_SIZE, ARROW_SIZE)
	arrow:SetPoint("CENTER", frame, "TOPLEFT", PADDING + ARROW_SIZE / 2, y - 5)
	arrow:Hide()
	local label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	label:SetPoint("TOPLEFT", PADDING + ARROW_SIZE + 4, y)
	local textColor = ns.GetTextColor(slot)
	label:SetTextColor(textColor[1], textColor[2], textColor[3])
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
