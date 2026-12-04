-- chunkname: @/modules/game_trade/trade.lua

local tradeWindow
local moneyCurrencyId = 3031
local shoppingBagPrice = 20
local shoppingBagSlots = 20
local tradeScheduleUpdateTime = 50
local initialized, selectedAmount, currencyAmount, selectedMethod, selectedEntry, itemsInventoryAmountList, itemsList, blockSelectedAmountCallback, blockSlideChangeCallback, useShoppingBag, ignoreCapacity, selectedSort, blockSortChangeCallback, ignoreEquipped, maintainSelect, selectedCurrency, lastFocusTextEdit
local searchMethodInput = ""
local updateScheduled
local focusTextType = {
	amount = 1,
	search = 2,
	none = 0
}
local methodType = {
	buy = 1,
	sell = 2,
	none = 0
}
local sortType = {
	weight = 2,
	name = 0,
	price = 1
}

function onOpenNpcTrade(items, currency, text)
	itemsList = {}
	for _, block in pairs(items) do
		table.insert(itemsList, {
			id = block[1]:getId(),
			subtype = block[1]:getCountOrSubType(),
			name = block[2],
			weight = block[3],
			buy = block[4],
			sell = block[5]
		})
	end

	selectedCurrency = {
		id = currency,
		text = text
	}

	if updateScheduled ~= nil then
		scheduleEvent(open, tradeScheduleUpdateTime)
	else
		addEvent(open)
	end
end

function onPlayerGoods(money, goods)
	if tradeWindow.showoff:getItem() ~= nil then
		maintainSelect = tradeWindow.showoff:getParent().entry
	end

	itemsInventoryAmountList = {}

	for _, block in pairs(goods) do
		local id = block[1]:getId()
		local countOrSubType = block[2]

		if itemsInventoryAmountList[id] == nil then
			itemsInventoryAmountList[id] = {}
		end

		itemsInventoryAmountList[id] = countOrSubType
	end

	currencyAmount = money

	if tradeWindow ~= nil and tradeWindow:isVisible() then
		if updateScheduled ~= nil then
			removeEvent(updateScheduled)

			updateScheduled = nil
		end

		updateScheduled = scheduleEvent(function()
			if updateScheduled ~= nil then
				removeEvent(updateScheduled)

				updateScheduled = nil
			end

			updateSelectedEntryInfo()
			updateList()
		end, tradeScheduleUpdateTime)
	end
end

function onFreeCapacityChange(localPlayer, freeCapacity, oldFreeCapacity)
	if tradeWindow.showoff:getItem() ~= nil then
		maintainSelect = tradeWindow.showoff:getParent().entry
	end

	if tradeWindow ~= nil and tradeWindow:isVisible() then
		if updateScheduled ~= nil then
			removeEvent(updateScheduled)

			updateScheduled = nil
		end

		updateScheduled = scheduleEvent(function()
			if updateScheduled ~= nil then
				removeEvent(updateScheduled)

				updateScheduled = nil
			end

			updateSelectedEntryInfo()
			updateList()
		end, tradeScheduleUpdateTime)
	end
end

function onInventoryChange(inventory, item, oldItem)
	if tradeWindow.showoff:getItem() ~= nil then
		maintainSelect = tradeWindow.showoff:getParent().entry
	end

	if tradeWindow ~= nil and tradeWindow:isVisible() then
		if updateScheduled ~= nil then
			removeEvent(updateScheduled)

			updateScheduled = nil
		end

		updateScheduled = scheduleEvent(function()
			if updateScheduled ~= nil then
				removeEvent(updateScheduled)

				updateScheduled = nil
			end

			updateSelectedEntryInfo()
			updateList()
		end, tradeScheduleUpdateTime)
	end
end

local function isHideable(identifier)
	return table.contains({
		"sell",
		"buy",
		"currency",
		"currencyLabel",
		"currencyName",
		"ok",
		"showoff",
		"slide",
		"stock",
		"money",
		"priceLabel",
		"price",
		"amountLabel",
		"amount",
		"search",
		"shadow1",
		"erase",
		"list",
		"listScrollBar"
	}, identifier)
end

function onMaximize()
	tradeWindow:getChildById("lockButton"):hide()
	tradeWindow:getChildById("miniwindowScrollBar"):hide()

	for _, child in ipairs(tradeWindow:getChildren()) do
		if isHideable(child:getId()) then
			child:show()
		end
	end
end

function onMinimize()
	for _, child in ipairs(tradeWindow:getChildren()) do
		if isHideable(child:getId()) then
			child:hide()
		end
	end
end

function init()
	connect(g_game, {
		onGameStart = close,
		onOpenNpcTrade = onOpenNpcTrade,
		onCloseNpcTrade = close,
		onPlayerGoods = onPlayerGoods
	})
	connect(LocalPlayer, {
		onFreeCapacityChange = onFreeCapacityChange,
		onInventoryChange = onInventoryChange
	})
	connect(g_ui, {
		onMousePress = onMousePress
	})

	tradeWindow = g_ui.loadUI("trade", modules.game_interface.getRightPanel())

	tradeWindow:setContentMinimumHeight(200)
	tradeWindow:getChildById("lockButton"):hide()
	tradeWindow:getChildById("miniwindowScrollBar"):hide()

	selectedAmount = 0
	currencyAmount = 0
	selectedMethod = methodType.none
	selectedSort = sortType.name
	lastFocusTextEdit = focusTextType.none
	itemsInventoryAmountList = {}
	itemsList = {}

	tradeWindow:setup()

	tradeWindow.currency = {
		item = tradeWindow:getChildById("currency"):getChildById("item"),
		text = tradeWindow:getChildById("currencyName")
	}
	tradeWindow.amount = tradeWindow:getChildById("amount")
	tradeWindow.price = tradeWindow:getChildById("price")
	tradeWindow.showoff = tradeWindow:getChildById("showoff"):getChildById("item")
	tradeWindow.search = tradeWindow:getChildById("search")
	tradeWindow.list = tradeWindow:getChildById("list")
	tradeWindow.sell = tradeWindow:getChildById("sell")
	tradeWindow.buy = tradeWindow:getChildById("buy")
	tradeWindow.ok = tradeWindow:getChildById("ok")
	tradeWindow.money = tradeWindow:getChildById("money")
	tradeWindow.slide = tradeWindow:getChildById("slide")
	tradeWindow.stock = tradeWindow:getChildById("stock")
	tradeWindow.erase = tradeWindow:getChildById("erase")
	tradeWindow.onMinimize = onMinimize
	tradeWindow.onMaximize = onMaximize
	initialized = true
	blockSelectedAmountCallback = false
	blockSlideChangeCallback = false
	useShoppingBag = false
	ignoreCapacity = false
	ignoreEquipped = true
end

function terminate()
	disconnect(g_game, {
		onGameStart = close,
		onOpenNpcTrade = onOpenNpcTrade,
		onCloseNpcTrade = close,
		onPlayerGoods = onPlayerGoods
	})
	disconnect(LocalPlayer, {
		onFreeCapacityChange = onFreeCapacityChange,
		onInventoryChange = onInventoryChange
	})
	disconnect(g_ui, {
		onMousePress = onMousePress
	})
	tradeWindow:destroy()

	selectedEntry = nil
end

function getEntries()
	return itemsList
end

function selectMethod(method)
	if method == methodType.none then
		method = methodType.buy
	end

	if method == selectedMethod then
		return
	end

	selectedMethod = method

	constructList(getEntries())

	if selectedMethod == methodType.buy then
		tradeWindow.sell:setEnabled(true)
		tradeWindow.buy:setEnabled(false)
	elseif selectedMethod == methodType.sell then
		tradeWindow.buy:setEnabled(true)
		tradeWindow.sell:setEnabled(false)
	end
end

local function formatName(str)
    if not str or type(str) ~= "string" then
        return ""
    end
    return (str:gsub("(%a)([%w_']*)", function(first, rest)
        return first:upper() .. rest:lower()
    end))
end


function onMousePress(pos, button)
	if tradeWindow == nil or not tradeWindow:isVisible() then
		return
	end

	local child = tradeWindow:getChildByPos(pos)

	if child == nil then
		lastFocusTextEdit = focusTextType.none

		if modules.game_console.isChatEnabled() then
			modules.game_console.focusChat()
		end
	else
		addEvent(function()
			if lastFocusTextEdit == focusTextType.amount then
				onClickTextEdit(tradeWindow.amount)
			elseif lastFocusTextEdit == focusTextType.search then
				onClickTextEdit(tradeWindow.search)
			end
		end)
	end
end

function open()
	if not g_game.isOnline() then
		return
	end

	searchMethodInput = ""

	removeEntrySelect()
	tradeWindow:open()
	tradeWindow:raise()
	tradeWindow:focus()
	tradeWindow:maximize()
	tradeWindow:setHeight(350)

	selectedEntry = nil

	selectMethod(methodType.buy)
	tradeWindow.ok:setEnabled(false)
	tradeWindow.amount:setEnabled(false)
	tradeWindow.slide:setMaximum(1)
	tradeWindow.slide:setEnabled(false)

	useShoppingBag = g_settings.getBoolean("useShoppingBag")
	ignoreCapacity = g_settings.getBoolean("ignoreCapacity")
	ignoreEquipped = g_settings.getBoolean("ignoreEquipped")

	tradeWindow.currency.item:setItemId(selectedCurrency.id)
	tradeWindow.currency.item:setItemCount(100)
	tradeWindow.currency.item:setShowCount(false)
	tradeWindow.currency.text:setText(formatName(selectedCurrency.text or ""))

	if selectedCurrency.id == moneyCurrencyId then
		tradeWindow.stock:setText("Money:")
	else
		tradeWindow.stock:setText("Stock:")
	end

	tradeWindow.search.ignoreCallback = true

	tradeWindow.search:setText(searchMethodInput)

	tradeWindow.search.ignoreCallback = false

	constructList(getEntries())
end

function close()
	tradeWindow:close()

	selectedEntry = nil
	selectedAmount = 0
	currencyAmount = 0
	selectedMethod = methodType.none
	selectedSort = sortType.name
	lastFocusTextEdit = focusTextType.none
	itemsInventoryAmountList = {}
	itemsList = {}
	blockSelectedAmountCallback = false
	blockSlideChangeCallback = false
	tradeWindow.showoff:getParent().entry = nil
	maintainSelect = nil

	if modules.game_console.isChatEnabled() then
		modules.game_console.focusChat()
	end
end

local function isOnlyNumbers(input)
	local valid = {
		"0",
		"1",
		"2",
		"3",
		"4",
		"5",
		"6",
		"7",
		"8",
		"9"
	}

	for i = #input, 1, -1 do
		local char = input:sub(i, i)

		if i == 1 and char == "0" then
			return false
		end

		if not table.contains(valid, char) then
			return false
		end
	end

	return true
end

function onChangeAmount(widget)
	if not tradeWindow then
		return
	end

	if widget:getText() == nil or widget:getText() == "" then
		return true
	end

	if blockSelectedAmountCallback then
		return true
	end

	if selectedAmount == nil then
		selectedAmount = 1
	end

	if not isOnlyNumbers(widget:getText()) then
		blockSelectedAmountCallback = true

		widget:setText(selectedAmount)
		tradeWindow.slide:setValue(selectedAmount)

		blockSelectedAmountCallback = false

		updateSelectedEntryInfo()

		return true
	end

	blockSelectedAmountCallback = true

	local maxAmount = 100
	local item

	for _, child in ipairs(tradeWindow.list:getChildren()) do
		if child.selected then
			item = child.entry

			break
		end
	end

	if item == nil then
		return
	end

	local thingType = g_things.getThingType(item.id, ThingCategoryItem)

	if thingType ~= nil and thingType:isStackable() then
		maxAmount = 2000
	end

	if maxAmount > 0 then
		selectedAmount = math.min(maxAmount, tonumber(widget:getText()))
	else
		selectedAmount = tonumber(widget:getText())
	end

	widget:setText(selectedAmount)
	tradeWindow.slide:setValue(selectedAmount)

	blockSelectedAmountCallback = false

	updateSelectedEntryInfo()

	return true
end

function onClickTextEdit(widget)
	if widget:getId() == "search" then
		lastFocusTextEdit = focusTextType.search
	elseif widget:getId() == "amount" then
		lastFocusTextEdit = focusTextType.amount
	end

	local parent = widget:getParent()
	local child = widget

	while parent ~= nil do
		parent:focusChild(child, 1)

		child = parent
		parent = parent:getParent()
	end
end

function onClickMethod(name)
	maintainSelect = nil

	removeEntrySelect()

	if name == "buy" then
		selectMethod(methodType.buy)
	elseif name == "sell" then
		selectMethod(methodType.sell)
	end

	tradeWindow.ok:setEnabled(false)
	tradeWindow.amount:setEnabled(false)
end

function onSearch(widget)
	searchMethodInput = widget:getText()

	constructList(getEntries())

	return true
end

function onSearchTextChange(widget)
	if widget.ignoreCallback then
		return
	end

	maintainSelect = nil

	removeEntrySelect()
	onSearch(widget)
end

function onEraseSearch()
	local search = tradeWindow.search:getText()

	tradeWindow.search:setText("")

	if search ~= "" then
		onSearch(tradeWindow.search)

		maintainSelect = nil
	end

	return true
end

local function formatNumber(integer)
	local numbers = tostring(integer)

	if #numbers <= 3 then
		return numbers
	end

	local j = 0
	local text = ""

	for i = #numbers, 1, -1 do
		j = j + 1
		text = numbers:sub(i, i) .. text

		if j == 3 and i ~= 1 then
			text = "." .. text
			j = 0
		end
	end

	return text
end

local function formatOz(integer)
	integer = math.floor(integer / 10) * 10

	local decimals = ""
	local wholes = math.floor(integer / 100)
	local numbers = integer ~= 0 and tostring(integer) or "0"

	if #numbers >= 2 then
		decimals = numbers:sub(#numbers - 1, #numbers - 1) .. numbers:sub(#numbers, #numbers)
	elseif #numbers == 1 then
		decimals = 0 .. numbers:sub(#numbers, #numbers)
	end

	return wholes .. "." .. decimals
end

local function getItemAmount(item, subtype)
	local amount = 0

	if itemsInventoryAmountList[item] ~= nil then
		amount = itemsInventoryAmountList[item]
	end

	if not ignoreEquipped then
		for i = 1, 10 do
			local slot = g_game.getLocalPlayer():getInventoryItem(i)

			if slot ~= nil and slot:getId() == item then
				amount = amount - slot:getCount()
			end
		end
	end

	return math.max(0, amount)
end

local function mergeEntryIntoWidget(entry, content)
	content.entry = entry
	content.selected = false

	content.name:setText(entry.name)

	if selectedMethod == methodType.buy then
		content.info:setText("Price " .. formatNumber(entry.buy) .. ", " .. formatOz(entry.weight) .. " oz")
	elseif selectedMethod == methodType.sell then
		content.info:setText("Price " .. formatNumber(entry.sell) .. ", " .. formatOz(entry.weight) .. " oz")
	end

	content.item:setItemId(entry.id)
	content.item:setItemSubType(entry.subtype)

	function content.onClick()
		maintainSelect = nil

		onClickItemEntry(content)
	end

	local buyPrice = entry.buy

	if useShoppingBag and selectedCurrency.id == moneyCurrencyId then
		buyPrice = buyPrice + shoppingBagPrice
	end

	if selectedMethod == methodType.buy and buyPrice > currencyAmount or selectedMethod == methodType.sell and getItemAmount(entry.id, entry.subtype) == 0 or selectedMethod == methodType.buy and not ignoreCapacity and g_game.getLocalPlayer():getFreeCapacity() * 100 < entry.weight then
		content.name:setColor("#868686")
		content.info:setColor("#868686")
	else
		content.name:setColor("#dfdfdf")
		content.info:setColor("#dfdfdf")
	end

	if maintainSelect ~= nil then
		if maintainSelect.id == entry.id and maintainSelect.subtype == entry.subtype and maintainSelect.name == entry.name and maintainSelect.buy == entry.buy and maintainSelect.sell == entry.sell and maintainSelect.weight == entry.weight then
			content:setBackgroundColor("#6B6B6B")

			content.selected = true

			updateSelectedEntryInfo()
		else
			content:setBackgroundColor("alpha")
		end
	else
		content:setBackgroundColor("alpha")
	end
end

function constructList(list)
	local contents = {}

	for _, entry in ipairs(list) do
		if searchMethodInput == "" or string.find(entry.name:lower(), searchMethodInput:lower()) ~= nil then
			table.insert(contents, entry)
		end
	end

	tradeWindow.list:destroyChildren()

	local availableEntries = {}
	local unavailableEntries = {}

	for _, entry in ipairs(contents) do
		if selectedMethod == methodType.buy and entry.buy > 0 then
			local cost = entry.buy

			if useShoppingBag and selectedCurrency.id == moneyCurrencyId then
				cost = cost + shoppingBagPrice
			end

			if cost <= currencyAmount and (ignoreCapacity or g_game.getLocalPlayer():getFreeCapacity() * 100 >= entry.weight) then
				table.insert(availableEntries, entry)
			else
				table.insert(unavailableEntries, entry)
			end
		elseif selectedMethod == methodType.sell and entry.sell > 0 then
			if getItemAmount(entry.id, entry.subtype) > 0 then
				table.insert(availableEntries, entry)
			else
				table.insert(unavailableEntries, entry)
			end
		end
	end

	local function sortFunc(a, b)
		if selectedSort == sortType.name then
			return a.name < b.name
		elseif selectedSort == sortType.weight then
			return a.weight < b.weight
		elseif selectedSort == sortType.price then
			if selectedMethod == methodType.buy then
				return a.buy < b.buy
			elseif selectedMethod == methodType.sell then
				return a.sell < b.sell
			end
		end

		return a.name < b.name
	end

	table.sort(unavailableEntries, sortFunc)
	table.sort(availableEntries, sortFunc)

	local entries = {}

	for _, entry in ipairs(availableEntries) do
		table.insert(entries, entry)
	end

	for _, entry in ipairs(unavailableEntries) do
		table.insert(entries, entry)
	end

	local redirectTo

	for index, entry in ipairs(entries) do
		local content = g_ui.createWidget("TradeItemEntry", tradeWindow.list)

		content:setId("entry_" .. index)

		content.item = content:getChildById("showoff"):getChildById("item")
		content.name = content:getChildById("name")
		content.info = content:getChildById("info")

		mergeEntryIntoWidget(entry, content)

		if maintainSelect ~= nil and maintainSelect.id == entry.id and maintainSelect.subtype == entry.subtype then
			redirectTo = "entry_" .. index
		end
	end

	if redirectTo ~= nil then
		local entry = tradeWindow.list:getChildById(redirectTo)

		if entry then
			tradeWindow.list:ensureChildVisible(entry)
		end
	end

	tradeWindow.money:setText(formatNumber(currencyAmount))
end

function updateList()
	if not tradeWindow then
		return
	end

	local list = getEntries()

	for index, child in ipairs(tradeWindow.list:getChildren()) do
		local itemName = child:getChildById("name"):getText()
		local itemId = child:getChildById("showoff"):getChildById("item"):getItemId()
		local itemSubType = child:getChildById("showoff"):getChildById("item"):getItemSubType()

		for _, entry in ipairs(list) do
			if entry.id == itemId and entry.subtype == itemSubType then
				local name = child:getChildById("name")
				local info = child:getChildById("info")
				local buyPrice = entry.buy

				if useShoppingBag and selectedCurrency.id == moneyCurrencyId then
					buyPrice = buyPrice + shoppingBagPrice
				end

				if selectedMethod == methodType.buy and buyPrice > currencyAmount or selectedMethod == methodType.sell and getItemAmount(entry.id, entry.subtype) == 0 or selectedMethod == methodType.buy and not ignoreCapacity and g_game.getLocalPlayer():getFreeCapacity() * 100 < entry.weight then
					name:setColor("#868686")
					info:setColor("#868686")
				else
					name:setColor("#dfdfdf")
					info:setColor("#dfdfdf")
				end

				if maintainSelect ~= nil then
					if maintainSelect.id == entry.id and maintainSelect.subtype == entry.subtype and maintainSelect.name == entry.name and maintainSelect.buy == entry.buy and maintainSelect.sell == entry.sell and maintainSelect.weight == entry.weight then
						child:setBackgroundColor("#6B6B6B")

						child.selected = true

						updateSelectedEntryInfo()
					else
						child:setBackgroundColor("alpha")
					end
				else
					child:setBackgroundColor("alpha")
				end
			end
		end
	end

	tradeWindow.money:setText(formatNumber(currencyAmount))
end

function removeEntrySelect()
	for _, child in ipairs(tradeWindow.list:getChildren()) do
		if child.selected then
			child.selected = false

			child:setBackgroundColor("alpha")
		end
	end

	selectedEntry = nil

	tradeWindow.amount:setText("0")
	tradeWindow.showoff:setItem(nil)
	tradeWindow.price:setText("0")
	tradeWindow.ok:setEnabled(false)
	tradeWindow.amount:setEnabled(false)
	tradeWindow.slide:setMaximum(1)
	tradeWindow.slide:setEnabled(false)

	tradeWindow.showoff:getParent().entry = nil
end

function updateSelectedEntryInfo()
	if not tradeWindow then
		return
	end

	selectedEntry = nil

	for _, child in ipairs(tradeWindow.list:getChildren()) do
		if child.selected then
			selectedEntry = child.entry

			break
		end
	end

	if selectedEntry == nil then
		return
	end

	tradeWindow.money:setText(formatNumber(currencyAmount))

	blockSelectedAmountCallback = true

	tradeWindow.amount:setText(selectedAmount)

	blockSelectedAmountCallback = false

	tradeWindow.slide:setValue(selectedAmount)
	tradeWindow.showoff:setItemId(selectedEntry.id)
	tradeWindow.showoff:setItemSubType(selectedEntry.subtype)

	tradeWindow.showoff:getParent().entry = selectedEntry

	if tradeWindow.showoff:getItem() ~= nil then
		tradeWindow.showoff:setTooltip(tradeWindow.showoff:getItem():getName())
	else
		tradeWindow.showoff:setTooltip("")
	end

	local cost = 0
	local thingType

	if selectedMethod == methodType.buy then
		cost = selectedEntry.buy * selectedAmount
	elseif selectedMethod == methodType.sell then
		cost = selectedEntry.sell * selectedAmount
	end

	if useShoppingBag and selectedCurrency.id == moneyCurrencyId then
		thingType = g_things.getThingType(selectedEntry.id, ThingCategoryItem)

		if thingType ~= nil then
			if thingType:isStackable() then
				cost = cost + math.ceil(math.ceil(selectedAmount / 100) / shoppingBagSlots) * shoppingBagPrice
			else
				cost = cost + math.ceil(selectedAmount / shoppingBagSlots) * shoppingBagPrice
			end
		else
			cost = cost + math.ceil(selectedAmount / shoppingBagSlots) * shoppingBagPrice
		end
	end

	tradeWindow.price:setText(formatNumber(cost))

	if selectedMethod == methodType.buy then
		if cost <= currencyAmount then
			tradeWindow.ok:setEnabled(true)
			tradeWindow.amount:setEnabled(true)
			tradeWindow.slide:setEnabled(true)
		else
			tradeWindow.ok:setEnabled(false)
			tradeWindow.amount:setEnabled(false)
			tradeWindow.slide:setEnabled(false)
		end
	elseif selectedMethod == methodType.sell then
		if getItemAmount(selectedEntry.id, selectedEntry.subtype) > 0 then
			tradeWindow.ok:setEnabled(true)
			tradeWindow.amount:setEnabled(true)
			tradeWindow.slide:setEnabled(true)
		else
			tradeWindow.ok:setEnabled(false)
			tradeWindow.amount:setEnabled(false)
			tradeWindow.slide:setEnabled(false)
		end
	end

	if selectedMethod == methodType.buy and not ignoreCapacity and g_game.getLocalPlayer():getFreeCapacity() * 100 < selectedEntry.weight * selectedAmount then
		tradeWindow.ok:setEnabled(false)
		tradeWindow.amount:setEnabled(false)
		tradeWindow.slide:setEnabled(false)
	end

	if selectedMethod == methodType.buy then
		if cost <= currencyAmount then
			local function calculateMaximumAmount(price, balance, stackable)
				local totalObjects = 0
				local objectsAmount = 0
				local totalPrice = price + shoppingBagPrice
				local shoppingBagPrice = 20

				while totalPrice <= balance do
					totalObjects = totalObjects + 1
					objectsAmount = objectsAmount + 1
					totalPrice = totalPrice + price

					if objectsAmount == shoppingBagSlots * (stackable and 100 or 1) then
						totalPrice = totalPrice + shoppingBagPrice
						objectsAmount = 0
					end
				end

				return totalObjects
			end

			local cost = selectedEntry.buy
			local max = math.floor(currencyAmount / selectedEntry.buy)

			if useShoppingBag and selectedCurrency.id == moneyCurrencyId then
				thingType = g_things.getThingType(selectedEntry.id, ThingCategoryItem)

				if thingType ~= nil then
					max = calculateMaximumAmount(selectedEntry.buy, currencyAmount, thingType:isStackable())
				else
					max = calculateMaximumAmount(selectedEntry.buy, currencyAmount, false)
				end
			end

			if not ignoreCapacity then
				max = math.min(max, math.floor(g_game.getLocalPlayer():getFreeCapacity() * 100 / selectedEntry.weight))
			end

			local maxAmount = 100

			if thingType and thingType:isStackable() then
				maxAmount = 2000
			end

			tradeWindow.slide:setMaximum(math.min(maxAmount, max))
		else
			tradeWindow.slide:setMaximum(1)
		end
	elseif selectedMethod == methodType.sell then
		if getItemAmount(selectedEntry.id, selectedEntry.subtype) > 0 then
			tradeWindow.slide:setMaximum(getItemAmount(selectedEntry.id, selectedEntry.subtype))
		else
			tradeWindow.slide:setMaximum(1)
		end
	end
end

function onClickItemEntry(content)
	if not initialized then
		return
	end

	selectedAmount = 1

	removeEntrySelect()

	content.selected = true

	updateSelectedEntryInfo()
	content:setBackgroundColor("#6B6B6B")
	addEvent(function()
		if lastFocusTextEdit == focusTextType.amount then
			onClickTextEdit(tradeWindow.amount)
		elseif lastFocusTextEdit == focusTextType.search then
			onClickTextEdit(tradeWindow.search)
		end
	end)
end

function onSlideAmountChange(value)
	if blockSlideChangeCallback then
		return
	end

	blockSlideChangeCallback = true

	tradeWindow.amount:setText(tostring(value))

	if lastFocusTextEdit == focusTextType.amount then
		onClickTextEdit(tradeWindow.amount)
		tradeWindow.amount:setCursorPos(#tradeWindow.amount:getText())
	end

	blockSlideChangeCallback = false
end

function onLookEntry(entry)
	g_game.inspectNpcTrade(Item.create(entry.id, entry.subtype))
end

function updateSortType(sort, menu)
	if selectedSort == sort then
		return
	end

	selectedSort = sort
	maintainSelect = nil

	if menu ~= nil then
		for _, child in ipairs(menu:getChildren()) do
			if child:getText() == "Sort by name" then
				child:setChecked(sort == sortType.name)
			elseif child:getText() == "Sort by price" then
				child:setChecked(sort == sortType.price)
			elseif child:getText() == "Sort by weight" then
				child:setChecked(sort == sortType.name)
			end
		end
	end

	removeEntrySelect()
	constructList(getEntries())
end

function getWidgetEntry(widget)
	local entry = widget
	local parent = widget:getParent()

	while parent ~= nil do
		if entry.entry ~= nil then
			return entry.entry
		end

		entry = parent
		parent = entry:getParent()
	end

	return nil
end

function onSellAll()
	g_game.sellItem(Item.create(0), 255, not ignoreEquipped)
end

function onOpenMenu(widget, mousePos, mouseButton)
	if tradeWindow == nil then
		return
	end

	if widget:getId() == "menuButton" then
		mouseButton = MouseRightButton
	end

	if mouseButton == MouseLeftButton and g_keyboard.isShiftPressed() then
		local entry = getWidgetEntry(widget)

		if entry ~= nil then
			onLookEntry(entry)

			return
		end
	end

	if mouseButton ~= MouseRightButton then
		return
	end

	blockSortChangeCallback = false

	local menu = g_ui.createWidget("PopupMenu")

	menu:setGameMenu(true)
	menu:setWidth(180)

	local entry = getWidgetEntry(widget)

	if entry ~= nil then
		menu:addOption(tr("Look"), function()
			onLookEntry(entry)
		end)

		if selectedMethod == methodType.sell then
			menu:addOption(tr("Sell All"), function()
				onSellAll()
			end)
		end

		menu:addSeparator()
	elseif selectedMethod == methodType.sell then
		menu:addOption(tr("Sell All"), function()
			onSellAll()
		end)
		menu:addSeparator()
	end

	menu:addCheckBoxOption(tr("Sort by name"), function()
		if blockSortChangeCallback then
			return
		end

		blockSortChangeCallback = true

		updateSortType(sortType.name, menu)

		blockSortChangeCallback = false
	end, selectedSort == sortType.name)
	menu:addCheckBoxOption(tr("Sort by price"), function()
		if blockSortChangeCallback then
			return
		end

		blockSortChangeCallback = true

		updateSortType(sortType.price, menu)

		blockSortChangeCallback = false
	end, selectedSort == sortType.price)
	menu:addCheckBoxOption(tr("Sort by weight"), function()
		if blockSortChangeCallback then
			return
		end

		blockSortChangeCallback = true

		updateSortType(sortType.weight, menu)

		blockSortChangeCallback = false
	end, selectedSort == sortType.weight)
	menu:addSeparator()

	if selectedMethod == methodType.buy then
		menu:addCheckBoxOption(tr("Buy in shoppings bags"), function()
			useShoppingBag = not useShoppingBag

			g_settings.set("useShoppingBag", useShoppingBag)
			constructList(getEntries())
			removeEntrySelect()
		end, useShoppingBag)
		menu:addCheckBoxOption(tr("Ignore Capacity"), function()
			ignoreCapacity = not ignoreCapacity

			g_settings.set("ignoreCapacity", ignoreCapacity)
			removeEntrySelect()
			constructList(getEntries())
		end, ignoreCapacity)
	else
		menu:addCheckBoxOption(tr("Ignore Equipped"), function()
			ignoreEquipped = not ignoreEquipped

			g_settings.set("ignoreEquipped", ignoreEquipped)
			constructList(getEntries())
		end, not ignoreEquipped)
	end

	menu:display(mousePos)

	return true
end

function onClickOk()
	if tradeWindow.showoff:getItem() == nil then
		return
	end

	if selectedMethod == methodType.buy then
		g_game.buyItem(tradeWindow.showoff:getItem(), selectedAmount, ignoreCapacity, useShoppingBag)
	elseif selectedMethod == methodType.sell then
		g_game.sellItem(tradeWindow.showoff:getItem(), selectedAmount, not ignoreEquipped)
	end
end
