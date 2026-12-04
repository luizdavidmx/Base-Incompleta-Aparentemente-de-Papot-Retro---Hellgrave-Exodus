function onCastSpell(creature, variant)
    local player = MonkSpell_isValidPlayer(creature)
    if not player then
        return false
    end

    local position = player:getPosition()
    local direction = player:getDirection()

    local offsets = MonkSpell_getSweepingOffsets(direction)
    local positions = MonkSpell_getPositionsFromOffsets(position, offsets)

    local min, max = MonkSpell_getDamage(player, 88, 20, true)

    MonkSpell_damageAreaPositions(player, positions, COMBAT_PHYSICALDAMAGE, min, max, CONST_ME_HITAREA)
    MonkSystem.onSpenderCast(player)

    return true
end