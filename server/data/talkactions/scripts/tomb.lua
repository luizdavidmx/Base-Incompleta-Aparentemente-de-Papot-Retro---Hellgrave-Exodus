local cooldownTime = 10
local lastUse = {}

local storageBase = 84646525
local storageLastRunDay = storageBase
local storageDayBase = storageBase + 100
local storageTomb1Base = storageBase + 200
local storageTomb2Base = storageBase + 300

local tumbas = {
    [1] = "Mountain Tomb",
    [2] = "Tarpit Tomb",
    [3] = "Oasis Tomb",
    [4] = "Shadow Tomb",
    [5] = "Ancient Ruins Tomb",
    [6] = "Peninsula Tomb",
    [7] = "Omruc Tomb"
}

-- CORRIGIDO: precisa ser IDÊNTICA à função usada no globalevent,
-- senão os dois ficam calculando "dias" diferentes e o storage
-- nunca bate. O corte é às 7h da manhã local (globalevent roda 7:02).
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

local function getTodayTombs()
    local todayDay = getDayNumber()
    local slot = getSlot(todayDay)

    local storedDay = Game.getStorageValue(storageDayBase + slot)

    if storedDay ~= todayDay then
        return {}
    end

    local tomb1 = Game.getStorageValue(storageTomb1Base + slot)
    local tomb2 = Game.getStorageValue(storageTomb2Base + slot)

    local result = {}

    if tomb1 > 0 and tumbas[tomb1] then
        table.insert(result, tumbas[tomb1])
    end

    if tomb2 > 0 and tumbas[tomb2] then
        table.insert(result, tumbas[tomb2])
    end

    return result
end

function onSay(player, words, param)
    local playerId = player:getGuid()
    local currentTime = os.time()

    if lastUse[playerId] and currentTime - lastUse[playerId] < cooldownTime then
        local remainingTime = cooldownTime - (currentTime - lastUse[playerId])
        player:sendTextMessage(MESSAGE_STATUS_WARNING, "Please wait " .. remainingTime .. " seconds before using !tomb again.")
        return false
    end

    lastUse[playerId] = currentTime

    local todayTombs = getTodayTombs()

    if #todayTombs > 0 then
        player:sendTextMessage(
            MESSAGE_INFO_DESCR,
            "The tombs opened today are: " .. table.concat(todayTombs, " and ") .. "."
        )
    else
        player:sendTextMessage(MESSAGE_INFO_DESCR, "The daily tombs have not been selected yet.")
    end

    return false
end