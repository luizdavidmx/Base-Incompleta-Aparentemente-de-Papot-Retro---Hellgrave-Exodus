local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, type, msg) npcHandler:onCreatureSay(cid, type, msg) end
function onThink() npcHandler:onThink() end

local TALKSTATE = {} -- Armazena o estado da conversa por jogador

function creatureSayCallback(cid, type, msg)
    local player = Player(cid)
    if not npcHandler:isFocused(cid) then
        return false
    end

    msg = msg:lower()

    if msgcontains(msg, "morrin") then
        npcHandler:say("Ah, I remember that man. We made a deal, guess about what.", cid)
        TALKSTATE[cid] = 1

    elseif TALKSTATE[cid] == 1 and msgcontains(msg, "key") then
        npcHandler:say("Right! We can make the same deal if you give me a fresh delicious roll. Do you have any?", cid)
        TALKSTATE[cid] = 2

    elseif TALKSTATE[cid] == 2 and msgcontains(msg, "yes") then
        if player:removeItem(2690, 1) then
            npcHandler:say("Oh, fine! Here you are.", cid)
            local key = player:addItem(2088, 1)
            key:setActionId(4022)
            key:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, "(Key: 4022)")
        else
            npcHandler:say("Hey, you do not have one!", cid)
        end
        TALKSTATE[cid] = 0

    elseif TALKSTATE[cid] == 2 and msgcontains(msg, "no") then
        npcHandler:say("Maybe next time.", cid)
        TALKSTATE[cid] = 0
    end
    return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
