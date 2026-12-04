function onSay(player, words, param)
	if not player:getGroup():getAccess() then
		return true
	end

	logCommand(player, words, param)

	local playerName = player:getName()
	local monsterName = param:lower()

		if player:getAccountType() < ACCOUNT_TYPE_GOD then
			return false
		end


	local position = player:getPosition()
	local monster = Game.createMonster(param, position)

	if monster then
		monster:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
		position:sendMagicEffect(CONST_ME_MAGIC_RED)
	else
		player:sendCancelMessage("There is not enough room.")
		position:sendMagicEffect(CONST_ME_POFF)
	end

	return false
end