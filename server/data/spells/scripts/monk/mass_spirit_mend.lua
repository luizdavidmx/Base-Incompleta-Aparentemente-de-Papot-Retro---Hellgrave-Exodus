local combat = Combat()
combat:setArea(createCombatArea(AREA_CIRCLE3X3))

local healMonsters = true

function onCastSpell(creature, variant)
    local player = MonkSpell_isValidPlayer(creature)
    if not player then
        return false
    end

    local level = player:getLevel()
    local maglevel = player:getMagicLevel()

    local min, max = MonkSpell_damageFormula(level, maglevel, 65, 20)
    local total = math.floor((min + max) / 2)

    total = MonkSystem.applyHarmonyBonus(player, total)

    if total < 1 then
        total = 1
    end

    for _, position in ipairs(combat:getPositions(player, variant)) do
        position:sendMagicEffect(CONST_ME_MAGIC_BLUE)
    end

    for _, target in ipairs(combat:getTargets(player, variant)) do
        local shouldHeal = true

        if not healMonsters then
            local master = target:getMaster()

            if target:isMonster() and (not master or master:isMonster()) then
                shouldHeal = false
            end
        end

        if shouldHeal then
            target:removeCondition(CONDITION_PARALYZE)
            doTargetCombatHealth(0, target, COMBAT_HEALING, total, total, CONST_ME_NONE)
        end
    end

    MonkSystem.onSpenderCast(player)

    return true
end