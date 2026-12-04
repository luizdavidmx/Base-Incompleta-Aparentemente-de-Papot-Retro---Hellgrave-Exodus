local OPCODE = 137
local MODULE_NAME = "PixMarketOpcode"

-- ADAPTAR: nesse arquivo especifico rodando no processo do World1, deixa "world1".
-- No processo do World2, troca essa linha pra "world2".
local WORLD_NAME = "world3"

PixMarket = PixMarket or {}

local CATEGORY_ALL       = 0
local CATEGORY_HELMET    = 1
local CATEGORY_ARMOR     = 2
local CATEGORY_LEGS      = 3
local CATEGORY_BOOTS     = 4
local CATEGORY_WEAPON    = 5
local CATEGORY_SHIELD    = 6
local CATEGORY_RING      = 7
local CATEGORY_AMULET    = 8
local CATEGORY_CONTAINER = 9
local CATEGORY_OTHER     = 10 -- outros itens que nao equipam em slot
local CATEGORY_GOLDCOIN  = 11
local CATEGORY_RUNE      = 12

local STATUS_SOLD      = 1
local STATUS_CANCELLED = 2

local DAILY_LISTING_LIMIT = 3
local ROOKGARD_TOWN_ID = 11

local DAILY_LIMIT_WHITELIST = {
  -- ["Nome Do Personagem"] = true,
}

-- Unicos itens estacaveis liberados pra venda (moedas de gold)
local STACKABLE_WHITELIST = {
  [2148] = true, -- gold coin
  [2152] = true, -- platinum coin
  [2160] = true, -- crystal coin
}

-- Varinhas (vinculadas a personagem) NUNCA podem ser vendidas -
-- o novo dono nao consegue usar, entao bloqueia direto na listagem.
local WAND_BLACKLIST = {
  [28459] = true,
  [27732] = true, [27733] = true, [27734] = true,
  [27758] = true, [27759] = true, [27760] = true,
  [27738] = true, [27739] = true, [27740] = true,
  [27744] = true, [27745] = true, [27746] = true,
  [27735] = true, [27736] = true, [27737] = true,
  [27741] = true, [27742] = true, [27743] = true,
  [27747] = true, [27748] = true, [27749] = true,
}

-- Rune Pouches - runa devolvida pro vendedor (cancelar reserva/oferta)
-- SO pode voltar pra dentro de uma dessas, nunca solta na mochila normal.
local RUNE_POUCH_IDS = {
  [28896] = true,
  [28897] = true,
  [28898] = true,
  [28899] = true,
  [28900] = true,
  [28901] = true,
  [28902] = true,
  [28903] = true,
}

local RARITY_NAMES = {
  [ITEM_RARITY_NONE] = "None",
  [ITEM_RARITY_COMMON] = "Common",
  [ITEM_RARITY_RARE] = "Rare",
  [ITEM_RARITY_EPIC] = "Epic",
  [ITEM_RARITY_LEGENDARY] = "Legendary",
  [ITEM_RARITY_DIVINE] = "Divine",
}

local AttrNames = {
  [1] = "Attack", [12] = "Resistance", [14] = "Skill", [26] = "Crit Chance", [27] = "Crit Damage",
  [28] = "Mana Leech Chance", [29] = "Mana Leech Amount", [30] = "Life Leech Chance",
  [31] = "Life Leech Amount", [32] = "Bonus Coins", [33] = "Experience", [34] = "Increments",
  [35] = "Extra Defense", [36] = "Fire Attack", [37] = "Energy Attack", [38] = "Ice Attack",
  [39] = "Death Attack", [40] = "Earth Attack", [41] = "Holy Attack",
}

local ResistanceNames = {
  [1] = "Physical", [2] = "Energy", [4] = "Earth", [8] = "Fire", [16] = "Undefined",
  [32] = "Lifedrain", [64] = "Manadrain", [128] = "Healing", [256] = "Drown",
  [512] = "Ice", [1024] = "Holy", [2048] = "Death",
}

local SkillNames = {
  [0] = "Fist", [1] = "Club", [2] = "Sword", [3] = "Axe", [4] = "Distance",
  [5] = "Shield", [6] = "Fishing", [7] = "Magic Level", [8] = "Level",
}

local function attrName(id, attrType)
  if id == 12 and attrType then
    return (ResistanceNames[attrType] or ("Type " .. tostring(attrType))) .. " Resistance"
  end
  if id == 13 then
    return "Magic Level"
  end
  if id == 14 and attrType then
    return (SkillNames[attrType] or ("Skill " .. tostring(attrType))) .. " Skill"
  end
  return AttrNames[id] or ("Attribute #" .. tostring(id))
end

-- =========================================================
-- Le a quantidade de cargas de um item de forma robusta.
-- =========================================================
local function getItemCharges(item)
  local ok, charges = pcall(function() return item:getCharges() end)
  if ok and charges and charges > 0 then return charges end
  return nil
end

-- =========================================================
-- LOG DE AUDITORIA (txt legivel, um arquivo por dia)
-- Loga so acoes concretas: item reservado (saiu do inventario),
-- reserva cancelada, anuncio criado, anuncio cancelado, reserva
-- orfa devolvida no login e venda entregue ao comprador.
-- =========================================================
local AUDIT_LOG_DIR = "data/auditoria_logs/pix_market/" -- a pasta PRECISA existir

local function auditIp(ipNumber)
  local ok, s = pcall(Game.convertIpToString, ipNumber)
  return (ok and s) or "?"
end

local function auditPlayer(player)
  if not player then return "?" end
  local ip = "?"
  pcall(function() ip = auditIp(player:getIp()) end)
  local pos = player:getPosition()
  return string.format("%s (GUID %d, Conta %d, IP %s, Pos %d,%d,%d)",
    player:getName(), player:getGuid(), player:getAccountId(), ip, pos.x, pos.y, pos.z)
end

-- Jogador que pode estar offline: se estiver online usa os dados ao vivo,
-- senao le do banco (IP = ultimo login registrado).
local function auditPlayerByGuid(guid)
  if not guid or guid <= 0 then return "?" end
  local online = Player(guid)
  if online then return auditPlayer(online) end

  local r = db.storeQuery("SELECT name, account_id, lastip FROM players WHERE id = " .. guid)
  if r == false then return "GUID " .. guid .. " (nao encontrado neste mundo)" end
  local name = result.getString(r, "name")
  local accountId = result.getNumber(r, "account_id")
  local ip = auditIp(result.getNumber(r, "lastip"))
  result.free(r)
  return string.format("%s (GUID %d, Conta %d, IP ultimo login %s, offline)", name, guid, accountId, ip)
end

local function auditBRL(value)
  return (string.format("R$ %.2f", tonumber(value) or 0):gsub("%.", ","))
end

local function auditLog(action, fields)
  local ok, err = pcall(function()
    -- campos montados AQUI dentro do pcall: qualquer erro na montagem
    -- do log so imprime no console, nunca interrompe o sistema
    if type(fields) == "function" then
      fields = fields()
    end
    local line = string.format("[%s] [%s] %s", os.date("%d/%m/%Y %H:%M:%S"), WORLD_NAME, action)
    if fields and #fields > 0 then
      line = line .. " | " .. table.concat(fields, " | ")
    end
    local path = AUDIT_LOG_DIR .. os.date("%Y-%m-%d") .. ".txt"
    local file = io.open(path, "a")
    if not file then
      print("[PixMarketLog] ERRO: nao foi possivel abrir " .. path .. " - a pasta existe?")
      return
    end
    file:write(line .. "\n")
    file:close()
  end)
  if not ok then
    print("[PixMarketLog] " .. tostring(err))
  end
end

-- =========================================================
-- Categorizacao
-- =========================================================
local function getItemCategory(itemId)
  if STACKABLE_WHITELIST[itemId] then
    return CATEGORY_GOLDCOIN
  end

  local it = ItemType(itemId)
  if not it then return nil end

  -- FIX: container tem que ser checado ANTES do match de nome "rune".
  -- Sem isso, a Rune Pouch (que e um container) caia em CATEGORY_RUNE
  -- so por ter "rune" no nome, e isso quebrava duas coisas:
  --   1) o check de "container so pode vender vazio" era pulado;
  --   2) ao cancelar, o codigo tentava devolver a pouch como se fosse
  --      uma runa dentro de OUTRA rune pouch, em vez de devolver ela
  --      normal pro inventario/deposito.
  -- Runas de magia de verdade nunca sao containers, entao inverter a
  -- ordem aqui e seguro e nao muda a deteccao de runa normal.
  if it:isContainer() then
    return CATEGORY_CONTAINER
  end

  local itemName = string.lower(it:getName() or "")
  if string.find(itemName, "rune", 1, true) then
    return CATEGORY_RUNE
  end

  if it:getWeaponType() == WEAPON_SHIELD then
    return CATEGORY_SHIELD
  end

  local slot = it:getSlotPosition()
  if bit.band(slot, SLOTP_HEAD) ~= 0 then
    return CATEGORY_HELMET
  elseif bit.band(slot, SLOTP_ARMOR) ~= 0 then
    return CATEGORY_ARMOR
  elseif bit.band(slot, SLOTP_LEGS) ~= 0 then
    return CATEGORY_LEGS
  elseif bit.band(slot, SLOTP_FEET) ~= 0 then
    return CATEGORY_BOOTS
  elseif bit.band(slot, SLOTP_RING) ~= 0 then
    return CATEGORY_RING
  elseif bit.band(slot, SLOTP_NECKLACE) ~= 0 then
    return CATEGORY_AMULET
  elseif bit.band(slot, bit.bor(SLOTP_RIGHT, SLOTP_LEFT, SLOTP_TWO_HAND)) ~= 0 then
    return CATEGORY_WEAPON
  end

  return CATEGORY_OTHER
end

-- Descricao do item pro log: quantidade, nome, id, raridade, atributos, cargas
local function auditItem(item, itemCount)
  local ok, text = pcall(function()
    local attrs = {}
    local n = item:getRarityAttributeCount() or 0
    for i = 0, n - 1 do
      local attr = item:getRarityAttribute(i)
      if attr then
        local firstType = (attr.types and attr.types[1]) or nil
        attrs[#attrs + 1] = attrName(attr.id, firstType) .. " +" .. tostring(attr.value)
      end
    end

    local rarity = item:getRarity() or 0
    local desc = string.format("%dx %s (ID %d) | Raridade: %s",
      itemCount or item:getCount(), item:getName(), item:getId(), RARITY_NAMES[rarity] or tostring(rarity))
    if #attrs > 0 then
      desc = desc .. " | Atributos: [" .. table.concat(attrs, ", ") .. "]"
    end
    local charges = getItemCharges(item)
    if charges then
      desc = desc .. " | Cargas: " .. charges
    end
    return desc
  end)
  return ok and text or "?"
end

local function buildItemPreview(item, itemCount)
  local attributes = {}
  local count = item:getRarityAttributeCount()
  for i = 0, count - 1 do
    local attr = item:getRarityAttribute(i)
    if attr then
      local firstType = (attr.types and attr.types[1]) or nil
      table.insert(attributes, {
        id = attr.id, types = attr.types,
        name = attrName(attr.id, firstType), value = attr.value
      })
    end
  end

  local it = ItemType(item:getId())
  local charges = getItemCharges(item)

  return {
    itemId = item:getId(),
    clientId = it:getClientId(),
    name = item:getName(),
    itemCount = itemCount or 1,
    rarity = item:getRarity(),
    rarityName = RARITY_NAMES[item:getRarity()] or "?",
    attack = it:getAttack(),
    defense = it:getDefense(),
    armor = it:getArmor(),
    charges = charges,
    attributes = attributes
  }
end

-- =========================================================
-- Entrega segura: inventario -> depot.
-- =========================================================
local function giveItem(player, item)
  if not item then return false, nil end
  if player:addItemEx(item) == RETURNVALUE_NOERROR then
    return true, "inventory"
  end
  local town = player:getTown()
  if town then
    local depot = player:getDepotChest(town:getId(), true)
    if depot and depot:addItemEx(item) == RETURNVALUE_NOERROR then
      return true, "depot"
    end
  end
  return false, nil
end

-- =========================================================
-- Procura uma Rune Pouch com espaco livre no inventario do player
-- (checa slots equipados + containers ate 3 niveis de profundidade).
-- Validado contra o source: Container(uid) retorna nil se o item nao
-- for container (nao precisa checar isContainer() antes - esse metodo
-- nem existe em Item, so em ItemType). getEmptySlots() ja calcula o
-- espaco livre pronto.
-- =========================================================
local function findRunePouchWithSpace(player)
  local function searchInContainer(container, depth)
    if depth > 3 then return nil end
    local size = container:getSize()
    for i = 0, size - 1 do
      local item = container:getItem(i)
      if item then
        local itemId = item:getId()
        if RUNE_POUCH_IDS[itemId] then
          local pouch = Container(item.uid)
          if pouch and pouch:getEmptySlots() > 0 then
            return pouch
          end
        end
        local subContainer = Container(item.uid)
        if subContainer then
          local found = searchInContainer(subContainer, depth + 1)
          if found then return found end
        end
      end
    end
    return nil
  end

  for slot = CONST_SLOT_FIRST, CONST_SLOT_LAST do
    local item = player:getSlotItem(slot)
    if item then
      local itemId = item:getId()
      if RUNE_POUCH_IDS[itemId] then
        local pouch = Container(item.uid)
        if pouch and pouch:getEmptySlots() > 0 then
          return pouch
        end
      end
      local container = Container(item.uid)
      if container then
        local found = searchInContainer(container, 1)
        if found then return found end
      end
    end
  end

  return nil
end

-- =========================================================
-- Devolve uma runa pro vendedor SOMENTE dentro de uma Rune Pouch.
-- Nunca solta na mochila/inventario normal.
-- =========================================================
local function returnRuneToSeller(player, item)
  local pouch = findRunePouchWithSpace(player)
  if not pouch then
    return false, nil
  end
  if pouch:addItemEx(item) == RETURNVALUE_NOERROR then
    return true, "runepouch"
  end
  return false, nil
end

local function notifyDelivery(player, location, itemName)
  if location == "depot" then
    player:sendTextMessage(MESSAGE_INFO_DESCR, itemName .. " foi enviado pro seu deposito (inventario cheio).")
  elseif location == "runepouch" then
    player:sendTextMessage(MESSAGE_INFO_DESCR, itemName .. " foi devolvida direto pra sua Rune Pouch.")
  else
    player:sendTextMessage(MESSAGE_INFO_DESCR, "Voce recebeu " .. itemName .. " no seu inventario/backpack.")
  end
end

local function isSellerConnected(player)
  local checkResult = db.storeQuery(string.format(
    "SELECT 1 FROM myproject.mp_seller_tokens WHERE player_id = %d AND world = %s AND expires_at > NOW() LIMIT 1",
    player:getGuid(), db.escapeString(WORLD_NAME)
  ))
  if checkResult == false then
    return false
  end
  result.free(checkResult)
  return true
end

-- =========================================================
-- Processa a fila de entregas de itens comprados
-- =========================================================
function PixMarket.processPendingDeliveries()
  local resultId = db.storeQuery("SELECT id, buyer_id, item_id, item_count, attributes FROM pix_market_pending_delivery")
  if resultId == false then return end

  local delivered = {}
  local auditEntries = {}
  repeat
    local pendingId = result.getNumber(resultId, "id")
    local buyerId = result.getNumber(resultId, "buyer_id")
    local itemId = result.getNumber(resultId, "item_id")
    local itemCount = result.getNumber(resultId, "item_count")
    if not itemCount or itemCount <= 0 then itemCount = 1 end

    local player = Player(buyerId)
    if player then
      local item = Game.createItem(itemId, itemCount)
      if item then
        item:loadAttributes(resultId)
        local itemName = item:getName()
        -- descreve ANTES de entregar (moeda pode fundir com outra pilha)
        local itemDesc = auditItem(item, itemCount)
        local success, location = giveItem(player, item)
        if success then
          table.insert(delivered, pendingId)
          notifyDelivery(player, location, itemName)
          table.insert(auditEntries, {
            pendingId = pendingId, buyerId = buyerId, itemId = itemId,
            itemDesc = itemDesc, location = location,
          })
        else
          item:remove()
        end
      end
    end
  until not result.next(resultId)
  result.free(resultId)

  for _, id in ipairs(delivered) do
    db.query("DELETE FROM pix_market_pending_delivery WHERE id = " .. id)
  end

  -- LOG: a compra/pagamento acontece no PHP (webhook do Mercado Pago);
  -- aqui o server so enxerga a entrega. Vendedor e valor vem da venda
  -- mais recente desse item pra esse comprador no pix_market_history.
  for _, e in ipairs(auditEntries) do
   pcall(function() -- log isolado: erro aqui nunca afeta a entrega (ja feita acima)
    local fields = {
      "Comprador: " .. auditPlayerByGuid(e.buyerId),
      "Item: " .. e.itemDesc,
    }

    local sale = db.storeQuery(string.format(
      "SELECT seller_id, price_brl, finished_at FROM pix_market_history WHERE buyer_id = %d AND item_id = %d AND status = %d ORDER BY finished_at DESC LIMIT 1",
      e.buyerId, e.itemId, STATUS_SOLD
    ))
    if sale ~= false then
      local sellerId = result.getNumber(sale, "seller_id")
      local price = tonumber(result.getString(sale, "price_brl")) or 0
      local finishedAt = result.getNumber(sale, "finished_at")
      result.free(sale)
      table.insert(fields, "Vendedor: " .. auditPlayerByGuid(sellerId))
      table.insert(fields, "Valor: " .. auditBRL(price))
      if finishedAt and finishedAt > 0 then
        table.insert(fields, "Venda registrada em: " .. os.date("%d/%m/%Y %H:%M:%S", finishedAt))
      end
    else
      table.insert(fields, "Venda correspondente NAO encontrada no pix_market_history")
    end

    table.insert(fields, "Entrega #" .. e.pendingId)
    table.insert(fields, "Entregue em: " .. tostring(e.location))
    auditLog("VENDA ENTREGUE AO COMPRADOR", fields)
   end)
  end
end

local PendingSessions = {}

-- =========================================================
-- RESERVE (drop item -> instantly removed from inventory)
-- =========================================================
function PixMarket.reserveItem(player, item)
  if not item or not player then
    return false, "Item invalido."
  end

  -- SEGURANCA: o "item" que chega aqui foi resolvido a partir de uma Position
  -- que o CLIENT manda no pacote do opcode - ou seja, nao da pra confiar que
  -- esse item esta na posse do player so porque o client mandou a posicao dele.
  -- getTopParent() sobe toda a cadeia de containers ate o dono final do item:
  -- equipado ou dentro de uma backpack que o player carrega -> topParent = player.
  -- No chao, dentro de casa de outro player, depot alheio, bp de outra pessoa
  -- etc -> topParent NUNCA vai ser esse player. Isso fecha o exploit de vender
  -- item de qualquer lugar do mapa mandando uma position arbitraria.
  if item:getTopParent() ~= player then
    return false, "Voce so pode anunciar itens que estao no seu inventario ou mochila."
  end

  local town = player:getTown()
  if town and town:getId() == ROOKGARD_TOWN_ID then
    return false, "Jogadores em Rookgard nao podem usar o PIX Market."
  end

  if not isSellerConnected(player) then
    return false, "NOT_CONNECTED"
  end

  if PendingSessions[player:getId()] then
    return false, "Voce ja tem um item reservado. Cancele ou anuncie ele primeiro."
  end

  local it = ItemType(item:getId())
  local itemId = item:getId()

  if WAND_BLACKLIST[itemId] then
    return false, "Varinhas nao podem ser vendidas no PIX Market."
  end

  if it:isStackable() then
    if not STACKABLE_WHITELIST[itemId] then
      return false, "Apenas moedas de gold/platinum/crystal podem ser vendidas como itens estacaveis."
    end
  end

  local category = getItemCategory(itemId)
  if not category then
    return false, "Este tipo de item nao pode ser vendido no PIX Market."
  end

  -- Container so pode ser vendido VAZIO.
  if category == CATEGORY_CONTAINER then
    local container = Container(item.uid)
    if not container then
      return false, "Erro ao verificar o conteudo do container. Tente novamente."
    end

    local holdingCount = container:getItemHoldingCount()
    if holdingCount > 0 then
      return false, "Voce so pode vender containers vazios. Esvazie a mochila antes de anunciar."
    end
  end

  -- Pra itens estacaveis, pega a quantidade real que o player arrastou.
  -- Pra tudo mais (nao-estacavel), sempre 1.
  local itemCount = it:isStackable() and item:getCount() or 1

  local preview = buildItemPreview(item, itemCount)
  local itemDesc = auditItem(item, itemCount)
  local attributesBlob = item:getAttributes()
  local itemName = item:getName()
  local rarity = item:getRarity()

  if not item:remove(itemCount) then
    return false, "Nao foi possivel remover o item do seu inventario."
  end

  db.query(string.format(
    "INSERT INTO pix_market_pending (seller_id, item_id, item_count, item_name, rarity, category, attributes, created_at) VALUES (%d, %d, %d, %s, %d, %d, %s, %d)",
    player:getGuid(), itemId, itemCount, db.escapeString(itemName), rarity, category, attributesBlob, os.time()
  ))

  local r = db.storeQuery("SELECT LAST_INSERT_ID() AS pid")
  local pendingId = r and result.getNumber(r, "pid") or nil
  if r then result.free(r) end

  if not pendingId then
    return false, "Falha ao reservar o item."
  end

  PendingSessions[player:getId()] = pendingId

  auditLog("ITEM RESERVADO (saiu do inventario)", function() return {
    "Vendedor: " .. auditPlayer(player),
    "Item: " .. itemDesc,
    "Reserva #" .. pendingId,
  } end)

  return true, preview
end

function PixMarket.cancelReserve(player)
  local pendingId = PendingSessions[player:getId()]
  if not pendingId then return false, "Voce nao tem item reservado." end

  local resultId = db.storeQuery("SELECT item_id, item_count, item_name, category, attributes FROM pix_market_pending WHERE id = " .. pendingId .. " AND seller_id = " .. player:getGuid())
  if resultId == false then
    PendingSessions[player:getId()] = nil
    return false, "Reserva nao encontrada."
  end

  local itemId = result.getNumber(resultId, "item_id")
  local itemCount = result.getNumber(resultId, "item_count")
  if not itemCount or itemCount <= 0 then itemCount = 1 end
  local itemName = result.getString(resultId, "item_name")
  local category = result.getNumber(resultId, "category")
  local item = Game.createItem(itemId, itemCount)
  if not item then
    result.free(resultId)
    return false, "Falha ao recriar o item."
  end
  item:loadAttributes(resultId)
  result.free(resultId)
  local itemDesc = auditItem(item, itemCount)

  local delivered, location
  if category == CATEGORY_RUNE then
    delivered, location = returnRuneToSeller(player, item)
    if not delivered then
      item:remove()
      return false, "Voce precisa ter uma Rune Pouch com espaco livre pra receber essa runa de volta."
    end
  else
    delivered, location = giveItem(player, item)
    if not delivered then
      item:remove()
      return false, "Voce nao tem espaco livre (inventario ou deposito) pra receber o item de volta."
    end
  end

  db.query("DELETE FROM pix_market_pending WHERE id = " .. pendingId)
  PendingSessions[player:getId()] = nil
  notifyDelivery(player, location, itemName)

  auditLog("RESERVA CANCELADA (item devolvido)", function() return {
    "Vendedor: " .. auditPlayer(player),
    "Item: " .. itemDesc,
    "Reserva #" .. pendingId,
    "Devolvido em: " .. tostring(location),
  } end)

  return true
end

local function getDailyListingCount(player)
  local today = os.date("%Y-%m-%d")
  local resultId = db.storeQuery(string.format(
    "SELECT count FROM pix_market_daily_listings WHERE seller_id = %d AND listing_date = %s",
    player:getGuid(), db.escapeString(today)
  ))
  if resultId == false then
    return 0
  end
  local count = result.getNumber(resultId, "count")
  result.free(resultId)
  return count
end

local function incrementDailyListingCount(player)
  local today = os.date("%Y-%m-%d")
  db.query(string.format(
    "INSERT INTO pix_market_daily_listings (seller_id, listing_date, count) VALUES (%d, %s, 1) ON DUPLICATE KEY UPDATE count = count + 1",
    player:getGuid(), db.escapeString(today)
  ))
end

-- Opcao "anonymous" removida: todo anuncio agora sempre mostra o nome
-- real do vendedor (is_anonymous sempre gravado como 0).
function PixMarket.confirmOffer(player, priceBRL)
  local pendingId = PendingSessions[player:getId()]
  if not pendingId then return false, "Voce nao tem item reservado." end

  if not DAILY_LIMIT_WHITELIST[player:getName()] then
    if getDailyListingCount(player) >= DAILY_LISTING_LIMIT then
      return false, "Voce ja anunciou " .. DAILY_LISTING_LIMIT .. " itens hoje. O limite libera a meia-noite."
    end
  end

  priceBRL = tonumber(priceBRL) or 0
  if priceBRL < 1 then return false, "O preco minimo e R$1,00." end
  if priceBRL > 50000.99 then return false, "Preco muito alto." end

  local checkResult = db.storeQuery("SELECT id, item_id, item_count, attributes FROM pix_market_pending WHERE id = " .. pendingId .. " AND seller_id = " .. player:getGuid())
  if checkResult == false then
    PendingSessions[player:getId()] = nil
    return false, "Reserva nao encontrada."
  end

  -- so pro log: recria o item temporariamente pra descrever raridade/atributos
  local itemDesc = "?"
  local pendingItemId = result.getNumber(checkResult, "item_id")
  local pendingCount = result.getNumber(checkResult, "item_count")
  if not pendingCount or pendingCount <= 0 then pendingCount = 1 end
  pcall(function()
    local tmpItem = Game.createItem(pendingItemId, pendingCount)
    if tmpItem then
      tmpItem:loadAttributes(checkResult)
      itemDesc = auditItem(tmpItem, pendingCount)
      tmpItem:remove()
    end
  end)
  result.free(checkResult)

  db.query(string.format(
    "INSERT INTO pix_market_offers (seller_id, seller_name, item_id, item_count, item_name, rarity, category, price_brl, is_anonymous, attributes, status, created_at) " ..
    "SELECT seller_id, %s, item_id, item_count, item_name, rarity, category, %.2f, 0, attributes, 'active', %d FROM pix_market_pending WHERE id = %d AND seller_id = %d",
    db.escapeString(player:getName()), priceBRL, os.time(), pendingId, player:getGuid()
  ))

  local offerId = nil
  local lastId = db.storeQuery("SELECT LAST_INSERT_ID() AS oid")
  if lastId ~= false then
    offerId = result.getNumber(lastId, "oid")
    result.free(lastId)
  end

  db.query("DELETE FROM pix_market_pending WHERE id = " .. pendingId)
  PendingSessions[player:getId()] = nil

  if not DAILY_LIMIT_WHITELIST[player:getName()] then
    incrementDailyListingCount(player)
  end

  auditLog("ANUNCIO CRIADO", function() return {
    "Vendedor: " .. auditPlayer(player),
    "Item: " .. itemDesc,
    "Preco: " .. auditBRL(priceBRL),
    "Anuncio #" .. tostring(offerId or "?"),
    "Reserva #" .. pendingId,
  } end)

  return true
end

local function returnPendingIfAny(player)
  if PendingSessions[player:getId()] then
    PixMarket.cancelReserve(player)
  end
end

local function recoverOrphanedPending(player)
  local resultId = db.storeQuery("SELECT id, item_id, item_count, item_name, category, attributes FROM pix_market_pending WHERE seller_id = " .. player:getGuid())
  if resultId == false then return end

  local toDelete = {}
  repeat
    local pendingId = result.getNumber(resultId, "id")
    local itemId = result.getNumber(resultId, "item_id")
    local itemCount = result.getNumber(resultId, "item_count")
    if not itemCount or itemCount <= 0 then itemCount = 1 end
    local itemName = result.getString(resultId, "item_name")
    local category = result.getNumber(resultId, "category")
    local item = Game.createItem(itemId, itemCount)
    if item then
      item:loadAttributes(resultId)
      local itemDesc = auditItem(item, itemCount)

      local delivered, location
      if category == CATEGORY_RUNE then
        delivered, location = returnRuneToSeller(player, item)
      else
        delivered, location = giveItem(player, item)
      end

      if delivered then
        table.insert(toDelete, pendingId)
        notifyDelivery(player, location, itemName)
        auditLog("RESERVA ORFA DEVOLVIDA NO LOGIN", function() return {
          "Vendedor: " .. auditPlayer(player),
          "Item: " .. itemDesc,
          "Reserva #" .. pendingId,
          "Devolvido em: " .. tostring(location),
        } end)
      else
        item:remove()
      end
    end
  until not result.next(resultId)
  result.free(resultId)

  for _, id in ipairs(toDelete) do
    db.query("DELETE FROM pix_market_pending WHERE id = " .. id)
  end
end

function PixMarket.listOffers(category)
  local query = "SELECT id, seller_name, item_id, item_count, item_name, rarity, category, price_brl, attributes FROM pix_market_offers WHERE status = 'active'"
  if category and category ~= CATEGORY_ALL then
    query = query .. " AND category = " .. category .. " ORDER BY created_at DESC LIMIT 200"
  else
    query = query .. " ORDER BY item_name ASC LIMIT 200"
  end

  local resultId = db.storeQuery(query)
  local offers = {}
  if resultId ~= false then
    repeat
      local itemId = result.getNumber(resultId, "item_id")
      local itemCount = result.getNumber(resultId, "item_count")

      local item = Game.createItem(itemId, 1)
      local charges = nil
      if item then
        item:loadAttributes(resultId)
        charges = getItemCharges(item)
        item:remove()
      end

      table.insert(offers, {
        id = result.getNumber(resultId, "id"),
        sellerName = result.getString(resultId, "seller_name"),
        itemId = itemId,
        itemCount = itemCount,
        clientId = ItemType(itemId):getClientId(),
        itemName = result.getString(resultId, "item_name"),
        rarity = result.getNumber(resultId, "rarity"),
        category = result.getNumber(resultId, "category"),
        price = tonumber(result.getString(resultId, "price_brl")) or 0,
        charges = charges,
      })
    until not result.next(resultId)
    result.free(resultId)
  end
  return offers
end

function PixMarket.myOffers(player)
  local resultId = db.storeQuery("SELECT id, item_id, item_count, item_name, rarity, category, price_brl, status, attributes FROM pix_market_offers WHERE seller_id = " .. player:getGuid() .. " AND status IN ('active','reserved') ORDER BY created_at DESC")
  local offers = {}
  if resultId ~= false then
    repeat
      local itemId = result.getNumber(resultId, "item_id")
      local itemCount = result.getNumber(resultId, "item_count")

      local item = Game.createItem(itemId, 1)
      local charges = nil
      if item then
        item:loadAttributes(resultId)
        charges = getItemCharges(item)
        item:remove()
      end

      table.insert(offers, {
        id = result.getNumber(resultId, "id"),
        itemId = itemId,
        itemCount = itemCount,
        clientId = ItemType(itemId):getClientId(),
        itemName = result.getString(resultId, "item_name"),
        rarity = result.getNumber(resultId, "rarity"),
        category = result.getNumber(resultId, "category"),
        price = tonumber(result.getString(resultId, "price_brl")) or 0,
        reserved = result.getString(resultId, "status") == "reserved",
        charges = charges,
      })
    until not result.next(resultId)
    result.free(resultId)
  end
  return offers
end

function PixMarket.myHistory(player)
  local resultId = db.storeQuery("SELECT item_id, item_count, item_name, rarity, price_brl, status, finished_at FROM pix_market_history WHERE seller_id = " .. player:getGuid() .. " ORDER BY finished_at DESC LIMIT 100")
  local history = {}
  if resultId ~= false then
    repeat
      local itemId = result.getNumber(resultId, "item_id")
      table.insert(history, {
        itemId = itemId,
        itemCount = result.getNumber(resultId, "item_count"),
        clientId = ItemType(itemId):getClientId(),
        itemName = result.getString(resultId, "item_name"),
        rarity = result.getNumber(resultId, "rarity"),
        price = tonumber(result.getString(resultId, "price_brl")) or 0,
        status = result.getNumber(resultId, "status"),
        finishedAt = result.getNumber(resultId, "finished_at"),
      })
    until not result.next(resultId)
    result.free(resultId)
  end
  return history
end

-- Historico de COMPRAS - pro comprador ver o que ele comprou
function PixMarket.myPurchases(player)
  local resultId = db.storeQuery("SELECT item_id, item_count, item_name, rarity, price_brl, seller_name, finished_at FROM pix_market_history WHERE buyer_id = " .. player:getGuid() .. " AND status = 1 ORDER BY finished_at DESC LIMIT 100")
  local purchases = {}
  if resultId ~= false then
    repeat
      local itemId = result.getNumber(resultId, "item_id")
      table.insert(purchases, {
        itemId = itemId,
        itemCount = result.getNumber(resultId, "item_count"),
        clientId = ItemType(itemId):getClientId(),
        itemName = result.getString(resultId, "item_name"),
        rarity = result.getNumber(resultId, "rarity"),
        price = tonumber(result.getString(resultId, "price_brl")) or 0,
        sellerName = result.getString(resultId, "seller_name"),
      })
    until not result.next(resultId)
    result.free(resultId)
  end
  return purchases
end

function PixMarket.myPayments(player)
  local query = string.format([[
    SELECT p.amount, p.application_fee, p.mp_fee, p.net_seller_amount, p.updated_at, o.item_name, o.rarity
    FROM pix_market_payments p
    JOIN pix_market_offers o ON o.id = p.offer_id
    WHERE o.seller_id = %d AND p.status = 'approved'
    ORDER BY p.updated_at DESC
    LIMIT 100
  ]], player:getGuid())

  local resultId = db.storeQuery(query)
  local payments = {}
  if resultId ~= false then
    repeat
      table.insert(payments, {
        itemName = result.getString(resultId, "item_name"),
        rarity = result.getNumber(resultId, "rarity"),
        amount = tonumber(result.getString(resultId, "amount")) or 0,
        applicationFee = tonumber(result.getString(resultId, "application_fee")) or 0,
        mpFee = tonumber(result.getString(resultId, "mp_fee")) or 0,
        netAmount = tonumber(result.getString(resultId, "net_seller_amount")) or 0,
        updatedAt = result.getString(resultId, "updated_at"),
      })
    until not result.next(resultId)
    result.free(resultId)
  end
  return payments
end

function PixMarket.getOfferPreview(offerId)
  local resultId = db.storeQuery("SELECT item_id, item_count, attributes FROM pix_market_offers WHERE id = " .. offerId .. " AND status = 'active'")
  if resultId == false then return nil end

  local itemId = result.getNumber(resultId, "item_id")
  local itemCount = result.getNumber(resultId, "item_count")
  if not itemCount or itemCount <= 0 then itemCount = 1 end
  local item = Game.createItem(itemId, itemCount)
  if not item then
    result.free(resultId)
    return nil
  end
  item:loadAttributes(resultId)
  result.free(resultId)

  local preview = buildItemPreview(item, itemCount)
  item:remove()
  return preview
end

function PixMarket.cancelOffer(player, offerId)
  local resultId = db.storeQuery("SELECT * FROM pix_market_offers WHERE id = " .. offerId)
  if resultId == false then
    return false, "Este anuncio nao existe mais."
  end

  local sellerId = result.getNumber(resultId, "seller_id")
  local status = result.getString(resultId, "status")
  if sellerId ~= player:getGuid() then
    result.free(resultId)
    return false, "Este anuncio nao pertence a voce."
  end
  if status ~= "active" then
    result.free(resultId)
    return false, "Este item ja tem uma compra em andamento, nao pode cancelar agora."
  end

  local sellerName = result.getString(resultId, "seller_name")
  local itemId = result.getNumber(resultId, "item_id")
  local itemCount = result.getNumber(resultId, "item_count")
  if not itemCount or itemCount <= 0 then itemCount = 1 end
  local itemName = result.getString(resultId, "item_name")
  local rarity = result.getNumber(resultId, "rarity")
  local category = result.getNumber(resultId, "category")
  local price = tonumber(result.getString(resultId, "price_brl")) or 0

  local item = Game.createItem(itemId, itemCount)
  if not item then
    result.free(resultId)
    return false, "Falha ao recriar o item."
  end
  item:loadAttributes(resultId)
  result.free(resultId)
  local itemDesc = auditItem(item, itemCount)

  local delivered, location
  if category == CATEGORY_RUNE then
    delivered, location = returnRuneToSeller(player, item)
    if not delivered then
      item:remove()
      return false, "Voce precisa ter uma Rune Pouch com espaco livre pra receber essa runa de volta."
    end
  else
    delivered, location = giveItem(player, item)
    if not delivered then
      item:remove()
      return false, "Voce nao tem espaco livre (inventario ou deposito) pra receber o item de volta."
    end
  end

  db.query("DELETE FROM pix_market_offers WHERE id = " .. offerId)

  db.query(string.format(
    "INSERT INTO pix_market_history (seller_id, seller_name, buyer_id, buyer_name, item_id, item_count, item_name, rarity, price_brl, status, finished_at) VALUES (%d, %s, NULL, NULL, %d, %d, %s, %d, %.2f, %d, %d)",
    sellerId, db.escapeString(sellerName), itemId, itemCount, db.escapeString(itemName), rarity, price, STATUS_CANCELLED, os.time()
  ))

  notifyDelivery(player, location, itemName)

  auditLog("ANUNCIO CANCELADO (item devolvido)", function() return {
    "Vendedor: " .. auditPlayer(player),
    "Item: " .. itemDesc,
    "Preco anunciado: " .. auditBRL(price),
    "Anuncio #" .. offerId,
    "Devolvido em: " .. tostring(location),
  } end)

  return true
end

local function sendPacket(player, action, data)
  player:sendExtendedOpcode(OPCODE, json.encode({ action = action, data = data or {} }))
end

local function sendState(player, category)
  sendPacket(player, "marketState", {
    category = category or CATEGORY_ALL,
    offers = PixMarket.listOffers(category or CATEGORY_ALL)
  })
end

local extendedOpcodeEvent = CreatureEvent(MODULE_NAME)
function extendedOpcodeEvent.onExtendedOpcode(player, opcode, buffer)
  if opcode ~= OPCODE then return end
  local ok, packet = pcall(json.decode, buffer)
  if not ok or not packet or not packet.action then return end

  local action = packet.action
  local data = packet.data or {}

  if action == "marketFilter" then
    sendState(player, tonumber(data.category) or CATEGORY_ALL)

  elseif action == "marketPreview" then
    local offerId = tonumber(data.offerId)
    if not offerId then return end
    local preview = PixMarket.getOfferPreview(offerId)
    if preview then
      sendPacket(player, "marketPreview", { offerId = offerId, preview = preview })
    end

  elseif action == "marketCancel" then
    local offerId = tonumber(data.offerId)
    if not offerId then return end
    local ok2, err = PixMarket.cancelOffer(player, offerId)
    if not ok2 then
      sendPacket(player, "marketError", { message = err })
    end
    sendPacket(player, "marketMyOffers", { offers = PixMarket.myOffers(player) })

  elseif action == "marketMyOffers" then
    sendPacket(player, "marketMyOffers", { offers = PixMarket.myOffers(player) })

  elseif action == "marketHistory" then
    sendPacket(player, "marketHistory", { history = PixMarket.myHistory(player) })

  elseif action == "marketMyPurchases" then
    sendPacket(player, "marketMyPurchases", { purchases = PixMarket.myPurchases(player) })

  elseif action == "marketMyPayments" then
    sendPacket(player, "marketMyPayments", { payments = PixMarket.myPayments(player) })

  elseif action == "marketReserveItem" then
    if not data.position or not data.position.x then return end
    local item = player:getItemFromPosition(Position(data.position.x, data.position.y, data.position.z))
    local ok2, previewOrErr = PixMarket.reserveItem(player, item)
    if ok2 then
      sendPacket(player, "marketReserveResult", { success = true, preview = previewOrErr })
    elseif previewOrErr == "NOT_CONNECTED" then
      sendPacket(player, "marketReserveResult", { success = false, notConnected = true })
    else
      sendPacket(player, "marketReserveResult", { success = false, message = previewOrErr })
    end

  elseif action == "marketCancelReserve" then
    local ok2, err = PixMarket.cancelReserve(player)
    sendPacket(player, "marketCancelResult", { success = ok2, message = err })

  elseif action == "marketConfirmOffer" then
    local ok2, err = PixMarket.confirmOffer(player, data.price)
    sendPacket(player, "marketConfirmResult", { success = ok2, message = err })
    if ok2 then
      sendPacket(player, "marketMyOffers", { offers = PixMarket.myOffers(player) })
    end

  elseif action == "marketClose" then
    returnPendingIfAny(player)
  end
end
extendedOpcodeEvent:register()

local loginEvent = CreatureEvent(MODULE_NAME .. "_login")
function loginEvent.onLogin(player)
  player:registerEvent(MODULE_NAME)
  player:registerEvent(MODULE_NAME .. "_logout")
  recoverOrphanedPending(player)
  PixMarket.processPendingDeliveries()
  sendPacket(player, "marketWorldInfo", { world = WORLD_NAME })
  return true
end
loginEvent:register()

local logoutEvent = CreatureEvent(MODULE_NAME .. "_logout")
function logoutEvent.onLogout(player)
  returnPendingIfAny(player)
  return true
end
logoutEvent:register()

local deliveryCheckEvent = GlobalEvent("PixMarketDeliveryCheck")
function deliveryCheckEvent.onThink(interval)
  PixMarket.processPendingDeliveries()
  return true
end
deliveryCheckEvent:interval(15000)
deliveryCheckEvent:register()