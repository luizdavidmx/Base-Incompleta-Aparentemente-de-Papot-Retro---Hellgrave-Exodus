PODIUM = {}

PODIUM.excludedPlayerIds = {160, 161, 162, 163}

PODIUM.categories = {
    level = {
        pos = Position(32011, 31867, 6),
        direction = DIRECTION_SOUTH
    },
    magic = {
        pos = Position(32011, 31864, 6),
        direction = DIRECTION_SOUTH
    },
    club = {
        pos = Position(32011, 31861, 6),
        direction = DIRECTION_SOUTH
    },
    sword = {
        pos = Position(32019, 31867, 6),
        direction = DIRECTION_SOUTH
    },
    axe = {
        pos = Position(32019, 31864, 6),
        direction = DIRECTION_SOUTH
    },
    distance = {
        pos = Position(32019, 31861, 6),
        direction = DIRECTION_SOUTH
    },
    fist = {
        pos = Position(32008, 31864, 6),
        direction = DIRECTION_SOUTH
    },
    frags = {
        pos = Position(32009, 31842, 6),
        direction = DIRECTION_SOUTH
    }
}

function PODIUM.getExcludedIdsSql()
    return table.concat(PODIUM.excludedPlayerIds, ",")
end

function PODIUM.removeDummy(pos)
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

function PODIUM.normalizeOutfit(outfit)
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

function PODIUM.getPlayerOutfit(playerId)
    local player = Player(playerId)
    if player then
        return PODIUM.normalizeOutfit(player:getOutfit())
    end

    local query = db.storeQuery(
        "SELECT looktype, lookhead, lookbody, looklegs, lookfeet, lookaddons FROM players WHERE id = " ..
        playerId .. " LIMIT 1"
    )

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
    return PODIUM.normalizeOutfit(outfit)
end

function PODIUM.getTopPlayer(orderBy)
    local query = db.storeQuery(string.format([[
        SELECT id, name
        FROM players
        WHERE group_id < 3
        AND id NOT IN (%s)
        ORDER BY %s
        LIMIT 1
    ]], PODIUM.getExcludedIdsSql(), orderBy))

    if not query then
        return nil
    end

    local data = {
        id = result.getNumber(query, "id"),
        name = result.getString(query, "name")
    }

    result.free(query)
    return data
end

function PODIUM.getTopLevel()
    return PODIUM.getTopPlayer("level DESC, experience DESC, name ASC")
end

function PODIUM.getTopMagic()
    return PODIUM.getTopPlayer("maglevel DESC, manaspent DESC, name ASC")
end

function PODIUM.getTopClub()
    return PODIUM.getTopPlayer("skill_club DESC, skill_club_tries DESC, name ASC")
end

function PODIUM.getTopSword()
    return PODIUM.getTopPlayer("skill_sword DESC, skill_sword_tries DESC, name ASC")
end

function PODIUM.getTopAxe()
    return PODIUM.getTopPlayer("skill_axe DESC, skill_axe_tries DESC, name ASC")
end

function PODIUM.getTopDistance()
    return PODIUM.getTopPlayer("skill_dist DESC, skill_dist_tries DESC, name ASC")
end

function PODIUM.getTopFist()
    return PODIUM.getTopPlayer("skill_fist DESC, skill_fist_tries DESC, name ASC")
end

function PODIUM.getTopFrags()
    local query = db.storeQuery(string.format([[
        SELECT p.id, p.name, t.frags
        FROM players p
        INNER JOIN (
            SELECT killed_by, COUNT(killed_by) AS frags
            FROM player_deaths
            WHERE is_player = 1
            GROUP BY killed_by
        ) t ON t.killed_by = p.name
        WHERE p.group_id < 3
        AND p.id NOT IN (%s)
        ORDER BY t.frags DESC, p.name ASC
        LIMIT 1
    ]], PODIUM.getExcludedIdsSql()))

    if not query then
        return nil
    end

    local data = {
        id = result.getNumber(query, "id"),
        name = result.getString(query, "name"),
        frags = result.getNumber(query, "frags")
    }

    result.free(query)
    return data
end

function PODIUM.createDummy(pos, direction, outfit, playerName)
    PODIUM.removeDummy(pos)

    local monster = Game.createMonster("Top", pos, false, true)
    if not monster then
        print(string.format("[PODIUM] failed to create dummy at %d, %d, %d", pos.x, pos.y, pos.z))
        return false
    end

    if playerName and monster.setName then
        monster:setName(playerName)
        monster:setNameDescription(playerName)
    end

    local monsterId = monster:getId()
    local normalizedOutfit = PODIUM.normalizeOutfit(outfit)

    addEvent(function(mid, dir, out)
        local m = Monster(mid)
        if not m then
            print("[PODIUM] monster no longer exists before outfit apply")
            return
        end

        m:setDirection(dir or DIRECTION_SOUTH)

        if out then
            m:setOutfit(out)
        end
    end, 200, monsterId, direction, normalizedOutfit)

    return true
end

function PODIUM.spawnCategory(category, topData)
    local conf = PODIUM.categories[category]
    if not conf then
        print("[PODIUM] missing config for category " .. category)
        return
    end

    if not topData or not topData.id then
        print("[PODIUM] no player found for category " .. category)
        PODIUM.removeDummy(conf.pos)
        return
    end

    local outfit = PODIUM.getPlayerOutfit(topData.id)
    if not outfit then
        print("[PODIUM] could not load outfit from player id " .. topData.id .. " for category " .. category)
        PODIUM.removeDummy(conf.pos)
        return
    end

    if topData.frags then
        print(string.format(
            "[PODIUM] category=%s player=%s id=%d frags=%d",
            category,
            topData.name,
            topData.id,
            topData.frags
        ))
    else
        print(string.format(
            "[PODIUM] category=%s player=%s id=%d",
            category,
            topData.name,
            topData.id
        ))
    end

    PODIUM.createDummy(conf.pos, conf.direction, outfit, topData.name)
end

function PODIUM.update()
    PODIUM.spawnCategory("level", PODIUM.getTopLevel())
    PODIUM.spawnCategory("magic", PODIUM.getTopMagic())
    PODIUM.spawnCategory("club", PODIUM.getTopClub())
    PODIUM.spawnCategory("sword", PODIUM.getTopSword())
    PODIUM.spawnCategory("axe", PODIUM.getTopAxe())
    PODIUM.spawnCategory("distance", PODIUM.getTopDistance())
    PODIUM.spawnCategory("fist", PODIUM.getTopFist())
    PODIUM.spawnCategory("frags", PODIUM.getTopFrags())
end