PartyMinimap = PartyMinimap or {}
PartyMinimap.OPCODE = 114

local function vocationClientId(player)
	local voc = player:getVocation()
	if not voc then
		return 0
	end
	if voc.getClientId then
		return voc:getClientId()
	end
	return voc:getId()
end

local function allMembers(party)
	local list = {}
	local leader = party:getLeader()
	if leader then
		list[#list + 1] = leader
	end
	for _, member in ipairs(party:getMembers()) do
		list[#list + 1] = member
	end
	return list
end

local function memberPayload(player, party)
	local pos = player:getPosition()
	local leader = party:getLeader()
	return {
		id = player:getId(),
		name = player:getName(),
		x = pos.x,
		y = pos.y,
		z = pos.z,
		voc = vocationClientId(player),
		leader = (leader and leader:getId() == player:getId()) and 1 or 0,
		level = player:getLevel()
	}
end

function PartyMinimap.send(player, payload)
	if not player or not player.sendExtendedOpcode then
		return
	end
	local ok, encoded = pcall(function()
		return json.encode(payload)
	end)
	if ok and encoded then
		player:sendExtendedOpcode(PartyMinimap.OPCODE, encoded)
	end
end

function PartyMinimap.syncParty(party)
	if not party then
		return
	end
	local members = allMembers(party)
	if #members == 0 then
		return
	end
	local packed = {}
	for _, member in ipairs(members) do
		packed[#packed + 1] = memberPayload(member, party)
	end
	for _, member in ipairs(members) do
		PartyMinimap.send(member, { action = "sync", members = packed })
	end
end

function PartyMinimap.onJoin(party, player)
	PartyMinimap.syncParty(party)
end

function PartyMinimap.onLeave(party, player)
	if player then
		PartyMinimap.send(player, { action = "clear" })
		if party then
			for _, member in ipairs(allMembers(party)) do
				if member:getId() ~= player:getId() then
					PartyMinimap.send(member, { action = "remove", id = player:getId() })
				end
			end
		end
	end
end

function PartyMinimap.onDisband(party)
	if not party then
		return
	end
	for _, member in ipairs(allMembers(party)) do
		PartyMinimap.send(member, { action = "clear" })
	end
end
