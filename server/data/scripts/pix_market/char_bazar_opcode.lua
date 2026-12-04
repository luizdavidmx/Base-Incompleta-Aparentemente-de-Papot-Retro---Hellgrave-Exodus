local OPCODE = 137
local MODULE_NAME = "CharBazarOpcode"

-- ADAPTAR: mesmo esquema do PixMarketOpcode.lua - "world1" no processo do
-- World1, "world2" no processo do World2.
local WORLD_NAME = "world3"

-- Tabelas pix_bazar_* moram sempre em `myproject`, independente de qual
-- processo (world1/world2) esta rodando este script - igual mp_seller_tokens.
local BAZAR_DB = "myproject"

local WORLD_DATABASES = {
  world1 = "myproject",
  world2 = "myproject1",
  world3 = "myproject2",
}

local function worldDatabase(world)
  return WORLD_DATABASES[world] or WORLD_DATABASES[WORLD_NAME]
end

-- Referencia "banco.tabela" com backticks, pronta pra query - mesma ideia
-- do auction_table() do site, so que em Lua.
local function worldTable(world, tableName)
  return "`" .. worldDatabase(world) .. "`.`" .. tableName .. "`"
end

local function bazarTable(tableName)
  return "`" .. BAZAR_DB .. "`.`" .. tableName .. "`"
end

CharBazar = CharBazar or {}

local MIN_LEVEL_TO_SELL = 8
local RESERVE_TIMEOUT = 600 -- 10 min pra confirmar o anuncio antes do lock cair sozinho
local POINTS_MARKETPLACE_FEE_PERCENT = 0.15 -- 15% - comprador paga cheio, vendedor recebe 85%

local SLOT_NAMES = {
  [1] = "head", [2] = "necklace", [3] = "backpack", [4] = "body",
  [5] = "right_hand", [6] = "left_hand", [7] = "legs", [8] = "feet",
  [9] = "ring", [10] = "ammo",
}

-- =========================================================
-- LOG DE AUDITORIA (txt legivel, um arquivo por dia)
-- Loga so acoes concretas: personagem anunciado, anuncio
-- cancelado e personagem vendido por pontos. A venda por PIX
-- acontece inteira no PHP (webhook), o server nao participa.
-- =========================================================
local AUDIT_LOG_DIR = "data/auditoria_logs/char_bazar/" -- a pasta PRECISA existir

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

local function auditVocation(vocationId)
  local ok, name = pcall(function() return Vocation(vocationId):getName() end)
  return (ok and name) or ("Vocacao " .. tostring(vocationId))
end

local function auditBRL(value)
  return (string.format("R$ %.2f", tonumber(value) or 0):gsub("%.", ","))
end

local function auditPrices(acceptsPix, priceBRL, acceptsPoints, pricePoints)
  local parts = {}
  if acceptsPix then parts[#parts + 1] = "Pix " .. auditBRL(priceBRL) end
  if acceptsPoints then parts[#parts + 1] = tostring(pricePoints) .. " pontos" end
  return #parts > 0 and table.concat(parts, " ou ") or "?"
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
      print("[CharBazarLog] ERRO: nao foi possivel abrir " .. path .. " - a pasta existe?")
      return
    end
    file:write(line .. "\n")
    file:close()
  end)
  if not ok then
    print("[CharBazarLog] " .. tostring(err))
  end
end

-- =========================================================
-- PARSER BINARIO da coluna `attributes` (formato Item::serializeAttr
-- do item.cpp), portado do parser PHP que ja roda no site. So nos
-- interessa achar o ATTR_RARITY_ATTRIBUTES (43), que e sempre o
-- ultimo bloco gravado - o byte seguinte e o rarityId.
-- =========================================================
local function readUInt16LE(data, pos)
  local b1, b2 = string.byte(data, pos, pos + 1)
  if not b1 or not b2 then return nil end
  return b1 + b2 * 256
end

local function readUInt64LEApprox(data, pos)
  local b1, b2, b3, b4, b5, b6, b7, b8 = string.byte(data, pos, pos + 7)
  if not b8 then return nil end
  local low = b1 + b2 * 256 + b3 * 65536 + b4 * 16777216
  local high = b5 + b6 * 256 + b7 * 65536 + b8 * 16777216
  return low + high * 4294967296
end

local function extractRarity(attributesBlob)
  if not attributesBlob or attributesBlob == "" then return nil end

  local data = attributesBlob
  local len = #data
  local pos = 1

  while pos <= len do
    local attrType = string.byte(data, pos)
    pos = pos + 1
    if not attrType or attrType == 0 then break end

    if attrType == 15 or attrType == 17 or attrType == 32 or attrType == 33 or attrType == 37 or attrType == 44 then
      pos = pos + 1

    elseif attrType == 4 or attrType == 22 or attrType == 36 then
      pos = pos + 2

    elseif attrType == 16 or attrType == 18 or attrType == 27 or attrType == 28 or attrType == 29
        or attrType == 30 or attrType == 31 or attrType == 35 or attrType == 38 or attrType == 42 then
      pos = pos + 4

    elseif attrType == 6 or attrType == 7 or attrType == 19 or attrType == 24 or attrType == 25 or attrType == 26 then
      local strLen = readUInt16LE(data, pos)
      if not strLen then return nil end
      pos = pos + 2 + strLen

    elseif attrType == 34 then
      local count = readUInt64LEApprox(data, pos)
      if not count then return nil end
      pos = pos + 8

      for _ = 1, count do
        local keyLen = readUInt16LE(data, pos)
        if not keyLen then return nil end
        pos = pos + 2 + keyLen

        local tag = string.byte(data, pos)
        if not tag then return nil end
        pos = pos + 1

        if tag == 1 then
          local vLen = readUInt16LE(data, pos)
          if not vLen then return nil end
          pos = pos + 2 + vLen
        elseif tag == 2 or tag == 3 then
          pos = pos + 8
        elseif tag == 4 then
          pos = pos + 1
        end
      end

    elseif attrType == 43 then
      -- Numero cru (0=none,1=common,2=rare,3=epic,4=legendary,5=brutal) -
      -- mesma convencao do item:getRarity() usado no resto do sistema, e
      -- do RarityFrames/RARITY_COLORS ja existentes no client (antes eu
      -- devolvia string, tipo "rare", que nao batia com nada no client).
      return string.byte(data, pos)

    else
      return nil -- attr_type desconhecido - mais seguro parar do que ler lixo
    end

    if pos > len + 1 then return nil end
  end

  return nil
end

-- =========================================================
-- PONTOS - reaproveita a lib de sync entre myproject/myproject1 que
-- ja existe (syncAccountAddPremiumPoints / syncAccountRemovePremiumPoints).
-- =========================================================
local function getAccountPoints(accountId)
  local resultId = db.storeQuery("SELECT premium_points FROM accounts WHERE id = " .. accountId)
  if resultId == false then return 0 end
  local points = result.getNumber(resultId, "premium_points")
  result.free(resultId)
  return points or 0
end

-- =========================================================
-- Personagens da conta pra tela "escolher personagem pra vender".
-- So mostra personagens do MUNDO ATUAL (o jogador so pode listar
-- um char do mundo onde esta conectado agora).
-- =========================================================
local function getAccountCharacters(accountId, excludePlayerId)
  local resultId = db.storeQuery(string.format(
    "SELECT id, name, level, vocation, looktype, lookhead, lookbody, looklegs, lookfeet, lookaddons, bazar_locked " ..
    "FROM %s WHERE account_id = %d AND id != %d AND level >= %d",
    worldTable(WORLD_NAME, "players"), accountId, excludePlayerId, MIN_LEVEL_TO_SELL
  ))
  local chars = {}
  if resultId ~= false then
    repeat
      table.insert(chars, {
        id = result.getNumber(resultId, "id"),
        name = result.getString(resultId, "name"),
        level = result.getNumber(resultId, "level"),
        vocation = result.getNumber(resultId, "vocation"),
        looktype = result.getNumber(resultId, "looktype"),
        lookhead = result.getNumber(resultId, "lookhead"),
        lookbody = result.getNumber(resultId, "lookbody"),
        looklegs = result.getNumber(resultId, "looklegs"),
        lookfeet = result.getNumber(resultId, "lookfeet"),
        lookaddons = result.getNumber(resultId, "lookaddons"),
        alreadyListed = result.getNumber(resultId, "bazar_locked") == 1,
      })
    until not result.next(resultId)
    result.free(resultId)
  end
  return chars
end

-- =========================================================
-- STATS / SKILLS / HOUSES / GUILD / EQUIPAMENTO / BACKPACK / DEPOT
-- Leitura offline direto do banco do mundo (`world`), igual o
-- parser do site faz - o personagem esta sempre offline enquanto
-- listado, entao nao da pra usar Player().
-- =========================================================
local function loadSkillsAndStats(world, playerId)
  local resultId = db.storeQuery(string.format(
    "SELECT level, vocation, maglevel, healthmax, manamax, soul, cap, balance, " ..
    "skill_fist, skill_club, skill_sword, skill_axe, skill_dist, skill_shielding, skill_fishing " ..
    "FROM %s WHERE id = %d",
    worldTable(world, "players"), playerId
  ))
  if resultId == false then return nil end

  local stats = {
    level = result.getNumber(resultId, "level"),
    vocation = result.getNumber(resultId, "vocation"),
    magicLevel = result.getNumber(resultId, "maglevel"),
    healthMax = result.getNumber(resultId, "healthmax"),
    manaMax = result.getNumber(resultId, "manamax"),
    soul = result.getNumber(resultId, "soul"),
    cap = result.getNumber(resultId, "cap"),
    balance = result.getNumber(resultId, "balance"),
    skills = {
      fist = result.getNumber(resultId, "skill_fist"),
      club = result.getNumber(resultId, "skill_club"),
      sword = result.getNumber(resultId, "skill_sword"),
      axe = result.getNumber(resultId, "skill_axe"),
      distance = result.getNumber(resultId, "skill_dist"),
      shielding = result.getNumber(resultId, "skill_shielding"),
      fishing = result.getNumber(resultId, "skill_fishing"),
    },
  }
  result.free(resultId)
  return stats
end

local function loadEquippedItems(world, playerId)
  local equipment = {}
  for pid = 1, 10 do
    equipment[pid] = {} -- slot vazio por padrao - mantem o array denso (1..10)
    -- pro json.encode nao ver isso como "sparse array" e dar erro.
  end

  local resultId = db.storeQuery(string.format(
    "SELECT pid, itemtype, count, attributes FROM %s WHERE player_id = %d AND pid BETWEEN 1 AND 10",
    worldTable(world, "player_items"), playerId
  ))
  if resultId ~= false then
    repeat
      local pid = result.getNumber(resultId, "pid")
      local itemType = result.getNumber(resultId, "itemtype")
      local it = ItemType(itemType)
      equipment[pid] = {
        slot = SLOT_NAMES[pid] or ("slot_" .. pid),
        itemId = itemType,
        clientId = it and it:getClientId() or itemType,
        count = result.getNumber(resultId, "count"),
        rarity = extractRarity(result.getString(resultId, "attributes")),
      }
    until not result.next(resultId)
    result.free(resultId)
  end
  return equipment
end

local function loadContainerItems(world, playerId, containerSid, depth)
  if depth <= 0 then return {} end

  local resultId = db.storeQuery(string.format(
    "SELECT sid, itemtype, count, attributes FROM %s WHERE player_id = %d AND pid = %d ORDER BY sid ASC",
    worldTable(world, "player_items"), playerId, containerSid
  ))
  local items = {}
  if resultId ~= false then
    repeat
      local sid = result.getNumber(resultId, "sid")
      local itemType = result.getNumber(resultId, "itemtype")
      local it = ItemType(itemType)
      local entry = {
        itemId = itemType,
        clientId = it and it:getClientId() or itemType,
        count = result.getNumber(resultId, "count"),
        rarity = extractRarity(result.getString(resultId, "attributes")),
        children = {},
      }
      if sid and sid > 0 then
        entry.children = loadContainerItems(world, playerId, sid, depth - 1)
      end
      table.insert(items, entry)
    until not result.next(resultId)
    result.free(resultId)
  end
  return items
end

local function loadBackpackItems(world, playerId, maxDepth)
  maxDepth = maxDepth or 5
  local resultId = db.storeQuery(string.format(
    "SELECT sid FROM %s WHERE player_id = %d AND pid = 3 LIMIT 1",
    worldTable(world, "player_items"), playerId
  ))
  if resultId == false then return {} end
  local backpackSid = result.getNumber(resultId, "sid")
  result.free(resultId)
  if not backpackSid or backpackSid <= 0 then return {} end
  return loadContainerItems(world, playerId, backpackSid, maxDepth)
end

local function buildItemTree(rows, childrenBySid, depth)
  if depth <= 0 then return {} end
  local items = {}
  for _, row in ipairs(rows) do
    local it = ItemType(row.itemtype)
    local entry = {
      itemId = row.itemtype,
      clientId = it and it:getClientId() or row.itemtype,
      count = row.count,
      rarity = extractRarity(row.attributes),
      children = {},
    }
    local kids = childrenBySid[row.sid]
    if kids then
      entry.children = buildItemTree(kids, childrenBySid, depth - 1)
    end
    table.insert(items, entry)
  end
  return items
end

local function loadDepotItems(world, playerId, maxDepth)
  maxDepth = maxDepth or 5
  local resultId = db.storeQuery(string.format(
    "SELECT pid, sid, itemtype, count, attributes FROM %s WHERE player_id = %d ORDER BY sid ASC",
    worldTable(world, "player_depotitems"), playerId
  ))
  local rows = {}
  if resultId ~= false then
    repeat
      table.insert(rows, {
        pid = result.getNumber(resultId, "pid"),
        sid = result.getNumber(resultId, "sid"),
        itemtype = result.getNumber(resultId, "itemtype"),
        count = result.getNumber(resultId, "count"),
        attributes = result.getString(resultId, "attributes"),
      })
    until not result.next(resultId)
    result.free(resultId)
  end
  if #rows == 0 then return {} end

  -- pid da raiz do depot nao e 0 (e o numero do proprio deposito/cidade).
  -- Qualquer item cujo pid nao bate com nenhum sid da propria lista e raiz.
  local sidSet = {}
  for _, row in ipairs(rows) do sidSet[row.sid] = true end

  local childrenBySid = {}
  local rootRows = {}
  for _, row in ipairs(rows) do
    if sidSet[row.pid] then
      childrenBySid[row.pid] = childrenBySid[row.pid] or {}
      table.insert(childrenBySid[row.pid], row)
    else
      table.insert(rootRows, row)
    end
  end

  return buildItemTree(rootRows, childrenBySid, maxDepth)
end

local function loadHouses(world, playerId)
  local resultId = db.storeQuery(string.format(
    "SELECT name, town_id FROM %s WHERE owner = %d",
    worldTable(world, "houses"), playerId
  ))
  local houses = {}
  if resultId ~= false then
    repeat
      table.insert(houses, {
        name = result.getString(resultId, "name"),
        townId = result.getNumber(resultId, "town_id"),
      })
    until not result.next(resultId)
    result.free(resultId)
  end
  return houses
end

-- ADAPTAR: nomes de tabela/coluna de guild - ajuste se o schema real
-- for diferente de guild_membership/guilds/guild_ranks.
local function loadGuild(world, playerId)
  local resultId = db.storeQuery(string.format(
    "SELECT g.name AS guild_name, gr.name AS rank_name FROM %s gm " ..
    "JOIN %s g ON g.id = gm.guild_id " ..
    "LEFT JOIN %s gr ON gr.id = gm.rank_id " ..
    "WHERE gm.player_id = %d",
    worldTable(world, "guild_membership"), worldTable(world, "guilds"), worldTable(world, "guild_ranks"), playerId
  ))
  if resultId == false then return nil end
  local guild = {
    name = result.getString(resultId, "guild_name"),
    rank = result.getString(resultId, "rank_name"),
  }
  result.free(resultId)
  return guild
end

local function buildCharacterPreview(world, playerId)
  return {
    stats = loadSkillsAndStats(world, playerId),
    equipment = loadEquippedItems(world, playerId),
    backpack = loadBackpackItems(world, playerId),
    depot = loadDepotItems(world, playerId),
    houses = loadHouses(world, playerId),
    guild = loadGuild(world, playerId),
  }
end

-- =========================================================
-- Trava/destrava o personagem (bazar_locked), sempre no banco
-- do MUNDO ATUAL (quem reserva so mexe no proprio char local).
-- =========================================================
-- Checa se o PERSONAGEM (nao o jogador conectado agora) ja tem conta MP
-- conectada - o pagamento da venda cai nessa conta, entao sem isso
-- ninguem consegue comprar. Mesma logica do isSellerConnected do
-- PixMarketOpcode.lua, so que reaproveitada aqui direto (arquivo
-- diferente).
local function isCharacterMpConnected(characterId)
  local resultId = db.storeQuery(string.format(
    "SELECT 1 FROM %s WHERE player_id = %d AND world = %s AND expires_at > NOW() LIMIT 1",
    bazarTable("mp_seller_tokens"), characterId, db.escapeString(WORLD_NAME)
  ))
  if resultId == false then return false end
  result.free(resultId)
  return true
end

local function setLocked(playerId, locked)
  if locked then
    db.query(string.format(
      "UPDATE %s SET bazar_locked = 1, bazar_locked_at = %d WHERE id = %d",
      worldTable(WORLD_NAME, "players"), os.time(), playerId
    ))
  else
    db.query(string.format(
      "UPDATE %s SET bazar_locked = 0, bazar_locked_at = NULL WHERE id = %d",
      worldTable(WORLD_NAME, "players"), playerId
    ))
  end
end

-- =========================================================
-- RESERVE - trava o personagem (sempre do mundo atual) e abre a
-- "sessao" de listagem, mesmo espirito do PixMarket.reserveItem.
-- =========================================================
local PendingSessions = {}

function CharBazar.reserveCharacter(player, characterId)
  if not characterId then
    return false, "Personagem invalido."
  end

  if PendingSessions[player:getId()] then
    return false, "Voce ja tem um personagem em processo de listagem."
  end

  if characterId == player:getGuid() then
    return false, "Voce nao pode colocar a venda o personagem que esta jogando agora. Entre com outro personagem da conta."
  end

  local resultId = db.storeQuery(string.format(
    "SELECT id, name, level, account_id, bazar_locked, looktype, lookhead, lookbody, looklegs, lookfeet, lookaddons FROM %s WHERE id = %d",
    worldTable(WORLD_NAME, "players"), characterId
  ))
  if resultId == false then
    return false, "Personagem nao encontrado."
  end

  local ownerAccountId = result.getNumber(resultId, "account_id")
  local level = result.getNumber(resultId, "level")
  local locked = result.getNumber(resultId, "bazar_locked")
  local name = result.getString(resultId, "name")
  local outfit = {
    looktype = result.getNumber(resultId, "looktype"),
    lookhead = result.getNumber(resultId, "lookhead"),
    lookbody = result.getNumber(resultId, "lookbody"),
    looklegs = result.getNumber(resultId, "looklegs"),
    lookfeet = result.getNumber(resultId, "lookfeet"),
    lookaddons = result.getNumber(resultId, "lookaddons"),
  }
  result.free(resultId)

  if ownerAccountId ~= player:getAccountId() then
    return false, "Esse personagem nao pertence a sua conta."
  end
  if locked == 1 then
    return false, "Esse personagem ja esta listado no Char Bazar."
  end
  if level < MIN_LEVEL_TO_SELL then
    return false, "Nivel minimo pra vender e " .. MIN_LEVEL_TO_SELL .. "."
  end
  if Player(characterId) ~= nil then
    return false, "Esse personagem precisa estar offline pra ser listado."
  end

  setLocked(characterId, true)
  PendingSessions[player:getId()] = characterId

  return true, {
    characterId = characterId, name = name, level = level,
    looktype = outfit.looktype, lookhead = outfit.lookhead, lookbody = outfit.lookbody,
    looklegs = outfit.looklegs, lookfeet = outfit.lookfeet, lookaddons = outfit.lookaddons,
  }
end

function CharBazar.cancelReserve(player)
  local characterId = PendingSessions[player:getId()]
  if not characterId then return false, "Voce nao tem personagem em listagem." end
  setLocked(characterId, false)
  PendingSessions[player:getId()] = nil
  return true
end

-- =========================================================
-- CONFIRM - define preco/forma de pagamento e publica o anuncio
-- na tabela canonica (myproject.pix_bazar_offers), marcado com o
-- mundo atual.
-- =========================================================
function CharBazar.confirmOffer(player, priceBRL, pricePoints, acceptsPix, acceptsPoints)
  local characterId = PendingSessions[player:getId()]
  if not characterId then return false, "Voce nao tem personagem em listagem." end

  if not acceptsPix and not acceptsPoints then
    return false, "Escolha pelo menos uma forma de pagamento (pix ou pontos)."
  end
  if acceptsPix and (not priceBRL or priceBRL < 1) then
    return false, "Preco em pix invalido."
  end
  if acceptsPoints and (not pricePoints or pricePoints < 1) then
    return false, "Preco em pontos invalido."
  end

  local resultId = db.storeQuery(string.format(
    "SELECT name, level, vocation, sex, looktype, lookhead, lookbody, looklegs, lookfeet, lookaddons " ..
    "FROM %s WHERE id = %d",
    worldTable(WORLD_NAME, "players"), characterId
  ))
  if resultId == false then
    return false, "Personagem nao encontrado."
  end

  local characterName = result.getString(resultId, "name")
  local characterLevel = result.getNumber(resultId, "level")
  local characterVocation = result.getNumber(resultId, "vocation")

  -- Conta MP so e exigida se o vendedor quer aceitar PIX (venda por
  -- pontos e 100% interna, nao precisa de conta MP nenhuma).
  if acceptsPix and not isCharacterMpConnected(characterId) then
    result.free(resultId)
    return false, "NOT_CONNECTED", characterName
  end

  db.query(string.format(
    "INSERT INTO %s (world, player_id, seller_account_id, character_name, level, vocation, sex, " ..
    "looktype, lookhead, lookbody, looklegs, lookfeet, lookaddons, accepts_pix, accepts_points, price_brl, price_points, status, created_at) " ..
    "VALUES (%s, %d, %d, %s, %d, %d, %d, %d, %d, %d, %d, %d, %d, %d, %d, %s, %s, 'active', %d)",
    bazarTable("pix_bazar_offers"),
    db.escapeString(WORLD_NAME), characterId, player:getAccountId(), db.escapeString(characterName),
    result.getNumber(resultId, "level"), result.getNumber(resultId, "vocation"), result.getNumber(resultId, "sex"),
    result.getNumber(resultId, "looktype"), result.getNumber(resultId, "lookhead"), result.getNumber(resultId, "lookbody"),
    result.getNumber(resultId, "looklegs"), result.getNumber(resultId, "lookfeet"), result.getNumber(resultId, "lookaddons"),
    acceptsPix and 1 or 0, acceptsPoints and 1 or 0,
    acceptsPix and priceBRL or "NULL", acceptsPoints and pricePoints or "NULL",
    os.time()
  ))
  result.free(resultId)

  local offerId = nil
  local lastId = db.storeQuery("SELECT LAST_INSERT_ID() AS oid")
  if lastId ~= false then
    offerId = result.getNumber(lastId, "oid")
    result.free(lastId)
  end

  PendingSessions[player:getId()] = nil

  auditLog("PERSONAGEM ANUNCIADO", function() return {
    "Personagem: " .. string.format("%s (GUID %d, level %d, %s, mundo %s)",
      characterName, characterId, characterLevel or 0, auditVocation(characterVocation), WORLD_NAME),
    "Vendedor (logado com): " .. auditPlayer(player),
    "Preco: " .. auditPrices(acceptsPix, priceBRL, acceptsPoints, pricePoints),
    "Anuncio #" .. tostring(offerId or "?"),
  } end)

  return true
end

-- =========================================================
-- LISTAGEM PUBLICA / PREVIEW - sempre le da tabela canonica,
-- entao mostra oferta dos DOIS mundos juntas.
-- =========================================================
function CharBazar.listOffers()
  local resultId = db.storeQuery("SELECT * FROM " .. bazarTable("pix_bazar_offers") .. " WHERE status = 'active' ORDER BY created_at DESC LIMIT 200")
  local offers = {}
  if resultId ~= false then
    repeat
      table.insert(offers, {
        id = result.getNumber(resultId, "id"),
        world = result.getString(resultId, "world"),
        name = result.getString(resultId, "character_name"),
        level = result.getNumber(resultId, "level"),
        vocation = result.getNumber(resultId, "vocation"),
        looktype = result.getNumber(resultId, "looktype"),
        lookhead = result.getNumber(resultId, "lookhead"),
        lookbody = result.getNumber(resultId, "lookbody"),
        looklegs = result.getNumber(resultId, "looklegs"),
        lookfeet = result.getNumber(resultId, "lookfeet"),
        lookaddons = result.getNumber(resultId, "lookaddons"),
        acceptsPix = result.getNumber(resultId, "accepts_pix") == 1,
        acceptsPoints = result.getNumber(resultId, "accepts_points") == 1,
        priceBRL = tonumber(result.getString(resultId, "price_brl")),
        pricePoints = result.getNumber(resultId, "price_points"),
      })
    until not result.next(resultId)
    result.free(resultId)
  end
  return offers
end

local function loadOfferRow(offerId, requireStatus)
  local query = "SELECT * FROM " .. bazarTable("pix_bazar_offers") .. " WHERE id = " .. offerId
  if requireStatus then
    query = query .. " AND status = " .. db.escapeString(requireStatus)
  end
  local resultId = db.storeQuery(query)
  if resultId == false then return nil end
  local row = {
    id = result.getNumber(resultId, "id"),
    world = result.getString(resultId, "world"),
    playerId = result.getNumber(resultId, "player_id"),
    sellerAccountId = result.getNumber(resultId, "seller_account_id"),
    characterName = result.getString(resultId, "character_name"),
    status = result.getString(resultId, "status"),
    acceptsPix = result.getNumber(resultId, "accepts_pix") == 1,
    acceptsPoints = result.getNumber(resultId, "accepts_points") == 1,
    priceBRL = tonumber(result.getString(resultId, "price_brl")),
    pricePoints = result.getNumber(resultId, "price_points"),
  }
  result.free(resultId)
  return row
end

function CharBazar.getPreview(offerId)
  local offer = loadOfferRow(offerId, "active")
  if not offer then return nil end
  return buildCharacterPreview(offer.world, offer.playerId)
end

-- =========================================================
-- "Meus anuncios" - lista as ofertas ativas da CONTA (cross-world,
-- igual o listOffers publico, so que filtrado).
-- =========================================================
function CharBazar.myOffers(accountId)
  local resultId = db.storeQuery("SELECT * FROM " .. bazarTable("pix_bazar_offers") .. " WHERE seller_account_id = " .. accountId .. " ORDER BY created_at DESC")
  local offers = {}
  if resultId ~= false then
    repeat
      table.insert(offers, {
        id = result.getNumber(resultId, "id"),
        world = result.getString(resultId, "world"),
        name = result.getString(resultId, "character_name"),
        level = result.getNumber(resultId, "level"),
        vocation = result.getNumber(resultId, "vocation"),
        looktype = result.getNumber(resultId, "looktype"),
        lookhead = result.getNumber(resultId, "lookhead"),
        lookbody = result.getNumber(resultId, "lookbody"),
        looklegs = result.getNumber(resultId, "looklegs"),
        lookfeet = result.getNumber(resultId, "lookfeet"),
        lookaddons = result.getNumber(resultId, "lookaddons"),
        acceptsPix = result.getNumber(resultId, "accepts_pix") == 1,
        acceptsPoints = result.getNumber(resultId, "accepts_points") == 1,
        priceBRL = tonumber(result.getString(resultId, "price_brl")),
        pricePoints = result.getNumber(resultId, "price_points"),
        reserved = result.getString(resultId, "status") == "reserved",
      })
    until not result.next(resultId)
    result.free(resultId)
  end
  return offers
end

-- =========================================================
-- CANCELAR ANUNCIO (vendedor desiste) - destrava no banco do
-- mundo do proprio anuncio (pode ser diferente do mundo onde
-- o jogador esta conectado agora, caso ele tenha entrado com
-- outro personagem so pra gerenciar o anuncio).
-- =========================================================
function CharBazar.cancelOffer(player, offerId)
  local offer = loadOfferRow(offerId)
  if not offer then return false, "Anuncio nao encontrado." end

  if offer.sellerAccountId ~= player:getAccountId() then
    return false, "Esse anuncio nao pertence a voce."
  end
  if offer.status ~= "active" then
    return false, "Esse personagem ja esta em processo de compra, nao da pra cancelar agora."
  end

  db.query(string.format(
    "UPDATE %s SET bazar_locked = 0, bazar_locked_at = NULL WHERE id = %d",
    worldTable(offer.world, "players"), offer.playerId
  ))
  db.query("DELETE FROM " .. bazarTable("pix_bazar_offers") .. " WHERE id = " .. offerId)
  db.query(string.format(
    "INSERT INTO %s (world, player_id, character_name, seller_account_id, status, finished_at) VALUES (%s, %d, %s, %d, 2, %d)",
    bazarTable("pix_bazar_history"), db.escapeString(offer.world), offer.playerId, db.escapeString(offer.characterName), offer.sellerAccountId, os.time()
  ))

  auditLog("ANUNCIO CANCELADO", function() return {
    "Personagem: " .. string.format("%s (GUID %d, mundo %s)", offer.characterName, offer.playerId, offer.world),
    "Cancelado por: " .. auditPlayer(player),
    "Preco anunciado: " .. auditPrices(offer.acceptsPix, offer.priceBRL, offer.acceptsPoints, offer.pricePoints),
    "Anuncio #" .. offerId,
  } end)

  return true
end

-- =========================================================
-- TRANSFERENCIA - core reaproveitado pela compra em pontos e
-- pela confirmacao do pagamento pix (webhook). So muda o
-- account_id: house e guild ficam vinculados ao personagem,
-- entao seguem automaticamente pro novo dono.
-- =========================================================
function CharBazar.transferCharacter(offerId, buyerAccountId, paymentMethod)
  local offer = loadOfferRow(offerId)
  if not offer then return false, "Anuncio nao encontrado." end

  db.query(string.format(
    "UPDATE %s SET account_id = %d, bazar_locked = 0, bazar_locked_at = NULL WHERE id = %d",
    worldTable(offer.world, "players"), buyerAccountId, offer.playerId
  ))

  -- Desvincula a conta MP antiga - o comprador precisa conectar a propria
  -- conta se quiser vender esse personagem no futuro.
  db.query(string.format(
    "DELETE FROM %s WHERE player_id = %d AND world = %s",
    bazarTable("mp_seller_tokens"), offer.playerId, db.escapeString(offer.world)
  ))

  db.query("DELETE FROM " .. bazarTable("pix_bazar_offers") .. " WHERE id = " .. offerId)
  db.query(string.format(
    "INSERT INTO %s (world, player_id, character_name, seller_account_id, buyer_account_id, price_brl, price_points, payment_method, status, finished_at) " ..
    "VALUES (%s, %d, %s, %d, %d, %s, %s, %s, 1, %d)",
    bazarTable("pix_bazar_history"),
    db.escapeString(offer.world), offer.playerId, db.escapeString(offer.characterName), offer.sellerAccountId, buyerAccountId,
    offer.priceBRL and offer.priceBRL or "NULL", offer.pricePoints and offer.pricePoints or "NULL",
    db.escapeString(paymentMethod), os.time()
  ))

  return true
end

-- =========================================================
-- COMPRA EM PONTOS - instantanea, sincroniza myproject+myproject1.
-- =========================================================
function CharBazar.buyWithPoints(player, offerId)
  local offer = loadOfferRow(offerId, "active")
  if not offer then return false, "Anuncio nao encontrado ou ja vendido." end

  if not offer.acceptsPoints then return false, "Esse personagem nao aceita pagamento em pontos." end
  if offer.sellerAccountId == player:getAccountId() then return false, "Voce nao pode comprar seu proprio personagem." end
  if getAccountPoints(player:getAccountId()) < offer.pricePoints then return false, "Voce nao tem pontos suficientes." end

  db.query("UPDATE " .. bazarTable("pix_bazar_offers") .. " SET status = 'reserved' WHERE id = " .. offerId .. " AND status = 'active'")

  if not syncAccountRemovePremiumPoints(player:getAccountId(), offer.pricePoints) then
    db.query("UPDATE " .. bazarTable("pix_bazar_offers") .. " SET status = 'active' WHERE id = " .. offerId)
    return false, "Falha ao debitar os pontos. Tente novamente."
  end

  -- Comprador paga o valor cheio, vendedor recebe 85% (taxa de 15%,
  -- mesmo espirito da taxa do Pix - so que aqui os pontos "descartados"
  -- nao vao pra conta de ninguem, so nao sao repassados).
  local sellerNet = math.floor(offer.pricePoints * (1 - POINTS_MARKETPLACE_FEE_PERCENT))
  local credited = syncAccountAddPremiumPoints(offer.sellerAccountId, sellerNet)

  local transferred, err = CharBazar.transferCharacter(offerId, player:getAccountId(), "points")

  auditLog(transferred and "PERSONAGEM VENDIDO POR PONTOS" or "VENDA POR PONTOS - FALHA NA TRANSFERENCIA", function() return {
    "Personagem: " .. string.format("%s (GUID %d, mundo %s)", offer.characterName, offer.playerId, offer.world),
    "Comprador: " .. auditPlayer(player),
    "Conta vendedora: " .. offer.sellerAccountId,
    "Preco pago: " .. offer.pricePoints .. " pontos",
    string.format("Vendedor recebeu: %d pontos (taxa %d%% = %d pontos)",
      sellerNet, math.floor(POINTS_MARKETPLACE_FEE_PERCENT * 100 + 0.5), offer.pricePoints - sellerNet),
    "Credito do vendedor: " .. ((credited == false) and "FALHOU" or "ok"),
    "Anuncio #" .. offerId,
    transferred and "Transferencia: ok" or ("Transferencia: FALHOU (" .. tostring(err) .. ")"),
  } end)

  return transferred, err
end

-- =========================================================
-- COMPRA EM PIX - NAO acontece aqui. Reparando no game_pix_market.lua
-- (client), a compra de item chama o PHP DIRETO do client via
-- HTTP.post, sem passar pelo servidor do jogo. O Char Bazar segue
-- o mesmo caminho: o modulo do OTClient chama char_bazar_buy.php
-- diretamente, e o webhook (char_bazar_webhook.php) faz a
-- transferencia sozinho quando o Mercado Pago confirma. Esse
-- opcode so cuida de reservar/listar/cancelar (lado do vendedor)
-- e da compra em pontos (que e local e instantanea).
-- =========================================================

-- =========================================================
-- HISTORICO / COMPRAS / PAGAMENTOS - pra nivel de contabilidade,
-- mesma ideia do que o item Pix Market ja mostra.
-- =========================================================
function CharBazar.myHistory(accountId)
  local resultId = db.storeQuery("SELECT * FROM " .. bazarTable("pix_bazar_history") .. " WHERE seller_account_id = " .. accountId .. " ORDER BY finished_at DESC LIMIT 100")
  local history = {}
  if resultId ~= false then
    repeat
      table.insert(history, {
        world = result.getString(resultId, "world"),
        name = result.getString(resultId, "character_name"),
        priceBRL = tonumber(result.getString(resultId, "price_brl")),
        pricePoints = result.getNumber(resultId, "price_points"),
        paymentMethod = result.getString(resultId, "payment_method"),
        status = result.getNumber(resultId, "status"),
        finishedAt = result.getNumber(resultId, "finished_at"),
      })
    until not result.next(resultId)
    result.free(resultId)
  end
  return history
end

function CharBazar.myPurchases(accountId)
  local resultId = db.storeQuery("SELECT * FROM " .. bazarTable("pix_bazar_history") .. " WHERE buyer_account_id = " .. accountId .. " AND status = 1 ORDER BY finished_at DESC LIMIT 100")
  local purchases = {}
  if resultId ~= false then
    repeat
      table.insert(purchases, {
        world = result.getString(resultId, "world"),
        name = result.getString(resultId, "character_name"),
        priceBRL = tonumber(result.getString(resultId, "price_brl")),
        pricePoints = result.getNumber(resultId, "price_points"),
        paymentMethod = result.getString(resultId, "payment_method"),
        finishedAt = result.getNumber(resultId, "finished_at"),
      })
    until not result.next(resultId)
    result.free(resultId)
  end
  return purchases
end

function CharBazar.myPayments(accountId)
  local resultId = db.storeQuery(string.format(
    "SELECT character_name, amount, application_fee, mp_fee, net_seller_amount, updated_at FROM %s " ..
    "WHERE seller_account_id = %d AND status = 'approved' ORDER BY updated_at DESC LIMIT 100",
    bazarTable("pix_bazar_payments"), accountId
  ))
  local payments = {}
  if resultId ~= false then
    repeat
      table.insert(payments, {
        name = result.getString(resultId, "character_name"),
        amount = tonumber(result.getString(resultId, "amount")) or 0,
        applicationFee = tonumber(result.getString(resultId, "application_fee")) or 0,
        mpFee = tonumber(result.getString(resultId, "mp_fee")) or 0,
        netAmount = tonumber(result.getString(resultId, "net_seller_amount")) or 0,
        updatedAt = result.getNumber(resultId, "updated_at"),
      })
    until not result.next(resultId)
    result.free(resultId)
  end
  return payments
end

-- =========================================================
-- OPCODE - reaproveita o mesmo canal (137) da janela do Pix
-- Market, num CreatureEvent a parte pra nao mexer no
-- PixMarketOpcode.lua existente.
-- =========================================================
local function sendPacket(player, action, data)
  player:sendExtendedOpcode(OPCODE, json.encode({ action = action, data = data or {} }))
end

local extendedOpcodeEvent = CreatureEvent(MODULE_NAME)
function extendedOpcodeEvent.onExtendedOpcode(player, opcode, buffer)
  if opcode ~= OPCODE then return end
  local ok, packet = pcall(json.decode, buffer)
  if not ok or not packet or not packet.action then return end

  local action = packet.action
  local data = packet.data or {}

  if action == "bazarMyCharacters" then
    sendPacket(player, "bazarMyCharacters", { characters = getAccountCharacters(player:getAccountId(), player:getGuid()) })

  elseif action == "bazarMyOffers" then
    sendPacket(player, "bazarMyOffers", { offers = CharBazar.myOffers(player:getAccountId()) })

  elseif action == "bazarMyHistory" then
    sendPacket(player, "bazarMyHistory", { history = CharBazar.myHistory(player:getAccountId()) })

  elseif action == "bazarMyPurchases" then
    sendPacket(player, "bazarMyPurchases", { purchases = CharBazar.myPurchases(player:getAccountId()) })

  elseif action == "bazarMyPayments" then
    sendPacket(player, "bazarMyPayments", { payments = CharBazar.myPayments(player:getAccountId()) })

  elseif action == "bazarReserve" then
    local ok2, res = CharBazar.reserveCharacter(player, tonumber(data.characterId))
    sendPacket(player, "bazarReserveResult", ok2 and { success = true, character = res } or { success = false, message = res })

  elseif action == "bazarCancelReserve" then
    local ok2, err = CharBazar.cancelReserve(player)
    sendPacket(player, "bazarCancelReserveResult", { success = ok2, message = err })

  elseif action == "bazarConfirmOffer" then
    local ok2, err, charName = CharBazar.confirmOffer(player, tonumber(data.priceBRL), tonumber(data.pricePoints), data.acceptsPix == true, data.acceptsPoints == true)
    if ok2 then
      sendPacket(player, "bazarConfirmResult", { success = true })
    elseif err == "NOT_CONNECTED" then
      sendPacket(player, "bazarConfirmResult", { success = false, notConnected = true, characterName = charName })
    else
      sendPacket(player, "bazarConfirmResult", { success = false, message = err })
    end

  elseif action == "bazarList" then
    sendPacket(player, "bazarList", { offers = CharBazar.listOffers() })

  elseif action == "bazarPreview" then
    local offerId = tonumber(data.offerId)
    if not offerId then return end
    local preview = CharBazar.getPreview(offerId)
    if preview then
      sendPacket(player, "bazarPreview", { offerId = offerId, preview = preview })
    end

  elseif action == "bazarCancelOffer" then
    local offerId = tonumber(data.offerId)
    if not offerId then return end
    local ok2, err = CharBazar.cancelOffer(player, offerId)
    sendPacket(player, "bazarCancelOfferResult", { success = ok2, message = err })

  elseif action == "bazarBuyPoints" then
    local offerId = tonumber(data.offerId)
    if not offerId then return end
    local ok2, err = CharBazar.buyWithPoints(player, offerId)
    sendPacket(player, "bazarBuyResult", { success = ok2, message = (not ok2) and err or nil })
  end
end
extendedOpcodeEvent:register()

local loginEvent = CreatureEvent(MODULE_NAME .. "_login")
function loginEvent.onLogin(player)
  player:registerEvent(MODULE_NAME)
  -- Manda o mundo direto daqui, sem depender do "marketWorldInfo" do
  -- item (aquele vem de outro arquivo/WORLD_NAME, que pode estar
  -- configurado errado nesse servidor sem a gente perceber).
  sendPacket(player, "bazarWorldInfo", { world = WORLD_NAME })
  return true
end
loginEvent:register()

-- =========================================================
-- Limpeza de seguranca: se o cliente cair entre reservar e
-- confirmar o anuncio, destrava sozinho depois de RESERVE_TIMEOUT
-- (mesmo espirito do recoverOrphanedPending do PixMarket).
-- =========================================================
local cleanupEvent = GlobalEvent("CharBazarCleanup")
function cleanupEvent.onThink(interval)
  db.query(string.format(
    "UPDATE players p LEFT JOIN %s o ON o.player_id = p.id AND o.world = %s " ..
    "SET p.bazar_locked = 0, p.bazar_locked_at = NULL " ..
    "WHERE p.bazar_locked = 1 AND o.id IS NULL AND p.bazar_locked_at < %d",
    bazarTable("pix_bazar_offers"), db.escapeString(WORLD_NAME), os.time() - RESERVE_TIMEOUT
  ))
  return true
end
cleanupEvent:interval(60000)
cleanupEvent:register()