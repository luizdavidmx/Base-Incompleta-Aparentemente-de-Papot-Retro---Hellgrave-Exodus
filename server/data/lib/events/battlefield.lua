BATTLEFIELD = {
	openPortalPosition = Position(32364, 32232, 7),
	waitingRoomPosition = Position(239, 127, 4),
	timeOpenPortal = 5, -- minutos
	timeEventTotal = 30, -- minutos
	timeRemoveWalls = 30, -- segundos
	minPlayers = 4,
	maxPlayers = 50,

	level = {
		active = true,
		levelMin = 150,
	},

	reward = {
		itemId = 9020,
		count = 5,
	},

	messages = {
		prefix = "[Battlefield] ",
		messageOpen = "O evento foi aberto, você tem %d minutos para entrar no portal do evento que se encontra no templo!",
		messageStart = "O portal para o evento foi fechado e será iniciado com %d participantes! Boa sorte!",
		messageNoStart = "O evento não foi iniciado por falta de participantes!",
		messageFinish = "O evento acabou! O time %s foi o campeão do evento!",
		messageWait = "O portal para o evento está aberto, você tem %d minuto(s) para entrar!",
		messageTimeEnd = "O evento foi encerrado por ultrapassar o tempo limite!",
		messageOpenWalls = "Os muros de madeira foram removidos! Boa sorte!",
	},

	walls = {
		[1] = Position(240, 169, 6),
		[2] = Position(240, 170, 6),
		[3] = Position(240, 171, 6),
		[4] = Position(240, 172, 6),
	},

	days = {
		["Sunday"] = {"15:00"},
		["Monday"] = {"15:00"},
		["Tuesday"] = {"15:00"},
		["Wednesday"] = {"15:00"},
		["Thursday"] = {"21:00"},
		["Friday"] = {"15:00"},
		["Saturday"] = {"15:00"},
	},

	["red"] = {
		base = Position(231, 154, 6),
		outfit = {lookType = 143, lookHead = 94, lookBody = 94, lookLegs = 94, lookFeet = 94},
		players = {},
	},

	["blue"] = {
		base = Position(247, 154, 6),
		outfit = {lookType = 134, lookHead = 88, lookBody = 88, lookLegs = 88, lookFeet = 88},
		players = {},
	},

	idWalls = 3516,
	actionID = 6489,

	storageEventStatus = 34873, -- 0 = fechado / parado, 1 = em andamento, 2 = azul venceu, 3 = vermelho venceu, 4 = acabou por tempo
	storageLastOpen = 34874 -- trava para não abrir várias vezes no mesmo minuto
}

function BATTLEFIELD:totalPlayers()
	local total = 0

	for _ in pairs(BATTLEFIELD["red"].players) do
		total = total + 1
	end

	for _ in pairs(BATTLEFIELD["blue"].players) do
		total = total + 1
	end

	return total
end

function BATTLEFIELD:bluePlayers()
	local total = 0

	for _ in pairs(BATTLEFIELD["blue"].players) do
		total = total + 1
	end

	return total
end

function BATTLEFIELD:redPlayers()
	local total = 0

	for _ in pairs(BATTLEFIELD["red"].players) do
		total = total + 1
	end

	return total
end

function BATTLEFIELD:insertPlayer(playerId)
	local player = Player(playerId)
	if not player then
		return false
	end

	if BATTLEFIELD:totalPlayers() >= BATTLEFIELD.maxPlayers then
		player:sendCancelMessage(BATTLEFIELD.messages.prefix .. "O evento já atingiu o limite máximo de jogadores.")
		return false
	end

	if BATTLEFIELD.level.active and player:getLevel() < BATTLEFIELD.level.levelMin then
		player:sendCancelMessage(BATTLEFIELD.messages.prefix .. "Você precisa ter level " .. BATTLEFIELD.level.levelMin .. " para participar.")
		return false
	end

	if BATTLEFIELD:redPlayers() > BATTLEFIELD:bluePlayers() then
		BATTLEFIELD["blue"].players[player:getId()] = true
		player:sendCancelMessage(BATTLEFIELD.messages.prefix .. "Você entrou para o time azul.")
		player:setOutfit(BATTLEFIELD["blue"].outfit)
	else
		BATTLEFIELD["red"].players[player:getId()] = true
		player:sendCancelMessage(BATTLEFIELD.messages.prefix .. "Você entrou para o time vermelho.")
		player:setOutfit(BATTLEFIELD["red"].outfit)
	end

	player:setStorageValue(STORAGEVALUE_EVENTS, 1)
	player:teleportTo(BATTLEFIELD.waitingRoomPosition)
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	return true
end

function BATTLEFIELD:removePlayer(playerId)
	BATTLEFIELD["red"].players[playerId] = nil
	BATTLEFIELD["blue"].players[playerId] = nil
	return true
end

function BATTLEFIELD:openTeleport()
	local tile = Tile(BATTLEFIELD.openPortalPosition)
	if not tile then
		return false
	end

	local item = tile:getItemById(1387)
	if item then
		return false
	end

	Game.broadcastMessage(BATTLEFIELD.messages.prefix .. BATTLEFIELD.messages.messageOpen:format(BATTLEFIELD.timeOpenPortal))

	local teleport = Game.createItem(1387, 1, BATTLEFIELD.openPortalPosition)
	if teleport then
		teleport:setActionId(BATTLEFIELD.actionID)
	end

	if BATTLEFIELD.timeOpenPortal >= 3 then
		addEvent(function()
			Game.broadcastMessage(BATTLEFIELD.messages.prefix .. BATTLEFIELD.messages.messageWait:format(3))
		end, (BATTLEFIELD.timeOpenPortal - 3) * 60 * 1000)
	end

	if BATTLEFIELD.timeOpenPortal >= 1 then
		addEvent(function()
			Game.broadcastMessage(BATTLEFIELD.messages.prefix .. BATTLEFIELD.messages.messageWait:format(1))
		end, (BATTLEFIELD.timeOpenPortal - 1) * 60 * 1000)
	end

	addEvent(function()
		BATTLEFIELD:checkTeleport()
	end, BATTLEFIELD.timeOpenPortal * 60 * 1000)

	Game.setStorageValue(BATTLEFIELD.storageEventStatus, 0)
	return true
end

function BATTLEFIELD:checkTeleport()
	local tile = Tile(BATTLEFIELD.openPortalPosition)
	if not tile then
		return false
	end

	local item = tile:getItemById(1387)
	if item then
		item:getPosition():sendMagicEffect(CONST_ME_POFF)
		item:remove()
	end

	if BATTLEFIELD:totalPlayers() >= BATTLEFIELD.minPlayers then
		Game.broadcastMessage(BATTLEFIELD.messages.prefix .. BATTLEFIELD.messages.messageStart:format(BATTLEFIELD:totalPlayers()))
		Game.setStorageValue(BATTLEFIELD.storageEventStatus, 1)

		addEvent(function()
			Game.broadcastMessage(BATTLEFIELD.messages.prefix .. BATTLEFIELD.messages.messageOpenWalls)
			BATTLEFIELD:checkWalls()
		end, BATTLEFIELD.timeRemoveWalls * 1000)

		addEvent(function()
			if Game.getStorageValue(BATTLEFIELD.storageEventStatus) == 1 then
				Game.broadcastMessage(BATTLEFIELD.messages.prefix .. BATTLEFIELD.messages.messageTimeEnd)
				Game.setStorageValue(BATTLEFIELD.storageEventStatus, 4)
				BATTLEFIELD:finishEvent()
			end
		end, BATTLEFIELD.timeEventTotal * 60 * 1000)

		BATTLEFIELD:startEvent()
	else
		Game.broadcastMessage(BATTLEFIELD.messages.prefix .. BATTLEFIELD.messages.messageNoStart)
		Game.setStorageValue(BATTLEFIELD.storageEventStatus, 0)
		BATTLEFIELD:finishEvent()
	end

	return true
end

function BATTLEFIELD:checkStatus()
	local blueTeam = BATTLEFIELD:bluePlayers()
	local redTeam = BATTLEFIELD:redPlayers()

	if blueTeam > 0 and redTeam == 0 then
		Game.broadcastMessage(BATTLEFIELD.messages.prefix .. BATTLEFIELD.messages.messageFinish:format("azul"))
		Game.setStorageValue(BATTLEFIELD.storageEventStatus, 2)
		BATTLEFIELD:finishEvent()
	elseif redTeam > 0 and blueTeam == 0 then
		Game.broadcastMessage(BATTLEFIELD.messages.prefix .. BATTLEFIELD.messages.messageFinish:format("vermelho"))
		Game.setStorageValue(BATTLEFIELD.storageEventStatus, 3)
		BATTLEFIELD:finishEvent()
	end
end

function BATTLEFIELD:startEvent()
	if Game.getStorageValue(BATTLEFIELD.storageEventStatus) < 1 then
		return false
	end

	for playerId in pairs(BATTLEFIELD["blue"].players) do
		local player = Player(playerId)
		if player then
			player:teleportTo(BATTLEFIELD["blue"].base)
			player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
			player:sendTextMessage(MESSAGE_INFO_DESCR, BATTLEFIELD.messages.prefix .. "Em " .. BATTLEFIELD.timeRemoveWalls .. " segundos os muros de madeira serão removidos!")
		else
			BATTLEFIELD["blue"].players[playerId] = nil
		end
	end

	for playerId in pairs(BATTLEFIELD["red"].players) do
		local player = Player(playerId)
		if player then
			player:teleportTo(BATTLEFIELD["red"].base)
			player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
			player:sendTextMessage(MESSAGE_INFO_DESCR, BATTLEFIELD.messages.prefix .. "Em " .. BATTLEFIELD.timeRemoveWalls .. " segundos os muros de madeira serão removidos!")
		else
			BATTLEFIELD["red"].players[playerId] = nil
		end
	end

	return true
end

function BATTLEFIELD:finishEvent()
	local gameStatus = Game.getStorageValue(BATTLEFIELD.storageEventStatus)

	local blueIds = {}
	local redIds = {}

	for playerId in pairs(BATTLEFIELD["blue"].players) do
		table.insert(blueIds, playerId)
	end

	for playerId in pairs(BATTLEFIELD["red"].players) do
		table.insert(redIds, playerId)
	end

	if gameStatus == 0 or gameStatus == 4 then
		for _, playerId in ipairs(blueIds) do
			local player = Player(playerId)
			if player then
				player:teleportTo(player:getTown():getTemplePosition())
				player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
				player:setStorageValue(STORAGEVALUE_EVENTS, 0)
			end
			BATTLEFIELD:removePlayer(playerId)
		end

		for _, playerId in ipairs(redIds) do
			local player = Player(playerId)
			if player then
				player:teleportTo(player:getTown():getTemplePosition())
				player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
				player:setStorageValue(STORAGEVALUE_EVENTS, 0)
			end
			BATTLEFIELD:removePlayer(playerId)
		end

	elseif gameStatus == 2 or gameStatus == 3 then
		for _, playerId in ipairs(blueIds) do
			local player = Player(playerId)
			if player then
				if gameStatus == 2 then
					player:addItem(BATTLEFIELD.reward.itemId, BATTLEFIELD.reward.count)
				end
				player:teleportTo(player:getTown():getTemplePosition())
				player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
				player:setStorageValue(STORAGEVALUE_EVENTS, 0)
			end
			BATTLEFIELD:removePlayer(playerId)
		end

		for _, playerId in ipairs(redIds) do
			local player = Player(playerId)
			if player then
				if gameStatus == 3 then
					player:addItem(BATTLEFIELD.reward.itemId, BATTLEFIELD.reward.count)
				end
				player:teleportTo(player:getTown():getTemplePosition())
				player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
				player:setStorageValue(STORAGEVALUE_EVENTS, 0)
			end
			BATTLEFIELD:removePlayer(playerId)
		end
	end

	Game.setStorageValue(BATTLEFIELD.storageEventStatus, 0)
	BATTLEFIELD:checkWalls()
	return true
end

function BATTLEFIELD:checkWalls()
	for i = 1, #BATTLEFIELD.walls do
		local tile = Tile(BATTLEFIELD.walls[i])
		if tile then
			local item = tile:getItemById(BATTLEFIELD.idWalls)
			if item then
				item:getPosition():sendMagicEffect(CONST_ME_POFF)
				item:remove()
			else
				local wall = Game.createItem(BATTLEFIELD.idWalls, 1, BATTLEFIELD.walls[i])
				if wall then
					wall:getPosition():sendMagicEffect(CONST_ME_POFF)
				end
			end
		end
	end
	return true
end