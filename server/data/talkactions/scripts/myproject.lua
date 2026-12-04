local rewardStorage = 987654

function onSay(player, words, param)
    local accountId = player:getAccountId()
    local playerGuid = player:getGuid()

    if player:getStorageValue(rewardStorage) == 1 then
        player:sendCancelMessage("Esse personagem ja resgatou a recompensa.")
        return false
    end

    local resultId = db.storeQuery("SELECT `id` FROM `players` WHERE `account_id` = " .. accountId .. " AND `id` != " .. playerGuid)
    if resultId then
        repeat
            local otherGuid = result.getNumber(resultId, "id")

            local storageCheck = db.storeQuery("SELECT `value` FROM `player_storage` WHERE `player_id` = " .. otherGuid .. " AND `key` = " .. rewardStorage .. " AND `value` = 1 LIMIT 1")
            if storageCheck then
                result.free(storageCheck)
                result.free(resultId)

                player:sendCancelMessage("Essa conta ja resgatou a recompensa.")
                return false
            end
        until not result.next(resultId)

        result.free(resultId)
    end

    local item = Game.createItem(28325, 1)
    if not item then
        player:sendCancelMessage("Erro ao criar recompensa.")
        return false
    end

    item:setCustomAttribute("daily_owner_guid", playerGuid)
    item:setCustomAttribute("daily_owner_name", player:getName())

    local addResult = player:addItemEx(item, true)
    if addResult ~= RETURNVALUE_NOERROR then
        item:remove()
        player:sendCancelMessage("Voce nao tem espaco para receber a recompensa.")
        return false
    end

    player:setStorageValue(rewardStorage, 1)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Voce recebeu sua recompensa!")

    return false
end