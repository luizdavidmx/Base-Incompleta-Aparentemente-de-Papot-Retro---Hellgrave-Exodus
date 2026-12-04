local rarityNames = {
    [0] = "None",
    [1] = "Common",
    [2] = "Rare",
    [3] = "Epic",
    [4] = "Legendary"
}

function onSay(player, words, param)
    if not player:getGroup():getAccess() then
        return true
    end

    local rarityId = tonumber(param)
    if not rarityId then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Use: /setrarity <rarityId>")
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Exemplo: /setrarity 4")
        return false
    end

    local position = player:getPosition()
    position:getNextPosition(player:getDirection())

    local tile = Tile(position)
    if not tile then
        player:sendCancelMessage("Nao existe tile na sua frente.")
        return false
    end

    local item = tile:getTopDownItem()
    if not item then
        player:sendCancelMessage("Nao existe item na sua frente.")
        return false
    end

    if not item:canReceiveRarity() then
        player:sendCancelMessage("Esse item nao pode receber raridade.")
        return false
    end

    local applied = item:applyRarity(rarityId)
    if not applied then
        player:sendCancelMessage("Falha ao aplicar raridade. Verifique se esse rarityId existe para a categoria desse item.")
        return false
    end

    local rarityName = rarityNames[rarityId] or ("Rarity ID " .. rarityId)

    player:sendTextMessage(
        MESSAGE_STATUS_CONSOLE_BLUE,
        "Raridade aplicada com sucesso: " .. rarityName .. " em " .. item:getName() .. "."
    )

    position:sendMagicEffect(CONST_ME_MAGIC_GREEN)
    return false
end