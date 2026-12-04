local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

-- Adicionando spells com categorias
keywordHandler:addSpellKeyword({'find', 'person'}, {npcHandler = npcHandler, spellName = 'Find Person', price = 80, magicLevel = 0, vocation = {4,8}})
keywordHandler:addSpellKeyword({'great', 'light'}, {npcHandler = npcHandler, spellName = 'Great Light', price = 500, magicLevel = 3, vocation = {4,8}})
keywordHandler:addSpellKeyword({'light', 'healing'}, {npcHandler = npcHandler, spellName = 'Light Healing', price = 170, magicLevel = 1, vocation = {4,8}})
keywordHandler:addSpellKeyword({'antidote'}, {npcHandler = npcHandler, spellName = 'Antidote', price = 150, magicLevel = 0, vocation = {4,8}})

-- Categorias de spells
keywordHandler:addKeyword({'healing', 'spells'}, StdModule.say, {npcHandler = npcHandler, text = "In this category I have '{Antidote}' and '{Light Healing}'."})
keywordHandler:addKeyword({'support', 'spells'}, StdModule.say, {npcHandler = npcHandler, text = "In this category I have '{Light}', '{Find Person}' and '{Great Light}'."})
keywordHandler:addKeyword({'spells'}, StdModule.say, {npcHandler = npcHandler, text = "I can teach you {healing spells} and {support spells}. What kind of spell do you wish to learn?"})
keywordHandler:addSpellKeyword({'light'}, {npcHandler = npcHandler, spellName = 'Light', price = 100, magicLevel = 0, vocation = {4,8}})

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

npcHandler:setMessage(MESSAGE_GREET, 'Yeah, another fool {disturbing} me, what a joy.')
npcHandler:setMessage(MESSAGE_FAREWELL, 'Whatever.')
npcHandler:setMessage(MESSAGE_WALKAWAY, 'Whatever.')

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
