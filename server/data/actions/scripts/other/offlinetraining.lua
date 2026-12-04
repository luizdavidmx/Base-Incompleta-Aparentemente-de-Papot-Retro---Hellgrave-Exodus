local statues = {
    [18488] = SKILL_SWORD,
    [18489] = SKILL_AXE,
    [18490] = SKILL_CLUB,
    [18491] = SKILL_DISTANCE,
    [18492] = SKILL_MAGLEVEL,
    [28460] = SKILL_FIST
}

local STORAGE_OFFLINE_TRAINING = 50000

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local skill = statues[item:getId()]
    if not skill then
        return false
    end

    if player:getOfflineTrainingTime() <= 0 then
        player:sendCancelMessage("You do not have any offline training time available.")
        return true
    end

    player:setStorageValue(STORAGE_OFFLINE_TRAINING, skill)

    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You started offline training.")

    player:save()
    player:remove()

    return true
end