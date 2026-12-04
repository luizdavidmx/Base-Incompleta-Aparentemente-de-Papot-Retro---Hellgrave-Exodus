local OPCODE = 110

local openTasksButton = nil

local tasksWindow = nil

local function getTaskContainer()
  local bt = modules.game_bestiarytracker and modules.game_bestiarytracker.BestiaryTracker
  if not bt or not bt.getTasksContainer then
    return nil
  end
  return bt.getTasksContainer()
end

local jsonData = ""
local config = {}
local tasks = {}
local activeTasks = {}
local playerLevel = 0

-- Cooldowns: [taskId] = timestamp (os.time() do client) em que a task libera
local cooldowns = {}
local cooldownUpdateEvent = nil

local RewardType = {
  Points = 1,
  Experience = 2,
  Gold = 3,
  Item = 4,
  Storage = 5,
  Teleport = 6
}

function formatTaskKills(value)
  value = tonumber(value) or 0

  if value % 1 == 0 then
    return tostring(math.floor(value))
  end

  return string.format("%.2f", value):gsub("0+$", ""):gsub("%.$", "")
end

-- Formata segundos restantes de cooldown em texto legível
function formatCooldownTime(seconds)
  seconds = math.max(0, math.floor(seconds))

  local hours = math.floor(seconds / 3600)
  local minutes = math.floor((seconds % 3600) / 60)
  local secs = seconds % 60

  if hours > 0 then
    return string.format("%dh %02dmin", hours, minutes)
  elseif minutes > 0 then
    return string.format("%dmin %02ds", minutes, secs)
  end

  return secs .. "s"
end

function init()
  connect(
    g_game,
    {
      onGameStart = create,
      onGameEnd = destroy
    }
  )

  ProtocolGame.registerExtendedOpcode(OPCODE, onExtendedOpcode)

  if g_game.isOnline() then
    create()
  end
end

function terminate()
  disconnect(
    g_game,
    {
      onGameStart = create,
      onGameEnd = destroy
    }
  )

  ProtocolGame.unregisterExtendedOpcode(OPCODE, onExtendedOpcode)

  destroy()
end

function create()
  if not openTasksButton then
    openTasksButton = modules.client_topmenu.addLeftButton(
      "openTasksButton",
      tr("Open Tasks Panel"),
      "/images/topbuttons/task",
      toggleTasksPanel
    )

    openTasksButton:setOn(true)
  end

  if not tasksWindow then
    tasksWindow = g_ui.displayUI("tasks")
    tasksWindow:hide()
    tasksWindow.info.kills.bar.scroll.onValueChange = onKillsValueChange
  end
end

function toggleTasksPanel()
  local protocolGame = g_game.getProtocolGame()

  if protocolGame then
    local tasksPanel = tasksWindow.tasksList

    if tasksPanel and #tasksPanel:getChildren() <= 0 then
      local container = getTaskContainer()
      if container then
        container:destroyChildren()
      end
      protocolGame:sendExtendedOpcode(OPCODE, json.encode({
        action = "toggleTask"
      }))
    end
  end

  if tasksWindow:isVisible() then
    tasksWindow:hide()
  else
    tasksWindow:show()
    tasksWindow:raise()
    tasksWindow:focus()
  end
end

function destroy()
  if openTasksButton then
    openTasksButton:destroy()
    openTasksButton = nil
  end

  if tasksWindow then
    tasksWindow:destroy()
    tasksWindow = nil
  end

  stopCooldownTicker()

  config = {}
  tasks = {}
  activeTasks = {}
  cooldowns = {}
  playerLevel = 0
  jsonData = ""
end

function onExtendedOpcode(protocol, code, buffer)
  if code ~= OPCODE then
    return
  end

  local char = buffer:sub(1, 1)
  local endData = false
  local partialData = false

  if char == "S" then
    jsonData = ""
    partialData = true
    buffer = buffer:sub(2)
    jsonData = jsonData .. buffer
  elseif char == "P" then
    partialData = true
    buffer = buffer:sub(2)
    jsonData = jsonData .. buffer
  elseif char == "E" then
    partialData = true
    endData = true
    buffer = buffer:sub(2)
    jsonData = jsonData .. buffer
  end

  if partialData and not endData then
    return
  end

  local finalBuffer = endData and jsonData or buffer

  local json_status, json_data = pcall(function()
    return json.decode(finalBuffer)
  end)

  if endData then
    jsonData = ""
  end

  if not json_status then
    g_logger.error("[Tasks] JSON error: " .. tostring(json_data))
    return
  end

  local action = json_data.action
  local data = json_data.data

  if action == "config" then
    onTasksConfig(data)
  elseif action == "tasks" then
    onTasksList(data)
  elseif action == "active" then
    onTasksActive(data)
  elseif action == "update" then
    onTaskUpdate(data)
  elseif action == "cooldowns" then
    onTasksCooldowns(data)
  elseif action == "cooldown" then
    onTaskCooldownUpdate(data)
  elseif action == "points" then
  elseif action == "open" then
    show()
  elseif action == "close" then
    hide()
  end
end

function onTasksConfig(data)
  config = data

  if not tasksWindow then
    return
  end

  tasksWindow.info.kills.bar.min:setText(config.kills.Min)
  tasksWindow.info.kills.bar.max:setText(config.kills.Max)
  tasksWindow.info.kills.bar.scroll:setRange(config.kills.Min, config.kills.Max)
  tasksWindow.info.kills.bar.scroll:setValue(config.kills.Min)
end

function onTasksList(data)
  tasks = data

  if not tasksWindow then
    return
  end

  tasksWindow.tasksList:destroyChildren()

  local localPlayer = g_game.getLocalPlayer()

  if not localPlayer then
    return
  end

  local level = localPlayer:getLevel()

  for taskId, task in ipairs(data) do
    local widget = g_ui.createWidget("TaskMenuEntry", tasksWindow.tasksList)
    widget:setId(taskId)

    local outfit = task.outfits[1]

    if outfit then
      outfit.shader = "default"
      widget.preview:setOutfit(outfit)
      widget.preview:setCenter(true)
    end

    widget.info.title:setText(task.name)
    widget.info.level:setText("Level " .. task.lvl)

    if not (task.lvl >= level - config.range and task.lvl <= level + config.range) then
      widget.info.bonus:hide()
    end
  end

  tasksWindow.tasksList.onChildFocusChange = onTaskSelected
  onTaskSelected(nil, tasksWindow.tasksList:getChildByIndex(1))

  playerLevel = level

  updateCooldownDisplay()
end

function onTasksActive(data)
  local container = getTaskContainer()
  if not container then
    return
  end

  container:destroyChildren()
  activeTasks = {}

  for _, active in ipairs(data) do
    local task = tasks[active.taskId]

    if task then
      local widget = g_ui.createWidget("TrackerButton", container)
      widget:setId(active.taskId)

      local outfit = task.outfits[1]

      if outfit then
        outfit.shader = "default"
        widget.creature:setOutfit(outfit)
        widget.creature:setCenter(true)
      end

      if task.name:len() > 12 then
        widget.label:setText(task.name:sub(1, 9) .. "...")
      else
        widget.label:setText(task.name)
      end

      local displayKills = active.killsDecimal or active.kills or 0

      widget.kills:setText(formatTaskKills(displayKills) .. "/" .. active.required)

      local percent = displayKills * 100 / active.required
      setBarPercent(widget, percent)

      widget.onMouseRelease = onTrackerClick
      activeTasks[active.taskId] = true
    end
  end
end

function onTaskUpdate(data)
  local container = getTaskContainer()
  if not container then
    return
  end

  local widget = container[tostring(data.taskId)]
  local task = tasks[data.taskId]

  if not task then
    g_logger.error("[Tasks] Task not found for taskId: " .. tostring(data.taskId))
    return
  end

  if data.status == 1 then
    if not widget then
      widget = g_ui.createWidget("TrackerButton", container)
      widget:setId(data.taskId)

      local outfit = task.outfits[1]

      if outfit then
        outfit.shader = "default"
        widget.creature:setOutfit(outfit)
        widget.creature:setCenter(true)
      end

      if task.name:len() > 12 then
        widget.label:setText(task.name:sub(1, 9) .. "...")
      else
        widget.label:setText(task.name)
      end

      widget.onMouseRelease = onTrackerClick
      activeTasks[data.taskId] = true
    end

    local displayKills = data.killsDecimal or data.kills or 0

    widget.kills:setText(formatTaskKills(displayKills) .. "/" .. data.required)

    local percent = displayKills * 100 / data.required
    setBarPercent(widget, percent)

  elseif data.status == 2 then
    activeTasks[data.taskId] = nil

    if widget then
      widget:destroy()
    end
  end

  if tasksWindow and tasksWindow.tasksList then
    local focused = tasksWindow.tasksList:getFocusedChild()

    if focused then
      local taskId = tonumber(focused:getId())

      if taskId == data.taskId then
        refreshTaskButtons(taskId)
      end
    end
  end
end

-- Recebe o snapshot inicial (login) de todas as tasks em cooldown
function onTasksCooldowns(data)
  cooldowns = {}

  local now = os.time()

  for _, entry in ipairs(data) do
    cooldowns[entry.taskId] = now + entry.remaining
  end

  updateCooldownDisplay()
  startCooldownTicker()
end

-- Recebe atualização de cooldown de uma única task (ex: acabou de completar)
function onTaskCooldownUpdate(data)
  local now = os.time()

  if data.remaining and data.remaining > 0 then
    cooldowns[data.taskId] = now + data.remaining
  else
    cooldowns[data.taskId] = nil
  end

  updateCooldownDisplay()
  startCooldownTicker()
end

function getTaskCooldownRemaining(taskId)
  local expiresAt = cooldowns[taskId]

  if not expiresAt then
    return 0
  end

  local remaining = expiresAt - os.time()

  return remaining > 0 and remaining or 0
end

function startCooldownTicker()
  if cooldownUpdateEvent then
    return
  end

  cooldownUpdateEvent = cycleEvent(updateCooldownDisplay, 1000)
end

function stopCooldownTicker()
  if cooldownUpdateEvent then
    removeEvent(cooldownUpdateEvent)
    cooldownUpdateEvent = nil
  end
end

-- Atualiza visual (lista + botões) com base no estado atual de cooldowns
function updateCooldownDisplay()
  if not tasksWindow then
    stopCooldownTicker()
    return
  end

  local hasActiveCooldown = false

  local children = tasksWindow.tasksList:getChildren()

  for _, child in ipairs(children) do
    local taskId = tonumber(child:getId())
    local remaining = getTaskCooldownRemaining(taskId)

    if remaining > 0 then
      hasActiveCooldown = true
      child.info.cooldown:setText("Cooldown:" .. formatCooldownTime(remaining))
      child.info.cooldown:show()
      child:setEnabled(false)
      child.preview:setOpacity(0.4)
    else
      child.info.cooldown:hide()
      child:setEnabled(true)
      child.preview:setOpacity(1.0)
      cooldowns[taskId] = nil
    end
  end

  local focused = tasksWindow.tasksList:getFocusedChild()

  if focused then
    refreshTaskButtons(tonumber(focused:getId()))
  end

  if not hasActiveCooldown then
    stopCooldownTicker()
  end
end

-- Centraliza a lógica de qual botão mostrar (Start / Cancel / Cooldown) pra task focada
function refreshTaskButtons(taskId)
  if not tasksWindow then
    return
  end

  local remaining = getTaskCooldownRemaining(taskId)

  if remaining > 0 then
    tasksWindow.start:hide()
    tasksWindow.cancel:hide()
    tasksWindow.cooldownInfo:setText("Cooldown:" .. formatCooldownTime(remaining))
    tasksWindow.cooldownInfo:show()
  elseif activeTasks[taskId] then
    tasksWindow.start:hide()
    tasksWindow.cancel:show()
    tasksWindow.cooldownInfo:hide()
  else
    tasksWindow.start:show()
    tasksWindow.cancel:hide()
    tasksWindow.cooldownInfo:hide()
  end
end

function onTrackerClick(widget, mousePosition, mouseButton)
  local taskId = tonumber(widget:getId())
  local menu = g_ui.createWidget("PopupMenu")

  menu:setGameMenu(true)

  menu:addOption(
    "Abandon this task",
    function()
      cancel(taskId)
    end
  )

  menu:display(mousePosition)

  return true
end

function setBarPercent(widget, percent)
  percent = tonumber(percent) or 0

  if percent > 100 then
    percent = 100
  elseif percent < 0 then
    percent = 0
  end

  if percent > 92 then
    widget.killsBar:setBackgroundColor("#00BC00")
  elseif percent > 60 then
    widget.killsBar:setBackgroundColor("#50A150")
  elseif percent > 30 then
    widget.killsBar:setBackgroundColor("#A1A100")
  elseif percent > 8 then
    widget.killsBar:setBackgroundColor("#BF0A0A")
  elseif percent > 3 then
    widget.killsBar:setBackgroundColor("#910F0F")
  else
    widget.killsBar:setBackgroundColor("#850C0C")
  end

  widget.killsBar:setPercent(percent)
end

function onTaskSelected(parent, child, reason)
  if not child then
    return
  end

  local taskId = tonumber(child:getId())
  local task = tasks[taskId]

  if not task then
    return
  end

  tasksWindow.info.rewards:destroyChildren()

  for _, reward in ipairs(task.rewards) do
    local widget = g_ui.createWidget("Label", tasksWindow.info.rewards)
    widget:setTextAlign(AlignCenter)

    if reward.type == RewardType.Points then
      widget:setText("Tasks Points: " .. reward.value)
    elseif reward.type == RewardType.Experience then
      widget:setText("Experience: " .. reward.value)
    elseif reward.type == RewardType.Gold then
      widget:setText("Gold: " .. reward.value)
    elseif reward.type == RewardType.Item then
      widget:setText(reward.amount .. "x " .. reward.name)
    elseif reward.type == RewardType.Storage then
      widget:setText(reward.desc)
    elseif reward.type == RewardType.Teleport then
      widget:setText("Teleport to " .. reward.desc)
    end
  end

  tasksWindow.info.monsters:destroyChildren()

  for id, monster in ipairs(task.mobs) do
    local widget = g_ui.createWidget("UICreature", tasksWindow.info.monsters)
    local outfit = task.outfits[id]

    if outfit then
      outfit.shader = "default"
      widget:setOutfit(outfit)
    end

    widget:setCenter(true)
    widget:setPhantom(false)
    widget:setTooltip(monster)
  end

  refreshTaskButtons(taskId)
end

function onKillsValueChange(widget, value, delta)
  tasksWindow.info.kills.bar.value:setText(value)

  local focused = tasksWindow.tasksList:getFocusedChild()

  if not focused then
    return
  end

  local taskId = tonumber(focused:getId())
  local task = tasks[taskId]

  if not task then
    return
  end

  local bonus = math.floor(math.max(0, value - config.bonus) / config.bonus)

  if bonus == 0 then
    tasksWindow.info.kills.bonuses.none:show()
    tasksWindow.info.kills.bonuses.points:hide()
    tasksWindow.info.kills.bonuses.exp:hide()
    tasksWindow.info.kills.bonuses.gold:hide()
  else
    tasksWindow.info.kills.bonuses.none:hide()
    tasksWindow.info.kills.bonuses.points:hide()
    tasksWindow.info.kills.bonuses.exp:hide()
    tasksWindow.info.kills.bonuses.gold:hide()

    for _, reward in ipairs(task.rewards) do
      if reward.type == RewardType.Points then
        local finalBonus = bonus * config.points
        tasksWindow.info.kills.bonuses.points:show()
        tasksWindow.info.kills.bonuses.points:setText("+" .. finalBonus .. "% Tasks Points")
      elseif reward.type == RewardType.Experience then
        local finalBonus = bonus * config.exp
        tasksWindow.info.kills.bonuses.exp:show()
        tasksWindow.info.kills.bonuses.exp:setText("+" .. finalBonus .. "% Exp")
      elseif reward.type == RewardType.Gold then
        local finalBonus = bonus * config.gold
        tasksWindow.info.kills.bonuses.gold:show()
        tasksWindow.info.kills.bonuses.gold:setText("+" .. finalBonus .. "% Gold")
      end
    end
  end
end

function onSearch()
  scheduleEvent(
    function()
      if not tasksWindow then
        return
      end

      local searchInput = tasksWindow.searchInput
      local text = searchInput:getText():lower()

      if text:len() >= 1 then
        local children = tasksWindow.tasksList:getChildren()

        for i, child in ipairs(children) do
          local found = false

          if tasks[i] then
            for _, mob in ipairs(tasks[i].mobs) do
              if mob:lower():find(text) then
                found = true
                break
              end
            end
          end

          if found then
            child:show()
          else
            child:hide()
          end
        end
      else
        local children = tasksWindow.tasksList:getChildren()

        for _, child in ipairs(children) do
          child:show()
        end
      end
    end,
    50
  )
end

function start()
  local focused = tasksWindow.tasksList:getFocusedChild()

  if not focused then
    return
  end

  local taskId = tonumber(focused:getId())

  if getTaskCooldownRemaining(taskId) > 0 then
    return
  end

  local kills = tasksWindow.info.kills.bar.scroll:getValue()

  local protocolGame = g_game.getProtocolGame()

  if protocolGame then
    protocolGame:sendExtendedOpcode(OPCODE, json.encode({
      action = "start",
      data = {
        taskId = taskId,
        kills = kills
      }
    }))
  end
end

function cancel(taskId)
  if not taskId then
    local focused = tasksWindow.tasksList:getFocusedChild()

    if not focused then
      return
    end

    taskId = tonumber(focused:getId())
  end

  local protocolGame = g_game.getProtocolGame()

  if protocolGame then
    protocolGame:sendExtendedOpcode(OPCODE, json.encode({
      action = "cancel",
      data = taskId
    }))
  end
end


function toggle()
  if not tasksWindow then
    return
  end

  if tasksWindow:isVisible() then
    return hide()
  end

  show()
end

function show()
  if not tasksWindow then
    return
  end

  local localPlayer = g_game.getLocalPlayer()

  if localPlayer then
    local level = localPlayer:getLevel()

    if playerLevel ~= level then
      local children = tasksWindow.tasksList:getChildren()

      for taskId, child in ipairs(children) do
        local task = tasks[taskId]

        if task and task.lvl >= level - config.range and task.lvl <= level + config.range then
          child.info.bonus:show()
        else
          child.info.bonus:hide()
        end
      end

      playerLevel = level
    end
  end

  updateCooldownDisplay()

  local focused = tasksWindow.tasksList:getFocusedChild()

  if focused then
    refreshTaskButtons(tonumber(focused:getId()))
  end

  tasksWindow:show()
  tasksWindow:raise()
  tasksWindow:focus()
end

function hide()
  if not tasksWindow then
    return
  end

  tasksWindow:hide()
end
