local OPCODE = 126
local MODULE_NAME = "RarityMarketOpcode"

RarityMarket = RarityMarket or {}

local CATEGORY_ALL    = 0
local CATEGORY_HELMET = 1
local CATEGORY_ARMOR  = 2
local CATEGORY_LEGS   = 3
local CATEGORY_BOOTS  = 4
local CATEGORY_WEAPON = 5
local CATEGORY_SHIELD = 6

local STATUS_SOLD      = 1
local STATUS_CANCELLED = 2

-- Towns without a depot. Player 34home town == this -> NEVER attempt depot delivery.
local NO_DEPOT_TOWN_ID = 11

local RARITY_NAMES = {
  [ITEM_RARITY_NONE] = "None",
  [ITEM_RARITY_COMMON] = "Common",
  [ITEM_RARITY_RARE] = "Rare",
  [ITEM_RARITY_EPIC] = "Epic",
  [ITEM_RARITY_LEGENDARY] = "Legendary",
  [ITEM_RARITY_DIVINE] = "Divine",
}

local AttrNames = {
  [12] = "Resistance",
  [14] = "Skill",
  [26] = "Crit Chance",
  [27] = "Crit Damage",
  [28] = "Mana Leech Chance",
  [29] = "Mana Leech Amount",
  [30] = "Life Leech Chance",
  [31] = "Life Leech Amount",
  [32] = "Bonus Coins",
  [33] = "Experience",
  [34] = "Increments",
  [35] = "Extra Defense",
  [36] = "Fire Attack",
  [37] = "Energy Attack",
  [38] = "Ice Attack",
  [39] = "Death Attack",
  [40] = "Earth Attack",
  [41] = "Holy Attack",
}

local ResistanceNames = {
  [1] = "Physical", [2] = "Energy", [4] = "Earth", [8] = "Fire",
  [16] = "Undefined", [32] = "Lifedrain", [64] = "Manadrain", [128] = "Healing",
  [256] = "Drown", [512] = "Ice", [1024] = "Holy", [2048] = "Death",
}

local SkillNames = {
  [0] = "Fist", [1] = "Club", [2] = "Sword", [3] = "Axe", [4] = "Distance",
  [5] = "Shield", [6] = "Fishing", [7] = "Magic Level", [8] = "Level",
}

local function attrName(id, attrType)
  if id == 12 and attrType then
    return (ResistanceNames[attrType] or ("Type " .. tostring(attrType))) .. " Resistance"
  end
  if id == 14 and attrType then
    return (SkillNames[attrType] or ("Skill " .. tostring(attrType))) .. " Skill"
  end
  return AttrNames[id] or ("Attribute #" .. tostring(id))
end

local function getItemCategory(itemId)
  local it = ItemType(itemId)
  if not it then return nil end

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
  elseif bit.band(slot, bit.bor(SLOTP_RIGHT, SLOTP_LEFT, SLOTP_TWO_HAND)) ~= 0 then
    return CATEGORY_WEAPON
  end
  return nil
end

local function buildItemPreview(item)
  local attributes = {}
  local count = item:getRarityAttributeCount()
  for i = 0, count - 1 do
    local attr = item:getRarityAttribute(i)
    if attr then
      local firstType = (attr.types and attr.types[1]) or nil
      table.insert(attributes, {
        id = attr.id,
        types = attr.types,
        name = attrName(attr.id, firstType),
        value = attr.value
      })
    end
  end

  local it = ItemType(item:getId())
  return {
    itemId = item:getId(),
    clientId = it:getClientId(),
    name = item:getName(),
    rarity = item:getRarity(),
    rarityName = RARITY_NAMES[item:getRarity()] or "?",
    attack = it:getAttack(),
    defense = it:getDefense(),
    armor = it:getArmor(),
    attributes = attributes
  }
end

-- =========================================================
-- Checa se a home town do player tem depot.
-- =========================================================
local function playerHasDepot(player)
  local town = player:getTown()
  if not town then return false end
  return town:getId() ~= NO_DEPOT_TOWN_ID
end

-- =========================================================
-- Mensagem de erro correta dependendo se a town tem depot ou não.
-- =========================================================
local function noSpaceMessage(player)
  if not playerHasDepot(player) then
    return "You do not have enough free capacity or space in your backpack/inventory to receive the item. Your town has no depot, so make room before trying again."
  end
  return "You do not have enough free space (inventory or depot) to receive the item."
end

-- =========================================================
-- Safe delivery: inventory -> depot (se a town tiver depot).
-- Se a home town do player não tem depot (NO_DEPOT_TOWN_ID),
-- NUNCA tenta depot -- só inventário/BP, senão o item some.
-- Returns: success (bool), location ("inventory" | "depot" | nil)
-- =========================================================
local function giveItemSafe(player, item)
  if not item then return false, nil end
  if player:addItemEx(item, false) == RETURNVALUE_NOERROR then
    return true, "inventory"
  end

  if not playerHasDepot(player) then
    -- Town sem depot: não tenta getDepotChest, senão o item vai pro limbo.
    return false, nil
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

local function notifyDelivery(player, location, itemName)
  if location == "depot" then
    player:sendTextMessage(MESSAGE_INFO_DESCR, "Your inventory was full, so " .. itemName .. " was sent to your depot instead.")
  end
end

local PendingSessions = {}

-- =========================================================
-- RESERVE (drop item -> instantly removed from inventory)
-- =========================================================
function RarityMarket.reserveItem(player, item)
  if not item or not player then
    return false, "Invalid item."
  end

  -- SEGURANCA: mesmo exploit do PIX Market - o "item" aqui vem de uma Position
  -- mandada pelo CLIENT no pacote, entao nao da pra confiar que ele esta com o
  -- player so porque o client mandou essa posicao. getTopParent() sobe a cadeia
  -- de containers ate o dono final: equipado ou dentro de bp que o player carrega
  -- -> topParent = player. Chao, casa de outro, depot alheio, bp de outra pessoa
  -- -> nunca vai ser esse player. Fecha o exploit de listar item de qualquer
  -- lugar do mapa mandando uma position arbitraria.
  if item:getTopParent() ~= player then
    return false, "You can only list items that are in your inventory or backpack."
  end

  if PendingSessions[player:getId()] then
    return false, "You already have a reserved item. Cancel or list it first."
  end

  if item:getRarity() == ITEM_RARITY_NONE then
    return false, "This item does not have rarity."
  end

  local category = getItemCategory(item:getId())
  if not category then
    return false, "This type of item cannot be sold on the rarity market."
  end

  local preview = buildItemPreview(item)
  local attributesBlob = item:getAttributes()
  local itemId = item:getId()
  local itemName = item:getName()
  local rarity = item:getRarity()

  if not item:remove(1) then
    return false, "Could not remove the item from your inventory."
  end

  db.query(string.format(
    "INSERT INTO rarity_market_pending (seller_id, item_id, item_name, rarity, category, attributes, created_at) VALUES (%d, %d, %s, %d, %d, %s, %d)",
    player:getGuid(), itemId, db.escapeString(itemName), rarity, category, attributesBlob, os.time()
  ))

  local r = db.storeQuery("SELECT LAST_INSERT_ID() AS pid")
  local pendingId = r and result.getNumber(r, "pid") or nil
  if r then result.free(r) end

  if not pendingId then
    return false, "Failed to reserve the item."
  end

  PendingSessions[player:getId()] = pendingId
  return true, preview
end

-- =========================================================
-- CANCEL RESERVATION (give the item back)
-- =========================================================
function RarityMarket.cancelReserve(player)
  local pendingId = PendingSessions[player:getId()]
  if not pendingId then
    return false, "You have no reserved item."
  end

  local resultId = db.storeQuery("SELECT item_id, item_name, attributes FROM rarity_market_pending WHERE id = " .. pendingId .. " AND seller_id = " .. player:getGuid())
  if resultId == false then
    PendingSessions[player:getId()] = nil
    return false, "Reservation not found."
  end

  local itemId = result.getNumber(resultId, "item_id")
  local itemName = result.getString(resultId, "item_name")
  local item = Game.createItem(itemId, 1)
  if not item then
    result.free(resultId)
    return false, "Failed to recreate the item."
  end
  item:loadAttributes(resultId)
  result.free(resultId)

  local delivered, location = giveItemSafe(player, item)
  if not delivered then
    item:remove()
    return false, noSpaceMessage(player)
  end

  db.query("DELETE FROM rarity_market_pending WHERE id = " .. pendingId)
  PendingSessions[player:getId()] = nil
  notifyDelivery(player, location, itemName)
  return true
end

-- =========================================================
-- CONFIRM OFFER (moves the reserved row into the offers table)
-- =========================================================
function RarityMarket.confirmOffer(player, price, anonymous)
  local pendingId = PendingSessions[player:getId()]
  if not pendingId then
    return false, "You have no reserved item."
  end

  price = tonumber(price) or 0
  if price <= 0 then
    return false, "Invalid price."
  end
  if price > 999999999999 then
    return false, "Price is too high."
  end

  local checkResult = db.storeQuery("SELECT id FROM rarity_market_pending WHERE id = " .. pendingId .. " AND seller_id = " .. player:getGuid())
  if checkResult == false then
    PendingSessions[player:getId()] = nil
    return false, "Reservation not found."
  end
  result.free(checkResult)

  db.query(string.format(
    "INSERT INTO rarity_market_offers (seller_id, seller_name, item_id, item_name, rarity, category, price, is_anonymous, attributes, created_at) " ..
    "SELECT seller_id, %s, item_id, item_name, rarity, category, %d, %d, attributes, %d FROM rarity_market_pending WHERE id = %d AND seller_id = %d",
    db.escapeString(player:getName()), price, anonymous and 1 or 0, os.time(), pendingId, player:getGuid()
  ))

  db.query("DELETE FROM rarity_market_pending WHERE id = " .. pendingId)
  PendingSessions[player:getId()] = nil
  return true
end

local function returnPendingIfAny(player)
  if PendingSessions[player:getId()] then
    RarityMarket.cancelReserve(player)
  end
end

local function recoverOrphanedPending(player)
  local resultId = db.storeQuery("SELECT id, item_id, item_name, attributes FROM rarity_market_pending WHERE seller_id = " .. player:getGuid())
  if resultId == false then return end

  local toDelete = {}
  repeat
    local pendingId = result.getNumber(resultId, "id")
    local itemId = result.getNumber(resultId, "item_id")
    local itemName = result.getString(resultId, "item_name")
    local item = Game.createItem(itemId, 1)
    if item then
      item:loadAttributes(resultId)
      local delivered, location = giveItemSafe(player, item)
      if delivered then
        table.insert(toDelete, pendingId)
        notifyDelivery(player, location, itemName)
      else
        item:remove()
      end
    end
  until not result.next(resultId)
  result.free(resultId)

  for _, id in ipairs(toDelete) do
    db.query("DELETE FROM rarity_market_pending WHERE id = " .. id)
  end
end

-- =========================================================
-- LIST / HISTORY / PREVIEW
-- =========================================================
function RarityMarket.listOffers(category)
  local query = "SELECT id, seller_name, is_anonymous, item_id, item_name, rarity, category, price FROM rarity_market_offers"
  if category and category ~= CATEGORY_ALL then
    query = query .. " WHERE category = " .. category .. " ORDER BY created_at DESC LIMIT 200"
  else
    query = query .. " ORDER BY item_name ASC LIMIT 200"
  end

  local resultId = db.storeQuery(query)
  local offers = {}
  if resultId ~= false then
    repeat
      local itemId = result.getNumber(resultId, "item_id")
      local isAnon = result.getNumber(resultId, "is_anonymous") == 1
      table.insert(offers, {
        id = result.getNumber(resultId, "id"),
        sellerName = isAnon and "Anonymous" or result.getString(resultId, "seller_name"),
        itemId = itemId,
        clientId = ItemType(itemId):getClientId(),
        itemName = result.getString(resultId, "item_name"),
        rarity = result.getNumber(resultId, "rarity"),
        category = result.getNumber(resultId, "category"),
        price = result.getNumber(resultId, "price"),
      })
    until not result.next(resultId)
    result.free(resultId)
  end
  return offers
end

function RarityMarket.myOffers(player)
  local resultId = db.storeQuery("SELECT id, item_id, item_name, rarity, category, price, is_anonymous FROM rarity_market_offers WHERE seller_id = " .. player:getGuid() .. " ORDER BY created_at DESC")
  local offers = {}
  if resultId ~= false then
    repeat
      local itemId = result.getNumber(resultId, "item_id")
      table.insert(offers, {
        id = result.getNumber(resultId, "id"),
        itemId = itemId,
        clientId = ItemType(itemId):getClientId(),
        itemName = result.getString(resultId, "item_name"),
        rarity = result.getNumber(resultId, "rarity"),
        category = result.getNumber(resultId, "category"),
        price = result.getNumber(resultId, "price"),
        anonymous = result.getNumber(resultId, "is_anonymous") == 1,
      })
    until not result.next(resultId)
    result.free(resultId)
  end
  return offers
end

function RarityMarket.myHistory(player)
  local resultId = db.storeQuery("SELECT item_id, item_name, rarity, price, status, buyer_name, finished_at FROM rarity_market_history WHERE seller_id = " .. player:getGuid() .. " ORDER BY finished_at DESC LIMIT 100")
  local history = {}
  if resultId ~= false then
    repeat
      local itemId = result.getNumber(resultId, "item_id")
      table.insert(history, {
        itemId = itemId,
        clientId = ItemType(itemId):getClientId(),
        itemName = result.getString(resultId, "item_name"),
        rarity = result.getNumber(resultId, "rarity"),
        price = result.getNumber(resultId, "price"),
        status = result.getNumber(resultId, "status"),
        buyerName = result.getString(resultId, "buyer_name"),
      })
    until not result.next(resultId)
    result.free(resultId)
  end
  return history
end

function RarityMarket.getOfferPreview(offerId)
  local resultId = db.storeQuery("SELECT item_id, attributes FROM rarity_market_offers WHERE id = " .. offerId)
  if resultId == false then return nil end

  local itemId = result.getNumber(resultId, "item_id")
  local item = Game.createItem(itemId, 1)
  if not item then
    result.free(resultId)
    return nil
  end

  item:loadAttributes(resultId)
  result.free(resultId)

  local preview = buildItemPreview(item)
  item:remove()
  return preview
end

function RarityMarket.buyOffer(buyer, offerId)
  local resultId = db.storeQuery("SELECT * FROM rarity_market_offers WHERE id = " .. offerId)
  if resultId == false then
    return false, "This offer no longer exists."
  end

  local sellerId = result.getNumber(resultId, "seller_id")
  local sellerName = result.getString(resultId, "seller_name")
  local itemId = result.getNumber(resultId, "item_id")
  local itemName = result.getString(resultId, "item_name")
  local rarity = result.getNumber(resultId, "rarity")
  local price = result.getNumber(resultId, "price")

  if sellerId == buyer:getGuid() then
    result.free(resultId)
    return false, "You cannot buy your own offer."
  end

  if buyer:getBankBalance() < price then
    result.free(resultId)
    return false, "You do not have enough gold in your bank balance."
  end

  -- Checa ANTES de tirar o item da oferta se o buyer tem onde receber.
  -- Isso evita: town sem depot + inventário cheio -> item vai pro limbo.
  local buyerItem = Game.createItem(itemId, 1)
  if not buyerItem then
    result.free(resultId)
    return false, "Failed to recreate the item."
  end
  buyerItem:loadAttributes(resultId)

  local delivered, location = giveItemSafe(buyer, buyerItem)
  if not delivered then
    buyerItem:remove()
    result.free(resultId)
    return false, noSpaceMessage(buyer)
  end

  result.free(resultId)

  buyer:setBankBalance(buyer:getBankBalance() - price)

  local seller = Player(sellerId)
  if seller then
    seller:setBankBalance(seller:getBankBalance() + price)
    seller:sendTextMessage(MESSAGE_INFO_DESCR, buyer:getName() .. " bought your item for " .. comma_value(price) .. " gold.")
  else
    db.query("UPDATE players SET balance = balance + " .. price .. " WHERE id = " .. sellerId)
  end

  db.query("DELETE FROM rarity_market_offers WHERE id = " .. offerId)

  db.query(string.format(
    "INSERT INTO rarity_market_history (seller_id, seller_name, buyer_id, buyer_name, item_id, item_name, rarity, price, status, finished_at) VALUES (%d, %s, %d, %s, %d, %s, %d, %d, %d, %d)",
    sellerId, db.escapeString(sellerName), buyer:getGuid(), db.escapeString(buyer:getName()),
    itemId, db.escapeString(itemName), rarity, price, STATUS_SOLD, os.time()
  ))

  buyer:sendTextMessage(MESSAGE_INFO_DESCR, "You bought the item for " .. comma_value(price) .. " gold.")
  notifyDelivery(buyer, location, itemName)
  return true
end

function RarityMarket.cancelOffer(player, offerId)
  local resultId = db.storeQuery("SELECT * FROM rarity_market_offers WHERE id = " .. offerId)
  if resultId == false then
    return false, "This offer no longer exists."
  end

  local sellerId = result.getNumber(resultId, "seller_id")
  if sellerId ~= player:getGuid() then
    result.free(resultId)
    return false, "This offer does not belong to you."
  end

  local sellerName = result.getString(resultId, "seller_name")
  local itemId = result.getNumber(resultId, "item_id")
  local itemName = result.getString(resultId, "item_name")
  local rarity = result.getNumber(resultId, "rarity")
  local price = result.getNumber(resultId, "price")

  local item = Game.createItem(itemId, 1)
  if not item then
    result.free(resultId)
    return false, "Failed to recreate the item."
  end
  item:loadAttributes(resultId)
  result.free(resultId)

  local delivered, location = giveItemSafe(player, item)
  if not delivered then
    item:remove()
    return false, noSpaceMessage(player)
  end

  db.query("DELETE FROM rarity_market_offers WHERE id = " .. offerId)

  db.query(string.format(
    "INSERT INTO rarity_market_history (seller_id, seller_name, buyer_id, buyer_name, item_id, item_name, rarity, price, status, finished_at) VALUES (%d, %s, NULL, NULL, %d, %s, %d, %d, %d, %d)",
    sellerId, db.escapeString(sellerName), itemId, db.escapeString(itemName), rarity, price, STATUS_CANCELLED, os.time()
  ))

  notifyDelivery(player, location, itemName)
  return true
end

-- =========================================================
-- OPCODE
-- =========================================================
local function sendPacket(player, action, data)
  player:sendExtendedOpcode(OPCODE, json.encode({ action = action, data = data or {} }))
end

local function sendState(player, category)
  sendPacket(player, "marketState", {
    balance = player:getBankBalance(),
    category = category or CATEGORY_ALL,
    offers = RarityMarket.listOffers(category or CATEGORY_ALL)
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
    local preview = RarityMarket.getOfferPreview(offerId)
    if preview then
      sendPacket(player, "marketPreview", { offerId = offerId, preview = preview })
    end

  elseif action == "marketBuy" then
    local offerId = tonumber(data.offerId)
    if not offerId then return end
    local ok2, err = RarityMarket.buyOffer(player, offerId)
    if not ok2 then
      sendPacket(player, "marketError", { message = err })
    end
    sendState(player, tonumber(data.category) or CATEGORY_ALL)

  elseif action == "marketCancel" then
    local offerId = tonumber(data.offerId)
    if not offerId then return end
    local ok2, err = RarityMarket.cancelOffer(player, offerId)
    if not ok2 then
      sendPacket(player, "marketError", { message = err })
    end
    sendPacket(player, "marketMyOffers", { offers = RarityMarket.myOffers(player) })

  elseif action == "marketMyOffers" then
    sendPacket(player, "marketMyOffers", { offers = RarityMarket.myOffers(player) })

  elseif action == "marketHistory" then
    sendPacket(player, "marketHistory", { history = RarityMarket.myHistory(player) })

  elseif action == "marketReserveItem" then
    if not data.position or not data.position.x then return end
    local item = player:getItemFromPosition(Position(data.position.x, data.position.y, data.position.z))
    local ok2, previewOrErr = RarityMarket.reserveItem(player, item)
    if ok2 then
      sendPacket(player, "marketReserveResult", { success = true, preview = previewOrErr })
    else
      sendPacket(player, "marketReserveResult", { success = false, message = previewOrErr })
    end

  elseif action == "marketCancelReserve" then
    local ok2, err = RarityMarket.cancelReserve(player)
    sendPacket(player, "marketCancelResult", { success = ok2, message = err })

  elseif action == "marketConfirmOffer" then
    local ok2, err = RarityMarket.confirmOffer(player, tonumber(data.price), data.anonymous == true)
    sendPacket(player, "marketConfirmResult", { success = ok2, message = err })
    if ok2 then
      sendPacket(player, "marketMyOffers", { offers = RarityMarket.myOffers(player) })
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
  return true
end
loginEvent:register()

local logoutEvent = CreatureEvent(MODULE_NAME .. "_logout")
function logoutEvent.onLogout(player)
  returnPendingIfAny(player)
  return true
end
logoutEvent:register()