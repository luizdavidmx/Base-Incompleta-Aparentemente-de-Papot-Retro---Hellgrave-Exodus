local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, type, msg) npcHandler:onCreatureSay(cid, type, msg) end
function onThink() npcHandler:onThink() end

local function markPostmanVenore(player)
	if player:getStorageValue(Storage.postman.Mission01) == 1 then
		if player:getStorageValue(Storage.postman.TravelVenore) ~= 1 then
			player:setStorageValue(Storage.postman.TravelVenore, 1)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You visited Venore. Now head to Cormaya.")
		end
	end
end

local function addTravelKeyword(keyword, cost, destination, action, condition)
	if condition then
		keywordHandler:addKeyword({keyword}, StdModule.say, {
			npcHandler = npcHandler,
			text = "I'm sorry but I don't sail there."
		}, condition)
	end

	local travelKeyword = keywordHandler:addKeyword({keyword}, StdModule.say, {
		npcHandler = npcHandler,
		text = 'Do you seek a passage to ' .. keyword:titleCase() .. ' for ' .. cost .. ' gold?',
		cost = cost
	})

	travelKeyword:addChildKeyword({'yes'}, StdModule.say, {
		npcHandler = npcHandler,
		text = 'Set sails!',
		reset = true
	}, function(cid)
		local player = Player(cid)
		if not player then
			return true
		end

		if action then
			action(player, cid)
		elseif destination then
			if player:removeTotalMoney(cost) then
				player:teleportTo(destination)
				destination:sendMagicEffect(CONST_ME_TELEPORT)
			else
				npcHandler:say("You don't have enough gold.", cid)
			end
		end

		return true
	end)

	travelKeyword:addChildKeyword({'no'}, StdModule.say, {
		npcHandler = npcHandler,
		text = 'We would like to serve you some time.',
		reset = true
	})
end

local exhausts = 159321

local bringMeToTravels = {
	["bring me to venore"] = {
		cost = 170,
		postman = "venore",
		positions = {
			Position(32957, 32023, 7),
			Position(32961, 32022, 7),
			Position(32958, 32020, 7),
			Position(32955, 32022, 7),
			Position(32957, 32025, 7),
			Position(32960, 32024, 7),
			Position(32958, 32022, 7),
			Position(32956, 32022, 7),
			Position(32955, 32025, 7)
		}
	},

	["bring me to thais"] = {
		cost = 170,
		positions = {
			Position(32314, 32212, 7),
			Position(32311, 32211, 7),
			Position(32312, 32210, 7),
			Position(32314, 32209, 7),
			Position(32316, 32211, 7),
			Position(32316, 32213, 7),
			Position(32315, 32213, 7),
			Position(32314, 32213, 7),
			Position(32313, 32215, 7),
			Position(32311, 32212, 7)
		}
	},

	["bring me to carlin"] = {
		cost = 110,
		positions = {
			Position(32389, 31821, 7),
			Position(32388, 31823, 7),
			Position(32386, 31821, 7),
			Position(32386, 31819, 7),
			Position(32388, 31819, 7),
			Position(32390, 31819, 7),
			Position(32392, 31822, 7),
			Position(32392, 31820, 7),
			Position(32389, 31819, 7),
			Position(32390, 31823, 7)
		}
	},

	["bring me to ab'dendriel"] = {
		cost = 130,
		positions = {
			Position(32733, 31668, 7),
			Position(32733, 31669, 7),
			Position(32735, 31670, 7),
			Position(32731, 31670, 7),
			Position(32731, 31667, 7),
			Position(32733, 31665, 7),
			Position(32735, 31666, 7),
			Position(32732, 31665, 7),
			Position(32735, 31668, 7),
			Position(32731, 31668, 7)
		}
	},

	["bring me to ankrahmun"] = {
		cost = 150,
		positions = {
			Position(33091, 32884, 7),
			Position(33090, 32887, 7),
			Position(33093, 32882, 7),
			Position(33091, 32881, 7),
			Position(33090, 32882, 7),
			Position(33089, 32883, 7),
			Position(33089, 32884, 7),
			Position(33090, 32884, 7),
			Position(33089, 32885, 7),
			Position(33091, 32885, 7)
		}
	},

	["bring me to cormaya"] = {
		cost = 20,
		positions = {
			Position(33288, 31955, 7),
			Position(33289, 31956, 7),
			Position(33287, 31955, 7),
			Position(33289, 31957, 7),
			Position(33289, 31954, 7)
		}
	},

	["bring me to port hope"] = {
		cost = 160,
		positions = {
			Position(32532, 32783, 7),
			Position(32529, 32781, 7),
			Position(32532, 32784, 7),
			Position(32533, 32785, 7),
			Position(32530, 32785, 7),
			Position(32534, 32782, 7),
			Position(32536, 32785, 7),
			Position(32537, 32783, 7),
			Position(32527, 32781, 7),
			Position(32526, 32784, 7)
		}
	}
}

function creatureSayCallback(cid, type, msg)
	local player = Player(cid)
	if not player then
		return true
	end

	local message = msg:lower()
	local travel = bringMeToTravels[message]

	if not travel then
		return true
	end

	if npcHandler:isFocused(cid) then
		return true
	end

	if os.time() < getPlayerStorageValue(cid, exhausts) then
		npcHandler:say('Sorry, but you need to wait two seconds before travel again.', cid)
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
		return true
	end

	npcHandler:addFocus(cid)

	if not player:isPremium() then
		npcHandler:say('Only premium accounts can use this service.', cid)
		npcHandler:releaseFocus(cid)
		return true
	end

	if not player:removeTotalMoney(travel.cost) then
		npcHandler:say('Not enough gold.', cid)
		npcHandler:releaseFocus(cid)
		return true
	end

	local destination = travel.positions[math.random(#travel.positions)]

	player:teleportTo(destination, true)
	destination:sendMagicEffect(CONST_ME_TELEPORT)

	if travel.postman == "venore" then
		markPostmanVenore(player)
	end

	setPlayerStorageValue(cid, exhausts, os.time() + 2)
	npcHandler:releaseFocus(cid)
	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

addTravelKeyword("venore", 170, nil, function(player, cid)
	local randomPositionsVenore = {
		Position(32957, 32023, 7),
		Position(32961, 32022, 7),
		Position(32958, 32020, 7),
		Position(32955, 32022, 7),
		Position(32957, 32025, 7),
		Position(32960, 32024, 7),
		Position(32958, 32022, 7),
		Position(32956, 32022, 7),
		Position(32955, 32025, 7)
	}

	local destination = randomPositionsVenore[math.random(#randomPositionsVenore)]

	if player:removeTotalMoney(170) then
		player:teleportTo(destination)
		destination:sendMagicEffect(CONST_ME_TELEPORT)
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)

		markPostmanVenore(player)
	else
		npcHandler:say("You don't have enough gold.", cid)
	end
end)

addTravelKeyword("thais", 170, nil, function(player, cid)
	local randomPositionsThais = {
		Position(32314, 32212, 7),
		Position(32311, 32211, 7),
		Position(32312, 32210, 7),
		Position(32314, 32209, 7),
		Position(32316, 32211, 7),
		Position(32316, 32213, 7),
		Position(32315, 32213, 7),
		Position(32314, 32213, 7),
		Position(32313, 32215, 7),
		Position(32311, 32212, 7)
	}

	local destination = randomPositionsThais[math.random(#randomPositionsThais)]

	if player:removeTotalMoney(170) then
		player:teleportTo(destination)
		destination:sendMagicEffect(CONST_ME_TELEPORT)
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	else
		npcHandler:say("You don't have enough gold.", cid)
	end
end)

addTravelKeyword('carlin', 110, nil, function(player, cid)
	local randomPositionsCarlin = {
		Position(32389, 31821, 7),
		Position(32388, 31823, 7),
		Position(32386, 31821, 7),
		Position(32386, 31819, 7),
		Position(32388, 31819, 7),
		Position(32390, 31819, 7),
		Position(32392, 31822, 7),
		Position(32392, 31820, 7),
		Position(32389, 31819, 7),
		Position(32390, 31823, 7)
	}

	local destination = randomPositionsCarlin[math.random(#randomPositionsCarlin)]

	if player:removeTotalMoney(110) then
		player:teleportTo(destination)
		destination:sendMagicEffect(CONST_ME_TELEPORT)
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	else
		npcHandler:say("You don't have enough gold.", cid)
	end
end)

addTravelKeyword("ab'dendriel", 130, nil, function(player, cid)
	local randomPositionsAb = {
		Position(32733, 31668, 7),
		Position(32733, 31669, 7),
		Position(32735, 31670, 7),
		Position(32731, 31670, 7),
		Position(32731, 31667, 7),
		Position(32733, 31665, 7),
		Position(32735, 31666, 7),
		Position(32732, 31665, 7),
		Position(32735, 31668, 7),
		Position(32731, 31668, 7)
	}

	local destination = randomPositionsAb[math.random(#randomPositionsAb)]

	if player:removeTotalMoney(130) then
		player:teleportTo(destination)
		destination:sendMagicEffect(CONST_ME_TELEPORT)
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	else
		npcHandler:say("You don't have enough gold.", cid)
	end
end)

addTravelKeyword("ankrahmun", 150, nil, function(player, cid)
	local randomPositionsAnkrahmun = {
		Position(33091, 32884, 7),
		Position(33090, 32887, 7),
		Position(33093, 32882, 7),
		Position(33091, 32881, 7),
		Position(33090, 32882, 7),
		Position(33089, 32883, 7),
		Position(33089, 32884, 7),
		Position(33090, 32884, 7),
		Position(33089, 32885, 7),
		Position(33091, 32885, 7)
	}

	local destination = randomPositionsAnkrahmun[math.random(#randomPositionsAnkrahmun)]

	if player:removeTotalMoney(150) then
		player:teleportTo(destination)
		destination:sendMagicEffect(CONST_ME_TELEPORT)
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	else
		npcHandler:say("You don't have enough gold.", cid)
	end
end)

addTravelKeyword("cormaya", 20, nil, function(player, cid)
	local randomPositionsCormaya = {
		Position(33288, 31955, 7),
		Position(33289, 31956, 7),
		Position(33287, 31955, 7),
		Position(33289, 31957, 7),
		Position(33289, 31954, 7)
	}

	local destination = randomPositionsCormaya[math.random(#randomPositionsCormaya)]

	if player:removeTotalMoney(20) then
		player:teleportTo(destination)
		destination:sendMagicEffect(CONST_ME_TELEPORT)
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	else
		npcHandler:say("You don't have enough gold.", cid)
	end
end)

addTravelKeyword("port hope", 160, nil, function(player, cid)
	local randomPositionsPortHope = {
		Position(32532, 32783, 7),
		Position(32529, 32781, 7),
		Position(32532, 32784, 7),
		Position(32533, 32785, 7),
		Position(32530, 32785, 7),
		Position(32534, 32782, 7),
		Position(32536, 32785, 7),
		Position(32537, 32783, 7),
		Position(32527, 32781, 7),
		Position(32526, 32784, 7)
	}

	local destination = randomPositionsPortHope[math.random(#randomPositionsPortHope)]

	if player:removeTotalMoney(160) then
		player:teleportTo(destination)
		destination:sendMagicEffect(CONST_ME_TELEPORT)
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	else
		npcHandler:say("You don't have enough gold.", cid)
	end
end)

keywordHandler:addKeyword({'sail'}, StdModule.say, {npcHandler = npcHandler, text = 'Where do you want to go? To {Thais}, {Carlin}, {Port Hope}, {Ab\'Dendriel}, {Venore}, {Ankrahmun} or {Cormaya}?'})
keywordHandler:addKeyword({'passage'}, StdModule.say, {npcHandler = npcHandler, text = 'Where do you want to go? To {Thais}, {Carlin}, {Port Hope}, {Ab\'Dendriel}, {Venore}, {Ankrahmun} or {Cormaya}?'})
keywordHandler:addKeyword({'name'}, StdModule.say, {npcHandler = npcHandler, text = 'My name is Captain Seahorse from the Royal Tibia Line.'})
keywordHandler:addKeyword({'edron'}, StdModule.say, {npcHandler = npcHandler, text = 'This is Edron. Where do you want to go?'})
keywordHandler:addKeyword({'yalahar'}, StdModule.say, {npcHandler = npcHandler, text = 'I\'m sorry, but we don\'t serve this route. However, I heard that Wyrdin here in Edron is looking for adventurers to go on a trip to Yalahar for him.'})

npcHandler:setMessage(MESSAGE_GREET, 'Welcome on board, |PLAYERNAME|. Where may I {sail} you today?')
npcHandler:setMessage(MESSAGE_FAREWELL, 'Good bye. Recommend us if you were satisfied with our service.')
npcHandler:setMessage(MESSAGE_WALKAWAY, 'Good bye then.')

npcHandler:addModule(FocusModule:new())