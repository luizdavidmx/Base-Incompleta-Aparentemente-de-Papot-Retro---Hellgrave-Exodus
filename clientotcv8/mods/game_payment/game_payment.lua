local acceptWindow = {}
statusUpdateEvent = nil
premiumPreviewEvent = nil
local historyWindow = nil

url = "https://myproject.com.br/payment"
urlhistory = "https://myproject.com.br/payment/history.php"
apiPassword = "teste@@"

paymentWindow = nil

local POINTS_PER_REAL = 10
local DONATION_BONUS_PERCENT = 0

function httpPostJson(url, data, callback)
    local payload = json.encode(data)
    local headers = {
        ["Content-Type"] = "application/json",
        ["Content-Length"] = tostring(#payload)
    }

    HTTP.post(url, payload, callback, headers)
end

function getPaymentChild(id)
    if not paymentWindow then
        return nil
    end

    return paymentWindow:getChildById(id)
end

function getPremiumPointsLabel()
    if not paymentWindow then
        return nil
    end

    local pointsPreviewPanel = paymentWindow:getChildById('pointsPreviewPanel')

    if not pointsPreviewPanel then
        return nil
    end

    return pointsPreviewPanel:getChildById('pointsPreviewLabel')
end

function getPremiumPointsByValue(valor, metodoPagamento)
    valor = tonumber(valor) or 0

    if valor < 0 then
        valor = 0
    end

    local basePoints = math.floor(valor * POINTS_PER_REAL)
    local bonusPoints = 0

    if metodoPagamento == "pix" then
        bonusPoints = math.floor(basePoints * DONATION_BONUS_PERCENT / 100)
    end

    local totalPoints = basePoints + bonusPoints

    return totalPoints, bonusPoints, basePoints
end

function getCurrentPaymentMethod()
    if not paymentWindow then
        return ""
    end

    local paymentMethodComboBox = paymentWindow:getChildById('paymentMethodComboBox')

    if not paymentMethodComboBox then
        return ""
    end

    local option = paymentMethodComboBox:getCurrentOption()

    if not option or not option.text then
        return ""
    end

    return option.text:lower()
end

function isManualPaymentMethod()
    local paymentMethod = getCurrentPaymentMethod()

    return paymentMethod == "binance" or paymentMethod == "tibia coins"
end

function updatePremiumPointsPreview()
    if not paymentWindow then
        return
    end

    local valorSpinBox = paymentWindow:getChildById('valorSpinBox')
    local pointsPreviewPanel = paymentWindow:getChildById('pointsPreviewPanel')
    local pointsPreviewLabel = getPremiumPointsLabel()

    if not valorSpinBox or not pointsPreviewPanel or not pointsPreviewLabel then
        return
    end

    if isManualPaymentMethod() then
        pointsPreviewPanel:hide()
        return
    end

    local text = tostring(valorSpinBox:getText() or "")
    local cleanText = text:gsub("%D", "")

    local valor = tonumber(cleanText) or 0

    if valor > 100000 then
        valor = 100000
        cleanText = "100000"
    end

    if cleanText ~= text then
        valorSpinBox:setText(cleanText)
    end

    local metodoPagamento = getCurrentPaymentMethod()
    local points, bonusPoints = getPremiumPointsByValue(valor, metodoPagamento)

    if metodoPagamento == "pix" and DONATION_BONUS_PERCENT > 0 and bonusPoints > 0 then
        pointsPreviewLabel:setText(tostring(points) .. " Premium Points +" .. DONATION_BONUS_PERCENT .. "% bonus")
    else
        pointsPreviewLabel:setText(tostring(points) .. " Premium Points")
    end

    pointsPreviewPanel:show()
end

function startPremiumPointsPreviewUpdater()
    if premiumPreviewEvent then
        removeEvent(premiumPreviewEvent)
        premiumPreviewEvent = nil
    end

    local function loop()
        if not paymentWindow or not paymentWindow:isVisible() then
            premiumPreviewEvent = nil
            return
        end

        updatePremiumPointsPreview()
        premiumPreviewEvent = scheduleEvent(loop, 100)
    end

    loop()
end

function stopPremiumPointsPreviewUpdater()
    if premiumPreviewEvent then
        removeEvent(premiumPreviewEvent)
        premiumPreviewEvent = nil
    end
end

function bindPremiumPointsPreview()
    if not paymentWindow then
        return
    end

    local valorSpinBox = paymentWindow:getChildById('valorSpinBox')

    if not valorSpinBox then
        return
    end

    valorSpinBox.onTextChange = function(widget, text, oldText)
        updatePremiumPointsPreview()
    end

    valorSpinBox.onTextEdit = function(widget, text, oldText)
        updatePremiumPointsPreview()
    end

    valorSpinBox.onKeyPress = function(widget, keyCode, keyboardModifiers)
        scheduleEvent(function()
            updatePremiumPointsPreview()
        end, 1)

        return false
    end

    valorSpinBox.onFocusChange = function(widget, focused)
        updatePremiumPointsPreview()
    end

    updatePremiumPointsPreview()
end

function checkPayment(url, paymentId, metodoPagamento, valor, namePlayer)
    if not g_game.isOnline() then
        if statusUpdateEvent then
            removeEvent(statusUpdateEvent)
            statusUpdateEvent = nil
        end

        return true
    end

    if not paymentId or paymentId == "" then
        return
    end

    local endpoint

    if metodoPagamento == "STRIPE" then
        endpoint = "/stripe_status.php"
    elseif metodoPagamento == "MP" or metodoPagamento == "MERCADO PAGO" then
        endpoint = "/mercadopago_status.php"
    else
        sendCancelBox("Erro", "Metodo de pagamento invalido. Contate o suporte.")
        return
    end

    local fullUrl = url .. endpoint

    local function callback(data, err)
        if err then
            if metodoPagamento == "STRIPE" then
                sendCancelBox("Error", "Error while checking payment. Please try again.")
            else
                sendCancelBox("Erro", "Erro ao verificar o pagamento. Tente novamente.")
            end

            return
        end

        local ok, response = pcall(json.decode, data)

        if not ok or not response then
            if metodoPagamento == "STRIPE" then
                sendCancelBox("Error", "Invalid server response. Please try again.")
            else
                sendCancelBox("Erro", "Erro na resposta do servidor. Tente novamente.")
            end

            return
        end

        local status = response.status

        if status == "aprovado" or status == "approved" then
            cancelDonate()

            if statusUpdateEvent then
                removeEvent(statusUpdateEvent)
                statusUpdateEvent = nil
            end

            if metodoPagamento == "STRIPE" then
                sendCancelBox("Notice", "Your payment has been approved and points added. Thank you for your support!")
            else
                sendCancelBox("Aviso", "Seu pagamento foi aprovado e seus pontos foram adicionados! Muito obrigado pela sua doacao!")
            end
        elseif status == "pendente" or status == "pending" then
            statusUpdateEvent = scheduleEvent(function()
                checkPayment(url, paymentId, metodoPagamento, valor, namePlayer)
            end, 10000)
        elseif status == "cancelado" or status == "cancelled" then
            cancelDonate()

            if statusUpdateEvent then
                removeEvent(statusUpdateEvent)
                statusUpdateEvent = nil
            end

            if metodoPagamento == "STRIPE" then
                sendCancelBox("Notice", "The payment was canceled. No charge was made.")
            else
                sendCancelBox("Aviso", "O pagamento foi cancelado. Nenhuma cobranca foi efetuada.")
            end
        else
            cancelDonate()

            if statusUpdateEvent then
                removeEvent(statusUpdateEvent)
                statusUpdateEvent = nil
            end

            if metodoPagamento == "STRIPE" then
                sendCancelBox("Error", "Unknown payment status.")
            else
                sendCancelBox("Erro", "Erro ao verificar o pagamento. Status desconhecido.")
            end
        end
    end

    local postData = {
        ["payment_id"] = paymentId,
        ["pass"] = apiPassword,
        ["metodo_pagamento"] = metodoPagamento,
        ["valor"] = valor,
        ["namePlayer"] = namePlayer
    }

    httpPostJson(fullUrl, postData, callback)
end

function updatePaymentImage()
    if not paymentWindow then
        return
    end

    local paymentMethodComboBox = paymentWindow:getChildById('paymentMethodComboBox')
    local paymentImage = paymentWindow:getChildById('paymentImage')

    if not paymentMethodComboBox or not paymentImage then
        return
    end

    local option = paymentMethodComboBox:getCurrentOption()

    if not option then
        paymentImage:clearImage()
        return
    end

    local paymentMethod = option.text:lower()

    if paymentMethod == "pix" then
        paymentImage:setImageSource("imagens/payment_pix.png")
    elseif paymentMethod == "mercado pago" then
        paymentImage:setImageSource("imagens/payment_mercadopago.png")
    elseif paymentMethod == "binance" then
        paymentImage:setImageSource("imagens/binance.png")
    elseif paymentMethod == "tibia coins" then
        paymentImage:setImageSource("imagens/tibiacoins.png")
    elseif paymentMethod == "stripe" then
        paymentImage:setImageSource("imagens/payment_stripe.png")
    else
        paymentImage:clearImage()
    end
end

function toggleCurrencySelection()
    if not paymentWindow then
        return
    end

    local paymentMethodComboBox = paymentWindow:getChildById('paymentMethodComboBox')
    local currencyComboBox = paymentWindow:getChildById('currencyComboBox')

    if not paymentMethodComboBox or not currencyComboBox then
        return
    end

    local option = paymentMethodComboBox:getCurrentOption()

    if not option then
        return
    end

    local paymentMethod = option.text:lower()

    if paymentMethod == "mercado pago" or paymentMethod == "pix" then
        currencyComboBox:disable()
        currencyComboBox:setCurrentOption("BRL")
    elseif paymentMethod == "binance" then
        currencyComboBox:disable()
        currencyComboBox:setCurrentOption("USDT")
    elseif paymentMethod == "tibia coins" then
        currencyComboBox:disable()
        currencyComboBox:setCurrentOption("TC")
    else
        currencyComboBox:enable()
    end
end

function toggleValueSelection()
    if not paymentWindow then
        return
    end

    local paymentMethodComboBox = paymentWindow:getChildById('paymentMethodComboBox')
    local valorSpinBox = paymentWindow:getChildById('valorSpinBox')
    local pointsPreviewPanel = paymentWindow:getChildById('pointsPreviewPanel')

    if not paymentMethodComboBox or not valorSpinBox then
        return
    end

    local option = paymentMethodComboBox:getCurrentOption()

    if not option then
        return
    end

    local paymentMethod = option.text:lower()

    if paymentMethod == "binance" or paymentMethod == "tibia coins" then
        valorSpinBox:disable()

        if pointsPreviewPanel then
            pointsPreviewPanel:hide()
        end
    else
        valorSpinBox:enable()
        updatePremiumPointsPreview()
    end
end

function sendPost(valor, playerAccount, playerCharacter, metodoPagamento, moeda)
    if not valor or valor <= 0 then
        return
    end

    if metodoPagamento == "MP" then
        moeda = "brl"
    end

    local postData = {
        ["nameAccount"] = playerAccount,
        ["valor"] = valor,
        ["namePlayer"] = g_game.getCharacterName(),
        ["pass"] = apiPassword,
        ["metodo_pagamento"] = metodoPagamento,
        ["currency"] = moeda
    }

    local function callback(data, err)
        if err then
            if metodoPagamento == "STRIPE" then
                sendCancelBox("Error", "An error occurred during the transaction.")
            else
                sendCancelBox("Erro", "Ocorreu um erro na transacao.")
            end

            return
        end

        local ok, response = pcall(json.decode, data)

        if not ok or not response then
            if metodoPagamento == "STRIPE" then
                sendCancelBox("Error", "Error while initializing payment.")
            else
                sendCancelBox("Erro", "Erro ao iniciar o pagamento.")
            end

            return
        end

        if metodoPagamento == "STRIPE" and response.payment_link then
            g_platform.openUrl(response.payment_link)
            checkPayment(url, response.payment_id, metodoPagamento, valor, g_game.getCharacterName())
        elseif metodoPagamento == "MP" and response.payment_link then
            g_platform.openUrl(response.payment_link)
            checkPayment(url, response.payment_id, metodoPagamento, valor, g_game.getCharacterName())
        else
            if metodoPagamento == "STRIPE" then
                sendCancelBox("Error", "Failed to initialize payment.")
            else
                sendCancelBox("Erro", "Falha ao iniciar o pagamento.")
            end
        end
    end

    httpPostJson(url .. "/init.php", postData, callback)
end

function fetchTransactionHistory()
    local playerName = g_game.getCharacterName()

    if not playerName or playerName == "" then
        sendCancelBox("Erro", "Nome do jogador nao encontrado.")
        return
    end

    local postData = {
        ["player_name"] = playerName,
        ["pass"] = apiPassword
    }

    local function callback(data, err)
        if err then
            sendCancelBox("Erro", "Nao foi possivel obter o historico de transacoes.")
            return
        end

        local ok, response = pcall(json.decode, data)

        if not ok or not response then
            sendCancelBox("Erro", "Erro ao processar resposta da API.")
            return
        end

        if response.transactions and #response.transactions > 0 then
            showTransactionHistory(response.transactions)
        else
            sendCancelBox("Aviso", "Nenhum historico de transacoes encontrado.")
        end
    end

    httpPostJson(urlhistory, postData, callback)
end

function showTransactionHistory(transactions)
    if not historyWindow then
        historyWindow = g_ui.displayUI('game_history')

        if not historyWindow then
            return
        end

        historyWindow:hide()
    end

    local transactionList = historyWindow:getChildById('transactionList')

    if not transactionList then
        return
    end

    transactionList:destroyChildren()

    for _, transaction in ipairs(transactions or {}) do
        local row = g_ui.createWidget('FlatPanel', transactionList)
        row:setHeight(25)

        local emissionLabel = g_ui.createWidget('Label', row)
        emissionLabel:setId('emissionLabel')
        emissionLabel:setText(transaction.date or "N/A")
        emissionLabel:setWidth(120)
        emissionLabel:addAnchor(AnchorLeft, 'parent', AnchorLeft)
        emissionLabel:addAnchor(AnchorVerticalCenter, 'parent', AnchorVerticalCenter)
        emissionLabel:setMarginLeft(10)

        local pointsLabel = g_ui.createWidget('Label', row)
        pointsLabel:setId('pointsLabel')
        pointsLabel:setText(tostring(transaction.pontos or 0))
        pointsLabel:setWidth(50)
        pointsLabel:addAnchor(AnchorLeft, 'parent', AnchorLeft)
        pointsLabel:addAnchor(AnchorVerticalCenter, 'parent', AnchorVerticalCenter)
        pointsLabel:setMarginLeft(170)

        local valueLabel = g_ui.createWidget('Label', row)
        valueLabel:setId('valueLabel')
        valueLabel:setText(string.format("R$ %.2f", tonumber(transaction.valor) or 0))
        valueLabel:setWidth(100)
        valueLabel:addAnchor(AnchorLeft, 'parent', AnchorLeft)
        valueLabel:addAnchor(AnchorVerticalCenter, 'parent', AnchorVerticalCenter)
        valueLabel:setMarginLeft(250)

        local methodLabel = g_ui.createWidget('Label', row)
        methodLabel:setId('methodLabel')
        methodLabel:setText(transaction.metodo_pagamento or "N/A")
        methodLabel:setWidth(100)
        methodLabel:addAnchor(AnchorLeft, 'parent', AnchorLeft)
        methodLabel:addAnchor(AnchorVerticalCenter, 'parent', AnchorVerticalCenter)
        methodLabel:setMarginLeft(365)

        local statusLabel = g_ui.createWidget('Label', row)
        statusLabel:setId('statusLabel')
        statusLabel:setText(transaction.status or "N/A")
        statusLabel:setWidth(100)
        statusLabel:addAnchor(AnchorLeft, 'parent', AnchorLeft)
        statusLabel:addAnchor(AnchorVerticalCenter, 'parent', AnchorVerticalCenter)
        statusLabel:setMarginLeft(460)

        if transaction.status == "approved" or transaction.status == "aprovado" then
            statusLabel:setColor("green")
        elseif transaction.status == "pending" or transaction.status == "pendente" then
            statusLabel:setColor("yellow")
        elseif transaction.status == "cancelled" or transaction.status == "cancelado" then
            statusLabel:setColor("red")
        else
            statusLabel:setColor("white")
        end
    end

    historyWindow:show()
    historyWindow:raise()
    historyWindow:focus()
end

function closeHistory()
    if historyWindow then
        historyWindow:hide()
    end
end

function applyBonus(valor)
    valor = tonumber(valor) or 0

    local bonus = math.floor(valor * DONATION_BONUS_PERCENT / 100)

    return valor + bonus
end

function isValidName(name)
    return type(name) == "string" and #name > 0 and not name:match("%d")
end

function isValidValue(value)
    return type(value) == "number" and value == value and value >= 1
end

function sendCancelBox(header, text)
    local cancelFunc = function()
        if #acceptWindow > 0 and acceptWindow[#acceptWindow] then
            acceptWindow[#acceptWindow]:destroy()
        end

        acceptWindow = {}
    end

    if #acceptWindow > 0 and acceptWindow[#acceptWindow] then
        acceptWindow[#acceptWindow]:destroy()
    end

    acceptWindow[#acceptWindow + 1] = displayGeneralBox(
        tr(header),
        tr(text),
        {
            {
                text = tr("OK"),
                callback = cancelFunc
            }
        },
        cancelFunc
    )
end

function sendDonate()
    if not paymentWindow then
        return
    end

    local valorSpinBox = paymentWindow:getChildById('valorSpinBox')

    if not valorSpinBox then
        sendCancelBox("Erro", "Campo de valor nao encontrado.")
        return
    end

    updatePremiumPointsPreview()

    local valor = tonumber(valorSpinBox:getText()) or 0

    if valor > 100000 then
        valor = 100000
        valorSpinBox:setText("100000")
        updatePremiumPointsPreview()
    end

    local paymentMethodComboBox = paymentWindow:getChildById('paymentMethodComboBox')
    local currencyComboBox = paymentWindow:getChildById('currencyComboBox')

    if not paymentMethodComboBox or not currencyComboBox then
        sendCancelBox("Erro", "Formulario de pagamento invalido.")
        return
    end

    local paymentOption = paymentMethodComboBox:getCurrentOption()
    local currencyOption = currencyComboBox:getCurrentOption()

    if not paymentOption then
        sendCancelBox("Erro", "Por favor selecione um metodo de pagamento valido.")
        return
    end

    local metodoPagamento = paymentOption.text:lower()
    local moeda = currencyOption and currencyOption.text:lower() or "brl"

    local playerAccount = G.account
    local playerCharacter = g_game.getCharacterName()

    if not metodoPagamento or metodoPagamento == "" then
        sendCancelBox("Erro", "Por favor selecione um metodo de pagamento valido.")
        return
    end

    if metodoPagamento ~= "binance" and metodoPagamento ~= "tibia coins" then
        if not valor or valor < 1 then
            sendCancelBox("Aviso", "Voce precisa doar um valor minimo de 1 real.")
            return
        end
    end

    local function confirmDonate()
        if metodoPagamento == "mercado pago" then
            sendPost(valor, playerAccount, playerCharacter, "MP", moeda)
        elseif metodoPagamento == "stripe" then
            sendPost(valor, playerAccount, playerCharacter, "STRIPE", moeda)
        elseif metodoPagamento == "pix" then
            Pix.sendPost(valor, playerAccount, playerCharacter)
        elseif metodoPagamento == "binance" then
            g_platform.openUrl("https://myproject.com.br/buypoints")
            sendCancelBox("Notice", "You were redirected to the manual Binance payment page.")
        elseif metodoPagamento == "tibia coins" then
            g_platform.openUrl("https://myproject.com.br/buypoints")
            sendCancelBox("Notice", "You were redirected to the manual Tibia Coins payment page.")
        else
            sendCancelBox("Erro", "Metodo de pagamento invalido selecionado.")
        end
    end

    confirmDonate()
end

function cancelDonate()
    if paymentWindow and paymentWindow:isVisible() then
        paymentWindow:hide()
    end

    stopPremiumPointsPreviewUpdater()

    if #acceptWindow > 0 and acceptWindow[#acceptWindow] then
        acceptWindow[#acceptWindow]:destroy()
        acceptWindow = {}
    end
end

function toggle()
    if not paymentWindow then
        return
    end

    if paymentWindow:isVisible() then
        paymentWindow:hide()
        stopPremiumPointsPreviewUpdater()

        if statusUpdateEvent then
            removeEvent(statusUpdateEvent)
            statusUpdateEvent = nil
        end
    else
        show()
    end
end

function show()
    if not paymentWindow then
        return
    end

    paymentWindow:show()
    paymentWindow:raise()
    paymentWindow:focus()

    toggleCurrencySelection()
    toggleValueSelection()
    updatePaymentImage()
    updatePremiumPointsPreview()
    startPremiumPointsPreviewUpdater()
end

function hide()
    if paymentWindow then
        paymentWindow:hide()
    end

    stopPremiumPointsPreviewUpdater()
end

function init()
    paymentWindow = g_ui.displayUI('game_payment')

    if not paymentWindow then
        return
    end

    paymentWindow:hide()

    local paymentConfig = {
        enablePix = true,
        enableMercadoPago = false,
        enableStripe = true,
        enablebinance = true,
        enabletibiacoins = true
    }

    local paymentMethodComboBox = paymentWindow:getChildById('paymentMethodComboBox')

    if not paymentMethodComboBox then
        sendCancelBox("Erro", "Combo de metodo de pagamento nao encontrado.")
        return
    end

    if paymentConfig.enablePix then
        paymentMethodComboBox:addOption("Pix")
    end

    if paymentConfig.enableMercadoPago then
        paymentMethodComboBox:addOption("Mercado Pago")
    end

    if paymentConfig.enableStripe then
        paymentMethodComboBox:addOption("Stripe")
    end

    if paymentConfig.enablebinance then
        paymentMethodComboBox:addOption("Binance")
    end

    if paymentConfig.enabletibiacoins then
        paymentMethodComboBox:addOption("Tibia Coins")
    end

    if paymentMethodComboBox:getOptionsCount() == 0 then
        sendCancelBox("Erro", "Nenhum metodo de pagamento esta habilitado no momento.")
        return
    end

    local currencyComboBox = paymentWindow:getChildById('currencyComboBox')

    if currencyComboBox then
        currencyComboBox:addOption("BRL")
        currencyComboBox:addOption("USD")
        currencyComboBox:addOption("EUR")
        currencyComboBox:addOption("USDT")
        currencyComboBox:addOption("TC")
    end

    paymentMethodComboBox.onOptionChange = function()
        toggleCurrencySelection()
        toggleValueSelection()
        updatePaymentImage()
        updatePremiumPointsPreview()
    end

    bindPremiumPointsPreview()

    toggleCurrencySelection()
    toggleValueSelection()
    updatePaymentImage()
    updatePremiumPointsPreview()

    connect(g_game, {
        onGameStart = cancelDonate,
        onGameEnd = cancelDonate
    })
end

function onClosePixWindow()
    local pixWindow = modules.game_payment and modules.game_payment.pixWindow

    if pixWindow and pixWindow:isVisible() then
        pixWindow:destroy()
        modules.game_payment.pixWindow = nil
        g_logger.info("[Pix] Janela de pagamento fechada com sucesso.")
    else
        g_logger.warning("[Pix] Nenhuma janela Pix ativa para fechar.")
    end
end

function terminate()
    stopPremiumPointsPreviewUpdater()

    if statusUpdateEvent then
        removeEvent(statusUpdateEvent)
        statusUpdateEvent = nil
    end

    if paymentWindow then
        paymentWindow:destroy()
        paymentWindow = nil
    end

    if historyWindow then
        historyWindow:destroy()
        historyWindow = nil
    end

    if #acceptWindow > 0 and acceptWindow[#acceptWindow] then
        acceptWindow[#acceptWindow]:destroy()
        acceptWindow = {}
    end

    disconnect(g_game, {
        onGameStart = cancelDonate,
        onGameEnd = cancelDonate
    })
end

_G.closeHistory = closeHistory