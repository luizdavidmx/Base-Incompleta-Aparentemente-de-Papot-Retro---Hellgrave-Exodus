local GAME_STORE_CODE = 102
local DONATION_URL = nil

gameStoreWindow = nil
offersGrid = nil
msgWindow = nil

local gameStoreButton = nil
local giftWindow = nil
local transferWindow = nil
local confirmationWindow = nil
local nameChangePanel = nil
local selectedButton = nil

local categories = nil
local offers = {}

local selectedOffer = nil

local founderCountdownEvent = nil
local founderEndTime = nil
local serverTimeOffset = 0

local purchaseWindowOpen = false
local purchaseRequestPending = false
local pendingPurchaseOffer = nil

local bannerEvent = nil
local bannerIndex = 1

local storeBanners = {
    "/mods/game_store/images/banner1.png",
    "/mods/game_store/images/banner2.png",
    "/mods/game_store/images/banner3.png"
}

local HOUSE_CATEGORY = "House Furniture"

local currentOfferCategoryName = nil

local isSearching = false
local searchPreviousCategory = nil

local function resetSearchState()
    isSearching = false
    searchPreviousCategory = nil
end

local houseSubCategories = {
    {
        title = "Regen",
        description = "Regeneration statues for your house.",
        category = "House Furniture - Regen"
    },
    {
        title = "Decorations",
        description = "Decorations, flags and trophies.",
        category = "House Furniture - Decorations"
    },
    {
        title = "Beds",
        description = "Beds and bed kits.",
        category = "House Furniture - Beds"
    },
    {
        title = "Plants",
        description = "Plants, trees and nature decorations.",
        category = "House Furniture - Plants"
    },
    {
        title = "Floors",
        description = "Floors, carpets and tapestries.",
        category = "House Furniture - Floors"
    },
    {
        title = "Furniture",
        description = "Furniture, boxes, tables, chairs and utilities.",
        category = "House Furniture - Furniture"
    }
}

local MYPROJECT_ITEMS_CATEGORY = "My Project Items"

local myprojectSubCategories = {
    {
        title = "Customs",
        description = "Custom My Project items and backpacks.",
        category = "My Project Items - Customs"
    },
    {
        title = "Chests",
        description = "My Project Chests and keys.",
        category = "My Project Items - Chests"
    },
    {
        title = "Cassino",
        description = "Roulette and slot machine coins.",
        category = "My Project Items - Cassino"
    },
    {
        title = "Elemental Potions",
        description = "Damage boost potions.",
        category = "My Project Items - Elemental Potions"
    },
    {
        title = "Items",
        description = "Tools, scripts and others.",
        category = "My Project Items - Items"
    },
    {
        title = "Backpacks",
        description = "Backpacks.",
        category = "My Project Items - Backpacks"
    }
}

modules.game_store = modules.game_store or {}

local function copyOffer(offer)
    if not offer then
        return nil
    end

    local copied = {}

    for k, v in pairs(offer) do
        copied[k] = v
    end

    return copied
end

local function getServerNow()
    return os.time() + serverTimeOffset
end

local function formatRemainingTime(seconds)
    seconds = tonumber(seconds) or 0

    if seconds <= 0 then
        return "Expired"
    end

    local days = math.floor(seconds / 86400)
    seconds = seconds % 86400

    local hours = math.floor(seconds / 3600)
    seconds = seconds % 3600

    local minutes = math.floor(seconds / 60)
    local secs = seconds % 60

    if days > 0 then
        return string.format("%dd %02dh %02dm %02ds", days, hours, minutes, secs)
    end

    return string.format("%02dh %02dm %02ds", hours, minutes, secs)
end

local function stopFounderCountdown()
    if founderCountdownEvent then
        removeEvent(founderCountdownEvent)
        founderCountdownEvent = nil
    end
end

local function updateFounderCountdown()
    if not gameStoreWindow or not founderEndTime then
        stopFounderCountdown()
        return
    end

    local label = gameStoreWindow:recursiveGetChildById("founderCountdown")
    if not label then
        stopFounderCountdown()
        return
    end

    local remaining = founderEndTime - getServerNow()

    label:setVisible(true)
    label:setText("Founder event ends in: " .. formatRemainingTime(remaining))

    founderCountdownEvent = scheduleEvent(updateFounderCountdown, 1000)
end

local function startFounderCountdown(endTime)
    founderEndTime = tonumber(endTime)

    stopFounderCountdown()

    if not founderEndTime then
        return
    end

    updateFounderCountdown()
end

local function updateFounderCountdownByCategory(categoryName)
    if not gameStoreWindow then
        return
    end

    local label = gameStoreWindow:recursiveGetChildById("founderCountdown")
    if not label then
        return
    end

    if categoryName ~= "Founder Chest" then
        label:setVisible(false)
        stopFounderCountdown()
        return
    end

    local endTime = nil

    if offers["Founder Chest"] then
        for _, offer in ipairs(offers["Founder Chest"]) do
            if offer.endTime then
                endTime = offer.endTime
                break
            end
        end
    end

    if endTime then
        startFounderCountdown(endTime)
    else
        label:setVisible(true)
        label:setText("Founder event available until 01/06.")
    end
end

local function refocusCurrentOffer(categoryName, oldSelectedTitle, oldSelectedPrice)
    if not gameStoreWindow or not offersGrid then
        return
    end

    local selectedIndex = 1
    local selectedData = offers[categoryName] and offers[categoryName][1]

    if oldSelectedTitle then
        for i, offer in ipairs(offers[categoryName] or {}) do
            if offer.title == oldSelectedTitle and offer.price == oldSelectedPrice then
                selectedIndex = i
                selectedData = offer
                break
            end
        end
    end

    local widget = offersGrid:getChildByIndex(selectedIndex)

    if widget and selectedData then
        widget:focus()
        focusOffer(widget, selectedData)
    else
        updateOfferDetails()
    end

    updateFounderCountdownByCategory(categoryName)
end

function init()
    connect(g_game, {
        onGameStart = create,
        onGameEnd = destroy
    })

    ProtocolGame.registerExtendedOpcode(GAME_STORE_CODE, onExtendedOpcode)

    if g_game.isOnline() then
        create()
    end
end

function terminate()
    disconnect(g_game, {
        onGameStart = create,
        onGameEnd = destroy
    })

    ProtocolGame.unregisterExtendedOpcode(GAME_STORE_CODE, onExtendedOpcode)

    destroy()
end

function onExtendedOpcode(protocol, code, buffer)
    if code ~= GAME_STORE_CODE then
        return
    end

    local success, data = pcall(json.decode, buffer)
    if not success then
        g_logger.error("SHOP json error: " .. tostring(data))
        g_logger.error("Buffer recebido: " .. tostring(buffer))
        return
    end

    local action = data.action
    local payload = data.data

    if action == "msg" then
        purchaseRequestPending = false
        onGameStoreMsg(payload)

    elseif action == "points" then
        onGameStoreUpdatePoints(payload)

    elseif action == "fetchBase" then
        onGameStoreFetchBase(payload)

    elseif action == "fetchOffers" then
        onGameStoreFetchOffers(payload)

    elseif action == "clearOffers" then
        onGameStoreClearOffers(payload)

    elseif action == "history" then
        onGameStoreUpdateHistory(payload)

    else
        g_logger.error("Acao desconhecida: " .. tostring(action))
    end
end

function onGameStoreClearOffers(data)
    if not data or not data.category then
        return
    end

    offers[data.category] = {}
end

local function stopStoreBannerRotation()
    if bannerEvent then
        removeEvent(bannerEvent)
        bannerEvent = nil
    end
end

local function updateStoreBanner()
    if not gameStoreWindow or not gameStoreWindow:isVisible() then
        stopStoreBannerRotation()
        return
    end

    local banner = gameStoreWindow:recursiveGetChildById("rotatingBanner")
    if not banner then
        stopStoreBannerRotation()
        return
    end

    banner:setImageSource(storeBanners[bannerIndex])

    bannerIndex = bannerIndex + 1
    if bannerIndex > #storeBanners then
        bannerIndex = 1
    end

    bannerEvent = scheduleEvent(updateStoreBanner, 10000)
end

local function startStoreBannerRotation()
    stopStoreBannerRotation()

    bannerIndex = 1
    updateStoreBanner()
end

function create()
    if gameStoreWindow then
        return
    end

    gameStoreWindow = g_ui.displayUI("store")
    if not gameStoreWindow then
        return
    end

    houseSubPanel = gameStoreWindow:getChildById("houseSubPanel")
    if houseSubPanel then
        houseSubPanel:hide()
    end

    local categoriesWidget = gameStoreWindow:getChildById("categories")
    if not categoriesWidget then
        return
    end

    offersGrid = gameStoreWindow:recursiveGetChildById("offers")
    if not offersGrid then
        return
    end

    local offerDetails = gameStoreWindow:recursiveGetChildById("offerDetails")
    if not offerDetails then
        return
    end

    gameStoreWindow:hide()

    g_ui.importStyle("/mods/game_store/namechange")
    nameChangePanel = g_ui.createWidget("NameChangeWindow", rootWidget)
    if nameChangePanel then
        nameChangePanel:hide()
    end

    gameStoreButton = modules.client_topmenu.addLeftButton(
        "gameStoreButton",
        tr("Store"),
        "/images/topbuttons/store_large",
        toggle,
        true
    )

    connect(categoriesWidget, { onChildFocusChange = changeCategory })
    connect(offersGrid, { onChildFocusChange = focusOffer })

    local protocolGame = g_game.getProtocolGame()
    if protocolGame then
        protocolGame:sendExtendedOpcode(GAME_STORE_CODE, json.encode({
            action = "fetch",
            data = {}
        }))
    end
end

function destroy()
    stopStoreBannerRotation()
    stopFounderCountdown()
    founderEndTime = nil
    serverTimeOffset = 0

    purchaseWindowOpen = false
    purchaseRequestPending = false
    pendingPurchaseOffer = nil
    selectedOffer = nil
    currentOfferCategoryName = nil
    resetSearchState()

    categories = nil
    offers = {}

    if nameChangePanel then
        nameChangePanel:destroy()
        nameChangePanel = nil
    end

    if gameStoreButton then
        gameStoreButton:destroy()
        gameStoreButton = nil
    end

    if gameStoreWindow then
        local categoriesWidget = gameStoreWindow:getChildById("categories")
        if categoriesWidget then
            disconnect(categoriesWidget, { onChildFocusChange = changeCategory })
        end

        if offersGrid then
            disconnect(offersGrid, { onChildFocusChange = focusOffer })
        end

        offersGrid = nil
        gameStoreWindow:destroy()
        gameStoreWindow = nil
    end

    if msgWindow then
        msgWindow:destroy()
        msgWindow = nil
    end

    if giftWindow then
        giftWindow:destroy()
        giftWindow = nil
    end

    if transferWindow then
        transferWindow:destroy()
        transferWindow = nil
    end

    if confirmationWindow then
        confirmationWindow:destroy()
        confirmationWindow = nil
    end
end

local function getFocusedCategoryName()
    if not gameStoreWindow then
        return nil
    end

    local categoriesWidget = gameStoreWindow:getChildById("categories")
    local categoryWidget = categoriesWidget and categoriesWidget:getFocusedChild()
    local nameWidget = categoryWidget and categoryWidget:getChildById("name")

    return nameWidget and nameWidget:getText() or nil
end

local function renderOffersFromCategory(categoryName)
    if not gameStoreWindow then
        return
    end

    currentOfferCategoryName = categoryName

    if offersGrid then
        offersGrid:destroyChildren()
    end

    if offers[categoryName] then
        addOffers(offers[categoryName], function()
            local firstOffer = offersGrid and offersGrid:getChildByIndex(1)
            local offer = offers[categoryName] and offers[categoryName][1]

            if firstOffer and offer then
                firstOffer:focus()
                focusOffer(firstOffer, offer)
            else
                updateOfferDetails()
            end
        end)
    else
        updateOfferDetails()
    end

    updateFounderCountdownByCategory(categoryName)
end

function selectHouseSubCategory(categoryName)
    renderOffersFromCategory(categoryName)

    local searchWidget = gameStoreWindow and gameStoreWindow:getChildById("search")
    if searchWidget then
        resetSearchState()
        searchWidget:setText("")
    end
end

local function showHouseSubCategoriesInsideOffers()
    if not gameStoreWindow then
        return
    end

    local offersPanel = gameStoreWindow:recursiveGetChildById("offers")
    if not offersPanel then
        return
    end

    currentOfferCategoryName = nil
    selectedOffer = nil

    offersPanel:destroyChildren()
    updateOfferDetails()

    for _, sub in ipairs(houseSubCategories) do
        local card = g_ui.createWidget("HouseSubCategoryCard", offersPanel)

        local title = card:getChildById("title")
        if title then
            title:setText(sub.title)
        end

        local description = card:getChildById("description")
        if description then
            description:setText(sub.description)
        end

        card:setTooltip("Open " .. sub.title)

        card.onMousePress = function()
            selectHouseSubCategory(sub.category)
        end
    end
end

local function showMyProjectSubCategoriesInsideOffers()
    if not gameStoreWindow then return end

    local offersPanel = gameStoreWindow:recursiveGetChildById("offers")
    if not offersPanel then return end

    currentOfferCategoryName = nil
    selectedOffer = nil

    offersPanel:destroyChildren()
    updateOfferDetails()

    for _, sub in ipairs(myprojectSubCategories) do
        local card = g_ui.createWidget("HouseSubCategoryCard", offersPanel)

        local title = card:getChildById("title")
        if title then title:setText(sub.title) end

        local description = card:getChildById("description")
        if description then description:setText(sub.description) end

        card:setTooltip("Open " .. sub.title)

        card.onMousePress = function()
            selectHouseSubCategory(sub.category)
        end
    end
end

function changeCategory(newCategory, children)
    if not gameStoreWindow then
        return
    end

    if not newCategory then
        return
    end

    local nameWidget = newCategory:getChildById("name")
    local categoryName = nameWidget and nameWidget:getText() or ""

    if categoryName == "" then
        return
    end

    -- Se clicar de novo na categoria House Furniture, redesenha as subcategorias dentro das offers.
    if newCategory:isOn() then
        if categoryName == HOUSE_CATEGORY then
            showHouseSubCategoriesInsideOffers()
        end

        if categoryName == MYPROJECT_ITEMS_CATEGORY then       -- adiciona isso
            showMyProjectSubCategoriesInsideOffers()
        end

        return
    end

    if not children or type(children) ~= "table" then
        return
    end

    local separators = { "sep1", "sep2", "sep3", "sep4" }

    for _, child in pairs(children) do
        if child:isOn() then
            child:setOn(false)

            for _, sep in ipairs(separators) do
                local separator = child:getChildById(sep)
                if separator then
                    separator:setVisible(true)
                end
            end
        end
    end

    newCategory:setOn(true)

    for _, sep in ipairs(separators) do
        local separator = newCategory:getChildById(sep)
        if separator then
            separator:setVisible(false)
        end
    end

    local categoryData = nil

    for _, category in ipairs(categories or {}) do
        if category.title == categoryName then
            categoryData = category
            break
        end
    end

    if categoryData then
        updateTopPanel(categoryData)

        local searchWidget = gameStoreWindow:getChildById("search")
        if searchWidget then
            resetSearchState()
            searchWidget:setText("")
        end
    end

    -- Categoria mãe: mostra as subcategorias dentro do painel de offers.
    if categoryName == HOUSE_CATEGORY then
        showHouseSubCategoriesInsideOffers()
        updateFounderCountdownByCategory(categoryName)
        return
    end

    if categoryName == MYPROJECT_ITEMS_CATEGORY then           -- adiciona isso
        showMyProjectSubCategoriesInsideOffers()
        updateFounderCountdownByCategory(categoryName)
        return
    end

    renderOffersFromCategory(categoryName)
end

function onGameStoreFetchBase(data)
    if not data then
        return
    end

    if data.serverTime then
        serverTimeOffset = tonumber(data.serverTime) - os.time()
    end

    categories = data.categories or {}

    local categoriesWidget = gameStoreWindow and gameStoreWindow:getChildById("categories")
    if categoriesWidget then
        categoriesWidget:destroyChildren()
    end

    for i = 1, #categories do
        addCategory(categories[i], i == 1)
    end

    DONATION_URL = data.url
end

function onGameStoreFetchOffers(data)
    if not data or not data.category then
        return
    end

    if not offers[data.category] then
        offers[data.category] = {}
    end

    for i = 1, #(data.offers or {}) do
        table.insert(offers[data.category], data.offers[i])
    end

    local categoriesWidget = gameStoreWindow and gameStoreWindow:getChildById("categories")
    local focusedCategory = categoriesWidget and categoriesWidget:getFocusedChild()
    local focusedNameWidget = focusedCategory and focusedCategory:getChildById("name")
    local focusedCategoryName = focusedNameWidget and focusedNameWidget:getText()

    local shouldRender = false

    if focusedCategoryName == data.category then
        shouldRender = true
    elseif not focusedCategoryName and data.category == "Founder Chest" then
        shouldRender = true

        if categoriesWidget and categoriesWidget:getChildByIndex(1) then
            categoriesWidget:getChildByIndex(1):focus()
        end
    end

    if not shouldRender then
        return
    end

    offersGrid = gameStoreWindow and gameStoreWindow:recursiveGetChildById("offers")
    if not offersGrid then
        return
    end

    local oldSelectedTitle = selectedOffer and selectedOffer.title
    local oldSelectedPrice = selectedOffer and selectedOffer.price

    addOffers(offers[data.category], function()
        refocusCurrentOffer(data.category, oldSelectedTitle, oldSelectedPrice)
    end)
end

function onGameStoreUpdatePoints(data)
    if not gameStoreWindow then
        return
    end

    local infoPanel = gameStoreWindow:getChildById("infoPanel")
    local pointsWidget = infoPanel and infoPanel:getChildById("points")

    if not pointsWidget then
        pointsWidget = gameStoreWindow:recursiveGetChildById("points")
    end

    if not pointsWidget then
        return
    end

    local points = comma_value(tostring(tonumber(data) or 0))
    pointsWidget:setText(string.format(pointsWidget.baseText, points))
end

function onGameStoreUpdateHistory(history)
    if not gameStoreWindow then
        return
    end

    local historyPanel = gameStoreWindow:getChildById("historyPanel")
    if not historyPanel then
        return
    end

    local historyContainer = historyPanel:getChildById("history")
    if not historyContainer then
        return
    end

    historyContainer:destroyChildren()

    for i, historyEntry in ipairs(history or {}) do
        local label = g_ui.createWidget("UILabel", historyContainer)
        label:setId("historyLabel_" .. i)
        label:setText(historyEntry)
        label:setFont("verdana-11px-rounded")
        label:setColor("#FFFFFF")
        label:setTextAutoResize(true)
        label:setTextWrap(true)
        label:setVisible(true)
    end
end

function purchase()
    if purchaseWindowOpen then
        if nameChangePanel and nameChangePanel:isVisible() then
            nameChangePanel:raise()
            nameChangePanel:focus()
            return
        end
        if msgWindow then
            msgWindow:raise()
            msgWindow:focus()
        end
        return
    end

    if purchaseRequestPending then
        displayInfoBox("Store", "Please wait, your previous purchase is still being processed.")
        return
    end

    if not selectedOffer then
        displayInfoBox("Error", "Something went wrong, make sure to select a category and offer.")
        return
    end

    if not selectedOffer.category then
        displayInfoBox("Error", "Something went wrong, make sure to select a category.")
        return
    end

    if selectedOffer.saleLimit and tonumber(selectedOffer.remaining or 0) <= 0 then
        displayInfoBox("Store", "This limited offer is sold out.")
        return
    end

    pendingPurchaseOffer = copyOffer(selectedOffer)
    purchaseWindowOpen = true

    if pendingPurchaseOffer.title == "Name Change" then
        if nameChangePanel then
            local nameText = nameChangePanel:getChildById("nameText")
            if nameText then
                nameText:setText("")
            end
            local okButton = nameChangePanel:getChildById("okNameChangeButton")
            if okButton then
                okButton:setEnabled(false)
            end
            nameChangePanel:show()
            nameChangePanel:raise()
            nameChangePanel:focus()
        end
        return
    end

    local answered = false

    local function confirmOnce()
        if answered then
            return
        end

        answered = true
        buyConfirmed()
    end

    local function cancelOnce()
        if answered then
            return
        end

        answered = true
        buyCanceled()
    end

    local title = "Purchase Confirmation"
    local msg = "Do you want to buy " .. pendingPurchaseOffer.title .. " for " .. pendingPurchaseOffer.price .. " points?"

    msgWindow = displayGeneralBox(
        title,
        msg,
        {
            { text = "Yes", callback = confirmOnce },
            { text = "No", callback = cancelOnce }
        },
        confirmOnce,
        cancelOnce
    )

    if msgWindow then
        msgWindow:raise()
        msgWindow:focus()
    else
        purchaseWindowOpen = false
        pendingPurchaseOffer = nil
    end
end

function buyConfirmed()
    local offer = pendingPurchaseOffer

    if msgWindow then
        msgWindow:destroy()
        msgWindow = nil
    end

    purchaseWindowOpen = false
    pendingPurchaseOffer = nil

    if not offer then
        return
    end

    local protocolGame = g_game.getProtocolGame()
    if protocolGame then
        purchaseRequestPending = true

        local buttonBuy = gameStoreWindow and gameStoreWindow:recursiveGetChildById("buttonBuy")
        if buttonBuy then
            buttonBuy:disable()
            buttonBuy:setText("Processing...")
        end

        protocolGame:sendExtendedOpcode(GAME_STORE_CODE, json.encode({
            action = "purchase",
            data = offer
        }))
    else
        purchaseRequestPending = false
    end
end

function onNameTextChange(widget)
    if not nameChangePanel or not nameChangePanel:isVisible() then
        return
    end

    local okButton = nameChangePanel:getChildById("okNameChangeButton")
    if not okButton then
        return
    end

    okButton:setEnabled(#widget:getText() >= 3)
end

function onClickNameChange(widget)
    if not widget then
        return
    end

    if widget:getId() == "cancelButton" then
        if nameChangePanel then
            nameChangePanel:hide()
        end
        buyCanceled()
        return
    end

    if widget:getId() == "okNameChangeButton" then
        local nameText = nameChangePanel and nameChangePanel:getChildById("nameText")
        local newName = nameText and nameText:getText() or ""
        if #newName < 3 then
            return
        end

        if pendingPurchaseOffer then
            pendingPurchaseOffer.newName = newName
        end

        if nameChangePanel then
            nameChangePanel:hide()
        end

        purchaseWindowOpen = false
        buyConfirmed()
    end
end

modules.game_store.onNameTextChange = onNameTextChange
modules.game_store.onClickNameChange = onClickNameChange

function buyCanceled()
    if msgWindow then
        msgWindow:destroy()
        msgWindow = nil
    end

    purchaseWindowOpen = false
    pendingPurchaseOffer = nil
end

function gift()
    if giftWindow then
        giftWindow:raise()
        giftWindow:focus()
        return
    end

    if not selectedOffer then
        displayInfoBox("Error", "Something went wrong, make sure to select category and offer.")
        return
    end

    if selectedOffer.saleLimit and tonumber(selectedOffer.remaining or 0) <= 0 then
        displayInfoBox("Store", "This limited offer is sold out.")
        return
    end

    if selectedOffer.title == "Name Change" or selectedOffer.title == "Sex Change" then
        displayInfoBox("Store", "This offer cannot be gifted.")
        return
    end

    giftWindow = g_ui.displayUI("gift")
    if giftWindow then
        giftWindow:show()
        giftWindow:raise()
        giftWindow:focus()
    end
end

function confirmGift()
    if not giftWindow then
        return
    end

    local protocolGame = g_game.getProtocolGame()
    if protocolGame then
        local targetName = giftWindow:getChildById("targetName")
        local giftOffer = copyOffer(selectedOffer)

        if giftOffer and targetName then
            giftOffer.target = targetName:getText()

            protocolGame:sendExtendedOpcode(GAME_STORE_CODE, json.encode({
                action = "gift",
                data = giftOffer
            }))
        end
    end

    giftWindow:destroy()
    giftWindow = nil
end

function cancelGift()
    if giftWindow then
        giftWindow:destroy()
        giftWindow = nil
    end
end

function onGameStoreMsg(data)
    if not data then
        return
    end

    local type = data.type
    local text = data.msg

    local title = nil
    local close = false

    if type == "info" then
        title = "Store Information"
        close = data.close
    elseif type == "error" then
        title = "Store Error"
        close = true
    end

    if close and gameStoreWindow then
        local offersWidget = gameStoreWindow:recursiveGetChildById("offers")
        if offersWidget then
            offersWidget:focusChild(nil)
        end
    end

    if type == "error" or type == "info" then
        displayInfoBox(title, text, { { text = "Ok", callback = defaultCallback } }, defaultCallback, defaultCallback)
    end

    purchaseRequestPending = false

    local buttonBuy = gameStoreWindow and gameStoreWindow:recursiveGetChildById("buttonBuy")
    if buttonBuy then
        buttonBuy:enable()
        buttonBuy:setText("Buy Now!")
    end
end

function focusOffer(widget, offer)
    if not gameStoreWindow or not offer then
        return
    end

    local categoryName = offer.category or currentOfferCategoryName or getFocusedCategoryName()

    if not categoryName or categoryName == "" then
        return
    end

    selectedOffer = {
        category = categoryName,
        title = offer.title or "Unknown Title",
        price = offer.price or 0,
        description = offer.description or "No description available.",
        type = offer.type or "unknown",
        count = offer.count or 1,
        clientId = offer.clientId or 0,
        clientId2 = offer.clientId2,
        outfit = offer.outfit,
        shaderName = offer.shaderName,
        remaining = offer.remaining,
        saleLimit = offer.saleLimit,
        sold = offer.sold,
        endTime = offer.endTime
    }

    local detailsPanel = gameStoreWindow:recursiveGetChildById("offerDetails")
    if not detailsPanel then
        return
    end

    local offerTitleLabel = detailsPanel:recursiveGetChildById("offerTitle")
    if offerTitleLabel then
        offerTitleLabel:setText(offer.title or "Unknown Title")
    end

    local offerDescriptionLabel = detailsPanel:recursiveGetChildById("offerDescription")
    if offerDescriptionLabel then
        local description = offer.description or "No description available."

        if offer.saleLimit then
            local remaining = tonumber(offer.remaining or 0)
            local saleLimit = tonumber(offer.saleLimit or 0)

            if remaining <= 0 then
                description = description .. "\n\nLimited offer: SOLD OUT."
            else
                description = description .. "\n\nLimited offer: " .. tostring(remaining) .. "/" .. tostring(saleLimit) .. " remaining."
            end
        end

        offerDescriptionLabel:setText(description)
    end

    local pointsLabel = detailsPanel:recursiveGetChildById("offerPoints")
    if not pointsLabel then
        pointsLabel = detailsPanel:recursiveGetChildById("points")
    end

    if pointsLabel then
        pointsLabel:setText(string.format("%s points", offer.price or "0"))
    end

    local container = detailsPanel:recursiveGetChildById("container")
    if container then
        container:destroyChildren()

        if offer.type == "item" then
            if offer.clientId2 then
                local bedPanel = g_ui.createWidget("BedPreviewPanel", container)

                local offsetY = tonumber(offer.previewOffsetY or 0) or 0

                local topSlot = bedPanel:getChildById("topSlot")
                if topSlot then
                    local topIcon = g_ui.createWidget("OfferIconItem", topSlot)
                    topIcon:setItemId(offer.clientId or 0)
                    topIcon:setItemCount(1)
                end

                local bottomSlot = bedPanel:getChildById("bottomSlot")
                if bottomSlot then
                    bottomSlot:setMarginTop(-5 + offsetY)

                    local bottomIcon = g_ui.createWidget("OfferIconItem", bottomSlot)
                    bottomIcon:setItemId(offer.clientId2 or 0)
                    bottomIcon:setItemCount(1)
                end
            else
                local offerIcon = g_ui.createWidget("OfferIconItem", container)
                offerIcon:setItemId(offer.clientId or 0)
                offerIcon:setItemCount(offer.count or 1)
            end

        elseif offer.type == "outfit" then
            local offerIcon = g_ui.createWidget("OfferIconCreature", container)
            offerIcon:setOutfit(offer.outfit or { type = 0 })

        elseif offer.type == "mount" or offer.type == "wing" or offer.type == "aura" then
            local offerIcon = g_ui.createWidget("OfferIconCreature", container)
            offerIcon:setOutfit({ type = offer.clientId or 0 })

        elseif offer.type == "shader" then
            local offerIcon = g_ui.createWidget("OfferIconCreature", container)
            local player = g_game.getLocalPlayer()
            if player then
                local outfit = player:getOutfit()
                outfit.shader = offer.shaderName or ""
                offerIcon:setOutfit(outfit)
            end

        else
            local unknownLabel = g_ui.createWidget("UILabel", container)
            unknownLabel:setText("Unknown Offer")
            unknownLabel:addAnchor(AnchorCenter, "parent", AnchorCenter)
        end
    end

    local giftButton = detailsPanel:recursiveGetChildById("giftButton")
    if giftButton then
        if offer.title == "Name Change" or offer.title == "Sex Change" then
            giftButton:disable()
        else
            giftButton:enable()
        end
    end

    local buttonBuy = detailsPanel:recursiveGetChildById("buttonBuy")
    if buttonBuy then
        if offer.saleLimit and tonumber(offer.remaining or 0) <= 0 then
            buttonBuy:setText("Sold Out")
            buttonBuy:disable()
            buttonBuy.onClick = nil
        else
            buttonBuy:setText("Buy Now!")
            buttonBuy:enable()
            buttonBuy.onClick = function()
                purchase()
            end
        end
    end
end

function addCategory(data, first)
    if not gameStoreWindow or not data then
        return
    end

    local categoriesContainer = gameStoreWindow:getChildById("categories")
    if not categoriesContainer then
        g_logger.error("Container de categorias nao encontrado.")
        return
    end

    local category = g_ui.createWidget("ShopCategory", categoriesContainer)
    category:setId(data.title)
    category:getChildById("name"):setText(data.title)

    local iconWidget = category:getChildById("icon")
    if not iconWidget then
        iconWidget = g_ui.createWidget("CategoryIcon", category)
        iconWidget:setId("icon")
    end

    if data.iconType == "image" then
        iconWidget:setImageSource(data.iconData)
    elseif data.iconType == "sprite" then
        iconWidget:setSpriteId(data.iconData)
    else
        g_logger.warning("Tipo de icone desconhecido para a categoria: " .. tostring(data.title))
    end

    if first then
        updateTopPanel(data)
    end
end

function transferPoints()
    if transferWindow then
        transferWindow:raise()
        transferWindow:focus()
        return
    end

    local success, err = pcall(function()
        transferWindow = g_ui.displayUI("transfer")
        if not transferWindow then
            error("Failed to load transfer.otui")
        end

        transferWindow:show()
        transferWindow:raise()
        transferWindow:focus()
        local amountWidget = transferWindow:getChildById("transferAmount")
        if amountWidget then
            amountWidget:setValidCharacters("0123456789")
            amountWidget:setText("1")
            amountWidget:setCursorPos(-1)
        end
    end)

    if not success then
        g_logger.error("Error loading transfer window: " .. tostring(err))
        transferWindow = nil
    end
end

function confirmTransfer()
    if not transferWindow then
        displayInfoBox("Error", "The transfer window is not open.")
        return
    end

    local targetWidget = transferWindow:getChildById("transferTarget")
    local amountWidget = transferWindow:getChildById("transferAmount")

    if not targetWidget or not amountWidget then
        displayInfoBox("Error", "Transfer window is invalid.")
        return
    end

    local targetName = targetWidget:getText()
    local amount = tonumber(amountWidget:getText())

    if not targetName or targetName == "" then
        displayInfoBox("Error", "Please enter a valid player name.")
        return
    end

    if not amount or amount <= 0 then
        displayInfoBox("Error", "Please enter a valid amount.")
        return
    end

    amount = math.floor(amount)

    if msgWindow then
        msgWindow:raise()
        msgWindow:focus()
        return
    end

    local title = "Confirm Transfer"
    local msg = string.format("Do you really want to transfer %d points to %s?", amount, targetName)

    local answered = false

    local function confirmOnce()
        if answered then
            return
        end

        answered = true

        local protocolGame = g_game.getProtocolGame()
        if protocolGame then
            protocolGame:sendExtendedOpcode(GAME_STORE_CODE, json.encode({
                action = "transfer",
                data = {
                    targetName = targetName,
                    amount = amount
                }
            }))
        end

        if transferWindow then
            transferWindow:destroy()
            transferWindow = nil
        end

        if msgWindow then
            msgWindow:destroy()
            msgWindow = nil
        end
    end

    local function cancelOnce()
        if answered then
            return
        end

        answered = true

        if msgWindow then
            msgWindow:destroy()
            msgWindow = nil
        end
    end

    msgWindow = displayGeneralBox(title, msg, {
        { text = "Yes", callback = confirmOnce },
        { text = "No", callback = cancelOnce }
    }, confirmOnce, cancelOnce)

    if msgWindow then
        msgWindow:raise()
        msgWindow:focus()
    end
end

function cancelTransfer()
    if transferWindow then
        transferWindow:destroy()
        transferWindow = nil
    end
end

function showHistory()
    if not gameStoreWindow then
        return
    end

    local mainContainer = gameStoreWindow:getChildById("mainContainer")
    local categoriesWidget = gameStoreWindow:getChildById("categories")
    local topPanel = gameStoreWindow:getChildById("topPanel")
    local infoPanel = gameStoreWindow:getChildById("infoPanel")
    local historyButton = gameStoreWindow:getChildById("historyButton")

    if mainContainer then mainContainer:hide() end
    if categoriesWidget then categoriesWidget:hide() end
    if topPanel then topPanel:hide() end
    if infoPanel then infoPanel:hide() end
    if historyButton then historyButton:hide() end

    local historyPanel = gameStoreWindow:getChildById("historyPanel")
    if historyPanel then
        historyPanel:show()
        historyPanel:raise()
    end
end

function hideHistory()
    if not gameStoreWindow then
        return
    end

    local mainContainer = gameStoreWindow:getChildById("mainContainer")
    local categoriesWidget = gameStoreWindow:getChildById("categories")
    local topPanel = gameStoreWindow:getChildById("topPanel")
    local infoPanel = gameStoreWindow:getChildById("infoPanel")
    local historyButton = gameStoreWindow:getChildById("historyButton")

    if mainContainer then mainContainer:show() end
    if categoriesWidget then categoriesWidget:show() end
    if topPanel then topPanel:show() end
    if infoPanel then infoPanel:show() end
    if historyButton then historyButton:show() end

    local historyPanel = gameStoreWindow:getChildById("historyPanel")
    if historyPanel then
        historyPanel:hide()
    end
end

function updateTopPanel(data)
    if not gameStoreWindow or not data then
        return
    end

    local topPanel = gameStoreWindow:getChildById("topPanel")
    if not topPanel then
        return
    end

    local categoryItemBg = topPanel:getChildById("categoryItemBg")
    if categoryItemBg then
        categoryItemBg:destroyChildren()

        if data.iconType == "sprite" then
            local spriteIcon = g_ui.createWidget("CategoryIconSprite", categoryItemBg)
            spriteIcon:setSpriteId(data.iconData)

        elseif data.iconType == "item" then
            local spriteIcon = g_ui.createWidget("CategoryIconItem", categoryItemBg)
            spriteIcon:setItemId(data.iconData)

        elseif data.iconType == "outfit" or data.iconType == "wing" or data.iconType == "aura" then
            local spriteIcon = g_ui.createWidget("CategoryIconCreature", categoryItemBg)
            spriteIcon:setOutfit({ type = data.iconData })

        elseif data.iconType == "shader" then
            local spriteIcon = g_ui.createWidget("CategoryIconCreature", categoryItemBg)
            local player = g_game.getLocalPlayer()
            if player then
                local outfit = player:getOutfit()
                outfit.shader = data.shaderName or ""
                spriteIcon:setOutfit(outfit)
            end

        elseif data.iconType == "mount" then
            local spriteIcon = g_ui.createWidget("CategoryIconCreature", categoryItemBg)
            spriteIcon:setOutfit({ type = data.iconData })
        end
    end

    local selectedCategory = topPanel:getChildById("selectedCategory")
    if selectedCategory then
        selectedCategory:setText(data.title or "")
    end

    local categoryDescription = topPanel:getChildById("categoryDescription")
    if categoryDescription then
        categoryDescription:setText(data.description or "")
    end
end

function addOffers(offerData, onFinish)
    if not gameStoreWindow then
        return
    end

    local offersPanel = gameStoreWindow:recursiveGetChildById("offers")
    if not offersPanel then
        return
    end

    offersPanel:destroyChildren()

    local batchSize = 10
    local currentIndex = 1
    local finished = false

    local function finish()
        if finished then
            return
        end

        finished = true

        if onFinish then
            onFinish()
        end
    end

    local function processBatch()
        if not gameStoreWindow or not offersPanel then
            return
        end

        for i = 1, batchSize do
            local offer = offerData[currentIndex]
            if not offer then
                finish()
                return
            end

            local panel = g_ui.createWidget("OfferWidget", offersPanel)
            panel:setTooltip(offer.description or "")

            local nameHidden = panel:recursiveGetChildById("offerNameHidden")
            if nameHidden then
                nameHidden:setText(offer.title or "")
            end

            local nameLabel = panel:recursiveGetChildById("offerTitle")
            if nameLabel then
                local title = offer.title or ""
                if title:len() > 20 then
                    nameLabel:setText(title:sub(1, 20) .. "...")
                else
                    nameLabel:setText(title)
                end
            end

            local priceLabel = panel:recursiveGetChildById("offerPrice")
            if priceLabel then
                local price = comma_value(tostring(offer.price or 0))
                priceLabel:setText(string.format(priceLabel.baseText, price))
            end

            local limitLabel = panel:recursiveGetChildById("offerLimit")
            if limitLabel then
                if offer.saleLimit then
                    local remaining = tonumber(offer.remaining or 0)
                    local saleLimit = tonumber(offer.saleLimit or 0)

                    limitLabel:setVisible(true)

                    if remaining <= 0 then
                        limitLabel:setText("Sold Out")
                        limitLabel:setColor("#ff5555")
                    else
                        limitLabel:setText("Left: " .. tostring(remaining) .. "/" .. tostring(saleLimit))
                        limitLabel:setColor("#ffd966")
                    end
                else
                    limitLabel:setVisible(false)
                    limitLabel:setText("")
                end
            end

            local offerTypePanel = panel:getChildById("offerTypePanel")
            if offerTypePanel then
                if offer.type == "item" then
                    if offer.clientId2 then
                        local bedPanel = g_ui.createWidget("BedPreviewPanelSmall", offerTypePanel)

                        local offsetY = tonumber(offer.previewOffsetY or 0) or 0

                        local topSlot = bedPanel:getChildById("topSlot")
                        if topSlot then
                            local topIcon = g_ui.createWidget("OfferIconItem", topSlot)
                            topIcon:setItemId(offer.clientId or 0)
                            topIcon:setItemCount(1)
                        end

                        local bottomSlot = bedPanel:getChildById("bottomSlot")
                        if bottomSlot then
                            bottomSlot:setMarginTop(-6 + offsetY)

                            local bottomIcon = g_ui.createWidget("OfferIconItem", bottomSlot)
                            bottomIcon:setItemId(offer.clientId2 or 0)
                            bottomIcon:setItemCount(1)
                        end
                    else
                        local offerIcon = g_ui.createWidget("OfferIconItem", offerTypePanel)
                        offerIcon:setItemId(offer.clientId or 0)
                        offerIcon:setItemCount(offer.count or 1)
                    end

                elseif offer.type == "outfit" then
                    local offerIcon = g_ui.createWidget("OfferIconCreature", offerTypePanel)
                    offerIcon:setOutfit(offer.outfit or { type = 0 })

                elseif offer.type == "mount" or offer.type == "wing" or offer.type == "aura" then
                    local offerIcon = g_ui.createWidget("OfferIconCreature", offerTypePanel)
                    offerIcon:setOutfit({ type = offer.clientId or 0 })

                elseif offer.type == "shader" then
                    local offerIcon = g_ui.createWidget("OfferIconCreature", offerTypePanel)
                    local player = g_game.getLocalPlayer()
                    if player then
                        local outfit = player:getOutfit()
                        outfit.shader = offer.shaderName or ""
                        offerIcon:setOutfit(outfit)
                    end
                end
            end

            panel.onMousePress = function()
                focusOffer(panel, offer)
            end

            currentIndex = currentIndex + 1
        end

        if currentIndex <= #offerData then
            scheduleEvent(processBatch, 50)
        else
            finish()
        end
    end

    processBatch()
end

function updateOfferDetails()
    if not gameStoreWindow then
        return
    end

    local detailsPanel = gameStoreWindow:recursiveGetChildById("offerDetails")
    if not detailsPanel then
        return
    end

    local title = detailsPanel:recursiveGetChildById("offerTitle")
    if title then
        title:setText("")
    end

    local description = detailsPanel:recursiveGetChildById("offerDescription")
    if description then
        description:setText("")
    end

    local points = detailsPanel:recursiveGetChildById("offerPoints")
    if not points then
        points = detailsPanel:recursiveGetChildById("points")
    end

    if points then
        points:setText("")
    end

    local container = detailsPanel:recursiveGetChildById("container")
    if container then
        container:destroyChildren()
    end

    selectedOffer = nil
end

function updateOfferDetailsUI(offer)
    if not offer then
        updateOfferDetails()
        return
    end

    focusOffer(nil, offer)
end

local function searchAllOffers(text)
    local results = {}
    local seen = {}

    for categoryName, offerList in pairs(offers) do
        for _, offer in ipairs(offerList) do
            local title = (offer.title or ""):lower()

            if title:find(text, 1, true) then
                local key = title .. ":" .. tostring(offer.price or 0)
                if not seen[key] then
                    seen[key] = true
                    local copy = copyOffer(offer)
                    copy.category = categoryName
                    table.insert(results, copy)
                end
            end
        end
    end

    table.sort(results, function(a, b)
        return (a.title or "") < (b.title or "")
    end)

    return results
end

local function restoreCategoryView(categoryName)
    if not categoryName or categoryName == "" then
        updateOfferDetails()

        if offersGrid then
            offersGrid:destroyChildren()
        end

        return
    end

    if categoryName == HOUSE_CATEGORY then
        showHouseSubCategoriesInsideOffers()
        return
    end

    if categoryName == MYPROJECT_ITEMS_CATEGORY then
        showMyProjectSubCategoriesInsideOffers()
        return
    end

    renderOffersFromCategory(categoryName)
end

function onSearch()
    scheduleEvent(function()
        if not gameStoreWindow or not offersGrid then
            return
        end

        local searchWidget = gameStoreWindow:getChildById("search")
        if not searchWidget then
            return
        end

        local text = searchWidget:getText():lower()

        if text:len() >= 1 then
            if not isSearching then
                isSearching = true
                searchPreviousCategory = currentOfferCategoryName
            end

            currentOfferCategoryName = nil
            selectedOffer = nil
            updateFounderCountdownByCategory("")

            local results = searchAllOffers(text)

            addOffers(results, function()
                local firstOffer = offersGrid and offersGrid:getChildByIndex(1)
                local offer = results[1]

                if firstOffer and offer then
                    firstOffer:focus()
                    focusOffer(firstOffer, offer)
                else
                    updateOfferDetails()
                end
            end)

            return
        end

        if not isSearching then
            return
        end

        local previousCategory = searchPreviousCategory
        resetSearchState()
        restoreCategoryView(previousCategory)
    end, 50)
end

function togglesite()
    if DONATION_URL and DONATION_URL ~= "" then
        g_platform.openUrl(DONATION_URL)
    else
        g_platform.openUrl("https://myproject.com.br/?donates")
    end
end

function toggle()
    if not gameStoreWindow then
        create()
    end

    if not gameStoreWindow then
        return
    end

    if gameStoreWindow:isVisible() then
        hide()
        return
    end

    show()
end

function show()
    if not gameStoreWindow then
        create()
    end

    if not gameStoreWindow then
        return
    end

    gameStoreWindow:show()
    gameStoreWindow:raise()
    gameStoreWindow:focus()

    local protocolGame = g_game.getProtocolGame()
    if protocolGame and (not categories or #categories == 0) then
        protocolGame:sendExtendedOpcode(GAME_STORE_CODE, json.encode({
            action = "fetch",
            data = {}
        }))
    end

    startStoreBannerRotation()

    local categoriesWidget = gameStoreWindow:getChildById("categories")
    if not categoriesWidget then
        return
    end

    local firstCategory = categoriesWidget:getChildByIndex(1)
    if not firstCategory then
        return
    end

    firstCategory:focus()
    changeCategory(firstCategory, categoriesWidget:getChildren())

    local firstNameWidget = firstCategory:getChildById("name")
    if firstNameWidget then
        updateFounderCountdownByCategory(firstNameWidget:getText())
    end
end

function hide()
    if not gameStoreWindow then
        return
    end

    stopStoreBannerRotation()

    if msgWindow then
        msgWindow:destroy()
        msgWindow = nil
    end

    if nameChangePanel then
        nameChangePanel:hide()
    end

    purchaseWindowOpen = false
    pendingPurchaseOffer = nil

    gameStoreWindow:hide()
end

function comma_value(n)
    n = tostring(n or 0)

    local left, num, right = string.match(n, "^([^%d]*%d)(%d*)(.-)$")
    if not left then
        return n
    end

    return left .. (num:reverse():gsub("(%d%d%d)", "%1,"):reverse()) .. right
end