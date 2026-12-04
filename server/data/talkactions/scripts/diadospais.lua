local statueRewardStorage = 442182
local statueItemId = 28927

local function ipToString(ip)
    return string.format('%d.%d.%d.%d',
        bit.band(ip, 0xFF),
        bit.band(bit.rshift(ip, 8), 0xFF),
        bit.band(bit.rshift(ip, 16), 0xFF),
        bit.band(bit.rshift(ip, 24), 0xFF)
    )
end

-- procura uma tile livre ao redor do player, dentro da mesma casa
local function findFreeHouseTile(centerPos, houseId)
    local directions = {
        {x = 0, y = -1}, {x = 1, y = -1}, {x = 1, y = 0}, {x = 1, y = 1},
        {x = 0, y = 1}, {x = -1, y = 1}, {x = -1, y = 0}, {x = -1, y = -1}
    }

    for _, dir in ipairs(directions) do
        local pos = Position(centerPos.x + dir.x, centerPos.y + dir.y, centerPos.z)
        local tile = Tile(pos)
        if tile and tile:getGround() then
            local house = tile:getHouse()
            if house and house:getId() == houseId then
                if not tile:hasFlag(TILESTATE_BLOCKSOLID) then
                    local creatures = tile:getCreatures()
                    if not creatures or #creatures == 0 then
                        return pos
                    end
                end
            end
        end
    end

    return nil
end

function onSay(player, words, param)
    local playerGuid = player:getGuid()

    if player:getStorageValue(statueRewardStorage) == 1 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Esse personagem ja resgatou a recompensa.")
        return false
    end

    local tile = player:getTile()
    local house = tile and tile:getHouse()
    if not house then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Voce precisa estar dentro de uma casa para usar esse comando.")
        return false
    end

    local ip = player:getIp()
    if not ip or ip == 0 then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Nao foi possivel validar seu IP. Tente novamente.")
        return false
    end

    local ipCheck = db.storeQuery("SELECT `ip` FROM `statue_reward_claims` WHERE `ip` = " .. ip .. " LIMIT 1")
    if ipCheck then
        result.free(ipCheck)
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Esse IP ja resgatou a recompensa.")
        return false
    end

    local freePos = findFreeHouseTile(player:getPosition(), house:getId())
    if not freePos then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Nao ha espaco livre ao seu redor dentro da casa. Libere espaco e tente novamente.")
        return false
    end

    local item = Game.createItem(statueItemId, 1, freePos)
    if not item then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Erro ao criar a recompensa.")
        return false
    end

    db.query("INSERT INTO `statue_reward_claims` (`ip`, `ip_string`, `player_id`, `player_name`, `time`) VALUES (" ..
        ip .. ", " .. db.escapeString(ipToString(ip)) .. ", " .. playerGuid .. ", " ..
        db.escapeString(player:getName()) .. ", " .. os.time() .. ")")

    player:setStorageValue(statueRewardStorage, 1)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Voce recebeu sua recompensa! A estatua foi colocada ao seu redor.")

    return false
end