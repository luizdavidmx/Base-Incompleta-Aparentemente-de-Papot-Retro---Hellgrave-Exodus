function onSay(player, words, param)
    local cityMap = {
        [1] = "Venore",     -- Sunday
        [2] = "Ankrahmun",  -- Monday
        [3] = "Darashia",   -- Tuesday
        [4] = "Edron",      -- Wednesday
        [5] = "Carlin",     -- Thursday
        [6] = "Thais",      -- Friday
        [7] = "Ab'Dendriel" -- Saturday
    }

    local currentTime = os.date("*t")
    local day = currentTime.wday
    local hour = currentTime.hour

    if hour < 7 then
        day = day - 1

        if day == 0 then
            day = 7
        end
    end

    local city = cityMap[day]

    if city then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "Rashid is in " .. city .. ".")
    else
        player:sendTextMessage(MESSAGE_INFO_DESCR, "Cannot determine where Rashid is.")
    end

    return false
end