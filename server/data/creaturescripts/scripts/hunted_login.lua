function onLogin(cid)
    local player = Player(cid)
    if not player then
        return true
    end

    player:registerEvent("HuntedKill")

    HuntedSystem.sendFullList(player)
    HuntedSystem.broadcastStatus(player:getName(), 1)
    return true
end