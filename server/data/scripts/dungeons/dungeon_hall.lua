-- ============================================================
-- SISTEMA DE DUNGEONS - janela de selecao / teleporte pro hall
-- ============================================================

local DUNGEON_OPCODE = 147

local DUNGEONS = {
    [1] = { name = "Minotaur Madness", hallPosition = Position(31489, 31207, 8) },
    [2] = { name = "Forgotten Heros", hallPosition = Position(31487, 31320, 8) },
    [3] = { name = "Savage Natures", hallPosition = Position(31465, 31458, 8) },
    [4] = { name = "The Sealed Knowledge", hallPosition = Position(31484, 31587, 8) },
    [5] = { name = "Flesh Feast", hallPosition = Position(31419, 31732, 8) },
}

local DUNGEON_COOLDOWN = 1 * 60 -- 1 minuto
local DUNGEON_STORAGE_COOLDOWN_BASE = 787217 -- +1/+2/+3 por dungeon

-- mesmos numeros/logica de storage do dungeon_start.lua (nao
-- precisa compartilhar nada entre arquivos, storage e so um numero)
local STORAGE_LAST_ENTRY_TIME = 787360
local STORAGE_DAILY_COUNT = 787361
local STORAGE_DAILY_COUNT_DAY = 787362
local DUNGEON_ENTRY_COOLDOWN = 2 * 60 * 60
local DUNGEON_MAX_DAILY_ENTRIES = 5
local SERVER_SAVE_HOUR = 7

local function splitString(str, separator)
    local result = {}
    for part in str:gmatch("([^" .. separator .. "]+)") do
        table.insert(result, part)
    end
    return result
end

local function getDungeonDayNumber()
    local now = os.time()
    local date = os.date("*t", now)
    if date.hour < SERVER_SAVE_HOUR then
        now = now - 86400
    end
    local adjusted = os.date("*t", now)
    return (adjusted.year * 1000) + adjusted.yday
end

local function getDailyEntryCount(player)
    if player:getStorageValue(STORAGE_DAILY_COUNT_DAY) ~= getDungeonDayNumber() then
        return 0
    end
    local count = player:getStorageValue(STORAGE_DAILY_COUNT)
    return count > 0 and count or 0
end

-- NOVO: le o storage NA HORA (nunca guarda nada em memoria) e devolve
-- os 3 numeros - usado tanto pro !dungeons quanto pro pedido "request"
local function computeDungeonStatus(player)
    local now = os.time()
    local lastEntry = player:getStorageValue(STORAGE_LAST_ENTRY_TIME)
    local cooldownRemaining = 0

    if lastEntry > 0 then
        cooldownRemaining = math.max(0, (lastEntry + DUNGEON_ENTRY_COOLDOWN) - now)
    end

    local dailyCount = getDailyEntryCount(player)

    return cooldownRemaining, dailyCount, DUNGEON_MAX_DAILY_ENTRIES
end

-- "open": forca a janela abrir (usado pelo !dungeons)
local function sendDungeonOpen(player)
    local cooldownRemaining, dailyCount, dailyLimit = computeDungeonStatus(player)
    player:sendExtendedOpcode(DUNGEON_OPCODE, "open|" .. cooldownRemaining .. "|" .. dailyCount .. "|" .. dailyLimit)
end

-- "refresh": so atualiza os numeros SE a janela ja estiver aberta,
-- nunca forca abrir nada (usado pelo pedido periodico do client e
-- pelo dungeon_start.lua quando o player entra numa dungeon)
local function sendDungeonRefresh(player)
    local cooldownRemaining, dailyCount, dailyLimit = computeDungeonStatus(player)
    player:sendExtendedOpcode(DUNGEON_OPCODE, "refresh|" .. cooldownRemaining .. "|" .. dailyCount .. "|" .. dailyLimit)
end

local function tryJoinDungeon(player, dungeonId)
    local dungeon = DUNGEONS[dungeonId]
    if not dungeon then
        return
    end

    local storageKey = DUNGEON_STORAGE_COOLDOWN_BASE + dungeonId
    local lastUse = player:getStorageValue(storageKey)
    local now = os.time()

    if lastUse > 0 then
        local remaining = (lastUse + DUNGEON_COOLDOWN) - now
        if remaining > 0 then
            local minutes = math.ceil(remaining / 60)
            player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Voce precisa esperar mais " .. minutes .. " minuto(s) para usar o teleporte dessa dungeon novamente.")
            return
        end
    end

    local tile = player:getTile()
    if not tile or not tile:hasFlag(TILESTATE_PROTECTIONZONE) then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Voce precisa estar em uma Protection Zone para usar o teleporte de dungeons.")
        return
    end

    local fromPosition = player:getPosition()
    player:teleportTo(dungeon.hallPosition)
    fromPosition:sendMagicEffect(CONST_ME_TELEPORT)
    dungeon.hallPosition:sendMagicEffect(CONST_ME_TELEPORT)

    player:setStorageValue(storageKey, now)
end

local dungeonHall = CreatureEvent("DungeonHallOpcode")

function dungeonHall.onExtendedOpcode(player, opcode, buffer)
    if opcode ~= DUNGEON_OPCODE then
        return
    end

    local parts = splitString(buffer, "|")
    local action = parts[1]

    if action == "join" then
        tryJoinDungeon(player, tonumber(parts[2]))
        return
    end

    -- NOVO: client pede o cooldown/entradas atuais a qualquer momento
    -- (a janela chama isso sozinha de tempos em tempos enquanto ta
    -- aberta) - le o storage na hora e responde com "refresh", que
    -- nunca forca a janela abrir
    if action == "request" then
        sendDungeonRefresh(player)
        return
    end

    -- fallback: buffer sendo so o numero puro
    tryJoinDungeon(player, tonumber(buffer))
end

dungeonHall:register()

local dungeonLogin = CreatureEvent("DungeonHallLogin")

function dungeonLogin.onLogin(player)
    player:registerEvent("DungeonHallOpcode")
    return true
end

dungeonLogin:register()

local dungeonTalk = TalkAction("!dungeons", "/dungeons")

function dungeonTalk.onSay(player, words, param)
    sendDungeonOpen(player)
    return false
end

dungeonTalk:register()