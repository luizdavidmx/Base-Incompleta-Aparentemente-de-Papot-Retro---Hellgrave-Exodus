local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, type, msg) npcHandler:onCreatureSay(cid, type, msg) end
function onThink() npcHandler:onThink() end

local voices = { {text = 'Passages to Carlin, Ab\'Dendriel, Port Hope, Edron, Venore, Yalahar.'} }
npcHandler:addModule(VoiceModule:new(voices))

local function markPostmanCarlin(player)
	if player:getStorageValue(Storage.postman.Mission01) == 1 then
		if player:getStorageValue(Storage.postman.TravelCarlin) ~= 1 then
			player:setStorageValue(Storage.postman.TravelCarlin, 1)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You visited Carlin. Now head to Edron.")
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

local function Cptl(f, r)
	return f:upper() .. r:lower()
end

local exhausts = 159321

function creatureSayCallback(cid, type, msg)
	local player = Player(cid)
	if not player then
		return true
	end

	local cmsg = msg:gsub("(%a)([%w_']*)", Cptl)

	if not npcHandler:isFocused(cid) then
		if os.time() < getPlayerStorageValue(cid, exhausts) then
			npcHandler:say('Sorry, but you need to wait two seconds before travel again.', cid)
			player:getPosition():sendMagicEffect(CONST_ME_POFF)

		elseif msg == "bring me to ab'dendriel" then
			npcHandler:addFocus(cid)

			local randomPositionsab = {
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

			local randomPositionab = randomPositionsab[math.random(#randomPositionsab)]

			if not player:isPremium() then
				selfSay('Only premium accounts can use this service.')
				npcHandler:releaseFocus(cid)
			elseif doPlayerRemoveMoney(cid, 130) == TRUE then
				player:teleportTo(randomPositionab, true)
				randomPositionab:sendMagicEffect(CONST_ME_TELEPORT)
				doSendMagicEffect(randomPositionab, 11)
			else
				selfSay('Not enough gold.')
				npcHandler:releaseFocus(cid)
			end

		elseif msg == "bring me to carlin" then
			npcHandler:addFocus(cid)

			local randomPositionscarlin = {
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

			local randomPositioncarlin = randomPositionscarlin[math.random(#randomPositionscarlin)]

			if not player:isPremium() then
				selfSay('Only premium accounts can use this service.')
				npcHandler:releaseFocus(cid)
			elseif doPlayerRemoveMoney(cid, 110) == TRUE then
				player:teleportTo(randomPositioncarlin, true)
				randomPositioncarlin:sendMagicEffect(CONST_ME_TELEPORT)
				doSendMagicEffect(randomPositioncarlin, 11)

				markPostmanCarlin(player)
			else
				selfSay('Not enough gold.')
				npcHandler:releaseFocus(cid)
			end

		elseif msg == "bring me to svargrond" then
			npcHandler:addFocus(cid)

			local randomPositionssvar = {
				Position(32340, 31112, 6),
				Position(32339, 31110, 6),
				Position(32343, 31110, 6),
				Position(32341, 31108, 6),
				Position(32343, 31107, 6),
				Position(32336, 31109, 6),
				Position(32342, 31110, 6),
				Position(32341, 31109, 6),
				Position(32341, 31114, 6)
			}

			local randomPositionssvar = randomPositionssvar[math.random(#randomPositionssvar)]

			if not player:isPremium() then
				selfSay('Only premium accounts can use this service.')
				npcHandler:releaseFocus(cid)
			elseif doPlayerRemoveMoney(cid, 200) == TRUE then
				player:teleportTo(randomPositionssvar, true)
				randomPositionssvar:sendMagicEffect(CONST_ME_TELEPORT)
				doSendMagicEffect(randomPositionssvar, 11)
			else
				selfSay('Not enough gold.')
				npcHandler:releaseFocus(cid)
			end

		elseif msg == "bring me to edron" then
			npcHandler:addFocus(cid)

			local randomPositionsedron = {
				Position(33178, 31766, 7),
				Position(33179, 31769, 7),
				Position(33177, 31767, 7),
				Position(33180, 31767, 7),
				Position(33181, 31768, 7),
				Position(33181, 31765, 7),
				Position(33176, 31765, 7),
				Position(33178, 31764, 7),
				Position(33183, 31766, 7),
				Position(33182, 31767, 7),
				Position(33178, 31769, 7)
			}

			local randomPositionedron = randomPositionsedron[math.random(#randomPositionsedron)]

			if not player:isPremium() then
				selfSay('Only premium accounts can use this service.')
				npcHandler:releaseFocus(cid)
			elseif doPlayerRemoveMoney(cid, 160) == TRUE then
				player:teleportTo(randomPositionedron, true)
				randomPositionedron:sendMagicEffect(CONST_ME_TELEPORT)
				doSendMagicEffect(randomPositionedron, 11)
			else
				selfSay('Not enough gold.')
				npcHandler:releaseFocus(cid)
			end

		elseif msg == "bring me to port hope" then
			npcHandler:addFocus(cid)

			local randomPositionsport = {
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

			local randomPositionport = randomPositionsport[math.random(#randomPositionsport)]

			if not player:isPremium() then
				selfSay('Only premium accounts can use this service.')
				npcHandler:releaseFocus(cid)
			elseif doPlayerRemoveMoney(cid, 160) == TRUE then
				player:teleportTo(randomPositionport, true)
				randomPositionport:sendMagicEffect(CONST_ME_TELEPORT)
				doSendMagicEffect(randomPositionport, 11)
			else
				selfSay('Not enough gold.')
				npcHandler:releaseFocus(cid)
			end

		elseif msg == "bring me to venore" then
			npcHandler:addFocus(cid)

			local randomPositionsvenore = {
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

			local randomPositionvenore = randomPositionsvenore[math.random(#randomPositionsvenore)]

			if not player:isPremium() then
				selfSay('Only premium accounts can use this service.')
				npcHandler:releaseFocus(cid)
			elseif doPlayerRemoveMoney(cid, 170) == TRUE then
				player:teleportTo(randomPositionvenore, true)
				randomPositionvenore:sendMagicEffect(CONST_ME_TELEPORT)
				doSendMagicEffect(randomPositionvenore, 11)
			else
				selfSay('Not enough gold.')
				npcHandler:releaseFocus(cid)
			end

		elseif msg == "bring me to yalahar" then
			npcHandler:addFocus(cid)

			local randomPositionsyalahar = {
				Position(32817, 31278, 5)
			}

			local randomPositionyalahar = randomPositionsyalahar[math.random(#randomPositionsyalahar)]

			if not player:isPremium() then
				selfSay('Only premium accounts can use this service.')
				npcHandler:releaseFocus(cid)
			elseif doPlayerRemoveMoney(cid, 200) == TRUE then
				player:teleportTo(randomPositionyalahar, true)
				randomPositionyalahar:sendMagicEffect(CONST_ME_TELEPORT)
				doSendMagicEffect(randomPositionyalahar, 11)
			else
				selfSay('Not enough gold.')
				npcHandler:releaseFocus(cid)
			end
		end

		setPlayerStorageValue(cid, exhausts, 2 + os.time())
	end

	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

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

		markPostmanCarlin(player)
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

addTravelKeyword("edron", 160, nil, function(player, cid)
	local randomPositionsEdron = {
		Position(33178, 31766, 7),
		Position(33179, 31769, 7),
		Position(33177, 31767, 7),
		Position(33180, 31767, 7),
		Position(33181, 31768, 7),
		Position(33181, 31765, 7),
		Position(33176, 31765, 7),
		Position(33178, 31764, 7),
		Position(33183, 31766, 7),
		Position(33182, 31767, 7),
		Position(33178, 31769, 7)
	}

	local destination = randomPositionsEdron[math.random(#randomPositionsEdron)]

	if player:removeTotalMoney(160) then
		player:teleportTo(destination)
		destination:sendMagicEffect(CONST_ME_TELEPORT)
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	else
		npcHandler:say("You don't have enough gold.", cid)
	end
end)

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
	else
		npcHandler:say("You don't have enough gold.", cid)
	end
end)

addTravelKeyword("svargrond", 200, nil, function(player, cid)
	local randomPositionsVenore = {
		Position(32340, 31112, 6),
		Position(32339, 31110, 6),
		Position(32343, 31110, 6),
		Position(32341, 31108, 6),
		Position(32343, 31107, 6),
		Position(32336, 31109, 6),
		Position(32342, 31110, 6),
		Position(32341, 31109, 6),
		Position(32341, 31114, 6)
	}

	local destination = randomPositionsVenore[math.random(#randomPositionsVenore)]

	if player:removeTotalMoney(170) then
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

-- Yalahar (postman discount applied automatically by the engine)
local yalaharCost = 200
local yalaharKeyword = keywordHandler:addKeyword({'yalahar'}, StdModule.say, {npcHandler = npcHandler, text = 'Do you seek a passage to Yalahar for ' .. yalaharCost .. ' gold?', cost = yalaharCost, discount = 'postman'})
yalaharKeyword:addChildKeyword({'yes'}, StdModule.travel, {npcHandler = npcHandler, premium = true, cost = yalaharCost, discount = 'postman', destination = Position(32817, 31278, 5)})
yalaharKeyword:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, text = 'We would like to serve you some time.', reset = true})

keywordHandler:addKeyword({'name'}, StdModule.say, {npcHandler = npcHandler, text = 'My name is Captain Bluebear from the Royal Tibia Line.'})
keywordHandler:addKeyword({'job'}, StdModule.say, {npcHandler = npcHandler, text = 'I am the captain of this sailing-ship.'})
keywordHandler:addKeyword({'captain'}, StdModule.say, {npcHandler = npcHandler, text = 'I am the captain of this sailing-ship.'})
keywordHandler:addKeyword({'ship'}, StdModule.say, {npcHandler = npcHandler, text = 'The Royal Tibia Line connects all seaside towns of Tibia.'})
keywordHandler:addKeyword({'line'}, StdModule.say, {npcHandler = npcHandler, text = 'The Royal Tibia Line connects all seaside towns of Tibia.'})
keywordHandler:addKeyword({'company'}, StdModule.say, {npcHandler = npcHandler, text = 'The Royal Tibia Line connects all seaside towns of Tibia.'})
keywordHandler:addKeyword({'tibia'}, StdModule.say, {npcHandler = npcHandler, text = 'The Royal Tibia Line connects all seaside towns of Tibia.'})
keywordHandler:addKeyword({'good'}, StdModule.say, {npcHandler = npcHandler, text = 'We can transport everything you want.'})
keywordHandler:addKeyword({'passenger'}, StdModule.say, {npcHandler = npcHandler, text = 'We would like to welcome you on board.'})
keywordHandler:addKeyword({'trip'}, StdModule.say, {npcHandler = npcHandler, text = 'Where do you want to go? To {Carlin}, {Port Hope}, {Ab\'Dendriel}, {Venore}, {Edron} or {Yalahar}?'})
keywordHandler:addKeyword({'route'}, StdModule.say, {npcHandler = npcHandler, text = 'Where do you want to go? To {Carlin}, {Port Hope}, {Ab\'Dendriel}, {Venore}, {Edron} or {Yalahar}?'})
keywordHandler:addKeyword({'passage'}, StdModule.say, {npcHandler = npcHandler, text = 'Where do you want to go? To {Carlin}, {Port Hope}, {Ab\'Dendriel}, {Venore}, {Edron} or {Yalahar}?'})
keywordHandler:addKeyword({'town'}, StdModule.say, {npcHandler = npcHandler, text = 'Where do you want to go? To {Carlin}, {Port Hope}, {Ab\'Dendriel}, {Venore}, {Edron} or {Yalahar}?'})
keywordHandler:addKeyword({'destination'}, StdModule.say, {npcHandler = npcHandler, text = 'Where do you want to go? To {Carlin}, {Port Hope}, {Ab\'Dendriel}, {Venore}, {Edron} or {Yalahar}?'})
keywordHandler:addKeyword({'sail'}, StdModule.say, {npcHandler = npcHandler, text = 'Where do you want to go? To {Carlin}, {Port Hope}, {Ab\'Dendriel}, {Venore}, {Edron} or {Yalahar}?'})
keywordHandler:addKeyword({'go'}, StdModule.say, {npcHandler = npcHandler, text = 'Where do you want to go? To {Carlin}, {Port Hope}, {Ab\'Dendriel}, {Venore}, {Edron} or {Yalahar}?'})
keywordHandler:addKeyword({'ice'}, StdModule.say, {npcHandler = npcHandler, text = 'I\'m sorry, but we don\'t serve the routes to the Ice Islands.'})
keywordHandler:addKeyword({'senja'}, StdModule.say, {npcHandler = npcHandler, text = 'I\'m sorry, but we don\'t serve the routes to the Ice Islands.'})
keywordHandler:addKeyword({'folda'}, StdModule.say, {npcHandler = npcHandler, text = 'I\'m sorry, but we don\'t serve the routes to the Ice Islands.'})
keywordHandler:addKeyword({'vega'}, StdModule.say, {npcHandler = npcHandler, text = 'I\'m sorry, but we don\'t serve the routes to the Ice Islands.'})
keywordHandler:addKeyword({'darashia'}, StdModule.say, {npcHandler = npcHandler, text = 'I\'m not sailing there. This route is afflicted by a ghostship! However I\'ve heard that Captain Fearless from Venore sails there.'})
keywordHandler:addKeyword({'darama'}, StdModule.say, {npcHandler = npcHandler, text = 'I\'m not sailing there. This route is afflicted by a ghostship! However I\'ve heard that Captain Fearless from Venore sails there.'})
keywordHandler:addKeyword({'ghost'}, StdModule.say, {npcHandler = npcHandler, text = 'Many people who sailed to Darashia never returned because they were attacked by a ghostship! I\'ll never sail there!'})
keywordHandler:addKeyword({'thais'}, StdModule.say, {npcHandler = npcHandler, text = 'This is Thais. Where do you want to go?'})

npcHandler:setMessage(MESSAGE_GREET, 'Welcome on board, |PLAYERNAME|. Where can I {sail} you today?')
npcHandler:setMessage(MESSAGE_FAREWELL, 'Good bye. Recommend us if you were satisfied with our service.')
npcHandler:setMessage(MESSAGE_WALKAWAY, 'Good bye then.')

npcHandler:addModule(FocusModule:new())
