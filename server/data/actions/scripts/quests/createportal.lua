local leverIds = {52027, 52028, 52029, 52030, 52031, 52032}
local teleportPosition = Position(32615, 32484, 9)
local destinationPosition = Position(32615, 32482, 10)

local leverPositions = { 
    Position(32584, 32465, 9), 
    Position(32584, 32482, 9),
    Position(32610, 32523, 9),
    Position(32619, 32523, 9),
    Position(32645, 32482, 9),
    Position(32645, 32465, 9)
}

local function checkLevers()
    for index, pos in ipairs(leverPositions) do
        local tile = Tile(pos)
        if not tile then
            return false
        end
        
        local lever = tile:getItemById(1946)
        if not lever then
            return false
        else
        end
    end
    return true
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)

    if item:getId() == 1945 then
        item:transform(1946)
    elseif item:getId() == 1946 then
        return true
    else
        return true
    end

    if checkLevers() then
        local tile = Tile(teleportPosition)
        if tile and not tile:getItemById(1387) then
            local teleport = Game.createItem(1387, 1, teleportPosition)
            if teleport then
                teleport:setDestination(destinationPosition)
            end

            addEvent(function()
                local teleportTile = Tile(teleportPosition)
                if teleportTile then
                    local existingTeleport = teleportTile:getItemById(1387)
                    if existingTeleport then
                        existingTeleport:remove()
                    end
                end

                for index, pos in ipairs(leverPositions) do
                    local tile = Tile(pos)
                    if tile then
                        local lever = tile:getItemById(1946)
                        if lever then
                            lever:transform(1945)
                        end
                    end
                end
            end, 15 * 60 * 1000)
        else
        end
    end

    return true
end
