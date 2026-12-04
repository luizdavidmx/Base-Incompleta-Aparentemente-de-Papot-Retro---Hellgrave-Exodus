local config = {
    killBasePoints = 10,
    deathLossPoints = 20,

    minMultiplier = 0.40,
    maxMultiplier = 2.50,

    minDamagePercent = 1,

    debug = true,

    eventTemplePosition = Position(32015, 31876, 6),

    areas = {
        {
            name = "Ranked Arena 1",
            fromPos = Position(31661, 32286, 6),
            toPos = Position(31831, 32420, 6)
        },
        {
            name = "Ranked Arena 2",
            fromPos = Position(31870, 32318, 5),
            toPos = Position(31997, 32405, 5)
        },
        {
            name = "Ranked Arena 3",
            fromPos = Position(1400, 1000, 7),
            toPos = Position(1500, 1100, 7)
        }
    }
}

local function debugPrint(message)
    if config.debug then
        print("[Ranked PvP] " .. message)
    end
end

local function isInArea(position, area)
    return position.x >= area.fromPos.x and position.x <= area.toPos.x
        and position.y >= area.fromPos.y and position.y <= area.toPos.y
        and position.z >= area.fromPos.z and position.z <= area.toPos.z
end

local function getRankedArea(position)
    for _, area in pairs(config.areas) do
        if isInArea(position, area) then
            return area
        end
    end

    return nil
end

local function clamp(value, minValue, maxValue)
    if value < minValue then
        return minValue
    end

    if value > maxValue then
        return maxValue
    end

    return value
end

local function getLevelMultiplier(victimLevel, attackerLevel)
    if attackerLevel <= 0 then
        return 1
    end

    local multiplier = math.pow(victimLevel / attackerLevel, 0.75)
    return clamp(multiplier, config.minMultiplier, config.maxMultiplier)
end

local function getPlayerRankPoints(playerId)
    local resultId = db.storeQuery("SELECT `points` FROM `ranked_pvp_points` WHERE `player_id` = " .. playerId .. " LIMIT 1")

    if not resultId then
        db.query("INSERT INTO `ranked_pvp_points` (`player_id`, `points`, `kills`, `deaths`) VALUES (" .. playerId .. ", 0, 0, 0)")
        return 0
    end

    local points = result.getNumber(resultId, "points")
    result.free(resultId)

    return points
end

local function addRankPoints(playerId, points)
    getPlayerRankPoints(playerId)
    db.query("UPDATE `ranked_pvp_points` SET `points` = `points` + " .. points .. " WHERE `player_id` = " .. playerId)
end

local function removeRankPoints(playerId, points)
    getPlayerRankPoints(playerId)
    db.query("UPDATE `ranked_pvp_points` SET `points` = GREATEST(`points` - " .. points .. ", 0) WHERE `player_id` = " .. playerId)
end

local function addKill(playerId)
    getPlayerRankPoints(playerId)
    db.query("UPDATE `ranked_pvp_points` SET `kills` = `kills` + 1 WHERE `player_id` = " .. playerId)
end

local function addDeath(playerId)
    getPlayerRankPoints(playerId)
    db.query("UPDATE `ranked_pvp_points` SET `deaths` = `deaths` + 1 WHERE `player_id` = " .. playerId)
end

local function getDamageMapSafe(creature)
    if creature.getDamageMap then
        return creature:getDamageMap()
    end

    return nil
end

local function getDamageValue(info)
    if type(info) == "table" then
        return info.total or info.damage or info[1] or 0
    end

    if type(info) == "number" then
        return info
    end

    return 0
end

local function getPlayerFromCreature(creature)
    if not creature then
        return nil
    end

    local player = creature:getPlayer()
    if player then
        return player
    end

    local master = creature:getMaster()
    if master then
        return master:getPlayer()
    end

    return nil
end

local function addAttacker(attackers, attacker, damage)
    if not attacker or damage <= 0 then
        return
    end

    local guid = attacker:getGuid()

    if not attackers[guid] then
        attackers[guid] = {
            player = attacker,
            damage = 0
        }
    end

    attackers[guid].damage = attackers[guid].damage + damage
end

local function processRankedDeath(victim, killer)
    if not victim or not victim:isPlayer() then
        return true
    end

    local victimPosition = victim:getPosition()
    local rankedArea = getRankedArea(victimPosition)

    if not rankedArea then
        debugPrint(victim:getName() .. " morreu fora da area ranqueada.")
        return true
    end

    debugPrint(victim:getName() .. " morreu dentro da area: " .. rankedArea.name)

    local victimId = victim:getGuid()
    local victimLevel = victim:getLevel()

    local attackers = {}
    local totalDamage = 0

    local damageMap = getDamageMapSafe(victim)

    if damageMap then
        for attackerId, damageInfo in pairs(damageMap) do
            local creatureId = tonumber(attackerId) or attackerId
            local attackerCreature = Creature(creatureId)

            if attackerCreature then
                local attacker = getPlayerFromCreature(attackerCreature)

                if attacker and attacker:getGuid() ~= victimId then
                    local attackerPosition = attacker:getPosition()

                    if getRankedArea(attackerPosition) then
                        local damage = getDamageValue(damageInfo)

                        if damage > 0 then
                            totalDamage = totalDamage + damage
                            addAttacker(attackers, attacker, damage)

                            debugPrint(attacker:getName() .. " causou " .. damage .. " de dano.")
                        end
                    else
                        debugPrint(attacker:getName() .. " bateu, mas esta fora da area ranqueada.")
                    end
                end
            end
        end
    end

    if totalDamage <= 0 then
        local killerPlayer = getPlayerFromCreature(killer)

        if killerPlayer and killerPlayer:getGuid() ~= victimId and getRankedArea(killerPlayer:getPosition()) then
            totalDamage = victim:getMaxHealth()
            addAttacker(attackers, killerPlayer, totalDamage)

            debugPrint("DamageMap vazio. Usando killer fallback: " .. killerPlayer:getName())
        end
    end

    if totalDamage <= 0 then
        debugPrint("Nenhum attacker valido encontrado para morte de " .. victim:getName())

        addDeath(victimId)
        removeRankPoints(victimId, config.deathLossPoints)

        victim:sendTextMessage(
            MESSAGE_STATUS_WARNING,
            "Ranked PvP: voce perdeu " .. config.deathLossPoints .. " pontos."
        )

        return true
    end

    local attackersList = {}

    for _, attackerData in pairs(attackers) do
        table.insert(attackersList, attackerData)
    end

    if #attackersList == 0 then
        debugPrint("Lista de attackers vazia para " .. victim:getName())
        return true
    end

    for _, attackerData in ipairs(attackersList) do
        local attacker = attackerData.player
        local attackerLevel = attacker:getLevel()
        local damagePercent = attackerData.damage / totalDamage

        if damagePercent * 100 >= config.minDamagePercent then
            local multiplier = getLevelMultiplier(victimLevel, attackerLevel)
            local killPool = config.killBasePoints * multiplier
            local reward = math.floor(killPool * damagePercent + 0.5)

            if reward < 1 then
                reward = 1
            end

            addRankPoints(attacker:getGuid(), reward)
            addKill(attacker:getGuid())

            attacker:sendTextMessage(
                MESSAGE_STATUS_CONSOLE_BLUE,
                "Ranked PvP: voce ganhou " .. reward .. " pontos por participar da morte de " .. victim:getName() .. "."
            )

            debugPrint(attacker:getName() .. " ganhou " .. reward .. " pontos. Damage percent: " .. math.floor(damagePercent * 100) .. "%")
        else
            debugPrint(attacker:getName() .. " nao ganhou pontos por dano baixo.")
        end
    end

    addDeath(victimId)
    removeRankPoints(victimId, config.deathLossPoints)

    victim:sendTextMessage(
        MESSAGE_STATUS_WARNING,
        "Ranked PvP: voce perdeu " .. config.deathLossPoints .. " pontos por morrer na area ranqueada."
    )

    return true
end

function onPrepareDeath(creature, killer)
    local victim = creature:getPlayer()
    if not victim then
        return true
    end

    local victimPosition = victim:getPosition()
    local rankedArea = getRankedArea(victimPosition)

    if not rankedArea then
        return true
    end

    if isPlayerInEventZone(victim) then
        restoreOriginalStats(victim)
    end

    processRankedDeath(victim, killer)

    victim:removeCondition(CONDITION_POISON)
    victim:removeCondition(CONDITION_FIRE)
    victim:removeCondition(CONDITION_ENERGY)
    victim:removeCondition(CONDITION_BLEEDING)
    victim:removeCondition(CONDITION_HASTE)
    victim:removeCondition(CONDITION_PARALYZE)

    victim:addHealth(victim:getMaxHealth())
    victim:addMana(victim:getMaxMana())

    victim:teleportTo(config.eventTemplePosition)
    config.eventTemplePosition:sendMagicEffect(CONST_ME_TELEPORT)

    victim:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You were defeated in Ranked PvP and sent back to the event temple.")

    return false
end