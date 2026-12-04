local Event = CreatureEvent("event_join_window")

function Event.onExtendedOpcode(player, opcode, buffer)
    if opcode ~= EVENT_JOIN_WINDOW_OPCODE then
        return true
    end

    if not buffer or buffer == "" then
        return true
    end

    local parts = buffer:split("|")
    local action = parts[1]

    if action == "JOIN" then
        local id = parts[2]
        if id then
            EventJoinWindow.join(player, id)
        end
        return true
    end

    if action == "REQUEST" then
        EventJoinWindow.sendActiveToPlayer(player)
        return true
    end

    return true
end

Event:register()