local config = {
    storageCooldown = 961811,
    cooldownTime = 24 * 60 * 60,

    minPlayersPerTeam = 1,
    maxPlayersPerTeam = 20,

    requireUserOnStartTile = true,

    leftTeamName = "Left Team",
    rightTeamName = "Right Team",

    leftTeleportPosition = Position(31745, 32371, 6),
    rightTeleportPosition = Position(31763, 32371, 6),

    leverId = {
        left = 9825,
        right = 9826
    },

    leftPositions = {
        Position(31740, 32352, 6),
        Position(31739, 32352, 6),
        Position(31738, 32352, 6),
        Position(31737, 32352, 6),
        Position(31736, 32352, 6),
        Position(31735, 32352, 6),
        Position(31734, 32352, 6),
        Position(31733, 32352, 6),
        Position(31732, 32352, 6),
        Position(31731, 32352, 6),
        Position(31730, 32352, 6),
        Position(31729, 32352, 6),
        Position(31728, 32352, 6),
        Position(31727, 32352, 6),
        Position(31726, 32352, 6),
        Position(31725, 32352, 6),
        Position(31724, 32352, 6),
        Position(31723, 32352, 6),
        Position(31722, 32352, 6),
        Position(31721, 32352, 6)
    },

    rightPositions = {
        Position(31742, 32352, 6),
        Position(31743, 32352, 6),
        Position(31744, 32352, 6),
        Position(31745, 32352, 6),
        Position(31746, 32352, 6),
        Position(31747, 32352, 6),
        Position(31748, 32352, 6),
        Position(31749, 32352, 6),
        Position(31750, 32352, 6),
        Position(31751, 32352, 6),
        Position(31752, 32352, 6),
        Position(31753, 32352, 6),
        Position(31754, 32352, 6),
        Position(31755, 32352, 6),
        Position(31756, 32352, 6),
        Position(31757, 32352, 6),
        Position(31758, 32352, 6),
        Position(31759, 32352, 6),
        Position(31760, 32352, 6),
        Position(31761, 32352, 6),

    }
}

local function samePosition(pos1, pos2)
    return pos1 and pos2 and pos1.x == pos2.x and pos1.y == pos2.y and pos1.z == pos2.z
end

local function isPositionInList(position, positionList)
    for _, pos in ipairs(positionList) do
        if samePosition(position, pos) then
            return true
        end
    end

    return false
end

local function getPlayerFromPosition(position)
    local tile = Tile(position)
    if not tile then
        return nil
    end

    local creature = tile:getTopCreature()
    if not creature then
        return nil
    end

    local player = creature:getPlayer()
    if not player then
        return nil
    end

    return player
end

local function getPlayersFromPositions(positionList)
    local players = {}

    for _, position in ipairs(positionList) do
        local player = getPlayerFromPosition(position)
        if player then
            table.insert(players, player)
        end
    end

    return players
end

local function sendMessageToPlayers(players, message)
    for _, player in ipairs(players) do
        if player and player:isPlayer() then
            player:sendTextMessage(MESSAGE_STATUS_WARNING, message)
        end
    end
end

local function mergePlayers(leftPlayers, rightPlayers)
    local players = {}

    for _, player in ipairs(leftPlayers) do
        table.insert(players, player)
    end

    for _, player in ipairs(rightPlayers) do
        table.insert(players, player)
    end

    return players
end

local function formatRemainingTime(seconds)
    if seconds <= 0 then
        return "0 seconds"
    end

    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    local secs = seconds % 60

    if hours > 0 then
        return hours .. "h " .. minutes .. "m"
    end

    if minutes > 0 then
        return minutes .. "m " .. secs .. "s"
    end

    return secs .. "s"
end

local function getCooldownInfo(player)
    local now = os.time()
    local cooldownEnd = player:getStorageValue(config.storageCooldown)

    if cooldownEnd > now then
        return true, cooldownEnd - now
    end

    return false, 0
end

local function getPlayersWithCooldown(players)
    local blockedPlayers = {}

    for _, player in ipairs(players) do
        local hasCooldown, remainingTime = getCooldownInfo(player)

        if hasCooldown then
            table.insert(blockedPlayers, {
                name = player:getName(),
                remainingTime = remainingTime
            })
        end
    end

    return blockedPlayers
end

local function buildCooldownMessage(blockedPlayers)
    local message = "Ranked PvP cannot start. Players with cooldown:"

    for _, data in ipairs(blockedPlayers) do
        message = message .. "\n" .. data.name .. " - " .. formatRemainingTime(data.remainingTime)
    end

    return message
end

local function setCooldownForPlayers(players)
    local cooldownEnd = os.time() + config.cooldownTime

    for _, player in ipairs(players) do
        player:setStorageValue(config.storageCooldown, cooldownEnd)
    end
end

local function teleportTeam(players, destination)
    for _, player in ipairs(players) do
        player:teleportTo(destination)
        destination:sendMagicEffect(CONST_ME_TELEPORT)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
    end
end

local function transformLever(item)
    local itemId = item:getId()

    if itemId == config.leverId.left then
        item:transform(config.leverId.right)
    elseif itemId == config.leverId.right then
        item:transform(config.leverId.left)
    end
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local leftPlayers = getPlayersFromPositions(config.leftPositions)
    local rightPlayers = getPlayersFromPositions(config.rightPositions)
    local allPlayers = mergePlayers(leftPlayers, rightPlayers)

    if config.requireUserOnStartTile then
        local playerPosition = player:getPosition()

        local isOnLeftSide = isPositionInList(playerPosition, config.leftPositions)
        local isOnRightSide = isPositionInList(playerPosition, config.rightPositions)

        if not isOnLeftSide and not isOnRightSide then
            player:sendTextMessage(MESSAGE_STATUS_WARNING, "You must be standing on one of the ranked PvP positions to start.")
            return true
        end
    end

    if #leftPlayers < config.minPlayersPerTeam or #rightPlayers < config.minPlayersPerTeam then
        sendMessageToPlayers(allPlayers, "Ranked PvP needs players on both sides.")
        player:sendTextMessage(MESSAGE_STATUS_WARNING, "Ranked PvP needs players on both sides.")
        return true
    end

    if #leftPlayers > config.maxPlayersPerTeam or #rightPlayers > config.maxPlayersPerTeam then
        sendMessageToPlayers(allPlayers, "Ranked PvP supports a maximum of " .. config.maxPlayersPerTeam .. " players per team.")
        return true
    end

    if #leftPlayers ~= #rightPlayers then
        local message = "Ranked PvP cannot start. Both teams need the same amount of players. Current: " .. #leftPlayers .. "x" .. #rightPlayers .. "."

        sendMessageToPlayers(allPlayers, message)
        player:sendTextMessage(MESSAGE_STATUS_WARNING, message)
        return true
    end

    local blockedPlayers = getPlayersWithCooldown(allPlayers)

    if #blockedPlayers > 0 then
        local message = buildCooldownMessage(blockedPlayers)

        sendMessageToPlayers(allPlayers, message)
        player:sendTextMessage(MESSAGE_STATUS_WARNING, message)
        return true
    end

    setCooldownForPlayers(allPlayers)

    teleportTeam(leftPlayers, config.leftTeleportPosition)
    teleportTeam(rightPlayers, config.rightTeleportPosition)

    for _, participant in ipairs(allPlayers) do
        participant:sendTextMessage(
            MESSAGE_EVENT_ADVANCE,
            "Ranked PvP started: " .. #leftPlayers .. "x" .. #rightPlayers .. ". Your 24h cooldown has been activated."
        )
    end

    transformLever(item)

    return true
end