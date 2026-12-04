local function secondOutburstHit(playerId, targetIds, min, max)
    local player = Player(playerId)
    if not player then
        return true
    end

    for _, targetId in ipairs(targetIds) do
        local target = Creature(targetId)
        if target then
            MonkSpell_damageTarget(player, target, COMBAT_ENERGYDAMAGE, min, max, CONST_ME_ENERGYHIT)
        end
    end

    return true
end

function onCastSpell(creature, variant)
    local player = MonkSpell_isValidPlayer(creature)
    if not player then
        return false
    end

    local target = MonkSpell_getTarget(player, variant)
    if not target then
        player:sendCancelMessage("Voce precisa de um alvo.")
        return false
    end

    local min, max = MonkSpell_getDamage(player, 120, 25, true)

    local targets = MonkSpell_getNearbyEnemies(target:getPosition(), 3, 5, player:getId())
    local targetIds = {}

    if #targets == 0 then
        table.insert(targets, target)
    end

    for _, chainTarget in ipairs(targets) do
        if chainTarget then
            table.insert(targetIds, chainTarget:getId())
            MonkSpell_damageTarget(player, chainTarget, COMBAT_ENERGYDAMAGE, min, max, CONST_ME_ENERGYAREA)
        end
    end

    local secondMin = math.floor(min * 0.5)
    local secondMax = math.floor(max * 0.5)

    addEvent(secondOutburstHit, 1000, player:getId(), targetIds, secondMin, secondMax)

    MonkSystem.onSpenderCast(player)

    return true
end