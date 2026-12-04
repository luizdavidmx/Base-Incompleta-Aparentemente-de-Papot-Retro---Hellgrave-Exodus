local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_FIREDAMAGE)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_FIREAREA)
combat:setParameter(COMBAT_PARAM_DISTANCEEFFECT, CONST_ANI_FIRE)
combat:setArea(createCombatArea(AREA_CIRCLE3X3))

local function countNearbyPlayers(creature)
    local spectators = Game.getSpectators(creature:getPosition(), false, true, 3, 3, 3, 3)
    local count = 0
    for _, spectator in ipairs(spectators) do
        if spectator:isPlayer() then
            count = count + 1
        end
    end
    return count
end

function onGetFormulaValues(player, level, maglevel)
    local playersAround = countNearbyPlayers(player)

    local base = playersAround >= 5 and 25 or 55
    local variation = 10
    local formula = (3 * maglevel) + (2 * level)

    local min = (formula * (base - variation)) / 100
    local max = (formula * (base + variation)) / 100

    -- BALANCEAMENTO INDIVIDUAL DESTA RUNA:
    -- Knight fica em 70% do dano, Paladin em 85%.
    min, max = applyVocationDamagePercent(player, min, max, 70, 85)

    return -min, -max
end

combat:setCallback(CALLBACK_PARAM_LEVELMAGICVALUE, "onGetFormulaValues")

function onCastSpell(creature, variant, isHotkey)
    return combat:execute(creature, variant)
end
