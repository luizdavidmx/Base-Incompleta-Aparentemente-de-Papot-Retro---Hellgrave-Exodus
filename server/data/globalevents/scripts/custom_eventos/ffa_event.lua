FREE_FOR_ALL = {
    storage = 98763259,

    rookgaardTownId = 11,

    teleportDuration = 15 * 60 * 1000,

    teleportPosition = Position(32041, 31848, 6),
    waitingPosition = Position(31696, 31864, 7),
    templePosition = Position(32015, 31876, 6),

    waitingCenter = Position(31696, 31864, 7),
    waitingRange = 10,

    arenaCenter = Position(31700, 31907, 7),
    arenaRange = 30,

    teleportItemId = 28435,
    teleportActionId = 63348,

    minPlayers = 2,

    durationMinutes = 30,

    eventRunning = false,
    eventOpen = false,

    randomRewards = {
        lowChance = {
            chance = 20,
            id = 28369,
            count = 5
        },

        rewards = {
            {id = 28412, min = 1, max = 1},
            {id = 28417, min = 1, max = 1},
            {id = 28369, min = 5, max = 10},
            {id = 28284, min = 1, max = 1},
            {id = 28330, min = 1, max = 3},

            {id = 28437, min = 1, max = 3},
            {id = 28438, min = 1, max = 3},
            {id = 28441, min = 1, max = 3},
            {id = 28445, min = 1, max = 3},
            {id = 28440, min = 1, max = 3},
            {id = 28439, min = 1, max = 3},
            {id = 28447, min = 1, max = 3},
            {id = 28442, min = 1, max = 3},
            {id = 28444, min = 1, max = 3}
        }
    }
}

local teleportItem = nil
local eventId = 0

local function removeTeleport()
    if teleportItem then
        teleportItem:remove()
        teleportItem = nil
    end

    local tile = Tile(FREE_FOR_ALL.teleportPosition)

    if tile then
        local item = tile:getItemById(FREE_FOR_ALL.teleportItemId)

        if item then
            item:remove()
        end
    end
end

local function resetStorages()
    for _, player in ipairs(Game.getPlayers()) do
        if player and player:isPlayer() then
            player:setStorageValue(FREE_FOR_ALL.storage, -1)
        end
    end
end

local function getPlayersFromArea(center, range)
    local spectators = Game.getSpectators(center, false, true, range, range, range, range)
    local players = {}

    for _, creature in ipairs(spectators) do
        if creature and creature:isPlayer() then
            table.insert(players, creature)
        end
    end

    return players
end

function FREE_FOR_ALL.isInArena(player)
    if not player then
        return false
    end

    local pos = player:getPosition()
    local center = FREE_FOR_ALL.arenaCenter
    local range = FREE_FOR_ALL.arenaRange

    return pos.z == center.z
        and math.abs(pos.x - center.x) <= range
        and math.abs(pos.y - center.y) <= range
end

local function getArenaPlayers()
    return getPlayersFromArea(FREE_FOR_ALL.arenaCenter, FREE_FOR_ALL.arenaRange)
end

local function getWaitingPlayers()
    return getPlayersFromArea(FREE_FOR_ALL.waitingCenter, FREE_FOR_ALL.waitingRange)
end

local function getRewardName(itemType)
    if not itemType then
        return "unknown reward"
    end

    local name = itemType:getName()

    if not name or name == "" then
        return "unknown reward"
    end

    return name
end

local function giveEventReward(player)
    if not player or not player:isPlayer() then
        return false
    end

    local rewardId = 0
    local rewardCount = 0

    local roll = math.random(1, 100)

    if roll <= FREE_FOR_ALL.randomRewards.lowChance.chance then
        local reward = FREE_FOR_ALL.randomRewards.lowChance

        rewardId = reward.id
        rewardCount = reward.count
    else
        local rewards = FREE_FOR_ALL.randomRewards.rewards

        if not rewards or #rewards == 0 then
            player:sendTextMessage(
                MESSAGE_STATUS_WARNING,
                "Reward error: reward list is empty. Please contact an administrator."
            )

            print("[FFA] Reward failed: reward list is empty.")
            return false
        end

        local reward = rewards[math.random(#rewards)]

        if not reward then
            player:sendTextMessage(
                MESSAGE_STATUS_WARNING,
                "Reward error: invalid reward. Please contact an administrator."
            )

            print("[FFA] Reward failed: selected reward is nil.")
            return false
        end

        rewardId = reward.id
        rewardCount = math.random(reward.min, reward.max)
    end

    if not rewardId or rewardId <= 0 or not rewardCount or rewardCount <= 0 then
        player:sendTextMessage(
            MESSAGE_STATUS_WARNING,
            "Reward error: invalid reward configuration. Please contact an administrator."
        )

        print("[FFA] Reward failed for " .. player:getName() .. ": invalid reward id/count.")
        return false
    end

    local itemType = ItemType(rewardId)

    if not itemType or itemType:getId() == 0 then
        player:sendTextMessage(
            MESSAGE_STATUS_WARNING,
            "Reward error: invalid item id " .. rewardId .. ". Please contact an administrator."
        )

        print("[FFA] Reward failed for " .. player:getName() .. ": invalid item id " .. rewardId .. ".")
        return false
    end

    local item = player:addItem(rewardId, rewardCount, true)

    if not item then
        player:sendTextMessage(
            MESSAGE_STATUS_WARNING,
            "Reward error: your reward could not be delivered. Please contact an administrator."
        )

        print("[FFA] Reward failed for " .. player:getName() .. ": addItem failed. ItemId: " .. rewardId .. ", Count: " .. rewardCount .. ".")
        return false
    end

    local itemName = getRewardName(itemType)

    player:sendTextMessage(
        MESSAGE_STATUS_WARNING,
        "You received " .. rewardCount .. "x " .. itemName .. " as a reward for winning the Free for All Event!"
    )

    return true
end

local function finishEvent()
    EventJoinWindow.close("ffa")
    removeTeleport()
    resetStorages()

    FREE_FOR_ALL.eventRunning = false
    FREE_FOR_ALL.eventOpen = false
    eventId = 0
end

local function checkArena(currentEventId)
    if not FREE_FOR_ALL.eventRunning or eventId ~= currentEventId then
        return
    end

    local players = getArenaPlayers()

    if #players == 1 then
        local winner = players[1]

        broadcastMessage("The player " .. winner:getName() .. " won the Free for All Event!", MESSAGE_STATUS_WARNING)

        -- Restaura stats do vencedor antes de premiar/teleportar
        restoreOriginalStats(winner)

        local rewarded = giveEventReward(winner)

        if not rewarded then
            print("[FFA] Winner reward failed for player: " .. winner:getName() .. ".")
        end

        winner:teleportTo(FREE_FOR_ALL.templePosition)
        winner:getPosition():sendMagicEffect(CONST_ME_TELEPORT)

        finishEvent()
        return
    end

    if #players == 0 then
        broadcastMessage("Free for All finished without any winners.", MESSAGE_STATUS_WARNING)
        finishEvent()
        return
    end

    addEvent(checkArena, 5000, currentEventId)
end

function finishByTimeout(currentEventId)
    if not FREE_FOR_ALL.eventRunning or eventId ~= currentEventId then
        return
    end

    local players = getArenaPlayers()

    if #players <= 1 then
        -- checkArena já deve ter resolvido nesse caso, nada a fazer aqui
        return
    end

    broadcastMessage("[Free for All] Time is up! With more than one player remaining, there is no winner.", MESSAGE_STATUS_WARNING)

    for _, player in ipairs(players) do
        restoreOriginalStats(player)
        player:setStorageValue(FREE_FOR_ALL.storage, -1)
        player:teleportTo(FREE_FOR_ALL.templePosition)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
    end

    finishEvent()
end

local function startEvent(currentEventId)
    if FREE_FOR_ALL.eventRunning or eventId ~= currentEventId then
        return
    end

    EventJoinWindow.close("ffa")
    removeTeleport()

    local waitingPlayers = getWaitingPlayers()

    if #waitingPlayers < FREE_FOR_ALL.minPlayers then
        broadcastMessage("Free for All cancelled (less than " .. FREE_FOR_ALL.minPlayers .. " participants).", MESSAGE_STATUS_WARNING)

        for _, player in ipairs(waitingPlayers) do
            if player and player:isPlayer() then
                player:setStorageValue(FREE_FOR_ALL.storage, -1)
                player:teleportTo(FREE_FOR_ALL.templePosition)
                player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
            end
        end

        finishEvent()
        return
    end

    for _, player in ipairs(waitingPlayers) do
        if player and player:isPlayer() then
            player:setStorageValue(FREE_FOR_ALL.storage, 1)
            player:teleportTo(FREE_FOR_ALL.arenaCenter)
            player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
            applyEventStats(player)
        end
    end

    FREE_FOR_ALL.eventRunning = true
    FREE_FOR_ALL.eventOpen = false

    broadcastMessage("Free for All has started!", MESSAGE_STATUS_WARNING)
    checkArena(currentEventId)

    addEvent(finishByTimeout, FREE_FOR_ALL.durationMinutes * 60 * 1000, currentEventId)
end

EventJoinWindow.register({
    id = "ffa",
    name = "Free for All",

    canJoin = function(player)
        if not player or not player:isPlayer() then
            return false, "Invalid player."
        end

        if FREE_FOR_ALL.eventRunning then
            return false, "Free for All has already started."
        end

        if not FREE_FOR_ALL.eventOpen or not teleportItem then
            return false, "Free for All teleport is not open."
        end

        if player:getStorageValue(FREE_FOR_ALL.storage) > 0 then
            return false, "You are already inside the Free for All Event."
        end

        if player:getTown():getId() == FREE_FOR_ALL.rookgaardTownId then
            return false, "Players from Rookgaard cannot join the Free for All Event."
        end

        return true
    end,

    onJoin = function(player)
        if not player or not player:isPlayer() then
            return false
        end

        player:setStorageValue(FREE_FOR_ALL.storage, 1)
        player:teleportTo(FREE_FOR_ALL.waitingPosition)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
        player:sendTextMessage(MESSAGE_STATUS_WARNING, "You joined the Free for All waiting hall.")

        return true
    end
})

local function createTeleport()
    if FREE_FOR_ALL.eventRunning or FREE_FOR_ALL.eventOpen then
        return
    end

    removeTeleport()

    FREE_FOR_ALL.eventOpen = true
    FREE_FOR_ALL.eventRunning = false
    eventId = os.time() + math.random(1000, 999999)

    teleportItem = Game.createItem(FREE_FOR_ALL.teleportItemId, 1, FREE_FOR_ALL.teleportPosition)

    if teleportItem then
        teleportItem:setAttribute(ITEM_ATTRIBUTE_ACTIONID, FREE_FOR_ALL.teleportActionId)
    else
        FREE_FOR_ALL.eventOpen = false
        eventId = 0
        print("[FFA] Failed to create teleport.")
        return
    end

    broadcastMessage("Free for All Teleport is open, you have 15 minutes to enter the waiting hall!", MESSAGE_STATUS_WARNING)

    EventJoinWindow.open("ffa", FREE_FOR_ALL.teleportDuration / 1000)

    local totalMs = FREE_FOR_ALL.teleportDuration

    -- Aviso: faltando 10 minutos
    local delay10 = totalMs - (10 * 60 * 1000)
    if delay10 > 0 then
        addEvent(function(currentEventId)
            if FREE_FOR_ALL.eventOpen and eventId == currentEventId then
                broadcastMessage("[Free for All] The teleport will close in 10 minutes.", MESSAGE_STATUS_WARNING)
            end
        end, delay10, eventId)
    end

    -- Aviso: faltando 5 minutos
    local delay5 = totalMs - (5 * 60 * 1000)
    if delay5 > 0 then
        addEvent(function(currentEventId)
            if FREE_FOR_ALL.eventOpen and eventId == currentEventId then
                broadcastMessage("[Free for All] The teleport will close in 5 minutes.", MESSAGE_STATUS_WARNING)
            end
        end, delay5, eventId)
    end

    -- Aviso: faltando 1 minuto
    local delay1 = totalMs - (1 * 60 * 1000)
    if delay1 > 0 then
        addEvent(function(currentEventId)
            if FREE_FOR_ALL.eventOpen and eventId == currentEventId then
                broadcastMessage("[Free for All] The teleport will close in 1 minute!", MESSAGE_STATUS_WARNING)
            end
        end, delay1, eventId)
    end

    addEvent(function(currentEventId)
        if FREE_FOR_ALL.eventOpen and eventId == currentEventId then
            EventJoinWindow.close("ffa")
            removeTeleport()
            startEvent(currentEventId)
        end
    end, totalMs, eventId)
end

local allowedDays = {
    [0] = true,
    [1] = true,
    [2] = true,
    [3] = true,
    [4] = true,
    [5] = true,
    [6] = true
}

function onTime()
    local currentDay = tonumber(os.date("%w"))

    if not allowedDays[currentDay] then
        return true
    end

    if FREE_FOR_ALL.eventRunning or FREE_FOR_ALL.eventOpen then
        return true
    end

    createTeleport()

    return true
end