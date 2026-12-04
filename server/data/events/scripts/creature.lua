function Creature:onChangeOutfit(outfit)
	if hasEventCallback(EVENT_CALLBACK_ONCHANGEMOUNT) then
		if not EventCallback(EVENT_CALLBACK_ONCHANGEMOUNT, self, outfit.lookMount) then
			return false
		end
	end
	if hasEventCallback(EVENT_CALLBACK_ONCHANGEOUTFIT) then
		return EventCallback(EVENT_CALLBACK_ONCHANGEOUTFIT, self, outfit)
	else
		return true
	end
end

function Creature:onAreaCombat(tile, isAggressive)
	if hasEventCallback(EVENT_CALLBACK_ONAREACOMBAT) then
		return EventCallback(EVENT_CALLBACK_ONAREACOMBAT, self, tile, isAggressive)
	else
		return RETURNVALUE_NOERROR
	end
end

function Creature:onTargetCombat(target)
    if not self or not target then
        return RETURNVALUE_NOERROR
    end

    target:registerEvent("WhenPlayerAttackHealth")
    target:registerEvent("WhenPlayerAttackMana")

    -- CASTLE WAR
    if WAR_CASTLE and WAR_CASTLE.isRunning and WAR_CASTLE.isRunning() then
        local attackerPlayer = nil

        if self:isPlayer() then
            attackerPlayer = self
        elseif self:isMonster() then
            local master = self:getMaster()
            if master and master:isPlayer() then
                attackerPlayer = master
            end
        end

        if attackerPlayer then
            local attackerTeam = WAR_CASTLE.getPlayerTeam(attackerPlayer)

            if attackerTeam then
                if target:isMonster() then
                    local crystalTeam = WAR_CASTLE.getCrystalTeamByName(target:getName())
                    if crystalTeam and crystalTeam == attackerTeam then
                        return RETURNVALUE_YOUMAYNOTATTACKTHISCREATURE
                    end
                end

                if target:isPlayer() then
                    local targetTeam = WAR_CASTLE.getPlayerTeam(target)
                    if targetTeam and targetTeam == attackerTeam then
                        return RETURNVALUE_YOUMAYNOTATTACKTHISCREATURE
                    end
                end
            end
        end
    end

    if self:isMonster() and target:isPlayer() then
        local master = self:getMaster()
        if master and master:isPlayer() then
            if master == target then
                return RETURNVALUE_YOUMAYNOTATTACKTHISCREATURE
            end
        end
    end

    if target:isPlayer() and self:isPlayer() then
        local attackerPlayer = Player(self)
        local targetPlayer = Player(target)

        if attackerPlayer and attackerPlayer:isPlayer() then
            if attackerPlayer == targetPlayer then
                return RETURNVALUE_YOUMAYNOTATTACKTHISCREATURE
            end
        end
    end

    if hasEventCallback(EVENT_CALLBACK_ONTARGETCOMBAT) then
        return EventCallback(EVENT_CALLBACK_ONTARGETCOMBAT, self, target)
    else
        return RETURNVALUE_NOERROR
    end
end

function Creature:onHear(speaker, words, type)
	if hasEventCallback(EVENT_CALLBACK_ONHEAR) then
		EventCallback(EVENT_CALLBACK_ONHEAR, self, speaker, words, type)
	end
end
