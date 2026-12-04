-- ============================================================================
-- Organizer Backpack - organiza itens adquiridos via NPC (compra) ou
-- conjurados (runas/flechas) automaticamente em backpacks definidas por
-- categoria. Segue o mesmo padrao do itemlootpouch.lua (opcode + CreatureEvent
-- + revscriptsys), mas ao inves de "coletar do corpo", "organiza o que entra".
--
-- Todos os 10 slots (1 por categoria) sao sempre abertos, sem custo. O
-- acesso ao sistema inteiro e travado por STORAGE_REQUIRED, setado por um
-- item vendido na Store (Backpack Organizer System).
--
-- IMPORTANTE: a backpack alvo de cada slot e identificada por um atributo
-- customizado unico gravado na INSTANCIA FISICA exata que o player arrastou
-- (mesmo padrao do RUNE_POUCH_MARK_KEY ja usado no Rune Pouch), e nao pelo
-- itemId generico. Isso evita ambiguidade quando o player tem varias
-- backpacks do mesmo tipo (ex: duas "green backpack" aninhadas) - sem essa
-- marca, o sistema nao teria como saber qual das duas e a configurada, e
-- ficaria escolhendo "a primeira encontrada" a cada chamada, resultando em
-- runas sendo empurradas de uma pra outra repetidamente (parecendo clonar).
-- ============================================================================

local OPCODE      = 134
local MODULE_NAME = "organizerbackpack"

local MAX_SLOTS = 10

local STORAGE_REQUIRED = 63781
local NO_ACCESS_MESSAGE = "Para usar o Backpack Organizer, compre o item 'Backpack Organizer System' na Store."

local ORGANIZER_MARK_KEY = "organizer_mark"

local DEBUG_ORGANIZER = true
local function debugPrint(msg)
  if DEBUG_ORGANIZER then print("[OrganizerBackpack] " .. msg) end
end

-- ============================================================================
-- CATEGORIAS
-- ============================================================================
local CATEGORY = {
  HELMET     = 1,
  ARMOR      = 2,
  LEGS       = 3,
  BOOTS      = 4,
  SHIELD     = 5,
  AMULET     = 6,
  RING       = 7,
  WEAPONS    = 8,
  CONTAINERS = 9,
  RUNES      = 10
}

local CATEGORY_NAMES = {
  [CATEGORY.HELMET]     = "Helmets",
  [CATEGORY.ARMOR]      = "Armors",
  [CATEGORY.LEGS]       = "Legs",
  [CATEGORY.BOOTS]      = "Boots",
  [CATEGORY.SHIELD]     = "Shields",
  [CATEGORY.AMULET]     = "Amulets",
  [CATEGORY.RING]       = "Rings",
  [CATEGORY.WEAPONS]    = "Weapons",
  [CATEGORY.CONTAINERS] = "Containers",
  [CATEGORY.RUNES]      = "Runes & Ammo"
}

-- Ordem fixa pra mandar pro client (combobox)
local CATEGORY_LIST = {
  CATEGORY.HELMET, CATEGORY.ARMOR, CATEGORY.LEGS, CATEGORY.BOOTS,
  CATEGORY.SHIELD, CATEGORY.AMULET, CATEGORY.RING, CATEGORY.WEAPONS,
  CATEGORY.CONTAINERS, CATEGORY.RUNES
}

-- Backpacks/containers que NAO podem ser usados como alvo do Organizer.
-- Rune Pouch tem logica propria de stacking/marcacao (RUNE_POUCH_MARK_KEY)
-- que conflitaria com o Organizer movendo itens pra dentro dela.
-- (essa mesma lista de ids e reaproveitada abaixo como RUNE_POUCH_IDS, pro
-- pull de runas direto pra Rune Pouch)
local BLOCKED_BACKPACK_IDS = {
  [28896] = true,
  [28897] = true,
  [28898] = true,
  [28899] = true,
  [28900] = true,
  [28901] = true,
  [28902] = true,
  [28903] = true
}

-- Descobre a categoria de um itemId. Retorna nil se nao se encaixa em nenhuma
-- (ex: potions, ammo/arrows, etc - propositalmente fora do escopo pedido).
local function getItemCategory(itemId)
  local it = ItemType(itemId)
  if not it or it:getId() == 0 then return nil end

  local weaponType = it:getWeaponType()

  -- runas E municoes conjuradas (flechas/bolts) caem na mesma categoria RUNES
  if it:isRune() or weaponType == WEAPON_AMMO then return CATEGORY.RUNES end

  -- shield tem que ser checado antes do usesSlot(LEFT/RIGHT) generico
  if it.isShield and it:isShield() then return CATEGORY.SHIELD end

  if it:usesSlot(CONST_SLOT_HEAD) then return CATEGORY.HELMET end
  if it:usesSlot(CONST_SLOT_ARMOR) then return CATEGORY.ARMOR end
  if it:usesSlot(CONST_SLOT_LEGS) then return CATEGORY.LEGS end
  if it:usesSlot(CONST_SLOT_FEET) then return CATEGORY.BOOTS end
  if it:usesSlot(CONST_SLOT_NECKLACE) then return CATEGORY.AMULET end
  if it:usesSlot(CONST_SLOT_RING) then return CATEGORY.RING end

  if it:isContainer() then return CATEGORY.CONTAINERS end

  if weaponType and weaponType ~= WEAPON_NONE and weaponType ~= WEAPON_SHIELD and weaponType ~= WEAPON_AMMO then
    return CATEGORY.WEAPONS
  end

  return nil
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
  sendData(player, "organizerError", { message = msg })
end

-- ============================================================================
-- ACESSO (storage da Store)
-- ============================================================================
local function hasAccess(player)
  return player:getStorageValue(STORAGE_REQUIRED) >= 1
end

-- ============================================================================
-- MARCACAO UNICA DE BACKPACK (mesmo padrao do Rune Pouch)
-- ============================================================================
local function ensureBackpackMark(item, player, slotIndex)
  local existing = item:getCustomAttribute(ORGANIZER_MARK_KEY)
  if existing and existing ~= "" then
    return existing
  end

  local mark = string.format(
    "org_%d_%d_%d_%d",
    player:getGuid(), slotIndex, os.time(), math.random(100000, 999999)
  )
  item:setCustomAttribute(ORGANIZER_MARK_KEY, mark)
  return mark
end

-- ============================================================================
-- BANCO DE DADOS: slots configurados por player
-- ============================================================================
local function getPlayerOrganizerSlots(player)
  local slots = {}
  local r = db.storeQuery(
    "SELECT slot_index, category, backpack_id, backpack_mark FROM organizer_slots WHERE player_id = " .. player:getGuid()
  )
  if r then
    repeat
      local idx = result.getNumber(r, "slot_index")
      slots[idx] = {
        category     = result.getNumber(r, "category"),
        backpackId   = result.getNumber(r, "backpack_id"),
        backpackMark = result.getString(r, "backpack_mark") or ""
      }
    until not result.next(r)
    result.free(r)
  end
  return slots
end

local function saveOrganizerSlot(player, slotIndex, category, backpackId, backpackMark)
  local okDelete = db.query(string.format(
    "DELETE FROM organizer_slots WHERE player_id = %d AND slot_index = %d",
    player:getGuid(), slotIndex
  ))
  if okDelete == false then return false end

  local okInsert = db.query(string.format(
    "INSERT INTO organizer_slots (player_id, slot_index, category, backpack_id, backpack_mark) VALUES (%d, %d, %d, %d, %s)",
    player:getGuid(), slotIndex, category, backpackId or 0, db.escapeString(backpackMark or "")
  ))
  return okInsert ~= false
end

local function clearOrganizerSlot(player, slotIndex)
  return db.query(string.format(
    "DELETE FROM organizer_slots WHERE player_id = %d AND slot_index = %d",
    player:getGuid(), slotIndex
  )) ~= false
end

-- ============================================================================
-- NOME DA BACKPACK, COM CACHE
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
-- ENCONTRAR BACKPACK ALVO PELA MARCA UNICA (nao mais por itemId generico)
-- ============================================================================
local function findBackpackByMark(player, mark)
  if not mark or mark == "" then return nil end

  local mainBp = player:getSlotItem(CONST_SLOT_BACKPACK)
  if not mainBp or not mainBp:isContainer() then return nil end

  if mainBp:getCustomAttribute(ORGANIZER_MARK_KEY) == mark then
    return mainBp
  end

  local function search(container)
    for i = 0, container:getSize() - 1 do
      local item = container:getItem(i)
      if item and item:isContainer() then
        if item:getCustomAttribute(ORGANIZER_MARK_KEY) == mark then
          return item
        end
        local found = search(item)
        if found then return found end
      end
    end
    return nil
  end

  return search(mainBp)
end

-- ============================================================================
-- COLETA COM FALLBACK PRA BACKPACKS ANINHADAS
--
-- allowedItemId: quando informado, so desce (fallback de espaco) em
-- containers filhos cujo itemId seja EXATAMENTE igual a esse. Ou seja, se a
-- backpack configurada e uma "green backpack", so backpacks green aninhadas
-- dentro dela contam como espaco extra - uma purple aninhada la dentro e
-- ignorada, mesmo que tenha espaco livre.
-- ============================================================================
local function collectItemRecursive(container, item, allowedItemId, visited)
  visited = visited or {}
  if not container or not container:isContainer() then return false end
  if visited[container] then return false end
  visited[container] = true

  local childContainers = {}
  for i = 0, container:getSize() - 1 do
    local child = container:getItem(i)
    if child and child:isContainer() then
      if not allowedItemId or child:getId() == allowedItemId then
        childContainers[#childContainers + 1] = child
      end
    end
  end

  if item:moveTo(container, true) then
    return true
  end

  for _, child in ipairs(childContainers) do
    if collectItemRecursive(child, item, allowedItemId, visited) then
      return true
    end
  end

  return false
end

-- ============================================================================
-- ESTADO ENVIADO AO CLIENT
-- ============================================================================
local function buildStateData(player)
  local saved    = getPlayerOrganizerSlots(player)
  local slotsOut = {}

  for i = 1, MAX_SLOTS do
    local entry = { index = i }
    local row = saved[i]

    if row and row.category ~= 0 then
      entry.category     = row.category
      entry.categoryName = CATEGORY_NAMES[row.category] or "?"
    else
      entry.category = 0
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

    slotsOut[i] = entry
  end

  local categoriesOut = {}
  for _, catId in ipairs(CATEGORY_LIST) do
    categoriesOut[#categoriesOut + 1] = { id = catId, name = CATEGORY_NAMES[catId] }
  end

  return {
    slots      = slotsOut,
    maxSlots   = MAX_SLOTS,
    categories = categoriesOut
  }
end

-- ============================================================================
-- HANDLERS
-- ============================================================================
local function handleOpen(player)
  if not hasAccess(player) then
    sendError(player, NO_ACCESS_MESSAGE)
    return
  end
  sendData(player, "organizerState", buildStateData(player))
end

local function handleSaveSlot(player, slotIndex, category, backpackId, backpackMark)
  if not hasAccess(player) then
    sendError(player, NO_ACCESS_MESSAGE)
    return
  end

  slotIndex    = tonumber(slotIndex)
  category     = tonumber(category)
  backpackId   = tonumber(backpackId) or 0
  backpackMark = backpackMark or ""

  if not slotIndex then
    sendError(player, "Slot invalido.")
    return
  end
  slotIndex = math.floor(slotIndex)
  if slotIndex < 1 or slotIndex > MAX_SLOTS then
    sendError(player, "Slot invalido.")
    return
  end

  if not category or not CATEGORY_NAMES[category] then
    sendError(player, "Selecione uma categoria valida para esse slot.")
    return
  end

  if backpackId == 0 then
    sendError(player, "Arraste uma backpack para esse slot.")
    return
  end

  if backpackMark == "" then
    sendError(player, "Arraste a backpack novamente antes de salvar.")
    return
  end

  local bp = ItemType(backpackId)
  if not bp or bp:getId() == 0 then
    sendError(player, "Backpack nao encontrada.")
    return
  end
  if not bp:isContainer() then
    sendError(player, "O item escolhido para a backpack nao e um container valido.")
    return
  end

  if BLOCKED_BACKPACK_IDS[backpackId] then
    sendError(player, "Rune Pouches nao podem ser usadas no Organizer.")
    return
  end

  local saved = getPlayerOrganizerSlots(player)
  local existingRow = saved[slotIndex]
  if existingRow and existingRow.backpackMark ~= "" and existingRow.backpackMark ~= backpackMark then
    sendError(player, "Esse slot ja tem uma backpack definida. De Clear no slot antes de escolher outra.")
    return
  end

  for idx, row in pairs(saved) do
    if idx ~= slotIndex and row.category == category then
      sendError(player, "Esta categoria ja esta configurada em outro slot.")
      return
    end
  end

  local ok = saveOrganizerSlot(player, slotIndex, category, backpackId, backpackMark)
  if not ok then
    sendError(player, "Erro ao salvar no banco de dados. Verifique se a tabela organizer_slots existe (e tem a coluna backpack_mark).")
    return
  end

  sendData(player, "organizerState", buildStateData(player))
end

local function handleRemoveSlot(player, slotIndex)
  if not hasAccess(player) then
    sendError(player, NO_ACCESS_MESSAGE)
    return
  end

  slotIndex = tonumber(slotIndex)
  if not slotIndex then return end
  slotIndex = math.floor(slotIndex)
  if slotIndex < 1 or slotIndex > MAX_SLOTS then return end

  clearOrganizerSlot(player, slotIndex)
  sendData(player, "organizerState", buildStateData(player))
end

local function handleResolveBackpack(player, slotIndex, posData)
  if not hasAccess(player) then
    sendError(player, NO_ACCESS_MESSAGE)
    return
  end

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

  if BLOCKED_BACKPACK_IDS[item:getId()] then
    sendError(player, "Rune Pouches nao podem ser usadas no Organizer.")
    return
  end

  -- marca a instancia FISICA agora, no momento do drop, pra nao depender
  -- de posicao mais tarde no save (posicao muda se o player andar/mexer
  -- na mochila entre o drop e o clique em Salvar)
  local mark = ensureBackpackMark(item, player, slotIndex)

  sendData(player, "organizerResolveBackpackResult", {
    slotIndex = slotIndex,
    itemId    = item:getId(),
    clientId  = ItemType(item:getId()):getClientId(),
    name      = item:getName(),
    mark      = mark
  })
end

-- ============================================================================
-- ORGANIZACAO AUTOMATICA (chamada pelos gatilhos externos: NPC buy / conjure)
--
-- IMPORTANTE: move APENAS ate `amount` unidades (a quantidade exata que foi
-- comprada/conjurada nessa acao), nao tudo que o player ja possuia solto na
-- mochila. Isso evita que qualquer compra/conjuracao vire um gatilho pra
-- "varrer" a mochila inteira daquele item (o que seria uma brecha: comprar 1
-- item barato organizaria centenas de itens que o player ja tinha).
--
-- Move pilhas inteiras (entries) ate bater o total pedido. Se uma pilha
-- encontrada tiver mais unidades do que o restante necessario, ela e
-- ignorada (nao mexida) - dividir a pilha exigiria uma funcao nativa de
-- split que nao temos confirmada nesse fork, entao preferimos nao mover
-- nada a mover errado. Na pratica isso cobre o caso comum, ja que itens
-- recem-adquiridos normalmente chegam como uma entrada propria na mochila.
--
-- A backpack alvo e resolvida pela marca unica gravada na instancia fisica
-- (nao por itemId generico), entao o alvo e sempre a MESMA backpack fisica
-- entre chamadas, mesmo com varias identicas no inventario.
-- ============================================================================
local function relocateItem(player, itemId, amount)
  if not hasAccess(player) then return end -- sem acesso, nao organiza nada

  amount = tonumber(amount) or 1
  if amount <= 0 then return end

  local category = getItemCategory(itemId)
  if not category then return end -- item fora do escopo das categorias

  local saved = getPlayerOrganizerSlots(player)
  local backpackMark = nil
  for _, row in pairs(saved) do
    if row.category == category and row.backpackMark ~= "" then
      backpackMark = row.backpackMark
      break
    end
  end
  if not backpackMark then return end -- categoria nao configurada, nao faz nada

  local mainBp = player:getSlotItem(CONST_SLOT_BACKPACK)
  if not mainBp or not mainBp:isContainer() then return end

  local namedContainer  = findBackpackByMark(player, backpackMark)
  local usingFallback   = not namedContainer
  local targetContainer = namedContainer or mainBp
  if not targetContainer then return end

  -- so containers do MESMO tipo/cor da backpack configurada contam como
  -- espaco extra aninhado (ex: alvo e green backpack -> so green aninhada
  -- dentro dela serve de fallback, purple aninhada e ignorada)
  local allowedItemId = targetContainer:getId()

  -- Municoes conjuradas (flechas/bolts) sao estacaveis por contagem (sem
  -- carga), entao normalmente se fundem numa pilha unica com o que ja
  -- existir solto. Isso faz o limite por 'amount' descartar a pilha inteira
  -- (fundida) por ela ficar maior que o necessario. Pra ammo, ignoramos o
  -- limite e movemos a pilha inteira sempre - nao ha como distinguir "a
  -- parte nova" de "a parte antiga" numa pilha estacavel sem carga, entao
  -- tratamos como uma unidade so mesmo.
  local itemTypeCheck = ItemType(itemId)
  local isAmmoItem = itemTypeCheck and itemTypeCheck:getWeaponType() == WEAPON_AMMO

  local movedEntries = 0
  local movedCount    = 0
  local remaining     = amount

  local function scan(container)
    if not isAmmoItem and remaining <= 0 then return end
    for i = container:getSize() - 1, 0, -1 do
      if not isAmmoItem and remaining <= 0 then break end
      local item = container:getItem(i)
      if item then
        if item:getId() == itemId and container ~= targetContainer then
          local count = item:getCount()
          if isAmmoItem or count <= remaining then
            if collectItemRecursive(targetContainer, item, allowedItemId) then
              movedEntries = movedEntries + 1
              movedCount   = movedCount + count
              if not isAmmoItem then
                remaining = remaining - count
              end
            end
          end
          -- (nao-ammo) pilha maior que o restante necessario: ignorada de
          -- proposito, nao dividimos pilha sem funcao de split confirmada
        elseif item:isContainer() and item ~= targetContainer then
          scan(item)
        end
      end
    end
  end
  scan(mainBp)

  if movedCount > 0 then
    local it = ItemType(itemId)
    local name = (it and it:getName() ~= "" and it:getName()) or ("Item " .. itemId)
    local bpName = usingFallback and "backpack" or (targetContainer:getName() ~= "" and targetContainer:getName() or "backpack")
    debugPrint(player:getName() .. " -> organizado " .. movedCount .. "x " .. name .. " em " .. bpName)
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE,
      string.format("Organized %d %s into your %s.", movedCount, name, bpName))
  end
end

-- ============================================================================
-- ORGANIZACAO MANUAL DO INBOX (gatilho: opcao no menu de contexto do Inbox)
-- ============================================================================
local function pullFromInbox(player)
  if not hasAccess(player) then
    sendError(player, NO_ACCESS_MESSAGE)
    return
  end

  local inbox = player:getInbox()
  if not inbox then
    sendError(player, "Nao foi possivel acessar seu inbox.")
    return
  end

  local saved = getPlayerOrganizerSlots(player)
  local categoryToMark = {}
  for _, row in pairs(saved) do
    if row.category ~= 0 and row.backpackMark ~= "" then
      categoryToMark[row.category] = row.backpackMark
    end
  end

  if next(categoryToMark) == nil then
    sendError(player, "Nenhuma categoria configurada no Organizer ainda.")
    return
  end

  local resolvedTargets = {}
  local movedTotal = 0
  local skippedTotal = 0

  for i = inbox:getSize() - 1, 0, -1 do
    local item = inbox:getItem(i)
    if item then
      local itemId = item:getId()
      local category = getItemCategory(itemId)

      if category and categoryToMark[category] then
        local mark = categoryToMark[category]

        if not resolvedTargets[mark] then
          local namedContainer = findBackpackByMark(player, mark)
          local container = namedContainer or player:getSlotItem(CONST_SLOT_BACKPACK)
          resolvedTargets[mark] = {
            container     = container,
            usingFallback = not namedContainer,
            allowedItemId = container and container:getId() or nil
          }
        end

        local target = resolvedTargets[mark]
        if target.container and collectItemRecursive(target.container, item, target.allowedItemId) then
          movedTotal = movedTotal + 1
        else
          skippedTotal = skippedTotal + 1
        end
      end
    end
  end

  if movedTotal > 0 then
    debugPrint(player:getName() .. " -> puxou " .. movedTotal .. " item(ns) do inbox via Organizer.")
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE,
      string.format("Organized %d item(s) from your inbox.", movedTotal))
  end

  if skippedTotal > 0 then
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_ORANGE,
      string.format("%d item(s) could not be moved - check your backpack space/capacity.", skippedTotal))
  end

  if movedTotal == 0 and skippedTotal == 0 then
    sendError(player, "Nenhum item no inbox corresponde a uma categoria configurada.")
  end
end

-- ============================================================================
-- RUNE POUCH - PULL DO INBOX DIRETO PRA POUCH (agrupando cargas)
--
-- Independente de hasAccess()/STORAGE_REQUIRED - o Organizer e um produto
-- separado da Rune Pouch, entao a unica exigencia aqui e o player ter uma
-- Rune Pouch em algum lugar da mochila principal. BLOCKED_BACKPACK_IDS (a
-- lista de ids da Rune Pouch, definida la em cima) e reaproveitada como
-- RUNE_POUCH_IDS pra identificar a pouch alvo.
--
-- Logica de cargas duplicada aqui (mesmo criterio do rune_pouch.lua:
-- MAX_RUNE_CHARGES = 100 por item, funde em pilhas existentes antes de criar
-- novas) pra manter esse arquivo auto-contido - mesmo padrao ja usado com
-- BLOCKED_BACKPACK_IDS acima.
-- ============================================================================
local RUNE_POUCH_IDS = BLOCKED_BACKPACK_IDS
local MAX_RUNE_CHARGES = 100

local RUNE_POUCH_ALLOWED_RUNES = {
  [2261] = true,
  [2262] = true,
  [2265] = true,
  [2266] = true,
  [2268] = true,
  [2269] = true,
  [2271] = true,
  [2273] = true,
  [2274] = true,
  [2277] = true,
  [2278] = true,
  [2279] = true,
  [2285] = true,
  [2286] = true,
  [2287] = true,
  [2288] = true,
  [2289] = true,
  [2290] = true,
  [2291] = true,
  [2292] = true,
  [2293] = true,
  [2295] = true,
  [2301] = true,
  [2302] = true,
  [2303] = true,
  [2304] = true,
  [2305] = true,
  [2308] = true,
  [2310] = true,
  [2311] = true,
  [2313] = true,
  [2315] = true,
  [2316] = true
}

local function getRuneCharges(item)
  if not item then return 1 end
  local charges = item:getAttribute(ITEM_ATTRIBUTE_CHARGES)
  if not charges or charges <= 0 then charges = 1 end
  return charges
end

local function setRuneCharges(item, charges)
  if item then
    item:setAttribute(ITEM_ATTRIBUTE_CHARGES, charges)
  end
end

local function findSameRuneWithFreeCharges(container, runeId)
  for i = 0, container:getSize() - 1 do
    local insideItem = container:getItem(i)
    if insideItem and insideItem:getId() == runeId then
      local charges = getRuneCharges(insideItem)
      if charges < MAX_RUNE_CHARGES then
        return insideItem
      end
    end
  end
  return nil
end

local function hasFreeSlot(container)
  return container:getSize() < container:getCapacity()
end

local function getFreeChargeSpaceForRune(container, runeId)
  local freeCharges = 0
  for i = 0, container:getSize() - 1 do
    local insideItem = container:getItem(i)
    if insideItem and insideItem:getId() == runeId then
      local charges = getRuneCharges(insideItem)
      if charges < MAX_RUNE_CHARGES then
        freeCharges = freeCharges + (MAX_RUNE_CHARGES - charges)
      end
    end
  end
  return freeCharges
end

local function canFitRuneCharges(container, runeId, totalCharges)
  local freeSlots = container:getCapacity() - container:getSize()
  local freeCharges = getFreeChargeSpaceForRune(container, runeId)
  local remainingCharges = totalCharges - freeCharges

  if remainingCharges <= 0 then return true end

  local requiredSlots = math.ceil(remainingCharges / MAX_RUNE_CHARGES)
  return requiredSlots <= freeSlots
end

local function addRuneChargesToPouch(container, runeId, totalCharges)
  while totalCharges > 0 do
    local targetRune = findSameRuneWithFreeCharges(container, runeId)
    if not targetRune then break end

    local currentCharges = getRuneCharges(targetRune)
    local freeCharges = MAX_RUNE_CHARGES - currentCharges
    local chargesToAdd = math.min(freeCharges, totalCharges)

    setRuneCharges(targetRune, currentCharges + chargesToAdd)
    totalCharges = totalCharges - chargesToAdd
  end

  while totalCharges > 0 do
    if not hasFreeSlot(container) then return false end

    local chargesToCreate = math.min(MAX_RUNE_CHARGES, totalCharges)
    local newRune = Game.createItem(runeId, 1)
    if not newRune then return false end

    setRuneCharges(newRune, chargesToCreate)

    local result = container:addItemEx(newRune)
    if result ~= RETURNVALUE_NOERROR then
      newRune:remove()
      return false
    end

    totalCharges = totalCharges - chargesToCreate
  end

  return true
end

-- busca recursiva pela primeira Rune Pouch encontrada na mochila principal
-- (por itemId, sem marca por instancia - se o player tiver mais de uma,
-- so a primeira encontrada recebe as runas)
local function findRunePouch(player)
  local mainBp = player:getSlotItem(CONST_SLOT_BACKPACK)
  if not mainBp or not mainBp:isContainer() then return nil end

  if RUNE_POUCH_IDS[mainBp:getId()] then
    return mainBp
  end

  local function search(container)
    for i = 0, container:getSize() - 1 do
      local item = container:getItem(i)
      if item then
        if RUNE_POUCH_IDS[item:getId()] then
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

local function pullRunesFromInboxToPouch(player)
  local pouch = findRunePouch(player)
  if not pouch then
    sendError(player, "Voce precisa ter uma Rune Pouch na mochila pra usar isso.")
    return
  end

  local inbox = player:getInbox()
  if not inbox then
    sendError(player, "Nao foi possivel acessar seu inbox.")
    return
  end

  local movedRunes = 0
  local movedCharges = 0
  local movedPerRune = {}
  local skippedNoSpace = 0

  for i = inbox:getSize() - 1, 0, -1 do
    local item = inbox:getItem(i)

    if item and RUNE_POUCH_ALLOWED_RUNES[item:getId()] then
      local runeId = item:getId()
      local totalCharges = getRuneCharges(item)

      if canFitRuneCharges(pouch, runeId, totalCharges) and addRuneChargesToPouch(pouch, runeId, totalCharges) then
        item:remove()
        movedRunes = movedRunes + 1
        movedCharges = movedCharges + totalCharges
        movedPerRune[runeId] = (movedPerRune[runeId] or 0) + totalCharges
      else
        skippedNoSpace = skippedNoSpace + 1
      end
    end
  end

  if movedRunes > 0 then
    local parts = {}
    for runeId, charges in pairs(movedPerRune) do
      local it = ItemType(runeId)
      local name = (it and it:getName() ~= "" and it:getName()) or ("rune id " .. runeId)
      table.insert(parts, string.format("%s (+%d charges)", name, charges))
    end

    debugPrint(player:getName() .. " -> puxou " .. movedRunes .. " pilha(s) de runa pro Rune Pouch.")
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE,
      string.format("Pulled %d rune stack(s) totaling %d charges into your Rune Pouch: %s.", movedRunes, movedCharges, table.concat(parts, ", ")))
  end

  if skippedNoSpace > 0 then
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_ORANGE,
      string.format("%d rune stack(s) could not be moved - your Rune Pouch is full.", skippedNoSpace))
  end

  if movedRunes == 0 and skippedNoSpace == 0 then
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "No runes found in your inbox.")
  end
end

-- ============================================================================
-- API PUBLICA (usada pelo patch em modules.lua e pelo wrapper de conjure)
-- ============================================================================
Organizer = Organizer or {}

function Organizer.onNpcBuy(player, itemId, amount)
  if not player then return end
  local ok, err = pcall(relocateItem, player, itemId, amount)
  if not ok then
    debugPrint("Erro em onNpcBuy: " .. tostring(err))
  end
end

function Organizer.conjureItem(creature, conjureId, produceId, amount)
  local success = creature:conjureItem(conjureId, produceId, amount)
  if success then
    local ok, err = pcall(relocateItem, creature, produceId, amount or 1)
    if not ok then
      debugPrint("Erro em conjureItem organizer: " .. tostring(err))
    end
  end
  return success
end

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

  if action == "organizerOpen" then
    handleOpen(player)
  elseif action == "organizerSaveSlot" then
    handleSaveSlot(player, data.slotIndex, data.category, data.backpackId, data.backpackMark)
  elseif action == "organizerRemoveSlot" then
    handleRemoveSlot(player, data.slotIndex)
  elseif action == "organizerResolveBackpack" then
    handleResolveBackpack(player, data.slotIndex, data.position)
  elseif action == "organizerPullInbox" then
    pullFromInbox(player)
  elseif action == "organizerPullRunesToPouch" then
    pullRunesFromInboxToPouch(player)
  end
end
extendedOpcodeEvent:register()

-- ============================================================================
-- LOGIN
-- ============================================================================
local loginEvent = CreatureEvent("organizerbackpack_login")
function loginEvent.onLogin(player)
  player:registerEvent(MODULE_NAME)
  return true
end
loginEvent:register()