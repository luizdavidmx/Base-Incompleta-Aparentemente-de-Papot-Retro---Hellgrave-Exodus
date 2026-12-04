function onSay(player, words, param)
    local actionId = tonumber(param)

    if not actionId then
        player:sendCancelMessage("Use: /aid 1234")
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
        player:sendCancelMessage("Nao tem item na sua frente.")
        return false
    end

    item:setActionId(actionId)

    player:sendTextMessage(MESSAGE_INFO_DESCR, "Action ID " .. actionId .. " setado no item.")
    return false
end