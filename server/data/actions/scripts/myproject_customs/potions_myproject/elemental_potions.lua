local POTION_CONFIG = {
    bonusPercent = 10,
    durationSeconds = 60 * 60,

    [28389] = {name = "death potion", combatType = COMBAT_DEATHDAMAGE, storage = 985641},
    [28390] = {name = "energy potion", combatType = COMBAT_ENERGYDAMAGE, storage = 985642},
    [28391] = {name = "flame potion", combatType = COMBAT_FIREDAMAGE, storage = 985643},
    [28392] = {name = "frozen potion", combatType = COMBAT_ICEDAMAGE, storage = 985644},
    [28393] = {name = "physical potion", combatType = COMBAT_PHYSICALDAMAGE, storage = 985645}
}

local function getCombatName(combatType)
    if combatType == COMBAT_FIREDAMAGE then
        return "fire"
    elseif combatType == COMBAT_ICEDAMAGE then
        return "ice"
    elseif combatType == COMBAT_DEATHDAMAGE then
        return "death"
    elseif combatType == COMBAT_ENERGYDAMAGE then
        return "energy"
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

    local current = player:getElementDamageBonus(combatType)
    if current >= percent then
        player:addElementDamageBonus(combatType, -percent)
    else
        player:setElementDamageBonus(combatType, 0)
    end

    player:setStorageValue(storage, -1)
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Your " .. getCombatName(combatType) .. " damage bonus has expired.")
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local potion = POTION_CONFIG[item.itemid]
    if not potion then
        return false
    end

    local now = os.time()
    local expires = player:getStorageValue(potion.storage)

    if expires > now then
        player:sendCancelMessage("You already have an active " .. potion.name .. ".")
        player:getPosition():sendMagicEffect(CONST_ME_POFF)
        return true
    end

    if expires > 0 and expires <= now then
        player:setStorageValue(potion.storage, -1)
    end

    player:addElementDamageBonus(potion.combatType, POTION_CONFIG.bonusPercent)
    player:setStorageValue(potion.storage, now + POTION_CONFIG.durationSeconds)

    addEvent(
        removeElementBonus,
        POTION_CONFIG.durationSeconds * 1000,
        player:getId(),
        potion.combatType,
        POTION_CONFIG.bonusPercent,
        potion.storage
    )

    player:sendTextMessage(
        MESSAGE_STATUS_CONSOLE_BLUE,
        "You activated " .. potion.name .. ": +" .. POTION_CONFIG.bonusPercent .. "% " .. getCombatName(potion.combatType) .. " damage for 1 hour."
    )

    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_RED)
    item:remove(1)
    return true
end