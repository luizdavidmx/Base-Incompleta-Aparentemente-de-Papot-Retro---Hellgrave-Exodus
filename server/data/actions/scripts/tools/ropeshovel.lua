function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if onUseRope(player, item, fromPosition, target, toPosition, isHotkey) then return true end
    if onUseShovel(player, item, fromPosition, target, toPosition, isHotkey) then return true end
    return false -- Nenhuma ação foi executada
end
