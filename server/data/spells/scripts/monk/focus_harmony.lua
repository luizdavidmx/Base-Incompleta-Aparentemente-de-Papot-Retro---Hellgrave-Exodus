function onCastSpell(creature, variant)
    local player = MonkSpell_isValidPlayer(creature)
    if not player then
        return false
    end

    MonkSystem.setMaxHarmony(player)

    player:getPosition():sendMagicEffect(307)
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Sua Harmonia chegou ao maximo.")

    return true
end