local CODE = 121 -- precisa ser IGUAL ao OPCODE do itemlootpouch.lua server-side
local MAX_SLOTS_CLIENT = 15

local window = nil
local rowWidgets = {}
local rowState = {}

local state = {
  unlockedSlots = 3,
  maxSlots = MAX_SLOTS_CLIENT,
  slotCosts = {},
  currency = 0
}

-- Estado local do Rarity Collector (mesmo padrao dos slots: muda local,
-- so persiste no banco quando clica Salvar)
local rarityState = {
  unlocked = false,
  cost = 20,
  active = false,
  backpackId = 0,
  backpackClientId = 0,
  backpackName = "",
  savedActive = false,
  savedBackpackId = 0
}

local searchPopupTargetRow = nil
local searchDelayEvent = nil

local updateRowVisual
local setRowItem
local setRowBackpack
local applySearchSelection
local showSearchPopup
local hideSearchPopup
local showBuyConfirm
local hideBuyConfirm
local renderSearchResults
local buildRow
local applyStateToRows
local openWindow
local toggle
local centerWindow
local updateRarityVisual
local applyRarityState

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
-- POPUP DE CONFIRMACAO DE COMPRA (generico: slot OU rarity collector)
-- =====================================================
hideBuyConfirm = function()
  local popup = rw("buyConfirmPopup")
  if popup then popup:setVisible(false) end
end

-- message: texto a mostrar. onConfirm: funcao chamada se clicar "Sim".
showBuyConfirm = function(message, onConfirm)
  hideSearchPopup()

  local popup = rw("buyConfirmPopup")
  if not popup then return end
  popup:setVisible(true)
  popup:raise()

  local text = rw("buyConfirmText")
  if text then text:setText(message) end

  local yesBtn = rw("buyConfirmYesButton")
  if yesBtn then
    yesBtn.onClick = function()
      hideBuyConfirm()
      onConfirm()
    end
  end

  local noBtn = rw("buyConfirmNoButton")
  if noBtn then
    noBtn.onClick = function()
      hideBuyConfirm()
    end
  end
end

-- =====================================================
-- POPUP DE BUSCA
-- =====================================================
hideSearchPopup = function()
  local popup = rw("searchPopup")
  if popup then popup:setVisible(false) end
  searchPopupTargetRow = nil
end

showSearchPopup = function(rowIndex)
  hideBuyConfirm()

  searchPopupTargetRow = rowIndex

  local popup = rw("searchPopup")
  if not popup then return end
  popup:setVisible(true)
  popup:raise()

  local title = rw("searchPopupTitle")
  if title then title:setText("Item do slot " .. rowIndex) end

  local edit = rw("searchPopupEdit")
  if edit then
    edit:setText("")
    edit:focus()
  end

  local resultsPanel = rw("searchResultsPanel")
  if resultsPanel then resultsPanel:destroyChildren() end
end

renderSearchResults = function(matches)
  local panel = rw("searchResultsPanel")
  if not panel then return end
  panel:destroyChildren()

  for i, entry in ipairs(matches) do
    if i > 6 then break end

    local row = g_ui.createWidget("ItemLootSearchResultRow", panel)

    local icon = row:getChildById("icon")
    if icon then icon:setItemId(entry.clientId) end

    local nameLbl = row:getChildById("nameLabel")
    if nameLbl then nameLbl:setText(entry.name) end

    local addBtn = row:getChildById("addButton")
    if addBtn then
      addBtn.onClick = function()
        applySearchSelection(entry)
      end
    end
  end
end

local function doSearch(query)
  if not query or query:len() < 2 then
    local panel = rw("searchResultsPanel")
    if panel then panel:destroyChildren() end
    return
  end
  sendPacket("itemLootSearch", { query = query })
end

local function onSearchPopupTextChange(self, newText)
  if searchDelayEvent then removeEvent(searchDelayEvent) searchDelayEvent = nil end
  searchDelayEvent = scheduleEvent(function() doSearch(newText) end, 400)
end

applySearchSelection = function(entry)
  if not searchPopupTargetRow then return end
  setRowItem(searchPopupTargetRow, entry.id, entry.clientId, entry.name)
  hideSearchPopup()
end

-- =====================================================
-- ESTADO DAS LINHAS (slots normais)
-- =====================================================
setRowItem = function(i, itemId, clientId, name)
  local data = rowState[i]
  if not data then return end
  data.itemId = itemId
  data.clientId = clientId
  data.name = name
  updateRowVisual(i)
end

setRowBackpack = function(i, backpackId, clientId, name)
  local data = rowState[i]
  if not data then return end
  data.backpackId = backpackId
  data.backpackClientId = clientId
  data.backpackName = name
  updateRowVisual(i)
end

updateRowVisual = function(i)
  local row = rowWidgets[i]
  local data = rowState[i]
  if not row or not data then return end

  local lockOverlay   = row:getChildById("lockOverlay")
  local itemSlot       = row:getChildById("itemSlot")
  local backpackSlot    = row:getChildById("backpackSlot")
  local itemNameLbl    = row:getChildById("itemNameLabel")
  local bpNameLbl        = row:getChildById("backpackNameLabel")
  local saveBtn           = row:getChildById("saveButton")
  local removeBtn          = row:getChildById("removeButton")
  local numberLbl           = row:getChildById("slotNumberLabel")

  if numberLbl then numberLbl:setText(tostring(i)) end

  if not data.unlocked then
    if lockOverlay then
      lockOverlay:setVisible(true)
      local cost = data.cost
      local lockText = row:getChildById("lockTextLabel")
      local msg = cost
        and string.format("NOVO SLOT! Clique aqui para desbloquear usando %dx My Project Coins", cost)
        or "Indisponivel"
      if lockText then lockText:setText(msg) end
      lockOverlay:setTooltip(msg)
    end
    if itemSlot then itemSlot:setVisible(false) end
    if backpackSlot then backpackSlot:setVisible(false) end
    if itemNameLbl then itemNameLbl:setText("") end
    if bpNameLbl then bpNameLbl:setText("") end
    if saveBtn then saveBtn:setVisible(false) end
    if removeBtn then removeBtn:setVisible(false) end
    return
  end

  if lockOverlay then lockOverlay:setVisible(false) end
  if itemSlot then itemSlot:setVisible(true) end
  if backpackSlot then backpackSlot:setVisible(true) end

  local itemIcon = itemSlot and itemSlot:getChildById("itemIcon")
  if itemIcon then itemIcon:setItemId(data.clientId or 0) end

  local bpIcon = backpackSlot and backpackSlot:getChildById("backpackIcon")
  if bpIcon then bpIcon:setItemId(data.backpackClientId or 0) end

  if itemNameLbl then
    if data.itemId and data.itemId ~= 0 then
      itemNameLbl:setText(data.name or ("Item " .. data.itemId))
    else
      itemNameLbl:setText("")
    end
  end

  if bpNameLbl then
    if data.backpackId and data.backpackId ~= 0 then
      bpNameLbl:setText(data.backpackName or ("Item " .. data.backpackId))
    else
      bpNameLbl:setText("")
    end
  end

  local hasItem = data.itemId ~= nil and data.itemId ~= 0
  local isDirty = hasItem and (
    data.itemId ~= data.savedItemId or
    (data.backpackId or 0) ~= (data.savedBackpackId or 0)
  )

  if saveBtn then
    saveBtn:setVisible(hasItem)
    if hasItem then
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
    removeBtn:setVisible(hasItem)
  end
end

-- =====================================================
-- MONTA CADA LINHA
-- =====================================================
buildRow = function(i)
  local list = rw("slotsScroll")
  if not list then return end

  local row = g_ui.createWidget("AutolootSlotRow", list)
  rowWidgets[i] = row
  rowState[i] = { unlocked = false }

  local itemSlot = row:getChildById("itemSlot")
  local backpackSlot = row:getChildById("backpackSlot")
  local lockOverlay = row:getChildById("lockOverlay")
  local saveBtn = row:getChildById("saveButton")
  local removeBtn = row:getChildById("removeButton")

  if itemSlot then
    itemSlot.onDrop = function(self, widget, mousePos)
      if not rowState[i].unlocked then return false end
      local dragThing = widget.currentDragThing
      if not dragThing then return false end
      local pos = dragThing:getPosition()
      if not pos then return false end
      sendPacket("itemLootResolveItem", {
        slotIndex = i,
        target = "item",
        position = { x = pos.x, y = pos.y, z = pos.z }
      })
      return false
    end

    itemSlot.onMousePress = function()
      if not rowState[i].unlocked then return end
      showSearchPopup(i)
    end
  end

  if backpackSlot then
    backpackSlot.onDrop = function(self, widget, mousePos)
      if not rowState[i].unlocked then return false end

      if rowState[i].backpackId and rowState[i].backpackId ~= 0 then
        displayErrorBox("Loot Pouch", "Esse slot ja tem uma backpack definida. De Clear no slot antes de escolher outra.")
        return false
      end

      local dragThing = widget.currentDragThing
      if not dragThing then return false end
      local pos = dragThing:getPosition()
      if not pos then return false end
      sendPacket("itemLootResolveItem", {
        slotIndex = i,
        target = "backpack",
        position = { x = pos.x, y = pos.y, z = pos.z }
      })
      return false
    end
  end

  if saveBtn then
    saveBtn.onClick = function()
      local data = rowState[i]
      if not data or not data.itemId or data.itemId == 0 then return end
      sendPacket("itemLootSaveSlot", {
        slotIndex  = i,
        itemId     = data.itemId,
        backpackId = data.backpackId or 0
      })
    end
  end

  if removeBtn then
    removeBtn.onClick = function()
      sendPacket("itemLootRemoveSlot", { slotIndex = i })
    end
  end

  if lockOverlay then
    lockOverlay.onMousePress = function()
      if i ~= state.unlockedSlots + 1 then return end
      local cost = state.slotCosts[tostring(i)] or state.slotCosts[i]
      showBuyConfirm(
        string.format("Deseja desbloquear o slot %d por %dx My Project Coins?", i, cost or 0),
        function() sendPacket("itemLootBuySlot", {}) end
      )
    end
  end

  updateRowVisual(i)
end

applyStateToRows = function(slots)
  for i = 1, state.maxSlots do
    local s = slots[i]
    if s then
      rowState[i] = {
        unlocked          = s.unlocked,
        itemId            = s.itemId,
        clientId          = s.clientId,
        name              = s.name,
        backpackId        = s.backpackId,
        backpackClientId  = s.backpackClientId,
        backpackName      = s.backpackName,
        cost              = s.cost,
        savedItemId       = s.itemId,
        savedBackpackId   = s.backpackId
      }
    end
    updateRowVisual(i)
  end
end

local function updateCurrencyLabel()
  local lbl = rw("currencyLabel")
  if lbl then lbl:setText("Your My Project Coins: " .. tostring(state.currency)) end
end

-- =====================================================
-- RARITY COLLECTOR
-- =====================================================
updateRarityVisual = function()
  local lockOverlay   = rw("rarityLockOverlay")
  local checkbox        = rw("rarityCheckBox")
  local backpackSlot       = rw("rarityBackpackSlot")
  local bpNameLbl            = rw("rarityBackpackNameLabel")
  local saveBtn                 = rw("raritySaveButton")

  if not lockOverlay then return end -- janela ainda nao montada

  if not rarityState.unlocked then
    lockOverlay:setVisible(true)
    local lockText = rw("rarityLockTextLabel")
    local msg = string.format("RARITY COLLECTOR! Clique aqui para desbloquear usando %dx My Project Coins", rarityState.cost or 0)
    if lockText then lockText:setText(msg) end
    lockOverlay:setTooltip(msg)

    if checkbox then checkbox:setVisible(false) end
    if backpackSlot then backpackSlot:setVisible(false) end
    if bpNameLbl then bpNameLbl:setText("") end
    if saveBtn then saveBtn:setVisible(false) end
    return
  end

  lockOverlay:setVisible(false)
  if checkbox then
    checkbox:setVisible(true)
    checkbox:setChecked(rarityState.active)
  end
  if backpackSlot then backpackSlot:setVisible(true) end

  local bpIcon = backpackSlot and backpackSlot:getChildById("rarityBackpackIcon")
  if bpIcon then bpIcon:setItemId(rarityState.backpackClientId or 0) end

  if bpNameLbl then
    if rarityState.backpackId and rarityState.backpackId ~= 0 then
      bpNameLbl:setText(rarityState.backpackName or ("Item " .. rarityState.backpackId))
    else
      bpNameLbl:setText("Arraste uma backpack aqui")
    end
  end

  local isDirty = (rarityState.active ~= rarityState.savedActive)
    or ((rarityState.backpackId or 0) ~= (rarityState.savedBackpackId or 0))

  if saveBtn then
    saveBtn:setVisible(true)
    if isDirty then
      saveBtn:setText("Salvar")
      saveBtn:setEnabled(true)
    else
      saveBtn:setText("Salvo")
      saveBtn:setEnabled(false)
    end
  end
end

applyRarityState = function(data)
  if not data then return end
  rarityState.unlocked   = data.unlocked and true or false
  rarityState.cost       = tonumber(data.cost) or 20
  rarityState.active     = data.active and true or false
  rarityState.backpackId = tonumber(data.backpackId) or 0
  rarityState.backpackClientId = tonumber(data.backpackClientId) or 0
  rarityState.backpackName     = data.backpackName or ""
  rarityState.savedActive      = rarityState.active
  rarityState.savedBackpackId  = rarityState.backpackId
  updateRarityVisual()
end

local function setupRarityWidgets()
  local lockOverlay = rw("rarityLockOverlay")
  if lockOverlay then
    lockOverlay.onMousePress = function()
      showBuyConfirm(
        string.format("Deseja desbloquear o Rarity Collector por %dx My Project Coins?", rarityState.cost or 0),
        function() sendPacket("itemLootRarityBuy", {}) end
      )
    end
  end

  local checkbox = rw("rarityCheckBox")
  if checkbox then
    checkbox.onCheckChange = function(self, checked)
      rarityState.active = checked
      updateRarityVisual()
    end
  end

  local backpackSlot = rw("rarityBackpackSlot")
  if backpackSlot then
    backpackSlot.onDrop = function(self, widget, mousePos)
      if not rarityState.unlocked then return false end
      local dragThing = widget.currentDragThing
      if not dragThing then return false end
      local pos = dragThing:getPosition()
      if not pos then return false end
      sendPacket("itemLootRarityResolveBackpack", {
        position = { x = pos.x, y = pos.y, z = pos.z }
      })
      return false
    end
  end

  local saveBtn = rw("raritySaveButton")
  if saveBtn then
    saveBtn.onClick = function()
      sendPacket("itemLootRaritySave", {
        active     = rarityState.active,
        backpackId = rarityState.backpackId or 0
      })
    end
  end
end

-- =====================================================
-- OPEN WINDOW
-- =====================================================
openWindow = function()
  destroyWindow()
  window = g_ui.displayUI("itemlootpouch")
  if not window then return end

  for i = 1, MAX_SLOTS_CLIENT do
    buildRow(i)
  end

  setupRarityWidgets()

  local popupEdit = rw("searchPopupEdit")
  if popupEdit then
    popupEdit.onTextChange = onSearchPopupTextChange
  end

  local popupCloseBtn = rw("searchPopupCloseButton")
  if popupCloseBtn then
    popupCloseBtn.onClick = function() hideSearchPopup() end
  end

  centerWindow()
  window:show()
  window:raise()
  window:focus()
end

toggle = function()
  if window then
    sendPacket("itemLootClose", {})
    destroyWindow()
  end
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

  if action == "itemLootOpen" then
    openWindow()
    sendPacket("itemLootOpen", {})
    return
  end

  if action == "itemLootState" then
    if not window then return end
    state.unlockedSlots = tonumber(data.unlockedSlots) or 3
    state.maxSlots       = tonumber(data.maxSlots) or MAX_SLOTS_CLIENT
    state.slotCosts      = data.slotCosts or {}
    state.currency        = tonumber(data.currency) or 0
    applyStateToRows(data.slots or {})
    applyRarityState(data.rarityCollector)
    updateCurrencyLabel()
    return
  end

  if action == "itemLootSearchResult" then
    renderSearchResults(data.matches or {})
    return
  end

  if action == "itemLootResolveResult" then
    local slotIndex = tonumber(data.slotIndex)
    if not slotIndex then return end
    if data.target == "backpack" then
      setRowBackpack(slotIndex, data.itemId, data.clientId, data.name)
    else
      setRowItem(slotIndex, data.itemId, data.clientId, data.name)
    end
    return
  end

  if action == "itemLootRarityResolveResult" then
    rarityState.backpackId = data.itemId
    rarityState.backpackClientId = data.clientId
    rarityState.backpackName = data.name
    updateRarityVisual()
    return
  end

  if action == "itemLootError" then
    displayErrorBox("Loot Pouch", data.message or "Erro desconhecido.")
    return
  end

  if action == "itemLootClose" then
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

modules.game_itemlootpouch = {
  toggle = toggle,
  openWindow = openWindow
}