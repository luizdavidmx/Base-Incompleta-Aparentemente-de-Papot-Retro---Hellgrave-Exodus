local bridgePosition = Position(32801, 32336, 11)
local oilPosition = Position(32795, 32337, 11)

local function revertBridge()
    local tile = Tile(bridgePosition)
    if tile then
        local bridge = tile:getItemById(1284)
        if bridge then
            bridge:transform(493)
        else
        end
    else
    end
end

local function revertLever(position)
    local tile = Tile(position)
    if tile then
        local leverItem = tile:getItemById(1946)
        if leverItem then
            leverItem:transform(1945)
        else
        end
    else
    end
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if item.itemid ~= 1945 then
        return false
    end

    local tile = Tile(oilPosition)
    if not tile then
        return false
    end

    local hasOil = false
    local foundItems = {}

    for _, item in ipairs(tile:getItems() or {}) do
        table.insert(foundItems, string.format("Item: %d, SubType: %d", item:getId(), item:getSubType() or -1))

        if item:getId() == 2016 then
            if item:getSubType() == 11 then
                hasOil = true
                break
            end
        end
    end

    if not hasOil then
        player:say('The lever is creaking and rusty.', TALKTYPE_MONSTER_SAY)
        return true
    end

    local water = Tile(bridgePosition):getItemById(493)
    if water then
        water:transform(1284)
        addEvent(revertBridge, 10 * 60 * 1000)
    else
    end

    item:transform(1946)
    addEvent(revertLever, 10 * 60 * 1000, toPosition)
    return true
end
