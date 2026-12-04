--[[
  Bestiary Admin/Debug Commands
  ------------------------------
  Comandos de GM pra mexer manualmente em Pontos de Charm e simular kills
  do bestiary, sem precisar depender do /setstorage genérico do servidor
  (que exige saber a storage certa e NÃO atualiza a janela do player em
  tempo real, já que não passa pela API do Bestiary).

  Restrito a ACCOUNT_TYPE_GOD - troque pra ACCOUNT_TYPE_GAMEMASTER (ou
  outro nível) se quiser liberar pra mais gente.
]]

-- /addcharmpoints 10000                  -> adiciona pra você mesmo
-- /addcharmpoints Nome Do Player, 10000        -> adiciona pro player "Nome Do Player" (precisa estar online)
-- Aceita valor negativo pra remover pontos.
local AddCharmPoints = TalkAction("/addcharmpoints")

function AddCharmPoints.onSay(player, words, param)
  param = param:gsub("^%s+", ""):gsub("%s+$", "")

  local targetName, amountStr = param:match("^(.-),%s*(%-?%d+)$")
  local target, amount

  if targetName and amountStr then
    target = Player(targetName)
    amount = tonumber(amountStr)
  else
    amount = tonumber(param)
    target = amount and player or nil
  end

  if not amount then
    player:sendTextMessage(
      MESSAGE_STATUS_SMALL,
      "Usage: /addcharmpoints amount  OR  /addcharmpoints playerName, amount"
    )
    return false
  end

  if not target then
    player:sendTextMessage(MESSAGE_STATUS_SMALL, "Player not found or not online.")
    return false
  end

  target:addCharmPoints(amount)

  player:sendTextMessage(
    MESSAGE_STATUS_SMALL,
    "Added " .. amount .. " Charm Points to " .. target:getName() .. ". New balance: " .. target:getCharmPoints() .. "."
  )

  return false
end

AddCharmPoints:accountType(ACCOUNT_TYPE_GOD)
AddCharmPoints:register()

local SetBestiaryKills = TalkAction("/setbestiarykills")

function SetBestiaryKills.onSay(player, words, param)
  param = param:gsub("^%s+", ""):gsub("%s+$", "")

  -- Tenta primeiro o formato com 3 partes (playerName, monsterName, amount).
  -- Se não bater (só tem 1 vírgula), cai pro formato de 2 partes (monsterName, amount)
  -- e o alvo vira o próprio caller.
  local targetName, monsterName, amountStr = param:match("^(.-),%s*(.-),%s*(%d+)$")
  local target

  if targetName and monsterName and amountStr then
    target = Player(targetName)
  else
    monsterName, amountStr = param:match("^(.-),%s*(%d+)$")
    target = player
  end

  if not monsterName or not amountStr then
    player:sendTextMessage(
      MESSAGE_STATUS_SMALL,
      "Usage: /setbestiarykills monsterName, amount  OR  /setbestiarykills playerName, monsterName, amount"
    )
    return false
  end

  if not target then
    player:sendTextMessage(MESSAGE_STATUS_SMALL, "Player not found or not online.")
    return false
  end

  local index = BestiaryCache.MonsterLookup[monsterName]

  if not index then
    player:sendTextMessage(MESSAGE_STATUS_SMALL, "Monster not found in the bestiary: " .. monsterName)
    return false
  end

  local amount = tonumber(amountStr)

  for i = 1, amount do
    target:bestiaryProcessKill(index, 100)
  end

  player:sendTextMessage(
    MESSAGE_STATUS_SMALL,
    "Simulated " .. amount .. " kills of " .. monsterName .. " for " .. target:getName() .. ". Current total: " .. target:getBestiaryKills(index) .. "."
  )

  return false
end

SetBestiaryKills:accountType(ACCOUNT_TYPE_GOD)
SetBestiaryKills:register()

-- /resetcharmcooldown                  -> zera pra você mesmo
-- /resetcharmcooldown Nome Do Player         -> zera pro player informado (precisa estar online)
local ResetCharmCooldown = TalkAction("/resetcharmcooldown")

function ResetCharmCooldown.onSay(player, words, param)
  param = param:gsub("^%s+", ""):gsub("%s+$", "")

  local target = player

  if param ~= "" then
    target = Player(param)

    if not target then
      player:sendTextMessage(MESSAGE_STATUS_SMALL, "Player not found or not online.")
      return false
    end
  end

  target:setStorageValue(BestiaryConfig.StorageCharmCooldown, 0)
  target:sendCharmState() -- atualiza a janela na hora, sem precisar relogar

  player:sendTextMessage(MESSAGE_STATUS_SMALL, "Charm swap cooldown reset for " .. target:getName() .. ".")

  return false
end

ResetCharmCooldown:accountType(ACCOUNT_TYPE_GOD)
ResetCharmCooldown:register()

-- /reloadbestiary
-- Força reconstruir o Cache de monstros/charms na mão (mesma função que
-- roda no boot do servidor). Use depois de um /reload scripts se
-- começar a dar "Invalid charm" ou os monstros sumirem da lista - é sinal
-- de que o Cache ficou vazio porque o evento de startup não rodou de novo.
local ReloadBestiary = TalkAction("/reloadbestiary")

function ReloadBestiary.onSay(player, words, param)
  RebuildBestiaryCache()

  player:sendTextMessage(
    MESSAGE_STATUS_SMALL,
    "Bestiary cache rebuilt: " .. #BestiaryCache.Monsters .. " monsters, " .. #BestiaryConfig.Charms .. " charms."
  )

  return false
end

ReloadBestiary:accountType(ACCOUNT_TYPE_GOD)
ReloadBestiary:register()

-- /checkcharm Poison
-- Mostra o estado real (server-side) de um charm pelo nome: se está no
-- Cache, se você já desbloqueou, e em qual slot (se equipado). Útil pra
-- confirmar se um "Invalid charm" é cache vazio ou outra coisa.
local CheckCharm = TalkAction("/checkcharm")

function CheckCharm.onSay(player, words, param)
  param = param:gsub("^%s+", ""):gsub("%s+$", "")

  if param == "" then
    player:sendTextMessage(MESSAGE_STATUS_SMALL, "Usage: /checkcharm charmName")
    return false
  end

  local foundId, foundCharm = nil, nil

  for charmId, charm in pairs(BestiaryCache.Charms) do
    if charm.Name:lower() == param:lower() then
      foundId = charmId
      foundCharm = charm
      break
    end
  end

  if not foundCharm then
    player:sendTextMessage(
      MESSAGE_STATUS_SMALL,
      "'" .. param .. "' not found in the charm cache (cache has " .. #BestiaryConfig.Charms .. " charms configured). Try /reloadbestiary."
    )
    return false
  end

  local unlocked = player:hasCharmUnlocked(foundId)
  local equippedSlot = "none"

  for slot = 1, player:getCharmSlots() do
    if player:getCharmSlot(slot) == foundId then
      equippedSlot = tostring(slot)
      break
    end
  end

  player:sendTextMessage(
    MESSAGE_STATUS_SMALL,
    "[" .. foundId .. "] " .. foundCharm.Name .. " - unlocked: " .. tostring(unlocked) .. " - equipped slot: " .. equippedSlot
  )

  return false
end

CheckCharm:accountType(ACCOUNT_TYPE_GOD)
CheckCharm:register()

-- /checkcharmtargets
-- Mostra os 4 slots, o que tá equipado em cada um e o(s) alvo(s)
-- selecionado(s) (só charms "proc_damage" têm alvo). Útil pra confirmar se
-- o equip realmente salvou o monstro certo, sem depender da UI do client.
local CheckCharmTargets = TalkAction("/checkcharmtargets")

function CheckCharmTargets.onSay(player, words, param)
  for slot = 1, player:getCharmSlots() do
    local charmId = player:getCharmSlot(slot)

    if charmId == 0 then
      player:sendTextMessage(MESSAGE_STATUS_SMALL, "Slot " .. slot .. ": empty")
    else
      local charm = BestiaryCache.Charms[charmId]
      local charmName = charm and charm.Name or ("id " .. charmId)

      if charm and charm.Effect == "proc_damage" then
        local targets = player:getCharmSlotTargets(slot)
        local names = {}

        for _, target in ipairs(targets) do
          table.insert(names, target.name)
        end

        local targetsText = #names > 0 and table.concat(names, ", ") or "NONE (bug - proc_damage sem alvo salvo)"
        local extra = player:hasSlotExtraTarget(slot) and " [2-target unlocked]" or ""

        player:sendTextMessage(MESSAGE_STATUS_SMALL, "Slot " .. slot .. ": " .. charmName .. " -> " .. targetsText .. extra)
      else
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "Slot " .. slot .. ": " .. charmName .. " (global, no target)")
      end
    end
  end

  return false
end

CheckCharmTargets:accountType(ACCOUNT_TYPE_GOD)
CheckCharmTargets:register()

-- /testhealthchange
-- Testa se o hook onHealthChange dispara pra QUALQUER mudança de vida
-- (não precisa ser combate). Ative o DEBUG=true em
-- bestiary_charm_effects.lua antes de testar.
--
-- Se isso NÃO imprimir "[BestiaryCharm] fired:" no console -> o registro
-- do evento tá quebrado (não é específico de combate).
--
-- Se isso IMPRIME "fired:" mas bater num monstro de verdade não imprime
-- nada -> o registro funciona, mas o pipeline de dano de combate desse
-- fork não passa pelo CreatureEvent healthchange. Nesse caso realmente
-- precisa de uma mudança na source (C++) pra disparar esse evento (ou
-- achar outro hook) - me manda o creature.cpp e/ou combat.cpp que eu vejo
-- exatamente onde encaixar.
local TestHealthChange = TalkAction("/testhealthchange")

function TestHealthChange.onSay(player, words, param)
  player:sendTextMessage(MESSAGE_STATUS_SMALL, "Testando addHealth direto - olha o console do server.")
  player:addHealth(-1)
  player:addHealth(1) -- desfaz, só queria disparar o evento
  return false
end

TestHealthChange:accountType(ACCOUNT_TYPE_GOD)
TestHealthChange:register()

-- /checkcharmstate                  -> mostra o seu próprio estado
-- /checkcharmstate Nome Do Player         -> mostra o estado do player informado (precisa estar online)
--
-- Dump CRU de tudo que o Equip/Remove de charms lê: os 4 slots (storage +
-- valor resolvido), o cooldown (storage + computado), hasExtraCharmSlot e
-- os charms desbloqueados. Feito pra comparar 2 personagens lado a lado
-- (ex: main "sem botão Equip" vs maker "com botão Equip") e achar em qual
-- storage exatamente eles divergem.
--
-- O que procurar no output:
--  - Slot com "INVALID/UNKNOWN id" = a storage desse slot tem um número
--    que não bate com NENHUM charm real (1-10) - o slot não devia
--    aparecer como equipado, é bug de outro tipo (client tratando isso
--    como vazio de qualquer forma).
--  - Slot resolvendo pra um charm que faz sentido só que o player NUNCA
--    equipou de verdade = a storage desse slot (88661-88664) tem um valor
--    que POR COINCIDÊNCIA bate com um id de charm real (1-10) - forte
--    sinal de colisão: outro sistema (fora do bestiary.lua) também está
--    escrevendo nessa MESMA storage numérica em personagens mais antigos.
--  - Linha do Cooldown marcada "MAIOR QUE O COOLDOWN MAXIMO" = a storage
--    88670 tem um valor que não pode ter vindo de startCharmCooldown (só
--    grava os.time()+3600) - mesmo sinal de colisão de storage, só que na
--    storage do cooldown.
local CheckCharmState = TalkAction("/checkcharmstate")

function CheckCharmState.onSay(player, words, param)
  param = param:gsub("^%s+", ""):gsub("%s+$", "")

  local target = player

  if param ~= "" then
    target = Player(param)

    if not target then
      player:sendTextMessage(MESSAGE_STATUS_SMALL, "Player not found or not online.")
      return false
    end
  end

  local Config = BestiaryConfig
  local Cache = BestiaryCache

  local lines = {}

  table.insert(lines, "===== Charm state: " .. target:getName() .. " =====")
  table.insert(
    lines,
    "getCharmSlots()=" .. target:getCharmSlots() ..
    " | hasExtraCharmSlot()=" .. tostring(target:hasExtraCharmSlot()) ..
    " (storage " .. Config.StorageExtraCharmSlot .. "=" .. target:getStorageValue(Config.StorageExtraCharmSlot) .. ")"
  )

  for slot = 1, 4 do
    local storageId = Config.StorageCharmSlotBase + slot
    local raw = target:getStorageValue(storageId)
    local resolved = target:getCharmSlot(slot)
    local charm = Cache.Charms[resolved]
    local charmName

    if resolved == 0 then
      charmName = "empty"
    elseif charm then
      charmName = charm.Name .. " (id " .. resolved .. ")"
    else
      charmName = "INVALID/UNKNOWN id " .. resolved .. " <- SUSPEITO DE COLISAO"
    end

    table.insert(lines, "Slot " .. slot .. ": storage " .. storageId .. "=" .. raw .. " -> " .. charmName)
  end

  local cooldownRaw = target:getStorageValue(Config.StorageCharmCooldown)
  local remaining = target:getCharmSwapCooldownRemaining()
  local cooldownFlag = ""

  if remaining > Config.CharmSwapCooldown then
    cooldownFlag = " <- MAIOR QUE O COOLDOWN MAXIMO (" .. Config.CharmSwapCooldown .. "s) - SUSPEITO DE COLISAO"
  end

  table.insert(
    lines,
    "Cooldown: storage " .. Config.StorageCharmCooldown .. "=" .. cooldownRaw ..
    " | os.time()=" .. os.time() .. " | remaining=" .. remaining .. "s" .. cooldownFlag
  )

  local unlockedNames = {}

  for charmId, charm in pairs(Cache.Charms) do
    if target:hasCharmUnlocked(charmId) then
      table.insert(unlockedNames, charm.Name .. " (id " .. charmId .. ")")
    end
  end

  table.insert(lines, "Unlocked: " .. (#unlockedNames > 0 and table.concat(unlockedNames, ", ") or "none"))

  for _, line in ipairs(lines) do
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, line)
  end

  return false
end

CheckCharmState:accountType(ACCOUNT_TYPE_GOD)
CheckCharmState:register()

-- /resetallcharms confirm
--
-- Reset EM MASSA: desequipa os charms de TODOS os players (online e
-- offline). NÃO mexe em Pontos de Charm, em charms COMPRADOS/desbloqueados
-- (continuam desbloqueados, só não ficam mais equipados em nenhum slot),
-- no slot extra comprado, no desbloqueio de 2º alvo por slot, nem em
-- nenhuma kill/completion do bestiary - só limpa QUEM está equipado
-- em QUAL slot (e o cooldown + os alvos elementais escolhidos, que só
-- fazem sentido com um charm equipado).
--
-- Exige "confirm" de propósito: afeta TODO MUNDO de uma vez, sem volta
-- (não existe undo pra isso).
--
-- Online: reverte o addSpecialSkill de Critical/Life Leech/Mana Leech
-- (esses NÃO persistem sozinhos - moram só em memória enquanto o player tá
-- online - então dá pra limpar a storage sem reverter isso na mão e o
-- bônus continuaria ativo até o player relogar) e reenvia o estado limpo
-- pro client na hora (sendCharmState), sem precisar relogar.
--
-- Offline: não dá pra rodar Player:setStorageValue em quem não tá
-- carregado, então isso vai direto na tabela `player_storage` via SQL.
-- Se o nome dessa tabela for diferente no seu schema, ajuste a query
-- abaixo (é a única parte offline-specific).
local ResetAllCharms = TalkAction("/resetallcharms")

-- Cópia local do StatEffectSkills de bestiary.lua - é uma local lá dentro,
-- então não dá pra chamar Player:removeCharmFromSlot/applyCharmStatBonus
-- daqui. Se um dia adicionar um charm novo com Effect que mexe em
-- addSpecialSkill, espelha essa tabela aqui também.
local StatEffectSkillsMirror = {
  critical_chance = {SPECIALSKILL_CRITICALHITCHANCE},
  life_leech = {SPECIALSKILL_LIFELEECHCHANCE, SPECIALSKILL_LIFELEECHAMOUNT},
  mana_leech = {SPECIALSKILL_MANALEECHCHANCE, SPECIALSKILL_MANALEECHAMOUNT},
}

function ResetAllCharms.onSay(player, words, param)
  param = param:gsub("^%s+", ""):gsub("%s+$", "")

  if param:lower() ~= "confirm" then
    player:sendTextMessage(
      MESSAGE_STATUS_SMALL,
      "This unequips EVERY player's charms (keeps: Charm Points, purchased charms, extra slot, bestiary kills). Type /resetallcharms confirm to proceed."
    )
    return false
  end

  local Config = BestiaryConfig
  local Cache = BestiaryCache

  -- Todas as storages que serão zeradas (mesma lista usada nos 2 caminhos
  -- abaixo, online e offline, pra nunca ficarem dessincronizadas).
  local storageKeys = {Config.StorageCharmCooldown}

  for slot = 1, Config.MaxCharmSlots do
    table.insert(storageKeys, Config.StorageCharmSlotBase + slot)

    for targetIndex = 1, 2 do
      local offset = (slot - 1) * 2 + targetIndex
      table.insert(storageKeys, Config.StorageCharmSlotTargetIndexBase + offset)
      table.insert(storageKeys, Config.StorageCharmSlotTargetHashBase + offset)
    end
  end

  -- ===== ONLINE: reverte o bônus em memória + zera storage + avisa o client =====
  local affectedOnline = 0

  local onlineTotal = 0

  for _, online in ipairs(Game.getPlayers()) do
    onlineTotal = onlineTotal + 1
    local before = {}
    local hadAnyCharm = false

    for slot = 1, online:getCharmSlots() do
      local charmId = online:getCharmSlot(slot)
      before[slot] = charmId

      if charmId > 0 then
        hadAnyCharm = true
        local charm = Cache.Charms[charmId]

        if charm then
          local skills = StatEffectSkillsMirror[charm.Effect]

          if skills then
            for _, skillType in ipairs(skills) do
              online:addSpecialSkill(skillType, -charm.Value)
            end
          end
        end
      end
    end

    if hadAnyCharm then
      affectedOnline = affectedOnline + 1
    end

    for _, key in ipairs(storageKeys) do
      online:setStorageValue(key, 0)
    end

    online:sendCharmState()

    if hadAnyCharm then
      -- Relê a storage NA HORA (não confia no "deveria ter funcionado") -
      -- se o "depois" ainda mostrar o mesmo valor de "antes", a escrita
      -- não pegou de verdade e o print já denuncia isso na hora, sem
      -- precisar rodar /checkcharmstate em separado pra descobrir.
      local afterParts = {}

      for slot = 1, online:getCharmSlots() do
        table.insert(afterParts, "slot" .. slot .. "=" .. online:getCharmSlot(slot))
      end

      local beforeParts = {}

      for slot = 1, #before do
        table.insert(beforeParts, "slot" .. slot .. "=" .. before[slot])
      end

      player:sendTextMessage(
        MESSAGE_STATUS_CONSOLE_BLUE,
        "[Bestiary] " .. online:getName() .. ": antes (" .. table.concat(beforeParts, ", ") ..
        ") -> depois (" .. table.concat(afterParts, ", ") .. ")"
      )
    end
  end

  -- ===== OFFLINE: direto no banco (não dá pra rodar Lua em quem não tá carregado) =====
  local keysCsv = table.concat(storageKeys, ",")
  local ok, err = pcall(function()
    db.query("DELETE FROM `player_storage` WHERE `key` IN (" .. keysCsv .. ")")
  end)

  if not ok then
    player:sendTextMessage(
      MESSAGE_STATUS_CONSOLE_BLUE,
      "[Bestiary] AVISO: online foi limpo (" .. affectedOnline .. " players tinham charm equipado), mas a query offline falhou: " .. tostring(err) .. " - confira se a tabela é mesmo 'player_storage' no seu schema."
    )
    return false
  end

  player:sendTextMessage(
    MESSAGE_STATUS_CONSOLE_BLUE,
    "[Bestiary] Reset concluido. " .. onlineTotal .. " players online neste mundo, " .. affectedOnline .. " tinham charm equipado (ver linhas antes/depois acima). Offline players: storages limpas direto no banco - só refletem quando eles logarem."
  )

  return false
end

ResetAllCharms:accountType(ACCOUNT_TYPE_GOD)
ResetAllCharms:register()