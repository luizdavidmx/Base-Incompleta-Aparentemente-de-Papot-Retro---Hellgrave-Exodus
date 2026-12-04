local cooldownStorage = 55423
local cooldownTime = 0.4 -- 400ms

function onUse(player, item, fromPosition, target, toPosition, isHotkey)

    -- Criar frasco vazio OU remover se !vial estiver ativo
    local function handleVial()
        if player:getStorageValue(17742) ~= 1 then
            -- cria frasco vazio (ID 2006 subtype 0)
            player:addItem(2006, 0)
        end
        -- se storage = 1 → não cria nada (remove automaticamente)
    end

    -- Quando usa errado → derrama no chão
    local function spill()
        local pos = toPosition
        if pos.x == CONTAINER_POSITION then
            pos = player:getPosition()
        end

        -- 💥 LIFE FLUID → POOÇA VERMELHA (type 10)
        local pool = Game.createItem(2016, 10, pos)
        if pool then
            pool:decay()
        end

        if not isPlayerInEventZone(player) then
            item:remove(1)
            handleVial()
        end
        return true
    end

    -----------------------------------------------------------
    -- 1) USOU EM OUTRO PLAYER → CAI NO CHÃO
    -----------------------------------------------------------
    if target:isPlayer() and target.uid ~= player.uid then
        return spill()
    end

    -----------------------------------------------------------
    -- 2) USOU EM MONSTRO / NPC / TILE → CAI NO CHÃO
    -----------------------------------------------------------
    if not target:isPlayer() then
        return spill()
    end

    -----------------------------------------------------------
    -- 3) USOU EM SI MESMO → CURA HP
    -----------------------------------------------------------

    -- cooldown
    local currentTime = math.floor(os.mtime() / 1000)
    local lastUse = player:getStorageValue(cooldownStorage)

    if lastUse ~= -1 and currentTime - lastUse < cooldownTime then
        player:sendCancelMessage("You need to wait a bit before drinking another life fluid.")
        return true
    end
    player:setStorageValue(cooldownStorage, currentTime)

    -- cura HP
    local healthGain = math.random(50, 80)
    local currentHealth = player:getHealth()
    player:addHealth(healthGain)

    if player:getHealth() > currentHealth + healthGain then
        player:setHealth(currentHealth + healthGain)
    end

    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
    player:say("Aaaah...", TALKTYPE_SAY)

    if not isPlayerInEventZone(player) then
        item:remove(1)
        handleVial()
    end

    return true
end