local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

--Runes
keywordHandler:addSpellKeyword({'sudden', 'death'}, {npcHandler = npcHandler, spellName = 'Sudden Death', price = 3000, magiclevel = 25, vocation = {1,5}})
keywordHandler:addSpellKeyword({'light', 'magic', 'missile'}, {npcHandler = npcHandler, spellName = 'Light Magic Missile', price = 200, magiclevel = 1, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'heavy', 'magic', 'missile'}, {npcHandler = npcHandler, spellName = 'Heavy Magic Missile', price = 600, magiclevel = 3, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'destroy', 'field'}, {npcHandler = npcHandler, spellName = 'Destroy Field', price = 350, magiclevel = 6, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'great', 'fireball'}, {npcHandler = npcHandler, spellName = 'Great Fireball', price = 1200, magiclevel = 9, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'fireball'}, {npcHandler = npcHandler, spellName = 'Fireball', price = 800, magiclevel = 5, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'ultimate', 'healing', 'rune'}, {npcHandler = npcHandler, spellName = 'Ultimate Healing Rune', price = 1500, magiclevel = 8, vocation = {2,6}})
keywordHandler:addSpellKeyword({'intense', 'healing', 'rune'}, {npcHandler = npcHandler, spellName = 'Intense Healing Rune', price = 600, magiclevel = 1, vocation = {2,6}})
keywordHandler:addSpellKeyword({'poison', 'field'}, {npcHandler = npcHandler, spellName = 'Poison Field', price = 300, magiclevel = 2, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'fire', 'field'}, {npcHandler = npcHandler, spellName = 'Fire Field', price = 500, magiclevel = 3, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'energy', 'field'}, {npcHandler = npcHandler, spellName = 'Energy Field', price = 700, magiclevel = 5, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'explosion'}, {npcHandler = npcHandler, spellName = 'Explosion', price = 1800, magiclevel = 12, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'chameleon'}, {npcHandler = npcHandler, spellName = 'Chameleon', price = 1300, magiclevel = 4, vocation = {2,6}})
keywordHandler:addSpellKeyword({'fire', 'wall'}, {npcHandler = npcHandler, spellName = 'Fire Wall', price = 2000, magiclevel = 13, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'poison', 'wall'}, {npcHandler = npcHandler, spellName = 'Poison Wall', price = 1600, magiclevel = 11, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'fire', 'bomb'}, {npcHandler = npcHandler, spellName = 'Fire Bomb', price = 1500, magiclevel = 9, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'poison', 'bomb'}, {npcHandler = npcHandler, spellName = 'Poison Bomb', price = 1000, magiclevel = 8, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'antidote', 'rune'}, {npcHandler = npcHandler, spellName = 'Antidote Rune', price = 600, magiclevel = 5, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'convince', 'creature'}, {npcHandler = npcHandler, spellName = 'Convince Creature', price = 1300, magiclevel = 10, vocation = {2,6}})

--Spells
keywordHandler:addSpellKeyword({'find', 'person'}, {npcHandler = npcHandler, spellName = 'Find Person', price = 80, magiclevel = 0, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'light', 'healing'}, {npcHandler = npcHandler, spellName = 'Light Healing', price = 150, magiclevel = 1, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'antidote'}, {npcHandler = npcHandler, spellName = 'Antidote', price = 150, magiclevel = 1, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'great'}, {npcHandler = npcHandler, spellName = 'Great Light', price = 500, magiclevel = 3, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'intense', 'healing'}, {npcHandler = npcHandler, spellName = 'Intense Healing', price = 350, magiclevel = 3, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'ultimate', 'healing'}, {npcHandler = npcHandler, spellName = 'Ultimate Healing', price = 1000, magiclevel = 8, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'food'}, {npcHandler = npcHandler, spellName = 'Food', price = 300, magiclevel = 0, vocation = {2,6}})
keywordHandler:addSpellKeyword({'magic', 'shield'}, {npcHandler = npcHandler, spellName = 'Magic Shield', price = 350, magiclevel = 4, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'invisibility'}, {npcHandler = npcHandler, spellName = 'Invisibility', price = 2000, magiclevel = 15, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'creature', 'illusion'}, {npcHandler = npcHandler, spellName = 'Creature Illusion', price = 1000, magiclevel = 12, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'summon', 'creature'}, {npcHandler = npcHandler, spellName = 'Summon Creature', price = 2000, magiclevel = 16, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'energy', 'wave'}, {npcHandler = npcHandler, spellName = 'Energy Wave', price = 2500, magiclevel = 20, vocation = {1,5}})
keywordHandler:addSpellKeyword({'energy', 'beam'}, {npcHandler = npcHandler, spellName = 'Energy Beam', price = 1000, magiclevel = 6, vocation = {1,5}})
keywordHandler:addSpellKeyword({'great', 'energy', 'beam'}, {npcHandler = npcHandler, spellName = 'Great Energy Beam', price = 1800, magiclevel = 14, vocation = {1,5}})
keywordHandler:addSpellKeyword({'fire', 'wave'}, {npcHandler = npcHandler, spellName = 'Fire Wave', price = 850, magiclevel = 7, vocation = {1,5}})
keywordHandler:addSpellKeyword({'light'}, {npcHandler = npcHandler, spellName = 'Light', price = 100, magiclevel = 0, vocation = {1,2,5,6}})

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
