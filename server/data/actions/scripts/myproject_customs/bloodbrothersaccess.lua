-- Blood Brothers Quest: acesso da store que libera a quest inteira,
-- incluindo a etapa com o Julius (confiança/suspeitos/Armenius) e 3 dos 4
-- bosses. Só falta matar o Arthei de verdade pra completar 100%.

local ITEMID = 28948

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local alreadyDone = player:getStorageValue(Storage.BloodBrothers.Questline) >= 5
		and player:getStorageValue(Storage.BloodBrothers.BossBoreth) >= 1
		and player:getStorageValue(Storage.BloodBrothers.BossLersatio) >= 1
		and player:getStorageValue(Storage.BloodBrothers.BossMarziel) >= 1

	if alreadyDone then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You already have this access.")
		return true
	end

	player:setStorageValue(Storage.BloodBrothers.Questline, 5)
	player:setStorageValue(Storage.BloodBrothers.SuspectSerafin, 1)
	player:setStorageValue(Storage.BloodBrothers.SuspectLisander, 1)
	player:setStorageValue(Storage.BloodBrothers.SuspectMaris, 1)
	player:setStorageValue(Storage.BloodBrothers.SuspectArmenius, 1)
	player:setStorageValue(Storage.BloodBrothers.BossBoreth, 1)
	player:setStorageValue(Storage.BloodBrothers.BossLersatio, 1)
	player:setStorageValue(Storage.BloodBrothers.BossMarziel, 1)

	item:remove(1)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You feel the trust of Julius, the confessions of the suspects, and the fall of Boreth, Lersatio and Marziel settle into your memory. Only Arthei remains — hunt him down in Vengoth and report to Julius to complete the quest.")
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
	return true
end