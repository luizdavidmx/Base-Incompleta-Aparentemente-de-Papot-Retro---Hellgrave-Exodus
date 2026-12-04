local STORAGE_FLURRY_CD = 8783727
local FLURRY_CD = 1800 -- 1.8 segundos em milissegundos

local flurryCooldowns = {}

function onCastSpell(creature, variant)
    local player = MonkSpell_isValidPlayer(creature)
    if not player then
        return false
    end

    local playerId = player:getId()
    local now = os.mtime()

    if flurryCooldowns[playerId] and flurryCooldowns[playerId] > now then
        return false
    end

    flurryCooldowns[playerId] = now + FLURRY_CD

    player:setStorageValue(STORAGE_FLURRY_CD, math.floor(flurryCooldowns[playerId] / 1000))

    local position = player:getPosition()
    local direction = player:getDirection()

    local offsets = MonkSpell_getFlurryOffsets(direction)
    local positions = MonkSpell_getPositionsFromOffsets(position, offsets)

    local min, max = MonkSpell_getDamage(player, 42, 14, false)

    MonkSpell_damageAreaPositions(player, positions, COMBAT_PHYSICALDAMAGE, min, max, CONST_ME_HITAREA)

    MonkSystem.onBuilderCast(player, 1)

    return true
end