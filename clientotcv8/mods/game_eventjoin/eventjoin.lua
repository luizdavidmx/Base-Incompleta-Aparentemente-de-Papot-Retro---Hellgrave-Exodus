local EVENT_JOIN_OPCODE = 201

local eventJoinWindow = nil
local currentEvent = nil
local timerEvent = nil

local function stopTimer()
  if timerEvent then
    removeEvent(timerEvent)
    timerEvent = nil
  end
end

local function formatTime(seconds)
  seconds = tonumber(seconds) or 0

  if seconds < 0 then
    seconds = 0
  end

  local minutes = math.floor(seconds / 60)
  local secs = seconds % 60

  return string.format('%02d:%02d', minutes, secs)
end

local function centerWindow()
  if not eventJoinWindow then
    return
  end

  local rootSize = rootWidget:getSize()
  local windowSize = eventJoinWindow:getSize()

  local x = math.floor((rootSize.width - windowSize.width) / 2)
  local y = math.floor((rootSize.height - windowSize.height) / 2)

  eventJoinWindow:setPosition({ x = x, y = y })
end

local function ensureWindow()
  if eventJoinWindow and not eventJoinWindow:isDestroyed() then
    return true
  end

  eventJoinWindow = g_ui.createWidget('EventJoinWindow', rootWidget)
  if not eventJoinWindow then
    return false
  end

  eventJoinWindow:hide()
  return true
end

local function sendOpcode(message)
  if not g_game.isOnline() then
    return
  end

  local protocol = g_game.getProtocolGame()
  if not protocol then
    return
  end

  protocol:sendExtendedOpcode(EVENT_JOIN_OPCODE, message)
end

local function updateTimer()
  stopTimer()

  if not eventJoinWindow or eventJoinWindow:isDestroyed() then
    return
  end

  if not currentEvent then
    return
  end

  local secondsLeft = currentEvent.endsAt - os.time()

  if secondsLeft <= 0 then
    modules.game_eventjoin.close()
    return
  end

  local timerLabel = eventJoinWindow:getChildById('timerLabel')
  if timerLabel then
    timerLabel:setText('Starts in: ' .. formatTime(secondsLeft))
  end

  timerEvent = scheduleEvent(updateTimer, 1000)
end

local function openEvent(id, name, endsAt)
  if not ensureWindow() then
    return
  end

  currentEvent = {
    id = id,
    name = name,
    endsAt = tonumber(endsAt) or os.time() + 300
  }

  eventJoinWindow:setText(name or 'Event')

  local messageLabel = eventJoinWindow:getChildById('messageLabel')
  if messageLabel then
    messageLabel:setText('The Event ' .. (name or 'Event') .. ' will start, you want to join?')
  end

  local errorLabel = eventJoinWindow:getChildById('errorLabel')
  if errorLabel then
    errorLabel:setText('')
  end

  eventJoinWindow:show()
  eventJoinWindow:raise()
  eventJoinWindow:focus()

  centerWindow()
  updateTimer()
end

local function closeEvent(id)
  if id and currentEvent and currentEvent.id ~= id then
    return
  end

  modules.game_eventjoin.close()
end

local function showMessage(id, message)
  if currentEvent and id and currentEvent.id ~= id then
    return
  end

  if not ensureWindow() then
    return
  end

  local errorLabel = eventJoinWindow:getChildById('errorLabel')
  if errorLabel then
    errorLabel:setText(message or 'You cannot join this event right now.')
  end

  eventJoinWindow:show()
  eventJoinWindow:raise()
end

local function parseOpcode(protocol, opcode, buffer)
  if opcode ~= EVENT_JOIN_OPCODE then
    return
  end

  if not buffer or buffer == '' then
    return
  end

  local parts = buffer:split('|')
  local action = parts[1]

  if action == 'OPEN' then
    if not parts[2] then
      return
    end

    local data = parts[2]:split(',')
    if #data >= 3 then
      openEvent(data[1], data[2], data[3])
    end
    return
  end

  if action == 'CLOSE' then
    closeEvent(parts[2])
    return
  end

  if action == 'MESSAGE' then
    if not parts[2] then
      return
    end

    local data = parts[2]:split(',')
    showMessage(data[1], data[2])
    return
  end

  if action == 'JOINED' then
    closeEvent(parts[2])
    return
  end
end

local function requestSync()
  if not g_game.isOnline() then
    return
  end

  sendOpcode('REQUEST')
end

local function onGameStart()
  ensureWindow()

  scheduleEvent(function()
    requestSync()
  end, 1500)
end

local function onGameEnd()
  stopTimer()

  if eventJoinWindow and not eventJoinWindow:isDestroyed() then
    eventJoinWindow:hide()
  end

  currentEvent = nil
end

function init()
  g_ui.importStyle('eventjoin.otui')

  connect(g_game, {
    onGameStart = onGameStart,
    onGameEnd = onGameEnd
  })

  ProtocolGame.registerExtendedOpcode(EVENT_JOIN_OPCODE, parseOpcode)

  if g_game.isOnline() then
    onGameStart()
  end
end

function terminate()
  disconnect(g_game, {
    onGameStart = onGameStart,
    onGameEnd = onGameEnd
  })

  ProtocolGame.unregisterExtendedOpcode(EVENT_JOIN_OPCODE)

  stopTimer()

  if eventJoinWindow and not eventJoinWindow:isDestroyed() then
    eventJoinWindow:destroy()
  end

  eventJoinWindow = nil
  currentEvent = nil
end

function join()
  if not currentEvent or not currentEvent.id then
    return
  end

  local errorLabel = eventJoinWindow and eventJoinWindow:getChildById('errorLabel')
  if errorLabel then
    errorLabel:setText('')
  end

  sendOpcode('JOIN|' .. currentEvent.id)
end

function close()
  stopTimer()

  if eventJoinWindow and not eventJoinWindow:isDestroyed() then
    eventJoinWindow:hide()
  end

  currentEvent = nil
end

modules.game_eventjoin = {
  join = join,
  close = close
}