local OPCODE = 9
local MODULE_NAME = "daily_rewards"

local baseStorage = 92000
local minLevel = 8

local dayNames = {
  "Monday",
  "Tuesday",
  "Wednesday",
  "Thursday",
  "Friday",
  "Saturday",
  "Sunday"
}

local TRAINING_WANDS = {
  {
    key = "wand_1",
    name = "Training Sword",
    clientId = 25088,
    serverId = 27744,
    amount = 1,
    charges = 14400
  },
  {
    key = "wand_2",
    name = "Training Axe",
    clientId = 25089,
    serverId = 27745,
    amount = 1,
    charges = 14400
  },
  {
    key = "wand_3",
    name = "Training Club",
    clientId = 25090,
    serverId = 27746,
    amount = 1,
    charges = 14400
  },
  {
    key = "wand_4",
    name = "Training Bow",
    clientId = 25091,
    serverId = 27747,
    amount = 1,
    charges = 14400
  },
  {
    key = "wand_5",
    name = "Training Rod",
    clientId = 25092,
    serverId = 27748,
    amount = 1,
    charges = 14400
  },
  {
    key = "wand_6",
    name = "Training Wand",
    clientId = 25093,
    serverId = 27749,
    amount = 1,
    charges = 14400
  },
  {
    key = "wand_7",
    name = "Training Wraps",
    clientId = 25803,
    serverId = 28459,
    amount = 1,
    charges = 14400
  },
  {
    key = "shield_8",
    name = "Training Shield",
    clientId = 25104,
    serverId = 27760,
    amount = 1,
    charges = 14400
  }
}

local POTION_OPTIONS = {
  {
    key = "life_fluid",
    name = "Life Fluid",
    clientId = 25672,
    serverId = 28328,
    amount = 20
  },
  {
    key = "mana_fluid",
    name = "Mana Fluid",
    clientId = 25671,
    serverId = 28327,
    amount = 20
  }
}

local dailyRewards = {
  [1] = {
    type = "choice",
    title = "Choose your training weapon",
    display = {
      clientId = 25092,
      amount = 1,
      text = "Training Weapons"
    },
    options = TRAINING_WANDS
  },

  [2] = {
    type = "item",
    display = {
      clientId = 25752,
      serverId = 28408,
      amount = 1,
      text = "XP Boost"
    }
  },

  [3] = {
    type = "choice",
    title = "Choose your training weapon",
    display = {
      clientId = 25092,
      amount = 1,
      text = "Training Weapons"
    },
    options = TRAINING_WANDS
  },

  [4] = {
    type = "choice",
    title = "Choose your potion",
    display = {
      clientId = 25671,
      amount = 20,
      text = "20 Potions"
    },
    options = POTION_OPTIONS
  },

  [5] = {
    type = "item",
    display = {
      clientId = 25670,
      serverId = 28326,
      amount = 1,
      text = "Loot Boost"
    }
  },

  [6] = {
    type = "item",
    display = {
      clientId = 25754,
      serverId = 28410,
      amount = 1,
      text = "Skill Boost"
    }
  },

  [7] = {
    type = "item",
    display = {
      clientId = 25675,
      serverId = 28331,
      amount = 1,
      text = "Global XP Boost"
    }
  }
}

local function getWeekdayIndex()
  local w = os.date("*t").wday
  if w == 1 then
    return 7
  end
  return w - 1
end

local function getStorageForDay(dayIndex)
  return baseStorage + dayIndex
end

local function getTodayKey()
  return tonumber(os.date("%Y%m%d"))
end

local function wasClaimedToday(value)
  value = tonumber(value) or 0
  return value == getTodayKey()
end

local function secondsUntilMidnight()
  local now = os.time()
  local t = os.date("*t", now)

  t.hour = 0
  t.min = 0
  t.sec = 0

  local nextMidnight = os.time(t) + 86400
  return math.max(0, nextMidnight - now)
end

local function secondsUntilNextWeekday(targetDay)
  local now = os.time()
  local currentDay = getWeekdayIndex()

  local daysAhead = targetDay - currentDay
  if daysAhead <= 0 then
    daysAhead = daysAhead + 7
  end

  local t = os.date("*t", now)
  t.hour = 0
  t.min = 0
  t.sec = 0

  local targetTime = os.time(t) + daysAhead * 86400
  return math.max(0, targetTime - now)
end

local function sendOpcode(player, action, data)
  player:sendExtendedOpcode(OPCODE, json.encode({
    action = action,
    data = data or {}
  }))
end

local function sendMessage(player, message)
  player:sendTextMessage(MESSAGE_INFO_DESCR, message)

  sendOpcode(player, "DailyRewardMessage", {
    message = message
  })
end

local function giveItemToPlayer(player, id, amount, charges, bindOwner)
  amount = tonumber(amount) or 1
  charges = tonumber(charges) or 0

  if charges > 0 then
    local ok, ret = pcall(function()
      local item = Game.createItem(id, 1)
      if not item then
        return false
      end

      item:setAttribute(ITEM_ATTRIBUTE_CHARGES, charges)

      if bindOwner then
        item:setCustomAttribute("daily_owner_guid", player:getGuid())
        item:setCustomAttribute("daily_owner_name", player:getName())
      end

      local result = player:addItemEx(item, true)
      if result ~= RETURNVALUE_NOERROR then
        item:remove()
        return false
      end

      return true
    end)

    if ok and ret then
      return true
    end

    local okFallback, retFallback = pcall(function()
      return player:addItem(id, charges)
    end)

    if okFallback and retFallback then
      return true
    end

    return false
  end

  local ok, ret = pcall(function()
    return player:addItem(id, amount)
  end)

  if ok and ret then
    return true
  end

  return false
end

local function findOption(options, choiceKey)
  if not options or not choiceKey then
    return nil
  end

  for _, option in ipairs(options) do
    if option.key == choiceKey then
      return option
    end
  end

  return nil
end

local function buildChoiceData(cfg)
  if not cfg or not cfg.options then
    return nil
  end

  local options = {}

  for _, option in ipairs(cfg.options) do
    table.insert(options, {
      key = option.key,
      name = option.name,
      clientId = option.clientId,
      amount = option.amount or 1,
      charges = option.charges or 0
    })
  end

  return {
    title = cfg.title or "Choose your reward",
    options = options
  }
end

local function sendDailyInfo(player)
  local nowDay = getWeekdayIndex()
  local daysData = {}

  for i = 1, 7 do
    local cfg = dailyRewards[i]
    local stor = getStorageForDay(i)
    local lastClaim = player:getStorageValue(stor)
    local claimed = wasClaimedToday(lastClaim)

    local claimable = false
    local cooldown = 0

    if i == nowDay then
      if claimed then
        cooldown = secondsUntilNextWeekday(i)
      else
        claimable = true
        cooldown = secondsUntilMidnight()
      end
    else
      cooldown = secondsUntilNextWeekday(i)
    end

    local rewardsForClient = {}

    if cfg and cfg.display then
      table.insert(rewardsForClient, {
        id = cfg.display.clientId,
        amount = cfg.display.amount or 1,
        text = cfg.display.text or ""
      })
    end

    table.insert(daysData, {
      dayIndex = i,
      name = dayNames[i],
      claimed = claimed,
      claimable = claimable,
      cooldown = cooldown,
      rewards = rewardsForClient,
      choice = buildChoiceData(cfg)
    })
  end

  sendOpcode(player, "DailyRewardsInformation", {
    today = nowDay,
    days = daysData
  })
end

local function collectDaily(player, dayIndex, choiceKey)
  local today = getWeekdayIndex()

  if dayIndex ~= today then
    sendMessage(player, "This reward is only available today.")
    return false
  end

  if player:getLevel() < minLevel then
    sendOpcode(player, "DailyLevelTooLow", {
      required = minLevel
    })
    return false
  end

  local stor = getStorageForDay(dayIndex)
  local lastClaim = player:getStorageValue(stor)

  if wasClaimedToday(lastClaim) then
    sendMessage(player, "You already collected today's reward.")
    return false
  end

  local cfg = dailyRewards[dayIndex]
  if not cfg then
    sendMessage(player, "Reward configuration not found.")
    return false
  end

  if cfg.type == "choice" then
    local option = findOption(cfg.options, choiceKey)

    if not option then
      sendOpcode(player, "DailyChoiceRequired", {
        dayIndex = dayIndex
      })
      return false
    end

    local bindOwner = option.charges and option.charges > 0

    if not giveItemToPlayer(player, option.serverId, option.amount or 1, option.charges or 0, bindOwner) then
      sendMessage(player, "Inventory full!")
      return false
    end

    player:setStorageValue(stor, getTodayKey())
    sendMessage(player, "Reward collected: " .. option.name .. ".")
    return true
  end

  if cfg.type == "item" then
    local reward = cfg.display

    if not reward or not reward.serverId then
      sendMessage(player, "Reward item not configured.")
      return false
    end

    if not giveItemToPlayer(player, reward.serverId, reward.amount or 1, reward.charges or 0) then
      sendMessage(player, "Inventory full!")
      return false
    end

    player:setStorageValue(stor, getTodayKey())
    sendMessage(player, "Reward collected!")
    return true
  end

  sendMessage(player, "Invalid reward type.")
  return false
end

local Event = CreatureEvent(MODULE_NAME)

function Event.onExtendedOpcode(player, opcode, buffer)
  if opcode ~= OPCODE then
    return
  end

  local ok, data = pcall(json.decode, buffer)
  if not ok or not data or not data.action then
    return
  end

  if data.action == "requestDaily" then
    sendDailyInfo(player)
    return
  end

  if data.action == "claimDaily" then
    local dayIndex = tonumber(data.data and data.data.dayIndex)
    local choiceKey = data.data and data.data.choiceKey or nil

    if dayIndex and dayIndex >= 1 and dayIndex <= 7 then
      collectDaily(player, dayIndex, choiceKey)
    end

    sendDailyInfo(player)
    return
  end
end

Event:register()