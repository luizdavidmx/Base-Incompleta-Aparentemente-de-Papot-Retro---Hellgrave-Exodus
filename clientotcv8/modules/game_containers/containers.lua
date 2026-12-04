local gameStart = 0

local applyPending = nil
local applyTries = 0
local applyEvent = nil

local function __containersCharDir()
  local p = g_game.getLocalPlayer()
  if not p then
    return nil
  end

  local name = p:getName()
  if not name or #name == 0 then
    return nil
  end

  local charKey = name:gsub("[^%w ]", "_")
  local base = "/characterdata/" .. charKey
  if not g_resources.fileExists("/characterdata") then
    g_resources.makeDir("/characterdata")
  end
  if not g_resources.fileExists(base) then
    g_resources.makeDir(base)
  end

  return base
end

local function __containersFile()
  local base = __containersCharDir()
  return base and (base .. "/opened_containers.json") or nil
end

local function __isMiniWindow(w)
  return w and w.getClassName and w:getClassName() == "UIMiniWindow"
end

local function sortedContainersWithWindow()
  local list = {}
  for _, container in pairs(g_game.getContainers()) do
    if container.window then
      table.insert(list, container)
    end
  end
  table.sort(list, function(a, b) return a:getId() < b:getId() end)
  return list
end

local function saveOpenedContainers()
  local file = __containersFile()
  if not file then
    return
  end

  local data = { containers = {} }
  local titleCount = {}

  for _, container in ipairs(sortedContainersWithWindow()) do
    local window = container.window
    local parent = window:getParent()
    local title = window:getText()

    if parent and title and #title > 0 then
      titleCount[title] = (titleCount[title] or 0) + 1
      local key = title .. "#" .. titleCount[title]

      local index, kids = 1, parent:getChildren() or {}
      for k = 1, #kids do
        local c = kids[k]
        if c == window then
          break
        end
        if __isMiniWindow(c) then
          index = index + 1
        end
      end

      data.containers[key] = { parentId = parent:getId(), index = index, height = window:getHeight() }
    end
  end

  local ok, out = pcall(function() return json.encode(data, 2) end)
  if ok then
    g_resources.writeFileContents(file, out)
  end
end

local function stopApplyingContainers()
  applyPending = nil
  applyTries = 0
  if applyEvent then
    removeEvent(applyEvent)
    applyEvent = nil
  end
end

local function finishApplyingContainers()
  applyPending = nil
end

local function countKeys(t)
  local n = 0
  for _ in pairs(t) do
    n = n + 1
  end
  return n
end

local function applyContainersStep()
  applyEvent = nil
  applyTries = applyTries + 1

  if not applyPending or not g_game.isOnline() then
    finishApplyingContainers()
    return
  end

  local list = sortedContainersWithWindow()
  local expected = countKeys(applyPending)

  if #list < expected and applyTries < 20 then
    applyEvent = scheduleEvent(applyContainersStep, 250)
    return
  end

  local titleCount = {}
  local matched = {}
  for _, container in ipairs(list) do
    local window = container.window
    local title = window:getText()

    titleCount[title] = (titleCount[title] or 0) + 1
    local key = title .. "#" .. titleCount[title]
    local cfg = applyPending[key]

    if cfg then
      table.insert(matched, { window = window, cfg = cfg })
    end
  end

  table.sort(matched, function(a, b) return (tonumber(a.cfg.index) or 1) < (tonumber(b.cfg.index) or 1) end)

  for _, entry in ipairs(matched) do
    local window = entry.window
    local cfg = entry.cfg
    local parent = rootWidget and rootWidget:recursiveGetChildById(cfg.parentId)
    if parent then
      local idx = math.max(1, tonumber(cfg.index) or 1)
      if window:getParent() ~= parent then
        local old = window:getParent()
        if old then
          old:removeChild(window)
        end
        parent:insertChild(idx, window)
      else
        parent:moveChildToIndex(window, idx)
      end

      if parent.fitAll then
        parent:fitAll()
      end
      if cfg.height then
        window:setHeight(tonumber(cfg.height))
      end
    end
  end

  finishApplyingContainers()
end

local function applyOpenedContainers()
  stopApplyingContainers()

  local file = __containersFile()
  if not file or not g_resources.fileExists(file) then
    finishApplyingContainers()
    return
  end

  local ok, data = pcall(function() return json.decode(g_resources.readFileContents(file)) end)
  if not ok or type(data) ~= "table" or type(data.containers) ~= "table" then
    finishApplyingContainers()
    return
  end

  if next(data.containers) == nil then
    finishApplyingContainers()
    return
  end

  applyPending = data.containers
  applyTries = 0
  applyEvent = scheduleEvent(applyContainersStep, 300)
end

function init()
  connect(Container, { onOpen = onContainerOpen,
                       onClose = onContainerClose,
                       onSizeChange = onContainerChangeSize,
                       onUpdateItem = onContainerUpdateItem,
                       onUpdate = onContainersUpdate })
  connect(g_game, {
    onGameStart = markStart,
    onGameEnd = clean
  })
  connect(g_app, { onClose = saveOpenedContainers })
  g_ui.importStyle('containers')
  reloadContainers()
end

function terminate()
  disconnect(Container, { onOpen = onContainerOpen,
                          onClose = onContainerClose,
                          onSizeChange = onContainerChangeSize,
                          onUpdateItem = onContainerUpdateItem,
                          onUpdate = onContainersUpdate })
  disconnect(g_game, {
    onGameStart = markStart,
    onGameEnd = clean
  })
  disconnect(g_app, { onClose = saveOpenedContainers })
  stopApplyingContainers()
end

function onContainersUpdate(container)
	if not container.window then return end

	refreshContainerItems(container)
end

function reloadContainers()
  clean()
  for _,container in pairs(g_game.getContainers()) do
    onContainerOpen(container)
  end
end

function clean()
  saveOpenedContainers()
  stopApplyingContainers()
  for containerid,container in pairs(g_game.getContainers()) do
    destroy(container)
  end
end

function markStart()
  gameStart = g_clock.millis()
  applyOpenedContainers()
end

function destroy(container)
	if container.window then
		local parent = container.window:getParent()

		if parent ~= nil then
			parent:removeWidgetFromScheduler(container.window)
		end

		container.window:destroy()

		container.window = nil
		container.itemsPanel = nil
	end
end

function refreshContainerItems(container)
	for slot = 0, container:getCapacity() - 1 do
	  local itemWidget = container.itemsPanel:getChildById('item' .. slot)
	  local item = container:getItem(slot)
	  itemWidget:setItem(item)
	  g_game.updateRarityFrames(itemWidget, item and item:getRarityId() or 0)
	end
  
	if container:hasPages() then
	  refreshContainerPages(container)
	end
  end

function toggleContainerPages(containerWindow, hasPages)
  if hasPages == containerWindow.pagePanel:isOn() then
    return
  end
  containerWindow.pagePanel:setOn(hasPages)
  if hasPages then
    containerWindow.miniwindowScrollBar:setMarginTop(containerWindow.miniwindowScrollBar:getMarginTop() + containerWindow.pagePanel:getHeight())
    containerWindow.contentsPanel:setMarginTop(containerWindow.contentsPanel:getMarginTop() + containerWindow.pagePanel:getHeight())  
  else  
    containerWindow.miniwindowScrollBar:setMarginTop(containerWindow.miniwindowScrollBar:getMarginTop() - containerWindow.pagePanel:getHeight())
    containerWindow.contentsPanel:setMarginTop(containerWindow.contentsPanel:getMarginTop() - containerWindow.pagePanel:getHeight())
  end
end

function refreshContainerPages(container)
  local currentPage = 1 + math.floor(container:getFirstIndex() / container:getCapacity())
  local pages = 1 + math.floor(math.max(0, (container:getSize() - 1)) / container:getCapacity())
  container.window:recursiveGetChildById('pageLabel'):setText(string.format('Page %i of %i', currentPage, pages))

  local prevPageButton = container.window:recursiveGetChildById('prevPageButton')
  if currentPage == 1 then
    prevPageButton:setEnabled(false)
  else
    prevPageButton:setEnabled(true)
    prevPageButton.onClick = function() g_game.seekInContainer(container:getId(), container:getFirstIndex() - container:getCapacity()) end
  end

  local nextPageButton = container.window:recursiveGetChildById('nextPageButton')
  if currentPage >= pages then
    nextPageButton:setEnabled(false)
  else
    nextPageButton:setEnabled(true)
    nextPageButton.onClick = function() g_game.seekInContainer(container:getId(), container:getFirstIndex() + container:getCapacity()) end
  end
  
  local pagePanel = container.window:recursiveGetChildById('pagePanel')
  if pagePanel then
    pagePanel.onMouseWheel = function(widget, mousePos, mouseWheel)
      if pages == 1 then return end
      if mouseWheel == MouseWheelUp then
        return prevPageButton.onClick()
      else
        return nextPageButton.onClick()
      end
    end
  end
end

function onContainerOpen(container, previousContainer)
  local containerWindow
  if previousContainer then
    containerWindow = previousContainer.window
    previousContainer.window = nil
    previousContainer.itemsPanel = nil
  else
    containerWindow = g_ui.createWidget('ContainerWindow', modules.game_interface.getContainerPanel())
		containerWindow.containerWindow = true

		containerWindow:hide()
    containerWindow:setBorderWidth(2)
    containerWindow:setBorderColor("#FFFFFF")
    scheduleEvent(function() 
      if containerWindow then
        containerWindow:setBorderWidth(0)
      end
    end, 300)
  end
  
  containerWindow:setId('container' .. container:getId())
  if gameStart + 1000 < g_clock.millis() then
    containerWindow:clearSettings()
  end

	local containerPanel = containerWindow:getChildById("contentsPanel")
	local containerItemWidget = containerWindow:getChildById("containerItemWidget")

	function containerWindow.onClose()
		g_game.close(container)
		containerWindow:hide()
	end

	function containerWindow.onDrop(container, widget, mousePos)
		if containerPanel:getChildByPos(mousePos) then
			return false
		end

		local child = containerPanel:getChildByIndex(-1)

		if child then
			child:onDrop(widget, mousePos, true)
		end
	end

	function containerWindow.onMouseRelease(widget, mousePos, mouseButton)
		if mouseButton == MouseButton4 then
			if container:hasParent() then
				return g_game.openParent(container)
			end
		elseif mouseButton == MouseButton5 then
			for i, item in ipairs(container:getItems()) do
				if item:isContainer() then
					return g_game.open(item, container)
				end
			end
		end
	end

	local scrollbar = containerWindow:getChildById("miniwindowScrollBar")

	scrollbar:mergeStyle({
		["$!on"] = {}
	})

	local upButton = containerWindow:getChildById("upButton")

	function upButton.onClick()
		g_game.openParent(container)
	end
  upButton:setVisible(container:hasParent())

  local name = container:getName()
  name = name:sub(1,1):upper() .. name:sub(2)

  containerWindow:setText(name)

  containerItemWidget:setItem(container:getContainerItem())

  containerPanel:destroyChildren()
  for slot=0,container:getCapacity()-1 do
    local itemWidget = g_ui.createWidget('ContainerItem', containerPanel)
    local item = container:getItem(slot)
    itemWidget:setId('item' .. slot)
    itemWidget:setItem(item)
    itemWidget:setMargin(0)
    itemWidget.position = container:getSlotPosition(slot)
    g_game.updateRarityFrames(itemWidget, item and item:getRarityId() or 0)

    if not container:isUnlocked() then
      itemWidget:setBorderColor('red')
    end
  end

  container.window = containerWindow
  container.itemsPanel = containerPanel

  toggleContainerPages(containerWindow, container:hasPages())
  refreshContainerPages(container)

  local layout = containerPanel:getLayout()
  local cellSize = layout:getCellSize()
	containerWindow:setContentMinimumHeight(cellSize.height)
	containerWindow:setContentMaximumHeight((cellSize.height + layout:getCellSpacing()) * layout:getNumLines() + containerPanel:getPaddingTop() + containerPanel:getPaddingBottom())
	-- containerWindow:setOriginHeight(containerWindow:getMinimumHeight())

	if container:hasPages() then
		local height = containerWindow.miniwindowScrollBar:getMarginTop() + containerWindow.pagePanel:getHeight() + 23

		if height > containerWindow:getHeight() then
			containerWindow:setHeight(height)
		end
	end
  if not previousContainer then
		containerWindow:show()
    local filledLines = math.max(math.ceil(container:getItemsCount() / layout:getNumColumns()), 1)
		containerWindow:setContentHeight(filledLines * cellSize.height + filledLines * 3)
  end

  containerWindow:setup()
	if containerWindow:getParent() and containerWindow:getParent():isExplicitlyVisible() then
		containerWindow:getParent():saveChildren()
	end
end


function onContainerClose(container)
	if container.window then
		container.window:saveParentIndex(nil, nil)
	end

	local parentToReload

	if container.window and container.window:getParent() and container.window:getParent():getClassName() == "UIMiniWindowContainer" then
		parentToReload = container.window:getParent()
	end

	destroy(container)

	if parentToReload then
		parentToReload:reloadChildReorderMargin()
	end
end

function onContainerChangeSize(container, size)
	if not container.window then
		return
	end

	refreshContainerItems(container)
end

function onContainerUpdateItem(container, slot, item, oldItem)
  if not container.window then return end
  local itemWidget = container.itemsPanel:getChildById('item' .. slot)
  itemWidget:setItem(item)
  g_game.updateRarityFrames(itemWidget, item and item:getRarityId() or 0)
end
