local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)		end
function onCreatureSay(cid, type, msg)	npcHandler:onCreatureSay(cid, type, msg)	end
function onThink()						npcHandler:onThink()						end

local CURE_INGREDIENT_COST = 5000

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end

	local player = Player(cid)
	if not player then
		return false
	end

	if msgcontains(msg, "svargrond") or msgcontains(msg, "passage") then
		npcHandler:say("Do you want to go back to Svargrond?", cid)
		npcHandler.topic[cid] = 10

	elseif msgcontains(msg, "mission") then
		if player:getStorageValue(Storage.TheIceIslands.Questline) == 20 then
			npcHandler:say({
				"I am in dire need of help. A plague has befallen my dogs. I even called a druid of Carlin for help, but all he could do was recommend a strong medicine ...",
				"The problem is that the ingredients for this medicine are extremely rare. Some come from distant lands, and others can only be obtained from traders, hunters and gatherers who charge a high price ...",
				"If you can help me pay for these ingredients, I may be able to prepare the cure and save my dogs. Are you willing to help me?"
			}, cid)
			npcHandler.topic[cid] = 1

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 21 then
			npcHandler:say("For the first part of the medicine, I need to buy a rare desert ingredient. It will cost 5000 gold coins. Do you have the money with you?", cid)
			npcHandler.topic[cid] = 3

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 22 then
			npcHandler:say("The next ingredient must be gathered near geysers, and the people who collect it charge a fair price for the danger. I need 5000 gold coins for it. Do you have the money with you?", cid)
			npcHandler.topic[cid] = 4

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 23 then
			npcHandler:say("Now I need a mineral ingredient taken from dangerous volcanic places. It is not easy to obtain, so I need 5000 gold coins to buy it safely. Do you have the money with you?", cid)
			npcHandler.topic[cid] = 5

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 24 then
			npcHandler:say("The medicine also requires a rare frost herb from the mountains. Gatherers ask a good price for it, so I need 5000 gold coins. Do you have the money with you?", cid)
			npcHandler.topic[cid] = 6

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 25 then
			npcHandler:say("For the next stage of the cure, I need a delicate jungle blossom. It must be fresh and properly prepared, so I need 5000 gold coins to purchase it. Do you have the money with you?", cid)
			npcHandler.topic[cid] = 7

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 26 then
			npcHandler:say("The cure now requires a warmer-region plant used by healers. It is not too common here, so I need 5000 gold coins to buy it from a trader. Do you have the money with you?", cid)
			npcHandler.topic[cid] = 8

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 27 then
			npcHandler:say("Only the final ingredient is missing. It comes from a rare mushroom and must be handled carefully. I need 5000 gold coins to acquire it and finish the medicine. Do you have the money with you?", cid)
			npcHandler.topic[cid] = 9

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 28 then
			npcHandler:say({
				"Thank you. Now I have enough to obtain all necessary ingredients and prepare the medicine. As a reward I grant you the use of our dog sled, which is located to the east of here. ...",
				"The dogs can be a bit moody, but if you always carry some ham with you there shouldnt be any problems. Oh, and Hjaern might have a mission for you. So maybe you go and talk to him."
			}, cid)
			player:setStorageValue(Storage.TheIceIslands.Questline, 29)
			player:setStorageValue(Storage.TheIceIslands.Mission07, 1) -- Questlog The Ice Islands Quest, The Secret of Helheim
			npcHandler.topic[cid] = 0

		else
			npcHandler:say("I have now no mission for you.", cid)
			npcHandler.topic[cid] = 0
		end

	elseif msgcontains(msg, "waterskin") then
		npcHandler:say("Do you want to buy a waterskin for 25 gold?", cid)
		npcHandler.topic[cid] = 2

	elseif msgcontains(msg, "yes") then
		if npcHandler.topic[cid] == 10 then
			player:teleportTo(Position(32306, 31082, 7))
			player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 1 then
			npcHandler:say({
				"A thousand thanks in advance. The cure requires no less than 7 rare ingredients ...",
				"Since these ingredients are difficult to gather in our lands, I will need gold to buy them from hunters, traders and gatherers who know where to find them ...",
				"Each part of the medicine will cost 5000 gold coins. Talk to me about your mission whenever you are ready to help with the first ingredient."
			}, cid)
			player:setStorageValue(Storage.TheIceIslands.Questline, 21)
			player:setStorageValue(Storage.TheIceIslands.Mission06, 1) -- Questlog The Ice Islands Quest, Nibelor 5: Cure the Dogs
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 2 then
			if player:getMoney() >= 25 then
				player:removeTotalMoney(25)
				npcHandler:say("Here you are. A waterskin!", cid)
				player:addItem(7286, 1)
			else
				npcHandler:say("You don't have enough money.", cid)
			end
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 3 then -- First ingredient payment
			if player:removeTotalMoney(CURE_INGREDIENT_COST) then
				npcHandler:say("Thank you. With this money I can buy the first rare ingredient for the dogs' medicine. Talk to me about your mission when you are ready for the next part.", cid)
				player:setStorageValue(Storage.TheIceIslands.Questline, 22)
				player:setStorageValue(Storage.TheIceIslands.Mission06, 2) -- Questlog The Ice Islands Quest, Nibelor 5: Cure the Dogs
			else
				npcHandler:say("You don't have enough gold. I need 5000 gold coins to buy this ingredient.", cid)
			end
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 4 then -- Second ingredient payment
			if player:removeTotalMoney(CURE_INGREDIENT_COST) then
				npcHandler:say("Good. This will pay for the second ingredient. The cure is slowly taking shape, but I still need more. Talk to me about your mission when you are ready.", cid)
				player:setStorageValue(Storage.TheIceIslands.Questline, 23)
				player:setStorageValue(Storage.TheIceIslands.Mission06, 3) -- Questlog The Ice Islands Quest, Nibelor 5: Cure the Dogs
			else
				npcHandler:say("You don't have enough gold. I need 5000 gold coins for the second ingredient.", cid)
			end
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 5 then -- Third ingredient payment
			if player:removeTotalMoney(CURE_INGREDIENT_COST) then
				npcHandler:say("Thank you. This money will allow me to obtain the volcanic mineral needed for the medicine. Talk to me about your mission when you are ready for the next ingredient.", cid)
				player:setStorageValue(Storage.TheIceIslands.Questline, 24)
				player:setStorageValue(Storage.TheIceIslands.Mission06, 4) -- Questlog The Ice Islands Quest, Nibelor 5: Cure the Dogs
			else
				npcHandler:say("You don't have enough gold. I need 5000 gold coins to obtain this dangerous ingredient.", cid)
			end
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 6 then -- Fourth ingredient payment
			if player:removeTotalMoney(CURE_INGREDIENT_COST) then
				npcHandler:say("Excellent. With this, I can buy the frost herb required for the cure. We are making progress. Talk to me about your mission when you are ready.", cid)
				player:setStorageValue(Storage.TheIceIslands.Questline, 25)
				player:setStorageValue(Storage.TheIceIslands.Mission06, 5) -- Questlog The Ice Islands Quest, Nibelor 5: Cure the Dogs
			else
				npcHandler:say("You don't have enough gold. I need 5000 gold coins to buy the frost herb.", cid)
			end
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 7 then -- Fifth ingredient payment
			if player:removeTotalMoney(CURE_INGREDIENT_COST) then
				npcHandler:say("Very good. This will cover the cost of the jungle blossom. The medicine is almost complete, but a few ingredients are still missing. Talk to me about your mission when you are ready.", cid)
				player:setStorageValue(Storage.TheIceIslands.Questline, 26)
				player:setStorageValue(Storage.TheIceIslands.Mission06, 6) -- Questlog The Ice Islands Quest, Nibelor 5: Cure the Dogs
			else
				npcHandler:say("You don't have enough gold. I need 5000 gold coins to purchase this blossom.", cid)
			end
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 8 then -- Sixth ingredient payment
			if player:removeTotalMoney(CURE_INGREDIENT_COST) then
				npcHandler:say("Thank you. With this payment, I can obtain the plant used by healers from warmer regions. Only one final ingredient remains. Talk to me about your mission when you are ready.", cid)
				player:setStorageValue(Storage.TheIceIslands.Questline, 27)
				player:setStorageValue(Storage.TheIceIslands.Mission06, 7) -- Questlog The Ice Islands Quest, Nibelor 5: Cure the Dogs
			else
				npcHandler:say("You don't have enough gold. I need 5000 gold coins to buy this plant.", cid)
			end
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 9 then -- Seventh ingredient payment
			if player:removeTotalMoney(CURE_INGREDIENT_COST) then
				npcHandler:say("Thank you. This final payment will let me acquire the last ingredient and finish preparing the medicine. Talk to me about your mission once more, and I will reward you for saving my dogs.", cid)
				player:setStorageValue(Storage.TheIceIslands.Questline, 28)
				player:setStorageValue(Storage.TheIceIslands.Mission06, 8) -- Questlog The Ice Islands Quest, Nibelor 5: Cure the Dogs
			else
				npcHandler:say("You don't have enough gold. I need the final 5000 gold coins to finish the medicine.", cid)
			end
			npcHandler.topic[cid] = 0
		end

	elseif msgcontains(msg, "no") then
		if npcHandler.topic[cid] > 0 then
			npcHandler:say("Then come back when you are ready.", cid)
			npcHandler.topic[cid] = 0
		end
	end

	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())