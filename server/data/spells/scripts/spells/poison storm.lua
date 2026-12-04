local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_ICEDAMAGE)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_ICETORNADO)
combat:setArea(createCombatArea(AREA_CIRCLE5X5))

local function countNearbyPlayers(creature)
    local spectators = Game.getSpectators(creature:getPosition(), false, true, 5, 5, 5, 5)
    local count = 0
    for _, spectator in ipairs(spectators) do
        if spectator:isPlayer() then
            count = count + 1
        end
    end
    return count
end

function onTargetCreature(creature, target)
    if not target or not target:isCreature() then
        return
    end

    local condition = Condition(CONDITION_FREEZING)
    condition:setParameter(CONDITION_PARAM_DELAYED, true)
    condition:setParameter(CONDITION_PARAM_TICKS, 11000)
    condition:setParameter(CONDITION_PARAM_OWNER, creature:getId())
    condition:setParameter(CONDITION_PARAM_SUBID, 1337)

    local interval = 1000
    local currentDmg = 50
    local dmgStep = 5
    local delay = 0

    -- Tick inicial "falso" só pra garantir ativação
    condition:addDamage(1, 1, 0)

    -- Ticks reais com dano decrescente
    while currentDmg > 0 do
        delay = delay + interval
        condition:addDamage(1, delay, -currentDmg)
        currentDmg = currentDmg - dmgStep
    end

    target:addCondition(condition)
end

function onGetFormulaValues(player, level, maglevel)
    local playersAround = countNearbyPlayers(player)

    local base = playersAround >= 5 and 110 or 140
    local variation = 10

    local formula = (3 * maglevel) + (2 * level)

    local min = ((formula * (base - variation)) / 100)
    local max = ((formula * (base + variation)) / 100)

    return -math.floor(min), -math.floor(max)
end

combat:setCallback(CALLBACK_PARAM_LEVELMAGICVALUE, "onGetFormulaValues")
combat:setCallback(CALLBACK_PARAM_TARGETCREATURE, "onTargetCreature")

function onCastSpell(creature, variant)
    return combat:execute(creature, variant)
end
