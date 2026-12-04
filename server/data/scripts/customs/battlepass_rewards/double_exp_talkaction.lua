local expCheck = TalkAction("!exp")

local function formatTimeLeft(seconds)
    seconds = math.max(0, tonumber(seconds) or 0)

    local days = math.floor(seconds / 86400)
    seconds = seconds % 86400

    local hours = math.floor(seconds / 3600)
    seconds = seconds % 3600

    local minutes = math.floor(seconds / 60)
    local secs = seconds % 60

    if days > 0 then
        return string.format("%d days, %02d hours, %02d minutes and %02d seconds", days, hours, minutes, secs)
    end

    if hours > 0 then
        return string.format("%02d hours, %02d minutes and %02d seconds", hours, minutes, secs)
    end

    if minutes > 0 then
        return string.format("%02d minutes and %02d seconds", minutes, secs)
    end

    return string.format("%02d seconds", secs)
end

function expCheck.onSay(player, words)
    local expStorage = 6000
    local boostEnd = player:getStorageValue(expStorage)
    local remaining = boostEnd - os.time()

    if remaining > 0 then
        player:sendTextMessage(
            MESSAGE_INFO_DESCR,
            "Remaining boost time: " .. formatTimeLeft(remaining) .. "."
        )
    else
        player:sendTextMessage(
            MESSAGE_INFO_DESCR,
            "You don't have any current EXP boost enhancement."
        )
    end

    return false
end

expCheck:separator(" ")
expCheck:register()