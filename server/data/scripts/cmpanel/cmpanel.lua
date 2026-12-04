-- ============================================================
-- CM PANEL SYSTEM (revscript)
-- Janela de players online pros CMs, com goto rapido, status de
-- idle/pegando xp. O checklist de "verificados" fica no client.

local config = {
    idleThreshold  = 60, -- segundos parado (sem mover) pra virar IDLE
    xpThreshold    = 20, -- segundos desde o ultimo ganho de exp pra contar "pegando xp"
    allowedGroupId = 3   -- groupId minimo pra usar /cmpanel -- AJUSTE pro id dos seus CMs
}

local CMPANEL_OPCODE = 142 -- AJUSTE se colidir com outro opcode seu

-- status enviado pro client: 0 = normal | 1 = idle | 2 = pegando xp

local lastPos      = {} -- [playerId] = Position
local lastMove     = {} -- [playerId] = timestamp da ultima movimentacao
local lastExp      = {} -- [playerId] = timestamp do ultimo ganho de exp
local lastExpValue = {} -- [playerId] = ultimo valor de experience visto (pra comparar no think)

local function hasAccess(player)
    if not player then
        return false
    end
    return player:getGroup():getId() >= config.allowedGroupId
end

local function getStatus(player)
    local pid      = player:getId()
    local now      = os.time()
    local expTime  = lastExp[pid] or 0
    local moveTime = lastMove[pid] or now

    if now - expTime <= config.xpThreshold then
        return 2 -- pegando xp
    elseif now - moveTime >= config.idleThreshold then
        return 1 -- idle
    end
    return 0 -- normal
end

local function sendPacket(player, action, data)
    player:sendExtendedOpcode(CMPANEL_OPCODE, json.encode({ action = action, data = data or {} }))
end

-- Monta a lista de todo mundo online no formato { {name=, status=}, ... }
local function buildPlayerList()
    local players = {}
    for _, player in ipairs(Game.getPlayers()) do
        players[#players + 1] = { name = player:getName(), status = getStatus(player) }
    end
    return players
end

local function sendPanelData(player)
    if not hasAccess(player) then
        return false
    end
    sendPacket(player, "panelData", { players = buildPlayerList() })
    return true
end

-- ===================== TALKACTION /cmpanel =====================

local cmpanelTalk = TalkAction("/cmpanel")

function cmpanelTalk.onSay(player, words, param)
    if not hasAccess(player) then
        player:sendCancelMessage("Você não tem acesso a esse comando.")
        return false
    end

    sendPanelData(player)
    return false
end

cmpanelTalk:register()

-- ===================== LOGIN / LOGOUT =====================

local cmpanelLogin = CreatureEvent("CMPanelLogin")

function cmpanelLogin.onLogin(player)
    local pid = player:getId()
    lastPos[pid]      = player:getPosition()
    lastMove[pid]     = os.time()
    lastExp[pid]      = 0
    lastExpValue[pid] = player:getExperience()

    player:registerEvent("CMPanelThink")
    player:registerEvent("CMPanelOpcode")
    return true
end

cmpanelLogin:type("login")
cmpanelLogin:register()

local cmpanelLogout = CreatureEvent("CMPanelLogout")

function cmpanelLogout.onLogout(player)
    local pid = player:getId()
    lastPos[pid]      = nil
    lastMove[pid]     = nil
    lastExp[pid]      = nil
    lastExpValue[pid] = nil
    return true
end

cmpanelLogout:type("logout")
cmpanelLogout:register()

-- ===================== THINK (deteta idle + ganho de exp) =====================
-- (não usa CreatureEvent tipo "gainexperience" -- deu erro de compat nessa
-- engine -- entao o ganho de exp tambem eh detectado aqui, comparando o
-- experience atual com o do think anterior)

local cmpanelThink = CreatureEvent("CMPanelThink")

function cmpanelThink.onThink(player, interval)
    local pid = player:getId()
    local pos = player:getPosition()
    local last = lastPos[pid]

    if not last or last.x ~= pos.x or last.y ~= pos.y or last.z ~= pos.z then
        lastPos[pid]  = pos
        lastMove[pid] = os.time()
    end

    local exp = player:getExperience()
    local previousExp = lastExpValue[pid]
    if previousExp and exp > previousExp then
        lastExp[pid] = os.time()
    end
    lastExpValue[pid] = exp

    return true
end

cmpanelThink:type("think")
cmpanelThink:register()

-- ===================== EXTENDED OPCODE (refresh pedido pelo client) =====================

local cmpanelOpcode = CreatureEvent("CMPanelOpcode")

function cmpanelOpcode.onExtendedOpcode(player, opcode, buffer)
    if opcode ~= CMPANEL_OPCODE then
        return
    end

    local ok, packet = pcall(function() return json.decode(buffer) end)
    if not ok or not packet then
        return
    end

    if packet.action == "requestPanel" then
        sendPanelData(player)
    end
end

cmpanelOpcode:type("extendedopcode")
cmpanelOpcode:register()