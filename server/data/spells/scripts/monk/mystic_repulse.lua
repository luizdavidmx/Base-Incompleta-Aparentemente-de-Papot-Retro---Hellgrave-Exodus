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

    local min, max = MonkSpell_getDamage(player, 62, 15, false)

    MonkSpell_damageTarget(player, target, COMBAT_ENERGYDAMAGE, min, max, CONST_ME_ENERGYHIT)
    MonkSystem.onBuilderCast(player, 1)

    return true
end