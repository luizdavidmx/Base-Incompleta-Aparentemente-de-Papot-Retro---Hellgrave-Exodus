local OPCODE = 133 -- TEM QUE bater com o mesmo numero usado no player.cpp e no server .lua
local APPLY_DELAY = 50 -- espera a janela existir antes de tentar mover
local SNAPSHOT_INTERVAL = 5000 -- manda o snapshot periodicamente, nao so no logout

local pendingPanels = {} -- cid (number) -> panelId (string), ainda nao aplicado
local snapshotEvent = nil

function init()
  ProtocolGame.registerExtendedOpcode(OPCODE, onExtendedOpcode)

  connect(Container, {
    onOpen = onContainerOpen
  })

  connect(g_game, {
    onGameStart = onGameStart,
    onGameEnd = onGameEnd
  })

  if g_game.isOnline() then
    onGameStart()
  end
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(OPCODE, onExtendedOpcode)

  disconnect(Container, {
    onOpen = onContainerOpen
  })

  disconnect(g_game, {
    onGameStart = onGameStart,
    onGameEnd = onGameEnd
  })

  stopSnapshotLoop()
end

function stopSnapshotLoop()
  if snapshotEvent then
    removeEvent(snapshotEvent)
    snapshotEvent = nil
  end
end

local function getWindowPanelId(window)
  if not window then
    return nil
  end

  local parent = window:getParent()
  if not parent then
    return nil
  end

  return parent:getId()
end

local function applyPending(container)
  local cid = container:getId()
  local panelId = pendingPanels[cid]
  if not panelId then
    return
  end

  if not container.window then
    return -- containers.lua ainda nao criou a janela, tenta de novo no proximo open
  end

  local currentParent = container.window:getParent()
  if currentParent and currentParent:getId() == panelId then
    pendingPanels[cid] = nil
    return
  end

  local targetPanel = g_ui.getRootWidget():recursiveGetChildById(panelId)
  if not targetPanel then
    pendingPanels[cid] = nil
    return
  end

  local ok, err = pcall(function()
    container.window:setParent(targetPanel, false)
  end)

  pendingPanels[cid] = nil
end

local function sendSnapshot()
  local parts = {}

  for _, container in pairs(g_game.getContainers()) do
    local panelId = getWindowPanelId(container.window)
    if panelId then
      table.insert(parts, container:getId() .. '|' .. panelId)
    end
  end

  if #parts == 0 then
    return
  end

  local proto = g_game.getProtocolGame()
  if proto then
    proto:sendExtendedOpcode(OPCODE, table.concat(parts, ';'))
  end
end

function onContainerOpen(container)
  scheduleEvent(function()
    applyPending(container)
  end, APPLY_DELAY)
end

function onGameStart()
  stopSnapshotLoop()

  local function loop()
    if next(pendingPanels) == nil then -- nao manda enquanto ainda tem correcao pendente
      sendSnapshot()
    end
    snapshotEvent = scheduleEvent(loop, SNAPSHOT_INTERVAL)
  end

  snapshotEvent = scheduleEvent(loop, SNAPSHOT_INTERVAL)
end

function onGameEnd()
  stopSnapshotLoop()
  if next(pendingPanels) == nil then
    sendSnapshot() -- tentativa final, best-effort (pode falhar se containers.lua ja destruiu as janelas)
  end
end

function onExtendedOpcode(protocol, opcode, buffer)
  if opcode ~= OPCODE then
    return
  end

  -- formato vindo do server: "cid|painel;cid2|painel2;..."
  for entry in buffer:gmatch('[^;]+') do
    local cidStr, panelId = entry:match('^(%d+)|(.+)$')
    if cidStr and panelId then
      pendingPanels[tonumber(cidStr)] = panelId
    end
  end

  -- se algum desses containers ja abriu antes do pacote chegar, aplica agora
  for _, container in pairs(g_game.getContainers()) do
    applyPending(container)
  end
end