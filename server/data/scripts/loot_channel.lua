local LOOT_CHANNEL = 9

local function getRarityPrefix(item)
	local rarity = item:getRarity()

	if rarity == ITEM_RARITY_RARE then
		return "rare "
	elseif rarity == ITEM_RARITY_EPIC then
		return "epic "
	elseif rarity == ITEM_RARITY_LEGENDARY then
		return "legendary "
	end

	return ""
end

local function getLootName(item)
	local name = item:getName():lower()
	local count = item:getCount()

	name = getRarityPrefix(item) .. name

	if count > 1 then
		return count .. " " .. name
	end

	return name
end

local function scanLoot(container, items)
	for i = 0, container:getSize() - 1 do
		local item = container:getItem(i)
		if item then
			if item:isContainer() then
				scanLoot(item, items)
			else
				table.insert(items, getLootName(item))
			end
		end
	end
end

local function sendLootMessageToPartyOrPlayer(player, message)
	local party = player:getParty()

	if not party then
		player:sendChannelMessage("", message, TALKTYPE_CHANNEL_O, LOOT_CHANNEL)
		return
	end

	local sent = {}

	local leader = party:getLeader()
	if leader then
		leader:sendChannelMessage("", message, TALKTYPE_CHANNEL_O, LOOT_CHANNEL)
		sent[leader:getId()] = true
	end

	for _, member in ipairs(party:getMembers()) do
		if member and not sent[member:getId()] then
			member:sendChannelMessage("", message, TALKTYPE_CHANNEL_O, LOOT_CHANNEL)
			sent[member:getId()] = true
		end
	end
end

local ec = EventCallback

function ec.onDropLoot(monster, corpse)
	if not corpse or not corpse:isContainer() then
		return
	end

	local ownerId = corpse:getAttribute(ITEM_ATTRIBUTE_CORPSEOWNER)
	if ownerId == 0 then
		return
	end

	local player = Player(ownerId)
	if not player then
		return
	end

	local monsterName = monster:getName():lower()
	local playerId = player:getId()
	local corpsePos = corpse:getPosition()

	addEvent(function()
		local p = Player(playerId)
		if not p then
			return
		end

		local tile = Tile(corpsePos)
		if not tile then
			return
		end

		local delayedCorpse = tile:getTopDownItem()
		if not delayedCorpse or not delayedCorpse:isContainer() then
			return
		end

		local items = {}
		scanLoot(delayedCorpse, items)

		local lootText = #items > 0 and table.concat(items, ", ") or "nothing"
		local msg = "Loot of " .. monsterName .. ": " .. lootText .. "."

		sendLootMessageToPartyOrPlayer(p, msg)
	end, 150)
end

ec:register()