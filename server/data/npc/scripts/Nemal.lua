local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, type, msg) npcHandler:onCreatureSay(cid, type, msg) end
function onThink() npcHandler:onThink() end

npcHandler:addModule(FocusModule:new())

---------------------------------------------------------
-- CONFIGURAÇÃO
---------------------------------------------------------
local STORAGE_NEMAL = 9876377

local items = {
    {id = 2690, count = 1}, -- Roll
    {id = 2692, count = 1}, -- Flour
    {id = 2693, count = 1}, -- Lump of Dough
    {id = 2744, count = 1}, -- Red Rose
    {id = 2679, count = 1}  -- Cherry
}

local KEY_ITEM_ID = 2088
local KEY_ACTION_ID = 4037

---------------------------------------------------------
-- CALLBACK
---------------------------------------------------------

function creatureSayCallback(cid, type, msg)
    if not npcHandler:isFocused(cid) then return false end
    local player = Player(cid)
    if not player then return false end

    local m = msg:lower()
    local topic = npcHandler.topic[cid] or 0

    -----------------------------------------------------
    -- PASSO 1 — jogador fala o nome da poção
    -----------------------------------------------------
    if msgcontains(m, "potion of regained vision") then
        npcHandler:say("I heard of a potion of regained vision ... but I can't remember how to make it! Maybe you can help me. Do you know something about it?", cid)
        npcHandler.topic[cid] = 1
        return true
    end

    -----------------------------------------------------
    -- YES 1 (topic 1 → 2)
    -----------------------------------------------------
    if msgcontains(m, "yes") and topic == 1 then
        npcHandler:say("So, did you bring the ingredients with you, stranger?", cid)
        npcHandler.topic[cid] = 2
        return true
    end

    -----------------------------------------------------
    -- YES 2 (topic 2 → checar itens → topic 3)
    -----------------------------------------------------
    if msgcontains(m, "yes") and topic == 2 then

        for _, data in ipairs(items) do
            if player:getItemCount(data.id) < data.count then
                npcHandler:say("You don't have all the items I need.", cid)
                npcHandler.topic[cid] = 0
                return true
            end
        end

        npcHandler:say("You seem to have them with you. Can you tell me, how many minutes I have to cook them?", cid)
        npcHandler.topic[cid] = 3
        return true
    end

    -----------------------------------------------------
    -- 31 (topic 3 → 4)
    -----------------------------------------------------
    if m == "31" and topic == 3 then
        npcHandler:say("Ah. It seems to work. But what are the words I have to speak?", cid)
        npcHandler.topic[cid] = 4
        return true
    end

    -----------------------------------------------------
    -- Nalus Murtu (topic 4)
    -----------------------------------------------------
    if msgcontains(m, "nalus murtu") and topic == 4 then

        if player:getStorageValue(STORAGE_NEMAL) == 1 then
            npcHandler:say("I already gave you the key, remember?", cid)
            npcHandler.topic[cid] = 0
            return true
        end

        -- remover itens
        for _, data in ipairs(items) do
            player:removeItem(data.id, data.count)
        end

        npcHandler:say(
            "Thank you! NALUS MURTUUU! ... I can see again! To show you how grateful I am, I'll give you a key. "
            .. "Be wise when using it. I can't tell you where it matches, but... take good care, it is useless without mental powers!",
            cid
        )

        local key = player:addItem(KEY_ITEM_ID, 1)
        if key then
            key:setActionId(KEY_ACTION_ID)
        end

        player:setStorageValue(STORAGE_NEMAL, 1)
        npcHandler.topic[cid] = 0
        return true
    end

    -----------------------------------------------------
    -- BYE
    -----------------------------------------------------
    if msgcontains(m, "bye") then
        npcHandler:say("Good bye!", cid)
        npcHandler.topic[cid] = 0
        npcHandler:releaseFocus(cid)
        return true
    end

    return false
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

npcHandler:addModule(FocusModule:new())
