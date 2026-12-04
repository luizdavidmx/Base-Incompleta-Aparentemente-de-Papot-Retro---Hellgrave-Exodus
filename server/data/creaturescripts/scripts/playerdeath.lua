local deathListEnabled = true
local maxDeathRecords = 5

-- Remove dummy
local function removeDummy(player)
    local dummy = player:getDummy()
    if dummy and dummy:isCreature() and not dummy:isRemoved() then
        dummy:remove()
    end
    player:setDummy(nil)
end

function onDeath(player, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
    local playerId = player:getId()
    local playerGuid = player:getGuid()
    local timeNow = os.time()

    -- Remove dummy
    removeDummy(player)

    if nextUseStaminaTime[playerId] then
        nextUseStaminaTime[playerId] = nil
    end

    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You are dead.")
    if not deathListEnabled then
        return
    end

    -- Killer principal
    local byPlayer = 0
    local killerName = "field item"
    if killer then
        if killer:isPlayer() then
            byPlayer = 1
        else
            local master = killer:getMaster()
            if master and master ~= killer and master:isPlayer() then
                killer = master
                byPlayer = 1
            end
        end
        killerName = killer:getName()
    end

    -- Most damage killer
    local byPlayerMostDamage = 0
    local mostDamageName = "field item"
    if mostDamageKiller then
        if mostDamageKiller:isPlayer() then
            byPlayerMostDamage = 1
        else
            local master = mostDamageKiller:getMaster()
            if master and master ~= mostDamageKiller and master:isPlayer() then
                mostDamageKiller = master
                byPlayerMostDamage = 1
            end
        end
        mostDamageName = mostDamageKiller:getName()
    end

    -- Gravar a morte no banco
    db.query(string.format(
        "INSERT INTO `player_deaths` (`player_id`, `time`, `level`, `killed_by`, `is_player`, `mostdamage_by`, `mostdamage_is_player`, `unjustified`, `mostdamage_unjustified`) VALUES (%d, %d, %d, %s, %d, %s, %d, %d, %d)",
        playerGuid,
        timeNow,
        player:getLevel(),
        db.escapeString(killerName),
        byPlayer,
        db.escapeString(mostDamageName),
        byPlayerMostDamage,
        lastHitUnjustified and 1 or 0,
        mostDamageUnjustified and 1 or 0
    ))

    -- Se morreu para player, registrar kill
    if byPlayer == 1 then
        local killerGuid = killer:getGuid()

        -- Verificar se foi em guerra
        local isWar = isInWar(killer:getId(), player:getId())

        -- Unjustified Open PvP is persisted in C++ with participation %.
        -- Lua only records justified/war kills so the panel is not doubled.
        if not lastHitUnjustified then
            db.asyncQuery(string.format(
                "INSERT INTO `player_killers` (`player_id`, `kill_id`, `date`, `unjustified`, `war`, `percent`) VALUES (%d, %d, %d, %d, %d, 0)",
                killerGuid,
                playerGuid,
                timeNow,
                0,
                isWar and 1 or 0
            ))
        end

        -- Contador de frags para !frags (ignora mortes de war)
        if lastHitUnjustified and not isWar then
            local currentKills = killer:getStorageValue(10010)
            if currentKills == -1 then currentKills = 0 end
            killer:setStorageValue(10010, currentKills + 1)
        end

        if byPlayerMostDamage == 1 and mostDamageUnjustified and mostDamageKiller ~= killer and not isWar then
            local currentKills = mostDamageKiller:getStorageValue(10010)
            if currentKills == -1 then currentKills = 0 end
            mostDamageKiller:setStorageValue(10010, currentKills + 1)
        end
    end

    -- Limpar excesso de registros de mortes
    local deathRecords = 0
    local resultId = db.storeQuery("SELECT `id` FROM `player_deaths` WHERE `player_id` = " .. playerGuid)
    while resultId do
        deathRecords = deathRecords + 1
        resultId = result.next(resultId)
    end
    if resultId then
        result.free(resultId)
    end

    local excess = deathRecords - maxDeathRecords
    if excess > 0 then
        db.asyncQuery("DELETE FROM `player_deaths` WHERE `player_id` = " .. playerGuid .. " ORDER BY `time` ASC LIMIT " .. excess)
    end

    -- Descrição do corpo
    local corpseDescription = player:getName() .. " was killed by " .. (killer and killerName or "unknown force")
    if mostDamageKiller and killer and mostDamageKiller:getName() ~= killer:getName() then
        corpseDescription = corpseDescription .. " and (most damage) by " .. mostDamageName
    end
    corpseDescription = corpseDescription .. "."

    if corpse and corpse.setDescription then
        corpse:setDescription(corpseDescription)
    end

    -- Registrar kills de guild war
    if byPlayer == 1 then
        local targetGuild = player:getGuild()
        targetGuild = targetGuild and targetGuild:getId() or 0
        if targetGuild ~= 0 then
            local killerGuild = killer:getGuild()
            killerGuild = killerGuild and killerGuild:getId() or 0
            if killerGuild ~= 0 and targetGuild ~= killerGuild and isInWar(playerId, killer:getId()) then
                local warId = false
                local warResultId = db.storeQuery("SELECT `id` FROM `guild_wars` WHERE `status` = 1 AND ((`guild1` = " .. killerGuild .. " AND `guild2` = " .. targetGuild .. ") OR (`guild1` = " .. targetGuild .. " AND `guild2` = " .. killerGuild .. "))")
                if warResultId then
                    warId = result.getNumber(warResultId, "id")
                    result.free(warResultId)
                end
                if warId then
                    db.asyncQuery(string.format(
                        "INSERT INTO `guildwar_kills` (`killer`, `target`, `killerguild`, `targetguild`, `time`, `warid`) VALUES (%s, %s, %d, %d, %d, %d)",
                        db.escapeString(killerName),
                        db.escapeString(player:getName()),
                        killerGuild,
                        targetGuild,
                        timeNow,
                        warId
                    ))
                end
            end
        end
    end
end