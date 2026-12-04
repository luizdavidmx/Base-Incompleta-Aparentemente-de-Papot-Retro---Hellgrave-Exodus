local STORAGE_TRAIN_EVENT    = 96325485
local STORAGE_TRAIN_LASTTICK = 96325486

_G.exerciseDummyUsers = _G.exerciseDummyUsers or {}
_G.exercisePlayerDummyKey = _G.exercisePlayerDummyKey or {}

local function releaseExerciseDummySlot(player)
    local pid = player:getId()
    local key = _G.exercisePlayerDummyKey[pid]

    if key and _G.exerciseDummyUsers[key] then
        _G.exerciseDummyUsers[key][pid] = nil

        if next(_G.exerciseDummyUsers[key]) == nil then
            _G.exerciseDummyUsers[key] = nil
        end
    end

    _G.exercisePlayerDummyKey[pid] = nil

    local ev = player:getStorageValue(STORAGE_TRAIN_EVENT)
    if ev and ev > 0 then
        stopEvent(ev)
    end

    player:setStorageValue(STORAGE_TRAIN_EVENT, -1)
    player:setStorageValue(STORAGE_TRAIN_LASTTICK, -1)
    player:setStorageValue(Exercise_Training.isTraining, 0)
end

local function removeDummy(player)
    local dummy = player:getDummy()
    if dummy and dummy:isCreature() and not dummy:isRemoved() then
        dummy:remove()
    end
    player:setDummy(nil)
end

function onLogout(player)
    local playerId = player:getGuid()
    local outfit = player:getOutfit()

    if nextUseStaminaTime[playerId] then
        nextUseStaminaTime[playerId] = nil
    end

    local wingsClientId = outfit.lookWings or 0
    local shaderClientId = outfit.lookShader or 0
    local auraClientId = outfit.lookAura or 0

    if player:getStorageValue(STORAGEVALUE_EVENTS) >= 1 then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "Você não pode deslogar enquanto estiver dentro de um evento.")
        player:getPosition():sendMagicEffect(CONST_ME_POFF)
        return false
    end

    if player:getSkull() ~= SKULL_NONE and player:hasCondition(CONDITION_INFIGHT) then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "You cannot logout having a skull.")
        return false
    end

    local query = "UPDATE players SET wings_id = " .. wingsClientId .. ", shader_id = " .. shaderClientId .. ", aura_id = " .. auraClientId .. " WHERE id = " .. playerId
    db.query(query)

    outfit = player:getOutfit()

    player:setStorageValue(709919, outfit.lookType)
    player:setStorageValue(709920, outfit.lookAddons)
    player:setStorageValue(709921, outfit.lookWings)
    player:setStorageValue(709922, outfit.lookAura)
    player:setStorageValue(709923, outfit.lookShader)

    releaseExerciseDummySlot(player)

    removeDummy(player)

    return true
end