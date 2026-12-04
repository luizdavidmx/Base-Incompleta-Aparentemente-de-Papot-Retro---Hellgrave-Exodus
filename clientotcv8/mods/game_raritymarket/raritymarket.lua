local CODE = 126

local window = nil
local offerRows = {}
local selectedOfferId = nil
local currentCategory = 0
local sellReserved = false
local sellBusy = false

local RARITY_COLORS = {
  [0] = "#aaaaaa", [1] = "#ffffff", [2] = "#5599ff", [3] = "#cc66ff", [4] = "#ffd700", [5] = "#ff5555"
}

local RarityFrames = {
  [2] = "/images/ui/rarity_blue_frame",
  [3] = "/images/ui/rarity_purple_frame",
  [4] = "/images/ui/rarity_gold_frame",
  [5] = "/images/ui/rarity_divine_frame",
}
local DEFAULT_SLOT_IMAGE = "/images/ui/item-blessed"

local STATUS_NAMES = { [1] = "Sold", [2] = "Cancelled" }
local STATUS_COLORS = { [1] = "#55ff88", [2] = "#ff8855" }

local ICONS_PER_ROW = 8
local ICON_SIZE = 19

local function getIconClip(iconId)
  if not iconId then return "0 0 " .. ICON_SIZE .. " " .. ICON_SIZE end
  local col = (iconId - 1) % ICONS_PER_ROW
  local row = math.floor((iconId - 1) / ICONS_PER_ROW)
  return (col * ICON_SIZE) .. " " .. (row * ICON_SIZE) .. " " .. ICON_SIZE .. " " .. ICON_SIZE
end

local BASE_ICONS = { attack = 1, defense = 3, armor = 2 }

local AttrIconById = {
  [26] = 12, [27] = 12, [28] = 45, [29] = 45, [30] = 13, [31] = 13,
  [32] = 15, [33] = 49, [35] = 6, [36] = 32, [37] = 31, [38] = 33,
  [39] = 35, [40] = 34, [41] = 36,
}

local ResistanceBitToTooltipIndex = {
  [1] = 0, [2] = 1, [4] = 2, [8] = 3, [16] = 4, [32] = 5, [64] = 6,
  [128] = 7, [256] = 8, [512] = 9, [1024] = 10, [2048] = 11,
}
local ResistanceIconByIndex = {
  [0] = 30, [1] = 31, [2] = 34, [3] = 32, [5] = 37, [6] = 40,
  [8] = 61, [9] = 33, [10] = 36, [11] = 35,
}

local SkillIconByIndex = {
  [0] = 60, [1] = 30, [2] = 18, [3] = 19, [4] = 22, [5] = 25, [6] = 23,
}

local function getAttrIcon(attr)
  if attr.id == 12 then
    local combatBit = attr.types and attr.types[1]
    local idx = combatBit and ResistanceBitToTooltipIndex[combatBit]
    return idx and ResistanceIconByIndex[idx] or nil
  elseif attr.id == 14 then
    local skillIdx = attr.types and attr.types[1]
    return skillIdx and SkillIconByIndex[skillIdx] or nil
  end
  return AttrIconById[attr.id]
end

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
  offerRows = {}
  selectedOfferId = nil
  sellReserved = false
  sellBusy = false
end

local function applyRarityFrame(slotWidget, rarity)
  if not slotWidget then return end
  slotWidget:setImageSource(RarityFrames[tonumber(rarity) or 0] or DEFAULT_SLOT_IMAGE)
end

local function addAttrRow(parent, text, iconId)
  local row = g_ui.createWidget("AttrIconRow", parent)
  row:setText(text)
  local icon = row:getChildById("icon")
  if icon then
    if iconId then
      icon:setImageClip(getIconClip(iconId))
      icon:setVisible(true)
    else
      icon:setVisible(false)
    end
  end
  return row
end

local function clearPreview()
  local w
  w = rw("previewIcon") if w then w:setItemId(0) end
  w = rw("previewSlot") if w then w:setVisible(false) w:setImageSource(DEFAULT_SLOT_IMAGE) end
  w = rw("previewNameLabel") if w then w:setText("") end
  w = rw("previewRarityLabel") if w then w:setText("") end
  w = rw("previewPriceLabel") if w then w:setText("") end
  w = rw("buyButton") if w then w:setEnabled(false) end
  local attrsScroll = rw("previewAttrsScroll")
  if attrsScroll then attrsScroll:destroyChildren() end
end

local function selectCategoryButton(catId)
  local buttons = {
    [0] = "catAllButton", [1] = "catHelmetButton", [2] = "catArmorButton",
    [3] = "catLegsButton", [4] = "catBootsButton", [5] = "catWeaponButton", [6] = "catShieldButton"
  }
  for id, name in pairs(buttons) do
    local btn = rw(name)
    if btn then btn:setEnabled(id ~= catId) end
  end
end

-- =====================================================
-- BUY CONFIRM POPUP
-- =====================================================
local function hideBuyConfirm()
  local popup = rw("buyConfirmPopup")
  if popup then popup:setVisible(false) end
end

local function showBuyConfirm(message, onConfirm)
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
-- BROWSE
-- =====================================================
local function buildOfferRow(offer)
  local list = rw("offersScroll")
  if not list then return end

  local row = g_ui.createWidget("MarketOfferRow", list)
  row:setId("offer_" .. offer.id)

  local iconSlot = row:recursiveGetChildById("iconSlot")
  applyRarityFrame(iconSlot, offer.rarity)

  local icon = row:recursiveGetChildById("icon")
  if icon then icon:setItemId(offer.clientId) end

  local nameLbl = row:recursiveGetChildById("nameLabel")
  if nameLbl then
    nameLbl:setText(offer.itemName)
    nameLbl:setColor(RARITY_COLORS[offer.rarity] or "#ffffff")
  end

  local sellerLbl = row:recursiveGetChildById("sellerLabel")
  if sellerLbl then sellerLbl:setText(offer.sellerName) end

  local priceLbl = row:recursiveGetChildById("priceLabel")
  if priceLbl then priceLbl:setText(comma_value(offer.price) .. " gold") end

  row.onMousePress = function()
    selectedOfferId = offer.id
    sendPacket("marketPreview", { offerId = offer.id })
  end

  offerRows[offer.id] = { row = row, price = offer.price, name = offer.itemName }
end

local function renderOffers(offers)
  local list = rw("offersScroll")
  if not list then return end
  list:destroyChildren()
  offerRows = {}
  clearPreview()
  selectedOfferId = nil

  for _, offer in ipairs(offers) do
    buildOfferRow(offer)
  end

  if #offers > 0 then
    selectedOfferId = offers[1].id
    sendPacket("marketPreview", { offerId = offers[1].id })
  end
end

local function renderPreview(offerId, preview)
  if offerId ~= selectedOfferId then return end

  local w
  w = rw("previewIcon") if w then w:setItemId(preview.clientId) end
  w = rw("previewSlot")
  if w then
    w:setVisible(true)
    applyRarityFrame(w, preview.rarity)
  end
  w = rw("previewNameLabel")
  if w then
    w:setText(preview.name)
    w:setColor(RARITY_COLORS[preview.rarity] or "#ffffff")
  end
  w = rw("previewRarityLabel")
  if w then
    w:setText(preview.rarityName)
    w:setColor(RARITY_COLORS[preview.rarity] or "#ffffff")
  end

  local attrsScroll = rw("previewAttrsScroll")
  if attrsScroll then
    attrsScroll:destroyChildren()

    if preview.attack and preview.attack > 0 then
      addAttrRow(attrsScroll, "Attack: " .. preview.attack, BASE_ICONS.attack)
    end
    if preview.defense and preview.defense > 0 then
      addAttrRow(attrsScroll, "Defense: " .. preview.defense, BASE_ICONS.defense)
    end
    if preview.armor and preview.armor > 0 then
      addAttrRow(attrsScroll, "Armor: " .. preview.armor, BASE_ICONS.armor)
    end
    for _, attr in ipairs(preview.attributes or {}) do
      addAttrRow(attrsScroll, attr.name .. ": +" .. attr.value, getAttrIcon(attr))
    end
  end

  local offerData = offerRows[offerId]
  local priceLbl = rw("previewPriceLabel")
  if priceLbl and offerData then
    priceLbl:setText(comma_value(offerData.price) .. " gold")
  end

  w = rw("buyButton")
  if w then w:setEnabled(true) end
end

-- =====================================================
-- MY OFFERS
-- =====================================================
local function buildMyOfferRow(offer)
  local list = rw("myOffersScroll")
  if not list then return end

  local row = g_ui.createWidget("MyOfferRow", list)

  local iconSlot = row:recursiveGetChildById("iconSlot")
  applyRarityFrame(iconSlot, offer.rarity)

  local icon = row:recursiveGetChildById("icon")
  if icon then icon:setItemId(offer.clientId) end

  local nameLbl = row:recursiveGetChildById("nameLabel")
  if nameLbl then
    nameLbl:setText(offer.itemName)
    nameLbl:setColor(RARITY_COLORS[offer.rarity] or "#ffffff")
  end

  local sellerLbl = row:recursiveGetChildById("sellerLabel")
  if sellerLbl then sellerLbl:setText(offer.anonymous and "Anonymous listing" or "Public listing") end

  local priceLbl = row:recursiveGetChildById("priceLabel")
  if priceLbl then priceLbl:setText(comma_value(offer.price) .. " gold") end

  local cancelBtn = row:recursiveGetChildById("cancelButton")
  if cancelBtn then
    cancelBtn.onClick = function()
      sendPacket("marketCancel", { offerId = offer.id })
    end
  end
end

local function renderMyOffers(offers)
  local list = rw("myOffersScroll")
  if not list then return end
  list:destroyChildren()
  for _, offer in ipairs(offers) do
    buildMyOfferRow(offer)
  end
end

-- =====================================================
-- HISTORY
-- =====================================================
local function buildHistoryRow(entry)
  local list = rw("historyScroll")
  if not list then return end

  local row = g_ui.createWidget("HistoryRow", list)

  local iconSlot = row:recursiveGetChildById("iconSlot")
  applyRarityFrame(iconSlot, entry.rarity)

  local icon = row:recursiveGetChildById("icon")
  if icon then icon:setItemId(entry.clientId) end

  local nameLbl = row:recursiveGetChildById("nameLabel")
  if nameLbl then
    nameLbl:setText(entry.itemName)
    nameLbl:setColor(RARITY_COLORS[entry.rarity] or "#ffffff")
  end

  local sellerLbl = row:recursiveGetChildById("sellerLabel")
  if sellerLbl then
    sellerLbl:setText(entry.status == 1 and ("Sold to " .. (entry.buyerName or "?")) or "Returned to you")
  end

  local priceLbl = row:recursiveGetChildById("priceLabel")
  if priceLbl then priceLbl:setText(comma_value(entry.price) .. " gold") end

  local statusLbl = row:recursiveGetChildById("statusLabel")
  if statusLbl then
    statusLbl:setText(STATUS_NAMES[entry.status] or "?")
    statusLbl:setColor(STATUS_COLORS[entry.status] or "#ffffff")
  end
end

local function renderHistory(history)
  local list = rw("historyScroll")
  if not list then return end
  list:destroyChildren()
  for _, entry in ipairs(history) do
    buildHistoryRow(entry)
  end
end

-- =====================================================
-- TABS
-- =====================================================
local function showBrowse()
  local b1 = rw("browsePanel") if b1 then b1:setVisible(true) end
  local b2 = rw("myOffersPanel") if b2 then b2:setVisible(false) end
  local b3 = rw("historyPanel") if b3 then b3:setVisible(false) end
  local t1 = rw("browseTabButton") if t1 then t1:setEnabled(false) end
  local t2 = rw("myOffersTabButton") if t2 then t2:setEnabled(true) end
  local t3 = rw("historyTabButton") if t3 then t3:setEnabled(true) end
  sendPacket("marketFilter", { category = currentCategory })
end

local function showMyOffers()
  local b1 = rw("browsePanel") if b1 then b1:setVisible(false) end
  local b2 = rw("myOffersPanel") if b2 then b2:setVisible(true) end
  local b3 = rw("historyPanel") if b3 then b3:setVisible(false) end
  local t1 = rw("browseTabButton") if t1 then t1:setEnabled(true) end
  local t2 = rw("myOffersTabButton") if t2 then t2:setEnabled(false) end
  local t3 = rw("historyTabButton") if t3 then t3:setEnabled(true) end
  sendPacket("marketMyOffers", {})
end

local function showHistory()
  local b1 = rw("browsePanel") if b1 then b1:setVisible(false) end
  local b2 = rw("myOffersPanel") if b2 then b2:setVisible(false) end
  local b3 = rw("historyPanel") if b3 then b3:setVisible(true) end
  local t1 = rw("browseTabButton") if t1 then t1:setEnabled(true) end
  local t2 = rw("myOffersTabButton") if t2 then t2:setEnabled(true) end
  local t3 = rw("historyTabButton") if t3 then t3:setEnabled(false) end
  sendPacket("marketHistory", {})
end

-- =====================================================
-- SELL PANEL (reserve on drop / cancel / confirm)
-- =====================================================
local function resetSellPanel()
  sellReserved = false
  sellBusy = false
  local w
  w = rw("sellIcon") if w then w:setItemId(0) end
  w = rw("sellSlot") if w then w:setImageSource(DEFAULT_SLOT_IMAGE) end
  w = rw("sellHintLabel") if w then w:setVisible(true) end
  w = rw("sellPriceEdit") if w then w:setText("") end
  w = rw("anonymousCheckBox") if w then w:setChecked(false) end
  w = rw("sellCancelButton") if w then w:setVisible(false) end
  w = rw("sellConfirmButton") if w then w:setEnabled(false) end
end

local function updateSellConfirmButton()
  local btn = rw("sellConfirmButton")
  local priceEdit = rw("sellPriceEdit")
  if not btn or not priceEdit then return end
  local price = tonumber(priceEdit:getText())
  btn:setEnabled(sellReserved and price ~= nil and price > 0)
end

-- =====================================================
-- OPEN WINDOW
-- =====================================================
local function openWindow()
  destroyWindow()
  window = g_ui.displayUI("raritymarket")
  if not window then return end

  showBrowse()

  local btn
  btn = rw("browseTabButton") if btn then btn.onClick = showBrowse end
  btn = rw("myOffersTabButton") if btn then btn.onClick = showMyOffers end
  btn = rw("historyTabButton") if btn then btn.onClick = showHistory end

  local categories = {
    catAllButton = 0, catHelmetButton = 1, catArmorButton = 2, catLegsButton = 3,
    catBootsButton = 4, catWeaponButton = 5, catShieldButton = 6
  }
  for name, catId in pairs(categories) do
    local catBtn = rw(name)
    if catBtn then
      catBtn.onClick = function()
        currentCategory = catId
        selectCategoryButton(catId)
        sendPacket("marketFilter", { category = catId })
      end
    end
  end

  local buyBtn = rw("buyButton")
  if buyBtn then
    buyBtn.onClick = function()
      if not selectedOfferId then return end
      local offerData = offerRows[selectedOfferId]
      local priceText = offerData and comma_value(offerData.price) or "?"
      local nameText = offerData and offerData.name or "this item"

      showBuyConfirm(
        "Do you really want to buy " .. nameText .. " for " .. priceText .. " gold?",
        function()
          sendPacket("marketBuy", { offerId = selectedOfferId, category = currentCategory })
        end
      )
    end
  end

  local sellSlot = rw("sellSlot")
  if sellSlot then
    sellSlot.onDrop = function(self, widget, mousePos)
      if sellReserved or sellBusy then
        return false
      end
      local dragThing = widget.currentDragThing
      if not dragThing then return false end
      local pos = dragThing:getPosition()
      if not pos then return false end

      sellBusy = true
      local icon = rw("sellIcon")
      if icon then icon:setItemId(dragThing:getId()) end

      sendPacket("marketReserveItem", { position = { x = pos.x, y = pos.y, z = pos.z } })
      return true
    end
  end

  local priceEdit = rw("sellPriceEdit")
  if priceEdit then
    priceEdit.onTextChange = function(self, newText)
      local clean = newText:gsub("[^0-9]", "")
      if clean ~= newText then
        self:setText(clean)
        return
      end
      updateSellConfirmButton()
    end
  end

  local sellCancelBtn = rw("sellCancelButton")
  if sellCancelBtn then
    sellCancelBtn.onClick = function()
      if not sellReserved then return end
      sendPacket("marketCancelReserve", {})
    end
  end

  local sellConfirmBtn = rw("sellConfirmButton")
  if sellConfirmBtn then
    sellConfirmBtn.onClick = function()
      if not sellReserved then return end
      local price = tonumber(rw("sellPriceEdit"):getText())
      if not price or price <= 0 then return end
      local anonCheck = rw("anonymousCheckBox")
      local anonymous = anonCheck and anonCheck:isChecked() or false

      sendPacket("marketConfirmOffer", { price = price, anonymous = anonymous })
    end
  end

  hideBuyConfirm()

  window:show()
  window:raise()
  window:focus()
end

local function toggle()
  if window then
    sendPacket("marketClose", {})
    destroyWindow()
  else
    openWindow()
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
  local data = packet.data or {}

  if action == "marketState" then
    if not window then return end
    currentCategory = data.category or 0
    selectCategoryButton(currentCategory)
    local balanceLbl = rw("balanceLabel")
    if balanceLbl then balanceLbl:setText("Bank Balance: " .. comma_value(data.balance or 0) .. " gold") end
    renderOffers(data.offers or {})
    return
  end

  if action == "marketPreview" then
    renderPreview(tonumber(data.offerId), data.preview)
    return
  end

  if action == "marketMyOffers" then
    renderMyOffers(data.offers or {})
    return
  end

  if action == "marketHistory" then
    renderHistory(data.history or {})
    return
  end

  if action == "marketReserveResult" then
    sellBusy = false
    if data.success then
      sellReserved = true
      local slot = rw("sellSlot")
      if slot and data.preview then applyRarityFrame(slot, data.preview.rarity) end
      local hint = rw("sellHintLabel") if hint then hint:setVisible(false) end
      local cancelBtn = rw("sellCancelButton") if cancelBtn then cancelBtn:setVisible(true) end
      updateSellConfirmButton()
    else
      if not sellReserved then
        resetSellPanel()
      end
      displayErrorBox("Rarity Market", data.message or "Could not reserve this item.")
    end
    return
  end

  if action == "marketCancelResult" then
    if data.success then
      resetSellPanel()
    else
      displayErrorBox("Rarity Market", data.message or "Could not cancel the reservation.")
    end
    return
  end

  if action == "marketConfirmResult" then
    if data.success then
      resetSellPanel()
    else
      displayErrorBox("Rarity Market", data.message or "Could not list the item for sale.")
    end
    return
  end

  if action == "marketError" then
    displayErrorBox("Rarity Market", data.message or "Unknown error.")
    return
  end
end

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

modules.game_raritymarket = {
  toggle = toggle,
  openWindow = openWindow
}