local LAST_SPIN_STORAGE = 9659999

local slots = {
    [63338] = {
        destination = Position(32000, 31844, 6)
    },

    [63339] = {
        destination = Position(32000, 31844, 5)
    },

    [63340] = {
        destination = Position(32000, 31844, 4)
    }
}

function onStepIn(creature, item, position, fromPosition)
    local player = creature:getPlayer()
    if not player then
        return true
    end

    local slot = slots[item.actionid]
    if not slot then
        return true
    end

    local destination = slot.destination
    local tile = Tile(destination)

    if tile then
        local topCreature = tile:getTopCreature()
        if topCreature and topCreature:isPlayer() then
            position:sendMagicEffect(CONST_ME_POFF)

            player:sendTextMessage(
                MESSAGE_EVENT_ADVANCE,
                "There is someone already using this Slot Machine, wait your time."
            )

            player:teleportTo(fromPosition, true)
            return true
        end
    end

    player:setStorageValue(LAST_SPIN_STORAGE, os.time())

    player:teleportTo(destination)
    destination:sendMagicEffect(CONST_ME_TELEPORT)

    return true
end