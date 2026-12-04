local tvWindow
local watching = false
local broadcasting = false
local selectedName
local watchingName
local liveCasts = {}
local filtersReady = false
local exitCastButton
local leaveBox
local reposEvent
local mapGeometryConnected = false
local tvShaderEvent

local EXIT_SIZE = 64
local EXIT_PADDING = 5

local function getMapPanel()
  if modules.game_interface and modules.game_interface.getMapPanel then
    return modules.game_interface.getMapPanel()
  end
  local root = g_ui.getRootWidget()
  if root then
    return root:recursiveGetChildById('gameMapPanel')
  end
  return nil
end

local function getDrawnMapRect()
  local mapPanel = getMapPanel()
  if not mapPanel then
    return nil
  end
  if mapPanel.getMapRect then
    local mapRect = mapPanel:getMapRect()
    if mapRect and mapRect.width and mapRect.width > 1 then
      return mapRect
    end
  end
  return nil
end

local vocationNames = {
  [0] = 'None',
  [1] = 'Sorcerer',
  [2] = 'Druid',
  [3] = 'Paladin',
  [4] = 'Knight',
  [5] = 'Master Sorcerer',
  [6] = 'Elder Druid',
  [7] = 'Royal Paladin',
  [8] = 'Elite Knight',
  [9] = 'Monk',
  [10] = 'Exalted Monk'
}

local function vocationName(voc)
  return vocationNames[voc] or 'Unknown'
end

local function vocationGroup(voc)
  if voc == 1 or voc == 5 then
    return 'Sorcerer'
  elseif voc == 2 or voc == 6 then
    return 'Druid'
  elseif voc == 3 or voc == 7 then
    return 'Paladin'
  elseif voc == 4 or voc == 8 then
    return 'Knight'
  elseif voc == 9 or voc == 10 then
    return 'Monk'
  end
  return 'Other'
end

function init()
  g_ui.importStyle('game_tv')
  tvWindow = g_ui.createWidget('CastWindow', g_ui.getRootWidget())
  tvWindow:hide()

  local watchButton = tvWindow:recursiveGetChildById('watchButton')
  watchButton.onClick = function()
    watchSelected()
  end

  local liveButton = tvWindow:recursiveGetChildById('liveButton')
  liveButton.onClick = function()
    toggleLive()
  end

  connect(g_game, {
    onGameStart = onGameStart,
    onGameEnd = onGameEnd,
    onCastList = onCastList,
    onCastWatchState = onCastWatchState
  })
  if g_game.isOnline() then
    connectLocalPlayer()
  end
end

function terminate()
  disconnectLocalPlayer()
  disconnect(g_game, {
    onGameStart = onGameStart,
    onGameEnd = onGameEnd,
    onCastList = onCastList,
    onCastWatchState = onCastWatchState
  })
  disconnectMapGeometry()
  if leaveBox then
    leaveBox:destroy()
    leaveBox = nil
  end
  if exitCastButton then
    exitCastButton:destroy()
    exitCastButton = nil
  end
  if tvWindow then
    tvWindow:destroy()
    tvWindow = nil
  end
end

local playerStatesConnected = false

local function isInProtectionZone()
  local player = g_game.getLocalPlayer()
  if not player then
    return false
  end
  if player.hasState and PlayerStates and PlayerStates.Pz then
    return player:hasState(PlayerStates.Pz)
  end
  return false
end

local function notifyWatchRequiresPz()
  if modules.game_textmessage and modules.game_textmessage.displayFailureMessage then
    modules.game_textmessage.displayFailureMessage(tr('You can only watch casts inside a protection zone.'))
  end
end

function updateWatchEnabled()
  if not tvWindow then
    return
  end
  local watchButton = tvWindow:recursiveGetChildById('watchButton')
  if not watchButton then
    return
  end
  local canWatch = selectedName and selectedName ~= '' and isInProtectionZone()
  watchButton:setEnabled(canWatch and true or false)
end

function onStatesChange()
  updateWatchEnabled()
end

function connectLocalPlayer()
  local player = g_game.getLocalPlayer()
  if not player or playerStatesConnected then
    return
  end
  connect(player, { onStatesChange = onStatesChange })
  playerStatesConnected = true
end

function disconnectLocalPlayer()
  local player = g_game.getLocalPlayer()
  if player and playerStatesConnected then
    disconnect(player, { onStatesChange = onStatesChange })
  end
  playerStatesConnected = false
end

function onGameStart()
  connectLocalPlayer()
end

function onGameEnd()
  disconnectLocalPlayer()
  watching = false
  broadcasting = false
  watchingName = nil
  setTvBonusHud(false)
  clearWatchShader()
  hideExitButton()
  hide()
end

function toggle()
  if tvWindow:isVisible() then
    hide()
    return
  end
  show()
end

function show()
  tvWindow:show()
  tvWindow:raise()
  tvWindow:focus()
  configureFilters()
  refresh()
  updateWatchEnabled()
end

function hide()
  tvWindow:hide()
end

function refresh()
  if g_game.isOnline() then
    g_game.requestCastList()
  end
end

function playWatchShader()
  local mapPanel = getMapPanel()
  if not mapPanel or not mapPanel.setShader then
    return
  end
  if g_shaders and g_shaders.createShader then
    g_shaders.createShader("map_tvon", "/shaders/map_rainbow_vertex", "/shaders/tvon")
  end
  mapPanel:setShader("map_tvon")
  if tvShaderEvent then
    removeEvent(tvShaderEvent)
  end
  tvShaderEvent = scheduleEvent(function()
    tvShaderEvent = nil
    if mapPanel and not mapPanel:isDestroyed() then
      mapPanel:setShader("")
    end
  end, 2300)
end

function playWatchOffShader()
  local mapPanel = getMapPanel()
  if not mapPanel or not mapPanel.setShader then
    return
  end
  if g_shaders and g_shaders.createShader then
    g_shaders.createShader("map_tvoff", "/shaders/map_rainbow_vertex", "/shaders/tvoff")
  end
  mapPanel:setShader("map_tvoff")
  if tvShaderEvent then
    removeEvent(tvShaderEvent)
  end
  tvShaderEvent = scheduleEvent(function()
    tvShaderEvent = nil
    if mapPanel and not mapPanel:isDestroyed() then
      mapPanel:setShader("")
    end
  end, 1400)
end

function clearWatchShader()
  if tvShaderEvent then
    removeEvent(tvShaderEvent)
    tvShaderEvent = nil
  end
  local mapPanel = getMapPanel()
  if mapPanel and mapPanel.setShader then
    mapPanel:setShader("")
  end
end

function watchSelected()
  if not selectedName or selectedName == '' then
    return
  end
  if not isInProtectionZone() then
    notifyWatchRequiresPz()
    return
  end
  g_game.watchCast(selectedName)
end

function setTvBonusHud(enable)
  if modules.game_stats and modules.game_stats.setTvBonusVisible then
    modules.game_stats.setTvBonusVisible(enable)
    return
  end
  local mapPanel = getMapPanel()
  if not mapPanel then
    return
  end
  local stats = mapPanel:recursiveGetChildById('game_stats')
  if stats then
    local bonus = stats:getChildById('tvBonus')
    if bonus then
      bonus:setVisible(enable and true or false)
    end
  end
end

function updateLiveButton()
  local liveButton = tvWindow:recursiveGetChildById('liveButton')
  if broadcasting then
    liveButton:setText(tr('Close Live'))
  else
    liveButton:setText(tr('Start Live'))
  end
  setTvBonusHud(broadcasting)
end

function toggleLive()
  g_game.setCastBroadcast(not broadcasting)
end

function stopWatch()
  g_game.stopCastWatch()
end

function onCastWatchState(isWatching)
  watching = isWatching and true or false
  if watching then
    watchingName = selectedName
    hide()
    showExitButton()
    playWatchShader()
  else
    hideExitButton()
    watchingName = nil
    playWatchOffShader()
    hide()
  end
end

function updateExitButtonPosition()
  if not exitCastButton then
    return
  end
  local mapRect = getDrawnMapRect()
  if not mapRect then
    return
  end
  exitCastButton:setPosition({
    x = mapRect.x + mapRect.width - EXIT_SIZE - EXIT_PADDING,
    y = mapRect.y + EXIT_PADDING
  })
  exitCastButton:raise()
end

function onMapGeometryChange()
  updateExitButtonPosition()
  if reposEvent then
    removeEvent(reposEvent)
  end
  reposEvent = scheduleEvent(function()
    reposEvent = nil
    updateExitButtonPosition()
  end, 100)
end

function connectMapGeometry()
  if mapGeometryConnected then
    return
  end
  local mapPanel = getMapPanel()
  if mapPanel then
    connect(mapPanel, {
      onGeometryChange = onMapGeometryChange,
      onVisibleDimensionChange = onMapGeometryChange
    })
  end
  connect(g_ui.getRootWidget(), { onGeometryChange = onMapGeometryChange })
  mapGeometryConnected = true
end

function disconnectMapGeometry()
  if reposEvent then
    removeEvent(reposEvent)
    reposEvent = nil
  end
  if not mapGeometryConnected then
    return
  end
  local mapPanel = getMapPanel()
  if mapPanel then
    disconnect(mapPanel, {
      onGeometryChange = onMapGeometryChange,
      onVisibleDimensionChange = onMapGeometryChange
    })
  end
  disconnect(g_ui.getRootWidget(), { onGeometryChange = onMapGeometryChange })
  mapGeometryConnected = false
end

function showExitButton()
  if not exitCastButton then
    exitCastButton = g_ui.createWidget('CastExitButton', g_ui.getRootWidget())
    exitCastButton.onClick = confirmLeaveCast
  end
  exitCastButton:show()
  connectMapGeometry()
  updateExitButtonPosition()
end

function hideExitButton()
  if leaveBox then
    leaveBox:destroy()
    leaveBox = nil
  end
  disconnectMapGeometry()
  if exitCastButton then
    exitCastButton:hide()
  end
end

function confirmLeaveCast()
  if leaveBox then
    leaveBox:raise()
    leaveBox:focus()
    return
  end

  local name = watchingName or selectedName or 'this player'
  local yesFunc = function()
    if leaveBox then
      leaveBox:destroy()
      leaveBox = nil
    end
    g_game.stopCastWatch()
  end
  local noFunc = function()
    if leaveBox then
      leaveBox:destroy()
      leaveBox = nil
    end
  end

  leaveBox = displayGeneralBox(tr('Leave Cast'), tr('Do you really want to leave the cast of %s?', name), {
    { text = tr('Yes'), callback = yesFunc },
    { text = tr('No'), callback = noFunc },
    anchor = AnchorHorizontalCenter
  }, yesFunc, noFunc)
end

function configureFilters()
  if filtersReady then
    return
  end

  local rankBox = tvWindow:recursiveGetChildById('rankBox')
  local vocBox = tvWindow:recursiveGetChildById('vocBox')
  local sortBox = tvWindow:recursiveGetChildById('sortBox')

  rankBox:clear()
  rankBox:addOption('All')
  rankBox:addOption('Public')
  rankBox:addOption('Private')
  rankBox:setCurrentOption('All')

  vocBox:clear()
  vocBox:addOption('All')
  vocBox:addOption('Knight')
  vocBox:addOption('Paladin')
  vocBox:addOption('Sorcerer')
  vocBox:addOption('Druid')
  vocBox:addOption('Monk')
  vocBox:setCurrentOption('All')

  sortBox:clear()
  sortBox:addOption('Viewers')
  sortBox:addOption('Name')
  sortBox:addOption('Level')
  sortBox:setCurrentOption('Viewers')

  filtersReady = true
end

function displayCasts()
  if not tvWindow then
    return
  end

  local castListWidget = tvWindow:recursiveGetChildById('castList')
  castListWidget:destroyChildren()

  local watchButton = tvWindow:recursiveGetChildById('watchButton')
  watchButton:setEnabled(false)
  selectedName = nil

  local countLabel = tvWindow:recursiveGetChildById('count')
  local noCastsLabel = tvWindow:recursiveGetChildById('noCastsLabel')
  local rankBox = tvWindow:recursiveGetChildById('rankBox')
  local vocBox = tvWindow:recursiveGetChildById('vocBox')
  local sortBox = tvWindow:recursiveGetChildById('sortBox')

  local filterOption = rankBox:getCurrentOption() and rankBox:getCurrentOption().text or 'All'
  local vocOption = vocBox:getCurrentOption() and vocBox:getCurrentOption().text or 'All'
  local sortOption = sortBox:getCurrentOption() and sortBox:getCurrentOption().text or 'Viewers'

  local sorted = {}
  for _, data in ipairs(liveCasts) do
    if filterOption == 'Public' and data.password then
      -- skip
    elseif filterOption == 'Private' and not data.password then
      -- skip
    elseif vocOption ~= 'All' and vocationGroup(data.vocation) ~= vocOption then
      -- skip
    else
      table.insert(sorted, data)
    end
  end

  if sortOption == 'Name' then
    table.sort(sorted, function(a, b)
      return (a.name or '') < (b.name or '')
    end)
  elseif sortOption == 'Level' then
    table.sort(sorted, function(a, b)
      return (a.level or 0) > (b.level or 0)
    end)
  else
    table.sort(sorted, function(a, b)
      return (a.viewers or 0) > (b.viewers or 0)
    end)
  end

  countLabel:setText('Live Casts: ' .. #sorted)
  noCastsLabel:setVisible(#sorted == 0)

  for _, data in ipairs(sorted) do
    local widget = g_ui.createWidget('CastWidget', castListWidget)
    widget.castName = data.name
    widget.password = data.password
    widget.liveCache = data

    local outfitWidget = widget:recursiveGetChildById('playerOutfit1')
    if outfitWidget and data.outfit then
      outfitWidget:setOutfit(data.outfit)
    end

    local nameLabel = widget:recursiveGetChildById('mapNameLabel')
    local title = data.name
    if data.password then
      title = title .. ' [private]'
    end
    nameLabel:setText(title)

    widget:recursiveGetChildById('tooltipLabel1'):setTooltip(string.format(
      'Name: %s\nWorld: My Project\nLevel: %s\nVocation: %s\nViewers: %s',
      data.name, data.level or 0, vocationName(data.vocation), data.viewers or 0))

    widget.onDoubleClick = function()
      if not widget.password then
        selectedName = widget.castName
        watchSelected()
      end
    end
  end

  castListWidget:focusChild(nil)
  castListWidget.onChildFocusChange = function(_, focused)
    if focused and not focused.password then
      selectedName = focused.castName
      watchButton.onClick = function()
        watchSelected()
      end
    else
      selectedName = nil
    end
    updateWatchEnabled()
  end
end

function onCastList(casts, selfCasting)
  liveCasts = casts or {}
  broadcasting = selfCasting and true or false
  configureFilters()
  displayCasts()
  updateLiveButton()
  updateWatchEnabled()
  if not tvWindow:isVisible() then
    tvWindow:show()
    tvWindow:raise()
    tvWindow:focus()
  end
end
