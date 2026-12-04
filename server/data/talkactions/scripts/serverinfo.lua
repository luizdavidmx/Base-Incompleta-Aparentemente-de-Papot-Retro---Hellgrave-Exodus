local skillStages = {
    [SKILL_MAGLEVEL] = {
        [{ 1, 60}] = {multiplier = 2},
        [{61}]       = {multiplier = 1}
    }
}

local function getStageMultiplier(skill, level)
	for range, info in pairs(skillStages[skill]) do
		if level >= range[1] and (not range[2] or level <= range[2]) then
			return info.multiplier
		end
	end
	return 1 -- fallback
end

function onSay(player, words, param)
	local ml = getStageMultiplier(SKILL_MAGLEVEL, player:getMagicLevel())

	player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Server Info:"
		.. "\nExp rate: " .. Game.getExperienceStage(player:getLevel())
		.. "\nSkill rate: " .. configManager.getNumber(configKeys.RATE_SKILL)
		.. "\nMagic rate: " .. ml
		.. "\nLoot rate: 5")
	return false
end
