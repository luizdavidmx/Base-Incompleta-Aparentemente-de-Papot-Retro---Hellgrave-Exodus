local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()		npcHandler:onThink()		end

local voices = { {text = 'Utevo vis lux!'} }
npcHandler:addModule(VoiceModule:new(voices))

--Spells
keywordHandler:addSpellKeyword({'Ultimate', 'light'}, {npcHandler = npcHandler, spellName = 'Ultimate Light', price = 1600, magiclevel = 12, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'Great', 'Energy'}, {npcHandler = npcHandler, spellName = 'Great Energy Beam', price = 1800, magiclevel = 14, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'cancel', 'invisibility'}, {npcHandler = npcHandler, spellName = 'Cancel Invisibility', price = 1600, magiclevel = 12, vocation = {1,5}})
keywordHandler:addSpellKeyword({'ultimate', 'healing'}, {npcHandler = npcHandler, spellName = 'Ultimate Healing', price = 1000, magiclevel = 8, vocation = {3,7}})

--Runes
keywordHandler:addSpellKeyword({'soulfire'}, {npcHandler = npcHandler, spellName = 'Soulfire', price = 1800, magiclevel = 13, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'undead', 'legion'}, {npcHandler = npcHandler, spellName = 'Undead Legion', price = 2000, magiclevel = 13, vocation = {2,6}})
keywordHandler:addSpellKeyword({'magic', 'wall'}, {npcHandler = npcHandler, spellName = 'Magic Wall', price = 2100, magiclevel = 14, vocation = {1,5}})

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
