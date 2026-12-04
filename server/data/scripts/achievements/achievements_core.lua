Achievements = Achievements or {}

local StatsCache, UnlockedCache, ShowcaseCache, ShowcaseChangedCache = {}, {}, {}, {}
local OPCODE = 120
local SHOWCASE_COOLDOWN = 86400 -- 24 horas em segundos

local function persistStat(guid, statKey, value)
  db.query(string.format(
    "INSERT INTO player_achievement_stats (player_id, stat_key, value) VALUES (%d, %s, %d) ON DUPLICATE KEY UPDATE value = %d",
    guid, db.escapeString(statKey), value, value))
end
local function persistUnlock(guid, achievementId)
  db.query(string.format(
    "INSERT IGNORE INTO player_achievements (player_id, achievement_id, unlocked_at) VALUES (%d, %s, %d)",
    guid, db.escapeString(achievementId), os.time()))
end
local function persistShowcase(guid, achievementId, timestamp)
  db.query(string.format(
    "INSERT INTO player_achievement_showcase (player_id, achievement_id, updated_at) VALUES (%d, %s, %d) ON DUPLICATE KEY UPDATE achievement_id = %s, updated_at = %d",
    guid, db.escapeString(achievementId), timestamp, db.escapeString(achievementId), timestamp))
end

function Achievements.loadPlayer(player)
  local guid = player:getGuid()
  StatsCache[guid], UnlockedCache[guid], ShowcaseCache[guid], ShowcaseChangedCache[guid] = {}, {}, nil, 0

  local r = db.storeQuery("SELECT stat_key, value FROM player_achievement_stats WHERE player_id = " .. guid)
  if r then repeat StatsCache[guid][result.getString(r, "stat_key")] = result.getNumber(r, "value") until not result.next(r) result.free(r) end

  r = db.storeQuery("SELECT achievement_id FROM player_achievements WHERE player_id = " .. guid)
  if r then repeat UnlockedCache[guid][result.getString(r, "achievement_id")] = true until not result.next(r) result.free(r) end

  r = db.storeQuery("SELECT achievement_id, updated_at FROM player_achievement_showcase WHERE player_id = " .. guid)
  if r then
    ShowcaseCache[guid] = result.getString(r, "achievement_id")
    ShowcaseChangedCache[guid] = result.getNumber(r, "updated_at")
    result.free(r)
  end

  Achievements.setAbsolute(player, "player_level", player:getLevel())
end

function Achievements.unloadPlayer(player)
  local guid = player:getGuid()
  StatsCache[guid], UnlockedCache[guid], ShowcaseCache[guid], ShowcaseChangedCache[guid] = nil, nil, nil, nil
end

function Achievements.getStat(player, statKey)
  local guid = player:getGuid()
  return (StatsCache[guid] and StatsCache[guid][statKey]) or 0
end

function Achievements.isUnlocked(player, achievementId)
  local guid = player:getGuid()
  return UnlockedCache[guid] and UnlockedCache[guid][achievementId] == true
end

local function sendOpcode(player, action, data)
  local ok, encoded = pcall(json.encode, { action = action, data = data or {} })
  if ok then player:sendExtendedOpcode(OPCODE, encoded) end
end

local function unlock(player, def)
  local guid = player:getGuid()
  if UnlockedCache[guid][def.id] then return end
  UnlockedCache[guid][def.id] = true
  persistUnlock(guid, def.id)
  player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("You unlocked the achievement \"%s\"!", def.title))
  sendOpcode(player, "achievementUnlocked", { id = def.id, title = def.title, description = def.description, category = def.category })
end

local function checkUnlocks(player, statKey)
  local list = Achievements.ByStatKey[statKey]
  if not list then return end
  local current = Achievements.getStat(player, statKey)
  for _, def in ipairs(list) do
    if current >= def.target and not Achievements.isUnlocked(player, def.id) then unlock(player, def) end
  end
end

function Achievements.increment(player, statKey, amount)
  amount = amount or 1
  local guid = player:getGuid()
  if not StatsCache[guid] then Achievements.loadPlayer(player) end
  local newValue = (StatsCache[guid][statKey] or 0) + amount
  StatsCache[guid][statKey] = newValue
  persistStat(guid, statKey, newValue)
  checkUnlocks(player, statKey)
  return newValue
end

function Achievements.setAbsolute(player, statKey, value)
  local guid = player:getGuid()
  if not StatsCache[guid] then Achievements.loadPlayer(player) end
  local current = StatsCache[guid][statKey] or 0
  if value <= current then return current end
  StatsCache[guid][statKey] = value
  persistStat(guid, statKey, value)
  checkUnlocks(player, statKey)
  return value
end

-- =====================================================
-- SHOWCASE (com cooldown de 24h, e suporte a "none")
-- =====================================================
function Achievements.setShowcase(player, achievementId)
  local guid = player:getGuid()

  -- reselecionar o mesmo título já ativo não gasta cooldown
  if ShowcaseCache[guid] == achievementId then
    return true
  end

  local now = os.time()
  local lastChange = ShowcaseChangedCache[guid] or 0
  if lastChange > 0 and (now - lastChange) < SHOWCASE_COOLDOWN then
    return false, "Your title is on cooldown."
  end

  if achievementId == "none" then
    ShowcaseCache[guid] = "none"
    ShowcaseChangedCache[guid] = now
    persistShowcase(guid, "none", now)
    return true
  end

  if not Achievements.isUnlocked(player, achievementId) then
    return false, "You did not have this achievement yet."
  end

  ShowcaseCache[guid] = achievementId
  ShowcaseChangedCache[guid] = now
  persistShowcase(guid, achievementId, now)
  return true
end

-- retorna 0 se não há cooldown ativo, ou o timestamp unix de quando libera
function Achievements.getShowcaseCooldownUntil(player)
  local guid = player:getGuid()
  local lastChange = ShowcaseChangedCache[guid] or 0
  if lastChange == 0 then return 0 end
  local unlocksAt = lastChange + SHOWCASE_COOLDOWN
  if unlocksAt <= os.time() then return 0 end
  return unlocksAt
end

function Achievements.getShowcaseTitle(creature)
  if not creature or not creature:isPlayer() then return nil end
  local achId = ShowcaseCache[creature:getGuid()]
  local def = achId and Achievements.ById[achId]
  return def and def.title or nil
end

function Achievements.getProgressList(player)
  local guid = player:getGuid()
  local list = {}
  for _, def in ipairs(Achievements.Definitions) do
    local current = Achievements.getStat(player, def.statKey)
    list[#list + 1] = {
      id          = def.id,
      statKey     = def.statKey,
      category    = def.category,
      title       = def.title,
      description = def.description,
      requirement = def.requirement,
      target      = def.target,
      current     = math.min(current, def.target),
      unlocked    = Achievements.isUnlocked(player, def.id),
      showcased   = (ShowcaseCache[guid] == def.id)
    }
  end
  return list
end