local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, type, msg) npcHandler:onCreatureSay(cid, type, msg) end
function onThink() npcHandler:onThink() end

local voices = { {text = 'Feel the wind in your hair during one of my carpet rides!'} }
npcHandler:addModule(VoiceModule:new(voices))

local function markPostmanEdron(player)
	if player:getStorageValue(Storage.postman.Mission01) == 1 then
		if player:getStorageValue(Storage.postman.TravelEdron) ~= 1 then
			player:setStorageValue(Storage.postman.TravelEdron, 1)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You visited Edron. Now head to Venore.")
		end
	end
end

local function addTravelKeyword(keyword, text, cost, destination, condition, action)
	local travelKeyword = keywordHandler:addKeyword({keyword}, StdModule.say, {
		npcHandler = npcHandler,
		text = text,
		cost = cost,
		discount = 'postman'
	})

	travelKeyword:addChildKeyword({'yes'}, StdModule.travel, {
		npcHandler = npcHandler,
		premium = false,
		text = 'Hold on!',
		cost = cost,
		discount = 'postman',
		destination = destination
	}, nil, action)

	travelKeyword:addChildKeyword({'no'}, StdModule.say, {
		npcHandler = npcHandler,
		text = 'You shouldn\'t miss the experience.',
		reset = true
	})
end

local exhausts = 159321

function creatureSayCallback(cid, type, msg)
	local player = Player(cid)
	if not player then
		return true
	end

	if not npcHandler:isFocused(cid) then
		if os.time() < getPlayerStorageValue(cid, exhausts) then
			npcHandler:say('Sorry, but you need to wait two seconds before travel again.', cid)
			player:getPosition():sendMagicEffect(CONST_ME_POFF)

		elseif msg == "bring me to darashia" then
			npcHandler:addFocus(cid)

			local randomPositionsDarashia = {
				Position(33270, 32440, 6)
			}

			local destination = randomPositionsDarashia[math.random(#randomPositionsDarashia)]

			if doPlayerRemoveMoney(cid, 180) == TRUE then
				player:teleportTo(destination, false)
				destination:sendMagicEffect(CONST_ME_TELEPORT)
				doSendMagicEffect(destination, 11)
			else
				selfSay('Not enough gold.')
				npcHandler:releaseFocus(cid)
			end

		elseif msg == "bring me to edron" then
			npcHandler:addFocus(cid)

			local randomPositionsEdron = {
				Position(33193, 31784, 3)
			}

			local destination = randomPositionsEdron[math.random(#randomPositionsEdron)]

			if doPlayerRemoveMoney(cid, 180) == TRUE then
				player:teleportTo(destination, false)
				destination:sendMagicEffect(CONST_ME_TELEPORT)
				doSendMagicEffect(destination, 11)

				markPostmanEdron(player)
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

addTravelKeyword('edron', 'Do you seek a ride to Edron for 60 Gold Coins?', 60, Position(33193, 31783, 3), nil, function(player)
	markPostmanEdron(player)
end)

addTravelKeyword('darashia', 'Do you seek a ride to Darashia on Darama for 60 Gold Coins?', 60, Position(33270, 32441, 6))

addTravelKeyword('svargrond', 'Do you seek a ride to Svargrond for 60 Gold Coins?', 60, Position(32253, 31098, 4))

keywordHandler:addKeyword({'name'}, StdModule.say, {npcHandler = npcHandler, text = "I am known as Uzon Ibn Kalith."})
keywordHandler:addKeyword({'job'}, StdModule.say, {npcHandler = npcHandler, text = "I am a licensed Darashian carpetpilot. I can bring you to {Darashia}, {Kazordoon} or {Edron}."})
keywordHandler:addKeyword({'caliph'}, StdModule.say, {npcHandler = npcHandler, text = "The caliph welcomes travellers to his land."})
keywordHandler:addKeyword({'kazzan'}, StdModule.say, {npcHandler = npcHandler, text = "The caliph welcomes travellers to his land."})
keywordHandler:addKeyword({'daraman'}, StdModule.say, {npcHandler = npcHandler, text = "Oh, there is so much to tell about Daraman. You better travel to Darama to learn about his teachings."})
keywordHandler:addKeyword({'ferumbras'}, StdModule.say, {npcHandler = npcHandler, text = "I would never transport this one."})
keywordHandler:addKeyword({'drefia'}, StdModule.say, {npcHandler = npcHandler, text = "So you heared about haunted Drefia? Many adventures travel there to test their skills against the undead: vampires, mummies, and ghosts."})
keywordHandler:addKeyword({'excalibug'}, StdModule.say, {npcHandler = npcHandler, text = "Some people claim it is hidden somewhere under the endless sands of the devourer desert in Darama."})
keywordHandler:addKeyword({'thais'}, StdModule.say, {npcHandler = npcHandler, text = "Thais is noisy and overcroweded. That's why I like Darashia more."})
keywordHandler:addKeyword({'tibia'}, StdModule.say, {npcHandler = npcHandler, text = "I have seen almost every place on the continent."})
keywordHandler:addKeyword({'continent'}, StdModule.say, {npcHandler = npcHandler, text = "I could retell the tales of my travels for hours. Sadly another flight is scheduled soon."})
keywordHandler:addKeyword({'carlin'}, StdModule.say, {npcHandler = npcHandler, text = "Just another Thais but with women to lead them."})
keywordHandler:addKeyword({'flying'}, StdModule.say, {npcHandler = npcHandler, text = "You can buy flying carpets only in Darashia."})
keywordHandler:addKeyword({'fly'}, StdModule.say, {npcHandler = npcHandler, text = "I transport travellers to the continent of Darama for a small fee. So many want to see the wonders of the desert and learn the secrets of Darama."})
keywordHandler:addKeyword({'new'}, StdModule.say, {npcHandler = npcHandler, text = "I heard too many news to recall them all."})
keywordHandler:addKeyword({'rumors'}, StdModule.say, {npcHandler = npcHandler, text = "I heard too many news to recall them all."})
keywordHandler:addKeyword({'passage'}, StdModule.say, {npcHandler = npcHandler, text = "I can fly you to {Darashia} on Darama or {Edron} if you like. Where do you want to go?"})
keywordHandler:addKeyword({'transport'}, StdModule.say, {npcHandler = npcHandler, text = "I can fly you to {Darashia} on Darama or {Edron} if you like. Where do you want to go?"})
keywordHandler:addKeyword({'ride'}, StdModule.say, {npcHandler = npcHandler, text = "I can fly you to {Darashia} on Darama, {Fermor hills}, {Fibula}, {Mintwallin} or {Edron} if you like. Where do you want to go?"})
keywordHandler:addKeyword({'trip'}, StdModule.say, {npcHandler = npcHandler, text = "I can fly you to {Darashia} on Darama, {Fermor hills}, {Fibula}, {Mintwallin} or {Edron} if you like. Where do you want to go?"})

npcHandler:setMessage(MESSAGE_GREET, "Daraman's blessings, traveller |PLAYERNAME|.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Daraman's blessings")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Daraman's blessings")

npcHandler:addModule(FocusModule:new())