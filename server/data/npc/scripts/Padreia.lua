local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

keywordHandler:addKeyword({'crunors caress'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "Dont't ask. They were only an unimportant footnote of history."})
keywordHandler:addKeyword({'footnote'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "They thought they had to bring crunor to the people, if the peoople had not found crunor on their own. To achieve this, they founded the inn called Crunor's Cottage, south of Mt.Sternum."})

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end

	local player = Player(cid)

	if msgcontains(msg, "cough syrup") then
		npcHandler:say("Do you want to buy a bottle of cough syrup for 50 gold?", cid)
		npcHandler.topic[cid] = 1
	elseif msgcontains(msg, 'mission') then
		if player:getStorageValue(Storage.TibiaTales.TheExterminator) == -1 then
			npcHandler:say({
				'Oh |PLAYERNAME|, thank god you came to me. Last night, I had a vision about an upcoming plague here in Carlin. ...',
				'It will originate from slimes that will swarm out of the sewers and infect every citizen with a deadly disease. Are you willing to help me save Carlin?'
			}, cid)
			npcHandler.topic[cid] = 2
		elseif player:getStorageValue(Storage.TibiaTales.TheExterminator) == 1 then
			npcHandler:say('You MUST find that slime pool immediately or life here in Carlin will not be the same anymore.', cid)
		elseif player:getStorageValue(Storage.TibiaTales.TheExterminator) == 2 then
			local itemId = {2150, 2149, 2147, 2146}
			for i = 1, #itemId do
				player:addItem(itemId[i], 1)
			end
			player:setStorageValue(Storage.TibiaTales.TheExterminator, 3)
			npcHandler:say('You did it! Even if only few of the Carliners will ever know about that, you saved all of their lives. Here, take this as a reward. Farewell!', cid)
		else
			npcHandler:say('Maybe the guards have something to do for you or know someone who could need some help.', cid)
		end
	elseif msgcontains(msg, "yes") then
		if npcHandler.topic[cid] == 1 then
			if not player:removeTotalMoney(50) then
				npcHandler:say("You don't have enough money.", cid)
				return true
			end

			npcHandler:say("Thank you. Here it is.", cid)
			player:addItem(4839, 1)
		elseif npcHandler.topic[cid] == 2 then
			player:addItem(8205, 1)
			player:setStorageValue(Storage.TibiaTales.TheExterminator, 1)
			npcHandler:say({
				'I knew I could count on you. Take this highly intensified vermin poison. In my vision, I saw some kind of \'pool\' where these slimes came from. ...',
				'Pour the poison in the water to stop the demise of Carlin. Tell me about your mission after you fulfilled your task.'
			}, cid)
		end
		npcHandler.topic[cid] = 0
	elseif msgcontains(msg, "no") then
		if npcHandler.topic[cid] == 1 then
			npcHandler:say("Then no.", cid)
			npcHandler.topic[cid] = 0
		elseif npcHandler.topic[cid] == 2 then
			npcHandler:say('Then the downfall of Carlin is inescapable. Please think about it. You know where to find me.', cid)
			npcHandler.topic[cid] = 0
		end
	end
	return true
end

keywordHandler:addKeyword({'job'}, StdModule.say, {npcHandler = npcHandler, text = "I am the grand druid of Carlin. I am responsible for the guild, the fields, and our citizens' health."})
keywordHandler:addKeyword({'spell'}, StdModule.say, {npcHandler = npcHandler, text = "Sorry, I don't teach spells for your vocation."})
keywordHandler:addKeyword({'name'}, StdModule.say, {npcHandler = npcHandler, text = "I am Padreia, grand druid of our fine city."})
keywordHandler:addKeyword({'time'}, StdModule.say, {npcHandler = npcHandler, text = "Time is just a crystal pillar - the centre of creation and life."})
keywordHandler:addKeyword({'druids'}, StdModule.say, {npcHandler = npcHandler, text = "We are druids, preservers of life. Our magic is about defence, healing, and nature."})
keywordHandler:addKeyword({'sorcerers'}, StdModule.say, {npcHandler = npcHandler, text = "Sorcerers are destructive. Their power lies in destruction and pain."})

--Runes
keywordHandler:addSpellKeyword({'light', 'magic', 'missile'}, {npcHandler = npcHandler, spellName = 'Light Magic Missile', price = 200, magiclevel = 1, vocation = {2,6}})
keywordHandler:addSpellKeyword({'heavy', 'magic', 'missile'}, {npcHandler = npcHandler, spellName = 'Heavy Magic Missile', price = 600, magiclevel = 3, vocation = {2,6}})
keywordHandler:addSpellKeyword({'destroy', 'field'}, {npcHandler = npcHandler, spellName = 'Destroy Field', price = 350, magiclevel = 6, vocation = {2,6}})
keywordHandler:addSpellKeyword({'great', 'fireball'}, {npcHandler = npcHandler, spellName = 'Great Fireball', price = 1200, magiclevel = 9, vocation = {2,6}})
keywordHandler:addSpellKeyword({'fireball'}, {npcHandler = npcHandler, spellName = 'Fireball', price = 800, magiclevel = 5, vocation = {2,6}})
keywordHandler:addSpellKeyword({'ultimate', 'healing', 'rune'}, {npcHandler = npcHandler, spellName = 'Ultimate Healing Rune', price = 1500, magiclevel = 8, vocation = {2,6}})
keywordHandler:addSpellKeyword({'intense', 'healing', 'rune'}, {npcHandler = npcHandler, spellName = 'Intense Healing Rune', price = 600, magiclevel = 1, vocation = {2,6}})
keywordHandler:addSpellKeyword({'poison', 'field'}, {npcHandler = npcHandler, spellName = 'Poison Field', price = 300, magiclevel = 2, vocation = {2,6}})
keywordHandler:addSpellKeyword({'fire', 'field'}, {npcHandler = npcHandler, spellName = 'Fire Field', price = 500, magiclevel = 3, vocation = {2,6}})
keywordHandler:addSpellKeyword({'energy', 'field'}, {npcHandler = npcHandler, spellName = 'Energy Field', price = 700, magiclevel = 5, vocation = {2,6}})
keywordHandler:addSpellKeyword({'explosion'}, {npcHandler = npcHandler, spellName = 'Explosion', price = 1800, magiclevel = 12, vocation = {2,6}})
keywordHandler:addSpellKeyword({'chameleon'}, {npcHandler = npcHandler, spellName = 'Chameleon', price = 1300, magiclevel = 4, vocation = {2,6}})
keywordHandler:addSpellKeyword({'fire', 'wall'}, {npcHandler = npcHandler, spellName = 'Fire Wall', price = 2000, magiclevel = 13, vocation = {2,6}})
keywordHandler:addSpellKeyword({'poison', 'wall'}, {npcHandler = npcHandler, spellName = 'Poison Wall', price = 1600, magiclevel = 11, vocation = {2,6}})
keywordHandler:addSpellKeyword({'fire', 'bomb'}, {npcHandler = npcHandler, spellName = 'Fire Bomb', price = 1500, magiclevel = 9, vocation = {2,6}})
keywordHandler:addSpellKeyword({'poison', 'bomb'}, {npcHandler = npcHandler, spellName = 'Poison Bomb', price = 1000, magiclevel = 8, vocation = {2,6}})
keywordHandler:addSpellKeyword({'antidote', 'rune'}, {npcHandler = npcHandler, spellName = 'Antidote Rune', price = 600, magiclevel = 5, vocation = {2,6}})
keywordHandler:addSpellKeyword({'convince', 'creature'}, {npcHandler = npcHandler, spellName = 'Convince Creature', price = 1300, magiclevel = 10, vocation = {2,6}})

--Spells
keywordHandler:addSpellKeyword({'find', 'person'}, {npcHandler = npcHandler, spellName = 'Find Person', price = 80, magiclevel = 0, vocation = {2,6}})
keywordHandler:addSpellKeyword({'light', 'healing'}, {npcHandler = npcHandler, spellName = 'Light Healing', price = 150, magiclevel = 1, vocation = {2,6}})
keywordHandler:addSpellKeyword({'antidote'}, {npcHandler = npcHandler, spellName = 'Antidote', price = 150, magiclevel = 1, vocation = {2,6}})
keywordHandler:addSpellKeyword({'great'}, {npcHandler = npcHandler, spellName = 'Great Light', price = 500, magiclevel = 3, vocation = {2,6}})
keywordHandler:addSpellKeyword({'intense', 'healing'}, {npcHandler = npcHandler, spellName = 'Intense Healing', price = 350, magiclevel = 3, vocation = {2,6}})
keywordHandler:addSpellKeyword({'ultimate', 'healing'}, {npcHandler = npcHandler, spellName = 'Ultimate Healing', price = 1000, magiclevel = 8, vocation = {2,6}})
keywordHandler:addSpellKeyword({'food'}, {npcHandler = npcHandler, spellName = 'Food', price = 300, magiclevel = 0, vocation = {2,6}})
keywordHandler:addSpellKeyword({'magic', 'shield'}, {npcHandler = npcHandler, spellName = 'Magic Shield', price = 350, magiclevel = 4, vocation = {2,6}})
keywordHandler:addSpellKeyword({'invisibility'}, {npcHandler = npcHandler, spellName = 'Invisibility', price = 2000, magiclevel = 15, vocation = {2,6}})
keywordHandler:addSpellKeyword({'creature', 'illusion'}, {npcHandler = npcHandler, spellName = 'Creature Illusion', price = 1000, magiclevel = 12, vocation = {2,6}})
keywordHandler:addSpellKeyword({'summon', 'creature'}, {npcHandler = npcHandler, spellName = 'Summon Creature', price = 2000, magiclevel = 16, vocation = {2,6}})
keywordHandler:addSpellKeyword({'light'}, {npcHandler = npcHandler, spellName = 'Light', price = 100, magiclevel = 0, vocation = {2,6}})

-- Sistema de listagem de spells disponíveis
keywordHandler:addKeyword({"spells"}, function(cid, words, message)
    local player = Player(cid)
    if not player then
        return false
    end
    local playerVocation = player:getVocation():getId()

    if not keywordHandler.spellKeywords or type(keywordHandler.spellKeywords) ~= "table" then
        npcHandler:say("I have no spells to offer at the moment.", cid)
        return true
    end

    local foundSpells = {}
    local spellSet = {}

    for _, spellData in pairs(keywordHandler.spellKeywords) do
        local isVocationMatch = false

        if type(spellData.vocation) == "table" then
            if isInArray(spellData.vocation, playerVocation) then
                isVocationMatch = true
            end
        else
            if spellData.vocation == playerVocation then
                isVocationMatch = true
            end
        end

        if isVocationMatch and not spellSet[spellData.spellName] and not player:hasLearnedSpell(spellData.spellName) then
            table.insert(foundSpells, "{" .. spellData.spellName .. "}")
            spellSet[spellData.spellName] = true
        end
    end

    if #foundSpells == 0 then
        npcHandler:say("You have already learned all the spells I can teach you.", cid)
    else
        local spellList = "Here are the spells available for your vocation: " .. table.concat(foundSpells, ", ")
        npcHandler:say(spellList, cid)
    end

    return true
end)

npcHandler:setMessage(MESSAGE_GREET, "Welcome to the druid' guild, |PLAYERNAME|! How can I help you?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Bye, |PLAYERNAME|.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Bye, |PLAYERNAME|.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
