local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, type, msg) npcHandler:onCreatureSay(cid, type, msg) end
function onThink() npcHandler:onThink() end

-- Marlin Quest
local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end

	local player = Player(cid)
	if msgcontains(msg, "marlin") then
		if player:getItemCount(7963) > 0 then
			npcHandler:say("WOW! You have a marlin!! I could make a nice decoration for your wall from it. May I have it?", cid)
			npcHandler.topic[cid] = 1
		end

	elseif msgcontains(msg, "yes") and npcHandler.topic[cid] == 1 then
		if player:removeItem(7963, 1) then
			npcHandler:say("Yeah! Now let's see... <fumble fumble> There you go, I hope you like it!", cid)
			player:addItem(7964, 1)
		else
			npcHandler:say("You don't have the fish.", cid)
		end
		npcHandler.topic[cid] = 0

	elseif msgcontains(msg, "no") and npcHandler.topic[cid] == 1 then
		npcHandler:say("Then no.", cid)
		npcHandler.topic[cid] = 0
	end

	return true
end

-- Travel System (keywords)
local function addTravelKeyword(keyword, text, cost, destination, action)
	if destination then
		local travelKeyword = keywordHandler:addKeyword({keyword}, StdModule.say, {
			npcHandler = npcHandler,
			text = text or 'Do you want to travel to ' .. keyword:titleCase() .. ' for ' .. cost .. ' gold?',
			cost = cost,
			discount = 'postman'
		})

		travelKeyword:addChildKeyword({'yes'}, StdModule.travel, {
			npcHandler = npcHandler,
			premium = false,
			cost = cost,
			discount = 'postman',
			destination = destination
		})

		travelKeyword:addChildKeyword({'no'}, StdModule.say, {
			npcHandler = npcHandler,
			text = 'Maybe later.',
			reset = true
		})
	elseif action then
		local travelKeyword = keywordHandler:addKeyword({keyword}, StdModule.say, {
			npcHandler = npcHandler,
			text = text or 'Do you want to travel to ' .. keyword:titleCase() .. ' for ' .. cost .. ' gold?',
			cost = cost,
			discount = 'postman'
		})

		travelKeyword:addChildKeyword({'yes'}, function(cid)
			local player = Player(cid)
			action(player)
		end, {})

		travelKeyword:addChildKeyword({'no'}, StdModule.say, {
			npcHandler = npcHandler,
			text = 'Maybe later.',
			reset = true
		})
	end
end

-- Edron com posição aleatória
addTravelKeyword("edron", "Do you want to get to Edron for 20 gold coins?", 20, nil, function(player)
	local randomPositionsEdron = {
		Position(33178, 31766, 7), Position(33179, 31769, 7), Position(33177, 31767, 7),
		Position(33180, 31767, 7), Position(33181, 31768, 7), Position(33181, 31765, 7),
		Position(33176, 31765, 7), Position(33178, 31764, 7), Position(33183, 31766, 7),
		Position(33182, 31767, 7), Position(33178, 31769, 7)
	}

	local destination = randomPositionsEdron[math.random(#randomPositionsEdron)]

	if player:removeTotalMoney(20) then
		player:teleportTo(destination)
		destination:sendMagicEffect(CONST_ME_TELEPORT)
	else
		npcHandler:say("You don't have enough gold.", player)
	end
end)

-- Eremo com destino fixo
addTravelKeyword("eremo", "Oh, you know the good old sage Eremo. I can bring you to his little island. Do you want me to do that?", 0, Position(33315, 31882, 7))

-- "bring me to" system
local function Cptl(f, r) return f:upper() .. r:lower() end
local exhausts = 159321

function creatureSayCallback(cid, type, msg)
	local player = Player(cid)
	local cmsg = msg:gsub("(%a)([%w_']*)", Cptl)

	if not npcHandler:isFocused(cid) then
		if os.time() < getPlayerStorageValue(cid, exhausts) then
			npcHandler:say('Sorry, but you need to wait two seconds before travel again.', cid)
			player:getPosition():sendMagicEffect(CONST_ME_POFF)
			return true
		end

		if msg == "bring me to eremo" then
			npcHandler:addFocus(cid)
			local position = Position(33315, 31882, 7)

			player:teleportTo(position)
			position:sendMagicEffect(CONST_ME_TELEPORT)

		elseif msg == "bring me to edron" then
			npcHandler:addFocus(cid)
			local positions = {
				Position(33178, 31766, 7), Position(33179, 31769, 7), Position(33177, 31767, 7),
				Position(33180, 31767, 7), Position(33181, 31768, 7), Position(33181, 31765, 7),
				Position(33176, 31765, 7), Position(33178, 31764, 7), Position(33183, 31766, 7),
				Position(33182, 31767, 7), Position(33178, 31769, 7)
			}

			local dest = positions[math.random(#positions)]
			if doPlayerRemoveMoney(cid, 20) then
				player:teleportTo(dest)
				dest:sendMagicEffect(CONST_ME_TELEPORT)
			else
				npcHandler:say("You don't have enough gold.", cid)
				npcHandler:releaseFocus(cid)
			end
		end

		setPlayerStorageValue(cid, exhausts, os.time() + 2)
	end

	return true
end

-- Basic Keywords
keywordHandler:addKeyword({'job'}, StdModule.say, {npcHandler = npcHandler, text = "I'm a fisherman and I take along people to Edron. You can also buy some fresh fish."})
keywordHandler:addKeyword({'captain'}, StdModule.say, {npcHandler = npcHandler, text = "I'm a fisherman and I take along people to Edron. You can also buy some fresh fish."})
keywordHandler:addKeyword({'fish'}, StdModule.say, {npcHandler = npcHandler, text = "My fish is of the finest quality you could find. Ask me for a trade to check for yourself."})
keywordHandler:addKeyword({'cormaya'}, StdModule.say, {npcHandler = npcHandler, text = "It's a lovely and peaceful isle. Did you already visit the nice sandy beach?"})
keywordHandler:addKeyword({'name'}, StdModule.say, {npcHandler = npcHandler, text = "My name is Pemaret, the fisherman."})

-- Messages
npcHandler:setMessage(MESSAGE_GREET, "Greetings, young man. Looking for a passage or some fish, |PLAYERNAME|?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye, |PLAYERNAME|.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good bye.")

-- Callbacks
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
