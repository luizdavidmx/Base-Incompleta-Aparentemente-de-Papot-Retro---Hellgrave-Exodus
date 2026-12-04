local bloodBrothersBosses = {
	['boreth'] = Storage.BloodBrothers.BossBoreth,
	['lersatio'] = Storage.BloodBrothers.BossLersatio,
	['marziel'] = Storage.BloodBrothers.BossMarziel,
	['arthei'] = Storage.BloodBrothers.BossArthei
}

function onKill(creature, target)
	local targetMonster = target:getMonster()
	if not targetMonster then
		return true
	end

	local bossStorage = bloodBrothersBosses[targetMonster:getName():lower()]
	if not bossStorage then
		return true
	end

	-- Premia todo mundo que causou dano no boss, não só quem deu o último hit.
	local damageMap = targetMonster:getDamageMap()
	for creatureId, damage in pairs(damageMap) do
		local totalDamage = type(damage) == "table" and damage.total or damage

		if totalDamage and totalDamage > 0 then
			local attacker = Player(creatureId)
			if attacker and attacker:getStorageValue(bossStorage) < 1 then
				attacker:setStorageValue(bossStorage, 1)
				attacker:say('You slayed ' .. targetMonster:getName() .. '.', TALKTYPE_MONSTER_SAY)
			end
		end
	end

	return true
end