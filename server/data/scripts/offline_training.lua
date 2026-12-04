local loginEvent = CreatureEvent("OfflineTraining")

local STORAGE_OFFLINE_TRAINING = 50000

local skillNames = {
    [SKILL_FIST] = "Fist Fighting",
    [SKILL_SWORD] = "Sword Fighting",
    [SKILL_AXE] = "Axe Fighting",
    [SKILL_CLUB] = "Club Fighting",
    [SKILL_DISTANCE] = "Distance Fighting",
    [SKILL_MAGLEVEL] = "Magic Level",
    [SKILL_SHIELD] = "Shielding"
}

local trainingStatues = {
    [28460] = SKILL_FIST
}

function loginEvent.onLogin(player)
    local skill = player:getStorageValue(STORAGE_OFFLINE_TRAINING)

    if trainingStatues[skill] then
        skill = trainingStatues[skill]
    end

    if skill < 0 then
        return true
    end

    local lastLogout = player:getLastLogout()
    if not lastLogout or lastLogout <= 0 then
        return true
    end

    local offlineSeconds = os.time() - lastLogout
    if offlineSeconds <= 0 then
        return true
    end

    local availableSeconds = math.floor(player:getOfflineTrainingTime() / 1000)
    if availableSeconds <= 0 then
        player:setStorageValue(STORAGE_OFFLINE_TRAINING, -1)
        return true
    end

    local trainingSeconds = math.min(offlineSeconds, availableSeconds)

    local tries = math.floor(trainingSeconds / 15) -- CERTO É 30
    if tries <= 0 then
        player:setStorageValue(STORAGE_OFFLINE_TRAINING, -1)
        return true
    end

    local gained = false

    if skill == SKILL_MAGLEVEL then
        player:addManaSpent(tries)

        -- treina shielding junto com magic level
        player:addOfflineTrainingTries(SKILL_SHIELD, tries)

        gained = true
    else
        gained = player:addOfflineTrainingTries(skill, tries)

        -- treina shielding junto com qualquer skill
        if skill ~= SKILL_SHIELD then
            player:addOfflineTrainingTries(SKILL_SHIELD, tries)
        end
    end

    if gained then
        player:sendTextMessage(
            MESSAGE_EVENT_ADVANCE,
            string.format(
                "You trained %s and Shielding while offline and gained %d tries.",
                skillNames[skill] or "Unknown Skill",
                tries
            )
        )
    end

    player:removeOfflineTrainingTime(trainingSeconds * 1000)
    player:setStorageValue(STORAGE_OFFLINE_TRAINING, -1)

    return true
end

loginEvent:register()