local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)            npcHandler:onCreatureAppear(cid)            end
function onCreatureDisappear(cid)        npcHandler:onCreatureDisappear(cid)            end
function onCreatureSay(cid, type, msg)        npcHandler:onCreatureSay(cid, type, msg)        end
function onThink()                npcHandler:onThink()                    end

-- ============================================================
--  CONFIG - ajuste esses valores para o seu servidor
-- ============================================================
local MISSION_COST = 10000 -- custo em gold pra pular direto pra próxima missão

-- Demon Hunter Outfit
local DEMON_HUNTER_OUTFIT = {
	maleLookType = 289,
	femaleLookType = 288
}

local HOLY_WATER_ID = 28952 -- Special Flask
local HOLY_WATER_PRICE = 1000

local BLESSINGS_PRICE = 100000 -- preço fixo: 5 blessings + proteção total (storage 7824521)

-- Storage.TheInquisition.Questline -> etapa paga.
-- offer  = fala mostrada quando o jogador pede "mission" e ainda não pagou
-- text   = fala mostrada depois que ele paga e a missão é concluída/liberada
-- Os valores de "nextQuestline" são exatamente os que inquisitionQuestUngreez.lua
-- e entrance.lua já esperam - não mude sem revisar esses arquivos também.
local payableMissions = {
	[1] = {
		nextQuestline = 2,
		missionStorage = Storage.TheInquisition.Mission01,
		offer = 'The Thaian guards must be tested for heresy, but that is tedious work. Pay me 10000 gold and my men will handle the interrogation for you.',
		text = 'My men have finished questioning the guards. None of them showed any sign of heresy. You are now a Witch Hunter.'
	},
	[2] = {
		nextQuestline = 3,
		missionStorage = Storage.TheInquisition.Mission02,
		offer = 'A coven of witches hides atop the Big Old One, brewing forbidden concoctions. Pay me 10000 gold and my agents will infiltrate their meeting and destroy their brew.',
		text = 'The coven has been dealt with and their grimoire now rests in our archives. You are now a Slayer.'
	},
	[3] = {
		nextQuestline = 9,
		missionStorage = Storage.TheInquisition.Mission03,
		offer = 'A vampire lord lurks beneath the Green Claw Swamp. Pay me 10000 gold and my mercenaries will hunt him down in your name.',
		text = 'The vampire lord is dead by my mercenaries\' hands. You are now an Exorcist.'
	},
	[9] = {
		nextQuestline = 10,
		missionStorage = Storage.TheInquisition.Mission04,
		offer = 'There is a haunted house in Liberty Bay that needs cleansing. Pay me 10000 gold and my agents will drive out the evil spirit for you.',
		text = 'The evil has been exorcised from that house. Ask me for your next mission whenever you are ready.'
	},
	[10] = {
		nextQuestline = 11,
		missionStorage = Storage.TheInquisition.Mission05,
		offer = 'We need proof of your dedication in the form of demonic essences. Pay me 10000 gold and my hunters will gather them in your name.',
		text = 'My hunters have gathered plenty of demonic essences in your name. You may now ask me about your demon hunter outfit.'
	},
	[11] = {
		nextQuestline = 18,
		missionStorage = nil,
		offer = 'The demon Ungreez hides in the depths of Edron. Pay me 10000 gold and I will arrange everything you need for the hunt - but be warned, none of my mercenaries dare face that demon. You will have to kill him yourself.',
		text = 'Everything is arranged. Now go to the depths of Edron and slay the demon Ungreez yourself. My men will not follow you there.'
	},
	[19] = {
		nextQuestline = 20,
		missionStorage = nil,
		offer = 'The Demon Forge awaits beyond the seven thrones. Pay me 10000 gold and I will grant you access - but the thrones themselves only yield to a true inquisitor. You alone must destroy the Shadow Nexus.',
		text = 'The way to the Demon Forge is now open to you. Face the seven thrones and destroy the Shadow Nexus within. Take this vial of holy water, you will need it to purify the Nexus - if you need more, I can sell you one for ' .. HOLY_WATER_PRICE .. ' gold.',
		giveItemId = HOLY_WATER_ID,
		giveItemCount = 1
	}
}

-- Mensagens de status quando o jogador está numa etapa que NÃO pode ser paga
-- (precisa realmente ir lá e fazer)
local inProgressMessages = {
	[18] = 'My mercenaries refused to face Ungreez. The demon awaits you in the depths of Edron - slay him and return.',
	[20] = 'You have gained access to the Demon Forge. Defeat the seven thrones and destroy the Shadow Nexus within. This part cannot be skipped, not even for gold.'
}
-- ============================================================

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end

	local player = Player(cid)
	if not player then
		return false
	end

	local questline = player:getStorageValue(Storage.TheInquisition.Questline)
	if questline < 0 then
		questline = 0
	end

	-- ---------------- BENÇÃOS + SACRED WARD (fundidos num único pacote, preço fixo) ----------------
	if msgcontains(msg, 'blessing') or msgcontains(msg, 'bless') then
		npcHandler:say('Do you want to receive all five blessings and my eternal protection for ' .. BLESSINGS_PRICE .. ' gold?', cid)
		npcHandler.topic[cid] = 1
		return true
	end

	-- ---------------- ENTRAR NA INQUISIÇÃO ----------------
	if msgcontains(msg, 'join') then
		if questline > 0 then
			npcHandler:say('You are already a member of the inquisition.', cid)
		else
			npcHandler:say('Do you want to join the inquisition?', cid)
			npcHandler.topic[cid] = 2
		end
		return true
	end

	-- ---------------- OUTFIT ----------------
	if msgcontains(msg, 'outfit') then
		if questline < 11 then
			npcHandler:say('You have not yet earned the demon hunter outfit.', cid)
			return true
		end

		local lookType = player:getSex() == 1 and DEMON_HUNTER_OUTFIT.maleLookType or DEMON_HUNTER_OUTFIT.femaleLookType

		if questline >= 23 and not player:hasOutfit(lookType, 3) then
			player:addOutfitAddon(lookType, 3)
			npcHandler:say('Here is the final addon for your demon hunter outfit. Congratulations!', cid)
			if questline == 23 then
				player:setStorageValue(Storage.TheInquisition.Questline, 24)
			end
		elseif questline >= 19 and not player:hasOutfit(lookType, 1) then
			player:addOutfitAddon(lookType, 1)
			npcHandler:say('Here is the first addon for your demon hunter outfit. Complete the final mission for the last addon.', cid)
		elseif not player:hasOutfit(lookType, 0) then
			player:addOutfit(lookType, 0)
			npcHandler:say('Here is your demon hunter outfit. You deserve it. Unlock more addons by completing more missions.', cid)
		else
			npcHandler:say('You already have everything I can give you for now. Complete more missions to unlock further addons.', cid)
		end
		return true
	end

	-- ---------------- COMPRAR FRASCO (Special Flask / holy water) ----------------
	if msgcontains(msg, 'flask') or msgcontains(msg, 'holy water') then
		npcHandler:say('Do you want to buy a vial of holy water for ' .. HOLY_WATER_PRICE .. ' gold?', cid)
		npcHandler.topic[cid] = 5
		return true
	end

	-- ---------------- MISSION ----------------
	if msgcontains(msg, 'mission') then
		if questline <= 0 then
			npcHandler:say('You must join the inquisition first. Say \'join\'.', cid)
			return true
		end

		if questline == 22 then
			npcHandler:say('Your current mission is to destroy the Shadow Nexus in the Demon Forge. Are you done with that mission?', cid)
			npcHandler.topic[cid] = 4
			return true
		end

		if questline == 23 then
			npcHandler:say('You still need to talk to me about your outfit. Say \'outfit\'.', cid)
			return true
		end

		if questline >= 24 then
			npcHandler:say('You have already proven yourself as a true High Inquisitor. There are no more missions for you.', cid)
			return true
		end

		if inProgressMessages[questline] then
			npcHandler:say(inProgressMessages[questline], cid)
			return true
		end

		local nextStep = payableMissions[questline]
		if nextStep then
			npcHandler:say(nextStep.offer, cid)
			npcHandler.topic[cid] = 3
			return true
		end

		npcHandler:say('There is nothing for you to do right now. Come back later.', cid)
		return true
	end

	-- ---------------- YES ----------------
	if msgcontains(msg, 'yes') then
		local topic = npcHandler.topic[cid]

		if topic == 1 then
			-- Gate pela storage (não só pelas 5 blessings), pra cobrir o caso de
			-- o player já ter as 5 blessings por outro meio (ex: scroll de bless)
			-- sem nunca ter passado pelo Henricus e sem ter a proteção ainda.
			if player:getStorageValue(7824521) == 1 then
				npcHandler:say('You have already been blessed by all five gods and carry my protection.', cid)
			elseif player:removeTotalMoney(BLESSINGS_PRICE) then
				for b = 1, 5 do
					player:addBlessing(b)
				end
				player:setStorageValue(7824521, 1)
				npcHandler:say('You have been blessed by all five gods, ' .. player:getName() .. '. Death itself will not take what is yours.', cid)
				player:getPosition():sendMagicEffect(CONST_ME_HOLYAREA)
			else
				npcHandler:say('Come back when you have enough money.', cid)
			end
			npcHandler.topic[cid] = 0

		elseif topic == 2 then
			player:setStorageValue(Storage.TheInquisition.Questline, 1)
			npcHandler:say('So be it. Now you are a member of the inquisition. You might ask me for a mission to raise in my esteem.', cid)
			npcHandler.topic[cid] = 0

		elseif topic == 3 then
			local nextStep = payableMissions[questline]
			if not nextStep then
				npcHandler:say('Something went wrong. Try asking me for a mission again.', cid)
			elseif player:removeTotalMoney(MISSION_COST) then
				player:setStorageValue(Storage.TheInquisition.Questline, nextStep.nextQuestline)
				if nextStep.missionStorage then
					player:setStorageValue(nextStep.missionStorage, 2)
				end
				if nextStep.giveItemId then
					player:addItem(nextStep.giveItemId, nextStep.giveItemCount or 1)
				end
				npcHandler:say(nextStep.text, cid)
			else
				npcHandler:say('Come back when you have ' .. MISSION_COST .. ' gold coins.', cid)
			end
			npcHandler.topic[cid] = 0

		elseif topic == 5 then
			if player:removeTotalMoney(HOLY_WATER_PRICE) then
				player:addItem(HOLY_WATER_ID, 1)
				npcHandler:say('Here you go. Use it wisely.', cid)
			else
				npcHandler:say('Come back when you have ' .. HOLY_WATER_PRICE .. ' gold coins.', cid)
			end
			npcHandler.topic[cid] = 0

		elseif topic == 4 then
			player:setStorageValue(Storage.TheInquisition.Questline, 23)
			npcHandler:say('Incredible! You are a true defender of faith! I grant you the title of a High Inquisitor for your noble deeds. From now on you can obtain the blessing of the inquisition. Also, don\'t forget to ask me about your outfit to receive the final addon.', cid)
			npcHandler.topic[cid] = 0
		end

		return true
	end

	-- ---------------- NO ----------------
	if msgcontains(msg, 'no') then
		if npcHandler.topic[cid] and npcHandler.topic[cid] > 0 then
			npcHandler:say('Then no.', cid)
			npcHandler.topic[cid] = 0
		end
		return true
	end

	return true
end

-- ---------------- LORE (igual antes, sem mudanças) ----------------
keywordHandler:addKeyword({'paladin'}, StdModule.say, {npcHandler = npcHandler, text = 'It\'s a shame that only a few paladins still use their abilities to further the cause of the gods of good. Too many paladins have become selfish and greedy.'})
keywordHandler:addKeyword({'knight'}, StdModule.say, {npcHandler = npcHandler, text = 'Nowadays, most knights seem to have forgotten the noble cause to which all knights were bound in the past. Only a few have remained pious, serve the gods and follow their teachings.'})
keywordHandler:addKeyword({'sorcerer'}, StdModule.say, {npcHandler = npcHandler, text = 'Those who wield great power have to resist great temptations. We have the burden to eliminate all those who give in to the temptations.'})
keywordHandler:addKeyword({'druid'}, StdModule.say, {npcHandler = npcHandler, text = 'The druids here still follow the old rules. Sadly, the druids of Carlin have left the right path in the last years.'})
keywordHandler:addKeyword({'dwarf'}, StdModule.say, {npcHandler = npcHandler, text = 'The dwarfs are allied with Thais but follow their own obscure religion. Although dwarfs keep mostly to themselves, we have to observe this alliance closely.'})
keywordHandler:addKeyword({'kazordoon'}, StdModule.say, {npcHandler = npcHandler, text = 'The dwarfs are allied with Thais but follow their own obscure religion. Although dwarfs keep mostly to themselves, we have to observe this alliance closely.'})
keywordHandler:addKeyword({'elves'}, StdModule.say, {npcHandler = npcHandler, text = 'Those elves are hardly any more civilised than orcs. They can become a threat to mankind at any time.'})
keywordHandler:addKeyword({'ab\'dendriel'}, StdModule.say, {npcHandler = npcHandler, text = 'Those elves are hardly any more civilised than orcs. They can become a threat to mankind at any time.'})
keywordHandler:addKeyword({'venore'}, StdModule.say, {npcHandler = npcHandler, text = 'Venore is somewhat difficult to handle. The merchants have a close eye on our activities in their city and our authority is limited there. However, we will use all of our influence to prevent a second Carlin.'})
keywordHandler:addKeyword({'drefia'}, StdModule.say, {npcHandler = npcHandler, text = 'Drefia used to be a city of sin and heresy, just like Carlin nowadays. One day, the gods decided to destroy this town and to erase all evil there.'})
keywordHandler:addKeyword({'darashia'}, StdModule.say, {npcHandler = npcHandler, text = 'Darashia is a godless town full of mislead fools. One day, it will surely share the fate of its sister town Drefia.'})
keywordHandler:addKeyword({'demon'}, StdModule.say, {npcHandler = npcHandler, text = 'Demons exist in many different shapes and levels of power. In general, they are servants of the dark gods and command great powers of destruction.'})
keywordHandler:addKeyword({'carlin'}, StdModule.say, {npcHandler = npcHandler, text = 'Carlin is a city of sin and heresy. After the reunion of Carlin with the kingdom, the inquisition will have much work to purify the city and its inhabitants.'})
keywordHandler:addKeyword({'zathroth'}, StdModule.say, {npcHandler = npcHandler, text = 'We can see his evil influence almost everywhere. Keep your eyes open or the dark one will lead you on the wrong way and destroy you.'})
keywordHandler:addKeyword({'crunor'}, StdModule.say, {npcHandler = npcHandler, text = 'The church of Crunor works closely together with the druid guild. This makes a cooperation sometimes difficult.'})
keywordHandler:addKeyword({'gods'}, StdModule.say, {npcHandler = npcHandler, text = 'We owe to the gods of good our creation and continuing existence. If it weren\'t for them, we would surely fall prey to the minions of the vile and dark gods.'})
keywordHandler:addKeyword({'church'}, StdModule.say, {npcHandler = npcHandler, text = 'The churches of the gods united to fight heresy and dark magic. They are the shield of the true believers, while the inquisition is the sword that fights all enemies of virtuousness.'})

npcHandler:setMessage(MESSAGE_GREET, "Greetings, fellow {believer} |PLAYERNAME|!")
npcHandler:setMessage(MESSAGE_FAREWELL, "Always be on guard, |PLAYERNAME|!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "This ungraceful haste is most suspicious!")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())