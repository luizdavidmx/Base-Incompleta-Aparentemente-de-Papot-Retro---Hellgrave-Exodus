local OPCODE      = 119
local MODULE_NAME = "simple_forge"

local RarityConfig = {
  [0] = {
    label             = "None -> Rare",  --  50k e 10 pedras
    goldCostPerTry    = 5000,
    stoneServerId     = 26430,
    stoneAmountPerTry = 1,
    chancePerTry      = 10,
    maxTries          = 10,
    resultRarity      = 2
  },
  [2] = {
    label             = "Rare -> Epic", -- 500k e 50 pedras
    goldCostPerTry    = 10000,
    stoneServerId     = 26430,
    stoneAmountPerTry = 1,
    chancePerTry      = 2,
    maxTries          = 50,
    resultRarity      = 3
  },
  [3] = {
    label             = "Epic -> Legendary", -- 4kk e 100 pedras
    goldCostPerTry    = 30000,
    stoneServerId     = 26430,
    stoneAmountPerTry = 1,
    chancePerTry      = 1,
    maxTries          = 100,
    resultRarity      = 4
  },
  [4] = {
    label             = "Legendary -> Divine", -- AJUSTE ESTES VALORES A GOSTO
    goldCostPerTry    = 60000,
    stoneServerId     = 26430,
    stoneAmountPerTry = 1,
    chancePerTry      = 1,
    maxTries          = 150,
    resultRarity      = 5 -- ITEM_RARITY_DIVINE
  }
}

local AttrUpgradeCost = {
  [2] = RarityConfig[0],  -- Rare:      5k
  [3] = RarityConfig[2],  -- Epic:      10k
  [4] = RarityConfig[3],  -- Legendary: 30k
  [5] = RarityConfig[4],  -- Divine:    60k
}

-- Configuração do upgrade de atributos (mesmo custo que raridade do item atual)
local ATTR_MAX_BONUS_BY_RARITY = {
  [2] = 1,  -- Rare      → até +1
  [3] = 1,  -- Epic      → até +1
  [4] = 2,  -- Legendary → até +2
  [5] = 3,  -- Divine    → até +3 (AJUSTE A GOSTO)
}

-- Dano Elemental (Fire/Energy/Ice/Death/Earth/Holy Attack): so pode ser
-- upado pelo "Upar Atributos" quando o item esta em Divine - nas raridades
-- anteriores fica travado no valor daquela raridade (3/6/9/12%). Ver
-- getItemRarityAttrs() abaixo.
local ELEMENTAL_ATTACK_IDS = {
  [TOOLTIP_ATTRIBUTE_FIRE_ATTACK]   = true,
  [TOOLTIP_ATTRIBUTE_ENERGY_ATTACK] = true,
  [TOOLTIP_ATTRIBUTE_ICE_ATTACK]    = true,
  [TOOLTIP_ATTRIBUTE_DEATH_ATTACK]  = true,
  [TOOLTIP_ATTRIBUTE_EARTH_ATTACK]  = true,
  [TOOLTIP_ATTRIBUTE_HOLY_ATTACK]   = true,
}

-- ── CUSTOS DO REROLL E TROCAR ORDEM (só gold, por raridade do item) ────────
-- Chaves batem com item:getRarity(): 2=Rare, 3=Epic, 4=Legendary, 5=Divine
local RerollCost = {
  [2] = 50000,
  [3] = 100000,
  [4] = 200000,
  [5] = 500000,
}
local SwapOrderCost = {
  [2] = 10000,
  [3] = 50000,
  [4] = 100000,
  [5] = 200000,
}

-- ── CUSTO DO SLOT EXTRA (gema) POR RARIDADE ────────────────────────────────
local ExtraSlotCost = {
  [2] = 50000,
  [3] = 100000,
  [4] = 200000,
  [5] = 500000,
}
local REMOVE_GEM_COST = 50000

-- Só pra exibição no cliente (moedinha ao lado do botão): 1 Crystal Coin = 10k gold
local CRYSTAL_COIN_ITEM_ID = 3043
local CRYSTAL_COIN_GOLD_VALUE = 10000

-- Atributos que NUNCA podem ser rerolados, mesmo estando por último na lista.
-- Critical/Mana Leech/Life Leech são sempre fixos. Magic Level só é fixo
-- quando o item é wand/rod, e skill de Distance só é fixo quando o item é
-- arma de distância - os demais skills (axe, sword, club, shield, fist...)
-- podem ser rerolados normalmente.
local ALWAYS_FIXED_ATTR_IDS = {
  [TOOLTIP_ATTRIBUTE_CRITICALHIT_CHANCE] = true,
  [TOOLTIP_ATTRIBUTE_CRITICALHIT_AMOUNT] = true,
  [TOOLTIP_ATTRIBUTE_MANA_LEECH_CHANCE]  = true,
  [TOOLTIP_ATTRIBUTE_MANA_LEECH_AMOUNT]  = true,
  [TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE]  = true,
  [TOOLTIP_ATTRIBUTE_LIFE_LEECH_AMOUNT]  = true,
  [TOOLTIP_ATTRIBUTE_ATTACK]             = true,
}

local function isAttributeFixed(item, attr)
  if ALWAYS_FIXED_ATTR_IDS[attr.id] then
    return true
  end

  local firstType = attr.types and attr.types[1]

  if attr.id == TOOLTIP_ATTRIBUTE_STATS and firstType == STAT_MAGICPOINTS then
    -- Magic Level só é fixo em wand/rod (é a única categoria onde ele pode
    -- aparecer, mas checa mesmo assim por segurança)
    return ItemType(item:getId()):getWeaponType() == WEAPON_WAND
  end

  if attr.id == TOOLTIP_ATTRIBUTE_SKILL and firstType == SKILL_DISTANCE then
    -- Skill de Distance só é fixo quando o item em si é arma de distância
    return ItemType(item:getId()):getWeaponType() == WEAPON_DISTANCE
  end

  return false
end

-- Slots que NAO possuem atributos de raridade (bloqueados na forja)
local BLOCKED_SLOTS = SLOTP_NECKLACE + SLOTP_RING

-- ── BLACKLIST DE ITENS ──────────────────────────────────────────────────────
-- IDs de item (server id, o mesmo usado em item:getId()) que NAO podem ser
-- inseridos na forja, independente de raridade/slot. Adicione/remova IDs aqui.
local BlacklistedItems = {
  [28923] = true,
  [28924] = true,
}

-- ═══════════════════════════════════════════════════════════════════════
-- LOG DE AUDITORIA DA FORJA
-- Loga SO acoes concluidas com sucesso (upar raridade, upar atributo,
-- reroll, trocar ordem, comprar slot, remover gema, transferir raridade)
-- com IP, posicao, item antes/depois e quanto foi gasto.
-- Inserir/remover item do slot, fechar janela e tentativas que falharam
-- NAO sao logados.
-- ═══════════════════════════════════════════════════════════════════════
local ForgeLogConfig = {
  enabled           = true,
  logDir            = "data/auditoria_logs/forge/",  -- a pasta PRECISA existir
  dailyFile         = true,                -- um arquivo por dia (2026-09-21.txt)
  singleFileName    = "forge.txt",
  -- item que ficou preso na forja (crash/bug antigo) e foi devolvido no login
  logOrphanRecovery = true,
}

local RARITY_LOG_NAMES = {
  [0] = "Sem raridade",
  [1] = "Common",
  [2] = "Rare",
  [3] = "Epic",
  [4] = "Legendary",
  [5] = "Divine",
}

-- Monta id -> nome a partir das constantes globais (ex: TOOLTIP_ATTRIBUTE_SKILL -> "SKILL")
local function buildConstNames(prefix)
  local map = {}
  for name, value in pairs(_G) do
    if type(name) == "string" and type(value) == "number"
       and name:sub(1, #prefix) == prefix
       and not name:find("_FIRST$") and not name:find("_LAST$") then
      if map[value] == nil then
        map[value] = name:sub(#prefix + 1)
      end
    end
  end
  return map
end

local LOG_ATTR_NAMES  = buildConstNames("TOOLTIP_ATTRIBUTE_")
local LOG_SKILL_NAMES = buildConstNames("SKILL_")
local LOG_STAT_NAMES  = buildConstNames("STAT_")

local function logFormatAttr(attr)
  if not attr then return "?" end
  local label = LOG_ATTR_NAMES[attr.id] or ("ATTR_" .. tostring(attr.id))

  local typeNames = {}
  for _, t in ipairs(attr.types or {}) do
    local tn
    if attr.id == TOOLTIP_ATTRIBUTE_SKILL then
      tn = LOG_SKILL_NAMES[t]
    elseif attr.id == TOOLTIP_ATTRIBUTE_STATS then
      tn = LOG_STAT_NAMES[t]
    end
    typeNames[#typeNames + 1] = tn or tostring(t)
  end
  if #typeNames > 0 then
    label = label .. "(" .. table.concat(typeNames, ",") .. ")"
  end

  return label .. " +" .. tostring(attr.value)
end

-- Foto do item num momento (NAO usa getItemRarityAttrs pra nao gravar
-- forge_attr_base_ como efeito colateral)
local function logSnapItem(item)
  if not item then return nil end
  local ok, snap = pcall(function()
    local s = {
      id        = item:getId(),
      name      = item:getName(),
      rarity    = item:getRarity() or 0,
      attrs     = {},
      extraSlot = item:getCustomAttribute("hasExtraSlot") and true or false,
      gem       = item:getCustomAttribute("gemAttrText"),
    }
    local count = item:getRarityAttributeCount() or 0
    for i = 0, count - 1 do
      local attr = item:getRarityAttribute(i)
      if attr then
        s.attrs[#s.attrs + 1] = logFormatAttr(attr)
      end
    end
    return s
  end)
  return ok and snap or nil
end

local function logRarity(r)
  return RARITY_LOG_NAMES[r or 0] or ("Raridade " .. tostring(r))
end

local function logItem(s)
  if not s then return "?" end
  return string.format("%s (ID %d)", s.name, s.id)
end

local function logAttrs(s)
  if not s or #s.attrs == 0 then return "[]" end
  return "[" .. table.concat(s.attrs, ", ") .. "]"
end

local function logGold(n)
  local str = tostring(math.floor(n or 0)):reverse():gsub("(%d%d%d)", "%1."):reverse()
  if str:sub(1, 1) == "." then str = str:sub(2) end
  return str .. " gold"
end

local function logCost(gold, stoneId, stoneAmount)
  local text = logGold(gold)
  if stoneId and stoneAmount and stoneAmount > 0 then
    local stoneName = "stone"
    pcall(function() stoneName = ItemType(stoneId):getName() end)
    text = text .. string.format(" + %dx %s (ID %d)", stoneAmount, stoneName, stoneId)
  end
  return text
end

local function forgeLog(player, action, fields)
  if not ForgeLogConfig.enabled or not player then return end

  local ok, err = pcall(function()
    local ip = "?"
    pcall(function() ip = Game.convertIpToString(player:getIp()) end)
    local world = "?"
    pcall(function() world = configManager.getString(configKeys.SERVER_NAME) end)
    local pos = player:getPosition()

    local parts = {
      string.format("[%s] [%s] %s (GUID %d, Conta %d, IP %s) | Pos: %d,%d,%d | %s",
        os.date("%d/%m/%Y %H:%M:%S"), world, player:getName(), player:getGuid(),
        player:getAccountId(), ip, pos.x, pos.y, pos.z, action)
    }
    for _, field in ipairs(fields or {}) do
      parts[#parts + 1] = field
    end

    local fileName = ForgeLogConfig.dailyFile and (os.date("%Y-%m-%d") .. ".txt") or ForgeLogConfig.singleFileName
    local path = ForgeLogConfig.logDir .. fileName
    local file = io.open(path, "a")
    if not file then
      print("[ForgeLog] ERRO: nao foi possivel abrir " .. path .. " - a pasta existe?")
      return
    end
    file:write(table.concat(parts, " | ") .. "\n")
    file:close()
  end)

  if not ok then
    print("[ForgeLog] " .. tostring(err))
  end
end

local ForgeSessions = {}

local function getSession(player)   return ForgeSessions[player:getId()] end
local function clearSession(player) ForgeSessions[player:getId()] = nil end
local function createSession(player)
  local s = { itemSessionId = nil, transferLeftSessionId = nil, transferRightSessionId = nil }
  ForgeSessions[player:getId()] = s
  return s
end

-- FIX (item sumindo no Transferir Raridade):
-- Antes, o handleClose() (janela da FORJA) chamava clearSession() direto, o
-- que apagava tambem o transferLeftSessionId/transferRightSessionId da
-- memoria SEM devolver os itens que estavam nos slots do transfer - as
-- linhas ficavam orfas no banco e o item sumia de vez. Bastava o client
-- mandar "simpleForgeClose" enquanto a janela de transferir estava com item
-- (ex: o player anda e o client fecha/reabre a janela da forja) pra perder
-- o item: depois disso o "simpleTransferClose" ja chegava numa sessao nova,
-- vazia, sem nada pra devolver.
--
-- Agora cada janela limpa SO os proprios slots, e a sessao so e destruida
-- quando nao sobrou nenhum item guardado nela.
local function sessionIsEmpty(session)
  return not session.itemSessionId
     and not session.transferLeftSessionId
     and not session.transferRightSessionId
end

local function clearSessionIfEmpty(player, session)
  if sessionIsEmpty(session) then
    clearSession(player)
  end
end

local function sendData(player, action, data)
  local ok, encoded = pcall(json.encode, { action = action, data = data or {} })
  if not ok then return false end
  player:sendExtendedOpcode(OPCODE, encoded)
  return true
end

local function sendError(player, msg)
  sendData(player, "simpleForgeError", { message = msg })
end

local function getItemFromPosition(player, posData)
  if not posData or not posData.x then return nil end
  local item = player:getItemFromPosition(Position(posData.x, posData.y, posData.z))
  if not item or not item:isItem() then return nil end

  -- So aceita item que esta DENTRO do inventario do proprio jogador (direto
  -- num slot, ou dentro de uma bag que ele carrega) - getTopParent() sobe
  -- ate o "dono final" do item; se o item ta no chao, na casa de outro
  -- player, ou em qualquer container que nao seja do jogador, o topo NAO
  -- vai ser o Player, e barra aqui. Sem isso, dava pra puxar item de
  -- QUALQUER lugar visivel (inclusive casa de outro player) pra dentro da
  -- forja.
  if item:getTopParent() ~= player then
    return nil
  end

  return item
end

-- Retorna (ok, destino) - o destino e usado so pelo log
local function giveItem(player, item)
  if not item then return false, "nenhum item" end
  if player:addItemEx(item) == RETURNVALUE_NOERROR then return true, "inventario" end
  local town = player:getTown()
  if town then
    local depot = player:getDepotChest(town:getId(), true)
    if depot and depot:addItemEx(item) == RETURNVALUE_NOERROR then return true, "depot" end
  end
  item:remove()
  return false, "PERDIDO (sem espaco no inventario e no depot)"
end

local function removeStones(player, stoneServerId, totalAmount)
  if player:getItemCount(stoneServerId) < totalAmount then
    return false
  end
  local removed = 0
  while removed < totalAmount do
    if not player:removeItem(stoneServerId, 1) then
      if removed > 0 then
        local rollback = Game.createItem(stoneServerId, removed)
        if rollback then giveItem(player, rollback) end
      end
      return false
    end
    removed = removed + 1
  end
  return true
end

local function saveItemDb(player, item)
  local attributes = item:getAttributes()
  if not attributes or attributes == "" then return nil end
  local query = string.format(
    "INSERT INTO simple_forge_items (player_id, itemid, item_count, attributes) VALUES (%d, %d, %d, %s)",
    player:getGuid(), item:getId(), item:getCount(), attributes
  )
  if not db.query(query) then return nil end
  local r = db.storeQuery("SELECT LAST_INSERT_ID() AS sid")
  if not r then return nil end
  local sid = result.getNumber(r, "sid")
  result.free(r)
  return sid
end

local function loadItemDb(sessionId)
  local r = db.storeQuery(
    "SELECT itemid, item_count, attributes FROM simple_forge_items WHERE session_id = " .. sessionId
  )
  if not r then return nil end
  local itemId = result.getNumber(r, "itemid")
  local count  = result.getNumber(r, "item_count")
  local item   = Game.createItem(itemId, count)
  if not item then result.free(r) return nil end
  local ok = item:loadAttributes(r)
  result.free(r)
  if not ok then item:remove() return nil end
  return item
end

local function deleteItemDb(sessionId)
  db.query("DELETE FROM simple_forge_items WHERE session_id = " .. sessionId)
end

-- Devolve no login qualquer item que tenha ficado preso no banco sem sessao
-- viva: itens perdidos pelo bug antigo do clearSession (ver comentario la em
-- cima) e itens que ficaram la depois de um crash/kill do servidor, onde o
-- onLogout (forceReturn) nunca chegou a rodar.
--
-- No momento do login o player NUNCA tem sessao ativa (o id de sessao da
-- forja e por creature id, que e novo a cada login), entao toda linha com o
-- guid dele aqui e, por definicao, orfa - e seguro devolver tudo.
local function recoverOrphanItems(player)
  local r = db.storeQuery(
    "SELECT session_id FROM simple_forge_items WHERE player_id = " .. player:getGuid()
  )
  if not r then return end

  -- coleta os ids e libera o result ANTES de carregar os itens, porque o
  -- loadItemDb faz outra storeQuery
  local sessionIds = {}
  repeat
    sessionIds[#sessionIds + 1] = result.getNumber(r, "session_id")
  until not result.next(r)
  result.free(r)

  for _, sid in ipairs(sessionIds) do
    local item = loadItemDb(sid)
    if item then
      local snap = logSnapItem(item)
      local _, dest = giveItem(player, item)
      if ForgeLogConfig.logOrphanRecovery then
        forgeLog(player, "DEVOLUCAO AUTOMATICA (item preso na forja)", {
          "Item: " .. logItem(snap),
          "Raridade: " .. logRarity(snap and snap.rarity),
          "Atributos: " .. logAttrs(snap),
          "Sessao DB: " .. tostring(sid),
          "Entregue: " .. dest,
        })
      end
    end
    deleteItemDb(sid)
  end

  if #sessionIds > 0 then
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE,
      "Um ou mais itens que estavam na forja foram devolvidos para voce.")
  end
end

-- Lê os atributos de raridade do item e retorna lista com {id, value, baseValue, maxValue}
-- A ORDEM dessa lista é a ordem "index 0, 1, 2..." usada pelo cliente e pelo
-- reroll/swap (index 0 = primeiro, count-1 = ultimo).
local function getItemRarityAttrs(item)
  local count = item:getRarityAttributeCount()
  if count == 0 then return {} end
  local attrs = {}
  for i = 0, count - 1 do
    local attr = item:getRarityAttribute(i)
    if attr then
      local baseKey = "forge_attr_base_" .. i
      local baseAttr = item:getCustomAttribute(baseKey)
      local baseValue
      if baseAttr ~= nil then
        baseValue = tonumber(baseAttr)
      else
        -- primeira vez: o valor atual É o base
        baseValue = attr.value
        item:setCustomAttribute(baseKey, attr.value)
      end

      -- Attack e Magic Level sao SEMPRE fixos no valor que rolaram (+1) -
      -- nunca podem ser upados pelo "Upar Atributos", nao importa a
      -- raridade do item. Dano Elemental (%) tambem fica travado no valor
      -- da raridade atual, EXCETO quando o item esta em Divine - so ali ele
      -- pode subir (+3 no maximo, ate 15%).
      local maxValue
      if attr.id == TOOLTIP_ATTRIBUTE_ATTACK or attr.id == TOOLTIP_ATTRIBUTE_STATS then
        maxValue = baseValue
      elseif ELEMENTAL_ATTACK_IDS[attr.id] then
        if item:getRarity() == ITEM_RARITY_DIVINE then
          maxValue = baseValue + (ATTR_MAX_BONUS_BY_RARITY[ITEM_RARITY_DIVINE] or 1)
        else
          maxValue = baseValue
        end
      else
        maxValue = baseValue + (ATTR_MAX_BONUS_BY_RARITY[item:getRarity()] or 1)
      end

      attrs[#attrs + 1] = {
        index     = i,
        id        = attr.id,
        value     = attr.value,
        baseValue = baseValue,
        maxValue  = maxValue,
        types     = attr.types or {}
      }
    end
  end
  return attrs
end

local function itemClientData(item)
  local attrs = getItemRarityAttrs(item)
  local gemSourceIdRaw = item:getCustomAttribute("gemSourceItemId")
  local gemClientId = nil
  if gemSourceIdRaw then
    local ok, cid = pcall(function() return ItemType(tonumber(gemSourceIdRaw)):getClientId() end)
    if ok then gemClientId = cid end
  end
  return {
    id       = item:getId(),
    clientId = ItemType(item:getId()):getClientId(),
    count    = item:getCount(),
    rarity   = item:getRarity(),
    attrs    = attrs,
    -- ── Slot extra / gema (ver handleBuySlot/handleRemoveGem mais abaixo) ──
    hasExtraSlot    = item:getCustomAttribute("hasExtraSlot") and true or false,
    gemAttrText     = item:getCustomAttribute("gemAttrText"),
    gemSourceItemId = gemSourceIdRaw and tonumber(gemSourceIdRaw) or nil,
    gemClientId     = gemClientId,
  }
end

local function buildPlayerStones(player)
  local stones = {}
  for rarity, cfg in pairs(RarityConfig) do
    stones[tostring(rarity)] = player:getItemCount(cfg.stoneServerId)
  end
  return stones
end

local function sendState(player, session)
  local data = {
    item         = nil,
    playerGold   = player:getMoney(),
    playerStones = buildPlayerStones(player)
  }
  if session.itemSessionId then
    local tmp = loadItemDb(session.itemSessionId)
    if tmp then
      data.item = itemClientData(tmp)
      tmp:remove()
    end
  end
  sendData(player, "simpleForgeState", data)
end

local function handleOpen(player)
  local session = getSession(player) or createSession(player)
  sendState(player, session)
end

local function handleInsertItem(player, session, posData)
  if session.itemSessionId then
    sendError(player, "Ja existe um item na forja.")
    return
  end
  local item = getItemFromPosition(player, posData)
  if not item then sendError(player, "Item nao encontrado.") return end

  -- Blacklist: bloqueia itens proibidos antes de qualquer outra checagem
  if BlacklistedItems[item:getId()] then
    sendError(player, "Este item nao pode ser inserido na forja.")
    return
  end

  -- Bloqueia containers (bags, backpacks, quivers, etc) antes de qualquer outra checagem
  if item:isContainer() then
    sendError(player, "Containers nao podem ser evoluidos na forja.")
    return
  end

  -- Amulets e rings nao possuem atributos de raridade, bloqueia antes de tudo
  local slotPosition = ItemType(item:getId()):getSlotPosition()
  if bit.band(slotPosition, BLOCKED_SLOTS) ~= 0 then
    sendError(player, "Amulets e rings nao podem ser evoluidos na forja.")
    return
  end

  local rarity = item:getRarity()
  if not RarityConfig[rarity] and item:getRarityAttributeCount() == 0 then
    sendError(player, "Este item nao pode ser evoluido.")
    return
  end

  -- Para itens com raridade mas sem config (ex: Divine, tier maximo), ainda
  -- permite upar/rerolar/trocar ordem dos atributos
  local sid = saveItemDb(player, item)
  if not sid then sendError(player, "Erro ao salvar o item.") return end
  if not item:remove() then
    deleteItemDb(sid)
    sendError(player, "Nao foi possivel remover o item.")
    return
  end
  session.itemSessionId = sid
  sendState(player, session)
end

local function handleRemoveItem(player, session)
  if not session.itemSessionId then sendError(player, "Nao ha item na forja.") return end
  local item = loadItemDb(session.itemSessionId)
  if not item then sendError(player, "Nao foi possivel recuperar o item.") return end
  if not giveItem(player, item) then sendError(player, "Nao foi possivel devolver o item.") return end
  deleteItemDb(session.itemSessionId)
  session.itemSessionId = nil
  sendState(player, session)
end

-- ── MODO RARIDADE ──────────────────────────────────────────────────────────
local function handleApplyRarity(player, session, tries)
  if not session.itemSessionId then sendError(player, "Nao ha item na forja.") return end

  local item = loadItemDb(session.itemSessionId)
  if not item then sendError(player, "Nao foi possivel ler o item.") return end

  local rarity = item:getRarity()
  local cfg    = RarityConfig[rarity]
  if not cfg then
    item:remove()
    sendError(player, "Este item nao pode ter raridade evoluida.")
    return
  end

  tries = math.max(1, math.min(tonumber(tries) or 1, cfg.maxTries))

  local totalGold   = cfg.goldCostPerTry    * tries
  local totalStones = cfg.stoneAmountPerTry * tries
  local totalChance = math.min(cfg.chancePerTry * tries, 100)

  if player:getMoney() < totalGold then
    item:remove()
    sendError(player, string.format("Voce precisa de %d gold.", totalGold))
    return
  end
  if player:getItemCount(cfg.stoneServerId) < totalStones then
    item:remove()
    sendError(player, string.format("Voce precisa de %d stones.", totalStones))
    return
  end
  if not player:removeMoney(totalGold) then
    item:remove()
    sendError(player, "Erro ao remover gold.")
    return
  end
  if not removeStones(player, cfg.stoneServerId, totalStones) then
    player:addMoney(totalGold)
    item:remove()
    sendError(player, "Erro ao remover stones. Gold devolvido.")
    return
  end

  local success = (math.random(1, 100) <= totalChance)

  if success then
    local before = logSnapItem(item)

    item:applyRarity(cfg.resultRarity)

    -- reseta os bases dos atributos para o novo valor pos evoluçao
    local count = item:getRarityAttributeCount()
    for i = 0, count - 1 do
        local attr = item:getRarityAttribute(i)
        if attr then
            item:setCustomAttribute("forge_attr_base_" .. i, attr.value)
        end
    end

    local after = logSnapItem(item)
    local _, dest = giveItem(player, item)
    deleteItemDb(session.itemSessionId)
    session.itemSessionId = nil

    forgeLog(player, "UPAR RARIDADE", {
      "Item: " .. logItem(before),
      "Raridade: " .. logRarity(before and before.rarity) .. " -> " .. logRarity(after and after.rarity),
      "Gasto: " .. logCost(totalGold, cfg.stoneServerId, totalStones),
      string.format("Tentativas: %d (chance %d%%)", tries, totalChance),
      "Atributos antes: " .. logAttrs(before),
      "Atributos depois: " .. logAttrs(after),
      "Entregue: " .. dest,
    })
  else
    item:remove()
  end

  sendData(player, "simpleForgeResult", {
    mode         = "rarity",
    success      = success,
    triesUsed    = tries,
    totalChance  = totalChance,
    playerGold   = player:getMoney(),
    playerStones = buildPlayerStones(player)
  })
end

-- ── MODO ATRIBUTOS ─────────────────────────────────────────────────────────
local function handleApplyAttributes(player, session, tries)
  if not session.itemSessionId then sendError(player, "Nao ha item na forja.") return end

  local item = loadItemDb(session.itemSessionId)
  if not item then sendError(player, "Nao foi possivel ler o item.") return end

  -- verifica se tem atributos e se algum pode ser upado
  local attrs = getItemRarityAttrs(item)
  if #attrs == 0 then
    item:remove()
    sendError(player, "Este item nao possui atributos de raridade.")
    return
  end

  local canUpgrade = false
  for _, a in ipairs(attrs) do
    if a.value < a.maxValue then
      canUpgrade = true
      break
    end
  end

  if not canUpgrade then
    item:remove()
    sendError(player, "Todos os atributos deste item ja estao no maximo!")
    return
  end

  -- usa config da raridade atual para custo
  local rarity = item:getRarity()
  local cfg = AttrUpgradeCost[rarity]
  if not cfg then
    -- fallback: usa config da raridade mais alta disponível
    cfg = RarityConfig[4] or RarityConfig[3] or RarityConfig[2] or RarityConfig[0]
  end

  tries = math.max(1, math.min(tonumber(tries) or 1, cfg.maxTries))

  local totalGold   = cfg.goldCostPerTry    * tries
  local totalStones = cfg.stoneAmountPerTry * tries
  local totalChance = math.min(cfg.chancePerTry * tries, 100)

  if player:getMoney() < totalGold then
    item:remove()
    sendError(player, string.format("Voce precisa de %d gold.", totalGold))
    return
  end
  if player:getItemCount(cfg.stoneServerId) < totalStones then
    item:remove()
    sendError(player, string.format("Voce precisa de %d stones.", totalStones))
    return
  end
  if not player:removeMoney(totalGold) then
    item:remove()
    sendError(player, "Erro ao remover gold.")
    return
  end
  if not removeStones(player, cfg.stoneServerId, totalStones) then
    player:addMoney(totalGold)
    item:remove()
    sendError(player, "Erro ao remover stones. Gold devolvido.")
    return
  end

  local success = (math.random(1, 100) <= totalChance)

  if success then
    local before = logSnapItem(item)

    -- incrementa +1 em todos os atributos que ainda podem ser upados
    for _, a in ipairs(attrs) do
      if a.value < a.maxValue then
        item:incrementRarityAttribute(a.index)
      end
    end

    local after = logSnapItem(item)

    -- salva o item com os novos atributos
    local sid = saveItemDb(player, item)
    item:remove()
    if sid then
      deleteItemDb(session.itemSessionId)
      session.itemSessionId = sid
    end
    -- devolve o item ao jogador
    local dest = "?"
    local updatedItem = loadItemDb(session.itemSessionId)
    if updatedItem then
      local _, d = giveItem(player, updatedItem)
      dest = d
      deleteItemDb(session.itemSessionId)
      session.itemSessionId = nil
    end

    forgeLog(player, "UPAR ATRIBUTOS", {
      "Item: " .. logItem(before),
      "Raridade: " .. logRarity(before and before.rarity),
      "Gasto: " .. logCost(totalGold, cfg.stoneServerId, totalStones),
      string.format("Tentativas: %d (chance %d%%)", tries, totalChance),
      "Atributos antes: " .. logAttrs(before),
      "Atributos depois: " .. logAttrs(after),
      "Entregue: " .. dest .. (sid and "" or " (ERRO AO SALVAR - item devolvido sem o upgrade)"),
    })
  else
    item:remove()
  end

  sendData(player, "simpleForgeResult", {
    mode         = "attributes",
    success      = success,
    triesUsed    = tries,
    totalChance  = totalChance,
    playerGold   = player:getMoney(),
    playerStones = buildPlayerStones(player)
  })
end

-- ── REROLL (rerola SEMPRE o ultimo atributo da lista) ───────────────────────
local function handleReroll(player, session)
  if not session.itemSessionId then sendError(player, "Nao ha item na forja.") return end

  local item = loadItemDb(session.itemSessionId)
  if not item then sendError(player, "Nao foi possivel ler o item.") return end

  local attrs = getItemRarityAttrs(item)
  if #attrs == 0 then
    item:remove()
    sendError(player, "Este item nao possui atributos de raridade.")
    return
  end

  local lastAttr  = attrs[#attrs]
  local lastIndex = lastAttr.index

  if isAttributeFixed(item, lastAttr) then
    item:remove()
    sendError(player, "Este atributo nao pode ser rerolado. Use Trocar Ordem para colocar outro atributo por ultimo.")
    return
  end

  local rarity   = item:getRarity()
  local goldCost = RerollCost[rarity]
  if not goldCost then
    item:remove()
    sendError(player, "Este item nao pode ter atributos rerolados.")
    return
  end

  if player:getMoney() < goldCost then
    item:remove()
    sendError(player, string.format("Voce precisa de %d gold.", goldCost))
    return
  end

  -- sorteia o novo atributo ANTES de cobrar, pra nao cobrar em caso de falha do roll
  local rolled = item:rollRandomRarityAttribute(lastIndex)
  if not rolled then
    item:remove()
    sendError(player, "Este item ja possui todos os outros atributos possiveis - nao ha nada novo pra rerolar aqui.")
    return
  end

  if not player:removeMoney(goldCost) then
    item:remove()
    sendError(player, "Erro ao remover gold.")
    return
  end

  local before = logSnapItem(item)

  local applied = item:setRarityAttribute(lastIndex, rolled.id, rolled.value, rolled.types)
  if not applied then
    player:addMoney(goldCost)
    item:remove()
    sendError(player, "Reroll ainda nao disponivel neste servidor (falta funcao no C++).")
    return
  end

  -- reseta o base do slot rerolado, pra upgrade de atributo funcionar certinho
  item:setCustomAttribute("forge_attr_base_" .. lastIndex, rolled.value)

  local after = logSnapItem(item)

  -- IMPORTANTE: o item NAO sai da forja aqui, so atualizamos a linha no banco
  -- (senao ele fica duplicado: uma copia no player e outra "fantasma" presa
  -- na sessao da forja). O jogador so recebe o item de volta ao clicar em
  -- Fechar ou remover manualmente do slot.
  local newSid = saveItemDb(player, item)
  item:remove()
  if not newSid then
    sendError(player, "Erro ao salvar o item.")
    return
  end
  deleteItemDb(session.itemSessionId)
  session.itemSessionId = newSid

  forgeLog(player, "REROLL", {
    "Item: " .. logItem(before),
    "Raridade: " .. logRarity(before and before.rarity),
    "Gasto: " .. logGold(goldCost),
    string.format("Slot %d: %s -> %s", lastIndex, logFormatAttr(lastAttr), logFormatAttr(rolled)),
    "Atributos antes: " .. logAttrs(before),
    "Atributos depois: " .. logAttrs(after),
    "Item permanece na forja",
  })

  sendState(player, session)
  sendData(player, "simpleForgeResult", {
    mode        = "reroll",
    success     = true,
    playerGold  = player:getMoney(),
    playerStones = buildPlayerStones(player)
  })
end

-- ── TROCAR ORDEM (embaralha TODOS os atributos do item aleatoriamente) ─────
local function handleSwapOrder(player, session)
  if not session.itemSessionId then sendError(player, "Nao ha item na forja.") return end

  local item = loadItemDb(session.itemSessionId)
  if not item then sendError(player, "Nao foi possivel ler o item.") return end

  local attrs = getItemRarityAttrs(item)
  if #attrs < 2 then
    item:remove()
    sendError(player, "Este item nao tem atributos suficientes para trocar a ordem.")
    return
  end

  local rarity   = item:getRarity()
  local goldCost = SwapOrderCost[rarity]
  if not goldCost then
    item:remove()
    sendError(player, "Este item nao pode trocar a ordem dos atributos.")
    return
  end

  if player:getMoney() < goldCost then
    item:remove()
    sendError(player, string.format("Voce precisa de %d gold.", goldCost))
    return
  end
  if not player:removeMoney(goldCost) then
    item:remove()
    sendError(player, "Erro ao remover gold.")
    return
  end

  local before = logSnapItem(item)

  -- Fisher-Yates: embaralha a posicao de TODOS os atributos aleatoriamente.
  -- O customAttribute de "base" (usado pro calculo de maxValue no upgrade)
  -- precisa acompanhar o embaralhamento junto com cada atributo, senao o
  -- progresso de upgrade de cada slot fica trocado com o atributo errado.
  --
  -- IMPORTANTE: "nao trocou porque o sorteio escolheu o mesmo indice" (i==j)
  -- é normal e NAO é erro - so vira erro de verdade se swapRarityAttributes
  -- for chamado com i~=j e mesmo assim devolver false (função ausente/index
  -- invalido no C++). Antes esse caso tava sendo confundido, e por isso o
  -- botao as vezes mandava "recurso indisponivel" numa troca que na verdade
  -- so nao teve sorte de mudar nada.
  local count = #attrs
  local realFailure = false
  local anyRealSwap = false
  for i = count - 1, 1, -1 do
    local j = math.random(0, i) -- indices 0-based, iguais aos usados no client
    if i ~= j then
      if item:swapRarityAttributes(i, j) then
        anyRealSwap = true
        local baseI = item:getCustomAttribute("forge_attr_base_" .. i)
        local baseJ = item:getCustomAttribute("forge_attr_base_" .. j)
        item:setCustomAttribute("forge_attr_base_" .. i, baseJ)
        item:setCustomAttribute("forge_attr_base_" .. j, baseI)
      else
        realFailure = true
        break
      end
    end
  end

  if realFailure then
    player:addMoney(goldCost)
    item:remove()
    sendError(player, "Trocar ordem ainda nao disponivel neste servidor (falta funcao no C++).")
    return
  end

  -- se o embaralhamento por pura sorte nao trocou nada de fato (pode
  -- acontecer, sobretudo com so 2-3 atributos), forca UMA troca garantida
  -- pra nao parecer que nada aconteceu depois de cobrar o jogador
  if not anyRealSwap then
    if item:swapRarityAttributes(0, count - 1) then
      local base0    = item:getCustomAttribute("forge_attr_base_0")
      local baseLast = item:getCustomAttribute("forge_attr_base_" .. (count - 1))
      item:setCustomAttribute("forge_attr_base_0", baseLast)
      item:setCustomAttribute("forge_attr_base_" .. (count - 1), base0)
    end
  end

  local after = logSnapItem(item)

  -- mesma logica do reroll: item continua no slot da forja, so atualiza a DB
  local newSid = saveItemDb(player, item)
  item:remove()
  if not newSid then
    sendError(player, "Erro ao salvar o item.")
    return
  end
  deleteItemDb(session.itemSessionId)
  session.itemSessionId = newSid

  forgeLog(player, "TROCAR ORDEM", {
    "Item: " .. logItem(before),
    "Raridade: " .. logRarity(before and before.rarity),
    "Gasto: " .. logGold(goldCost),
    "Ordem antes: " .. logAttrs(before),
    "Ordem depois: " .. logAttrs(after),
    "Item permanece na forja",
  })

  sendState(player, session)
  sendData(player, "simpleForgeResult", {
    mode        = "swap",
    success     = true,
    playerGold  = player:getMoney(),
    playerStones = buildPlayerStones(player)
  })
end

-- ── COMPRAR SLOT EXTRA (gema) ────────────────────────────────────────────
local function handleBuySlot(player, session)
  if not session.itemSessionId then sendError(player, "Nao ha item na forja.") return end
  local item = loadItemDb(session.itemSessionId)
  if not item then sendError(player, "Nao foi possivel ler o item.") return end

  local rarity = item:getRarity()
  if not rarity or rarity == 0 then
    item:remove()
    sendError(player, "Este item nao possui raridade.")
    return
  end

  if item:getCustomAttribute("hasExtraSlot") then
    item:remove()
    sendError(player, "Este item ja possui o slot extra.")
    return
  end

  local cost = ExtraSlotCost[rarity]
  if not cost then
    item:remove()
    sendError(player, "Este item nao pode comprar o slot extra.")
    return
  end

  if player:getMoney() < cost then
    item:remove()
    sendError(player, string.format("Voce precisa de %d gold.", cost))
    return
  end
  if not player:removeMoney(cost) then
    item:remove()
    sendError(player, "Erro ao remover gold.")
    return
  end

  item:setCustomAttribute("hasExtraSlot", 1)

  local snap = logSnapItem(item)

  local newSid = saveItemDb(player, item)
  item:remove()
  if not newSid then sendError(player, "Erro ao salvar o item.") return end
  deleteItemDb(session.itemSessionId)
  session.itemSessionId = newSid

  forgeLog(player, "COMPRAR SLOT EXTRA", {
    "Item: " .. logItem(snap),
    "Raridade: " .. logRarity(snap and snap.rarity),
    "Gasto: " .. logGold(cost),
    "Atributos: " .. logAttrs(snap),
    "Item permanece na forja",
  })

  sendState(player, session)
  sendData(player, "simpleForgeResult", {
    mode         = "buyslot",
    success      = true,
    playerGold   = player:getMoney(),
    playerStones = buildPlayerStones(player)
  })
end

-- ── REMOVER GEMA (devolve a pedra, cobra taxa fixa) ─────────────────────
local function handleRemoveGem(player, session)
  if not session.itemSessionId then sendError(player, "Nao ha item na forja.") return end
  local item = loadItemDb(session.itemSessionId)
  if not item then sendError(player, "Nao foi possivel ler o item.") return end

  local gemText     = item:getCustomAttribute("gemAttrText")
  local gemSourceId = item:getCustomAttribute("gemSourceItemId")
  if not gemText or not gemSourceId then
    item:remove()
    sendError(player, "Este item nao possui gema aplicada.")
    return
  end

  if player:getMoney() < REMOVE_GEM_COST then
    item:remove()
    sendError(player, string.format("Voce precisa de %d gold.", REMOVE_GEM_COST))
    return
  end
  if not player:removeMoney(REMOVE_GEM_COST) then
    item:remove()
    sendError(player, "Erro ao remover gold.")
    return
  end

  local snap = logSnapItem(item)

  item:removeCustomAttribute("gemAttrText")
  item:removeCustomAttribute("gemAttrValue")
  item:removeCustomAttribute("gemEffectKey")
  item:removeCustomAttribute("gemSourceItemId")
  -- limpa a linha extra que aparecia no /look (ver forge_gems.lua onUse)
  local ok = pcall(function() item:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, "") end)

  local gemName = "?"
  local gemDest = "nao criada"
  local gemItem = Game.createItem(tonumber(gemSourceId), 1)
  if gemItem then
    gemName = gemItem:getName()
    local _, d = giveItem(player, gemItem)
    gemDest = d
  end

  local newSid = saveItemDb(player, item)
  item:remove()

  -- loga mesmo se o save falhar: a gema JA foi entregue e o gold cobrado,
  -- entao isso precisa ficar registrado (o item volta com a gema pela DB antiga)
  forgeLog(player, "REMOVER GEMA", {
    "Item: " .. logItem(snap),
    "Raridade: " .. logRarity(snap and snap.rarity),
    "Gasto: " .. logGold(REMOVE_GEM_COST),
    "Gema removida: " .. tostring(gemText),
    string.format("Gema devolvida: %s (ID %s) -> %s", gemName, tostring(gemSourceId), gemDest),
    newSid and "Item permanece na forja" or "ERRO AO SALVAR O ITEM (item ficou com a gema antiga na DB)",
  })

  if not newSid then sendError(player, "Erro ao salvar o item.") return end
  deleteItemDb(session.itemSessionId)
  session.itemSessionId = newSid

  sendState(player, session)
  sendData(player, "simpleForgeResult", {
    mode         = "removegem",
    success      = true,
    playerGold   = player:getMoney(),
    playerStones = buildPlayerStones(player)
  })
end

-- FIX: essa funcao chamava clearSession(player) no final, o que destruia a
-- sessao inteira e junto com ela a referencia dos itens que estivessem nos
-- slots da janela de TRANSFERIR RARIDADE - sem devolver nenhum deles. Agora
-- ela mexe so no slot da propria forja; a sessao so morre se nao tiver
-- sobrado nada guardado.
local function handleClose(player, session)
  if session.itemSessionId then
    local item = loadItemDb(session.itemSessionId)
    if item then giveItem(player, item) end
    deleteItemDb(session.itemSessionId)
    session.itemSessionId = nil
  end
  clearSessionIfEmpty(player, session)
  sendData(player, "simpleForgeClose", {})
end

-- ═══════════════════════════════════════════════════════════════════════
-- TRANSFERIR RARIDADE (janela separada) - so funciona com item Legendary
-- na esquerda, transferindo pra um item de raridade menor na direita.
-- ═══════════════════════════════════════════════════════════════════════
local TRANSFER_COST = 4300000

-- Mesma logica de categoria usada no C++ (ItemRarityAttributes::getCategoryByItemId)
-- pra garantir que a raridade so transfere entre itens do MESMO tipo:
-- armor so pra armor, legs so pra legs, weapon (attack/wand/distance) cada
-- um so pro mesmo tipo de arma, etc.
local function getRarityCategory(itemId)
  local it = ItemType(itemId)
  local weaponType = it:getWeaponType()
  if weaponType == WEAPON_SHIELD then return "shield" end
  if weaponType == WEAPON_WAND then return "wand" end
  if weaponType == WEAPON_DISTANCE then return "distance" end
  if weaponType ~= WEAPON_NONE and weaponType ~= WEAPON_AMMO then return "attack" end
  local slotPos = it:getSlotPosition()
  if bit.band(slotPos, SLOTP_HEAD) ~= 0 then return "helmet" end
  if bit.band(slotPos, SLOTP_ARMOR) ~= 0 then return "armor" end
  if bit.band(slotPos, SLOTP_LEGS) ~= 0 then return "legs" end
  if bit.band(slotPos, SLOTP_FEET) ~= 0 then return "boots" end
  return nil
end

local function transferItemClientData(item)
  return {
    id       = item:getId(),
    clientId = ItemType(item:getId()):getClientId(),
    count    = item:getCount(),
    rarity   = item:getRarity(),
    name     = item:getName(),
  }
end

local function sendTransferState(player, session)
  local data = {
    leftItem   = nil,
    rightItem  = nil,
    playerGold = player:getMoney(),
  }
  if session.transferLeftSessionId then
    local tmp = loadItemDb(session.transferLeftSessionId)
    if tmp then data.leftItem = transferItemClientData(tmp) tmp:remove() end
  end
  if session.transferRightSessionId then
    local tmp = loadItemDb(session.transferRightSessionId)
    if tmp then data.rightItem = transferItemClientData(tmp) tmp:remove() end
  end
  sendData(player, "simpleTransferState", data)
end

local function handleTransferOpen(player, session)
  sendTransferState(player, session)
end

local function handleTransferInsertLeft(player, session, posData)
  if session.transferLeftSessionId then
    sendError(player, "Ja existe um item no slot esquerdo.")
    return
  end
  local item = getItemFromPosition(player, posData)
  if not item then sendError(player, "Item nao encontrado.") return end

  if item:getRarity() ~= ITEM_RARITY_LEGENDARY then
    sendError(player, "Somente itens Legendary podem transferir raridade.")
    return
  end

  local sid = saveItemDb(player, item)
  if not sid then sendError(player, "Erro ao salvar o item.") return end
  if not item:remove() then
    deleteItemDb(sid)
    sendError(player, "Nao foi possivel remover o item.")
    return
  end
  session.transferLeftSessionId = sid
  sendTransferState(player, session)
end

local function handleTransferInsertRight(player, session, posData)
  if not session.transferLeftSessionId then
    sendError(player, "Coloque primeiro o item com raridade Legendary no slot esquerdo.")
    return
  end
  if session.transferRightSessionId then
    sendError(player, "Ja existe um item no slot direito.")
    return
  end
  local item = getItemFromPosition(player, posData)
  if not item then sendError(player, "Item nao encontrado.") return end

  if ItemType(item:getId()):isStackable() then
    sendError(player, "Itens empilhaveis nao podem receber raridade.")
    return
  end

  local rarity = item:getRarity() or 0
  if rarity >= ITEM_RARITY_LEGENDARY then
    sendError(player, "Esse item ja tem raridade igual ou maior que Legendary.")
    return
  end

  -- Categoria tem que bater com o item da esquerda (armor so pra armor,
  -- legs so pra legs, etc) - carrega o item da esquerda so pra checar a
  -- categoria, sem tirar ele da sessao.
  local leftItemForCheck = loadItemDb(session.transferLeftSessionId)
  if leftItemForCheck then
    local leftCategory  = getRarityCategory(leftItemForCheck:getId())
    local rightCategory = getRarityCategory(item:getId())
    leftItemForCheck:remove()
    if not leftCategory or leftCategory ~= rightCategory then
      sendError(player, "Esse item precisa ser do mesmo tipo do item da esquerda (ex: armor so pra armor, legs so pra legs, arma so pro mesmo tipo de arma).")
      return
    end
  end

  local sid = saveItemDb(player, item)
  if not sid then sendError(player, "Erro ao salvar o item.") return end
  if not item:remove() then
    deleteItemDb(sid)
    sendError(player, "Nao foi possivel remover o item.")
    return
  end
  session.transferRightSessionId = sid
  sendTransferState(player, session)
end

local function handleTransferRemoveLeft(player, session)
  if not session.transferLeftSessionId then sendError(player, "Nao ha item no slot esquerdo.") return end
  local item = loadItemDb(session.transferLeftSessionId)
  if item then giveItem(player, item) end
  deleteItemDb(session.transferLeftSessionId)
  session.transferLeftSessionId = nil
  sendTransferState(player, session)
end

local function handleTransferRemoveRight(player, session)
  if not session.transferRightSessionId then sendError(player, "Nao ha item no slot direito.") return end
  local item = loadItemDb(session.transferRightSessionId)
  if item then giveItem(player, item) end
  deleteItemDb(session.transferRightSessionId)
  session.transferRightSessionId = nil
  sendTransferState(player, session)
end

local function handleTransferConfirm(player, session)
  if not session.transferLeftSessionId or not session.transferRightSessionId then
    sendError(player, "Coloque um item em cada slot antes de transferir.")
    return
  end

  if player:getMoney() < TRANSFER_COST then
    sendError(player, string.format("Voce precisa de %d gold.", TRANSFER_COST))
    return
  end

  local leftItem  = loadItemDb(session.transferLeftSessionId)
  local rightItem = loadItemDb(session.transferRightSessionId)
  if not leftItem or not rightItem then
    if leftItem then leftItem:remove() end
    if rightItem then rightItem:remove() end
    sendError(player, "Nao foi possivel ler os itens.")
    return
  end

  if leftItem:getRarity() ~= ITEM_RARITY_LEGENDARY then
    leftItem:remove()
    rightItem:remove()
    sendError(player, "O item da esquerda nao e mais Legendary.")
    return
  end

  if not player:removeMoney(TRANSFER_COST) then
    leftItem:remove()
    rightItem:remove()
    sendError(player, "Erro ao remover gold.")
    return
  end

  local leftBefore  = logSnapItem(leftItem)
  local rightBefore = logSnapItem(rightItem)

  -- captura os atributos do item da esquerda ANTES de limpar a raridade dele
  local oldCount = leftItem:getRarityAttributeCount()
  local savedAttrs = {}
  for i = 0, oldCount - 1 do
    local attr = leftItem:getRarityAttribute(i)
    if attr then
      savedAttrs[i] = {
        id    = attr.id,
        value = attr.value,
        types = attr.types or {},
        base  = tonumber(leftItem:getCustomAttribute("forge_attr_base_" .. i)) or attr.value,
      }
    end
  end

  -- FIX: aplica a raridade no item da DIREITA antes de limpar a do item da
  -- ESQUERDA. Na ordem antiga, se o applyRarity falhasse (item sem categoria
  -- valida no C++, por exemplo), o Legendary ja tinha sido zerado e o
  -- jogador perdia a raridade E os 4.3kk sem receber nada em troca. Agora,
  -- se falhar, ninguem perde nada: estorna o gold e devolve os dois itens
  -- exatamente como entraram.
  if not rightItem:applyRarity(ITEM_RARITY_LEGENDARY) then
    player:addMoney(TRANSFER_COST)
    giveItem(player, leftItem)
    giveItem(player, rightItem)
    deleteItemDb(session.transferLeftSessionId)
    deleteItemDb(session.transferRightSessionId)
    session.transferLeftSessionId  = nil
    session.transferRightSessionId = nil
    sendError(player, "Nao foi possivel aplicar a raridade neste item. Gold devolvido.")
    sendTransferState(player, session)
    return
  end

  local newCount = rightItem:getRarityAttributeCount()
  local slotsToCopy = math.min(oldCount, newCount)
  for i = 0, slotsToCopy - 1 do
    local saved = savedAttrs[i]
    if saved then
      rightItem:setRarityAttribute(i, saved.id, saved.value, saved.types)
      rightItem:setCustomAttribute("forge_attr_base_" .. i, saved.base)
    end
  end

  leftItem:clearRarity()

  local leftAfter  = logSnapItem(leftItem)
  local rightAfter = logSnapItem(rightItem)

  local _, leftDest  = giveItem(player, leftItem)
  local _, rightDest = giveItem(player, rightItem)

  deleteItemDb(session.transferLeftSessionId)
  deleteItemDb(session.transferRightSessionId)
  session.transferLeftSessionId  = nil
  session.transferRightSessionId = nil

  forgeLog(player, "TRANSFERIR RARIDADE", {
    "Gasto: " .. logGold(TRANSFER_COST),
    string.format("Origem: %s | %s -> %s | Atributos antes: %s | Entregue: %s",
      logItem(leftBefore), logRarity(leftBefore and leftBefore.rarity),
      logRarity(leftAfter and leftAfter.rarity), logAttrs(leftBefore), leftDest),
    string.format("Destino: %s | %s -> %s | Atributos antes: %s | Atributos depois: %s | Entregue: %s",
      logItem(rightBefore), logRarity(rightBefore and rightBefore.rarity),
      logRarity(rightAfter and rightAfter.rarity), logAttrs(rightBefore), logAttrs(rightAfter), rightDest),
  })

  sendData(player, "simpleTransferResult", {
    success    = true,
    playerGold = player:getMoney(),
  })
  sendTransferState(player, session)
end

-- Mesma correcao do handleClose, do outro lado: limpa so os slots do
-- transfer e mantem a sessao viva se a forja ainda estiver com item.
local function handleTransferClose(player, session)
  if session.transferLeftSessionId then
    local item = loadItemDb(session.transferLeftSessionId)
    if item then giveItem(player, item) end
    deleteItemDb(session.transferLeftSessionId)
    session.transferLeftSessionId = nil
  end
  if session.transferRightSessionId then
    local item = loadItemDb(session.transferRightSessionId)
    if item then giveItem(player, item) end
    deleteItemDb(session.transferRightSessionId)
    session.transferRightSessionId = nil
  end
  clearSessionIfEmpty(player, session)
  sendData(player, "simpleTransferClose", {})
end

local function forceReturn(player)
  local session = getSession(player)
  if not session then return end
  if session.itemSessionId then
    local item = loadItemDb(session.itemSessionId)
    if item then giveItem(player, item) end
    deleteItemDb(session.itemSessionId)
  end
  if session.transferLeftSessionId then
    local item = loadItemDb(session.transferLeftSessionId)
    if item then giveItem(player, item) end
    deleteItemDb(session.transferLeftSessionId)
  end
  if session.transferRightSessionId then
    local item = loadItemDb(session.transferRightSessionId)
    if item then giveItem(player, item) end
    deleteItemDb(session.transferRightSessionId)
  end
  clearSession(player)
end

local extendedOpcodeEvent = CreatureEvent(MODULE_NAME)
function extendedOpcodeEvent.onExtendedOpcode(player, opcode, buffer)
  if opcode ~= OPCODE then return end
  local ok, packet = pcall(json.decode, buffer)
  if not ok or not packet or not packet.action then return end

  local action = packet.action
  local data   = packet.data or {}

  if action == "simpleForgeOpen" then
    handleOpen(player)
    return
  end

  local session = getSession(player) or createSession(player)

  if action == "simpleForgeInsertItem" then
    handleInsertItem(player, session, data.itemPosition)
  elseif action == "simpleForgeRemoveItem" then
    handleRemoveItem(player, session)
  elseif action == "simpleForgeApply" then
    -- data.mode = "rarity" ou "attributes"
    if data.mode == "attributes" then
      handleApplyAttributes(player, session, data.tries)
    else
      handleApplyRarity(player, session, data.tries)
    end
  elseif action == "simpleForgeReroll" then
    handleReroll(player, session)
  elseif action == "simpleForgeSwapOrder" then
    handleSwapOrder(player, session)
  elseif action == "simpleForgeBuySlot" then
    handleBuySlot(player, session)
  elseif action == "simpleForgeRemoveGem" then
    handleRemoveGem(player, session)
  elseif action == "simpleForgeClose" then
    handleClose(player, session)
  elseif action == "simpleTransferOpen" then
    handleTransferOpen(player, session)
  elseif action == "simpleTransferInsertLeft" then
    handleTransferInsertLeft(player, session, data.itemPosition)
  elseif action == "simpleTransferInsertRight" then
    handleTransferInsertRight(player, session, data.itemPosition)
  elseif action == "simpleTransferRemoveLeft" then
    handleTransferRemoveLeft(player, session)
  elseif action == "simpleTransferRemoveRight" then
    handleTransferRemoveRight(player, session)
  elseif action == "simpleTransferConfirm" then
    handleTransferConfirm(player, session)
  elseif action == "simpleTransferClose" then
    handleTransferClose(player, session)
  end
end
extendedOpcodeEvent:register()

-- ═══════════════════════════════════════════════════════════════════════
-- GEMAS DE REGEN (Life Regen 28937 / Mana Regen 28938)
-- ═══════════════════════════════════════════════════════════════════════
-- Em vez de moveevent (seu moveevents.xml registra por itemid fixo, e a
-- gema pode cair em QUALQUER arma/armor/helmet/boots elegivel, nao um id
-- fixo - nao ia disparar), checa periodicamente via onThink: mesmo padrao
-- de auto-registro que ja uso no login/logout da forja aqui em cima. Nao
-- precisa mexer em nenhum XML.
local GEM_REGEN_SUBID  = 8820 -- numero arbitrario, so precisa ser unico no seu server
local GEM_REGEN_TICKMS = 10000 -- 10 segundos, igual ao texto da gema

local GemRegenSlots = { CONST_SLOT_LEFT, CONST_SLOT_RIGHT, CONST_SLOT_ARMOR, CONST_SLOT_HEAD }
local GemRegenCache = {} -- [playerId] = {life=N, mana=N} - so pra nao resetar a condition toda hora

local function refreshGemRegen(player)
  if not player then return end
  local playerId = player:getId()

  local lifeValue, manaValue = 0, 0
  for _, slot in ipairs(GemRegenSlots) do
    local item = player:getSlotItem(slot)
    if item then
      local key = item:getCustomAttribute("gemEffectKey")
      if key == "life_regen" then
        lifeValue = lifeValue + (tonumber(item:getCustomAttribute("gemAttrValue")) or 0)
      elseif key == "mana_regen" then
        manaValue = manaValue + (tonumber(item:getCustomAttribute("gemAttrValue")) or 0)
      end
    end
  end

  local cached = GemRegenCache[playerId]
  if cached and cached.life == lifeValue and cached.mana == manaValue then
    -- nada mudou desde a ultima checagem: NAO mexe na condition, senao
    -- ela reseta o timer dela e nunca chega a "tickar" de verdade
    return
  end
  GemRegenCache[playerId] = { life = lifeValue, mana = manaValue }

  player:removeCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT, GEM_REGEN_SUBID)
  if lifeValue == 0 and manaValue == 0 then return end

  local condition = Condition(CONDITION_REGENERATION, CONDITIONID_DEFAULT)
  condition:setParameter(CONDITION_PARAM_SUBID, GEM_REGEN_SUBID)
  condition:setParameter(CONDITION_PARAM_TICKS, -1)
  if lifeValue > 0 then
    condition:setParameter(CONDITION_PARAM_HEALTHGAIN, lifeValue)
    condition:setParameter(CONDITION_PARAM_HEALTHTICKS, GEM_REGEN_TICKMS)
  end
  if manaValue > 0 then
    condition:setParameter(CONDITION_PARAM_MANAGAIN, manaValue)
    condition:setParameter(CONDITION_PARAM_MANATICKS, GEM_REGEN_TICKMS)
  end
  player:addCondition(condition)
end

local gemRegenThink = CreatureEvent("gem_regen_think")
function gemRegenThink.onThink(player, interval)
  refreshGemRegen(player)
  return true
end
gemRegenThink:register()

local loginEvent = CreatureEvent("simple_forge_login")
function loginEvent.onLogin(player)
  player:registerEvent(MODULE_NAME)
  player:registerEvent("simple_forge_logout")
  player:registerEvent("gem_regen_think")
  -- devolve o que tiver ficado preso no banco (bug antigo / crash do server)
  recoverOrphanItems(player)
  refreshGemRegen(player)
  return true
end
loginEvent:register()

local logoutEvent = CreatureEvent("simple_forge_logout")
function logoutEvent.onLogout(player)
  forceReturn(player)
  GemRegenCache[player:getId()] = nil
  return true
end
logoutEvent:register()