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
			if player:getStorageValue(Storage.BloodBrothers.SuspectLisander) < 1 then
				npcHandler:say("A cookie? How... quaint. *eats it with visible discomfort, but eats it nonetheless* Satisfied?", cid)
				player:setStorageValue(Storage.BloodBrothers.SuspectLisander, 1)
			else
				npcHandler:say("You already gave me one of those.", cid)
			end
		else
			npcHandler:say("A cookie? That's... unexpected, but thank you, I suppose.", cid)
		end
	end

	return true
end

npcHandler:setMessage(MESSAGE_GREET, "What do you want, |PLAYERNAME|?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Farewell.")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())