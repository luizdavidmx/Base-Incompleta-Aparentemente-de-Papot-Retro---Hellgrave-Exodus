local ec = EventCallback

local BLOCK_MOVE_ACTIONID = 101
local MAX_RUNE_CHARGES = 100

local runeBackpacks = {
	[28896] = true,
	[28897] = true,
	[28898] = true,
	[28899] = true,
	[28900] = true,
	[28901] = true,
	[28902] = true,
	[28903] = true
}

local allowedRunes = {
	[2261] = true,
	[2262] = true,
	[2265] = true,
	[2266] = true,
	[2268] = true,
	[2269] = true,
	[2271] = true,
	[2273] = true,
	[2274] = true,
	[2277] = true,
	[2278] = true,
	[2279] = true,
	[2285] = true,
	[2286] = true,
	[2287] = true,
	[2288] = true,
	[2289] = true,
	[2290] = true,
	[2291] = true,
	[2292] = true,
	[2293] = true,
	[2295] = true,
	[2301] = true,
	[2302] = true,
	[2303] = true,
	[2304] = true,
	[2305] = true,
	[2308] = true,
	[2310] = true,
	[2311] = true,
	[2313] = true,
	[2315] = true,
	[2316] = true
}

local function sendGreenMessage(player, message)
	if player then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, message)
	end
end

local function safeItemExists(item)
	if not item then
		return false
	end

	if not item.getId then
		return false
	end

	if item.isRemoved and item:isRemoved() then
		return false
	end

	return true
end

local function safeContainerExists(container)
	if not container then
		return false
	end

	if not container.getId then
		return false
	end

	if container.isRemoved and container:isRemoved() then
		return false
	end

	return true
end

local function safeMoveTo(item, destination, flags)
	if not safeItemExists(item) then
		return false
	end

	if not destination then
		return false
	end

	if destination.x and destination.y and destination.z then
		if not Tile(destination) then
			return false
		end
	end

	return item:moveTo(destination, flags)
end

local function isRuneBackpack(container)
	if not safeContainerExists(container) then
		return false
	end

	local itemId = container:getId()
	return runeBackpacks[itemId] and ItemType(itemId):isContainer()
end

local function isContainerItem(item)
	if not safeItemExists(item) then
		return false
	end

	return ItemType(item:getId()):isContainer()
end

local function getRuneBackpackFromCylinder(cylinder)
	if not cylinder then
		return nil
	end

	if isRuneBackpack(cylinder) then
		return cylinder
	end

	if cylinder.getParent then
		local parent = cylinder:getParent()

		if isRuneBackpack(parent) then
			return parent
		end
	end

	return nil
end

local function getClosedRuneBackpackTarget(player, position, cylinder)
	if not position then
		return nil
	end

	if cylinder and isRuneBackpack(cylinder) then
		return nil
	end

	if position.x == CONTAINER_POSITION then
		if cylinder and cylinder.getItem then
			local targetItem = cylinder:getItem(position.z)

			if isRuneBackpack(targetItem) then
				return targetItem
			end
		end

		if player and bit.band(position.y, 0x40) == 0 then
			local slotItem = player:getSlotItem(position.y)

			if isRuneBackpack(slotItem) then
				return slotItem
			end
		end

		return nil
	end

	local tile = Tile(position)

	if tile then
		if position.stackpos then
			local thing = tile:getThing(position.stackpos)

			if isRuneBackpack(thing) then
				return thing
			end
		end

		local topItem = tile:getTopDownItem()

		if isRuneBackpack(topItem) then
			return topItem
		end
	end

	return nil
end

local function isAllowedRune(item)
	if not safeItemExists(item) then
		return false
	end

	return allowedRunes[item:getId()] == true
end

local function getRuneCharges(item)
	if not safeItemExists(item) then
		return 1
	end

	-- Estas runas sao stackable no items.xml, entao o valor que realmente
	-- vai pro client (e o que decide o badge) e getSubType() (= count),
	-- e nao o ITEM_ATTRIBUTE_CHARGES (que fica "morto", sem efeito, quando
	-- o item e stackable). Por isso lemos daqui.
	local charges = item:getSubType()

	if not charges or charges <= 0 then
		charges = 1
	end

	return charges
end

local function setRuneCharges(item, charges)
	if not safeItemExists(item) then
		return
	end

	-- transform() precisa que o item ja esteja num cylinder (container/tile/
	-- player) pra conseguir mandar o pacote de update pro client. So chamamos
	-- aqui quando a runa ja esta dentro da pouch (caso de merge). Uma runa
	-- recem-criada (ainda sem parent) deve nascer com o count certo direto
	-- no Game.createItem, nao ser corrigida aqui depois.
	if item.getParent and item:getParent() then
		item:transform(item:getId(), charges)
	end
end

local function getItemNameById(itemId)
	local itemType = ItemType(itemId)

	if itemType and itemType.getName then
		return itemType:getName()
	end

	return "rune id " .. itemId
end

local function findSameRuneWithFreeCharges(container, runeId)
	if not safeContainerExists(container) then
		return nil
	end

	for i = 0, container:getSize() - 1 do
		local insideItem = container:getItem(i)

		if safeItemExists(insideItem) and insideItem:getId() == runeId then
			local charges = getRuneCharges(insideItem)

			if charges < MAX_RUNE_CHARGES then
				return insideItem
			end
		end
	end

	return nil
end

local function hasFreeSlot(container)
	if not safeContainerExists(container) then
		return false
	end

	return container:getSize() < container:getCapacity()
end

local function getTotalRuneChargesInBackpack(container, runeId)
	local totalCharges = 0

	if not safeContainerExists(container) then
		return totalCharges
	end

	for i = 0, container:getSize() - 1 do
		local insideItem = container:getItem(i)

		if safeItemExists(insideItem) and insideItem:getId() == runeId then
			totalCharges = totalCharges + getRuneCharges(insideItem)
		end
	end

	return totalCharges
end

local function getFinalRuneChargesText(container, runeCharges)
	local parts = {}

	for runeId, _ in pairs(runeCharges) do
		local finalCharges = getTotalRuneChargesInBackpack(container, runeId)
		local runeName = getItemNameById(runeId)

		table.insert(parts, string.format("%s now has %d total charges", runeName, finalCharges))
	end

	return table.concat(parts, ", ")
end

local function collectRunesFromContainer(container)
	if not safeContainerExists(container) then
		return nil, "Invalid container.", 0, 0
	end

	local runeCharges = {}
	local runeCount = 0
	local totalCharges = 0

	for i = 0, container:getSize() - 1 do
		local insideItem = container:getItem(i)

		if safeItemExists(insideItem) then
			if isContainerItem(insideItem) then
				return nil, "You cannot put backpacks with other containers inside the rune pouch.", 0, 0
			end

			if not isAllowedRune(insideItem) then
				return nil, "You can only put runes inside the rune pouch.", 0, 0
			end

			local runeId = insideItem:getId()
			local charges = getRuneCharges(insideItem)

			runeCharges[runeId] = (runeCharges[runeId] or 0) + charges
			runeCount = runeCount + 1
			totalCharges = totalCharges + charges
		end
	end

	if runeCount == 0 then
		return nil, "This backpack has no runes inside.", 0, 0
	end

	return runeCharges, nil, runeCount, totalCharges
end

local function getFreeChargeSpaceForRune(container, runeId)
	local freeCharges = 0

	if not safeContainerExists(container) then
		return freeCharges
	end

	for i = 0, container:getSize() - 1 do
		local insideItem = container:getItem(i)

		if safeItemExists(insideItem) and insideItem:getId() == runeId then
			local charges = getRuneCharges(insideItem)

			if charges < MAX_RUNE_CHARGES then
				freeCharges = freeCharges + (MAX_RUNE_CHARGES - charges)
			end
		end
	end

	return freeCharges
end

local function canInsertRuneChargesIntoBackpack(container, runeCharges)
	if not safeContainerExists(container) then
		return false
	end

	local requiredSlots = 0
	local freeSlots = container:getCapacity() - container:getSize()

	for runeId, totalCharges in pairs(runeCharges) do
		local freeCharges = getFreeChargeSpaceForRune(container, runeId)
		local remainingCharges = totalCharges - freeCharges

		if remainingCharges > 0 then
			requiredSlots = requiredSlots + math.ceil(remainingCharges / MAX_RUNE_CHARGES)
		end
	end

	return requiredSlots <= freeSlots
end

local function addRuneChargesToBackpack(container, runeId, totalCharges)
	if not safeContainerExists(container) then
		return false
	end

	while totalCharges > 0 do
		local targetRune = findSameRuneWithFreeCharges(container, runeId)

		if not targetRune then
			break
		end

		local currentCharges = getRuneCharges(targetRune)
		local freeCharges = MAX_RUNE_CHARGES - currentCharges
		local chargesToAdd = math.min(freeCharges, totalCharges)

		setRuneCharges(targetRune, currentCharges + chargesToAdd)
		totalCharges = totalCharges - chargesToAdd
	end

	while totalCharges > 0 do
		if not hasFreeSlot(container) then
			return false
		end

		local chargesToCreate = math.min(MAX_RUNE_CHARGES, totalCharges)
		local newRune = Game.createItem(runeId, chargesToCreate)

		if not newRune then
			return false
		end

		local result = container:addItemEx(newRune)

		if result ~= RETURNVALUE_NOERROR then
			newRune:remove()
			return false
		end

		totalCharges = totalCharges - chargesToCreate
	end

	return true
end

local function removeRunesFromContainer(container)
	if not safeContainerExists(container) then
		return
	end

	for i = container:getSize() - 1, 0, -1 do
		local insideItem = container:getItem(i)

		if safeItemExists(insideItem) and isAllowedRune(insideItem) then
			insideItem:remove()
		end
	end
end

local function insertRuneIntoRuneBackpack(player, item, backpack)
	if not player or not safeItemExists(item) or not safeContainerExists(backpack) then
		return RETURNVALUE_NOTPOSSIBLE
	end

	if not isAllowedRune(item) then
		sendGreenMessage(player, "You can only put runes inside this rune pouch.")
		return RETURNVALUE_NOTPOSSIBLE
	end

	local runeId = item:getId()
	local totalCharges = getRuneCharges(item)
	local runeCharges = {
		[runeId] = totalCharges
	}

	if not canInsertRuneChargesIntoBackpack(backpack, runeCharges) then
		sendGreenMessage(player, "This rune pouch has no free slot.")
		return RETURNVALUE_NOTPOSSIBLE
	end

	if not addRuneChargesToBackpack(backpack, runeId, totalCharges) then
		sendGreenMessage(player, "Could not add this rune to the rune pouch.")
		return RETURNVALUE_NOTPOSSIBLE
	end

	local finalCharges = getTotalRuneChargesInBackpack(backpack, runeId)
	local runeName = getItemNameById(runeId)

	item:remove()

	sendGreenMessage(
		player,
		string.format("You added %d charges of %s to the rune pouch. It now has %d total charges.", totalCharges, runeName, finalCharges)
	)

	return RETURNVALUE_NOTPOSSIBLE
end

local function tryMoveContainerTo(container, destination)
	if not safeContainerExists(container) or not destination then
		return false
	end

	if destination.getCapacity and destination.getSize then
		if destination:getSize() >= destination:getCapacity() then
			return false
		end
	end

	return safeMoveTo(container, destination)
end

local function returnContainerToPlayer(player, container, originalParent)
	if not player or not safeContainerExists(container) then
		return false
	end

	if originalParent and tryMoveContainerTo(container, originalParent) then
		return true
	end

	local mainBackpack = player:getSlotItem(CONST_SLOT_BACKPACK)

	if mainBackpack and isContainerItem(mainBackpack) and tryMoveContainerTo(container, mainBackpack) then
		return true
	end

	local playerPosition = player:getPosition()

	if playerPosition and Tile(playerPosition) then
		safeMoveTo(container, playerPosition)
	end

	return false
end

local function processRuneContainerIntoRuneBackpack(player, container, runeBackpack, originalParent)
	if not player or not safeContainerExists(container) or not safeContainerExists(runeBackpack) then
		return RETURNVALUE_NOTPOSSIBLE
	end

	if isRuneBackpack(container) then
		sendGreenMessage(player, "You cannot put a rune pouch inside another rune pouch.")
		return RETURNVALUE_NOTPOSSIBLE
	end

	local runeCharges, errorMessage, runeCount, totalCharges = collectRunesFromContainer(container)

	if not runeCharges then
		sendGreenMessage(player, errorMessage)
		return RETURNVALUE_NOTPOSSIBLE
	end

	if not canInsertRuneChargesIntoBackpack(runeBackpack, runeCharges) then
		sendGreenMessage(player, "The rune pouch does not have enough room for all rune charges.")
		return RETURNVALUE_NOTPOSSIBLE
	end

	for runeId, charges in pairs(runeCharges) do
		if not addRuneChargesToBackpack(runeBackpack, runeId, charges) then
			sendGreenMessage(player, "Could not add all rune charges to the rune pouch.")

			if originalParent and safeContainerExists(container) then
				returnContainerToPlayer(player, container, originalParent)
			end

			return RETURNVALUE_NOTPOSSIBLE
		end
	end

	local finalChargesText = getFinalRuneChargesText(runeBackpack, runeCharges)

	removeRunesFromContainer(container)

	if finalChargesText ~= "" then
		sendGreenMessage(
			player,
			string.format(
				"You added %d runes with %d charges to the rune pouch. The %s.",
				runeCount,
				totalCharges,
				finalChargesText
			)
		)
	else
		sendGreenMessage(
			player,
			string.format(
				"You added %d runes with %d charges to the rune pouch.",
				runeCount,
				totalCharges
			)
		)
	end

	return RETURNVALUE_NOTPOSSIBLE
end

local function insertRuneContainerIntoRuneBackpack(player, container, runeBackpack, originalParent)
	return processRuneContainerIntoRuneBackpack(player, container, runeBackpack, originalParent)
end

ec.onMoveItem = function(self, item, count, fromPosition, toPosition, fromCylinder, toCylinder)
	if not safeItemExists(item) then
		return RETURNVALUE_NOERROR
	end

	if item:getActionId() == BLOCK_MOVE_ACTIONID then
		return RETURNVALUE_NOTPOSSIBLE
	end

	if item:getAttribute("wrapid") ~= 0 then
		local tile = Tile(toPosition)

		if (fromPosition.x ~= CONTAINER_POSITION and toPosition.x ~= CONTAINER_POSITION) or tile and not tile:getHouse() then
			if tile and not tile:getHouse() then
				return RETURNVALUE_NOTPOSSIBLE
			end
		end
	end

	local fromRuneBackpack = getRuneBackpackFromCylinder(fromCylinder)

	if not fromRuneBackpack then
		local parent = item:getParent()
		fromRuneBackpack = getRuneBackpackFromCylinder(parent)
	end

	if fromRuneBackpack then
		return RETURNVALUE_NOERROR
	end

	local closedRuneBackpack = getClosedRuneBackpackTarget(self, toPosition, toCylinder)

	if closedRuneBackpack then
		sendGreenMessage(self, "Open this rune pouch before putting runes inside.")
		return RETURNVALUE_NOTPOSSIBLE
	end

	local toRuneBackpack = getRuneBackpackFromCylinder(toCylinder)

	if toRuneBackpack then
		if isContainerItem(item) then
			local originalParent = item:getParent()
			return insertRuneContainerIntoRuneBackpack(self, item, toRuneBackpack, originalParent)
		end

		if not isAllowedRune(item) then
			sendGreenMessage(self, "You can only put runes inside this rune pouch.")
			return RETURNVALUE_NOTPOSSIBLE
		end

		return insertRuneIntoRuneBackpack(self, item, toRuneBackpack)
	end

	if toPosition.x ~= CONTAINER_POSITION then
		return RETURNVALUE_NOERROR
	end

	if bit.band(toPosition.y, 0x40) == 0 then
		local itemType = ItemType(item:getId())
		local moveItem = nil

		if bit.band(itemType:getSlotPosition(), SLOTP_TWO_HAND) ~= 0 and toPosition.y == CONST_SLOT_LEFT then
			local rightItem = self:getSlotItem(CONST_SLOT_RIGHT)

			if rightItem and not (itemType:isBow() and rightItem:getType():getWeaponType() == WEAPON_QUIVER) then
				moveItem = rightItem
			end
		elseif itemType:getWeaponType() == WEAPON_SHIELD and toPosition.y == CONST_SLOT_RIGHT then
			moveItem = self:getSlotItem(CONST_SLOT_LEFT)

			if moveItem and bit.band(ItemType(moveItem:getId()):getSlotPosition(), SLOTP_TWO_HAND) == 0 then
				return RETURNVALUE_NOERROR
			end
		end

		if moveItem then
			local parent = item:getParent()
			local topParent = item:getTopParent()

			if parent and parent.getId and ItemType(parent:getId()):isContainer() and parent:getSize() == parent:getCapacity() then
				return RETURNVALUE_CONTAINERNOTENOUGHROOM
			end

			if Player(topParent) then
				if not safeItemExists(moveItem) or not parent then
					return RETURNVALUE_NOTPOSSIBLE
				end

				if parent.getCapacity and parent.getSize and parent:getSize() >= parent:getCapacity() then
					return RETURNVALUE_CONTAINERNOTENOUGHROOM
				end

				return safeMoveTo(moveItem, parent) and RETURNVALUE_NOERROR or RETURNVALUE_NOTPOSSIBLE
			end

			return RETURNVALUE_BOTHHANDSNEEDTOBEFREE
		end
	end

	return RETURNVALUE_NOERROR
end

ec:register()