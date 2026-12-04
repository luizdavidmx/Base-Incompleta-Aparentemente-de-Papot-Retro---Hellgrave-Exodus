function onLogout(cid)
    local player = Player(cid)
    if not player then
        return true
    end

    HuntedSystem.broadcastStatus(player:getName(), 0)
    return true
end