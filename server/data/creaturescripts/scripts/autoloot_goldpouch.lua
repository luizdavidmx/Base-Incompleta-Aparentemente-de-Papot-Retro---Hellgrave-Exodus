local pouchItemId = 28165 -- ID da Gold Pouch
local allowedCoins = {
    [2148] = true,   -- Gold Coin
    [2152] = true,   -- Platinum Coin
    [2160] = true,   -- Crystal Coin
}

-- função auxiliar: retorna o container gold pouch do jogador (se tiver)
local function getPlayerGoldPouch(player)
    return player:getItemById(pouchItemId, true)
end

-- escaneia container do corpo (reutiliza estrutura do seu scanContainer)
local function scanContainerForGold(cid, position, virtualContainer)
    local player = Player(cid)
    if not player then
        return
    end

    local pouch = getPlayerGoldPouch(player)
    if not pouch then
        return -- sem gold pouch, loot normal
    end

    local corpse = virtualContainer or Tile(position):getTopDownItem()
    if not corpse or not corpse:isContainer() then
        return
    end

    if (virtualContainer or (corpse:getType():isCorpse() and corpse:getAttribute(ITEM_ATTRIBUTE_CORPSEOWNER) == cid)) then
        for a = corpse:getSize() - 1, 0, -1 do
            local item = corpse:getItem(a)
            if item then
                if not item:isContainer() then
                    -- Verifica se o item é uma das moedas
                    if allowedCoins[item:getId()] then
                        local count = item:getCount()
                        -- tenta mover diretamente pra pouch
                        if item:moveTo(pouch, true) then
                            player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE,
                                string.format("Looted %d %s directly to your gold pouch.", count, item:getName()))
                        else
                            -- fallback (caso moveTo falhe em alguma distro)
                            pouch:addItem(item:getId(), count)
                            item:remove()
                            player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE,
                                string.format("Looted %d %s directly to your gold pouch.", count, item:getName()))


                        end
                    end
                else
                    -- se for container dentro do corpo (bags, etc.), varre recursivamente
                    scanContainerForGold(cid, 0, item)
                end
            end
        end
    end
end

function onKill(player, target)
    if not target:isMonster() then
        return true
    end
    -- delay maior pra garantir que o corpse exista
    addEvent(scanContainerForGold, 300, player:getId(), target:getPosition())
    return true
end
