local CONFIG = {
    actionId = 22398,

    storageCooldown = 961811,
    cooldownTime = 1 * 60 * 60,

    minPlayersPerTeam = 1,
    maxPlayersPerTeam = 20,

    modal = {
        main = 961812,
        lockSeconds = 60
    },

    leverId = {
        left = 9825,
        right = 9826
    },

    arenas = {
        {
            name = "Thais Arena",
            leftTeleportPosition = Position(31745, 32371, 6),
            rightTeleportPosition = Position(31763, 32371, 6)
        },
        {
            name = "Rookguard Arena",
            leftTeleportPosition = Position(31969, 32352, 5),
            rightTeleportPosition = Position(31971, 32359, 5)
        }
    },

    leftPositions = {
        Position(31740, 32352, 7),
        Position(31739, 32352, 7),
        Position(31738, 32352, 7),
        Position(31737, 32352, 7),
        Position(31736, 32352, 7),
        Position(31735, 32352, 7),
        Position(31734, 32352, 7),
        Position(31733, 32352, 7),
        Position(31732, 32352, 7),
        Position(31731, 32352, 7),
        Position(31730, 32352, 7),
        Position(31729, 32352, 7),
        Position(31728, 32352, 7),
        Position(31727, 32352, 7),
        Position(31726, 32352, 7),
        Position(31725, 32352, 7),
        Position(31724, 32352, 7),
        Position(31723, 32352, 7),
        Position(31722, 32352, 7),
        Position(31721, 32352, 7)
    },

    rightPositions = {
        Position(31742, 32352, 7),
        Position(31743, 32352, 7),
        Position(31744, 32352, 7),
        Position(31745, 32352, 7),
        Position(31746, 32352, 7),
        Position(31747, 32352, 7),
        Position(31748, 32352, 7),
        Position(31749, 32352, 7),
        Position(31750, 32352, 7),
        Position(31751, 32352, 7),
        Position(31752, 32352, 7),
        Position(31753, 32352, 7),
        Position(31754, 32352, 7),
        Position(31755, 32352, 7),
        Position(31756, 32352, 7),
        Position(31757, 32352, 7),
        Position(31758, 32352, 7),
        Position(31759, 32352, 7),
        Position(31760, 32352, 7),
        Position(31761, 32352, 7)
    }
}

local playerChoices = {}

local modalLock = {
    playerId = nil,
    playerName = nil,
    expiresAt = 0
}

local function sendMessage(player, message)
    if player then
        player:sendTextMessage(MESSAGE_STATUS_WARNING, message)
    end
end

local function sendGreenMessage(player, message)
    if player then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, message)
    end
end

local function samePosition(pos1, pos2)
    return pos1 and pos2 and pos1.x == pos2.x and pos1.y == pos2.y and pos1.z == pos2.z
end

local function isFirstStartPosition(player)
    local playerPosition = player:getPosition()

    return samePosition(playerPosition, CONFIG.leftPositions[1])
        or samePosition(playerPosition, CONFIG.rightPositions[1])
end

local function clearExpiredModalLock()
    if modalLock.playerId and modalLock.expiresAt <= os.time() then
        modalLock.playerId = nil
        modalLock.playerName = nil
        modalLock.expiresAt = 0
    end
end

local function hasActiveModalLock()
    clearExpiredModalLock()
    return modalLock.playerId ~= nil
end

local function setModalLock(player)
    modalLock.playerId = player:getId()
    modalLock.playerName = player:getName()
    modalLock.expiresAt = os.time() + CONFIG.modal.lockSeconds
end

local function clearModalLock(player)
    if not player then
        modalLock.playerId = nil
        modalLock.playerName = nil
        modalLock.expiresAt = 0
        return
    end

    if modalLock.playerId == player:getId() then
        modalLock.playerId = nil
        modalLock.playerName = nil
        modalLock.expiresAt = 0
    end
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

local function sendMessageToPlayers(players, message)
    for _, player in ipairs(players) do
        sendMessage(player, message)
    end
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
    local cooldownEnd = player:getStorageValue(CONFIG.storageCooldown)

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
    local cooldownEnd = os.time() + CONFIG.cooldownTime

    for _, player in ipairs(players) do
        player:setStorageValue(CONFIG.storageCooldown, cooldownEnd)
    end
end

local function teleportTeam(players, destination)
    for _, player in ipairs(players) do
        local fromPosition = player:getPosition()

        player:teleportTo(destination)

        fromPosition:sendMagicEffect(CONST_ME_TELEPORT)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)

        applyEventStats(player)
    end
end

local function transformLever(item)
    local itemId = item:getId()

    if itemId == CONFIG.leverId.left then
        item:transform(CONFIG.leverId.right)
    elseif itemId == CONFIG.leverId.right then
        item:transform(CONFIG.leverId.left)
    end
end

local function getCurrentParticipants()
    local leftPlayers = getPlayersFromPositions(CONFIG.leftPositions)
    local rightPlayers = getPlayersFromPositions(CONFIG.rightPositions)
    local allPlayers = mergePlayers(leftPlayers, rightPlayers)

    return leftPlayers, rightPlayers, allPlayers
end

local function validateParticipants(player, leftPlayers, rightPlayers, allPlayers)
    if not isFirstStartPosition(player) then
        sendMessage(player, "Only the player standing on the first SQM of one team can choose the arena.")
        return false
    end

    if #leftPlayers < CONFIG.minPlayersPerTeam or #rightPlayers < CONFIG.minPlayersPerTeam then
        sendMessageToPlayers(allPlayers, "Ranked PvP needs players on both sides.")
        sendMessage(player, "Ranked PvP needs players on both sides.")
        return false
    end

    if #leftPlayers > CONFIG.maxPlayersPerTeam or #rightPlayers > CONFIG.maxPlayersPerTeam then
        local message = "Ranked PvP supports a maximum of " .. CONFIG.maxPlayersPerTeam .. " players per team."

        sendMessageToPlayers(allPlayers, message)
        sendMessage(player, message)
        return false
    end

    if #leftPlayers ~= #rightPlayers then
        local message = "Ranked PvP cannot start. Both teams need the same amount of players. Current: " .. #leftPlayers .. "x" .. #rightPlayers .. "."

        sendMessageToPlayers(allPlayers, message)
        sendMessage(player, message)
        return false
    end

    local blockedPlayers = getPlayersWithCooldown(allPlayers)

    if #blockedPlayers > 0 then
        local message = buildCooldownMessage(blockedPlayers)

        sendMessageToPlayers(allPlayers, message)
        sendMessage(player, message)
        return false
    end

    return true
end

local function openArenaModal(player)
    local modal = ModalWindow(CONFIG.modal.main, "Ranked PvP", "Choose the arena:")

    playerChoices[player:getId()] = {}

    for index, arena in ipairs(CONFIG.arenas) do
        playerChoices[player:getId()][index] = index
        modal:addChoice(index, arena.name)
    end

    modal:addButton(1, "Start")
    modal:addButton(2, "Cancel")
    modal:setDefaultEnterButton(1)
    modal:setDefaultEscapeButton(2)
    modal:sendToPlayer(player)
end

local rankedPvPAction = Action()

function rankedPvPAction.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if item:getId() ~= CONFIG.leverId.left and item:getId() ~= CONFIG.leverId.right then
        return false
    end

    if not isFirstStartPosition(player) then
        sendMessage(player, "Only the player standing on the first SQM of one team can choose the arena.")
        return true
    end

    if hasActiveModalLock() and modalLock.playerId ~= player:getId() then
        sendMessage(player, modalLock.playerName .. " is already choosing the Ranked PvP arena.")
        return true
    end

    local leftPlayers, rightPlayers, allPlayers = getCurrentParticipants()

    if not validateParticipants(player, leftPlayers, rightPlayers, allPlayers) then
        return true
    end

    setModalLock(player)
    openArenaModal(player)

    return true
end

rankedPvPAction:aid(CONFIG.actionId)
rankedPvPAction:register()

local rankedPvPModal = CreatureEvent("RankedPvPModal")

function rankedPvPModal.onModalWindow(player, modalId, buttonId, choiceId)
    if modalId ~= CONFIG.modal.main then
        return false
    end

    local playerId = player:getId()
    local choices = playerChoices[playerId]

    if buttonId ~= 1 then
        playerChoices[playerId] = nil
        clearModalLock(player)
        sendMessage(player, "Ranked PvP arena selection cancelled.")
        return true
    end

    local selectedArenaIndex = choices and choices[choiceId]
    local selectedArena = selectedArenaIndex and CONFIG.arenas[selectedArenaIndex]

    if not selectedArena then
        playerChoices[playerId] = nil
        clearModalLock(player)
        sendMessage(player, "Invalid arena choice.")
        return true
    end

    local leftPlayers, rightPlayers, allPlayers = getCurrentParticipants()

    if not validateParticipants(player, leftPlayers, rightPlayers, allPlayers) then
        playerChoices[playerId] = nil
        clearModalLock(player)
        return true
    end

    setCooldownForPlayers(allPlayers)

    teleportTeam(leftPlayers, selectedArena.leftTeleportPosition)
    teleportTeam(rightPlayers, selectedArena.rightTeleportPosition)

    for _, participant in ipairs(allPlayers) do
        sendGreenMessage(
            participant,
            "Ranked PvP started in " .. selectedArena.name .. ": " .. #leftPlayers .. "x" .. #rightPlayers .. ". Your 24h cooldown has been activated."
        )
    end

    playerChoices[playerId] = nil
    clearModalLock(player)

    return true
end

rankedPvPModal:register()