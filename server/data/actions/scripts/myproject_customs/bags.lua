local config = {
    backpackId = 1988,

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

    outfitRewards = {
        {name = "Cavaleiro do Sol", male = 546, female = 543},
        {name = "Portador do Tronco", male = 551, female = 551},
        {name = "Guardiao dos Mares", male = 552, female = 552},
        {name = "New Druid", male = 174, female = 175},
        {name = "New Hunter", male = 164, female = 165},
        {name = "New Knight", male = 181, female = 182},
        {name = "Banshee", male = 498, female = 498},
        {name = "Priestess", male = 494, female = 494},
        {name = "Summoner", male = 133, female = 141},
        {name = "Crown", male = 486, female = 485},
        {name = "Barbarian Brutetamer", male = 415, female = 415},
        {name = "Witch", male = 507, female = 507},
        {name = "Elf", male = 505, female = 505}
    },

    utilityItemPool = {
        {itemId = 2260, minCount = 1, maxCount = 1}, -- Blank Rune
        {itemId = 2120, minCount = 1, maxCount = 1}, -- Rope
        {itemId = 2554, minCount = 1, maxCount = 1}, -- Shovel
        {itemId = 2553, minCount = 1, maxCount = 1}, -- Pick
        {itemId = 2580, minCount = 1, maxCount = 1}  -- Fishing Rod
    },

    commonItemPool = {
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

    vocationPools = {
        sorc = {
            2190, 2188, 2175, 8910, 8921
        },

        druid = {
            2182, 2186, 2175, 8911, 8920
        },

        ek = {
            2400, 2431, 2494, 8931, 8925
        },

        rp = {
            2455, 2543, 8912, 8851, 8929
        },

        tier = {
        }
    },

    bags = {
        common = {
            itemId = 28412,
            name = "Common Bag",
            rewards = {
                {type = "potions", amount = 20},
                {type = "runeBackpack"},
                {type = "utilityItem"},
                {type = "commonItem"}
            }
        },

        sorc = {
            itemId = 28413,
            name = "Sorc Bag",
            rewards = {
                {type = "vocationItem", pool = "sorc"}
            }
        },

        druid = {
            itemId = 28414,
            name = "Druid Bag",
            rewards = {
                {type = "vocationItem", pool = "druid"}
            }
        },

        ek = {
            itemId = 28415,
            name = "EK Bag",
            rewards = {
                {type = "vocationItem", pool = "ek"}
            }
        },

        rp = {
            itemId = 28416,
            name = "RP Bag",
            rewards = {
                {type = "vocationItem", pool = "rp"}
            }
        },

        outfit = {
            itemId = 28417,
            name = "Outfit Bag",
            rewards = {
                {type = "outfit"}
            }
        },

        tier = {
            itemId = 28418,
            name = "Tier Bag",
            rewards = {
                {type = "tierItem"}
            }
        },

        myproject = {
            itemId = 28419,
            name = "My Project Bag",
            rewards = {
                {type = "item", itemId = 28407, minCount = 1, maxCount = 20}
            }
        },

        buff = {
            itemId = 28420,
            name = "Buff Bag",
            rewards = {
                {type = "buffPotion"}
            }
        }
    }
}

local bagByItemId = {}

for _, bagData in pairs(config.bags) do
    bagByItemId[bagData.itemId] = bagData
end

local function getItemName(itemId)
    local itemType = ItemType(itemId)

    if itemType then
        return itemType:getName()
    end

    return "item " .. itemId
end

local function createNestedBackpackWithItems(player, backpackId, itemId, amount)
    local bag = player:addItem(backpackId, 1, true)

    if not bag then
        return false
    end

    for i = 1, amount do
        local createdItem = bag:addItem(itemId, 1)

        if not createdItem then
            bag:remove(1)
            return false
        end
    end

    return true
end

local function givePotionBackpack(player, amount)
    local potionId = config.potionIds[math.random(#config.potionIds)]

    if createNestedBackpackWithItems(player, config.backpackId, potionId, amount) then
        return true, amount .. "x " .. getItemName(potionId)
    end

    return false
end

local function giveRuneBackpack(player)
    local runeBackpackId = config.runeBackpackIds[math.random(#config.runeBackpackIds)]
    local createdItem = player:addItem(runeBackpackId, 1, true)

    if createdItem then
        return true, getItemName(runeBackpackId)
    end

    return false
end

local function getRandomUtilityItem()
    local rewardData = config.utilityItemPool[math.random(#config.utilityItemPool)]
    local minCount = rewardData.minCount or 1
    local maxCount = rewardData.maxCount or minCount
    local count = math.random(minCount, maxCount)

    return rewardData.itemId, count
end

local function giveUtilityItem(player)
    local itemId, count = getRandomUtilityItem()
    local createdItem = player:addItem(itemId, count, true)

    if createdItem then
        if count > 1 then
            return true, count .. "x " .. getItemName(itemId)
        end

        return true, getItemName(itemId)
    end

    return false
end

local function rollWeightedPool(pool)
    local totalChance = 0

    for i = 1, #pool do
        totalChance = totalChance + (pool[i].chance or 1)
    end

    if totalChance <= 0 then
        return nil
    end

    local roll = math.random() * totalChance
    local currentChance = 0

    for i = 1, #pool do
        local rewardData = pool[i]
        currentChance = currentChance + (rewardData.chance or 1)

        if roll <= currentChance then
            return rewardData
        end
    end

    return pool[#pool]
end

local function giveCommonPoolItem(player)
    local rewardData = rollWeightedPool(config.commonItemPool)

    if not rewardData then
        return false
    end

    local itemId = rewardData.itemId
    local minCount = rewardData.minCount or 1
    local maxCount = rewardData.maxCount or minCount
    local count = math.random(minCount, maxCount)

    local createdItem = player:addItem(itemId, count, true)

    if createdItem then
        if count > 1 then
            return true, count .. "x " .. getItemName(itemId)
        end

        return true, getItemName(itemId)
    end

    return false
end

local function getShuffledPool(pool)
    local shuffled = {}

    for i = 1, #pool do
        shuffled[i] = pool[i]
    end

    for i = #shuffled, 2, -1 do
        local j = math.random(i)
        shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
    end

    return shuffled
end

local function giveRandomPoolItemWithOptionalRarity(player, pool, rarityId)
    if #pool == 0 then
        return false
    end

    local shuffledPool = getShuffledPool(pool)

    for i = 1, #shuffledPool do
        local itemId = shuffledPool[i]
        local createdItem = player:addItem(itemId, 1, true)

        if createdItem then
            if rarityId then
                if createdItem:canReceiveRarity() then
                    if createdItem:applyRarity(rarityId) then
                        return true, getItemName(itemId)
                    end
                end

                createdItem:remove(1)
            else
                return true, getItemName(itemId)
            end
        end
    end

    return false
end

local function giveVocationPoolItem(player, poolName)
    local pool = config.vocationPools[poolName]

    if not pool or #pool == 0 then
        return false
    end

    return giveRandomPoolItemWithOptionalRarity(player, pool, nil)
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

local function giveRandomOutfit(player)
    local sex = player:getSex()
    local availableOutfits = {}

    for i = 1, #config.outfitRewards do
        local outfitData = config.outfitRewards[i]
        local lookType

        if sex == PLAYERSEX_FEMALE then
            lookType = outfitData.female or outfitData.male
        else
            lookType = outfitData.male or outfitData.female
        end

        if lookType and not hasFullOutfitWithAddons(player, lookType) then
            availableOutfits[#availableOutfits + 1] = {
                lookType = lookType,
                name = outfitData.name
            }
        end
    end

    if #availableOutfits == 0 then
        return false
    end

    local chosenOutfit = availableOutfits[math.random(#availableOutfits)]

    addOutfitWithAllAddons(player, chosenOutfit.lookType)

    return true, "Outfit: " .. chosenOutfit.name .. " with addons 1, 2 and 3"
end

local function giveBuffPotion(player)
    local buffPotionId = config.buffPotionIds[math.random(#config.buffPotionIds)]
    local createdItem = player:addItem(buffPotionId, 1, true)

    if createdItem then
        return true, getItemName(buffPotionId)
    end

    return false
end

local function giveConfiguredItem(player, itemId, count, minCount, maxCount)
    local finalCount = count or 1

    if minCount or maxCount then
        minCount = minCount or 1
        maxCount = maxCount or minCount

        if maxCount < minCount then
            maxCount = minCount
        end

        finalCount = math.random(minCount, maxCount)
    end

    local createdItem = player:addItem(itemId, finalCount, true)

    if createdItem then
        if finalCount > 1 then
            return true, finalCount .. "x " .. getItemName(itemId)
        end

        return true, getItemName(itemId)
    end

    return false
end

local function giveTierItem(player)
    return false
end

local function buildBagRewardSummary(player, bagData, rewardsReceived)
    local messages = {}

    messages[#messages + 1] = "You opened a " .. bagData.name .. "."

    if rewardsReceived and #rewardsReceived > 0 then
        messages[#messages + 1] = "Rewards:"

        for i = 1, #rewardsReceived do
            messages[#messages + 1] = "- " .. rewardsReceived[i]
        end
    end

    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, table.concat(messages, "\n"))
end

local function executeBagRewards(player, bagData)
    local rewardsReceived = {}

    for i = 1, #bagData.rewards do
        local rewardData = bagData.rewards[i]
        local rewardType = rewardData.type
        local success
        local rewardMessage

        if rewardType == "potions" then
            success, rewardMessage = givePotionBackpack(player, rewardData.amount or 20)

            if not success then
                return false, "It was not possible to create the potion backpack."
            end

        elseif rewardType == "runeBackpack" then
            success, rewardMessage = giveRuneBackpack(player)

            if not success then
                return false, "It was not possible to create the rune backpack."
            end

        elseif rewardType == "runes" then
            success, rewardMessage = giveRuneBackpack(player)

            if not success then
                return false, "It was not possible to create the rune backpack."
            end

        elseif rewardType == "utilityItem" then
            success, rewardMessage = giveUtilityItem(player)

            if not success then
                return false, "It was not possible to create the utility item reward."
            end

        elseif rewardType == "commonItem" then
            success, rewardMessage = giveCommonPoolItem(player)

            if not success then
                return false, "It was not possible to create the common item reward."
            end

        elseif rewardType == "vocationItem" then
            success, rewardMessage = giveVocationPoolItem(player, rewardData.pool)

            if not success then
                return false, "It was not possible to create the vocation item reward."
            end

        elseif rewardType == "outfit" then
            success, rewardMessage = giveRandomOutfit(player)

            if not success then
                return false, "You already have all available outfits with addons from this bag."
            end

        elseif rewardType == "buffPotion" then
            success, rewardMessage = giveBuffPotion(player)

            if not success then
                return false, "It was not possible to create the buff potion reward."
            end

        elseif rewardType == "item" then
            success, rewardMessage = giveConfiguredItem(
                player,
                rewardData.itemId,
                rewardData.count,
                rewardData.minCount,
                rewardData.maxCount
            )

            if not success then
                return false, "It was not possible to create the configured item reward."
            end

        elseif rewardType == "tierItem" then
            success, rewardMessage = giveTierItem(player)

            if not success then
                return false, "The Tier Bag is not available yet."
            end
        end

        if rewardMessage then
            rewardsReceived[#rewardsReceived + 1] = rewardMessage
        end
    end

    return true, rewardsReceived
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local bagData = bagByItemId[item:getId()]

    if not bagData then
        return false
    end

    local success, result = executeBagRewards(player, bagData)

    if not success then
        player:sendCancelMessage(result or "It was not possible to open this bag.")
        return true
    end

    item:remove(1)

    buildBagRewardSummary(player, bagData, result)
    player:getPosition():sendMagicEffect(CONST_ME_GIFT_WRAPS)

    return true
end