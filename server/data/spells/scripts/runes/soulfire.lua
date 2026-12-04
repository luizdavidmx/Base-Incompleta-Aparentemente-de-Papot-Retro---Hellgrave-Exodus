local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_FIREDAMAGE)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_HITBYFIRE)
combat:setParameter(COMBAT_PARAM_DISTANCEEFFECT, CONST_ANI_FIRE)

function onCastSpell(creature, variant, isHotkey)
    local position = variant:getPosition()
    local tile = Tile(position)

    if tile then
        local target = tile:getTopCreature()
        
        if target or (tile:getCreatures() and #tile:getCreatures() > 0) then
            local level = creature:getLevel()
            local magicLevel = creature:getMagicLevel()
            
            local turns = math.floor((magicLevel * 3 + level * 2) / 100)
            if turns < 10 then
                turns = 10
            end

            local interval = 2000
            local damage = 10

            for _, target in ipairs(combat:getTargets(creature, variant)) do
                doTargetCombatHealth(creature, target, COMBAT_FIREDAMAGE, -damage, -damage, CONST_ME_HITBYFIRE)

                if not target:hasCondition(CONDITION_FIRE) then
                    local condition = Condition(CONDITION_FIRE)
                    condition:setParameter(CONDITION_PARAM_DELAYED, true)
                    condition:setParameter(CONDITION_PARAM_TICKS, turns * interval)
                    condition:setParameter(CONDITION_PARAM_PERIODICDAMAGE, -damage)
                    condition:setParameter(CONDITION_PARAM_PERIODICDAMAGEINTERVAL, interval)

                    target:addCondition(condition)
                end
            end
            return true
        end
    end

    creature:sendCancelMessage("You can only use this rune on creatures.")
    creature:getPosition():sendMagicEffect(CONST_ME_POFF)
    return false
end
