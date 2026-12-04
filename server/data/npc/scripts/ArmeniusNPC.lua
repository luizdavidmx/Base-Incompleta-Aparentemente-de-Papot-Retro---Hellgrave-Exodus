local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end

	local player = Player(cid)
	if not player then
		return false
	end

	if msgcontains(msg, "cookie") then
		if player:getStorageValue(Storage.BloodBrothers.Questline) == 2 then
			if player:getStorageValue(Storage.BloodBrothers.SuspectArmenius) < 1 then
				npcHandler:say("Ah, how sweet of you! *eats the cookie with an unsettling grin* Delightful. Anything else?", cid)
				player:setStorageValue(Storage.BloodBrothers.SuspectArmenius, 1)
			else
				npcHandler:say("You already fed me one of those, little mouse.", cid)
			end
		else
			npcHandler:say("A cookie? That's... unexpected, but thank you, I suppose.", cid)
		end

	elseif msgcontains(msg, "alori mort") then
		if player:getStorageValue(Storage.BloodBrothers.Questline) == 4 then
			npcHandler:say("...... ...... ... HAHAHAHAHA! Oh, the nerve! How did you know? You'll pay for eavesdropping on my secrets, mortal.", cid)
			player:setStorageValue(Storage.BloodBrothers.Questline, 5)
		else
			npcHandler:say("...... ...... ... What was that supposed to be?", cid)
		end
	end

	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Ah, an adventurer. Be greeted and have a seat. How may I serve you?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Farewell.")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())