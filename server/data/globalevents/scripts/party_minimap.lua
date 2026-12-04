function onThink(interval)
	if not PartyMinimap or not PartyMinimap.syncParty then
		return true
	end

	local seen = {}
	for _, player in ipairs(Game.getPlayers()) do
		local party = player:getParty()
		if party then
			local leader = party:getLeader()
			local key = leader and leader:getId() or player:getId()
			if not seen[key] then
				seen[key] = true
				PartyMinimap.syncParty(party)
			end
		end
	end
	return true
end
