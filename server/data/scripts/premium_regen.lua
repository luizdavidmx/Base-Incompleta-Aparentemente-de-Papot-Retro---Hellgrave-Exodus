local PREMIUM_REGEN_SUBID = 91002

local PREMIUM_REGEN_HEALTH = 1
local PREMIUM_REGEN_MANA = 1

local PREMIUM_REGEN_TICKS = 5000 -- 5 segundos

local function updatePremiumRegen(player)
    player:removeCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT, PREMIUM_REGEN_SUBID)

    if not player:isPremium() then
        return true
    end

    local condition = Condition(CONDITION_REGENERATION)
    condition:setParameter(CONDITION_PARAM_SUBID, PREMIUM_REGEN_SUBID)
    condition:setParameter(CONDITION_PARAM_TICKS, -1)

    condition:setParameter(CONDITION_PARAM_HEALTHGAIN, PREMIUM_REGEN_HEALTH)
    condition:setParameter(CONDITION_PARAM_HEALTHTICKS, PREMIUM_REGEN_TICKS)

    condition:setParameter(CONDITION_PARAM_MANAGAIN, PREMIUM_REGEN_MANA)
    condition:setParameter(CONDITION_PARAM_MANATICKS, PREMIUM_REGEN_TICKS)

    player:addCondition(condition)
    return true
end

local login = CreatureEvent("PremiumRegenLogin")

function login.onLogin(player)
    updatePremiumRegen(player)
    return true
end

login:register()