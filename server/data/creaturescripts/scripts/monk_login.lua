function onLogin(player)
    player:registerEvent("MonkOpcode")

    addEvent(function(playerId)
        local player = Player(playerId)
        if not player then
            return
        end

        if MonkSystem then
            MonkSystem.sync(player)
        end
    end, 1000, player:getId())

    return true
end