local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_ENERGYDAMAGE)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_ENERGYHIT)
combat:setParameter(COMBAT_PARAM_DISTANCEEFFECT, CONST_ANI_ENERGY)

function onGetFormulaValues(player, level, maglevel)
    local base = 20  -- Base mínima
    local variant = 40  -- Base máxima

    local formula = (3 * maglevel) + (2 * level)

    local min = (base * (formula / 100))
    local max = (variant * (formula / 100))

    -- BALANCEAMENTO INDIVIDUAL DESTA RUNA:
    -- Knight fica em 95% do dano, Paladin em 95%.
    min, max = applyVocationDamagePercent(player, min, max, 95, 95)

    return -min, -max
end

combat:setCallback(CALLBACK_PARAM_LEVELMAGICVALUE, "onGetFormulaValues")

function onCastSpell(creature, variant, isHotkey)
    local position = variant:getPosition()
    local tile = Tile(position)

    if tile then
        local target = tile:getTopCreature()
        
        if target or (tile:getCreatures() and #tile:getCreatures() > 0) then
            return combat:execute(creature, variant)
        end
    end

    creature:sendCancelMessage("You can only use this rune on creatures.")
    creature:getPosition():sendMagicEffect(CONST_ME_POFF)
    return false
end

