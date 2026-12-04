function onCastSpell(creature, variant)
    local player = MonkSpell_isValidPlayer(creature)
    if not player then
        return false
    end

    local target = MonkSpell_getTarget(player, variant)
    if not target then
        player:sendCancelMessage("Voce precisa de um alvo.")
        return false
    end

    local min, max = MonkSpell_getDamage(player, 145, 25, true)

    MonkSpell_damageTarget(player, target, COMBAT_PHYSICALDAMAGE, min, max, 276)
    target:getPosition():sendMagicEffect(37)

    MonkSystem.onSpenderCast(player)

    return true
end