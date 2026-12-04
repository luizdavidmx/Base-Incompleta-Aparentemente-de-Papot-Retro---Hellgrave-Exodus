local cooldownStorage = 55422
local cooldownTime = 0.4

function onUse(player, item, fromPosition, target, toPosition, isHotkey)

    -- Criar frasco vazio OU remover se !vial estiver ativo
    local function handleVial()
        if player:getStorageValue(17742) ~= 1 then
            -- cria o frasco vazio (ID 2006, subtype 0)
            player:addItem(2006, 0)
        end
        -- se storage = 1 → não cria nada (auto remove)
    end

    -- quando usa errado → derrama no chão
    local function spill()
        local pos = toPosition
        if pos.x == CONTAINER_POSITION then
            pos = player:getPosition()
        end

        local pool = Game.createItem(2016, 7, pos)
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
    -- 3) USOU EM SI MESMO → CURA MANA
    -----------------------------------------------------------

    -- cooldown
    local currentTime = math.floor(os.mtime() / 1000)
    local lastUse = player:getStorageValue(cooldownStorage)
    if lastUse ~= -1 and currentTime - lastUse < cooldownTime then
        player:sendCancelMessage("You need to wait a bit before drinking another mana fluid.")
        return true
    end
    player:setStorageValue(cooldownStorage, currentTime)

    -- mana
    local manaGain = math.random(45, 75)
    local currentMana = player:getMana()
    player:addMana(manaGain)

    if player:getMana() > currentMana + manaGain then
        player:setMana(currentMana + manaGain)
    end

    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
    player:say("Aaaah...", TALKTYPE_SAY)

    if not isPlayerInEventZone(player) then
        item:remove(1)
        handleVial()
    end

    return true
end