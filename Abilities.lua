-- The short name of each type, and what it can do, by NPC ID: "text" for the
-- warning, and "short" for the tooltips.
local _, ns = ...

local FEAR = "|cffff4d4dfear|r" -- in red

ns.abilities = {
	[6498] = { name = "Devilsaur", short = "knockback", text = "Knocks you back (Mighty Blow)" },
	[6499] = { name = "Ironhide", short = "armor, stun", text = "High armor, can stun" },
	[6500] = { name = "Tyrant", short = FEAR, text = "CAN FEAR (Terrifying Roar)", fear = true },
	[6584] = { name = "King Mosh", short = FEAR .. ", bleed", text = "CAN FEAR (Terrifying Roar), area damage, bleed", fear = true },
}

-- For example "Tyrant Devilsaur (fear)".
function ns.GetTypeText(npcID, name)
	local kind = ns.abilities[npcID]
	return (name or kind.name) .. " (" .. kind.short .. ")"
end
