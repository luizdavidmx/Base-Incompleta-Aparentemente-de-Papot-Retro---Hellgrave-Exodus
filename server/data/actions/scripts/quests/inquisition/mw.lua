local HOLY_WATER_ID = 28952 -- Special Flask (holy water)

local NEXUS_STATES = {
	IDLE       = 8753,
	ELECTRIC_1 = 8754,
	FIRE_1     = 8755,
	ELECTRIC_2 = 8756,
	FIRE_2     = 8757,
	ELECTRIC_3 = 8758,
	FIRE_3     = 8759
}

local ELECTRIC_DURATION = 30 * 1000 -- ms eletrificado antes de pegar fogo sozinho
local FIRE_DURATION = 20 * 1000     -- ms em chamas antes de apagar sozinho se ninguem usar

-- de qual id decai automaticamente pra qual, e depois de quanto tempo
local autoDecay = {
	[NEXUS_STATES.ELECTRIC_1] = {to = NEXUS_STATES.FIRE_1, time = ELECTRIC_DURATION},
	[NEXUS_STATES.FIRE_1]     = {to = NEXUS_STATES.IDLE,   time = FIRE_DURATION},
	[NEXUS_STATES.ELECTRIC_2] = {to = NEXUS_STATES.FIRE_2, time = ELECTRIC_DURATION},
	[NEXUS_STATES.FIRE_2]     = {to = NEXUS_STATES.IDLE,   time = FIRE_DURATION},
	[NEXUS_STATES.ELECTRIC_3] = {to = NEXUS_STATES.FIRE_3, time = ELECTRIC_DURATION},
	[NEXUS_STATES.FIRE_3]     = {to = NEXUS_STATES.IDLE,   time = FIRE_DURATION}
}

local nexusItemIds = {}
for _, id in pairs(NEXUS_STATES) do
	nexusItemIds[id] = true
end

local shadowNexusPosition = Position(33115, 31702, 12)
local effectPositions = {
	Position(33113, 31702, 12),
	Position(33116, 31702, 12)
}

local function nexusMessage(message)
	local spectators = Game.getSpectators(shadowNexusPosition, false, true, 5, 5)
	for i = 1, #spectators do
		local spectatorPlayer = spectators[i]:getPlayer()
		if spectatorPlayer then
			spectatorPlayer:say(message, TALKTYPE_MONSTER_YELL, false, spectatorPlayer, shadowNexusPosition)
		end
	end
end

-- Faz a parede evoluir sozinha (eletrico -> fogo -> idle) sem depender do decay nativo do items.xml
function inquisitionNexusAutoDecay(fromId, toId)
	local tile = Tile(shadowNexusPosition)
	if not tile then
		return
	end

	local item = tile:getItemById(fromId)
	if not item then
		return -- alguem ja usou e mudou o estado antes do tempo, nao faz nada
	end

	item:transform(toId)

	if toId == NEXUS_STATES.FIRE_1 or toId == NEXUS_STATES.FIRE_2 or toId == NEXUS_STATES.FIRE_3 then
		shadowNexusPosition:sendMagicEffect(CONST_ME_FIREATTACK)
		nexusMessage('The Shadow Nexus bursts into flames!')
	elseif toId == NEXUS_STATES.IDLE then
		shadowNexusPosition:sendMagicEffect(CONST_ME_POFF)
		nexusMessage('The Shadow Nexus fades back into dormancy.')
	end

	local nextStep = autoDecay[toId]
	if nextStep then
		addEvent(inquisitionNexusAutoDecay, nextStep.time, toId, nextStep.to)
	end
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if item.itemid ~= HOLY_WATER_ID then
		return false
	end

	if not target or not target.itemid or not nexusItemIds[target.itemid] then
		return false
	end

	local targetId = target.itemid

	if player:getStorageValue(Storage.TheInquisition.Questline) >= 22 then
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
		return true
	end

	if targetId == NEXUS_STATES.IDLE then
		target:transform(NEXUS_STATES.ELECTRIC_1)
		shadowNexusPosition:sendMagicEffect(CONST_ME_ELECTRICALSPARK)
		nexusMessage('The Shadow Nexus crackles with electricity!')
		addEvent(inquisitionNexusAutoDecay, ELECTRIC_DURATION, NEXUS_STATES.ELECTRIC_1, NEXUS_STATES.FIRE_1)
		item:remove(1)
		return true
	end

	if targetId == NEXUS_STATES.FIRE_1 then
		target:transform(NEXUS_STATES.ELECTRIC_2)
		shadowNexusPosition:sendMagicEffect(CONST_ME_ELECTRICALSPARK)
		nexusMessage('The Shadow Nexus calms back into electricity.')
		addEvent(inquisitionNexusAutoDecay, ELECTRIC_DURATION, NEXUS_STATES.ELECTRIC_2, NEXUS_STATES.FIRE_2)
		item:remove(1)
		return true
	end

	if targetId == NEXUS_STATES.FIRE_2 then
		target:transform(NEXUS_STATES.ELECTRIC_3)
		shadowNexusPosition:sendMagicEffect(CONST_ME_ELECTRICALSPARK)
		nexusMessage('The Shadow Nexus calms back into electricity.')
		addEvent(inquisitionNexusAutoDecay, ELECTRIC_DURATION, NEXUS_STATES.ELECTRIC_3, NEXUS_STATES.FIRE_3)
		item:remove(1)
		return true
	end

	if targetId == NEXUS_STATES.FIRE_3 then
		player:setStorageValue(Storage.TheInquisition.Mission07, 2)
		player:setStorageValue(Storage.TheInquisition.Questline, 22)

		for i = 1, #effectPositions do
			effectPositions[i]:sendMagicEffect(CONST_ME_HOLYAREA)
		end

		nexusMessage(player:getName() .. ' destroyed the shadow nexus!')
		item:remove(1)
		player:teleportTo(Position(33111, 31683, 12))
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
		return true
	end

	-- ELECTRIC_1 / ELECTRIC_2 / ELECTRIC_3: ainda carregando sozinho, nao gasta o frasco
	player:getPosition():sendMagicEffect(CONST_ME_POFF)
	player:sendTextMessage(MESSAGE_STATUS_SMALL, 'The Shadow Nexus is still charging. Wait for it to catch fire.')
	return true
end