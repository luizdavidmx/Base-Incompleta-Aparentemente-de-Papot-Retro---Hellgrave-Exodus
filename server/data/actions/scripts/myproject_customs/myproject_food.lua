local foods = {
    [6574] = {1200, "Yum."},
}

local FOOD_OWNER_GUID_ATTRIBUTE = "infinite_food_owner_guid"
local FOOD_OWNER_NAME_ATTRIBUTE = "infinite_food_owner_name"

local function getFoodOwnerGuid(item)
    return item:getCustomAttribute(FOOD_OWNER_GUID_ATTRIBUTE)
end

local function getFoodOwnerName(item)
    return item:getCustomAttribute(FOOD_OWNER_NAME_ATTRIBUTE)
end

local function setFoodOwner(item, player)
    item:setCustomAttribute(FOOD_OWNER_GUID_ATTRIBUTE, player:getGuid())
    item:setCustomAttribute(FOOD_OWNER_NAME_ATTRIBUTE, player:getName())
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local food = foods[item.itemid]
    if not food then
        return false
    end

    local ownerGuid = getFoodOwnerGuid(item)

    if not ownerGuid then
        setFoodOwner(item, player)
        ownerGuid = player:getGuid()

        player:sendTextMessage(
            MESSAGE_EVENT_ADVANCE,
            "This infinite food now belongs to you."
        )
    end

    if ownerGuid ~= player:getGuid() then
        local ownerName = getFoodOwnerName(item) or "another player"

        player:sendTextMessage(
            MESSAGE_EVENT_ADVANCE,
            ownerName .. " owns this food. Only the owner can eat it."
        )

        return true
    end

    local condition = player:getCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT)

    if condition and math.floor(condition:getTicks() / 1000 + food[1]) >= 1200 then
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "You are full.")
    else
        player:feed(food[1])
        player:say(food[2], TALKTYPE_MONSTER_SAY)
        player:sendTextMessage(MESSAGE_INFO_DESCR, "You are full for 20 minutes.")
    end

    return true
end