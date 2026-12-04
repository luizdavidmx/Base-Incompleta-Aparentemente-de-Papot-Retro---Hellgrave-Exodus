local REMOVE_TIME = 10 * 60
local STORAGE_SPAWN_TIME = 9521876

function onThink(creature, interval)
    if not creature or not creature:isMonster() then
        return true
    end

    local spawnTime = creature:getStorageValue(STORAGE_SPAWN_TIME)

    if spawnTime <= 0 then
        spawnTime = os.time()
        creature:setStorageValue(STORAGE_SPAWN_TIME, spawnTime)
        return true
    end

    if os.time() - spawnTime >= REMOVE_TIME then
        local pos = creature:getPosition()
        pos:sendMagicEffect(CONST_ME_POFF)
        creature:remove()
    end

    return true
end
