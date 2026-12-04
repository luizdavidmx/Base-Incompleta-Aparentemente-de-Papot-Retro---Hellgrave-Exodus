function onSay(player, words, param)
    local redFragLimit = 3
    local banFragLimit = 5

    local activeFrags = player:getStorageValue(10010)
    if activeFrags == -1 then
        activeFrags = 0
    end

    if activeFrags == 0 then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "You have 0 unjustified kills.\nYour unjustified kills reset at every server save.")
        return false
    end

    local redLeft = math.max(0, redFragLimit - activeFrags)
    local banLeft = math.max(0, banFragLimit - activeFrags)

    local message = "You have " .. activeFrags .. " unjustified kill" .. (activeFrags > 1 and "s" or "") .. ".\n"

    if redLeft == 0 then
        message = message .. "You are already Red Skull!\n"
    else
        message = message .. "You need " .. redLeft .. " more unjustified kill" .. (redLeft > 1 and "s" or "") .. " to receive Red Skull.\n"
    end

    if banLeft == 0 then
        message = message .. "You will be banned!\n"
    else
        message = message .. "You need " .. banLeft .. " more unjustified kill" .. (banLeft > 1 and "s" or "") .. " to be banned.\n"
    end

    message = message .. "Your unjustified kills reset at every server save."

    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, message)
    return false
end
