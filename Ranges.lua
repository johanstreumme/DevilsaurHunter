-- Finds out roughly how far away a unit is. The game does not tell addons the
-- distance, but it does say whether an item could be used on the unit from
-- here. The player does not need to have the items.
--
-- The item IDs and their ranges come from LibRangeCheck-3.0 (MIT license):
-- https://github.com/WeakAuras/LibRangeCheck-3.0
local _, ns = ...

local ITEMS = { -- from short to long range; the second item is a spare
	{ range = 5, 8149, 15826 },
	{ range = 10, 17626, 17689 },
	{ range = 15, 4559 },
	{ range = 20, 10645, 4388 },
	{ range = 25, 13289 },
	{ range = 30, 835, 1434 },
	{ range = 35, 18904, 1399 },
	{ range = 40, 4945, 8348 },
	{ range = 45, 221316 },
	{ range = 100, 23715, 23718 },
}

-- The game measures from edge to edge, and devilsaurs are big.
local BODY_SIZE = 7 -- yards

-- The game only answers for items that it has loaded.
function ns.LoadRangeItems()
	for _, entry in ipairs(ITEMS) do
		for _, itemID in ipairs(entry) do
			C_Item.RequestLoadItemDataByID(itemID)
		end
	end
end

-- Returns the shortest and longest distance that the unit can be at, in
-- yards. The longest is nil if it is not known.
function ns.GetRange(unit)
	local shortest = 0
	for _, entry in ipairs(ITEMS) do
		for _, itemID in ipairs(entry) do
			local inRange = C_Item.IsItemInRange(itemID, unit)
			if inRange then
				return shortest, entry.range + BODY_SIZE
			elseif inRange == false then
				shortest = entry.range
				break
			end
		end
	end
	return shortest, nil
end
