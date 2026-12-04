local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

local function releasePlayer(cid)
	if not Player(cid) then
		return
	end

	npcHandler:releaseFocus(cid)
	npcHandler:resetNpc(cid)
end

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end

	local player = Player(cid)

	if msgcontains(msg, 'mission') then
		if player:getLevel() < 35 then
			npcHandler:say('Indeed there is something to be done, but I need someone more experienced. Come back later if you want to.', cid)
			addEvent(releasePlayer, 1000, cid)
			return true
		end

		if player:getStorageValue(Storage.TibiaTales.IntoTheBonePit) == -1 then
			npcHandler:say({
				'Indeed, there is something you can do for me. You must know I am researching for a new spell against the undead. ...',
				'To achieve that I need a desecrated bone. There is a cursed bone pit somewhere in the dungeons north of Thais where the dead never rest. ...',
				'Find that pit, dig for a well-preserved human skeleton and conserve a sample in a special container which you receive from me. Are you going to help me?'
			}, cid)
			npcHandler.topic[cid] = 1
		elseif player:getStorageValue(Storage.TibiaTales.IntoTheBonePit) == 1 then
			npcHandler:say({
				'The rotworms dug deep into the soil north of Thais. Rumours say that you can access a place of endless moaning from there. ...',
				'No one knows how old that common grave is but the people who died there are cursed and never come to rest. A bone from that pit would be perfect for my studies.'
			}, cid)
			addEvent(releasePlayer, 1000, cid)
		elseif player:getStorageValue(Storage.TibiaTales.IntoTheBonePit) == 2 then
			player:setStorageValue(Storage.TibiaTales.IntoTheBonePit, 3)
			if player:removeItem(4864, 1) then
				player:addItem(6300, 1)
				npcHandler:say('Excellent! Now I can try to put my theoretical thoughts into practice and find a cure for the symptoms of undead. Here, take this for your efforts.', cid)
			else
				npcHandler:say({
					'I am so glad you are still alive. Benjamin found the container with the bone sample inside. Fortunately, I inscribe everything with my name, so he knew it was mine. ...',
					'I thought you have been haunted and killed by the undead. I\'m glad that this is not the case. Thank you for your help.'
				}, cid)
			end
			addEvent(releasePlayer, 1000, cid)
		else
			npcHandler:say('I am very glad you helped me, but I am very busy at the moment.', cid)
			addEvent(releasePlayer, 1000, cid)
		end
	elseif msgcontains(msg, 'yes') then
		if npcHandler.topic[cid] == 1 then
			player:addItem(4863, 1)
			player:setStorageValue(Storage.TibiaTales.IntoTheBonePit, 1)
			npcHandler:say({
				'Great! Here is the container for the bone. Once, I used it to collect ectoplasma of ghosts, but it will work here as well. ...',
				'If you lose it, you can buy a new one from the explorer\'s society in North Port or Port Hope. Ask me about the mission when you come back.'
			}, cid)
			addEvent(releasePlayer, 1000, cid)
		end
	elseif msgcontains(msg, 'no') then
		if npcHandler.topic[cid] == 1 then
			npcHandler:say('Ohh, then I need to find another adventurer who wants to earn a great reward. Bye!', cid)
			addEvent(releasePlayer, 1000, cid)
		end
	end
	return true
end

--Spells
keywordHandler:addSpellKeyword({'find', 'person'}, {npcHandler = npcHandler, spellName = 'Find Person', price = 80, magiclevel = 0, vocation = {1,5}})
keywordHandler:addSpellKeyword({'light', 'healing'}, {npcHandler = npcHandler, spellName = 'Light Healing', price = 150, magiclevel = 1, vocation = {1,5}})
keywordHandler:addSpellKeyword({'antidote'}, {npcHandler = npcHandler, spellName = 'Antidote', price = 150, magiclevel = 1, vocation = {1,5}})
keywordHandler:addSpellKeyword({'great', 'light'}, {npcHandler = npcHandler, spellName = 'Great Light', price = 500, magiclevel = 3, vocation = {1,5}})
keywordHandler:addSpellKeyword({'intense', 'healing'}, {npcHandler = npcHandler, spellName = 'Intense Healing', price = 350, magiclevel = 3, vocation = {1,5}})
keywordHandler:addSpellKeyword({'ultimate', 'healing'}, {npcHandler = npcHandler, spellName = 'Ultimate Healing', price = 1000, magiclevel = 8, vocation = {1,5}})
keywordHandler:addSpellKeyword({'magic', 'shield'}, {npcHandler = npcHandler, spellName = 'Magic Shield', price = 350, magiclevel = 4, vocation = {1,5}})
keywordHandler:addSpellKeyword({'invisibility'}, {npcHandler = npcHandler, spellName = 'Invisibility', price = 2000, magiclevel = 15, vocation = {1,5}})
keywordHandler:addSpellKeyword({'creature', 'illusion'}, {npcHandler = npcHandler, spellName = 'Creature Illusion', price = 1000, magiclevel = 12, vocation = {1,5}})
keywordHandler:addSpellKeyword({'summon', 'creature'}, {npcHandler = npcHandler, spellName = 'Summon Creature', price = 2000, magiclevel = 16, vocation = {1,5}})
keywordHandler:addSpellKeyword({'great', 'energy', 'beam'}, {npcHandler = npcHandler, spellName = 'Great Energy Beam', price = 1800, magiclevel = 14, vocation = {1,5}})
keywordHandler:addSpellKeyword({'energy', 'wave'}, {npcHandler = npcHandler, spellName = 'Energy Wave', price = 2500, magiclevel = 20, vocation = {1,5}})
keywordHandler:addSpellKeyword({'energy', 'beam'}, {npcHandler = npcHandler, spellName = 'Energy Beam', price = 1000, magiclevel = 6, vocation = {1,5}})
keywordHandler:addSpellKeyword({'fire', 'wave'}, {npcHandler = npcHandler, spellName = 'Fire Wave', price = 850, magiclevel = 7, vocation = {1,5}})

--Runes
keywordHandler:addSpellKeyword({'sudden', 'death'}, {npcHandler = npcHandler, spellName = 'Sudden Death', price = 3000, magiclevel = 25, vocation = {1,5}})
keywordHandler:addSpellKeyword({'light', 'magic', 'missile'}, {npcHandler = npcHandler, spellName = 'Light Magic Missile', price = 200, magiclevel = 1, vocation = {1,5}})
keywordHandler:addSpellKeyword({'heavy', 'magic', 'missile'}, {npcHandler = npcHandler, spellName = 'Heavy Magic Missile', price = 600, magiclevel = 3, vocation = {1,5}})
keywordHandler:addSpellKeyword({'destroy', 'field'}, {npcHandler = npcHandler, spellName = 'Destroy Field', price = 350, magiclevel = 6, vocation = {1,5}})
keywordHandler:addSpellKeyword({'great', 'fireball'}, {npcHandler = npcHandler, spellName = 'Great Fireball', price = 1200, magiclevel = 9, vocation = {1,5}})
keywordHandler:addSpellKeyword({'fireball'}, {npcHandler = npcHandler, spellName = 'Fireball', price = 900, magiclevel = 5, vocation = {1,5}})
keywordHandler:addSpellKeyword({'poison', 'field'}, {npcHandler = npcHandler, spellName = 'Poison Field', price = 300, magiclevel = 2, vocation = {1,5}})
keywordHandler:addSpellKeyword({'fire', 'field'}, {npcHandler = npcHandler, spellName = 'Fire Field', price = 500, magiclevel = 3, vocation = {1,5}})
keywordHandler:addSpellKeyword({'energy', 'field'}, {npcHandler = npcHandler, spellName = 'Energy Field', price = 700, magiclevel = 5, vocation = {1,5}})
keywordHandler:addSpellKeyword({'explosion'}, {npcHandler = npcHandler, spellName = 'Explosion', price = 1800, magiclevel = 12, vocation = {1,5}})
keywordHandler:addSpellKeyword({'fire', 'wall'}, {npcHandler = npcHandler, spellName = 'Fire Wall', price = 2000, magiclevel = 33, vocation = {1,5}})
keywordHandler:addSpellKeyword({'energy', 'wall'}, {npcHandler = npcHandler, spellName = 'Energy Wall', price = 2500, magiclevel = 18, vocation = {1,5}})
keywordHandler:addSpellKeyword({'poison', 'wall'}, {npcHandler = npcHandler, spellName = 'Poison Wall', price = 1600, magiclevel = 11, vocation = {1,5}})
keywordHandler:addSpellKeyword({'fire', 'bomb'}, {npcHandler = npcHandler, spellName = 'Fire Bomb', price = 1500, magiclevel = 6, vocation = {1,5}})
keywordHandler:addSpellKeyword({'light'}, {npcHandler = npcHandler, spellName = 'Light', price = 100, magiclevel = 0, vocation = {1,5}})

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

npcHandler:setMessage(MESSAGE_GREET, "Welcome to the sorcerer' guild, |PLAYERNAME|! How can I help you?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Bye, |PLAYERNAME|.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Bye, |PLAYERNAME|.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())

