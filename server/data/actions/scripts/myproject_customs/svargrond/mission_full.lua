function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getStorageValue(12200) >= 40 then
		player:sendTextMessage(MESSAGE_STATUS_SMALL, "You have already completed The Ice Islands Quest.")
		return true
	end

	-- The Ice Islands Quest completa
	player:setStorageValue(12200, 40) -- The Ice Islands Questline final até Norseman Outfit

	player:setStorageValue(12201, 3) -- Befriending the Musher complete
	player:setStorageValue(12202, 5) -- Nibelor 1: Breaking the Ice complete
	player:setStorageValue(12203, 3) -- Nibelor 2: Ecological Terrorism complete
	player:setStorageValue(12204, 2) -- Nibelor 3: Artful Sabotage complete
	player:setStorageValue(12205, 6) -- Nibelor 4: Berserk Brewery complete
	player:setStorageValue(12206, 8) -- Nibelor 5: Cure the Dogs complete
	player:setStorageValue(12207, 3) -- The Secret of Helheim complete
	player:setStorageValue(12208, 4) -- The Contact complete
	player:setStorageValue(12209, 2) -- Formorgar Mines 1: The Mission complete
	player:setStorageValue(12210, 2) -- Formorgar Mines 2: Ghostwhisperer complete
	player:setStorageValue(12211, 2) -- Formorgar Mines 3: The Secret complete
	player:setStorageValue(12212, 6) -- Formorgar Mines 4: Retaliation complete

	-- Storages extras usados nos scripts da Ice Islands
	player:setStorageValue(Storage.TheIceIslands.Questline, 40)
	player:setStorageValue(Storage.TheIceIslands.yakchalDoor, 1)

	player:setStorageValue(Storage.TheIceIslands.Obelisk01, 5)
	player:setStorageValue(Storage.TheIceIslands.Obelisk02, 5)
	player:setStorageValue(Storage.TheIceIslands.Obelisk03, 5)
	player:setStorageValue(Storage.TheIceIslands.Obelisk04, 5)

	-- Norseman Outfit base
	player:setStorageValue(Storage.OutfitQuest.DefaultStart, 1)
	player:setStorageValue(Storage.OutfitQuest.NorsemanAddon, 1)

	player:addOutfit(185, 0) -- Male Norseman
	player:addOutfit(186, 0) -- Female Norseman

	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have completed The Ice Islands Quest and received the Norseman outfit.")

	item:remove(1)
	return true
end