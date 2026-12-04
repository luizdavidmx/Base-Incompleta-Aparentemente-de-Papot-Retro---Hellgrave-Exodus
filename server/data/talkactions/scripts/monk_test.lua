function onSay(player, words, param)
    if not player then
        return false
    end

    if not MonkSystem then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "MonkSystem nao carregado.")
        return false
    end

    if param == "add" then
        MonkSystem.debugAdd(player)
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Monk Harmony +1.")
        return false
    end

    if param == "remove" then
        MonkSystem.debugRemove(player)
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Monk Harmony -1.")
        return false
    end

    if param == "reset" then
        MonkSystem.debugReset(player)
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Monk Harmony resetada.")
        return false
    end

    if param == "max" then
        MonkSystem.debugMax(player)
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Monk Harmony maxima.")
        return false
    end

    if param == "serene" then
        MonkSystem.debugSerene(player)
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Sereno forcado por 7 segundos.")
        return false
    end

    if param == "clearserene" then
        MonkSystem.clearForcedSerene(player)
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Sereno forcado removido.")
        return false
    end

    if param == "sync" then
        MonkSystem.sync(player)
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Monk sync enviado.")
        return false
    end

    if param == "info" then
        MonkSystem.debugInfo(player)
        return false
    end

    if param == "bonus" then
        local base = 1000
        local final = MonkSystem.applyHarmonyBonus(player, base)
        local bonus = MonkSystem.getHarmonyBonus(player)

        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Base: " .. base)
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Bonus: +" .. bonus .. "%")
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Final: " .. final)
        return false
    end

    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Comandos:")
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "!monk add")
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "!monk remove")
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "!monk reset")
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "!monk max")
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "!monk serene")
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "!monk clearserene")
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "!monk sync")
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "!monk info")
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "!monk bonus")

    return false
end