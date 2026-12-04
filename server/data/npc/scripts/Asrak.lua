local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end


-- Adicionando spells com categorias
keywordHandler:addSpellKeyword({'find', 'person'}, {npcHandler = npcHandler, spellName = 'Find Person', price = 80, magicLevel = 0, vocation = {3,4,7,8}})
keywordHandler:addSpellKeyword({'great', 'light'}, {npcHandler = npcHandler, spellName = 'Great Light', price = 500, magicLevel = 3, vocation = {3,4,7,8}})
keywordHandler:addSpellKeyword({'light', 'healing'}, {npcHandler = npcHandler, spellName = 'Light Healing', price = 170, magicLevel = 1, vocation = {3,4,7,8}})
keywordHandler:addSpellKeyword({'antidote'}, {npcHandler = npcHandler, spellName = 'Antidote', price = 150, magicLevel = 0, vocation = {3,4,7,8}})
keywordHandler:addSpellKeyword({'intense', 'healing'}, {npcHandler = npcHandler, spellName = 'Intense Healing', price = 350, magiclevel = 3, vocation = {3,7}})
keywordHandler:addSpellKeyword({'ultimate', 'healing'}, {npcHandler = npcHandler, spellName = 'Ultimate Healing', price = 1000, magiclevel = 8, vocation = {3,7}})
keywordHandler:addSpellKeyword({'food'}, {npcHandler = npcHandler, spellName = 'Food', price = 300, magiclevel = 0, vocation = {3,7}})
keywordHandler:addSpellKeyword({'magic', 'shield'}, {npcHandler = npcHandler, spellName = 'Magic Shield', price = 350, magiclevel = 4, vocation = {3,7}})
keywordHandler:addSpellKeyword({'invisibility'}, {npcHandler = npcHandler, spellName = 'Invisibility', price = 2000, magiclevel = 15, vocation = {3,7}})

--Runes
keywordHandler:addSpellKeyword({'light', 'magic', 'missile'}, {npcHandler = npcHandler, spellName = 'Light Magic Missile', price = 200, magiclevel = 1, vocation = {3,7}})
keywordHandler:addSpellKeyword({'destroy', 'field'}, {npcHandler = npcHandler, spellName = 'Destroy Field', price = 350, magiclevel = 6, vocation = {3,7}})
keywordHandler:addSpellKeyword({'heavy', 'magic', 'missile'}, {npcHandler = npcHandler, spellName = 'Heavy Magic Missile', price = 600, magiclevel = 3, vocation = {3,7}})
keywordHandler:addSpellKeyword({'fireball'}, {npcHandler = npcHandler, spellName = 'Fireball', price = 800, magiclevel = 5, vocation = {3,7}})

--Conjure Arrow
keywordHandler:addSpellKeyword({'explosive'}, {npcHandler = npcHandler, spellName = 'Explosive Arrow', price = 1000, magiclevel = 10, vocation = {3,7}})
keywordHandler:addSpellKeyword({'arrow'}, {npcHandler = npcHandler, spellName = 'Conjure Arrow', price = 450, magiclevel = 2, vocation = {3,7}})
keywordHandler:addSpellKeyword({'poisoned'}, {npcHandler = npcHandler, spellName = 'Poisoned Arrow', price = 700, magiclevel = 5, vocation = {3,7}})
keywordHandler:addSpellKeyword({'light'}, {npcHandler = npcHandler, spellName = 'Light', price = 100, magicLevel = 0, vocation = {3,4,7,8}})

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

npcHandler:setMessage(MESSAGE_GREET, "Greetings, |PLAYERNAME|. What do you want?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Be careful on your journeys.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Be careful on your journeys.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())