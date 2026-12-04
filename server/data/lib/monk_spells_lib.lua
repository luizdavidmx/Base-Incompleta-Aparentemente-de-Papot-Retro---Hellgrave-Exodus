function MonkSpell_damageFormula(level, maglevel, base, variation)
    local value = 3 * maglevel + (2 * level)

    local min = value * (base - variation) / 100
    local max = value * (base + variation) / 100

    return math.floor(min), math.floor(max)
end

function MonkSpell_isValidPlayer(creature)
    if not creature then
        return nil
    end

    local player = creature:getPlayer()
    if not player then
        return nil
    end

    if not MonkSystem or not MonkSystem.isMonk(player) then
        player:sendCancelMessage("Apenas monks podem usar esta magia.")
        return nil
    end

    return player
end

function MonkSpell_getTarget(player, variant)
    if variant and variant:getNumber() and variant:getNumber() > 0 then
        local target = Creature(variant:getNumber())
        if target then
            return target
        end
    end

    return player:getTarget()
end

function MonkSpell_getDamage(player, base, variation, useHarmony)
    local level = player:getLevel()
    local maglevel = player:getMagicLevel()

    local min, max = MonkSpell_damageFormula(level, maglevel, base, variation)

    if useHarmony then
        min = MonkSystem.applyHarmonyBonus(player, min)
        max = MonkSystem.applyHarmonyBonus(player, max)
    end

    return min, max
end

function MonkSpell_damageTarget(player, target, combatType, min, max, effect)
    if not target then
        return false
    end

    doTargetCombatHealth(player:getId(), target:getId(), combatType, -min, -max, effect)
    return true
end

function MonkSpell_canHitCreature(player, creature)
    if not creature then
        return false
    end

    if creature:getId() == player:getId() then
        return false
    end

    if creature:isMonster() then
        return true
    end

    return false
end

function MonkSpell_damageAreaPositions(player, positions, combatType, min, max, effect)
    local hit = false

    for _, position in ipairs(positions) do
        local tile = Tile(position)
        if tile then
            local creatures = tile:getCreatures()
            if creatures then
                for _, creature in ipairs(creatures) do
                    if MonkSpell_canHitCreature(player, creature) then
                        MonkSpell_damageTarget(player, creature, combatType, min, max, effect)
                        hit = true
                    end
                end
            end
        end

        position:sendMagicEffect(effect)
    end

    return hit
end

function MonkSpell_getPositionsFromOffsets(center, offsets)
    local positions = {}

    for _, offset in ipairs(offsets) do
        table.insert(positions, Position(center.x + offset[1], center.y + offset[2], center.z))
    end

    return positions
end

function MonkSpell_getFlurryOffsets(direction)
    if direction == DIRECTION_NORTH then
        return {
            {-1, -1}, {0, -1}, {1, -1},
            {-1, 0},  {0, 0},  {1, 0},
            {-1, 1},  {0, 1},  {1, 1}
        }
    elseif direction == DIRECTION_SOUTH then
        return {
            {-1, -1}, {0, -1}, {1, -1},
            {-1, 0},  {0, 0},  {1, 0},
            {-1, 1},  {0, 1},  {1, 1}
        }
    elseif direction == DIRECTION_WEST then
        return {
            {-1, -1}, {0, -1}, {1, -1},
            {-1, 0},  {0, 0},  {1, 0},
            {-1, 1},  {0, 1},  {1, 1}
        }
    end

    return {
        {-1, -1}, {0, -1}, {1, -1},
        {-1, 0},  {0, 0},  {1, 0},
        {-1, 1},  {0, 1},  {1, 1}
    }
end

function MonkSpell_getSweepingOffsets(direction)
    if direction == DIRECTION_NORTH then
        return {
            {-2, -1}, {-1, -1}, {0, -1}, {1, -1}, {2, -1},
            {-2, -2}, {-1, -2}, {0, -2}, {1, -2}, {2, -2},
            {-1, 0},  {0, 0},  {1, 0},
            {0, -3}
        }
    elseif direction == DIRECTION_SOUTH then
        return {
            {-2, 1}, {-1, 1}, {0, 1}, {1, 1}, {2, 1},
            {-2, 2}, {-1, 2}, {0, 2}, {1, 2}, {2, 2},
            {-1, 0}, {0, 0}, {1, 0},
            {0, 3}
        }
    elseif direction == DIRECTION_WEST then
        return {
            {-1, -2}, {-1, -1}, {-1, 0}, {-1, 1}, {-1, 2},
            {-2, -2}, {-2, -1}, {-2, 0}, {-2, 1}, {-2, 2},
            {0, -1},  {0, 0},  {0, 1},
            {-3, 0}
        }
    end

    return {
        {1, -2}, {1, -1}, {1, 0}, {1, 1}, {1, 2},
        {2, -2}, {2, -1}, {2, 0}, {2, 1}, {2, 2},
        {0, -1}, {0, 0}, {0, 1},
        {3, 0}
    }
end

function MonkSpell_getNearbyEnemies(centerPosition, radius, maxTargets, exceptId)
    local targets = {}
    local spectators = Game.getSpectators(centerPosition, false, false, radius, radius, radius, radius)

    for _, creature in ipairs(spectators) do
        if creature and creature:getId() ~= exceptId then
            if creature:isMonster() or creature:isPlayer() then
                table.insert(targets, creature)

                if maxTargets and #targets >= maxTargets then
                    break
                end
            end
        end
    end

    return targets
end

function MonkSpell_healCreature(creature, amount)
    if not creature then
        return false
    end

    creature:addHealth(amount)
    creature:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
    return true
end

function MonkSpell_isSummon(creature)
    if not creature then
        return false
    end

    local master = creature:getMaster()
    return master ~= nil
end