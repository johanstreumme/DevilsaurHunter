-- Turns the routes into lines, shared by the minimap and the world map.
local _, ns = ...

local SAME_POINT = 0.1 -- map percent

-- Many routes go back the same way. Each stretch is only kept once, or it
-- would be drawn twice and look darker than the rest.
local function addRoute(key, points)
	local corners, order = {}, {}
	for i = 1, #points, 2 do
		local x, y = points[i], points[i + 1]
		local found
		for index, corner in ipairs(corners) do
			if math.abs(corner.x - x) < SAME_POINT and math.abs(corner.y - y) < SAME_POINT then
				found = index
				break
			end
		end
		if not found then
			table.insert(corners, { x = x, y = y })
			found = #corners
		end
		table.insert(order, found)
	end

	local seen = {}
	for i, from in ipairs(order) do
		local to = order[i + 1] or order[1]
		local id = math.min(from, to) .. "-" .. math.max(from, to)
		if from ~= to and not seen[id] then
			seen[id] = true
			table.insert(ns.segments, { key = key, from = corners[from], to = corners[to] })
		end
	end
end

-- Each segment has a route key, and the corners "from" and "to" with x and y
-- in map percent.
ns.segments = {}
for key, route in pairs(ns.routes) do
	addRoute(key, route.points)
end

local routeContinent

-- Returns the continent that the routes are on, or nil if the game has no map
-- data yet. Once it returns a continent, every corner also has a world position
-- (north and west, in yards).
function ns.GetRouteContinent()
	if routeContinent then
		return routeContinent
	end
	local continent
	for _, segment in ipairs(ns.segments) do
		for _, corner in ipairs({ segment.from, segment.to }) do
			local position
			continent, position = C_Map.GetWorldPosFromMapPos(ns.UNGORO_MAP_ID, CreateVector2D(corner.x / 100, corner.y / 100))
			if not position then
				return nil
			end
			corner.north, corner.west = position:GetXY()
		end
	end
	routeContinent = continent
	return continent
end
