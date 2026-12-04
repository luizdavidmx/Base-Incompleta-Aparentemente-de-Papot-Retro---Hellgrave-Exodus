local magicLevelStages = {
    {min = 1, max = 10, rate = 1},
    {min = 11, max = 20, rate = 1},
    {min = 21, max = 30, rate = 1},
    {min = 31, max = 40, rate = 1},
    {min = 41, max = 50, rate = 1},
    {min = 51, max = 60, rate = 1},
    {min = 61, max = 70, rate = 1},
    {min = 71, max = 80, rate = 1},
    {min = 81, max = 90, rate = 1},
    {min = 91, max = 100, rate = 1},
    {min = 101, max = 120, rate = 1},
}

local skillsStages = {
    {min = 10, max = 20, rate = 1},
    {min = 21, max = 30, rate = 1},
    {min = 31, max = 40, rate = 1},
    {min = 41, max = 50, rate = 1},
    {min = 51, max = 60, rate = 1},
    {min = 61, max = 70, rate = 1},
    {min = 71, max = 90, rate = 1},
    {min = 91, max = 120, rate = 1},
}

local function getRateFromTable(tbl, level, default)
    for _, stage in ipairs(tbl) do
        if level >= stage.min and level <= stage.max then
            return stage.rate
        end
    end
    return default
end

local skills = {

    [28459] = {id = SKILL_FIST},

    [27732] = {id = SKILL_SWORD},
    [27733] = {id = SKILL_AXE},
    [27734] = {id = SKILL_CLUB},

    [27758] = {id = SKILL_SHIELD},
    [27759] = {id = SKILL_SHIELD},
    [27760] = {id = SKILL_SHIELD},

    [27738] = {id = SKILL_SWORD},
    [27739] = {id = SKILL_AXE},
    [27740] = {id = SKILL_CLUB},

    [27744] = {id = SKILL_SWORD},
    [27745] = {id = SKILL_AXE},
    [27746] = {id = SKILL_CLUB},

    [27735] = {id = SKILL_DISTANCE, range = CONST_ANI_SIMPLEARROW},
    [27736] = {id = SKILL_MAGLEVEL, range = CONST_ANI_SMALLICE},
    [27737] = {id = SKILL_MAGLEVEL, range = CONST_ANI_FIRE},

    [27741] = {id = SKILL_DISTANCE, range = CONST_ANI_SIMPLEARROW},
    [27742] = {id = SKILL_MAGLEVEL, range = CONST_ANI_SMALLICE},
    [27743] = {id = SKILL_MAGLEVEL, range = CONST_ANI_FIRE},

    [27747] = {id = SKILL_DISTANCE, range = CONST_ANI_SIMPLEARROW},
    [27748] = {id = SKILL_MAGLEVEL, range = CONST_ANI_SMALLICE},
    [27749] = {id = SKILL_MAGLEVEL, range = CONST_ANI_FIRE},
}

local houseDummies = {27750}
local freeDummies  = {27757}

local skillRateDefault = configManager.getNumber(configKeys.RATE_SKILL)
local magicRateDefault = configManager.getNumber(configKeys.RATE_MAGIC)

-- ======================================================
-- ANTI HOTKEY SPAM + CONTROLE DE EVENTO + FAILSAFE
-- ======================================================
local STORAGE_HOTKEY_CD      = 96325484
local HOTKEY_COOLDOWN_SEC    = 2

local STORAGE_TRAIN_EVENT    = 96325485
local STORAGE_TRAIN_LASTTICK = 96325486

-- se o lastTick estiver mais velho que isso, consideramos "travado" e resetamos
local STUCK_TRAINING_SECONDS = 5

-- ======================================================
-- LIMITE DE PLAYERS POR DUMMY DE EXERCISE WEAPON
-- ======================================================
local MAX_PLAYERS_PER_DUMMY = 2

_G.exerciseDummyUsers = _G.exerciseDummyUsers or {}
_G.exercisePlayerDummyKey = _G.exercisePlayerDummyKey or {}

local function getDummyKey(pos)
    return pos.x .. ":" .. pos.y .. ":" .. pos.z
end

local function getDummyUsersCount(pos)
    local key = getDummyKey(pos)
    local count = 0

    if _G.exerciseDummyUsers[key] then
        for _ in pairs(_G.exerciseDummyUsers[key]) do
            count = count + 1
        end
    end

    return count
end

local function addDummyUser(pos, player)
    local key = getDummyKey(pos)
    local pid = player:getId()

    _G.exerciseDummyUsers[key] = _G.exerciseDummyUsers[key] or {}
    _G.exerciseDummyUsers[key][pid] = true
    _G.exercisePlayerDummyKey[pid] = key
end

local function removeDummyUserByPlayer(player)
    local pid = player:getId()
    local key = _G.exercisePlayerDummyKey[pid]

    if key and _G.exerciseDummyUsers[key] then
        _G.exerciseDummyUsers[key][pid] = nil

        if next(_G.exerciseDummyUsers[key]) == nil then
            _G.exerciseDummyUsers[key] = nil
        end
    end

    _G.exercisePlayerDummyKey[pid] = nil
end

-- ======================================================
-- REGRA: item tem que estar com o player (equipado OU no inventário)
-- ======================================================
local function isItemOwnedByPlayer(player, item)
    local parent = item:getParent()
    if not parent then
        return false
    end

    while parent do
        if parent.isPlayer and parent:isPlayer() then
            return parent:getId() == player:getId()
        end

        if parent.isItem and parent:isItem() then
            parent = parent:getParent()
        else
            return false -- tile/chão/depot/etc
        end
    end

    return false
end

local function stopTraining(player, msg)
    if not player then
        return
    end

    local ev = player:getStorageValue(STORAGE_TRAIN_EVENT)
    if ev and ev > 0 then
        stopEvent(ev)
    end

    removeDummyUserByPlayer(player)

    player:setStorageValue(STORAGE_TRAIN_EVENT, -1)
    player:setStorageValue(STORAGE_TRAIN_LASTTICK, -1)
    player:setStorageValue(Exercise_Training.isTraining, 0)

    if msg then
        player:sendTextMessage(MESSAGE_INFO_DESCR, msg)
    end
end

local function removeExerciseWeapon(player, exercise)
    exercise:remove(1)
    player:sendTextMessage(MESSAGE_INFO_DESCR, "Your training weapon vanished.")
end

-- ======================================================
-- LOOP DO TREINO (SEM UID)
-- ======================================================
local function start_train(pid, itemid, fpos, bonusDummy, dummyId)
    local player = Player(pid)
    if not player then
        return true
    end

    -- marca last tick (pro failsafe)
    player:setStorageValue(STORAGE_TRAIN_LASTTICK, os.time())

    -- dummy existe?
    if not Tile(fpos):getItemById(dummyId) then
        stopTraining(player, "Your training has stopped.")
        return true
    end

    local pos_n = player:getPosition()

    -- distância
    if pos_n:getDistance(fpos) > 1 then
        stopTraining(player, "You are too far from the dummy.")
        return true
    end

    -- PZ
    if not getTilePzInfo(pos_n) then
        stopTraining(player, "Your training has stopped.")
        return true
    end

    -- pega item (inventário/equip)
    local exercise = player:getItemById(itemid, true)
    if not exercise then
        stopTraining(player, "Your training has stopped.")
        return true
    end

    if not isItemOwnedByPlayer(player, exercise) then
        stopTraining(player, "Your training has stopped.")
        return true
    end

    local ownerGuid = exercise:getCustomAttribute("daily_owner_guid")
    if ownerGuid ~= nil and tonumber(ownerGuid) ~= player:getGuid() then
        stopTraining(player, "Your training has stopped.")
        return true
    end

    if not exercise:hasAttribute(ITEM_ATTRIBUTE_CHARGES) then
        stopTraining(player, "Your training has stopped.")
        return true
    end

    local ch = exercise:getAttribute(ITEM_ATTRIBUTE_CHARGES)
    if ch < 1 then
        removeExerciseWeapon(player, exercise)
        stopTraining(player, nil)
        return true
    end

    -- consome 1 charge
    exercise:setAttribute(ITEM_ATTRIBUTE_CHARGES, ch - 1)

    -- aplica treino
    -- bonusDummy = true  -> house dummy (valor cheio)
    -- bonusDummy = false -> free dummy  (metade do valor)
    if skills[itemid].id == SKILL_MAGLEVEL then
        local magicRate = getRateFromTable(magicLevelStages, player:getMagicLevel(), magicRateDefault)
        local manaAmount = bonusDummy and 12 or 6
        player:addManaSpent(manaAmount) -- house = 8, free = 4 (metade)
    else
        local _skillRate = getRateFromTable(skillsStages, player:getEffectiveSkillLevel(skills[itemid].id), skillRateDefault)
        local triesAmount = bonusDummy and 6 or 4
        player:addSkillTries(skills[itemid].id, triesAmount) -- house = 4, free = 2 (metade)
    end

    -- efeitos
    fpos:sendMagicEffect(CONST_ME_HITAREA)
    if skills[itemid].range then
        pos_n:sendDistanceEffect(fpos, skills[itemid].range)
    end

    -- acabou?
    if exercise:getAttribute(ITEM_ATTRIBUTE_CHARGES) <= 0 then
        removeExerciseWeapon(player, exercise)
        stopTraining(player, nil)
        return true
    end

    -- agenda próximo tick
    local ev = addEvent(start_train, 4000, pid, itemid, fpos, bonusDummy, dummyId)
    player:setStorageValue(STORAGE_TRAIN_EVENT, ev)
    player:setStorageValue(Exercise_Training.isTraining, 1)

    return true
end

-- ======================================================
-- onUse
-- ======================================================
function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if not skills[item.itemid] then
        return true
    end

    local ownerGuid = item:getCustomAttribute("daily_owner_guid")
    if ownerGuid ~= nil and tonumber(ownerGuid) ~= player:getGuid() then
        local ownerName = item:getCustomAttribute("daily_owner_name") or "another player"
        player:sendCancelMessage("This training weapon belongs to " .. ownerName .. ".")
        return true
    end

    -- ✅ anti spam de hotkey (sem bloquear)
    if isHotkey then
        local now = os.time()
        local cd = player:getStorageValue(STORAGE_HOTKEY_CD)
        if cd ~= -1 and cd > now then
            player:sendCancelMessage("Aguarde " .. (cd - now) .. "s.")
            return true
        end
        player:setStorageValue(STORAGE_HOTKEY_CD, now + HOTKEY_COOLDOWN_SEC)
    end

    -- item tem que estar com o player
    if not isItemOwnedByPlayer(player, item) then
        player:sendCancelMessage("Para usar, este item precisa estar no seu inventário (ou equipado).")
        return true
    end

    -- ✅ FAILSAFE: se ficou preso em "already training", reset automático
    if player:getStorageValue(Exercise_Training.isTraining) == 1 then
        local last = player:getStorageValue(STORAGE_TRAIN_LASTTICK)
        local now = os.time()
        if last == -1 or last == nil or (now - last) > STUCK_TRAINING_SECONDS then
            stopTraining(player, nil) -- limpa travado e deixa seguir
        else
            -- player:sendTextMessage(MESSAGE_INFO_DESCR, "You are already training.")
            return true
        end
    end

    if not target or not target:isItem() then
        player:sendCancelMessage("Use this on a training dummy.")
        return true
    end

    local start_pos = player:getPosition()
    if start_pos:getDistance(target:getPosition()) > 1 then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "Get closer to the dummy.")
        return true
    end

    local dummyId = target:getId()

    if isInArray(houseDummies, dummyId) then
        if getDummyUsersCount(target:getPosition()) >= MAX_PLAYERS_PER_DUMMY then
            player:sendCancelMessage("This training dummy is already being used by 2 players.")
            return true
        end

        addDummyUser(target:getPosition(), player)

        player:sendTextMessage(MESSAGE_INFO_DESCR, "You started training.")
        player:setStorageValue(Exercise_Training.isTraining, 1)
        player:setStorageValue(STORAGE_TRAIN_LASTTICK, os.time())
        local ev = addEvent(start_train, 1, player:getId(), item.itemid, target:getPosition(), true, dummyId)
        player:setStorageValue(STORAGE_TRAIN_EVENT, ev)
        return true
    end

    if isInArray(freeDummies, dummyId) then
        if getDummyUsersCount(target:getPosition()) >= MAX_PLAYERS_PER_DUMMY then
            player:sendCancelMessage("This training dummy is already being used by 2 players.")
            return true
        end

        addDummyUser(target:getPosition(), player)

        player:sendTextMessage(MESSAGE_INFO_DESCR, "You started training.")
        player:setStorageValue(Exercise_Training.isTraining, 1)
        player:setStorageValue(STORAGE_TRAIN_LASTTICK, os.time())
        local ev = addEvent(start_train, 1, player:getId(), item.itemid, target:getPosition(), false, dummyId)
        player:setStorageValue(STORAGE_TRAIN_EVENT, ev)
        return true
    end

    return true
end