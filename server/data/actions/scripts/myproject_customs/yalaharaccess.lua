function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getStorageValue(Storage.InServiceofYalahar.Questline) >= 51 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You already have this access.")
		return true
	end

	-- Libera acesso ao barco pra Yalahar (mission do Wyrdin como já concluída, preço normal de 185gp)
	player:setStorageValue(Storage.TheWayToYalahar.QuestLine, 3)

	-- Libera todos os gates dos quarters (o maior threshold do mechanism.lua é 45)
	player:setStorageValue(Storage.InServiceofYalahar.Questline, 51)
	player:setStorageValue(Storage.InServiceofYalahar.Mission10, 2) -- Questlog: Mission 10 "The Final Battle" iniciada

	-- Libera as portas seladas da história (NÃO libera DoorToReward -- essa só abre matando o boss de verdade)
	player:setStorageValue(Storage.InServiceofYalahar.DoorToAzerus, 1)
	player:setStorageValue(Storage.InServiceofYalahar.DoorToBog, 1)
	player:setStorageValue(Storage.InServiceofYalahar.DoorToMatrix, 1)
	player:setStorageValue(Storage.InServiceofYalahar.DoorToQuara, 1)
	player:setStorageValue(Storage.InServiceofYalahar.DoorToLastFight, 1)

	item:remove(1)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have been granted access to Yalahar and all its quarters. Find the entrance to the final battle to face your enemy.")
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
	return true
end