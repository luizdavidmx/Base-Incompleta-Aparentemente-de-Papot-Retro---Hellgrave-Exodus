function canJoin(player)
	return true
end

function onSpeak(player, type, message)
	player:sendCancelMessage("You cannot talk in this channel.")
	return false
end