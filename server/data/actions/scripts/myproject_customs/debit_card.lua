local DEBIT_CARD_ID = 27634

local function formatNumber(value)
    value = tonumber(value) or 0

    local formatted = tostring(value)
    while true do
        local newFormatted, count = formatted:gsub("^(-?%d+)(%d%d%d)", "%1.%2")
        formatted = newFormatted

        if count == 0 then
            break
        end
    end

    return formatted
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if item:getId() ~= DEBIT_CARD_ID then
        return false
    end

    local bankBalance = player:getBankBalance()

    player:sendTextMessage(MESSAGE_INFO_DESCR, "DEBIT CARD LIMIT: " .. formatNumber(bankBalance) .. " gold.")
    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)

    return true
end