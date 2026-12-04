function onExtendedOpcode(player, opcode, buffer)
    if opcode ~= MONK_OPCODE then
        return false
    end

    if buffer == "REQUEST" then
        MonkSystem.sync(player)
        return true
    end

    return true
end