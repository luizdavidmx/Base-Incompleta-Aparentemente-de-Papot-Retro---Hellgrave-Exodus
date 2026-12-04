--[[
  Bestiary System
  ----------------
  Inspirado no formato de Tasks do servidor, porém com progressão FIXA
  (sem escolha de quantidade) e PERMANENTE: cada bicho do bestiary só pode
  ser completado uma única vez por personagem. Ao completar, o player
  recebe Pontos de Charm automaticamente (não compartilhado com party,
  diferente das tasks - ajuste bestiaryProcessKill/onKill se quiser
  compartilhamento em grupo).

  Os Pontos de Charm são usados na aba "Charms" do client para:
    1) Comprar (desbloquear) um charm permanentemente - gasta pontos.
    2) Equipar até Config.CharmSlots charms desbloqueados por vez.
       Trocar (equipar ou remover) um charm ativa um cooldown GLOBAL de
       Config.CharmSwapCooldown segundos antes de poder trocar de novo.

  Critical / Life Leech / Mana Leech usam SpecialSkills NATIVOS do TFS
  (aplicados aqui mesmo, via addSpecialSkill). Os charms de proc elemental
  (Poison/Freeze/Zap/Wound/Divine/Curse) e o Dodge ficam em
  bestiary_charm_effects.lua, num hook CreatureEvent:type("healthchange")
  (esse fork não tem CreatureEvent:type("combat")/"gainexperience"),
  que consome Player:getActiveCharmsByEffect / Player:getCharmEffectValue
  definidas aqui.

  NOTA (Bestiary Tracker): bestiary_tracker.lua depende de
  Player:getBestiaryKills / Player:isBestiaryCompleted (definidas abaixo)
  e do hook em Player:bestiaryProcessKill perto do fim do arquivo.

  NOTA (Seletor de alvo dos charms elementais): os 6 charms de proc
  elemental (Poison/Freeze/Zap/Wound/Divine/Curse) são aplicados no
  combat.cpp (C++), não em Lua - ver server/source_patch/. Esse arquivo só
  guarda QUAL(is) monstro(s) cada slot mira (Player:setCharmSlotTarget),
  salvando o lookType (número do outfit) do monstro-alvo - valor nativo
  já usado pra desenhar a prévia do bicho na UI, o C++ compara direto
  contra creature->getCurrentOutfit().lookType, sem precisar calcular nada
  igual nos dois lados (evita bug de hash divergente entre Lua/C++). As
  storages desse seletor usam a faixa 900000+ DE PROPÓSITO (bem longe da
  faixa 88000-88999 que já tá cheia de outros sistemas, incluindo o
  Bestiary Tracker acima) - NÃO mova pra perto de 88000 sem checar contra
  tudo que já existe.

  NOTA (ordem de Config.Monsters): o índice de cada entrada nessa tabela
  (posição na lista, 1-based) é usado como parte da storage de progresso
  (StorageBestiaryKillsBase + index, etc). NUNCA insira uma criatura nova
  no meio da lista - isso desloca o índice de tudo que vem depois e
  corrompe o progresso já salvo dos players (kills de um bicho passam a
  ser lidos como se fossem de outro). Qualquer criatura nova DEVE ser
  adicionada sempre no final da tabela, nunca no meio.
]]

local Config = {
  BestiaryOpCode = 115, -- ajuste se colidir com outro opcode já em uso (Tasks usa 110, Bestiary Tracker usa 111)

  StorageCharmPoints = 88000,

  StorageBestiaryKillsBase = 88010,          -- +monsterIndex, reserva até 300 monstros (88010-88309)
  StorageBestiaryCompletedBase = 88310,      -- +monsterIndex, reserva até 300 monstros (88310-88609)
  StorageBestiaryKillsRemainderBase = 88700, -- +monsterIndex, reserva até 300 monstros (88700-88999) - fração da kill quando dividida em party (100 = 1 kill), igual às Tasks

  StorageCharmUnlockedBase = 88610, -- +charmId, reserva até 50 charms (88610-88659)
  StorageCharmSlotBase = 88660,     -- +slot (1..MaxCharmSlots) => 88661-88664
  StorageCharmCooldown = 88670,     -- timestamp (os.time) em que a próxima troca de slot é liberada
  StorageExtraCharmSlot = 88671,    -- indica se o player comprou o slot extra de charm (0/1)

  -- 88672-88699 livre (usado pelo Bestiary Tracker: StorageTrackerSlotBase = 88680, ver bestiary_tracker.lua)

  -- Seletor de alvo dos charms elementais. Faixa 900000+ DE PROPÓSITO, bem
  -- longe de 88000-88999 (cheia: charm points, kills, completed, cooldown,
  -- Bestiary Tracker) - evita qualquer colisão futura com outro sistema.
  -- offset = (slot-1)*2 + targetIndex (targetIndex 1 ou 2) => 8 storages
  -- cada uma (slot 1..4 x até 2 alvos). Index = número do monstro em
  -- Cache.Monsters (pro Lua/UI). LookType = lookType do outfit do monstro
  -- (Cache.Monsters[i].Outfit.type - mesmo valor usado na prévia da UI), é
  -- o que o combat.cpp lê e compara direto contra
  -- creature->getCurrentOutfit().lookType - valor NATIVO, não precisa
  -- calcular nada igual nos dois lados. MANTENHA os dois sincronizados
  -- (setCharmSlotTarget faz isso automaticamente, nunca grave só um dos
  -- dois na mão).
  StorageCharmSlotTargetIndexBase = 900000,    -- +offset => 900001-900008
  StorageCharmSlotTargetHashBase = 900010,     -- +offset => 900011-900018 (guarda o lookType, nome mantido por compatibilidade)
  StorageCharmSlotExtraTargetBase = 900020,    -- +slot (1..4) => 900021-900024, permanente por slot uma vez comprado

  -- Desbloqueio do 2º alvo de um slot de charm elemental (permanente pro
  -- slot, não por equipagem). Aceita item OU gold, à escolha do player.
  MyProjectCoinItemId = 28565,
  ExtraTargetCoinsCost = 50,
  ExtraTargetGoldCost = 500000,

  CharmSlots = 3,     -- slots base, de graça
  MaxCharmSlots = 4,  -- slots com o extra comprado na loja
  ExtraCharmSlotCost = 300, -- em Pontos de Charm

  CharmSwapCooldown = 60 * 60, -- 1 hora, em segundos
  CharmRemovalCost = 20000,    -- gold (bank) cobrado toda vez que um charm é REMOVIDO de um slot

  -- Chance (%) de PROC dos charms reativos (Poison/Freeze/Zap/Wound/Divine/
  -- Curse/Dodge) a cada hit relevante. Critical/Life Leech/Mana Leech NÃO
  -- usam isso - eles já mexem direto num specialskill nativo que tem chance
  -- própria embutida pela engine.
  CharmProcChance = 3,

  -- Mesmo sistema de divisão de kill em party das suas Tasks: 1 no grupo
  -- (dentro do range) = 100% da kill, 2 = 50% cada, 4 = 25% cada. Qualquer
  -- outro tamanho de grupo, só quem bateu o hit final leva 100% (mesma
  -- regra "esquisita" original das Tasks, replicada de propósito).
  Party = {
    Enabled = true,
    Range = 8
  },

  -- 3 dificuldades agora. Podem ser sobrescritas individualmente em cada
  -- entrada de Config.Monsters com os campos RequiredKills / CharmPoints.
  DifficultyRequiredKills = {
    [1] = 750,  -- Fácil
    [2] = 1000, -- Médio
    [3] = 2000  -- Difícil
  },

  DifficultyCharmPoints = {
    [1] = 15, -- Fácil
    [2] = 30, -- Médio
    [3] = 50  -- Difícil
  },

  Monsters = {
    -- ===== Difficulty 1 - Fácil (750 kills / 15 pontos) =====
    {Name = "Rat", Difficulty = 1},
    {Name = "Cave Rat", Difficulty = 1},
    {Name = "Snake", Difficulty = 1},
    {Name = "Wolf", Difficulty = 1},
    {Name = "Bug", Difficulty = 1},
    {Name = "Wasp", Difficulty = 1},
    {Name = "Goblin", Difficulty = 1},
    {Name = "Troll", Difficulty = 1},
    {Name = "Swamp Troll", Difficulty = 1},
    {Name = "Scorpion", Difficulty = 1},
    {Name = "Larva", Difficulty = 1},
    {Name = "Dwarf", Difficulty = 1},
    {Name = "Elf", Difficulty = 1},
    {Name = "Amazon", Difficulty = 1},
    {Name = "Skeleton", Difficulty = 1},
    {Name = "Rotworm", Difficulty = 1},
    {Name = "Spider", Difficulty = 1},
    {Name = "Poison Spider", Difficulty = 1},
    {Name = "Bandit", Difficulty = 1},
    {Name = "Smuggler", Difficulty = 1},
    {Name = "Orc", Difficulty = 1},
    {Name = "Orc Spearman", Difficulty = 1},
    {Name = "Orc Shaman", Difficulty = 1},
    {Name = "Orc Warrior", Difficulty = 1},

    -- ===== Difficulty 2 - Médio (1000 kills / 30 pontos) =====
    {Name = "Monk", Difficulty = 2},
    {Name = "Winter Wolf", Difficulty = 2},
    {Name = "Frost Troll", Difficulty = 2},
    {Name = "Orc Rider", Difficulty = 2},
    {Name = "Minotaur", Difficulty = 2},
    {Name = "Minotaur Archer", Difficulty = 2},
    {Name = "Minotaur Mage", Difficulty = 2},
    {Name = "Minotaur Guard", Difficulty = 2},
    {Name = "Valkyrie", Difficulty = 2},
    {Name = "Assassin", Difficulty = 2},
    {Name = "Wild Warrior", Difficulty = 2},
    {Name = "Mammoth", Difficulty = 2},
    {Name = "Slime", Difficulty = 2},
    {Name = "Crocodile", Difficulty = 2},
    {Name = "Ghoul", Difficulty = 2},
    {Name = "Tortoise", Difficulty = 2},
    {Name = "Thornback Tortoise", Difficulty = 2},
    {Name = "Lizard Sentinel", Difficulty = 2},
    {Name = "Lizard Templar", Difficulty = 2},
    {Name = "Lizard Snakecharmer", Difficulty = 2},
    {Name = "Kongra", Difficulty = 2},
    {Name = "Sibang", Difficulty = 2},
    {Name = "Merlkin", Difficulty = 2},
    {Name = "Cyclops", Difficulty = 2},
    {Name = "Orc Leader", Difficulty = 2},
    {Name = "Orc Berserker", Difficulty = 2},
    {Name = "Orc Warlord", Difficulty = 2},
    {Name = "Dwarf Soldier", Difficulty = 2},
    {Name = "Dwarf Guard", Difficulty = 2},
    {Name = "Dwarf Geomancer", Difficulty = 2},
    {Name = "Elf Scout", Difficulty = 2},
    {Name = "Elf Arcanist", Difficulty = 2},
    {Name = "Scarab", Difficulty = 2},
    {Name = "Demon Skeleton", Difficulty = 2},
    {Name = "Barbarian Bloodwalker", Difficulty = 2},
    {Name = "Barbarian Brutetamer", Difficulty = 2},
    {Name = "Barbarian Headsplitter", Difficulty = 2},
    {Name = "Barbarian Skullhunter", Difficulty = 2},
    {Name = "Blue Djinn", Difficulty = 2},
    {Name = "Green Djinn", Difficulty = 2},
    {Name = "Efreet", Difficulty = 2},
    {Name = "Tarantula", Difficulty = 2},
    {Name = "Necromancer", Difficulty = 2},
    {Name = "Bonebeast", Difficulty = 2},
    {Name = "Vampire", Difficulty = 2},
    {Name = "Ice Witch", Difficulty = 2},

    -- ===== Difficulty 3 - Difícil (2000 kills / 50 pontos) =====
    {Name = "Dragon", Difficulty = 3},
    {Name = "Warlock", Difficulty = 3},
    {Name = "Banshee", Difficulty = 3},
    {Name = "Ancient Scarab", Difficulty = 3},
    {Name = "Black Knight", Difficulty = 3},
    {Name = "Giant Spider", Difficulty = 3},
    {Name = "Dragon Lord", Difficulty = 3},
    {Name = "Hero", Difficulty = 3},
    {Name = "Hydra", Difficulty = 3},
    {Name = "Frost Dragon", Difficulty = 3},
    {Name = "Serpent Spawn", Difficulty = 3},
    {Name = "Behemoth", Difficulty = 3},
    {Name = "Lich", Difficulty = 3},
    {Name = "Demon", Difficulty = 3},
    {Name = "Dark Torturer", Difficulty = 3},

    -- ===== NOVOS MONSTROS (sempre no fim - ver nota acima sobre índices) =====
    {Name = "Mutated Rat", Difficulty = 2},
    {Name = "Mutated Bat", Difficulty = 2},
    {Name = "Gang Member", Difficulty = 2},
    {Name = "Crazed Beggar", Difficulty = 2},
    {Name = "Mutated Tiger", Difficulty = 2},
    {Name = "Mutated Human", Difficulty = 2},
    {Name = "Carrion Worm", Difficulty = 2},
    {Name = "Nomad", Difficulty = 3},
    {Name = "Grim Reaper", Difficulty = 3},
    {Name = "Hellspawn", Difficulty = 3},
    {Name = "Wyrm", Difficulty = 3},

    -- ===== NOVOS MONSTROS (segunda leva - também sempre no fim) =====
    {Name = "Zombie", Difficulty = 2},
    {Name = "Bog Raider", Difficulty = 2},
    {Name = "Gladiator", Difficulty = 2},
    {Name = "Undead Gladiator", Difficulty = 2},
    {Name = "Braindeath", Difficulty = 2},
    {Name = "Quara Predator", Difficulty = 2},
    {Name = "Quara Constrictor", Difficulty = 2},
    {Name = "Quara Hydromancer", Difficulty = 2},
    {Name = "Quara Mantassin", Difficulty = 2},
    {Name = "Quara Pincher", Difficulty = 2},
    {Name = "Acid Blob", Difficulty = 3},
    {Name = "Death Blob", Difficulty = 3},
    {Name = "Mercury Blob", Difficulty = 3},
    {Name = "Nightmare", Difficulty = 3},
    {Name = "Nightmare Scion", Difficulty = 3},
    {Name = "Destroyer", Difficulty = 3},
    {Name = "Defiler", Difficulty = 3},
    {Name = "Plaguesmith", Difficulty = 3},
    {Name = "War Golem", Difficulty = 3},
    {Name = "Worker Golem", Difficulty = 3},

    -- ===== NOVOS MONSTROS (Yalahar / Svargrond) =====
    {Name = "Bat", Difficulty = 1},
    {Name = "Silver Rabbit", Difficulty = 1},
    {Name = "Husky", Difficulty = 1},
    {Name = "Dark Apprentice", Difficulty = 1},
    {Name = "Mad Scientist", Difficulty = 1},
    {Name = "Dark Magician", Difficulty = 2},
    {Name = "Nightstalker", Difficulty = 2},
    {Name = "Vampire Bride", Difficulty = 2},
    {Name = "Ice Golem", Difficulty = 2},
    {Name = "Crystal Spider", Difficulty = 2},
    {Name = "Lost Soul", Difficulty = 3},
    {Name = "Infernalist", Difficulty = 3},
    {Name = "Frost Giant", Difficulty = 3},
    {Name = "Frost Giantess", Difficulty = 3},
    {Name = "Cyclops Drone", Difficulty = 2},
    {Name = "Cyclops Smith", Difficulty = 2},

    -- ===== NOVOS MONSTROS (terceira leva - criaturas da planilha que
    -- tinham entrado no meio da lista por engano e corrompido os índices
    -- de storage de todo mundo; reposicionadas aqui no final, na mesma
    -- ordem em que apareciam, sem embaralhar entre si) =====
    {Name = "Badger", Difficulty = 1},
    {Name = "Bear", Difficulty = 1},
    {Name = "Black Sheep", Difficulty = 1},
    {Name = "Cobra", Difficulty = 1},
    {Name = "Deer", Difficulty = 1},
    {Name = "Hyaena", Difficulty = 1},
    {Name = "Lion", Difficulty = 1},
    {Name = "Pig", Difficulty = 1},
    {Name = "Polar Bear", Difficulty = 1},
    {Name = "Rabbit", Difficulty = 1},
    {Name = "Sheep", Difficulty = 1},
    {Name = "Skunk", Difficulty = 1},
    {Name = "Beholder", Difficulty = 2},
    {Name = "Crypt Shambler", Difficulty = 2},
    {Name = "Elder Beholder", Difficulty = 2},
    {Name = "Fire Devil", Difficulty = 2},
    {Name = "Fire Elemental", Difficulty = 2},
    {Name = "Gargoyle", Difficulty = 2},
    {Name = "Ghost", Difficulty = 2},
    {Name = "Hunter", Difficulty = 2},
    {Name = "Marid", Difficulty = 2},
    {Name = "Mummy", Difficulty = 2},
    {Name = "Priestess", Difficulty = 2},
    {Name = "Stalker", Difficulty = 2},
    {Name = "Stone Golem", Difficulty = 2},
    {Name = "War Wolf", Difficulty = 2},
    {Name = "Witch", Difficulty = 2},
    {Name = "Yeti", Difficulty = 2},
  },

  Charms = {
    {Id = 1, Name = "Poison", Description = "2% of the creature's max HP as earth damage on hit", Cost = 500, Effect = "proc_damage", CombatType = COMBAT_EARTHDAMAGE, Value = 2},
    {Id = 2, Name = "Freeze", Description = "2% of the creature's max HP as ice damage on hit", Cost = 500, Effect = "proc_damage", CombatType = COMBAT_ICEDAMAGE, Value = 2},
    {Id = 3, Name = "Zap", Description = "2% of the creature's max HP as energy damage on hit", Cost = 500, Effect = "proc_damage", CombatType = COMBAT_ENERGYDAMAGE, Value = 2},
    {Id = 4, Name = "Wound", Description = "2% of the creature's max HP as physical damage on hit", Cost = 400, Effect = "proc_damage", CombatType = COMBAT_PHYSICALDAMAGE, Value = 2},
    {Id = 5, Name = "Divine", Description = "2% of the creature's max HP as holy damage on hit", Cost = 750, Effect = "proc_damage", CombatType = COMBAT_HOLYDAMAGE, Value = 2},
    {Id = 6, Name = "Curse", Description = "2% of the creature's max HP as death damage on hit", Cost = 750, Effect = "proc_damage", CombatType = COMBAT_DEATHDAMAGE, Value = 2},
    {Id = 7, Name = "Critical", Description = "+2 critical hit chance", Cost = 1000, Effect = "critical_chance", Value = 2},
    {Id = 8, Name = "Dodge", Description = "Chance to dodge a creature's attack", Cost = 500, Effect = "dodge_chance", Value = 8},
    {Id = 9, Name = "Life Leech", Description = "+2 life leech", Cost = 1000, Effect = "life_leech", Value = 2},
    {Id = 10, Name = "Mana Leech", Description = "+2 mana leech", Cost = 1000, Effect = "mana_leech", Value = 2},
  }
}

BestiaryConfig = Config -- exposto globalmente para bestiary_charm_effects.lua

local Cache = {
  Monsters = {},      -- index -> {Name, Difficulty, RequiredKills, CharmPoints, Outfit}
  MonsterLookup = {}, -- nome do monstro -> index
  Charms = {}         -- charmId -> definição do charm
}

BestiaryCache = Cache -- idem, exposto globalmente

local function resolveOutfit(monsterType)
  local outfit = monsterType:outfit()

  return {
    type = outfit.lookType,
    auxType = outfit.lookTypeEx,
    head = outfit.lookHead,
    body = outfit.lookBody,
    legs = outfit.lookLegs,
    feet = outfit.lookFeet,
    addons = outfit.lookAddons,
    mount = outfit.lookMount
  }
end

local StartupEvent = GlobalEvent("BestiaryStartUp")

local function rebuildBestiaryCache()
  Cache.Monsters = {}
  Cache.MonsterLookup = {}

  for index, monster in ipairs(Config.Monsters) do
    local requiredKills = monster.RequiredKills or Config.DifficultyRequiredKills[monster.Difficulty] or 500
    local charmPoints = monster.CharmPoints or Config.DifficultyCharmPoints[monster.Difficulty] or 5

    local monsterType = MonsterType(monster.Name)
    local outfit = nil

    if monsterType then
      outfit = resolveOutfit(monsterType)
    else
      print("[Bestiary] Aviso: monstro '" .. monster.Name .. "' não encontrado (index " .. index .. ").")
    end

    Cache.Monsters[index] = {
      Name = monster.Name,
      Difficulty = monster.Difficulty,
      RequiredKills = requiredKills,
      CharmPoints = charmPoints,
      Outfit = outfit
    }

    Cache.MonsterLookup[monster.Name] = index
  end

  Cache.Charms = {}

  for _, charm in ipairs(Config.Charms) do
    Cache.Charms[charm.Id] = charm
  end
end

RebuildBestiaryCache = rebuildBestiaryCache -- exposto globalmente (usado por /reloadbestiary)

function StartupEvent.onStartup()
  rebuildBestiaryCache()
  return true
end

StartupEvent:type("startup")
StartupEvent:register()

local function isBestiaryCacheEmpty()
  return next(Cache.Monsters) == nil or next(Cache.Charms) == nil
end

-- ================= LOGIN / OPCODE =================

local LoginEvent = CreatureEvent("BestiaryLogin")

function LoginEvent.onLogin(player)
  if isBestiaryCacheEmpty() then
    rebuildBestiaryCache()
  end

  player:registerEvent("BestiaryExtended")
  player:registerEvent("BestiaryKill")
  player:applyEquippedCharmStats() -- addSpecialSkill não persiste entre sessões, reaplica no login
  player:sendBestiaryData()
  return true
end

LoginEvent:type("login")
LoginEvent:register()

local ExtendedEvent = CreatureEvent("BestiaryExtended")

function ExtendedEvent.onExtendedOpcode(player, opcode, buffer)
  if opcode ~= Config.BestiaryOpCode then
    return true
  end

  local status, json_data = pcall(function()
    return json.decode(buffer)
  end)

  if not status then
    return false
  end

  local action = json_data.action
  local data = json_data.data or {}

  if action == "buyCharm" then
    local ok, message = player:buyCharm(tonumber(data.charmId))

    if not ok and message then
      player:popupFYI(message)
    end
  elseif action == "equipCharm" then
    local ok, message = player:equipCharm(tonumber(data.slot), tonumber(data.charmId), data.targets)

    if not ok and message then
      player:popupFYI(message)
    end
  elseif action == "unequipCharm" then
    local ok, message = player:unequipCharm(tonumber(data.slot))

    if not ok and message then
      player:popupFYI(message)
    end
  elseif action == "buyCharmSlot" then
    local ok, message = player:buyExtraCharmSlot()

    if not ok and message then
      player:popupFYI(message)
    end
  elseif action == "buySlotExtraTarget" then
    local ok, message = player:buySlotExtraTarget(tonumber(data.slot), data.useCoins == true)

    if not ok and message then
      player:popupFYI(message)
    end
  elseif action == "refresh" then
    player:sendBestiaryData()
  end

  return true
end

ExtendedEvent:type("extendedopcode")
ExtendedEvent:register()

function Player:openBestiary()
  self:sendExtendedOpcode(Config.BestiaryOpCode, json.encode({action = "open"}))
end

function Player:closeBestiary()
  self:sendExtendedOpcode(Config.BestiaryOpCode, json.encode({action = "close"}))
end

-- ================= ENVIO DE DADOS =================

local function sendChunked(player, action, payload)
  local buffer = json.encode({action = action, data = payload})

  local parts = {}

  for i = 1, #buffer, 8191 do
    parts[#parts + 1] = buffer:sub(i, i + 8191 - 1)
  end

  if #parts == 1 then
    player:sendExtendedOpcode(Config.BestiaryOpCode, buffer)
  else
    player:sendExtendedOpcode(Config.BestiaryOpCode, "S" .. parts[1])

    for i = 2, #parts - 1 do
      player:sendExtendedOpcode(Config.BestiaryOpCode, "P" .. parts[i])
    end

    player:sendExtendedOpcode(Config.BestiaryOpCode, "E" .. parts[#parts])
  end
end

function Player:sendBestiaryConfig()
  self:sendExtendedOpcode(Config.BestiaryOpCode, json.encode({
    action = "config",
    data = {slots = self:getCharmSlots()}
  }))
end

function Player:sendBestiaryData()
  self:sendBestiaryConfig()

  local monsters = {}

  for index, monster in ipairs(Cache.Monsters) do
    table.insert(monsters, {
      id = index,
      name = monster.Name,
      difficulty = monster.Difficulty,
      required = monster.RequiredKills,
      points = monster.CharmPoints,
      outfit = monster.Outfit
    })
  end

  sendChunked(self, "monsters", monsters)

  self:sendBestiaryProgress()

  local charms = {}

  for _, charm in ipairs(Config.Charms) do
    table.insert(charms, {
      id = charm.Id,
      name = charm.Name,
      desc = charm.Description,
      cost = charm.Cost,
      effect = charm.Effect -- client usa isso pra saber se precisa abrir o seletor de alvo (só "proc_damage")
    })
  end

  self:sendExtendedOpcode(Config.BestiaryOpCode, json.encode({
    action = "charms",
    data = charms
  }))

  self:sendCharmState()
  self:sendCharmPointsUpdate()
end

function Player:sendBestiaryProgress()
  local progress = {}

  for index, _ in ipairs(Cache.Monsters) do
    local kills = self:getBestiaryKills(index)
    local completed = self:isBestiaryCompleted(index)

    if kills > 0 or completed then
      table.insert(progress, {id = index, kills = kills, completed = completed})
    end
  end

  self:sendExtendedOpcode(Config.BestiaryOpCode, json.encode({
    action = "progress",
    data = progress
  }))
end

function Player:sendBestiaryUpdate(index)
  self:sendExtendedOpcode(Config.BestiaryOpCode, json.encode({
    action = "update",
    data = {
      id = index,
      kills = self:getBestiaryKills(index),
      completed = self:isBestiaryCompleted(index)
    }
  }))
end

function Player:sendCharmPointsUpdate()
  self:sendExtendedOpcode(Config.BestiaryOpCode, json.encode({
    action = "points",
    data = self:getCharmPoints()
  }))
end

function Player:sendCharmState()
  local unlocked = {}

  for charmId, _ in pairs(Cache.Charms) do
    if self:hasCharmUnlocked(charmId) then
      table.insert(unlocked, charmId)
    end
  end

  local slots = {}
  local slotTargets = {}
  local slotExtraTarget = {}

  for slot = 1, self:getCharmSlots() do
    slots[slot] = self:getCharmSlot(slot)
    slotTargets[slot] = self:getCharmSlotTargets(slot)
    slotExtraTarget[slot] = self:hasSlotExtraTarget(slot)
  end

  self:sendExtendedOpcode(Config.BestiaryOpCode, json.encode({
    action = "charmState",
    data = {
      unlocked = unlocked,
      slots = slots,
      slotTargets = slotTargets,           -- [slot] = {{id=.., name=..}, ...} até 2 entradas, só preenchido pra charms "proc_damage"
      slotExtraTarget = slotExtraTarget,   -- [slot] = true/false, permite 2 alvos nesse slot
      cooldown = self:getCharmSwapCooldownRemaining(),
      hasExtraSlot = self:hasExtraCharmSlot(),
      extraSlotCost = Config.ExtraCharmSlotCost,
      extraTargetCoinsCost = Config.ExtraTargetCoinsCost,
      extraTargetGoldCost = Config.ExtraTargetGoldCost
    }
  }))
end

-- ================= KILLS / PROGRESSO =================

local function getBestiaryPartyReceivers(player)
  local receivers = {}
  local added = {}

  local function addReceiver(member)
    if not member or not member:isPlayer() then
      return
    end

    local guid = member:getGuid()

    if added[guid] then
      return
    end

    added[guid] = true
    table.insert(receivers, member)
  end

  if not Config.Party.Enabled then
    addReceiver(player)
    return receivers
  end

  local party = player:getParty()

  if not party then
    addReceiver(player)
    return receivers
  end

  local killerPos = player:getPosition()

  local function isInRange(member)
    if Config.Party.Range == 0 then
      return true
    end

    local memberPos = member:getPosition()

    return memberPos.z == killerPos.z and memberPos:getDistance(killerPos) <= Config.Party.Range
  end

  local leader = party:getLeader()

  if leader and isInRange(leader) then
    addReceiver(leader)
  end

  for _, member in ipairs(party:getMembers()) do
    if member and isInRange(member) then
      addReceiver(member)
    end
  end

  return receivers
end

local KillEvent = CreatureEvent("BestiaryKill")

function KillEvent.onKill(player, target)
  if not player or not target then
    return true
  end

  if not player:isPlayer() or not target:isMonster() or target:getMaster() then
    return true
  end

  local index = Cache.MonsterLookup[target:getName()]

  if not index then
    return true
  end

  local receivers = getBestiaryPartyReceivers(player)
  local count = #receivers

  local killValue = 100

  if count == 1 then
    killValue = 100
  elseif count == 2 then
    killValue = 50
  elseif count == 4 then
    killValue = 25
  else
    player:bestiaryProcessKill(index, 100)
    return true
  end

  for _, receiver in ipairs(receivers) do
    receiver:bestiaryProcessKill(index, killValue)
  end

  return true
end

KillEvent:type("kill")
KillEvent:register()

function Player:getBestiaryKills(index)
  return math.max(0, self:getStorageValue(Config.StorageBestiaryKillsBase + index))
end

function Player:getBestiaryKillRemainder(index)
  return math.max(0, self:getStorageValue(Config.StorageBestiaryKillsRemainderBase + index))
end

function Player:isBestiaryCompleted(index)
  return self:getStorageValue(Config.StorageBestiaryCompletedBase + index) == 1
end

function Player:addBestiaryKill(index, killValue)
  killValue = tonumber(killValue) or 100

  local currentKills = self:getBestiaryKills(index)
  local currentRemainder = self:getBestiaryKillRemainder(index)

  local total = currentRemainder + killValue
  local fullKills = math.floor(total / 100)
  local newRemainder = total % 100

  if fullKills > 0 then
    self:setStorageValue(Config.StorageBestiaryKillsBase + index, currentKills + fullKills)
  end

  self:setStorageValue(Config.StorageBestiaryKillsRemainderBase + index, newRemainder)
end

function Player:bestiaryProcessKill(index, killValue)
  local monster = Cache.Monsters[index]

  if not monster then
    return
  end

  local wasCompleted = self:isBestiaryCompleted(index)

  self:addBestiaryKill(index, killValue)

  if not wasCompleted and self:getBestiaryKills(index) >= monster.RequiredKills then
    self:completeBestiaryEntry(index, monster)
  else
    self:sendBestiaryUpdate(index)
  end

  -- Mantém o Bestiary Tracker sincronizado, se esse bicho estiver sendo
  -- trackeado (Player:sendTrackerUpdate é definida em bestiary_tracker.lua;
  -- checagem defensiva caso esse arquivo não esteja carregado por algum motivo).
  if self.sendTrackerUpdate then
    self:sendTrackerUpdate(index)
  end
end

function Player:completeBestiaryEntry(index, monster)
  self:setStorageValue(Config.StorageBestiaryCompletedBase + index, 1)
  self:addCharmPoints(monster.CharmPoints)
  self:sendBestiaryUpdate(index)

  self:sendTextMessage(
    MESSAGE_STATUS_CONSOLE_BLUE,
    "[Bestiary] You have completed the " .. monster.Name .. " bestiary entry! +" .. monster.CharmPoints .. " Charm Points."
  )
end

-- ================= PONTOS DE CHARM =================

function Player:getCharmPoints()
  return math.max(0, self:getStorageValue(Config.StorageCharmPoints))
end

function Player:addCharmPoints(amount)
  amount = tonumber(amount) or 0

  local newValue = math.max(0, self:getCharmPoints() + amount)

  self:setStorageValue(Config.StorageCharmPoints, newValue)
  self:sendCharmPointsUpdate()
end

-- ================= CHARMS: COMPRA =================

function Player:hasCharmUnlocked(charmId)
  return self:getStorageValue(Config.StorageCharmUnlockedBase + charmId) == 1
end

function Player:buyCharm(charmId)
  local charm = Cache.Charms[charmId]

  if not charm then
    return false, "Invalid charm (id " .. tostring(charmId) .. "). If this keeps happening after a script reload, try /reloadbestiary."
  end

  if self:hasCharmUnlocked(charmId) then
    return false, "You already own this charm."
  end

  local points = self:getCharmPoints()

  if points < charm.Cost then
    return false, "You don't have enough Charm Points."
  end

  self:addCharmPoints(-charm.Cost)
  self:setStorageValue(Config.StorageCharmUnlockedBase + charmId, 1)
  self:sendCharmState()

  self:sendTextMessage(
    MESSAGE_STATUS_CONSOLE_BLUE,
    "[Bestiary] You have unlocked the charm: " .. charm.Name .. "."
  )

  return true
end

-- ================= CHARMS: SLOTS =================

local StatEffectSkills = {
  critical_chance = {SPECIALSKILL_CRITICALHITCHANCE},
  life_leech = {SPECIALSKILL_LIFELEECHCHANCE, SPECIALSKILL_LIFELEECHAMOUNT},
  mana_leech = {SPECIALSKILL_MANALEECHCHANCE, SPECIALSKILL_MANALEECHAMOUNT},
}

local function applyCharmStatBonus(player, charm, sign)
  local skills = StatEffectSkills[charm.Effect]

  if not skills then
    return
  end

  for _, skillType in ipairs(skills) do
    player:addSpecialSkill(skillType, charm.Value * sign)
  end
end

function Player:applyEquippedCharmStats()
  for _, charmId in ipairs(self:getActiveCharmIds()) do
    local charm = Cache.Charms[charmId]

    if charm then
      applyCharmStatBonus(self, charm, 1)
    end
  end
end

function Player:getCharmSlot(slot)
  return math.max(0, self:getStorageValue(Config.StorageCharmSlotBase + slot))
end

-- ===== Seletor de alvo dos charms elementais =====

local function charmSlotTargetOffset(slot, targetIndex)
  return (slot - 1) * 2 + targetIndex
end

-- Retorna o número do monstro (index em Cache.Monsters) selecionado como
-- alvo targetIndex (1 ou 2) desse slot, ou 0 se não tiver nenhum.
function Player:getCharmSlotTargetIndex(slot, targetIndex)
  return math.max(0, self:getStorageValue(Config.StorageCharmSlotTargetIndexBase + charmSlotTargetOffset(slot, targetIndex)))
end

-- Grava (ou limpa, se monsterIndex for nil/0) o alvo targetIndex (1 ou 2)
-- desse slot. Sempre grava o index (pro Lua/UI) E o hash (pro combat.cpp)
-- juntos, pra nunca ficarem dessincronizados.
function Player:setCharmSlotTarget(slot, targetIndex, monsterIndex)
  local offset = charmSlotTargetOffset(slot, targetIndex)
  monsterIndex = tonumber(monsterIndex)

  if monsterIndex and monsterIndex > 0 and Cache.Monsters[monsterIndex] then
    local monster = Cache.Monsters[monsterIndex]
    local lookType = (monster.Outfit and monster.Outfit.type) or 0
    self:setStorageValue(Config.StorageCharmSlotTargetIndexBase + offset, monsterIndex)
    self:setStorageValue(Config.StorageCharmSlotTargetHashBase + offset, lookType)
  else
    self:setStorageValue(Config.StorageCharmSlotTargetIndexBase + offset, 0)
    self:setStorageValue(Config.StorageCharmSlotTargetHashBase + offset, 0)
  end
end

function Player:clearCharmSlotTargets(slot)
  self:setCharmSlotTarget(slot, 1, nil)
  self:setCharmSlotTarget(slot, 2, nil)
end

-- Lista (até 2) {id=monsterIndex, name=monsterName} dos alvos selecionados
-- nesse slot. Usado pra mandar pro client (sendCharmState).
function Player:getCharmSlotTargets(slot)
  local targets = {}

  for targetIndex = 1, 2 do
    local index = self:getCharmSlotTargetIndex(slot, targetIndex)

    if index > 0 and Cache.Monsters[index] then
      table.insert(targets, {id = index, name = Cache.Monsters[index].Name})
    end
  end

  return targets
end

-- Slot comprou o desbloqueio de 2º alvo? (permanente, uma vez por slot)
function Player:hasSlotExtraTarget(slot)
  return self:getStorageValue(Config.StorageCharmSlotExtraTargetBase + slot) > 0
end

-- Compra o 2º alvo pra um slot específico. useCoins = true paga com
-- Config.MyProjectCoinItemId, false/nil paga com gold do inventário (não do
-- bank - troque pra removeBankBalance aqui se preferir cobrar do bank).
function Player:buySlotExtraTarget(slot, useCoins)
  if not slot or slot < 1 or slot > self:getCharmSlots() then
    return false, "Invalid charm slot."
  end

  if self:hasSlotExtraTarget(slot) then
    return false, "This slot already has the extra target unlocked."
  end

  if useCoins then
    if self:getItemCount(Config.MyProjectCoinItemId) < Config.ExtraTargetCoinsCost then
      return false, "You need " .. Config.ExtraTargetCoinsCost .. " My Project Coins."
    end

    self:removeItem(Config.MyProjectCoinItemId, Config.ExtraTargetCoinsCost)
  else
    if not self:removeMoney(Config.ExtraTargetGoldCost) then
      return false, "You need " .. Config.ExtraTargetGoldCost .. " gold."
    end
  end

  self:setStorageValue(Config.StorageCharmSlotExtraTargetBase + slot, 1)
  self:sendCharmState()

  self:sendTextMessage(
    MESSAGE_STATUS_CONSOLE_BLUE,
    "[Bestiary] Slot " .. slot .. " can now target 2 creatures!"
  )

  return true
end

function Player:hasExtraCharmSlot()
  return self:getStorageValue(Config.StorageExtraCharmSlot) > 0
end

function Player:getCharmSlots()
  local slots = Config.CharmSlots

  if self:hasExtraCharmSlot() then
    slots = slots + 1
  end

  return math.min(slots, Config.MaxCharmSlots)
end

function Player:buyExtraCharmSlot()
  if self:hasExtraCharmSlot() then
    return false, "You already own the extra charm slot."
  end

  local points = self:getCharmPoints()

  if points < Config.ExtraCharmSlotCost then
    return false, "You don't have enough Charm Points."
  end

  self:addCharmPoints(-Config.ExtraCharmSlotCost)
  self:setStorageValue(Config.StorageExtraCharmSlot, 1)
  self:sendBestiaryConfig()
  self:sendCharmState()

  self:sendTextMessage(
    MESSAGE_STATUS_CONSOLE_BLUE,
    "[Bestiary] You unlocked an extra charm slot!"
  )

  return true
end

function Player:getCharmSwapCooldownRemaining()
  local expiresAt = self:getStorageValue(Config.StorageCharmCooldown)

  if expiresAt <= 0 then
    return 0
  end

  local remaining = expiresAt - os.time()

  return remaining > 0 and remaining or 0
end

local function startCharmCooldown(player)
  player:setStorageValue(Config.StorageCharmCooldown, os.time() + Config.CharmSwapCooldown)
end

local function removeCharmFromSlot(player, slot)
  local charmId = player:getCharmSlot(slot)

  if charmId == 0 then
    return true
  end

  if player:getBankBalance() < Config.CharmRemovalCost then
    return false, "You need " .. Config.CharmRemovalCost .. " gold in your bank to remove a charm."
  end

  local charm = Cache.Charms[charmId]

  player:setBankBalance(player:getBankBalance() - Config.CharmRemovalCost)
  player:setStorageValue(Config.StorageCharmSlotBase + slot, 0)
  player:clearCharmSlotTargets(slot)

  if charm then
    applyCharmStatBonus(player, charm, -1)
  end

  player:sendTextMessage(
    MESSAGE_STATUS_CONSOLE_BLUE,
    "[Bestiary] " .. Config.CharmRemovalCost .. " gold was withdrawn from your bank to remove the charm."
  )

  return true
end

-- targets: nil pra charms que não são "proc_damage". Pra charms "proc_damage"
-- (Poison/Freeze/Zap/Wound/Divine/Curse), uma lista com 1 ou 2 números de
-- monstro (index em Cache.Monsters) - o player precisa já ter completado o
-- bestiary desses monstros. 2 alvos só é aceito se o slot já comprou o
-- desbloqueio (Player:hasSlotExtraTarget).
function Player:equipCharm(slot, charmId, targets)
  if not slot or slot < 1 or slot > self:getCharmSlots() then
    return false, "Invalid charm slot."
  end

  local charm = Cache.Charms[charmId]

  if not charm then
    return false, "Invalid charm (id " .. tostring(charmId) .. "). If this keeps happening after a script reload, try /reloadbestiary."
  end

  if self:getCharmSwapCooldownRemaining() > 0 then
    return false, "You need to wait before swapping charms again."
  end

  if not self:hasCharmUnlocked(charmId) then
    return false, "You haven't unlocked this charm yet."
  end

  for i = 1, self:getCharmSlots() do
    if i ~= slot and self:getCharmSlot(i) == charmId then
      return false, "This charm is already equipped in another slot."
    end
  end

  local targetIndexes = nil

  if charm.Effect == "proc_damage" then
    targetIndexes = targets or {}

    if #targetIndexes < 1 then
      return false, "You must select a target creature for this charm."
    end

    if #targetIndexes > 2 then
      return false, "You can select at most 2 target creatures."
    end

    if #targetIndexes == 2 and not self:hasSlotExtraTarget(slot) then
      return false, "This slot doesn't have the extra target unlocked."
    end

    for _, monsterIndex in ipairs(targetIndexes) do
      monsterIndex = tonumber(monsterIndex)
      local monster = monsterIndex and Cache.Monsters[monsterIndex]

      if not monster then
        return false, "Invalid target creature."
      end

      if not self:isBestiaryCompleted(monsterIndex) then
        return false, "You haven't completed the bestiary for " .. monster.Name .. " yet."
      end
    end
  end

  if self:getCharmSlot(slot) > 0 then
    local ok, message = removeCharmFromSlot(self, slot)

    if not ok then
      return false, message
    end
  end

  self:setStorageValue(Config.StorageCharmSlotBase + slot, charmId)
  self:clearCharmSlotTargets(slot)

  if targetIndexes then
    for i, monsterIndex in ipairs(targetIndexes) do
      self:setCharmSlotTarget(slot, i, monsterIndex)
    end
  end

  applyCharmStatBonus(self, charm, 1)
  startCharmCooldown(self)
  self:sendCharmState()

  self:sendTextMessage(
    MESSAGE_STATUS_CONSOLE_BLUE,
    "[Bestiary] Charm equipped: " .. charm.Name .. "."
  )

  return true
end

function Player:unequipCharm(slot)
  if not slot or slot < 1 or slot > self:getCharmSlots() then
    return false, "Invalid charm slot."
  end

  if self:getCharmSlot(slot) == 0 then
    return false, "This slot is already empty."
  end

  if self:getCharmSwapCooldownRemaining() > 0 then
    return false, "You need to wait before swapping charms again."
  end

  local ok, message = removeCharmFromSlot(self, slot)

  if not ok then
    return false, message
  end

  startCharmCooldown(self)
  self:sendCharmState()

  return true
end

-- ================= HELPERS PARA OS EFEITOS (bestiary_charm_effects.lua) =================

function Player:getActiveCharmIds()
  local list = {}

  for slot = 1, self:getCharmSlots() do
    local charmId = self:getCharmSlot(slot)

    if charmId > 0 then
      table.insert(list, charmId)
    end
  end

  return list
end

function Player:hasCharmActive(charmId)
  for slot = 1, self:getCharmSlots() do
    if self:getCharmSlot(slot) == charmId then
      return true
    end
  end

  return false
end

function Player:getActiveCharmsByEffect(effectKey)
  local list = {}

  for _, charmId in ipairs(self:getActiveCharmIds()) do
    local charm = Cache.Charms[charmId]

    if charm and charm.Effect == effectKey then
      table.insert(list, charm)
    end
  end

  return list
end

function Player:getCharmEffectValue(effectKey)
  local total = 0

  for _, charmId in ipairs(self:getActiveCharmIds()) do
    local charm = Cache.Charms[charmId]

    if charm and charm.Effect == effectKey then
      total = total + charm.Value
    end
  end

  return total
end