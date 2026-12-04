local LOOT_LOG = {
  enabled         = true,
  logDir          = "data/auditoria_logs/loot/", -- a pasta PRECISA existir
  minRarity       = 2,     -- 2 = Rare (3 = Epic, 4 = Legendary, 5 = Divine). Sempre loga, qualquer chance
  maxChance       = 1000,  -- itens SEM raridade: loga se chance <= isso (100000 = 100% -> 5000 = 5%). 0 desliga
  ignoreStackable = true,  -- itens SEM raridade e estacaveis (coins, pearls, etc) nunca logam pela chance
  scanDelayMs     = 0,     -- 0 = proximo ciclo do scheduler (~50ms). Tem que ficar abaixo de 100 (autoloot)
  alwaysLogIds    = {
    -- [2494] = true, -- exemplo: demon armor
  },
  flushIntervalMs = 5000,
  maxBuffer       = 500,   -- se encher antes do intervalo, grava na hora
}

local RARITY_NAMES = {
  [0] = "Nenhuma", [1] = "Common", [2] = "Rare", [3] = "Epic", [4] = "Legendary", [5] = "Divine",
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

-- buffer global (sobrevive a reload do script sem perder linhas)
LootAuditBuffer = LootAuditBuffer or {}

local function flushLootLog()
  if #LootAuditBuffer == 0 then return end
  local lines = LootAuditBuffer
  LootAuditBuffer = {}

  local ok, err = pcall(function()
    local path = LOOT_LOG.logDir .. os.date("%Y-%m-%d") .. ".txt"
    local file = io.open(path, "a")
    if not file then
      print("[LootLog] ERRO: nao foi possivel abrir " .. path .. " - a pasta existe?")
      return
    end
    file:write(table.concat(lines, "\n") .. "\n")
    file:close()
  end)
  if not ok then
    print("[LootLog] " .. tostring(err))
  end
end

local function worldName()
  local ok, name = pcall(configManager.getString, configKeys.SERVER_NAME)
  return (ok and name) or "?"
end

local AUDIT_TAG = "lootAuditTag"
LootAuditSeq = LootAuditSeq or 0

local function describePlayer(player, ownerGuid)
  if not player then
    if ownerGuid and ownerGuid > 0 then
      return "GUID " .. ownerGuid .. " (deslogou antes do log)"
    end
    return "sem dono"
  end
  local ip = "?"
  pcall(function() ip = Game.convertIpToString(player:getIp()) end)
  return string.format("%s (GUID %d, Conta %d, IP %s)",
    player:getName(), player:getGuid(), player:getAccountId(), ip)
end

local function describeAttrs(item)
  local attrs = {}
  local ok = pcall(function()
    local n = item:getRarityAttributeCount() or 0
    for i = 0, n - 1 do
      local attr = item:getRarityAttribute(i)
      if attr then
        local firstType = (attr.types and attr.types[1]) or nil
        attrs[#attrs + 1] = attrName(attr.id, firstType) .. " +" .. tostring(attr.value)
      end
    end
  end)
  if not ok or #attrs == 0 then return nil end
  return "[" .. table.concat(attrs, ", ") .. "]"
end

-- Varre o corpo (e bags dentro dele) e manda pro buffer o que passar no filtro
local function auditCorpse(monsterName, corpse, player, ownerGuid, lowestChance)
  local header = nil
  local pos = corpse:getPosition()

  local function scan(container)
    for i = 0, container:getSize() - 1 do
      local item = container:getItem(i)
      if item then
        local itemId = item:getId()

        local rarity = 0
        pcall(function() rarity = item:getRarity() or 0 end)

        local reasons = {}
        local chance = lowestChance[itemId]
        local chanceText = chance and string.format("chance %.3f%%", chance / 1000) or nil

        if LOOT_LOG.minRarity > 0 and rarity >= LOOT_LOG.minRarity then
          -- regra 1: raridade SEMPRE loga, independente da chance
          reasons[#reasons + 1] = "raridade"
          if chanceText then reasons[#reasons + 1] = chanceText end
        elseif LOOT_LOG.maxChance > 0 and chance and chance <= LOOT_LOG.maxChance then
          -- regra 2: sem raridade -> so item raro de drop e NAO estacavel
          local stackable = false
          pcall(function() stackable = ItemType(itemId):isStackable() end)
          if not (LOOT_LOG.ignoreStackable and stackable) then
            reasons[#reasons + 1] = chanceText
          end
        end

        if #reasons == 0 and LOOT_LOG.alwaysLogIds[itemId] then
          reasons[#reasons + 1] = "lista"
        end

        if #reasons > 0 then
          header = header or string.format("[%s] [%s] DROP | Dono: %s | Criatura: %s | Pos: %d,%d,%d",
            os.date("%d/%m/%Y %H:%M:%S"), worldName(), describePlayer(player, ownerGuid), monsterName, pos.x, pos.y, pos.z)

          local line = string.format("%s | Item: %dx %s (ID %d) | Raridade: %s",
            header, item:getCount(), item:getName(), itemId, RARITY_NAMES[rarity] or tostring(rarity))
          local attrs = describeAttrs(item)
          if attrs then
            line = line .. " | Atributos: " .. attrs
          end
          line = line .. " | Motivo: " .. table.concat(reasons, ", ")

          LootAuditBuffer[#LootAuditBuffer + 1] = line
        end

        if item:isContainer() then
          scan(item)
        end
      end
    end
  end

  scan(corpse)

  if #LootAuditBuffer >= LOOT_LOG.maxBuffer then
    flushLootLog()
  end
end

-- Roda ~50ms depois da morte: acha o corpo marcado no tile e audita
local function deferredCorpseAudit(pos, tag, ownerGuid, monsterName, lowestChance)
  local ok, err = pcall(function()
    local tile = Tile(Position(pos.x, pos.y, pos.z))
    if not tile then return end

    local corpse = nil
    for _, thing in ipairs(tile:getItems() or {}) do
      if thing:isContainer() and thing:getCustomAttribute(AUDIT_TAG) == tag then
        corpse = thing
        break
      end
    end
    if not corpse then return end -- corpo sumiu (raro): nao ha o que ler

    corpse:removeCustomAttribute(AUDIT_TAG)
    auditCorpse(monsterName, corpse, ownerGuid > 0 and Player(ownerGuid) or nil, ownerGuid, lowestChance)
  end)
  if not ok then
    print("[LootLog] " .. tostring(err))
  end
end

-- ============================================================================
-- LOOT (logica original, intocada) + agendamento do log no final
-- ============================================================================
local ec = EventCallback

ec.onDropLoot = function(self, corpse)
    if configManager.getNumber(configKeys.RATE_LOOT) == 0 then
        return
    end

    local player = Player(corpse:getCorpseOwner())
    local mType = self:getType()
    local droppedLoot = false
    local lowestChance = nil
    if not player or player:getStamina() > 840 then
        local monsterLoot = mType:getLoot()

        -- LOG: guarda a chance ORIGINAL de cada item ANTES do createLootItem,
        -- porque ele multiplica item.chance pelos bonus (premium, boost, outfit)
        if LOOT_LOG.enabled then
            pcall(function()
                lowestChance = {}
                local function mapChances(list)
                    for _, entry in ipairs(list) do
                        local current = lowestChance[entry.itemId]
                        if not current or entry.chance < current then
                            lowestChance[entry.itemId] = entry.chance
                        end
                        if entry.childLoot and #entry.childLoot > 0 then
                            mapChances(entry.childLoot)
                        end
                    end
                end
                mapChances(monsterLoot)
            end)
        end

        for i = 1, #monsterLoot do
            local item = corpse:createLootItem(monsterLoot[i])
            if not item then
                print('[Warning] DropLoot:', 'Could not add loot item to corpse.')
            end
        end
        droppedLoot = true
    end

    if player then
        player:updateKillTracker(self, corpse)
    end

    -- LOG (isolado: qualquer erro aqui so vai pro console)
    if LOOT_LOG.enabled and droppedLoot then
        local ok, err = pcall(function()
            LootAuditSeq = LootAuditSeq + 1
            local tag = LootAuditSeq
            corpse:setCustomAttribute(AUDIT_TAG, tag)
            local p = corpse:getPosition()
            addEvent(deferredCorpseAudit, LOOT_LOG.scanDelayMs,
                { x = p.x, y = p.y, z = p.z }, tag,
                player and player:getGuid() or 0, self:getName(), lowestChance or {})
        end)
        if not ok then
            print("[LootLog] " .. tostring(err))
        end
    end
end

ec:register()

-- grava o buffer periodicamente e no desligamento do servidor
local lootLogFlush = GlobalEvent("LootAuditFlush")
function lootLogFlush.onThink(interval)
    flushLootLog()
    return true
end
lootLogFlush:interval(LOOT_LOG.flushIntervalMs)
lootLogFlush:register()

local lootLogShutdown = GlobalEvent("LootAuditShutdown")
function lootLogShutdown.onShutdown()
    flushLootLog()
    return true
end
lootLogShutdown:register()