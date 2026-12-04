local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_ICEDAMAGE)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_ICEATTACK)
combat:setParameter(COMBAT_PARAM_DISTANCEEFFECT, CONST_ANI_SMALLICE)

function onGetFormulaValues(player, level, maglevel)
    local base = 20  -- Base mínima
    local variant = 40  -- Base máxima

    local formula = (3 * maglevel) + (2 * level)

    local min = (base * (formula / 100))
    local max = (variant * (formula / 100))

    -- BALANCEAMENTO INDIVIDUAL DESTA RUNA:
    -- Knight fica em 70% do dano, Paladin em 85%.
    min, max = applyVocationDamagePercent(player, min, max, 70, 85)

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


