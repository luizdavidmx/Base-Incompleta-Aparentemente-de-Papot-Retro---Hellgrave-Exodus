-- Sistema de Atalho (Shortcut Lever) - actionid 8818
-- Storage: 8818 (mesmo valor de Storages.ShortcutLevers em 051-storages.lua,
-- usado direto pois a interface de Actions não carrega essa lib)
--
-- Regra: o player só ganha acesso permanente a este atalho se usar a porta
-- estando em uma das duas posições abaixo. Depois disso, pode usar a porta
-- de qualquer lugar.

local shortcutPositions = {
    Position(32824, 32331, 11),
    Position(32824, 32332, 11)
}

-- ids da porta fechada e aberta
local DOOR_CLOSED_ID = 5132
local DOOR_OPEN_ID = 5133

-- A interface de Actions não carrega data/lib/miscellaneous/051-storages.lua,
-- então a tabela global "Storages" não existe aqui. Usamos o valor direto.
local STORAGE_SHORTCUT_LEVERS = 8818

local function isAtShortcutPosition(position)
    for _, pos in ipairs(shortcutPositions) do
        if position.x == pos.x and position.y == pos.y and position.z == pos.z then
            return true
        end
    end
    return false
end

function onUse(cid, item, fromPosition, itemEx, toPosition)
    local player = Player(cid)
    if not player then
        return true
    end

    -- Ainda não tem o atalho liberado
    if player:getStorageValue(STORAGE_SHORTCUT_LEVERS) ~= 1 then
        if not isAtShortcutPosition(player:getPosition()) then
            player:sendCancelMessage("Voce precisa estar do outro lado pra abrir a porta.")
            return true
        end

        player:setStorageValue(STORAGE_SHORTCUT_LEVERS, 1)
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "Atalho liberado! Agora voce pode usar esta porta de qualquer lado.")
    end

    -- Abre/fecha a porta normalmente
    if item.itemid == DOOR_CLOSED_ID then
        item:transform(DOOR_OPEN_ID)
    elseif item.itemid == DOOR_OPEN_ID then
        item:transform(DOOR_CLOSED_ID)
    end

    return true
end