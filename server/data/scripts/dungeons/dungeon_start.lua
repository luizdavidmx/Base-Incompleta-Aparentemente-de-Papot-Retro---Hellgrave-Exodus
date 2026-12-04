-- ============================================================
-- SISTEMA DE DUNGEONS - alavanca, mobs, boss, puzzles, bau
-- DungeonRewardPools e GLOBAL (sem "local") de proposito - o
-- dungeon_hall.lua le essa mesma tabela pra mandar as rewards
-- pro client, sem precisar configurar 2x.
-- ============================================================

local DUNGEON_HUD_OPCODE = 148 -- mesmo numero no client (dungeon_hud.lua)
local DUNGEON_OPCODE = 147 -- mesmo numero da janela de selecao (dungeon_hall.lua/dungeons.lua)
local BARREL_ITEM_ID = 1770
local REWARD_CONTAINER_ID = 27896 -- bag que embala a reward do bau

local DUNGEON_KILL_PERCENT_REQUIRED = 0.7 -- % de mobs comuns pra liberar o TP do boss

local PUTRID_MEAT_ITEM_ID = 28951  -- "putrid meat", usada no bazin de entrada
local ROTTEN_MEAT_ITEM_ID = 28950  -- "rotten meat", dropada pelos summons do boss
local GATEKEEPER_TELEPORT_ITEM_ID = 8058 -- "mystic flame" - mesmo item ja usado nos outros teleportes de boss

-- Os bazins da sala do boss (Flesh Feast) sao um item comum (2603)
-- espalhado pelo mapa inteiro, entao checar por itemid pegaria QUALQUER
-- bazin do jogo - por isso o basinActionId (dentro do bossMechanic)
-- precisa ser configurado SO nesses 2 bazins, no map editor, igual ja e
-- feito com a alavanca/teleporte. Ja o bazin de ENTRADA nao usa action
-- nenhuma: e so um monte de putrid meat jogado no chao naquela posicao -
-- o teleporte do boss checa a pilha ali direto (ver dungeonBossTeleport).

local DUNGEONS = {
    [1] = {
        name = "Minotaur Madness",
        leverActionId = 62218,
        slotPositions = {
            Position(31494, 31207, 8),
            Position(31493, 31207, 8),
            Position(31492, 31207, 8),
            Position(31491, 31207, 8),
            Position(31490, 31207, 8),
        },
        entrancePosition = Position(31509, 31223, 8),
        hallPosition = Position(31487, 31207, 8),
        zoneFrom = Position(31498, 31208, 8),
        zoneTo = Position(31799, 31293, 8),
        bossRoomFrom = Position(31755, 31228, 8),
        bossRoomTo = Position(31778, 31250, 8),

        requiredTokenId = 28925,
        requiredTokenCount = 1,
        requiredLevel = 30,

        commonMobCount = 150,
        commonMobNames = { "Dungeon Minotaur", "Dungeon Minotaur Guard", "Dungeon Minotaur Mage", "Dungeon Minotaur Archer" },
        mobLabelPlural = "Minotaurs",

        boss = { position = Position(31766, 31238, 8), name = "Minotaur King" },
        bossTeleportActionId = 62228,
        bossEntrancePosition = Position(31761, 31238, 8),

        cursedCombinations = {
            { Position(31703, 31225, 8), Position(31725, 31251, 8) },
            { Position(31640, 31243, 8), Position(31700, 31228, 8) },
            { Position(31692, 31225, 8), Position(31721, 31237, 8) },
        },

        bossMechanic = {
            type = "crystal",
            crystalMonsterName = "Dungeon Crystal",
            crystalPositions = { Position(31770, 31240, 8) },
            triggerThreshold = 0.5,
            healPercent = 0.35,
        },
    },
    [2] = {
        name = "Forgotten Heros",
        leverActionId = 62219,
        slotPositions = {
            Position(31492, 31320, 8),
            Position(31491, 31320, 8),
            Position(31490, 31320, 8),
            Position(31489, 31320, 8),
            Position(31488, 31320, 8),
        },
        entrancePosition = Position(31522, 31341, 8),
        hallPosition = Position(31487, 31320, 8),
        zoneFrom = Position(31499, 31312, 8),
        zoneTo = Position(31784, 31424, 8),
        bossRoomFrom = Position(31747, 31348, 8),
        bossRoomTo = Position(31772, 31372, 8),

        requiredTokenId = 28925,
        requiredTokenCount = 2,
        requiredLevel = 60,

        commonMobCount = 80,
        commonMobNames = { "Forgotten Hero", "Forgotten Monk", "Forgotten Priestess" },
        mobLabelPlural = "Forgottens",

        boss = { position = Position(31760, 31360, 8), name = "Soulless Hero" },
        bossTeleportActionId = 62229,
        bossEntrancePosition = Position(31754, 31361, 8),

        -- puzzle: 4 crystal bloqueando corredor de 1 tile, so matar pra passar
        puzzleCrystalPositions = {
            Position(31573, 31402, 8),
            Position(31576, 31402, 8),
            Position(31593, 31404, 8),
            Position(31635, 31403, 8),
        },

        -- nunca fica invuneravel; aos 60%/20% invoca 4 priestess, cura
        -- 20-30% a cada 1s enquanto alguma estiver viva
        bossMechanic = {
            type = "healOverTime",
            summonMonsterName = "Soulless Priestess",
            summonPositions = {
                Position(31758, 31358, 8),
                Position(31762, 31358, 8),
                Position(31758, 31362, 8),
                Position(31762, 31362, 8),
            },
            triggerThresholds = { 0.6, 0.2 },
            healMinPercent = 0.20,
            healMaxPercent = 0.30,
            healIntervalMs = 1000,
        },
    },
    [3] = {
        name = "Savage Natures",
        leverActionId = 62220,
        slotPositions = {
            Position(31468, 31458, 8),
            Position(31467, 31458, 8),
            Position(31466, 31458, 8),
            Position(31465, 31458, 8),
            Position(31464, 31458, 8),
        },
        entrancePosition = Position(31512, 31549, 8),
        hallPosition = Position(31465, 31458, 8),
        zoneFrom = Position(31474, 31432, 8),
        zoneTo = Position(31841, 31592, 8),
        bossRoomFrom = Position(31775, 31454, 8),
        bossRoomTo = Position(31812, 31486, 8),

        requiredTokenId = 28925,
        requiredTokenCount = 3,
        requiredLevel = 90,

        commonMobCount = 50,
        commonMobNames = { "Savage Hydra", "Savage Spawn" },
        mobLabelPlural = "Savages",

        boss = { position = Position(31794, 31469, 8), name = "Unconquerable Hydra" },
        bossTeleportActionId = 62230,
        bossEntrancePosition = Position(31789, 31469, 8),

        -- puzzle: 1 barril por player nasce aqui, precisa ir pra
        -- barrelTargetPositions (qualquer combinacao das 5 serve)
        barrelSourcePositions = {
            Position(31503, 31543, 8),
            Position(31503, 31542, 8),
            Position(31503, 31541, 8),
            Position(31503, 31540, 8),
            Position(31503, 31539, 8),
            Position(31504, 31543, 8),
            Position(31504, 31542, 8),
            Position(31504, 31541, 8),
            Position(31504, 31540, 8),
            Position(31504, 31539, 8),
        },
        barrelTargetPositions = {
            Position(31718, 31487, 8),
            Position(31718, 31486, 8),
            Position(31720, 31480, 8),
            Position(31724, 31482, 8),
            Position(31725, 31482, 8),
        },

        bossMechanic = {
            type = "crystal",
            crystalMonsterName = "Dungeon Crystal",
            crystalPositions = {
                Position(31792, 31467, 8),
                Position(31796, 31467, 8),
                Position(31792, 31471, 8),
                Position(31796, 31471, 8),
            },
            triggerThreshold = 0.5,
            healPercent = 0.35,
        },
    },
    -- ============================================================
    -- The Sealed Knowledge (30 minutos, level 120, 4 estrelas)
    -- ============================================================
    [4] = {
        name = "The Sealed Knowledge",
        leverActionId = 62221,
        slotPositions = {
            Position(31486, 31588, 8),
            Position(31485, 31588, 8),
            Position(31484, 31588, 8),
            Position(31483, 31588, 8),
            Position(31482, 31588, 8),
        },
        entrancePosition = Position(31524, 31609, 8),
        hallPosition = Position(31484, 31587, 8),
        zoneFrom = Position(31493, 31599, 8),
        zoneTo = Position(31708, 31707, 8),
        bossRoomFrom = Position(31668, 31648, 8),
        bossRoomTo = Position(31693, 31674, 8),

        requiredTokenId = 28925,
        requiredTokenCount = 4,
        requiredLevel = 120,

        duration = 30 * 60, -- essa dungeon e de 30 minutos, nao 15

        commonMobCount = 90,
        commonMobNames = { "Madness Warlock", "Lunatic Infernalist" },
        mobLabelPlural = "Cultistas",

        -- Corrupted Yalahari: guardiao unico da sala do boss (~15k de
        -- vida antes do buff de jogadores). Precisa matar ELE (abre o
        -- teleporte no lugar onde caiu, via spawnDeferredBoss) E TAMBEM
        -- os 80% dos mobs comuns (igual as dungeons 1-3, sem skipKillGate
        -- aqui) - as duas coisas sao exigidas, matar so um nao basta.
        gatekeeper = {
            name = "Corrupted Yalahari",
            position = Position(31656, 31657, 8),
        },

        boss = { position = Position(31679, 31660, 8), name = "Insane Zarabustor" },
        bossTeleportActionId = 62231,
        bossEntrancePosition = Position(31679, 31655, 8),

        -- boss nasce invulneravel; o Dark Knowledge Book precisa ser
        -- destruido pra liberar o dano nele, e o livro renasce sozinho a
        -- cada bookIntervalMs independente de ter sido destruido ou nao.
        -- Em paralelo, a cada summonIntervalMs o boss invoca de summonMin
        -- a summonMax Lunatic Infernalist (sem relacao com o livro).
        bossMechanic = {
            type = "bookCycle",
            bookMonsterName = "Dark Knowledge Book", -- sempre nasce virado pro NORTH
            bookPositions = { Position(31679, 31658, 8) },
            bookIntervalMs = 3 * 60 * 1000,
            summonMonsterName = "Lunatic Infernalist",
            summonPositions = {
                Position(31684, 31658, 8),
                Position(31684, 31662, 8),
                Position(31676, 31658, 8),
                Position(31675, 31662, 8),
            },
            summonIntervalMs = 2 * 60 * 1000,
            summonMin = 2,
            summonMax = 4,
        },
    },
    -- ============================================================
    -- Flesh Feast (30 minutos, level 150, 5 estrelas)
    -- ============================================================
    [5] = {
        name = "Flesh Feast",
        leverActionId = 62222,
        slotPositions = {
            Position(31421, 31733, 8),
            Position(31420, 31733, 8),
            Position(31419, 31733, 8),
            Position(31418, 31733, 8),
            Position(31417, 31733, 8),
        },
        entrancePosition = Position(31501, 31760, 8),
        hallPosition = Position(31419, 31732, 8),
        zoneFrom = Position(31437, 31746, 8),
        zoneTo = Position(31793, 31898, 8),
        bossRoomFrom = Position(31727, 31789, 8),
        bossRoomTo = Position(31766, 31830, 8),

        requiredTokenId = 28925,
        requiredTokenCount = 5,
        requiredLevel = 150,

        duration = 30 * 60,

        commonMobCount = 100,
        commonMobNames = { "Hungry Dark Torturer", "Voracious Destroyer", "Insatiable Fury" },
        mobLabelPlural = "Famintos",

        -- gate de entrada do boss: precisa ter pelo menos entryMeatRequired
        -- putrid meat EMPILHADAS no chao do bazin de entrada (em vez do
        -- gate de 80%/70% de mobs comuns) - por isso skipKillGate = true.
        -- O teleporte do boss (dungeonBossTeleport) checa a pilha direto,
        -- nao precisa de Action nem de aid nesse bazin.
        skipKillGate = true,
        entryMeatRequired = 5,
        entryBasinPositions = { Position(31717, 31855, 8) },

        boss = { position = Position(31747, 31806, 8), name = "The Hungry Abyss" },
        bossTeleportActionId = 62232,
        bossEntrancePosition = Position(31746, 31809, 8),

        -- boss nasce invulneravel e invoca 2 minionMonsterName JUNTO com
        -- ele (spawnAbyssMinions roda na alavanca, ver mais abaixo). Cada
        -- summon solta rotten meat ao morrer; a carne precisa ser jogada
        -- (nao "usada") em cima dos 2 bazins da sala - qualquer item
        -- jogado num bazin e removido com efeito de fogo, mas so a
        -- rotten meat conta pro requisito. Com os 2 bazins alimentados
        -- (1 carne cada) o boss fica vulneravel e para de invocar; apos
        -- cycleIntervalMs ele invoca de novo e o ciclo se repete.
        bossMechanic = {
            type = "basinCycle",
            minionMonsterName = "Hungry Abyssal Torturer",
            minionPositions = {
                Position(31752, 31810, 8),
                Position(31742, 31810, 8),
            },
            basinPositions = {
                Position(31739, 31807, 8),
                Position(31757, 31808, 8),
            },
            basinActionId = 62242, -- aid colocado nos 2 bazins da sala do boss, no map editor
            cycleIntervalMs = 2 * 60 * 1000,
        },
    },
}

local DUNGEON_DURATION = 15 * 60 -- default (dungeons 1-3); 4 e 5 usam dungeon.duration (30 min)
local DUNGEON_ENTRY_COOLDOWN = 2 * 60 * 60 -- geral, todas as dungeons
local DUNGEON_MAX_DAILY_ENTRIES = 5
local DUNGEON_FREE_DAILY_ENTRIES = 3
local SERVER_SAVE_HOUR = 7

local BOSS_CHEST_ITEM_ID = 28926

-- pasta do log das rewards do bau (relativa a pasta do servidor; PRECISA existir)
local DUNGEON_REWARD_LOG_DIR = "data/auditoria_logs/dungeons/"

-- pool de recompensas de cada dungeon (item id + quantidade +
-- CHANCE relativa, peso maior = mais comum)
local DUNGEON_REWARD_POOLS = {
    [1] = {
        { id = 2160, count = 1, chance = 20 },
        { id = 28925, count = 1, chance = 20 },
        { id = 28408, count = 1, chance = 20 },
        { id = 28410, count = 1, chance = 20 },
        { id = 2476, count = 1, chance = 20 },
        { id = 2477, count = 1, chance = 20 },
        { id = 2463, count = 1, chance = 15 },
        { id = 2647, count = 1, chance = 15 },
        { id = 28944, count = 1, chance = 10 },
        { id = 28945, count = 1, chance = 10 },
        { id = 28946, count = 1, chance = 10 },
        { id = 2432, count = 1, chance = 8 },
        { id = 28454, count = 1, chance = 8 },
        { id = 2186, count = 1, chance = 8 },
        { id = 2191, count = 1, chance = 8 },
        { id = 11304, count = 1, chance = 2 },
        { id = 8871, count = 1, chance = 1 },
    },
    [2] = {
        { id = 2160, count = 3, chance = 20 },
        { id = 28925, count = 1, chance = 20 },
        { id = 28408, count = 1, chance = 20 },
        { id = 28410, count = 1, chance = 20 },
        { id = 2487, count = 1, chance = 18 },
        { id = 2488, count = 1, chance = 18 },
        { id = 2519, count = 1, chance = 15 },
        { id = 2188, count = 1, chance = 12 },
        { id = 2185, count = 1, chance = 12 },
        { id = 28939, count = 1, chance = 10 },
        { id = 28940, count = 1, chance = 10 },
        { id = 28941, count = 1, chance = 10 },
        { id = 28942, count = 1, chance = 10 },
        { id = 28943, count = 1, chance = 10 },
        { id = 28456, count = 1, chance = 5 },
        { id = 2656, count = 1, chance = 5 },
        { id = 2492, count = 1, chance = 2 },
        { id = 8891, count = 1, chance = 1 },
    },
    [3] = {
        { id = 2160, count = 5, chance = 10 },
        { id = 28925, count = 1, chance = 10 },
        { id = 28408, count = 1, chance = 10 },
        { id = 28410, count = 1, chance = 10 },
        { id = 28937, count = 1, chance = 10 },
        { id = 28938, count = 1, chance = 10 },
        { id = 8910, count = 1, chance = 5 },
        { id = 18412, count = 1, chance = 1 },
        { id = 8910, count = 1, chance = 1 },
        { id = 8910, count = 1, chance = 1 },
        { id = 15644, count = 1, chance = 1 },
    },
    [4] = {
        { id = 2160, count = 7, chance = 10 },
        { id = 28939, count = 1, chance = 10 },
        { id = 28940, count = 1, chance = 10 },
        { id = 28941, count = 1, chance = 10 },
        { id = 28942, count = 1, chance = 10 },
        { id = 28943, count = 1, chance = 10 },
        { id = 28944, count = 1, chance = 10 },
        { id = 28945, count = 1, chance = 10 },
        { id = 28946, count = 1, chance = 10 },
        { id = 8930, count = 1, chance = 1 },
        { id = 8924, count = 1, chance = 1 },
        { id = 8928, count = 1, chance = 1 },
        { id = 8854, count = 1, chance = 1 },
        { id = 8918, count = 1, chance = 1 },
    },
    [5] = {
        { id = 2160, count = 10, chance = 10 },
        { id = 28939, count = 1, chance = 10 },
        { id = 28940, count = 1, chance = 10 },
        { id = 28941, count = 1, chance = 10 },
        { id = 28942, count = 1, chance = 10 },
        { id = 28943, count = 1, chance = 10 },
        { id = 28944, count = 1, chance = 10 },
        { id = 28945, count = 1, chance = 10 },
        { id = 28946, count = 1, chance = 10 },
        { id = 8888, count = 1, chance = 1 },
        { id = 8881, count = 1, chance = 1 },
        { id = 8890, count = 1, chance = 1 },
        { id = 11302, count = 1, chance = 1 },
        { id = 18398, count = 1, chance = 1 },
        { id = 27695, count = 1, chance = 1 },
        { id = 28953, count = 1, chance = 1 },
    },
}

-- storages GLOBAIS do sistema (nao por dungeon)
local STORAGE_LAST_ENTRY_TIME = 787360
local STORAGE_DAILY_COUNT = 787361
local STORAGE_DAILY_COUNT_DAY = 787362
local STORAGE_BOSS_KILL_BASE = 787380 -- +1/+2/+3/+4/+5 por dungeon - CONFIRA colisao

local BUFF_BY_PLAYER_COUNT = { [1] = 0, [2] = 30, [3] = 60, [4] = 90, [5] = 120 }

local actionIdToDungeon = {}
for id, dungeon in pairs(DUNGEONS) do
    actionIdToDungeon[dungeon.leverActionId] = id
end

local teleportActionIdToDungeon = {}
for id, dungeon in pairs(DUNGEONS) do
    teleportActionIdToDungeon[dungeon.bossTeleportActionId] = id
end

local function pickWeightedReward(pool)
    local totalWeight = 0
    for _, reward in ipairs(pool) do
        totalWeight = totalWeight + (reward.chance or 1)
    end

    local roll = math.random(1, totalWeight)
    local cumulative = 0
    for _, reward in ipairs(pool) do
        cumulative = cumulative + (reward.chance or 1)
        if roll <= cumulative then
            return reward
        end
    end

    return pool[#pool]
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

local function addDailyEntry(player)
    local current = getDailyEntryCount(player)
    player:setStorageValue(STORAGE_DAILY_COUNT_DAY, getDungeonDayNumber())
    player:setStorageValue(STORAGE_DAILY_COUNT, current + 1)
end

-- estado em memoria de cada dungeon ativa
local activeDungeons = {}
local dungeonRunCounter = 0 -- NOVO: cada "activeDungeons[id]" ganha um runId unico,
-- pra ticks agendados de uma run anterior nao mexerem na run nova
-- que ocupou o mesmo dungeonId depois que a antiga acabou
local triggerCrystalPhase
local triggerSummonPhase
local healOverTimeTick
local bookTick
local zarabustorSummonTick
local abyssBasinPoll

local function isDungeonActive(dungeonId)
    return activeDungeons[dungeonId] ~= nil
end

local function positionKey(pos)
    return pos.x .. "," .. pos.y .. "," .. pos.z
end

-- comparacao de posicao usada pelo bazin da sala do boss como fallback
local function positionsMatch(a, b)
    return a and b and a.x == b.x and a.y == b.y and a.z == b.z
end

local function isAtAnyPosition(pos, list)
    if not pos or not list then
        return false
    end
    for _, p in ipairs(list) do
        if positionsMatch(pos, p) then
            return true
        end
    end
    return false
end

local function getPlayersOnSlots(dungeon)
    local players = {}
    for _, pos in ipairs(dungeon.slotPositions) do
        local tile = Tile(pos)
        if tile then
            local creature = tile:getTopCreature()
            if creature and creature:isPlayer() then
                table.insert(players, creature)
            end
        end
    end
    return players
end

-- varre a zona inteira: usado pelo watchdog e pra checar quem
-- estava vivo/presente na hora da morte do boss (reward)
local function getPlayersInZone(dungeon)
    local players = {}
    for z = dungeon.zoneFrom.z, dungeon.zoneTo.z do
        for x = dungeon.zoneFrom.x, dungeon.zoneTo.x do
            for y = dungeon.zoneFrom.y, dungeon.zoneTo.y do
                local tile = Tile(Position(x, y, z))
                if tile then
                    local creatures = tile:getCreatures()
                    if creatures then
                        for _, creature in ipairs(creatures) do
                            if creature:isPlayer() then
                                table.insert(players, creature)
                            end
                        end
                    end
                end
            end
        end
    end
    return players
end

local function sendToAll(players, message)
    for _, player in ipairs(players) do
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, message)
    end
end

local function sendHudOpcode(player, message)
    player:sendExtendedOpcode(DUNGEON_HUD_OPCODE, message)
end

local function findDungeonByBossId(bossId)
    for dungeonId, instance in pairs(activeDungeons) do
        if instance.bossMonsterId == bossId then
            return dungeonId, instance
        end
    end
    return nil, nil
end

-- acha em qual dungeon ativa um player esta
local function findDungeonByPlayerId(playerId)
    for dungeonId, instance in pairs(activeDungeons) do
        for _, pid in ipairs(instance.players) do
            if pid == playerId then
                return dungeonId, instance
            end
        end
    end
    return nil, nil
end

local function isPositionInBox(pos, boxFrom, boxTo)
    if not boxFrom or not boxTo then
        return false
    end
    return pos.x >= boxFrom.x and pos.x <= boxTo.x
        and pos.y >= boxFrom.y and pos.y <= boxTo.y
        and pos.z >= boxFrom.z and pos.z <= boxTo.z
end

local function isTileGoodForSpawn(tile)
    if not tile or not tile:getGround() then
        return false
    end
    if tile:hasFlag(TILESTATE_PROTECTIONZONE) or tile:hasFlag(TILESTATE_BLOCKSOLID) then
        return false
    end
    return not tile:getTopCreature()
end

-- sorteia tile FORA da sala do boss (excludeFrom/excludeTo)
local function getRandomWalkableTile(zoneFrom, zoneTo, excludeFrom, excludeTo, maxAttempts)
    maxAttempts = maxAttempts or 30
    for _ = 1, maxAttempts do
        local pos = Position(math.random(zoneFrom.x, zoneTo.x), math.random(zoneFrom.y, zoneTo.y), math.random(zoneFrom.z, zoneTo.z))
        if not isPositionInBox(pos, excludeFrom, excludeTo) and isTileGoodForSpawn(Tile(pos)) then
            return pos
        end
    end
    return nil
end

local function spawnDungeonMonsters(dungeon, buffPercent)
    local commonIds = {}
    local bossId = nil
    local multiplier = 1 + (buffPercent / 100)

    local function spawnAt(position, name, isBoss)
        if not position or not name then
            return nil
        end

        local monster = Game.createMonster(name, position, false, true)
        if not monster then
            return nil
        end

        local newMaxHealth = math.floor(monster:getMaxHealth() * multiplier)
        monster:setMaxHealth(newMaxHealth)
        monster:setHealth(newMaxHealth)

        if isBoss then
            monster:registerEvent("DungeonBossHealthChange")
            monster:registerEvent("DungeonBossDeath")
        else
            monster:registerEvent("DungeonMonsterDeath")
        end

        return monster:getId()
    end

    for i = 1, dungeon.commonMobCount do
        local name = dungeon.commonMobNames[math.random(1, #dungeon.commonMobNames)]
        local position = getRandomWalkableTile(dungeon.zoneFrom, dungeon.zoneTo, dungeon.bossRoomFrom, dungeon.bossRoomTo)
        local id = spawnAt(position, name, false)
        if id then
            table.insert(commonIds, id)
        end
    end

    if dungeon.boss and not dungeon.gatekeeper then
        bossId = spawnAt(dungeon.boss.position, dungeon.boss.name, true)
    end

    return commonIds, bossId
end

local function spawnPuzzleCrystals(dungeon, buffPercent)
    local ids = {}
    if not dungeon.puzzleCrystalPositions then
        return ids
    end

    local multiplier = 1 + (buffPercent / 100)
    for _, pos in ipairs(dungeon.puzzleCrystalPositions) do
        local crystal = Game.createMonster("Dungeon Crystal", pos, false, true)
        if crystal then
            crystal:setDirection(NORTH)
            local newMaxHealth = math.floor(crystal:getMaxHealth() * multiplier)
            crystal:setMaxHealth(newMaxHealth)
            crystal:setHealth(newMaxHealth)
            table.insert(ids, crystal:getId())
        end
    end
    return ids
end

local function spawnPuzzleBarrels(dungeon, playerCount)
    if not dungeon.barrelSourcePositions then
        return
    end
    for i = 1, playerCount * 2 do
        local pos = dungeon.barrelSourcePositions[i]
        if pos then
            Game.createItem(BARREL_ITEM_ID, 1, pos)
        end
    end
end

local function countBarrelsOnTargets(dungeon)
    if not dungeon.barrelTargetPositions then
        return 0
    end
    local count = 0
    for _, pos in ipairs(dungeon.barrelTargetPositions) do
        local tile = Tile(pos)
        if tile and tile:getItemById(BARREL_ITEM_ID) then
            count = count + 1
        end
    end
    return count
end

-- sorteia 1 das combinacoes do puzzle do labirinto
local function pickCursedPositions(dungeon)
    local active = {}
    if not dungeon.cursedCombinations or #dungeon.cursedCombinations == 0 then
        return active
    end
    local chosen = dungeon.cursedCombinations[math.random(1, #dungeon.cursedCombinations)]
    for _, pos in ipairs(chosen) do
        active[positionKey(pos)] = true
    end
    return active
end

-- ------------------------------------------------------------
-- guardiao unico (Corrupted Yalahari) - The Sealed Knowledge
-- ------------------------------------------------------------
local function spawnGatekeeper(dungeon, buffPercent)
    if not dungeon.gatekeeper then
        return nil
    end

    local multiplier = 1 + (buffPercent / 100)
    local gatekeeper = Game.createMonster(dungeon.gatekeeper.name, dungeon.gatekeeper.position, false, true)
    if not gatekeeper then
        return nil
    end

    local newMaxHealth = math.floor(gatekeeper:getMaxHealth() * multiplier)
    gatekeeper:setMaxHealth(newMaxHealth)
    gatekeeper:setHealth(newMaxHealth)
    gatekeeper:registerEvent("DungeonGatekeeperDeath")

    return gatekeeper:getId()
end

-- ------------------------------------------------------------
-- Dark Knowledge Book - The Sealed Knowledge (Insane Zarabustor)
-- sempre nasce virado pro NORTH, igual ao Dungeon Crystal
-- ------------------------------------------------------------
local function spawnBook(dungeonId)
    local instance = activeDungeons[dungeonId]
    if not instance then
        return
    end

    local dungeon = DUNGEONS[dungeonId]
    local mechanic = dungeon.bossMechanic
    local multiplier = 1 + (instance.buffPercent / 100)

    if instance.bookMonsterId then
        local oldBook = Creature(instance.bookMonsterId)
        if oldBook then
            oldBook:remove()
        end
    end

    local pos = mechanic.bookPositions[1]
    local book = Game.createMonster(mechanic.bookMonsterName, pos, false, true)
    if book then
        book:setDirection(NORTH)
        local newMaxHealth = math.floor(book:getMaxHealth() * multiplier)
        book:setMaxHealth(newMaxHealth)
        book:setHealth(newMaxHealth)
        book:registerEvent("DungeonBookDeath")
        instance.bookMonsterId = book:getId()
    else
        instance.bookMonsterId = nil
    end

    instance.bossInvulnerable = true
end

-- ------------------------------------------------------------
-- summons do The Hungry Abyss - Flesh Feast
-- boss (re)fica invulneravel e invoca os 2 minions; cada um solta
-- rotten meat ao morrer (ver DungeonAbyssMinionDeath)
-- ------------------------------------------------------------
local function spawnAbyssMinions(dungeonId, runId)
    local instance = activeDungeons[dungeonId]
    if not instance or instance.runId ~= runId then
        return
    end

    local dungeon = DUNGEONS[dungeonId]
    local mechanic = dungeon.bossMechanic
    local multiplier = 1 + (instance.buffPercent / 100)

    instance.abyssMinionIds = {}
    instance.abyssMeatBurned = 0
    instance.bossInvulnerable = true

    for _, pos in ipairs(mechanic.minionPositions) do
        local minion = Game.createMonster(mechanic.minionMonsterName, pos, false, true)
        if minion then
            local newMaxHealth = math.floor(minion:getMaxHealth() * multiplier)
            minion:setMaxHealth(newMaxHealth)
            minion:setHealth(newMaxHealth)
            minion:registerEvent("DungeonAbyssMinionDeath")
            table.insert(instance.abyssMinionIds, minion:getId())
        else
            -- NOVO: aviso de debug se o summon nao conseguir nascer
            -- (tile bloqueada/invalida no mapa, nome errado, etc.)
            for _, playerId in ipairs(instance.players) do
                local p = Player(playerId)
                if p then
                    p:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "[debug] Falha ao criar '" .. mechanic.minionMonsterName .. "' em " .. pos.x .. "," .. pos.y .. "," .. pos.z .. " - confira a tile no mapa.")
                end
            end
        end
    end

    for _, playerId in ipairs(instance.players) do
        local p = Player(playerId)
        if p then
            p:sendTextMessage(MESSAGE_EVENT_ADVANCE, "O boss invocou reforcos e ficou invulneravel! Mate-os, pegue a rotten meat e jogue nos dois bazins da sala.")
        end
    end
end

-- ------------------------------------------------------------
-- checa os 2 bazins da sala do Hungry Abyss a cada 1s e "queima"
-- (remove + efeito de fogo) qualquer item que esteja em cima deles -
-- o additem via MoveEvent nao disparava nesse fork, entao aqui a
-- gente le a tile diretamente, igual o bazin de entrada ja faz na
-- hora do teleporte. Se o item for rotten meat, TAMBEM conta pro
-- requisito - 2 no total, NAO IMPORTA em qual dos dois bazins caem
-- (pode ser 1 em cada ou os 2 no mesmo, tanto faz).
-- ------------------------------------------------------------
abyssBasinPoll = function(dungeonId, runId)
    local instance = activeDungeons[dungeonId]
    if not instance or instance.runId ~= runId then
        return
    end

    local dungeon = DUNGEONS[dungeonId]
    local mechanic = dungeon.bossMechanic

    if mechanic.type == "basinCycle" then
        for _, basinPos in ipairs(mechanic.basinPositions) do
            local tile = Tile(basinPos)
            if tile then
                for i = tile:getThingCount() - 1, 1, -1 do -- indice 0 e o chao, pula ele
                    local thing = tile:getThing(i)
                    if thing and thing:isItem() and thing:getActionId() ~= mechanic.basinActionId then
                        local itemId = thing:getId()
                        basinPos:sendMagicEffect(CONST_ME_FIREATTACK)
                        thing:remove()

                        if itemId == ROTTEN_MEAT_ITEM_ID and instance.bossInvulnerable then
                            instance.abyssMeatBurned = (instance.abyssMeatBurned or 0) + 1
                            local meatRequired = #mechanic.basinPositions

                            if instance.abyssMeatBurned >= meatRequired then
                                instance.bossInvulnerable = false
                                for _, playerId in ipairs(instance.players) do
                                    local p = Player(playerId)
                                    if p then
                                        p:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Os bazins foram alimentados! O boss esta vulneravel e parou de invocar.")
                                    end
                                end
                                addEvent(spawnAbyssMinions, mechanic.cycleIntervalMs, dungeonId, runId)
                            else
                                for _, playerId in ipairs(instance.players) do
                                    local p = Player(playerId)
                                    if p then
                                        p:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Bazin alimentado (" .. instance.abyssMeatBurned .. "/" .. meatRequired .. ").")
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    addEvent(abyssBasinPoll, 1000, dungeonId, runId)
end

-- ------------------------------------------------------------
-- nasce do boss ADIADO ate o gatekeeper morrer (The Sealed
-- Knowledge) - ate la o Insane Zarabustor nem existe, entao nao
-- fica sumonando Infernalist enquanto o pessoal ainda ta indo la
-- ------------------------------------------------------------
local function spawnDeferredBoss(dungeonId, runId)
    local instance = activeDungeons[dungeonId]
    if not instance or instance.runId ~= runId or instance.bossMonsterId then
        return
    end

    local dungeon = DUNGEONS[dungeonId]
    local multiplier = 1 + (instance.buffPercent / 100)

    local boss = Game.createMonster(dungeon.boss.name, dungeon.boss.position, false, true)
    if not boss then
        return
    end

    local newMaxHealth = math.floor(boss:getMaxHealth() * multiplier)
    boss:setMaxHealth(newMaxHealth)
    boss:setHealth(newMaxHealth)
    boss:registerEvent("DungeonBossHealthChange")
    boss:registerEvent("DungeonBossDeath")
    instance.bossMonsterId = boss:getId()

    for _, playerId in ipairs(instance.players) do
        local p = Player(playerId)
        if p then
            p:sendTextMessage(MESSAGE_EVENT_ADVANCE, dungeon.boss.name .. " desperta!")
        end
    end

    if dungeon.bossMechanic.type == "bookCycle" then
        spawnBook(dungeonId)
        addEvent(bookTick, dungeon.bossMechanic.bookIntervalMs, dungeonId, runId)
        addEvent(zarabustorSummonTick, dungeon.bossMechanic.summonIntervalMs, dungeonId, runId)
    elseif dungeon.bossMechanic.type == "basinCycle" then
        addEvent(spawnAbyssMinions, 500, dungeonId, runId)
        addEvent(abyssBasinPoll, 1000, dungeonId, runId)
    elseif dungeon.bossMechanic.type == "healOverTime" then
        addEvent(healOverTimeTick, dungeon.bossMechanic.healIntervalMs or 3000, dungeonId, runId)
    end
end

-- cria o teleporte com um pequeno atraso (da tempo do engine terminar
-- de colocar corpo/sangue na tile) e limpa TUDO que nao for o chao
-- antes de criar - assim o teleporte sempre fica por cima
local function createGatekeeperTeleport(dungeonId, position, runId)
    local instance = activeDungeons[dungeonId]
    if not instance or instance.runId ~= runId then
        return
    end

    local dungeon = DUNGEONS[dungeonId]
    local tile = Tile(position)

    if tile then
        for i = tile:getThingCount() - 1, 1, -1 do -- indice 0 e o chao, pula ele
            local thing = tile:getThing(i)
            if thing and thing:isItem() then
                thing:remove()
            end
        end
    end

    local teleport = Game.createItem(GATEKEEPER_TELEPORT_ITEM_ID, 1, position)
    if teleport then
        teleport:setActionId(dungeon.bossTeleportActionId)
        instance.gatekeeperTeleportPosition = position
    end
end

-- remove o teleporte criado onde o gatekeeper morreu (fim de dungeon)
local function removeGatekeeperTeleport(instance)
    if not instance.gatekeeperTeleportPosition then
        return
    end
    local tile = Tile(instance.gatekeeperTeleportPosition)
    if tile then
        local teleport = tile:getItemById(GATEKEEPER_TELEPORT_ITEM_ID)
        if teleport then
            teleport:remove()
        end
    end
end

local function removeCommonMonsters(instance)
    if not instance.monsters then
        return
    end
    for _, monsterId in ipairs(instance.monsters) do
        local monster = Creature(monsterId)
        if monster then
            monster:remove()
        end
    end
end

local function removeBossMinions(instance)
    if instance.crystalMonsterIds then
        for _, id in ipairs(instance.crystalMonsterIds) do
            local crystal = Creature(id)
            if crystal then
                crystal:remove()
            end
        end
    end
    if instance.priestessIds then
        for _, id in ipairs(instance.priestessIds) do
            local minion = Creature(id)
            if minion then
                minion:remove()
            end
        end
    end
    if instance.gatekeeperId then
        local gatekeeper = Creature(instance.gatekeeperId)
        if gatekeeper then
            gatekeeper:remove()
        end
    end
    if instance.bookMonsterId then
        local book = Creature(instance.bookMonsterId)
        if book then
            book:remove()
        end
    end
    if instance.zarabustorMinionIds then
        for _, id in ipairs(instance.zarabustorMinionIds) do
            local minion = Creature(id)
            if minion then
                minion:remove()
            end
        end
    end
    if instance.abyssMinionIds then
        for _, id in ipairs(instance.abyssMinionIds) do
            local minion = Creature(id)
            if minion then
                minion:remove()
            end
        end
    end
    removeGatekeeperTeleport(instance)
end

local function removePuzzleLeftovers(dungeonId, instance)
    local dungeon = DUNGEONS[dungeonId]

    if instance.puzzleMonsterIds then
        for _, id in ipairs(instance.puzzleMonsterIds) do
            local monster = Creature(id)
            if monster then
                monster:remove()
            end
        end
    end

    local barrelPositions = {}
    if dungeon.barrelSourcePositions then
        for _, pos in ipairs(dungeon.barrelSourcePositions) do
            table.insert(barrelPositions, pos)
        end
    end
    if dungeon.barrelTargetPositions then
        for _, pos in ipairs(dungeon.barrelTargetPositions) do
            table.insert(barrelPositions, pos)
        end
    end

    for _, pos in ipairs(barrelPositions) do
        local tile = Tile(pos)
        if tile then
            local barrel = tile:getItemById(BARREL_ITEM_ID)
            if barrel then
                barrel:remove()
            end
        end
    end
end

local function removeDungeonMonsters(dungeonId, instance)
    removeCommonMonsters(instance)
    if instance.bossMonsterId then
        local boss = Creature(instance.bossMonsterId)
        if boss then
            boss:remove()
        end
    end
    removeBossMinions(instance)
    removePuzzleLeftovers(dungeonId, instance)
end

-- ------------------------------------------------------------
-- Alavanca
-- ------------------------------------------------------------
local dungeonLever = Action()

function dungeonLever.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local dungeonId = actionIdToDungeon[item:getActionId()]
    if not dungeonId then
        return false
    end

    local dungeon = DUNGEONS[dungeonId]

    if isDungeonActive(dungeonId) then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Essa dungeon ja esta em andamento. Aguarde terminar.")
        return true
    end

    local players = getPlayersOnSlots(dungeon)
    if #players == 0 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Nenhum jogador esta nas posicoes da dungeon.")
        return true
    end

    local now = os.time()
    local missingItem, onCooldown, dailyLimitReached, lowLevel, entryCounts = {}, {}, {}, {}, {}

    for _, p in ipairs(players) do
        local pid = p:getId()
        entryCounts[pid] = getDailyEntryCount(p)

        if p:getLevel() < dungeon.requiredLevel then
            table.insert(lowLevel, p:getName())
        end

        local lastEntry = p:getStorageValue(STORAGE_LAST_ENTRY_TIME)
        if lastEntry > 0 and (lastEntry + DUNGEON_ENTRY_COOLDOWN) > now then
            table.insert(onCooldown, p:getName())
        end

        if entryCounts[pid] >= DUNGEON_MAX_DAILY_ENTRIES then
            table.insert(dailyLimitReached, p:getName())
        elseif entryCounts[pid] >= DUNGEON_FREE_DAILY_ENTRIES then
            if p:getItemCount(dungeon.requiredTokenId) < dungeon.requiredTokenCount then
                table.insert(missingItem, p:getName())
            end
        end
    end

    if #missingItem > 0 or #onCooldown > 0 or #dailyLimitReached > 0 or #lowLevel > 0 then
        local msg = "A dungeon nao pode comecar:"
        if #lowLevel > 0 then
            msg = msg .. "\nNivel minimo " .. dungeon.requiredLevel .. " necessario: " .. table.concat(lowLevel, ", ")
        end
        if #missingItem > 0 then
            msg = msg .. "\nSem ticket suficiente: " .. table.concat(missingItem, ", ")
        end
        if #onCooldown > 0 then
            msg = msg .. "\nEm cooldown: " .. table.concat(onCooldown, ", ")
        end
        if #dailyLimitReached > 0 then
            msg = msg .. "\nJa fez o maximo de " .. DUNGEON_MAX_DAILY_ENTRIES .. " entradas hoje: " .. table.concat(dailyLimitReached, ", ")
        end
        sendToAll(players, msg)
        return true
    end

    local playerIds = {}
    local buffPercent = BUFF_BY_PLAYER_COUNT[#players] or 0

    local commonMonsterIds, bossMonsterId = spawnDungeonMonsters(dungeon, buffPercent)
    local puzzleMonsterIds = spawnPuzzleCrystals(dungeon, buffPercent)
    spawnPuzzleBarrels(dungeon, #players)
    local gatekeeperId = spawnGatekeeper(dungeon, buffPercent)

    local totalMobs = math.ceil(#commonMonsterIds * DUNGEON_KILL_PERCENT_REQUIRED)
    local duration = dungeon.duration or DUNGEON_DURATION -- por dungeon (30 min nas novas)

    for _, p in ipairs(players) do
        if entryCounts[p:getId()] >= DUNGEON_FREE_DAILY_ENTRIES then
            p:removeItem(dungeon.requiredTokenId, dungeon.requiredTokenCount)
        end

        addDailyEntry(p)
        p:setStorageValue(STORAGE_LAST_ENTRY_TIME, now)
        table.insert(playerIds, p:getId())

        p:registerEvent("DungeonPlayerDeath")
        p:teleportTo(dungeon.entrancePosition)
        dungeon.entrancePosition:sendMagicEffect(CONST_ME_TELEPORT)

        sendHudOpcode(p, "start|" .. duration .. "|0|" .. totalMobs)

        -- NOVO: avisa a janela de selecao (se estiver aberta) que o
        -- cooldown/entradas mudaram, sem forcar ela abrir (diferente
        -- do "open") - resolve a janela ficar mostrando "Pronto"/0
        -- depois que o player ja entrou numa dungeon
        p:sendExtendedOpcode(DUNGEON_OPCODE, "refresh|" .. DUNGEON_ENTRY_COOLDOWN .. "|" .. getDailyEntryCount(p) .. "|" .. DUNGEON_MAX_DAILY_ENTRIES)
    end

    dungeonRunCounter = dungeonRunCounter + 1
    local runId = dungeonRunCounter

    activeDungeons[dungeonId] = {
        runId = runId,
        startTime = now,
        players = playerIds,
        buffPercent = buffPercent,
        monsters = commonMonsterIds,
        puzzleMonsterIds = puzzleMonsterIds,
        activeCursedPositions = pickCursedPositions(dungeon),
        bossMonsterId = bossMonsterId,
        totalMobs = totalMobs,
        killCount = 0,
        bossUnlocked = dungeon.skipKillGate or false,
        bossDamagers = {},
        bossInvulnerable = false,
        crystalPhaseUsed = false,
        crystalMonsterIds = {},
        priestessIds = {},
        healPhasesUsed = {},
        -- estado especifico das dungeons 4 e 5
        gatekeeperId = gatekeeperId,
        gatekeeperTeleportPosition = nil,
        bookMonsterId = nil,
        zarabustorMinionIds = {},
        abyssMinionIds = {},
        abyssMeatBurned = 0,
    }

    -- dungeons com gatekeeper (The Sealed Knowledge) nao iniciam o boss
    -- aqui - ele so nasce em spawnDeferredBoss, quando o PRIMEIRO
    -- player entra de fato na sala (ver dungeonBossTeleport). Se
    -- nascesse na morte do gatekeeper, o boss ficaria sumonando
    -- Infernalist sozinho enquanto o resto do grupo ainda termina o
    -- resto da dungeon. Todas as outras (incluindo Flesh Feast)
    -- iniciam o mecanismo do boss ja aqui, junto com o proprio boss.
    if not dungeon.gatekeeper then
        if dungeon.bossMechanic.type == "healOverTime" then
            addEvent(healOverTimeTick, dungeon.bossMechanic.healIntervalMs or 3000, dungeonId, runId)
        elseif dungeon.bossMechanic.type == "bookCycle" then
            spawnBook(dungeonId)
            addEvent(bookTick, dungeon.bossMechanic.bookIntervalMs, dungeonId, runId)
            addEvent(zarabustorSummonTick, dungeon.bossMechanic.summonIntervalMs, dungeonId, runId)
        elseif dungeon.bossMechanic.type == "basinCycle" then
            addEvent(spawnAbyssMinions, 500, dungeonId, runId)
            addEvent(abyssBasinPoll, 1000, dungeonId, runId)
        end
    end

    if dungeon.gatekeeper then
        sendToAll(players, "Uma criatura poderosa (" .. dungeon.gatekeeper.name .. ") guarda a entrada da sala do boss. Derrote-a para poder avancar.")
    end
    if dungeon.entryMeatRequired then
        sendToAll(players, "Para acessar o boss, e preciso ter pelo menos " .. dungeon.entryMeatRequired .. " putrid meat empilhadas no bazin de entrada - jogue a carne no chao ali antes de atravessar o teleporte. A pilha e consumida por completo a cada passagem, entao cada jogador precisa repor a carne antes de tentar passar.")
    end

    sendToAll(players, "A dungeon comecou! Voces tem " .. math.floor(duration / 60) .. " minutos para completa-la. Buff dos monstros: +" .. buffPercent .. "%.")
    return true
end

dungeonLever:aid(
    DUNGEONS[1].leverActionId,
    DUNGEONS[2].leverActionId,
    DUNGEONS[3].leverActionId,
    DUNGEONS[4].leverActionId,
    DUNGEONS[5].leverActionId
)
dungeonLever:register()

-- ------------------------------------------------------------
-- Morte de mob comum: conta pro %, libera o boss
-- (Flesh Feast tem skipKillGate = true e nao usa esse gate)
-- ------------------------------------------------------------
local dungeonMonsterDeath = CreatureEvent("DungeonMonsterDeath")

function dungeonMonsterDeath.onDeath(monster)
    local monsterId = monster:getId()

    for dungeonId, instance in pairs(activeDungeons) do
        for i, id in ipairs(instance.monsters) do
            if id == monsterId then
                table.remove(instance.monsters, i)
                instance.killCount = instance.killCount + 1
                local dungeon = DUNGEONS[dungeonId]

                for _, playerId in ipairs(instance.players) do
                    local p = Player(playerId)
                    if p then
                        p:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Voce matou " .. instance.killCount .. "/" .. instance.totalMobs .. " " .. dungeon.mobLabelPlural .. ".")
                        sendHudOpcode(p, "update|" .. instance.killCount .. "|" .. instance.totalMobs)
                    end
                end

                if instance.killCount >= instance.totalMobs and not instance.bossUnlocked and not dungeon.skipKillGate then
                    instance.bossUnlocked = true
                    for _, playerId in ipairs(instance.players) do
                        local p = Player(playerId)
                        if p then
                            p:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Monstros suficientes derrotados! O teleporte para o boss foi liberado.")
                            sendHudOpcode(p, "unlocked")
                        end
                    end
                end

                return true
            end
        end
    end

    return true
end

dungeonMonsterDeath:register()

-- ------------------------------------------------------------
-- Teleporte pro boss: checa % morto + (Hydra) barris colocados
-- + (Flesh Feast) pilha de putrid meat no bazin de entrada
-- ------------------------------------------------------------
local dungeonBossTeleport = MoveEvent()

function dungeonBossTeleport.onStepIn(creature, item, position, fromPosition)
    if not creature:isPlayer() then
        return true
    end

    local dungeonId = teleportActionIdToDungeon[item:getActionId()]
    if not dungeonId then
        return true
    end

    local dungeon = DUNGEONS[dungeonId]
    local instance = activeDungeons[dungeonId]

    if not instance or not instance.bossUnlocked then
        creature:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Derrote mais monstros da dungeon antes de acessar o boss.")
        creature:teleportTo(fromPosition)
        return true
    end

    if dungeon.barrelTargetPositions then
        local barrelsPlaced = countBarrelsOnTargets(dungeon)
        local barrelsNeeded = #instance.players
        if barrelsPlaced < barrelsNeeded then
            creature:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Posicione todos os barris nas marcacoes antes de acessar o boss. (" .. barrelsPlaced .. "/" .. barrelsNeeded .. ")")
            creature:teleportTo(fromPosition)
            return true
        end
    end

    -- Flesh Feast - precisa ter pelo menos entryMeatRequired putrid meat
    -- EMPILHADAS no bazin de entrada (jogadas no chao, nao "usadas" uma
    -- a uma). Ao passar, a pilha inteira e consumida - mesmo que tenha
    -- mais que o minimo. O proximo jogador precisa repor a carne antes
    -- de tentar passar (por isso "um a um": joga, passa, joga, passa).
    if dungeon.entryMeatRequired then
        local meatCount = 0
        local meatStacks = {}
        for _, basinPos in ipairs(dungeon.entryBasinPositions) do
            local basinTile = Tile(basinPos)
            local meatItem = basinTile and basinTile:getItemById(PUTRID_MEAT_ITEM_ID)
            if meatItem then
                meatCount = meatCount + meatItem:getCount()
                table.insert(meatStacks, meatItem)
            end
        end

        if meatCount < dungeon.entryMeatRequired then
            creature:sendTextMessage(MESSAGE_EVENT_ADVANCE, "E preciso ter pelo menos " .. dungeon.entryMeatRequired .. " putrid meat empilhadas no bazin de entrada. (" .. meatCount .. "/" .. dungeon.entryMeatRequired .. ")")
            creature:teleportTo(fromPosition)
            return true
        end

        for _, meatItem in ipairs(meatStacks) do
            meatItem:remove(meatItem:getCount())
        end
    end

    -- NOVO: dungeons com gatekeeper (The Sealed Knowledge) so criam o
    -- boss agora, na entrada de fato na sala - nao na morte do
    -- gatekeeper. spawnDeferredBoss ja tem guarda contra duplicar se
    -- outro player do grupo entrar logo em seguida.
    if dungeon.gatekeeper and not instance.bossMonsterId then
        spawnDeferredBoss(dungeonId, instance.runId)
    end

    creature:teleportTo(dungeon.bossEntrancePosition)
    dungeon.bossEntrancePosition:sendMagicEffect(CONST_ME_TELEPORT)
    return true
end

dungeonBossTeleport:type("stepin")
dungeonBossTeleport:aid(
    DUNGEONS[1].bossTeleportActionId,
    DUNGEONS[2].bossTeleportActionId,
    DUNGEONS[3].bossTeleportActionId,
    DUNGEONS[4].bossTeleportActionId,
    DUNGEONS[5].bossTeleportActionId
)
dungeonBossTeleport:register()

-- ------------------------------------------------------------
-- Puzzle do labirinto: so a combinacao SORTEADA nessa rodada
-- reage, o resto e seguro
-- ------------------------------------------------------------
local function registerCursedPosition(pos, dungeonId)
    local moveevent = MoveEvent()

    function moveevent.onStepIn(creature, item, position, fromPosition)
        if not creature:isPlayer() then
            return true
        end

        local instance = activeDungeons[dungeonId]
        if not instance or not instance.activeCursedPositions or not instance.activeCursedPositions[positionKey(position)] then
            return true
        end

        local dungeon = DUNGEONS[dungeonId]
        creature:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Voce pisou em uma posicao amaldicoada do labirinto e voltou ao inicio!")
        creature:teleportTo(dungeon.entrancePosition)
        dungeon.entrancePosition:sendMagicEffect(CONST_ME_TELEPORT)
        return true
    end

    moveevent:type("stepin")
    moveevent:position(pos)
    moveevent:register()
end

for dungeonId, dungeon in pairs(DUNGEONS) do
    if dungeon.cursedCombinations then
        for _, combo in ipairs(dungeon.cursedCombinations) do
            for _, pos in ipairs(combo) do
                registerCursedPosition(pos, dungeonId)
            end
        end
    end
end

-- ------------------------------------------------------------
-- Healthchange do boss: crystal / healOverTime / bookCycle / basinCycle
-- ------------------------------------------------------------
local dungeonBossHealthChange = CreatureEvent("DungeonBossHealthChange")

function dungeonBossHealthChange.onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
    local dungeonId, instance = findDungeonByBossId(creature:getId())
    if not instance then
        return primaryDamage, primaryType, secondaryDamage, secondaryType
    end

    local mechanic = DUNGEONS[dungeonId].bossMechanic

    if attacker and attacker:isPlayer() and primaryDamage > 0 then
        instance.bossDamagers[attacker:getId()] = true
    end

    if mechanic.type == "crystal" then
        if instance.bossInvulnerable then
            return 0, primaryType, 0, secondaryType
        end

        if not instance.crystalPhaseUsed and primaryDamage > 0 then
            local maxHealth = creature:getMaxHealth()
            local thresholdHealth = math.floor(maxHealth * mechanic.triggerThreshold)
            local currentHealth = creature:getHealth()

            if (currentHealth - primaryDamage) <= thresholdHealth then
                local cappedDamage = math.max(0, currentHealth - thresholdHealth)
                instance.crystalPhaseUsed = true
                instance.bossInvulnerable = true
                addEvent(triggerCrystalPhase, 50, dungeonId, instance.runId) -- roda depois pra nao mexer na vida no meio do proprio evento
                return cappedDamage, primaryType, 0, secondaryType
            end
        end
    elseif mechanic.type == "healOverTime" then
        if primaryDamage > 0 then
            local maxHealth = creature:getMaxHealth()
            local resultingHealth = creature:getHealth() - primaryDamage

            for _, threshold in ipairs(mechanic.triggerThresholds) do
                local thresholdHealth = math.floor(maxHealth * threshold)
                if not instance.healPhasesUsed[threshold] and resultingHealth <= thresholdHealth then
                    instance.healPhasesUsed[threshold] = true
                    addEvent(triggerSummonPhase, 50, dungeonId, instance.runId)
                end
            end
        end
    elseif mechanic.type == "bookCycle" or mechanic.type == "basinCycle" then
        -- ambas so dependem de instance.bossInvulnerable (livro / bazins),
        -- nao tem gatilho por % de vida como o crystal
        if instance.bossInvulnerable then
            return 0, primaryType, 0, secondaryType
        end
    end

    return primaryDamage, primaryType, secondaryDamage, secondaryType
end

dungeonBossHealthChange:register()

triggerCrystalPhase = function(dungeonId, runId)
    local instance = activeDungeons[dungeonId]
    if not instance or instance.runId ~= runId then
        return
    end

    local dungeon = DUNGEONS[dungeonId]
    local mechanic = dungeon.bossMechanic
    local boss = Creature(instance.bossMonsterId)
    if boss then
        boss:addHealth(math.floor(boss:getMaxHealth() * mechanic.healPercent))
    end

    instance.crystalMonsterIds = {}
    local multiplier = 1 + (instance.buffPercent / 100)

    for _, pos in ipairs(mechanic.crystalPositions) do
        local crystal = Game.createMonster(mechanic.crystalMonsterName, pos, false, true)
        if crystal then
            crystal:setDirection(NORTH)
            local newMaxHealth = math.floor(crystal:getMaxHealth() * multiplier)
            crystal:setMaxHealth(newMaxHealth)
            crystal:setHealth(newMaxHealth)
            table.insert(instance.crystalMonsterIds, crystal:getId())
            crystal:registerEvent("DungeonCrystalDeath")
        end
    end

    local crystalWord = #mechanic.crystalPositions > 1 and "os Dungeon Crystals" or "o Dungeon Crystal"
    for _, playerId in ipairs(instance.players) do
        local p = Player(playerId)
        if p then
            p:sendTextMessage(MESSAGE_EVENT_ADVANCE, "O boss ficou invulneravel e recuperou parte da vida! Destrua " .. crystalWord .. " para poder ataca-lo de novo.")
        end
    end
end

triggerSummonPhase = function(dungeonId, runId)
    local instance = activeDungeons[dungeonId]
    if not instance or instance.runId ~= runId then
        return
    end

    local mechanic = DUNGEONS[dungeonId].bossMechanic
    local multiplier = 1 + (instance.buffPercent / 100)
    instance.priestessIds = instance.priestessIds or {}

    for _, pos in ipairs(mechanic.summonPositions) do
        local minion = Game.createMonster(mechanic.summonMonsterName, pos, false, true)
        if minion then
            local newMaxHealth = math.floor(minion:getMaxHealth() * multiplier)
            minion:setMaxHealth(newMaxHealth)
            minion:setHealth(newMaxHealth)
            table.insert(instance.priestessIds, minion:getId())
            minion:registerEvent("DungeonPriestessDeath")
        end
    end

    for _, playerId in ipairs(instance.players) do
        local p = Player(playerId)
        if p then
            p:sendTextMessage(MESSAGE_EVENT_ADVANCE, "O boss invocou reforcos! Destrua-os rapido antes que ele se cure demais.")
        end
    end
end

-- se auto-agenda, para sozinho quando a dungeon acaba
healOverTimeTick = function(dungeonId, runId)
    local instance = activeDungeons[dungeonId]
    if not instance or instance.runId ~= runId then
        return
    end

    local mechanic = DUNGEONS[dungeonId].bossMechanic

    if instance.priestessIds and #instance.priestessIds > 0 then
        local boss = Creature(instance.bossMonsterId)
        if boss then
            local healPercent = mechanic.healMinPercent + math.random() * (mechanic.healMaxPercent - mechanic.healMinPercent)
            boss:addHealth(math.floor(boss:getMaxHealth() * healPercent))
        end
    end

    addEvent(healOverTimeTick, mechanic.healIntervalMs or 3000, dungeonId, runId)
end

-- ------------------------------------------------------------
-- ciclo do Dark Knowledge Book (Insane Zarabustor) - renasce
-- sozinho a cada bookIntervalMs, independente de ter sido morto
-- ------------------------------------------------------------
bookTick = function(dungeonId, runId)
    local instance = activeDungeons[dungeonId]
    if not instance or instance.runId ~= runId then
        return
    end

    local dungeon = DUNGEONS[dungeonId]
    spawnBook(dungeonId)

    for _, playerId in ipairs(instance.players) do
        local p = Player(playerId)
        if p then
            p:sendTextMessage(MESSAGE_EVENT_ADVANCE, "O Dark Knowledge Book renasceu! O boss esta invulneravel ate ele ser destruido.")
        end
    end

    addEvent(bookTick, dungeon.bossMechanic.bookIntervalMs, dungeonId, runId)
end

-- ------------------------------------------------------------
-- summons periodicos do Insane Zarabustor, independente do livro
-- ------------------------------------------------------------
zarabustorSummonTick = function(dungeonId, runId)
    local instance = activeDungeons[dungeonId]
    if not instance or instance.runId ~= runId then
        return
    end

    local dungeon = DUNGEONS[dungeonId]
    local mechanic = dungeon.bossMechanic
    local multiplier = 1 + (instance.buffPercent / 100)
    local amount = math.random(mechanic.summonMin, mechanic.summonMax)

    instance.zarabustorMinionIds = instance.zarabustorMinionIds or {}

    for i = 1, amount do
        local pos = mechanic.summonPositions[((i - 1) % #mechanic.summonPositions) + 1]
        local minion = Game.createMonster(mechanic.summonMonsterName, pos, false, true)
        if minion then
            local newMaxHealth = math.floor(minion:getMaxHealth() * multiplier)
            minion:setMaxHealth(newMaxHealth)
            minion:setHealth(newMaxHealth)
            table.insert(instance.zarabustorMinionIds, minion:getId())
        end
    end

    for _, playerId in ipairs(instance.players) do
        local p = Player(playerId)
        if p then
            p:sendTextMessage(MESSAGE_EVENT_ADVANCE, "O boss invocou reforcos!")
        end
    end

    addEvent(zarabustorSummonTick, mechanic.summonIntervalMs, dungeonId, runId)
end

local dungeonCrystalDeath = CreatureEvent("DungeonCrystalDeath")

function dungeonCrystalDeath.onDeath(monster)
    local monsterId = monster:getId()

    for dungeonId, instance in pairs(activeDungeons) do
        if instance.crystalMonsterIds then
            for i, id in ipairs(instance.crystalMonsterIds) do
                if id == monsterId then
                    table.remove(instance.crystalMonsterIds, i)
                    if #instance.crystalMonsterIds == 0 then
                        instance.bossInvulnerable = false
                        for _, playerId in ipairs(instance.players) do
                            local p = Player(playerId)
                            if p then
                                p:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Os cristais foram destruidos! O boss esta vulneravel novamente.")
                            end
                        end
                    end
                    return true
                end
            end
        end
    end

    return true
end

dungeonCrystalDeath:register()

local dungeonPriestessDeath = CreatureEvent("DungeonPriestessDeath")

function dungeonPriestessDeath.onDeath(monster)
    local monsterId = monster:getId()

    for _, instance in pairs(activeDungeons) do
        if instance.priestessIds then
            for i, id in ipairs(instance.priestessIds) do
                if id == monsterId then
                    table.remove(instance.priestessIds, i)
                    return true
                end
            end
        end
    end

    return true
end

dungeonPriestessDeath:register()

-- ------------------------------------------------------------
-- morte do Corrupted Yalahari (gatekeeper) - abre o teleporte
-- ------------------------------------------------------------
local dungeonGatekeeperDeath = CreatureEvent("DungeonGatekeeperDeath")

function dungeonGatekeeperDeath.onDeath(monster)
    local monsterId = monster:getId()
    local deathPosition = monster:getPosition()

    for dungeonId, instance in pairs(activeDungeons) do
        if instance.gatekeeperId == monsterId then
            instance.gatekeeperId = nil
            -- NAO seta bossUnlocked aqui de proposito: isso agora e
            -- controlado SO pelo kill de 80%/70% dos mobs comuns
            -- (dungeonMonsterDeath) - matar o Yalahari abre o teleporte,
            -- mas so atravessa quem tambem cumpriu esse requisito.

            addEvent(createGatekeeperTeleport, 300, dungeonId, deathPosition, instance.runId)

            -- NOVO: o boss NAO nasce aqui de proposito - ele so nasce
            -- quando o primeiro player realmente entra na sala (ver
            -- dungeonBossTeleport), pra nao ficar sumonando Infernalist
            -- sozinho enquanto o grupo ainda termina o resto da dungeon

            for _, playerId in ipairs(instance.players) do
                local p = Player(playerId)
                if p then
                    p:sendTextMessage(MESSAGE_EVENT_ADVANCE, "O guardiao foi derrotado! Um portal se abriu onde ele caiu, mas so vai funcionar depois que voces tambem derrotarem monstros suficientes da dungeon.")
                end
            end

            return true
        end
    end

    return true
end

dungeonGatekeeperDeath:register()

-- ------------------------------------------------------------
-- morte do Dark Knowledge Book - libera o dano no boss
-- ------------------------------------------------------------
local dungeonBookDeath = CreatureEvent("DungeonBookDeath")

function dungeonBookDeath.onDeath(monster)
    local monsterId = monster:getId()

    for dungeonId, instance in pairs(activeDungeons) do
        if instance.bookMonsterId == monsterId then
            instance.bookMonsterId = nil
            instance.bossInvulnerable = false

            for _, playerId in ipairs(instance.players) do
                local p = Player(playerId)
                if p then
                    p:sendTextMessage(MESSAGE_EVENT_ADVANCE, "O livro foi destruido! O boss esta vulneravel.")
                end
            end

            return true
        end
    end

    return true
end

dungeonBookDeath:register()

-- ------------------------------------------------------------
-- morte de um summon do The Hungry Abyss - dropa rotten meat
-- ------------------------------------------------------------
local dungeonAbyssMinionDeath = CreatureEvent("DungeonAbyssMinionDeath")

function dungeonAbyssMinionDeath.onDeath(monster)
    local monsterId = monster:getId()
    local deathPosition = monster:getPosition()

    for dungeonId, instance in pairs(activeDungeons) do
        if instance.abyssMinionIds then
            for i, id in ipairs(instance.abyssMinionIds) do
                if id == monsterId then
                    table.remove(instance.abyssMinionIds, i)
                    Game.createItem(ROTTEN_MEAT_ITEM_ID, 1, deathPosition)
                    return true
                end
            end
        end
    end

    return true
end

dungeonAbyssMinionDeath:register()

-- ------------------------------------------------------------
-- Morte do boss: marca reward, teleporta pro hall, limpa tudo
-- ------------------------------------------------------------
local dungeonBossDeath = CreatureEvent("DungeonBossDeath")

function dungeonBossDeath.onDeath(monster)
    local monsterId = monster:getId()

    for dungeonId, instance in pairs(activeDungeons) do
        if instance.bossMonsterId == monsterId then
            local dungeon = DUNGEONS[dungeonId]
            local playersInZoneIds = {}
            for _, p in ipairs(getPlayersInZone(dungeon)) do
                playersInZoneIds[p:getId()] = true
            end

            local storageKey = STORAGE_BOSS_KILL_BASE + dungeonId

            for _, playerId in ipairs(instance.players) do
                local p = Player(playerId)
                if p then
                    if playersInZoneIds[playerId] and instance.bossDamagers[playerId] then
                        p:setStorageValue(storageKey, 1)
                    end
                    p:sendTextMessage(MESSAGE_EVENT_ADVANCE, dungeon.name .. " concluida! Va ate o bau no hall para resgatar sua recompensa.")
                    sendHudOpcode(p, "hide")
                    p:teleportTo(dungeon.hallPosition)
                    dungeon.hallPosition:sendMagicEffect(CONST_ME_TELEPORT)
                end
            end

            removeCommonMonsters(instance)
            removeBossMinions(instance)
            removePuzzleLeftovers(dungeonId, instance)
            activeDungeons[dungeonId] = nil
            return true
        end
    end

    return true
end

dungeonBossDeath:register()

local dungeonPlayerDeath = CreatureEvent("DungeonPlayerDeath")

function dungeonPlayerDeath.onDeath(player)
    sendHudOpcode(player, "hide")
    return true
end

dungeonPlayerDeath:register()

-- ------------------------------------------------------------
-- Bau (item 28926, fixo no hall): entrega a reward DENTRO de
-- uma bag (27896). So zera a storage se realmente coube no
-- inventario (canDropOnMap=false trava a criacao da bag).
--
-- LOG: cada reward entregue e gravada via QuestItemLog (mesmo
-- formato das quests) em DUNGEON_REWARD_LOG_DIR, com a dungeon
-- como origem.
--
-- FIX: antes, se a bag entrava no inventario mas o item da
-- reward nao cabia nela (cap estourando por causa do peso do
-- item), o player ficava com a bag VAZIA e a storage era zerada
-- mesmo assim - perdia a reward. Agora, se o item nao entrar,
-- a bag e removida e a storage fica intacta pra tentar de novo.
-- ------------------------------------------------------------
local dungeonBossChest = Action()

function dungeonBossChest.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local rewardsGiven = 0
    local blockedByInventory = {}

    for dungeonId, dungeon in pairs(DUNGEONS) do
        local storageKey = STORAGE_BOSS_KILL_BASE + dungeonId

        if player:getStorageValue(storageKey) > 0 then
            local pool = DUNGEON_REWARD_POOLS[dungeonId]

            if pool and #pool > 0 then
                local reward = pickWeightedReward(pool)
                local bag = player:addItem(REWARD_CONTAINER_ID, 1, false)

                if bag then
                    local rewardItem = bag:addItem(reward.id, reward.count or 1)

                    if rewardItem then
                        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Voce recebeu uma recompensa da " .. dungeon.name .. "!")
                        rewardsGiven = rewardsGiven + 1
                        player:setStorageValue(storageKey, 0)

                        if QuestItemLog then
                            QuestItemLog.log(player, rewardItem, "Dungeon: " .. dungeon.name .. " (bau do hall)", DUNGEON_REWARD_LOG_DIR)
                        end
                    else
                        bag:remove()
                        table.insert(blockedByInventory, dungeon.name)
                    end
                else
                    table.insert(blockedByInventory, dungeon.name)
                end
            end
        end
    end

    if rewardsGiven == 0 and #blockedByInventory == 0 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Voce nao tem nenhuma recompensa de dungeon pendente.")
    end

    if #blockedByInventory > 0 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Capacidade ou espaco insuficiente para resgatar a recompensa de: " .. table.concat(blockedByInventory, ", ") .. ". Libere espaco e use o bau novamente.")
    end

    return true
end

dungeonBossChest:id(BOSS_CHEST_ITEM_ID)
dungeonBossChest:register()

-- Os bazins do The Hungry Abyss agora sao checados por polling
-- (ver abyssBasinPoll, la em cima, perto do spawnAbyssMinions) em vez
-- de um MoveEvent de additem - o additem nao disparava nesse fork.

-- ------------------------------------------------------------
-- Watchdog (10s): timeout ou zona vazia encerra a dungeon
-- ------------------------------------------------------------
local dungeonWatchdog = GlobalEvent("DungeonWatchdog")

function dungeonWatchdog.onThink(interval)
    local now = os.time()

    for dungeonId, instance in pairs(activeDungeons) do
        local dungeon = DUNGEONS[dungeonId]
        local duration = dungeon.duration or DUNGEON_DURATION -- por dungeon
        local playersInZone = getPlayersInZone(dungeon)
        local empty = #playersInZone == 0
        local timedOut = (now - instance.startTime) >= duration

        if empty or timedOut then
            if timedOut and not empty then
                for _, player in ipairs(playersInZone) do
                    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Tempo esgotado! Voce foi teleportado para fora da dungeon.")
                    sendHudOpcode(player, "hide")
                    player:teleportTo(player:getTown():getTemplePosition())
                end
            end

            removeDungeonMonsters(dungeonId, instance)
            activeDungeons[dungeonId] = nil
        end
    end

    return true
end

dungeonWatchdog:interval(10000)
dungeonWatchdog:register()