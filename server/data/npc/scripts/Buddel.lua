local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)		end
function onCreatureSay(cid, type, msg)	npcHandler:onCreatureSay(cid, type, msg)	end
function onThink()						npcHandler:onThink()						end

local BARBARIAN_MAMMOTH_STORAGE = 12193
local BARBARIAN_MAMMOTH_COMPLETE = 3

local DWARVEN_RING_ID = 2213
local TRAVEL_COST = 100

local destinations = {
	okolnir = {
		name = "Okolnir, home of the frost dragons",
		position = Position(32225, 31381, 7)
	},
	helheim = {
		name = "Helheim",
		position = Position(32462, 31174, 7)
	},
	tyrsung = {
		name = "Tyrsung, where the Venoran hunters have their settlement",
		position = Position(32333, 31227, 7)
	},
	camp = {
		name = "the south of Hrodmir, where the camps of the barbarians are located",
		position = Position(32021, 31294, 7)
	}
}

local function getRandomWrongDestination(correctKeyword)
	local available = {}

	for keyword, data in pairs(destinations) do
		if keyword ~= correctKeyword then
			table.insert(available, data)
		end
	end

	return available[math.random(#available)]
end

local function askTravel(npcHandler, cid, keyword)
	local player = Player(cid)
	if not player then
		return false
	end

	if player:getStorageValue(BARBARIAN_MAMMOTH_STORAGE) < BARBARIAN_MAMMOTH_COMPLETE then
		npcHandler:say("Ya ain't one of us yet. Finish the Barbarian Tests with Sven first, then maybe I'll take ya somewhere... *HICKS*", cid)
		npcHandler.topic[cid] = 0
		return true
	end

	local destination = destinations[keyword]
	if not destination then
		return false
	end

	npcHandler:say("Give me " .. TRAVEL_COST .. " gold coins and I bring you to " .. destination.name .. ". Alright? *HICKS*", cid)
	npcHandler.topic[cid] = 100
	npcHandler.travelDestination[cid] = keyword
	return true
end

local function doTravel(npcHandler, cid)
	local player = Player(cid)
	if not player then
		return false
	end

	local selectedKeyword = npcHandler.travelDestination[cid]
	local selectedDestination = destinations[selectedKeyword]

	if not selectedDestination then
		npcHandler:say("Where was I supposed to take ya again? *HICKS*", cid)
		npcHandler.topic[cid] = 0
		npcHandler.travelDestination[cid] = nil
		return true
	end

	if player:getStorageValue(BARBARIAN_MAMMOTH_STORAGE) < BARBARIAN_MAMMOTH_COMPLETE then
		npcHandler:say("Ya ain't one of us yet. Finish the Barbarian Tests with Sven first, then maybe I'll take ya somewhere... *HICKS*", cid)
		npcHandler.topic[cid] = 0
		npcHandler.travelDestination[cid] = nil
		return true
	end

	if not player:removeTotalMoney(TRAVEL_COST) then
		npcHandler:say("Ya don't have enough gold. I need " .. TRAVEL_COST .. " gold coins. *HICKS*", cid)
		npcHandler.topic[cid] = 0
		npcHandler.travelDestination[cid] = nil
		return true
	end

	local finalDestination = selectedDestination

	if player:getItemCount(DWARVEN_RING_ID) > 0 then
		player:removeItem(DWARVEN_RING_ID, 1)
		npcHandler:say("Ahhh, a dwarven ring! Now I can see straight! Hold tight, I'll take ya to the right place. *HICKS*", cid)
	else
		if math.random(100) <= 25 then
			npcHandler:say("I know where that is! I think... hold tight! *HICKS*", cid)
		else
			finalDestination = getRandomWrongDestination(selectedKeyword)
			npcHandler:say("Sure, sure, I know the way! Or was it the other way? Ah well... *HICKS*", cid)
		end
	end

	player:teleportTo(finalDestination.position)
	finalDestination.position:sendMagicEffect(CONST_ME_TELEPORT)

	npcHandler.topic[cid] = 0
	npcHandler.travelDestination[cid] = nil
	return true
end

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end

	if not npcHandler.travelDestination then
		npcHandler.travelDestination = {}
	end

	local msgLower = msg:lower()

	if msgcontains(msgLower, "okolnir") then
		return askTravel(npcHandler, cid, "okolnir")

	elseif msgcontains(msgLower, "helheim") then
		return askTravel(npcHandler, cid, "helheim")

	elseif msgcontains(msgLower, "tyrsung") then
		return askTravel(npcHandler, cid, "tyrsung")

	elseif msgcontains(msgLower, "camp") then
		return askTravel(npcHandler, cid, "camp")

	elseif msgcontains(msgLower, "yes") then
		if npcHandler.topic[cid] == 100 then
			return doTravel(npcHandler, cid)
		end

	elseif msgcontains(msgLower, "no") then
		if npcHandler.topic[cid] == 100 then
			npcHandler:say("You shouldn't miss the experience. *HICKS*", cid)
			npcHandler.topic[cid] = 0
			npcHandler.travelDestination[cid] = nil
			return true
		end
	end

	return true
end

-- Kick
keywordHandler:addKeyword({'kick'}, StdModule.kick, {
	npcHandler = npcHandler,
	text = 'Get out o\' here! *HICKS*',
	destination = {
		Position(32255, 31193, 7),
		Position(32256, 31193, 7),
		Position(32257, 31193, 7)
	}
})

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())