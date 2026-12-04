local SHOVEL_COOLDOWN = 1 -- segundos
local STORAGE_SHOVEL_CD = 679854

local config = {
    swampId = {20230, 18589, 18584, 18141},
    itemGain = {
        {itemId = 2818, quantGain = 1}, 
        {itemId = 2145, quantGain = 3},
        {itemId = 20138, quantGain = 1}
    }
}

local exhausth = 3600 
local holes = {468, 481, 483, 7932, 23712}
local pools = {2016, 2017, 2018, 2019, 2020, 2021, 2025, 2026, 2027, 2028, 2029, 2030}

function onUse(cid, item, fromPosition, itemEx, toPosition)
    local player = Player(cid)

    local lastUse = player:getStorageValue(STORAGE_SHOVEL_CD)
    local now = os.time()

    if lastUse ~= -1 and now - lastUse < SHOVEL_COOLDOWN then
        player:sendCancelMessage("Your shovel is cooling down.")
        return true
    end

    player:setStorageValue(STORAGE_SHOVEL_CD, now)
    
    local target = Item(itemEx.uid)
    if not target then
        return false
    end

    local targetId = target:getId()
    local targetActionId = target:getActionId()

    local tile = Tile(toPosition)
    if tile then
        local itemType = ItemType(targetId)
        if itemType:isSplash() then
            target = tile:getGround()
            targetId = target:getId()
        end
    end

    if isInArray(holes, targetId) then
        target:transform(targetId + 1)
        target:decay()

    elseif isInArray(pools, targetId) then
        local hole = nil
        for i = 1, #holes do
            local tileHole = tile:getItemById(holes[i])
            if tileHole then
                hole = tileHole
                break
            end
        end
        if hole then
            hole:transform(hole:getId() + 1)
            hole:decay()
        else
            return false
        end

    elseif targetActionId == 100 then
        Game.createItem(482, 1, toPosition)
        toPosition:sendMagicEffect(CONST_ME_POFF)

    elseif targetActionId == 25002 then
        local rand = math.random(100)

        if rand == 1 then
            Game.createItem(2159, 1, toPosition)
        elseif rand == 2 then
            Game.createMonster("Scarab", toPosition)
        end

        toPosition:sendMagicEffect(CONST_ME_POFF)

    elseif targetActionId == 4654 and player:getStorageValue(9925) == 1 and player:getStorageValue(9926) < 1 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, 'You found a piece of the scroll. You pocket it quickly.')
        player:getPosition():sendMagicEffect(CONST_ME_POFF)
        player:addItem(21250, 1)
        player:setStorageValue(9926, 1)

    elseif targetActionId == 4668 and player:getStorageValue(12902) == 1 and player:getStorageValue(12903) < 1 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, 'A torn scroll piece emerges. Probably gnawed off by rats.')
        player:getPosition():sendMagicEffect(CONST_ME_POFF)
        player:addItem(21250, 1)
        player:setStorageValue(12903, 1)

    else
        return onUseShovel(player, item, fromPosition, target, toPosition, isHotkey)
    end

    return true
end
