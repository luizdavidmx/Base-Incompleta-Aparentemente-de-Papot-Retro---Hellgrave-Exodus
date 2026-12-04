function onSay(player, words, param)
    local count = 0

    for _, target in ipairs(Game.getPlayers()) do
        db.query("DELETE FROM players_online WHERE player_id = " .. target:getGuid())
        db.query("INSERT INTO players_online (player_id) VALUES (" .. target:getGuid() .. ")")
        count = count + 1
    end

    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Players sincronizados: " .. count)
    return false
end