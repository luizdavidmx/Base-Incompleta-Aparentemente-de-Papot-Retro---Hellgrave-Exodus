local BLESSINGS = {
    [1] = "The Spiritual Shielding",
    [2] = "The Embrace of Tibia",
    [3] = "The Fire of the Suns",
    [4] = "The Wisdom of Solitude",
    [5] = "The Spark of the Phoenix"
}

function onUse(player, item, fromPosition, itemEx, toPosition, isHotkey)

    local hasAllBlessings = true

    for blessId in pairs(BLESSINGS) do
        if not player:hasBlessing(blessId) then
            hasAllBlessings = false
            break
        end
    end

    if hasAllBlessings then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You already have all 5 blessings.")
        player:getPosition():sendMagicEffect(CONST_ME_POFF)
        return false
    end

    for blessId in pairs(BLESSINGS) do
        player:addBlessing(blessId)
    end

    item:remove(1)

    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have received all 5 blessings: The Spiritual Shielding, The Embrace of Tibia, The Fire of the Suns, The Wisdom of Solitude and The Spark of the Phoenix.")

    return true
end