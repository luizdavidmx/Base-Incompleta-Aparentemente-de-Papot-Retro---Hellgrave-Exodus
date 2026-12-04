local CODE = 137

local window = nil
local offerRows = {}
local selectedOfferId = nil
local currentCategory = 0
local sellReserved = false
local sellBusy = false
local currentWorldName = nil
local charBazarWorldName = nil
local currentSortMode = "none"
local lastOffersRaw = {}

local qrCodeWindow = nil
local statusUpdateEvent = nil
local infoBoxWindow = nil

-- Estado generico do pagamento pix em andamento - compartilhado entre o
-- fluxo de ITEM e o fluxo de CHAR BAZAR, ja que na pratica so faz sentido
-- ter um QR code aberto por vez.
local activePixKind = nil -- "item" ou "char"
local activeLocalPaymentId = nil
local lastQrGeneratedAt = nil
local CLIENT_QR_COOLDOWN_SECONDS = 600

local urlBuy = "https://myproject.com.br/pix_market/market_buy.php"
local urlStatus = "https://myproject.com.br/pix_market/market_status.php"
local urlCancelPurchase = "https://myproject.com.br/pix_market/market_cancel_purchase.php"
local urlOauthConnect = "https://myproject.com.br/pix_market/oauth_connect.php"
local apiPassword = "teste@@"

-- ADAPTAR: mesmo dominio, novos arquivos (ver char_bazar_buy.php etc).
local urlCharBazarBuy = "https://myproject.com.br/pix_market/char_bazar_buy.php"
local urlCharBazarStatus = "https://myproject.com.br/pix_market/char_bazar_status.php"
local urlCharBazarCancelPurchase = "https://myproject.com.br/pix_market/char_bazar_cancel_purchase.php"

-- ── Char Bazar - estado ──────────────────────────────
local charBazarMode = "buy" -- "buy" ou "sell"
local charBazarOfferRows = {}
local selectedCharBazarOfferId = nil
local charBazarReserved = false
local charBazarReservedCharacterId = nil
local charBazarDetailWindow = nil

-- Filtros de mundo/vocacao + ordenacao por preco na aba "Comprar
-- Personagem" - mesmo espirito do currentCategory/currentSortMode
-- do Item Market, so que aplicados em cima da lista crua vinda do
-- servidor (lastCharBazarOffersRaw), sem precisar pedir de novo ao
-- servidor a cada troca de filtro.
local lastCharBazarOffersRaw = {}
local currentCharBazarWorldFilter = "all"
local currentCharBazarVocationFilter = "all"
local currentCharBazarSortMode = "none"

-- ADAPTAR: vocacoes padrao do Tibia (0-8). Se o servidor tiver
-- vocacoes customizadas (ex: Monk), acrescentar aqui com o ID real.
local VOCATION_NAMES = {
  [0] = "None",
  [1] = "Sorcerer",
  [2] = "Druid",
  [3] = "Paladin",
  [4] = "Knight",
  [5] = "Master Sorcerer",
  [6] = "Elder Druid",
  [7] = "Royal Paladin",
  [8] = "Elite Knight",
}

local function vocationName(vocationId)
  return VOCATION_NAMES[vocationId] or ("Vocation #" .. tostring(vocationId))
end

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

local STATUS_NAMES = { [1] = "Vendido", [2] = "Cancelado" }
local STATUS_COLORS = { [1] = "#55ff88", [2] = "#ff8855" }

local SKILL_LABELS = {
  { key = "fist", label = "Fist Fighting" },
  { key = "club", label = "Club Fighting" },
  { key = "sword", label = "Sword Fighting" },
  { key = "axe", label = "Axe Fighting" },
  { key = "distance", label = "Distance Fighting" },
  { key = "shielding", label = "Shielding" },
  { key = "fishing", label = "Fishing" },
}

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

local function formatBRL(value)
  return "R$ " .. string.format("%.2f", tonumber(value) or 0)
end

local function formatPoints(value)
  return tostring(tonumber(value) or 0) .. " pts"
end

local function rw(id)
  if not window then return nil end
  return window:recursiveGetChildById(id)
end

-- recursiveGetChildById na janela de detalhe do Char Bazar (popup a parte).
local function crw(id)
  if not charBazarDetailWindow then return nil end
  return charBazarDetailWindow:recursiveGetChildById(id)
end

local function sendPacket(action, data)
  local proto = g_game.getProtocolGame()
  if proto then
    proto:sendExtendedOpcode(CODE, json.encode({ action = action, data = data or {} }))
  end
end

local function destroyCharBazarDetail()
  if charBazarDetailWindow then
    charBazarDetailWindow:destroy()
    charBazarDetailWindow = nil
  end
end

local function destroyWindow()
  if window then window:destroy() window = nil end
  offerRows = {}
  selectedOfferId = nil
  sellReserved = false
  sellBusy = false

  charBazarOfferRows = {}
  selectedCharBazarOfferId = nil
  charBazarReserved = false
  charBazarReservedCharacterId = nil
  destroyCharBazarDetail()
end

local function applyRarityFrame(slotWidget, rarity)
  if not slotWidget then return end
  slotWidget:setImageSource(RarityFrames[tonumber(rarity) or 0] or DEFAULT_SLOT_IMAGE)
end

-- ADAPTAR: UICreature/setOutfit e o padrao do OTClient stock (mesmo usado
-- na tela de selecao de personagem). Se o seu fork usar outro nome de
-- widget/metodo pra renderizar outfit, ajustar aqui.
local function applyOutfit(creatureWidget, data)
  if not creatureWidget or not data then return end
  creatureWidget:setOutfit({
    type = data.looktype,
    head = data.lookhead,
    body = data.lookbody,
    legs = data.looklegs,
    feet = data.lookfeet,
    addons = data.lookaddons,
  })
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
  w = rw("previewIcon") if w then w:setItemId(0) w:setItemCount(0) end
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
    [3] = "catLegsButton", [4] = "catBootsButton", [5] = "catWeaponButton", [6] = "catShieldButton",
    [7] = "catRingButton", [8] = "catAmuletButton", [9] = "catContainerButton", [10] = "catOtherButton",
    [11] = "catGoldCoinButton", [12] = "catRuneButton"
  }
  for id, name in pairs(buttons) do
    local btn = rw(name)
    if btn then btn:setEnabled(id ~= catId) end
  end
end

function getCurrentWorld()
  -- Prioriza o mundo que o CharBazarOpcode manda (proprio, confiavel,
  -- mandado toda vez que loga) - so cai pro marketWorldInfo do item se
  -- por algum motivo o char bazar nao tiver mandado o dele ainda.
  return charBazarWorldName or currentWorldName or "world1"
end

local function getCharBazarWorld()
  return getCurrentWorld()
end

-- =====================================================
-- INFO BOX (generico, fecha certinho ao clicar OK)
-- =====================================================
local function showInfoBox(title, message)
  if infoBoxWindow then
    infoBoxWindow:destroy()
    infoBoxWindow = nil
  end
  local closeFunc = function()
    if infoBoxWindow then
      infoBoxWindow:destroy()
      infoBoxWindow = nil
    end
  end
  infoBoxWindow = displayGeneralBox(tr(title), tr(message), {
    { text = tr("OK"), callback = closeFunc }
  }, closeFunc)
end

-- =====================================================
-- CONFIRM POPUP (generico, usado pra compra de item, compra de
-- personagem, e pra "conectar conta")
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

-- Mesma coisa, mas usando o popup DENTRO da janela de detalhe do
-- personagem (crw, nao rw) - a janela de detalhe e uma MainWindow
-- separada por cima da principal, entao o popup de confirmacao
-- precisa ser filho dela pra nao renderizar atras.
local function hideCharBuyConfirm()
  local popup = crw("charBuyConfirmPopup")
  if popup then popup:setVisible(false) end
end

local function showCharBuyConfirm(message, onConfirm)
  local popup = crw("charBuyConfirmPopup")
  if not popup then return end
  popup:setVisible(true)
  popup:raise()

  local text = crw("charBuyConfirmText")
  if text then text:setText(message) end

  local yesBtn = crw("charBuyConfirmYesButton")
  if yesBtn then
    yesBtn.onClick = function()
      hideCharBuyConfirm()
      onConfirm()
    end
  end

  local noBtn = crw("charBuyConfirmNoButton")
  if noBtn then
    noBtn.onClick = function()
      hideCharBuyConfirm()
    end
  end
end

local function hideHowItWorks()
  local popup = rw("howItWorksPopup")
  if popup then popup:setVisible(false) end
  local overlay = rw("howItWorksOverlay")
  if overlay then overlay:setVisible(false) end
end

local function showHowItWorks()
  local popup = rw("howItWorksPopup")
  local overlay = rw("howItWorksOverlay")
  if not popup then return end

  if overlay then overlay:setVisible(true) end
  popup:setVisible(true)
  popup:raise()
  popup:focus()

  local closeBtn = rw("howItWorksCloseButton")
  if closeBtn then
    closeBtn.onClick = function()
      hideHowItWorks()
    end
  end
end

-- =====================================================
-- QR CODE / PIX PAYMENT FLOW (generico - item ou char, ver
-- activePixKind)
-- =====================================================
local function stopPolling()
  if statusUpdateEvent then
    removeEvent(statusUpdateEvent)
    statusUpdateEvent = nil
  end
end

local function pixStatusUrl()
  return activePixKind == "char" and urlCharBazarStatus or urlStatus
end

local function pixCancelUrl()
  return activePixKind == "char" and urlCharBazarCancelPurchase or urlCancelPurchase
end

local function onPixApproved()
  stopPolling()
  if qrCodeWindow then qrCodeWindow:hide() end

  if activePixKind == "char" then
    showInfoBox("Char Bazar", "Pagamento confirmado! O personagem ja foi transferido pra sua conta - basta relogar a lista de personagens.")
    if charBazarMode == "buy" then sendPacket("bazarList", {}) end
  else
    showInfoBox("PIX Market", "Pagamento confirmado! O item sera entregue no seu inventario se tiver espaco/capacidade livre, ou no seu depot da hometown.")
    sendPacket("marketFilter", { category = currentCategory })
    sendPacket("marketMyPayments", {})
  end

  activePixKind = nil
  activeLocalPaymentId = nil
end

local function onPixCancelled()
  stopPolling()
  if qrCodeWindow then qrCodeWindow:hide() end

  if activePixKind == "char" then
    showInfoBox("Char Bazar", "O pagamento foi cancelado.")
    if charBazarMode == "buy" then sendPacket("bazarList", {}) end
  else
    showInfoBox("PIX Market", "O pagamento foi cancelado.")
    sendPacket("marketFilter", { category = currentCategory })
  end

  activePixKind = nil
  activeLocalPaymentId = nil
end

local function getWorldForActiveFlow()
  return activePixKind == "char" and getCharBazarWorld() or getCurrentWorld()
end

local function checkPixStatus(localPaymentId)
  if not g_game.isOnline() then
    stopPolling()
    return
  end

  local postData = { pass = apiPassword, world = getWorldForActiveFlow(), payment_id = localPaymentId }

  local function callback(data, err)
    if err or not data then
      statusUpdateEvent = scheduleEvent(function() checkPixStatus(localPaymentId) end, 10000)
      return
    end

    local ok, response = pcall(json.decode, data)
    if not ok or not response or not response.status then
      statusUpdateEvent = scheduleEvent(function() checkPixStatus(localPaymentId) end, 10000)
      return
    end

    local status = response.status

    if status == "aprovado" then
      onPixApproved()
    elseif status == "pendente" then
      statusUpdateEvent = scheduleEvent(function() checkPixStatus(localPaymentId) end, 10000)
    elseif status == "cancelado" then
      onPixCancelled()
    end
  end

  HTTP.post(pixStatusUrl(), json.encode(postData), callback)
end

local function showQrCode(response, kind)
  local base64 = response.qr_code_base64
  local copiaecola = response.qr_code
  local paymentId = response.payment_id

  if not base64 or not paymentId then
    displayErrorBox(kind == "char" and "Char Bazar" or "PIX Market", "Dados incompletos na cobranca. Tente novamente.")
    return
  end

  activePixKind = kind
  activeLocalPaymentId = paymentId
  lastQrGeneratedAt = os.time()

  if not qrCodeWindow then
    qrCodeWindow = g_ui.displayUI('qrcodePixMarket')
  end

  local qrCode = qrCodeWindow:getChildById('qrCode')
  local loading = qrCodeWindow:getChildById('Loading')

  qrCode:setImageSourceBase64(base64)
  if loading then loading:hide() end

  qrCode.onClick = function()
    g_window.setClipboardText(copiaecola)
    showInfoBox(kind == "char" and "Char Bazar" or "PIX Market", "Codigo Pix copiado para a area de transferencia.")
  end

  qrCodeWindow:show()
  qrCodeWindow:raise()
  qrCodeWindow:focus()

  checkPixStatus(paymentId)
end

local function buyOfferViaPix(offerId)
  if lastQrGeneratedAt then
    local elapsed = os.time() - lastQrGeneratedAt
    if elapsed < CLIENT_QR_COOLDOWN_SECONDS then
      local minutesLeft = math.ceil((CLIENT_QR_COOLDOWN_SECONDS - elapsed) / 60)
      displayErrorBox("PIX Market", "Aguarde " .. minutesLeft .. " minuto(s) antes de gerar outra cobranca.")
      return
    end
  end

  local postData = {
    pass = apiPassword,
    world = getCurrentWorld(),
    offer_id = offerId,
    namePlayer = g_game.getCharacterName(),
  }

  local function callback(data, err)
    --if err or not data then
      --print("PIX_MARKET_DEBUG_ERR: " .. tostring(err))
      --displayErrorBox("PIX Market", "Erro de conexao: " .. tostring(err))
      --return
    --end

    if err or not data then
      displayErrorBox("PIX Market", "Erro na conta do Vendedor, tente usar outra oferta.")
      return
    end

    local ok, response = pcall(json.decode, data)
    if not ok or not response then
      displayErrorBox("PIX Market", "Erro ao processar resposta do servidor.")
      return
    end

    if response.status ~= "ok" then
      displayErrorBox("PIX Market", response.message or "Nao foi possivel gerar a cobranca.")
      sendPacket("marketFilter", { category = currentCategory })
      return
    end

    showQrCode(response, "item")
  end

  HTTP.post(urlBuy, json.encode(postData), callback)
end

-- Compra de personagem via pix - mesma logica, endpoint diferente.
local function buyCharWithPix(offerId)
  if lastQrGeneratedAt then
    local elapsed = os.time() - lastQrGeneratedAt
    if elapsed < CLIENT_QR_COOLDOWN_SECONDS then
      local minutesLeft = math.ceil((CLIENT_QR_COOLDOWN_SECONDS - elapsed) / 60)
      displayErrorBox("Char Bazar", "Aguarde " .. minutesLeft .. " minuto(s) antes de gerar outra cobranca.")
      return
    end
  end

  local postData = {
    pass = apiPassword,
    world = getCharBazarWorld(),
    offer_id = offerId,
    namePlayer = g_game.getCharacterName(),
  }

  local function callback(data, err)
    if err or not data then
      displayErrorBox("Char Bazar", "Erro ao gerar cobranca Pix. Tente novamente.")
      return
    end

    local ok, response = pcall(json.decode, data)
    if not ok or not response then
      displayErrorBox("Char Bazar", "Erro ao processar resposta do servidor.")
      return
    end

    if response.status ~= "ok" then
      displayErrorBox("Char Bazar", response.message or "Nao foi possivel gerar a cobranca.")
      sendPacket("bazarList", {})
      return
    end

    showQrCode(response, "char")
  end

  HTTP.post(urlCharBazarBuy, json.encode(postData), callback)
end

function onCancelPixMarket()
  stopPolling()
  if qrCodeWindow then qrCodeWindow:hide() end

  if not activeLocalPaymentId then return end

  local postData = { pass = apiPassword, world = getWorldForActiveFlow(), payment_id = activeLocalPaymentId }
  local kind = activePixKind
  HTTP.post(pixCancelUrl(), json.encode(postData), function(data, err)
    if kind == "char" then
      if charBazarMode == "buy" then sendPacket("bazarList", {}) end
    else
      sendPacket("marketFilter", { category = currentCategory })
    end
  end)

  activeLocalPaymentId = nil
  activePixKind = nil
end
_G.onCancelPixMarket = onCancelPixMarket

local function openMpConnectFor(charName)
  local url = urlOauthConnect
    .. "?char=" .. charName
    .. "&world=" .. getCurrentWorld()
  g_platform.openUrl(url)
end

local function openMpConnect()
  openMpConnectFor(g_game.getCharacterName())
end

-- =====================================================
-- BROWSE (itens)
-- =====================================================
local function buildOfferRow(offer)
  local list = rw("offersScroll")
  if not list then return end

  local row = g_ui.createWidget("MarketOfferRow", list)
  row:setId("offer_" .. offer.id)

  local iconSlot = row:recursiveGetChildById("iconSlot")
  applyRarityFrame(iconSlot, offer.rarity)

  local icon = row:recursiveGetChildById("icon")
  if icon then
    icon:setItemId(offer.clientId)
    if offer.itemCount and offer.itemCount > 1 then
      icon:setItemCount(offer.itemCount)
    elseif offer.charges and offer.charges > 0 then
      icon:setItemCount(offer.charges)
    else
      icon:setItemCount(0)
    end
  end

  local nameLbl = row:recursiveGetChildById("nameLabel")
  if nameLbl then
    nameLbl:setText(offer.itemName)
    nameLbl:setColor(RARITY_COLORS[offer.rarity] or "#ffffff")
  end

  local sellerLbl = row:recursiveGetChildById("sellerLabel")
  if sellerLbl then sellerLbl:setText(offer.sellerName) end

  local priceLbl = row:recursiveGetChildById("priceLabel")
  if priceLbl then priceLbl:setText(formatBRL(offer.price)) end

  row.onMousePress = function()
    selectedOfferId = offer.id
    sendPacket("marketPreview", { offerId = offer.id })
  end

  offerRows[offer.id] = { row = row, price = offer.price, name = offer.itemName }
end

local function sortOffers(offers)
  local sorted = {}
  for i, v in ipairs(offers) do sorted[i] = v end

  if currentSortMode == "az" then
    table.sort(sorted, function(a, b) return (a.itemName or "") < (b.itemName or "") end)
  elseif currentSortMode == "price_desc" then
    table.sort(sorted, function(a, b) return (a.price or 0) > (b.price or 0) end)
  elseif currentSortMode == "price_asc" then
    table.sort(sorted, function(a, b) return (a.price or 0) < (b.price or 0) end)
  end

  return sorted
end

local function renderOffers(offers)
  lastOffersRaw = offers

  local list = rw("offersScroll")
  if not list then return end
  list:destroyChildren()
  offerRows = {}
  clearPreview()
  selectedOfferId = nil

  local sorted = sortOffers(offers)

  for _, offer in ipairs(sorted) do
    buildOfferRow(offer)
  end

  if #sorted > 0 then
    selectedOfferId = sorted[1].id
    sendPacket("marketPreview", { offerId = sorted[1].id })
  end
end

local function renderPreview(offerId, preview)
  if offerId ~= selectedOfferId then return end

  local w
  w = rw("previewIcon")
  if w then
    w:setItemId(preview.clientId)
    if preview.itemCount and preview.itemCount > 1 then
      w:setItemCount(preview.itemCount)
    elseif preview.charges and preview.charges > 0 then
      w:setItemCount(preview.charges)
    else
      w:setItemCount(0)
    end
  end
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
    if preview.rarity and preview.rarity > 0 then
      w:setText(preview.rarityName)
      w:setColor(RARITY_COLORS[preview.rarity] or "#ffffff")
      w:setVisible(true)
    else
      w:setText("")
      w:setVisible(false)
    end
  end

  local attrsScroll = rw("previewAttrsScroll")
  if attrsScroll then
    attrsScroll:destroyChildren()

    if preview.attack and preview.attack > 0 then
      addAttrRow(attrsScroll, "Ataque: " .. preview.attack, BASE_ICONS.attack)
    end
    if preview.defense and preview.defense > 0 then
      addAttrRow(attrsScroll, "Defesa: " .. preview.defense, BASE_ICONS.defense)
    end
    if preview.armor and preview.armor > 0 then
      addAttrRow(attrsScroll, "Armadura: " .. preview.armor, BASE_ICONS.armor)
    end
    if preview.itemCount and preview.itemCount > 1 then
      addAttrRow(attrsScroll, "Quantidade: " .. preview.itemCount, nil)
    end
    if preview.charges and preview.charges > 0 then
      addAttrRow(attrsScroll, "Cargas: " .. preview.charges, nil)
    end
    for _, attr in ipairs(preview.attributes or {}) do
      addAttrRow(attrsScroll, attr.name .. ": +" .. attr.value, getAttrIcon(attr))
    end
  end

  local offerData = offerRows[offerId]
  local priceLbl = rw("previewPriceLabel")
  if priceLbl and offerData then
    priceLbl:setText(formatBRL(offerData.price))
  end

  w = rw("buyButton")
  if w then w:setEnabled(true) end
end

-- =====================================================
-- MY OFFERS (itens)
-- =====================================================
local function buildMyOfferRow(offer)
  local list = rw("myOffersScroll")
  if not list then return end

  local row = g_ui.createWidget("MyOfferRow", list)

  local iconSlot = row:recursiveGetChildById("iconSlot")
  applyRarityFrame(iconSlot, offer.rarity)

  local icon = row:recursiveGetChildById("icon")
  if icon then
    icon:setItemId(offer.clientId)
    if offer.itemCount and offer.itemCount > 1 then
      icon:setItemCount(offer.itemCount)
    elseif offer.charges and offer.charges > 0 then
      icon:setItemCount(offer.charges)
    else
      icon:setItemCount(0)
    end
  end

  local nameLbl = row:recursiveGetChildById("nameLabel")
  if nameLbl then
    nameLbl:setText(offer.itemName)
    nameLbl:setColor(RARITY_COLORS[offer.rarity] or "#ffffff")
  end

  local sellerLbl = row:recursiveGetChildById("sellerLabel")
  if sellerLbl then
    if offer.reserved then
      sellerLbl:setText("Compra em andamento...")
      sellerLbl:setColor("#ffcc55")
    else
      sellerLbl:setText("Anuncio publico")
      sellerLbl:setColor("#888888")
    end
  end

  local priceLbl = row:recursiveGetChildById("priceLabel")
  if priceLbl then priceLbl:setText(formatBRL(offer.price)) end

  local cancelBtn = row:recursiveGetChildById("cancelButton")
  if cancelBtn then
    if offer.reserved then
      cancelBtn:setEnabled(false)
    else
      cancelBtn.onClick = function()
        sendPacket("marketCancel", { offerId = offer.id })
      end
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
-- HISTORY (vendas de item)
-- =====================================================
local function buildHistoryRow(entry)
  local list = rw("historyScroll")
  if not list then return end

  local row = g_ui.createWidget("HistoryRow", list)

  local iconSlot = row:recursiveGetChildById("iconSlot")
  applyRarityFrame(iconSlot, entry.rarity)

  local icon = row:recursiveGetChildById("icon")
  if icon then
    icon:setItemId(entry.clientId)
    if entry.itemCount and entry.itemCount > 1 then
      icon:setItemCount(entry.itemCount)
    else
      icon:setItemCount(0)
    end
  end

  local nameLbl = row:recursiveGetChildById("nameLabel")
  if nameLbl then
    nameLbl:setText(entry.itemName)
    nameLbl:setColor(RARITY_COLORS[entry.rarity] or "#ffffff")
  end

  local sellerLbl = row:recursiveGetChildById("sellerLabel")
  if sellerLbl then
    if entry.status == 1 then
      sellerLbl:setText("Item vendido")
    else
      sellerLbl:setText("Devolvido pra voce")
    end
  end

  local priceLbl = row:recursiveGetChildById("priceLabel")
  if priceLbl then priceLbl:setText(formatBRL(entry.price)) end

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
-- PURCHASES (compras de item)
-- =====================================================
local function buildPurchaseRow(purchase)
  local list = rw("purchasesScroll")
  if not list then return end

  local row = g_ui.createWidget("MarketOfferRow", list)

  local iconSlot = row:recursiveGetChildById("iconSlot")
  applyRarityFrame(iconSlot, purchase.rarity)

  local icon = row:recursiveGetChildById("icon")
  if icon then
    icon:setItemId(purchase.clientId)
    if purchase.itemCount and purchase.itemCount > 1 then
      icon:setItemCount(purchase.itemCount)
    else
      icon:setItemCount(0)
    end
  end

  local nameLbl = row:recursiveGetChildById("nameLabel")
  if nameLbl then
    nameLbl:setText(purchase.itemName)
    nameLbl:setColor(RARITY_COLORS[purchase.rarity] or "#ffffff")
  end

  local sellerLbl = row:recursiveGetChildById("sellerLabel")
  if sellerLbl then sellerLbl:setText("Item comprado") end

  local priceLbl = row:recursiveGetChildById("priceLabel")
  if priceLbl then priceLbl:setText(formatBRL(purchase.price)) end
end

local function renderPurchases(purchases)
  local list = rw("purchasesScroll")
  if not list then return end
  list:destroyChildren()

  if #purchases == 0 then
    local emptyLabel = g_ui.createWidget('Label', list)
    emptyLabel:setText('Voce ainda nao comprou nada.')
    emptyLabel:setColor('#888888')
    return
  end

  for _, purchase in ipairs(purchases) do
    buildPurchaseRow(purchase)
  end
end

-- =====================================================
-- PAYMENTS (item)
-- =====================================================
local function buildPaymentRow(payment)
  local list = rw("paymentsScroll")
  if not list then return end

  local row = g_ui.createWidget("PaymentRow", list)

  local nameLbl = row:recursiveGetChildById("itemNameLabel")
  if nameLbl then
    nameLbl:setText(payment.itemName)
    nameLbl:setColor(RARITY_COLORS[payment.rarity] or "#ffffff")
  end

  local dateLbl = row:recursiveGetChildById("dateLabel")
  if dateLbl then dateLbl:setText(payment.updatedAt or "") end

  local grossLbl = row:recursiveGetChildById("grossLabel")
  if grossLbl then grossLbl:setText("Bruto: " .. formatBRL(payment.amount)) end

  local netLbl = row:recursiveGetChildById("netLabel")
  if netLbl then
    if payment.netAmount and payment.netAmount > 0 then
      netLbl:setText("Voce recebeu: " .. formatBRL(payment.netAmount))
      netLbl:setColor("#55ff88")
    else
      netLbl:setText("Voce recebeu: --")
      netLbl:setColor("#888888")
    end
  end
end

local function renderPayments(payments)
  local list = rw("paymentsScroll")
  if not list then return end
  list:destroyChildren()

  if #payments == 0 then
    local emptyLabel = g_ui.createWidget('Label', list)
    emptyLabel:setText('Nenhum pagamento recebido ainda.')
    emptyLabel:setColor('#888888')
    return
  end

  for _, payment in ipairs(payments) do
    buildPaymentRow(payment)
  end
end

-- =====================================================
-- CHAR BAZAR - comprar (listagem + popup de detalhe)
-- =====================================================
local function buildCharBazarOfferRow(offer)
  local list = rw("charBazarOffersScroll")
  if not list then return end

  local row = g_ui.createWidget("CharBazarOfferRow", list)
  row:setId("charoffer_" .. offer.id)

  local outfitWidget = row:recursiveGetChildById("outfit")
  applyOutfit(outfitWidget, offer)

  local nameLbl = row:recursiveGetChildById("nameLabel")
  if nameLbl then nameLbl:setText(offer.name) end

  local infoLbl = row:recursiveGetChildById("infoLabel")
  if infoLbl then
    infoLbl:setText("Level " .. offer.level .. " - " .. vocationName(offer.vocation) .. " - " .. (offer.world or ""))
  end

  local pricePixLbl = row:recursiveGetChildById("pricePixLabel")
  if pricePixLbl then
    pricePixLbl:setText(offer.acceptsPix and offer.priceBRL and formatBRL(offer.priceBRL) or "")
  end
  local pricePointsLbl = row:recursiveGetChildById("pricePointsLabel")
  if pricePointsLbl then
    pricePointsLbl:setText(offer.acceptsPoints and offer.pricePoints and formatPoints(offer.pricePoints) or "")
  end

  row.onMousePress = function()
    selectedCharBazarOfferId = offer.id
    sendPacket("bazarPreview", { offerId = offer.id })
  end

  charBazarOfferRows[offer.id] = offer
end

-- Preco usado pra ordenar "maior/menor valor": pix e pontos sao escalas
-- diferentes, entao usa o pix quando o anuncio aceita pix, senao cai pro
-- preco em pontos - so pra dar uma ordenacao unica e razoavel na lista.
local function charBazarSortPrice(offer)
  return offer.priceBRL or offer.pricePoints or 0
end

local function filterCharBazarOffers(offers)
  local filtered = {}
  for _, offer in ipairs(offers) do
    local worldOk = (currentCharBazarWorldFilter == "all") or (offer.world == currentCharBazarWorldFilter)
    local vocationOk = (currentCharBazarVocationFilter == "all") or (offer.vocation == currentCharBazarVocationFilter)
    if worldOk and vocationOk then
      table.insert(filtered, offer)
    end
  end
  return filtered
end

local function sortCharBazarOffers(offers)
  local sorted = {}
  for i, v in ipairs(offers) do sorted[i] = v end

  if currentCharBazarSortMode == "price_desc" then
    table.sort(sorted, function(a, b) return charBazarSortPrice(a) > charBazarSortPrice(b) end)
  elseif currentCharBazarSortMode == "price_asc" then
    table.sort(sorted, function(a, b) return charBazarSortPrice(a) < charBazarSortPrice(b) end)
  end

  return sorted
end

local function renderCharBazarOffersList(offers)
  local list = rw("charBazarOffersScroll")
  if not list then return end
  list:destroyChildren()
  charBazarOfferRows = {}
  for _, offer in ipairs(offers) do
    buildCharBazarOfferRow(offer)
  end
end

local function applyCharBazarFilters()
  renderCharBazarOffersList(sortCharBazarOffers(filterCharBazarOffers(lastCharBazarOffersRaw)))
end

local function renderCharBazarOffers(offers)
  lastCharBazarOffersRaw = offers
  applyCharBazarFilters()
end

-- As 4 sub-abas do popup de detalhe SO alternam a visibilidade dos
-- PAINEIS (statsPanel/itemsPanel/depotPanel/extraPanel) - mas cada uma
-- delas tem sua PROPRIA VerticalScrollBar, declarada como IRMA (nao
-- filha) do painel. Sem esconder a scrollbar junto, as 4 ficam sempre
-- visiveis ao mesmo tempo, empilhadas na mesma posicao - e como cada
-- uma tem uma "bolinha" de tamanho diferente (depende do conteudo
-- daquela aba), da a impressao de "scroll fixo duplicado". Por isso
-- cada troca de aba agora esconde as OUTRAS 3 barras e mostra so a sua.
local function setCharDetailScrollbars(activeScrollBarId)
  local bars = { "statsScrollBar", "itemsScrollBar", "depotScrollBar", "extraScrollBar" }
  for _, name in ipairs(bars) do
    local bar = crw(name)
    if bar then bar:setVisible(name == activeScrollBarId) end
  end
end

local function showCharDetailStatsTab()
  local w
  w = crw("statsPanel") if w then w:setVisible(true) end
  w = crw("itemsPanel") if w then w:setVisible(false) end
  w = crw("depotPanel") if w then w:setVisible(false) end
  w = crw("extraPanel") if w then w:setVisible(false) end
  w = crw("statsTabButton") if w then w:setEnabled(false) end
  w = crw("itemsTabButton") if w then w:setEnabled(true) end
  w = crw("depotTabButton") if w then w:setEnabled(true) end
  w = crw("extraTabButton") if w then w:setEnabled(true) end
  setCharDetailScrollbars("statsScrollBar")
end

local function showCharDetailItemsTab()
  local w
  w = crw("statsPanel") if w then w:setVisible(false) end
  w = crw("itemsPanel") if w then w:setVisible(true) end
  w = crw("depotPanel") if w then w:setVisible(false) end
  w = crw("extraPanel") if w then w:setVisible(false) end
  w = crw("statsTabButton") if w then w:setEnabled(true) end
  w = crw("itemsTabButton") if w then w:setEnabled(false) end
  w = crw("depotTabButton") if w then w:setEnabled(true) end
  w = crw("extraTabButton") if w then w:setEnabled(true) end
  setCharDetailScrollbars("itemsScrollBar")
end

local function showCharDetailDepotTab()
  local w
  w = crw("statsPanel") if w then w:setVisible(false) end
  w = crw("itemsPanel") if w then w:setVisible(false) end
  w = crw("depotPanel") if w then w:setVisible(true) end
  w = crw("extraPanel") if w then w:setVisible(false) end
  w = crw("statsTabButton") if w then w:setEnabled(true) end
  w = crw("itemsTabButton") if w then w:setEnabled(true) end
  w = crw("depotTabButton") if w then w:setEnabled(false) end
  w = crw("extraTabButton") if w then w:setEnabled(true) end
  setCharDetailScrollbars("depotScrollBar")
end

local function showCharDetailExtraTab()
  local w
  w = crw("statsPanel") if w then w:setVisible(false) end
  w = crw("itemsPanel") if w then w:setVisible(false) end
  w = crw("depotPanel") if w then w:setVisible(false) end
  w = crw("extraPanel") if w then w:setVisible(true) end
  w = crw("statsTabButton") if w then w:setEnabled(true) end
  w = crw("itemsTabButton") if w then w:setEnabled(true) end
  w = crw("depotTabButton") if w then w:setEnabled(true) end
  w = crw("extraTabButton") if w then w:setEnabled(false) end
  setCharDetailScrollbars("extraScrollBar")
end

local function addDetailTextRow(parent, text)
  local row = g_ui.createWidget("DetailTextRow", parent)
  row:setText(text)
  return row
end

local function fillItemSlot(slotWidget, entry)
  if not slotWidget then return end
  local icon = slotWidget:getChildById("icon")
  if not icon then return end
  if entry and entry.clientId and entry.clientId > 0 then
    icon:setItemId(entry.clientId)
    if entry.count and entry.count > 1 then
      icon:setItemCount(entry.count)
    else
      icon:setItemCount(0)
    end
  else
    icon:setItemId(0)
    icon:setItemCount(0)
  end
  applyRarityFrame(slotWidget, entry and entry.rarity)
end

-- Arte de fundo de cada slot do boneco - restaurada quando o slot esta
-- vazio. Quando tem item, a arte do boneco some (fica so o item, ou a
-- moldura de raridade + item por cima, igual o Pix Market original).
local EQUIP_SLOT_BG = {
  [1] = "/images/game/slots/head",
  [2] = "/images/game/slots/neck",
  [3] = "/images/game/slots/back",
  [4] = "/images/game/slots/body",
  [5] = "/images/game/slots/right-hand",
  [6] = "/images/game/slots/left-hand",
  [7] = "/images/game/slots/legs",
  [8] = "/images/game/slots/feet",
  [9] = "/images/game/slots/finger",
  [10] = "/images/game/slots/ammo",
}

-- Mesma coisa que fillItemSlot, mas SEM tocar na imagem de fundo do slot
-- por padrao - so troca a imagem quando precisa (raridade, ou restaurar a
-- arte do boneco quando o slot fica vazio de novo).
local function fillEquipSlot(slotWidget, entry, pid)
  if not slotWidget then return end
  local icon = slotWidget:getChildById("icon")
  if not icon then return end

  if entry and entry.clientId and entry.clientId > 0 then
    icon:setItemId(entry.clientId)
    if entry.count and entry.count > 1 then
      icon:setItemCount(entry.count)
    else
      icon:setItemCount(0)
    end
    -- Tem item: mostra o quadro padrao (ou a moldura de raridade) por
    -- baixo, igual o Pix Market original - o item fica desenhado por cima.
    slotWidget:setImageBorder(6)
    applyRarityFrame(slotWidget, entry.rarity)
  else
    -- Slot vazio: mostra a arte especifica dele (head/neck/back/etc).
    icon:setItemId(0)
    icon:setItemCount(0)
    slotWidget:setImageBorder(0)
    slotWidget:setImageSource(EQUIP_SLOT_BG[pid] or "")
  end
end

-- Backpack/depot: cada LINHA de icones e um widget dinamico com altura
-- FIXA (44, igual o CharItemSlotFrame) organizando os icones dela via
-- horizontalBox - e essas linhas sao empilhadas pelo verticalBox do
-- proprio ScrollablePanel (itemsScroll/depotScroll). Mesmo mecanismo
-- comprovado que ja funciona nas ofertas de item (MarketOfferRow com
-- altura fixa, empilhado num verticalBox) - sem nenhuma ancora manual
-- em Lua, que nao funcionou nesse client.
local ICON_CELL = 44
local ICON_SPACING = 3
local ROW_INDENT_STEP = 24

local function renderIconRow(scrollContainer, rowEntries, indentPx)
  local row = g_ui.createWidget("CharIconRow", scrollContainer)
  if indentPx and indentPx > 0 then row:setMarginLeft(indentPx) end
  for _, entry in ipairs(rowEntries) do
    local slot = g_ui.createWidget("CharItemSlotFrame", row)
    fillItemSlot(slot, entry)
  end
end

-- Quebra uma lista de itens soltos em varias linhas, calculando quantas
-- colunas cabem de verdade na largura disponivel (largura do scroll menos
-- o recuo da indentacao) - assim nunca estoura pra fora da janela, sempre
-- quebra pra linha de baixo.
local function renderIconRowsWrapped(scrollContainer, entries, indentPx, containerWidth)
  local available = (containerWidth or 680) - (indentPx or 0)
  local columns = math.max(1, math.floor(available / (ICON_CELL + ICON_SPACING)))

  local rowEntries = {}
  for _, entry in ipairs(entries) do
    table.insert(rowEntries, entry)
    if #rowEntries >= columns then
      renderIconRow(scrollContainer, rowEntries, indentPx)
      rowEntries = {}
    end
  end
  if #rowEntries > 0 then
    renderIconRow(scrollContainer, rowEntries, indentPx)
  end
end

-- Monta a arvore inteira (itens soltos + containers aninhados) direto
-- como filhos do proprio ScrollablePanel (sem nenhum painel-wrapper no
-- meio) - itens soltos viram linhas quebradas, e cada container vira
-- uma linha com o icone dele sozinho seguida (recursivamente, indentada)
-- do conteudo de dentro.
local function renderItemTree(scrollContainer, entries, depth)
  scrollContainer:destroyChildren()
  depth = depth or 0

  local containerWidth = scrollContainer:getWidth()
  if not containerWidth or containerWidth <= 0 then containerWidth = 680 end

  local function walk(list, currentDepth)
    local indentPx = currentDepth * ROW_INDENT_STEP
    local plainEntries = {}
    local containerEntries = {}
    for _, entry in ipairs(list or {}) do
      if entry.children and #entry.children > 0 then
        table.insert(containerEntries, entry)
      else
        table.insert(plainEntries, entry)
      end
    end

    if #plainEntries > 0 then
      renderIconRowsWrapped(scrollContainer, plainEntries, indentPx, containerWidth)
    end

    for _, entry in ipairs(containerEntries) do
      renderIconRow(scrollContainer, { entry }, indentPx)
      walk(entry.children, currentDepth + 1)
    end

    if #plainEntries == 0 and #containerEntries == 0 then
      local label = g_ui.createWidget("DetailTextRow", scrollContainer)
      if indentPx > 0 then label:setMarginLeft(indentPx) end
      label:setText(currentDepth == 0 and "Vazio." or "(container vazio)")
    end
  end

  walk(entries, depth)
end

local function renderCharBazarDetail(offerId, preview)
  local offer = charBazarOfferRows[offerId]
  if not offer then return end

  if not charBazarDetailWindow then
    charBazarDetailWindow = g_ui.displayUI('char_bazar_detail')
    if not charBazarDetailWindow then return end

    local closeBtn = crw("closeButton")
    if closeBtn then closeBtn.onClick = function() charBazarDetailWindow:hide() end end

    local t1 = crw("statsTabButton") if t1 then t1.onClick = showCharDetailStatsTab end
    local t2 = crw("itemsTabButton") if t2 then t2.onClick = showCharDetailItemsTab end
    local t3 = crw("depotTabButton") if t3 then t3.onClick = showCharDetailDepotTab end
    local t4 = crw("extraTabButton") if t4 then t4.onClick = showCharDetailExtraTab end
    hideCharBuyConfirm()
  end

  showCharDetailStatsTab()

  local outfitWidget = crw("outfit")
  applyOutfit(outfitWidget, offer)

  local nameLbl = crw("nameLabel")
  if nameLbl then nameLbl:setText(offer.name) end

  local infoLbl = crw("infoLabel")
  if infoLbl then
    infoLbl:setText("Level " .. offer.level .. " - " .. vocationName(offer.vocation) .. " - " .. (offer.world or ""))
  end

  -- Status / Skills (sem Soul - nao e usado nesse servidor)
  local statsPanel = crw("statsPanel")
  if statsPanel then
    statsPanel:destroyChildren()
    local s = preview.stats
    if s then
      addDetailTextRow(statsPanel, "Magic Level: " .. (s.magicLevel or 0))
      addDetailTextRow(statsPanel, "Health Max: " .. (s.healthMax or 0))
      addDetailTextRow(statsPanel, "Mana Max: " .. (s.manaMax or 0))
      addDetailTextRow(statsPanel, "Capacidade: " .. (s.cap or 0))
      for _, skill in ipairs(SKILL_LABELS) do
        local value = s.skills and s.skills[skill.key]
        if value then
          addDetailTextRow(statsPanel, skill.label .. ": " .. value)
        end
      end
      addDetailTextRow(statsPanel, "Saldo (bank): " .. (s.balance or 0) .. " gold")
    else
      addDetailTextRow(statsPanel, "Sem dados de status.")
    end
  end

  -- Itens (boneco de equipamento + backpack)
  for slotId = 1, 10 do
    local slotWidget = crw("equipSlot_" .. slotId)
    fillEquipSlot(slotWidget, preview.equipment and preview.equipment[slotId], slotId)
  end

  local itemsScrollPanel = crw("itemsScroll")
  if itemsScrollPanel then
    renderItemTree(itemsScrollPanel, preview.backpack or {}, 0)
  end

  local depotScrollPanel = crw("depotScroll")
  if depotScrollPanel then
    renderItemTree(depotScrollPanel, preview.depot or {}, 0)
  end

  -- Casas / Guild
  local extraPanel = crw("extraPanel")
  if extraPanel then
    extraPanel:destroyChildren()
    addDetailTextRow(extraPanel, "-- Casas --")
    if preview.houses and #preview.houses > 0 then
      for _, house in ipairs(preview.houses) do
        addDetailTextRow(extraPanel, house.name or "?")
      end
    else
      addDetailTextRow(extraPanel, "Nao possui casa.")
    end
    addDetailTextRow(extraPanel, "-- Guild --")
    if preview.guild then
      addDetailTextRow(extraPanel, (preview.guild.name or "?") .. " (" .. (preview.guild.rank or "?") .. ")")
    else
      addDetailTextRow(extraPanel, "Sem guild.")
    end
  end

  -- Precos / botoes de compra
  local pixLbl = crw("pricePixLabel")
  local buyPixBtn = crw("buyPixButton")
  if offer.acceptsPix and offer.priceBRL then
    if pixLbl then pixLbl:setText(formatBRL(offer.priceBRL)) end
    if buyPixBtn then
      buyPixBtn:setVisible(true)
      buyPixBtn.onClick = function()
        showCharBuyConfirm(
          "Deseja mesmo comprar " .. offer.name .. " por " .. formatBRL(offer.priceBRL) .. " via Pix?",
          function() buyCharWithPix(offerId) end
        )
      end
    end
  else
    if pixLbl then pixLbl:setText("") end
    if buyPixBtn then buyPixBtn:setVisible(false) end
  end

  local pointsLbl = crw("pricePointsLabel")
  local buyPointsBtn = crw("buyPointsButton")
  if offer.acceptsPoints and offer.pricePoints then
    if pointsLbl then pointsLbl:setText(formatPoints(offer.pricePoints)) end
    if buyPointsBtn then
      buyPointsBtn:setVisible(true)
      buyPointsBtn.onClick = function()
        showCharBuyConfirm(
          "Deseja mesmo comprar " .. offer.name .. " por " .. formatPoints(offer.pricePoints) .. "?",
          function() sendPacket("bazarBuyPoints", { offerId = offerId }) end
        )
      end
    end
  else
    if pointsLbl then pointsLbl:setText("") end
    if buyPointsBtn then buyPointsBtn:setVisible(false) end
  end

  -- Largura do wrapper: 460 quando aceita os dois metodos (lado a lado,
  -- como ja esta), ou so 220 quando aceita so um - assim o unico botao
  -- visivel fica centralizado de verdade no footer, em vez de fixo de lado.
  local wrapper = crw("buyButtonsWrapper")
  if wrapper then
    local hasPix = offer.acceptsPix and offer.priceBRL
    local hasPoints = offer.acceptsPoints and offer.pricePoints
    wrapper:setWidth((hasPix and hasPoints) and 460 or 220)
  end

  charBazarDetailWindow:show()
  charBazarDetailWindow:raise()
  charBazarDetailWindow:focus()
end

-- =====================================================
-- CHAR BAZAR - vender
-- =====================================================
local function resetCharBazarSellForm()
  charBazarReserved = false
  charBazarReservedCharacterId = nil
  local w
  w = rw("charBazarSellNameLabel") if w then w:setText("") end
  w = rw("charBazarSellHintLabel") if w then w:setVisible(true) end
  w = rw("charBazarSellPricePixEdit") if w then w:setText("") end
  w = rw("charBazarSellPricePointsEdit") if w then w:setText("") end
  w = rw("charBazarAcceptsPixCheckBox") if w then w:setChecked(false) end
  w = rw("charBazarAcceptsPointsCheckBox") if w then w:setChecked(false) end
  w = rw("charBazarSellCancelButton") if w then w:setVisible(false) end
  w = rw("charBazarSellConfirmButton") if w then w:setEnabled(false) end
end

local function updateCharBazarSellConfirmButton()
  local btn = rw("charBazarSellConfirmButton")
  if not btn then return end

  local pixEdit = rw("charBazarSellPricePixEdit")
  local pointsEdit = rw("charBazarSellPricePointsEdit")
  local acceptsPixBox = rw("charBazarAcceptsPixCheckBox")
  local acceptsPointsBox = rw("charBazarAcceptsPointsCheckBox")

  local pixPrice = pixEdit and tonumber(pixEdit:getText())
  local pointsPrice = pointsEdit and tonumber(pointsEdit:getText())

  local pixOk = acceptsPixBox and acceptsPixBox:isChecked() and pixPrice and pixPrice >= 1
  local pointsOk = acceptsPointsBox and acceptsPointsBox:isChecked() and pointsPrice and pointsPrice >= 1

  btn:setEnabled(charBazarReserved and (pixOk or pointsOk))
end

local function buildCharBazarPickRow(character)
  local list = rw("charBazarPickScroll")
  if not list then return end

  local row = g_ui.createWidget("CharBazarPickRow", list)

  local outfitWidget = row:recursiveGetChildById("outfit")
  applyOutfit(outfitWidget, character)

  local nameLbl = row:recursiveGetChildById("nameLabel")
  if nameLbl then nameLbl:setText(character.name) end

  local infoLbl = row:recursiveGetChildById("infoLabel")
  if infoLbl then
    infoLbl:setText("Level " .. character.level .. " - " .. getCharBazarWorld() .. (character.alreadyListed and " (ja listado)" or ""))
  end

  local pickBtn = row:recursiveGetChildById("pickButton")
  if pickBtn then
    if character.alreadyListed then
      pickBtn:setEnabled(false)
    else
      pickBtn.onClick = function()
        sendPacket("bazarReserve", { characterId = character.id })
      end
    end
  end
end

local function renderCharBazarPick(characters)
  local list = rw("charBazarPickScroll")
  if not list then return end
  list:destroyChildren()
  for _, character in ipairs(characters) do
    buildCharBazarPickRow(character)
  end
end

local function buildMyCharOfferRow(offer)
  local list = rw("charBazarMyOffersScroll")
  if not list then return end

  local row = g_ui.createWidget("MyCharOfferRow", list)

  local outfitWidget = row:recursiveGetChildById("outfit")
  applyOutfit(outfitWidget, offer)

  local nameLbl = row:recursiveGetChildById("nameLabel")
  if nameLbl then nameLbl:setText(offer.name) end

  local infoLbl = row:recursiveGetChildById("infoLabel")
  if infoLbl then
    if offer.reserved then
      infoLbl:setText("Compra em andamento...")
      infoLbl:setColor("#ffcc55")
    else
      infoLbl:setText("Level " .. offer.level .. " - " .. vocationName(offer.vocation) .. " - " .. (offer.world or ""))
      infoLbl:setColor("#888888")
    end
  end

  local pricePixLbl = row:recursiveGetChildById("pricePixLabel")
  if pricePixLbl then
    pricePixLbl:setText(offer.acceptsPix and offer.priceBRL and formatBRL(offer.priceBRL) or "")
  end
  local pricePointsLbl = row:recursiveGetChildById("pricePointsLabel")
  if pricePointsLbl then
    pricePointsLbl:setText(offer.acceptsPoints and offer.pricePoints and formatPoints(offer.pricePoints) or "")
  end

  local cancelBtn = row:recursiveGetChildById("cancelButton")
  if cancelBtn then
    if offer.reserved then
      cancelBtn:setEnabled(false)
    else
      cancelBtn.onClick = function()
        sendPacket("bazarCancelOffer", { offerId = offer.id })
      end
    end
  end
end

local function renderCharBazarMyOffers(offers)
  local list = rw("charBazarMyOffersScroll")
  if not list then return end
  list:destroyChildren()
  for _, offer in ipairs(offers) do
    buildMyCharOfferRow(offer)
  end
end

-- =====================================================
-- TABS
-- =====================================================
local function hideAllTabPanels()
  local b1 = rw("browsePanel") if b1 then b1:setVisible(false) end
  local b2 = rw("myOffersPanel") if b2 then b2:setVisible(false) end
  local b3 = rw("historyPanel") if b3 then b3:setVisible(false) end
  local b4 = rw("purchasesPanel") if b4 then b4:setVisible(false) end
  local b5 = rw("paymentsPanel") if b5 then b5:setVisible(false) end
  local b6 = rw("charBazarPanel") if b6 then b6:setVisible(false) end
end

local function enableAllTabButtons()
  local t1 = rw("browseTabButton") if t1 then t1:setEnabled(true) end
  local t2 = rw("myOffersTabButton") if t2 then t2:setEnabled(true) end
  local t3 = rw("historyTabButton") if t3 then t3:setEnabled(true) end
  local t4 = rw("purchasesTabButton") if t4 then t4:setEnabled(true) end
  local t5 = rw("paymentsTabButton") if t5 then t5:setEnabled(true) end
  local t6 = rw("charBazarTabButton") if t6 then t6:setEnabled(true) end
end

local function showBrowse()
  hideAllTabPanels()
  enableAllTabButtons()
  local b1 = rw("browsePanel") if b1 then b1:setVisible(true) end
  local t1 = rw("browseTabButton") if t1 then t1:setEnabled(false) end
  sendPacket("marketFilter", { category = currentCategory })
end

local function showMyOffers()
  hideAllTabPanels()
  enableAllTabButtons()
  local b2 = rw("myOffersPanel") if b2 then b2:setVisible(true) end
  local t2 = rw("myOffersTabButton") if t2 then t2:setEnabled(false) end
  sendPacket("marketMyOffers", {})
end

local function showHistory()
  hideAllTabPanels()
  enableAllTabButtons()
  local b3 = rw("historyPanel") if b3 then b3:setVisible(true) end
  local t3 = rw("historyTabButton") if t3 then t3:setEnabled(false) end
  sendPacket("marketHistory", {})
end

local function showPurchases()
  hideAllTabPanels()
  enableAllTabButtons()
  local b4 = rw("purchasesPanel") if b4 then b4:setVisible(true) end
  local t4 = rw("purchasesTabButton") if t4 then t4:setEnabled(false) end
  sendPacket("marketMyPurchases", {})
end

local function showPayments()
  hideAllTabPanels()
  enableAllTabButtons()
  local b5 = rw("paymentsPanel") if b5 then b5:setVisible(true) end
  local t5 = rw("paymentsTabButton") if t5 then t5:setEnabled(false) end
  sendPacket("marketMyPayments", {})
end

local function setCharBazarModeButtons(activeButtonId)
  local buttons = {
    "charBazarBuyModeButton", "charBazarSellModeButton",
    "charBazarHistoryModeButton", "charBazarPurchasesModeButton", "charBazarPaymentsModeButton",
  }
  for _, name in ipairs(buttons) do
    local btn = rw(name)
    if btn then btn:setEnabled(name ~= activeButtonId) end
  end
end

local function setCharBazarSubPanels(activePanelId)
  local panels = {
    "charBazarBuySubPanel", "charBazarSellSubPanel",
    "charBazarHistorySubPanel", "charBazarPurchasesSubPanel", "charBazarPaymentsSubPanel",
  }
  for _, name in ipairs(panels) do
    local panel = rw(name)
    if panel then panel:setVisible(name == activePanelId) end
  end
end

local function showCharBazarBuyMode()
  charBazarMode = "buy"
  setCharBazarSubPanels("charBazarBuySubPanel")
  setCharBazarModeButtons("charBazarBuyModeButton")
  sendPacket("bazarList", {})
end

local function showCharBazarSellMode()
  charBazarMode = "sell"
  setCharBazarSubPanels("charBazarSellSubPanel")
  setCharBazarModeButtons("charBazarSellModeButton")
  sendPacket("bazarMyCharacters", {})
  sendPacket("bazarMyOffers", {})
end

local function showCharBazarHistoryMode()
  charBazarMode = "history"
  setCharBazarSubPanels("charBazarHistorySubPanel")
  setCharBazarModeButtons("charBazarHistoryModeButton")
  sendPacket("bazarMyHistory", {})
end

local function showCharBazarPurchasesMode()
  charBazarMode = "purchases"
  setCharBazarSubPanels("charBazarPurchasesSubPanel")
  setCharBazarModeButtons("charBazarPurchasesModeButton")
  sendPacket("bazarMyPurchases", {})
end

local function showCharBazarPaymentsMode()
  charBazarMode = "payments"
  setCharBazarSubPanels("charBazarPaymentsSubPanel")
  setCharBazarModeButtons("charBazarPaymentsModeButton")
  sendPacket("bazarMyPayments", {})
end

local CHAR_BAZAR_MODE_SHOW = {
  buy = showCharBazarBuyMode,
  sell = showCharBazarSellMode,
  history = showCharBazarHistoryMode,
  purchases = showCharBazarPurchasesMode,
  payments = showCharBazarPaymentsMode,
}

-- Historico / Compras / Pagamentos de personagem - linhas de texto
-- simples (sem outfit), mesmo espirito das abas de item.
local CHAR_HISTORY_STATUS_NAMES = { [1] = "Vendido", [2] = "Cancelado" }
local CHAR_HISTORY_STATUS_COLORS = { [1] = "#55ff88", [2] = "#ff8855" }

local function formatCharPrice(entry)
  if entry.paymentMethod == "points" and entry.pricePoints then
    return formatPoints(entry.pricePoints)
  elseif entry.priceBRL then
    return formatBRL(entry.priceBRL)
  end
  return ""
end

local function buildCharHistoryRow(entry)
  local list = rw("charBazarHistoryScroll")
  if not list then return end

  local row = g_ui.createWidget("CharTextRow", list)
  local nameLbl = row:recursiveGetChildById("nameLabel")
  if nameLbl then nameLbl:setText(entry.name) end

  local infoLbl = row:recursiveGetChildById("infoLabel")
  if infoLbl then
    local dateText = entry.finishedAt and os.date("%d/%m/%Y %H:%M", entry.finishedAt) or "?"
    infoLbl:setText((entry.world or "") .. " - " .. dateText)
  end

  local priceLbl = row:recursiveGetChildById("priceLabel")
  if priceLbl then
    priceLbl:setText(formatCharPrice(entry) .. "\n" .. (CHAR_HISTORY_STATUS_NAMES[entry.status] or "?"))
    priceLbl:setColor(CHAR_HISTORY_STATUS_COLORS[entry.status] or "#ffffff")
  end
end

local function renderCharBazarHistory(history)
  local list = rw("charBazarHistoryScroll")
  if not list then return end
  list:destroyChildren()
  if #history == 0 then
    local emptyLabel = g_ui.createWidget('Label', list)
    emptyLabel:setText('Nenhum personagem vendido ainda.')
    emptyLabel:setColor('#888888')
    return
  end
  for _, entry in ipairs(history) do
    buildCharHistoryRow(entry)
  end
end

local function buildCharPurchaseRow(entry)
  local list = rw("charBazarPurchasesScroll")
  if not list then return end

  local row = g_ui.createWidget("CharTextRow", list)
  local nameLbl = row:recursiveGetChildById("nameLabel")
  if nameLbl then nameLbl:setText(entry.name) end

  local infoLbl = row:recursiveGetChildById("infoLabel")
  if infoLbl then
    local dateText = entry.finishedAt and os.date("%d/%m/%Y %H:%M", entry.finishedAt) or "?"
    infoLbl:setText((entry.world or "") .. " - " .. dateText)
  end

  local priceLbl = row:recursiveGetChildById("priceLabel")
  if priceLbl then priceLbl:setText(formatCharPrice(entry)) end
end

local function renderCharBazarPurchases(purchases)
  local list = rw("charBazarPurchasesScroll")
  if not list then return end
  list:destroyChildren()
  if #purchases == 0 then
    local emptyLabel = g_ui.createWidget('Label', list)
    emptyLabel:setText('Voce ainda nao comprou nenhum personagem.')
    emptyLabel:setColor('#888888')
    return
  end
  for _, entry in ipairs(purchases) do
    buildCharPurchaseRow(entry)
  end
end

local function buildCharPaymentRow(payment)
  local list = rw("charBazarPaymentsScroll")
  if not list then return end

  local row = g_ui.createWidget("CharTextRow", list)
  local nameLbl = row:recursiveGetChildById("nameLabel")
  if nameLbl then nameLbl:setText(payment.name) end

  local infoLbl = row:recursiveGetChildById("infoLabel")
  if infoLbl then
    infoLbl:setText(payment.updatedAt and os.date("%d/%m/%Y %H:%M", payment.updatedAt) or "")
  end

  local priceLbl = row:recursiveGetChildById("priceLabel")
  if priceLbl then
    priceLbl:setText("Bruto: " .. formatBRL(payment.amount) .. "\nVoce recebeu: " .. formatBRL(payment.netAmount))
  end
end

local function renderCharBazarPayments(payments)
  local list = rw("charBazarPaymentsScroll")
  if not list then return end
  list:destroyChildren()
  if #payments == 0 then
    local emptyLabel = g_ui.createWidget('Label', list)
    emptyLabel:setText('Nenhum pagamento recebido ainda.')
    emptyLabel:setColor('#888888')
    return
  end
  for _, payment in ipairs(payments) do
    buildCharPaymentRow(payment)
  end
end

local function showCharBazar()
  hideAllTabPanels()
  enableAllTabButtons()
  local b6 = rw("charBazarPanel") if b6 then b6:setVisible(true) end
  local t6 = rw("charBazarTabButton") if t6 then t6:setEnabled(false) end
  local showFn = CHAR_BAZAR_MODE_SHOW[charBazarMode] or showCharBazarBuyMode
  showFn()
end

-- =====================================================
-- SELL PANEL (item)
-- =====================================================
local function resetSellPanel()
  sellReserved = false
  sellBusy = false
  local w
  w = rw("sellIcon") if w then w:setItemId(0) w:setItemCount(0) end
  w = rw("sellSlot") if w then w:setImageSource(DEFAULT_SLOT_IMAGE) end
  w = rw("sellHintLabel") if w then w:setVisible(true) end
  w = rw("sellPriceEdit") if w then w:setText("") end
  w = rw("sellCancelButton") if w then w:setVisible(false) end
  w = rw("sellConfirmButton") if w then w:setEnabled(false) end
end

local function updateSellConfirmButton()
  local btn = rw("sellConfirmButton")
  local priceEdit = rw("sellPriceEdit")
  if not btn or not priceEdit then return end
  local price = tonumber(priceEdit:getText())
  btn:setEnabled(sellReserved and price ~= nil and price >= 1)
end

-- =====================================================
-- OPEN WINDOW
-- =====================================================
local function openWindow()
  destroyWindow()
  window = g_ui.displayUI("pix_market")
  if not window then return end

  showBrowse()
  showHowItWorks()

  local btn
  btn = rw("browseTabButton") if btn then btn.onClick = showBrowse end
  btn = rw("myOffersTabButton") if btn then btn.onClick = showMyOffers end
  btn = rw("historyTabButton") if btn then btn.onClick = showHistory end
  btn = rw("purchasesTabButton") if btn then btn.onClick = showPurchases end
  btn = rw("paymentsTabButton") if btn then btn.onClick = showPayments end
  btn = rw("charBazarTabButton") if btn then btn.onClick = showCharBazar end
  btn = rw("charBazarBuyModeButton") if btn then btn.onClick = showCharBazarBuyMode end
  btn = rw("charBazarSellModeButton") if btn then btn.onClick = showCharBazarSellMode end
  btn = rw("charBazarHistoryModeButton") if btn then btn.onClick = showCharBazarHistoryMode end
  btn = rw("charBazarPurchasesModeButton") if btn then btn.onClick = showCharBazarPurchasesMode end
  btn = rw("charBazarPaymentsModeButton") if btn then btn.onClick = showCharBazarPaymentsMode end

  local categories = {
    catAllButton = 0, catHelmetButton = 1, catArmorButton = 2, catLegsButton = 3,
    catBootsButton = 4, catWeaponButton = 5, catShieldButton = 6,
    catRingButton = 7, catAmuletButton = 8, catContainerButton = 9, catOtherButton = 10,
    catGoldCoinButton = 11, catRuneButton = 12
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

  local sortCombo = rw("sortComboBox")
  if sortCombo then
    sortCombo:clearOptions()
    sortCombo:addOption("Sem ordenacao")
    sortCombo:addOption("Nome (A-Z)")
    sortCombo:addOption("Maior valor")
    sortCombo:addOption("Menor valor")
    sortCombo.onOptionChange = function(widget, optionText)
      if optionText == "Nome (A-Z)" then
        currentSortMode = "az"
      elseif optionText == "Maior valor" then
        currentSortMode = "price_desc"
      elseif optionText == "Menor valor" then
        currentSortMode = "price_asc"
      else
        currentSortMode = "none"
      end
      renderOffers(lastOffersRaw)
    end
  end

  -- Char Bazar - filtros de mundo/vocacao + ordenacao por preco.
  local charBazarWorldFilterCombo = rw("charBazarWorldFilterComboBox")
  if charBazarWorldFilterCombo then
    charBazarWorldFilterCombo:clearOptions()
    charBazarWorldFilterCombo:addOption("Todos os mundos")
    charBazarWorldFilterCombo:addOption("World1")
    charBazarWorldFilterCombo:addOption("World2")
    charBazarWorldFilterCombo:addOption("World3")
    charBazarWorldFilterCombo.onOptionChange = function(widget, optionText)
      if optionText == "World1" then
        currentCharBazarWorldFilter = "world1"
      elseif optionText == "World2" then
        currentCharBazarWorldFilter = "world2"
      elseif optionText == "World3" then
        currentCharBazarWorldFilter = "world3"
      else
        currentCharBazarWorldFilter = "all"
      end
      applyCharBazarFilters()
    end
  end

  local charBazarVocationFilterCombo = rw("charBazarVocationFilterComboBox")
  if charBazarVocationFilterCombo then
    charBazarVocationFilterCombo:clearOptions()
    charBazarVocationFilterCombo:addOption("Todas vocacoes")
    for vocId = 1, 8 do
      charBazarVocationFilterCombo:addOption(vocationName(vocId))
    end
    charBazarVocationFilterCombo.onOptionChange = function(widget, optionText)
      if optionText == "Todas vocacoes" then
        currentCharBazarVocationFilter = "all"
      else
        local matchedId = "all"
        for vocId = 1, 8 do
          if vocationName(vocId) == optionText then
            matchedId = vocId
            break
          end
        end
        currentCharBazarVocationFilter = matchedId
      end
      applyCharBazarFilters()
    end
  end

  local charBazarSortCombo = rw("charBazarSortComboBox")
  if charBazarSortCombo then
    charBazarSortCombo:clearOptions()
    charBazarSortCombo:addOption("Sem ordenacao")
    charBazarSortCombo:addOption("Maior valor")
    charBazarSortCombo:addOption("Menor valor")
    charBazarSortCombo.onOptionChange = function(widget, optionText)
      if optionText == "Maior valor" then
        currentCharBazarSortMode = "price_desc"
      elseif optionText == "Menor valor" then
        currentCharBazarSortMode = "price_asc"
      else
        currentCharBazarSortMode = "none"
      end
      applyCharBazarFilters()
    end
  end

  local buyBtn = rw("buyButton")
  if buyBtn then
    buyBtn.onClick = function()
      if not selectedOfferId then return end
      local offerData = offerRows[selectedOfferId]
      local priceText = offerData and formatBRL(offerData.price) or "?"
      local nameText = offerData and offerData.name or "este item"

      showBuyConfirm(
        "Deseja mesmo comprar " .. nameText .. " por " .. priceText .. " via Pix?",
        function()
          buyOfferViaPix(selectedOfferId)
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
      local clean = newText:gsub("[^0-9%.]", "")
      local dotCount = 0
      clean = clean:gsub("%.", function() dotCount = dotCount + 1; return dotCount == 1 and "." or "" end)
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

      sendPacket("marketConfirmOffer", { price = price })
    end
  end

  -- Char Bazar - form de venda
  local function digitsOnlyHandler(self, newText)
    local clean = newText:gsub("[^0-9%.]", "")
    local dotCount = 0
    clean = clean:gsub("%.", function() dotCount = dotCount + 1; return dotCount == 1 and "." or "" end)
    if clean ~= newText then
      self:setText(clean)
      return
    end
    updateCharBazarSellConfirmButton()
  end

  local charPixEdit = rw("charBazarSellPricePixEdit")
  if charPixEdit then charPixEdit.onTextChange = digitsOnlyHandler end

  local charPointsEdit = rw("charBazarSellPricePointsEdit")
  if charPointsEdit then charPointsEdit.onTextChange = digitsOnlyHandler end

  local acceptsPixBox = rw("charBazarAcceptsPixCheckBox")
  if acceptsPixBox then acceptsPixBox.onCheckChange = updateCharBazarSellConfirmButton end

  local acceptsPointsBox = rw("charBazarAcceptsPointsCheckBox")
  if acceptsPointsBox then acceptsPointsBox.onCheckChange = updateCharBazarSellConfirmButton end

  local charSellCancelBtn = rw("charBazarSellCancelButton")
  if charSellCancelBtn then
    charSellCancelBtn.onClick = function()
      if not charBazarReserved then return end
      sendPacket("bazarCancelReserve", {})
    end
  end

  local charSellConfirmBtn = rw("charBazarSellConfirmButton")
  if charSellConfirmBtn then
    charSellConfirmBtn.onClick = function()
      if not charBazarReserved then return end

      local pixEdit = rw("charBazarSellPricePixEdit")
      local pointsEdit = rw("charBazarSellPricePointsEdit")
      local acceptsPix = rw("charBazarAcceptsPixCheckBox")
      local acceptsPoints = rw("charBazarAcceptsPointsCheckBox")

      sendPacket("bazarConfirmOffer", {
        priceBRL = acceptsPix and acceptsPix:isChecked() and tonumber(pixEdit:getText()) or nil,
        pricePoints = acceptsPoints and acceptsPoints:isChecked() and tonumber(pointsEdit:getText()) or nil,
        acceptsPix = acceptsPix and acceptsPix:isChecked() or false,
        acceptsPoints = acceptsPoints and acceptsPoints:isChecked() or false,
      })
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

  if action == "marketWorldInfo" then
    currentWorldName = data.world
    return
  end

  if action == "bazarWorldInfo" then
    charBazarWorldName = data.world
    return
  end

  if action == "marketState" then
    if not window then return end
    currentCategory = data.category or 0
    selectCategoryButton(currentCategory)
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

  if action == "marketMyPurchases" then
    renderPurchases(data.purchases or {})
    return
  end

  if action == "marketMyPayments" then
    renderPayments(data.payments or {})
    return
  end

  if action == "marketReserveResult" then
    sellBusy = false
    if data.success then
      sellReserved = true
      local slot = rw("sellSlot")
      if slot and data.preview then applyRarityFrame(slot, data.preview.rarity) end
      local icon = rw("sellIcon")
      if icon and data.preview then
        if data.preview.itemCount and data.preview.itemCount > 1 then
          icon:setItemCount(data.preview.itemCount)
        elseif data.preview.charges and data.preview.charges > 0 then
          icon:setItemCount(data.preview.charges)
        end
      end
      local hint = rw("sellHintLabel") if hint then hint:setVisible(false) end
      local cancelBtn = rw("sellCancelButton") if cancelBtn then cancelBtn:setVisible(true) end
      updateSellConfirmButton()
    else
      if not sellReserved then
        resetSellPanel()
      end

      if data.notConnected then
        showBuyConfirm(
          "Voce ainda nao conectou sua conta Mercado Pago como vendedor. Conecte antes de fazer uma oferta.",
          function()
            openMpConnect()
          end
        )
      else
        displayErrorBox("PIX Market", data.message or "Nao foi possivel reservar este item.")
      end
    end
    return
  end

  if action == "marketCancelResult" then
    if data.success then
      resetSellPanel()
    else
      displayErrorBox("PIX Market", data.message or "Nao foi possivel cancelar a reserva.")
    end
    return
  end

  if action == "marketConfirmResult" then
    if data.success then
      resetSellPanel()
    else
      displayErrorBox("PIX Market", data.message or "Nao foi possivel anunciar o item.")
    end
    return
  end

  if action == "marketError" then
    displayErrorBox("PIX Market", data.message or "Erro desconhecido.")
    return
  end

  -- ── Char Bazar ──────────────────────────────
  if action == "bazarList" then
    renderCharBazarOffers(data.offers or {})
    return
  end

  if action == "bazarPreview" then
    renderCharBazarDetail(tonumber(data.offerId), data.preview or {})
    return
  end

  if action == "bazarMyCharacters" then
    renderCharBazarPick(data.characters or {})
    return
  end

  if action == "bazarMyOffers" then
    renderCharBazarMyOffers(data.offers or {})
    return
  end

  if action == "bazarMyHistory" then
    renderCharBazarHistory(data.history or {})
    return
  end

  if action == "bazarMyPurchases" then
    renderCharBazarPurchases(data.purchases or {})
    return
  end

  if action == "bazarMyPayments" then
    renderCharBazarPayments(data.payments or {})
    return
  end

  if action == "bazarReserveResult" then
    if data.success then
      charBazarReserved = true
      charBazarReservedCharacterId = data.character and data.character.characterId

      local outfitW = rw("charBazarSellOutfit")
      applyOutfit(outfitW, data.character)

      local nameLbl = rw("charBazarSellNameLabel")
      if nameLbl and data.character then
        nameLbl:setText(data.character.name .. " (Level " .. data.character.level .. " - " .. getCharBazarWorld() .. ")")
      end

      local hint = rw("charBazarSellHintLabel") if hint then hint:setVisible(false) end
      local cancelBtn = rw("charBazarSellCancelButton") if cancelBtn then cancelBtn:setVisible(true) end
      updateCharBazarSellConfirmButton()

      -- Atualiza a lista de personagens (o que acabou de ser reservado
      -- passa a aparecer como "ja listado")
      sendPacket("bazarMyCharacters", {})
    else
      displayErrorBox("Char Bazar", data.message or "Nao foi possivel reservar este personagem.")
    end
    return
  end

  if action == "bazarCancelReserveResult" then
    if data.success then
      resetCharBazarSellForm()
      sendPacket("bazarMyCharacters", {})
    else
      displayErrorBox("Char Bazar", data.message or "Nao foi possivel cancelar a reserva.")
    end
    return
  end

  if action == "bazarConfirmResult" then
    if data.success then
      resetCharBazarSellForm()
      sendPacket("bazarMyOffers", {})
    else
      if data.notConnected then
        showBuyConfirm(
          "O personagem \"" .. (data.characterName or "?") .. "\" ainda nao tem conta Mercado Pago conectada, e voce marcou Pix como forma de pagamento. Conecte a conta agora, ou volte e desmarque Pix pra anunciar so em Points.",
          function()
            openMpConnectFor(data.characterName)
          end
        )
      else
        displayErrorBox("Char Bazar", data.message or "Nao foi possivel anunciar o personagem.")
      end
    end
    return
  end

  if action == "bazarCancelOfferResult" then
    if data.success then
      sendPacket("bazarMyOffers", {})
    else
      displayErrorBox("Char Bazar", data.message or "Nao foi possivel cancelar o anuncio.")
    end
    return
  end

  if action == "bazarBuyResult" then
    if data.success then
      showInfoBox("Char Bazar", "Compra realizada! O personagem ja foi transferido pra sua conta.")
      if charBazarDetailWindow then charBazarDetailWindow:hide() end
      sendPacket("bazarList", {})
    else
      displayErrorBox("Char Bazar", data.message or "Nao foi possivel comprar este personagem.")
    end
    return
  end
end

local function onGameEnd()
  destroyWindow()
  stopPolling()
end

function init()
  ProtocolGame.registerExtendedOpcode(CODE, onExtendedOpcode)
  connect(g_game, { onGameEnd = onGameEnd })
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(CODE, onExtendedOpcode)
  disconnect(g_game, { onGameEnd = onGameEnd })
  destroyWindow()
  stopPolling()
end

modules.game_pix_market = {
  toggle = toggle,
  openWindow = openWindow
}