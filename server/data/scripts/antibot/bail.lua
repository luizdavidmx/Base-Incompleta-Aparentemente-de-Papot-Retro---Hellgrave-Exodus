local bail = Action()

-- =========================================================
-- STORAGES DO SISTEMA
-- =========================================================

local storage = {
    prisonEnd      = 5605857, -- storage da prisão
    captchaFails   = 900003,  -- warnings/falhas do antibot
    captchaPos     = 900101,  -- posição correta do captcha
    captchaToken   = 900102,  -- token do captcha
    captchaTime    = 900103,  -- tempo do captcha
    lastXP         = 900100,  -- última XP salva pelo antibot

    -- Storage exclusivo da chave de fiança.
    -- Guarda o timestamp de quando a chave poderá ser usada de verdade.
    bailCooldown   = 5605858
}

-- =========================================================
-- CONFIG
-- =========================================================

-- Tempo obrigatório preso antes de poder usar a fiança.
local BAIL_WAIT_TIME = 24 * 60 * 60 -- 6 horas em segundos

-- Se por algum motivo não conseguir pegar a hometown,
-- o player vai para essa posição reserva.
local FALLBACK_TEMPLE_POSITION = Position(32369, 32241, 7)

-- Efeito ao sair da prisão.
local TELEPORT_EFFECT = CONST_ME_TELEPORT

-- =========================================================
-- FUNÇÕES
-- =========================================================

local function formatRemainingTime(seconds)
    if seconds <= 0 then
        return "0 seconds"
    end

    local hours = math.floor(seconds / 3600)
    seconds = seconds % 3600

    local minutes = math.floor(seconds / 60)
    seconds = seconds % 60

    local parts = {}

    if hours > 0 then
        table.insert(parts, hours .. " hour" .. (hours > 1 and "s" or ""))
    end

    if minutes > 0 then
        table.insert(parts, minutes .. " minute" .. (minutes > 1 and "s" or ""))
    end

    if seconds > 0 and hours == 0 then
        table.insert(parts, seconds .. " second" .. (seconds > 1 and "s" or ""))
    end

    return table.concat(parts, " and ")
end

local function clearAntiBotData(player)
    -- Libera prisão
    player:setStorageValue(storage.prisonEnd, 0)

    -- Reseta warnings
    player:setStorageValue(storage.captchaFails, 0)

    -- Limpa captcha ativo
    player:setStorageValue(storage.captchaPos, -1)
    player:setStorageValue(storage.captchaToken, -1)
    player:setStorageValue(storage.captchaTime, -1)

    -- Reseta referência de XP.
    -- Isso evita que o sistema compare a XP antiga e mande captcha logo depois.
    player:setStorageValue(storage.lastXP, -1)

    -- Limpa cooldown da fiança depois que usar com sucesso.
    player:setStorageValue(storage.bailCooldown, -1)
end

local function getPlayerTemplePosition(player)
    local town = player:getTown()

    if town then
        local templePosition = town:getTemplePosition()

        if templePosition then
            return templePosition
        end
    end

    return FALLBACK_TEMPLE_POSITION
end

local function startBailCooldown(player)
    local unlockTime = os.time() + BAIL_WAIT_TIME

    player:setStorageValue(storage.bailCooldown, unlockTime)

    player:sendTextMessage(
        MESSAGE_INFO_DESCR,
        "You have requested bail. You must stay in prison for 24 hours before this key can be used. The key was not consumed."
    )
end

local function canUseBail(player)
    local bailUnlockTime = player:getStorageValue(storage.bailCooldown)

    -- Nunca iniciou o cooldown
    if bailUnlockTime == -1 or bailUnlockTime == 0 then
        startBailCooldown(player)
        return false
    end

    local now = os.time()

    -- Cooldown ainda ativo
    if now < bailUnlockTime then
        local remaining = bailUnlockTime - now

        player:sendTextMessage(
            MESSAGE_INFO_DESCR,
            "You cannot use the bail key yet. Remaining time: " .. formatRemainingTime(remaining) .. "."
        )

        return false
    end

    -- Já passou o tempo
    return true
end

function bail.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if not player then
        return false
    end

    -- Primeira vez usando: inicia cooldown e NÃO remove a chave.
    -- Tentativas antes das 6h também NÃO removem a chave.
    if not canUseBail(player) then
        return true
    end

    -- Passaram as 6h, agora pode usar a fiança de verdade.
    clearAntiBotData(player)

    local templePosition = getPlayerTemplePosition(player)

    player:getPosition():sendMagicEffect(TELEPORT_EFFECT)
    player:teleportTo(templePosition)
    player:getPosition():sendMagicEffect(TELEPORT_EFFECT)

    item:remove(1)

    player:sendTextMessage(
        MESSAGE_INFO_DESCR,
        "You paid the bail and now you are free. You have been teleported to your hometown temple."
    )

    return true
end

bail:id(28335) -- item da store
bail:register()