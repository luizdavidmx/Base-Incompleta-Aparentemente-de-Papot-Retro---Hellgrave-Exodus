local RUNE_SLOT_PLUS_ID = 28904

local runeBackpackUpgrade = {
	[28896] = 28897,
	[28897] = 28898,
	[28898] = 28899,
	[28899] = 28900,
	[28900] = 28901,
	[28901] = 28902,
	[28902] = 28903
}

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

local function isContainerItem(item)
	if not item then
		return false
	end

	return ItemType(item:getId()):isContainer()
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if item:getId() ~= RUNE_SLOT_PLUS_ID then
		return false
	end

	if not target then
		player:sendCancelMessage("Use this item on a rune backpack.")
		return true
	end

	local targetId = target:getId()

	if not runeBackpacks[targetId] then
		player:sendCancelMessage("You can only use this item on a rune backpack.")
		return true
	end

	if not isContainerItem(target) then
		player:sendCancelMessage("Use this item on a rune backpack.")
		return true
	end

	-- A backpack precisa estar dentro do inventário do player (pode estar aninhada em outra backpack)
	local topParent = target:getTopParent()
	if not topParent or topParent:getId() ~= player:getId() then
		player:sendCancelMessage("The rune backpack must be inside your inventory to be upgraded.")
		return true
	end

	local nextBackpackId = runeBackpackUpgrade[targetId]
	if not nextBackpackId then
		player:sendCancelMessage("This rune backpack is already fully upgraded.")
		return true
	end

	if target:getSize() > 0 then
		player:sendCancelMessage("This rune backpack must be empty before upgrading.")
		return true
	end

	local parent = target:getParent()
	local newBackpack = nil

	-- parent aqui SEMPRE será um Container válido (backpack, slot, etc), nunca Tile,
	-- porque já garantimos acima que target está dentro do inventário do player.
	if parent then
		newBackpack = parent:addItem(nextBackpackId, 1)
	end

	if not newBackpack then
		player:sendCancelMessage("Something went wrong, try again.")
		return true
	end

	-- só remove o item antigo e o item de upgrade DEPOIS de confirmar que o novo já existe
	target:remove(1)
	item:remove(1)

	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Your rune backpack has been upgraded.")
	return true
end