local WALL_POSITION = Position(32692, 32102, 10)     
local WALL_ID = 1036                           

function onStepIn(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    if not player then
        return true
    end

    local tile = Tile(WALL_POSITION)
    if tile then
        local wall = tile:getItemById(WALL_ID)
        if wall then
            wall:remove()
            WALL_POSITION:sendMagicEffect(CONST_ME_POFF)
        end
    end
    return true
end

function onStepOut(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    if not player then
        return true
    end

    local tile = Tile(WALL_POSITION)
    if tile then
        if not tile:getItemById(WALL_ID) then
            Game.createItem(WALL_ID, 1, WALL_POSITION)
            WALL_POSITION:sendMagicEffect(CONST_ME_TELEPORT)
        end
    end
    return true
end
