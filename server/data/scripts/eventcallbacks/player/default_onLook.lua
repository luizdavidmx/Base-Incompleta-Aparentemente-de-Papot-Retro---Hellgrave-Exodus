local ec = EventCallback

local pouchItemId = 28165
local STORAGE_BANDIT = 50000
local STORAGE_MERCHANT = 50001

local PODIUM_TITLES = {
    level = "Top Level on My Project",
    magic = "Top Magic Level on My Project",
    club = "Top Club on My Project",
    sword = "Top Sword on My Project",
    axe = "Top Axe on My Project",
    distance = "Top Distance on My Project",
    fist = "Top Fist on My Project",
    frags = "Top Frags on My Project"
}

local WAR_CASTLE_PODIUM_TITLES = {
    damage = "Top Damage in the last War Castle event",
    healing = "Top Heal in the last War Castle event",
    frags = "Top Fragger in the last War Castle event"
}

local function samePosition(pos1, pos2)
    return pos1 and pos2 and pos1.x == pos2.x and pos1.y == pos2.y and pos1.z == pos2.z
end

local function getPodiumCategoryByPosition(pos)
    if not PODIUM or not PODIUM.categories or not pos then
        return nil
    end

    for category, data in pairs(PODIUM.categories) do
        if data.pos and samePosition(pos, data.pos) then
            return category
        end
    end

    return nil
end

local function getWarCastlePodiumCategoryByPosition(pos)
    if not WAR_CASTLE_PODIUM or not WAR_CASTLE_PODIUM.categories or not pos then
        return nil
    end

    for category, data in pairs(WAR_CASTLE_PODIUM.categories) do
        if data.pos and samePosition(pos, data.pos) then
            return category
        end
    end

    return nil
end

local function getTopDataByCategory(category)
    if category == "level" then
        return PODIUM.getTopLevel()
    elseif category == "magic" then
        return PODIUM.getTopMagic()
    elseif category == "club" then
        return PODIUM.getTopClub()
    elseif category == "sword" then
        return PODIUM.getTopSword()
    elseif category == "axe" then
        return PODIUM.getTopAxe()
    elseif category == "distance" then
        return PODIUM.getTopDistance()
    elseif category == "fist" then
        return PODIUM.getTopFist()
    elseif category == "frags" then
        return PODIUM.getTopFrags()
    end

    return nil
end

local function getWarCastleTopDataByCategory(category)
    if not WAR_CASTLE_PODIUM or not WAR_CASTLE_PODIUM.getSavedCategory then
        return nil
    end

    return WAR_CASTLE_PODIUM.getSavedCategory(category)
end

local function getPlayerSexById(playerId)
    local player = Player(playerId)
    if player then
        return player:getSex()
    end

    local query = db.storeQuery("SELECT sex FROM players WHERE id = " .. playerId .. " LIMIT 1")
    if not query then
        return nil
    end

    local sex = result.getNumber(query, "sex")
    result.free(query)
    return sex
end

local function getPodiumLookSuffix(thing)
    if not thing or not thing:isCreature() then
        return nil
    end

    local category = getPodiumCategoryByPosition(thing:getPosition())
    if not category then
        return nil
    end

    local title = PODIUM_TITLES[category]
    if not title then
        return nil
    end

    local topData = getTopDataByCategory(category)
    if not topData or not topData.id then
        return nil
    end

    local sex = getPlayerSexById(topData.id)
    if sex == PLAYERSEX_FEMALE then
        return " She is the " .. title .. "."
    end

    return " He is the " .. title .. "."
end

local function getWarCastlePodiumLookSuffix(thing)
    if not thing or not thing:isCreature() then
        return nil
    end

    local category = getWarCastlePodiumCategoryByPosition(thing:getPosition())
    if not category then
        return nil
    end

    local title = WAR_CASTLE_PODIUM_TITLES[category]
    if not title then
        return nil
    end

    local topData = getWarCastleTopDataByCategory(category)
    if not topData or not topData.player_id or topData.player_id <= 0 then
        return nil
    end

    local sex = getPlayerSexById(topData.player_id)
    if sex == PLAYERSEX_FEMALE then
        return " She is the " .. title .. "."
    end

    return " He is the " .. title .. "."
end

local function getRankedPvPPointsByPlayerId(playerId)
    local query = db.storeQuery("SELECT `points` FROM `ranked_pvp_points` WHERE `player_id` = " .. playerId .. " LIMIT 1")
    if not query then
        return 0
    end

    local points = result.getNumber(query, "points")
    result.free(query)

    return points
end

ec.onLook = function(self, thing, position, distance, description)
    local rankedPvPLine = nil

    if thing:isItem() and thing:getId() == pouchItemId then
        local goldCoins = 0
        local platinumCoins = 0
        local crystalCoins = 0

        local items = thing:getItems()
        for _, containedItem in ipairs(items) do
            if containedItem:getId() == 2148 then
                goldCoins = goldCoins + containedItem:getCount()
            elseif containedItem:getId() == 2152 then
                platinumCoins = platinumCoins + containedItem:getCount()
            elseif containedItem:getId() == 2160 then
                crystalCoins = crystalCoins + containedItem:getCount()
            end
        end

        description = "This pouch contains:\n" ..
            goldCoins .. " gold coins,\n" ..
            platinumCoins .. " platinum coins,\n" ..
            crystalCoins .. " crystal coins."
    else
        description = "You see " .. thing:getDescription(distance)

        if thing:isCreature() and thing:isPlayer() then
            local targetPlayer = thing:getPlayer()
            if targetPlayer then
                local rankedPoints = getRankedPvPPointsByPlayerId(targetPlayer:getGuid())
                rankedPvPLine = "PvP Rank: " .. rankedPoints
            end
        end

        local podiumSuffix = getPodiumLookSuffix(thing)
        if podiumSuffix then
            description = description .. podiumSuffix
        end

        local warCastlePodiumSuffix = getWarCastlePodiumLookSuffix(thing)
        if warCastlePodiumSuffix then
            description = description .. warCastlePodiumSuffix
        end

        if self:getGroup():getAccess() then
            if thing:isItem() then
                description = string.format("%s\nItem ID: %d", description, thing:getId())

                local actionId = thing:getActionId()
                if actionId ~= 0 then
                    description = string.format("%s, Action ID: %d", description, actionId)
                end

                local uniqueId = thing:getAttribute(ITEM_ATTRIBUTE_UNIQUEID)
                if uniqueId > 0 and uniqueId < 65536 then
                    description = string.format("%s, Unique ID: %d", description, uniqueId)
                end

                local itemType = thing:getType()

                local transformEquipId = itemType:getTransformEquipId()
                local transformDeEquipId = itemType:getTransformDeEquipId()
                if transformEquipId ~= 0 then
                    description = string.format("%s\nTransforms to: %d (onEquip)", description, transformEquipId)
                elseif transformDeEquipId ~= 0 then
                    description = string.format("%s\nTransforms to: %d (onDeEquip)", description, transformDeEquipId)
                end

                local decayId = itemType:getDecayId()
                if decayId ~= -1 then
                    description = string.format("%s\nDecays to: %d", description, decayId)
                end
            elseif thing:isCreature() then
                local str = "%s\nHealth: %d / %d"
                if thing:isPlayer() and thing:getMaxMana() > 0 then
                    str = string.format("%s, Mana: %d / %d", str, thing:getMana(), thing:getMaxMana())
                end
                description = string.format(str, description, thing:getHealth(), thing:getMaxHealth()) .. "."
            end

            local thingPosition = thing:getPosition()
            description = string.format(
                "%s\nPosition: %d, %d, %d",
                description,
                thingPosition.x,
                thingPosition.y,
                thingPosition.z
            )

            if thing:isCreature() and thing:isPlayer() then
                description = string.format("%s\nIP: %s.", description, Game.convertIpToString(thing:getIp()))
            end
        end
    end

    if thing:isCreature() and thing:isPlayer() then
        local achievementTitle = Achievements.getShowcaseTitle(thing)
        if achievementTitle then
            description = description .. "\n" .. achievementTitle
        end
    end

    return description
end

ec:register()