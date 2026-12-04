local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

local TRUST_COST = 5000
local VAMPIRIC_CREST_ITEMID = 9955

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end

	local player = Player(cid)
	if not player then
		return false
	end

	if msgcontains(msg, "mission") then
		if player:getStorageValue(Storage.BloodBrothers.Questline) < 1 then
			npcHandler:say({
				"Be greeted, adventurer. I assume you have read the note about the vampire threat in this city. ...",
				"Our nightly blood-sucking visitors put the inhabitants of Yalahar in constant danger. Maybe an outsider like you could help us. Would you try?"
			}, cid)
			npcHandler.topic[cid] = 1
		elseif player:getStorageValue(Storage.BloodBrothers.Questline) == 1 then
			npcHandler:say("How would I know I can trust you? Bring me " .. TRUST_COST .. " gold coins as proof of your good intentions. Do you have it with you?", cid)
			npcHandler.topic[cid] = 2

		elseif player:getStorageValue(Storage.BloodBrothers.Questline) == 2 then
			npcHandler:say({
				"Anyone in this city could really be a vampire, even the most unsuspicious citizen. I want you to find that brood. ...",
				"Go talk to Serafin, Lisander, Maris and Armenius. Offer each of them a {cookie} and watch their reaction closely."
			}, cid)
			npcHandler.topic[cid] = 0

		elseif player:getStorageValue(Storage.BloodBrothers.Questline) == 3 then
			if player:getStorageValue(Storage.BloodBrothers.SuspectSerafin) == 1
					and player:getStorageValue(Storage.BloodBrothers.SuspectLisander) == 1
					and player:getStorageValue(Storage.BloodBrothers.SuspectMaris) == 1
					and player:getStorageValue(Storage.BloodBrothers.SuspectArmenius) == 1 then
				npcHandler:say({
					"Excellent, you spoke to all four of them. Now listen - I developed a spell to reveal the master vampire. The words are: 'Alori Mort'. ...",
					"Go to Armenius and say it in front of him. I have a feeling about that one."
				}, cid)
				player:setStorageValue(Storage.BloodBrothers.Questline, 4)
			else
				npcHandler:say("Come back once you've spoken to all four of them: Serafin, Lisander, Maris and Armenius.", cid)
			end
			npcHandler.topic[cid] = 0

		elseif player:getStorageValue(Storage.BloodBrothers.Questline) == 4 then
			npcHandler:say("So, who is the master vampire?", cid)
			npcHandler.topic[cid] = 3

		elseif player:getStorageValue(Storage.BloodBrothers.Questline) == 5 then
			if player:getStorageValue(Storage.BloodBrothers.BossBoreth) == 1
					and player:getStorageValue(Storage.BloodBrothers.BossLersatio) == 1
					and player:getStorageValue(Storage.BloodBrothers.BossMarziel) == 1
					and player:getStorageValue(Storage.BloodBrothers.BossArthei) == 1 then
				npcHandler:say({
					"Incredible... you really did it. You defeated all four of the brothers. Unbelievable. ...",
					"As reward for your deeds, I'll grant you this special crest. I won't reveal what it does, but I'm sure you'll find out for yourself."
				}, cid)
				player:setStorageValue(Storage.BloodBrothers.Questline, 6)
				player:addItem(VAMPIRIC_CREST_ITEMID, 1)
				player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
			else
				npcHandler:say("Come back once you've defeated all four vampire lords: Boreth, Lersatio, Marziel and Arthei.", cid)
			end
			npcHandler.topic[cid] = 0

		else
			npcHandler:say("Thank you again for everything you've done for this city.", cid)
			npcHandler.topic[cid] = 0
		end

	elseif msgcontains(msg, "yes") then
		if npcHandler.topic[cid] == 1 then
			player:setStorageValue(Storage.BloodBrothers.Questline, 1)
			npcHandler:say("There's one problem though. How would I know I can trust you? Bring me " .. TRUST_COST .. " gold coins as proof of your good intentions. Ask me about your mission again once you have it.", cid)
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 2 then
			if player:removeTotalMoney(TRUST_COST) then
				npcHandler:say("Very well, I think I can trust you now. Talk to me again about your mission.", cid)
				player:setStorageValue(Storage.BloodBrothers.Questline, 2)
			else
				npcHandler:say("Come back once you have " .. TRUST_COST .. " gold coins with you.", cid)
			end
			npcHandler.topic[cid] = 0
		end

	elseif msgcontains(msg, "armenius") then
		if npcHandler.topic[cid] == 3 then
			npcHandler:say({
				"I knew it... so Armenius is the master. Listen, their real power lies on the island of Vengoth. ...",
				"Take a boat there and hunt down the four vampire lords: Boreth, Lersatio, Marziel and Arthei. Come back once all four are dead."
			}, cid)
			player:setStorageValue(Storage.BloodBrothers.Questline, 5)
			npcHandler.topic[cid] = 0
		end
	end

	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Be greeted, adventurer |PLAYERNAME|. Please excuse me if I appear distracted!")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye, |PLAYERNAME|.")
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())