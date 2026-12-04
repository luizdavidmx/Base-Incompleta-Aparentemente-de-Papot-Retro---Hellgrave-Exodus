function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if onUseMachete(player, item, fromPosition, target, toPosition, isHotkey) then return true end
    if onUseRope(player, item, fromPosition, target, toPosition, isHotkey) then return true end
    if onUseShovel(player, item, fromPosition, target, toPosition, isHotkey) then return true end
    if onUsePick(player, item, fromPosition, target, toPosition, isHotkey) then return true end
    if onUseCrowbar(player, item, fromPosition, target, toPosition, isHotkey) then return true end
    if onUseSpoon(player, item, fromPosition, target, toPosition, isHotkey) then return true end
    if onUseScythe(player, item, fromPosition, target, toPosition, isHotkey) then return true end
    if onUseKitchenKnife(player, item, fromPosition, target, toPosition, isHotkey) then return true end
    return false -- Nenhuma ação foi executada
end
