local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, msgType, msg) npcHandler:onCreatureSay(cid, msgType, msg) end
function onThink() npcHandler:onThink() end

local voices = {
    { text = 'Great spirit potions as well as health and mana potions in different sizes!' },
    { text = 'If you need alchemical fluids like slime and blood, get them here.' }
}
npcHandler:addModule(VoiceModule:new(voices))

local manaFluidId = 28327
local lifeFluidId = 28328
local backpackId = 1988

local manaFluidCost = 100
local lifeFluidCost = 60
local manaBackpackCost = (manaFluidCost * 20) + 20
local lifeBackpackCost = (lifeFluidCost * 20) + 20

local function creatureSayCallback(cid, msgType, msg)
    if not npcHandler:isFocused(cid) then
        return false
    end

    local player = Player(cid)
    local quantity = tonumber(msg:match("(%d+) ")) or 1

    -- 📌 Tratamento de mensagens de depósito de vials
    if isInArray({"vial", "ticket", "bonus", "deposit"}, msg) then
        local storage = player:getStorageValue(Storage.OutfitQuest.MageSummoner.AddonBelt)
        if storage < 1 then
            npcHandler:say("We have a special offer for depositing vials. Are you interested?", cid)
            npcHandler.topic[cid] = "deposit_offer"
        elseif storage >= 1 then
            npcHandler:say("Would you like to get a lottery ticket instead of the deposit for your vials?", cid)
            npcHandler.topic[cid] = "lottery_offer"
        end
        return true
    end

    if msgcontains(msg, "prize") then
        npcHandler:say("Are you here to claim a prize?", cid)
        npcHandler.topic[cid] = "claim_prize"
        return true
    end

    -- 📌 Tratamento de compras de fluidos e mochilas
    local itemMapping = {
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

    -- 📌 Tratamento de resposta "yes"
    if msgcontains(msg, "yes") then
        local topic = npcHandler.topic[cid]

        if type(topic) == "table" then
            -- ✅ Função para processar a compra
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

                if not player:removeTotalMoney(totalCost) then
                    npcHandler:say("Something went wrong with the payment.", cid)
                    return
                end

                for i = 1, amount do
                    player:addItem(itemId, 1)
                end


                npcHandler:say("Here are your " .. amount .. " " .. topic.itemKey .. "!", cid)
            end

            -- 📌 Compra de fluidos e mochilas
            if topic.itemKey == "mana" then
                processPurchase(manaFluidId, topic.amount, manaFluidCost, 7)

            elseif topic.itemKey == "life" then
                processPurchase(lifeFluidId, topic.amount, lifeFluidCost, 10)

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
            end

            npcHandler.topic[cid] = nil
            return true
        end

        -- 📌 Lógica dos diálogos adicionais (vials e prêmios)
        if topic == "deposit_offer" then
            npcHandler:say("The Edron academy has introduced a bonus system. Would you like to join the bonus system now?", cid)
            npcHandler.topic[cid] = "confirm_bonus"
        elseif topic == "confirm_bonus" then
            npcHandler:say("Great! You are now part of our bonus system!", cid)
            player:setStorageValue(Storage.OutfitQuest.MageSummoner.AddonBelt, 1)
        elseif topic == "lottery_offer" then
            if player:removeItem(7634, 100) or player:removeItem(7635, 100) or player:removeItem(7636, 100) then
                npcHandler:say("Here is your lottery ticket!", cid)
                player:addItem(5957, 1)
            else
                npcHandler:say("You don't have enough empty vials.", cid)
            end
        elseif topic == "claim_prize" then
            if player:getStorageValue(Storage.OutfitQuest.MageSummoner.AddonBelt) == 1 and player:removeItem(5958, 1) then
                npcHandler:say("Congratulations! You can now wear the potion belt accessory!", cid)
                player:setStorageValue(Storage.OutfitQuest.MageSummoner.AddonBelt, 2)
            else
                npcHandler:say("Sorry, you don't have a lottery ticket.", cid)
            end
        end

        npcHandler.topic[cid] = nil
        return true
    end
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
