local condition = Condition(CONDITION_OUTFIT)
condition:setOutfit({lookTypeEx = 12284})
condition:setTicks(-1)

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getStorageValue(Storage.WrathoftheEmperor.CrateStatus) ~= 1 and player:getStorageValue(Storage.WrathoftheEmperor.Questline) == 2 then
		local playerId = player:getId()

		player:addCondition(condition)
		player:setStorageValue(Storage.WrathoftheEmperor.CrateStatus, 1)
		player:getPosition():sendMagicEffect(CONST_ME_POFF)

		addEvent(function(pid)
			local p = Player(pid)
			if not p then
				return
			end

			p:removeCondition(CONDITION_OUTFIT)
		end, 240 * 1000, playerId)
	end

	return true
end