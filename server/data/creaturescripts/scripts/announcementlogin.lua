function onLogin(player)
    addEvent(function(playerId)
        local player = Player(playerId)
        if not player then
            return
        end

        AnnouncementSystem.sendPatchNotes(player)
    end, 1000, player:getId())

    return true
end