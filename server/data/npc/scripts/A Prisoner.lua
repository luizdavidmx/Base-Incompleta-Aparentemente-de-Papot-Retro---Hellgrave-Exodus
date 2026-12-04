local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)
    npcHandler:onCreatureAppear(cid)
end

function onCreatureDisappear(cid)
    npcHandler:onCreatureDisappear(cid)
    hasPaid[cid] = nil
end

function onCreatureSay(cid, type, msg)
    npcHandler:onCreatureSay(cid, type, msg)
end

function onThink()
    npcHandler:onThink()
end

-- Conversa básica antiga
keywordHandler:addKeyword({'job'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "Job? JOB? Hey man - I am in prison! But you know - once upon a time - I was a powerful mage! A mage ... come to think of it .., what is that - a mage?"})
keywordHandler:addKeyword({'name'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "My name is - uhm - hang on? I knew it yesterday, didn't I? Doesn't matter!"})
keywordHandler:addKeyword({'time'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "Better save time than comitting a crime. I am a poet and I know it!"})
keywordHandler:addKeyword({'sorcerer'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "I am the mightiest sorcerer from here to there! Yeah!"})
keywordHandler:addKeyword({'power'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "Power. Hmmm. Once while we were crossing the mountains together a man named Aureus said to me that parcels are equal to power. Any idea what that meant?"})
keywordHandler:addKeyword({'books'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "I have many books in my home. But only powerful people can read them. I bet you will only see three dots after the headline! Hehehe! Hahaha! Excellent!"})
keywordHandler:addKeyword({'mad mage'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "Hey! That's me! You got it! Thanks mate - now I remember my name!"})
keywordHandler:addKeyword({'something'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "No! I wont tell you. Shame coz it would be useful for you - hehehe."})
keywordHandler:addKeyword({'escape'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "How could I escape? They only give me rotten food here. I cant regain my powers because I have no mana!"})
keywordHandler:addKeyword({'key'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "Sure I have the key! Hehehe! Perhaps I will give it to you. IF you can solve my riddle."})
keywordHandler:addKeyword({'mino'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "They are trying to capture me! Or hang on! Haven't they already captured me? Hmmm - I will have to think about this."})
keywordHandler:addKeyword({'markwin'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "He is the worst of them all! He is the king of the minos! May he burn in hell!"})
keywordHandler:addKeyword({'labyrinth'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "It is easy to find your way through it! Just follow the pools of mud. Hehe - useful hint, isnt it?"})
keywordHandler:addKeyword({'way'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "It is easy to find your way through it! Just follow the pools of mud. Hehe - useful hint, isnt it?"})
keywordHandler:addKeyword({'palkar'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "He is the leader of the outcasts. I hope he will never conquer the city of Mintwallin. That would be the end of me!"})
keywordHandler:addKeyword({'karl'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "Tataah!"})
keywordHandler:addKeyword({'demon'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "The only monster I cannot conjure. But soon I will be powerful enough!"})
keywordHandler:addKeyword({'monster'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "Yeah! There are many monsters guarding my home. Only the bravest hero will be able to slay them!"})
keywordHandler:addKeyword({'conjure'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "Yeah! There are many monsters guarding my home. Only the bravest hero will be able to slay them!"})
keywordHandler:addKeyword({'home'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = "Yeah! There are many monsters guarding my home. Only the bravest hero will be able to slay them!"})

-- Configurações da chave antiga
local STORAGE_PRISONER_KEY = 100050
local APPLE_ID = 2674
local APPLE_COUNT = 7
local KEY_ITEM_ID = 2088
local KEY_ACTION_ID = 3666

-- Configurações Paradox Tower / Mathemagics
local STORAGE_PARADOX_NUMBER = 6669
local STORAGE_PARADOX_DONE = 6670

-- Flag pra saber se o jogador já pagou as maçãs
hasPaid = {}

function creatureSayCallback(cid, type, msg)
    if not npcHandler:isFocused(cid) then
        return false
    end

    local player = Player(cid)
    if not player then
        return false
    end

    local topic = npcHandler.topic[cid] or 0
    local m = msg:lower()

    -- PARADOX TOWER / MATHEMAGICS
    if msgcontains(m, "math") or msgcontains(m, "mathemagics") then
        if player:getStorageValue(STORAGE_PARADOX_DONE) == 1 then
            local number = player:getStorageValue(STORAGE_PARADOX_NUMBER)
            if number > 0 then
                npcHandler:say("Do not forget: 1 + 1 = " .. number .. "!", cid)
            else
                npcHandler:say("My surreal numbers are based on astonishing facts. Are you interested in learning the secret of mathemagics?", cid)
                npcHandler.topic[cid] = 10
            end
            return true
        end

        npcHandler:say("My surreal numbers are based on astonishing facts. Are you interested in learning the secret of mathemagics?", cid)
        npcHandler.topic[cid] = 10
        return true
    end

    if msgcontains(m, "yes") and topic == 10 then
        npcHandler:say("But first tell me your favourite colour please!", cid)
        npcHandler.topic[cid] = 11
        return true
    end

    if topic == 11 then
        if msgcontains(m, "green") then
            npcHandler:say("Very interesting. So are you ready to proceed in you lesson in mathemagics?", cid)
            npcHandler.topic[cid] = 12
        else
            npcHandler:say("No, no, no. That is not the colour I wanted to hear.", cid)
            npcHandler.topic[cid] = 0
        end
        return true
    end

    if msgcontains(m, "yes") and topic == 12 then
        local number = player:getStorageValue(STORAGE_PARADOX_NUMBER)

        if number <= 0 then
            number = math.random(10, 99)
            player:setStorageValue(STORAGE_PARADOX_NUMBER, number)
        end

        npcHandler:say("So know that everything is based on the simple fact that 1 + 1 = " .. number .. "!", cid)

        if player:getStorageValue(STORAGE_PARADOX_DONE) ~= 1 then
            player:setStorageValue(STORAGE_PARADOX_DONE, 1)

            if player.addAchievement then
                player:addAchievement("Mathemagician")
            end
        end

        npcHandler.topic[cid] = 0
        return true
    end

    -- início do enigma antigo da chave
    if msgcontains(m, "riddle") then
        if player:getStorageValue(STORAGE_PRISONER_KEY) == 1 then
            npcHandler:say("I already gave you my key, remember?", cid)
            npcHandler.topic[cid] = 0
            hasPaid[cid] = nil
            return true
        end

        npcHandler:say("Great riddle, isnt it? If you can tell me the correct answer, I will give you something. Hehehe!", cid)
        npcHandler.topic[cid] = 1
        hasPaid[cid] = nil
        return true
    end

    -- resposta certa do enigma antigo
    if msgcontains(m, "pd-d-ks-p-pd") and topic == 1 then
        npcHandler:say("Hurray! For that I will give you my key for - hmm - lets say ... some apples. Interested?", cid)
        npcHandler.topic[cid] = 2
        return true
    end

    -- primeiro yes: checa e remove maçãs
    if msgcontains(m, "yes") and topic == 2 then
        local apples = player:getItemCount(APPLE_ID)
        if apples < APPLE_COUNT then
            npcHandler:say("You do not have the 7 apples.", cid)
            npcHandler.topic[cid] = 0
            hasPaid[cid] = nil
            return true
        end

        player:removeItem(APPLE_ID, APPLE_COUNT)
        hasPaid[cid] = true
        npcHandler:say("Mnjam - excellent apples. Now - about that key. You are sure want it?", cid)
        npcHandler.topic[cid] = 3
        return true
    end

    -- confirmações da chave
    if msgcontains(m, "yes") and topic == 3 then
        npcHandler:say("Really, really?", cid)
        npcHandler.topic[cid] = 4
        return true
    end

    if msgcontains(m, "yes") and topic == 4 then
        npcHandler:say("Really, really, really, really?", cid)
        npcHandler.topic[cid] = 5
        return true
    end

    -- último yes: entrega da chave
    if msgcontains(m, "yes") and topic == 5 then
        if player:getStorageValue(STORAGE_PRISONER_KEY) == 1 then
            npcHandler:say("I already gave you my key, remember?", cid)
            npcHandler.topic[cid] = 0
            hasPaid[cid] = nil
            return true
        end

        if not hasPaid[cid] then
            npcHandler:say("Wait... you didn’t give me the apples yet!", cid)
            npcHandler.topic[cid] = 0
            return true
        end

        npcHandler:say("Then take it and get happy - or die, hehe.", cid)

        local key = player:addItem(KEY_ITEM_ID, 1)
        if key then
            key:setActionId(KEY_ACTION_ID)
        end

        player:setStorageValue(STORAGE_PRISONER_KEY, 1)

        hasPaid[cid] = nil
        npcHandler.topic[cid] = 0
        return true
    end

    -- sair
    if msgcontains(m, "bye") then
        npcHandler:say("Good bye! Don't forget about the secrets of mathemagics.", cid)
        npcHandler.topic[cid] = 0
        hasPaid[cid] = nil
        npcHandler:releaseFocus(cid)
        return true
    end

    return false
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())