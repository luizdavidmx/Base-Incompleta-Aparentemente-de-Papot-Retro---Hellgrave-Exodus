BOMBZONE = {
    teleportTimeClose = 5,
    eventTimeTotal = 30,

    cycleInterval = 1500,
    warningTime = 1000,

    warningEffect = 262,
    explosionEffect = 281,

    positionTeleportOpen = Position(32041, 31848, 6),
    positionEnterEvent = Position(31748, 31482, 7),
    positionExit = Position(32015, 31876, 6),

    storage = 8569751,
    actionId = 63378,

    floorId = 670,

    levelMin = 8,
    minPlayers = 5,
    maxPlayers = 200,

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
    },

    players = {},
    warnedFloors = {},

    roundCount = 0,
    running = false,
    eventOpen = false,
    eventId = 0,

    messages = {
        prefix = "[BombZone] ",
        messageStart = "The event will start now with %d participants! Good luck!",
        messageNoStart = "The event was not started due to lack of participants!",
        messageTime = "The event has ended because it exceeded the time limit!",
        messageOpen = "The event is now open, you have %d minute(s) to enter the event portal located in the My Project Hall!",
        messageWait = "The teleport to the event is open, you have %d minute(s) to enter!",
        messageFinish = "The event has ended and the winner is %s! Congratulations!",
        messageWinner = "You received your event reward for first place!",
        messageEnter = "You entered the event. Good luck!",
        messageLevel = "You must be level %d or higher to enter the event.",
        messageStealth = "You cannot enter the event with a stealth ring.",
        messageIp = "You already have another player inside the event.",
        messageMax = "The event has already reached the maximum number of participants.",
        messageEliminated = "You were eliminated from the event because you were hit by the floor explosion."
    },

    positionEvent = {
        firstTile = {x = 31728, y = 31473, z = 7},
        tilesX = 43,
        tilesY = 21
    }
}

function BOMBZONE:insertPlayer(playerId)
    self.players[playerId] = true
end

function BOMBZONE:removePlayer(playerId)
    self.players[playerId] = nil
end

function BOMBZONE:positionKey(position)
    return position.x .. ":" .. position.y .. ":" .. position.z
end

function BOMBZONE:resetPlayer(player)
    if not player then
        return
    end

    player:setStorageValue(self.storage, 0)
    player:setStorageValue(STORAGEVALUE_EVENTS, 0)
end

function BOMBZONE:isPlayerInEvent(player)
    if not player then
        return false
    end

    return self.players[player:getId()] ~= nil and player:getStorageValue(self.storage) > 0
end

function BOMBZONE:getAlivePlayers()
    local list = {}

    for playerId in pairs(self.players) do
        local player = Player(playerId)

        if player and player:getStorageValue(self.storage) > 0 then
            table.insert(list, player)
        else
            self.players[playerId] = nil
        end
    end

    return list
end

function BOMBZONE:totalPlayers()
    return #self:getAlivePlayers()
end

function BOMBZONE:getExplosionAmount()
    return 150 + (self.roundCount * 10)
end

function BOMBZONE:getCycleDelay()
    local delay = self.cycleInterval - self.warningTime

    if delay < 100 then
        delay = 100
    end

    return delay
end

function BOMBZONE:isInsideEventArea(position)
    local fromPos = self.positionEvent.firstTile
    local toPos = {
        x = fromPos.x + self.positionEvent.tilesX - 1,
        y = fromPos.y + self.positionEvent.tilesY - 1,
        z = fromPos.z
    }

    return position.x >= fromPos.x and position.x <= toPos.x
        and position.y >= fromPos.y and position.y <= toPos.y
        and position.z == fromPos.z
end

function BOMBZONE:hasPlayerWithSameIp(player)
    if not player or not player.getIp then
        return false
    end

    local playerIp = player:getIp()

    if not playerIp or playerIp == 0 then
        return false
    end

    for playerId in pairs(self.players) do
        local eventPlayer = Player(playerId)

        if eventPlayer and eventPlayer:getId() ~= player:getId() and eventPlayer.getIp and eventPlayer:getIp() == playerIp then
            return true
        end
    end

    return false
end

function BOMBZONE:removeTeleport()
    local tile = Tile(self.positionTeleportOpen)

    if not tile then
        return
    end

    local teleportItem = tile:getItemById(28435)

    if teleportItem then
        teleportItem:remove()
    end
end

function BOMBZONE:canJoin(player)
    if not player or not player:isPlayer() then
        return false, "Invalid player."
    end

    if self.running then
        return false, "BombZone has already started."
    end

    if not self.eventOpen then
        return false, "BombZone is not open."
    end

    if self:isPlayerInEvent(player) then
        return false, "You are already inside BombZone."
    end

    if player:getStorageValue(STORAGEVALUE_EVENTS) > 0 or player:getStorageValue(self.storage) > 0 then
        return false, "You are already in an event."
    end

    if player:getLevel() < self.levelMin then
        return false, self.messages.messageLevel:format(self.levelMin)
    end

    local STEALTH_RING = 2165

    if player:getItemCount(STEALTH_RING) >= 1 then
        return false, self.messages.messageStealth
    end

    local ring = player:getSlotItem(CONST_SLOT_RING)

    if ring and ring:getId() == STEALTH_RING then
        return false, self.messages.messageStealth
    end

    if self:hasPlayerWithSameIp(player) then
        return false, self.messages.messageIp
    end

    if self:totalPlayers() >= self.maxPlayers then
        return false, self.messages.messageMax
    end

    return true
end

function BOMBZONE:joinPlayer(player)
    local allowed, message = self:canJoin(player)

    if not allowed then
        if player then
            player:sendCancelMessage(message or "You cannot join BombZone right now.")
        end

        return false, message
    end

    self:insertPlayer(player:getId())

    player:setStorageValue(self.storage, 1)
    player:setStorageValue(STORAGEVALUE_EVENTS, 1)

    player:teleportTo(self.positionEnterEvent)
    player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, self.messages.prefix .. self.messages.messageEnter)

    return true
end

EventJoinWindow.register({
    id = "bombzone",
    name = "BombZone",

    canJoin = function(player)
        return BOMBZONE:canJoin(player)
    end,

    onJoin = function(player)
        return BOMBZONE:joinPlayer(player)
    end
})

function BOMBZONE:eliminatePlayer(player, sendMessage)
    if not player then
        return
    end

    self:resetPlayer(player)
    self:removePlayer(player:getId())

    if sendMessage then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, self.messages.prefix .. self.messages.messageEliminated)
    end

    player:getPosition():sendMagicEffect(CONST_ME_FIREAREA)
    player:teleportTo(self.positionExit)
    player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
end

function BOMBZONE:clearWarnedFloors()
    for key in pairs(self.warnedFloors) do
        self.warnedFloors[key] = nil
    end
end

function BOMBZONE:removePlayers()
    EventJoinWindow.close("bombzone")
    self:removeTeleport()

    for playerId in pairs(self.players) do
        local player = Player(playerId)

        if player then
            self:resetPlayer(player)
            player:teleportTo(self.positionExit)
            player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
        end

        self.players[playerId] = nil
    end

    self:clearWarnedFloors()
    self.running = false
    self.eventOpen = false
    self.eventId = 0
    self.roundCount = 0
end

function BOMBZONE:getRewardName(itemType)
    if not itemType then
        return "unknown reward"
    end

    local name = itemType:getName()

    if not name or name == "" then
        return "unknown reward"
    end

    return name
end

function BOMBZONE:rewardWinner(player)
    if not player or not player:isPlayer() then
        return false
    end

    local rewardId = 0
    local rewardCount = 0

    local roll = math.random(1, 100)

    if roll <= self.randomRewards.lowChance.chance then
        local reward = self.randomRewards.lowChance

        rewardId = reward.id
        rewardCount = reward.count
    else
        local rewards = self.randomRewards.rewards

        if not rewards or #rewards == 0 then
            player:sendTextMessage(
                MESSAGE_EVENT_ADVANCE,
                self.messages.prefix .. "Reward error: reward list is empty. Please contact an administrator."
            )

            print("[BombZone] Reward failed: reward list is empty.")
            return false
        end

        local reward = rewards[math.random(#rewards)]

        rewardId = reward.id
        rewardCount = math.random(reward.min, reward.max)
    end

    if not rewardId or rewardId <= 0 or not rewardCount or rewardCount <= 0 then
        player:sendTextMessage(
            MESSAGE_EVENT_ADVANCE,
            self.messages.prefix .. "Reward error: invalid reward configuration. Please contact an administrator."
        )

        print("[BombZone] Reward failed for " .. player:getName() .. ": invalid reward id/count.")
        return false
    end

    local itemType = ItemType(rewardId)

    if not itemType or itemType:getId() == 0 then
        player:sendTextMessage(
            MESSAGE_EVENT_ADVANCE,
            self.messages.prefix .. "Reward error: invalid item id " .. rewardId .. ". Please contact an administrator."
        )

        print("[BombZone] Reward failed for " .. player:getName() .. ": invalid item id " .. rewardId .. ".")
        return false
    end

    local item = player:addItem(rewardId, rewardCount, true)

    if not item then
        player:sendTextMessage(
            MESSAGE_EVENT_ADVANCE,
            self.messages.prefix .. "Reward error: your reward could not be delivered. Please contact an administrator."
        )

        print("[BombZone] Reward failed for " .. player:getName() .. ": addItem failed. ItemId: " .. rewardId .. ", Count: " .. rewardCount .. ".")
        return false
    end

    local itemName = self:getRewardName(itemType)

    player:sendTextMessage(
        MESSAGE_EVENT_ADVANCE,
        self.messages.prefix .. "You received " .. rewardCount .. "x " .. itemName .. " as a reward for first place!"
    )

    return true
end

function BOMBZONE:finishByWinner()
    EventJoinWindow.close("bombzone")
    self:removeTeleport()

    local alivePlayers = self:getAlivePlayers()

    if #alivePlayers == 1 then
        local player = alivePlayers[1]
        local rewarded = self:rewardWinner(player)

        if not rewarded then
            print("[BombZone] Winner reward failed for player: " .. player:getName() .. ".")
        end

        Game.broadcastMessage(
            self.messages.prefix .. self.messages.messageFinish:format(player:getName()),
            MESSAGE_STATUS_WARNING
        )

        self:resetPlayer(player)
        self:removePlayer(player:getId())
        player:teleportTo(self.positionExit)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
    else
        self:removePlayers()
        return
    end

    self:clearWarnedFloors()
    self.running = false
    self.eventOpen = false
    self.eventId = 0
    self.roundCount = 0
end

function BOMBZONE:getAvailableFloorPositions()
    local positions = {}
    local fromPos = self.positionEvent.firstTile
    local toPosX = fromPos.x + self.positionEvent.tilesX - 1
    local toPosY = fromPos.y + self.positionEvent.tilesY - 1

    for x = fromPos.x, toPosX do
        for y = fromPos.y, toPosY do
            local pos = Position(x, y, fromPos.z)
            local key = self:positionKey(pos)
            local tile = Tile(pos)

            if tile and not self.warnedFloors[key] then
                local ground = tile:getGround()

                if ground and ground:getId() == self.floorId then
                    table.insert(positions, pos)
                end
            end
        end
    end

    return positions
end

function BOMBZONE:explodeMarkedFloors(positions)
    if not self.running then
        return
    end

    for i = 1, #positions do
        local position = positions[i]
        local key = self:positionKey(position)

        if self.warnedFloors[key] then
            self.warnedFloors[key] = nil

            position:sendMagicEffect(self.explosionEffect)

            local tile = Tile(position)

            if tile then
                local creatures = tile:getCreatures()

                if creatures then
                    for j = 1, #creatures do
                        local creature = creatures[j]

                        if creature and creature:isPlayer() and self:isPlayerInEvent(creature) then
                            self:eliminatePlayer(creature, true)
                        end
                    end
                end
            end
        end
    end

    local totalPlayers = self:totalPlayers()

    if totalPlayers <= 0 then
        self:removePlayers()
        return
    end

    if totalPlayers == 1 then
        self:finishByWinner()
        return
    end

    if self.running then
        addEvent(function(eventId)
            if BOMBZONE.running and BOMBZONE.eventId == eventId then
                BOMBZONE:startExplosionCycle()
            end
        end, self:getCycleDelay(), self.eventId)
    end
end

function BOMBZONE:startExplosionCycle()
    if not self.running then
        return
    end

    local totalPlayers = self:totalPlayers()

    if totalPlayers <= 0 then
        self:removePlayers()
        return
    end

    if totalPlayers == 1 then
        self:finishByWinner()
        return
    end

    local availablePositions = self:getAvailableFloorPositions()

    if #availablePositions == 0 then
        Game.broadcastMessage(
            self.messages.prefix .. "The event has ended because there are no valid explosion floors.",
            MESSAGE_STATUS_WARNING
        )

        self:removePlayers()
        return
    end

    local explosionAmount = self:getExplosionAmount()

    if explosionAmount > #availablePositions then
        explosionAmount = #availablePositions
    end

    local selectedPositions = {}

    for i = 1, explosionAmount do
        if #availablePositions == 0 then
            break
        end

        local randomIndex = math.random(1, #availablePositions)
        local randomPosition = availablePositions[randomIndex]

        table.insert(selectedPositions, Position(randomPosition.x, randomPosition.y, randomPosition.z))
        table.remove(availablePositions, randomIndex)
    end

    for i = 1, #selectedPositions do
        local position = selectedPositions[i]
        local key = self:positionKey(position)

        self.warnedFloors[key] = {
            position = Position(position.x, position.y, position.z)
        }

        position:sendMagicEffect(self.warningEffect)
    end

    self.roundCount = self.roundCount + 1

    addEvent(function(eventId, positions)
        if BOMBZONE.running and BOMBZONE.eventId == eventId then
            BOMBZONE:explodeMarkedFloors(positions)
        end
    end, self.warningTime, self.eventId, selectedPositions)
end

function BOMBZONE:startEvent()
    EventJoinWindow.close("bombzone")
    self:removeTeleport()

    local totalPlayers = self:totalPlayers()

    if totalPlayers < self.minPlayers then
        Game.broadcastMessage(self.messages.prefix .. self.messages.messageNoStart, MESSAGE_STATUS_WARNING)
        self:removePlayers()
        return
    end

    self.running = true
    self.eventOpen = false
    self.warnedFloors = {}
    self.roundCount = 0
    self.eventId = os.time() + math.random(1000, 999999)

    Game.broadcastMessage(
        self.messages.prefix .. self.messages.messageStart:format(totalPlayers),
        MESSAGE_STATUS_WARNING
    )

    addEvent(function(eventId)
        if BOMBZONE.running and BOMBZONE.eventId == eventId then
            BOMBZONE:startExplosionCycle()
        end
    end, 1000, self.eventId)

    addEvent(function(eventId)
        if BOMBZONE.running and BOMBZONE.eventId == eventId then
            Game.broadcastMessage(BOMBZONE.messages.prefix .. BOMBZONE.messages.messageTime, MESSAGE_STATUS_WARNING)
            BOMBZONE:removePlayers()
        end
    end, self.eventTimeTotal * 60 * 1000, self.eventId)
end

function BOMBZONE:teleportCheck()
    if self.running or self.eventOpen then
        return
    end

    self.players = {}
    self.warnedFloors = {}
    self.roundCount = 0
    self.eventId = 0
    self.eventOpen = true
    self.running = false

    self:removeTeleport()

    Game.broadcastMessage(
        self.messages.prefix .. self.messages.messageOpen:format(self.teleportTimeClose),
        MESSAGE_STATUS_WARNING
    )

    if self.teleportTimeClose > 2 then
        addEvent(
            Game.broadcastMessage,
            (self.teleportTimeClose - 2) * 60 * 1000,
            self.messages.prefix .. self.messages.messageWait:format(2),
            MESSAGE_STATUS_WARNING
        )
    end

    if self.teleportTimeClose > 1 then
        addEvent(
            Game.broadcastMessage,
            (self.teleportTimeClose - 1) * 60 * 1000,
            self.messages.prefix .. self.messages.messageWait:format(1),
            MESSAGE_STATUS_WARNING
        )
    end

    local teleport = Game.createItem(28435, 1, self.positionTeleportOpen)

    if teleport then
        teleport:setActionId(self.actionId)
    end

    EventJoinWindow.open("bombzone", self.teleportTimeClose * 60)

    addEvent(function()
        EventJoinWindow.close("bombzone")
        BOMBZONE:removeTeleport()
        BOMBZONE:startEvent()
    end, self.teleportTimeClose * 60 * 1000)
end