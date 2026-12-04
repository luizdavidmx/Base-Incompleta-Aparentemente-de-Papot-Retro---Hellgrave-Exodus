local waterIds = {493, 4608, 4609, 4610, 4611, 4612, 4613, 4614, 4615, 4616, 4617, 4618, 4619, 4620, 4621, 4622, 4623, 4624, 4625, 7236, 10499}
local useWorms = false

-- Define um storage para controlar o delay de pesca
local fishingCooldownStorage = 93674 -- Pode ser qualquer número único

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local targetId = target.itemid
    if not table.contains(waterIds, targetId) then
        return false
    end

    local lastFishingTime = player:getStorageValue(fishingCooldownStorage)
    local currentTime = os.time()
    if lastFishingTime > 0 and currentTime - lastFishingTime < 1 then
        player:sendCancelMessage("You are exhausted.")
        return true
    end

    player:setStorageValue(fishingCooldownStorage, currentTime)

    if targetId ~= 7236 then
        toPosition:sendMagicEffect(CONST_ME_LOSEENERGY)
    end

    -- Removido o if que bloqueava o ID 493

    player:addSkillTries(SKILL_FISHING, 1)
    if math.random(1, 100) <= math.min(math.max(10 + (player:getEffectiveSkillLevel(SKILL_FISHING) - 10) * 0.597, 10), 50) then
        if useWorms and not player:removeItem(3976, 1) then
            return true
        end

        player:addItem(2667, 1)
    end
    return true
end
