local storage = 456112

function onSay(player, words, param)
    local params = param:split(",")

    if words == "/mute" then
        if player:getAccountType() < ACCOUNT_TYPE_TUTOR then
            return false
        end

        if not params[1] or params[1]:match("^%s*$") then
            player:sendCancelMessage("Invalid player specified.")
            return false
        end

        if not params[2] or params[2]:match("^%s*$") then
            player:sendCancelMessage("Invalid time specified.")
            return false
        end

        local target = Player(params[1])
        local time = tonumber(params[2])

        if not target then
            player:sendCancelMessage("A player with that name is not online.")
            return false
        end

        if target:getAccountType() >= ACCOUNT_TYPE_TUTOR then
            player:sendCancelMessage("Only regular players can be muted.")
            return false
        end

        local condition = Condition(CONDITION_MUTED)
        condition:setParameter(CONDITION_PARAM_TICKS, time * 60 * 1000)

        target:addCondition(condition)
        target:setStorageValue(storage, 1)

        target:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have been muted for " .. time .. " minutes.")
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You muted " .. target:getName() .. " for " .. time .. " minutes.")

    elseif words == "/unmute" then
        if player:getAccountType() < ACCOUNT_TYPE_TUTOR then
            return false
        end

        local target = Player(param)

        if not target then
            player:sendCancelMessage("A player with that name is not online.")
            return false
        end

        if target:getAccountType() >= ACCOUNT_TYPE_TUTOR then
            player:sendCancelMessage("You cannot unmute a staff member.")
            return false
        end

        if target:getStorageValue(storage) == 1 then
            target:removeCondition(CONDITION_MUTED)
            target:setStorageValue(storage, -1)

            target:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have been unmuted.")
            player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You unmuted " .. target:getName() .. ".")
        else
            player:sendCancelMessage("Player " .. target:getName() .. " is not muted.")
        end
    end

    return false
end