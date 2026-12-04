local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

--Spells
keywordHandler:addSpellKeyword({'heal', 'friend'}, {npcHandler = npcHandler, spellName = 'Heal Friend', price = 800, magiclevel = 7, vocation = {2,6}})
keywordHandler:addSpellKeyword({'strong', 'haste'}, {npcHandler = npcHandler, spellName = 'Strong Haste', price = 1300, magiclevel = 8, vocation = {1,2,5,6}})

--Runes
keywordHandler:addSpellKeyword({'animate', 'dead'}, {npcHandler = npcHandler, spellName = 'Animate Dead', price = 1200, magiclevel = 7, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'desintegrate'}, {npcHandler = npcHandler, spellName = 'Desintegrate', price = 900, magiclevel = 8, vocation = {1,2,3,5,6,7}})
keywordHandler:addSpellKeyword({'poison', 'bomb'}, {npcHandler = npcHandler, spellName = 'Poison Bomb', price = 1000, magiclevel = 8, vocation = {1,2,5,6}})
keywordHandler:addSpellKeyword({'envenom'}, {npcHandler = npcHandler, spellName = 'Envenom', price = 1000, magiclevel = 7, vocation = {2,6}})

--Conjure Bolt
keywordHandler:addSpellKeyword({'conjure', 'bolt'}, {npcHandler = npcHandler, spellName = 'Conjure Bolt', price = 750, magiclevel = 6, vocation = {3,7}})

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

npcHandler:setMessage(MESSAGE_GREET, "Welcome, |PLAYERNAME|! How can I help you?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Bye, |PLAYERNAME|.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Bye, |PLAYERNAME|.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
