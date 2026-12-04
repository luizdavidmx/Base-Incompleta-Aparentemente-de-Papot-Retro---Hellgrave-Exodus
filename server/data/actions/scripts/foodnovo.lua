local foods = {
	[12638] = {1800, "Yum."},
}

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local food = foods[item.itemid]
    if not food then
        return false
    end
    local condition = player:getCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT)
    if condition and math.floor(condition:getTicks() / 1000 + (food[1] * 12)) >= 1200 then
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "You are full.")
    else
        player:feed(food[1] * 12)
        player:say(food[2], TALKTYPE_MONSTER_SAY)
        player:sendTextMessage(MESSAGE_INFO_DESCR, "You are full for 6 hours unless you log out or die.")
        item:remove(1)
    end
    return true
end
