local LOOT_BOOST_ITEM_ID = 28326
local LOOT_BOOST_STORAGE = 783260
local LOOT_BOOST_TIME = 30 * 60

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local currentTime = os.time()
    local currentBoost = player:getStorageValue(LOOT_BOOST_STORAGE)

    if currentBoost > currentTime then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You already have an active loot boost.")
        return true
    end

    player:setStorageValue(LOOT_BOOST_STORAGE, currentTime + LOOT_BOOST_TIME)
    item:remove(1)

    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You activated a 5% loot boost for 30 minutes.")

    return true
end