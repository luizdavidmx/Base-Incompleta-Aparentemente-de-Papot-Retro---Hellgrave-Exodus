function onCastSpell(creature, variant)
    local player = MonkSpell_isValidPlayer(creature)
    if not player then
        return false
    end

    MonkSystem.setMaxHarmony(player)
    MonkSystem.setForcedSerene(player, 7)

    player:getPosition():sendMagicEffect(294)
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Voce entrou em estado Sereno.")

    return true
end