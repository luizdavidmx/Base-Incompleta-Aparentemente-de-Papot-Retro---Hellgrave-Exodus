-- talkactions/scripts/setactionid.lua
-- Uso: /setaid <actionid>
-- Seta o ActionId no item mais no topo da pilha visual da tile a frente do GM
-- (pega o ultimo "thing" que nao seja creature, entao pega o item de cima independente
-- de ser down item, top item ou ground).

function onSay(player, words, param)
    if param == "" then
        player:sendCancelMessage("Uso: /setaid <actionid>. Ex: /setaid 61521")
        return false
    end

    local aid = tonumber(param)
    if not aid or aid < 0 or aid > 65535 then
        player:sendCancelMessage("ActionID invalido. Use um numero entre 0 e 65535.")
        return false
    end

    local position = player:getPosition()
    position:getNextPosition(player:getDirection())

    local tile = Tile(position)
    if not tile then
        player:sendCancelMessage("Nao ha tile na sua frente.")
        return false
    end

    -- percorre a pilha de cima pra baixo e pega o primeiro item (ignora creature)
    local item = nil
    for i = tile:getThingCount() - 1, 0, -1 do
        local thing = tile:getThing(i)
        if thing and thing:isItem() then
            item = thing
            break
        end
    end

    if not item then
        player:sendCancelMessage("Nenhum item encontrado na sua frente.")
        return false
    end

    item:setAttribute(ITEM_ATTRIBUTE_ACTIONID, aid)

    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, string.format(
        "ActionID %d definido no item '%s' (itemid %d) na posicao %d, %d, %d.",
        aid, item:getName(), item:getId(), position.x, position.y, position.z
    ))

    return false
end