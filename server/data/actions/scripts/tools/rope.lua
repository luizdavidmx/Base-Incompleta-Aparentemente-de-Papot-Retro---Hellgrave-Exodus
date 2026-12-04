local ROPE_COOLDOWN = 1 -- segundos
local STORAGE_ROPE_CD = 679855 -- storage único

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local lastUse = player:getStorageValue(STORAGE_ROPE_CD)
	local now = os.time()

	if lastUse ~= -1 and now - lastUse < ROPE_COOLDOWN then
		player:sendCancelMessage("Your rope is cooling down.")
		return true
	end

	player:setStorageValue(STORAGE_ROPE_CD, now)

	return onUseRope(player, item, fromPosition, target, toPosition, isHotkey)
end