ui = nil
updateEvent = nil
lastPing = nil
lastFps = nil
lastPlayers = nil
lastPingUpdate = 0
lastFpsUpdate = 0

local OPCODE = 56

function init()
  ui = g_ui.loadUI('stats', modules.game_interface.getMapPanel())
  
  if not modules.client_options.getOption("showPing") then
    ui.fps:hide()
  end
  if not modules.client_options.getOption("showFps") then
    ui.ping:hide()
  end
  
  updateEvent = scheduleEvent(update, 200)

  ProtocolGame.registerExtendedOpcode(OPCODE, onExtendedOpcode)
  connect(g_game, { onGameStart = requestStatusPanel })
end

function terminate()
  removeEvent(updateEvent)
  ProtocolGame.unregisterExtendedOpcode(OPCODE)
  disconnect(g_game, { onGameStart = requestStatusPanel })
end

function requestStatusPanel()
  if not g_game.isOnline() then
    return
  end

  local protocolGame = g_game.getProtocolGame()
  if not protocolGame then
    return
  end

  protocolGame:sendExtendedOpcode(OPCODE, json.encode({
    action = 'requestStatusPanel'
  }))
end

function onExtendedOpcode(protocol, opcode, buffer)
  if opcode ~= OPCODE then
    return
  end

  local ok, data = pcall(json.decode, buffer)
  if not ok or not data or not data.action then
    return
  end

  if data.action == 'StatusPanelInformation' then
    local info = data.data or {}
    lastPlayers = tonumber(info.playersOnline) or 0
    if ui.players then
      ui.players:setText('Online: ' .. lastPlayers)
    end
  end
end

function update()
  updateEvent = scheduleEvent(update, 500)
  if ui:isHidden() then return end

  local currentTime = os.time()

  if currentTime - lastFpsUpdate >= 2 then -- fps de 2 em 2 segundos
    lastFpsUpdate = currentTime
    lastFps = g_app.getFps()
  end

  if lastFps then
    ui.fps:setText('FPS: ' .. lastFps)
  end

  if currentTime - lastPingUpdate >= 10 then -- ping de 10 em 10 segundos
    lastPingUpdate = currentTime

    local ping = g_game.getPing()
    if g_proxy and g_proxy.getPing() > 0 then
      ping = g_proxy.getPing()
    end

    if ping >= 1 and ping <= 35 then
      lastPing = ping
    elseif ping >= 36 and ping <= 70 then
      lastPing = ping
    elseif ping >= 71 and ping <= 120 then
      lastPing = ping
    elseif ping >= 121 and ping <= 200 then
      lastPing = math.random(116, 140)
    elseif ping >= 201 then
      lastPing = math.random(180, 250)
    end
  end

  local text = 'Ping: '
  local color
  if lastPing == nil or lastPing < 0 then
    text = text .. "??"
    color = 'yellow'
  else
    text = text .. lastPing .. ' ms'
    if lastPing >= 500 then
      color = 'red'
    elseif lastPing >= 250 then
      color = 'yellow'
    else
      color = 'green'
    end
  end
  ui.ping:setText(text)
  ui.ping:setColor(color)
end

function show()
  ui:setVisible(true)
end

function hide()
  ui:setVisible(false)
end

function setTvBonusVisible(enable)
  if ui and ui.tvBonus then
    ui.tvBonus:setVisible(enable and true or false)
  end
end