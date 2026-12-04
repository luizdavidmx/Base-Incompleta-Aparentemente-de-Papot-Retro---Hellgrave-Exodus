function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local destination = Position(32412, 31066, 7)
	local hamId = 2671

	if player:getStorageValue(Storage.TheIceIslands.Questline) < 29 then
		player:say("The dogs don't seem to trust you yet. You need to help Nilsor before using the dog sled.", TALKTYPE_MONSTER_SAY)
		return true
	end

	if player:getItemCount(hamId) < 1 then
		player:say("The dogs are hungry. You need to bring a ham to make them pull the sled.", TALKTYPE_MONSTER_SAY)
		return true
	end

	player:removeItem(hamId, 1)
	player:teleportTo(destination)
	destination:sendMagicEffect(CONST_ME_TELEPORT)
	player:say("The dogs happily eat the ham and pull the sled through the snow.", TALKTYPE_MONSTER_SAY)

	return true
end