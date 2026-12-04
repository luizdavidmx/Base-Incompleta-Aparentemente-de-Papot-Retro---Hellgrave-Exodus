WAR_CASTLE_PODIUM = {}

WAR_CASTLE_PODIUM.categories = {
    damage = {
        pos = Position(32033, 31845, 6),
        direction = DIRECTION_SOUTH
    },
    healing = {
        pos = Position(32037, 31845, 6),
        direction = DIRECTION_SOUTH
    },
    frags = {
        pos = Position(32035, 31846, 6),
        direction = DIRECTION_SOUTH
    }
}

function WAR_CASTLE_PODIUM.removeDummy(pos)
    local tile = Tile(pos)
    if not tile then
        return
    end

    local creatures = tile:getCreatures()
    if not creatures or #creatures == 0 then
        return
    end

    for _, creature in ipairs(creatures) do
        creature:remove()
    end
end

function WAR_CASTLE_PODIUM.normalizeOutfit(outfit)
    if not outfit then
        return nil
    end

    return {
        lookType = outfit.lookType or outfit.looktype or 128,
        lookHead = outfit.lookHead or outfit.lookhead or 0,
        lookBody = outfit.lookBody or outfit.lookbody or 0,
        lookLegs = outfit.lookLegs or outfit.looklegs or 0,
        lookFeet = outfit.lookFeet or outfit.lookfeet or 0,
        lookAddons = outfit.lookAddons or outfit.lookaddons or 0,
        lookMount = outfit.lookMount or outfit.lookmount or 0
    }
end

function WAR_CASTLE_PODIUM.getPlayerOutfit(playerId)
    local player = Player(playerId)
    if player then
        return WAR_CASTLE_PODIUM.normalizeOutfit(player:getOutfit())
    end

    local query = db.storeQuery("SELECT looktype, lookhead, lookbody, looklegs, lookfeet, lookaddons FROM players WHERE id = " .. playerId .. " LIMIT 1")
    if not query then
        return nil
    end

    local outfit = {
        lookType = result.getNumber(query, "looktype"),
        lookHead = result.getNumber(query, "lookhead"),
        lookBody = result.getNumber(query, "lookbody"),
        lookLegs = result.getNumber(query, "looklegs"),
        lookFeet = result.getNumber(query, "lookfeet"),
        lookAddons = result.getNumber(query, "lookaddons")
    }

    result.free(query)
    return WAR_CASTLE_PODIUM.normalizeOutfit(outfit)
end

function WAR_CASTLE_PODIUM.createDummy(pos, direction, outfit, playerName)
    WAR_CASTLE_PODIUM.removeDummy(pos)

    local monster = Game.createMonster("Top", pos, false, true)
    if not monster then
        print(string.format("[WAR_CASTLE_PODIUM] failed to create dummy at %d, %d, %d", pos.x, pos.y, pos.z))
        return false
    end

    if playerName and monster.setName then
        monster:setName(playerName)
        monster:setNameDescription(playerName)
    end

    local monsterId = monster:getId()
    local normalizedOutfit = WAR_CASTLE_PODIUM.normalizeOutfit(outfit)

    addEvent(function(mid, dir, out)
        local m = Monster(mid)
        if not m then
            return
        end

        m:setDirection(dir or DIRECTION_SOUTH)

        if out then
            m:setOutfit(out)
        end
    end, 200, monsterId, direction, normalizedOutfit)

    return true
end

function WAR_CASTLE_PODIUM.spawnCategory(category, data)
    local conf = WAR_CASTLE_PODIUM.categories[category]
    if not conf then
        print("[WAR_CASTLE_PODIUM] missing config for category " .. category)
        return
    end

    if not data or not data.player_id or data.player_id <= 0 or not data.value or data.value <= 0 then
        WAR_CASTLE_PODIUM.removeDummy(conf.pos)
        return
    end

    local outfit = WAR_CASTLE_PODIUM.getPlayerOutfit(data.player_id)
    if not outfit then
        print(string.format("[WAR_CASTLE_PODIUM] outfit not found for category=%s player_id=%d", category, data.player_id))
        WAR_CASTLE_PODIUM.removeDummy(conf.pos)
        return
    end

    WAR_CASTLE_PODIUM.createDummy(conf.pos, conf.direction, outfit, data.player_name)
end

function WAR_CASTLE_PODIUM.saveCategory(category, topData, topValue)
    if not category then
        return
    end

    local playerId = 0
    local playerName = ""
    local value = 0

    if topData and topData.guid and topValue and topValue > 0 then
        playerId = topData.guid
        playerName = topData.name or ""
        value = topValue
    end

    db.query(string.format(
        "REPLACE INTO war_castle_podium (category, player_id, player_name, value) VALUES (%s, %d, %s, %d)",
        db.escapeString(category),
        playerId,
        db.escapeString(playerName),
        value
    ))
end

function WAR_CASTLE_PODIUM.saveFromEvent()
    local topFragger, topFraggerValue = WAR_CASTLE.getTopFragger()
    local topDamage, topDamageValue = WAR_CASTLE.getTopDamage()
    local topHealing, topHealingValue = WAR_CASTLE.getTopHealing()

    WAR_CASTLE_PODIUM.saveCategory("damage", topDamage, topDamageValue)
    WAR_CASTLE_PODIUM.saveCategory("healing", topHealing, topHealingValue)
    WAR_CASTLE_PODIUM.saveCategory("frags", topFragger, topFraggerValue)
end

function WAR_CASTLE_PODIUM.getSavedCategory(category)
    local query = db.storeQuery("SELECT player_id, player_name, value FROM war_castle_podium WHERE category = " .. db.escapeString(category) .. " LIMIT 1")
    if not query then
        return nil
    end

    local data = {
        player_id = result.getNumber(query, "player_id"),
        player_name = result.getString(query, "player_name"),
        value = result.getNumber(query, "value")
    }

    result.free(query)
    return data
end

function WAR_CASTLE_PODIUM.updateFromSaved()
    WAR_CASTLE_PODIUM.spawnCategory("damage", WAR_CASTLE_PODIUM.getSavedCategory("damage"))
    WAR_CASTLE_PODIUM.spawnCategory("healing", WAR_CASTLE_PODIUM.getSavedCategory("healing"))
    WAR_CASTLE_PODIUM.spawnCategory("frags", WAR_CASTLE_PODIUM.getSavedCategory("frags"))
end

function WAR_CASTLE_PODIUM.updateFromEvent()
    WAR_CASTLE_PODIUM.saveFromEvent()
    WAR_CASTLE_PODIUM.updateFromSaved()
end