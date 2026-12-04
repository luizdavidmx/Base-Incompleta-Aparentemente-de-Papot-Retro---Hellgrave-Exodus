function onSay(player, words, param)
    local flushed = 0
    for _, targetPlayer in ipairs(Game.getPlayers()) do
        local dummy = targetPlayer:getDummy()
        if dummy and dummy:isCreature() and dummy:isRemoved() then
            targetPlayer:setDummy(nil)
            flushed = flushed + 1
        end
    end

    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Flush concluído. Total de dummies corrigidos: " .. flushed)
    return false
end
