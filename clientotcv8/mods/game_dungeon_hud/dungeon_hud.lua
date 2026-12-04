-- ============================================================
-- DUNGEON HUD (client)
-- Local sugerido: mods/game_dungeon_hud/dungeon_hud.lua
-- Timer (fundo challenge_completed.png) + contador de kills
-- (fundo killcounter_bg + barra killcounter_bar_progess + borda
-- killcounter_border), lado a lado, centralizado no topo da tela.
-- Numeros com contorno preto (4 copias deslocadas) e o timer
-- muda de cor conforme o tempo acaba.
-- ============================================================

-- MESMO NUMERO TEM QUE ESTAR NO SERVER (dungeon_start.lua)
local DUNGEON_HUD_OPCODE = 148

-- AJUSTAR: pasta onde as imagens vao ficar dentro do modulo
local IMAGE_PATH = "/images/dungeons/"

-- AJUSTAR: esses tamanhos sao chute - troca pelo tamanho real
-- de cada PNG quando voce abrir elas (largura x altura em px)
local TIMER_SIZE = { width = 140, height = 50 }
local COUNTER_SIZE = { width = 190, height = 50 }
local WIDGET_SPACING = 10 -- espaco entre o timer e o contador

-- AJUSTAR: onde a barra de progresso fica DENTRO do frame do
-- contador (margem a partir do canto superior esquerdo) e o
-- tamanho maximo dela quando 100% cheia
local COUNTER_BAR_MARGIN_LEFT = 15
local COUNTER_BAR_MARGIN_TOP = 10
local COUNTER_BAR_MAX_WIDTH = 160
local COUNTER_BAR_HEIGHT = 35
local COUNTER_LABEL_MARGIN_TOP = 20 -- AJUSTAR: desce/sobe o numero "X/Y" dentro do frame

-- largura/altura reservada pras labels, pra nao cortar o texto
-- quando o numero fica maior (ex: "130/150")
local TIMER_LABEL_SIZE = { width = 90, height = 20 }
local COUNTER_LABEL_SIZE = { width = 110, height = 20 }

local LABEL_FONT = "terminus-14px-bold"

-- deslocamento das 4 copias pretas atras do texto, pra dar
-- efeito de contorno/sombra em volta dos numeros
local OUTLINE_OFFSETS = {
    { x = -1, y = -1 }, { x = 1, y = -1 },
    { x = -1, y = 1 },  { x = 1, y = 1 },
}

-- cores do timer conforme o tempo restante
local TIMER_COLOR_NORMAL = "green"
local TIMER_COLOR_WARNING = "yellow"
local TIMER_COLOR_DANGER = "red"
local TIMER_WARNING_SECONDS = 10 * 60 -- muda pra amarelo faltando 10 min
local TIMER_DANGER_SECONDS = 5 * 60   -- muda pra vermelho faltando 5 min

local hudContainer = nil
local timerWidget = nil
local timerLabel = nil
local timerLabelShadows = {}
local counterWidget = nil
local counterBar = nil
local counterLabel = nil
local counterLabelShadows = {}

local hudRemainingSeconds = 0
local hudTickEvent = nil

function init()
    ProtocolGame.registerExtendedOpcode(DUNGEON_HUD_OPCODE, onDungeonHudOpcode)
    connect(g_game, { onGameEnd = onGameEnd })
end

function terminate()
    ProtocolGame.unregisterExtendedOpcode(DUNGEON_HUD_OPCODE)
    disconnect(g_game, { onGameEnd = onGameEnd })
    hideHud()
end

function onGameEnd()
    hideHud()
end

-- Protocolo com "|":
-- "start|duration|killCount|totalMobs"
-- "update|killCount|totalMobs"
-- "unlocked"
-- "hide"
function onDungeonHudOpcode(protocol, opcode, buffer)
    if opcode ~= DUNGEON_HUD_OPCODE then
        return
    end

    local d = string.split(buffer, "|")
    local action = d[1]

    if action == "start" then
        local duration = tonumber(d[2]) or 0
        local killCount = tonumber(d[3]) or 0
        local totalMobs = tonumber(d[4]) or 0
        showHud(duration, killCount, totalMobs)
    elseif action == "update" then
        local killCount = tonumber(d[2]) or 0
        local totalMobs = tonumber(d[3]) or 0
        updateKills(killCount, totalMobs)
    elseif action == "unlocked" then
        hideCounterOnly()
    elseif action == "hide" then
        hideHud()
    end
end

local function stopTimer()
    if hudTickEvent then
        removeEvent(hudTickEvent)
        hudTickEvent = nil
    end
end

local function formatTime(seconds)
    if seconds < 0 then
        seconds = 0
    end

    return os.date("!%M:%S", seconds)
end

local function setTimerText(text)
    for _, shadow in ipairs(timerLabelShadows) do
        shadow:setText(text)
    end

    if timerLabel then
        timerLabel:setText(text)
    end
end

local function setCounterText(text)
    for _, shadow in ipairs(counterLabelShadows) do
        shadow:setText(text)
    end

    if counterLabel then
        counterLabel:setText(text)
    end
end

local function updateTimerColor()
    if not timerLabel then
        return
    end

    if hudRemainingSeconds <= TIMER_DANGER_SECONDS then
        timerLabel:setColor(TIMER_COLOR_DANGER)
    elseif hudRemainingSeconds <= TIMER_WARNING_SECONDS then
        timerLabel:setColor(TIMER_COLOR_WARNING)
    else
        timerLabel:setColor(TIMER_COLOR_NORMAL)
    end
end

local function tick()
    hudRemainingSeconds = hudRemainingSeconds - 1

    setTimerText(formatTime(hudRemainingSeconds))
    updateTimerColor()

    if hudRemainingSeconds <= 0 then
        stopTimer()
        hideHud()
        return
    end

    hudTickEvent = scheduleEvent(tick, 1000)
end

-- Cria as 4 copias pretas (contorno) + o label principal, todos
-- com o mesmo anchor e o mesmo tamanho fixo (labelSize), pra
-- caber o texto inteiro sem cortar nem quando o numero cresce
-- (ex: "5/150" -> "130/150").
local function createOutlinedLabel(parent, anchorTop, baseMarginTop, labelSize)
    local shadows = {}

    for _, offset in ipairs(OUTLINE_OFFSETS) do
        local shadow = g_ui.createWidget("UILabel", parent)
        shadow:setSize(labelSize)
        shadow:setTextAlign(AlignCenter)
        shadow:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)

        if anchorTop then
            shadow:addAnchor(AnchorTop, "parent", AnchorTop)
            shadow:setMarginTop(baseMarginTop + offset.y)
        else
            shadow:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
            shadow:setMarginTop(offset.y)
        end

        shadow:setMarginLeft(offset.x)
        shadow:setFont(LABEL_FONT)
        shadow:setColor("black")

        table.insert(shadows, shadow)
    end

    local main = g_ui.createWidget("UILabel", parent)
    main:setSize(labelSize)
    main:setTextAlign(AlignCenter)
    main:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)

    if anchorTop then
        main:addAnchor(AnchorTop, "parent", AnchorTop)
        main:setMarginTop(baseMarginTop)
    else
        main:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
    end

    main:setFont(LABEL_FONT)

    return shadows, main
end

local function ensureWidgets()
    if hudContainer then
        return
    end

    local parent = modules.game_interface.getMapPanel()
    local totalWidth = TIMER_SIZE.width + WIDGET_SPACING + COUNTER_SIZE.width
    local totalHeight = math.max(TIMER_SIZE.height, COUNTER_SIZE.height)

    -- container invisivel so pra agrupar e centralizar os dois
    hudContainer = g_ui.createWidget("UIWidget", parent)
    hudContainer:setSize({ width = totalWidth, height = totalHeight })
    hudContainer:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
    hudContainer:addAnchor(AnchorTop, "parent", AnchorTop)
    hudContainer:setMarginTop(5)

    -- ---- timer: fundo challenge_completed.png ----
    timerWidget = g_ui.createWidget("UIWidget", hudContainer)
    timerWidget:setSize(TIMER_SIZE)
    timerWidget:addAnchor(AnchorLeft, "parent", AnchorLeft)
    timerWidget:addAnchor(AnchorTop, "parent", AnchorTop)
    timerWidget:setImageSource(IMAGE_PATH .. "challenge_completed.png")

    timerLabelShadows, timerLabel = createOutlinedLabel(timerWidget, false, 0, TIMER_LABEL_SIZE)
    timerLabel:setColor(TIMER_COLOR_NORMAL)

    -- ---- contador: fundo + barra de progresso + borda por cima ----
    counterWidget = g_ui.createWidget("UIWidget", hudContainer)
    counterWidget:setSize(COUNTER_SIZE)
    counterWidget:addAnchor(AnchorLeft, timerWidget:getId(), AnchorRight)
    counterWidget:setMarginLeft(WIDGET_SPACING)
    counterWidget:addAnchor(AnchorTop, "parent", AnchorTop)
    counterWidget:setImageSource(IMAGE_PATH .. "killcounter_bg.png")

    counterBar = g_ui.createWidget("UIWidget", counterWidget)
    counterBar:setSize({ width = 1, height = COUNTER_BAR_HEIGHT })
    counterBar:addAnchor(AnchorLeft, "parent", AnchorLeft)
    counterBar:setMarginLeft(COUNTER_BAR_MARGIN_LEFT)
    counterBar:addAnchor(AnchorTop, "parent", AnchorTop)
    counterBar:setMarginTop(COUNTER_BAR_MARGIN_TOP)
    counterBar:setImageSource(IMAGE_PATH .. "killcounter_bar_progess.png")

    local counterBorder = g_ui.createWidget("UIWidget", counterWidget)
    counterBorder:addAnchor(AnchorLeft, "parent", AnchorLeft)
    counterBorder:addAnchor(AnchorRight, "parent", AnchorRight)
    counterBorder:addAnchor(AnchorTop, "parent", AnchorTop)
    counterBorder:addAnchor(AnchorBottom, "parent", AnchorBottom)
    counterBorder:setImageSource(IMAGE_PATH .. "killcounter_border.png")

    counterLabelShadows, counterLabel = createOutlinedLabel(counterWidget, true, COUNTER_LABEL_MARGIN_TOP, COUNTER_LABEL_SIZE)
    counterLabel:setColor("white")
end

local function updateCounterBar(killCount, totalMobs)
    if not counterBar then
        return
    end

    local pct = 0
    if totalMobs > 0 then
        pct = killCount / totalMobs
    end

    local width = math.floor(COUNTER_BAR_MAX_WIDTH * pct)
    if width < 1 then
        width = 1
    end

    counterBar:setWidth(width)
end

function showHud(duration, killCount, totalMobs)
    ensureWidgets()

    counterWidget:setVisible(true)
    setCounterText(killCount .. "/" .. totalMobs)
    updateCounterBar(killCount, totalMobs)

    hudRemainingSeconds = duration
    updateTimerColor()
    stopTimer()
    tick()
end

function updateKills(killCount, totalMobs)
    setCounterText(killCount .. "/" .. totalMobs)
    updateCounterBar(killCount, totalMobs)
end

function hideCounterOnly()
    if counterWidget then
        counterWidget:setVisible(false)
    end
end

function hideHud()
    stopTimer()

    if hudContainer then
        hudContainer:destroy()
        hudContainer = nil
        timerWidget = nil
        timerLabel = nil
        timerLabelShadows = {}
        counterWidget = nil
        counterBar = nil
        counterLabel = nil
        counterLabelShadows = {}
    end
end