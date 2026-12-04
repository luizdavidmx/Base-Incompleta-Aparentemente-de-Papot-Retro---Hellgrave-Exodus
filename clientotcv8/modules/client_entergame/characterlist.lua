CharacterList = { }

local VocationString = {
  [0] = "Rookie",
  [1] = "Sorcerer",
  [2] = "Druid",
  [3] = "Paladin",
  [4] = "Knight",
  [5] = "Master Sorcerer",
  [6] = "Elder Druid",
  [7] = "Royal Paladin",
  [8] = "Elite Knight",
  [9] = "Monk",
  [10] = "Exalted Monk"
}

local MAP_WIDTH = 380
local MAP_HEIGHT = 468

local MARKER_WIDTH = 150
local MARKER_HEIGHT = 190
local MAX_MAP_CHARACTERS = 5

local CHARACTER_POSITIONS = {
  [1] = { x = 100, y = -17 },
  [2] = { x = 228, y = 77 },
  [3] = { x = 188, y = 233 },
  [4] = { x = 20,  y = 220 },
  [5] = { x = -35, y = 63 }
}

local charactersWindow
local loadBox
local characterList
local mapLayer
local errorBox
local waitingWindow
local updateWaitEvent
local resendWaitEvent
local loginEvent
local autoReconnectEvent = nil
local reconnectAttempts = 0
local lastLogout = 0
local isLoggingIn = false
local reconnectInProgress = false
local markersByWidget = {}

local function isAutoReconnectEnabled()
  local trainer = modules and modules.game_trainer
  if trainer and trainer.isAutoReconnectEnabled then
    return trainer.isAutoReconnectEnabled()
  end
  return false
end

function scheduleAutoReconnect()
  if not isAutoReconnectEnabled() then
    return
  end

  if g_game.isOnline() then
    reconnectAttempts = 0
    reconnectInProgress = false
    return
  end

  if autoReconnectEvent then
    return
  end

  autoReconnectEvent = scheduleEvent(executeAutoReconnect, 2500)
end

function executeAutoReconnect()
  autoReconnectEvent = nil

  if not isAutoReconnectEnabled() then
    reconnectAttempts = 0
    reconnectInProgress = false
    return
  end

  if g_game.isOnline() then
    reconnectAttempts = 0
    reconnectInProgress = false
    return
  end

  if not characterList or not characterList:hasChildren() then
    scheduleAutoReconnect()
    return
  end

  if isLoggingIn then
    -- Ainda existe uma tentativa de login acontecendo.
    -- Verifica novamente depois.
    scheduleAutoReconnect()
    return
  end

  local selected = characterList:getFocusedChild()

  if not selected then
    selected = characterList:getFirstChild()

    if selected then
      characterList:focusChild(selected, KeyboardFocusReason)
    end
  end

  if not selected then
    scheduleAutoReconnect()
    return
  end

  reconnectAttempts = reconnectAttempts + 1
  reconnectInProgress = true

  if errorBox then
    errorBox:destroy()
    errorBox = nil
  end

  CharacterList.doLogin()
end

local function getVocationDisplay(characterInfo)
  local voc = tonumber(characterInfo.vocation) or 0
  return VocationString[voc] or tostring(voc)
end

local function getLevelDisplay(characterInfo)
  local level = tonumber(characterInfo.level) or tonumber(characterInfo.lvl) or 1
  return string.format("Level %d", level)
end

local function getManualMarkerPosition(index)
  local pos = CHARACTER_POSITIONS[index]
  if pos then
    return { x = pos.x, y = pos.y }
  end

  return { x = 115, y = 35 }
end

local function applyMarkerSelected(marker, selected)
  if not marker then return end

  local outfit = marker:getChildById('outfit')
  local name = marker:getChildById('name')
  local nameShadow = marker:getChildById('nameShadow')

  marker:setWidth(MARKER_WIDTH)
  marker:setHeight(MARKER_HEIGHT)

  if selected then
    marker:setOpacity(1.0)

    if outfit then
      outfit:setWidth(146)
      outfit:setHeight(146)
      outfit:setMarginTop(48)
      outfit:raise()
    end

    if nameShadow then
      nameShadow:setColor('#000000')
      nameShadow:raise()
    end

    if name then
      name:setColor('#ffffff')
      name:raise()
    end
  else
    marker:setOpacity(0.82)

    if outfit then
      outfit:setWidth(126)
      outfit:setHeight(126)
      outfit:setMarginTop(56)
    end

    if nameShadow then
      nameShadow:setColor('#000000')
      nameShadow:raise()
    end

    if name then
      name:setColor('#bdbdbd')
      name:raise()
    end
  end
end

local function updateMapSelection(selectedWidget)
  for widget, marker in pairs(markersByWidget) do
    applyMarkerSelected(marker, widget == selectedWidget)
  end
end

local function tryLogin(charInfo, tries)
  tries = tries or 1

  if isLoggingIn then
    return
  end

  if loginEvent then
    removeEvent(loginEvent)
    loginEvent = nil
  end

  if g_game.isOnline() then
    if tries == 1 then
      g_game.safeLogout()
    end
    loginEvent = scheduleEvent(function()
      tryLogin(charInfo, tries + 1)
    end, 100)
    return
  end

  if g_game.cancelLogin and not g_game.isOnline() then
    g_game.cancelLogin()
  end

  -- Validação defensiva: se algum campo essencial vier nil, o binding
  -- C++ do loginWorld pode crashar o client de forma NÃO capturável
  -- pelo pcall (erro fatal nativo), em vez de lançar um erro Lua normal.
  if not G.account or not G.password or not G.sessionKey
     or not charInfo.worldName or not charInfo.worldHost
     or not charInfo.worldPort or not charInfo.characterName then
    isLoggingIn = false
    displayErrorBox(tr('Login Error'), tr('Dados de login incompletos. Selecione o personagem novamente.'))
    CharacterList.showAgain()
    return
  end

  isLoggingIn = true

  local success, err = pcall(function()
    g_game.loginWorld(
      G.account,
      G.password,
      charInfo.worldName,
      charInfo.worldHost,
      charInfo.worldPort,
      charInfo.characterName,
      G.authenticatorToken,
      G.sessionKey
      -- O parâmetro extra "camFileName" (nome de arquivo de gravação
      -- automática) foi REMOVIDO daqui. O binding C++ padrão de
      -- g_game.loginWorld nesta base (7.4) aceita apenas 8 argumentos.
      -- Passar um 9º argumento faz a chamada nativa crashar com
      -- "C++ call failed" em vez de lançar um erro Lua tratável pelo
      -- pcall — é exatamente o crash fatal do seu print de erro.
      -- Se você precisa da gravação automática de demo, isso precisa
      -- ser implementado (ou confirmado) no lado C++ do client antes
      -- de voltar a passar esse argumento aqui.
    )
  end)

  if not success then
    isLoggingIn = false

    if isAutoReconnectEnabled() then
      scheduleAutoReconnect()
    else
      displayErrorBox(tr('Login Error'), tr('Failed to login: %s', err))
      CharacterList.showAgain()
    end

    return
  end

  loadBox = displayCancelBox(tr('Please wait'), tr('Connecting to game server...'))
  connect(loadBox, {
    onCancel = function()
      loadBox = nil
      g_game.cancelLogin()
      CharacterList.showAgain()
      isLoggingIn = false
    end
  })

  g_settings.set('last-used-character', charInfo.characterName)
  g_settings.set('last-used-world', charInfo.worldName)

  connect(g_game, {
    onGameStart = function()
      CharacterList.hide()
      isLoggingIn = false
    end
  })

  scheduleEvent(function()
    isLoggingIn = false
  end, 3000)
end

local function updateWait(timeStart, timeEnd)
  if waitingWindow then
    local time = g_clock.seconds()
    if time <= timeEnd then
      local percent = ((time - timeStart) / (timeEnd - timeStart)) * 100
      local timeStr = string.format("%.0f", timeEnd - time)

      local progressBar = waitingWindow:getChildById('progressBar')
      if progressBar then
        progressBar:setPercent(percent)
      end

      local label = waitingWindow:getChildById('timeLabel')
      if label then
        label:setText(tr('Trying to reconnect in %s seconds.', timeStr))
      end

      if progressBar then
        updateWaitEvent = scheduleEvent(function()
          updateWait(timeStart, timeEnd)
        end, 1000 * progressBar:getPercentPixels() / 100 * (timeEnd - timeStart))
      else
        updateWaitEvent = scheduleEvent(function()
          updateWait(timeStart, timeEnd)
        end, 1000)
      end

      return true
    end
  end

  if updateWaitEvent then
    updateWaitEvent:cancel()
    updateWaitEvent = nil
  end
end

local function resendWait()
  if waitingWindow then
    waitingWindow:destroy()
    waitingWindow = nil

    if updateWaitEvent then
      updateWaitEvent:cancel()
      updateWaitEvent = nil
    end

    if charactersWindow and characterList then
      local selected = characterList:getFocusedChild()
      if selected then
        local charInfo = {
          worldHost = selected.worldHost,
          worldPort = selected.worldPort,
          worldName = selected.worldName,
          characterName = selected.characterName
        }

        tryLogin(charInfo)
      end
    end
  end
end

local function onLoginWait(message, time)
  CharacterList.destroyLoadBox()

  waitingWindow = g_ui.displayUI('waitinglist')

  local label = waitingWindow:getChildById('infoLabel')
  if label then
    label:setText(message)
  end

  updateWaitEvent = scheduleEvent(function()
    updateWait(g_clock.seconds(), g_clock.seconds() + time)
  end, 0)

  resendWaitEvent = scheduleEvent(resendWait, time * 1000)
end

function onGameLoginError(message)
  CharacterList.destroyLoadBox()

  if errorBox then
    errorBox:destroy()
    errorBox = nil
  end

  if isAutoReconnectEnabled() then
    scheduleAutoReconnect()
  else
    errorBox = displayErrorBox(tr("Login Error"), message)

    errorBox.onOk = function()
      errorBox = nil
      CharacterList.showAgain()
    end
  end
end

function onGameLoginToken(unknown)
  CharacterList.destroyLoadBox()

  errorBox = displayErrorBox(tr("Two-Factor Authentification"), 'A new authentification token is required.\nPlease login again.')
  errorBox.onOk = function()
    errorBox = nil
    EnterGame.show()
  end
end

function onGameConnectionError(message, code)
  CharacterList.destroyLoadBox()

  if errorBox then
    errorBox:destroy()
    errorBox = nil
  end

  if isAutoReconnectEnabled() then
    scheduleAutoReconnect()
    return
  end

  if (not g_game.isOnline() or code ~= 2) then
    local text = translateNetworkError(
      code,
      g_game.getProtocolGame() and g_game.getProtocolGame():isConnecting(),
      message
    )

    errorBox = displayErrorBox(tr("Connection Error"), text)

    errorBox.onOk = function()
      errorBox = nil
      CharacterList.showAgain()
    end
  end
end

function onGameUpdateNeeded(signature)
  CharacterList.destroyLoadBox()

  errorBox = displayErrorBox(tr("Update needed"), tr('Enter with your account again to update your client.'))
  errorBox.onOk = function()
    errorBox = nil
    CharacterList.showAgain()
  end
end

function onGameEnd()
  CharacterList.showAgain()

  if g_clock.millis() - lastLogout < 3000 then
    return
  end

  if isAutoReconnectEnabled() then
    isLoggingIn = false
    reconnectInProgress = false
    scheduleAutoReconnect()
  end
end

function onLogout()
  lastLogout = g_clock.millis()
end

function CharacterList.init()
  if USE_NEW_ENERGAME then return end

  connect(g_game, { onLoginError = onGameLoginError })
  connect(g_game, { onLoginToken = onGameLoginToken })
  connect(g_game, { onUpdateNeeded = onGameUpdateNeeded })
  connect(g_game, { onConnectionError = onGameConnectionError })
  connect(g_game, { onGameStart = CharacterList.destroyLoadBox })
  connect(g_game, { onLoginWait = onLoginWait })
  connect(g_game, { onGameEnd = onGameEnd })
  connect(g_game, { onLogout = onLogout })

  if G.characters then
    CharacterList.create(G.characters, G.characterAccount)
  end
end

function CharacterList.terminate()
  if USE_NEW_ENERGAME then return end

  disconnect(g_game, { onLoginError = onGameLoginError })
  disconnect(g_game, { onLoginToken = onGameLoginToken })
  disconnect(g_game, { onUpdateNeeded = onGameUpdateNeeded })
  disconnect(g_game, { onConnectionError = onGameConnectionError })
  disconnect(g_game, { onGameStart = CharacterList.destroyLoadBox })
  disconnect(g_game, { onLoginWait = onLoginWait })
  disconnect(g_game, { onGameEnd = onGameEnd })
  disconnect(g_game, { onLogout = onLogout })

  if autoReconnectEvent then
    removeEvent(autoReconnectEvent)
    autoReconnectEvent = nil
  end

  if charactersWindow then
    characterList = nil
    mapLayer = nil
    charactersWindow:destroy()
    charactersWindow = nil
  end

  markersByWidget = {}

  if loadBox then
    g_game.cancelLogin()
    loadBox:destroy()
    loadBox = nil
  end

  if waitingWindow then
    waitingWindow:destroy()
    waitingWindow = nil
  end

  if updateWaitEvent then
    removeEvent(updateWaitEvent)
    updateWaitEvent = nil
  end

  if resendWaitEvent then
    removeEvent(resendWaitEvent)
    resendWaitEvent = nil
  end

  if loginEvent then
    removeEvent(loginEvent)
    loginEvent = nil
  end

  CharacterList = nil
end

function CharacterList.create(characters, account, otui)
  if not otui then otui = 'characterlist' end

  if charactersWindow then
    charactersWindow:destroy()
  end

  charactersWindow = g_ui.displayUI(otui)
  if not charactersWindow then
    return
  end

  characterList = charactersWindow:getChildById('characters')

  local mapHolder = charactersWindow:getChildById('mapHolder')
  local mapRoot = mapHolder and mapHolder:getChildById('mapRoot') or nil
  mapLayer = mapRoot and mapRoot:getChildById('mapLayer') or nil

  if not characterList then
    return
  end

  G.characters = characters
  G.characterAccount = account

  characterList:destroyChildren()

  if mapLayer then
    mapLayer:destroyChildren()
  end

  markersByWidget = {}

  local accountStatusLabel = charactersWindow:getChildById('accountStatusLabel')
  local focusLabel = nil
  local pendingOutfits = {}
  local totalMapCharacters = math.min(#characters, MAX_MAP_CHARACTERS)

  for i, characterInfo in ipairs(characters) do
    local widget = g_ui.createWidget('CharacterWidget', characterList)

    local nameWidget = widget:getChildById('name')
    local vocationWidget = widget:getChildById('vocation')
    local levelWidget = widget:getChildById('level')

    if nameWidget then
      nameWidget:setText(characterInfo.name or '')
    end

    if vocationWidget then
      vocationWidget:setText(getVocationDisplay(characterInfo))
    end

    if levelWidget then
      levelWidget:setText(getLevelDisplay(characterInfo))
    end

    widget.characterName = characterInfo.name
    widget.worldName = characterInfo.worldName
    widget.worldHost = characterInfo.worldIp
    widget.worldPort = characterInfo.worldPort
    widget.characterInfo = characterInfo

    connect(widget, {
      onDoubleClick = function()
        CharacterList.doLogin()
        return true
      end,

      onFocusChange = function(widget, focused)
        if focused then
          updateMapSelection(widget)
        end
      end
    })

    if mapLayer and i <= totalMapCharacters then
      local marker = g_ui.createWidget('CharacterMapMarker', mapLayer)
      local pos = getManualMarkerPosition(i)
      local outfitWidget = marker:getChildById('outfit')
      local nameLabel = marker:getChildById('name')
      local nameShadowLabel = marker:getChildById('nameShadow')

      marker:setMarginLeft(pos.x)
      marker:setMarginTop(pos.y)
      marker:setWidth(MARKER_WIDTH)
      marker:setHeight(MARKER_HEIGHT)
      marker:setOpacity(0.82)
      marker:show()
      marker:raise()

      if nameShadowLabel then
        nameShadowLabel:setText(characterInfo.name or '')
        nameShadowLabel:show()
        nameShadowLabel:raise()
      end

      if nameLabel then
        nameLabel:setText(characterInfo.name or '')
        nameLabel:show()
        nameLabel:raise()
      end

      if outfitWidget then
        outfitWidget:setWidth(126)
        outfitWidget:setHeight(126)
        outfitWidget:setMarginTop(56)
        outfitWidget:show()
        outfitWidget:raise()

        pendingOutfits[#pendingOutfits + 1] = {
          widget = outfitWidget,
          outfit = characterInfo.outfit
        }
      end

      markersByWidget[widget] = marker
    end

    if i == 1 or (
      g_settings.get('last-used-character') == widget.characterName and
      g_settings.get('last-used-world') == widget.worldName
    ) then
      focusLabel = widget
    end
  end

  addEvent(function()
    for _, entry in ipairs(pendingOutfits) do
      if entry.widget and entry.outfit then
        entry.widget:setOutfit(entry.outfit)
        entry.widget:show()
        entry.widget:raise()
      end
    end

    if focusLabel then
      updateMapSelection(focusLabel)
    end
  end)

  if focusLabel then
    characterList:focusChild(focusLabel, KeyboardFocusReason)

    addEvent(function()
      if characterList and focusLabel then
        characterList:ensureChildVisible(focusLabel)
        updateMapSelection(focusLabel)
      end
    end)
  end

  characterList.onChildFocusChange = function(self, focusedChild)
    if autoReconnectEvent then
      removeEvent(autoReconnectEvent)
      autoReconnectEvent = nil
    end

    updateMapSelection(focusedChild)
  end

  local status = ''

  account = account or {
    status = 0,
    subStatus = SubscriptionStatus.Free,
    premDays = 0
  }

  if account.status == AccountStatus.Frozen then
    status = tr(' (Frozen)')
  elseif account.status == AccountStatus.Suspended then
    status = tr(' (Suspended)')
  end

  if accountStatusLabel then
    if account.subStatus == SubscriptionStatus.Free and account.premDays < 1 then
      accountStatusLabel:setText(('%s%s'):format(tr('Free Account'), status))
    else
      if account.premDays == 0 or account.premDays == 65535 then
        accountStatusLabel:setText(('%s%s'):format(tr('Premium Account'), status))
      else
        accountStatusLabel:setText(('%s%s'):format(tr('Premium Account (%s) days left', account.premDays), status))
      end
    end

    if account.premDays > 0 and account.premDays <= 7 then
      accountStatusLabel:setOn(true)
    else
      accountStatusLabel:setOn(false)
    end
  end
end

function CharacterList.destroy()
  CharacterList.hide(true)

  if charactersWindow then
    characterList = nil
    mapLayer = nil
    charactersWindow:destroy()
    charactersWindow = nil
  end

  markersByWidget = {}
end

function CharacterList.show()
  if loadBox or errorBox or not charactersWindow then return end

  charactersWindow:show()
  charactersWindow:raise()
  charactersWindow:focus()
end

function CharacterList.hide(showLogin)
  if autoReconnectEvent then
    removeEvent(autoReconnectEvent)
    autoReconnectEvent = nil
  end

  showLogin = showLogin or false

  if charactersWindow then
    charactersWindow:hide()
  end

  if showLogin and EnterGame and not g_game.isOnline() then
    EnterGame.show()
  end
end

function CharacterList.showAgain()
  if characterList and characterList:hasChildren() then
    CharacterList.show()
  end
end

function CharacterList.isVisible()
  if charactersWindow and charactersWindow:isVisible() then
    return true
  end

  return false
end

function CharacterList.showCreateCharacter()
  CharacterList.hide()
  CreateCharacter.show()
end

function CharacterList.doLogin()
  if autoReconnectEvent then
    removeEvent(autoReconnectEvent)
    autoReconnectEvent = nil
  end

  if not characterList then
    return
  end

  local selected = characterList:getFocusedChild()
  if selected then
    local charInfo = {
      worldHost = selected.worldHost,
      worldPort = selected.worldPort,
      worldName = selected.worldName,
      characterName = selected.characterName
    }

    if charactersWindow then
      charactersWindow:hide()
    end

    if loginEvent then
      removeEvent(loginEvent)
      loginEvent = nil
    end

    tryLogin(charInfo)
  else
    displayErrorBox(tr('Error'), tr('You must select a character to login!'))
  end
end

function CharacterList.destroyLoadBox()
  if loadBox then
    loadBox:destroy()
    loadBox = nil
  end
end

function CharacterList.cancelWait()
  if waitingWindow then
    waitingWindow:destroy()
    waitingWindow = nil
  end

  if updateWaitEvent then
    removeEvent(updateWaitEvent)
    updateWaitEvent = nil
  end

  if resendWaitEvent then
    removeEvent(resendWaitEvent)
    resendWaitEvent = nil
  end

  CharacterList.destroyLoadBox()
  CharacterList.showAgain()
end

function CharacterList.getWindow()
  return charactersWindow
end