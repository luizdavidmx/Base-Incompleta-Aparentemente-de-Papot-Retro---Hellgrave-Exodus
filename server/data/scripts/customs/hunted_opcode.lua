local event = CreatureEvent("HuntedOpcode")

function event.onExtendedOpcode(player, opcode, buffer)
    if opcode ~= HUNTED_OPCODE then
        return false
    end

    if buffer == "REQUEST" then
        HuntedSystem.sendFullList(player)
        return true
    end

    return false
end

event:register()