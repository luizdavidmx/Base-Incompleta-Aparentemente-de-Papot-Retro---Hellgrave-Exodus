local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_HITAREA)
combat:setParameter(COMBAT_PARAM_BLOCKARMOR, true)
combat:setParameter(COMBAT_PARAM_BLOCKSHIELD, false)
combat:setParameter(COMBAT_PARAM_USECHARGES, true)
combat:setArea(createCombatArea(AREA_SQUARE1X1))

function onGetFormulaValues(player, skill, attack, fightMode)
    local base = 65
    local variation = 5
    local formula = 4 * player:getMagicLevel() + (3 * player:getLevel())
    if formula >= 301 then
		formula = 300
	end
    local damage = formula * base / 100
    damage = damage * attack / 25
    return -damage - variation, -damage + variation
end

combat:setCallback(CALLBACK_PARAM_SKILLVALUE, "onGetFormulaValues")

local storage = 301231
local exhaust = 10

function onCastSpell(creature, variant)
    if creature:isPlayer() then
        local player = creature:getPlayer()
        if player then
            local storageValue = player:getStorageValue(storage)
            local currentTime = os.time()
            if storageValue == -1 or storageValue < currentTime then
                player:setStorageValue(storage, currentTime + exhaust)
                return combat:execute(player, variant)
            else
                local remainingTime = storageValue - currentTime
                player:sendCancelMessage("This spell is still cooling down. Please wait " .. remainingTime .. " seconds.")
            end
        end
    end
    return false
end
