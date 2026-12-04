local config = {
	-- west entrance
	[4244] = { destination = Position(32860, 31061, 9) },
	-- east entrance
	[4245] = { destination = Position(32888, 31044, 9) }
}

local REQUIRED_GOLD = 60000
local confirmed = {}

function onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	local flame = config[item.actionid]
	if not flame then
		return true
	end

	local pid = player:getId()

	-- primeira vez: só avisa o preço e joga pra trás, não cobra nada
	if not confirmed[pid] then
		confirmed[pid] = true
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Crossing here costs " .. REQUIRED_GOLD .. " gold coins. Step in again to confirm.")
		player:teleportTo(fromPosition)
		position:sendMagicEffect(CONST_ME_POFF)
		return true
	end

	-- segunda vez: confirma, cobra e passa
	confirmed[pid] = nil

	if not player:removeMoney(REQUIRED_GOLD) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You don't have " .. REQUIRED_GOLD .. " gold coins.")
		player:teleportTo(fromPosition)
		position:sendMagicEffect(CONST_ME_POFF)
		return true
	end

	player:teleportTo(flame.destination)
	position:sendMagicEffect(CONST_ME_HITBYFIRE)
	flame.destination:sendMagicEffect(CONST_ME_HITBYFIRE)
	return true
end