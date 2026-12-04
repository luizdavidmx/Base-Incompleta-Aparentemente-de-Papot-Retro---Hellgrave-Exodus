local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()		npcHandler:onThink()		end

local voices = { {text = 'This weather is killing me. If I only had enough money to retire.'} }
npcHandler:addModule(VoiceModule:new(voices))

-- Travel
local function addTravelKeyword(keyword, cost, destination)
	local travelKeyword = keywordHandler:addKeyword({keyword}, StdModule.say, {npcHandler = npcHandler, text = 'Do you seek a passage to ' .. keyword:titleCase() .. ' for ' .. cost ..'?', cost = cost, discount = 'postman'})
		travelKeyword:addChildKeyword({'yes'}, StdModule.travel, {npcHandler = npcHandler, premium = true, cost = cost, discount = 'postman', destination = destination})
		travelKeyword:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, text = 'We would like to serve you some time.', reset = true})
end

addTravelKeyword('ab\'dendriel', 150, Position(32733, 31669, 7))
addTravelKeyword('darashia', 200, Position(33291, 32480, 7))
addTravelKeyword('venore', 175, Position(32957, 32023, 7))
addTravelKeyword('ankrahmun', 220, Position(33091, 32884, 7))
addTravelKeyword('port hope', 250, Position(32532, 32783, 7))
addTravelKeyword('thais', 190, Position(32314, 32212, 7))
addTravelKeyword('carlin', 175, Position(32389, 31821, 7))

-- START BRING ME TO --

local exhausts = 159321

local bringMeToTravels = {
	["bring me to ab'dendriel"] = {
		cost = 150,
		positions = {
			Position(32733, 31669, 7)
		}
	},

	["bring me to darashia"] = {
		cost = 200,
		positions = {
			Position(33289, 32481, 6)
		}
	},

	["bring me to venore"] = {
		cost = 175,
		positions = {
			Position(32957, 32023, 7)
		}
	},

	["bring me to ankrahmun"] = {
		cost = 220,
		positions = {
			Position(33092, 32883, 6)
		}
	},

	["bring me to port hope"] = {
		cost = 250,
		positions = {
			Position(32532, 32783, 7)
		}
	},

	["bring me to thais"] = {
		cost = 190,
		positions = {
			Position(32314, 32212, 7)
		}
	},

	["bring me to liberty bay"] = {
		cost = 265,
		positions = {
			Position(32285, 32891, 6)
		}
	},

	["bring me to carlin"] = {
		cost = 175,
		positions = {
			Position(32389, 31821, 7)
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

	setPlayerStorageValue(cid, exhausts, os.time() + 2)
	npcHandler:releaseFocus(cid)
	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- END BRING ME TO --

-- Kick
keywordHandler:addKeyword({'kick'}, StdModule.kick, {npcHandler = npcHandler, destination = {Position(32811, 31267, 6), Position(32811, 31270, 6), Position(32811, 31273, 6)}})

-- Basic
keywordHandler:addKeyword({'sail'}, StdModule.say, {npcHandler = npcHandler, text = 'Do you want to go to {Thais}?'})
keywordHandler:addKeyword({'job'}, StdModule.say, {npcHandler = npcHandler, text = 'I am the captain of this ship.'})
keywordHandler:addKeyword({'captain'}, StdModule.say, {npcHandler = npcHandler, text = 'I am the captain of this ship.'})
keywordHandler:addKeyword({'name'}, StdModule.say, {npcHandler = npcHandler, text = 'I\'m Karith. I don\'t belong to a caste any longer, and only serve the Yalahari.'})
keywordHandler:addKeyword({'yalahar'}, StdModule.say, {npcHandler = npcHandler, text = 'The city was a marvel to behold. It is certain that it have been the many foreigners that ruined it.'})

npcHandler:setMessage(MESSAGE_GREET, "Hello! Tell me what's on your mind. Time is money.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good bye.")

local focusModule = FocusModule:new()
focusModule:addGreetMessage({'hi', 'hello', 'ashari'})
focusModule:addFarewellMessage({'bye', 'farewell', 'asgha thrazi'})
npcHandler:addModule(focusModule)