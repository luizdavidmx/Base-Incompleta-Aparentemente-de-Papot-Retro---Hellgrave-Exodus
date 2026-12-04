unjustifiedPointsWindow = nil
unjustifiedPointsButton = nil
contentsPanel = nil

openPvpSituationsLabel = nil
currentSkullWidget = nil
skullTimeLabel = nil

dayProgressBar = nil
weekProgressBar = nil
monthProgressBar = nil

daySkullWidget = nil
weekSkullWidget = nil
monthSkullWidget = nil

function init()
  connect(g_game, { onGameStart = online,
                    onUnjustifiedPointsChange = onUnjustifiedPointsChange,
                    onOpenPvpSituationsChange = onOpenPvpSituationsChange })
  connect(LocalPlayer, { onSkullChange = onSkullChange } )

  unjustifiedPointsButton = modules.client_topmenu.addRightGameToggleButton('unjustifiedPointsButton',
    tr('Open unjustified points window'), '/images/topbuttons/unjustifiedpoints', toggle, false, 8)
  unjustifiedPointsButton:setOn(false)
  --unjustifiedPointsButton:hide()

  unjustifiedPointsWindow = g_ui.loadUI('unjustifiedpoints', modules.game_interface.getRightPanel())
  unjustifiedPointsWindow:disableResize()
  unjustifiedPointsWindow:setup()

  contentsPanel = unjustifiedPointsWindow:getChildById('contentsPanel')

  openPvpSituationsLabel = contentsPanel:getChildById('openPvpSituationsLabel')
  currentSkullWidget = contentsPanel:getChildById('currentSkullWidget')
  skullTimeLabel = contentsPanel:getChildById('skullTimeLabel')

  dayProgressBar = contentsPanel:getChildById('dayProgressBar')
  weekProgressBar = contentsPanel:getChildById('weekProgressBar')
  monthProgressBar = contentsPanel:getChildById('monthProgressBar')
  daySkullWidget = contentsPanel:getChildById('daySkullWidget')
  weekSkullWidget = contentsPanel:getChildById('weekSkullWidget')
  monthSkullWidget = contentsPanel:getChildById('monthSkullWidget')

  if g_game.isOnline() then
    online()
  end
end

local wasOpen = false

function terminate()
  wasOpen = unjustifiedPointsWindow:isVisible()
  disconnect(g_game, { onGameStart = online,
                       onUnjustifiedPointsChange = onUnjustifiedPointsChange,
                       onOpenPvpSituationsChange = onOpenPvpSituationsChange })
  disconnect(LocalPlayer, { onSkullChange = onSkullChange } )
  unjustifiedPointsWindow:destroy()
  unjustifiedPointsButton:destroy()
end

function online()
  refresh()
  if wasOpen then
    unjustifiedPointsWindow:open()
    unjustifiedPointsButton:setOn(true)
  else
    unjustifiedPointsWindow:close()
    unjustifiedPointsButton:setOn(false)
  end
end


function onMiniWindowClose()
  unjustifiedPointsButton:setOn(false)
end

function toggle()
  if unjustifiedPointsButton:isOn() then
    unjustifiedPointsWindow:close()
    unjustifiedPointsButton:setOn(false)
  else
    unjustifiedPointsWindow:open()
    unjustifiedPointsButton:setOn(true)
  end
end

function refresh()
  local localPlayer = g_game.getLocalPlayer()

  local unjustifiedPoints = g_game.getUnjustifiedPoints()
  onUnjustifiedPointsChange(unjustifiedPoints)

  onSkullChange(localPlayer, localPlayer:getSkull())
  onOpenPvpSituationsChange(g_game.getOpenPvpSituations())
end

function onSkullChange(localPlayer, skull)
  if not localPlayer:isLocalPlayer() then return end

  if skull == SkullRed or skull == SkullBlack then
    currentSkullWidget:setIcon(getSkullImagePath(skull))
    currentSkullWidget:setTooltip('Remaining skull time')
  else
    currentSkullWidget:setIcon('')
    currentSkullWidget:setTooltip('You currently have no red or black skull.')
  end

  daySkullWidget:setIcon(getSkullImagePath(getNextSkullId(skull)))
  weekSkullWidget:setIcon(getSkullImagePath(getNextSkullId(skull)))
  monthSkullWidget:setIcon(getSkullImagePath(getNextSkullId(skull)))
end

function onOpenPvpSituationsChange(amount)
  openPvpSituationsLabel:setText(amount)
  openPvpSituationsLabel:setTooltip(tr('Players currently in a PvP situation with you.'))
end

local function getColorByKills(kills)
  if kills < 2 then
    return 'red'
  elseif kills < 3 then
    return 'yellow'
  end
  return '#90EE90'
end

function onUnjustifiedPointsChange(unjustifiedPoints)
  if unjustifiedPoints.skullTime == 0 then
    skullTimeLabel:setTooltip('You currently have no red or black skull.')
  else
    skullTimeLabel:setTooltip('Remaining skull time')
  end

  dayProgressBar:setValue(unjustifiedPoints.killsDay, 0, 100)
  dayProgressBar:setBackgroundColor(getColorByKills(unjustifiedPoints.killsDayRemaining))
  dayProgressBar:setTooltip(string.format('UPs gained in 24 h.\n%i kill%s left (100%% per full kill).', unjustifiedPoints.killsDayRemaining, (unjustifiedPoints.killsDayRemaining == 1 and '' or 's')))

  weekProgressBar:setValue(unjustifiedPoints.killsWeek, 0, 100)
  weekProgressBar:setBackgroundColor(getColorByKills(unjustifiedPoints.killsWeekRemaining))
  weekProgressBar:setTooltip(string.format('UPs gained in 7 days.\n%i kill%s left.', unjustifiedPoints.killsWeekRemaining, (unjustifiedPoints.killsWeekRemaining == 1 and '' or 's')))

  monthProgressBar:setValue(unjustifiedPoints.killsMonth, 0, 100)
  monthProgressBar:setBackgroundColor(getColorByKills(unjustifiedPoints.killsMonthRemaining))
  monthProgressBar:setTooltip(string.format('UPs gained in 30 days.\n%i kill%s left.', unjustifiedPoints.killsMonthRemaining, (unjustifiedPoints.killsMonthRemaining == 1 and '' or 's')))
end

function move(panel, height, index, minimized)
  unjustifiedPointsWindow:setParent(panel)
  unjustifiedPointsWindow:open()

  if minimized then
    unjustifiedPointsWindow:setHeight(74)
    unjustifiedPointsWindow:minimize()
  else
    unjustifiedPointsWindow:maximize()
    unjustifiedPointsWindow:setHeight(74)
  end

  return unjustifiedPointsWindow
end
