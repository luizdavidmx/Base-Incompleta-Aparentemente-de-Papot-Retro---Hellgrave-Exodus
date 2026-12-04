local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)		end
function onCreatureSay(cid, type, msg)	npcHandler:onCreatureSay(cid, type, msg)	end
function onThink()						npcHandler:onThink()						end

local BERSERKER_GOLD_COST = 5000

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end

	local player = Player(cid)
	if not player then
		return false
	end

	if msgcontains(msg, "mission") then
		if player:getStorageValue(Storage.TheIceIslands.Questline) == 5 then
			npcHandler:say("I heard you have already helped our cause. Are you interested in another mission, even when it requires you to travel to a distant land?", cid)
			npcHandler.topic[cid] = 1

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 7 then
			npcHandler:say("Well done. The termites caused just the distraction that we needed. Are you ready for the next step of my plan?", cid)
			npcHandler.topic[cid] = 3

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 9 then
			npcHandler:say("You saved the lives of many innocent animals. Thank you very much. If you are looking for another mission, just ask me.", cid)
			player:setStorageValue(Storage.TheIceIslands.Questline, 10)
			npcHandler.topic[cid] = 0

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 10 then
			npcHandler:say("Our warriors need a more potent yet safer berserker elixir to fight our enemies. I can prepare it, but some of the ingredients are rare and must be bought from hunters and traders. I will need 5000 gold coins for the first purchase. Bring me the money and I will continue the preparations.", cid)
			player:setStorageValue(Storage.TheIceIslands.Questline, 11)
			player:setStorageValue(Storage.TheIceIslands.Mission05, 1) -- Questlog The Ice Islands Quest, Nibelor 4: Berserk Brewery
			npcHandler.topic[cid] = 0

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 11 then
			npcHandler:say("Do you have the 5000 gold coins I need to buy the first ingredients for the berserker elixir?", cid)
			npcHandler.topic[cid] = 5

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 12 then
			npcHandler:say("Good. The first ingredients are secured, but the elixir still needs more components. I need another 5000 gold coins to purchase the next part of the mixture.", cid)
			player:setStorageValue(Storage.TheIceIslands.Questline, 13)
			player:setStorageValue(Storage.TheIceIslands.Mission05, 2) -- Questlog The Ice Islands Quest, Nibelor 4: Berserk Brewery
			npcHandler.topic[cid] = 0

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 13 then
			npcHandler:say("Do you have the 5000 gold coins I need for the second purchase of ingredients?", cid)
			npcHandler.topic[cid] = 6

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 14 then
			npcHandler:say("The brewing process is progressing well, but the elixir requires stronger and more dangerous ingredients now. I need another 5000 gold coins to obtain them safely.", cid)
			player:setStorageValue(Storage.TheIceIslands.Questline, 15)
			player:setStorageValue(Storage.TheIceIslands.Mission05, 3) -- Questlog The Ice Islands Quest, Nibelor 4: Berserk Brewery
			npcHandler.topic[cid] = 0

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 15 then
			npcHandler:say("Do you have the 5000 gold coins I need to obtain the stronger ingredients for the berserker elixir?", cid)
			npcHandler.topic[cid] = 7

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 16 then
			npcHandler:say("Only a few steps remain. The next ingredients are delicate and must be bought from experienced gatherers. I need another 5000 gold coins for this part.", cid)
			player:setStorageValue(Storage.TheIceIslands.Questline, 17)
			player:setStorageValue(Storage.TheIceIslands.Mission05, 4) -- Questlog The Ice Islands Quest, Nibelor 4: Berserk Brewery
			npcHandler.topic[cid] = 0

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 17 then
			npcHandler:say("Do you have the 5000 gold coins I need for the fourth purchase of ingredients?", cid)
			npcHandler.topic[cid] = 8

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 18 then
			npcHandler:say("The elixir is almost complete. For the final preparation, I need one last rare component. It will cost 5000 gold coins to acquire it. Bring me the money and the berserker elixir will be ready.", cid)
			player:setStorageValue(Storage.TheIceIslands.Questline, 19)
			player:setStorageValue(Storage.TheIceIslands.Mission05, 5) -- Questlog The Ice Islands Quest, Nibelor 4: Berserk Brewery
			npcHandler.topic[cid] = 0

		elseif player:getStorageValue(Storage.TheIceIslands.Questline) == 19 then
			npcHandler:say("Do you have the final 5000 gold coins I need to finish the berserker elixir?", cid)
			npcHandler.topic[cid] = 9

		else
			npcHandler:say("I have now no mission for you.", cid)
			npcHandler.topic[cid] = 0
		end

	elseif msgcontains(msg, "jug") then
		npcHandler:say("Do you want to buy a jug for 1000 gold?", cid)
		npcHandler.topic[cid] = 2

	elseif msgcontains(msg, "yes") then
		if npcHandler.topic[cid] == 1 then
			npcHandler:say({
				"I am pleased to hear that. On the isle of Tyrsung foreign hunters have set up camp. They are hunting the animals there with no mercy. We will have to find something that distracts them from hunting ...",
				"Take this jug here and travel to the jungle of Tiquanda. There you will find a race of wood eating ants called termites. Use the jug on one of their hills to catch some of them ...",
				"Then find someone in Svargrond that brings you to Tyrsung. There, release the termites on the bottom of a mast in the hull of the hunters' ship. If you are done, report to me about your mission."
			}, cid)

			player:setStorageValue(Storage.TheIceIslands.Questline, 6)
			player:setStorageValue(Storage.TheIceIslands.Mission03, 1) -- Questlog The Ice Islands Quest, Nibelor 2: Ecological Terrorism
			player:addItem(7243, 1)
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 2 then
			if player:getMoney() >= 1000 then
				player:removeTotalMoney(1000)
				npcHandler:say("Here you are.", cid)
				player:addItem(7243, 1)
			else
				npcHandler:say("You don't have enough gold.", cid)
			end
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 3 then
			npcHandler:say("Good! Now listen. To protect the animals there, we have to harm the profit of the hunters. Therefor, I ask you to ruin their best source of earnings. Are you willing to do that?", cid)
			npcHandler.topic[cid] = 4

		elseif npcHandler.topic[cid] == 4 then
			npcHandler:say("So let's proceed. Take this vial of paint. Travel to Tyrsung again and ruin as many pelts of baby seals as possible before the paint runs dry or freezes. Then return here to report about your mission.", cid)
			player:addItem(7253, 1)
			player:setStorageValue(Storage.TheIceIslands.Questline, 8)
			player:setStorageValue(Storage.TheIceIslands.Mission04, 1) -- Questlog The Ice Islands Quest, Nibelor 3: Artful Sabotage
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 5 then -- First payment
			if player:removeTotalMoney(BERSERKER_GOLD_COST) then
				npcHandler:say("Thank you. With this money I can buy the first ingredients needed for the berserker elixir. Ask me for another mission when you are ready to continue.", cid)
				player:setStorageValue(Storage.TheIceIslands.Questline, 12)
			else
				npcHandler:say("You don't have enough gold. I need 5000 gold coins to buy the first ingredients.", cid)
			end
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 6 then -- Second payment
			if player:removeTotalMoney(BERSERKER_GOLD_COST) then
				npcHandler:say("Excellent. This will cover the second group of ingredients. The elixir is becoming stronger, but there is still more to do. Ask me for another mission when you are ready.", cid)
				player:setStorageValue(Storage.TheIceIslands.Questline, 14)
			else
				npcHandler:say("You don't have enough gold. I need 5000 gold coins for the next ingredients.", cid)
			end
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 7 then -- Third payment
			if player:removeTotalMoney(BERSERKER_GOLD_COST) then
				npcHandler:say("Good. These coins will allow me to acquire the stronger ingredients without risking our own people. The berserker elixir is progressing well. Ask me for another mission when you are ready.", cid)
				player:setStorageValue(Storage.TheIceIslands.Questline, 16)
			else
				npcHandler:say("You don't have enough gold. I need 5000 gold coins to obtain these stronger ingredients.", cid)
			end
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 8 then -- Fourth payment
			if player:removeTotalMoney(BERSERKER_GOLD_COST) then
				npcHandler:say("Very good. I will use this money to purchase the delicate ingredients required for the next stage of the brew. We are almost done. Ask me for another mission when you are ready.", cid)
				player:setStorageValue(Storage.TheIceIslands.Questline, 18)
			else
				npcHandler:say("You don't have enough gold. I need 5000 gold coins for this part of the preparation.", cid)
			end
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 9 then -- Final payment
			if player:removeTotalMoney(BERSERKER_GOLD_COST) then
				npcHandler:say("Thank you very much. With this final payment, I can obtain the last rare component and complete the berserker elixir. This will help us to defend Svargrond. But I heard young Nilsor is in dire need of help. Please contact him immediately.", cid)
				player:setStorageValue(Storage.TheIceIslands.Questline, 20)
				player:setStorageValue(Storage.TheIceIslands.Mission05, 6) -- Questlog The Ice Islands Quest, Nibelor 4: Berserk Brewery
			else
				npcHandler:say("You don't have enough gold. I need the final 5000 gold coins to finish the berserker elixir.", cid)
			end
			npcHandler.topic[cid] = 0

		elseif npcHandler.topic[cid] == 13 then
			if player:removeTotalMoney(400) then
				player:addItem(9734, 1)
				npcHandler:say("Here you go.", cid)
			else
				npcHandler:say("You don't have enough gold coins.", cid)
			end
			npcHandler.topic[cid] = 0
		end
	end

	if msgcontains(msg, "buy animal cure") or msgcontains(msg, "animal cure") then -- animal cure for in service of yalahar
		if player:getStorageValue(Storage.InServiceofYalahar.Questline) >= 30 and player:getStorageValue(Storage.InServiceofYalahar.Questline) <= 54 then
			npcHandler:say("You want to buy animal cure for 400 gold coins?", cid)
			npcHandler.topic[cid] = 13
		else
			npcHandler:say("I'm out of stock.", cid)
		end
	end

	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())