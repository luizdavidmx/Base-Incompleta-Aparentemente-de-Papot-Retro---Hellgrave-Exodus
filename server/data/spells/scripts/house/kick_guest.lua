function onCastSpell(creature, variant)
	local player = creature:getPlayer()
	if not player then
		return false
	end

	local tile = player:getTile()
	if not tile then
		return false
	end

	local house = tile:getHouse()
	if not house then
		player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
		return false
	end

	local entry = house:getExitPosition()
	if not entry then
		player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
		return false
	end

	player:teleportTo(entry)
	entry:sendMagicEffect(CONST_ME_TELEPORT)

	return true
end