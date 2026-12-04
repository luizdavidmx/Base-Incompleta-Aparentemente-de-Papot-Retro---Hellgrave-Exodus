local STORAGE_GLOBAL_DEPOT = 9631258
local NO_TOWN_ID = 0
local NO_TOWN_NAME = "Hall (No Town)"

local TOWN_NAMES = {
	[1] = "Ab'Dendriel",
	[2] = "Kazordoon",
	[3] = "Thais",
	[4] = "Venore",
	[5] = "Carlin",
	[6] = "Ankrahmun",
	[7] = "Darashia",
	[8] = "Port Hope",
	[9] = "Edron",
	[11] = "Rookgaard",
	[14] = "Fibula",
	[15] = "Cormaya",
	[19] = "Senja",
	[20] = "Svargrond"
}

local function getDepotItemCount(depot)
	if not depot then
		return 0
	end

	if depot.getItemHoldingCount then
		return depot:getItemHoldingCount()
	end

	return depot:getSize()
end

local function getTownName(town)
	local townId = town:getId()

	if town.getName then
		local name = town:getName()
		if name and name ~= "" then
			return name
		end
	end

	return TOWN_NAMES[townId] or ("Town ID " .. townId)
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getStorageValue(STORAGE_GLOBAL_DEPOT) >= 1 then
		player:sendCancelMessage("You already have global depot access.")
		return true
	end

	local depotsWithItems = {}

	-- Checa o depot "sem town" (id 0) primeiro, pois Game.getTowns() não retorna ele
	local noTownDepot = player:getDepotChest(NO_TOWN_ID, false)
	local noTownItemCount = getDepotItemCount(noTownDepot)
	if noTownItemCount > 0 then
		table.insert(depotsWithItems, {
			name = NO_TOWN_NAME,
			id = NO_TOWN_ID,
			count = noTownItemCount
		})
	end

	for _, town in ipairs(Game.getTowns()) do
		local townId = town:getId()
		local depot = player:getDepotChest(townId, false)
		local itemCount = getDepotItemCount(depot)

		if itemCount > 0 then
			table.insert(depotsWithItems, {
				name = getTownName(town),
				id = townId,
				count = itemCount
			})
		end
	end

	if #depotsWithItems > 0 then
		local message = "You need to empty all your city depots before activating global depot access.\n\n"

		for _, depotInfo in ipairs(depotsWithItems) do
			message = message .. depotInfo.name .. " depot: " .. depotInfo.count .. " item(s)\n"
		end

		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, message)
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
		return true
	end

	player:setStorageValue(STORAGE_GLOBAL_DEPOT, 1)
	item:remove(1)

	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have unlocked global depot access. All depots now share the same items.")
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
	return true
end