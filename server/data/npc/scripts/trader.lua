local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, type, msg) npcHandler:onCreatureSay(cid, type, msg) end
function onThink() npcHandler:onThink() end

-- ADDON
local FRAGMENT_ID = 28291
local REQUIRED_AMOUNT = 500
local ADDON_BOX_ID = 28290

-- POTIONS
local POTION_FRAGMENT_ID = 28336
local POTION_REQUIRED = 200
local EXP_POTION_ID = 28095
local SKILL_POTION_ID = 28326

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end

	local player = Player(cid)
	msg = msg:lower()

	-- ADDON
	if msgcontains(msg, "addon") then
		npcHandler:say("Do you have "..REQUIRED_AMOUNT.." fragments to trade for a Lucky Addon Box?", cid)
		npcHandler.topic[cid] = 1

	-- POTIONS
	elseif msgcontains(msg, "potion") then
		npcHandler:say(
			"I can trade "..POTION_REQUIRED.." centelhas for an {exp potion} or a {skill potion}. Which one do you want?",
			cid
		)
		npcHandler.topic[cid] = 2

	elseif msgcontains(msg, "exp") and npcHandler.topic[cid] == 2 then
		npcHandler:say("Do you want to trade "..POTION_REQUIRED.." centelhas for an EXP Potion?", cid)
		npcHandler.topic[cid] = 3

	elseif msgcontains(msg, "skill") and npcHandler.topic[cid] == 2 then
		npcHandler:say("Do you want to trade "..POTION_REQUIRED.." centelhas for a Skill Potion?", cid)
		npcHandler.topic[cid] = 4

	-- CONFIRMAÇÕES
	elseif msgcontains(msg, "yes") then

		-- ADDON
		if npcHandler.topic[cid] == 1 then
			if player:removeItem(FRAGMENT_ID, REQUIRED_AMOUNT) then
				player:addItem(ADDON_BOX_ID, 1)
				player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
				npcHandler:say("Here is your Lucky Addon Box! Good luck!", cid)
			else
				npcHandler:say("You don't have enough fragments.", cid)
			end
			npcHandler.topic[cid] = 0

		-- EXP POTION
		elseif npcHandler.topic[cid] == 3 then
			if player:removeItem(POTION_FRAGMENT_ID, POTION_REQUIRED) then
				player:addItem(EXP_POTION_ID, 1)
				player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
				npcHandler:say("Here is your EXP Potion!", cid)
			else
				npcHandler:say("You don't have enough centelhas.", cid)
			end
			npcHandler.topic[cid] = 0

		-- SKILL POTION
		elseif npcHandler.topic[cid] == 4 then
			if player:removeItem(POTION_FRAGMENT_ID, POTION_REQUIRED) then
				player:addItem(SKILL_POTION_ID, 1)
				player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
				npcHandler:say("Here is your Skill Potion!", cid)
			else
				npcHandler:say("You don't have enough centelhas.", cid)
			end
			npcHandler.topic[cid] = 0
		end

	elseif msgcontains(msg, "no") then
		npcHandler:say("Alright, come back when you have the fragments or centelhas!", cid)
		npcHandler.topic[cid] = 0
	end

	return true
end

npcHandler:setMessage(MESSAGE_GREET,
	"Hello |PLAYERNAME|! I trade {addon} boxes and {potions} for fragments or centelhas!"
)
npcHandler:setMessage(MESSAGE_FAREWELL, "See you around!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Bye!")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
