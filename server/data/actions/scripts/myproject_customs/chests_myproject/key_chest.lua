local config = {
    rewardBagId = 27896,

    potionIds = {28327, 28328},

    runeBackpackIds = {
        28127, -- SD
        28128, -- UH
        28129, -- GFB
        28130, -- Fireball
        28131, -- Explosion
        28132, -- MW
        28446, -- LMM
        28134, -- HMM
        28448  -- Avalanche
    },

    buffPotionIds = {28389, 28390, 28391, 28392, 28393},

    itemPool = {

        {itemId = 2466, chance = 0.030}, -- Golden Armor
        {itemId = 2407, chance = 0.030}, -- Bright Sword
        {itemId = 2189, chance = 0.050}, -- Wand of Cosmic Energy
        {itemId = 2181, chance = 0.050}, -- Terra Rod

        {itemId = 2487, chance = 0.180}, -- Crown Armor
        {itemId = 2445, chance = 0.180}, -- Crystal Mace
        {itemId = 2188, chance = 0.250}, -- Wand of Decay
        {itemId = 2185, chance = 0.250}, -- Necrotic Rod

        {itemId = 2497, chance = 0.600}, -- Crusader Helmet
        {itemId = 2491, chance = 0.600}, -- Crown Helmet
        {itemId = 2500, chance = 0.600}, -- Amazon Armor
        {itemId = 2534, chance = 0.700}, -- Vampire Shield
        {itemId = 2536, chance = 0.700}, -- Medusa Shield
        {itemId = 2519, chance = 0.700}, -- Crown Shield
        {itemId = 2488, chance = 0.700}, -- Crown Legs
        {itemId = 2430, chance = 0.800}, -- Knight Axe
        {itemId = 2432, chance = 0.800}, -- Fire Axe
        {itemId = 2409, chance = 0.800}, -- Serpent Sword
        {itemId = 2392, chance = 0.800}, -- Fire Sword
        {itemId = 2191, chance = 1.000}, -- Wand of Dragonbreath
        {itemId = 2186, chance = 1.000}, -- Moonlight Rod

        {itemId = 2490, chance = 3.500}, -- Dark Helmet
        {itemId = 2457, chance = 3.500}, -- Steel Helmet
        {itemId = 2481, chance = 3.500}, -- Soldier Helmet
        {itemId = 2476, chance = 3.500}, -- Knight Armor
        {itemId = 2656, chance = 3.200}, -- Blue Robe
        {itemId = 2486, chance = 3.500}, -- Noble Armor
        {itemId = 2489, chance = 3.700}, -- Dark Armor
        {itemId = 2463, chance = 4.000}, -- Plate Armor
        {itemId = 2465, chance = 4.000}, -- Brass Armor
        {itemId = 2505, chance = 3.200}, -- Elven Mail
        {itemId = 2516, chance = 3.500}, -- Dragon Shield
        {itemId = 2518, chance = 3.500}, -- Beholder Shield
        {itemId = 2528, chance = 3.200}, -- Tower Shield
        {itemId = 2515, chance = 3.500}, -- Guardian Shield
        {itemId = 2477, chance = 3.500}, -- Knight Legs
        {itemId = 2647, chance = 4.000}, -- Plate Legs
        {itemId = 2429, chance = 3.500}, -- Barbarian Axe
        {itemId = 2383, chance = 3.500}, -- Spike Sword
        {itemId = 2391, chance = 3.500}, -- War Hammer
        {itemId = 2190, chance = 3.000}, -- Wand of Vortex
        {itemId = 2182, chance = 3.000}, -- Snakebite Rod

        {itemId = 2473, chance = 4.500}, -- Viking Helmet
        {itemId = 2459, chance = 4.500}, -- Iron Helmet
        {itemId = 2480, chance = 4.500}, -- Legion Helmet
        {itemId = 2483, chance = 4.700}, -- Scale Armor
        {itemId = 2509, chance = 4.500}, -- Steel Shield
        {itemId = 2511, chance = 4.500}, -- Brass Shield
        {itemId = 2648, chance = 4.500}, -- Chain Legs
        {itemId = 2413, chance = 4.500}, -- Broad Sword
        {itemId = 2395, chance = 4.500}, -- Carlin Sword
        {itemId = 2378, chance = 4.500}, -- Battle Axe
        {itemId = 2381, chance = 4.200}, -- Halberd
        {itemId = 2394, chance = 4.200}, -- Morning Star
        {itemId = 2417, chance = 4.200}, -- Battle Hammer

        {itemId = 2458, chance = 5.000}, -- Chain Helmet
        {itemId = 2482, chance = 5.000}, -- Studded Helmet
        {itemId = 2461, chance = 5.000}, -- Leather Helmet
        {itemId = 2464, chance = 5.200}, -- Chain Armor
        {itemId = 2484, chance = 5.100}, -- Studded Armor
        {itemId = 2467, chance = 5.000}, -- Leather Armor
        {itemId = 2485, chance = 5.000}, -- Doublet
        {itemId = 2510, chance = 5.200}, -- Plate Shield
        {itemId = 2512, chance = 5.000}, -- Wooden Shield
        {itemId = 2526, chance = 5.000}, -- Studded Shield
        {itemId = 2530, chance = 5.000}, -- Copper Shield
        {itemId = 2541, chance = 5.000}, -- Bone Shield
        {itemId = 2468, chance = 5.000}, -- Studded Legs
        {itemId = 2649, chance = 5.000}, -- Leather Legs
        {itemId = 2376, chance = 5.200}, -- Sword
        {itemId = 2385, chance = 5.000}, -- Sabre
        {itemId = 2384, chance = 5.000}, -- Rapier
        {itemId = 2406, chance = 5.000}, -- Short Sword
        {itemId = 2379, chance = 5.000}, -- Dagger
        {itemId = 2420, chance = 5.000}, -- Machete
        {itemId = 2386, chance = 5.000}, -- Axe
        {itemId = 2380, chance = 5.000}, -- Hand Axe
        {itemId = 2388, chance = 5.000}, -- Hatchet
        {itemId = 2398, chance = 5.000}, -- Mace
        {itemId = 2382, chance = 5.000}, -- Club
        {itemId = 2444, chance = 5.000}, -- Hammer
        {itemId = 2401, chance = 5.000}  -- Staff
    },

    rarities = {
        common = {
            name = "Common",
            keyId = 28379,
            chestId = 28377,
            openedChestId = 28378,
            potionAmount = 20,
            rewards = {
                {type = "potions"},
                {type = "runes"},
                {type = "rarityPoolItem"}
            }
        },

        rare = {
            name = "Rare",
            rarityId = ITEM_RARITY_RARE,
            keyId = 28382,
            chestId = 28380,
            openedChestId = 28381,
            potionAmount = 35,
            maleOutfits = {278, 162},
            femaleOutfits = {279, 163},
            rewards = {
                {type = "potions"},
                {type = "runes"},
                {type = "outfit"},
                {type = "buffPotion"},
                {type = "rarityPoolItem"}
            }
        },

        epic = {
            name = "Epic",
            rarityId = ITEM_RARITY_EPIC,
            keyId = 28385,
            chestId = 28383,
            openedChestId = 28384,
            potionAmount = 50,
            maleOutfits = {471, 151},
            femaleOutfits = {471, 155},
            rewards = {
                {type = "potions"},
                {type = "runes"},
                {type = "outfit"},
                {type = "buffPotion"},
                {type = "item", itemId = 16101, count = 1},
                {type = "item", itemId = 28057, count = 1},
                {type = "item", itemId = 28407, count = 1},
                {type = "rarityPoolItem"}
            }
        },

        legendary = {
            name = "Legendary",
            rarityId = ITEM_RARITY_EPIC,
            keyId = 28388,
            chestId = 28386,
            openedChestId = 28387,
            potionAmount = 75,
            maleOutfits = {546, 551, 552},
            femaleOutfits = {543},
            rewards = {
                {type = "potions"},
                {type = "runes"},
                {type = "outfit"},
                {type = "buffPotion"},
                {type = "item", itemId = 28167, count = 1},
                {type = "item", itemId = 28057, count = 1},
                {type = "item", itemId = 28407, count = 1},
                {type = "rarityPoolItem"}
            }
        }
    }
}

local keyToRarity = {}
local chestToRarity = {}
local openedChestToRarity = {}

for _, rarityData in pairs(config.rarities) do
    keyToRarity[rarityData.keyId] = rarityData
    chestToRarity[rarityData.chestId] = rarityData
    openedChestToRarity[rarityData.openedChestId] = rarityData
end

local function getItemWeight(itemId, count)
    local itemType = ItemType(itemId)

    if not itemType then
        return 0
    end

    return itemType:getWeight(count or 1)
end

local function getHeaviestItemWeight(itemList, count)
    local heaviest = 0

    for i = 1, #itemList do
        local weight = getItemWeight(itemList[i], count or 1)

        if weight > heaviest then
            heaviest = weight
        end
    end

    return heaviest
end

local function getHeaviestPoolItemWeight()
    local heaviest = 0

    for i = 1, #config.itemPool do
        local rewardData = config.itemPool[i]
        local maxCount = rewardData.maxCount or rewardData.minCount or 1
        local weight = getItemWeight(rewardData.itemId, maxCount)

        if weight > heaviest then
            heaviest = weight
        end
    end

    return heaviest
end

local function getEstimatedRewardWeight(rarityData)
    local totalWeight = getItemWeight(config.rewardBagId, 1)

    for i = 1, #rarityData.rewards do
        local rewardData = rarityData.rewards[i]

        if rewardData.type == "potions" then
            totalWeight = totalWeight + getHeaviestItemWeight(config.potionIds, rarityData.potionAmount)

        elseif rewardData.type == "runes" then
            totalWeight = totalWeight + getHeaviestItemWeight(config.runeBackpackIds, 1)

        elseif rewardData.type == "buffPotion" then
            totalWeight = totalWeight + getHeaviestItemWeight(config.buffPotionIds, 1)

        elseif rewardData.type == "item" then
            totalWeight = totalWeight + getItemWeight(rewardData.itemId, rewardData.count or 1)

        elseif rewardData.type == "rarityPoolItem" then
            totalWeight = totalWeight + getHeaviestPoolItemWeight()
        end
    end

    return totalWeight
end

local function rollPoolReward()
    local totalChance = 0

    for i = 1, #config.itemPool do
        totalChance = totalChance + config.itemPool[i].chance
    end

    if totalChance <= 0 then
        return nil
    end

    local roll = math.random() * totalChance
    local currentChance = 0

    for i = 1, #config.itemPool do
        local rewardData = config.itemPool[i]
        currentChance = currentChance + rewardData.chance

        if roll <= currentChance then
            return rewardData
        end
    end

    return config.itemPool[#config.itemPool]
end

local function rollRarityForPoolItem(rarityData)
    local possibleRarities = {}

    possibleRarities[#possibleRarities + 1] = false

    if rarityData.rarityId == ITEM_RARITY_RARE then
        possibleRarities[#possibleRarities + 1] = ITEM_RARITY_RARE

    elseif rarityData.rarityId == ITEM_RARITY_EPIC then
        possibleRarities[#possibleRarities + 1] = ITEM_RARITY_RARE
        possibleRarities[#possibleRarities + 1] = ITEM_RARITY_EPIC
    end

    return possibleRarities[math.random(#possibleRarities)]
end

local function givePotions(rewardBag, rarityData)
    local potionId = config.potionIds[math.random(#config.potionIds)]
    local createdItem = rewardBag:addItem(potionId, rarityData.potionAmount)

    if not createdItem then
        return false
    end

    return true
end

local function giveRuneBackpack(rewardBag)
    local runeBackpackId = config.runeBackpackIds[math.random(#config.runeBackpackIds)]
    local createdItem = rewardBag:addItem(runeBackpackId, 1)

    if not createdItem then
        return false
    end

    return true
end

local function hasFullOutfitWithAddons(player, lookType)
    if not player:hasOutfit(lookType, 0) then
        return false
    end

    for addon = 1, 3 do
        if not player:hasOutfit(lookType, addon) then
            return false
        end
    end

    return true
end

local function addOutfitWithAllAddons(player, lookType)
    player:addOutfit(lookType)

    for addon = 1, 3 do
        player:addOutfitAddon(lookType, addon)
    end
end

local function giveRandomOutfit(player, rarityData)
    local sex = player:getSex()
    local outfitList = sex == PLAYERSEX_FEMALE and rarityData.femaleOutfits or rarityData.maleOutfits

    if not outfitList or #outfitList == 0 then
        return false
    end

    local availableOutfits = {}

    for i = 1, #outfitList do
        local lookType = outfitList[i]

        if not hasFullOutfitWithAddons(player, lookType) then
            availableOutfits[#availableOutfits + 1] = lookType
        end
    end

    if #availableOutfits == 0 then
        return false
    end

    local chosenLookType = availableOutfits[math.random(#availableOutfits)]

    addOutfitWithAllAddons(player, chosenLookType)

    return true
end

local function giveBuffPotion(rewardBag)
    local buffPotionId = config.buffPotionIds[math.random(#config.buffPotionIds)]
    local createdItem = rewardBag:addItem(buffPotionId, 1)

    if not createdItem then
        return false
    end

    return true
end

local function giveConfiguredItem(rewardBag, rewardData)
    local amount = rewardData.count or 1
    local createdItem = rewardBag:addItem(rewardData.itemId, amount)

    if not createdItem then
        return false
    end

    return true
end

local function giveRarityPoolItem(rewardBag, rarityData)
    local rewardData = rollPoolReward()

    if not rewardData then
        return false
    end

    local itemId = rewardData.itemId
    local minCount = rewardData.minCount or 1
    local maxCount = rewardData.maxCount or minCount
    local count = math.random(minCount, maxCount)

    local rolledRarity = rollRarityForPoolItem(rarityData)
    local createdItem = rewardBag:addItem(itemId, count)

    if not createdItem then
        return false
    end

    if not rolledRarity then
        return true
    end

    if createdItem:canReceiveRarity() then
        if createdItem:applyRarity(rolledRarity) then
            return true
        end
    end

    createdItem:remove(count)
    return false
end

local function giveChestReward(player, rewardBag, rarityData)
    for i = 1, #rarityData.rewards do
        local rewardData = rarityData.rewards[i]
        local rewardType = rewardData.type

        if rewardType == "potions" then
            if not givePotions(rewardBag, rarityData) then
                return false
            end

        elseif rewardType == "runes" then
            if not giveRuneBackpack(rewardBag) then
                return false
            end

        elseif rewardType == "outfit" then
            giveRandomOutfit(player, rarityData)

        elseif rewardType == "buffPotion" then
            if not giveBuffPotion(rewardBag) then
                return false
            end

        elseif rewardType == "item" then
            if not giveConfiguredItem(rewardBag, rewardData) then
                return false
            end

        elseif rewardType == "rarityPoolItem" then
            if not giveRarityPoolItem(rewardBag, rarityData) then
                return false
            end
        end
    end

    return true
end

local function buildRewardSummary(player, rarityData, rewardBag)
    local messages = {}

    messages[#messages + 1] = "You received a " .. rarityData.name:lower() .. " reward bag."

    for i = 1, rewardBag:getSize() do
        local rewardItem = rewardBag:getItem(i - 1)

        if rewardItem then
            local itemType = ItemType(rewardItem:getId())
            local itemName = itemType:getName()
            local count = rewardItem:getCount()

            if rewardItem:isContainer() then
                messages[#messages + 1] = "- " .. itemName
            else
                if count and count > 1 then
                    messages[#messages + 1] = "- " .. count .. "x " .. itemName
                else
                    messages[#messages + 1] = "- " .. itemName
                end
            end
        end
    end

    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, table.concat(messages, "\n"))
end

local function broadcastChestOpen(player, rarityData)
    Game.broadcastMessage(
        player:getName() .. " abriu uma " .. rarityData.name .. " Chest!",
        MESSAGE_EVENT_ADVANCE
    )
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local rarityData = keyToRarity[item:getId()]

    if not rarityData then
        return false
    end

    if not target or not target:isItem() then
        player:sendCancelMessage("Use the key on the correct chest.")
        return true
    end

    local targetId = target:getId()

    if targetId == rarityData.openedChestId then
        player:sendCancelMessage("This chest is already open.")
        return true
    end

    if targetId ~= rarityData.chestId then
        if chestToRarity[targetId] or openedChestToRarity[targetId] then
            player:sendCancelMessage("This key does not open this chest.")
            return true
        end

        player:sendCancelMessage("Use the key on the correct chest.")
        return true
    end

    local requiredCapacity = getEstimatedRewardWeight(rarityData)
    local freeCapacity = player:getFreeCapacity()

    if freeCapacity < requiredCapacity then
        player:sendCancelMessage("You need more capacity to open this chest.")
        return true
    end

    local rewardBag = player:addItem(config.rewardBagId, 1, false)

    if not rewardBag then
        player:sendCancelMessage("You need enough capacity and inventory space to receive the reward bag.")
        return true
    end

    local success = giveChestReward(player, rewardBag, rarityData)

    if not success then
        rewardBag:remove(1)
        player:sendCancelMessage("It was not possible to open the " .. rarityData.name .. " Chest.")
        return true
    end

    item:remove(1)
    target:transform(rarityData.openedChestId)

    buildRewardSummary(player, rarityData, rewardBag)

    broadcastChestOpen(player, rarityData)

    player:getPosition():sendMagicEffect(CONST_ME_GIFT_WRAPS)
    target:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
    return true
end