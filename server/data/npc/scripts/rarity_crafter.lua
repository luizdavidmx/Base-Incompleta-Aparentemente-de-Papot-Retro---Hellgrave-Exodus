local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

local talkState = {}

local config = {
    rare = {
        name = "Rare",
        rarityId = ITEM_RARITY_RARE,
        needItems = 8,
        randomCost = 10000,
        categoryCost = 30000
    },

    epic = {
        name = "Epic",
        rarityId = ITEM_RARITY_EPIC,
        needItems = 16,
        randomCost = 25000,
        categoryCost = 75000
    },

    legendary = {
        name = "Legendary",
        rarityId = ITEM_RARITY_LEGENDARY,
        needItems = 32,
        randomCost = 50000,
        categoryCost = 150000
    }
}

local lootTable = {
    {itemId = 2471, chance = 0.01, tier = "SS"},
    {itemId = 2506, chance = 0.01, tier = "SS"},
    {itemId = 2342, chance = 0.01, tier = "SS"},
    {itemId = 2472, chance = 0.01, tier = "SS"},
    {itemId = 2523, chance = 0.01, tier = "SS"},
    {itemId = 2522, chance = 0.01, tier = "SS"},
    {itemId = 2469, chance = 0.01, tier = "SS"},
    {itemId = 2495, chance = 0.01, tier = "SS"},
    {itemId = 2470, chance = 0.01, tier = "SS"},
    {itemId = 2431, chance = 0.01, tier = "SS"},
    {itemId = 2400, chance = 0.01, tier = "SS"},
    {itemId = 2390, chance = 0.01, tier = "SS"},
    {itemId = 2408, chance = 0.01, tier = "SS"},
    {itemId = 2415, chance = 0.01, tier = "SS"},
    {itemId = 7450, chance = 0.01, tier = "SS"},
    {itemId = 2187, chance = 0.01, tier = "SS"},
    {itemId = 2183, chance = 0.01, tier = "SS"},
    {itemId = 2421, chance = 0.01, tier = "SS"},

    {itemId = 2494, chance = 0.01, tier = "S"},
    {itemId = 2466, chance = 0.01, tier = "S"},
    {itemId = 2407, chance = 0.01, tier = "S"},
    {itemId = 2393, chance = 0.01, tier = "S"},
    {itemId = 2414, chance = 0.01, tier = "S"},
    {itemId = 2514, chance = 0.01, tier = "S"},
    {itemId = 2542, chance = 0.01, tier = "S"},
    {itemId = 2189, chance = 0.01, tier = "S"},
    {itemId = 2181, chance = 0.01, tier = "S"},
    {itemId = 28457, chance = 0.01, tier = "S"},

    {itemId = 2496, chance = 0.1, tier = "A"},
    {itemId = 2474, chance = 0.1, tier = "A"},
    {itemId = 2493, chance = 0.1, tier = "A"},
    {itemId = 2499, chance = 0.1, tier = "A"},
    {itemId = 2498, chance = 0.1, tier = "A"},
    {itemId = 2497, chance = 0.1, tier = "A"},
    {itemId = 2491, chance = 0.1, tier = "A"},
    {itemId = 2475, chance = 0.1, tier = "A"},
    {itemId = 2487, chance = 0.1, tier = "A"},
    {itemId = 2488, chance = 0.1, tier = "A"},
    {itemId = 2477, chance = 0.1, tier = "A"},
    {itemId = 2519, chance = 0.1, tier = "A"},
    {itemId = 2520, chance = 0.1, tier = "A"},
    {itemId = 2534, chance = 0.1, tier = "A"},
    {itemId = 2536, chance = 0.1, tier = "A"},
    {itemId = 2528, chance = 0.1, tier = "A"},
    {itemId = 2517, chance = 0.1, tier = "A"},
    {itemId = 2537, chance = 0.1, tier = "A"},
    {itemId = 2538, chance = 0.1, tier = "A"},
    {itemId = 2539, chance = 0.1, tier = "A"},
    {itemId = 2387, chance = 0.1, tier = "A"},
    {itemId = 2392, chance = 0.1, tier = "A"},
    {itemId = 2424, chance = 0.1, tier = "A"},
    {itemId = 2425, chance = 0.1, tier = "A"},
    {itemId = 2426, chance = 0.1, tier = "A"},
    {itemId = 2427, chance = 0.1, tier = "A"},
    {itemId = 2432, chance = 0.1, tier = "A"},
    {itemId = 2436, chance = 0.1, tier = "A"},
    {itemId = 2440, chance = 0.1, tier = "A"},
    {itemId = 2451, chance = 0.1, tier = "A"},
    {itemId = 2445, chance = 0.1, tier = "A"},
    {itemId = 2188, chance = 0.1, tier = "A"},
    {itemId = 2185, chance = 0.1, tier = "A"},
    {itemId = 2444, chance = 0.1, tier = "A"},
    {itemId = 2492, chance = 0.1, tier = "A"},
    {itemId = 2500, chance = 0.1, tier = "A"},
    {itemId = 2656, chance = 0.1, tier = "A"},

    {itemId = 2455, chance = 0.1, tier = "B"},
    {itemId = 2456, chance = 0.1, tier = "B"},
    {itemId = 2435, chance = 0.1, tier = "B"},
    {itemId = 2430, chance = 0.1, tier = "B"},
    {itemId = 2409, chance = 0.1, tier = "B"},
    {itemId = 2434, chance = 0.1, tier = "B"},
    {itemId = 2191, chance = 0.1, tier = "B"},
    {itemId = 2186, chance = 0.1, tier = "B"},
    {itemId = 2504, chance = 0.1, tier = "B"},
    {itemId = 2502, chance = 0.1, tier = "B"},
    {itemId = 28456, chance = 0.1, tier = "B"},

    {itemId = 2490, chance = 1, tier = "C"},
    {itemId = 2457, chance = 1, tier = "C"},
    {itemId = 2481, chance = 1, tier = "C"},
    {itemId = 2479, chance = 1, tier = "C"},
    {itemId = 2462, chance = 1, tier = "C"},
    {itemId = 28455, chance = 1, tier = "C"},
    {itemId = 2476, chance = 1, tier = "C"},
    {itemId = 2486, chance = 1, tier = "C"},
    {itemId = 2489, chance = 1, tier = "C"},
    {itemId = 2503, chance = 1, tier = "C"},
    {itemId = 2463, chance = 1, tier = "C"},
    {itemId = 2465, chance = 1, tier = "C"},
    {itemId = 2505, chance = 1, tier = "C"},
    {itemId = 2647, chance = 1, tier = "C"},
    {itemId = 2516, chance = 1, tier = "C"},
    {itemId = 2518, chance = 1, tier = "C"},
    {itemId = 2515, chance = 1, tier = "C"},
    {itemId = 2533, chance = 1, tier = "C"},
    {itemId = 2535, chance = 1, tier = "C"},
    {itemId = 2532, chance = 1, tier = "C"},
    {itemId = 2527, chance = 1, tier = "C"},
    {itemId = 2525, chance = 1, tier = "C"},
    {itemId = 2521, chance = 1, tier = "C"},
    {itemId = 2540, chance = 1, tier = "C"},
    {itemId = 2377, chance = 1, tier = "C"},
    {itemId = 2383, chance = 1, tier = "C"},
    {itemId = 2391, chance = 1, tier = "C"},
    {itemId = 2423, chance = 1, tier = "C"},
    {itemId = 2429, chance = 1, tier = "C"},
    {itemId = 2190, chance = 1, tier = "C"},
    {itemId = 2182, chance = 1, tier = "C"},
    {itemId = 28454, chance = 1, tier = "C"},

    {itemId = 2473, chance = 2, tier = "D"},
    {itemId = 2459, chance = 2, tier = "D"},
    {itemId = 2480, chance = 2, tier = "D"},
    {itemId = 2460, chance = 2, tier = "D"},
    {itemId = 2483, chance = 2, tier = "D"},
    {itemId = 2478, chance = 2, tier = "D"},
    {itemId = 2648, chance = 2, tier = "D"},
    {itemId = 2507, chance = 2, tier = "D"},
    {itemId = 2509, chance = 2, tier = "D"},
    {itemId = 2511, chance = 2, tier = "D"},
    {itemId = 2513, chance = 2, tier = "D"},
    {itemId = 2524, chance = 2, tier = "D"},
    {itemId = 2531, chance = 2, tier = "D"},
    {itemId = 2529, chance = 2, tier = "D"},
    {itemId = 2530, chance = 2, tier = "D"},
    {itemId = 2541, chance = 2, tier = "D"},
    {itemId = 2378, chance = 2, tier = "D"},
    {itemId = 2381, chance = 2, tier = "D"},
    {itemId = 2394, chance = 2, tier = "D"},
    {itemId = 2395, chance = 2, tier = "D"},
    {itemId = 2397, chance = 2, tier = "D"},
    {itemId = 2411, chance = 2, tier = "D"},
    {itemId = 2412, chance = 2, tier = "D"},
    {itemId = 2413, chance = 2, tier = "D"},
    {itemId = 2417, chance = 2, tier = "D"},
    {itemId = 2419, chance = 2, tier = "D"},
    {itemId = 2422, chance = 2, tier = "D"},
    {itemId = 2428, chance = 2, tier = "D"},
    {itemId = 2439, chance = 2, tier = "D"},
    {itemId = 2441, chance = 2, tier = "D"},
    {itemId = 2442, chance = 2, tier = "D"},
    {itemId = 28453, chance = 2, tier = "D"},

    {itemId = 2458, chance = 2, tier = "E"},
    {itemId = 2482, chance = 2, tier = "E"},
    {itemId = 2461, chance = 2, tier = "E"},
    {itemId = 2464, chance = 2, tier = "E"},
    {itemId = 2484, chance = 2, tier = "E"},
    {itemId = 2467, chance = 2, tier = "E"},
    {itemId = 2485, chance = 2, tier = "E"},
    {itemId = 2468, chance = 2, tier = "E"},
    {itemId = 2649, chance = 2, tier = "E"},
    {itemId = 2510, chance = 2, tier = "E"},
    {itemId = 2512, chance = 2, tier = "E"},
    {itemId = 2526, chance = 2, tier = "E"},
    {itemId = 2376, chance = 2, tier = "E"},
    {itemId = 2379, chance = 2, tier = "E"},
    {itemId = 2380, chance = 2, tier = "E"},
    {itemId = 2382, chance = 2, tier = "E"},
    {itemId = 2384, chance = 2, tier = "E"},
    {itemId = 2385, chance = 2, tier = "E"},
    {itemId = 2386, chance = 2, tier = "E"},
    {itemId = 2388, chance = 2, tier = "E"},
    {itemId = 2398, chance = 2, tier = "E"},
    {itemId = 2401, chance = 2, tier = "E"},
    {itemId = 2402, chance = 2, tier = "E"},
    {itemId = 2403, chance = 2, tier = "E"},
    {itemId = 2404, chance = 2, tier = "E"},
    {itemId = 2405, chance = 2, tier = "E"},
    {itemId = 2406, chance = 2, tier = "E"},
    {itemId = 2416, chance = 2, tier = "E"},
    {itemId = 2418, chance = 2, tier = "E"},
    {itemId = 2420, chance = 2, tier = "E"},
    {itemId = 2437, chance = 2, tier = "E"},
    {itemId = 2448, chance = 2, tier = "E"},
    {itemId = 2449, chance = 2, tier = "E"},
    {itemId = 28452, chance = 2, tier = "E"},
    {itemId = 2450, chance = 2, tier = "E"}
}

local itemCategories = {
    helmet = {
        2471, 2506, 2342, 2496, 2474, 2493, 2499, 2498, 2497, 2491, 2475,
        2502, 2490, 2457, 2481, 2479, 2462, 2473, 2459, 2480, 2460,
        2458, 2482, 2461
    },

    armor = {
        2472, 2494, 2466, 2487, 2492, 2500, 2656, 2476, 2486, 2489,
        2503, 2463, 2465, 2505, 2483, 2464, 2484, 2467, 2485
    },

    legs = {
        2469, 2495, 2470, 2488, 2477, 2504, 2647, 2478, 2648, 2507,
        2468, 2649
    },

    shield = {
        2523, 2522, 2514, 2542, 2519, 2520, 2534, 2536, 2528, 2517,
        2537, 2538, 2539, 2516, 2518, 2515, 2533, 2535, 2532, 2527,
        2525, 2521, 2540, 2509, 2511, 2513, 2524, 2531, 2529, 2530,
        2541, 2510, 2512, 2526
    },

    weapon = {
        2431, 2400, 2390, 2408, 2415, 7450, 2187, 2183, 2421,
        2407, 2393, 2414, 2189, 2181, 28457,
        2387, 2392, 2424, 2425, 2426, 2427, 2432, 2436, 2440, 2451,
        2445, 2188, 2185, 2444,
        2455, 2456, 2435, 2430, 2409, 2434, 2191, 2186, 28456,
        28455, 2377, 2383, 2391, 2423, 2429, 2190, 2182, 28454,
        2378, 2381, 2394, 2395, 2397, 2411, 2412, 2413, 2417, 2419,
        2422, 2428, 2439, 2441, 2442, 28453,
        2376, 2379, 2380, 2382, 2384, 2385, 2386, 2388, 2398, 2401,
        2402, 2403, 2404, 2405, 2406, 2416, 2418, 2420, 2437, 2448,
        2449, 28452, 2450
    }
}

local function buildCategoryLookup()
    local lookup = {}

    for category, ids in pairs(itemCategories) do
        for i = 1, #ids do
            lookup[ids[i]] = category
        end
    end

    return lookup
end

local categoryByItemId = buildCategoryLookup()

local function normalizeCategory(category)
    if category == "weapons" or category == "weapon" or category == "arma" or category == "armas" then
        return "weapon"
    end

    if category == "helmets" or category == "helmet" or category == "capacete" or category == "capacetes" then
        return "helmet"
    end

    if category == "armors" or category == "armor" or category == "armadura" or category == "armaduras" then
        return "armor"
    end

    if category == "leg" or category == "legs" or category == "calca" or category == "calcas" then
        return "legs"
    end

    if category == "shields" or category == "shield" or category == "escudo" or category == "escudos" then
        return "shield"
    end

    return category
end

local function getCategoriesText()
    local categories = {}

    for categoryName, _ in pairs(itemCategories) do
        categories[#categories + 1] = categoryName
    end

    table.sort(categories)
    return table.concat(categories, ", ")
end

local function getCategoryPool(category)
    local pool = {}

    for i = 1, #lootTable do
        local itemData = lootTable[i]

        if categoryByItemId[itemData.itemId] == category then
            pool[#pool + 1] = itemData
        end
    end

    return pool
end

local function rollWeightedItem(pool)
    if not pool or #pool == 0 then
        return nil
    end

    local totalChance = 0

    for i = 1, #pool do
        totalChance = totalChance + (pool[i].chance or 0)
    end

    if totalChance <= 0 then
        return nil
    end

    local roll = math.random() * totalChance
    local current = 0

    for i = 1, #pool do
        current = current + (pool[i].chance or 0)

        if roll <= current then
            return pool[i]
        end
    end

    return pool[#pool]
end

local function collectRarityItemsFromContainer(container, rarityId, list, maxAmount)
    if not container or not container:isContainer() then
        return
    end

    for i = 0, container:getSize() - 1 do
        if #list >= maxAmount then
            return
        end

        local item = container:getItem(i)

        if item then
            if item:isContainer() then
                collectRarityItemsFromContainer(item, rarityId, list, maxAmount)
            else
                if item:getRarity() == rarityId then
                    list[#list + 1] = item
                end
            end
        end
    end
end

local function getRarityItemsFromBackpack(player, rarityId, amount)
    local items = {}
    local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)

    if not backpack or not backpack:isContainer() then
        return items
    end

    collectRarityItemsFromContainer(backpack, rarityId, items, amount)

    return items
end

local function removePlayerMoney(player, amount)
    if player:removeMoney(amount) then
        return true
    end

    local bankBalance = player:getBankBalance()

    if bankBalance >= amount then
        player:setBankBalance(bankBalance - amount)
        return true
    end

    return false
end

local function doCraft(cid, rarityKey, mode, category)
    local player = Player(cid)

    if not player then
        return true
    end

    local rarityData = config[rarityKey]

    if not rarityData then
        npcHandler:say("This rarity does not exist.", cid)
        return true
    end

    local cost = mode == "random" and rarityData.randomCost or rarityData.categoryCost
    local pool = mode == "random" and lootTable or getCategoryPool(category)
    local selectedData = rollWeightedItem(pool)

    if not selectedData then
        npcHandler:say("This reward pool has no configured items.", cid)
        return true
    end

    local itemId = selectedData.itemId
    local itemType = ItemType(itemId)

    if not itemType or itemType:getId() == 0 then
        npcHandler:say("The rolled item does not exist. Please contact the staff. ItemId: " .. itemId .. ".", cid)
        return true
    end

    local requiredItems = getRarityItemsFromBackpack(player, rarityData.rarityId, rarityData.needItems)

    if #requiredItems < rarityData.needItems then
        npcHandler:say(
            "You need at least " .. rarityData.needItems .. " " .. rarityData.name ..
            " items inside your backpack to craft this.",
            cid
        )
        return true
    end

    if player:getMoney() + player:getBankBalance() < cost then
        npcHandler:say("You need " .. cost .. " gold coins to craft this item.", cid)
        return true
    end

    if player:getFreeCapacity() < itemType:getWeight(1) then
        npcHandler:say("You do not have enough capacity to receive this item.", cid)
        return true
    end

    local createdItem = Game.createItem(itemId, 1)

    if not createdItem then
        npcHandler:say("It was not possible to create the rolled item. Please contact the staff. ItemId: " .. itemId .. ".", cid)
        return true
    end

    if not createdItem:canReceiveRarity() then
        createdItem:remove()
        npcHandler:say("The rolled item cannot receive rarity. Nothing was charged. Please contact the staff. ItemId: " .. itemId .. ".", cid)
        return true
    end

    if not createdItem:applyRarity(rarityData.rarityId) then
        createdItem:remove()
        npcHandler:say("The rolled item could not receive this rarity. Nothing was charged. Please contact the staff. ItemId: " .. itemId .. ".", cid)
        return true
    end

    local ret = player:addItemEx(createdItem, false)

    if ret ~= RETURNVALUE_NOERROR then
        createdItem:remove()
        npcHandler:say("You do not have enough capacity or inventory space to receive this item.", cid)
        return true
    end

    if not removePlayerMoney(player, cost) then
        createdItem:remove()
        npcHandler:say("You do not have enough money.", cid)
        return true
    end

    for i = 1, rarityData.needItems do
        if requiredItems[i] and requiredItems[i]:isItem() then
            requiredItems[i]:remove(1)
        end
    end

    local itemName = itemType:getName()

    if mode == "random" then
        npcHandler:say("Craft completed! You received: " .. rarityData.name .. " " .. itemName .. ".", cid)
    else
        npcHandler:say("Craft completed! You received a item from the " .. category .. " category: " .. rarityData.name .. " " .. itemName .. ".", cid)
    end

    talkState[cid] = nil
    return true
end

function onCreatureAppear(cid)
    npcHandler:onCreatureAppear(cid)
end

function onCreatureDisappear(cid)
    npcHandler:onCreatureDisappear(cid)
    talkState[cid] = nil
end

function onCreatureSay(cid, type, msg)
    npcHandler:onCreatureSay(cid, type, msg)
end

function onThink()
    npcHandler:onThink()
end

local function creatureSayCallback(cid, type, msg)
    if not npcHandler:isFocused(cid) then
        return false
    end

    msg = msg:lower()

    if msg == "craft" or msg == "rarity" then
        talkState[cid] = {
            step = "choose_rarity"
        }

        npcHandler:say("I can craft {rare}, {epic}, or {legendary} items. Which rarity do you want?", cid)
        return true
    end

    local state = talkState[cid]

    if not state then
        npcHandler:say("Say {craft} to start.", cid)
        return true
    end

    if state.step == "choose_rarity" then
        if not config[msg] then
            npcHandler:say("Choose a valid rarity: {rare}, {epic}, or {legendary}.", cid)
            return true
        end

        local rarityData = config[msg]

        talkState[cid] = {
            step = "choose_mode",
            rarityKey = msg
        }

        npcHandler:say(
            "To craft a " .. rarityData.name ..
            " item, you need " .. rarityData.needItems .. " " .. rarityData.name ..
            " items inside your backpack. The {random} mode costs " .. rarityData.randomCost ..
            " gold. The {category} mode costs " .. rarityData.categoryCost ..
            " gold. Which mode do you want?",
            cid
        )
        return true
    end

    if state.step == "choose_mode" then
        if msg == "random" or msg == "aleatorio" then
            return doCraft(cid, state.rarityKey, "random", nil)
        end

        if msg == "category" or msg == "categoria" then
            talkState[cid] = {
                step = "choose_category",
                rarityKey = state.rarityKey
            }

            npcHandler:say("Choose a category: {" .. getCategoriesText() .. "}.", cid)
            return true
        end

        npcHandler:say("Choose {random} or {category}.", cid)
        return true
    end

    if state.step == "choose_category" then
        local rarityKey = state.rarityKey
        local category = normalizeCategory(msg)

        if not itemCategories[category] then
            npcHandler:say("Invalid category. Choose one of these: {" .. getCategoriesText() .. "}.", cid)
            return true
        end

        return doCraft(cid, rarityKey, "category", category)
    end

    return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())