local HUNTED_OPCODE = 77

local huntedContainer = nil
local huntedScroll = nil
local huntedEntries = {}
local localRefreshEvent = nil

local function compactNumber(value)
  value = tonumber(value) or 0

  if value >= 1000000 then
    local n = value / 1000000
    if math.floor(n) == n then
      return string.format('%dM', n)
    end
    return string.format('%.1fM', n)
  end

  if value >= 1000 then
    local n = value / 1000
    if math.floor(n) == n then
      return string.format('%dK', n)
    end
    return string.format('%.1fK', n)
  end

  return tostring(value)
end

local function formatReward(reward, currency)
  reward = tonumber(reward) or 0
  currency = tonumber(currency) or 0

  if currency == 1 then
    return compactNumber(reward) .. ' GOLD'
  elseif currency == 2 then
    return compactNumber(reward) .. ' PPs'
  elseif currency == 3 then
    return compactNumber(reward) .. ' COINS'
  end

  return tostring(reward)
end

local function getMapPanel()
  if modules.game_interface and modules.game_interface.getMapPanel then
    return modules.game_interface.getMapPanel()
  end
  return nil
end

local function ensureContainer()
  local mapPanel = getMapPanel()
  if not mapPanel then
    return false
  end

  if huntedContainer and huntedContainer:isDestroyed() then
    huntedContainer = nil
    huntedScroll = nil
  end

  if huntedScroll and huntedScroll:isDestroyed() then
    huntedScroll = nil
  end

  if not huntedContainer then
    huntedContainer = g_ui.createWidget('HuntedContainer', mapPanel)
    if not huntedContainer then
      return false
    end
  end

  if not huntedScroll then
    huntedScroll = huntedContainer:getChildById('huntedScroll')
    if not huntedScroll then
      return false
    end

    local huntedScrollBar = huntedContainer:getChildById('huntedScrollBar')
    if huntedScrollBar and huntedScroll.setVerticalScrollBar then
      huntedScroll:setVerticalScrollBar(huntedScrollBar)
    end
  end

  huntedContainer:show()
  huntedContainer:raise()
  return true
end

local function clearEntries()
  for _, entry in pairs(huntedEntries) do
    if entry and not entry:isDestroyed() then
      entry:destroy()
    end
  end
  huntedEntries = {}
end

local function removeEntry(name)
  if not name then
    return
  end

  local key = name:lower()
  local entry = huntedEntries[key]
  if entry then
    if not entry:isDestroyed() then
      entry:destroy()
    end
    huntedEntries[key] = nil
  end
end

local function setEntryStatus(entry, online)
  if not entry then
    return
  end

  local nameLabel = entry:getChildById('nameLabel')
  if not nameLabel then
    return
  end

  if tonumber(online) == 1 then
    nameLabel:setColor('#00ff00')
  else
    nameLabel:setColor('#ff4040')
  end
end

local function bindContextMenu(widget)
  if not widget then
    return
  end

  local function openMenu(mousePos)
    local menu = g_ui.createWidget('PopupMenu')
    if not menu then
      return
    end

    menu:addOption('Exiva', function()
      if widget.playerName and widget.playerName ~= '' then
        g_game.talk('exiva "' .. widget.playerName .. '"')
      end
    end)

    menu:display(mousePos)
  end

  widget.onMouseRelease = function(self, mousePos, button)
    if button == MouseRightButton then
      openMenu(mousePos)
      return true
    end
    return false
  end
end

local function createOrUpdateEntry(name, online, reward, currency, expiresAt)
  if not ensureContainer() then
    return
  end

  local key = name:lower()
  local entry = huntedEntries[key]

  if not entry or entry:isDestroyed() then
    entry = g_ui.createWidget('HuntedEntry', huntedScroll)
    if not entry then
      return
    end

    huntedEntries[key] = entry
    bindContextMenu(entry)
  end

  entry.playerName = name
  entry.online = tonumber(online) or 0
  entry.reward = tonumber(reward) or 0
  entry.currency = tonumber(currency) or 0
  entry.expiresAt = tonumber(expiresAt) or 0

  local nameLabel = entry:getChildById('nameLabel')
  local rewardLabel = entry:getChildById('rewardLabel')
  local huntedImage = entry:getChildById('huntedImage')

  if huntedImage then
    huntedImage:setImageSource('/images/hunted.png')
  end

  if nameLabel then
    nameLabel:setText(name)
  end

  if rewardLabel then
    rewardLabel:setText(formatReward(reward, currency))
  end

  setEntryStatus(entry, online)
end

local function rebuildFromFull(parts)
  if not ensureContainer() then
    return
  end

  clearEntries()

  for i = 2, #parts do
    local data = parts[i]:split(',')
    if #data >= 5 then
      createOrUpdateEntry(data[1], data[2], data[3], data[4], data[5])
    end
  end
end

local function parseOpcode(protocol, opcode, buffer)
  if opcode ~= HUNTED_OPCODE or not buffer or buffer == '' then
    return
  end

  local parts = buffer:split('|')
  local action = parts[1]

  if action == 'FULL' then
    rebuildFromFull(parts)
    return
  end

  if action == 'ADD' then
    if not parts[2] then
      return
    end

    local data = parts[2]:split(',')
    if #data >= 5 then
      createOrUpdateEntry(data[1], data[2], data[3], data[4], data[5])
    end
    return
  end

  if action == 'REMOVE' then
    if parts[2] then
      removeEntry(parts[2])
    end
    return
  end

  if action == 'STATUS' then
    if not parts[2] then
      return
    end

    local data = parts[2]:split(',')
    if #data >= 2 then
      local key = data[1]:lower()
      local entry = huntedEntries[key]
      if entry and not entry:isDestroyed() then
        entry.online = tonumber(data[2]) or 0
        setEntryStatus(entry, entry.online)
      end
    end
    return
  end
end

local function requestHuntedSync()
  if not g_game.isOnline() then
    return
  end

  local protocol = g_game.getProtocolGame()
  if not protocol then
    return
  end

  protocol:sendExtendedOpcode(HUNTED_OPCODE, 'REQUEST')
end

local function attachToMap()
  if ensureContainer() then
    requestHuntedSync()
  end
end

local function onGameEnd()
  clearEntries()

  if huntedContainer and not huntedContainer:isDestroyed() then
    huntedContainer:hide()
  end
end

local function startLocalRefresh()
  if localRefreshEvent then
    removeEvent(localRefreshEvent)
    localRefreshEvent = nil
  end

  local function refresh()
    if g_game.isOnline() then
      ensureContainer()
      requestHuntedSync()
    end
    localRefreshEvent = scheduleEvent(refresh, 60000)
  end

  localRefreshEvent = scheduleEvent(refresh, 60000)
end

function init()
  g_ui.importStyle('hunted.otui')

  connect(g_game, {
    onGameStart = attachToMap,
    onGameEnd = onGameEnd
  })

  ProtocolGame.registerExtendedOpcode(HUNTED_OPCODE, parseOpcode)

  if g_game.isOnline() then
    attachToMap()
  end

  startLocalRefresh()
end

function terminate()
  disconnect(g_game, {
    onGameStart = attachToMap,
    onGameEnd = onGameEnd
  })

  ProtocolGame.unregisterExtendedOpcode(HUNTED_OPCODE)

  if localRefreshEvent then
    removeEvent(localRefreshEvent)
    localRefreshEvent = nil
  end

  clearEntries()

  if huntedContainer and not huntedContainer:isDestroyed() then
    huntedContainer:destroy()
  end

  huntedContainer = nil
  huntedScroll = nil
end