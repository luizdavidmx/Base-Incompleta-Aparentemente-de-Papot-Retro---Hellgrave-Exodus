local config = {
    chests = {
        [28449] = {
            name = "Founder Chest 1",
            points = 1000,
            outfits = {
                {
                    name = "Royal Paladin Outfit",
                    lookType = 617
                }
            }
        },

        [28450] = {
            name = "Founder Chest 2",
            points = 3000,
            outfits = {
                {
                    name = "Demon King Outfit",
                    lookType = 615
                }
            }
        },

        [28451] = {
            name = "Founder Chest 3",
            points = 5000,
            outfits = {
                {
                    name = "Golden King Outfit",
                    lookType = 616
                }
            }
        }
    }
}

local function addPremiumPoints(player, points)
    local accountId = player:getAccountId()

    db.query(
        "UPDATE `accounts` SET `premium_points` = `premium_points` + " ..
        tonumber(points) ..
        " WHERE `id` = " ..
        accountId
    )
end

local function addOutfitReward(player, outfitData)
    local lookType = outfitData.lookType

    if not lookType or lookType <= 0 then
        return outfitData.name .. " is not configured."
    end

    if player:hasOutfit(lookType, 0) then
        return outfitData.name .. " already owned."
    end

    player:addOutfit(lookType)

    return outfitData.name
end

local function giveFounderChestRewards(player, chestData)
    local rewardMessages = {}

    addPremiumPoints(player, chestData.points)

    rewardMessages[#rewardMessages + 1] = chestData.points .. " my project points"

    for i = 1, #chestData.outfits do
        local outfitMessage = addOutfitReward(player, chestData.outfits[i])
        rewardMessages[#rewardMessages + 1] = outfitMessage
    end

    return rewardMessages
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if not player then
        return true
    end

    local itemId = item:getId()
    local chestData = config.chests[itemId]

    if not chestData then
        return false
    end

    item:remove(1)

    local rewards = giveFounderChestRewards(player, chestData)

    local message = {
        "You opened " .. chestData.name .. "!",
        "Rewards:"
    }

    for i = 1, #rewards do
        message[#message + 1] = "- " .. rewards[i]
    end

    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, table.concat(message, "\n"))
    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)

    return true
end