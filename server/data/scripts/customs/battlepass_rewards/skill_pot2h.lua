local doubleSkill = Action()

local SKILL_STORAGE = 6001
local DAILY_STORAGE = 9839291

local BONUS_TIME = 7200 -- 2 horas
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

    -- Se já passou das 7 da manhã hoje, o próximo reset é amanhã às 7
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

function doubleSkill.onUse(player, item)
    local now = os.time()
    local dailyStorage = player:getStorageValue(DAILY_STORAGE)

    if dailyStorage > now then
        local remaining = dailyStorage - now
        player:sendTextMessage(
            MESSAGE_INFO_DESCR,
            "You can only use this skill potion once per day. You can use it again in " .. formatTime(remaining) .. "."
        )
        return true
    end

    local playerStorage = player:getStorageValue(SKILL_STORAGE)

    if playerStorage < now then
        player:setStorageValue(SKILL_STORAGE, now + BONUS_TIME)
        player:sendTextMessage(
            MESSAGE_INFO_DESCR,
            "You have received 2 hours of +20% Skills, type: !skill to show the remaining time."
        )
    else
        player:setStorageValue(SKILL_STORAGE, playerStorage + BONUS_TIME)
        player:sendTextMessage(
            MESSAGE_INFO_DESCR,
            "You added +2 hours of +20% Skills, type: !skill to show the remaining time."
        )
    end

    player:setStorageValue(DAILY_STORAGE, getNextDailyReset())
    item:remove(1)
    return true
end

doubleSkill:id(28411)
doubleSkill:register()