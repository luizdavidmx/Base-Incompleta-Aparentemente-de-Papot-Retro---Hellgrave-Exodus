function Party:onJoin(player)
	if onDungeonPartyJoin then
		pcall(onDungeonPartyJoin, self, player)
	end
	if PartyMinimap and PartyMinimap.onJoin then
		pcall(PartyMinimap.onJoin, self, player)
	end
	if hasEventCallback(EVENT_CALLBACK_ONJOIN) then
		return EventCallback(EVENT_CALLBACK_ONJOIN, self, player)
	else
		return true
	end
end

function Party:onLeave(player)
	if onDungeonPartyLeave then
		pcall(onDungeonPartyLeave, self, player)
	end
	if PartyMinimap and PartyMinimap.onLeave then
		pcall(PartyMinimap.onLeave, self, player)
	end
	if hasEventCallback(EVENT_CALLBACK_ONLEAVE) then
		return EventCallback(EVENT_CALLBACK_ONLEAVE, self, player)
	else
		return true
	end
end

function Party:onDisband()
	if onDungeonPartyDisband then
		pcall(onDungeonPartyDisband, self)
	end
	if PartyMinimap and PartyMinimap.onDisband then
		pcall(PartyMinimap.onDisband, self)
	end
	if hasEventCallback(EVENT_CALLBACK_ONDISBAND) then
		return EventCallback(EVENT_CALLBACK_ONDISBAND, self)
	else
		return true
	end
end

function Party:onLeaderPass(oldLeader, newLeader)
	if onDungeonPartyLeaderPass then
		pcall(onDungeonPartyLeaderPass, self, oldLeader, newLeader)
	end
	if PartyMinimap and PartyMinimap.syncParty then
		pcall(PartyMinimap.syncParty, self)
	end
end

function Party:onShareExperience(exp)
	local sharedExperienceMultiplier = 1.0
	local vocationsIds = {}
	local rawExp = exp

	-- Pega vocação do líder da party
	local vocationId = self:getLeader():getVocation():getBase():getId()
	if vocationId ~= VOCATION_NONE then
		table.insert(vocationsIds, vocationId)
	end

	-- Pega vocações únicas dos membros
	for _, member in ipairs(self:getMembers()) do
		vocationId = member:getVocation():getBase():getId()
		if vocationId ~= VOCATION_NONE and not table.contains(vocationsIds, vocationId) then
			table.insert(vocationsIds, vocationId)
		end
	end

	-- Aplica bônus baseado na quantidade de vocações diferentes
	local uniqueVocCount = #vocationsIds
	if uniqueVocCount == 2 then
		sharedExperienceMultiplier = 1.10
	elseif uniqueVocCount == 3 then
		sharedExperienceMultiplier = 1.15
	elseif uniqueVocCount >= 4 then
		sharedExperienceMultiplier = 1.30
	elseif uniqueVocCount >= 5 then
		sharedExperienceMultiplier = 1.35
	end

	-- Divide experiência entre membros + líder
	exp = math.ceil((exp * sharedExperienceMultiplier) / (#self:getMembers() + 1))

	-- Callback do servidor, se existir
	return hasEventCallback(EVENT_CALLBACK_ONSHAREEXPERIENCE) and EventCallback(EVENT_CALLBACK_ONSHAREEXPERIENCE, self, exp, rawExp) or exp
end


