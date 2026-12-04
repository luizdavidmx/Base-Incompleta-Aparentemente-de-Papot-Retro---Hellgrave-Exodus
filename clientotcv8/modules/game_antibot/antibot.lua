local OPCODE = 74
local captcha = nil
local countdownEvent = nil
local blinkEvent = nil

local captchaPositions = {
    -- direita / topo
    {x=-10,  y=50}, {x=-20,  y=120}, {x=-30, y=200}, {x=-40, y=280}, 
    {x=-50, y=350}, {x=-60, y=420}, {x=-70, y=500}, {x=-80, y=580},

    -- canto superior direito compacto
    {x=-90, y=70}, {x=-110, y=60}, {x=-130, y=50}, {x=-150, y=40},
    {x=-170, y=90}, {x=-200, y=70}
}

local function getRandomPosition()
    return captchaPositions[math.random(#captchaPositions)]
end

local captchaImages = {
    "/modules/game_antibot/images/v.png",
    "/modules/game_antibot/images/v1.png",
    "/modules/game_antibot/images/v2.png",
    "/modules/game_antibot/images/v3.png",
    "/modules/game_antibot/images/v4.png"
}

local function getRandomImage()
    return captchaImages[math.random(#captchaImages)]
end

function init()
    ProtocolGame.registerExtendedOpcode(OPCODE, onOpcode)
    print("[ANTIBOT] Carregado.")
end

function terminate()
    ProtocolGame.unregisterExtendedOpcode(OPCODE)
    hideCaptcha()
end

function hideCaptcha()
    if countdownEvent then removeEvent(countdownEvent) countdownEvent = nil end
    if blinkEvent then removeEvent(blinkEvent) blinkEvent = nil end

    if captcha then
        captcha.overlay:destroy()
        captcha = nil
    end
end

function onOpcode(proto, opcode, buffer)
    if opcode ~= OPCODE then return end
    local d = string.split(buffer, "|")

    local index  = tonumber(d[1])
    local token  = d[2]
    local action = d[3]

    if action == "1" then
        showCaptcha(index, token)
    end
end

----------------------------------------------------------------
-- SHOW CAPTCHA (NOW WITH SAFE NON-BLOCKING OVERLAY)
----------------------------------------------------------------

function showCaptcha(index, token)
    hideCaptcha()

    local parent = modules.game_interface.getMapPanel()
    local pos = getRandomPosition()

    -- 🔥 overlay transparente que bloqueia clique APENAS atrás do captcha
    local overlay = g_ui.createWidget("UIWidget", parent)
    overlay:setSize({width = 96, height = 96})
    overlay:setFocusable(false)
    overlay:setPhantom(false) -- bloqueia clique para o mapa
    overlay:setBackgroundColor("#00000000")

    overlay:addAnchor(AnchorRight, "parent", AnchorRight)
    overlay:addAnchor(AnchorTop, "parent", AnchorTop)
    overlay:setMarginRight(math.abs(pos.x))
    overlay:setMarginTop(math.abs(pos.y))

    -- container captcha
    local widget = g_ui.createWidget("UIWidget", overlay)
    widget:setSize({width = 96, height = 96})
    widget:setFocusable(false)
    widget:setPhantom(true)

    -- imagem clicável
    local icon = g_ui.createWidget("UIWidget", widget)
    icon:setSize({width = 96, height = 96})
    icon:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
    icon:addAnchor(AnchorTop, "parent", AnchorTop)
    icon:setImageSource(getRandomImage())
    icon:setOpacity(255)
    icon:setFocusable(true)
    icon:setPhantom(false)

    local label = g_ui.createWidget("UILabel", widget)
    label:addAnchor(AnchorBottom, "parent", AnchorBottom)
    label:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
    label:setFont("verdana-11px-rounded")
    label:setColor("white")
    label:setText("60")

    -------------------------------------------------------------
    -- CLICK HANDLERS
    -------------------------------------------------------------

    -- Overlay bloqueia clique do mapa
    overlay.onMousePress = function() return true end
    overlay.onMouseMove  = function() return true end
    overlay.onMouseRelease = function() return true end

    -- ÍCONE: confirma captcha
    icon.onMousePress = function() return false end
    icon.onMouseRelease = function(_, _, button)
        if button == MouseLeftButton then
            local proto = g_game.getProtocolGame()
            if proto then
                proto:sendExtendedOpcode(
                    OPCODE,
                    string.format("%s|%s|click", index, token)
                )
            end
            hideCaptcha()
        end
        return true
    end

    icon.onMouseMove = function() return true end


    captcha = {
        overlay = overlay,
        widget = widget,
        icon = icon,
        label = label,
        index = index,
        token = token
    }

    startCountdown(index, token)
end

----------------------------------------------------------------
-- COUNTDOWN + BLINK
----------------------------------------------------------------

function startCountdown(index, token)
    local timeLeft = 60

    local function blink()
        if not captcha or not captcha.icon then return end
        local now = captcha.icon:getOpacity()
        captcha.icon:setOpacity(now == 255 and 80 or 255)
        blinkEvent = scheduleEvent(blink, 300)
    end

    local function tick()
        if not captcha then return end

        timeLeft = timeLeft - 1
        captcha.label:setText(timeLeft)

        if timeLeft <= 10 and not blinkEvent then blink() end

        if timeLeft <= 0 then
            local proto = g_game.getProtocolGame()
            if proto then
                proto:sendExtendedOpcode(
                    OPCODE,
                    string.format("%s|%s|timeout", index, token)
                )
            end
            hideCaptcha()
            return
        end

        countdownEvent = scheduleEvent(tick, 1000)
    end

    countdownEvent = scheduleEvent(tick, 1000)
end
