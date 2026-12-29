-- The short name of each type, and what it can do, by NPC ID.
local _, ns = ...

ns.abilities = {
	[6498] = { name = "Devilsaur", text = "Knocks you back (Mighty Blow)" },
	[6499] = { name = "Ironhide", text = "High armor, can stun" },
	[6500] = { name = "Tyrant", text = "CAN FEAR (Terrifying Roar)", fear = true },
	[6584] = { name = "King Mosh", text = "CAN FEAR (Terrifying Roar), area damage, bleed", fear = true },
}
