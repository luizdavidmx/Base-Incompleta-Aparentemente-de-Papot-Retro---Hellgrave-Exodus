function onSay(player, words, param)
    local housePricePerTile = configManager.getNumber(configKeys.HOUSE_PRICE)
    if housePricePerTile == -1 then
        return true
    end

    if not player:isPremium() then
        player:sendCancelMessage("You need a premium account.")
        return false
    end

    if player:getLevel() < 8 then
        player:sendCancelMessage("You need to be at least level 8 to buy a house.")
        return false
    end

    local position = player:getPosition()
    position:getNextPosition(player:getDirection())

    local tile = Tile(position)
    local house = tile and tile:getHouse()
    if not house then
        player:sendCancelMessage("You have to be looking at the door of the house you would like to buy.")
        return false
    end

    if house:getOwnerGuid() > 0 then
        player:sendCancelMessage("This house already has an owner.")
        return false
    end

    if house:isGuildHall() then
        local guild = player:getGuild()
        if not guild then
            player:sendCancelMessage("You must be in a guild to purchase a guildhall.")
            return false
        end

        local leaderName = guild:getLeaderName()
        if player:getName() ~= leaderName then
            player:sendCancelMessage("Only the leader of the guild can purchase a guildhall.")
            return false
        end
    end

    local HOUSE_COIN_ID = 28058
    local HOUSE_COIN_VALUE = 1000

    local price = house:getTileCount() * housePricePerTile
    local requiredCoins = math.floor(price / HOUSE_COIN_VALUE)

    if player:getItemCount(HOUSE_COIN_ID) >= requiredCoins then
        player:removeItem(HOUSE_COIN_ID, requiredCoins)
        house:setOwnerGuid(player:getGuid())
        player:sendTextMessage(MESSAGE_INFO_DESCR, "You have successfully bought this house using house coins.")
        return false
    end

    if player:removeMoney(price) then
        house:setOwnerGuid(player:getGuid())
        player:sendTextMessage(MESSAGE_INFO_DESCR, "You have successfully bought this house using gold coins.")
        return false
    end

    player:sendCancelMessage("You need " .. requiredCoins .. " house coins or " .. price .. " gold coins to buy this house.")
    return false
end