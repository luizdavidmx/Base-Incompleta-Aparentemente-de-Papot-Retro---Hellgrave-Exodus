local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_EARTHDAMAGE)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_GREEN_RINGS)
combat:setParameter(COMBAT_PARAM_DISTANCEEFFECT, CONST_ANI_POISON)

local condition = Condition(CONDITION_POISON)
condition:setParameter(CONDITION_PARAM_DELAYED, 1)
condition:addDamage(3, 10000, -5)
condition:addDamage(4, 10000, -4)
condition:addDamage(6, 10000, -3)
condition:addDamage(9, 10000, -2)
condition:addDamage(12, 10000, -1)
combat:addCondition(condition)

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
