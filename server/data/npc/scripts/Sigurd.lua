local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)           npcHandler:onCreatureAppear(cid)           end
function onCreatureDisappear(cid)        npcHandler:onCreatureDisappear(cid)        end
function onCreatureSay(cid, type, msg)   npcHandler:onCreatureSay(cid, type, msg)   end
function onThink()                        npcHandler:onThink()                      end

-- LOGICA DAS MF INICIO

local manaFluidId = 28327 -- ID para Mana Fluid (subtipo 7)
local lifeFluidId = 28328 -- ID para Life Fluid (subtipo 10)
local backpackId = 1988 -- ID da Backpack

local manaFluidCost = 100
local lifeFluidCost = 60
local manaBackpackCost = (manaFluidCost * 20) + 20 -- 1120 gold
local lifeBackpackCost = (lifeFluidCost * 20) + 20 -- 1220 gold

local function creatureSayCallback(cid, msgType, msg)
    if not npcHandler:isFocused(cid) then
        return false
    end

    local player = Player(cid)
    local quantity = 1 -- Quantidade padrão

    -- Captura a quantidade mencionada antes do nome do item
    local match = string.match(msg, "(%d+) ")
    if match then
        quantity = tonumber(match)
    end

    -- Definição dos tópicos de compra
    local itemMapping = {
        ["bp mf"] = {text = "backpack(s) with 20 Mana Fluids", itemKey = "bp_mana", cost = manaBackpackCost},
        ["bp mana fluid"] = {text = "backpack(s) with 20 Mana Fluids", itemKey = "bp_mana", cost = manaBackpackCost},
        ["bp lf"] = {text = "backpack(s) with 20 Life Fluids", itemKey = "bp_life", cost = lifeBackpackCost},
        ["bp life fluid"] = {text = "backpack(s) with 20 Life Fluids", itemKey = "bp_life", cost = lifeBackpackCost},
        ["mana fluid"] = {text = "Mana Fluid(s)", itemKey = "mana", cost = manaFluidCost},
        ["mf"] = {text = "Mana Fluid(s)", itemKey = "mana", cost = manaFluidCost},
        ["life fluid"] = {text = "Life Fluid(s)", itemKey = "life", cost = lifeFluidCost},
        ["lf"] = {text = "Life Fluid(s)", itemKey = "life", cost = lifeFluidCost},
    }

    for keyword, data in pairs(itemMapping) do
        if msgcontains(msg, keyword) then
            npcHandler:say("Do you want to buy " .. quantity .. " " .. data.text .. " for " .. (data.cost * quantity) .. " gold?", cid)
            npcHandler.topic[cid] = {itemKey = data.itemKey, amount = quantity}
            return true
        end
    end

    -- Confirmar compra
    if msgcontains(msg, "yes") then
        local topic = npcHandler.topic[cid]

        if type(topic) ~= "table" then
            npcHandler:say("I don't understand what you want to buy.", cid)
            return true
        end

        local function processPurchase(itemId, amount, cost, subtype)
            local totalCost = cost * amount
            local itemWeight = ItemType(itemId):getWeight(amount)

            if player:getTotalMoney() < totalCost then
                npcHandler:say("You don't have enough money.", cid)
                return
            end

            if player:getFreeCapacity() < itemWeight then
                npcHandler:say("You do not have enough capacity.", cid)
                return
            end

            -- Remove o dinheiro antes de adicionar os itens
            if not player:removeTotalMoney(totalCost) then
                npcHandler:say("Something went wrong with the payment.", cid)
                return
            end

            for i = 1, amount do
                player:addItem(itemId, 1)
            end


            npcHandler:say("Here are your " .. amount .. " " .. topic.itemKey .. "!", cid)
        end

        -- Compra de fluids individuais
        if topic.itemKey == "mana" then
            processPurchase(manaFluidId, topic.amount, manaFluidCost, 7)

        elseif topic.itemKey == "life" then
            processPurchase(lifeFluidId, topic.amount, lifeFluidCost, 10)

        -- Compra de mochilas com Mana Fluids
        elseif topic.itemKey == "bp_mana" then
            local totalCost = manaBackpackCost * topic.amount
            local totalWeight = (ItemType(backpackId):getWeight(1) + (ItemType(manaFluidId):getWeight(20))) * topic.amount

            if player:getTotalMoney() < totalCost then
                npcHandler:say("You don't have enough money.", cid)
                return true
            end

            if player:getFreeCapacity() < totalWeight then
                npcHandler:say("You do not have enough capacity.", cid)
                return true
            end

            if not player:removeTotalMoney(totalCost) then
                npcHandler:say("Something went wrong with the payment.", cid)
                return true
            end

            for i = 1, topic.amount do
                local backpack = player:addItem(backpackId, 1)
                if backpack then
                    for j = 1, 20 do
                        backpack:addItem(manaFluidId, 1)
                    end
                end
            end

            npcHandler:say("Here are your " .. topic.amount .. " Backpack(s) of Mana Fluid!", cid)
            return true

        -- Compra de mochilas com Life Fluids
        elseif topic.itemKey == "bp_life" then
            local totalCost = lifeBackpackCost * topic.amount
            local totalWeight = (ItemType(backpackId):getWeight(1) + (ItemType(lifeFluidId):getWeight(20))) * topic.amount

            if player:getTotalMoney() < totalCost then
                npcHandler:say("You don't have enough money.", cid)
                return true
            end

            if player:getFreeCapacity() < totalWeight then
                npcHandler:say("You do not have enough capacity.", cid)
                return true
            end

            if not player:removeTotalMoney(totalCost) then
                npcHandler:say("Something went wrong with the payment.", cid)
                return true
            end

            for i = 1, topic.amount do
                local backpack = player:addItem(backpackId, 1)
                if backpack then
                    for j = 1, 20 do
                        local fluid = backpack:addItem(lifeFluidId, 1)
                        fluid:transform(lifeFluidId, 10)
                    end
                end
            end

            npcHandler:say("Here are your " .. topic.amount .. " Backpack(s) of Life Fluid!", cid)
            return true
        end

        npcHandler.topic[cid] = nil
        return true
    end

    return false
end

----LOGICA DAS MFS FIM

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
