local combat = Combat()
combat:setArea(createCombatArea(AREA_CIRCLE3X3))

local healMonsters = true

function onCastSpell(creature, variant)
    local player = creature:getPlayer()
    if not player then
        return false
    end

    local base = 80
    local variation = 80

    local formula = (3 * player:getMagicLevel()) + (2 * player:getLevel())

    local min = (formula * (base - variation)) / 100
    local max = (formula * (base + variation)) / 100

    min = math.max(min, 200)
    max = math.min(max, 400)

    min = math.floor(min)
    max = math.floor(max)

    if max < min then
        max = min
    end

    -- Mostra o efeito azul em toda a área da magia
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
            local total = math.random(min, max)

            target:removeCondition(CONDITION_PARALYZE)

            -- CONST_ME_NONE aqui pra não duplicar o efeito em cima de cada criatura
            doTargetCombatHealth(0, target, COMBAT_HEALING, total, total, CONST_ME_NONE)
        end
    end

    return true
end