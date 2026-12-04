local function getGuildIdSafe(player)
    if not player then
        return 0
    end

    if player.getGuildId then
        return player:getGuildId()
    end

    if player.getGuild then
        local guild = player:getGuild()
        if guild and guild.getId then
            return guild:getId()
        end
    end

    return 0
end

local function getPartySafe(player)
    if not player or not player.getParty then
        return nil
    end

    return player:getParty()
end

local function isSameGuild(player1, player2)
    local guild1 = getGuildIdSafe(player1)
    local guild2 = getGuildIdSafe(player2)

    return guild1 ~= 0 and guild1 == guild2
end

local function isSameParty(player1, player2)
    local party1 = getPartySafe(player1)
    local party2 = getPartySafe(player2)

    return party1 ~= nil and party1 == party2
end

local function isSameIp(player1, player2)
    if not player1 or not player2 or not player1.getIp or not player2.getIp then
        return false
    end

    local ip1 = player1:getIp()
    local ip2 = player2:getIp()

    return ip1 ~= 0 and ip1 == ip2
end

function onKill(cid, target, lastHit)
    local killer = cid
    if type(cid) ~= "userdata" then
        killer = Player(cid)
    end

    local victim = target
    if type(target) ~= "userdata" then
        victim = Player(target)
    end

    if not killer or not victim then
        return true
    end

    if not killer:isPlayer() or not victim:isPlayer() then
        return true
    end

    if lastHit ~= nil and lastHit == false then
        return true
    end

    if killer:getGuid() == victim:getGuid() then
        return true
    end

    if killer:getAccountId() == victim:getAccountId() then
        return true
    end

    if isSameGuild(killer, victim) then
        return true
    end

    if isSameParty(killer, victim) then
        return true
    end

    if isSameIp(killer, victim) then
        return true
    end

    local minimumLevel = math.floor(victim:getLevel() / 2)
    if killer:getLevel() < minimumLevel then
        return true
    end

    HuntedSystem.claim(killer, victim)

    return true
end