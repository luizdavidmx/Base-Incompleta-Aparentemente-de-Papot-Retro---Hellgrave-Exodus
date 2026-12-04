local wallPosition = Position(33211, 32698, 13) -- Altere para a posição correta
local wallId = 1061 -- ID da parede
local actionId = 9997 -- Action ID da parede
local cooldownTime = 30 -- Tempo de cooldown em segundos

local storageKey = 123456 

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local currentTime = os.time()
    local playerCooldown = player:getStorageValue(storageKey)

    if playerCooldown > currentTime then
        return false
    end

    local tile = Tile(wallPosition)
    if not tile then
        return false
    end

    local wallItem = tile:getItemById(wallId)

    if wallItem then
        wallItem:remove()
    else
        Game.createItem(wallId, 1, wallPosition)
    end

    player:setStorageValue(storageKey, currentTime + cooldownTime)
    return true
end