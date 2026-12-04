EVENT_JOIN_WINDOW_OPCODE = 201

EventJoinWindow = EventJoinWindow or {}
EventJoinWindow.active = EventJoinWindow.active or {}
EventJoinWindow.events = EventJoinWindow.events or {}
EventJoinWindow.pending = EventJoinWindow.pending or {}

local EVENT_JOIN_WINDOW_CHECK_INTERVAL = 2000

local function cleanText(text)
    text = tostring(text or "")
    text = text:gsub("|", " ")
    text = text:gsub(",", " ")
    text = text:gsub("\n", " ")
    text = text:gsub("\r", " ")
    return text
end

local function sendOpcode(player, message)
    if not player or not player:isPlayer() then
        return
    end

    player:sendExtendedOpcode(EVENT_JOIN_WINDOW_OPCODE, tostring(message))
end

local function isInBattle(player)
    if not player or not player:isPlayer() then
        return false
    end

    return player:getCondition(CONDITION_INFIGHT, CONDITIONID_DEFAULT) ~= nil
end

local function isInNoPvpZone(player)
    if not player or not player:isPlayer() then
        return false
    end

    local tile = player:getTile()
    if not tile then
        return false
    end

    return tile:hasFlag(TILESTATE_NOPVPZONE)
end

local function getActiveEvent(id)
    local data = EventJoinWindow.active[id]
    if not data then
        return nil
    end

    if data.endsAt <= os.time() then
        EventJoinWindow.active[id] = nil
        return nil
    end

    return data
end

local function sendOpenToPlayer(player, id)
    local data = getActiveEvent(id)
    if not data then
        return false
    end

    local payload = "OPEN|" .. cleanText(id) .. "," .. cleanText(data.name) .. "," .. data.endsAt
    sendOpcode(player, payload)
    return true
end

local function removePending(playerId, id)
    if not EventJoinWindow.pending[playerId] then
        return
    end

    EventJoinWindow.pending[playerId][id] = nil

    if next(EventJoinWindow.pending[playerId]) == nil then
        EventJoinWindow.pending[playerId] = nil
    end
end

local function trySendPending(playerId, id)
    local pendingEvents = EventJoinWindow.pending[playerId]
    if not pendingEvents or not pendingEvents[id] then
        return
    end

    local player = Player(playerId)
    if not player or not player:isPlayer() then
        EventJoinWindow.pending[playerId] = nil
        return
    end

    local data = getActiveEvent(id)
    if not data then
        removePending(playerId, id)
        return
    end

    if isInBattle(player) or isInNoPvpZone(player) then
        addEvent(trySendPending, EVENT_JOIN_WINDOW_CHECK_INTERVAL, playerId, id)
        return
    end

    removePending(playerId, id)
    sendOpenToPlayer(player, id)
end

local function sendOpenOrQueue(player, id)
    if not player or not player:isPlayer() then
        return false
    end

    local data = getActiveEvent(id)
    if not data then
        return false
    end

    if isInBattle(player) or isInNoPvpZone(player) then
        local playerId = player:getId()

        EventJoinWindow.pending[playerId] = EventJoinWindow.pending[playerId] or {}

        if not EventJoinWindow.pending[playerId][id] then
            EventJoinWindow.pending[playerId][id] = true
            addEvent(trySendPending, EVENT_JOIN_WINDOW_CHECK_INTERVAL, playerId, id)
        end

        return false
    end

    return sendOpenToPlayer(player, id)
end

function EventJoinWindow.register(config)
    if not config or not config.id then
        return false
    end

    EventJoinWindow.events[config.id] = config
    return true
end

function EventJoinWindow.open(id, duration)
    local cfg = EventJoinWindow.events[id]
    if not cfg then
        print("[EventJoinWindow] Event not registered: " .. tostring(id))
        return false
    end

    duration = tonumber(duration) or 300

    local name = cfg.name or id
    local endsAt = os.time() + duration

    EventJoinWindow.active[id] = {
        id = id,
        name = name,
        endsAt = endsAt,
        duration = duration
    }

    for _, player in ipairs(Game.getPlayers()) do
        sendOpenOrQueue(player, id)
    end

    return true
end

function EventJoinWindow.close(id)
    EventJoinWindow.active[id] = nil

    for playerId, events in pairs(EventJoinWindow.pending) do
        events[id] = nil

        if next(events) == nil then
            EventJoinWindow.pending[playerId] = nil
        end
    end

    local payload = "CLOSE|" .. cleanText(id)

    for _, player in ipairs(Game.getPlayers()) do
        sendOpcode(player, payload)
    end

    return true
end

function EventJoinWindow.sendActiveToPlayer(player)
    if not player or not player:isPlayer() then
        return false
    end

    for id, data in pairs(EventJoinWindow.active) do
        if data.endsAt > os.time() then
            sendOpenOrQueue(player, id)
        else
            EventJoinWindow.active[id] = nil
        end
    end

    return true
end

function EventJoinWindow.sendMessage(player, id, message)
    sendOpcode(player, "MESSAGE|" .. cleanText(id) .. "," .. cleanText(message))
end

function EventJoinWindow.join(player, id)
    if not player or not player:isPlayer() then
        return false
    end

    local active = EventJoinWindow.active[id]
    local cfg = EventJoinWindow.events[id]

    if not active or not cfg or active.endsAt <= os.time() then
        EventJoinWindow.sendMessage(player, id, "This event is no longer available.")
        player:sendCancelMessage("This event is no longer available.")
        return false
    end

    if player:getCondition(CONDITION_INFIGHT, CONDITIONID_DEFAULT) then
        EventJoinWindow.sendMessage(player, id, "You cannot join while you are in battle.")
        player:sendCancelMessage("You cannot join this event while you are in battle.")
        return false
    end

    if isInNoPvpZone(player) then
        EventJoinWindow.sendMessage(player, id, "You cannot join this event from this area.")
        player:sendCancelMessage("You cannot join this event from this area.")
        return false
    end

    if cfg.canJoin then
        local allowed, message = cfg.canJoin(player)

        if not allowed then
            EventJoinWindow.sendMessage(player, id, message or "You cannot join this event right now.")
            player:sendCancelMessage(message or "You cannot join this event right now.")
            return false
        end
    end

    if cfg.onJoin then
        local joined, message = cfg.onJoin(player)

        if not joined then
            EventJoinWindow.sendMessage(player, id, message or "You cannot join this event right now.")
            player:sendCancelMessage(message or "You cannot join this event right now.")
            return false
        end
    elseif cfg.position then
        player:teleportTo(cfg.position)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
    else
        EventJoinWindow.sendMessage(player, id, "Event destination not configured.")
        player:sendCancelMessage("Event destination not configured.")
        return false
    end

    sendOpcode(player, "JOINED|" .. cleanText(id))
    return true
end