local SLOT_TILES = {
    Position(32000, 31844, 6),
    Position(32000, 31844, 5),
    Position(32000, 31844, 4)
}

local OUT_POS = Position(32000, 31847, 6)

local LAST_SPIN_STORAGE = 9659999
local IDLE_TIME = 20

local slotIdle = GlobalEvent("slotIdle")

function slotIdle.onThink(interval)
    for _, slotPos in ipairs(SLOT_TILES) do
        local tile = Tile(slotPos)
        if tile then
            local creature = tile:getTopCreature()

            if creature and creature:isPlayer() then
                local player = creature:getPlayer()
                if player then
                    local lastSpin = player:getStorageValue(LAST_SPIN_STORAGE)

                    if lastSpin <= 0 or os.time() - lastSpin >= IDLE_TIME then
                        player:sendTextMessage(
                            MESSAGE_EVENT_ADVANCE,
                            "You were removed from the slot machine for being idle."
                        )

                        player:teleportTo(OUT_POS, true)
                        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
                    end
                end
            end
        end
    end

    return true
end

slotIdle:interval(20000)
slotIdle:register()