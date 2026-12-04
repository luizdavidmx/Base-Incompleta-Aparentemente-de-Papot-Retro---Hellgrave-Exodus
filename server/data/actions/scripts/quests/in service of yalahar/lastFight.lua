local waves = {
	Position(32779, 31166, 10),
	Position(32787, 31166, 10),
	Position(32782, 31162, 10),
	Position(32784, 31162, 10),
	Position(32782, 31170, 10),
	Position(32784, 31170, 10)
}

local creatureNames = {
	[1] = 'rift worm',
	[2] = 'rift scythe',
	[3] = 'rift brood',
	[4] = 'war golem'
}

local waveAmounts = {
	[1] = 12, -- rift worm
	[2] = 12, -- rift scythe
	[3] = 12, -- rift brood
	[4] = 15  -- war golem
}

local effectPositions = {
	Position(32779, 31161, 10),
	Position(32787, 31171, 10)
}

local azerusPosition = Position(32783, 31165, 10)

local function doClearAreaAzerus()
	if Game.getStorageValue(GlobalStorage.InServiceOfYalahar.LastFight) == 1 then
		local spectators = Game.getSpectators(Position(32783, 31164, 10), false, false, 10, 10, 10, 10)
		for i = 1, #spectators do
			local spectator = spectators[i]
			if spectator:isMonster() then
				spectator:getPosition():sendMagicEffect(CONST_ME_POFF)
				spectator:remove()
			end
		end
		Game.setStorageValue(GlobalStorage.InServiceOfYalahar.LastFight, 0)
	end
	return true
end

local function doChangeAzerus()
	local spectators = Game.getSpectators(Position(32783, 31164, 10), false, false, 10, 10, 10, 10)
	for i = 1, #spectators do
		local spectator = spectators[i]
		if spectator:isMonster() and spectator:getName():lower() == "azerus" then
			local position = spectator:getPosition()
			spectator:say("No! I am losing my energy!", TALKTYPE_MONSTER_SAY)
			spectator:remove()
			local newMonster = Game.createMonster("Azerus", position, false, true)
			if newMonster then
				position:sendMagicEffect(CONST_ME_MORTAREA)
			end
			return true
		end
	end
	return false
end

local function summonMonster(name, position)
	Game.createMonster(name, position, false, true)
	position:sendMagicEffect(CONST_ME_TELEPORT)
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if Game.getStorageValue(GlobalStorage.InServiceOfYalahar.LastFight) == 1 then
		player:say('You have to wait some time before this globe charges.', TALKTYPE_MONSTER_SAY)
		return true
	end

	local amountOfPlayers = 3
	local spectators = Game.getSpectators(Position(32783, 31165, 10), false, true, 10, 10, 10, 10)
	if #spectators < amountOfPlayers then
		for i = 1, #spectators do
			spectators[i]:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You need atleast " .. amountOfPlayers .. " players inside the quest room.")
		end
		return true
	end

	Game.setStorageValue(GlobalStorage.InServiceOfYalahar.LastFight, 1)

	local azerus = Game.createMonster("Azerus", azerusPosition)
	if azerus then
		azerusPosition:sendMagicEffect(CONST_ME_TELEPORT)
	end

	for i = 1, #creatureNames do
		local azeruswavemonster = creatureNames[i]
		local amount = waveAmounts[i]
		for j = 1, amount do
			local position = waves[((j - 1) % #waves) + 1]
			addEvent(summonMonster, (i - 1) * 60 * 1000 + (j - 1) * 200, azeruswavemonster, position)
		end
	end

	for i = 1, #effectPositions do
		effectPositions[i]:sendMagicEffect(CONST_ME_HOLYAREA)
	end

	addEvent(doChangeAzerus, 4 * 60 * 1000 + 20 * 1000) -- 260s: transforma o Azerus final
	addEvent(doClearAreaAzerus, 15 * 60 * 1000) -- 900s: limpa a sala e libera a trava se ninguém terminou

	return true
end