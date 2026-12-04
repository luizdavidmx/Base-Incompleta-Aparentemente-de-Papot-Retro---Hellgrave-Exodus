local acceptWindow = {}
local statusUpdateEvent = nil
local qrCodeWindow = nil
local url = "https://myproject.com.br/payment/paymentpix.php"
local urlCancel = "https://myproject.com.br/payment/pix_cancel.php"
local apiPassword = "teste@@"

Pix = {}

-- Inicializa Pix
function pixInit() end

-- Termina Pix
function pixTerminate()
    if statusUpdateEvent then
        removeEvent(statusUpdateEvent)
        statusUpdateEvent = nil
    end
    if qrCodeWindow then
        qrCodeWindow:destroy()
        qrCodeWindow = nil
    end
end

-- Verifica status do pagamento
function Pix.checkPayment(url, paymentId)
    if not g_game.isOnline() then
        removeEvent(statusUpdateEvent)
        return true
    end
    if not paymentId or paymentId == "" then return end

    local function callback(data, err)
        if qrCodeWindow and qrCodeWindow:getChildById('Loading') then
            qrCodeWindow:getChildById('Loading'):hide()
        end

        g_logger.info("[Pix] Callback HTTP: err=" .. tostring(err) .. ", data=" .. tostring(data))

        if not err and data and #data > 0 then
            local ok, response = pcall(json.decode, data)
            if ok and response and response.status then
                local status = response.status

                if status == "approved" or status == "aprovado" then
                    cancelDonate()
                    removeEvent(statusUpdateEvent)
                    statusUpdateEvent = nil
                    if qrCodeWindow then
                        qrCodeWindow:hide()
                        qrCodeWindow = nil
                    end
                    sendCancelBox("Aviso", "Seu pagamento foi confirmado e seus pontos adicionados!")

                elseif status == "pending" or status == "pendente" then
                    if qrCodeWindow and qrCodeWindow:getChildById('Loading') then
                        qrCodeWindow:getChildById('Loading'):show()
                    end
                    statusUpdateEvent = scheduleEvent(function()
                        Pix.checkPayment(url, paymentId)
                    end, 10000)

                elseif status == "cancelled" or status == "cancelado" then
                    cancelDonate()
                    removeEvent(statusUpdateEvent)
                    statusUpdateEvent = nil
                    if qrCodeWindow then
                        qrCodeWindow:hide()
                        qrCodeWindow = nil
                    end
                    sendCancelBox("Aviso", "O pagamento foi cancelado. Nenhuma cobranca foi efetuada.")

                else
                    cancelDonate()
                    removeEvent(statusUpdateEvent)
                    statusUpdateEvent = nil
                    if qrCodeWindow then
                        qrCodeWindow:hide()
                        qrCodeWindow = nil
                    end
                    sendCancelBox("Erro", "Erro ao verificar o pagamento. Status desconhecido: " .. tostring(status))
                end
            else
                sendCancelBox("Erro", "Erro ao processar resposta do servidor.")
            end
        else
            sendCancelBox("Erro", "Erro de comunicacao com a API.")
        end
    end

    local postData = {
        ["payment_id"] = paymentId,
        ["pass"] = apiPassword
    }

    HTTP.post(url, json.encode(postData), callback)
end

-- Exibe QR Code
function Pix.returnQr(data, valor)
    local ok, response = pcall(json.decode, data)
    if not ok or not response then
        sendCancelBox("Erro", "Erro ao processar resposta da API.")
        return true
    end

    local base64 = response["qr_code_base64"]
    local copiaecola = response["qr_code"]
    local paymentId = response["payment_id"]

    if response.status == "erro" then
        local msg = response.message or "Erro desconhecido."

        if response.error then
            if type(response.error) == "table" then
                msg = msg .. "\n\nDetalhe: " .. json.encode(response.error)
            else
                msg = msg .. "\n\nDetalhe: " .. tostring(response.error)
            end
        end

        sendCancelBox("Erro", msg)
        return true
    end

    if not base64 or not paymentId or not copiaecola then
        sendCancelBox("Aviso", "Dados incompletos na transacao. Tente novamente mais tarde.")
        return true
    end


    Pix.currentPaymentId = paymentId

    if not qrCodeWindow then
        qrCodeWindow = g_ui.displayUI('qrcodePix')
    end

    local qrCode = qrCodeWindow:getChildById('qrCode')
    local loading = qrCodeWindow:getChildById('Loading')

    qrCode:setImageSourceBase64(base64)
    loading:hide()

    qrCode.onClick = function()
        g_window.setClipboardText(copiaecola)
        sendCancelBox("Aviso", "Codigo Pix copiado para a area de transferencia.")
    end

    qrCodeWindow:show()
    qrCodeWindow:raise()
    qrCodeWindow:focus()

    Pix.checkPayment(url, paymentId)
end

-- Envia requisição inicial para gerar QR
function Pix.sendPost(valor, playerAccount, playerCharacter)
    valor = tonumber(valor)
    if not valor or valor <= 0 then
        sendCancelBox("Erro", "Valor invalido.")
        return
    end

    local postData = {
        ["nameAccount"] = playerAccount,
        ["valor"] = valor,
        ["namePlayer"] = playerCharacter,
        ["pass"] = apiPassword,
        ["metodo_pagamento"] = "PIX"
    }

    local function callback(data, err)
        if not err and data then
            Pix.returnQr(data, valor)
        else
            sendCancelBox("Erro", "Erro ao iniciar pagamento Pix.")
        end
    end

    g_logger.info("[Pix] Post Data: " .. json.encode(postData))
    HTTP.post(url, json.encode(postData), callback)
end

-- Cancela transação ativa
function onCancelPix()
    if qrCodeWindow and qrCodeWindow:getChildById('Loading') then
        qrCodeWindow:getChildById('Loading'):show()
    end

    if statusUpdateEvent then
        removeEvent(statusUpdateEvent)
        statusUpdateEvent = nil
    end

    if not Pix.currentPaymentId or Pix.currentPaymentId == "" then
        sendCancelBox("Erro", "Nenhuma transacao ativa para cancelar.")
        return
    end

    local postData = {
        ["payment_id"] = Pix.currentPaymentId,
        ["pass"] = apiPassword,
        ["cancel_pix"] = true
    }

    local function callback(data, err)
        if qrCodeWindow and qrCodeWindow:getChildById('Loading') then
            qrCodeWindow:getChildById('Loading'):hide()
        end

        g_logger.info("[Pix] Callback HTTP: err=" .. tostring(err) .. ", data=" .. tostring(data))

        if not err and data and #data > 0 then
            local ok, response = pcall(json.decode, data)
            if ok and response and response.status then
                if response.status == "cancelado" then
                    if qrCodeWindow then
                        qrCodeWindow:hide()
                        qrCodeWindow = nil
                    end
                    sendCancelBox("Aviso", "Transacao cancelada com sucesso.")
                else
                    sendCancelBox("Erro", "Falha ao cancelar a transacao.")
                end
            else
                sendCancelBox("Erro", "Erro ao processar resposta do servidor.")
            end
        else
            sendCancelBox("Erro", "Erro de comunicacao com a API.")
        end
    end

    g_logger.info("[Pix] Post Data Cancelamento: " .. json.encode(postData))
    HTTP.post(urlCancel, json.encode(postData), callback)
end

_G.onCancelPix = onCancelPix
