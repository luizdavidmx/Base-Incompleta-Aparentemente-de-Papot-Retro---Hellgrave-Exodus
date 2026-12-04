local OPCODE = 113

Announcement = {
  data = {},
  minimized = false
}

local announcementWindow = nil
local blinkWarningPanel = nil
local restoreTab = nil


-- ============================================================
-- SOM DE ATENÇÃO
-- ============================================================

local function playAttentionSound()
  if not g_sounds then
    return
  end

  pcall(function()
    if g_sounds.enableAudio then
      g_sounds.enableAudio()
    end

    local channel = g_sounds.getChannel(
      SoundChannels.Effect or SoundChannels.Bot or 3
    )

    if not channel then
      return
    end

    if channel.setEnabled then
      channel:setEnabled(true)
    end

    if channel.stop then
      channel:stop(0)
    end

    if channel.setGain then
      channel:setGain(0.4)
    end

    channel:play("/sounds/atencao.ogg", 0, 0.1)
  end)
end


-- ============================================================
-- LIMPA EXPIRADOS
-- ============================================================

local function cleanupExpiredAnnouncements()
  local now = os.time()
  local newData = {}

  for _, data in ipairs(Announcement.data) do
    if not data.endTime or data.endTime > now then
      table.insert(newData, data)
    end
  end

  Announcement.data = newData

  if #Announcement.data == 0 then
    Announcement.minimized = false

    if blinkWarningPanel then
      blinkWarningPanel:setVisible(false)
    end

    if restoreTab then
      restoreTab:setVisible(false)
    end

    return false
  end

  return true
end


-- ============================================================
-- BADGE (ícone grande + aba minimizada)
-- ============================================================

local function updateCountBadge()
  local count = #Announcement.data
  local displayCount = tostring(math.min(count, 9))

  if blinkWarningPanel then
    local badge = blinkWarningPanel:getChildById("countBadge")

    if badge then
      badge:setText(displayCount)
      badge:setVisible(count > 0)
    end
  end

  if restoreTab then
    local badge = restoreTab:getChildById("restoreBadge")

    if badge then
      badge:setText(displayCount)
      badge:setVisible(count > 0)
    end
  end
end


-- ============================================================
-- MAP PANEL
-- ============================================================

local function getMapPanel()
  if modules.game_interface
      and modules.game_interface.getMapPanel then
    return modules.game_interface.getMapPanel()
  end

  return nil
end


-- ============================================================
-- CRIA ÍCONE + ABA DE RESTAURAR
-- ============================================================

local function createBlinkPanel()
  if blinkWarningPanel then
    return
  end

  local mapPanel = getMapPanel()

  if not mapPanel then
    return
  end

  blinkWarningPanel = g_ui.createWidget(
    "AnnouncementBlinkPanel",
    mapPanel
  )

  blinkWarningPanel:setVisible(false)
  blinkWarningPanel:raise()

  -- FORÇA A IMAGEM NOVA PELO LUA
  local icon = blinkWarningPanel:getChildById("blinkIcon")

  if icon then
    -- sem clip: o widget é 42x50 (definido no .otui) e o OTClient
    -- escala a imagem original (100x100) pra caber nesse tamanho sozinho
    icon:setImageSource("images/myprojectlogo.png")
  end

  blinkWarningPanel.onClick = onClickBlink

  blinkWarningPanel.onMousePress = function(
      self,
      mousePos,
      mouseButton)

    if mouseButton == MouseLeftButton then
      local icon = self:getChildById("blinkIcon")

      if icon then
        icon:setOpacity(0.7)
      end
    end

    return true
  end

  blinkWarningPanel.onMouseRelease = function(
      self,
      mousePos,
      mouseButton)

    if mouseButton == MouseLeftButton then
      local icon = self:getChildById("blinkIcon")

      if icon then
        icon:setOpacity(1.0)
      end
    end

    return true
  end

  -- BOTÃO DE MINIMIZAR
  -- fica no canto do ícone; phantom: false pra capturar o clique
  -- antes do painel (que abriria a janela do patch)
  local minimizeButton = blinkWarningPanel:getChildById("minimizeButton")

  if minimizeButton then
    minimizeButton.onClick = function()
      minimizeBlinkPanel()
      return true
    end
  end

  -- ABA DE RESTAURAR
  -- criada junto com o ícone, mas começa escondida.
  -- só aparece quando o jogador minimiza.
  if not restoreTab then
    restoreTab = g_ui.createWidget(
      "AnnouncementRestoreTab",
      mapPanel
    )

    restoreTab:setVisible(false)

    restoreTab.onClick = function()
      restoreBlinkPanel()
      return true
    end
  end
end


-- ============================================================
-- DESTROY ÍCONE + ABA
-- ============================================================

local function destroyBlinkPanel()
  if blinkWarningPanel then
    blinkWarningPanel:destroy()
    blinkWarningPanel = nil
  end

  if restoreTab then
    restoreTab:destroy()
    restoreTab = nil
  end

  Announcement.minimized = false
end


-- ============================================================
-- FECHA JANELA
-- ============================================================

function closeWindow()
  if announcementWindow then
    announcementWindow:destroy()
    announcementWindow = nil
  end
end


-- ============================================================
-- MOSTRA PATCH NOTES
-- ============================================================

local function showNormalAnnouncement(data)
  if not data then
    return
  end

  closeWindow()

  announcementWindow = g_ui.createWidget(
    "AnnounceWindow",
    g_ui.getRootWidget()
  )

  if not announcementWindow then
    return
  end

  local textWidget = announcementWindow:recursiveGetChildById("announceList")

  if not textWidget then
    return
  end

  local message = data.message or ""

  textWidget:setText(message)

  -- redimensiona o label pro tamanho real do texto (já respeitando o wrap na
  -- largura atual dele) -- é isso que o ScrollablePanel usa pra saber até
  -- onde precisa deixar o jogador dar scroll. Sem isso o label fica com a
  -- altura fixa de fallback (2000, definida no .otui) e o scroll fica com
  -- um espaço vazio grande sobrando no final.
  local ok, textSize = pcall(function()
    return textWidget:getTextSize()
  end)

  if ok and textSize and textSize.height and textSize.height > 0 then
    textWidget:setHeight(textSize.height + 20)
  end

  announcementWindow:show()
  announcementWindow:raise()
  announcementWindow:focus()

  announcementWindow.onEnter = closeWindow
  announcementWindow.onEscape = closeWindow

  -- garante que a janela sempre abre com o scroll lá no topo
  -- (o delay é pra dar tempo do layout recalcular a altura do texto antes de mexer na scrollbar)
  scheduleEvent(function()
    if not announcementWindow then
      return
    end

    local scrollBar = announcementWindow:getChildById("announceScrollBar")

    if scrollBar then
      scrollBar:setValue(0)
    end
  end, 50)
end


-- ============================================================
-- CLICK NO ÍCONE
-- ============================================================

function onClickBlink()
  if not cleanupExpiredAnnouncements() then
    return
  end

  local data = Announcement.data[1]

  if not data then
    return
  end

  showNormalAnnouncement(data)
end


-- ============================================================
-- MOSTRA ÍCONE + BADGE (respeita estado minimizado)
-- ============================================================

function showBlinkWarning()
  if not blinkWarningPanel then
    createBlinkPanel()
  end

  if not blinkWarningPanel then
    return
  end

  if not cleanupExpiredAnnouncements() then
    return
  end

  updateCountBadge()

  if Announcement.minimized then
    -- respeita a escolha do jogador: mantém só a aba pequena visível
    if restoreTab then
      restoreTab:setVisible(true)
      restoreTab:raise()
    end

    return
  end

  local icon = blinkWarningPanel:getChildById("blinkIcon")

  if icon then
    -- FORÇA NOVAMENTE A IMAGEM
    icon:setImageSource("images/myprojectlogo.png")
    icon:setVisible(true)
    icon:setOpacity(1.0)
  end

  blinkWarningPanel:setVisible(true)
  blinkWarningPanel:raise()
end


-- ============================================================
-- MINIMIZAR / RESTAURAR
-- ============================================================

function minimizeBlinkPanel()
  Announcement.minimized = true

  if blinkWarningPanel then
    blinkWarningPanel:setVisible(false)
  end

  updateCountBadge()

  if restoreTab then
    restoreTab:setVisible(true)
    restoreTab:raise()
  end
end

function restoreBlinkPanel()
  Announcement.minimized = false

  if restoreTab then
    restoreTab:setVisible(false)
  end

  showBlinkWarning()
end


-- ============================================================
-- RECEBE ANÚNCIO DO SERVIDOR
-- ============================================================

local function onAnnouncementMessage(
    id,
    type,
    message,
    startTime,
    endTime)

  if not message or message == "" then
    return
  end

  -- PATCH NOTES:
  -- existe apenas UM patch ativo.
  -- Se vier outro ID, substitui o anterior.
  --
  -- isNewAnnouncement controla se um anúncio minimizado deve
  -- "furar" o minimizado e voltar a aparecer: só acontece se
  -- for realmente um conteúdo novo (id diferente do atual).
  local isNewAnnouncement = true

  if id and id > 0 then
    local current = Announcement.data[1]

    if current and current.id == id then
      isNewAnnouncement = false
    end

    Announcement.data = {
      {
        id = id,
        type = type,
        message = message,
        startTime = startTime,
        endTime = endTime
      }
    }
  else
    table.insert(Announcement.data, {
      id = id,
      type = type,
      message = message,
      startTime = startTime,
      endTime = endTime
    })
  end

  cleanupExpiredAnnouncements()

  playAttentionSound()

  if g_window and g_window.flash then
    pcall(function()
      g_window.flash()
    end)
  end

  if isNewAnnouncement then
    -- anúncio genuinamente novo: força a voltar a aparecer
    -- mesmo que o jogador tivesse minimizado o anterior
    restoreBlinkPanel()
  else
    -- mesmo id de novo (reenvio): respeita o estado minimizado
    showBlinkWarning()
  end
end


-- ============================================================
-- OPCODE
-- ============================================================

local function onOpcode(protocol, opcode, json_data)
  if type(json_data) ~= "table" then
    return
  end

  if json_data.action ~= "announce" then
    return
  end

  onAnnouncementMessage(
    json_data.id or 0,
    json_data.type or 1,
    json_data.message or "",
    json_data.startTime or os.time(),
    json_data.endTime
  )
end


-- ============================================================
-- INIT
-- ============================================================

function init()
  g_ui.importStyle("announce")

  connect(g_game, {
    onGameStart = onGameStart,
    onGameEnd = onGameEnd
  })

  pcall(function()
    ProtocolGame.unregisterExtendedJSONOpcode(OPCODE)
  end)

  ProtocolGame.registerExtendedJSONOpcode(
    OPCODE,
    onOpcode
  )

  if g_game.isOnline() then
    onGameStart()
  end
end


-- ============================================================
-- TERMINATE
-- ============================================================

function terminate()
  disconnect(g_game, {
    onGameStart = onGameStart,
    onGameEnd = onGameEnd
  })

  pcall(function()
    ProtocolGame.unregisterExtendedJSONOpcode(OPCODE)
  end)

  onGameEnd()
end


-- ============================================================
-- GAME START
-- ============================================================

function onGameStart()
  Announcement.data = {}

  closeWindow()
  destroyBlinkPanel()

  scheduleEvent(function()
    createBlinkPanel()
  end, 400)
end


-- ============================================================
-- GAME END
-- ============================================================

function onGameEnd()
  closeWindow()
  destroyBlinkPanel()

  Announcement.data = {}
end