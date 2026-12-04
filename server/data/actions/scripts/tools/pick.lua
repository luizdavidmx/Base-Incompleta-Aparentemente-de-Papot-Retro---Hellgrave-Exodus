local PICK_COOLDOWN = 1 -- segundos
local STORAGE_PICK_CD = 679856 -- storage único

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local lastUse = player:getStorageValue(STORAGE_PICK_CD)
	local now = os.time()

	if lastUse ~= -1 and now - lastUse < PICK_COOLDOWN then
		player:sendCancelMessage("Your pick is cooling down.")
		return true
	end

	player:setStorageValue(STORAGE_PICK_CD, now)
	
	return onUsePick(player, item, fromPosition, target, toPosition, isHotkey)
end
