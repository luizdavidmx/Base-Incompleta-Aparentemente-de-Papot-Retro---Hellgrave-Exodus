WAR_CASTLE = {
    state = 0, -- 0 = closed, 1 = registration, 2 = waiting to start, 3 = running, 4 = finished

    minLevel = 8,
    maxPlayersPerTeam = 25,
    durationMinutes = 30,
    registrationMinutes = 15,

    rewardItems = {
        {id = 28419, count = 1},
        {id = 28420, count = 1}
    },

    enterActionId = 55000,
    exitActionId = 55001,

    teleportItemId = 28435,
    teleportPosition = Position(32035, 31848, 6),

    hallA = Position(31831, 31908, 4),
    hallB = Position(31861, 31908, 4),

    teamASpawn = Position(31810, 31872, 4),
    teamBSpawn = Position(31873, 31872, 4),

    templePosition = Position(32015, 31876, 6),

    castleArea = {
        from = Position(31802, 31853, 4),
        to = Position(31885, 31894, 4)
    },

    queueTurn = "A",
    teamA = {},
    teamB = {},
    stats = {},

    deathCount = {},
    maxRevives = 2, -- quantidade de vidas extras (2 = revive na 1ª e 2ª morte, remove na 3ª)

    mainBlockItemId = {
        A = 28433, -- item do lado A
        B = 28907  -- item do lado B
    },

    storages = {
        secondaryDeadA = 980101,
        secondaryDeadB = 980102,
        mainSpawnedA = 980103,
        mainSpawnedB = 980104
    },

    crystals = {
        A = {
            secondaryName = "War Castle Crystal A",
            mainName = "War Castle Main Crystal A",
            secondary = {
                Position(31810, 31861, 4),
                Position(31834, 31861, 4),
                Position(31810, 31883, 4),
                Position(31833, 31883, 4)
            },
            main = Position(31822, 31872, 4)
        },
        B = {
            secondaryName = "War Castle Crystal B",
            mainName = "War Castle Main Crystal B",
            secondary = {
                Position(31851, 31861, 4),
                Position(31873, 31861, 4),
                Position(31851, 31883, 4),
                Position(31873, 31883, 4)
            },
            main = Position(31862, 31872, 4)
        }
    },

    teamScore = {
        A = {
            secondaryDestroyed = 0,
            crystalDamage = 0
        },
        B = {
            secondaryDestroyed = 0,
            crystalDamage = 0
        }
    },

    scheduledEvents = {
        warning10 = 0,
        warning5 = 0,
        warning1 = 0,
        start = 0,
        finish = 0
    },
}

function WAR_CASTLE.cancelScheduledEvents()
    for key, eventId in pairs(WAR_CASTLE.scheduledEvents) do
        if eventId and eventId > 0 then
            stopEvent(eventId)
            WAR_CASTLE.scheduledEvents[key] = 0
        end
    end
end

function WAR_CASTLE.reset()
    EventJoinWindow.close("war_castle")

    -- SEGURANÇA: se alguém ainda estiver com stats de evento ao resetar
    -- (ex: admin forçou reset no meio da partida), restaura antes de limpar as listas
    for _, player in ipairs(WAR_CASTLE.getRegisteredPlayers("A")) do
        restoreOriginalStats(player)
    end
    for _, player in ipairs(WAR_CASTLE.getRegisteredPlayers("B")) do
        restoreOriginalStats(player)
    end

    WAR_CASTLE.unregisterAllPlayerEvents()

    WAR_CASTLE.cancelScheduledEvents()

    WAR_CASTLE.state = 0
    WAR_CASTLE.queueTurn = "A"
    WAR_CASTLE.teamA = {}
    WAR_CASTLE.teamB = {}
    WAR_CASTLE.stats = {}
    WAR_CASTLE.deathCount = {}

    WAR_CASTLE.teamScore = {
        A = { secondaryDestroyed = 0, crystalDamage = 0 },
        B = { secondaryDestroyed = 0, crystalDamage = 0 }
    }

    Game.setStorageValue(WAR_CASTLE.storages.secondaryDeadA, 0)
    Game.setStorageValue(WAR_CASTLE.storages.secondaryDeadB, 0)
    Game.setStorageValue(WAR_CASTLE.storages.mainSpawnedA, 0)
    Game.setStorageValue(WAR_CASTLE.storages.mainSpawnedB, 0)

    WAR_CASTLE.removeEntryTeleport()
    WAR_CASTLE.removeAllCrystals()
end

function WAR_CASTLE.isOpen()
    return WAR_CASTLE.state == 1 or WAR_CASTLE.state == 2
end

function WAR_CASTLE.isRunning()
    return WAR_CASTLE.state == 3
end

function WAR_CASTLE.isBusy()
    return WAR_CASTLE.state ~= 0
end

function WAR_CASTLE.isInCastle(pos)
    return pos.x >= WAR_CASTLE.castleArea.from.x and pos.x <= WAR_CASTLE.castleArea.to.x
       and pos.y >= WAR_CASTLE.castleArea.from.y and pos.y <= WAR_CASTLE.castleArea.to.y
       and pos.z == WAR_CASTLE.castleArea.from.z
end

function WAR_CASTLE.getEnemyTeam(team)
    return team == "A" and "B" or "A"
end

function WAR_CASTLE.getPlayerTeam(player)
    if not player then
        return nil
    end

    local guid = player:getGuid()

    if WAR_CASTLE.teamA[guid] then
        return "A"
    end

    if WAR_CASTLE.teamB[guid] then
        return "B"
    end

    return nil
end

function WAR_CASTLE.isPlayerRegistered(player)
    return WAR_CASTLE.getPlayerTeam(player) ~= nil
end

function WAR_CASTLE.getTeamCount(team)
    local count = 0
    local list = team == "A" and WAR_CASTLE.teamA or WAR_CASTLE.teamB

    for _ in pairs(list) do
        count = count + 1
    end

    return count
end

function WAR_CASTLE.getNextTeam()
    local aCount = WAR_CASTLE.getTeamCount("A")
    local bCount = WAR_CASTLE.getTeamCount("B")

    if aCount >= WAR_CASTLE.maxPlayersPerTeam and bCount >= WAR_CASTLE.maxPlayersPerTeam then
        return nil
    end

    if WAR_CASTLE.queueTurn == "A" then
        if aCount < WAR_CASTLE.maxPlayersPerTeam then
            WAR_CASTLE.queueTurn = "B"
            return "A"
        elseif bCount < WAR_CASTLE.maxPlayersPerTeam then
            return "B"
        end
    else
        if bCount < WAR_CASTLE.maxPlayersPerTeam then
            WAR_CASTLE.queueTurn = "A"
            return "B"
        elseif aCount < WAR_CASTLE.maxPlayersPerTeam then
            return "A"
        end
    end

    return nil
end

function WAR_CASTLE.ensurePlayerStats(player)
    local guid = player:getGuid()
    local team = WAR_CASTLE.getPlayerTeam(player)

    if not WAR_CASTLE.stats[guid] then
        WAR_CASTLE.stats[guid] = {
            guid = guid,
            name = player:getName(),
            team = team,
            frags = 0,
            damage = 0,
            healing = 0
        }
        return
    end

    WAR_CASTLE.stats[guid].guid = guid
    WAR_CASTLE.stats[guid].name = player:getName()
    WAR_CASTLE.stats[guid].team = team
end

function WAR_CASTLE.registerPlayer(player)
    if not WAR_CASTLE.isOpen() then
        return false, "The event registration is not open."
    end

    if player:getLevel() < WAR_CASTLE.minLevel then
        return false, "You need to be level " .. WAR_CASTLE.minLevel .. " or higher."
    end

    if WAR_CASTLE.isPlayerRegistered(player) then
        return false, "You are already registered in the event."
    end

    local team = WAR_CASTLE.getNextTeam()
    if not team then
        return false, "All event slots have been filled."
    end

    local guid = player:getGuid()

    if team == "A" then
        WAR_CASTLE.teamA[guid] = true
        player:teleportTo(WAR_CASTLE.hallA)
        WAR_CASTLE.hallA:sendMagicEffect(CONST_ME_TELEPORT)
    else
        WAR_CASTLE.teamB[guid] = true
        player:teleportTo(WAR_CASTLE.hallB)
        WAR_CASTLE.hallB:sendMagicEffect(CONST_ME_TELEPORT)
    end

    WAR_CASTLE.ensurePlayerStats(player)
    player:registerEvent("WarCastleStats")
    player:registerEvent("WarCastleDeath")
    player:registerEvent("WarCastleHealth")
    player:registerEvent("WarCastleMana")
    player:registerEvent("WarCastlePrepareDeath")

    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "You joined War Castle on team " .. team .. ".")
    return true, team
end

function WAR_CASTLE.canJoinPopup(player)
    if not player or not player:isPlayer() then
        return false, "Invalid player."
    end

    if not WAR_CASTLE.isOpen() then
        return false, "The event registration is not open."
    end

    if player:getLevel() < WAR_CASTLE.minLevel then
        return false, "You need to be level " .. WAR_CASTLE.minLevel .. " or higher."
    end

    if WAR_CASTLE.isPlayerRegistered(player) then
        return false, "You are already registered in the event."
    end

    local aCount = WAR_CASTLE.getTeamCount("A")
    local bCount = WAR_CASTLE.getTeamCount("B")

    if aCount >= WAR_CASTLE.maxPlayersPerTeam and bCount >= WAR_CASTLE.maxPlayersPerTeam then
        return false, "All event slots have been filled."
    end

    return true
end

EventJoinWindow.register({
    id = "war_castle",
    name = "War Castle",

    canJoin = function(player)
        return WAR_CASTLE.canJoinPopup(player)
    end,

    onJoin = function(player)
        return WAR_CASTLE.registerPlayer(player)
    end
})

function WAR_CASTLE.addFrag(player)
    if not player then
        return
    end

    WAR_CASTLE.ensurePlayerStats(player)
    WAR_CASTLE.stats[player:getGuid()].frags = WAR_CASTLE.stats[player:getGuid()].frags + 1
end

function WAR_CASTLE.addDamage(player, value)
    if not player or value <= 0 then
        return
    end

    WAR_CASTLE.ensurePlayerStats(player)
    WAR_CASTLE.stats[player:getGuid()].damage = WAR_CASTLE.stats[player:getGuid()].damage + value
end

function WAR_CASTLE.addHealing(player, value)
    if not player or value <= 0 then
        return
    end

    WAR_CASTLE.ensurePlayerStats(player)
    WAR_CASTLE.stats[player:getGuid()].healing = WAR_CASTLE.stats[player:getGuid()].healing + value
end

function WAR_CASTLE.addCrystalDamage(team, value)
    if not team or value <= 0 then
        return
    end

    WAR_CASTLE.teamScore[team].crystalDamage = WAR_CASTLE.teamScore[team].crystalDamage + value
end

function WAR_CASTLE.getTopFragger()
    local best = nil
    local bestValue = -1

    for _, data in pairs(WAR_CASTLE.stats) do
        if data.frags > bestValue then
            bestValue = data.frags
            best = data
        end
    end

    return best, bestValue
end

function WAR_CASTLE.getTopDamage()
    local best = nil
    local bestValue = -1

    for _, data in pairs(WAR_CASTLE.stats) do
        if data.damage > bestValue then
            bestValue = data.damage
            best = data
        end
    end

    return best, bestValue
end

function WAR_CASTLE.getTopHealing()
    local best = nil
    local bestValue = -1

    for _, data in pairs(WAR_CASTLE.stats) do
        if data.healing > bestValue then
            bestValue = data.healing
            best = data
        end
    end

    return best, bestValue
end

function WAR_CASTLE.getRegisteredPlayers(team)
    local result = {}
    local registered = team == "A" and WAR_CASTLE.teamA or WAR_CASTLE.teamB

    for _, player in ipairs(Game.getPlayers()) do
        local guid = player:getGuid()
        if registered[guid] then
            table.insert(result, player)
        end
    end

    return result
end

function WAR_CASTLE.getPlayersInsideCastleByTeam(team)
    local result = {}

    for _, player in ipairs(WAR_CASTLE.getRegisteredPlayers(team)) do
        if player and WAR_CASTLE.isInCastle(player:getPosition()) then
            table.insert(result, player)
        end
    end

    return result
end

function WAR_CASTLE.sendMessageToParticipants(message, messageType)
    messageType = messageType or MESSAGE_EVENT_ADVANCE

    local sent = {}

    for _, player in ipairs(WAR_CASTLE.getRegisteredPlayers("A")) do
        local guid = player:getGuid()
        if not sent[guid] then
            player:sendTextMessage(messageType, message)
            sent[guid] = true
        end
    end

    for _, player in ipairs(WAR_CASTLE.getRegisteredPlayers("B")) do
        local guid = player:getGuid()
        if not sent[guid] then
            player:sendTextMessage(messageType, message)
            sent[guid] = true
        end
    end
end

function WAR_CASTLE.sendMessageToTeam(team, message, messageType)
    messageType = messageType or MESSAGE_EVENT_ADVANCE

    for _, player in ipairs(WAR_CASTLE.getRegisteredPlayers(team)) do
        player:sendTextMessage(messageType, message)
    end
end

function WAR_CASTLE.createEntryTeleport()
    local tile = Tile(WAR_CASTLE.teleportPosition)
    if not tile then
        return false
    end

    local items = tile:getItems()
    if items then
        for i = 1, #items do
            if items[i]:getId() == WAR_CASTLE.teleportItemId and items[i]:getActionId() == WAR_CASTLE.enterActionId then
                items[i]:remove()
            end
        end
    end

    local teleport = Game.createItem(WAR_CASTLE.teleportItemId, 1, WAR_CASTLE.teleportPosition)
    if teleport then
        teleport:setActionId(WAR_CASTLE.enterActionId)
        WAR_CASTLE.teleportPosition:sendMagicEffect(CONST_ME_TELEPORT)

        EventJoinWindow.open("war_castle", WAR_CASTLE.registrationMinutes * 60)

        return true
    end

    return false
end

function WAR_CASTLE.removeEntryTeleport()
    EventJoinWindow.close("war_castle")

    local tile = Tile(WAR_CASTLE.teleportPosition)
    if not tile then
        return
    end

    local items = tile:getItems()
    if not items then
        return
    end

    for i = 1, #items do
        if items[i]:getId() == WAR_CASTLE.teleportItemId and items[i]:getActionId() == WAR_CASTLE.enterActionId then
            items[i]:remove()
        end
    end
end

function WAR_CASTLE.unregisterPlayerEvents(player)
    if not player then
        return
    end

    player:unregisterEvent("WarCastleStats")
    player:unregisterEvent("WarCastleDeath")
    player:unregisterEvent("WarCastleHealth")
    player:unregisterEvent("WarCastleMana")
    player:unregisterEvent("WarCastlePrepareDeath")
end

function WAR_CASTLE.unregisterAllPlayerEvents()
    for _, player in ipairs(WAR_CASTLE.getRegisteredPlayers("A")) do
        WAR_CASTLE.unregisterPlayerEvents(player)
    end

    for _, player in ipairs(WAR_CASTLE.getRegisteredPlayers("B")) do
        WAR_CASTLE.unregisterPlayerEvents(player)
    end
end

function WAR_CASTLE.kickAllToTemple()
    for _, player in ipairs(WAR_CASTLE.getRegisteredPlayers("A")) do
        WAR_CASTLE.unregisterPlayerEvents(player)
        restoreOriginalStats(player)
        player:teleportTo(WAR_CASTLE.templePosition)
        WAR_CASTLE.templePosition:sendMagicEffect(CONST_ME_TELEPORT)
    end

    for _, player in ipairs(WAR_CASTLE.getRegisteredPlayers("B")) do
        WAR_CASTLE.unregisterPlayerEvents(player)
        restoreOriginalStats(player)
        player:teleportTo(WAR_CASTLE.templePosition)
        WAR_CASTLE.templePosition:sendMagicEffect(CONST_ME_TELEPORT)
    end
end

function WAR_CASTLE.rewardWinners(winnerTeam)
    if not winnerTeam then
        return
    end

    local winners = WAR_CASTLE.getPlayersInsideCastleByTeam(winnerTeam)

    if #winners == 0 then
        return
    end

    local rewardItems = {
        {id = 28419, count = 1},
        {id = 28420, count = 1}
    }

    local availablePlayers = {}

    for _, player in ipairs(winners) do
        table.insert(availablePlayers, player)
    end

    for i = #rewardItems, 2, -1 do
        local j = math.random(1, i)
        rewardItems[i], rewardItems[j] = rewardItems[j], rewardItems[i]
    end

    local rewardMessages = {}

    for i = 1, #rewardItems do
        if #availablePlayers == 0 then
            break
        end

        local randomIndex = math.random(1, #availablePlayers)
        local selectedPlayer = availablePlayers[randomIndex]
        local reward = rewardItems[i]
        local itemName = ItemType(reward.id):getName()

        selectedPlayer:addItem(reward.id, reward.count)

        table.insert(
            rewardMessages,
            string.format("%s received %s", selectedPlayer:getName(), itemName)
        )

        table.remove(availablePlayers, randomIndex)
    end

    if #rewardMessages > 0 then
        local finalMessage = "[War Castle] Reward raffle result: " .. table.concat(rewardMessages, " | ")

        WAR_CASTLE.sendMessageToParticipants(finalMessage, MESSAGE_EVENT_ADVANCE)
    end
end

function WAR_CASTLE.getCrystalTeamByName(name)
    if not name then
        return nil
    end

    if name == WAR_CASTLE.crystals.A.secondaryName or name == WAR_CASTLE.crystals.A.mainName then
        return "A"
    end

    if name == WAR_CASTLE.crystals.B.secondaryName or name == WAR_CASTLE.crystals.B.mainName then
        return "B"
    end

    return nil
end

function WAR_CASTLE.isSecondaryCrystalName(name)
    return name == WAR_CASTLE.crystals.A.secondaryName or name == WAR_CASTLE.crystals.B.secondaryName
end

function WAR_CASTLE.isMainCrystalName(name)
    return name == WAR_CASTLE.crystals.A.mainName or name == WAR_CASTLE.crystals.B.mainName
end

function WAR_CASTLE.getDeadSecondaryCount(team)
    local storage = team == "A" and WAR_CASTLE.storages.secondaryDeadA or WAR_CASTLE.storages.secondaryDeadB
    local value = Game.getStorageValue(storage)

    if value < 0 then
        value = 0
    end

    return value
end

function WAR_CASTLE.addDeadSecondary(team)
    local storage = team == "A" and WAR_CASTLE.storages.secondaryDeadA or WAR_CASTLE.storages.secondaryDeadB
    local value = Game.getStorageValue(storage)

    if value < 0 then
        value = 0
    end

    value = value + 1
    Game.setStorageValue(storage, value)

    return value
end

function WAR_CASTLE.isMainSpawned(team)
    local storage = team == "A" and WAR_CASTLE.storages.mainSpawnedA or WAR_CASTLE.storages.mainSpawnedB
    return Game.getStorageValue(storage) == 1
end

function WAR_CASTLE.setMainSpawned(team, value)
    local storage = team == "A" and WAR_CASTLE.storages.mainSpawnedA or WAR_CASTLE.storages.mainSpawnedB
    Game.setStorageValue(storage, value and 1 or 0)
end

function WAR_CASTLE.getMonsterAtPositionByName(pos, expectedName)
    local tile = Tile(pos)
    if not tile then
        return nil
    end

    local creatures = tile:getCreatures()
    if not creatures then
        return nil
    end

    for i = 1, #creatures do
        local creature = creatures[i]
        if creature and creature:isMonster() and creature:getName() == expectedName then
            return creature
        end
    end

    return nil
end

function WAR_CASTLE.createMainCrystalBlock(team)
    local pos = WAR_CASTLE.crystals[team].main
    local tile = Tile(pos)

    if not tile then
        return false
    end

    local blockItemId = WAR_CASTLE.mainBlockItemId[team]
    if not blockItemId then
        return false
    end

    local oldItem = tile:getItemById(blockItemId)
    if oldItem then
        oldItem:remove()
    end

    local item = Game.createItem(blockItemId, 1, pos)
    if item then
        pos:sendMagicEffect(CONST_ME_MAGIC_BLUE)
        return true
    end

    return false
end

function WAR_CASTLE.removeMainCrystalBlock(team)
    local pos = WAR_CASTLE.crystals[team].main
    local tile = Tile(pos)

    if not tile then
        return
    end

    local blockItemId = WAR_CASTLE.mainBlockItemId[team]
    if not blockItemId then
        return
    end

    local item = tile:getItemById(blockItemId)
    if item then
        item:remove()
        pos:sendMagicEffect(CONST_ME_POFF)
    end
end

function WAR_CASTLE.spawnMainCrystal(team)
    if WAR_CASTLE.isMainSpawned(team) then
        return false
    end

    local pos = WAR_CASTLE.crystals[team].main
    local tile = Tile(pos)

    if not tile then
        return false
    end

    WAR_CASTLE.removeMainCrystalBlock(team)

    local monster = Game.createMonster(WAR_CASTLE.crystals[team].mainName, pos, false, true)
    if not monster then
        WAR_CASTLE.createMainCrystalBlock(team)
        return false
    end

    monster:setDirection(DIRECTION_NORTH)
    monster:registerEvent("WarCastleDeath")
    monster:registerEvent("WarCastleHealth")
    monster:registerEvent("WarCastleMana")

    WAR_CASTLE.setMainSpawned(team, true)
    pos:sendMagicEffect(CONST_ME_TELEPORT)

    return true
end

function WAR_CASTLE.spawnCrystals()
    WAR_CASTLE.removeAllCrystals()

    WAR_CASTLE.setMainSpawned("A", false)
    WAR_CASTLE.setMainSpawned("B", false)
    Game.setStorageValue(WAR_CASTLE.storages.secondaryDeadA, 0)
    Game.setStorageValue(WAR_CASTLE.storages.secondaryDeadB, 0)

    for _, pos in ipairs(WAR_CASTLE.crystals.A.secondary) do
        local monster = Game.createMonster(WAR_CASTLE.crystals.A.secondaryName, pos, false, true)
        if monster then
            monster:setDirection(DIRECTION_NORTH)
            monster:registerEvent("WarCastleDeath")
            monster:registerEvent("WarCastleHealth")
            monster:registerEvent("WarCastleMana")
        end
    end

    for _, pos in ipairs(WAR_CASTLE.crystals.B.secondary) do
        local monster = Game.createMonster(WAR_CASTLE.crystals.B.secondaryName, pos, false, true)
        if monster then
            monster:setDirection(DIRECTION_NORTH)
            monster:registerEvent("WarCastleDeath")
            monster:registerEvent("WarCastleHealth")
            monster:registerEvent("WarCastleMana")
        end
    end

    WAR_CASTLE.createMainCrystalBlock("A")
    WAR_CASTLE.createMainCrystalBlock("B")
end

function WAR_CASTLE.removeMonsterAtPosition(pos, expectedName)
    local creature = WAR_CASTLE.getMonsterAtPositionByName(pos, expectedName)
    if creature then
        creature:remove()
    end
end

function WAR_CASTLE.removeAllCrystals()
    for _, pos in ipairs(WAR_CASTLE.crystals.A.secondary) do
        WAR_CASTLE.removeMonsterAtPosition(pos, WAR_CASTLE.crystals.A.secondaryName)
    end

    for _, pos in ipairs(WAR_CASTLE.crystals.B.secondary) do
        WAR_CASTLE.removeMonsterAtPosition(pos, WAR_CASTLE.crystals.B.secondaryName)
    end

    WAR_CASTLE.removeMonsterAtPosition(WAR_CASTLE.crystals.A.main, WAR_CASTLE.crystals.A.mainName)
    WAR_CASTLE.removeMonsterAtPosition(WAR_CASTLE.crystals.B.main, WAR_CASTLE.crystals.B.mainName)

    WAR_CASTLE.removeMainCrystalBlock("A")
    WAR_CASTLE.removeMainCrystalBlock("B")
end

function WAR_CASTLE.getCrystalCurrentHealthByPosition(pos, expectedName)
    local creature = WAR_CASTLE.getMonsterAtPositionByName(pos, expectedName)
    if creature then
        return creature:getHealth()
    end

    return 0
end

function WAR_CASTLE.getRemainingCrystalHealth(team)
    local total = 0

    for _, pos in ipairs(WAR_CASTLE.crystals[team].secondary) do
        total = total + WAR_CASTLE.getCrystalCurrentHealthByPosition(pos, WAR_CASTLE.crystals[team].secondaryName)
    end

    total = total + WAR_CASTLE.getCrystalCurrentHealthByPosition(WAR_CASTLE.crystals[team].main, WAR_CASTLE.crystals[team].mainName)

    return total
end

function WAR_CASTLE.getTotalTeamDamage(team)
    local total = 0

    for _, data in pairs(WAR_CASTLE.stats) do
        if data.team == team then
            total = total + data.damage
        end
    end

    return total
end

function WAR_CASTLE.resolveWinnerByTime()
    local aDestroyed = WAR_CASTLE.teamScore.A.secondaryDestroyed
    local bDestroyed = WAR_CASTLE.teamScore.B.secondaryDestroyed

    if aDestroyed > bDestroyed then
        return "A", "more enemy secondary crystals destroyed"
    end

    if bDestroyed > aDestroyed then
        return "B", "more enemy secondary crystals destroyed"
    end

    local remainingA = WAR_CASTLE.getRemainingCrystalHealth("A")
    local remainingB = WAR_CASTLE.getRemainingCrystalHealth("B")

    if remainingA < remainingB then
        return "B", "less health remaining on enemy crystals"
    end

    if remainingB < remainingA then
        return "A", "less health remaining on enemy crystals"
    end

    local crystalDamageA = WAR_CASTLE.teamScore.A.crystalDamage
    local crystalDamageB = WAR_CASTLE.teamScore.B.crystalDamage

    if crystalDamageA > crystalDamageB then
        return "A", "more total damage dealt to enemy crystals"
    end

    if crystalDamageB > crystalDamageA then
        return "B", "more total damage dealt to enemy crystals"
    end

    local totalDamageA = WAR_CASTLE.getTotalTeamDamage("A")
    local totalDamageB = WAR_CASTLE.getTotalTeamDamage("B")

    if totalDamageA > totalDamageB then
        return "A", "more total damage dealt during the event"
    end

    if totalDamageB > totalDamageA then
        return "B", "more total damage dealt during the event"
    end

    return "A", "final tiebreaker rule"
end

function WAR_CASTLE.onCrystalDestroyed(attacker, creature)
    if not creature or not creature:isMonster() then
        return
    end

    local name = creature:getName()
    local team = WAR_CASTLE.getCrystalTeamByName(name)

    if not team then
        return
    end

    local attackerName = attacker and attacker:getName() or "Unknown"

    if WAR_CASTLE.isSecondaryCrystalName(name) then
        local deadCount = WAR_CASTLE.addDeadSecondary(team)

        local attackerTeam = attacker and WAR_CASTLE.getPlayerTeam(attacker) or nil
        if attackerTeam then
            WAR_CASTLE.teamScore[attackerTeam].secondaryDestroyed =
                WAR_CASTLE.teamScore[attackerTeam].secondaryDestroyed + 1
        end

        WAR_CASTLE.sendMessageToParticipants(
            string.format(
                "[War Castle] %s destroyed a secondary crystal from team %s (%d/4).",
                attackerName,
                team,
                deadCount
            ),
            MESSAGE_EVENT_ADVANCE
        )

        if deadCount >= 4 and not WAR_CASTLE.isMainSpawned(team) then
            local spawned = WAR_CASTLE.spawnMainCrystal(team)

            if spawned then
                WAR_CASTLE.sendMessageToParticipants(
                    string.format("[War Castle] All secondary crystals from team %s have been destroyed. The main crystal has been unlocked!", team),
                    MESSAGE_EVENT_ADVANCE
                )
            else
                WAR_CASTLE.sendMessageToParticipants(
                    string.format("[War Castle] All secondary crystals from team %s have been destroyed, but the main crystal could not spawn.", team),
                    MESSAGE_EVENT_ADVANCE
                )
            end
        end

        return
    end

    if WAR_CASTLE.isMainCrystalName(name) then
        local winnerTeam = attacker and WAR_CASTLE.getPlayerTeam(attacker) or nil

        if winnerTeam then
            WAR_CASTLE.finishByCrystal(winnerTeam, attackerName)
        else
            WAR_CASTLE.sendMessageToParticipants(
                "[War Castle] The main crystal was destroyed, but it was not possible to identify the winner.",
                MESSAGE_EVENT_ADVANCE
            )
            WAR_CASTLE.finishByTime()
        end
    end
end

function WAR_CASTLE.start()
    if WAR_CASTLE.state ~= 2 and WAR_CASTLE.state ~= 1 then
        return false
    end

    EventJoinWindow.close("war_castle")

    WAR_CASTLE.state = 3
    WAR_CASTLE.removeEntryTeleport()
    WAR_CASTLE.spawnCrystals()

    for _, player in ipairs(WAR_CASTLE.getRegisteredPlayers("A")) do
        player:teleportTo(WAR_CASTLE.teamASpawn)
        WAR_CASTLE.teamASpawn:sendMagicEffect(CONST_ME_TELEPORT)
        applyEventStats(player)
    end

    for _, player in ipairs(WAR_CASTLE.getRegisteredPlayers("B")) do
        player:teleportTo(WAR_CASTLE.teamBSpawn)
        WAR_CASTLE.teamBSpawn:sendMagicEffect(CONST_ME_TELEPORT)
        applyEventStats(player)
    end

    WAR_CASTLE.sendMessageToParticipants(
        "[War Castle] The event has started! Destroy the 4 secondary crystals to unlock the main crystal.",
        MESSAGE_EVENT_ADVANCE
    )

    WAR_CASTLE.scheduledEvents.finish = addEvent(function()
        WAR_CASTLE.finishByTime()
    end, WAR_CASTLE.durationMinutes * 60 * 1000)

    return true
end

function WAR_CASTLE.broadcastTopStats()
    local topFragger, topFraggerValue = WAR_CASTLE.getTopFragger()
    local topDamage, topDamageValue = WAR_CASTLE.getTopDamage()
    local topHealing, topHealingValue = WAR_CASTLE.getTopHealing()

    if topFragger and topFraggerValue > 0 then
        broadcastMessage("[War Castle] Top Fragger: " .. topFragger.name .. " (" .. topFraggerValue .. ")", MESSAGE_EVENT_ADVANCE)
    end

    if topDamage and topDamageValue > 0 then
        broadcastMessage("[War Castle] Top Damage: " .. topDamage.name .. " (" .. topDamageValue .. ")", MESSAGE_EVENT_ADVANCE)
    end

    if topHealing and topHealingValue > 0 then
        broadcastMessage("[War Castle] Top Heal: " .. topHealing.name .. " (" .. topHealingValue .. ")", MESSAGE_EVENT_ADVANCE)
    end
end

function WAR_CASTLE.finishByCrystal(winnerTeam, killerName)
    if WAR_CASTLE.state ~= 3 then
        return
    end

    EventJoinWindow.close("war_castle")

    WAR_CASTLE.state = 4
    WAR_CASTLE.cancelScheduledEvents()

    broadcastMessage(string.format("[War Castle] Team %s won by destroying the main crystal! Final hit by %s.", winnerTeam, killerName), MESSAGE_EVENT_ADVANCE)
    WAR_CASTLE.broadcastTopStats()

    if WAR_CASTLE_PODIUM and WAR_CASTLE_PODIUM.updateFromEvent then
        local ok, err = pcall(function()
            WAR_CASTLE_PODIUM.updateFromEvent()
        end)

        if not ok then
            print("[WAR_CASTLE] podium update error: " .. tostring(err))
        end
    else
        print("[WAR_CASTLE] WAR_CASTLE_PODIUM not loaded")
    end

    WAR_CASTLE.rewardWinners(winnerTeam)
    WAR_CASTLE.removeAllCrystals()
    WAR_CASTLE.kickAllToTemple()
    WAR_CASTLE.reset()
end

function WAR_CASTLE.finishByTime()
    if WAR_CASTLE.state ~= 3 then
        return
    end

    EventJoinWindow.close("war_castle")

    WAR_CASTLE.state = 4
    WAR_CASTLE.cancelScheduledEvents()

    local winnerTeam, reason = WAR_CASTLE.resolveWinnerByTime()

    broadcastMessage(
        string.format("[War Castle] Time is up. Winner: team %s by %s.", winnerTeam, reason),
        MESSAGE_EVENT_ADVANCE
    )

    WAR_CASTLE.broadcastTopStats()

    if WAR_CASTLE_PODIUM and WAR_CASTLE_PODIUM.updateFromEvent then
        local ok, err = pcall(function()
            WAR_CASTLE_PODIUM.updateFromEvent()
        end)

        if not ok then
            print("[WAR_CASTLE] podium update error: " .. tostring(err))
        end
    else
        print("[WAR_CASTLE] WAR_CASTLE_PODIUM not loaded")
    end

    WAR_CASTLE.rewardWinners(winnerTeam)
    WAR_CASTLE.removeAllCrystals()
    WAR_CASTLE.kickAllToTemple()
    WAR_CASTLE.reset()
end

function WAR_CASTLE.getDeathCount(player)
    if not player then
        return 0
    end
    return WAR_CASTLE.deathCount[player:getGuid()] or 0
end

function WAR_CASTLE.registerDeath(player)
    if not player then
        return 0
    end
    local guid = player:getGuid()
    local current = (WAR_CASTLE.deathCount[guid] or 0) + 1
    WAR_CASTLE.deathCount[guid] = current
    return current
end

function WAR_CASTLE.getTeamSpawn(team)
    if team == "A" then
        return WAR_CASTLE.teamASpawn
    end

    return WAR_CASTLE.teamBSpawn
end

function WAR_CASTLE.openRegistration()
    if WAR_CASTLE.isBusy() then
        return false
    end

    WAR_CASTLE.reset()

    WAR_CASTLE.state = 1
    WAR_CASTLE.queueTurn = "A"
    WAR_CASTLE.teamA = {}
    WAR_CASTLE.teamB = {}
    WAR_CASTLE.stats = {}
    WAR_CASTLE.deathCount = {}

    local created = WAR_CASTLE.createEntryTeleport()
    if not created then
        WAR_CASTLE.reset()
        return false
    end

    broadcastMessage(
        "[War Castle] Registration is open for " .. WAR_CASTLE.registrationMinutes .. " minutes! The teleport is located in the My Project Hall.",
        MESSAGE_STATUS_WARNING
    )

    WAR_CASTLE.scheduledEvents.start = addEvent(function()
        if WAR_CASTLE.state == 1 then
            WAR_CASTLE.state = 2
            WAR_CASTLE.start()
        end
    end, WAR_CASTLE.registrationMinutes * 60 * 1000)

    return true
end