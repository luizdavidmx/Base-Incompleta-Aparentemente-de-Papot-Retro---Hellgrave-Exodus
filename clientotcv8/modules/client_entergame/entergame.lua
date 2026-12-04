EnterGame = { }

-- private variables
local loadBox
local enterGame
local enterGameButton
local clientBox
local protocolLogin
local server = nil
local versionsFound = false

local customServerSelectorPanel
local serverSelectorPanel
local serverSelector
local clientVersionSelector
local serverHostTextEdit
local rememberPasswordBox
local camsBox
local worldSelector

-- Account Slots
local accountSlotSelector = nil
local MAX_LOGIN_SLOTS = 5
local selectedLoginSlot = 1  -- sempre começa no slot 1
local isLoadingSlot = false

-- Evita que o disparo automático do onOptionChange feito pelos ComboBox
-- durante a montagem da tela (addOption/setCurrentOption) sobrescreva o
-- mundo/slot salvos antes mesmo de serem lidos das settings
local isInitializingEntergame = false

-- Defina aqui seus mundos: name = nome exibido, host = IP:PORTA:VERSAO
local worlds = {
  { name = "World1 PVP", host = "127.0.0.1:7171:1098" },
  { name = "World2 NON-PVP", host = "127.0.0.1:7173:1098" },
  { name = "World3 OPEN-PVP", host = "127.0.0.1:7175:1098" },
  { name = "Test Server", host = "127.0.0.1:7177:1098" },
  
}

local protos = {"740", "760", "772", "792", "800", "810", "854", "860", "870", "910", "961", "1000", "1077", "1090", "1096", "1098", "1099", "1100", "1200", "1220"}

local checkedByUpdater = {}
local waitingForHttpResults = 0

-- ============================================================
-- SLOT HELPERS
-- ============================================================

local function getSlotKey(slot, key)
  return string.format('account-slots/%d/%s', slot, key)
end

local function getSlotData(slot)
  if not slot or slot < 1 or slot > MAX_LOGIN_SLOTS then
    return nil
  end
  local label   = g_settings.get(getSlotKey(slot, 'label')) or ''
  local account = g_crypt.decrypt(g_settings.get(getSlotKey(slot, 'account')) or '') or ''
  local password= g_crypt.decrypt(g_settings.get(getSlotKey(slot, 'password')) or '') or ''
  return { label = label, account = account, password = password }
end

local function saveSlotData(slot, account, password)
  if not slot or slot < 1 or slot > MAX_LOGIN_SLOTS then return end
  g_settings.set(getSlotKey(slot, 'account'),  g_crypt.encrypt(account or ''))
  g_settings.set(getSlotKey(slot, 'password'), g_crypt.encrypt(password or ''))
end

local function slotOptionLabel(slot)
  return string.format('Slot %d', slot)
end

local function rebuildSlotCombo()
  if not accountSlotSelector then return end
  accountSlotSelector:clearOptions()
  for i = 1, MAX_LOGIN_SLOTS do
    accountSlotSelector:addOption(slotOptionLabel(i))
  end
end

local function getSlotIndexFromOption(optionText)
  local n = optionText:match('^Slot (%d+)')
  return tonumber(n)
end

-- Salva automaticamente o slot atual com o que está nos campos
local function autoSaveCurrentSlot()
  if isLoadingSlot then return end
  if not enterGame then return end
  if selectedLoginSlot < 1 or selectedLoginSlot > MAX_LOGIN_SLOTS then return end

  local account  = enterGame:getChildById('accountNameTextEdit'):getText()
  local password = enterGame:getChildById('accountPasswordTextEdit'):getText()
  saveSlotData(selectedLoginSlot, account, password)
  g_settings.save()
end

-- ============================================================
-- PRIVATE CALLBACKS
-- ============================================================

local function onProtocolError(protocol, message, errorCode)
  if errorCode then
    return EnterGame.onError(message)
  end
  return EnterGame.onLoginError(message)
end

local function onSessionKey(protocol, sessionKey)
  G.sessionKey = sessionKey
end

local function onCharacterList(protocol, characters, account, otui, camsType)
  if rememberPasswordBox:isChecked() then
    local account = g_crypt.encrypt(G.account)
    local password = g_crypt.encrypt(G.password)

    g_settings.set('account', account)
    g_settings.set('password', password)
  else
    EnterGame.clearAccountFields()
  end

  for _, characterInfo in pairs(characters) do
    if characterInfo.previewState and characterInfo.previewState ~= PreviewState.Default then
      characterInfo.worldName = characterInfo.worldName .. ', Preview'
    end
  end

  if loadBox then
    loadBox:destroy()
    loadBox = nil
  end
    
  if camsBox:isChecked() and camsType == 1 then
    CharacterList.createAccountCams(characters, account, otui)
  else
    CharacterList.create(characters, account, otui)
  end
  CharacterList.show()

  g_settings.save()
end

local function onUpdateNeeded(protocol, signature)
  return EnterGame.onError(tr('Your client needs updating, try redownloading it.'))
end

local function onProxyList(protocol, proxies)
  for _, proxy in ipairs(proxies) do
    g_proxy.addProxy(proxy["host"], proxy["port"], proxy["priority"])
  end
end

function EnterGame.doOpenCreateAccountWindow(self)
  self.hide()
  CreateAccount.show()
end

function EnterGame.openWebsite()
  g_platform.openUrl('https://myproject.com.br/?account/create')
end

function EnterGame.doOpenRecoveryAccountWindow(self)
  self.hide()
  RecoveryAccount.show()
end

local function parseFeatures(features)
  for feature_id, value in pairs(features) do
    if value == "1" or value == "true" or value == true then
      g_game.enableFeature(feature_id)
    else
      g_game.disableFeature(feature_id)
    end
  end  
end

local function validateThings(things)
  local incorrectThings = ""
  local missingFiles = false
  local versionForMissingFiles = 0
  if things ~= nil then
    local thingsNode = {}
    for thingtype, thingdata in pairs(things) do
      thingsNode[thingtype] = thingdata[1]
      if not g_resources.fileExists("/things/" .. thingdata[1]) then
        incorrectThings = incorrectThings .. "Missing file: " .. thingdata[1] .. "\n"
        missingFiles = true
        versionForMissingFiles = thingdata[1]:split("/")[1]
      else
        local localChecksum = g_resources.fileChecksum("/things/" .. thingdata[1]):lower()
        if localChecksum ~= thingdata[2]:lower() and #thingdata[2] > 1 then
          if g_resources.isLoadedFromArchive() then
            incorrectThings = incorrectThings .. "Invalid checksum of file: " .. thingdata[1] .. " (is " .. localChecksum .. ", should be " .. thingdata[2]:lower() .. ")\n"
          end
        end
      end
    end
    g_settings.setNode("things", thingsNode)
  else
    g_settings.setNode("things", {})
  end
  if missingFiles then
    incorrectThings = incorrectThings .. "\nYou should open data/things and create directory " .. versionForMissingFiles .. 
    ".\nIn this directory (data/things/" .. versionForMissingFiles .. ") you should put missing\nfiles (Tibia.dat and Tibia.spr/Tibia.cwm) " ..
    "from correct Tibia version."
  end
  return incorrectThings
end

local function onTibia12HTTPResult(session, playdata)
  local characters = {}
  local worlds = {}
  local account = {
    status = 0,
    subStatus = 0,
    premDays = 0
  }
  if session["status"] ~= "active" then
    account.status = 1
  end
  if session["ispremium"] then
    account.subStatus = 1
  end
  if session["premiumuntil"] > g_clock.seconds() then
    account.subStatus = math.floor((session["premiumuntil"] - g_clock.seconds()) / 86400)
  end
    
  local things = {
    data = {G.clientVersion .. "/Tibia.dat", ""},
    sprites = {G.clientVersion .. "/Tibia.cwm", ""},
  }

  local incorrectThings = validateThings(things)
  if #incorrectThings > 0 then
    things = {
      data = {G.clientVersion .. "/Tibia.dat", ""},
      sprites = {G.clientVersion .. "/Tibia.spr", ""},
    }  
    incorrectThings = validateThings(things)
  end
  
  if #incorrectThings > 0 then
    g_logger.error(incorrectThings)
    if Updater and not checkedByUpdater[G.clientVersion] then
      checkedByUpdater[G.clientVersion] = true
      return Updater.check({
        version = G.clientVersion,
        host = G.host
      })
    else
      return EnterGame.onError(incorrectThings)
    end
  end
  
  onSessionKey(nil, session["sessionkey"])
  
  for _, world in pairs(playdata["worlds"]) do
    worlds[world.id] = {
      name = world.name,
      port = world.externalportunprotected or world.externalportprotected or world.externaladdress,
      address = world.externaladdressunprotected or world.externaladdressprotected or world.externalport
    }
  end
  
  for _, character in pairs(playdata["characters"]) do
    local world = worlds[character.worldid]
    if world then
      table.insert(characters, {
        name = character.name,
        worldName = world.name,
        worldIp = world.address,
        worldPort = world.port
      })
    end
  end
  
  if g_proxy then
    g_proxy.clear()
    if playdata["proxies"] then
      for i, proxy in ipairs(playdata["proxies"]) do
        g_proxy.addProxy(proxy["host"], tonumber(proxy["port"]), tonumber(proxy["priority"]))
      end
    end
  end
  
  g_game.setCustomProtocolVersion(0)
  g_game.chooseRsa(G.host)
  g_game.setClientVersion(G.clientVersion)
  g_game.setProtocolVersion(g_game.getClientProtocolVersion(G.clientVersion))
  g_game.setCustomOs(-1)
  if not g_game.getFeature(GameExtendedOpcode) then
    g_game.setCustomOs(5)
  end
  
  onCharacterList(nil, characters, account, nil)  
end

local function onHTTPResult(data, err)
  if waitingForHttpResults == 0 then
    return
  end
  
  waitingForHttpResults = waitingForHttpResults - 1
  if err and waitingForHttpResults > 0 then
    return
  end

  if err then
    return EnterGame.onError(err)
  end
  waitingForHttpResults = 0 
  if data['error'] and data['error']:len() > 0 then
    return EnterGame.onLoginError(data['error'])
  elseif data['errorMessage'] and data['errorMessage']:len() > 0 then
    return EnterGame.onLoginError(data['errorMessage'])
  end
  
  if type(data["session"]) == "table" and type(data["playdata"]) == "table" then
    return onTibia12HTTPResult(data["session"], data["playdata"])
  end  
  
  local characters = data["characters"]
  local account = data["account"]
  local session = data["session"]
  local version = data["version"]
  local things = data["things"]
  local customProtocol = data["customProtocol"]
  local features = data["features"]
  local settings = data["settings"]
  local rsa = data["rsa"]
  local proxies = data["proxies"]

  local incorrectThings = validateThings(things)
  if #incorrectThings > 0 then
    g_logger.info(incorrectThings)
    return EnterGame.onError(incorrectThings)
  end
  
  g_game.setCustomProtocolVersion(0)
  if customProtocol ~= nil then
    customProtocol = tonumber(customProtocol)
    if customProtocol ~= nil and customProtocol > 0 then
      g_game.setCustomProtocolVersion(customProtocol)
    end
  end
  
  if settings ~= nil then
    for option, value in pairs(settings) do
      modules.client_options.setOption(option, value, true)
    end
  end
    
  G.clientVersion = version
  g_game.setClientVersion(version)
  g_game.setProtocolVersion(g_game.getClientProtocolVersion(version))  
  g_game.setCustomOs(-1)
  
  if rsa ~= nil then
    g_game.setRsa(rsa)
  end

  if features ~= nil then
    parseFeatures(features)
  end

  if session ~= nil and session:len() > 0 then
    onSessionKey(nil, session)
  end
  
  if g_proxy then
    g_proxy.clear()
    if proxies then
      for i, proxy in ipairs(proxies) do
        g_proxy.addProxy(proxy["host"], tonumber(proxy["port"]), tonumber(proxy["priority"]))
      end
    end
  end
  
  onCharacterList(nil, characters, account, nil)  
end


-- ============================================================
-- PUBLIC FUNCTIONS
-- ============================================================

function EnterGame.init()
  if USE_NEW_ENERGAME then return end
  enterGame = g_ui.displayUI('entergame')
  if LOGPASS ~= nil then
    logpass = g_ui.loadUI('logpass', enterGame:getParent())
  end
  
  serverSelectorPanel = enterGame:getChildById('serverSelectorPanel')
  customServerSelectorPanel = enterGame:getChildById('customServerSelectorPanel')
  
  serverSelector = serverSelectorPanel:getChildById('serverSelector')
  rememberPasswordBox = enterGame:getChildById('rememberPasswordBox')
  camsBox = enterGame:getChildById("camsBox")
  serverHostTextEdit = customServerSelectorPanel:getChildById('serverHostTextEdit')
  clientVersionSelector = customServerSelectorPanel:getChildById('clientVersionSelector')
  worldSelector = enterGame:getChildById('worldSelector')
  accountSlotSelector = enterGame:getChildById('accountSlotSelector')

  if Servers ~= nil then
    for name, srv in pairs(Servers) do
      serverSelector:addOption(name)
    end
  end
  if serverSelector:getOptionsCount() == 0 or ALLOW_CUSTOM_SERVERS then
    serverSelector:addOption(tr("Another"))
  end
  for i, proto in pairs(protos) do
    clientVersionSelector:addOption(proto)
  end

  if serverSelector:getOptionsCount() == 1 then
    enterGame:setHeight(enterGame:getHeight() - serverSelectorPanel:getHeight())
    serverSelectorPanel:setOn(false)
  end

  -- Restaura o servidor/host/versão do último login feito pela lista "Server" (legado).
  -- Isso roda ANTES da restauração do World de propósito: a seleção de World é a
  -- fonte de verdade mais nova e precisa ser o último código a mexer no
  -- serverHostTextEdit, senão esse valor legado sobrescreve o host do mundo restaurado.
  local server = g_settings.get('server')
  local host = g_settings.get('host')
  local clientVersion = g_settings.get('client-version')

  if serverSelector:isOption(server) then
    serverSelector:setCurrentOption(server, false)
    if Servers == nil or Servers[server] == nil then
      serverHostTextEdit:setText(host)
    end
    clientVersionSelector:setOption(clientVersion)
  else
    server = ""
    host = ""
  end

  -- Popula o seletor de mundos
  -- (isInitializingEntergame evita que o próprio ComboBox, ao disparar
  -- onOptionChange sozinho durante o addOption do primeiro item, grave
  -- "primeiro mundo" nas settings por cima do que estava salvo)
  isInitializingEntergame = true
  for _, w in ipairs(worlds) do
    worldSelector:addOption(w.name)
  end

  -- Restaura o último mundo selecionado, ou usa o primeiro se não houver nenhum salvo
  local lastWorld = g_settings.get('last-world')
  local selectedWorld = worlds[1]
  if lastWorld and lastWorld:len() > 0 then
    for _, w in ipairs(worlds) do
      if w.name == lastWorld then
        selectedWorld = w
        break
      end
    end
  end
  worldSelector:setCurrentOption(selectedWorld.name, false)

  -- Seta o host do mundo selecionado (deve ser o último a escrever em serverHostTextEdit)
  serverHostTextEdit:setText(selectedWorld.host)

  -- Popula slots e restaura o último slot selecionado
  rebuildSlotCombo()
  local lastSlot = tonumber(g_settings.get('last-slot')) or 1
  if lastSlot < 1 or lastSlot > MAX_LOGIN_SLOTS then
    lastSlot = 1
  end
  selectedLoginSlot = lastSlot
  accountSlotSelector:setCurrentOption(slotOptionLabel(lastSlot), false)

  -- Carrega dados do slot restaurado nos campos
  local data = getSlotData(lastSlot)
  if data and (data.account:len() > 0 or data.password:len() > 0) then
    isLoadingSlot = true
    enterGame:getChildById('accountNameTextEdit'):setText(data.account)
    enterGame:getChildById('accountPasswordTextEdit'):setText(data.password)
    rememberPasswordBox:setChecked(true)
    isLoadingSlot = false
  else
    -- Restaura conta antiga (compatibilidade) se slot 1 estiver vazio
    local account = g_crypt.decrypt(g_settings.get('account'))
    local password = g_crypt.decrypt(g_settings.get('password'))
    if account and account:len() > 0 then
      enterGame:getChildById('accountNameTextEdit'):setText(account)
      enterGame:getChildById('accountPasswordTextEdit'):setText(password)
      rememberPasswordBox:setChecked(true)
    end
  end
  isInitializingEntergame = false

  g_keyboard.bindKeyDown('Ctrl+G', EnterGame.openWindow)

  if g_game.isOnline() then
    return EnterGame.hide()
  end

  scheduleEvent(function()
    EnterGame.show()
    dailyMonsterRequest()
  end, 100)
end

function EnterGame.terminate()
  if not enterGame then return end
  g_keyboard.unbindKeyDown('Ctrl+G')

  if logpass then
    logpass:destroy()
    logpass = nil
  end
  
  enterGame:destroy()
  if loadBox then
    loadBox:destroy()
    loadBox = nil
  end
  if protocolLogin then
    protocolLogin:cancelLogin()
    protocolLogin = nil
  end
  EnterGame = nil
end

function EnterGame.show()
  if not enterGame then return end
  enterGame:show()
  enterGame:raise()
  enterGame:focus()
  enterGame:getChildById('accountNameTextEdit'):focus()
  if logpass then
    logpass:show()
    logpass:raise()
    logpass:focus()
  end
end

function EnterGame.hide()
  if not enterGame then return end
  enterGame:hide()
  if logpass then
    logpass:hide()
    if modules.logpass then
      modules.logpass:hide()
    end
  end
end

function EnterGame.openWindow()
  if G.camsMenuActive then
    CamsList.show()
  elseif g_game.isOnline() then
    CharacterList.show()
  elseif not g_game.isLogging() and not CharacterList.isVisible() then
    EnterGame.show()
  end
end

function EnterGame.clearAccountFields()
  isLoadingSlot = true  -- evita que o clearText() abaixo dispare autoSaveCurrentSlot() e apague o slot
  enterGame:getChildById('accountNameTextEdit'):clearText()
  enterGame:getChildById('accountPasswordTextEdit'):clearText()
  enterGame:getChildById('accountTokenTextEdit'):clearText()
  isLoadingSlot = false

  enterGame:getChildById('accountNameTextEdit'):focus()
  g_settings.remove('account')
  g_settings.remove('password')
end

-- Chamada pelo ComboBox de mundo ao trocar de opção
function EnterGame.onWorldChange()
  local selected = worldSelector:getText()
  for _, w in ipairs(worlds) do
    if w.name == selected then
      serverHostTextEdit:setText(w.host)
      break
    end
  end
  if isInitializingEntergame then return end
  -- Salva o mundo escolhido para ser restaurado na próxima vez que abrir o cliente
  g_settings.set('last-world', selected)
  g_settings.save()
end

function EnterGame.onServerChange()
  server = serverSelector:getText()
  if server == tr("Another") then
    if not customServerSelectorPanel:isOn() then
      serverHostTextEdit:setText("")
      customServerSelectorPanel:setOn(true)  
      enterGame:setHeight(enterGame:getHeight() + customServerSelectorPanel:getHeight())
    end
  elseif customServerSelectorPanel:isOn() then
    enterGame:setHeight(enterGame:getHeight() - customServerSelectorPanel:getHeight())
    customServerSelectorPanel:setOn(false)
  end
  if Servers and Servers[server] ~= nil then
    if type(Servers[server]) == "table" then
      serverHostTextEdit:setText(Servers[server][1])
    else
      serverHostTextEdit:setText(Servers[server])
    end
  end
end

-- ============================================================
-- SLOT FUNCTIONS
-- ============================================================

-- Chamado quando o ComboBox de slots muda de opção
function EnterGame.onSlotChange()
  if not accountSlotSelector then return end
  if isInitializingEntergame then return end
  local optionText = accountSlotSelector:getText()
  local slot = getSlotIndexFromOption(optionText)
  if not slot then return end

  selectedLoginSlot = slot
  local data = getSlotData(slot)

  -- Salva o slot escolhido para ser restaurado na próxima vez que abrir o cliente
  g_settings.set('last-slot', slot)
  g_settings.save()

  isLoadingSlot = true
  if data and (data.account:len() > 0 or data.password:len() > 0) then
    enterGame:getChildById('accountNameTextEdit'):setText(data.account)
    enterGame:getChildById('accountPasswordTextEdit'):setText(data.password)
    rememberPasswordBox:setChecked(true)
  else
    enterGame:getChildById('accountNameTextEdit'):clearText()
    enterGame:getChildById('accountPasswordTextEdit'):clearText()
    rememberPasswordBox:setChecked(false)
  end
  isLoadingSlot = false
end

function EnterGame.onRememberPasswordChange()
  if not rememberPasswordBox:isChecked() then return end
  autoSaveCurrentSlot()
end

-- Chamado pelos TextEdits ao perder o foco ou ao digitar (conectar no .otui via @onChange)
function EnterGame.onAccountFieldChange()
  autoSaveCurrentSlot()
end

-- ============================================================

function EnterGame.doLoginAgain()
  if g_game.isOnline() then
    local errorBox = displayErrorBox(tr('Login Error'), tr('Cannot login while already in game.'))
    connect(errorBox, { onOk = EnterGame.show })
    return
  end
  
  G.account = enterGame:getChildById('accountNameTextEdit'):getText()
  G.password = enterGame:getChildById('accountPasswordTextEdit'):getText()
  G.authenticatorToken = enterGame:getChildById('accountTokenTextEdit'):getText()
  G.stayLogged = true
  G.server = serverSelector:getText():trim()
  G.host = serverHostTextEdit:getText()
  G.clientVersion = tonumber(clientVersionSelector:getText())  

  -- Garante que o slot atual salva no exato momento do login,
  -- independente do evento onChange dos campos ter disparado ou não
  saveSlotData(selectedLoginSlot, G.account, G.password)
  g_settings.save()
 
  if not rememberPasswordBox:isChecked() then
    g_settings.set('account', G.account)
    g_settings.set('password', G.password)  
  end
  g_settings.set('host', G.host)
  g_settings.set('server', G.server)
  g_settings.set('client-version', G.clientVersion)
  g_settings.save()

  protocolLogin = ProtocolLogin.create()
  protocolLogin.onLoginError = onProtocolError
  protocolLogin.onSessionKey = onSessionKey
  protocolLogin.onCharacterList = onCharacterList
  protocolLogin.onUpdateNeeded = onUpdateNeeded
  protocolLogin.onProxyList = onProxyList

  EnterGame.hide()
  loadBox = displayCancelBox(tr('Please wait'), tr('Connecting to login server...'))
  connect(loadBox, { onCancel = function(msgbox)
                                  loadBox = nil
                                  protocolLogin:cancelLogin()
                                  EnterGame.show()
                                end })

  local server_params = G.host:split(":")
  if G.host:lower():find("http") ~= nil then
    if #server_params >= 4 then
      G.host = server_params[1] .. ":" .. server_params[2] .. ":" .. server_params[3] 
      G.clientVersion = tonumber(server_params[4])
    elseif #server_params >= 3 then
      if tostring(tonumber(server_params[3])) == server_params[3] then
        G.host = server_params[1] .. ":" .. server_params[2] 
        G.clientVersion = tonumber(server_params[3])
      end
    end
    return EnterGame.doLoginHttp()      
  end

  local server_ip = server_params[1]
  local server_port = 7171
  if #server_params >= 2 then
    server_port = tonumber(server_params[2])
  end
  if #server_params >= 3 then
    G.clientVersion = tonumber(server_params[3])
  end
  if type(server_ip) ~= 'string' or server_ip:len() <= 3 or not server_port or not G.clientVersion then
    return EnterGame.onError("Invalid server, it should be in format IP:PORT or it should be http url to login script")  
  end
  
  if modules.game_things.isLoaded() then
    g_logger.info("Connecting...")
    protocolLogin:login(server_ip, server_port, G.account, G.password, G.authenticatorToken, G.stayLogged)
  else
    loadBox:destroy()
    loadBox = nil
    EnterGame.show()
  end
end

function EnterGame.showCams()
  EnterGame.hide()
  CamsList.create()
  CamsList.show()
end

function EnterGame.doLogin(account, password, token, host)
  if g_game.isOnline() then
    local errorBox = displayErrorBox(tr('Login Error'), tr('Cannot login while already in game.'))
    connect(errorBox, { onOk = EnterGame.show })
    return
  end
  
  G.account = account or enterGame:getChildById('accountNameTextEdit'):getText()
  G.password = password or enterGame:getChildById('accountPasswordTextEdit'):getText()
  G.authenticatorToken = token or enterGame:getChildById('accountTokenTextEdit'):getText()
  G.stayLogged = true
  G.server = serverSelector:getText():trim()
  G.host = host or serverHostTextEdit:getText()
  G.clientVersion = tonumber(clientVersionSelector:getText()) 
  
  -- Garante que o slot atual salva no exato momento do login,
  -- independente do evento onChange dos campos ter disparado ou não
  saveSlotData(selectedLoginSlot, G.account, G.password)
  g_settings.save()
 
  if not rememberPasswordBox:isChecked() then
    g_settings.set('account', G.account)
    g_settings.set('password', G.password)  
  end
  g_settings.set('host', G.host)
  g_settings.set('server', G.server)
  g_settings.set('client-version', G.clientVersion)
  g_settings.save()

  local server_params = G.host:split(":")
  if G.host:lower():find("http") ~= nil then
    if #server_params >= 4 then
      G.host = server_params[1] .. ":" .. server_params[2] .. ":" .. server_params[3] 
      G.clientVersion = tonumber(server_params[4])
    elseif #server_params >= 3 then
      if tostring(tonumber(server_params[3])) == server_params[3] then
        G.host = server_params[1] .. ":" .. server_params[2] 
        G.clientVersion = tonumber(server_params[3])
      end
    end
    return EnterGame.doLoginHttp()      
  end
  
  local server_ip = server_params[1]
  local server_port = 7171
  if #server_params >= 2 then
    server_port = tonumber(server_params[2])
  end
  if #server_params >= 3 then
    G.clientVersion = tonumber(server_params[3])
  end
  if type(server_ip) ~= 'string' or server_ip:len() <= 3 or not server_port or not G.clientVersion then
    return EnterGame.onError("Invalid server, it should be in format IP:PORT or it should be http url to login script")  
  end
  
  local things = {
    data = {G.clientVersion .. "/Tibia.dat", ""},
    sprites = {G.clientVersion .. "/Tibia.cwm", ""},
  }
  
  local incorrectThings = validateThings(things)
  if #incorrectThings > 0 then
    things = {
      data = {G.clientVersion .. "/Tibia.dat", ""},
      sprites = {G.clientVersion .. "/Tibia.spr", ""},
    }  
    incorrectThings = validateThings(things)
  end
  if #incorrectThings > 0 then
    g_logger.error(incorrectThings)
    if Updater and not checkedByUpdater[G.clientVersion] then
      checkedByUpdater[G.clientVersion] = true
      return Updater.check({
        version = G.clientVersion,
        host = G.host
      })
    else
      return EnterGame.onError(incorrectThings)
    end
  end

  protocolLogin = ProtocolLogin.create()
  protocolLogin.onLoginError = onProtocolError
  protocolLogin.onSessionKey = onSessionKey
  protocolLogin.onCharacterList = onCharacterList
  protocolLogin.onUpdateNeeded = onUpdateNeeded
  protocolLogin.onProxyList = onProxyList

  EnterGame.hide()
  loadBox = displayCancelBox(tr('Please wait'), tr('Connecting to login server...'))
  connect(loadBox, { onCancel = function(msgbox)
                                  loadBox = nil
                                  protocolLogin:cancelLogin()
                                  EnterGame.show()
                                end })

  if G.clientVersion == 1000 then
    G.clientVersion = 1100
  end
  g_game.setClientVersion(G.clientVersion)
  g_game.setProtocolVersion(g_game.getClientProtocolVersion(G.clientVersion))
  g_game.setCustomProtocolVersion(0)
  g_game.setCustomOs(-1)
  g_game.chooseRsa(G.host)
  if #server_params <= 3 and not g_game.getFeature(GameExtendedOpcode) then
    g_game.setCustomOs(2)
  end

  for i = 4, #server_params do
    g_game.enableFeature(tonumber(server_params[i]))
  end
  
  if g_proxy then
    g_proxy.clear()
  end
  
  if modules.game_things.isLoaded() then
    g_logger.info("Connecting...")
    protocolLogin:login(server_ip, server_port, G.account, G.password, G.authenticatorToken, G.stayLogged)
  else
    loadBox:destroy()
    loadBox = nil
    EnterGame.show()
  end
end

function EnterGame.doLoginHttp()
  if G.host == nil or G.host:len() < 10 then
    return EnterGame.onError("Invalid server url: " .. G.host)    
  end

  loadBox = displayCancelBox(tr('Please wait'), tr('Connecting to login server...'))
  connect(loadBox, { onCancel = function(msgbox)
                                  loadBox = nil
                                  EnterGame.show()
                                end })                                
                              
  local data = {
    type = "login",
    account = G.account,
    accountname = G.account,
    email = G.account,
    password = G.password,
    accountpassword = G.password,
    token = G.authenticatorToken,
    version = APP_VERSION,
    uid = G.UUID,
    stayloggedin = true
  }
  
  local server = serverSelector:getText()
  if Servers and Servers[server] ~= nil then
    if type(Servers[server]) == "table" then
      local urls = Servers[server]      
      waitingForHttpResults = #urls
      for _, url in ipairs(urls) do
        HTTP.postJSON(url, data, onHTTPResult)
      end
    else
      waitingForHttpResults = 1
      HTTP.postJSON(G.host, data, onHTTPResult)    
    end
  end
  EnterGame.hide()
end

function EnterGame.onError(err)
  if loadBox then
    loadBox:destroy()
    loadBox = nil
  end
  local errorBox = displayErrorBox(tr('Login Error'), err)
  errorBox.onOk = EnterGame.show
end

function EnterGame.onLoginError(err)
  if loadBox then
    loadBox:destroy()
    loadBox = nil
  end
  local errorBox = displayErrorBox(tr('Login Error'), err)
  errorBox.onOk = EnterGame.show
  if err:lower():find("invalid") or err:lower():find("not correct") or err:lower():find("or password") then
    EnterGame.clearAccountFields()
  end
end

function dailyMonsterRequest()
  if g_game.isOnline() then
    return true
  end

  if protocolLogin then
    protocolLogin:cancelLogin()
    protocolLogin = nil
  end

  local server_params = serverHostTextEdit:getText():split(":")
  g_game.setClientVersion(server_params[3])
  g_game.setProtocolVersion(g_game.getClientProtocolVersion(server_params[3]))
  g_game.setCustomProtocolVersion(0)
  g_game.setCustomOs(-1)
  g_game.chooseRsa(server_params[1])

  if not modules.game_things.isLoaded() then
    modules.game_things.load()
  end

  protocolLogin = ProtocolLogin.create()
  protocolLogin.onDailyMonsterRequest = onDailyMonsterRequest
  protocolLogin:dailyMonster(server_params[1], server_params[2])
end

function onDailyMonsterRequest(protocol, dailyMonsters)
  if g_game.isOnline() then
    return true
  end

  modules.client_background.updateDailyMonsters(dailyMonsters)
end