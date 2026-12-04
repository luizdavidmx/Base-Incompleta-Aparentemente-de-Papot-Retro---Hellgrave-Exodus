local config = {
    actionId = 18563,

    lever = {
        left = 9825,
        right = 9826
    },

    playItem = {
        itemId = 28057,
        count = 1
    },

    rouletteOptions = {
        rareItemChance_broadcastThreshold = 200,
        ignoredItems = {18007, 18008},

        winEffects = {84, 223, 223, 223, 223},
        effectDelay = 201,

        spinTime = {min = 6, max = 8},
        spinSlowdownRamping = 2,

        rouletteStorage = 48650,

        playerSpinStorage = 48651,

        globalMediumCounterStorage = 48652,
        globalMediumNextStorage = 48653,

        globalHighCounterStorage = 48654,
        globalHighNextStorage = 48655
    },

    prizePool = {
        {itemId = 28330, count = {1, 1}, chance = 1500},
        {itemId = 10511, count = {1, 1}, chance = 1500},
        {itemId = 28437, count = {1, 1}, chance = 1500},
        {itemId = 28438, count = {1, 1}, chance = 1500},
        {itemId = 28441, count = {1, 1}, chance = 1500},
        {itemId = 28440, count = {1, 1}, chance = 1500},
        {itemId = 28326, count = {1, 1}, chance = 1500},
        {itemId = 28410, count = {1, 1}, chance = 1500},
        {itemId = 28057, count = {1, 1}, chance = 1500},
        {itemId = 28160, count = {1, 25}, chance = 1000},
        {itemId = 28423, count = {1, 1}, chance = 1000},
        {itemId = 2173, count = {1, 1}, chance = 1000},
        {itemId = 28161, count = {1, 1}, chance = 500},
        {itemId = 28162, count = {1, 1}, chance = 500},
        {itemId = 28163, count = {1, 1}, chance = 500},
        {itemId = 28160, count = {10, 35}, chance = 500},
        {itemId = 28412, count = {1, 1}, chance = 500},
        {itemId = 28324, count = {1, 1}, chance = 500},
        {itemId = 28164, count = {1, 1}, chance = 500},
        {itemId = 28160, count = {15, 40}, chance = 200},
        {itemId = 28386, count = {1, 1}, chance = 100},
        {itemId = 28407, count = {25, 50}, chance = 100},
        {itemId = 28407, count = {50, 100}, chance = 10}
    },

    playerGuaranteedPools = {
        [2] = {
            {itemId = 28057, count = {1, 1}},
            {itemId = 28164, count = {1, 1}},
            {itemId = 2173, count = {1, 1}},
            {itemId = 28412, count = {1, 1}}
        },

        [4] = {
            {itemId = 28057, count = {1, 1}},
            {itemId = 28164, count = {1, 1}},
            {itemId = 2173, count = {1, 1}},
            {itemId = 28161, count = {1, 1}},
            {itemId = 28162, count = {1, 1}},
            {itemId = 28163, count = {1, 1}},
            {itemId = 28412, count = {1, 1}}
        },

        [7] = {
            {itemId = 28164, count = {1, 1}},
            {itemId = 2173, count = {1, 1}},
            {itemId = 28161, count = {1, 1}},
            {itemId = 28162, count = {1, 1}},
            {itemId = 28163, count = {1, 1}},
            {itemId = 28412, count = {1, 1}},
            {itemId = 28164, count = {1, 1}},
            {itemId = 28324, count = {1, 1}}
        },

        [10] = {
            {itemId = 28164, count = {1, 1}},
            {itemId = 2173, count = {1, 1}},
            {itemId = 28161, count = {1, 1}},
            {itemId = 28162, count = {1, 1}},
            {itemId = 28163, count = {1, 1}},
            {itemId = 28412, count = {1, 1}},
            {itemId = 28164, count = {1, 1}},
            {itemId = 28407, count = {5, 15}},
            {itemId = 28324, count = {1, 1}}
        },

        [11] = {
            {itemId = 28412, count = {1, 1}},
            {itemId = 28164, count = {1, 1}},
            {itemId = 28407, count = {5, 15}},
            {itemId = 28324, count = {1, 1}},
            {itemId = 28386, count = {1, 1}}
        },

        [14] = {
            {itemId = 2173, count = {1, 1}},
            {itemId = 28161, count = {1, 1}},
            {itemId = 28162, count = {1, 1}},
            {itemId = 28163, count = {1, 1}},
            {itemId = 28412, count = {1, 1}},
            {itemId = 28164, count = {1, 1}},
            {itemId = 28407, count = {5, 15}},
            {itemId = 28324, count = {1, 1}},
            {itemId = 28386, count = {1, 1}},
            {itemId = 28407, count = {25, 50}}
        },

        [17] = {
            {itemId = 28386, count = {1, 1}},
            {itemId = 28407, count = {25, 50}}
        },

        [20] = {
            {itemId = 28164, count = {1, 1}},
            {itemId = 28407, count = {5, 15}},
            {itemId = 28324, count = {1, 1}},
            {itemId = 28386, count = {1, 1}},
            {itemId = 28407, count = {25, 50}},
            {itemId = 28407, count = {50, 100}}
        }
    },

    globalGuaranteed = {
        medium = {
            minSpins = 35,
            maxSpins = 50,
            pool = {
                {itemId = 28407, count = {25, 50}},
                {itemId = 28407, count = {50, 100}}
            }
        },

        high = {
            minSpins = 70,
            maxSpins = 90,
            pool = {
                {itemId = 28407, count = {50, 100}}
            }
        }
    },

    roulettePositions = {
        Position(31988, 31842, 5),
        Position(31989, 31842, 5),
        Position(31990, 31842, 5),
        Position(31991, 31842, 5),
        Position(31992, 31842, 5),
        Position(31993, 31842, 5),
        Position(31994, 31842, 5)
    },

    rewardPosition = Position(31991, 31842, 5)
}

local chancedItems = {}
local rouletteItemIds = {}

local function registerRouletteItemId(itemId)
    rouletteItemIds[itemId] = true
end

for _, reward in pairs(config.prizePool) do
    registerRouletteItemId(reward.itemId)
end

for _, pool in pairs(config.playerGuaranteedPools) do
    for _, reward in pairs(pool) do
        registerRouletteItemId(reward.itemId)
    end
end

for _, reward in pairs(config.globalGuaranteed.medium.pool) do
    registerRouletteItemId(reward.itemId)
end

for _, reward in pairs(config.globalGuaranteed.high.pool) do
    registerRouletteItemId(reward.itemId)
end

local function getRewardPositionIndex()
    for i = 1, #config.roulettePositions do
        local position = config.roulettePositions[i]

        if position.x == config.rewardPosition.x and position.y == config.rewardPosition.y and position.z == config.rewardPosition.z then
            return i
        end
    end

    return 4
end

local rewardPositionIndex = getRewardPositionIndex()

local function isIgnoredItemId(itemId)
    return table.contains(config.rouletteOptions.ignoredItems, itemId)
end

local function isRouletteItem(item, tile)
    if not item then
        return false
    end

    local itemId = item:getId()

    if isIgnoredItemId(itemId) then
        return false
    end

    if tile then
        local ground = tile:getGround()
        if ground and itemId == ground:getId() then
            return false
        end
    end

    return rouletteItemIds[itemId] == true
end

local function getTopRouletteItem(tile)
    if not tile then
        return nil
    end

    local item = tile:getTopVisibleThing()

    if isRouletteItem(item, tile) then
        return item
    end

    return nil
end

local function getGameStorageValue(key, defaultValue)
    local value = Game.getStorageValue(key)
    if value == nil or value < 0 then
        return defaultValue
    end

    return value
end

local function resetLever(position)
    local tile = Tile(position)
    if not tile then
        return
    end

    local lever = tile:getItemById(config.lever.right)
    if lever then
        lever:transform(config.lever.left)
    end
end

local function createRewardFromEntry(entry)
    return {
        itemId = entry.itemId,
        count = math.random(entry.count[1], entry.count[2])
    }
end

local function getRandomRewardFromPool(pool)
    local entry = pool[math.random(#pool)]
    return createRewardFromEntry(entry)
end

local function chanceNewReward()
    local rewardTable = {}

    while #rewardTable < 1 do
        for i = 1, #config.prizePool do
            if config.prizePool[i].chance >= math.random(10000) then
                rewardTable[#rewardTable + 1] = i
            end
        end
    end

    local rand = math.random(#rewardTable)
    local reward = config.prizePool[rewardTable[rand]]

    chancedItems[#chancedItems + 1] = reward.chance

    return createRewardFromEntry(reward)
end

local function getPlayerSpinReward(player)
    local storage = config.rouletteOptions.playerSpinStorage

    local spinCount = player:getStorageValue(storage)
    if spinCount < 0 then
        spinCount = 0
    end

    spinCount = spinCount + 1
    player:setStorageValue(storage, spinCount)

    local pool = config.playerGuaranteedPools[spinCount]
    if pool then
        return getRandomRewardFromPool(pool), spinCount
    end

    return nil, spinCount
end

local function getGlobalGuaranteedReward()
    local options = config.rouletteOptions

    local mediumCounter = getGameStorageValue(options.globalMediumCounterStorage, 0)
    local mediumNext = getGameStorageValue(options.globalMediumNextStorage, 0)

    local highCounter = getGameStorageValue(options.globalHighCounterStorage, 0)
    local highNext = getGameStorageValue(options.globalHighNextStorage, 0)

    if mediumNext <= 0 then
        mediumNext = math.random(config.globalGuaranteed.medium.minSpins, config.globalGuaranteed.medium.maxSpins)
        Game.setStorageValue(options.globalMediumNextStorage, mediumNext)
    end

    if highNext <= 0 then
        highNext = math.random(config.globalGuaranteed.high.minSpins, config.globalGuaranteed.high.maxSpins)
        Game.setStorageValue(options.globalHighNextStorage, highNext)
    end

    mediumCounter = mediumCounter + 1
    highCounter = highCounter + 1

    if highCounter >= highNext then
        Game.setStorageValue(options.globalHighCounterStorage, 0)
        Game.setStorageValue(
            options.globalHighNextStorage,
            math.random(config.globalGuaranteed.high.minSpins, config.globalGuaranteed.high.maxSpins)
        )

        Game.setStorageValue(options.globalMediumCounterStorage, 0)
        Game.setStorageValue(
            options.globalMediumNextStorage,
            math.random(config.globalGuaranteed.medium.minSpins, config.globalGuaranteed.medium.maxSpins)
        )

        return getRandomRewardFromPool(config.globalGuaranteed.high.pool), "high"
    end

    if mediumCounter >= mediumNext then
        Game.setStorageValue(options.globalMediumCounterStorage, 0)
        Game.setStorageValue(
            options.globalMediumNextStorage,
            math.random(config.globalGuaranteed.medium.minSpins, config.globalGuaranteed.medium.maxSpins)
        )

        Game.setStorageValue(options.globalHighCounterStorage, highCounter)

        return getRandomRewardFromPool(config.globalGuaranteed.medium.pool), "medium"
    end

    Game.setStorageValue(options.globalMediumCounterStorage, mediumCounter)
    Game.setStorageValue(options.globalHighCounterStorage, highCounter)

    return nil, nil
end

local function getFinalReward(player)
    local playerReward = getPlayerSpinReward(player)
    local globalReward = getGlobalGuaranteedReward()

    if globalReward then
        return globalReward
    end

    if playerReward then
        return playerReward
    end

    return chanceNewReward()
end

local function getRouletteItemInfo(item)
    if not item then
        return nil
    end

    local itemId = item:getId()
    local count = item:getCount()

    local info = {
        itemId = itemId,
        count = count
    }

    if ItemType(itemId):hasShowCharges() then
        info.count = item:getCharges()
    end

    return info
end

local function createRouletteItem(position, newItemInfo)
    if not newItemInfo then
        return
    end

    if ItemType(newItemInfo.itemId):hasShowCharges() then
        local item = Game.createItem(newItemInfo.itemId, 1, position)
        if item then
            item:setAttribute("charges", newItemInfo.count)
        end
    else
        Game.createItem(newItemInfo.itemId, newItemInfo.count, position)
    end
end

local function updateRoulette(newItemInfo)
    local positions = config.roulettePositions
    local itemsInfo = {}

    for i = 1, #positions do
        local tile = Tile(positions[i])
        local item = getTopRouletteItem(tile)

        if item then
            itemsInfo[i] = getRouletteItemInfo(item)
            item:remove()
        end
    end

    for i = #positions - 1, 1, -1 do
        if itemsInfo[i] then
            createRouletteItem(positions[i + 1], itemsInfo[i])
        end
    end

    createRouletteItem(positions[1], newItemInfo)
end

local function clearRoulette()
    local positions = config.roulettePositions

    for i = #positions, 1, -1 do
        local tile = Tile(positions[i])
        local item = getTopRouletteItem(tile)

        if item then
            item:remove()
        end

        positions[i]:sendMagicEffect(CONST_ME_POFF)
    end
end

local function initiateReward(leverPosition, effectCounter)
    if effectCounter < #config.rouletteOptions.winEffects then
        effectCounter = effectCounter + 1

        if effectCounter == 1 then
            config.roulettePositions[1]:sendDistanceEffect(config.rewardPosition, config.rouletteOptions.winEffects[1])
            config.rewardPosition:sendMagicEffect(config.rouletteOptions.winEffects[1])
        else
            for i = 1, #config.roulettePositions do
                config.roulettePositions[i]:sendMagicEffect(config.rouletteOptions.winEffects[effectCounter])
            end
        end

        addEvent(initiateReward, config.rouletteOptions.effectDelay, leverPosition, effectCounter)
        return
    end

    resetLever(leverPosition)
end

local function rewardPlayer(playerId, leverPosition)
    local player = Player(playerId)
    if not player then
        return
    end

    local tile = Tile(config.rewardPosition)
    local item = getTopRouletteItem(tile)

    if not item then
        resetLever(leverPosition)
        return
    end

    if ItemType(item:getId()):hasShowCharges() then
        local addedItem = player:addItem(item:getId(), 1, true)
        if addedItem then
            addedItem:setAttribute("charges", item:getCharges())
        end
    else
        player:addItem(item:getId(), item:getCount(), true)
    end
end

local function roulette(playerId, leverPosition, spinTimeRemaining, spinDelay, finalRewardInfo, forcedMoves)
    local player = Player(playerId)
    if not player then
        resetLever(leverPosition)
        return
    end

    if spinTimeRemaining > 0 then
        updateRoulette(chanceNewReward())

        spinDelay = spinDelay + config.rouletteOptions.spinSlowdownRamping

        addEvent(
            roulette,
            spinDelay,
            playerId,
            leverPosition,
            spinTimeRemaining - spinDelay,
            spinDelay,
            finalRewardInfo,
            nil
        )

        return
    end

    if not forcedMoves then
        forcedMoves = rewardPositionIndex
    end

    if forcedMoves > 0 then
        local newItemInfo

        if forcedMoves == rewardPositionIndex then
            newItemInfo = finalRewardInfo
        else
            newItemInfo = chanceNewReward()
        end

        updateRoulette(newItemInfo)

        spinDelay = spinDelay + config.rouletteOptions.spinSlowdownRamping

        addEvent(
            roulette,
            spinDelay,
            playerId,
            leverPosition,
            0,
            spinDelay,
            finalRewardInfo,
            forcedMoves - 1
        )

        return
    end

    initiateReward(leverPosition, 0)
    rewardPlayer(playerId, leverPosition)
end

local casinoRoulette = Action()

function casinoRoulette.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if item:getId() == config.lever.right then
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "Exercise Roulette is currently in progress. Please wait.")
        return true
    end

    if player:getItemCount(config.playItem.itemId) < config.playItem.count then
        player:sendTextMessage(
            MESSAGE_STATUS_SMALL,
            "Exercise Roulette requires " .. config.playItem.count .. " " .. ItemType(config.playItem.itemId):getName() .. " to use."
        )
        return true
    end

    local leverPosition = item:getPosition()

    item:transform(config.lever.right)

    clearRoulette()
    chancedItems = {}

    player:removeItem(config.playItem.itemId, config.playItem.count)

    local finalRewardInfo = getFinalReward(player)

    local spinTimeRemaining = math.random(
        config.rouletteOptions.spinTime.min * 1000,
        config.rouletteOptions.spinTime.max * 1000
    )

    roulette(player:getId(), leverPosition, spinTimeRemaining, 100, finalRewardInfo, nil)
    return true
end

casinoRoulette:aid(config.actionId)
casinoRoulette:register()

local disableMovingItemsToRoulettePositions = EventCallback

disableMovingItemsToRoulettePositions.onMoveItem = function(self, item, count, fromPosition, toPosition, fromCylinder, toCylinder)
    for _, position in pairs(config.roulettePositions) do
        if toPosition == position then
            return false
        end
    end

    return true
end

disableMovingItemsToRoulettePositions:register()