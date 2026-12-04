local allowedDays = {
    [0] = false, -- Sunday
    [1] = false, -- Monday
    [2] = false, -- Tuesday
    [3] = false,  -- Wednesday
    [4] = false,  -- Thursday
    [5] = true, -- Friday
    [6] = false  -- Saturday
}

function onTime(interval)
    local currentDay = tonumber(os.date("%w"))

    if not allowedDays[currentDay] then
        return true
    end

    if WAR_CASTLE.isBusy() then
        return true
    end

    WAR_CASTLE.reset()

    WAR_CASTLE.state = 1
    WAR_CASTLE.createEntryTeleport()

    broadcastMessage(
        "[War Castle] The teleport has been opened for " .. WAR_CASTLE.registrationMinutes .. " minutes in My Project Hall. Enter to participate. Minimum level: " .. WAR_CASTLE.minLevel .. ".",
        MESSAGE_EVENT_ADVANCE
    )

    local totalMs = WAR_CASTLE.registrationMinutes * 60 * 1000

    -- Aviso: faltando 10 minutos
    local delay10 = totalMs - (10 * 60 * 1000)
    if delay10 > 0 then
        WAR_CASTLE.scheduledEvents.warning10 = addEvent(function()
            if WAR_CASTLE.state ~= 1 and WAR_CASTLE.state ~= 2 then
                return
            end
            broadcastMessage("[War Castle] The teleport will close in 10 minutes.", MESSAGE_EVENT_ADVANCE)
        end, delay10)
    end

    -- Aviso: faltando 5 minutos
    local delay5 = totalMs - (5 * 60 * 1000)
    if delay5 > 0 then
        WAR_CASTLE.scheduledEvents.warning5 = addEvent(function()
            if WAR_CASTLE.state ~= 1 and WAR_CASTLE.state ~= 2 then
                return
            end
            broadcastMessage("[War Castle] The teleport will close in 5 minutes.", MESSAGE_EVENT_ADVANCE)
        end, delay5)
    end

    -- Aviso: faltando 1 minuto
    local delay1 = totalMs - (1 * 60 * 1000)
    if delay1 > 0 then
        WAR_CASTLE.scheduledEvents.warning1 = addEvent(function()
            if WAR_CASTLE.state ~= 1 and WAR_CASTLE.state ~= 2 then
                return
            end
            WAR_CASTLE.state = 2
            broadcastMessage("[War Castle] The teleport will close in 1 minute!", MESSAGE_EVENT_ADVANCE)
        end, delay1)
    end

    -- Início do evento
    WAR_CASTLE.scheduledEvents.start = addEvent(function()
        if WAR_CASTLE.state ~= 1 and WAR_CASTLE.state ~= 2 then
            return
        end

        WAR_CASTLE.removeEntryTeleport()

        local aCount = WAR_CASTLE.getTeamCount("A")
        local bCount = WAR_CASTLE.getTeamCount("B")

        if aCount == 0 or bCount == 0 then
            broadcastMessage("[War Castle] Event canceled due to lack of players on one of the teams.", MESSAGE_EVENT_ADVANCE)
            WAR_CASTLE.kickAllToTemple()
            WAR_CASTLE.reset()
            return
        end

        broadcastMessage(
            "[War Castle] Teams are set! Team A: " .. aCount .. " player(s) | Team B: " .. bCount .. " player(s).",
            MESSAGE_EVENT_ADVANCE
        )

        WAR_CASTLE.start()
    end, totalMs)

    return true
end