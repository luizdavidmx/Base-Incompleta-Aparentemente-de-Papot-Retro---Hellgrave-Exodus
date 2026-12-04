local FRAGMENT_ID = 28192  -- ID do fragmento
local GEM_ID = 28057       -- ID da gema
local REQUIRED_AMOUNT = 100 -- Quantidade necessária de fragmentos

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    -- Verifica se o jogador tem 100 fragmentos na backpack
    if player:getItemCount(FRAGMENT_ID) < REQUIRED_AMOUNT then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "You need at least 100 gems to create 1 Roulette Ticket.")
        return true
    end

    -- Remove os 100 fragmentos
    player:removeItem(FRAGMENT_ID, REQUIRED_AMOUNT)

    -- Adiciona 1 gema na backpack do jogador
    player:addItem(GEM_ID, 1)

    -- Mensagem de sucesso
    player:sendTextMessage(MESSAGE_INFO_DESCR, "You have successfully combined 100 gems into 1 Roulette Ticket!")

    -- Efeito visual na posição do jogador
    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)

    return true
end
