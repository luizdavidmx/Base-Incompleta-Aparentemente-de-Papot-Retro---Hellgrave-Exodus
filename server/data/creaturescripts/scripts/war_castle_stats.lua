local function getPlayerAttacker(creature)
    if not creature then
        return nil
    end

    if creature:isPlayer() then
        return creature
    end

    local master = creature:getMaster()
    if master and master:isPlayer() then
        return master
    end

    return nil
end

local function isTeamDeathmatchPlayer(creature)
    return TEAM_FFA
        and TEAM_FFA.eventRunning
        and creature
        and creature:isPlayer()
        and TEAM_FFA:isPlayerInEvent(creature)
end

local function isTeamDeathmatchInvolved(creature1, creature2)
    if isTeamDeathmatchPlayer(creature1) then
        return true
    end

    if isTeamDeathmatchPlayer(creature2) then
        return true
    end

    local attacker = getPlayerAttacker(creature1)
    if isTeamDeathmatchPlayer(attacker) then
        return true
    end

    local attacker2 = getPlayerAttacker(creature2)
    if isTeamDeathmatchPlayer(attacker2) then
        return true
    end

    return false
end

function onKill(killer, target)
    if isTeamDeathmatchInvolved(killer, target) then
        return true
    end

    if not WAR_CASTLE or not WAR_CASTLE.isRunning or not WAR_CASTLE.isRunning() then
        return true
    end

    if killer and killer:isPlayer() and target and target:isPlayer() then
        local killerTeam = WAR_CASTLE.getPlayerTeam(killer)
        local targetTeam = WAR_CASTLE.getPlayerTeam(target)

        if killerTeam and targetTeam and killerTeam ~= targetTeam then
            if WAR_CASTLE.isInCastle(killer:getPosition()) and WAR_CASTLE.isInCastle(target:getPosition()) then
                WAR_CASTLE.addFrag(killer)
            end
        end
    end

    return true
end

function onDeath(creature, corpse, killer, mostDamageKiller, unjustified, mostDamageUnjustified)
    if isTeamDeathmatchInvolved(creature, killer) or isTeamDeathmatchInvolved(creature, mostDamageKiller) then
        return true
    end

    if not WAR_CASTLE or not WAR_CASTLE.isRunning or not WAR_CASTLE.isRunning() then
        return true
    end

    if not creature then
        return true
    end

    if creature:isMonster() then
        local team = WAR_CASTLE.getCrystalTeamByName(creature:getName())
        if not team then
            return true
        end

        local attacker = getPlayerAttacker(killer)
        if not attacker then
            attacker = getPlayerAttacker(mostDamageKiller)
        end

        WAR_CASTLE.onCrystalDestroyed(attacker, creature)
        return true
    end

    return true
end

function onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
    if isTeamDeathmatchInvolved(creature, attacker) then
        return primaryDamage, primaryType, secondaryDamage, secondaryType
    end

    if not WAR_CASTLE or not WAR_CASTLE.isRunning or not WAR_CASTLE.isRunning() then
        return primaryDamage, primaryType, secondaryDamage, secondaryType
    end

    if not creature then
        return primaryDamage, primaryType, secondaryDamage, secondaryType
    end

    local realAttacker = getPlayerAttacker(attacker)
    if not realAttacker then
        return primaryDamage, primaryType, secondaryDamage, secondaryType
    end

    local attackerTeam = WAR_CASTLE.getPlayerTeam(realAttacker)
    if not attackerTeam then
        return primaryDamage, primaryType, secondaryDamage, secondaryType
    end

    local rawDamage = 0
    local rawHeal = 0

    if primaryType == COMBAT_HEALING then
        if primaryDamage > 0 then
            rawHeal = rawHeal + primaryDamage
        end
    else
        if primaryDamage > 0 then
            rawDamage = rawDamage + primaryDamage
        end
    end

    if secondaryType == COMBAT_HEALING then
        if secondaryDamage > 0 then
            rawHeal = rawHeal + secondaryDamage
        end
    else
        if secondaryDamage > 0 then
            rawDamage = rawDamage + secondaryDamage
        end
    end

    if rawDamage > 0 then
        local validTarget = false
        local isCrystalTarget = false

        if creature:isPlayer() then
            local targetTeam = WAR_CASTLE.getPlayerTeam(creature)
            if targetTeam and targetTeam ~= attackerTeam then
                validTarget = true
            end
        elseif creature:isMonster() then
            local crystalTeam = WAR_CASTLE.getCrystalTeamByName(creature:getName())
            if crystalTeam and crystalTeam ~= attackerTeam then
                validTarget = true
                isCrystalTarget = true
            end
        end

        if validTarget then
            if WAR_CASTLE.isInCastle(realAttacker:getPosition()) and WAR_CASTLE.isInCastle(creature:getPosition()) then
                local currentHealth = creature:getHealth()
                local appliedDamage = math.min(rawDamage, currentHealth)

                if appliedDamage > 0 then
                    WAR_CASTLE.addDamage(realAttacker, appliedDamage)

                    if isCrystalTarget then
                        WAR_CASTLE.addCrystalDamage(attackerTeam, appliedDamage)
                    end
                end
            end
        end
    end

    if rawHeal > 0 and creature:isPlayer() then
        local targetTeam = WAR_CASTLE.getPlayerTeam(creature)

        if targetTeam and targetTeam == attackerTeam then
            if WAR_CASTLE.isInCastle(realAttacker:getPosition()) and WAR_CASTLE.isInCastle(creature:getPosition()) then
                local missingHealth = creature:getMaxHealth() - creature:getHealth()
                local appliedHeal = math.min(rawHeal, missingHealth)

                if appliedHeal > 0 then
                    WAR_CASTLE.addHealing(realAttacker, appliedHeal)
                end
            end
        end
    end

    return primaryDamage, primaryType, secondaryDamage, secondaryType
end

function onManaChange(creature, attacker, manaChange, origin)
    if isTeamDeathmatchInvolved(creature, attacker) then
        return manaChange
    end

    if not WAR_CASTLE or not WAR_CASTLE.isRunning or not WAR_CASTLE.isRunning() then
        return manaChange
    end

    if not creature or not creature:isPlayer() then
        return manaChange
    end

    local realAttacker = getPlayerAttacker(attacker)
    if not realAttacker then
        return manaChange
    end

    local attackerTeam = WAR_CASTLE.getPlayerTeam(realAttacker)
    if not attackerTeam then
        return manaChange
    end

    local targetTeam = WAR_CASTLE.getPlayerTeam(creature)
    if not targetTeam or targetTeam == attackerTeam then
        return manaChange
    end

    if not WAR_CASTLE.isInCastle(realAttacker:getPosition()) or not WAR_CASTLE.isInCastle(creature:getPosition()) then
        return manaChange
    end

    local rawManaDamage = math.abs(manaChange)
    if rawManaDamage <= 0 then
        return manaChange
    end

    local currentMana = creature:getMana()
    local appliedManaDamage = math.min(rawManaDamage, currentMana)

    if appliedManaDamage > 0 then
        WAR_CASTLE.addDamage(realAttacker, appliedManaDamage)
    end

    return manaChange
end

function onPrepareDeath(creature, killer)
    if isTeamDeathmatchPlayer(creature) then
        return true
    end

    if isTeamDeathmatchInvolved(creature, killer) then
        return true
    end

    if not WAR_CASTLE or not WAR_CASTLE.isRunning or not WAR_CASTLE.isRunning() then
        return true
    end

    if not creature or not creature:isPlayer() then
        return true
    end

    local team = WAR_CASTLE.getPlayerTeam(creature)
    if not team then
        return true
    end

    if not WAR_CASTLE.isInCastle(creature:getPosition()) then
        return true
    end

    local realKiller = getPlayerAttacker(killer)

    if realKiller then
        local killerTeam = WAR_CASTLE.getPlayerTeam(realKiller)
        if killerTeam and killerTeam ~= team and WAR_CASTLE.isInCastle(realKiller:getPosition()) then
            WAR_CASTLE.addFrag(realKiller)
        end
    end

    local deaths = WAR_CASTLE.registerDeath(creature)

    -- Ainda tem vida extra disponível (deaths <= maxRevives): revive no spawn do time
    if deaths <= WAR_CASTLE.maxRevives then
        local spawnPos = WAR_CASTLE.getTeamSpawn(team)
        if not spawnPos or not spawnPos.x or not spawnPos.y or not spawnPos.z then
            return true
        end

        creature:removeCondition(CONDITION_POISON)
        creature:removeCondition(CONDITION_FIRE)
        creature:removeCondition(CONDITION_ENERGY)
        creature:removeCondition(CONDITION_BLEEDING)
        creature:removeCondition(CONDITION_HASTE)
        creature:removeCondition(CONDITION_PARALYZE)

        creature:addHealth(creature:getMaxHealth())
        creature:addMana(creature:getMaxMana())

        local ok = creature:teleportTo(spawnPos)
        if ok == false then
            return true
        end

        spawnPos:sendMagicEffect(CONST_ME_TELEPORT)

        local livesLeft = WAR_CASTLE.maxRevives - deaths
        creature:sendTextMessage(MESSAGE_EVENT_ADVANCE,
            "[War Castle] Voce morreu e voltou para o spawn do seu time. Vidas restantes: " .. livesLeft .. ".")

        return false
    end

    -- Esgotou todas as vidas: remove do evento, restaura stats, teleporta pro temple do sistema
    restoreOriginalStats(creature)
    WAR_CASTLE.unregisterPlayerEvents(creature)

    creature:removeCondition(CONDITION_POISON)
    creature:removeCondition(CONDITION_FIRE)
    creature:removeCondition(CONDITION_ENERGY)
    creature:removeCondition(CONDITION_BLEEDING)
    creature:removeCondition(CONDITION_HASTE)
    creature:removeCondition(CONDITION_PARALYZE)

    creature:addHealth(creature:getMaxHealth())
    creature:addMana(creature:getMaxMana())

    creature:teleportTo(WAR_CASTLE.templePosition)
    WAR_CASTLE.templePosition:sendMagicEffect(CONST_ME_TELEPORT)

    creature:sendTextMessage(MESSAGE_EVENT_ADVANCE, "[War Castle] Voce esgotou suas vidas e foi removido do evento.")

    return false
end