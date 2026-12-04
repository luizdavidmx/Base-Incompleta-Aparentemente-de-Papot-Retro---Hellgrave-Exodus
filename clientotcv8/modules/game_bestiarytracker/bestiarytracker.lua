--[[
  Bestiary Tracker (client)
  --------------------------
  Miniwindow que mostra até 10 bichos do bestiary escolhidos MANUALMENTE
  pelo player - adicionados pelo botão "Add to Tracker" no card de cada
  criatura, dentro da janela do Bestiary (ver o trackButton em
  game_bestiary/bestiary.otui e bestiary.lua).

  Comunicação 100% via opcode 111 (Config.TrackerOpCode no server,
  bestiary_tracker.lua), separado do opcode 115 usado pela janela
  principal do Bestiary e do 110 usado pelas Tasks.

  Ao contrário das Tasks (que aparecem sozinhas no tracker assim que
  ficam ativas), aqui a lista é sempre exatamente o que o server manda em
  "list" - o server é a fonte da verdade de quem está sendo trackeado.
]]

BestiaryTracker = {}
BestiaryTracker.Data = {}      -- lista ordenada: {id, name, outfit, kills, required, completed}
BestiaryTracker.Tracking = {}  -- [id] = true -> lookup rápido usado pelo card do Bestiary
BestiaryTracker.orderBestTrackerPanel = nil
BestiaryTracker.Button = nil

local OPCODE = 111

local settings = { filter = "completionPercent", direction = "ascKills" }

local function commaValue(n)
  n = tonumber(n) or 0
  local formatted = tostring(math.floor(n))

  while true do
    local k
    formatted, k = formatted:gsub("^(-?%d+)(%d%d%d)", "%1,%2")

    if k == 0 then
      break
    end
  end

  return formatted
end

local function sendAction(action, data)
  local protocolGame = g_game.getProtocolGame()

  if not protocolGame then
    return
  end

  protocolGame:sendExtendedOpcode(OPCODE, json.encode({
    action = action,
    data = data
  }))
end

function BestiaryTracker.Init()
  connect(g_game, {
    onGameStart = BestiaryTracker.onStart,
    onGameEnd = BestiaryTracker.onEnd
  })

  ProtocolGame.registerExtendedOpcode(OPCODE, onExtendedOpcode)

  BestiaryTracker.Button = modules.client_topmenu.addRightGameToggleButton(
    'killTrackerButton', tr('Kill Tracker'), '/images/topbuttons/prey_window', toggle, false, 11)

  if g_game.isOnline() then
    BestiaryTracker.onStart()
  end
end

function BestiaryTracker.Terminate()
  disconnect(g_game, {
    onGameStart = BestiaryTracker.onStart,
    onGameEnd = BestiaryTracker.onEnd
  })

  ProtocolGame.unregisterExtendedOpcode(OPCODE, onExtendedOpcode)

  if BestiaryTracker.Button then
    BestiaryTracker.Button:destroy()
    BestiaryTracker.Button = nil
  end

  BestiaryTracker.destroy()
end

-- ================= OPCODE =================

function onExtendedOpcode(protocol, code, buffer)
  if code ~= OPCODE then
    return
  end

  local ok, json_data = pcall(function()
    return json.decode(buffer)
  end)

  if not ok then
    g_logger.error("[BestiaryTracker] JSON error: " .. tostring(json_data))
    return
  end

  local action = json_data.action
  local data = json_data.data

  if action == "list" then
    BestiaryTracker.onList(data)
  elseif action == "update" then
    BestiaryTracker.onUpdate(data)
  end
end

-- ================= WINDOW =================

function BestiaryTracker.create()
  if BestiaryTracker.UI then
    return
  end

  local parent = modules.game_interface.getRightPanel()
  BestiaryTracker.UI = g_ui.loadUI("bestiarytracker", parent)

  if BestiaryTracker.UI.miniwindowScrollBar and BestiaryTracker.UI.miniwindowScrollBar.mergeStyle then
    BestiaryTracker.UI.miniwindowScrollBar:mergeStyle({["$!on"] = {}})
  end

  BestiaryTracker.UI:setContentMinimumHeight(80)
  BestiaryTracker.UI:setup()

  if BestiaryTracker.UI:getSettings("closed") == false then
    BestiaryTracker.UI:open(true)
  else
    BestiaryTracker.UI:close(true)
  end

  if BestiaryTracker.Button then
    BestiaryTracker.Button:setOn(BestiaryTracker.UI:isVisible())
  end
end

function BestiaryTracker.destroy()
  if BestiaryTracker.orderBestTrackerPanel then
    BestiaryTracker.orderBestTrackerPanel:destroy()
    BestiaryTracker.orderBestTrackerPanel = nil
  end

  if BestiaryTracker.UI then
    BestiaryTracker.UI:destroy()
    BestiaryTracker.UI = nil
  end
end

function BestiaryTracker.onStart()
  BestiaryTracker.Data = {}
  BestiaryTracker.Tracking = {}
  BestiaryTracker.loadSettings()
  BestiaryTracker.create()
  sendAction("refresh")
end

function BestiaryTracker.onEnd()
  if BestiaryTracker.UI then
    BestiaryTracker.UI.contentsPanel:destroyChildren()
  end

  BestiaryTracker.destroy()
  BestiaryTracker.Tracking = {}
  BestiaryTracker.Data = {}
end

function BestiaryTracker.onMiniWindowOpen()
  BestiaryTracker.RefreshList()

  if BestiaryTracker.Button then
    BestiaryTracker.Button:setOn(true)
  end
end

function BestiaryTracker.onMiniWindowClose()
  if BestiaryTracker.Button then
    BestiaryTracker.Button:setOn(false)
  end
end

function toggle()
  if not BestiaryTracker.UI then
    BestiaryTracker.create()
  end

  if not BestiaryTracker.UI then
    return
  end

  if BestiaryTracker.UI:isVisible() then
    BestiaryTracker.UI:close()
  else
    BestiaryTracker.UI:open()
    BestiaryTracker.RefreshList()
  end
end

function BestiaryTracker.openBestiary()
  if modules.game_bestiary and modules.game_bestiary.toggle then
    modules.game_bestiary.toggle()
  end
end

-- ================= DADOS =================

-- Usado pelo card do Bestiary (bestiary.lua) pra saber se mostra
-- "Add to Tracker" ou "Remove from Tracker" no botãozinho do card
function BestiaryTracker.isTracking(id)
  return BestiaryTracker.Tracking[id] and true or false
end

function BestiaryTracker.count()
  return #BestiaryTracker.Data
end

-- Chamado pelo card do Bestiary quando o player clica no botão do card,
-- e pelo próprio tracker quando o player remove pelo menu de contexto
function BestiaryTracker.requestTrack(id, enabled)
  if enabled then
    sendAction("add", {id = id})
  else
    sendAction("remove", {id = id})
  end
end

-- O server é a fonte da verdade: toda vez que a lista muda (add/remove),
-- ele reenvia ela inteira - a gente só substitui local e redesenha.
function BestiaryTracker.onList(data)
  BestiaryTracker.Data = data or {}
  BestiaryTracker.Tracking = {}

  for _, entry in ipairs(BestiaryTracker.Data) do
    BestiaryTracker.Tracking[entry.id] = true
  end

  BestiaryTracker.RefreshList()
  BestiaryTracker.notifyBestiaryWindow()
end

-- Update pontual de 1 bicho (a cada kill de algo trackeado).
-- Faz MERGE em cima da entrada existente em vez de substituir ela inteira -
-- se um dia o server mandar um "update" sem outfit/name (parcial), a gente
-- não perde o que já tinha e a sprite não some do item.
function BestiaryTracker.onUpdate(entry)
  for i, existing in ipairs(BestiaryTracker.Data) do
    if existing.id == entry.id then
      existing.kills = entry.kills
      existing.required = entry.required or existing.required
      existing.completed = entry.completed

      if entry.name then
        existing.name = entry.name
      end

      if entry.outfit then
        existing.outfit = entry.outfit
      end

      BestiaryTracker.RefreshList()
      return
    end
  end
end

-- Avisa a janela do Bestiary (se estiver montada) pra atualizar o
-- texto/estado do botão "Add to Tracker" de cada card
function BestiaryTracker.notifyBestiaryWindow()
  if modules.game_bestiary and modules.game_bestiary.onTrackerChanged then
    modules.game_bestiary.onTrackerChanged()
  end
end

-- ================= LISTAGEM / RENDER =================

function BestiaryTracker.SetProgress(widget, currentValue, maxValue)
  local percent = 0

  if maxValue and maxValue > 0 then
    percent = (currentValue / maxValue) * 100
  end

  if percent > 100 then
    percent = 100
  elseif percent < 0 then
    percent = 0
  end

  -- Mesma faixa de cores da Task Tracker, pra ficar visualmente igual
  if percent > 92 then
    widget.killsBar:setBackgroundColor("#00BC00")
  elseif percent > 60 then
    widget.killsBar:setBackgroundColor("#50A150")
  elseif percent > 30 then
    widget.killsBar:setBackgroundColor("#A1A100")
  elseif percent > 8 then
    widget.killsBar:setBackgroundColor("#BF0A0A")
  elseif percent > 3 then
    widget.killsBar:setBackgroundColor("#910F0F")
  else
    widget.killsBar:setBackgroundColor("#850C0C")
  end

  widget.killsBar:setPercent(percent)
end

function BestiaryTracker.getTasksContainer()
  if not BestiaryTracker.UI then
    return nil
  end

  return BestiaryTracker.UI.contentsPanel.tasksContainer
end

function BestiaryTracker.CreateItem(entry)
  if not BestiaryTracker.UI then
    return
  end

  local widget = g_ui.createWidget("BestiaryTrackerItem", BestiaryTracker.UI.contentsPanel.bestiaryContainer)
  widget:setId(tostring(entry.id))

  if entry.outfit then
    local outfit = entry.outfit
    outfit.shader = "default"
    widget.creature:setOutfit(outfit)
    widget.creature:setCenter(true)
  end

  if entry.name and entry.name:len() > 12 then
    widget.label:setText(entry.name:sub(1, 9) .. "...")
  else
    widget.label:setText(entry.name or "")
  end

  widget.kills:setText(commaValue(entry.kills) .. "/" .. commaValue(entry.required))
  BestiaryTracker.SetProgress(widget, entry.kills, entry.required)

  if entry.completed then
    widget.killsBar:setBackgroundColor("#00BC00")
  end

  -- Igual ao Task Tracker: qualquer clique no item abre o menu de contexto
  -- pra remover (não tem ação de "abrir bestiary" separada aqui de propósito).
  widget.onMouseRelease = function(self, mousePosition, mouseButton)
    BestiaryTracker.openContextMenu(entry.id, entry.name, mousePosition)
    return true
  end
end

function BestiaryTracker.openContextMenu(id, name, mousePosition)
  local menu = g_ui.createWidget("PopupMenu")
  menu:setGameMenu(true)

  menu:addOption("Remove " .. (name or "creature") .. " from Tracker", function()
    BestiaryTracker.requestTrack(id, false)
  end)

  menu:display(mousePosition)
end

function BestiaryTracker.ApplySorting(list)
  local filter = settings.filter
  local asc = settings.direction == "ascKills"

  local function fallback(a, b)
    return (a.id or 0) < (b.id or 0)
  end

  local function cmpName(a, b)
    local A = a.name or ""
    local B = b.name or ""

    if A < B then return asc end
    if A > B then return not asc end

    return fallback(a, b)
  end

  local function cmpPercent(a, b)
    local A = (a.kills or 0) / (((a.required or 0) == 0) and 1 or a.required)
    local B = (b.kills or 0) / (((b.required or 0) == 0) and 1 or b.required)

    if A < B then return asc end
    if A > B then return not asc end

    return fallback(a, b)
  end

  local function cmpRemaining(a, b)
    local A = (a.required or 0) - (a.kills or 0)
    local B = (b.required or 0) - (b.kills or 0)

    if A < B then return asc end
    if A > B then return not asc end

    return fallback(a, b)
  end

  if filter == "ascName" then
    table.sort(list, cmpName)
  elseif filter == "completionPercent" then
    table.sort(list, cmpPercent)
  elseif filter == "remainingKills" then
    table.sort(list, cmpRemaining)
  end
end

function BestiaryTracker.RefreshList()
  if not BestiaryTracker.UI then
    return
  end

  BestiaryTracker.UI.contentsPanel.bestiaryContainer:destroyChildren()

  if not BestiaryTracker.Data or #BestiaryTracker.Data == 0 then
    local label = g_ui.createWidget("Label", BestiaryTracker.UI.contentsPanel.bestiaryContainer)
    label:setText("No creatures tracked.\nOpen the Bestiary and click 'Add to Tracker'.")
    label:setColor("#888888")
    return
  end

  BestiaryTracker.ApplySorting(BestiaryTracker.Data)

  for _, entry in ipairs(BestiaryTracker.Data) do
    BestiaryTracker.CreateItem(entry)
  end
end

function BestiaryTracker.SortList(filter, direction)
  settings.filter = filter
  settings.direction = direction
  BestiaryTracker.saveSettings()
  BestiaryTracker.RefreshList()

  if BestiaryTracker.orderBestTrackerPanel then
    BestiaryTracker.orderBestTrackerPanel:destroy()
    BestiaryTracker.orderBestTrackerPanel = nil
  end
end

function BestiaryTracker.openOrderBestTrackerPanel(widget)
  if BestiaryTracker.orderBestTrackerPanel then
    BestiaryTracker.orderBestTrackerPanel:destroy()
    BestiaryTracker.orderBestTrackerPanel = nil
    return
  end

  local pos = widget.getLastClickPosition and widget:getLastClickPosition() or g_window.getMousePosition()
  local panel = g_ui.createWidget("OrderBestiaryPanel", g_ui.getRootWidget())
  BestiaryTracker.orderBestTrackerPanel = panel
  panel:setPosition({x = pos.x - 40, y = pos.y + 5})
  panel:raise()
  panel:focus()

  local optsRoot = panel:recursiveGetChildById("options")

  if not optsRoot then
    return
  end

  local filterGroup = {
    optsRoot:recursiveGetChildById("ascName"),
    optsRoot:recursiveGetChildById("completionPercent"),
    optsRoot:recursiveGetChildById("remainingKills")
  }

  local directionGroup = {
    optsRoot:recursiveGetChildById("ascKills"),
    optsRoot:recursiveGetChildById("descKills")
  }

  local internalUpdate = true

  for _, w in ipairs(filterGroup) do
    if w then
      w:setChecked(w:getId() == settings.filter)
    end
  end

  for _, w in ipairs(directionGroup) do
    if w then
      w:setChecked(w:getId() == settings.direction)
    end
  end

  internalUpdate = false

  local function bindGroup(group, isFilter)
    for _, w in ipairs(group) do
      if w then
        local function applySelection()
          if internalUpdate then
            return
          end

          internalUpdate = true

          for _, other in ipairs(group) do
            if other then
              other:setChecked(other == w)
            end
          end

          internalUpdate = false

          if isFilter then
            settings.filter = w:getId()
          else
            settings.direction = w:getId()
          end

          BestiaryTracker.SortList(settings.filter, settings.direction)
        end

        w.onCheckChange = function()
          applySelection()
        end
      end
    end
  end

  bindGroup(filterGroup, true)
  bindGroup(directionGroup, false)

  panel.onFocusChange = function()
    scheduleEvent(function()
      if BestiaryTracker.orderBestTrackerPanel then
        BestiaryTracker.orderBestTrackerPanel:destroy()
        BestiaryTracker.orderBestTrackerPanel = nil
      end
    end, 10)
  end
end

function BestiaryTracker.saveSettings()
  local name = g_game.getCharacterName()

  if not name or name == "" then
    return
  end

  g_settings.set("bestiaryTracker-" .. name .. "-filter", settings.filter)
  g_settings.set("bestiaryTracker-" .. name .. "-direction", settings.direction)
end

function BestiaryTracker.loadSettings()
  local name = g_game.getCharacterName()
  settings = {filter = "completionPercent", direction = "ascKills"}

  if not name or name == "" then
    return
  end

  settings.filter = g_settings.get("bestiaryTracker-" .. name .. "-filter") or settings.filter
  settings.direction = g_settings.get("bestiaryTracker-" .. name .. "-direction") or settings.direction
end