MONK_OPCODE = 78

MonkSystem = {
    STORAGE_HARMONY = 3463465,
    STORAGE_SERENE_UNTIL = 3644354,

    MAX_HARMONY = 5,

    VOCATION_ID = 9,
    PROMOTED_VOCATION_ID = 10,

    SERENE_CHECK_RANGE_X = 7,
    SERENE_CHECK_RANGE_Y = 7,
    SERENE_MONSTER_RANGE = 1,
    SERENE_MAX_MONSTERS = 8,

    PASSIVE_HEAL_BASE = 23,
    PASSIVE_HEAL_LEVEL = 0.35,
    PASSIVE_HEAL_MAGIC = 3.0,
    PASSIVE_HEAL_PER_HARMONY = 1.0
}

MonkSystem.HARMONY_BONUS = {
    [0] = 0,
    [1] = 7,
    [2] = 14,
    [3] = 28,
    [4] = 56,
    [5] = 112
}

function MonkSystem.isMonk(player)
    if not player then
        return false
    end

    local vocation = player:getVocation()
    if not vocation then
        return false
    end

    local vocationId = vocation:getId()

    return vocationId == MonkSystem.VOCATION_ID or vocationId == MonkSystem.PROMOTED_VOCATION_ID
end

function MonkSystem.getHarmony(player)
    if not player then
        return 0
    end

    local value = player:getStorageValue(MonkSystem.STORAGE_HARMONY)

    if value < 0 then
        return 0
    end

    if value > MonkSystem.MAX_HARMONY then
        return MonkSystem.MAX_HARMONY
    end

    return value
end

function MonkSystem.setHarmony(player, amount)
    if not player then
        return false
    end

    amount = tonumber(amount) or 0

    if amount < 0 then
        amount = 0
    end

    if amount > MonkSystem.MAX_HARMONY then
        amount = MonkSystem.MAX_HARMONY
    end

    player:setStorageValue(MonkSystem.STORAGE_HARMONY, amount)
    MonkSystem.sendHarmony(player)

    return true
end

function MonkSystem.getPartyMembersIncludingSelf(player)
    local members = {}

    if not player then
        return members
    end

    table.insert(members, player)

    local party = player:getParty()
    if not party then
        return members
    end

    local leader = party:getLeader()
    if leader and leader:isPlayer() and leader:getId() ~= player:getId() then
        table.insert(members, leader)
    end

    local partyMembers = party:getMembers()
    if partyMembers then
        for _, member in ipairs(partyMembers) do
            if member and member:isPlayer() then
                local exists = false

                for _, added in ipairs(members) do
                    if added:getId() == member:getId() then
                        exists = true
                        break
                    end
                end

                if not exists then
                    table.insert(members, member)
                end
            end
        end
    end

    return members
end

function MonkSystem.getLowestHealthPartyMember(player)
    if not player then
        return nil
    end

    local members = MonkSystem.getPartyMembersIncludingSelf(player)
    local lowestTarget = player
    local lowestPercent = 100

    for _, member in ipairs(members) do
        if member and member:isPlayer() and member:getHealth() > 0 then
            local maxHealth = member:getMaxHealth()

            if maxHealth and maxHealth > 0 then
                local percent = (member:getHealth() * 100) / maxHealth

                if percent < lowestPercent then
                    lowestPercent = percent
                    lowestTarget = member
                end
            end
        end
    end

    return lowestTarget
end

function MonkSystem.getPassiveHealAmount(player, harmonyAmount)
    if not player then
        return 0
    end

    harmonyAmount = tonumber(harmonyAmount) or 1

    if harmonyAmount < 1 then
        harmonyAmount = 1
    end

    local level = player:getLevel() or 1
    local magicLevel = player:getMagicLevel() or 0

    local heal = MonkSystem.PASSIVE_HEAL_BASE
    heal = heal + (level * MonkSystem.PASSIVE_HEAL_LEVEL)
    heal = heal + (magicLevel * MonkSystem.PASSIVE_HEAL_MAGIC)
    heal = heal * (harmonyAmount * MonkSystem.PASSIVE_HEAL_PER_HARMONY)

    if MonkSystem.isSerene(player) then
        local harmony = MonkSystem.getHarmony(player)
        local bonus = MonkSystem.HARMONY_BONUS[harmony] or 0
        bonus = bonus * 2
        heal = heal + ((heal * bonus) / 100)
    end

    return math.max(1, math.floor(heal))
end

function MonkSystem.doPassiveHeal(player, harmonyAmount)
    if not player then
        return false
    end

    if not MonkSystem.isMonk(player) then
        return false
    end

    harmonyAmount = tonumber(harmonyAmount) or 1

    if harmonyAmount <= 0 then
        return false
    end

    local target = MonkSystem.getLowestHealthPartyMember(player)
    if not target then
        target = player
    end

    local heal = MonkSystem.getPassiveHealAmount(player, harmonyAmount)

    if heal <= 0 then
        return false
    end

    target:addHealth(heal)
    target:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)

    return true
end

function MonkSystem.addHarmony(player, amount)
    if not player then
        return false
    end

    if not MonkSystem.isMonk(player) then
        return false
    end

    amount = tonumber(amount) or 1

    local current = MonkSystem.getHarmony(player)
    local newAmount = current + amount

    if newAmount > MonkSystem.MAX_HARMONY then
        newAmount = MonkSystem.MAX_HARMONY
    end

    local addedAmount = newAmount - current

    MonkSystem.setHarmony(player, newAmount)

    if addedAmount > 0 then
        MonkSystem.doPassiveHeal(player, addedAmount)
    end

    return true
end

function MonkSystem.removeHarmony(player, amount)
    if not player then
        return false
    end

    if not MonkSystem.isMonk(player) then
        return false
    end

    amount = tonumber(amount) or 1

    local current = MonkSystem.getHarmony(player)
    local newAmount = current - amount

    if newAmount < 0 then
        newAmount = 0
    end

    local spentAmount = current - newAmount

    if spentAmount > 0 then
        MonkSystem.doPassiveHeal(player, spentAmount)
    end

    MonkSystem.setHarmony(player, newAmount)

    return true
end

function MonkSystem.resetHarmony(player)
    if not player then
        return false
    end

    if not MonkSystem.isMonk(player) then
        return false
    end

    local current = MonkSystem.getHarmony(player)

    if current > 0 then
        MonkSystem.doPassiveHeal(player, current)
    end

    return MonkSystem.setHarmony(player, 0)
end

function MonkSystem.setMaxHarmony(player)
    if not player then
        return false
    end

    return MonkSystem.setHarmony(player, MonkSystem.MAX_HARMONY)
end

function MonkSystem.getSpectatorsAround(player)
    if not player then
        return {}
    end

    local position = player:getPosition()

    return Game.getSpectators(
        position,
        false,
        false,
        MonkSystem.SERENE_CHECK_RANGE_X,
        MonkSystem.SERENE_CHECK_RANGE_X,
        MonkSystem.SERENE_CHECK_RANGE_Y,
        MonkSystem.SERENE_CHECK_RANGE_Y
    )
end

function MonkSystem.isAlone(player)
    if not player then
        return false
    end

    return player:getParty() == nil
end

function MonkSystem.getMonstersAround(player)
    if not player then
        return 0
    end

    local count = 0
    local playerPosition = player:getPosition()
    local spectators = MonkSystem.getSpectatorsAround(player)

    for _, creature in ipairs(spectators) do
        if creature and creature:isMonster() then
            local monsterPosition = creature:getPosition()

            if monsterPosition.z == playerPosition.z then
                local distanceX = math.abs(monsterPosition.x - playerPosition.x)
                local distanceY = math.abs(monsterPosition.y - playerPosition.y)

                if distanceX <= MonkSystem.SERENE_MONSTER_RANGE and distanceY <= MonkSystem.SERENE_MONSTER_RANGE then
                    count = count + 1
                end
            end
        end
    end

    return count
end

function MonkSystem.isNaturalSerene(player)
    if not player then
        return false
    end

    if not MonkSystem.isMonk(player) then
        return false
    end

    --if not MonkSystem.isAlone(player) then
    --    return false
    --end

    if MonkSystem.getMonstersAround(player) > MonkSystem.SERENE_MAX_MONSTERS then
        return false
    end

    return true
end

function MonkSystem.setForcedSerene(player, seconds)
    if not player then
        return false
    end

    seconds = tonumber(seconds) or 7

    if seconds < 1 then
        seconds = 1
    end

    player:setStorageValue(MonkSystem.STORAGE_SERENE_UNTIL, os.time() + seconds)
    MonkSystem.sendHarmony(player)

    return true
end

function MonkSystem.clearForcedSerene(player)
    if not player then
        return false
    end

    player:setStorageValue(MonkSystem.STORAGE_SERENE_UNTIL, 0)
    MonkSystem.sendHarmony(player)

    return true
end

function MonkSystem.isForcedSerene(player)
    if not player then
        return false
    end

    local sereneUntil = player:getStorageValue(MonkSystem.STORAGE_SERENE_UNTIL)

    if sereneUntil < 0 then
        return false
    end

    return sereneUntil > os.time()
end

function MonkSystem.isSerene(player)
    if not player then
        return false
    end

    if not MonkSystem.isMonk(player) then
        return false
    end

    if MonkSystem.isForcedSerene(player) then
        return true
    end

    return MonkSystem.isNaturalSerene(player)
end

function MonkSystem.getHarmonyBonus(player)
    if not player then
        return 0
    end

    local harmony = MonkSystem.getHarmony(player)
    local bonus = MonkSystem.HARMONY_BONUS[harmony] or 0

    if MonkSystem.isSerene(player) then
        bonus = bonus * 2
    end

    return bonus
end

function MonkSystem.applyHarmonyBonus(player, value)
    value = tonumber(value) or 0

    local bonus = MonkSystem.getHarmonyBonus(player)

    return math.floor(value + ((value * bonus) / 100))
end

function MonkSystem.onBuilderCast(player, amount)
    if not player then
        return false
    end

    if not MonkSystem.isMonk(player) then
        return false
    end

    amount = tonumber(amount) or 1

    MonkSystem.addHarmony(player, amount)

    return true
end

function MonkSystem.onSpenderCast(player)
    if not player then
        return false
    end

    if not MonkSystem.isMonk(player) then
        return false
    end

    MonkSystem.resetHarmony(player)

    return true
end

function MonkSystem.buildPayload(player)
    local harmony = MonkSystem.getHarmony(player)
    local maxHarmony = MonkSystem.MAX_HARMONY
    local serene = MonkSystem.isSerene(player) and 1 or 0
    local isMonk = MonkSystem.isMonk(player) and 1 or 0

    return "SYNC|" .. harmony .. "|" .. maxHarmony .. "|" .. serene .. "|" .. isMonk
end

function MonkSystem.sendHarmony(player)
    if not player then
        return false
    end

    if not player.sendExtendedOpcode then
        return false
    end

    player:sendExtendedOpcode(MONK_OPCODE, MonkSystem.buildPayload(player))

    return true
end

function MonkSystem.hide(player)
    if not player then
        return false
    end

    if not player.sendExtendedOpcode then
        return false
    end

    player:sendExtendedOpcode(MONK_OPCODE, "HIDE")

    return true
end

function MonkSystem.sync(player)
    if not player then
        return false
    end

    if MonkSystem.isMonk(player) then
        MonkSystem.sendHarmony(player)
    else
        MonkSystem.hide(player)
    end

    return true
end

function MonkSystem.debugAdd(player)
    if not player then
        return false
    end

    return MonkSystem.addHarmony(player, 1)
end

function MonkSystem.debugRemove(player)
    if not player then
        return false
    end

    return MonkSystem.removeHarmony(player, 1)
end

function MonkSystem.debugReset(player)
    if not player then
        return false
    end

    return MonkSystem.resetHarmony(player)
end

function MonkSystem.debugMax(player)
    if not player then
        return false
    end

    return MonkSystem.setMaxHarmony(player)
end

function MonkSystem.debugSerene(player)
    if not player then
        return false
    end

    return MonkSystem.setForcedSerene(player, 7)
end

function MonkSystem.debugInfo(player)
    if not player then
        return false
    end

    local harmony = MonkSystem.getHarmony(player)
    local serene = MonkSystem.isSerene(player)
    local forcedSerene = MonkSystem.isForcedSerene(player)
    local naturalSerene = MonkSystem.isNaturalSerene(player)
    local monsters = MonkSystem.getMonstersAround(player)
    local alone = MonkSystem.isAlone(player)
    local bonus = MonkSystem.getHarmonyBonus(player)

    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Harmony: " .. harmony .. "/" .. MonkSystem.MAX_HARMONY)
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Serene: " .. tostring(serene))
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Forced Serene: " .. tostring(forcedSerene))
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Natural Serene: " .. tostring(naturalSerene))
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Alone/No Party: " .. tostring(alone))
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Monsters Adjacent: " .. monsters)
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Harmony Bonus: +" .. bonus .. "%")

    return true
end