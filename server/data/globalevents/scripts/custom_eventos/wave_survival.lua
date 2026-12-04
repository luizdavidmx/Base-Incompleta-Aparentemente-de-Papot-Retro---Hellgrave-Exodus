local WaveEvent = {
    eventRunning = false,
    eventOpen = false,
    currentWave = 0,
    totalMonsters = 0,
    lastAliveCount = 0,

    teleportDuration = 15 * 60 * 1000,
    waveTimeLimit = 30 * 60 * 1000,

    teleportPosition = Position(32041, 31848, 6),
    arenaCenter = Position(31741, 32022, 7),
    arenaRange = 100,
    templePosition = Position(32015, 31876, 6),

    teleportItemId = 28435,
    teleportActionId = 63358
}

local teleportItem = nil
local nextWaveCheck = nil
local waveTimerId = nil

local WAVE_RECORD_STORAGE = 98765444

local waves = {
    [1] = {name = "Zombie", amount = 10},
    [2] = {name = "Zombie", amount = 20},
    [3] = {name = "Zombie", amount = 30},
    [4] = {name = "Zombie", amount = 40},
    [5] = {name = "Zombie", amount = 50},
    [6] = {name = "Zombie", amount = 60},
    [7] = {name = "Zombie", amount = 70},
    [8] = {name = "Zombie", amount = 80},
    [9] = {name = "Zombie", amount = 90},
    [10] = {name = "Zombie", amount = 100},
    [11] = {name = "Zombie", amount = 110},
    [12] = {name = "Zombie", amount = 120},
    [13] = {name = "Zombie", amount = 130},
    [14] = {name = "Zombie", amount = 140},
    [15] = {name = "Zombie", amount = 150},
    [16] = {name = "Zombie", amount = 160},
    [17] = {name = "Zombie", amount = 170},
    [18] = {name = "Zombie", amount = 180},
    [19] = {name = "Zombie", amount = 190},
    [20] = {name = "Zombie", amount = 200},
    [21] = {name = "Zombie", amount = 210},
    [22] = {name = "Zombie", amount = 220},
    [23] = {name = "Zombie", amount = 230},
    [24] = {name = "Zombie", amount = 240},
    [25] = {name = "Zombie", amount = 250},
    [26] = {name = "Zombie", amount = 260},
    [27] = {name = "Zombie", amount = 270},
    [28] = {name = "Zombie", amount = 280},
    [29] = {name = "Zombie", amount = 290},
    [30] = {name = "Zombie", amount = 300},
    [31] = {name = "Zombie", amount = 310},
    [32] = {name = "Zombie", amount = 320},
    [33] = {name = "Zombie", amount = 330},
    [34] = {name = "Zombie", amount = 340},
    [35] = {name = "Zombie", amount = 350},
    [36] = {name = "Zombie", amount = 360},
    [37] = {name = "Zombie", amount = 370},
    [38] = {name = "Zombie", amount = 380},
    [39] = {name = "Zombie", amount = 390},
    [40] = {name = "Zombie", amount = 400},
    [41] = {name = "Zombie", amount = 410},
    [42] = {name = "Zombie", amount = 420},
    [43] = {name = "Zombie", amount = 430},
    [44] = {name = "Zombie", amount = 440},
    [45] = {name = "Zombie", amount = 450},
    [46] = {name = "Zombie", amount = 460},
    [47] = {name = "Zombie", amount = 470},
    [48] = {name = "Zombie", amount = 480},
    [49] = {name = "Zombie", amount = 490},
    [50] = {name = "Zombie", amount = 500},
    [51] = {name = "Zombie", amount = 510},
    [52] = {name = "Zombie", amount = 520},
    [53] = {name = "Zombie", amount = 530},
    [54] = {name = "Zombie", amount = 540},
    [55] = {name = "Zombie", amount = 550},
    [56] = {name = "Zombie", amount = 560},
    [57] = {name = "Zombie", amount = 570},
    [58] = {name = "Zombie", amount = 580},
    [59] = {name = "Zombie", amount = 590},
    [60] = {name = "Zombie", amount = 600},
    [61] = {name = "Zombie", amount = 610},
    [62] = {name = "Zombie", amount = 620},
    [63] = {name = "Zombie", amount = 630},
    [64] = {name = "Zombie", amount = 640},
    [65] = {name = "Zombie", amount = 650},
    [66] = {name = "Zombie", amount = 660},
    [67] = {name = "Zombie", amount = 670},
    [68] = {name = "Zombie", amount = 680},
    [69] = {name = "Zombie", amount = 690},
    [70] = {name = "Zombie", amount = 690},
}

local spawnCenters = {
    Position(31717, 32007, 7),
    Position(31756, 32030, 7),
    Position(31774, 32019, 7),
    Position(31781, 32044, 7),
    Position(31752, 32052, 7)
}

local spawnRadius = 2

local function getSpectators(playersOnly)
    return Game.getSpectators(
        WaveEvent.arenaCenter,
        false,
        playersOnly,
        WaveEvent.arenaRange,
        WaveEvent.arenaRange,
        WaveEvent.arenaRange,
        WaveEvent.arenaRange
    )
end

local function arenaHasPlayers()
    for _, c in ipairs(getSpectators(true)) do
        if c:isPlayer() then
            return true
        end
    end

    return false
end

local function sendArenaMessage(text)
    for _, c in ipairs(getSpectators(true)) do
        if c:isPlayer() then
            c:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, text)
        end
    end
end

local function countAliveMonsters()
    local count = 0

    for _, c in ipairs(getSpectators(false)) do
        if c:isMonster() and not c:getMaster() then
            count = count + 1
        end
    end

    return count
end

local function clearArena()
    for _, c in ipairs(getSpectators(false)) do
        if c:isMonster() and not c:getMaster() then
            c:remove()
        end
    end
end

local function removeTeleport()
    if teleportItem then
        teleportItem:remove()
        teleportItem = nil
    end
end

local function teleportPlayerToArena(player)
    if not player or not player:isPlayer() then
        return false
    end

    player:teleportTo(WaveEvent.arenaCenter)
    player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_ORANGE, "You joined Wave Survival. Wait for the first wave to begin.")

    applyInfiniteOnly(player)

    return true
end

local function resetEvent()
    EventJoinWindow.close("wave_survival")

    if nextWaveCheck then
        stopEvent(nextWaveCheck)
        nextWaveCheck = nil
    end

    if waveTimerId then
        stopEvent(waveTimerId)
        waveTimerId = nil
    end

    removeTeleport()

    WaveEvent.eventRunning = false
    WaveEvent.eventOpen = false
    WaveEvent.currentWave = 0
    WaveEvent.totalMonsters = 0
    WaveEvent.lastAliveCount = 0
end

local function startWaveTimer()
    if waveTimerId then
        stopEvent(waveTimerId)
    end

    waveTimerId = addEvent(function()
        if not WaveEvent.eventRunning then
            return
        end

        broadcastMessage("Wave Survival failed! Wave time exceeded.", MESSAGE_STATUS_WARNING)
        WaveEvent.close()
    end, WaveEvent.waveTimeLimit)
end

local function spawnWave(waveId)
    local wave = waves[waveId]

    if not wave then
        WaveEvent.close()
        return false
    end

    WaveEvent.currentWave = waveId
    WaveEvent.totalMonsters = wave.amount

    sendArenaMessage(
        "Wave " .. waveId ..
        " started! Kill " .. wave.amount ..
        " " .. wave.name .. (wave.amount > 1 and "s." or ".")
    )

    local spawned = 0
    local attempts = 0
    local maxAttempts = wave.amount * 60

    while spawned < wave.amount and attempts < maxAttempts do
        local center = spawnCenters[math.random(#spawnCenters)]

        local pos = Position(
            center.x + math.random(-spawnRadius, spawnRadius),
            center.y + math.random(-spawnRadius, spawnRadius),
            center.z
        )

        local tile = Tile(pos)

        if tile then
            local ground = tile:getGround()
            local topCreature = tile:getTopCreature()

            if ground and not topCreature then
                if Game.createMonster(wave.name, pos, false, true) then
                    spawned = spawned + 1
                end
            end
        end

        attempts = attempts + 1
    end

    WaveEvent.lastAliveCount = spawned
    startWaveTimer()

    return true
end

local function eventTick()
    if not WaveEvent.eventRunning then
        return
    end

    if not arenaHasPlayers() then
        clearArena()
        resetEvent()
        broadcastMessage("Wave Survival ended. No players in arena.", MESSAGE_STATUS_WARNING)
        return
    end

    local alive = countAliveMonsters()

    if alive ~= WaveEvent.lastAliveCount then
        local killed = WaveEvent.totalMonsters - alive

        sendArenaMessage(
            "Progress: " ..
            killed .. "/" .. WaveEvent.totalMonsters ..
            " " .. waves[WaveEvent.currentWave].name .. "s"
        )

        WaveEvent.lastAliveCount = alive
    end

    if alive <= 0 then
        for _, c in ipairs(getSpectators(true)) do
            if c:isPlayer() then
                local record = c:getStorageValue(WAVE_RECORD_STORAGE)

                if record < WaveEvent.currentWave then
                    c:setStorageValue(WAVE_RECORD_STORAGE, WaveEvent.currentWave)
                    c:sendTextMessage(
                        MESSAGE_STATUS_CONSOLE_ORANGE,
                        "New personal record! Wave " .. WaveEvent.currentWave
                    )
                end
            end
        end

        if waveTimerId then
            stopEvent(waveTimerId)
            waveTimerId = nil
        end

        sendArenaMessage("Wave " .. WaveEvent.currentWave .. " cleared!")
        spawnWave(WaveEvent.currentWave + 1)
    end

    nextWaveCheck = addEvent(eventTick, 1000)
end

function WaveEvent.close()
    EventJoinWindow.close("wave_survival")

    if not WaveEvent.eventRunning and not WaveEvent.eventOpen then
        return
    end

    clearArena()

    for _, c in ipairs(getSpectators(true)) do
        if c:isPlayer() then
            removeInfiniteOnly(c)
            c:teleportTo(WaveEvent.templePosition)
            c:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
        end
    end

    resetEvent()
    broadcastMessage("Wave Survival event ended!", MESSAGE_STATUS_WARNING)
end

EventJoinWindow.register({
    id = "wave_survival",
    name = "Wave Survival",

    canJoin = function(player)
        if WaveEvent.eventRunning then
            return false, "Wave Survival has already started."
        end

        if not WaveEvent.eventOpen then
            return false, "Wave Survival is not open."
        end

        if not teleportItem then
            return false, "Wave Survival teleport is not open."
        end

        return true
    end,

    onJoin = function(player)
        if WaveEvent.eventRunning then
            return false, "Wave Survival has already started."
        end

        if not WaveEvent.eventOpen then
            return false, "Wave Survival is not open."
        end

        return teleportPlayerToArena(player)
    end
})

local function startEvent()
    if WaveEvent.eventRunning then
        return
    end

    EventJoinWindow.close("wave_survival")

    WaveEvent.eventOpen = false

    removeTeleport()

    if not arenaHasPlayers() then
        broadcastMessage("Wave Survival canceled. No players joined.", MESSAGE_STATUS_WARNING)
        resetEvent()
        return
    end

    WaveEvent.eventRunning = true
    spawnWave(1)
    nextWaveCheck = addEvent(eventTick, 1000)
end

function WaveEvent.createTeleport()
    if WaveEvent.eventRunning or WaveEvent.eventOpen then
        return
    end

    resetEvent()
    clearArena()
    removeTeleport()

    WaveEvent.eventOpen = true
    WaveEvent.eventRunning = false

    teleportItem = Game.createItem(WaveEvent.teleportItemId, 1, WaveEvent.teleportPosition)

    if not teleportItem then
        print("[WaveEvent] Failed to create teleport item.")
        WaveEvent.eventOpen = false
        return
    end

    teleportItem:setActionId(WaveEvent.teleportActionId)

    broadcastMessage("Wave Survival teleport open for 15 minutes!", MESSAGE_STATUS_WARNING)

    EventJoinWindow.open("wave_survival", WaveEvent.teleportDuration / 1000)

    local totalMs = WaveEvent.teleportDuration

    local delay10 = totalMs - (10 * 60 * 1000)
    if delay10 > 0 then
        addEvent(function()
            if WaveEvent.eventOpen then
                broadcastMessage("[Wave Survival] The teleport will close in 10 minutes.", MESSAGE_STATUS_WARNING)
            end
        end, delay10)
    end

    local delay5 = totalMs - (5 * 60 * 1000)
    if delay5 > 0 then
        addEvent(function()
            if WaveEvent.eventOpen then
                broadcastMessage("[Wave Survival] The teleport will close in 5 minutes.", MESSAGE_STATUS_WARNING)
            end
        end, delay5)
    end

    local delay1 = totalMs - (1 * 60 * 1000)
    if delay1 > 0 then
        addEvent(function()
            if WaveEvent.eventOpen then
                broadcastMessage("[Wave Survival] The teleport will close in 1 minute!", MESSAGE_STATUS_WARNING)
            end
        end, delay1)
    end

    addEvent(function()
        removeTeleport()
        EventJoinWindow.close("wave_survival")

        broadcastMessage("Wave Survival started!", MESSAGE_STATUS_WARNING)
        startEvent()
    end, totalMs)
end

function onTime(interval)
    WaveEvent.createTeleport()
    return true
end