local config = {
    actionId = 18568,

    machines = {
        [1] = {
            leverPos = Position(31999, 31844, 6),
            playerPos = Position(32000, 31844, 6),

            reels = {
                [1] = {
                    top = Position(31997,31840,6),
                    middle = Position(31997,31841,6),
                    bottom = Position(31997,31842,6),
                },
                [2] = {
                    top = Position(31998,31840,6),
                    middle = Position(31998,31841,6),
                    bottom = Position(31998,31842,6),
                },
                [3] = {
                    top = Position(31999,31840,6),
                    middle = Position(31999,31841,6),
                    bottom = Position(31999,31842,6),
                },
                [4] = {
                    top = Position(32000,31840,6),
                    middle = Position(32000,31841,6),
                    bottom = Position(32000,31842,6),
                },
                [5] = {
                    top = Position(32001,31840,6),
                    middle = Position(32001,31841,6),
                    bottom = Position(32001,31842,6),
                }
            }
        },

        [2] = {
            leverPos = Position(31999, 31844, 5),
            playerPos = Position(32000, 31844, 5),

            reels = {
                [1] = {
                    top = Position(31997,31840,5),
                    middle = Position(31997,31841,5),
                    bottom = Position(31997,31842,5),
                },
                [2] = {
                    top = Position(31998,31840,5),
                    middle = Position(31998,31841,5),
                    bottom = Position(31998,31842,5),
                },
                [3] = {
                    top = Position(31999,31840,5),
                    middle = Position(31999,31841,5),
                    bottom = Position(31999,31842,5),
                },
                [4] = {
                    top = Position(32000,31840,5),
                    middle = Position(32000,31841,5),
                    bottom = Position(32000,31842,5),
                },
                [5] = {
                    top = Position(32001,31840,5),
                    middle = Position(32001,31841,5),
                    bottom = Position(32001,31842,5),
                }
            }
        },

        [3] = {
            leverPos = Position(31999, 31844, 4),
            playerPos = Position(32000, 31844, 4),

            reels = {
                [1] = {
                    top = Position(31997,31840,4),
                    middle = Position(31997,31841,4),
                    bottom = Position(31997,31842,4),
                },
                [2] = {
                    top = Position(31998,31840,4),
                    middle = Position(31998,31841,4),
                    bottom = Position(31998,31842,4),
                },
                [3] = {
                    top = Position(31999,31840,4),
                    middle = Position(31999,31841,4),
                    bottom = Position(31999,31842,4),
                },
                [4] = {
                    top = Position(32000,31840,4),
                    middle = Position(32000,31841,4),
                    bottom = Position(32000,31842,4),
                },
                [5] = {
                    top = Position(32001,31840,4),
                    middle = Position(32001,31841,4),
                    bottom = Position(32001,31842,4),
                }
            }
        }
    },

    lever = { left = 9825, right = 9826 },

    costItem = { id = 28369, count = 1 },

    stepsPerReel = 5,

    spinSpeed = {
        fast = 2,
        normal = 4,
        slow = 8
    },

    pity = {
        loseStorage = 9652545,
        spinStorage = 9652546,

        visualSpinStorage = 9652547,
        lastSpinTimeStorage = 9652548,

        sessionCostStorage = 9652549,
        sessionRewardStorage = 9652550,

        rareTeaseLastSpinStorage = 9652552,
        rareTeaseNextSpinStorage = 9652553,

        nextBurst28190Storage = 9652560,
        nextBurst28192Storage = 9652562,
        nextBurst2148Storage = 9652563,

        visualResetTime = 2400
    },

    rtp = {
        spinCostCents = 100,

        itemValue = {
            [28190] = 0.10,
            [2148]  = 0.10,
            [28192] = 0.25,
            [2152]  = 2.50,
            [2160]  = 200.00
        },

        itemValueCents = {
            [28190] = 10,
            [2148]  = 10,
            [28192] = 25,
            [2152]  = 250,
            [2160]  = 20000
        },

        safeSymbols = {2148, 28190, 28192},

        burstSchedule = {
            [28190] = {
                storage = 9652560,
                minInterval = 4,
                maxInterval = 12,
                minSymbols = 10,
                maxSymbols = 15
            },

            [28192] = {
                storage = 9652562,
                minInterval = 12,
                maxInterval = 25,
                minSymbols = 7,
                maxSymbols = 12
            },

            [2148] = {
                storage = 9652563,
                minInterval = 20,
                maxInterval = 50,
                minSymbols = 8,
                maxSymbols = 14
            }
        },

        outcomePool = {
            {
                name = "lose",
                chance = 5000,
                type = "lose"
            },

            {
                name = "near_miss",
                chance = 35000,
                type = "near",
                symbols = {2148, 28190, 28192}
            },

            {
                name = "visual_rare_no_win",
                chance = 55000,
                type = "visual_rare",
                rareSymbols = {2152, 2160}
            },

            {
                name = "win_28190_4",
                chance = 175000,
                type = "win",
                symbol = 28190,
                count = 4,
                lines = 1
            },

            {
                name = "win_2148_4",
                chance = 110000,
                type = "win",
                symbol = 2148,
                count = 4,
                lines = 1
            },

            {
                name = "win_28192_3",
                chance = 160000,
                type = "win",
                symbol = 28192,
                count = 3,
                lines = 1,
                maxSymbolOnScreen = 4,
                maxRewardAmount = 1
            },

            {
                name = "win_28190_5",
                chance = 65000,
                type = "win",
                symbol = 28190,
                count = 5,
                lines = 1
            },

            {
                name = "win_2148_5",
                chance = 65000,
                type = "win",
                symbol = 2148,
                count = 5,
                lines = 1
            },

            {
                name = "win_28190_4_2lines",
                chance = 60000,
                type = "win",
                symbol = 28190,
                count = 4,
                lines = 2
            },

            {
                name = "win_2148_4_2lines",
                chance = 60000,
                type = "win",
                symbol = 2148,
                count = 4,
                lines = 2
            },

            {
                name = "win_28192_5",
                chance = 35000,
                type = "win",
                symbol = 28192,
                count = 5,
                lines = 1,
                maxSymbolOnScreen = 5,
                maxRewardAmount = 3
            }
        }
    },

    autoSpin = {
        spinsStorage = 9653001,
        activeStorage = 9653002,
        maxDistance = 2,
        delayBetweenSpins = 1200
    },

    modalLeverPos = {
        x = 9654001,
        y = 9654002,
        z = 9654003
    },

    symbolsPool = {
        {id = 28190, chance = 435},
        {id = 2148, chance = 350},
        {id = 28192, chance = 255},
        {id = 2152, chance = 170},
        {id = 2160, chance = 130}
    },

    effectsByItem = {
        [2148] = CONST_ME_YELLOW_RINGS,
        [28190] = CONST_ME_GREEN_RINGS,
        [28192] = CONST_ME_FIREWORK_BLUE,
        [28369] = CONST_ME_FIREWORK_YELLOW,
        [2152] = CONST_ME_SOUND_BLUE,
        [2160] = CONST_ME_FIREWORK_BLUE,
    },

    paylines = {
        {{reel=1,row="middle"},{reel=2,row="middle"},{reel=3,row="middle"},{reel=4,row="middle"},{reel=5,row="middle"}},
        {{reel=1,row="top"},{reel=2,row="top"},{reel=3,row="top"},{reel=4,row="top"},{reel=5,row="top"}},
        {{reel=1,row="bottom"},{reel=2,row="bottom"},{reel=3,row="bottom"},{reel=4,row="bottom"},{reel=5,row="bottom"}},
        {{reel=1,row="middle"},{reel=2,row="middle"},{reel=3,row="top"},{reel=4,row="middle"},{reel=5,row="middle"}},
        {{reel=1,row="bottom"},{reel=2,row="bottom"},{reel=3,row="middle"},{reel=4,row="bottom"},{reel=5,row="bottom"}},
        {{reel=1,row="bottom"},{reel=2,row="middle"},{reel=3,row="top"},{reel=4,row="middle"},{reel=5,row="bottom"}},
        {{reel=1,row="top"},{reel=2,row="middle"},{reel=3,row="bottom"},{reel=4,row="middle"},{reel=5,row="top"}},
        {{reel=1,row="top"},{reel=2,row="middle"},{reel=3,row="middle"},{reel=4,row="middle"},{reel=5,row="top"}},
        {{reel=1,row="middle"},{reel=2,row="bottom"},{reel=3,row="bottom"},{reel=4,row="bottom"},{reel=5,row="middle"}},
        {{reel=1,row="middle"},{reel=2,row="top"},{reel=3,row="top"},{reel=4,row="top"},{reel=5,row="middle"}},
        {{reel=1,row="bottom"},{reel=2,row="middle"},{reel=3,row="middle"},{reel=4,row="middle"},{reel=5,row="bottom"}},
        {{reel=1,row="middle"},{reel=2,row="middle"},{reel=3,row="bottom"},{reel=4,row="middle"},{reel=5,row="middle"}},
        {{reel=1,row="top"},{reel=2,row="top"},{reel=3,row="middle"},{reel=4,row="top"},{reel=5,row="top"}}
    }
}

SLOT_MODAL_ID = 6001

local lastSpinStorage = 9659999

local rows = {"top", "middle", "bottom"}

local activeGrids = {}
local activeOutcomes = {}

local function samePosition(a, b)
    return a.x == b.x and a.y == b.y and a.z == b.z
end

local function getMachineByLeverPos(pos)
    for _, machine in pairs(config.machines) do
        if samePosition(machine.leverPos, pos) then
            return machine
        end
    end

    return nil
end

local function getMachineByPlayer(player)
    local playerPos = player:getPosition()

    for _, machine in pairs(config.machines) do
        if samePosition(machine.playerPos, playerPos) then
            return machine
        end
    end

    return nil
end

local function updateVisualSpinCounter(player)
    local now = os.time()

    local last = player:getStorageValue(config.pity.lastSpinTimeStorage)
    if last < 0 then
        last = 0
    end

    local visual = player:getStorageValue(config.pity.visualSpinStorage)
    if visual < 0 then
        visual = 0
    end

    if now - last >= config.pity.visualResetTime then
        visual = 0
    end

    visual = visual + 1

    player:setStorageValue(config.pity.visualSpinStorage, visual)
    player:setStorageValue(config.pity.lastSpinTimeStorage, now)

    return visual
end

local function getVisualSpins(player)
    local v = player:getStorageValue(config.pity.visualSpinStorage)
    if v < 0 then
        v = 0
    end

    return v
end

local function resetSessionIfExpired(player)
    local now = os.time()

    local last = player:getStorageValue(config.pity.lastSpinTimeStorage)
    if last < 0 then
        last = 0
    end

    if last > 0 and now - last >= config.pity.visualResetTime then
        player:setStorageValue(config.pity.sessionCostStorage, 0)
        player:setStorageValue(config.pity.sessionRewardStorage, 0)
        player:setStorageValue(config.pity.rareTeaseLastSpinStorage, 0)
        player:setStorageValue(config.pity.rareTeaseNextSpinStorage, 0)

        player:setStorageValue(config.pity.nextBurst28190Storage, 0)
        player:setStorageValue(config.pity.nextBurst28192Storage, 0)
        player:setStorageValue(config.pity.nextBurst2148Storage, 0)
    end
end

local function addSessionCost(player)
    resetSessionIfExpired(player)

    local cost = player:getStorageValue(config.pity.sessionCostStorage)
    if cost < 0 then
        cost = 0
    end

    cost = cost + config.rtp.spinCostCents
    player:setStorageValue(config.pity.sessionCostStorage, cost)
end

local function addSessionReward(player, rewardCents)
    local current = player:getStorageValue(config.pity.sessionRewardStorage)
    if current < 0 then
        current = 0
    end

    current = current + rewardCents
    player:setStorageValue(config.pity.sessionRewardStorage, current)
end

local function getSlotItem(pos)
    local tile = Tile(pos)
    if not tile then
        return nil
    end

    local item = tile:getTopVisibleThing()
    local ground = tile:getGround()

    if not item or (ground and item:getId() == ground:getId()) then
        return nil
    end

    return item
end

local function getItemNameById(id)
    local it = ItemType(id)
    return it and it:getName() or "unknown item"
end

local function clearSlot(machine)
    if not machine then
        return
    end

    for r = 1, 5 do
        if machine.reels[r] then
            for _, pos in pairs(machine.reels[r]) do
                local tile = Tile(pos)
                if tile then
                    local it = getSlotItem(pos)
                    if it then
                        it:remove()
                    end
                end
            end
        end
    end
end

local function increaseSpinCounter(player)
    local spins = player:getStorageValue(config.pity.spinStorage)
    if spins < 0 then
        spins = 0
    end

    spins = spins + 1
    player:setStorageValue(config.pity.spinStorage, spins)

    return spins
end

local function finishMachineSpin(leverPos)
    local machine = getMachineByLeverPos(leverPos)
    if machine then
        clearSlot(machine)
    end

    local tile = Tile(leverPos)
    if not tile then
        return
    end

    local lever = tile:getItemById(config.lever.right)
    if lever then
        lever:transform(config.lever.left)
    end
end

local function stopAutoSpin(player)
    if not player then
        return
    end

    player:setStorageValue(config.autoSpin.activeStorage, 0)
    player:setStorageValue(config.autoSpin.spinsStorage, 0)
end

local function randomFromTable(t)
    return t[math.random(#t)]
end

local function createEmptyGrid()
    local grid = {}

    for r = 1, 5 do
        grid[r] = {}

        for _, row in ipairs(rows) do
            grid[r][row] = 0
        end
    end

    return grid
end

local function countSymbolInGrid(grid, symbol)
    local amount = 0

    for r = 1, 5 do
        for _, row in ipairs(rows) do
            if grid[r][row] == symbol then
                amount = amount + 1
            end
        end
    end

    return amount
end

local function getSafeFillerSymbol(blocked)
    for i = 1, 30 do
        local symbol = randomFromTable(config.rtp.safeSymbols)

        if not blocked or not blocked[symbol] then
            return symbol
        end
    end

    return 2148
end

local function analyzeGrid(grid)
    local totalWins = 0
    local rewards = {}
    local winData = {}

    for _, line in ipairs(config.paylines) do
        local sym = nil
        local cnt = 0

        for _, p in ipairs(line) do
            local id = grid[p.reel][p.row]

            if id == 0 then
                break
            end

            if not sym then
                sym = id
                cnt = 1
            elseif id == sym then
                cnt = cnt + 1
            else
                break
            end
        end

        if cnt >= 3 then
            totalWins = totalWins + 1

            local amount = cnt - 2
            rewards[sym] = (rewards[sym] or 0) + amount

            table.insert(winData, {
                line = line,
                count = cnt,
                symbol = sym,
                amount = amount
            })
        end
    end

    return totalWins, rewards, winData
end

local function getGridRewardValue(rewards)
    local value = 0

    for itemId, amount in pairs(rewards) do
        value = value + ((config.rtp.itemValue[itemId] or 0) * amount)
    end

    return value
end

local function getGridRewardCents(rewards)
    local value = 0

    for itemId, amount in pairs(rewards) do
        value = value + ((config.rtp.itemValueCents[itemId] or 0) * amount)
    end

    return value
end

local function hasAnyWin(grid)
    local totalWins = analyzeGrid(grid)
    return totalWins > 0
end

local function buildCleanLoseGrid()
    for attempt = 1, 200 do
        local grid = createEmptyGrid()

        for r = 1, 5 do
            for _, row in ipairs(rows) do
                grid[r][row] = getSafeFillerSymbol()
            end
        end

        for _, line in ipairs(config.paylines) do
            local a = grid[line[1].reel][line[1].row]
            local b = grid[line[2].reel][line[2].row]
            local c = grid[line[3].reel][line[3].row]

            if a == b and b == c then
                local blocked = {}
                blocked[a] = true
                grid[line[3].reel][line[3].row] = getSafeFillerSymbol(blocked)
            end
        end

        if not hasAnyWin(grid) then
            return grid
        end
    end

    local grid = createEmptyGrid()

    for r = 1, 5 do
        grid[r].top = 2148
        grid[r].middle = 28190
        grid[r].bottom = 28192
    end

    return grid
end

local function buildNearMissGrid(outcome)
    for attempt = 1, 100 do
        local grid = buildCleanLoseGrid()

        local line = config.paylines[math.random(#config.paylines)]
        local symbol = randomFromTable(outcome.symbols)

        grid[line[1].reel][line[1].row] = symbol
        grid[line[2].reel][line[2].row] = symbol

        local blocked = {}
        blocked[symbol] = true
        grid[line[3].reel][line[3].row] = getSafeFillerSymbol(blocked)

        if not hasAnyWin(grid) then
            return grid
        end
    end

    return buildCleanLoseGrid()
end

local function buildVisualRareNoWinGrid()
    local teasePatterns = {
        {2},
        {3},
        {4},
        {5},
        {2, 3},
        {2, 4},
        {2, 5},
        {3, 4},
        {3, 5},
        {4, 5},
        {2, 3, 4},
        {2, 4, 5},
        {3, 4, 5},
        {2, 3, 5}
    }

    for attempt = 1, 300 do
        local grid = buildCleanLoseGrid()

        local pattern = randomFromTable(teasePatterns)
        local rareSymbol = 2152

        if math.random(100) <= 40 then
            rareSymbol = 2160
        end

        for _, reelId in ipairs(pattern) do
            local row = rows[math.random(#rows)]
            grid[reelId][row] = rareSymbol
        end

        if math.random(100) <= 35 then
            local otherRare = rareSymbol == 2152 and 2160 or 2152
            local extraReel = math.random(2, 5)
            local extraRow = rows[math.random(#rows)]
            grid[extraReel][extraRow] = otherRare
        end

        if not hasAnyWin(grid) then
            return grid
        end
    end

    return buildCleanLoseGrid()
end

local function validateOutcomeGrid(grid, outcome)
    local totalWins, rewards = analyzeGrid(grid)

    if outcome.type == "lose" or outcome.type == "near" or outcome.type == "visual_rare" then
        return totalWins == 0
    end

    if outcome.type == "burst_symbol" then
        return rewards[outcome.symbol] ~= nil
    end

    if totalWins <= 0 then
        return false
    end

    if not rewards[outcome.symbol] then
        return false
    end

    if outcome.maxRewardAmount and rewards[outcome.symbol] > outcome.maxRewardAmount then
        return false
    end

    if outcome.maxSymbolOnScreen then
        local amountOnScreen = countSymbolInGrid(grid, outcome.symbol)

        if amountOnScreen > outcome.maxSymbolOnScreen then
            return false
        end
    end

    return true
end

local function buildWinGrid(outcome)
    for attempt = 1, 300 do
        local grid = buildCleanLoseGrid()
        local usedLines = {}

        for i = 1, outcome.lines do
            local lineIndex = outcome.fixedLine or math.random(#config.paylines)

            while usedLines[lineIndex] do
                lineIndex = math.random(#config.paylines)
            end

            usedLines[lineIndex] = true

            local line = config.paylines[lineIndex]

            for x = 1, outcome.count do
                local p = line[x]

                if p then
                    grid[p.reel][p.row] = outcome.symbol
                end
            end
        end

        if validateOutcomeGrid(grid, outcome) then
            return grid
        end
    end

    local grid = buildCleanLoseGrid()
    local line = config.paylines[outcome.fixedLine or 1]

    for x = 1, math.min(outcome.count, 3) do
        local p = line[x]
        grid[p.reel][p.row] = outcome.symbol
    end

    return grid
end

local function shufflePositions()
    local positions = {}

    for r = 1, 5 do
        for _, row in ipairs(rows) do
            table.insert(positions, {reel = r, row = row})
        end
    end

    for i = #positions, 2, -1 do
        local j = math.random(i)
        positions[i], positions[j] = positions[j], positions[i]
    end

    return positions
end

local function getDifferentFiller(mainSymbol)
    local pool = {}

    for _, symbol in ipairs(config.rtp.safeSymbols) do
        if symbol ~= mainSymbol then
            table.insert(pool, symbol)
        end
    end

    if #pool == 0 then
        return 2148
    end

    return randomFromTable(pool)
end

local function buildBurstSymbolGrid(outcome)
    for attempt = 1, 300 do
        local grid = createEmptyGrid()

        for r = 1, 5 do
            for _, row in ipairs(rows) do
                grid[r][row] = getDifferentFiller(outcome.symbol)
            end
        end

        local positions = shufflePositions()
        local amount = math.random(outcome.minSymbols, outcome.maxSymbols)

        for i = 1, amount do
            local p = positions[i]

            if p then
                grid[p.reel][p.row] = outcome.symbol
            end
        end

        if validateOutcomeGrid(grid, outcome) then
            return grid
        end
    end

    local grid = createEmptyGrid()

    for r = 1, 5 do
        for _, row in ipairs(rows) do
            grid[r][row] = outcome.symbol
        end
    end

    return grid
end

local function getOutcomeByName(name)
    for _, outcome in ipairs(config.rtp.outcomePool) do
        if outcome.name == name then
            return outcome
        end
    end

    return nil
end

local function chooseBaseOutcome()
    local total = 0

    for _, outcome in ipairs(config.rtp.outcomePool) do
        total = total + outcome.chance
    end

    local roll = math.random(total)
    local sum = 0

    for _, outcome in ipairs(config.rtp.outcomePool) do
        sum = sum + outcome.chance

        if roll <= sum then
            return outcome
        end
    end

    return config.rtp.outcomePool[1]
end

local function scheduleNextBurst(player, symbol, currentSpin)
    local data = config.rtp.burstSchedule[symbol]
    if not data then
        return
    end

    local nextSpin = currentSpin + math.random(data.minInterval, data.maxInterval)
    player:setStorageValue(data.storage, nextSpin)
end

local function checkScheduledBurst(player)
    local currentSpin = player:getStorageValue(config.pity.spinStorage)
    if currentSpin < 0 then
        currentSpin = 0
    end

    local due = {}

    for symbol, data in pairs(config.rtp.burstSchedule) do
        local nextSpin = player:getStorageValue(data.storage)

        if nextSpin < 0 or nextSpin == 0 then
            scheduleNextBurst(player, symbol, currentSpin)
        elseif currentSpin >= nextSpin then
            table.insert(due, symbol)
        end
    end

    if #due == 0 then
        return nil
    end

    local symbol = randomFromTable(due)
    local data = config.rtp.burstSchedule[symbol]

    scheduleNextBurst(player, symbol, currentSpin)

    return {
        name = "scheduled_burst_" .. symbol,
        type = "burst_symbol",
        symbol = symbol,
        minSymbols = data.minSymbols,
        maxSymbols = data.maxSymbols
    }
end

local function chooseRareOutcome()
    local roll2152 = math.random(1200)

    if roll2152 == 1 then
        return {
            name = "rare_2152_5",
            type = "win",
            symbol = 2152,
            count = 5,
            lines = 1,
            fixedLine = 1,
            maxSymbolOnScreen = 5,
            maxRewardAmount = 3
        }
    elseif roll2152 <= 3 then
        return {
            name = "rare_2152_4",
            type = "win",
            symbol = 2152,
            count = 4,
            lines = 1,
            fixedLine = 1,
            maxSymbolOnScreen = 4,
            maxRewardAmount = 2
        }
    elseif roll2152 <= 7 then
        return {
            name = "rare_2152_3",
            type = "win",
            symbol = 2152,
            count = 3,
            lines = 1,
            fixedLine = 1,
            maxSymbolOnScreen = 3,
            maxRewardAmount = 1
        }
    end

    local roll2160 = math.random(6000)

    if roll2160 == 1 then
        return {
            name = "rare_2160_5",
            type = "win",
            symbol = 2160,
            count = 5,
            lines = 1,
            fixedLine = 1,
            maxSymbolOnScreen = 5,
            maxRewardAmount = 3
        }
    elseif roll2160 <= 3 then
        return {
            name = "rare_2160_4",
            type = "win",
            symbol = 2160,
            count = 4,
            lines = 1,
            fixedLine = 1,
            maxSymbolOnScreen = 4,
            maxRewardAmount = 2
        }
    elseif roll2160 <= 7 then
        return {
            name = "rare_2160_3",
            type = "win",
            symbol = 2160,
            count = 3,
            lines = 1,
            fixedLine = 1,
            maxSymbolOnScreen = 3,
            maxRewardAmount = 1
        }
    end

    return nil
end

local function shouldForceRareTease(player)
    if not player then
        return false
    end

    local spins = player:getStorageValue(config.pity.spinStorage)
    if spins < 0 then
        spins = 0
    end

    local nextSpin = player:getStorageValue(config.pity.rareTeaseNextSpinStorage)
    if nextSpin < 0 then
        nextSpin = 0
    end

    if nextSpin == 0 then
        nextSpin = spins + math.random(2, 4)
        player:setStorageValue(config.pity.rareTeaseNextSpinStorage, nextSpin)
        return false
    end

    if spins >= nextSpin then
        player:setStorageValue(config.pity.rareTeaseLastSpinStorage, spins)
        player:setStorageValue(config.pity.rareTeaseNextSpinStorage, spins + math.random(2, 4))
        return true
    end

    return false
end

local function buildProtectedCells(grid)
    local protected = {}
    local _, _, winData = analyzeGrid(grid)

    for _, data in ipairs(winData) do
        for x = 1, data.count do
            local p = data.line[x]

            if p then
                protected[p.reel .. ":" .. p.row] = true
            end
        end
    end

    return protected
end

local function injectRareTeaseOverlay(grid)
    local protected = buildProtectedCells(grid)

    local teasePatterns = {
        {2},
        {3},
        {4},
        {5},
        {2, 3},
        {2, 4},
        {2, 5},
        {3, 4},
        {3, 5},
        {4, 5},
        {2, 3, 4},
        {2, 4, 5},
        {3, 4, 5}
    }

    local pattern = randomFromTable(teasePatterns)
    local rareSymbol = 2152

    if math.random(100) <= 40 then
        rareSymbol = 2160
    end

    for _, reelId in ipairs(pattern) do
        for attempt = 1, 20 do
            local row = rows[math.random(#rows)]
            local key = reelId .. ":" .. row

            if not protected[key] then
                grid[reelId][row] = rareSymbol
                break
            end
        end
    end

    if math.random(100) <= 30 then
        local otherRare = rareSymbol == 2152 and 2160 or 2152

        for attempt = 1, 30 do
            local reelId = math.random(2, 5)
            local row = rows[math.random(#rows)]
            local key = reelId .. ":" .. row

            if not protected[key] then
                grid[reelId][row] = otherRare
                break
            end
        end
    end

    return grid
end

local function chooseOutcome(player)
    if player then
        local scheduled = checkScheduledBurst(player)
        if scheduled then
            return scheduled
        end
    end

    local rare = chooseRareOutcome()
    if rare then
        return rare
    end

    return chooseBaseOutcome()
end

local function generateFinalGrid(player)
    local outcome = chooseOutcome(player)
    local grid = nil

    if outcome.type == "lose" then
        grid = buildCleanLoseGrid()
    elseif outcome.type == "near" then
        grid = buildNearMissGrid(outcome)
    elseif outcome.type == "visual_rare" then
        grid = buildVisualRareNoWinGrid()
    elseif outcome.type == "win" then
        grid = buildWinGrid(outcome)
    elseif outcome.type == "burst_symbol" then
        grid = buildBurstSymbolGrid(outcome)
    else
        grid = buildCleanLoseGrid()
    end

    if outcome.symbol ~= 2152 and outcome.symbol ~= 2160 then
        if player and shouldForceRareTease(player) then
            grid = injectRareTeaseOverlay(grid)
        end
    end

    return grid, outcome
end

local function setReelFinal(playerId, r, machine)
    local grid = activeGrids[playerId]
    local reel = machine and machine.reels[r]

    if not grid or not reel or not grid[r] then
        return
    end

    for row, pos in pairs(reel) do
        local tile = Tile(pos)
        if tile then
            local it = getSlotItem(pos)

            if it then
                it:remove()
            end

            local itemId = grid[r][row]
            if itemId and itemId > 0 then
                Game.createItem(itemId, 1, pos)
            end
        end
    end
end

local function getRandomSymbolFallback()
    local total = 0
    local sum = 0

    for _, v in ipairs(config.symbolsPool) do
        total = total + v.chance
    end

    local rand = math.random(total)

    for _, v in ipairs(config.symbolsPool) do
        sum = sum + v.chance

        if rand <= sum then
            return v.id
        end
    end

    return config.symbolsPool[1].id
end

local function rollReelSafe(playerId, r, machine)
    local reel = machine and machine.reels[r]

    if not reel then
        return
    end

    local topTile = Tile(reel.top)
    local middleTile = Tile(reel.middle)
    local bottomTile = Tile(reel.bottom)

    if not topTile or not middleTile or not bottomTile then
        return
    end

    local topItem = getSlotItem(reel.top)
    local middleItem = getSlotItem(reel.middle)
    local bottomItem = getSlotItem(reel.bottom)

    local topId = topItem and topItem:getId() or nil
    local middleId = middleItem and middleItem:getId() or nil

    if bottomItem then
        bottomItem:remove()
    end

    if middleItem then
        middleItem:remove()
    end

    if topItem then
        topItem:remove()
    end

    if middleId then
        Game.createItem(middleId, 1, reel.bottom)
    end

    if topId then
        Game.createItem(topId, 1, reel.middle)
    end

    local symbol = getRandomSymbolFallback()
    Game.createItem(symbol, 1, reel.top)
end

local function spinDelay(step)
    if step <= 3 then
        return config.spinSpeed.fast
    end

    if step <= 5 then
        return config.spinSpeed.normal
    end

    return config.spinSpeed.slow
end

local function animatePayline(line, count, effect, machine)
    if not machine then
        return
    end

    for i = 1, 4 do
        addEvent(function()
            for x = 1, count do
                local p = line[x]

                if p and machine.reels[p.reel] and machine.reels[p.reel][p.row] then
                    machine.reels[p.reel][p.row]:sendMagicEffect(effect)
                end
            end
        end, (i - 1) * 200)
    end
end

function checkWin(playerId, leverPos)
    local player = Player(playerId)

    local machine = getMachineByLeverPos(leverPos)
    if not machine then
        finishMachineSpin(leverPos)
        return
    end

    if not player then
        print("[Slot Machine] Player " .. playerId .. " disappeared before reward. Spin finished without reward.")

        activeGrids[playerId] = nil
        activeOutcomes[playerId] = nil

        addEvent(function()
            finishMachineSpin(leverPos)
        end, 1000)

        return
    end

    local grid = {}

    for r = 1, 5 do
        grid[r] = {}

        for row, pos in pairs(machine.reels[r]) do
            local it = getSlotItem(pos)
            grid[r][row] = it and it:getId() or 0
        end
    end

    local totalWins = 0
    local winData = {}
    local rewards = {}

    for _, line in ipairs(config.paylines) do
        local sym = nil
        local cnt = 0

        for _, p in ipairs(line) do
            local id = grid[p.reel][p.row]

            if id == 0 then
                break
            end

            if not sym then
                sym = id
                cnt = 1
            elseif id == sym then
                cnt = cnt + 1
            else
                break
            end
        end

        if cnt >= 3 then
            totalWins = totalWins + 1
            table.insert(winData, {line = line, count = cnt, symbol = sym})

            local amount = cnt - 2

            player:addItem(sym, amount, true)
            rewards[sym] = (rewards[sym] or 0) + amount
        end
    end

    local rewardValue = getGridRewardValue(rewards)
    local rewardCents = getGridRewardCents(rewards)

    if rewardCents > 0 then
        addSessionReward(player, rewardCents)
    end

    if totalWins > 0 then
        player:setStorageValue(config.pity.loseStorage, 0)

        for _, data in ipairs(winData) do
            local effect = config.effectsByItem[data.symbol] or CONST_ME_FIREWORK_RED
            animatePayline(data.line, data.count, effect, machine)
        end

        local msg = "You won on " .. totalWins .. " payline" .. (totalWins > 1 and "s" or "") .. ":\n"

        for itemId, amount in pairs(rewards) do
            msg = msg .. amount .. "x " .. getItemNameById(itemId) .. "\n"
        end

        local visualSpins = getVisualSpins(player)

        msg = msg .. "\nSpins in this session: " .. visualSpins

        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, msg .. "\n")
    else
        local loses = player:getStorageValue(config.pity.loseStorage)

        if loses < 0 then
            loses = 0
        end

        player:setStorageValue(config.pity.loseStorage, loses + 1)

        local visualSpins = getVisualSpins(player)

        player:sendTextMessage(
            MESSAGE_STATUS_CONSOLE_BLUE,
            "No winning combinations.\nSpins in this session: " .. visualSpins .. "\n"
        )
    end

    activeGrids[playerId] = nil
    activeOutcomes[playerId] = nil

    addEvent(function()
        finishMachineSpin(leverPos)

        local p = Player(playerId)

        if not p then
            print("[Slot Machine] Player " .. playerId .. " disappeared after reward check. Auto Spin stopped.")
            return
        end

        if p:getStorageValue(config.autoSpin.activeStorage) ~= 1 then
            return
        end

        local spinsLeft = p:getStorageValue(config.autoSpin.spinsStorage)

        if spinsLeft <= 0 then
            stopAutoSpin(p)
            return
        end

        addEvent(tryNextAutoSpin, config.autoSpin.delayBetweenSpins, playerId, leverPos)
    end, 1000)
end

function spin(playerId, reel, step, leverPos)
    local machine = getMachineByLeverPos(leverPos)

    if not machine then
        finishMachineSpin(leverPos)
        return
    end

    if step > config.stepsPerReel then
        setReelFinal(playerId, reel, machine)

        if reel < 5 then
            addEvent(spin, 200, playerId, reel + 1, 1, leverPos)
        else
            checkWin(playerId, leverPos)
        end

        return
    end

    rollReelSafe(playerId, reel, machine)
    addEvent(spin, spinDelay(step), playerId, reel, step + 1, leverPos)
end

function tryNextAutoSpin(playerId, leverPos)
    local player = Player(playerId)

    if not player then
        print("[Slot Machine] Player " .. playerId .. " disappeared before next Auto Spin. Machine released.")
        finishMachineSpin(leverPos)
        return
    end

    if player:getStorageValue(config.autoSpin.activeStorage) ~= 1 then
        finishMachineSpin(leverPos)
        return
    end

    if player:getPosition():getDistance(leverPos) > config.autoSpin.maxDistance then
        stopAutoSpin(player)
        finishMachineSpin(leverPos)

        player:sendTextMessage(
            MESSAGE_EVENT_ADVANCE,
            "Auto Spin stopped. You moved too far from the Slot Machine."
        )

        return
    end

    local spinsLeft = player:getStorageValue(config.autoSpin.spinsStorage)

    if spinsLeft <= 0 then
        stopAutoSpin(player)
        finishMachineSpin(leverPos)
        return
    end

    if player:getItemCount(config.costItem.id) < config.costItem.count then
        stopAutoSpin(player)
        finishMachineSpin(leverPos)

        player:sendTextMessage(
            MESSAGE_EVENT_ADVANCE,
            "Auto Spin stopped. You don't have Slot Coins on you. Buy more in the Game Store."
        )

        return
    end

    local tile = Tile(leverPos)

    if not tile then
        stopAutoSpin(player)
        return
    end

    local lever = tile:getItemById(config.lever.left) or tile:getItemById(config.lever.right)

    if not lever then
        stopAutoSpin(player)
        return
    end

    player:setStorageValue(lastSpinStorage, os.time())

    lever:transform(config.lever.right)

    local machine = getMachineByLeverPos(leverPos)
    if not machine then
        stopAutoSpin(player)
        finishMachineSpin(leverPos)
        return
    end

    clearSlot(machine)

    player:removeItem(config.costItem.id, config.costItem.count)
    player:setStorageValue(config.autoSpin.spinsStorage, spinsLeft - 1)

    addSessionCost(player)
    increaseSpinCounter(player)
    updateVisualSpinCounter(player)

    local finalGrid, outcome = generateFinalGrid(player)

    activeGrids[playerId] = finalGrid
    activeOutcomes[playerId] = outcome

    spin(playerId, 1, 1, leverPos)
end

local slot = Action()

function slot.onUse(player, item)

    local machine = getMachineByLeverPos(item:getPosition())

    if not machine then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "This Slot Machine is not configured.")
        return true
    end

    if not samePosition(player:getPosition(), machine.playerPos) then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You need to stand in front of this Slot Machine.")
        return true
    end

    if player:getStorageValue(config.autoSpin.activeStorage) == 1 then
        local last = player:getStorageValue(lastSpinStorage)

        if last < 0 then
            last = 0
        end

        if os.time() - last > 30 then
            stopAutoSpin(player)

            local pos = item:getPosition()
            finishMachineSpin(pos)

            player:sendTextMessage(
                MESSAGE_EVENT_ADVANCE,
                "Slot was stuck and has been reset. Try again."
            )
        else
            player:sendTextMessage(
                MESSAGE_EVENT_ADVANCE,
                "Auto Spin is active. Please wait until it finishes."
            )

            return true
        end
    end

    player:setStorageValue(lastSpinStorage, os.time())

    if item:getId() == config.lever.right then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Slot is already spinning.")
        return true
    end

    if player:getItemCount(config.costItem.id) < config.costItem.count then
        player:sendTextMessage(
            MESSAGE_EVENT_ADVANCE,
            "You don't have the Slot Coin to spin. Purchase it in the Game Store."
        )

        return true
    end

    local pos = item:getPosition()

    player:setStorageValue(config.modalLeverPos.x, pos.x)
    player:setStorageValue(config.modalLeverPos.y, pos.y)
    player:setStorageValue(config.modalLeverPos.z, pos.z)

    local modal = ModalWindow(SLOT_MODAL_ID, "Slot Machine", "How many spins?")
    modal:addButton(1, "1 Spin")
    modal:addButton(2, "10 Spins")
    modal:addButton(3, "100 Spins")
    modal:addButton(100, "Cancel")
    modal:sendToPlayer(player)

    return true
end

slot:aid(config.actionId)
slot:register()

local slotModal = CreatureEvent("SlotModal")

function slotModal.onModalWindow(player, modalId, buttonId)
    if modalId ~= SLOT_MODAL_ID then
        return false
    end

    if buttonId == 100 then
        return true
    end

    local spins = nil

    if buttonId == 1 then
        spins = 1
    elseif buttonId == 2 then
        spins = 10
    elseif buttonId == 3 then
        spins = 100
    end

    if not spins then
        return true
    end

    local x = player:getStorageValue(config.modalLeverPos.x)
    local y = player:getStorageValue(config.modalLeverPos.y)
    local z = player:getStorageValue(config.modalLeverPos.z)

    if x <= 0 or y <= 0 or z <= 0 then
        return true
    end

    player:setStorageValue(config.autoSpin.spinsStorage, spins)
    player:setStorageValue(config.autoSpin.activeStorage, 1)
    player:setStorageValue(lastSpinStorage, os.time())

    tryNextAutoSpin(player:getId(), Position(x, y, z))

    return true
end

slotModal:register()