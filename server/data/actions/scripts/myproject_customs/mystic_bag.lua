local config = {
    openEffect = 260,
    outfitTime = 60 * 1000,

    pityStorage = 9657851,
    pityResetAt = 2000,

    rarityChance = {
        legendary = 1,
        epic = 5,
        rare = 10
    },

    pityRewards = {
        [20] = "C",
        [50] = "C",
        [80] = "B",
        [200] = "A",
        [1000] = "S",
        [2000] = "SS"
    }
}

local lootTable = {

    -- S - 0.01
    {itemId = 2494, chance = 0.01, tier = "SS"}, -- Demon Armor
    {itemId = 2466, chance = 0.01, tier = "S"}, -- Golden Armor
    {itemId = 2407, chance = 0.01, tier = "S"}, -- Bright Sword
    {itemId = 2393, chance = 0.01, tier = "S"}, -- Giant Sword
    {itemId = 2414, chance = 0.01, tier = "S"}, -- Dragon Lance
    {itemId = 2189, chance = 0.01, tier = "S"}, -- Wand of Cosmic Energy
    {itemId = 2181, chance = 0.01, tier = "S"}, -- Terra Rod
    {itemId = 28457, chance = 0.01, tier = "S"}, -- Bambus Jo
    {itemId = 2498, chance = 0.01, tier = "S"}, -- Royal Helmet

    -- A - 0.1
    --{itemId = 2499, chance = 0.1, tier = "A"}, -- Amazon Helmet
    {itemId = 2497, chance = 0.1, tier = "A"}, -- Crusader Helmet
    {itemId = 2491, chance = 0.1, tier = "A"}, -- Crown Helmet
    {itemId = 2475, chance = 0.1, tier = "A"}, -- Warrior Helmet

    {itemId = 2487, chance = 0.1, tier = "A"}, -- Crown Armor
    {itemId = 2488, chance = 0.1, tier = "A"}, -- Crown Legs
    {itemId = 2477, chance = 0.1, tier = "A"}, -- Knight Legs

    {itemId = 2519, chance = 0.1, tier = "A"}, -- Crown Shield
    {itemId = 2520, chance = 0.1, tier = "A"}, -- Demon Shield
    {itemId = 2534, chance = 0.1, tier = "A"}, -- Vampire Shield
    {itemId = 2536, chance = 0.1, tier = "A"}, -- Medusa Shield
    {itemId = 2528, chance = 0.1, tier = "A"}, -- Tower Shield
    {itemId = 2517, chance = 0.1, tier = "A"}, -- Shield of Honour
    --{itemId = 2537, chance = 0.1, tier = "A"}, -- Amazon Shield
    {itemId = 2538, chance = 0.1, tier = "A"}, -- Eagle Shield
    {itemId = 2539, chance = 0.1, tier = "A"}, -- Phoenix Shield

    {itemId = 2387, chance = 0.1, tier = "A"}, -- Double Axe
    {itemId = 2392, chance = 0.1, tier = "A"}, -- Fire Sword
    --{itemId = 2424, chance = 0.1, tier = "A"}, -- Silver Mace
    {itemId = 2425, chance = 0.1, tier = "A"}, -- Obsidian Lance
    {itemId = 2426, chance = 0.1, tier = "A"}, -- Naginata
    {itemId = 2427, chance = 0.1, tier = "A"}, -- Guardian Halberd
    {itemId = 2432, chance = 0.1, tier = "A"}, -- Fire Axe
    {itemId = 2436, chance = 0.1, tier = "A"}, -- Skull Staff
    {itemId = 2440, chance = 0.1, tier = "A"}, -- Daramian Waraxe
    {itemId = 2451, chance = 0.1, tier = "A"}, -- Djinn Blade
    {itemId = 2445, chance = 0.1, tier = "A"}, -- Crystal Mace
    {itemId = 2188, chance = 0.1, tier = "A"}, -- Wand of Decay
    {itemId = 2185, chance = 0.1, tier = "A"}, -- Necrotic Rod
    {itemId = 2444, chance = 0.1, tier = "A"}, -- Hammer
    {itemId = 2492, chance = 0.1, tier = "A"}, -- Dragon Scale Mail
    --{itemId = 2500, chance = 0.1, tier = "A"}, -- Amazon Armor
    {itemId = 2656, chance = 0.1, tier = "A"}, -- Blue Robe

    -- B - 0.1
    {itemId = 2455, chance = 0.1, tier = "B"}, -- Crossbow
    {itemId = 2456, chance = 0.1, tier = "B"}, -- Bow

    {itemId = 2435, chance = 0.1, tier = "B"}, -- Dwarven Axe
    {itemId = 2430, chance = 0.1, tier = "B"}, -- Knight Axe
    {itemId = 2409, chance = 0.1, tier = "B"}, -- Serpent Sword
    {itemId = 2434, chance = 0.1, tier = "B"}, -- Dragon Hammer
    {itemId = 2191, chance = 0.1, tier = "B"}, -- Wand of Dragonbreath
    {itemId = 2186, chance = 0.1, tier = "B"}, -- Moonlight Rod
    --{itemId = 2504, chance = 0.1, tier = "B"}, -- Dwarven Legs
    {itemId = 2502, chance = 0.1, tier = "B"}, -- Dwarven Helmet
    {itemId = 28456, chance = 0.1, tier = "B"}, -- pair of iron fists

    -- C - 1
    {itemId = 2490, chance = 1, tier = "C"}, -- Dark Helmet
    {itemId = 2457, chance = 1, tier = "C"}, -- Steel Helmet
    {itemId = 2481, chance = 1, tier = "C"}, -- Soldier Helmet
    {itemId = 2479, chance = 1, tier = "C"}, -- Strange Helmet
    {itemId = 2462, chance = 1, tier = "C"}, -- Devil Helmet
    {itemId = 28455, chance = 1, tier = "C"}, -- Nunchako

    {itemId = 2476, chance = 1, tier = "C"}, -- Knight Armor
    {itemId = 2486, chance = 1, tier = "C"}, -- Noble Armor
    {itemId = 2489, chance = 1, tier = "C"}, -- Dark Armor
    --{itemId = 2503, chance = 1, tier = "C"}, -- Dwarven Armor
    {itemId = 2463, chance = 1, tier = "C"}, -- Plate Armor
    {itemId = 2465, chance = 1, tier = "C"}, -- Brass Armor
    --{itemId = 2505, chance = 1, tier = "C"}, -- Elven Mail

    {itemId = 2647, chance = 1, tier = "C"}, -- Plate Legs

    {itemId = 2516, chance = 1, tier = "C"}, -- Dragon Shield
    {itemId = 2518, chance = 1, tier = "C"}, -- Beholder Shield
    {itemId = 2515, chance = 1, tier = "C"}, -- Guardian Shield
    {itemId = 2533, chance = 1, tier = "C"}, -- Griffin Shield
    {itemId = 2535, chance = 1, tier = "C"}, -- Castle Shield
    {itemId = 2532, chance = 1, tier = "C"}, -- Ancient Shield
    {itemId = 2527, chance = 1, tier = "C"}, -- Rose Shield
    {itemId = 2525, chance = 1, tier = "C"}, -- Dwarven Shield
    {itemId = 2521, chance = 1, tier = "C"}, -- Dark Shield
    {itemId = 2540, chance = 1, tier = "C"}, -- Scarab Shield

    {itemId = 2377, chance = 1, tier = "C"}, -- Two Handed Sword
    {itemId = 2383, chance = 1, tier = "C"}, -- Spike Sword
    {itemId = 2391, chance = 1, tier = "C"}, -- War Hammer
    {itemId = 2423, chance = 1, tier = "C"}, -- Clerical Mace
    {itemId = 2429, chance = 1, tier = "C"}, -- Barbarian Axe
    {itemId = 2190, chance = 1, tier = "C"}, -- Wand of Vortex
    {itemId = 2182, chance = 1, tier = "C"}, -- Snakebite Rod
    {itemId = 28454, chance = 1, tier = "C"}, -- traditional sai

    -- D - 2
    {itemId = 2473, chance = 2, tier = "D"}, -- Viking Helmet
    {itemId = 2459, chance = 2, tier = "D"}, -- Iron Helmet
    {itemId = 2480, chance = 2, tier = "D"}, -- Legion Helmet
    {itemId = 2460, chance = 2, tier = "D"}, -- Brass Helmet

    {itemId = 2483, chance = 2, tier = "D"}, -- Scale Armor
    {itemId = 2478, chance = 2, tier = "D"}, -- Brass Legs
    {itemId = 2648, chance = 2, tier = "D"}, -- Chain Legs
    {itemId = 2507, chance = 2, tier = "D"}, -- Elven Legs

    {itemId = 2509, chance = 2, tier = "D"}, -- Steel Shield
    {itemId = 2511, chance = 2, tier = "D"}, -- Brass Shield
    {itemId = 2513, chance = 2, tier = "D"}, -- Battle Shield
    {itemId = 2524, chance = 2, tier = "D"}, -- Ornamented Shield
    {itemId = 2531, chance = 2, tier = "D"}, -- Viking Shield
    {itemId = 2529, chance = 2, tier = "D"}, -- Black Shield
    {itemId = 2530, chance = 2, tier = "D"}, -- Copper Shield
    {itemId = 2541, chance = 2, tier = "D"}, -- Bone Shield

    {itemId = 2378, chance = 2, tier = "D"}, -- Battle Axe
    {itemId = 2381, chance = 2, tier = "D"}, -- Halberd
    {itemId = 2394, chance = 2, tier = "D"}, -- Morning Star
    {itemId = 2395, chance = 2, tier = "D"}, -- Carlin Sword
    {itemId = 2397, chance = 2, tier = "D"}, -- Longsword
    {itemId = 2411, chance = 2, tier = "D"}, -- Poison Dagger
    {itemId = 2412, chance = 2, tier = "D"}, -- Katana
    {itemId = 2413, chance = 2, tier = "D"}, -- Broadsword
    {itemId = 2417, chance = 2, tier = "D"}, -- Battle Hammer
    {itemId = 2419, chance = 2, tier = "D"}, -- Scimitar
    {itemId = 2422, chance = 2, tier = "D"}, -- Iron Hammer
    {itemId = 2428, chance = 2, tier = "D"}, -- Orcish Axe
    {itemId = 2439, chance = 2, tier = "D"}, -- Daramian Mace
    {itemId = 2441, chance = 2, tier = "D"}, -- Daramian Axe
    {itemId = 2442, chance = 2, tier = "D"}, -- Heavy Machete
    {itemId = 28453, chance = 2, tier = "D"}, -- fists of enlightenment

    -- E - 2
    {itemId = 2458, chance = 2, tier = "E"}, -- Chain Helmet
    {itemId = 2482, chance = 2, tier = "E"}, -- Studded Helmet
    {itemId = 2461, chance = 2, tier = "E"}, -- Leather Helmet

    {itemId = 2464, chance = 2, tier = "E"}, -- Chain Armor
    {itemId = 2484, chance = 2, tier = "E"}, -- Studded Armor
    {itemId = 2467, chance = 2, tier = "E"}, -- Leather Armor
    {itemId = 2485, chance = 2, tier = "E"}, -- Doublet
    {itemId = 2468, chance = 2, tier = "E"}, -- Studded Legs
    {itemId = 2649, chance = 2, tier = "E"}, -- Leather Legs

    {itemId = 2510, chance = 2, tier = "E"}, -- Plate Shield
    {itemId = 2512, chance = 2, tier = "E"}, -- Wooden Shield
    {itemId = 2526, chance = 2, tier = "E"}, -- Studded Shield

    {itemId = 2376, chance = 2, tier = "E"}, -- Sword
    {itemId = 2379, chance = 2, tier = "E"}, -- Dagger
    {itemId = 2380, chance = 2, tier = "E"}, -- Hand Axe
    {itemId = 2382, chance = 2, tier = "E"}, -- Club
    {itemId = 2384, chance = 2, tier = "E"}, -- Rapier
    {itemId = 2385, chance = 2, tier = "E"}, -- Sabre
    {itemId = 2386, chance = 2, tier = "E"}, -- Axe
    {itemId = 2388, chance = 2, tier = "E"}, -- Hatchet
    {itemId = 2398, chance = 2, tier = "E"}, -- Mace
    {itemId = 2401, chance = 2, tier = "E"}, -- Staff
    {itemId = 2402, chance = 2, tier = "E"}, -- Silver Dagger
    {itemId = 2403, chance = 2, tier = "E"}, -- Knife
    {itemId = 2404, chance = 2, tier = "E"}, -- Combat Knife
    {itemId = 2405, chance = 2, tier = "E"}, -- Sickle
    {itemId = 2406, chance = 2, tier = "E"}, -- Short Sword
    {itemId = 2416, chance = 2, tier = "E"}, -- Crowbar
    {itemId = 2418, chance = 2, tier = "E"}, -- Golden Sickle
    {itemId = 2420, chance = 2, tier = "E"}, -- Machete
    {itemId = 2437, chance = 2, tier = "E"}, -- Light Mace
    {itemId = 2448, chance = 2, tier = "E"}, -- Studded Club
    {itemId = 2449, chance = 2, tier = "E"}, -- Bone Club
    {itemId = 28452, chance = 2, tier = "E"}, -- Jo Staff
    {itemId = 2450, chance = 2, tier = "E"} -- Bone Sword
}

local function rollLoot()
    local totalChance = 0

    for i = 1, #lootTable do
        totalChance = totalChance + (lootTable[i].chance or 0)
    end

    if totalChance <= 0 then
        return nil
    end

    local roll = math.random() * totalChance
    local currentChance = 0

    for i = 1, #lootTable do
        local reward = lootTable[i]
        currentChance = currentChance + (reward.chance or 0)

        if roll <= currentChance then
            return reward
        end
    end

    return lootTable[#lootTable]
end

local function rollLootByTier(tier)
    local tierItems = {}
    local totalChance = 0

    for i = 1, #lootTable do
        local reward = lootTable[i]

        if reward.tier == tier then
            tierItems[#tierItems + 1] = reward
            totalChance = totalChance + (reward.chance or 0)
        end
    end

    if #tierItems == 0 or totalChance <= 0 then
        return nil
    end

    local roll = math.random() * totalChance
    local currentChance = 0

    for i = 1, #tierItems do
        local reward = tierItems[i]
        currentChance = currentChance + (reward.chance or 0)

        if roll <= currentChance then
            return reward
        end
    end

    return tierItems[#tierItems]
end

local function getPityCount(player)
    local value = player:getStorageValue(config.pityStorage)

    if value < 0 then
        return 0
    end

    return value
end

local function getGuaranteedTierByCount(count)
    return config.pityRewards[count]
end

local function savePityCount(player, count)
    if count >= config.pityResetAt then
        player:setStorageValue(config.pityStorage, 0)
        return
    end

    player:setStorageValue(config.pityStorage, count)
end

local function rollRarity()
    local roll = math.random(1, 100)

    if roll <= config.rarityChance.legendary then
        return ITEM_RARITY_LEGENDARY
    end

    if roll <= config.rarityChance.legendary + config.rarityChance.epic then
        return ITEM_RARITY_EPIC
    end

    if roll <= config.rarityChance.legendary + config.rarityChance.epic + config.rarityChance.rare then
        return ITEM_RARITY_RARE
    end

    return false
end

local function tryApplyRarity(createdItem, rarityId)
    if not createdItem or not rarityId then
        return false
    end

    if not createdItem:canReceiveRarity() then
        return false
    end

    return createdItem:applyRarity(rarityId)
end

local function transformPlayerIntoItem(player, itemId)
    local condition = Condition(CONDITION_OUTFIT)
    condition:setTicks(config.outfitTime)
    condition:setOutfit({lookTypeEx = itemId})
    player:addCondition(condition)
end

local function announceRarity(player, rarityId)
    local text = nil
    local color = TEXTCOLOR_WHITE

    if rarityId == ITEM_RARITY_RARE then
        text = "RARE"
        color = TEXTCOLOR_LIGHTBLUE

    elseif rarityId == ITEM_RARITY_EPIC then
        text = "EPIC"
        color = TEXTCOLOR_PURPLE

    elseif rarityId == ITEM_RARITY_LEGENDARY then
        text = "LEGENDARY"
        color = TEXTCOLOR_YELLOW
    end

    if not text then
        return
    end

    Game.sendAnimatedText(text, player:getPosition(), color)
end

local function getItemDisplayName(itemId)
    local itemType = ItemType(itemId)

    if not itemType then
        return "unknown item"
    end

    return itemType:getName()
end

local function getRarityName(rarityId)
    if rarityId == ITEM_RARITY_RARE then
        return "Rare"
    end

    if rarityId == ITEM_RARITY_EPIC then
        return "Epic"
    end

    if rarityId == ITEM_RARITY_LEGENDARY then
        return "Legendary"
    end

    return nil
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local currentPityCount = getPityCount(player)
    local nextPityCount = currentPityCount + 1
    local guaranteedTier = getGuaranteedTierByCount(nextPityCount)

    local reward = nil

    if guaranteedTier then
        reward = rollLootByTier(guaranteedTier)
    end

    if not reward then
        reward = rollLoot()
    end

    if not reward then
        item:remove(1)
        return true
    end

    local rolledRarity = rollRarity()
    local rarityApplied = false

    local createdItem = Game.createItem(reward.itemId, 1)
    if not createdItem then
        player:sendCancelMessage("It was not possible to create the reward item.")
        return true
    end

    rarityApplied = tryApplyRarity(createdItem, rolledRarity)

    local ret = player:addItemEx(createdItem, false)
    if ret ~= RETURNVALUE_NOERROR then
        createdItem:remove(1)
        player:sendCancelMessage("You do not have enough capacity or inventory space.")
        return true
    end

    item:remove(1)

    savePityCount(player, nextPityCount)

    player:getPosition():sendMagicEffect(config.openEffect)
    transformPlayerIntoItem(player, reward.itemId)

    if rarityApplied then
        announceRarity(player, rolledRarity)
    end

    local itemName = getItemDisplayName(reward.itemId)
    local message = "You received a " .. itemName

    if rarityApplied then
        message = message .. " [" .. getRarityName(rolledRarity) .. "]"
    end

    message = message .. "."

    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, message)
    return true
end