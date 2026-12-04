function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    item:transform(28228)
    item:decay()
    
    -- Gera um número aleatório entre 2 e 5
    local itemCount = math.random(5, 7)

    -- Tenta adicionar os itens ao inventário do jogador
    local addedItem = player:addItem(5097, itemCount)
    
    -- Caso o inventário esteja cheio, os itens serão criados no chão
    if not addedItem then
        Game.createItem(5097, itemCount, toPosition)
    end
    
    return true
end
