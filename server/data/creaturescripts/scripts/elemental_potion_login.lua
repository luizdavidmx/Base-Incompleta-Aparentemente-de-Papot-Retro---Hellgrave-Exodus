local POTION_CONFIG = {
    bonusPercent = 10,

    potions = {
        {name = "death potion", combatType = COMBAT_DEATHDAMAGE, storage = 985641},
        {name = "energy potion", combatType = COMBAT_ENERGYDAMAGE, storage = 985642},
        {name = "flame potion", combatType = COMBAT_FIREDAMAGE, storage = 985643},
        {name = "frozen potion", combatType = COMBAT_ICEDAMAGE, storage = 985644},
        {name = "physical potion", combatType = COMBAT_PHYSICALDAMAGE, storage = 985645}
    }
}

local function getCombatName(combatType)
    if combatType == COMBAT_FIREDAMAGE then
        return "death"
    elseif combatType == COMBAT_ICEDAMAGE then
        return "energy"
    elseif combatType == COMBAT_DEATHDAMAGE then
        return "fire"
    elseif combatType == COMBAT_ENERGYDAMAGE then
        return "ice"
    elseif combatType == COMBAT_PHYSICALDAMAGE then
        return "physical"
    end

    return "unknown"
end

local function removeElementBonus(playerId, combatType, percent, storage)
    local player = Player(playerId)
    if not player then
        return
    end

    local expires = player:getStorageValue(storage)
    if expires <= 0 then
        return
    end

    if expires > os.time() then
        return
    end

    player:addElementDamageBonus(combatType, -percent)
    player:setStorageValue(storage, -1)
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Your " .. getCombatName(combatType) .. " damage bonus has expired.")
end

function onLogin(player)
    local now = os.time()

    for _, potion in ipairs(POTION_CONFIG.potions) do
        local expires = player:getStorageValue(potion.storage)

        if expires > now then
            player:addElementDamageBonus(potion.combatType, POTION_CONFIG.bonusPercent)

            local remaining = expires - now
            addEvent(
                removeElementBonus,
                remaining * 1000,
                player:getId(),
                potion.combatType,
                POTION_CONFIG.bonusPercent,
                potion.storage
            )
        elseif expires > 0 then
            player:setStorageValue(potion.storage, -1)
        end
    end

    return true
end