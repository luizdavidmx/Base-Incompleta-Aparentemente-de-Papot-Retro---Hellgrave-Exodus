local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)            npcHandler:onCreatureAppear(cid)            end
function onCreatureDisappear(cid)         npcHandler:onCreatureDisappear(cid)         end
function onCreatureSay(cid, type, msg)    npcHandler:onCreatureSay(cid, type, msg)    end
function onThink()                        npcHandler:onThink()                        end

keywordHandler:addKeyword({'name'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "I am known as the riddler. That is all you need to know."})
keywordHandler:addKeyword({'job'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "I am the guardian of the paradox tower."})
keywordHandler:addKeyword({'time'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "It is the age of the talon."})
keywordHandler:addKeyword({'tower'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "This tower, of course, silly one. It holds my master's treasure."})
keywordHandler:addKeyword({'paradox'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "This tower, of course, silly one. It holds my master's treasure."})
keywordHandler:addKeyword({'master'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "His name is none of your business."})
keywordHandler:addKeyword({'guard'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "I am guarding the treasures of the tower. Only those who pass the test of the three sigils may pass."})
keywordHandler:addKeyword({'treasure'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "I am guarding the treasures of the tower. Only those who pass the test of the three sigils may pass."})
keywordHandler:addKeyword({'key'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "The key of this tower! You will never find it! A malicious plant spirit is guarding it!"})
keywordHandler:addKeyword({'door'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "The key of this tower! You will never find it! A malicious plant spirit is guarding it!"})

local STORAGE_PARADOX_NUMBER = 6669

local function creatureSayCallback(cid, type, msg)
    local player = Player(cid)
    if not player then
        return false
    end

    if not npcHandler:isFocused(cid) then
        return false
    end

    if not npcHandler.topic[cid] then
        npcHandler.topic[cid] = 0
    end

    local m = msg:lower()
    local talkState = npcHandler.topic[cid]

    local storedNumber = player:getStorageValue(STORAGE_PARADOX_NUMBER)

    local posPass = Position(32478, 31905, 1)
    local posFail = Position(32725, 31589, 12)

    local response01 = "Death awaits those who fail the test of the three seals! Do you really want me to test you?"
    local response02 = "FOOL! Now you're doomed! But well ... So be it! Let's start out with the Seal of Knowledge and the first question: What name did the necromant king choose for himself?"
    local response03 = "HOHO! You have learned your lesson well. Question number two then: Who or what is the feared Hugo?"
    local response04 = "HOHO! Right again. All right. The final question of the first seal: Who was the first warrior to follow the path of the Mooh'Tah?"
    local response05 = "HOHO! Lucky you. You have passed the first seal! So ... would you like to continue with the Seal of the Mind?"
    local response06 = "As you wish, foolish one! Here is my first question: It's lighter then a feather but no living creature can hold it for ten minutes?"
    local response07 = "That was an easy one. Let's try the second: If you name it, you break it."
    local response08 = "Hm. I bet you think you're smart. All right. How about this: What does everybody want to become but nobody to be?"
    local response09 = "ARGH! You did it again! Well all right. Do you wish to break the Seal of Madness?"
    local response10 = "GOOD! So I will get you at last. Answer this: What is your favourite colour?"
    local response11 = "UHM UH OH ... How could you guess that? Are you mad??? All right. Penultimate question: What is the opposite?"
    local response12 = "NO! NO! NO! That can't be true. You're not only mad, you are a complete idiot! Ah well. Here is the last question: What is 1 plus 1?"
    local response13 = "WRONG!"
    local response14 = "RIGHT!"

    local function failTest()
        npcHandler:say(response13, cid)
        player:teleportTo(posFail)
        posFail:sendMagicEffect(CONST_ME_TELEPORT)
        npcHandler.topic[cid] = 0
    end

    local function passTest()
        npcHandler:say(response14, cid)
        player:teleportTo(posPass)
        posPass:sendMagicEffect(CONST_ME_TELEPORT)
        npcHandler.topic[cid] = 0
    end

    -- Começo do teste
    if m == "test" then
        npcHandler:say(response01, cid)
        npcHandler.topic[cid] = 1
        return true
    end

    -- Desistir no começo
    if m == "no" and talkState == 1 then
        npcHandler:say("Better for you...", cid)
        npcHandler.topic[cid] = 0
        return true
    end

    -- Confirmar o teste
    if m == "yes" and talkState == 1 then
        npcHandler:say(response02, cid)
        npcHandler.topic[cid] = 2
        return true
    end

    -- Seal of Knowledge 1
    if talkState == 2 then
        if m == "goshnar" then
            npcHandler:say(response03, cid)
            npcHandler.topic[cid] = 3
        else
            failTest()
        end
        return true
    end

    -- Seal of Knowledge 2
    if talkState == 3 then
        if m == "demonbunny" then
            npcHandler:say(response04, cid)
            npcHandler.topic[cid] = 4
        else
            failTest()
        end
        return true
    end

    -- Seal of Knowledge 3
    if talkState == 4 then
        if m == "tha'kull" then
            npcHandler:say(response05, cid)
            npcHandler.topic[cid] = 5
        else
            failTest()
        end
        return true
    end

    -- Continuar Seal of Mind
    if talkState == 5 then
        if m == "yes" then
            npcHandler:say(response06, cid)
            npcHandler.topic[cid] = 6
        else
            failTest()
        end
        return true
    end

    -- Seal of Mind 1
    if talkState == 6 then
        if m == "breath" then
            npcHandler:say(response07, cid)
            npcHandler.topic[cid] = 7
        else
            failTest()
        end
        return true
    end

    -- Seal of Mind 2
    if talkState == 7 then
        if m == "silence" then
            npcHandler:say(response08, cid)
            npcHandler.topic[cid] = 8
        else
            failTest()
        end
        return true
    end

    -- Seal of Mind 3
    if talkState == 8 then
        if m == "old" then
            npcHandler:say(response09, cid)
            npcHandler.topic[cid] = 9
        else
            failTest()
        end
        return true
    end

    -- Continuar Seal of Madness
    if talkState == 9 then
        if m == "yes" then
            npcHandler:say(response10, cid)
            npcHandler.topic[cid] = 10
        else
            failTest()
        end
        return true
    end

    -- Favourite colour
    if talkState == 10 then
        if m == "green" then
            npcHandler:say(response11, cid)
            npcHandler.topic[cid] = 11
        else
            failTest()
        end
        return true
    end

    -- Opposite
    if talkState == 11 then
        if m == "none" then
            npcHandler:say(response12, cid)
            npcHandler.topic[cid] = 12
        else
            failTest()
        end
        return true
    end

    -- 1 + 1
    if talkState == 12 then
        local answer = tonumber(m)

        if not answer then
            failTest()
            return true
        end

        -- Se ainda não falou com o Prisoner, não tem número salvo.
        -- Então qualquer resposta aqui vai falhar e mandar Hellgate.
        if storedNumber <= 0 then
            failTest()
            return true
        end

        if answer == storedNumber then
            passTest()
        else
            failTest()
        end

        return true
    end

    return false
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())