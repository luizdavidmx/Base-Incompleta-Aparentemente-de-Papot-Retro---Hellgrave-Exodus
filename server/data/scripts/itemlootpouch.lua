-- ============================================================================
-- Item Loot Pouch - autoloot de itens definidos pelo player (server-side)
-- Segue o mesmo padrão do simple_forge.lua (opcode + CreatureEvent + revscriptsys)
-- ============================================================================

local OPCODE       = 121
local MODULE_NAME  = "itemlootpouch"

local POUCH_ITEM_ID    = 28922  -- item que o player usa pra abrir a janela
local CURRENCY_ITEM_ID = 28160  -- moeda usada pra comprar slots (My Project Coins)

local MAX_SLOTS  = 15
local FREE_SLOTS = 3

local STORAGE_UNLOCKED_SLOTS = 1000100
local STORAGE_RARITY_UNLOCKED = 1000101

local SlotCost = {}
for i = FREE_SLOTS + 1, MAX_SLOTS do
  SlotCost[i] = 5
end

local RARITY_COLLECTOR_COST = 5

local BLOCKED_AUTOLOOT_ITEMS = {
  [2148] = true, -- Gold Coin
  [2152] = true, -- Platinum Coin
  [2160] = true  -- Crystal Coin
}

local SEARCH_MIN_ITEMID  = 100
local SEARCH_MAX_ITEMID  = 30000
local SEARCH_MAX_RESULTS = 20
local SEARCH_MAX_QUERY_LEN = 100

local DEBUG_AUTOLOOT = false

local function debugPrint(msg)
  if DEBUG_AUTOLOOT then print("[ItemLootPouch] " .. msg) end
end

-- ============================================================================
-- HELPERS DE ENVIO
-- ============================================================================
local function sendData(player, action, data)
  local ok, encoded = pcall(json.encode, { action = action, data = data or {} })
  if not ok then return false end
  player:sendExtendedOpcode(OPCODE, encoded)
  return true
end

local function sendError(player, msg)
  sendData(player, "itemLootError", { message = msg })
end

-- ============================================================================
-- BANCO DE DADOS: slots configurados por player
-- ============================================================================
local function getPlayerAutolootSlots(player)
  local slots = {}
  local r = db.storeQuery(
    "SELECT slot_index, item_id, backpack_id FROM autoloot_items WHERE player_id = " .. player:getGuid()
  )
  if r then
    repeat
      local idx = result.getNumber(r, "slot_index")
      slots[idx] = {
        itemId     = result.getNumber(r, "item_id"),
        backpackId = result.getNumber(r, "backpack_id")
      }
    until not result.next(r)
    result.free(r)
  end
  return slots
end

local function saveAutolootSlot(player, slotIndex, itemId, backpackId)
  local okDelete = db.query(string.format(
    "DELETE FROM autoloot_items WHERE player_id = %d AND slot_index = %d",
    player:getGuid(), slotIndex
  ))
  if okDelete == false then return false end

  local okInsert = db.query(string.format(
    "INSERT INTO autoloot_items (player_id, slot_index, item_id, backpack_id) VALUES (%d, %d, %d, %d)",
    player:getGuid(), slotIndex, itemId, backpackId or 0
  ))
  return okInsert ~= false
end

local function clearAutolootSlot(player, slotIndex)
  return db.query(string.format(
    "DELETE FROM autoloot_items WHERE player_id = %d AND slot_index = %d",
    player:getGuid(), slotIndex
  )) ~= false
end

-- ============================================================================
-- BANCO DE DADOS: Rarity Collector
-- ============================================================================
local function getRarityCollector(player)
  local r = db.storeQuery(
    "SELECT active, backpack_id FROM autoloot_rarity_collector WHERE player_id = " .. player:getGuid()
  )
  if r then
    local data = {
      active     = result.getNumber(r, "active") == 1,
      backpackId = result.getNumber(r, "backpack_id")
    }
    result.free(r)
    return data
  end
  return { active = false, backpackId = 0 }
end

local function saveRarityCollector(player, active, backpackId)
  local okDelete = db.query("DELETE FROM autoloot_rarity_collector WHERE player_id = " .. player:getGuid())
  if okDelete == false then return false end

  local okInsert = db.query(string.format(
    "INSERT INTO autoloot_rarity_collector (player_id, active, backpack_id) VALUES (%d, %d, %d)",
    player:getGuid(), active and 1 or 0, backpackId or 0
  ))
  return okInsert ~= false
end

-- ============================================================================
-- SLOTS DESBLOQUEADOS
-- ============================================================================
local function getUnlockedSlots(player)
  local v = player:getStorageValue(STORAGE_UNLOCKED_SLOTS)
  if v <= 0 then return FREE_SLOTS end
  return v
end

local function setUnlockedSlots(player, n)
  player:setStorageValue(STORAGE_UNLOCKED_SLOTS, n)
end

local function isRarityUnlocked(player)
  return player:getStorageValue(STORAGE_RARITY_UNLOCKED) == 1
end

local function setRarityUnlocked(player)
  player:setStorageValue(STORAGE_RARITY_UNLOCKED, 1)
end

-- ============================================================================
-- ÍNDICE DE BUSCA POR NOME
-- ============================================================================
local itemIndex = nil

local function buildItemIndex()
  itemIndex = {}
  for id = SEARCH_MIN_ITEMID, SEARCH_MAX_ITEMID do
    local ok, itemType = pcall(ItemType, id)
    if ok and itemType and itemType:getId() == id then
      local name = itemType:getName()
      if name and name ~= "" then
        itemIndex[#itemIndex + 1] = {
          id       = id,
          name     = name,
          clientId = itemType:getClientId()
        }
      end
    end
  end
  print("[ItemLootPouch] Indice de itens construido: " .. #itemIndex .. " itens.")
end

local function searchItemsByName(query)
  if not itemIndex then buildItemIndex() end
  if not query or query == "" then return {} end

  if #query > SEARCH_MAX_QUERY_LEN then
    query = query:sub(1, SEARCH_MAX_QUERY_LEN)
  end

  query = query:lower()
  local matches = {}
  for _, entry in ipairs(itemIndex) do
    if entry.name:lower():find(query, 1, true) then
      matches[#matches + 1] = entry
      if #matches >= SEARCH_MAX_RESULTS then break end
    end
  end
  return matches
end

addEvent(buildItemIndex, 5000)

-- ============================================================================
-- NOME DA BACKPACK, COM CACHE (pra nao ficar chamando ItemType toda hora
-- durante o scan de um corpo com varios itens pra mesma BP)
-- ============================================================================
local function resolveBackpackName(nameCache, backpackId)
  if not backpackId or backpackId == 0 then return "backpack" end
  if nameCache[backpackId] then return nameCache[backpackId] end

  local it = ItemType(backpackId)
  local name = (it and it:getName() ~= "" and it:getName()) or "backpack"
  nameCache[backpackId] = name
  return name
end

-- ============================================================================
-- ENCONTRAR BACKPACK ALVO (por item id) DENTRO DA MOCHILA DO PLAYER
-- ============================================================================
local function findBackpackByItemId(player, backpackId)
  if not backpackId or backpackId == 0 then return nil end

  local mainBp = player:getSlotItem(CONST_SLOT_BACKPACK)
  if not mainBp or not mainBp:isContainer() then return nil end

  if mainBp:getId() == backpackId then
    return mainBp
  end

  local function search(container)
    for i = 0, container:getSize() - 1 do
      local item = container:getItem(i)
      if item then
        if item:getId() == backpackId and item:isContainer() then
          return item
        end
        if item:isContainer() then
          local found = search(item)
          if found then return found end
        end
      end
    end
    return nil
  end

  return search(mainBp)
end

-- ============================================================================
-- CHECAGEM DE CAPACIDADE (WEIGHT) - MESMO PRINCIPIO DO FIX DE ESPACO:
-- se nao tiver capacidade, o item NUNCA e tocado/removido, continua no corpo.
-- ============================================================================
local function hasEnoughCapacity(player, item)
  local weight = item:getWeight()
  if not weight or weight <= 0 then return true end
  return player:getFreeCapacity() >= weight
end

-- ============================================================================
-- COLETA COM FALLBACK PRA BACKPACKS ANINHADAS (FIX DO "ITEM SOME")
--
-- Tenta colocar o item DIRETO no container. Se nao couber (moveTo retorna
-- false), procura dentro dele por outras backpacks (aninhadas) e tenta
-- cada uma recursivamente. So retorna false se NENHUM container da cadeia
-- (o principal + todos os aninhados) tiver espaco - nesse caso o item
-- NUNCA e tocado/removido, continua no corpo do monstro.
-- ============================================================================
local function collectItemRecursive(container, item, visited)
  visited = visited or {}
  if not container or not container:isContainer() then return false end
  if visited[container] then return false end
  visited[container] = true

  local childContainers = {}
  for i = 0, container:getSize() - 1 do
    local child = container:getItem(i)
    if child and child:isContainer() then
      childContainers[#childContainers + 1] = child
    end
  end

  if item:moveTo(container, true) then
    return true
  end

  for _, child in ipairs(childContainers) do
    if collectItemRecursive(child, item, visited) then
      return true
    end
  end

  return false
end

-- ============================================================================
-- ESTADO ENVIADO AO CLIENT
-- ============================================================================
local function buildStateData(player)
  local saved    = getPlayerAutolootSlots(player)
  local unlocked = getUnlockedSlots(player)
  local slotsOut = {}

  for i = 1, MAX_SLOTS do
    local entry = {
      index    = i,
      unlocked = i <= unlocked
    }

    if entry.unlocked then
      local row = saved[i]

      if row and row.itemId ~= 0 then
        local it = ItemType(row.itemId)
        entry.itemId   = row.itemId
        entry.clientId = it and it:getClientId() or 0
        entry.name     = it and it:getName() or ("Item " .. row.itemId)
      else
        entry.itemId   = 0
        entry.clientId = 0
      end

      if row and row.backpackId ~= 0 then
        local bp = ItemType(row.backpackId)
        entry.backpackId       = row.backpackId
        entry.backpackClientId = bp and bp:getClientId() or 0
        entry.backpackName     = bp and bp:getName() or ("Item " .. row.backpackId)
      else
        entry.backpackId       = 0
        entry.backpackClientId = 0
      end
    else
      entry.cost = SlotCost[i]
    end

    slotsOut[i] = entry
  end

  local slotCostsOut = {}
  for slotNum, cost in pairs(SlotCost) do
    slotCostsOut[tostring(slotNum)] = cost
  end

  local rarityUnlocked = isRarityUnlocked(player)
  local rarityData     = getRarityCollector(player)
  local rarityOut = {
    unlocked = rarityUnlocked,
    cost     = RARITY_COLLECTOR_COST,
    active   = rarityData.active,
    backpackId = rarityData.backpackId
  }
  if rarityData.backpackId ~= 0 then
    local bp = ItemType(rarityData.backpackId)
    rarityOut.backpackClientId = bp and bp:getClientId() or 0
    rarityOut.backpackName     = bp and bp:getName() or ("Item " .. rarityData.backpackId)
  else
    rarityOut.backpackClientId = 0
  end

  return {
    slots           = slotsOut,
    unlockedSlots   = unlocked,
    maxSlots        = MAX_SLOTS,
    slotCosts       = slotCostsOut,
    currency        = player:getItemCount(CURRENCY_ITEM_ID),
    rarityCollector = rarityOut
  }
end

-- ============================================================================
-- HANDLERS - SLOTS NORMAIS
-- ============================================================================
local function handleOpen(player)
  sendData(player, "itemLootState", buildStateData(player))
end

local function handleSearch(player, query)
  local matches = searchItemsByName(query or "")
  local out = {}
  for _, m in ipairs(matches) do
    out[#out + 1] = { id = m.id, clientId = m.clientId, name = m.name }
  end
  sendData(player, "itemLootSearchResult", { matches = out })
end

local function handleResolveItem(player, slotIndex, target, posData)
  slotIndex = tonumber(slotIndex)
  if not slotIndex then
    sendError(player, "Slot invalido.")
    return
  end
  slotIndex = math.floor(slotIndex)
  if slotIndex < 1 or slotIndex > MAX_SLOTS then
    sendError(player, "Slot invalido.")
    return
  end

  if slotIndex > getUnlockedSlots(player) then
    sendError(player, "Este slot ainda nao foi desbloqueado.")
    return
  end

  if not posData or not posData.x then
    sendError(player, "Posicao invalida.")
    return
  end

  local item = player:getItemFromPosition(Position(posData.x, posData.y, posData.z))
  if not item or not item:isItem() then
    sendError(player, "Item nao encontrado.")
    return
  end

  if target == "backpack" and not item:isContainer() then
    sendError(player, "Isso nao e uma backpack/container.")
    return
  end

  if target == "item" and BLOCKED_AUTOLOOT_ITEMS[item:getId()] then
    sendError(player, "Este item nao pode ser configurado no autoloot.")
    return
  end

  sendData(player, "itemLootResolveResult", {
    slotIndex = slotIndex,
    target    = target,
    itemId    = item:getId(),
    clientId  = ItemType(item:getId()):getClientId(),
    name      = item:getName()
  })
end

local function handleSaveSlot(player, slotIndex, itemId, backpackId)
  slotIndex  = tonumber(slotIndex)
  itemId     = tonumber(itemId)
  backpackId = tonumber(backpackId) or 0

  if not slotIndex then
    sendError(player, "Slot invalido.")
    return
  end
  slotIndex = math.floor(slotIndex)
  if slotIndex < 1 or slotIndex > MAX_SLOTS then
    sendError(player, "Slot invalido.")
    return
  end

  if slotIndex > getUnlockedSlots(player) then
    sendError(player, "Este slot ainda nao foi desbloqueado.")
    return
  end

  if not itemId or itemId <= 0 then
    sendError(player, "Selecione um item para esse slot.")
    return
  end

  if BLOCKED_AUTOLOOT_ITEMS[itemId] then
    sendError(player, "Este item nao pode ser configurado no autoloot.")
    return
  end

  local it = ItemType(itemId)
  if not it or it:getId() == 0 then
    sendError(player, "Item nao encontrado.")
    return
  end

  local saved = getPlayerAutolootSlots(player)
  local existingRow = saved[slotIndex]

  if backpackId ~= 0 then
    local bp = ItemType(backpackId)
    if not bp or bp:getId() == 0 then
      sendError(player, "Backpack nao encontrada.")
      return
    end
    if not bp:isContainer() then
      sendError(player, "O item escolhido para a backpack nao e um container valido.")
      return
    end

    if existingRow and existingRow.backpackId ~= 0 and existingRow.backpackId ~= backpackId then
      sendError(player, "Esse slot ja tem uma backpack definida. De Clear no slot antes de escolher outra.")
      return
    end
  end

  for idx, row in pairs(saved) do
    if idx ~= slotIndex and row.itemId == itemId then
      sendError(player, "Este item ja esta configurado em outro slot.")
      return
    end
  end

  local ok = saveAutolootSlot(player, slotIndex, itemId, backpackId)
  if not ok then
    sendError(player, "Erro ao salvar no banco de dados. Verifique se a tabela autoloot_items existe com a coluna slot_index.")
    return
  end

  sendData(player, "itemLootState", buildStateData(player))
end

local function handleRemoveSlot(player, slotIndex)
  slotIndex = tonumber(slotIndex)
  if not slotIndex then return end
  slotIndex = math.floor(slotIndex)
  if slotIndex < 1 or slotIndex > MAX_SLOTS then return end

  clearAutolootSlot(player, slotIndex)
  sendData(player, "itemLootState", buildStateData(player))
end

local function handleBuySlot(player)
  local unlocked = getUnlockedSlots(player)

  if unlocked >= MAX_SLOTS then
    sendError(player, "Voce ja possui todos os slots liberados.")
    return
  end

  local nextSlot = unlocked + 1
  local cost = SlotCost[nextSlot]
  if not cost then
    sendError(player, "Configuracao de slot invalida.")
    return
  end

  if player:getItemCount(CURRENCY_ITEM_ID) < cost then
    sendError(player, string.format("Voce precisa de %d My Project Coins.", cost))
    return
  end

  if not player:removeItem(CURRENCY_ITEM_ID, cost) then
    sendError(player, "Erro ao remover os itens de pagamento.")
    return
  end

  setUnlockedSlots(player, nextSlot)
  sendData(player, "itemLootState", buildStateData(player))
end

-- ============================================================================
-- HANDLERS - RARITY COLLECTOR
-- ============================================================================
local function handleBuyRarityCollector(player)
  if isRarityUnlocked(player) then
    sendError(player, "Voce ja possui o Rarity Collector.")
    return
  end

  if player:getItemCount(CURRENCY_ITEM_ID) < RARITY_COLLECTOR_COST then
    sendError(player, string.format("Voce precisa de %d My Project Coins.", RARITY_COLLECTOR_COST))
    return
  end

  if not player:removeItem(CURRENCY_ITEM_ID, RARITY_COLLECTOR_COST) then
    sendError(player, "Erro ao remover os itens de pagamento.")
    return
  end

  setRarityUnlocked(player)
  sendData(player, "itemLootState", buildStateData(player))
end

local function handleRarityResolveBackpack(player, posData)
  if not isRarityUnlocked(player) then
    sendError(player, "Desbloqueie o Rarity Collector primeiro.")
    return
  end

  if not posData or not posData.x then
    sendError(player, "Posicao invalida.")
    return
  end

  local item = player:getItemFromPosition(Position(posData.x, posData.y, posData.z))
  if not item or not item:isItem() then
    sendError(player, "Item nao encontrado.")
    return
  end

  if not item:isContainer() then
    sendError(player, "Isso nao e uma backpack/container.")
    return
  end

  sendData(player, "itemLootRarityResolveResult", {
    itemId   = item:getId(),
    clientId = ItemType(item:getId()):getClientId(),
    name     = item:getName()
  })
end

local function handleSaveRarityCollector(player, active, backpackId)
  if not isRarityUnlocked(player) then
    sendError(player, "Desbloqueie o Rarity Collector primeiro.")
    return
  end

  backpackId = tonumber(backpackId) or 0
  active = active and true or false

  if active and backpackId == 0 then
    sendError(player, "Selecione uma backpack antes de ativar o Rarity Collector.")
    return
  end

  if backpackId ~= 0 then
    local bp = ItemType(backpackId)
    if not bp or bp:getId() == 0 or not bp:isContainer() then
      sendError(player, "Backpack invalida.")
      return
    end
  end

  local ok = saveRarityCollector(player, active, backpackId)
  if not ok then
    sendError(player, "Erro ao salvar no banco de dados. Verifique se a tabela autoloot_rarity_collector existe.")
    return
  end

  sendData(player, "itemLootState", buildStateData(player))
end

-- ============================================================================
-- COLETA AUTOMATICA NO KILL
-- Prioridade: RARITY primeiro (se ativo) -> se pegou (ou tentou e nao coube
-- em lugar nenhum), marca handled e NAO cai pro lookup normal.
-- Mensagens agora citam o NOME da backpack configurada (ex: "orange backpack"),
-- e avisam se caiu no fallback (mochila principal) por a BP nao estar equipada.
-- ============================================================================
local function scanContainerForItems(cid, position, virtualContainer, lookup, rarityCfg, bpNameCache)
  local player = Player(cid)
  if not player then return end

  local corpse = virtualContainer or Tile(position):getTopDownItem()
  if not corpse then
    debugPrint("Nenhum item encontrado no tile pra escanear (corpo ja sumiu/decayed?).")
    return
  end
  if not corpse:isContainer() then
    debugPrint("Item no topo do tile nao e um container (id=" .. corpse:getId() .. "). Cancelando scan.")
    return
  end

  for a = corpse:getSize() - 1, 0, -1 do
    local item = corpse:getItem(a)
    if item then
      if not item:isContainer() then
        local handled = false

        -- RARITY primeiro, prioridade maxima, independe do item estar na lista
        if rarityCfg and rarityCfg.active and rarityCfg.backpackId ~= 0 then
          local ok, rarity = pcall(function() return item:getRarity() end)
          if ok and rarity and rarity > 0 then
            local count = item:getCount()
            local name  = item:getName()

            local namedContainer = findBackpackByItemId(player, rarityCfg.backpackId)
            local usingFallback  = not namedContainer
            local targetContainer = namedContainer or player:getSlotItem(CONST_SLOT_BACKPACK)

            if not hasEnoughCapacity(player, item) then
              local bpName = usingFallback and "backpack" or resolveBackpackName(bpNameCache, rarityCfg.backpackId)
              debugPrint("Item com rarity (" .. name .. ") NAO coletado: sem capacidade. Permanece no corpo.")
              player:sendTextMessage(MESSAGE_STATUS_CONSOLE_RED,
                string.format("Nao foi possivel coletar %s (rarity): capacidade insuficiente. O item continua no corpo.", name))
              handled = true
            elseif targetContainer and collectItemRecursive(targetContainer, item) then
              local bpName = usingFallback and "backpack" or resolveBackpackName(bpNameCache, rarityCfg.backpackId)
              debugPrint("Coletado (RARITY): " .. count .. "x " .. name .. " -> " .. bpName)
              player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE,
                string.format("Looted %d %s (rarity item) directly to your %s.", count, name, bpName))
            else
              local bpName = usingFallback and "backpack" or resolveBackpackName(bpNameCache, rarityCfg.backpackId)
              debugPrint("Item com rarity (" .. name .. ") NAO coletado: sem espaco. Permanece no corpo.")
              player:sendTextMessage(MESSAGE_STATUS_CONSOLE_RED,
                string.format("Nao foi possivel coletar %s (rarity): sem espaco disponivel na sua %s. O item continua no corpo.", name, bpName))
            end
            handled = true -- rarity sempre tem prioridade, mesmo sem espaco nao cai pro lookup normal
          end
        end

        -- Se nao foi tratado pelo rarity, cai pro fluxo normal dos slots
        if not handled then
          local backpackId = lookup[item:getId()]
          if backpackId ~= nil then
            local count = item:getCount()
            local name = item:getName()

            local namedContainer = findBackpackByItemId(player, backpackId)
            local usingFallback  = not namedContainer
            local targetContainer = namedContainer or player:getSlotItem(CONST_SLOT_BACKPACK)

            if not hasEnoughCapacity(player, item) then
              local bpName = usingFallback and "backpack" or resolveBackpackName(bpNameCache, backpackId)
              debugPrint(name .. " NAO coletado: sem capacidade. Permanece no corpo.")
              player:sendTextMessage(MESSAGE_STATUS_CONSOLE_RED,
                string.format("Nao foi possivel coletar %s: capacidade insuficiente. O item continua no corpo.", name))
            elseif targetContainer and collectItemRecursive(targetContainer, item) then
              local bpName = usingFallback and "backpack" or resolveBackpackName(bpNameCache, backpackId)
              debugPrint("Coletado: " .. count .. "x " .. name .. " -> " .. bpName)
              player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE,
                string.format("Looted %d %s directly to your %s.", count, name, bpName))
            else
              local bpName = usingFallback and "backpack" or resolveBackpackName(bpNameCache, backpackId)
              debugPrint(name .. " NAO coletado: sem espaco. Permanece no corpo.")
              player:sendTextMessage(MESSAGE_STATUS_CONSOLE_RED,
                string.format("Nao foi possivel coletar %s: sem espaco disponivel na sua %s. O item continua no corpo.", name, bpName))
            end
          end
        end
      else
        scanContainerForItems(cid, 0, item, lookup, rarityCfg, bpNameCache)
      end
    end
  end
end

local function startAutolootScan(cid, position)
  local player = Player(cid)
  if not player then
    debugPrint("startAutolootScan: player nao encontrado (offline?)")
    return
  end

  local pouch = player:getItemById(POUCH_ITEM_ID, true)
  if not pouch then
    debugPrint(player:getName() .. " nao esta carregando o item " .. POUCH_ITEM_ID .. " (Loot Pouch). Nada sera coletado.")
    return
  end

  local saved = getPlayerAutolootSlots(player)
  local lookup = {}
  for _, row in pairs(saved) do
    if row.itemId ~= 0 then
      lookup[row.itemId] = row.backpackId
    end
  end

  local rarityCfg = nil
  if isRarityUnlocked(player) then
    local rc = getRarityCollector(player)
    if rc.active and rc.backpackId ~= 0 then
      rarityCfg = rc
    end
  end

  local slotCount = 0
  for _ in pairs(lookup) do slotCount = slotCount + 1 end

  if slotCount == 0 and not rarityCfg then
    debugPrint(player:getName() .. " tem o pouch mas nenhum slot salvo com item nem Rarity Collector ativo. Nada a coletar.")
    return
  end

  debugPrint(player:getName() .. " tem pouch + " .. slotCount .. " item(ns) configurado(s)"
    .. (rarityCfg and " + Rarity Collector ativo" or "") .. ". Escaneando corpo...")

  local bpNameCache = {}
  scanContainerForItems(cid, position, nil, lookup, rarityCfg, bpNameCache)
end

local killEvent = CreatureEvent("itemlootpouch_kill")
function killEvent.onKill(player, target)
  if not target:isMonster() then return true end
  addEvent(startAutolootScan, 300, player:getId(), target:getPosition())
  return true
end
killEvent:register()

-- ============================================================================
-- OPCODE DISPATCH
-- ============================================================================
local extendedOpcodeEvent = CreatureEvent(MODULE_NAME)
function extendedOpcodeEvent.onExtendedOpcode(player, opcode, buffer)
  if opcode ~= OPCODE then return end
  local ok, packet = pcall(json.decode, buffer)
  if not ok or not packet or not packet.action then return end

  local action = packet.action
  local data   = packet.data or {}

  if action == "itemLootOpen" then
    handleOpen(player)
  elseif action == "itemLootSearch" then
    handleSearch(player, data.query)
  elseif action == "itemLootResolveItem" then
    handleResolveItem(player, data.slotIndex, data.target, data.position)
  elseif action == "itemLootSaveSlot" then
    handleSaveSlot(player, data.slotIndex, data.itemId, data.backpackId)
  elseif action == "itemLootRemoveSlot" then
    handleRemoveSlot(player, data.slotIndex)
  elseif action == "itemLootBuySlot" then
    handleBuySlot(player)
  elseif action == "itemLootRarityBuy" then
    handleBuyRarityCollector(player)
  elseif action == "itemLootRarityResolveBackpack" then
    handleRarityResolveBackpack(player, data.position)
  elseif action == "itemLootRaritySave" then
    handleSaveRarityCollector(player, data.active, data.backpackId)
  end
end
extendedOpcodeEvent:register()

-- ============================================================================
-- LOGIN / LOGOUT
-- ============================================================================
local loginEvent = CreatureEvent("itemlootpouch_login")
function loginEvent.onLogin(player)
  player:registerEvent(MODULE_NAME)
  player:registerEvent("itemlootpouch_kill")
  return true
end
loginEvent:register()