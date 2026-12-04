-- Bosses -->
--<action actionid="17269" script="boss.lua" />
---<action actionid="17270" script="boss1.lua" />
--<action actionid="17271" script="boss2.lua" />

local config = {
    [17269] = {
        bossName = "Venomous Beast",
        keyPlayerPositions = {
            Position(33300, 31569, 7),
            Position(33301, 31569, 7),
            Position(33300, 31570, 7),
            Position(33301, 31570, 7)
        },
        newPosition = Position(33316, 31516, 7),
        centerPosition = Position(33283, 31528, 7),
        exitPosition = Position(33301, 31569, 7),
        dungeonTimeLimit = 1800,
        bossPosition = Position(33244, 31523, 7)
    }
}

local function hasPlayersInRoom(centerPosition, rangeX, rangeY)
    local spectators = Game.getSpectators(centerPosition, false, false, rangeX, rangeX, rangeY, rangeY)
    for _, spectator in ipairs(spectators) do
        if spectator:isPlayer() then
            return true
        end
    end
    return false
end

local function clearMonsters(centerPosition, rangeX, rangeY)
    local spectators = Game.getSpectators(centerPosition, false, false, rangeX, rangeX, rangeY, rangeY)
    for _, spectator in ipairs(spectators) do
        if spectator:isMonster() then
            spectator:remove()
        end
    end
end

local function resetDungeonIfEmpty(cfg)
    addEvent(function()
        if not hasPlayersInRoom(cfg.centerPosition, 47, 30) then
            print("[Boss] The dungeon was reset because it became empty.")
            clearMonsters(cfg.centerPosition, 47, 30)
        else
            resetDungeonIfEmpty(cfg)
        end
    end, 1000)
end

local function kickPlayersFromDungeon(cfg)
    addEvent(function()
        local spectators = Game.getSpectators(cfg.centerPosition, false, false, 47, 47, 30, 30)
        for _, spectator in ipairs(spectators) do
            if spectator:isPlayer() then
                spectator:teleportTo(cfg.exitPosition)
                cfg.exitPosition:sendMagicEffect(CONST_ME_TELEPORT)
                spectator:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Time is up! You have been removed from the Boss.")
            end
        end
        clearMonsters(cfg.centerPosition, 47, 30)
        print("[Boss] Time expired, dungeon has been reset.")
    end, cfg.dungeonTimeLimit * 1000)
end

function onUse(player, item, fromPosition, toPosition, isHotkey)
    if item.itemid == 2772 then
        item:transform(2773)
    elseif item.itemid == 2773 then
        item:transform(2772)
    end

    item:setActionId(item.actionid)

    local cfg = config[item.actionid]
    if not cfg then
        return true
    end

    if hasPlayersInRoom(cfg.centerPosition, 47, 30) then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "A boss fight is already in progress.")
        return true
    end

    local playersToTeleport = {}
    for _, pos in ipairs(cfg.keyPlayerPositions) do
        local target = Tile(pos):getTopCreature()
        if target and target:isPlayer() then
            if target:getItemCount(2549) < 1 then
                target:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You need a Boss Token to enter.")
            else
                table.insert(playersToTeleport, target)
            end
        end
    end

    if #playersToTeleport == 0 then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "No valid players with the required item were found in the entry positions.")
        return true
    end

    for _, tpPlayer in ipairs(playersToTeleport) do
        if tpPlayer:removeItem(2549, 1) then
            tpPlayer:teleportTo(cfg.newPosition)
            cfg.newPosition:sendMagicEffect(CONST_ME_TELEPORT)
        else
            tpPlayer:sendTextMessage(MESSAGE_INFO_DESCR, "You no longer have the Boss Token.")
        end
    end

    clearMonsters(cfg.centerPosition, 47, 30)
    Game.createMonster(cfg.bossName, cfg.bossPosition)

    resetDungeonIfEmpty(cfg)
    kickPlayersFromDungeon(cfg)
    return true
end
