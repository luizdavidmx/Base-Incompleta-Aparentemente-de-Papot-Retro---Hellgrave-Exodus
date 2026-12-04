local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_MORTAREA)
combat:setParameter(COMBAT_PARAM_DISTANCEEFFECT, CONST_ANI_DEATH)

function onGetFormulaValues(player, level, maglevel)
    local base = 130
    local variation = 40 

    local formula = 3 * maglevel + (2 * level)

    local min = (formula * ((base + variation) * 0.706)) / 100
    local max = (formula * (base + variation)) / 100

    -- BALANCEAMENTO INDIVIDUAL DESTA RUNA:
    -- Knight fica em 50% do dano, Paladin em 95%.
    min, max = applyVocationDamagePercent(player, min, max, 50, 95)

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
