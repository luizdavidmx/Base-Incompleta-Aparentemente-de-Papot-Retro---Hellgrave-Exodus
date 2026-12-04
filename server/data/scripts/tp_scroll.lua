local CONFIG = {
    itemId = 28432,
    rookgaardTownId = 11,
    rashidChangeHour = 7,
    yalaharTownId = 21,

    modal = {
        main = 658451
    },

    cities = {
        { name = "Ab'Dendriel", townId = 1 },
        { name = "Kazordoon", townId = 2 },
        { name = "Thais", townId = 3 },
        { name = "Venore", townId = 4 },
        { name = "Carlin", townId = 5 },
        { name = "Ankrahmun", townId = 6 },
        { name = "Darashia", townId = 7 },
        { name = "Port Hope", townId = 8 },
        { name = "Edron", townId = 9 },
        { name = "Svargrond", townId = 20 },
        { name = "Yalahar", townId = 21 }
    },

    fixedDestinations = {
        {
            name = "Green Djinn Castle",
            position = Position(33051, 32622, 6)
        },
        {
            name = "Blue Djinn Castle",
            position = Position(33103, 32538, 6)
        }
    },

    rashid = {
        [1] = {
            name = "Rashid - Venore",
            position = Position(32923, 32078, 5)
        },
        [2] = {
            name = "Rashid - Ankrahmun",
            position = Position(33070, 32882, 6)
        },
        [3] = {
            name = "Rashid - Darashia",
            position = Position(33235, 32484, 7)
        },
        [4] = {
            name = "Rashid - Edron",
            position = Position(33168, 31810, 6)
        },
        [5] = {
            name = "Rashid - Carlin",
            position = Position(32330, 31781, 6)
        },
        [6] = {
            name = "Rashid - Thais",
            position = Position(32359, 32235, 6)
        },
        [7] = {
            name = "Rashid - Ab'Dendriel",
            position = Position(32698, 31675, 2)
        }
    }
}

local TRAVEL_SCROLL_OWNER_GUID_ATTRIBUTE = "travel_scroll_owner_guid"
local TRAVEL_SCROLL_OWNER_NAME_ATTRIBUTE = "travel_scroll_owner_name"

local playerChoices = {}

local function sendGreenMessage(player, message)
    if player then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, message)
    end
end

local function getTravelScrollOwnerGuid(item)
    return item:getCustomAttribute(TRAVEL_SCROLL_OWNER_GUID_ATTRIBUTE)
end

local function getTravelScrollOwnerName(item)
    return item:getCustomAttribute(TRAVEL_SCROLL_OWNER_NAME_ATTRIBUTE)
end

local function setTravelScrollOwner(item, player)
    item:setCustomAttribute(TRAVEL_SCROLL_OWNER_GUID_ATTRIBUTE, player:getGuid())
    item:setCustomAttribute(TRAVEL_SCROLL_OWNER_NAME_ATTRIBUTE, player:getName())
end

local function checkTravelScrollOwner(player, item)
    local ownerGuid = getTravelScrollOwnerGuid(item)

    if not ownerGuid then
        setTravelScrollOwner(item, player)
        sendGreenMessage(player, "This travel scroll now belongs to you.")
        return true
    end

    if ownerGuid ~= player:getGuid() then
        local ownerName = getTravelScrollOwnerName(item) or "another player"

        sendGreenMessage(
            player,
            ownerName .. " owns this travel scroll. Only the owner can use it."
        )

        return false
    end

    return true
end

local function isInBattle(player)
    if not player or not player:isPlayer() then
        return false
    end

    if player.hasCondition then
        return player:hasCondition(CONDITION_INFIGHT)
    end

    return player:getCondition(CONDITION_INFIGHT) ~= nil
end

local function isInNoPvpZone(player)
    if not player or not player:isPlayer() then
        return false
    end

    local tile = player:getTile()
    if not tile then
        return false
    end

    return tile:hasFlag(TILESTATE_NOPVPZONE)
end

local function isInPvpZone(player)
    if not player or not player:isPlayer() then
        return false
    end

    local tile = player:getTile()
    if not tile then
        return false
    end

    return tile:hasFlag(TILESTATE_PVPZONE)
end

local function isInRookgaard(player)
    local town = player:getTown()
    return town and town:getId() == CONFIG.rookgaardTownId
end

local function hasYalaharAccess(player)
    return player:getStorageValue(Storage.TheWayToYalahar.QuestLine) >= 3
end

local function getPlayerHouses(player)
    local houses = {}

    for _, house in ipairs(Game.getHouses()) do
        if house:getOwnerGuid() == player:getGuid() then
            table.insert(houses, house)
        end
    end

    table.sort(houses, function(a, b)
        return a:getName():lower() < b:getName():lower()
    end)

    return houses
end

local function getRashidDayIndex()
    local currentTime = os.time()
    local currentHour = tonumber(os.date("%H", currentTime))
    local currentWeekDay = tonumber(os.date("%w", currentTime)) + 1

    if currentHour < CONFIG.rashidChangeHour then
        currentWeekDay = currentWeekDay - 1

        if currentWeekDay < 1 then
            currentWeekDay = 7
        end
    end

    return currentWeekDay
end

local function getRashidDestination()
    return CONFIG.rashid[getRashidDayIndex()]
end

local function buildChoices(player)
    local choices = {}
    local choiceId = 1

    for _, city in ipairs(CONFIG.cities) do
        -- Yalahar só aparece na lista se o player já tiver completado
        -- "The Way to Yalahar" (mesmo gate usado pelos capitães de barco)
        if city.townId ~= CONFIG.yalaharTownId or hasYalaharAccess(player) then
            choices[choiceId] = {
                type = "city",
                townId = city.townId,
                name = city.name
            }

            choiceId = choiceId + 1
        end
    end

    for _, destination in ipairs(CONFIG.fixedDestinations) do
        choices[choiceId] = {
            type = "fixed",
            name = destination.name,
            position = destination.position
        }

        choiceId = choiceId + 1
    end

    local rashidDestination = getRashidDestination()

    if rashidDestination then
        choices[choiceId] = {
            type = "fixed",
            name = rashidDestination.name,
            position = rashidDestination.position
        }

        choiceId = choiceId + 1
    end

    local houses = getPlayerHouses(player)

    for _, house in ipairs(houses) do
        choices[choiceId] = {
            type = "house",
            houseId = house:getId(),
            name = house:getName()
        }

        choiceId = choiceId + 1
    end

    return choices
end

local function openMainModal(player)
    local modal = ModalWindow(CONFIG.modal.main, "Travel Scroll", "Choose your destination:")
    local choices = buildChoices(player)

    playerChoices[player:getId()] = choices

    for id, data in ipairs(choices) do
        if data.type == "city" then
            modal:addChoice(id, data.name)
        elseif data.type == "fixed" then
            modal:addChoice(id, "[Special] " .. data.name)
        elseif data.type == "house" then
            modal:addChoice(id, "[House] " .. data.name)
        end
    end

    modal:addButton(1, "OK")
    modal:addButton(2, "Cancel")
    modal:setDefaultEnterButton(1)
    modal:setDefaultEscapeButton(2)
    modal:sendToPlayer(player)
end

local function teleportPlayerToPosition(player, position, destinationName)
    if not position then
        sendGreenMessage(player, "Destination position not found.")
        return false
    end

    local tile = Tile(position)

    if not tile then
        sendGreenMessage(player, "Invalid destination position.")
        return false
    end

    local fromPos = player:getPosition()

    player:teleportTo(position)
    fromPos:sendMagicEffect(CONST_ME_TELEPORT)
    position:sendMagicEffect(CONST_ME_TELEPORT)

    sendGreenMessage(player, "You were teleported to " .. destinationName .. ".")
    return true
end

local teleportAction = Action()

function teleportAction.onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if item:getId() ~= CONFIG.itemId then
        return false
    end

    if not checkTravelScrollOwner(player, item) then
        return true
    end

    if isInBattle(player) then
        sendGreenMessage(player, "You cannot use this item while in battle.")
        return true
    end

    if isInNoPvpZone(player) then
        sendGreenMessage(player, "You cannot use this item from a No-PvP area.")
        return true
    end

    if isInPvpZone(player) then
        sendGreenMessage(player, "You cannot use this item while in a PvP zone.")
        return true
    end

    if isInRookgaard(player) then
        sendGreenMessage(player, "You cannot use this item while in Rookgaard.")
        return true
    end

    openMainModal(player)
    return true
end

teleportAction:id(CONFIG.itemId)
teleportAction:register()

local teleportModal = CreatureEvent("TravelScrollModal")

function teleportModal.onModalWindow(player, modalId, buttonId, choiceId)
    if modalId ~= CONFIG.modal.main then
        return false
    end

    local playerId = player:getId()
    local choices = playerChoices[playerId]

    if buttonId ~= 1 then
        playerChoices[playerId] = nil
        return true
    end

    if isInBattle(player) then
        playerChoices[playerId] = nil
        sendGreenMessage(player, "You cannot use this item while in battle.")
        return true
    end

    if isInNoPvpZone(player) then
        playerChoices[playerId] = nil
        sendGreenMessage(player, "You cannot use this item from a No-PvP area.")
        return true
    end

    if isInPvpZone(player) then
        playerChoices[playerId] = nil
        sendGreenMessage(player, "You cannot use this item while in a PvP zone.")
        return true
    end

    if isInRookgaard(player) then
        playerChoices[playerId] = nil
        sendGreenMessage(player, "You cannot use this item while in Rookgaard.")
        return true
    end

    local selected = choices and choices[choiceId]

    if not selected then
        playerChoices[playerId] = nil
        sendGreenMessage(player, "Invalid choice.")
        return true
    end

    -- Segunda checagem no momento da escolha: cobre o caso raro de o player
    -- ter aberto o modal com acesso e completado/perdido a mission antes de clicar OK
    if selected.type == "city" and selected.townId == CONFIG.yalaharTownId and not hasYalaharAccess(player) then
        playerChoices[playerId] = nil
        sendGreenMessage(player, "You don't have access to Yalahar yet. Arrange your first passage through Venore.")
        return true
    end

    if selected.type == "city" then
        local town = Town(selected.townId)

        if not town then
            playerChoices[playerId] = nil
            sendGreenMessage(player, "Town not found.")
            return true
        end

        local templePosition = town:getTemplePosition()

        if not templePosition then
            playerChoices[playerId] = nil
            sendGreenMessage(player, "Temple position not found.")
            return true
        end

        teleportPlayerToPosition(player, templePosition, selected.name)

    elseif selected.type == "fixed" then
        teleportPlayerToPosition(player, selected.position, selected.name)

    elseif selected.type == "house" then
        local house = House(selected.houseId)

        if not house then
            playerChoices[playerId] = nil
            sendGreenMessage(player, "House not found.")
            return true
        end

        if house:getOwnerGuid() ~= player:getGuid() then
            playerChoices[playerId] = nil
            sendGreenMessage(player, "You no longer own this house.")
            return true
        end

        local housePosition = house:getExitPosition()

        if not housePosition then
            playerChoices[playerId] = nil
            sendGreenMessage(player, "House position not found.")
            return true
        end

        teleportPlayerToPosition(player, housePosition, "your house: " .. selected.name)
    end

    playerChoices[playerId] = nil
    return true
end

teleportModal:register()