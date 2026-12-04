local CODE = 134
local MAX_SLOTS_CLIENT = 10

local window = nil
local rowWidgets = {}
local rowState = {}
local categoryList = {} -- { {id=1,name="Helmets"}, ... } vindo do server

local state = {
  maxSlots = MAX_SLOTS_CLIENT
}

local updateRowVisual
local setRowBackpack
local setRowCategory
local buildRow
local applyStateToRows
local createWindowUI
local toggle
local centerWindow
local populateCategoryCombo
local pullInbox
local pullRunesToPouch

-- =====================================================
-- HELPERS
-- =====================================================
local function rw(id)
  if not window then return nil end
  return window:recursiveGetChildById(id)
end

local function sendPacket(action, data)
  local proto = g_game.getProtocolGame()
  if proto then
    proto:sendExtendedOpcode(CODE, json.encode({ action = action, data = data or {} }))
  end
end

local function destroyWindow()
  if window then window:destroy() window = nil end
  rowWidgets = {}
  rowState = {}
end

centerWindow = function()
  if not window then return end
  local rootSize = rootWidget:getSize()
  local windowSize = window:getSize()
  window:setPosition({
    x = math.floor((rootSize.width - windowSize.width) / 2),
    y = math.floor((rootSize.height - windowSize.height) / 2)
  })
end

-- =====================================================
-- ESTADO DAS LINHAS
-- =====================================================
setRowCategory = function(i, categoryId)
  local data = rowState[i]
  if not data then return end
  data.category = categoryId
  updateRowVisual(i)
end

-- backpackMark: identificador unico da instancia fisica (gerado pelo
-- server no resolve), necessario pra confirmar o save corretamente.
setRowBackpack = function(i, backpackId, clientId, name, backpackMark)
  local data = rowState[i]
  if not data then return end
  data.backpackId = backpackId
  data.backpackClientId = clientId
  data.backpackName = name
  data.backpackMark = backpackMark
  updateRowVisual(i)
end

populateCategoryCombo = function(combo)
  if not combo then return end
  combo:clearOptions()
  combo:addOption("Selecione a categoria...", 0)
  for _, c in ipairs(categoryList) do
    combo:addOption(c.name, c.id)
  end
end

updateRowVisual = function(i)
  local row = rowWidgets[i]
  local data = rowState[i]
  if not row or not data then return end

  local categoryCombo  = row:getChildById("categoryCombo")
  local backpackSlot   = row:getChildById("backpackSlot")
  local bpNameLbl      = row:getChildById("backpackNameLabel")
  local saveBtn        = row:getChildById("saveButton")
  local removeBtn      = row:getChildById("removeButton")
  local numberLbl      = row:getChildById("slotNumberLabel")

  if numberLbl then numberLbl:setText(tostring(i)) end

  if categoryCombo then
    if data.category and data.category ~= 0 then
      categoryCombo:setCurrentOptionByData(data.category)
    else
      categoryCombo:setCurrentOptionByData(0)
    end
  end

  local bpIcon = backpackSlot and backpackSlot:getChildById("backpackIcon")
  if bpIcon then bpIcon:setItemId(data.backpackClientId or 0) end

  if bpNameLbl then
    if data.backpackId and data.backpackId ~= 0 then
      bpNameLbl:setText(data.backpackName or ("Item " .. data.backpackId))
    else
      bpNameLbl:setText("Arraste a backpack aqui")
    end
  end

  local hasCategory = data.category ~= nil and data.category ~= 0
  local hasBackpack  = data.backpackId ~= nil and data.backpackId ~= 0
  local isComplete   = hasCategory and hasBackpack
  local isDirty = isComplete and (
    data.category   ~= data.savedCategory or
    data.backpackId ~= data.savedBackpackId
  )

  if saveBtn then
    saveBtn:setVisible(isComplete)
    if isComplete then
      if isDirty then
        saveBtn:setText("Salvar")
        saveBtn:setEnabled(true)
      else
        saveBtn:setText("Salvo")
        saveBtn:setEnabled(false)
      end
    end
  end

  if removeBtn then
    removeBtn:setVisible(hasCategory or hasBackpack)
  end
end

-- =====================================================
-- MONTA CADA LINHA
-- =====================================================
buildRow = function(i)
  local list = rw("slotsScroll")
  if not list then return end

  local row = g_ui.createWidget("OrganizerSlotRow", list)
  rowWidgets[i] = row
  rowState[i] = {}

  local categoryCombo = row:getChildById("categoryCombo")
  local backpackSlot   = row:getChildById("backpackSlot")
  local saveBtn        = row:getChildById("saveButton")
  local removeBtn      = row:getChildById("removeButton")

  if categoryCombo then
    populateCategoryCombo(categoryCombo)
    categoryCombo.onOptionChange = function(self, optionText, optionData)
      setRowCategory(i, optionData)
    end
  end

  if backpackSlot then
    backpackSlot.onDrop = function(self, widget, mousePos)
      if rowState[i].backpackId and rowState[i].backpackId ~= 0 then
        displayErrorBox("Organizer", "Esse slot ja tem uma backpack definida. De Clear no slot antes de escolher outra.")
        return false
      end

      local dragThing = widget.currentDragThing
      if not dragThing then return false end
      local pos = dragThing:getPosition()
      if not pos then return false end
      sendPacket("organizerResolveBackpack", {
        slotIndex = i,
        position  = { x = pos.x, y = pos.y, z = pos.z }
      })
      return false
    end
  end

  if saveBtn then
    saveBtn.onClick = function()
      local data = rowState[i]
      if not data or not data.category or data.category == 0 then return end
      if not data.backpackId or data.backpackId == 0 then return end
      if not data.backpackMark or data.backpackMark == "" then
        displayErrorBox("Organizer", "Arraste a backpack novamente antes de salvar.")
        return
      end
      sendPacket("organizerSaveSlot", {
        slotIndex    = i,
        category     = data.category,
        backpackId   = data.backpackId,
        backpackMark = data.backpackMark
      })
    end
  end

  if removeBtn then
    removeBtn.onClick = function()
      sendPacket("organizerRemoveSlot", { slotIndex = i })
    end
  end

  updateRowVisual(i)
end

applyStateToRows = function(slots)
  for i = 1, state.maxSlots do
    local s = slots[i]
    if s then
      rowState[i] = {
        category          = s.category,
        backpackId        = s.backpackId,
        backpackClientId  = s.backpackClientId,
        backpackName      = s.backpackName,
        -- backpackMark nao vem do server no state (so no resolve, dentro da
        -- mesma sessao) - slots ja salvos anteriormente nao precisam dele
        -- no client, o server ja tem o mark guardado no banco.
        savedCategory     = s.category,
        savedBackpackId   = s.backpackId
      }
    end
    updateRowVisual(i)
  end
end

-- =====================================================
-- CRIA A JANELA (so a UI - populada depois via organizerState)
-- =====================================================
createWindowUI = function()
  destroyWindow()
  window = g_ui.displayUI("organizerbackpack")
  if not window then return end

  for i = 1, MAX_SLOTS_CLIENT do
    buildRow(i)
  end

  centerWindow()
  window:show()
  window:raise()
  window:focus()
end

-- Fechar e sempre permitido localmente. Abrir depende do server confirmar
-- acesso (storage da Store) - so criamos a janela quando "organizerState"
-- chegar. Se o server recusar, ele manda "organizerError" e a janela nunca
-- e criada.
toggle = function()
  if window then
    sendPacket("organizerClose", {})
    destroyWindow()
  else
    sendPacket("organizerOpen", {})
  end
end

-- Puxa tudo que estiver no Inbox e bater com uma categoria configurada,
-- direto pras backpacks corretas. Nao depende da janela estar aberta.
pullInbox = function()
  sendPacket("organizerPullInbox", {})
end

-- Puxa runas do Inbox direto pra Rune Pouch do player, agrupando as cargas.
-- Independente do storage do Organizer - so precisa ter uma Rune Pouch na
-- mochila. Feedback vem por mensagem de chat normal (nao usa opcode de
-- resposta), entao nao precisa de handler extra aqui.
pullRunesToPouch = function()
  sendPacket("organizerPullRunesToPouch", {})
end

-- =====================================================
-- OPCODE
-- =====================================================
local function onExtendedOpcode(protocol, code, buffer)
  if code ~= CODE then return end
  local ok, packet = pcall(function() return json.decode(buffer) end)
  if not ok or not packet then return end

  local action = packet.action
  local data   = packet.data or {}

  if action == "organizerState" then
    state.maxSlots = tonumber(data.maxSlots) or MAX_SLOTS_CLIENT
    categoryList    = data.categories or categoryList

    if not window then
      createWindowUI()
    end

    for i = 1, state.maxSlots do
      local row = rowWidgets[i]
      local combo = row and row:getChildById("categoryCombo")
      if combo then populateCategoryCombo(combo) end
    end

    applyStateToRows(data.slots or {})
    return
  end

  if action == "organizerResolveBackpackResult" then
    local slotIndex = tonumber(data.slotIndex)
    if not slotIndex then return end
    setRowBackpack(slotIndex, data.itemId, data.clientId, data.name, data.mark)
    return
  end

  if action == "organizerError" then
    displayErrorBox("Organizer", data.message or "Erro desconhecido.")
    return
  end

  if action == "organizerClose" then
    destroyWindow()
    return
  end
end

-- =====================================================
-- INIT / TERMINATE
-- =====================================================
local function onGameEnd()
  destroyWindow()
end

function init()
  ProtocolGame.registerExtendedOpcode(CODE, onExtendedOpcode)
  connect(g_game, { onGameEnd = onGameEnd })
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(CODE, onExtendedOpcode)
  disconnect(g_game, { onGameEnd = onGameEnd })
  destroyWindow()
end

modules.game_organizerbackpack = {
  toggle = toggle,
  pullInbox = pullInbox,
  pullRunesToPouch = pullRunesToPouch
}