local TOOL_COOLDOWN = 1 -- segundos
local STORAGE_TOOL_CD = 679853 -- escolha um storage único

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local lastUse = player:getStorageValue(STORAGE_TOOL_CD)
    local now = os.time()

    -- se ainda está no cooldown
    if lastUse ~= -1 and now - lastUse < TOOL_COOLDOWN then
        player:sendCancelMessage("Your tool is cooling down.")
        return true
    end

    -- salva o novo timestamp de uso
    player:setStorageValue(STORAGE_TOOL_CD, now)

    -- sua lógica original
    if math.random(100) > 5 then
        return onUseRope(player, item, fromPosition, target, toPosition, isHotkey)
        or onUseShovel(player, item, fromPosition, target, toPosition, isHotkey)
        or onUsePick(player, item, fromPosition, target, toPosition, isHotkey)
        or onUseMachete(player, item, fromPosition, target, toPosition, isHotkey)
        or onUseCrowbar(player, item, fromPosition, target, toPosition, isHotkey)
        or onUseScythe(player, item, fromPosition, target, toPosition, isHotkey)
        or onUseKitchenKnife(player, item, fromPosition, target, toPosition, isHotkey)
    else
        player:say("Oh no! Your tool is jammed and can't be used for a minute.", TALKTYPE_MONSTER_SAY)
        item:transform(item.itemid + 1)
        item:decay()
    end

    return true
end
