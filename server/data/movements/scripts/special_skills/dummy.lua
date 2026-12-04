local dummyMonsterName = "Training Dummy"
local exhaustStorage = 12345
local exhaustTime = 10

-- Verifica se o tile tem mudança de PZ pra non-PZ
local function hasUnsafeBorder(pos)
    local centerTile = Tile(pos)
    if not centerTile then return true end

    local centerIsPZ = centerTile:hasFlag(TILESTATE_PROTECTIONZONE)

    local positionsToCheck = {
        Position(pos.x + 1, pos.y, pos.z),
        Position(pos.x - 1, pos.y, pos.z),
        Position(pos.x, pos.y + 1, pos.z),
        Position(pos.x, pos.y - 1, pos.z)
    }

    for _, checkPos in ipairs(positionsToCheck) do
        local tile = Tile(checkPos)
        if tile then
            local isPZ = tile:hasFlag(TILESTATE_PROTECTIONZONE)
            if isPZ ~= centerIsPZ then
                return true
            end
        end
    end

    return false
end

-- Checa se uma tile é válida
local function isWalkable(pos, creature, pz, proj)
    local tile = Tile(pos)
    if not tile then return false end

    if tile:hasFlag(TILESTATE_PROTECTIONZONE) and not pz then return false end
    if tile:hasFlag(TILESTATE_BLOCKSOLID) or tile:hasFlag(TILESTATE_BLOCKPATH) then return false end
    if proj and tile:hasFlag(TILESTATE_BLOCKPROJECTILE) then return false end
    if hasUnsafeBorder(pos) then return false end

    for _, item in ipairs(tile:getItems()) do
        if item:hasProperty(CONST_PROP_BLOCKSOLID) or item:hasProperty(CONST_PROP_BLOCKPATH) then
            return false
        end
        if item:getType():isDoor() then
            return false
        end
    end

    return #tile:getCreatures() == 0
end

local function findValidDummyPosition(player)
    local centerPos = player:getPosition()

    for dx = -1, 1 do
        for dy = -1, 1 do
            local checkPos = Position(centerPos.x + dx, centerPos.y + dy, centerPos.z)
            local tile = Tile(checkPos)

            if not tile or tile:hasFlag(TILESTATE_BLOCKSOLID) then
                return nil
            end

            local creatures = tile:getCreatures()
            if creatures and #creatures > 1 then -- permite só o próprio player no centro
                return nil
            end
        end
    end

    -- Todos os tiles são válidos, agora procura uma tile pra summon
    for dx = -1, 1 do
        for dy = -1, 1 do
            if dx ~= 0 or dy ~= 0 then
                local summonPos = Position(centerPos.x + dx, centerPos.y + dy, centerPos.z)
                local tile = Tile(summonPos)
                if tile and not tile:hasFlag(TILESTATE_BLOCKSOLID) then
                    local creatures = tile:getCreatures()
                    if not creatures or #creatures == 0 then
                        return summonPos
                    end
                end
            end
        end
    end

    return nil
end


-- Summona o dummy
local function summonDummy(player)
    local pos = findValidDummyPosition(player)
    if pos then
        local dummy = Game.createMonster(dummyMonsterName, pos)
        if not dummy then return nil end
        player:setDummy(dummy)
        dummy:setDummyOwner(player)
        return dummy:getId()
    end
    return nil
end

-- Remove o dummy
local function removeDummy(player)
    local dummy = player:getDummy()
    if dummy and dummy:isCreature() and not dummy:isRemoved() then
        dummy:remove()
    end
    player:setDummy(nil)
end

-- Quando equipa
function onEquip(player, item, slot, isCheck)
    if isCheck then return true end

    local currentTime = os.time()
    if player:getStorageValue(exhaustStorage) > currentTime then
        local wait = player:getStorageValue(exhaustStorage) - currentTime
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You must wait " .. wait .. " seconds to use this doll again.")
        return false
    end

    if player:getDummy() then
        return true
    end

    local dummyId = summonDummy(player)
    if dummyId then
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "You have summoned a dummy.")
        player:setStorageValue(exhaustStorage, currentTime + exhaustTime)
    else
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You need a 3x3 free area to summon a dummy.")
    end
    return true
end

-- Quando desequipa
function onDeEquip(player, item, slot)
    removeDummy(player)
    player:sendTextMessage(MESSAGE_STATUS_SMALL, "The dummy doll has been removed.")
    return true
end
