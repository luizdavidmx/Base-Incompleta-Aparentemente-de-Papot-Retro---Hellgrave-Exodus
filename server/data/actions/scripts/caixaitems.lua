function onUse(player, item, fromPosition, target, toPosition)

    local lootTable = {
		-- HELMETS
		{itemId = 2471, count = 1, chance = 1}, -- Golden helmet
		{itemId = 2492, count = 1, chance = 1}, -- Dragon scale helmet
		{itemId = 2342, count = 1, chance = 1}, -- Helmet of the Ancients
		{itemId = 2496, count = 1, chance = 1}, -- Horned helmet
		{itemId = 2474, count = 1, chance = 1}, -- Winged helmet
		{itemId = 2498, count = 1, chance = 2}, -- Royal helmet
		{itemId = 2497, count = 1, chance = 3}, -- Crusader helmet
		{itemId = 2491, count = 1, chance = 4}, -- Crown helmet
		{itemId = 2490, count = 1, chance = 5}, -- Dark helmet
		{itemId = 2502, count = 1, chance = 3}, -- Dwarven helmet
		{itemId = 2457, count = 1, chance = 5}, -- Steel helmet
		{itemId = 2481, count = 1, chance = 5}, -- Soldier helmet

		-- ARMOR
		{itemId = 2472, count = 1, chance = 1}, -- Magic Plate Armor
		{itemId = 2494, count = 1, chance = 1}, -- Demon Armor
		{itemId = 2492, count = 1, chance = 1}, -- Dragon Scale Mail
		{itemId = 2466, count = 1, chance = 2}, -- Golden Armor
		{itemId = 2487, count = 1, chance = 3}, -- Crown Armor
		{itemId = 2500, count = 1, chance = 2}, -- Amazon Armor
		{itemId = 2476, count = 1, chance = 4}, -- Knight Armor
		{itemId = 2656, count = 1, chance = 3}, -- Blue Robe
		{itemId = 2486, count = 1, chance = 5}, -- Noble Armor
		{itemId = 2489, count = 1, chance = 6}, -- Dark Armor
		{itemId = 2503, count = 1, chance = 2}, -- Dwarven Armor
		{itemId = 2463, count = 1, chance = 5}, -- Plate Armor
		{itemId = 2465, count = 1, chance = 6}, -- Brass Armor
		{itemId = 2505, count = 1, chance = 5}, -- Elven Mail

		-- SHIELDS
		{itemId = 2523, count = 1, chance = 1}, -- Blessed Shield
		{itemId = 2522, count = 1, chance = 1}, -- Great Shield
		{itemId = 2514, count = 1, chance = 2}, -- Mastermind Shield
		{itemId = 2520, count = 1, chance = 3}, -- Demon Shield
		{itemId = 2534, count = 1, chance = 4}, -- Vampire Shield
		{itemId = 2536, count = 1, chance = 5}, -- Medusa Shield
		{itemId = 2516, count = 1, chance = 6}, -- Dragon Shield
		{itemId = 2518, count = 1, chance = 6}, -- Beholder Shield

		-- LEGS
		{itemId = 2469, count = 1, chance = 1}, -- Dragon scale legs
		{itemId = 2495, count = 1, chance = 1}, -- Demon legs
		{itemId = 2470, count = 1, chance = 1}, -- Golden legs
		{itemId = 2488, count = 1, chance = 2}, -- Crown legs
		{itemId = 2477, count = 1, chance = 5}, -- Knight legs
		{itemId = 2647, count = 1, chance = 8}, -- Plate legs

		-- ARMAS: AXES
		{itemId = 2429, count = 1, chance = 5}, -- Barbarian Axe
		{itemId = 2435, count = 1, chance = 2}, -- Dwarven Axe
		{itemId = 2430, count = 1, chance = 3}, -- Knight Axe
		{itemId = 2432, count = 1, chance = 2}, -- Fire Axe
		{itemId = 2431, count = 1, chance = 1}, -- Stonecutter Axe

		-- ARMAS: SWORDS
		{itemId = 2383, count = 1, chance = 5}, -- Spike Sword
		{itemId = 2409, count = 1, chance = 4}, -- Serpent Sword
		{itemId = 2392, count = 1, chance = 3}, -- Fire Sword
		{itemId = 2407, count = 1, chance = 2}, -- Bright Sword
		{itemId = 2400, count = 1, chance = 1}, -- Magic Sword

		-- ARMAS: CLUBS
		{itemId = 2445, count = 1, chance = 1}, -- Crystal Mace
		{itemId = 2421, count = 1, chance = 1}, -- Thunder Hammer
		{itemId = 7450, count = 1, chance = 1}, -- Hammer of Prophecy
		{itemId = 7758, count = 1, chance = 5}, -- War Hammer
	}


    local totalChance = 0
	for _, loot in ipairs(lootTable) do
		totalChance = totalChance + loot.chance
	end

	local randomValue = math.random() * totalChance
	local chanceCounter = 0

	for _, loot in ipairs(lootTable) do
		chanceCounter = chanceCounter + loot.chance
		if randomValue <= chanceCounter then
			player:addItem(loot.itemId, loot.count)
			item:remove(1)
			return true
		end
	end

    item:remove(1)
    return true
end
