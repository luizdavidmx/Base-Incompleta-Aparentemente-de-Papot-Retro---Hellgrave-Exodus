local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)	npcHandler:onCreatureSay(cid, type, msg)	end
function onThink()						npcHandler:onThink()						end

local promotionStorage = 859632784
local promotionCost = 20000
local promotionLevel = 20

local function resetTalk(cid)
	npcHandler.topic[cid] = 0
end

local function promotePlayer(player)
	local nextVocation = player:getVocation():getPromotion()

	if not nextVocation then
		return false
	end

	player:setVocation(nextVocation)
	player:setStorageValue(promotionStorage, 1)
	return true
end

local function creatureSayCallback(cid, type, msg)
	local player = Player(cid)
	if not player then
		return false
	end

	local msgL = msg:lower()

	if not npcHandler:isFocused(cid) then
		return false
	end

	if msgL == "promote" or msgL == "promotion" or msgL == "promot" then
		if player:getStorageValue(promotionStorage) == 1 then
			npcHandler:say("You are already promoted.", cid)
			return true
		end

		if player:getLevel() < promotionLevel then
			npcHandler:say("You need level " .. promotionLevel .. " to be promoted.", cid)
			return true
		end

		npcHandler:say("I can promote you for " .. promotionCost .. " gold coins. Do you want me to promote you?", cid)
		npcHandler.topic[cid] = 1
		return true
	end

	if msgL == "yes" and npcHandler.topic[cid] == 1 then
		if player:getStorageValue(promotionStorage) == 1 then
			npcHandler:say("You are already promoted.", cid)
			resetTalk(cid)
			return true
		end

		if player:getLevel() < promotionLevel then
			npcHandler:say("You need level " .. promotionLevel .. " to be promoted.", cid)
			resetTalk(cid)
			return true
		end

		if not player:removeTotalMoney(promotionCost) then
			npcHandler:say("You do not have enough money.", cid)
			resetTalk(cid)
			return true
		end

		if not promotePlayer(player) then
			npcHandler:say("Your vocation cannot be promoted.", cid)
			resetTalk(cid)
			return true
		end

		npcHandler:say("Congratulations! You are now promoted.", cid)
		player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
		resetTalk(cid)
		return true
	end

	if msgL == "no" and npcHandler.topic[cid] == 1 then
		npcHandler:say("Alright then, come back when you are ready.", cid)
		resetTalk(cid)
		return true
	end

	return true
end

keywordHandler:addKeyword({'job'}, StdModule.say, {
	npcHandler = npcHandler,
	text = 'I guide lost souls and worthy adventurers. I can also grant a {promotion}.'
})

keywordHandler:addKeyword({'name'}, StdModule.say, {
	npcHandler = npcHandler,
	text = 'I am Ishebad.'
})

npcHandler:setMessage(MESSAGE_GREET, 'Be mourned, pilgrim in flesh. Are you looking for a promotion?')
npcHandler:setMessage(MESSAGE_FAREWELL, 'Good bye, |PLAYERNAME|!')
npcHandler:setMessage(MESSAGE_WALKAWAY, 'Good bye, |PLAYERNAME|!')

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

npcHandler:addModule(FocusModule:new())