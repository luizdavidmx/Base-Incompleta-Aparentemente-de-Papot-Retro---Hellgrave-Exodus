local updatePricesDelay = 10

local trackerPriceType = {
	Market = 1,
	Default = 0
}

local protocolParseType = {
	GainExperience = 0,
	NewLoot = 3,
	NewSupply = 2,
	LoseExperience = 1
}

local sessionTrackerOverall = {}

local sessionTrackerWindow, sessionTrackerLootWindow, sessionTrackerExpWindow, sessionTrackerButton, sessionTimerTicksEvent, sessionTrackerData, sessionLootTypeLabel, sessionTimerLabel, sessionExpHourLabel, sessionExpGainLabel, sessionExpToLvlLabel, sessionTimeToLvlLabel, sessionSupplyLabel, sessionLootLabel, sessionProfitLabel, refreshEvent, sessionLootPerHourLabel, sessionProfitPerHourLabel, lootItemsPanel = nil

local firstSession = true
local sessionTimeSeconds = 0
local sessionTrackerPrice = trackerPriceType.Default

itemPricesSettings = nil
local pricesWindow = nil

local corpseContainers = {}
local possibleLootItems = {}
local recentlyCountedLoot = {}

local GOLD_POUCH_ID = 28165

local expHVar = {
	originalExpAmount = 0,
	lastExpAmount = 0,
	sessionStart = 0
}

local expHistory = {}

local ignoredSupplyItems = {
	[2580] = true,
	[2120] = true,
	[2554] = true,
	[2550] = true,
	[2420] = true,
	[2553] = true,
	[5710] = true,
	[7731] = true,
	[28229] = true,
	[8722] = true,
	[8723] = true,
	[10513] = true,
	[10511] = true,
	[10515] = true,
}

local worth = {
	[3031] = {
		value = 1,
		name = "gold coin"
	},
	[3035] = {
		value = 100,
		name = "platinum coin"
	},
	[3043] = {
		value = 10000,
		name = "crystal coin"
	},
	[2148] = {
		value = 1,
		name = "gold coin"
	},
	[2152] = {
		value = 100,
		name = "platinum coin"
	},
	[2160] = {
		value = 10000,
		name = "crystal coin"
	}
}

function resetExpHistory()
	for i = 1, 60 do
		expHistory[i] = 0
	end
end

function sessionTrackerOverall.startFreshSession()
	resetExpHistory()

	local player = g_game.getLocalPlayer()
	if not player then
		return
	end

	expHVar.originalExpAmount = player:getExperience()
	expHVar.lastExpAmount = expHVar.originalExpAmount
	expHVar.sessionStart = g_clock.seconds()
end

function sessionTrackerOverall.calculateLootPerHour()
	if not sessionTrackerData or not sessionTrackerData.counter then
		return 0
	end

	local timePassedSeconds = g_clock.seconds() - sessionTimeSeconds

	if timePassedSeconds <= 0 then
		return 0
	end

	local timePassedHours = timePassedSeconds / 3600

	return math.floor(sessionTrackerData.counter.loot / timePassedHours)
end

function sessionTrackerOverall.calculateProfitPerHour()
	if not sessionTrackerData or not sessionTrackerData.counter then
		return 0
	end

	local timePassedSeconds = g_clock.seconds() - sessionTimeSeconds

	if timePassedSeconds <= 0 then
		return 0
	end

	local timePassedHours = timePassedSeconds / 3600
	local profit = sessionTrackerData.counter.loot - sessionTrackerData.counter.supply

	return math.floor(profit / timePassedHours)
end

function sessionTrackerOverall.getItemIDPrice(id, subType, isBuy)
	if not id then
		return 0
	end

	if worth[id] then
		return worth[id].value
	end

	local item = g_things.getThingType(id, ThingCategoryItem)
	local price = 0

	if sessionTrackerPrice == trackerPriceType.Market and MarketItemPrices and MarketItemPrices[id] then
		if isBuy then
			price = MarketItemPrices[id].buy or 0
		else
			price = MarketItemPrices[id].sell or 0
		end
	end

	if price == 0 and subType and SubTypeItemPrices and SubTypeItemPrices[id] then
		local subtypePrices = SubTypeItemPrices[id]

		if isBuy and subtypePrices.buy and subtypePrices.buy[subType] then
			price = subtypePrices.buy[subType]
		elseif not isBuy and subtypePrices.sell and subtypePrices.sell[subType] then
			price = subtypePrices.sell[subType]
		end
	end

	if price == 0 and GameClientItemPrices and GameClientItemPrices[id] then
		if isBuy then
			price = GameClientItemPrices[id].buy or 0
		else
			price = GameClientItemPrices[id].sell or 0
		end
	end

	if itemPricesSettings then
		local itemConfig = itemPricesSettings[tostring(id)]
		local subTypeKey = "0"

		if item and item.isFluidContainer and item:isFluidContainer() then
			subTypeKey = tostring(subType or 0)
		end

		if itemConfig and itemConfig[subTypeKey] then
			if isBuy then
				price = itemConfig[subTypeKey].buy or price
			else
				price = itemConfig[subTypeKey].sell or price
			end
		end
	end

	if type(price) ~= "number" then
		return 0
	end

	return price
end

function sessionTrackerOverall.parseSignalCall(type, item, count, experience)
	if firstSession then
		sessionTimeSeconds = g_clock.seconds()
		firstSession = false
	end

	if type == protocolParseType.GainExperience then
		sessionTrackerOverall.addExperience(experience)
	elseif type == protocolParseType.LoseExperience then
		sessionTrackerOverall.addExperience(-experience)
	elseif type == protocolParseType.NewSupply then
		sessionTrackerOverall.addSupply(item, count)
	elseif type == protocolParseType.NewLoot then
		sessionTrackerOverall.addLoot(item, count)
	end
end

function sessionTrackerOverall.parseSessionTrackerMessage(protocol, msg)
	local type = msg:getU8()
	local item, count, experience = nil

	if type == protocolParseType.GainExperience or type == protocolParseType.LoseExperience then
		experience = msg:getU64()
	elseif type == protocolParseType.NewSupply then
		item = msg:getU16()
		count = msg:getU32()
	elseif type == protocolParseType.NewLoot then
		item = msg:getU16()
		count = msg:getU32()
	end

	signalcall(sessionTrackerOverall.parseSignalCall, type, item, count, experience)

	return true
end

local function ensureItemPriceSettings(itemId, subTypeId)
	local itemIdStr = tostring(itemId)
	local subTypeIdStr = tostring(subTypeId)

	if not itemPricesSettings[itemIdStr] then
		itemPricesSettings[itemIdStr] = {}
	end

	if not itemPricesSettings[itemIdStr][subTypeIdStr] then
		itemPricesSettings[itemIdStr][subTypeIdStr] = {}
	end
end

local function checkValue(value)
	value = tonumber(value) or 0

	if value < 0 then
		value = 0
	elseif value > 100000 then
		value = 100000
	end

	return value
end

function updateTableValueSell(widget, value)
	if value == "" then
		value = "0"
	end

	local itemWidget = widget:getParent():getParent()
	local itemId, subType = itemWidget:getId():match("(%d+)_(%d+)")

	value = checkValue(value)

	ensureItemPriceSettings(tonumber(itemId), tonumber(subType))

	itemPricesSettings[tostring(itemId)][tostring(subType)].sell = value

	sessionTrackerOverall.recalculatePrices()
end

function updateTableValueBuy(widget, value)
	if value == "" then
		value = "0"
	end

	local itemWidget = widget:getParent():getParent()
	local itemId, subType = itemWidget:getId():match("(%d+)_(%d+)")

	value = checkValue(value)

	ensureItemPriceSettings(tonumber(itemId), tonumber(subType))

	itemPricesSettings[tostring(itemId)][tostring(subType)].buy = value

	sessionTrackerOverall.recalculatePrices()
end

function init()
	connect(g_game, {
		onGameStart = sessionTrackerOverall.refresh,
		onGameEnd = sessionTrackerOverall.clear,
		onUseWith = onUseWithItem
	})

	connect(LocalPlayer, {
		onUpdateKillTracker = onUpdateKillTracker,
		onExperienceChange = sessionTrackerOverall.onExperienceChange
	})

	connect(Container, {
		onAddItem = onAddContainerItem,
		onUpdateItem = onUpdateContainerItem,
		onRemoveItem = onContainerRemoveItem,
		onOpen = onContainerOpen,
	})

	itemPricesSettings = g_settings.getNode("itemPrices")

	if not itemPricesSettings then
		itemPricesSettings = {}
		g_settings.setNode("itemPrices", itemPricesSettings)
	end

	sessionTrackerButton = modules.client_topmenu.addRightGameToggleButton("SessionTrackerButton", "", "/images/topbuttons/analyzers", toggle, false, 4)
	sessionTrackerButton:setOn(true)

	sessionTrackerWindow = g_ui.loadUI("sessiontracker", modules.game_interface.getRightPanel())
	sessionTrackerExpWindow = g_ui.loadUI("exptracker", modules.game_interface.getRightPanel())
	sessionTrackerLootWindow = g_ui.loadUI("loottracker", modules.game_interface.getRightPanel())

	sessionLootPerHourLabel = sessionTrackerLootWindow:recursiveGetChildById("LootDropStatsPerHChildButton").value
	sessionProfitPerHourLabel = sessionTrackerLootWindow:recursiveGetChildById("ProfitStatsPerHChildButton").value
	lootItemsPanel = sessionTrackerLootWindow:recursiveGetChildById("lootItemsPanel")

	pricesWindow = g_ui.displayUI("itemprices")
	pricesWindow:hide()
	pricesWindow.bottomPanel.searchText.onTextChange = onSearch

	sessionTrackerData = {
		internal = {
			loot = {},
			supply = {}
		},
		counter = {
			exp = 0,
			loot = 0,
			supply = 0
		}
	}

	local tempLabel = sessionTrackerLootWindow:recursiveGetChildById("LootStatsTypeTitleChildButton")
	if tempLabel ~= nil then
		sessionLootTypeLabel = tempLabel:getChildById("value")
	end

	tempLabel = sessionTrackerWindow:recursiveGetChildById("SessionChildButton")
	if tempLabel ~= nil then
		sessionTimerLabel = tempLabel:getChildById("value")
	end

	tempLabel = sessionTrackerExpWindow:recursiveGetChildById("ExpPerHourStatsChildButton")
	if tempLabel ~= nil then
		sessionExpHourLabel = tempLabel:getChildById("value")
	end

	tempLabel = sessionTrackerExpWindow:recursiveGetChildById("ExpGainStatsChildButton")
	if tempLabel ~= nil then
		sessionExpGainLabel = tempLabel:getChildById("value")
	end

	tempLabel = sessionTrackerExpWindow:recursiveGetChildById("ExpToLevelStatsChildButton")
	if tempLabel ~= nil then
		sessionExpToLvlLabel = tempLabel:getChildById("value")
	end

	tempLabel = sessionTrackerExpWindow:recursiveGetChildById("TimeToLevelStatsChildButton")
	if tempLabel ~= nil then
		sessionTimeToLvlLabel = tempLabel:getChildById("value")
	end

	tempLabel = sessionTrackerLootWindow:recursiveGetChildById("SupplyUsedStatsChildButton")
	if tempLabel ~= nil then
		sessionSupplyLabel = tempLabel:getChildById("value")
	end

	tempLabel = sessionTrackerLootWindow:recursiveGetChildById("LootDropStatsChildButton")
	if tempLabel ~= nil then
		sessionLootLabel = tempLabel:getChildById("value")
	end

	tempLabel = sessionTrackerLootWindow:recursiveGetChildById("ProfitStatsChildButton")
	if tempLabel ~= nil then
		sessionProfitLabel = tempLabel:getChildById("value")
	end

	sessionTrackerWindow:setContentMaximumHeight(100)
	sessionTrackerExpWindow:setContentMaximumHeight(80)

	if g_game.isOnline() then
		sessionTrackerOverall.refresh()
	end

	sessionTrackerWindow:setup()
	sessionTrackerExpWindow:setup()
	sessionTrackerLootWindow:setup()
end

function terminate()
	disconnect(g_game, {
		onGameStart = sessionTrackerOverall.refresh,
		onGameEnd = sessionTrackerOverall.clear,
		onUseWith = onUseWithItem
	})

	disconnect(LocalPlayer, {
		onUpdateKillTracker = onUpdateKillTracker,
		onExperienceChange = sessionTrackerOverall.onExperienceChange
	})

	disconnect(Container, {
		onAddItem = onAddContainerItem,
		onUpdateItem = onUpdateContainerItem,
		onRemoveItem = onContainerRemoveItem,
		onOpen = onContainerOpen,
	})

	if sessionTimerTicksEvent then
		removeEvent(sessionTimerTicksEvent)
		sessionTimerTicksEvent = nil
	end

	g_settings.setNode("itemPrices", itemPricesSettings)

	if pricesWindow then
		pricesWindow:destroy()
	end

	if sessionTrackerExpWindow then
		sessionTrackerExpWindow:destroy()
	end

	if sessionTrackerLootWindow then
		sessionTrackerLootWindow:destroy()
	end

	if sessionTrackerWindow then
		sessionTrackerWindow:destroy()
	end

	if sessionTrackerButton then
		sessionTrackerButton:destroy()
	end

	sessionTrackerData = nil
end

function onSearch(widget, newValue)
	if newValue:len() >= 2 then
		for k, widget in pairs(pricesWindow.pricesItems:getChildren()) do
			if string.find(widget.itemPanel.name:getText():lower(), newValue:lower()) then
				if widget.lootValue.lootEdit:getText() == "" then
					widget.lootValue.lootEdit:setText("0")
				end

				if widget.useValue.useEdit:getText() == "" then
					widget.useValue.useEdit:setText("0")
				end

				widget:show()
			else
				widget:hide()
			end
		end
	else
		for k, widget in pairs(pricesWindow.pricesItems:getChildren()) do
			widget:hide()
		end
	end
end

function sessionTrackerOverall.onExperienceChange(player, exp)
	if firstSession then
		sessionTimeSeconds = g_clock.seconds()
		firstSession = false
	end

	if expHVar.lastExpAmount <= 0 then
		expHVar.lastExpAmount = exp
		return
	end

	local expDiff = exp - expHVar.lastExpAmount
	expHVar.lastExpAmount = exp

	if expDiff > 0 then
		sessionTrackerOverall.addExperience(expDiff)
	end
end

function sessionTrackerOverall.getExpForNextLevel(level)
	return math.floor(50 * level * level * level / 3 - 100 * level * level + 850 * level / 3 - 200)
end

function sessionTrackerOverall.reloadPerHourStatsUI()
	if not sessionLootPerHourLabel or not sessionProfitPerHourLabel then
		return
	end

	local lootPerHour = sessionTrackerOverall.calculateLootPerHour()
	local profitPerHour = sessionTrackerOverall.calculateProfitPerHour()

	sessionLootPerHourLabel:setText(comma_value(lootPerHour))
	sessionProfitPerHourLabel:setText(comma_value(profitPerHour))
end

function sessionTrackerOverall.reloadLootStatsUI()
	if not sessionTrackerData or not sessionTrackerData.counter then
		return
	end

	if sessionProfitLabel then
		sessionProfitLabel:setText(comma_value(sessionTrackerData.counter.loot - sessionTrackerData.counter.supply))

		if sessionTrackerData.counter.loot < sessionTrackerData.counter.supply then
			sessionProfitLabel:setColor("#FF6F4B")
		elseif sessionTrackerData.counter.loot == sessionTrackerData.counter.supply then
			sessionProfitLabel:setColor("#dedefe")
		else
			sessionProfitLabel:setColor("#00FF00")
		end
	end

	if sessionSupplyLabel then
		sessionSupplyLabel:setText(comma_value(sessionTrackerData.counter.supply))
	end

	if sessionLootLabel then
		sessionLootLabel:setText(comma_value(sessionTrackerData.counter.loot))
	end

	sessionTrackerOverall.reloadPerHourStatsUI()
end

function sessionTrackerOverall.resetLoot()
	if sessionTrackerData == nil or sessionTrackerData.internal == nil or sessionTrackerData.counter == nil then
		return
	end

	sessionTrackerData.counter.loot = 0
	sessionTrackerData.counter.supply = 0
	sessionTrackerData.internal.loot = {}
	sessionTrackerData.internal.supply = {}

	corpseContainers = {}
	possibleLootItems = {}
	recentlyCountedLoot = {}

	if lootItemsPanel then
		lootItemsPanel:destroyChildren()
	end

	sessionTrackerOverall.reloadLootStatsUI()
end

function sessionTrackerOverall.getExpHour()
	if not sessionTrackerData or not sessionTrackerData.counter then
		return 0
	end

	local secondsPassed = math.ceil(g_clock.seconds() - sessionTimeSeconds)

	if secondsPassed <= 0 then
		secondsPassed = 1
	end

	return math.floor(sessionTrackerData.counter.exp / secondsPassed * 3600)
end

function sessionTrackerOverall.reloadExpStatsUI()
	local localPlayer = g_game.getLocalPlayer()
	if not localPlayer then
		return
	end

	if not sessionExpGainLabel or not sessionExpHourLabel or not sessionTimeToLvlLabel or not sessionExpToLvlLabel then
		return
	end

	if not sessionTrackerData or not sessionTrackerData.counter then
		return
	end

	local expPerHour = sessionTrackerOverall.getExpHour()

	sessionExpGainLabel:setText(comma_value(sessionTrackerData.counter.exp))
	sessionExpHourLabel:setText(comma_value(expPerHour))

	local level = localPlayer:getLevel()
	local expDifference = sessionTrackerOverall.getExpForNextLevel(level + 1) - localPlayer:getExperience()

	if expPerHour == 0 then
		sessionTimeToLvlLabel:setText("00:00")
	else
		local timeToNext = math.floor(3600 * expDifference / expPerHour)
		local hours = math.floor(timeToNext / 3600)
		local minutes = math.floor(timeToNext % 3600 / 60)

		sessionTimeToLvlLabel:setText(string.format("%02d:%02d", hours, minutes))
	end

	sessionExpToLvlLabel:setText(comma_value(expDifference))
end

function sessionTrackerOverall.resetExp()
	if sessionTrackerData == nil or sessionTrackerData.internal == nil or sessionTrackerData.counter == nil then
		return
	end

	sessionTrackerData.counter.exp = 0

	local player = g_game.getLocalPlayer()
	if player then
		expHVar.originalExpAmount = player:getExperience()
		expHVar.lastExpAmount = expHVar.originalExpAmount
	end

	sessionTrackerOverall.reloadExpStatsUI()
end

function sessionTrackerOverall.resetSession()
	firstSession = true
	sessionTimeSeconds = g_clock.seconds()

	corpseContainers = {}
	possibleLootItems = {}
	recentlyCountedLoot = {}

	local player = g_game.getLocalPlayer()
	if player then
		expHVar.originalExpAmount = player:getExperience()
		expHVar.lastExpAmount = expHVar.originalExpAmount
		expHVar.sessionStart = sessionTimeSeconds
	end

	sessionTrackerOverall.resetExp()
	sessionTrackerOverall.resetLoot()
	sessionTrackerOverall.reloadExpStatsUI()
end

function sessionTrackerOverall.addSupply(itemId, count)
	if not itemId or not count then
		return
	end

	if sessionSupplyLabel == nil then
		return
	end

	if sessionTrackerData == nil or sessionTrackerData.internal == nil or sessionTrackerData.counter == nil then
		return
	end

	count = tonumber(count) or 1

	if count <= 0 then
		count = 1
	end

	local price = sessionTrackerOverall.getItemIDPrice(itemId, nil, true)

	if price <= 0 then
		return
	end

	if sessionTrackerData.internal.supply[itemId] == nil then
		sessionTrackerData.internal.supply[itemId] = count
	else
		sessionTrackerData.internal.supply[itemId] = sessionTrackerData.internal.supply[itemId] + count
	end

	sessionTrackerData.counter.supply = sessionTrackerData.counter.supply + (count * price)
	sessionSupplyLabel:setText(comma_value(sessionTrackerData.counter.supply))

	sessionTrackerOverall.reloadLootStatsUI()
end

function formatValue(valor)
	valor = tonumber(valor) or 0

	if valor < 1000 then
		return tostring(valor)
	elseif valor < 1000000 then
		local valorK = valor / 1000

		if valor % 1000 == 0 then
			return string.format("%dk", valorK)
		elseif valor % 100 == 0 then
			return string.format("%.1fk", valorK)
		else
			return string.format("%.2fk", valorK)
		end
	else
		local valorKK = valor / 1000000

		if valor % 1000000 == 0 then
			return string.format("%dkk", valorKK)
		elseif valor % 100000 == 0 then
			return string.format("%.1fkk", valorKK)
		else
			return string.format("%.2fkk", valorKK)
		end
	end
end

function sessionTrackerOverall.getItemDisplayName(itemId)
	if worth[itemId] then
		return worth[itemId].name
	end

	if GameClientItemPrices and GameClientItemPrices[itemId] and GameClientItemPrices[itemId].name then
		return GameClientItemPrices[itemId].name
	end

	local thingType = g_things.getThingType(itemId, ThingCategoryItem)
	if thingType and thingType.getName then
		local name = thingType:getName()
		if name and name ~= "" then
			return name
		end
	end

	return "Unknown Item"
end

function sessionTrackerOverall.addLoot(msgItem, count)
	if msgItem == nil then
		return
	end

	if lootItemsPanel == nil then
		return
	end

	if sessionTrackerData == nil or sessionTrackerData.counter == nil then
		return
	end

	if sessionTrackerData.internal == nil or sessionTrackerData.internal.loot == nil then
		return
	end

	count = tonumber(count) or 1

	if count <= 0 then
		count = 1
	end

	local subType = nil
	local realCount = count

	if SubTypeItemPrices and SubTypeItemPrices[msgItem] then
		subType = count
		realCount = 1
	end

	local price = sessionTrackerOverall.getItemIDPrice(msgItem, subType, false)

	if type(price) ~= "number" then
		price = 0
	end

	local lootKey = tostring(msgItem)

	if subType then
		lootKey = tostring(msgItem) .. "_" .. tostring(subType)
	end

	if sessionTrackerData.internal.loot[lootKey] == nil then
		sessionTrackerData.internal.loot[lootKey] = realCount
	else
		sessionTrackerData.internal.loot[lootKey] = sessionTrackerData.internal.loot[lootKey] + realCount
	end

	if price > 0 then
		sessionTrackerData.counter.loot = sessionTrackerData.counter.loot + (realCount * price)
	end

	local itemWidgetId = "item" .. lootKey
	local itemWidget = lootItemsPanel[itemWidgetId]

	if not itemWidget then
		itemWidget = g_ui.createWidget("SessionItem", lootItemsPanel)
		itemWidget:setId(itemWidgetId)
		itemWidget:setItemId(msgItem)
	end

	if subType then
		local subTypeItem = SubTypeItemPrices[msgItem] and SubTypeItemPrices[msgItem].sell and SubTypeItemPrices[msgItem].sell[subType]

		if subTypeItem then
			itemWidget:setItemSubType(subTypeItem.clientSubType)
			itemWidget:setTooltip(sessionTrackerData.internal.loot[lootKey] .. "x " .. subTypeItem.name)
		else
			itemWidget:setTooltip(sessionTrackerData.internal.loot[lootKey] .. "x " .. sessionTrackerOverall.getItemDisplayName(msgItem))
		end
	else
		itemWidget:setItemCount(math.min(100, sessionTrackerData.internal.loot[lootKey]))
		itemWidget:setTooltip(sessionTrackerData.internal.loot[lootKey] .. "x " .. sessionTrackerOverall.getItemDisplayName(msgItem))
	end

	itemWidget:setShowCount(false)

	if itemWidget.count then
		itemWidget.count:setText(formatValue(sessionTrackerData.internal.loot[lootKey]))

		if price <= 0 then
			itemWidget.count:setColor("#dedefe")
		else
			itemWidget.count:setColor("#ffffff")
		end
	end

	lootItemsPanel:setHeight(math.ceil(#lootItemsPanel:getChildren() / 4) * 38)

	sessionTrackerOverall.timerTicks()
	sessionTrackerOverall.reloadLootStatsUI()
end

function sessionTrackerOverall.addExperience(value)
	if value == 0 then
		return
	end

	if sessionTrackerData == nil or sessionTrackerData.counter == nil then
		return
	end

	sessionTrackerData.counter.exp = sessionTrackerData.counter.exp + value
	sessionTrackerOverall.reloadExpStatsUI()
end

function clearItemPrices()
	itemPricesSettings = {}

	g_settings.setNode("itemPrices", {})
	updateItemPrices()
end

function updateItemPrices()
	if not pricesWindow then
		return
	end

	pricesWindow.pricesItems:destroyChildren()
	pricesWindow.bottomPanel.searchText:setText("")

	local itemsData = {}

	for id, info in pairs(GameClientItemPrices) do
		table.insert(itemsData, {
			id = id,
			info = info
		})
	end

	for id, info in pairs(SubTypeItemPrices) do
		if info.buy then
			for subType, itemInfo in pairs(info.buy) do
				table.insert(itemsData, {
					id = id,
					subType = subType,
					info = itemInfo
				})
			end
		end
	end

	local function createWidget(id, subType, info)
		local widget = g_ui.createWidget("ItemPricePanel", pricesWindow.pricesItems)

		widget:setId(id .. "_" .. (subType or "0"))
		widget.itemPanel.name:setText(info.name or "")
		widget.itemPanel.item:setItemId(id)

		if info.clientSubType then
			widget.itemPanel.item:setItemSubType(info.clientSubType)
		end

		widget.lootValue.lootEdit:setText(sessionTrackerOverall.getItemIDPrice(id, subType, false))
		widget.useValue.useEdit:setText(sessionTrackerOverall.getItemIDPrice(id, subType, true))

		widget.lootValue.lootEdit.onTextChange = updateTableValueSell
		widget.useValue.useEdit.onTextChange = updateTableValueBuy
	end

	for i, data in ipairs(itemsData) do
		scheduleEvent(function()
			createWidget(data.id, data.subType, data.info)
		end, updatePricesDelay * i)
	end
end

function sessionTrackerOverall.refresh()
	sessionTrackerOverall.clear()
	sessionTrackerOverall.resetSession()
	sessionTrackerOverall.timerTicks()
	scheduleEvent(updateItemPrices, 10)
end

function sessionTrackerOverall.clear()
	firstSession = true
	sessionTimeSeconds = g_clock.seconds()

	if sessionTimerTicksEvent then
		removeEvent(sessionTimerTicksEvent)
		sessionTimerTicksEvent = nil
	end

	corpseContainers = {}
	possibleLootItems = {}
	recentlyCountedLoot = {}

	sessionTrackerData = {
		internal = {
			loot = {},
			supply = {}
		},
		counter = {
			exp = 0,
			loot = 0,
			supply = 0
		}
	}
end

function sessionTrackerOverall.timerTicks()
	if firstSession then
		if sessionTimerTicksEvent then
			removeEvent(sessionTimerTicksEvent)
		end

		sessionTimerTicksEvent = scheduleEvent(sessionTrackerOverall.timerTicks, 1000)

		return
	end

	if sessionTimerLabel == nil then
		return
	end

	if g_clock.seconds() < sessionTimeSeconds then
		return
	end

	local timePassed = math.ceil(g_clock.seconds() - sessionTimeSeconds)
	local hours = math.floor(timePassed / 3600)
	local minutes = math.floor(timePassed % 3600 / 60)
	local seconds = timePassed % 60

	sessionTimerLabel:setText(string.format("%02d:%02d:%02d", hours, minutes, seconds))
	sessionTrackerOverall.reloadExpStatsUI()
	sessionTrackerOverall.reloadPerHourStatsUI()

	if sessionTimerTicksEvent then
		removeEvent(sessionTimerTicksEvent)
	end

	sessionTimerTicksEvent = scheduleEvent(sessionTrackerOverall.timerTicks, 1000)
end

function toggle()
	if sessionTrackerButton:isOn() then
		sessionTrackerWindow:close()
		sessionTrackerButton:setOn(false)
	else
		sessionTrackerWindow:open()
		sessionTrackerButton:setOn(true)
	end
end

function toggleExpStatistics()
	if sessionTrackerExpWindow:isVisible() then
		sessionTrackerExpWindow:close()
	else
		sessionTrackerExpWindow:open()
	end
end

function toggleLootStatistics()
	if sessionTrackerLootWindow:isVisible() then
		sessionTrackerLootWindow:close()
	else
		sessionTrackerLootWindow:open()
	end
end

function onMiniWindowClose()
	sessionTrackerButton:setOn(false)
end

function onMiniWindowOpen()
	sessionTrackerButton:setOn(true)
end

function toggleItemPrices()
	if pricesWindow:isVisible() then
		pricesWindow:setVisible(false)
	else
		pricesWindow.bottomPanel.searchText:setText("")
		pricesWindow:setVisible(true)
	end
end

function sessionTrackerOverall.translateVocationStringById(id)
	if id == 1 then
		return "Knight"
	elseif id == 11 then
		return "Elite Knight"
	elseif id == 2 then
		return "Paladin"
	elseif id == 12 then
		return "Royal Paladin"
	elseif id == 3 then
		return "Sorcerer"
	elseif id == 13 then
		return "Sorcerer"
	elseif id == 4 then
		return "Druid"
	elseif id == 14 then
		return "Elder Druid"
	else
		return "No vocation"
	end
end

function sessionTrackerOverall.clipboardData()
	local t = {}
	local localPlayer = g_game.getLocalPlayer()

	if not localPlayer then
		return
	end

	table.insert(t, "Session:")
	table.insert(t, "  Time: " .. sessionTimerLabel:getText())
	table.insert(t, "  Player: " .. localPlayer:getName() .. " (" .. sessionTrackerOverall.translateVocationStringById(localPlayer:getVocation()) .. ", level " .. localPlayer:getLevel() .. ")")
	table.insert(t, "Experience Statistics:")
	table.insert(t, "  Exp/h: " .. sessionExpHourLabel:getText())
	table.insert(t, "  Exp Gained: " .. sessionTrackerData.counter.exp)
	table.insert(t, "  Exp to Level: " .. sessionExpToLvlLabel:getText())
	table.insert(t, "  Time to Level: " .. sessionTimeToLvlLabel:getText())
	table.insert(t, "Loot Statistics:")
	table.insert(t, "  Type: " .. (sessionTrackerPrice == trackerPriceType.Default and "Default" or "Market"))
	table.insert(t, "  Loot: " .. sessionLootLabel:getText() .. " gps")
	table.insert(t, "  Supplies: " .. sessionSupplyLabel:getText() .. " gps")

	local profit = sessionTrackerData.counter.loot - sessionTrackerData.counter.supply

	if profit >= 0 then
		table.insert(t, "  Profit: +" .. sessionProfitLabel:getText() .. " gps")
	else
		table.insert(t, "  Profit: -" .. sessionProfitLabel:getText() .. " gps")
	end

	local final = ""

	for i, string in ipairs(t) do
		final = final .. "\n" .. string
	end

	g_window.setClipboardText(final)
end

function sessionTrackerOverall.recalculatePrices()
	if sessionTrackerData == nil or sessionTrackerData.internal == nil or sessionTrackerData.counter == nil then
		return
	end

	sessionTrackerData.counter.loot = 0

	for key, amount in pairs(sessionTrackerData.internal.loot) do
		local id = key
		local subType = nil

		if type(key) == "string" then
			local parsedId, parsedSubType = key:match("(%d+)_(%d+)")
			if parsedId and parsedSubType then
				id = tonumber(parsedId)
				subType = tonumber(parsedSubType)
			else
				id = tonumber(key) or key
			end
		end

		sessionTrackerData.counter.loot = sessionTrackerData.counter.loot + sessionTrackerOverall.getItemIDPrice(id, subType, false) * amount
	end

	sessionTrackerData.counter.supply = 0

	for id, amount in pairs(sessionTrackerData.internal.supply) do
		sessionTrackerData.counter.supply = sessionTrackerData.counter.supply + sessionTrackerOverall.getItemIDPrice(id, nil, true) * amount
	end

	sessionTrackerOverall.reloadLootStatsUI()

	if sessionLootTypeLabel ~= nil then
		sessionLootTypeLabel:setText(sessionTrackerPrice == trackerPriceType.Default and "Default" or "Market")
	end
end

function onSessionTrackerMousePress(widget, mousePos, mouseButton)
	if mouseButton ~= MouseRightButton or sessionTrackerWindow == nil then
		return
	end

	local menu = g_ui.createWidget("PopupMenu")

	menu:setGameMenu(true)

	if sessionTrackerPrice == trackerPriceType.Default then
		menu:addOption(tr("Use market prices"), function()
			sessionTrackerPrice = trackerPriceType.Market
			sessionTrackerOverall.recalculatePrices()
		end)
	else
		menu:addOption(tr("Use default prices"), function()
			sessionTrackerPrice = trackerPriceType.Default
			sessionTrackerOverall.recalculatePrices()
		end)
	end

	menu:addSeparator()
	menu:addOption(tr("Reset all session"), function()
		sessionTrackerOverall.resetSession()
	end)
	menu:addOption(tr("Reset experience"), function()
		sessionTrackerOverall.resetExp()
	end)
	menu:addOption(tr("Reset loot"), function()
		sessionTrackerOverall.resetLoot()
	end)
	menu:addSeparator()
	menu:addOption(tr("Copy to Clipboard"), sessionTrackerOverall.clipboardData)
	menu:display(mousePos)

	return true
end

local function normalizeLootCount(itemId, count)
	count = tonumber(count) or 1

	if count <= 0 then
		count = 1
	end

	return count
end

local function registerPossibleLoot(itemId, count)
	if not itemId then
		return
	end

	count = normalizeLootCount(itemId, count)

	if not possibleLootItems[itemId] then
		possibleLootItems[itemId] = 0
	end

	possibleLootItems[itemId] = possibleLootItems[itemId] + count
end

local function removePossibleLoot(itemId, count)
	if not itemId then
		return 0
	end

	if not possibleLootItems[itemId] or possibleLootItems[itemId] <= 0 then
		return 0
	end

	count = normalizeLootCount(itemId, count)

	local available = possibleLootItems[itemId]
	local removed = math.min(count, available)

	possibleLootItems[itemId] = available - removed

	if possibleLootItems[itemId] <= 0 then
		possibleLootItems[itemId] = nil
	end

	return removed
end

local function consumePossibleLoot(itemId, count)
	local removed = removePossibleLoot(itemId, count)

	if removed <= 0 then
		return false
	end

	sessionTrackerOverall.addLoot(itemId, removed)

	return true
end

local function markRecentlyCountedLoot(itemId, count)
	if not itemId then
		return
	end

	count = normalizeLootCount(itemId, count)

	if not recentlyCountedLoot[itemId] then
		recentlyCountedLoot[itemId] = 0
	end

	recentlyCountedLoot[itemId] = recentlyCountedLoot[itemId] + count

	scheduleEvent(function()
		if not recentlyCountedLoot[itemId] then
			return
		end

		recentlyCountedLoot[itemId] = recentlyCountedLoot[itemId] - count

		if recentlyCountedLoot[itemId] <= 0 then
			recentlyCountedLoot[itemId] = nil
		end
	end, 800)
end

local function consumeRecentlyCountedLoot(itemId, count)
	if not itemId then
		return false
	end

	if not recentlyCountedLoot[itemId] or recentlyCountedLoot[itemId] <= 0 then
		return false
	end

	count = normalizeLootCount(itemId, count)

	local available = recentlyCountedLoot[itemId]
	local removed = math.min(count, available)

	recentlyCountedLoot[itemId] = available - removed

	if recentlyCountedLoot[itemId] <= 0 then
		recentlyCountedLoot[itemId] = nil
	end

	return removed > 0
end

local function isGoldPouchContainer(container)
	if not container then
		return false
	end

	if container.getItemId and container:getItemId() == GOLD_POUCH_ID then
		return true
	end

	local name = container:getName()
	if name and name:lower():find("gold pouch") then
		return true
	end

	return false
end

function onUpdateKillTracker(localPlayer, name, lookType, lookHead, lookBody, lookLegs, lookFeet, addons, corpseSize, items)
	if not items then
		return
	end

	for i = 1, corpseSize do
		local itemData = items[i]

		if itemData then
			local item = itemData[2]

			if item then
				local itemId = item:getId()
				local itemCount = item:getCount()

				registerPossibleLoot(itemId, itemCount)
			end
		end
	end
end

function isCorpseContainer(container)
	if not container then
		return false
	end

	local name = container:getName()
	if not name then
		return false
	end

	name = name:lower()

	return name:find("corpse")
		or name:find("dead")
		or name:find("slain")
		or name:find("remains")
		or name:find("body")
		or name:find("dissolved")
		or name:find("destroyed")
end

function isInsideCorpse(container)
	if not container then
		return false
	end

	if corpseContainers[container:getId()] then
		return true
	end

	if isCorpseContainer(container) then
		corpseContainers[container:getId()] = true
		return true
	end

	return false
end

function onContainerOpen(container, previousContainer)
	if not container then
		return
	end

	if isCorpseContainer(container) then
		corpseContainers[container:getId()] = true
	end
end

local function isPlayerLootDestination(container)
	if not container then
		return false
	end

	if isInsideCorpse(container) then
		return false
	end

	return true
end

function onAddContainerItem(container, slot, item)
	if not item or not container then
		return
	end

	if not isPlayerLootDestination(container) then
		return
	end

	local itemId = item:getId()
	local itemCount = item:getCount()

	if consumeRecentlyCountedLoot(itemId, itemCount) then
		return
	end

	if isGoldPouchContainer(container) then
		if not consumePossibleLoot(itemId, itemCount) then
			sessionTrackerOverall.addLoot(itemId, itemCount)
		end

		return
	end

	consumePossibleLoot(itemId, itemCount)
end

function onUpdateContainerItem(container, slot, newItem, oldItem)
	if not newItem or not oldItem then
		return
	end

	if not container then
		return
	end

	local itemId = newItem:getId()
	local newCount = newItem:getCount()
	local oldCount = oldItem:getCount()

	if newCount <= oldCount then
		return
	end

	local addedAmount = newCount - oldCount

	if consumeRecentlyCountedLoot(itemId, addedAmount) then
		return
	end

	if isGoldPouchContainer(container) then
		if not consumePossibleLoot(itemId, addedAmount) then
			sessionTrackerOverall.addLoot(itemId, addedAmount)
		end

		return
	end

	if isPlayerLootDestination(container) then
		consumePossibleLoot(itemId, addedAmount)
	end
end

function onContainerRemoveItem(container, slot, item)
	if not item or not container then
		return
	end

	if not isInsideCorpse(container) then
		return
	end

	local itemId = item:getId()
	local itemCount = item:getCount()

	itemCount = normalizeLootCount(itemId, itemCount)

	removePossibleLoot(itemId, itemCount)

	sessionTrackerOverall.addLoot(itemId, itemCount)
	markRecentlyCountedLoot(itemId, itemCount)
end

function onUseWithItem(player, itemId, target, subType)
	if not itemId then
		return
	end

	if ignoredSupplyItems[itemId] then
		return
	end

	sessionTrackerOverall.addSupply(itemId, 1)
end