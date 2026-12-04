local MACHETE_COOLDOWN = 1 -- segundos
local STORAGE_MACHETE_CD = 679857 -- storage único

function onUse(player, item, fromPosition, target, toPosition, isHotkey)

	local lastUse = player:getStorageValue(STORAGE_MACHETE_CD)
	local now = os.time()

	if lastUse ~= -1 and now - lastUse < MACHETE_COOLDOWN then
		player:sendCancelMessage("Your machete is cooling down.")
		return true
	end

	player:setStorageValue(STORAGE_MACHETE_CD, now)

	return onUseMachete(player, item, fromPosition, target, toPosition, isHotkey)
end
