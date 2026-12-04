local doubleExp = Action()

local EXP_STORAGE = 6000
local DAILY_STORAGE = 98652141

local BONUS_TIME = 3600 -- 1 hora
local RESET_HOUR = 7 -- 7 horas da manhã

local function getNextDailyReset()
    local now = os.time()
    local date = os.date("*t", now)

    local resetTime = os.time({
        year = date.year,
        month = date.month,
        day = date.day,
        hour = RESET_HOUR,
        min = 0,
        sec = 0
    })

    if now >= resetTime then
        resetTime = resetTime + 24 * 60 * 60
    end

    return resetTime
end

local function formatTime(seconds)
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)

    if hours > 0 then
        return hours .. "h " .. minutes .. "min"
    end

    return minutes .. "min"
end

function doubleExp.onUse(player, item)
    local now = os.time()
    local dailyStorage = player:getStorageValue(DAILY_STORAGE)

    if dailyStorage > now then
        local remaining = dailyStorage - now
        player:sendTextMessage(
            MESSAGE_INFO_DESCR,
            "You can only use this potion once per day. You can use it again in " .. formatTime(remaining) .. "."
        )
        return true
    end

    local playerStorage = player:getStorageValue(EXP_STORAGE)

    if playerStorage < now then
        player:setStorageValue(EXP_STORAGE, now + BONUS_TIME)
        player:sendTextMessage(
            MESSAGE_INFO_DESCR,
            "You have received 1 hour of +20% Exp, type: !exp to show the remaining time."
        )
    else
        player:setStorageValue(EXP_STORAGE, playerStorage + BONUS_TIME)
        player:sendTextMessage(
            MESSAGE_INFO_DESCR,
            "You added +1 hour of +20% Exp, type: !exp to show the remaining time."
        )
    end

    player:setStorageValue(DAILY_STORAGE, getNextDailyReset())
    item:remove(1)
    return true
end

doubleExp:id(28408)
doubleExp:register()