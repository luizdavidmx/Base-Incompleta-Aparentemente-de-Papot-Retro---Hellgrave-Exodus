function Game.canChangeToName(name)
	local resultCheck = {
		ability = false
	}

	if not name or type(name) ~= "string" then
		resultCheck.reason = "You must enter a name."
		return resultCheck
	end

	if name:len() < 3 or name:len() > 20 then
		resultCheck.reason = "Your new name's length cannot be lower than 3 or higher than 20."
		return resultCheck
	end

	if name:match("^%s+") then
		resultCheck.reason = "Your new name can't have whitespace at begin."
		return resultCheck
	end

	if name:match("%s+$") then
		resultCheck.reason = "It is not possible to use white space in the last word."
		return resultCheck
	end

	if name:lower():find("  ", 1, true) then
		resultCheck.reason = "It is not possible to use 2 whitespaces in a row."
		return resultCheck
	end

	for word = 1, name:len() - 2 do
		if name:sub(word, word) == name:sub(word + 1, word + 1) and name:sub(word, word) == name:sub(word + 2, word + 2) then
			resultCheck.reason = "Name can't contain 3 same letters one by one."
			return resultCheck
		end
	end

	local words = {"owner", "gamemaster", "hoster", "admin", "staff", "tibia", "account", "god", "anal", "ass", "fuck", "sex", "hitler", "pussy", "dick", "rape", "adm", "cm", "gm", "tutor", "counsellor"}
	local split = name:split(" ")
	for _, word in ipairs(words) do
		for _, nameWord in ipairs(split) do
			if nameWord:lower() == word then
				resultCheck.reason = "You can't use word \"" .. word .. "\" in your new name."
				return resultCheck
			end
		end
	end

	if #split > 3 then
		resultCheck.reason = "Your name has more than 3 words."
		return resultCheck
	end

	local tmpName = name:gsub("%s+", "")
	for i = 1, #words do
		if tmpName:lower():find(words[i], 1, true) then
			resultCheck.reason = "You can't use word \"" .. words[i] .. "\" with whitespace in your new name."
			return resultCheck
		end
	end

	if MonsterType(name) then
		resultCheck.reason = "Your new name \"" .. name .. "\" can't be a monster's name."
		return resultCheck
	elseif Npc(name) then
		resultCheck.reason = "Your new name \"" .. name .. "\" can't be a npc's name."
		return resultCheck
	end

	local alphabet = "qwertyuiopasdfghjklzxcvbnmQWERTYUIOPASDFGHJKLZXCVBNM"
	local vcount = 0
	for l = 1, tmpName:len() do
		for j = 1, alphabet:len() do
			if tmpName:sub(l, l) == alphabet:sub(j, j) then
				vcount = vcount + 1
				break
			end
		end
	end

	if vcount ~= tmpName:len() then
		resultCheck.reason = "This name is illegal. Try another"
		return resultCheck
	end

	local taken = db.storeQuery("SELECT 1 FROM `players` WHERE `name` = " .. db.escapeString(name))
	if taken then
		result.free(taken)
		resultCheck.reason = "This name is already used, please try again!"
		return resultCheck
	end

	local hold = os.time() - (30 * 24 * 60 * 60)
	local reserved = db.storeQuery("SELECT 1 FROM `player_name_history` WHERE `old_name` = " .. db.escapeString(name) .. " AND `changed_at` >= " .. hold)
	if reserved then
		result.free(reserved)
		resultCheck.reason = "This name was used recently and cannot be taken for 30 days."
		return resultCheck
	end

	resultCheck.ability = true
	return resultCheck
end

function Game.broadcastMessage(message, messageType)
	if not messageType then
		messageType = MESSAGE_STATUS_WARNING
	end

	for _, player in ipairs(Game.getPlayers()) do
		player:sendTextMessage(messageType, message)
	end
end

function Game.convertIpToString(ip)
	local band = bit.band
	local rshift = bit.rshift
	return string.format("%d.%d.%d.%d",
		band(ip, 0xFF),
		band(rshift(ip, 8), 0xFF),
		band(rshift(ip, 16), 0xFF),
		rshift(ip, 24)
	)
end

function isNumber(str)
	return tonumber(str) ~= nil
end

function Game.getHouseByPlayerGUID(playerGUID)
	local houses, house = Game.getHouses()
	for i = 1, #houses do
		house = houses[i]
		if house:getOwnerGuid() == playerGUID then
			return house
		end
	end
	return nil
end

function Game.getPlayersByAccountNumber(accountNumber)
	local result = {}
	local players, player = Game.getPlayers()
	for i = 1, #players do
		player = players[i]
		if player:getAccountId() == accountNumber then
			result[#result + 1] = player
		end
	end
	return result
end

function Game.getPlayersByIPAddress(ip, mask)
	if not mask then mask = 0xFFFFFFFF end
	local masked = bit.band(ip, mask)
	local result = {}
	local players, player = Game.getPlayers()
	for i = 1, #players do
		player = players[i]
		if bit.band(player:getIp(), mask) == masked then
			result[#result + 1] = player
		end
	end
	return result
end

function Game.getReverseDirection(direction)
	if direction == WEST then
		return EAST
	elseif direction == EAST then
		return WEST
	elseif direction == NORTH then
		return SOUTH
	elseif direction == SOUTH then
		return NORTH
	elseif direction == NORTHWEST then
		return SOUTHEAST
	elseif direction == NORTHEAST then
		return SOUTHWEST
	elseif direction == SOUTHWEST then
		return NORTHEAST
	elseif direction == SOUTHEAST then
		return NORTHWEST
	end
	return NORTH
end

function Game.getSkillType(weaponType)
	if weaponType == WEAPON_CLUB then
		return SKILL_CLUB
	elseif weaponType == WEAPON_SWORD then
		return SKILL_SWORD
	elseif weaponType == WEAPON_AXE then
		return SKILL_AXE
	elseif weaponType == WEAPON_DISTANCE then
		return SKILL_DISTANCE
	elseif weaponType == WEAPON_SHIELD then
		return SKILL_SHIELD
	end
	return SKILL_FIST
end

if not globalStorageTable then
	globalStorageTable = {}
end

function Game.getStorageValue(key)
	return globalStorageTable[key]
end

function Game.setStorageValue(key, value)
	globalStorageTable[key] = value
end
