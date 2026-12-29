-- Warns the player when a devilsaur is close.
local _, ns = ...

local KING_MOSH = 6584
local QUIET_TIME = 5 * 60 -- seconds out of sight before the same one warns again
local SHOW_TIME = 4 -- seconds
local FADE_TIME = 1

local enabled = false
local frame
local warnings = 0

local function show(text, color, abilities)
	if not frame then
		frame = CreateFrame("Frame", nil, UIParent)
		frame:SetSize(600, 60)
		frame:SetPoint("CENTER", 0, 200)
		frame:SetFrameStrata("HIGH")
		frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
		frame.text:SetPoint("TOP")
		frame.abilities = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
		frame.abilities:SetPoint("TOP", frame.text, "BOTTOM", 0, -4)
		frame:SetScript("OnUpdate", function(self, elapsed)
			self.timeLeft = self.timeLeft - elapsed
			if self.timeLeft <= 0 then
				self:Hide()
			else
				self:SetAlpha(math.min(1, self.timeLeft / FADE_TIME))
			end
		end)
	end
	frame.text:SetText(text)
	frame.text:SetTextColor(color[1], color[2], color[3])
	frame.abilities:SetText(abilities.text)
	if abilities.fear then
		frame.abilities:SetTextColor(1, 0.3, 0.3)
	else
		frame.abilities:SetTextColor(1, 1, 1)
	end
	frame.timeLeft = SHOW_TIME + FADE_TIME
	frame:SetAlpha(1)
	frame:Show()
end

local function warn(npcID, name)
	local isKingMosh = npcID == KING_MOSH
	show((name or "Devilsaur") .. " nearby!", isKingMosh and ns.routeColors.kingMosh or { 1, 0.82, 0 },
		ns.abilities[npcID])
	if not ns.db.settings.noIconFlash then
		FlashClientIcon() -- the Dock or taskbar icon, if the game is in the background
	end
	if ns.db.settings.warningSound then
		PlaySound(isKingMosh and SOUNDKIT.ALARM_CLOCK_WARNING_3 or SOUNDKIT.RAID_WARNING, "Master")
	end
end

ns.OnDevilsaurSeen(function(_, npcID, name, sinceLastSeen)
	if enabled and (not sinceLastSeen or sinceLastSeen >= QUIET_TIME) then
		warnings = warnings + 1
		warn(npcID, name)
	end
end)

-- "/dst test": shows the warning without a devilsaur.
function ns.TestWarning()
	warn(KING_MOSH, "TEST: King Mosh")
end

ns.RegisterModule({
	settingKey = "warning",
	Enable = function()
		enabled = true
	end,
	Disable = function()
		enabled = false
		if frame then
			frame:Hide()
		end
	end,
	GetStatus = function()
		return string.format("%d warnings", warnings)
	end,
})
