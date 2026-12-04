local tumbas = {
    {
        name = "Mountain Tomb",
        positions = {
            {x = 33133, y = 32568, z = 7}
        }
    },
    {
        name = "Tarpit Tomb",
        positions = {
            {x = 33233, y = 32704, z = 7}
        }
    },
    {
        name = "Oasis Tomb",
        positions = {
            {x = 33133, y = 32640, z = 7}
        }
    },
    {
        name = "Shadow Tomb",
        positions = {
            {x = 33255, y = 32833, z = 7}
        }
    },
    {
        name = "Ancient Ruins Tomb",
        positions = {
            {x = 33208, y = 32591, z = 7}
        }
    },
    {
        name = "Peninsula Tomb",
        positions = {
            {x = 33027, y = 32869, z = 7}
        }
    },
    {
        name = "Omruc Tomb",
        positions = {
            {x = 33282, y = 32743, z = 7}
        }
    }
}

local itemBloqueio = 2727

local storageBase = 84646525
local storageLastRunDay = storageBase
local storageDayBase = storageBase + 100
local storageTomb1Base = storageBase + 200
local storageTomb2Base = storageBase + 300

-- CORRIGIDO: o "dia" só muda às 7h da manhã (horário local),
-- que é 2 minutos antes do globalevent rodar (7:02).
-- Isso garante que quem consultar antes das 7h ainda caia
-- no dia anterior (que já tem storage salvo) e não num
-- dia "novo" que ainda não foi processado.
local function getDayNumber()
    local t = os.date("*t")

    local cutoff = os.time({
        year = t.year,
        month = t.month,
        day = t.day,
        hour = 7,
        min = 0,
        sec = 0
    })

    if os.time() < cutoff then
        cutoff = cutoff - 86400
    end

    return math.floor(cutoff / 86400)
end

local function getSlot(dayNumber)
    return dayNumber % 7
end

local function getHistoryTombs(dayNumber)
    local slot = getSlot(dayNumber)

    local storedDay = Game.getStorageValue(storageDayBase + slot)

    if storedDay ~= dayNumber then
        return {}
    end

    local tomb1 = Game.getStorageValue(storageTomb1Base + slot)
    local tomb2 = Game.getStorageValue(storageTomb2Base + slot)

    local result = {}

    if tomb1 > 0 then
        table.insert(result, tomb1)
    end

    if tomb2 > 0 then
        table.insert(result, tomb2)
    end

    return result
end

local function saveHistory(dayNumber, tombIds)
    local slot = getSlot(dayNumber)

    Game.setStorageValue(storageDayBase + slot, dayNumber)
    Game.setStorageValue(storageTomb1Base + slot, tombIds[1] or -1)
    Game.setStorageValue(storageTomb2Base + slot, tombIds[2] or -1)
end

local function getLastSevenDaysCount(todayDay)
    local count = {}

    for i = 1, #tumbas do
        count[i] = 0
    end

    for i = 1, 6 do
        local tombs = getHistoryTombs(todayDay - i)

        for _, tombId in ipairs(tombs) do
            if count[tombId] then
                count[tombId] = count[tombId] + 1
            end
        end
    end

    return count
end

local function getRandomTombs(todayDay, amount)
    local count = getLastSevenDaysCount(todayDay)

    local yesterdayTombs = {}
    for _, id in ipairs(getHistoryTombs(todayDay - 1)) do
        yesterdayTombs[id] = true
    end

    local candidates = {}

    for tombId = 1, #tumbas do
        local canUse = true

        if yesterdayTombs[tombId] then
            canUse = false
        end

        if count[tombId] >= 2 then
            canUse = false
        end

        if canUse then
            table.insert(candidates, tombId)
        end
    end

    if #candidates < amount then
        candidates = {}

        for tombId = 1, #tumbas do
            if not yesterdayTombs[tombId] then
                table.insert(candidates, tombId)
            end
        end
    end

    local selected = {}

    while #selected < amount and #candidates > 0 do
        local index = math.random(#candidates)

        table.insert(selected, candidates[index])
        table.remove(candidates, index)
    end

    return selected
end

local function removeBlockItem(pos)
    local tile = Tile(Position(pos))
    if not tile then
        return
    end

    local item = tile:getItemById(itemBloqueio)

    while item do
        item:remove()
        item = tile:getItemById(itemBloqueio)
    end
end

local function createBlockItem(pos)
    removeBlockItem(pos)
    Game.createItem(itemBloqueio, 1, Position(pos))
end

local function closeAllTombs()
    for _, tumba in ipairs(tumbas) do
        for _, pos in ipairs(tumba.positions) do
            createBlockItem(pos)
        end
    end
end

local function openTomb(tumba)
    for _, pos in ipairs(tumba.positions) do
        removeBlockItem(pos)
    end
end

function onTime()
    local todayDay = getDayNumber()

    math.randomseed(os.time() + todayDay)

    if Game.getStorageValue(storageLastRunDay) == todayDay then
        print(">> Daily tomb already executed today.")
        return true
    end

    local tombIds = getRandomTombs(todayDay, 2)

    closeAllTombs()

    local openedNames = {}

    for _, tombId in ipairs(tombIds) do
        openTomb(tumbas[tombId])
        table.insert(openedNames, tumbas[tombId].name)
    end

    saveHistory(todayDay, tombIds)

    Game.setStorageValue(storageLastRunDay, todayDay)

    local message = "The Pharaohs closed their tombs today. The opened tombs are: " ..
        table.concat(openedNames, " and ") .. ". Be careful where you walk!"

    Game.broadcastMessage(message, MESSAGE_STATUS_WARNING)

    print(">> Tombs opened today: " .. table.concat(openedNames, ", "))

    return true
end