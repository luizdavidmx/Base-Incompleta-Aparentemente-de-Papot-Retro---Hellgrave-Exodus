local OPCODE = 142

local window = nil
local onlineList = nil
local verifiedList = nil
local refreshEvent = nil

local onlinePlayers = {} -- [{ name=, status= }, ...] -- ultimo snapshot recebido do server
local verifiedSet = {}   -- [name] = true -- só existe no client, sobrevive a refresh
local activeFilter = 'ALL' -- 'ALL' | 0 | 1 | 2 -- filtra só a lista Online, nao mexe em Verificados

local STATUS_TEXT = {
  [0] = 'N/A',
  [1] = 'Idle',
  [2] = 'Pegando XP'
}

local STATUS_COLOR = {
  [0] = '#AAAAAA',
  [1] = '#FF8C00',
  [2] = '#33CC33'
}

local FILTER_ACTIVE_COLOR = '#FFD700'
local FILTER_INACTIVE_COLOR = '#FFFFFF'
local filterButtons = {} -- ['ALL'|0|1|2] = widget, preenchido em createWindow()

local function sendPacket(action, data)
  local proto = g_game.getProtocolGame()
  if proto then
    proto:sendExtendedOpcode(OPCODE, json.encode({ action = action, data = data or {} }))
  end
end

local function requestPanel()
  sendPacket('requestPanel')
end

local function startAutoRefresh()
  if refreshEvent then
    removeEvent(refreshEvent)
  end
  -- atualiza status (idle/xp) sozinho a cada 5s enquanto a janela tiver aberta
  refreshEvent = cycleEvent(function() requestPanel() end, 5000)
end

local function stopAutoRefresh()
  if refreshEvent then
    removeEvent(refreshEvent)
    refreshEvent = nil
  end
end

local function destroyWindow()
  stopAutoRefresh()
  if window then
    window:destroy()
    window = nil
    onlineList = nil
    verifiedList = nil
  end
end

local function rw(id)
  if not window then return nil end
  return window:recursiveGetChildById(id)
end

local function goToPlayer(name)
  g_game.talk('/goto ' .. name)
end

local function updateFilterButtons()
  for key, btn in pairs(filterButtons) do
    if btn then
      btn:setColor(key == activeFilter and FILTER_ACTIVE_COLOR or FILTER_INACTIVE_COLOR)
    end
  end
end

local function refreshLists()
  if not onlineList or not verifiedList then
    return
  end

  onlineList:destroyChildren()
  verifiedList:destroyChildren()

  for _, data in ipairs(onlinePlayers) do
    if verifiedSet[data.name] then
      local row = g_ui.createWidget('CMPanelVerifiedRow', verifiedList)
      row:getChildById('name'):setText(data.name)
      row:getChildById('removeButton').onClick = function()
        verifiedSet[data.name] = nil
        refreshLists()
      end
    elseif activeFilter == 'ALL' or data.status == activeFilter then
      local row = g_ui.createWidget('CMPanelRow', onlineList)
      row:getChildById('name'):setText(data.name)

      local statusLabel = row:getChildById('status')
      statusLabel:setText(STATUS_TEXT[data.status] or '')
      statusLabel:setColor(STATUS_COLOR[data.status] or '#FFFFFF')

      row:getChildById('gotoButton').onClick = function()
        goToPlayer(data.name)
      end

      local checkbox = row:getChildById('checkbox')
      checkbox.onCheckChange = function(widget, checked)
        if checked then
          verifiedSet[data.name] = true
          refreshLists()
        end
      end
    end
  end
end

local function setFilter(value)
  activeFilter = value
  updateFilterButtons()
  refreshLists()
end

local function resetScroll()
  scheduleEvent(function()
    local onlineBar = rw('onlineScrollBar')
    if onlineBar then onlineBar:setValue(0) end

    local verifiedBar = rw('verifiedScrollBar')
    if verifiedBar then verifiedBar:setValue(0) end
  end, 0)
end

local function createWindow()
  window = g_ui.displayUI('cmpanel')
  window:raise()
  window:focus()

  onlineList = rw('onlineList')
  verifiedList = rw('verifiedList')

  rw('refreshButton').onClick = function() requestPanel() end
  rw('clearButton').onClick = function()
    verifiedSet = {}
    refreshLists()
  end
  rw('closeButton').onClick = function()
    window:hide()
    stopAutoRefresh()
  end

  filterButtons = {
    ['ALL'] = rw('filterAllButton'),
    [2] = rw('filterXpButton'),
    [1] = rw('filterIdleButton'),
    [0] = rw('filterNaButton')
  }
  filterButtons['ALL'].onClick = function() setFilter('ALL') end
  filterButtons[2].onClick = function() setFilter(2) end
  filterButtons[1].onClick = function() setFilter(1) end
  filterButtons[0].onClick = function() setFilter(0) end
  updateFilterButtons()
end

function toggle()
  if window then
    if window:isVisible() then
      window:hide()
      stopAutoRefresh()
    else
      window:show()
      window:raise()
      window:focus()
      startAutoRefresh()
      requestPanel()
    end
  else
    requestPanel()
  end
end

local function onGameEnd()
  destroyWindow()
  onlinePlayers = {}
  verifiedSet = {}
end

function onExtendedOpcode(protocol, opcode, buffer)
  if opcode ~= OPCODE then
    return
  end

  local ok, packet = pcall(function() return json.decode(buffer) end)
  if not ok or not packet then
    return
  end

  if packet.action == 'panelData' then
    local payload = packet.data or {}
    onlinePlayers = payload.players or {}

    local isNewWindow = not window
    if isNewWindow then
      createWindow()
    end

    window:show()
    window:raise()
    window:focus()
    startAutoRefresh()
    refreshLists()

    if isNewWindow then
      resetScroll()
    end
  end
end

function init()
  ProtocolGame.registerExtendedOpcode(OPCODE, onExtendedOpcode)
  connect(g_game, { onGameEnd = onGameEnd })
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(OPCODE, onExtendedOpcode)
  disconnect(g_game, { onGameEnd = onGameEnd })
  destroyWindow()
end

modules.game_cmpanel = {
  toggle = toggle
}