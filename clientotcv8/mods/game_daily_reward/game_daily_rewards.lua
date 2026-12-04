local OPCODE = 9
local ui = {}

local timerEvent = nil
local secondsLeftPerDay = {}

function init()
  ProtocolGame.registerExtendedOpcode(OPCODE, onExtendedOpcode)
  connect(g_game, { onGameEnd = onGameEnd })
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(OPCODE, onExtendedOpcode)
  disconnect(g_game, { onGameEnd = onGameEnd })

  if timerEvent then
    removeEvent(timerEvent)
    timerEvent = nil
  end

  closeConfirmWindow()
  closeChoiceWindow()

  if ui.window then
    ui.window:destroy()
    ui.window = nil
  end
end

function onGameEnd()
  if timerEvent then
    removeEvent(timerEvent)
    timerEvent = nil
  end

  closeConfirmWindow()
  closeChoiceWindow()

  if ui.window then
    ui.window:destroy()
    ui.window = nil
  end
end

function toggle()
  if ui.window and ui.window:isVisible() then
    ui.window:hide()
    closeConfirmWindow()
    closeChoiceWindow()
  else
    openWindow()
  end
end

function openWindow()
  if ui.window then
    ui.window:destroy()
    ui.window = nil
  end

  closeConfirmWindow()
  closeChoiceWindow()

  ui.window = g_ui.displayUI("game_daily_rewards")
  ui.window:raise()
  ui.window:focus()

  local rootSize = rootWidget:getSize()
  local windowSize = ui.window:getSize()

  local x = math.floor((rootSize.width - windowSize.width) / 2)
  local y = math.floor((rootSize.height - windowSize.height) / 2)

  ui.window:setPosition({ x = x, y = y })

  ui.daysPanel = ui.window:getChildById("rewardsPanel")

  requestInfo()
end

function requestInfo()
  local proto = g_game.getProtocolGame()
  if proto then
    proto:sendExtendedOpcode(OPCODE, json.encode({
      action = "requestDaily"
    }))
  end
end

function onExtendedOpcode(proto, opcode, buffer)
  if opcode ~= OPCODE then
    return
  end

  local ok, data = pcall(json.decode, buffer)
  if not ok or not data then
    return
  end

  if data.action == "DailyLevelTooLow" then
    local req = data.data and data.data.required or 0
    displayCancelBox("Warning", "Your level is too low to claim today's reward.\nMinimum level: " .. req)
    return
  end

  if data.action == "DailyRewardMessage" then
    local msg = data.data and data.data.message or ""
    if msg ~= "" then
      displayInfoBox("Daily Rewards", msg)
    end
    return
  end

  if data.action == "DailyChoiceRequired" then
    displayCancelBox("Daily Rewards", "Choose your reward first.")
    return
  end

  if data.action == "DailyRewardsInformation" then
    updateUI(data.data)
    return
  end
end

local function centerWidgetOnMainWindow(widget)
  if not widget or not ui.window then
    return
  end

  local parentPos = ui.window:getPosition()
  local parentSize = ui.window:getSize()
  local childSize = widget:getSize()

  local x = parentPos.x + math.floor((parentSize.width - childSize.width) / 2)
  local y = parentPos.y + math.floor((parentSize.height - childSize.height) / 2)

  widget:setPosition({ x = x, y = y })
end

local function formatTimeSafe(seconds)
  seconds = tonumber(seconds) or 0

  if seconds <= 0 then
    return "0M"
  end

  local days = math.floor(seconds / 86400)
  seconds = seconds - days * 86400

  local hours = math.floor(seconds / 3600)
  seconds = seconds - hours * 3600

  local mins = math.floor(seconds / 60)

  local txt = ""

  if days > 0 then
    txt = txt .. days .. "D "
  end

  if hours > 0 then
    txt = txt .. hours .. "H "
  end

  txt = txt .. mins .. "M"

  return txt
end

local function formatHoursMinutes(seconds)
  seconds = tonumber(seconds) or 0

  if seconds <= 0 then
    return "0 minutes"
  end

  local hours = math.floor(seconds / 3600)
  local mins = math.floor((seconds % 3600) / 60)

  local txt = ""

  if hours > 0 then
    txt = hours .. (hours == 1 and " hour" or " hours")
  end

  if mins > 0 or hours == 0 then
    if txt ~= "" then
      txt = txt .. ", "
    end
    txt = txt .. mins .. (mins == 1 and " minute" or " minutes")
  end

  return txt
end

local function sendClaim(dayIndex, choiceKey)
  local proto = g_game.getProtocolGame()
  if not proto then
    return
  end

  proto:sendExtendedOpcode(OPCODE, json.encode({
    action = "claimDaily",
    data = {
      dayIndex = dayIndex,
      choiceKey = choiceKey
    }
  }))
end

function closeConfirmWindow()
  if ui.confirmWindow then
    ui.confirmWindow:destroy()
    ui.confirmWindow = nil
  end
end

function closeChoiceWindow()
  closeConfirmWindow()

  if ui.choiceWindow then
    ui.choiceWindow:destroy()
    ui.choiceWindow = nil
  end
end

local function openConfirmWindow(day, option)
  closeConfirmWindow()

  if not day or not option then
    return
  end

  ui.confirmWindow = g_ui.createWidget("DailyRewardConfirmWindow", rootWidget)
  ui.confirmWindow:raise()
  ui.confirmWindow:focus()
  centerWidgetOnMainWindow(ui.confirmWindow)

  local title = ui.confirmWindow:getChildById("confirmTitle")
  if title then
    title:setText("Confirm Reward")
  end

  local item = ui.confirmWindow:getChildById("confirmItem")
  if item then
    item:setItemId(option.clientId)
    item:setItemCount(option.amount or 1)
  end

  local text = ui.confirmWindow:getChildById("confirmText")
  if text then
    local extra = ""

    if option.charges and tonumber(option.charges) and tonumber(option.charges) > 0 then
      extra = "\nCharges: " .. tonumber(option.charges)
    elseif option.amount and tonumber(option.amount) and tonumber(option.amount) > 1 then
      extra = "\nAmount: " .. tonumber(option.amount)
    end

    text:setText("Do you really want to choose:\n" .. (option.name or "this reward") .. "?" .. extra)
  end

  local yesButton = ui.confirmWindow:getChildById("yesButton")
  if yesButton then
    yesButton.onClick = function()
      sendClaim(day.dayIndex, option.key)
      closeConfirmWindow()
      closeChoiceWindow()
    end
  end

  local noButton = ui.confirmWindow:getChildById("noButton")
  if noButton then
    noButton.onClick = function()
      closeConfirmWindow()
    end
  end

  local closeButton = ui.confirmWindow:getChildById("closeConfirmButton")
  if closeButton then
    closeButton.onClick = function()
      closeConfirmWindow()
    end
  end
end

local function openChoiceWindow(day)
  closeChoiceWindow()

  if not day or not day.choice or not day.choice.options then
    return
  end

  ui.choiceWindow = g_ui.createWidget("DailyRewardChoiceWindow", rootWidget)
  ui.choiceWindow:raise()
  ui.choiceWindow:focus()

  local optionsCount = #day.choice.options
  local optionWidth = 80
  local spacing = 6
  local sideMargins = 34

  local calculatedWidth = sideMargins + (optionsCount * optionWidth) + ((optionsCount - 1) * spacing)
  local finalWidth = math.max(580, calculatedWidth)

  ui.choiceWindow:setWidth(finalWidth)

  centerWidgetOnMainWindow(ui.choiceWindow)

  local title = ui.choiceWindow:getChildById("choiceTitle")
  if title then
    title:setText(day.choice.title or "Choose your reward")
  end

  local optionsPanel = ui.choiceWindow:getChildById("optionsPanel")
  if optionsPanel then
    optionsPanel:destroyChildren()

    for _, option in ipairs(day.choice.options) do
      local optionWidget = g_ui.createWidget("DailyRewardChoiceOption", optionsPanel)

      local item = optionWidget:getChildById("choiceItem")
      if item then
        item:setItemId(option.clientId)
        item:setItemCount(option.amount or 1)

        item.onClick = function()
          openConfirmWindow(day, option)
        end
      end

      local name = optionWidget:getChildById("choiceName")
      if name then
        name:setText(option.name or "")
      end

      optionWidget.onClick = function()
        openConfirmWindow(day, option)
      end
    end
  end

  local closeButton = ui.choiceWindow:getChildById("closeChoiceButton")
  if closeButton then
    closeButton.onClick = function()
      closeChoiceWindow()
    end
  end
end

local function claimDay(day)
  if not day then
    return
  end

  if day.choice and day.choice.options then
    openChoiceWindow(day)
    return
  end

  sendClaim(day.dayIndex, nil)
end

local function startLocalTimer()
  if timerEvent then
    removeEvent(timerEvent)
    timerEvent = nil
  end

  local function tick()
    local anyLeft = false

    for i, value in ipairs(secondsLeftPerDay) do
      if value > 0 then
        secondsLeftPerDay[i] = value - 1
        anyLeft = true
      end
    end

    if ui.daysPanel then
      for i = 1, ui.daysPanel:getChildCount() do
        local cont = ui.daysPanel:getChildByIndex(i)
        local progress = cont and cont:getChildById("progress")
        local left = secondsLeftPerDay[i] or 0

        if progress and progress:getChildById("timerBar"):isVisible() then
          local timerText = progress:getChildById("timerText")
          if timerText then
            timerText:setText(formatTimeSafe(left))
          end
        end
      end
    end

    if ui.statusIndex and ui.window then
      local statusText = ui.window:recursiveGetChildById("statusText")
      if statusText then
        local left = secondsLeftPerDay[ui.statusIndex] or 0
        statusText:setText("You already claimed your reward today.\nIn " .. formatHoursMinutes(left) .. " you will be able to claim your new reward.")
      end
    end

    if anyLeft then
      timerEvent = scheduleEvent(tick, 1000)
    else
      timerEvent = nil
    end
  end

  timerEvent = scheduleEvent(tick, 1000)
end

function updateUI(info)
  if not ui.window then
    return
  end

  if not info or not info.days then
    return
  end

  local panel = ui.daysPanel
  panel:destroyChildren()

  secondsLeftPerDay = {}

  for i, day in ipairs(info.days) do
    secondsLeftPerDay[i] = tonumber(day.cooldown) or 0
  end

  local today = info.today
  local dayCount = #info.days

  local statusDay, statusMode, statusIndex, statusCooldown = nil, nil, nil, 0

  for i, day in ipairs(info.days) do
    local cont = g_ui.createWidget("DailyRewardBoxCip", panel)

    local rewardButton = cont:getChildById("rewardButton")
    local rewardsPanel = rewardButton:getChildById("rewards")
    rewardsPanel:destroyChildren()

    local isClaimed = day.claimed
    local isPast = i < today
    local cooldown = tonumber(day.cooldown) or 0
    local canClaim = day.claimable and not day.claimed

    local showCheck = isClaimed or isPast
    local showTimer = (not showCheck) and cooldown > 0
    local showLocked = (not showCheck) and (not showTimer) and (not canClaim)

    if canClaim and statusMode ~= "claim" then
      statusDay = day
      statusMode = "claim"
      statusIndex = i
    elseif showTimer and statusMode ~= "claim" then
      if statusMode ~= "wait" or cooldown < statusCooldown then
        statusDay = day
        statusMode = "wait"
        statusIndex = i
        statusCooldown = cooldown
      end
    end

    for _, reward in ipairs(day.rewards) do
      local item = g_ui.createWidget("DailyRewardItem", rewardsPanel)
      item:setItemId(reward.id)
      item:setItemCount(reward.amount or 1)

      if canClaim then
        item.onClick = function()
          claimDay(day)
        end
      end
    end

    rewardButton:setEnabled(canClaim)

    if canClaim then
      rewardButton.onClick = function()
        claimDay(day)
      end
    else
      rewardButton.onClick = nil
    end

    local disabledOverlay = rewardButton:getChildById("disabled")
    if disabledOverlay then
      disabledOverlay:setVisible(not canClaim)
    end

    local lockIcon = rewardButton:getChildById("lockIcon")
    if lockIcon then
      lockIcon:setVisible(showLocked)
    end

    local arrow = cont:getChildById("arrow")
    if arrow then
      arrow:setVisible(i < dayCount)
      arrow:setEnabled(isClaimed or isPast)
    end

    local progress = cont:getChildById("progress")
    if progress then
      local check = progress:getChildById("check")
      local locked = progress:getChildById("locked")
      local timerBar = progress:getChildById("timerBar")
      local timerText = progress:getChildById("timerText")

      check:setVisible(showCheck)
      timerBar:setVisible(showTimer)
      timerText:setVisible(showTimer)
      locked:setVisible(showLocked)

      if showTimer then
        timerText:setText(formatTimeSafe(cooldown))
      end
    end
  end

  local statusText = ui.window:recursiveGetChildById("statusText")
  local statusClaimButton = ui.window:recursiveGetChildById("statusClaimButton")

  ui.statusIndex = statusMode == "wait" and statusIndex or nil

  if statusText and statusClaimButton then
    if statusMode == "claim" then
      statusText:setText("You are available to claim your reward.")
      statusClaimButton:setText(statusDay.choice and statusDay.choice.options and "CHOOSE" or "CLAIM")
      statusClaimButton:setVisible(true)
      statusClaimButton.onClick = function()
        claimDay(statusDay)
      end
    elseif statusMode == "wait" then
      statusText:setText("You already claimed your reward today.\nIn " .. formatHoursMinutes(statusCooldown) .. " you will be able to claim your new reward.")
      statusClaimButton:setVisible(false)
      statusClaimButton.onClick = nil
    else
      statusText:setText("")
      statusClaimButton:setVisible(false)
      statusClaimButton.onClick = nil
    end
  end

  startLocalTimer()
end

modules.game_daily_rewards = {
  toggle = toggle,
  openWindow = openWindow,
  closeChoiceWindow = closeChoiceWindow,
  closeConfirmWindow = closeConfirmWindow
}