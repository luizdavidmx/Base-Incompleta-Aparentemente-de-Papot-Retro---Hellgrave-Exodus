local action = Action()

function action.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    -- Precisa usar em item
    if not target or not target:isItem() then
        player:sendCancelMessage("Use this on an item.")
        return true
    end

    -- Não permitir sobrescrever raridade
    if target:getRarity() ~= ITEM_RARITY_NONE then
        player:sendCancelMessage("This item already has a rarity.")
        return true
    end

    -- Aplica raridade COMMON
    local success = target:setRarity(ITEM_RARITY_COMMON)
    if not success then
        player:sendCancelMessage("This item cannot receive rarity.")
        return true
    end

    player:sendTextMessage(
        MESSAGE_STATUS_SMALL,
        "The item is now |COMMON|."
    )

    -- Consome o orb
    item:remove(1)
    return true
end

action:id(2178)
action:register()
