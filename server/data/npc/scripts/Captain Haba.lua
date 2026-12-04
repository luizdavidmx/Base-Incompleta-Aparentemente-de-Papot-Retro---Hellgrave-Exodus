local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)		end
function onCreatureSay(cid, type, msg)	npcHandler:onCreatureSay(cid, type, msg)	end
function onThink()						npcHandler:onThink()						end

local missionPrice = 50000
local requiredLevel = 100
local huntPosition = Position(31935, 31008, 6)

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end

	local player = Player(cid)
	if not player then
		return false
	end

	local storage = player:getStorageValue(Storage.CaptainHaba)

	if msgcontains(msg, "mission") then
		if player:getLevel() < requiredLevel then
			npcHandler:say("Harrr, this hunt ain't fo' weak landlubbers. Ya need to be at least level 100 to join the sea serpent hunt.", cid)
			npcHandler.topic[cid] = 0
			return true
		end

		if storage < 1 then
			npcHandler:say("Ya wanna join the hunt fo' the sea serpent? Be warned ya may pay with ya life! I can prepare everything and take ya there, but it'll cost 50000 gold coins. Are ya in to it?", cid)
			npcHandler.topic[cid] = 1
		elseif storage >= 2 then
			npcHandler:say("Ya already paid fo' the sea serpent hunt. Just say hunt when ya're ready to put out to sea.", cid)
			npcHandler.topic[cid] = 0
		else
			npcHandler:say("I can prepare everything and take ya to the sea serpent hunt, but it'll cost 50000 gold coins. Are ya in to it?", cid)
			npcHandler.topic[cid] = 1
		end

	elseif msgcontains(msg, "yes") then
		if npcHandler.topic[cid] == 1 then
			if player:getLevel() < requiredLevel then
				npcHandler:say("Harrr, ya need to be at least level 100 to join this hunt.", cid)
				npcHandler.topic[cid] = 0
				return true
			end

			if player:removeMoney(missionPrice) then
				npcHandler:say("A'right! Everything is ready. From now on, just say hunt whenever ya want to go after the sea serpents.", cid)
				player:setStorageValue(Storage.CaptainHaba, 2)
			else
				npcHandler:say("Ya don't have enough money. I need 50000 gold coins to prepare this hunt.", cid)
			end

			npcHandler.topic[cid] = 0
		end

	elseif msgcontains(msg, "hunt") then
		if player:getLevel() < requiredLevel then
			npcHandler:say("Harrr, this hunt ain't fo' weak landlubbers. Ya need to be at least level 100 to go there.", cid)
			npcHandler.topic[cid] = 0
			return true
		end

		if storage < 2 then
			npcHandler:say("Ya haven't paid fo' this hunt yet. Ask me for a mission first.", cid)
			npcHandler.topic[cid] = 0
			return true
		end

		local tile = Tile(huntPosition)
		if not tile then
			npcHandler:say("Arrr, the sea ain't ready right now. Come back later.", cid)
			npcHandler.topic[cid] = 0
			return true
		end

		npcHandler:say("Let's go fo' a hunt and bring the beast down!", cid)
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
		player:teleportTo(huntPosition, false)
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
		npcHandler.topic[cid] = 0
	end

	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:setMessage(MESSAGE_GREET, "Harrr, landlubber wha'd ya want?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Bye.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Bye.")
npcHandler:addModule(FocusModule:new())