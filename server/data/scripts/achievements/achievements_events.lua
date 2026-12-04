local OPCODE = 120

-- === LOGIN / LOGOUT ===
local achLogin = CreatureEvent("achievements_login")
function achLogin.onLogin(player)
  Achievements.loadPlayer(player)

  -- >>> CHECAGEM DE DOAÇÕES <
  -- a tabela `donations` guarda account_name (texto), não account_id,
  -- então primeiro descobrimos o nome da conta pelo id do jogador
  local accId = player:getAccountId()
  local accNameQuery = db.storeQuery("SELECT name FROM accounts WHERE id = " .. accId)
  local accountName = nil
  if accNameQuery then
    accountName = result.getString(accNameQuery, "name")
    result.free(accNameQuery)
  end

  if accountName and accountName ~= "" then
    local r = db.storeQuery(string.format(
      "SELECT COUNT(*) AS qtd, COALESCE(ROUND(SUM(amount)),0) AS total FROM myproject.donations WHERE account_name = %s AND status = 'approved'",
      db.escapeString(accountName)))
    if r then
      Achievements.setAbsolute(player, "donation_count", result.getNumber(r, "qtd"))
      Achievements.setAbsolute(player, "donation_value_brl", result.getNumber(r, "total"))
      result.free(r)
    end
  end

  player:registerEvent("achievements_login")
  player:registerEvent("achievements_logout")
  player:registerEvent("achievements_kill")
  player:registerEvent("achievements_advance")
  player:registerEvent("achievements_opcode")
  return true
end
achLogin:register()

local achLogout = CreatureEvent("achievements_logout")
function achLogout.onLogout(player)
  Achievements.unloadPlayer(player)
  return true
end
achLogout:register()

-- === KILLS ===
local SPECIAL_KILL_PREFIXES = {
  { prefix = "blightburn", statKey = "kills_blightburn" },
  { prefix = "infernal",   statKey = "kills_infernal" },
  { prefix = "diabolic",   statKey = "kills_diabolic" },
}

local function getSpecialStatKey(monsterName)
  local lowerName = monsterName:lower()
  for _, entry in ipairs(SPECIAL_KILL_PREFIXES) do
    if lowerName:sub(1, #entry.prefix) == entry.prefix then
      return entry.statKey
    end
  end
  return nil
end

local achKill = CreatureEvent("achievements_kill")
function achKill.onKill(player, target)
  if target and target:isMonster() and not target:getMaster() then
    local name = target:getName() or ""
    local specialKey = getSpecialStatKey(name)

    if specialKey then
      -- é uma criatura especial: conta SÓ no contador dela, não conta como kill comum
      Achievements.increment(player, specialKey, 1)
    else
      -- monstro comum, comportamento de sempre
      Achievements.increment(player, "monsters_killed", 1)
    end
  end
  return true
end
achKill:register()

-- === LEVEL ===
local achAdvance = CreatureEvent("achievements_advance")
function achAdvance.onAdvance(player, skill, oldLevel, newLevel)
  if skill == SKILL_LEVEL then
    Achievements.setAbsolute(player, "player_level", newLevel)
  end
  return true
end
achAdvance:register()

-- Quest chests: conta 1 vez por baú por jogador (cheio ou vazio), nunca duplica.
function Achievements.onQuestChestOpened(player, storageId)
  local guid = player:getGuid()
  db.query(string.format(
    "INSERT IGNORE INTO player_achievement_quest_storages (player_id, storage_id) VALUES (%d, %d)",
    guid, storageId))

  local r = db.storeQuery("SELECT ROW_COUNT() AS cnt")
  local inserted = 0
  if r then
    inserted = result.getNumber(r, "cnt")
    result.free(r)
  end

  if inserted > 0 then
    Achievements.increment(player, "quests_completed", 1)
  end
end

-- === OPCODE (comunicação com a janela do client) ===
local function sendData(player, action, data)
  local ok, encoded = pcall(json.encode, { action = action, data = data or {} })
  if ok then player:sendExtendedOpcode(OPCODE, encoded) end
end

local achOpcode = CreatureEvent("achievements_opcode")
function achOpcode.onExtendedOpcode(player, opcode, buffer)
  if opcode ~= OPCODE then return end
  local ok, packet = pcall(json.decode, buffer)
  if not ok or not packet or not packet.action then return end

  if packet.action == "achievementsOpen" then
    sendData(player, "achievementsState", {
      achievements = Achievements.getProgressList(player),
      cooldownUntil = Achievements.getShowcaseCooldownUntil(player)
    })
  elseif packet.action == "achievementsSetShowcase" then
    local data = packet.data or {}
    local ok2, err = Achievements.setShowcase(player, data.achievementId)
    if not ok2 then
      sendData(player, "achievementsError", { message = err })
    end
    sendData(player, "achievementsState", {
      achievements = Achievements.getProgressList(player),
      cooldownUntil = Achievements.getShowcaseCooldownUntil(player)
    })
  end
end
achOpcode:register()

-- === FUNÇÕES MANUAIS (chame de dentro dos SEUS scripts quando for a hora) ===
-- Craft:      Achievements.onCraftSuccess(player)
-- Forja:      Achievements.increment(player, "forge_uses", tries)
-- Quest:      Achievements.onQuestComplete(player, questId)
-- Task:       Achievements.onTaskComplete(player)
-- NPC:        Achievements.onNpcPurchase(player, goldGasto)

function Achievements.onQuestComplete(player, questId) Achievements.increment(player, "quests_completed", 1) end
function Achievements.onTaskComplete(player) Achievements.increment(player, "tasks_completed", 1) end
function Achievements.onNpcPurchase(player, gold) Achievements.increment(player, "npc_gold_spent", gold or 0) end