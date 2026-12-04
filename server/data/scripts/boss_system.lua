--[[
  ============================================================================
  BOSS SYSTEM - Acesso via Task
  ============================================================================

  Fluxo:
  1. Player termina a task -> reward Storage da 1 "ticket" de acesso ao boss
     (as 30 tasks ja estão criadas em tasks.lua, uma pra cada boss). Esse
     ticket fica esperando até ser usado, não expira sozinho.
  2. Player anda até um tile marcado (actionid) na hunt.
  3. Script verifica: tem ticket (storage == 1), cooldown do boss ja
     passou, e a sala não esta ocupada. A entrada em si NÃO consome nada.
  4. Dentro da sala só existem dois desfechos:
     a) MATA o boss -> consome o ticket, aplica o cooldown, e nasce um item
        (id 8058) na posição dele. Pisar no item teleporta na hora pra fora
        (não precisa esperar). Se ele ignorar o item, depois de 2 minutos é
        teleportado automaticamente mesmo assim (o item some junto).
     b) Não mata em 10 minutos -> é retirado, SEM consumir ticket e SEM
        aplicar cooldown, pode tentar de novo na hora.
  5. Watchdog: a cada 1s varre a area de cada sala ativa. É o ÚNICO
     mecanismo que tira o player da sala quando ele não usa o item de
     saída (não usa addEvent/stopEvent - só compara os.time(), igual ao
     cooldown das tasks, pra não correr risco de perder o timer num
     /reload scripts no meio da luta):
       - Sem player na zona -> limpa (morreu, deslogou ou fugiu).
       - Boss ja morto e passou o tempo de loot -> limpa.
       - Boss ainda vivo e passou o tempo de luta -> limpa.
     Como depende da varredura, a saída pode atrasar até ~1s do tempo
     "oficial" - praticamente imperceptível.

  IMPORTANTE - o que Voce precisa configurar em cada boss (Config.Bosses):
    - MonsterName   -> nome exato do monstro (crie a versão "boss" se ainda
                       não existir no /data/monster)
    - EntryPosition -> onde fica o tile/objeto que o player pisa na hunt
                       (coloque um item qualquer, ex: um tapete, com o
                       actionid = Config.ActionIdBase + id, NÃO precisa ser
                       um teleport de verdade, o script ja teleporta na mão)
    - PlayerSpawn   -> onde o player aparece dentro da sala (precisa estar
                       DENTRO do retângulo RoomFrom/RoomTo)
    - MonsterSpawn  -> onde o boss nasce dentro da sala
    - ExitPosition  -> pra onde o player volta ao sair/matar/timeout
    - RoomFrom/RoomTo -> os dois cantos opostos do retângulo da sala, usado
                       pra checar se tem alguém la dentro

  Dependência: usa Player:formatCooldownTime e Player:popupFYI, que ja
  existem no seu tasks.lua. Certifique-se de que os dois arquivos estão
  sendo carregados (revscriptsys carrega tudo de data/scripts, então ta ok).
  ============================================================================
]]

local Config = {
  FightTime = 10 * 60,       -- 10 minutos pra matar o boss
  CooldownTime = 24 * 60 * 60,     -- TESTE: baixado de 24h pra 5 minutos, lembrar de voltar pra 24*60*60 antes de ir pra produção
  KickOutDelay = 2 * 60,      -- 2 minutos após matar o boss antes de teleportar pra fora
  WatchdogInterval = 1,       -- segundos entre varreduras da zona (baixo pq o custo é praticamente zero quando não tem sala ativa)

  -- Ranges de storage/actionid reservados pro sistema de boss.
  -- Não colidem com o range 87613-87899 ja usado em tasks.lua.
  AccessStorageBase = 89000,   -- 89001 - 89030 (1 por boss)
  CooldownStorageBase = 89100, -- 89101 - 89130 (1 por boss)
  ActionIdBase = 61010,        -- gera actionids 61011 a 61040 (ajuste a base se colidir com algo seu)

  -- Item que nasce na posição do player quando ele mata o boss. Pisar nele
  -- teleporta na hora pra ExitPosition, sem precisar esperar os 2 minutos.
  ExitItemId = 8058,
  ExitItemActionIdBase = 62010, -- gera actionids 62011 a 62040 (não colide com o range 61011-61040 de entrada)

  Bosses = {
    -- 1
    { -- 61011
      Name = "Alfa Ancient Scarab",
      MonsterName = "Alfa Ancient Scarab",
      TaskRace = "Ancient Scarabs",
      EntryPosition = Position(33044, 32794, 11),
      PlayerSpawn = Position(33035, 32803, 11),
      MonsterSpawn = Position(33035, 32816, 11),
      ExitPosition = Position(33045, 32794, 11),
      RoomFrom = Position(33027, 32801, 11),
      RoomTo = Position(33044, 32824, 11),
    },
    -- 2
    { -- 61012
      Name = "Alfa Barbarian",
      MonsterName = "Alfa Barbarian Bloodwalker",
      TaskRace = "Barbarians",
      EntryPosition = Position(32003, 31448, 7),
      PlayerSpawn = Position(31980, 31461, 7),
      MonsterSpawn = Position(31980, 31466, 7),
      ExitPosition = Position(32003, 31447, 7),
      RoomFrom = Position(31970, 31453, 7),
      RoomTo = Position(31988, 31471, 7),
    },
    -- 3
    { -- 61013
      Name = "Alfa Blue Djinn",
      MonsterName = "Alfa Blue Djinn",
      TaskRace = "Blue Djinn",
      EntryPosition = Position(33170, 32494, 9),
      PlayerSpawn = Position(33183, 32493, 9),
      MonsterSpawn = Position(33195, 32493, 9),
      ExitPosition = Position(33170, 32495, 9),
      RoomFrom = Position(33180, 32485, 9),
      RoomTo = Position(33199, 32501, 9),
    },
    -- 4
    { -- 61014
      Name = "Alfa Cyclops",
      MonsterName = "Alfa Cyclops",
      TaskRace = "Cyclopses",
      EntryPosition = Position(33289, 31705, 11),
      PlayerSpawn = Position(33277, 31714, 11),
      MonsterSpawn = Position(33277, 31723, 11),
      ExitPosition = Position(33290, 31705, 11),
      RoomFrom = Position(33268, 31711, 11),
      RoomTo = Position(33285, 31728, 11),
    },
    -- 5
    { -- 61015
      Name = "Alfa Dark Torturer",
      MonsterName = "Alfa Dark Torturer",
      TaskRace = "Dark Torturer",
      EntryPosition = Position(32845, 32285, 12),
      PlayerSpawn = Position(32828, 32299, 12),
      MonsterSpawn = Position(32815, 32298, 12),
      ExitPosition = Position(32845, 32284, 12),
      RoomFrom = Position(32811, 32293, 12),
      RoomTo = Position(32830, 32304, 12),
    },
    -- 6
    { -- 61016
      Name = "Alfa Demon",
      MonsterName = "Alfa Demon",
      TaskRace = "Demons",
      EntryPosition = Position(33196, 31643, 15),
      PlayerSpawn = Position(33183, 31643, 15),
      MonsterSpawn = Position(33172, 31642, 15),
      ExitPosition = Position(33197, 31643, 15),
      RoomFrom = Position(33165, 31633, 15),
      RoomTo = Position(33186, 31653, 15),
    },
    -- 7
    { -- 61017
      Name = "Alfa Serpent Spawn",
      MonsterName = "Alfa Serpent Spawn",
      TaskRace = "Serpent Spawn",
      EntryPosition = Position(32745, 32504, 11),
      PlayerSpawn = Position(32734, 32511, 11),
      MonsterSpawn = Position(32724, 32511, 11),
      ExitPosition = Position(32746, 32504, 11),
      RoomFrom = Position(32720, 32502, 11),
      RoomTo = Position(32737, 32519, 11),
    },
    -- 8
    { -- 61018
      Name = "Alfa Green Djinn",
      MonsterName = "Alfa Green Djinn",
      TaskRace = "Green Djinn",
      EntryPosition = Position(33094, 32658, 9),
      PlayerSpawn = Position(33080, 32674, 9),
      MonsterSpawn = Position(33080, 32685, 9),
      ExitPosition = Position(33093, 32658, 9),
      RoomFrom = Position(33070, 32669, 9),
      RoomTo = Position(33089, 32690, 9),
    },
    -- 9
    { -- 61019
      Name = "Alfa Dragon Lord",
      MonsterName = "Alfa Dragon Lord",
      TaskRace = "Dragon Lords",
      EntryPosition = Position(32990, 32755, 8),
      PlayerSpawn = Position(32996, 32760, 8),
      MonsterSpawn = Position(33009, 32764, 8),
      ExitPosition = Position(32991, 32755, 8),
      RoomFrom = Position(32992, 32757, 8),
      RoomTo = Position(33017, 32769, 8),
    },
    -- 10
    { -- 61020
      Name = "Alfa Dwarf",
      MonsterName = "Alfa Dwarf",
      TaskRace = "Dwarves",
      EntryPosition = Position(32524, 31903, 8),
      PlayerSpawn = Position(32508, 31863, 8),
      MonsterSpawn = Position(32516, 31859, 8),
      ExitPosition = Position(32524, 31904, 8),
      RoomFrom = Position(32502, 31854, 8),
      RoomTo = Position(32521, 31870, 8),
    },
    -- 11
    { -- 61021
      Name = "Alfa Elf",
      MonsterName = "Alfa Elf",
      TaskRace = "Elves",
      EntryPosition = Position(33041, 32197, 8),
      PlayerSpawn = Position(33030, 32195, 8),
      MonsterSpawn = Position(33024, 32202, 8),
      ExitPosition = Position(33042, 32197, 8),
      RoomFrom = Position(33019, 32189, 8),
      RoomTo = Position(33034, 32208, 8),
    },
    -- 12
    { -- 61022
      Name = "Alfa High Elf",
      MonsterName = "Alfa Elf Arcanist",
      TaskRace = "Elves High",
      EntryPosition = Position(33047, 32216, 9),
      PlayerSpawn = Position(33042, 32200, 9),
      MonsterSpawn = Position(33042, 32193, 9),
      ExitPosition = Position(33047, 32215, 9),
      RoomFrom = Position(33034, 32189, 9),
      RoomTo = Position(33048, 32202, 9),
    },
    -- 13
    { -- 61023
      Name = "Alfa Goblin",
      MonsterName = "Alfa Goblin",
      TaskRace = "Goblins",
      EntryPosition = Position(33053, 31853, 10),
      PlayerSpawn = Position(33053, 31858, 10),
      MonsterSpawn = Position(33054, 31864, 10),
      ExitPosition = Position(33053, 31852, 10),
      RoomFrom = Position(33046, 31856, 10),
      RoomTo = Position(33059, 31867, 10),
    },
    -- 14
    { -- 61024
      Name = "Alfa High Orc",
      MonsterName = "Alfa Orc Warlord",
      TaskRace = "High Orcs",
      EntryPosition = Position(32957, 31763, 9),
      PlayerSpawn = Position(32951, 31732, 9),
      MonsterSpawn = Position(32951, 31725, 9),
      ExitPosition = Position(32957, 31764, 9),
      RoomFrom = Position(32943, 31721, 9),
      RoomTo = Position(32960, 31736, 9),
    },
    -- 15
    { -- 61025
      Name = "Alfa Hydra",
      MonsterName = "Alfa Hydra",
      TaskRace = "Hydras",
      EntryPosition = Position(32949, 32728, 8),
      PlayerSpawn = Position(32948, 32734, 8),
      MonsterSpawn = Position(32944, 32746, 8),
      ExitPosition = Position(32949, 32727, 8),
      RoomFrom = Position(32933, 32731, 8),
      RoomTo = Position(32956, 32749, 8),
    },
    -- 16
    { -- 61026
      Name = "Alfa Ice Witch",
      MonsterName = "Alfa Ice Witch",
      TaskRace = "Ice Witch",
      EntryPosition = Position(32017, 31440, 6),
      PlayerSpawn = Position(32023, 31463, 7),
      MonsterSpawn = Position(32023, 31470, 7),
      ExitPosition = Position(32017, 31441, 6),
      RoomFrom = Position(32016, 31460, 7),
      RoomTo = Position(32031, 31474, 7),
    },
    -- 17
    { -- 61027
      Name = "Alfa Larva",
      MonsterName = "Alfa Larva",
      TaskRace = "Larvas",
      EntryPosition = Position(33131, 32696, 8),
      PlayerSpawn = Position(33122, 32692, 8),
      MonsterSpawn = Position(33118, 32699, 8),
      ExitPosition = Position(33132, 32696, 8),
      RoomFrom = Position(33110, 32687, 8),
      RoomTo = Position(33125, 32703, 8),
    },
    -- 18
    { -- 61028
      Name = "Alfa Mammoth",
      MonsterName = "Alfa Mammoth",
      TaskRace = "Mammoth",
      EntryPosition = Position(32133, 31224, 6),
      PlayerSpawn = Position(32129, 31221, 5),
      MonsterSpawn = Position(32147, 31213, 5),
      ExitPosition = Position(32133, 31225, 6),
      RoomFrom = Position(32112, 31205, 5),
      RoomTo = Position(32164, 31254, 5),
    },
    -- 19
    { -- 61029
      Name = "Alfa Minotaur",
      MonsterName = "Alfa Minotaur Guard",
      TaskRace = "Minotaurs",
      EntryPosition = Position(33305, 32279, 11),
      PlayerSpawn = Position(33306, 32268, 11),
      MonsterSpawn = Position(33306, 32262, 11),
      ExitPosition = Position(33304, 32279, 11),
      RoomFrom = Position(33299, 32259, 11),
      RoomTo = Position(33312, 32271, 11),
    },
    -- 20
    {-- 61030
      Name = "Alfa Necromancer",
      MonsterName = "Alfa Necromancer",
      TaskRace = "Necromancers",
      EntryPosition = Position(33005, 32451, 10),
      PlayerSpawn = Position(32990, 32457, 10),
      MonsterSpawn = Position(32990, 32464, 10),
      ExitPosition = Position(33005, 32450, 10),
      RoomFrom = Position(32982, 32453, 10),
      RoomTo = Position(32997, 32470, 10),
    },
    -- 21
    { -- 61031
      Name = "Alfa Rat",
      MonsterName = "Alfa Rat",
      TaskRace = "Rats",
      EntryPosition = Position(32301, 32259, 8),
      PlayerSpawn = Position(32292, 32258, 8),
      MonsterSpawn = Position(32285, 32258, 8),
      ExitPosition = Position(32301, 32258, 8),
      RoomFrom = Position(32281, 32250, 8),
      RoomTo = Position(32295, 32264, 8),
    },
    -- 22
    { -- 61032
      Name = "Alfa Rotworm",
      MonsterName = "Alfa Rotworm",
      TaskRace = "Rotworms",
      EntryPosition = Position(32097, 32316, 9),
      PlayerSpawn = Position(32096, 32310, 9),
      MonsterSpawn = Position(32103, 32302, 9),
      ExitPosition = Position(32097, 32317, 9),
      RoomFrom = Position(32090, 32297, 9),
      RoomTo = Position(32107, 32312, 9),
    },
    -- 23
    { -- 61033
      Name = "Alfa Tarantula",
      MonsterName = "Alfa Tarantula",
      TaskRace = "Tarantula",
      EntryPosition = Position(32788, 32832, 8),
      PlayerSpawn = Position(32796, 32826, 8),
      MonsterSpawn = Position(32811, 32829, 8),
      ExitPosition = Position(32787, 32832, 8),
      RoomFrom = Position(32791, 32823, 8),
      RoomTo = Position(32816, 32840, 8),
    },
    -- 24
    {-- 61034
      Name = "Alfa Tortoise",
      MonsterName = "Alfa Tortoise",
      TaskRace = "Tortoises",
      EntryPosition = Position(32617, 32690, 8),
      PlayerSpawn = Position(32627, 32679, 8),
      MonsterSpawn = Position(32639, 32680, 8),
      ExitPosition = Position(32617, 32691, 8),
      RoomFrom = Position(32621, 32668, 8),
      RoomTo = Position(32648, 32686, 8),
    },
    -- 25
    { -- 61035
      Name = "Alfa Troll",
      MonsterName = "Alfa Troll",
      TaskRace = "Trolls",
      EntryPosition = Position(33098, 31702, 9),
      PlayerSpawn = Position(33106, 31688, 9),
      MonsterSpawn = Position(33093, 31689, 9),
      ExitPosition = Position(33098, 31703, 9),
      RoomFrom = Position(33088, 31680, 9),
      RoomTo = Position(33111, 31697, 9),
    },
    -- 26
    { -- 61036
      Name = "Alfa Valkyrie",
      MonsterName = "Alfa Valkyrie",
      TaskRace = "Valkyries",
      EntryPosition = Position(32355, 31648, 1),
      PlayerSpawn = Position(32331, 31613, 7),
      MonsterSpawn = Position(32336, 31613, 7),
      ExitPosition = Position(32356, 31650, 7),
      RoomFrom = Position(32325, 31605, 7),
      RoomTo = Position(32342, 31620, 7),
    },
    -- 27
    { -- 61037
      Name = "Alfa Vampire",
      MonsterName = "Alfa Vampire",
      TaskRace = "Vampires",
      EntryPosition = Position(33088, 32950, 13),
      PlayerSpawn = Position(33089, 32956, 13),
      MonsterSpawn = Position(33089, 32966, 13),
      ExitPosition = Position(33088, 32949, 13),
      RoomFrom = Position(33078, 32953, 13),
      RoomTo = Position(33099, 32973, 13),
    },
    -- 28
    { -- 61038
      Name = "Alfa Warlock",
      MonsterName = "Alfa Warlock",
      TaskRace = "Warlocks",
      EntryPosition = Position(32510, 31596, 14),
      PlayerSpawn = Position(32510, 31616, 14),
      MonsterSpawn = Position(32510, 31627, 14),
      ExitPosition = Position(32510, 31595, 14),
      RoomFrom = Position(32498, 31612, 14),
      RoomTo = Position(32522, 31633, 14),
    },
    -- 29
    {--61039
      Name = "Alfa Wasp",
      MonsterName = "Alfa Wasp",
      TaskRace = "Wasps",
      EntryPosition = Position(33201, 32308, 5),
      PlayerSpawn = Position(33202, 32309, 4),
      MonsterSpawn = Position(33202, 32313, 4),
      ExitPosition = Position(33201, 32309, 5),
      RoomFrom = Position(33198, 32307, 4),
      RoomTo = Position(33206, 32315, 4),
    },
    -- 30
    { -- 61040
      Name = "Alfa Wolf",
      MonsterName = "Alfa Wolf",
      TaskRace = "Wolves",
      EntryPosition = Position(32498, 32165, 7),
      PlayerSpawn = Position(32547, 32177, 7),
      MonsterSpawn = Position(32549, 32183, 7),
      ExitPosition = Position(32498, 32166, 7),
      RoomFrom = Position(32535, 32173, 7),
      RoomTo = Position(32560, 32191, 7),
    },
  }
}

-- ============================================================================
-- Cache / estado em memória
-- ============================================================================

local Cache = {
  Bosses = {},
  ActionIdToBossId = {},
  ExitActionIdToBossId = {},
  -- [bossId] = {playerId = n, monsterId = n, enteredAt = os.time(), killedAt = nil|os.time()}
  ActiveRooms = {},
}

for id, boss in ipairs(Config.Bosses) do
  Cache.Bosses[id] = boss
  Cache.ActionIdToBossId[Config.ActionIdBase + id] = id
  Cache.ExitActionIdToBossId[Config.ExitItemActionIdBase + id] = id
end

local function getBossAccessStorage(bossId)
  return Config.AccessStorageBase + bossId
end

local function getBossCooldownStorage(bossId)
  return Config.CooldownStorageBase + bossId
end

function Player:getBossAccessGranted(bossId)
  return self:getStorageValue(getBossAccessStorage(bossId)) == 1
end

function Player:getBossCooldownRemaining(bossId)
  local expiresAt = self:getStorageValue(getBossCooldownStorage(bossId))

  if expiresAt <= 0 then
    return 0
  end

  local remaining = expiresAt - os.time()

  return remaining > 0 and remaining or 0
end

function Player:setBossCooldown(bossId)
  self:setStorageValue(getBossCooldownStorage(bossId), os.time() + Config.CooldownTime)
end

-- Checa se tem algum player dentro do retângulo da sala. Usado tanto na
-- entrada (excluindo o próprio player que ta tentando entrar) quanto no
-- watchdog (sem excluir ninguém, passando -1).
local function isRoomOccupied(bossId, excludePlayerId)
  local boss = Cache.Bosses[bossId]
  local fromPos, toPos = boss.RoomFrom, boss.RoomTo

  local minX, maxX = math.min(fromPos.x, toPos.x), math.max(fromPos.x, toPos.x)
  local minY, maxY = math.min(fromPos.y, toPos.y), math.max(fromPos.y, toPos.y)
  local minZ, maxZ = math.min(fromPos.z, toPos.z), math.max(fromPos.z, toPos.z)

  for x = minX, maxX do
    for y = minY, maxY do
      for z = minZ, maxZ do
        local tile = Tile(x, y, z)

        if tile then
          local creatures = tile:getCreatures()

          if creatures then
            for _, creature in ipairs(creatures) do
              if creature:isPlayer() and creature:getId() ~= excludePlayerId then
                return true
              end
            end
          end
        end
      end
    end
  end

  return false
end

-- Limpa o estado da sala: remove o boss se ainda existir e retira o player
-- (se ele ainda estiver online/por perto).
local function cleanupRoom(bossId)
  local room = Cache.ActiveRooms[bossId]

  if not room then
    return
  end

  local boss = Cache.Bosses[bossId]
  local monster = Creature(room.monsterId)

  if monster and monster:isMonster() then
    monster:remove()
  end

  if room.exitItemPosition then
    local tile = Tile(room.exitItemPosition)
    local exitItem = tile and tile:getItemById(Config.ExitItemId)

    if exitItem then
      exitItem:remove()
    end
  end

  local player = Player(room.playerId)

  if player then
    player:teleportTo(boss.ExitPosition)
    player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
  end

  Cache.ActiveRooms[bossId] = nil
end

-- ============================================================================
-- Morte do boss - só aqui o ticket é consumido e o cooldown aplicado. Não
-- tira o player da sala aqui, só marca a hora - quem executa a remoção
-- depois dos 2 minutos é o Watchdog.
-- ============================================================================

local BossDeathEvent = CreatureEvent("BossRoomDeath")

function BossDeathEvent.onDeath(creature)
  local monsterId = creature:getId()

  for bossId, room in pairs(Cache.ActiveRooms) do
    if room.monsterId == monsterId then
      local boss = Cache.Bosses[bossId]
      local player = Player(room.playerId)

      if player then
        player:setBossCooldown(bossId)
        player:setStorageValue(getBossAccessStorage(bossId), 0)

        player:sendTextMessage(
          MESSAGE_STATUS_CONSOLE_BLUE,
          "[Boss] Voce derrotou " .. boss.Name .. "! Pegue o loot e va no teleport pra sair, ou Voce sera teleportado automaticamente em " .. math.floor(Config.KickOutDelay / 60) .. " minutos."
        )
        player:popupFYI("Voce derrotou " .. boss.Name .. "! Pegue o loot e va no teleport pra sair, ou Voce sera teleportado automaticamente em " .. math.floor(Config.KickOutDelay / 60) .. " minutos.")

        local exitItem = Game.createItem(Config.ExitItemId, 1, boss.PlayerSpawn)

        if exitItem then
          exitItem:setActionId(Config.ExitItemActionIdBase + bossId)
          room.exitItemPosition = boss.PlayerSpawn
        end
      end

      room.killedAt = os.time()

      break
    end
  end

  return true
end

BossDeathEvent:type("death")
BossDeathEvent:register()

-- ============================================================================
-- Watchdog: roda a cada 1s e é o ÚNICO responsavel por tirar o player da
-- sala. Não usa addEvent/stopEvent - só compara os.time(), igual ao
-- cooldown das tasks, então não corre risco de sumir num /reload scripts.
--   1. Sem player na zona -> limpa (morreu, deslogou ou fugiu).
--   2. Boss ja morto e passou o tempo de loot (2min) -> limpa.
--   3. Boss ainda vivo e passou o tempo de luta (10min) -> limpa.
-- ============================================================================

local Watchdog = GlobalEvent("BossRoomWatchdog")

function Watchdog.onThink()
  local now = os.time()

  for bossId, room in pairs(Cache.ActiveRooms) do
    if not isRoomOccupied(bossId, -1) then
      cleanupRoom(bossId)
    elseif room.killedAt then
      if now - room.killedAt >= Config.KickOutDelay then
        cleanupRoom(bossId)
      end
    else
      if now - room.enteredAt >= Config.FightTime then
        local player = Player(room.playerId)

        if player then
          player:sendTextMessage(MESSAGE_STATUS_WARNING, "[Boss] Tempo esgotado! Voce foi retirado da sala.")
        end

        cleanupRoom(bossId)
      end
    end
  end

  return true
end

Watchdog:interval(Config.WatchdogInterval * 1000)
Watchdog:register()

-- ============================================================================
-- Tile de entrada (StepIn) - onde o player anda pra tentar acessar o boss
-- ============================================================================

local BossTeleport = MoveEvent()

function BossTeleport.onStepIn(creature, item, position, fromPosition)
  if not creature:isPlayer() then
    return true
  end

  local player = creature
  local bossId = Cache.ActionIdToBossId[item:getActionId()]
  local boss = bossId and Cache.Bosses[bossId]

  if not boss then
    return true
  end

  if not player:getBossAccessGranted(bossId) then
    player:popupFYI("Voce precisa completar a task de " .. (boss.TaskRace or boss.Name) .. " para acessar o boss: " .. boss.Name .. ".")
    player:teleportTo(fromPosition)
    return true
  end

  local cooldown = player:getBossCooldownRemaining(bossId)

  if cooldown > 0 then
    player:popupFYI("Voce precisa esperar mais " .. player:formatCooldownTime(cooldown) .. " para enfrentar " .. boss.Name .. " novamente.")
    player:teleportTo(fromPosition)
    return true
  end

  if Cache.ActiveRooms[bossId] or isRoomOccupied(bossId, player:getId()) then
    player:popupFYI("Ja tem alguém enfrentando " .. boss.Name .. ". Espere a pessoa sair.")
    player:teleportTo(fromPosition)
    return true
  end

  local monster = Game.createMonster(boss.MonsterName, boss.MonsterSpawn, false, true)

  if not monster then
    player:popupFYI("Erro ao invocar o boss. Contate um administrador.")
    player:teleportTo(fromPosition)
    return true
  end

  monster:registerEvent("BossRoomDeath")

  player:teleportTo(boss.PlayerSpawn)
  player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)

  -- Cooldown e consumo do ticket NÃO acontecem aqui. Só quando ele matar o
  -- boss de verdade (ver BossDeathEvent). Se morrer ou o tempo acabar sem
  -- matar, ele pode voltar a tentar quando quiser, sem penalidade.
  Cache.ActiveRooms[bossId] = {
    playerId = player:getId(),
    monsterId = monster:getId(),
    enteredAt = os.time()
  }

  player:sendTextMessage(
    MESSAGE_STATUS_CONSOLE_BLUE,
    "[Boss] " .. boss.Name .. " invocado! Voce tem " .. math.floor(Config.FightTime / 60) .. " minutos para derrota-lo."
  )

  return true
end

for id = 1, #Config.Bosses do
  BossTeleport:aid(Config.ActionIdBase + id)
end

BossTeleport:type("StepIn")
BossTeleport:register()

-- ============================================================================
-- Item de saída rapida (nasce na posição do player quando ele mata o boss).
-- Pisar nele teleporta na hora pra ExitPosition, sem precisar esperar os
-- 2 minutos - só serve pra sair mais cedo, não é obrigatório usar.
-- ============================================================================

local BossExitItem = MoveEvent()

function BossExitItem.onStepIn(creature, item, position, fromPosition)
  if not creature:isPlayer() then
    return true
  end

  local bossId = Cache.ExitActionIdToBossId[item:getActionId()]

  if not bossId or not Cache.ActiveRooms[bossId] then
    return true
  end

  -- cleanupRoom ja cuida de tudo: remove o boss se ainda tiver vivo, remove
  -- esse item, teleporta o player pra ExitPosition e libera
  -- Cache.ActiveRooms[bossId] NA HORA, em vez de esperar o próximo tick do
  -- Watchdog (que agora é rapido, 1s, mas instantâneo ainda é melhor).
  cleanupRoom(bossId)

  return true
end

for id = 1, #Config.Bosses do
  BossExitItem:aid(Config.ExitItemActionIdBase + id)
end

BossExitItem:type("StepIn")
BossExitItem:register()

-- ============================================================================
-- Comando de GM pra testes (reseta cooldown de um boss pra um player)
-- Uso: /bossreset nome do player, id do boss
-- Ex:  /bossreset Gm Teste, 21   (21 = Alfa Rat, ver a ordem na tabela Config.Bosses)
-- ============================================================================

local ResetCommand = TalkAction("/bossreset")

function ResetCommand.onSay(player, words, param)
  if not player:getGroup():getAccess() then
    return false
  end

  local targetName, bossIdStr = param:match("^(.-),%s*(%d+)$")
  local bossId = tonumber(bossIdStr)
  local target = targetName and Player(targetName)

  if not target or not bossId or not Cache.Bosses[bossId] then
    player:sendTextMessage(MESSAGE_STATUS_WARNING, "Uso: /bossreset nome do player, id do boss")
    return false
  end

  target:setStorageValue(getBossCooldownStorage(bossId), -1)
  player:sendTextMessage(
    MESSAGE_STATUS_CONSOLE_BLUE,
    "Cooldown de " .. Cache.Bosses[bossId].Name .. " resetado para " .. target:getName() .. "."
  )

  return false
end

ResetCommand:separator(" ")
ResetCommand:register()

--[[
  ============================================================================
  MAPEAMENTO boss <-> task (conferido, todas as 30 tasks ja existem em
  tasks.lua com o storage key certo - não falta nenhuma)
  ============================================================================

  id  Boss                  TaskRace          Storage Key
  1   Alfa Ancient Scarab    Ancient Scarabs    89001
  2   Alfa Barbarian         Barbarians         89002
  3   Alfa Blue Djinn        Blue Djinn         89003
  4   Alfa Cyclops           Cyclopses          89004
  5   Alfa Dark Torturer     Dark Torturer      89005
  6   Alfa Demon             Demons             89006
  7   Alfa Serpent Spawn     Serpent Spawn      89007
  8   Alfa Green Djinn       Green Djinn        89008
  9   Alfa Dragon Lord       Dragon Lords       89009
  10  Alfa Dwarf             Dwarves            89010
  11  Alfa Elf               Elves              89011
  12  Alfa High Elf          Elves High         89012
  13  Alfa Goblin            Goblins            89013
  14  Alfa High Orc          High Orcs          89014
  15  Alfa Hydra             Hydras             89015
  16  Alfa Ice Witch         Ice Witch          89016
  17  Alfa Larva             Larvas             89017
  18  Alfa Mammoth           Mammoth            89018
  19  Alfa Minotaur          Minotaurs          89019
  20  Alfa Necromancer       Necromancers       89020
  21  Alfa Rat               Rats               89021
  22  Alfa Rotworm           Rotworms           89022
  23  Alfa Tarantula         Tarantula          89023
  24  Alfa Tortoise          Tortoises          89024
  25  Alfa Troll             Trolls             89025
  26  Alfa Valkyrie          Valkyries          89026
  27  Alfa Vampire           Vampires           89027
  28  Alfa Warlock           Warlocks           89028
  29  Alfa Wasp              Wasps              89029
  30  Alfa Wolf              Wolves             89030
  ============================================================================
]]