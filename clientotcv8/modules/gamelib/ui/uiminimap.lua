function UIMinimap:onCreate()
	self.autowalk = true
end

function UIMinimap:onSetup()
	self.flagWindow = nil
	self.flags = {}
	self.partyFlags = {}
	self.alternatives = {}

	function self.onAddAutomapFlag(pos, icon, description)
		self:addFlag(pos, icon, description)
	end

	function self.onRemoveAutomapFlag(pos, icon, description)
		self:removeFlag(pos, icon, description)
	end

	connect(g_game, {
		onAddAutomapFlag = self.onAddAutomapFlag,
		onRemoveAutomapFlag = self.onRemoveAutomapFlag
	})
end

function UIMinimap:onDestroy()
	for _, widget in pairs(self.alternatives) do
		widget:destroy()
	end

	self.alternatives = {}
	self:clearPartyFlags()

	disconnect(g_game, {
		onAddAutomapFlag = self.onAddAutomapFlag,
		onRemoveAutomapFlag = self.onRemoveAutomapFlag
	})
	self:destroyFlagWindow()

	self.flags = {}
end

function UIMinimap:onVisibilityChange()
	if not self:isVisible() then
		self:destroyFlagWindow()
	end
end

function UIMinimap:onCameraPositionChange(cameraPos)
	if self.cross then
		self:setCrossPosition(self.cross.pos)
	end
	if self.animatePartyFlags then
		self:animatePartyFlags()
	end
end

function UIMinimap:hideFloor()
	self.floorUpWidget:hide()
	self.floorDownWidget:hide()
end

function UIMinimap:hideZoom()
	self.zoomInWidget:hide()
	self.zoomOutWidget:hide()
end

function UIMinimap:disableAutoWalk()
	self.autowalk = false
end

local function encodeMinimapPos(pos)
	if not pos then
		return nil
	end
	local x, y, z = tonumber(pos.x), tonumber(pos.y), tonumber(pos.z)
	if not x or not y or not z then
		return nil
	end
	return { x = x, y = y, z = z }
end

function UIMinimap:scheduleSave()
	if self._saveEvent then
		removeEvent(self._saveEvent)
		self._saveEvent = nil
	end
	self._saveEvent = scheduleEvent(function()
		self._saveEvent = nil
		if self.save then
			self:save()
		end
	end, 200)
end

function UIMinimap:load()
	local settings = g_settings.getNode("Minimap")
	if not settings then
		return
	end

	self._loadingFlags = true
	if settings.flags then
		for _, flag in pairs(settings.flags) do
			local pos = encodeMinimapPos(flag.position or flag)
			if pos and flag.icon ~= nil then
				self:addFlag(pos, flag.icon, flag.description or "")
			end
		end
	end
	self._loadingFlags = false

	if settings.zoom ~= nil then
		self:setZoom(settings.zoom)
	end

	if self.setUseHD then
		local useHD = settings.hd and true or false
		self:setUseHD(useHD)
		local hdButton = self:getChildById("hdToggleWidget")
		if hdButton then
			hdButton:setOn(useHD)
		end
	end
end

function UIMinimap:save()
	local settings = g_settings.getNode("Minimap") or {}
	local flags = {}

	for _, flag in pairs(self.flags or {}) do
		if flag and not flag.temporary then
			local pos = encodeMinimapPos(flag.pos)
			if pos then
				table.insert(flags, {
					position = pos,
					icon = flag.icon,
					description = flag.description or ""
				})
			end
		end
	end

	settings.flags = flags
	settings.zoom = self:getZoom()
	if self.isUseHD then
		settings.hd = self:isUseHD()
	end

	g_settings.setNode("Minimap", settings)
	pcall(function()
		g_settings.save()
	end)
end

local function onFlagMouseRelease(widget, pos, button)
	if button == MouseRightButton then
		local menu = g_ui.createWidget("PopupMenu")

		menu:setGameMenu(true)
		menu:addOption(tr("Delete mark"), function()
			widget:destroy()
		end)
		menu:display(pos)

		return true
	end

	return false
end

function UIMinimap:setCrossPosition(pos)
	local cross = self.cross

	if not self.cross then
		cross = g_ui.createWidget("MinimapCross", self)

		cross:setIcon("/images/game/minimap/cross")

		self.cross = cross
	end

	pos.z = self:getCameraPosition().z
	cross.pos = pos

	if pos then
		self:centerInPosition(cross, pos)
	else
		cross:breakAnchors()
	end
end

function UIMinimap:addFlag(pos, icon, description, temporary)
	if not pos or not icon then
		return
	end

	local flag = self:getFlag(pos, icon, description)

	if flag or not icon then
		return
	end

	temporary = temporary or false
	flag = g_ui.createWidget("MinimapFlag")

	self:insertChild(1, flag)

	flag.pos = pos
	flag.description = description
	flag.icon = icon
	flag.temporary = temporary

	if type(tonumber(icon)) == "number" then
		flag:setIcon("/images/game/minimap/flag" .. icon)
	else
		flag:setIcon(resolvepath(icon, 1))
	end

	flag:setTooltip(description)

	flag.onMouseRelease = onFlagMouseRelease

	function flag.onDestroy()
		table.removevalue(self.flags, flag)
		if not self._loadingFlags then
			self:scheduleSave()
		end
	end

	table.insert(self.flags, flag)
	self:centerInPosition(flag, pos)

	if not temporary and not self._loadingFlags then
		self:scheduleSave()
	end
end

function UIMinimap:addAlternativeWidget(widget, pos, maxZoom)
	widget.pos = pos
	widget.maxZoom = maxZoom or 0
	widget.minZoom = minZoom

	table.insert(self.alternatives, widget)
end

function UIMinimap:setAlternativeWidgetsVisible(show)
	local layout = self:getLayout()

	layout:disableUpdates()

	for _, widget in pairs(self.alternatives) do
		if show then
			self:insertChild(1, widget)
			self:centerInPosition(widget, widget.pos)
		else
			self:removeChild(widget)
		end
	end

	layout:enableUpdates()
	layout:update()
end

function UIMinimap:onZoomChange(zoom)
	for _, widget in pairs(self.alternatives) do
		if (not widget.minZoom or zoom <= widget.minZoom) and zoom >= widget.maxZoom then
			widget:show()
		else
			widget:hide()
		end
	end
	if self.animatePartyFlags then
		self:animatePartyFlags()
	end
end

function UIMinimap:getFlag(pos)
	for _, flag in pairs(self.flags) do
		if flag.pos.x == pos.x and flag.pos.y == pos.y and flag.pos.z == pos.z then
			return flag
		end
	end

	return nil
end

function UIMinimap:removeFlag(pos, icon, description)
	local flag = self:getFlag(pos)

	if flag then
		flag:destroy()
	end
end

local PARTY_ANIM_MS = 16
local PARTY_EASE = 0.25

function UIMinimap:positionPartyFlag(entry)
	local flag = entry.widget
	if not flag or flag:isDestroyed() or not entry.display or not entry.target then
		return
	end
	local base = { x = math.floor(entry.display.x), y = math.floor(entry.display.y), z = entry.target.z }
	local pt = self:getTilePoint(base)
	if not pt or pt.x < 0 or pt.y < 0 then
		if flag:isVisible() then
			flag:setVisible(false)
		end
		return
	end
	if not flag:isVisible() then
		flag:setVisible(true)
	end
	local scale = self:getScale() or 1
	local px = pt.x + (entry.display.x - base.x) * scale
	local py = pt.y + (entry.display.y - base.y) * scale
	flag:setX(math.floor(px - flag:getWidth() / 2 + 0.5))
	flag:setY(math.floor(py - flag:getHeight() / 2 + 0.5))
end

function UIMinimap:animatePartyFlags()
	if not self.partyFlags then
		return
	end
	for _, entry in pairs(self.partyFlags) do
		if entry.target and entry.display and entry.widget and not entry.widget:isDestroyed() then
			local dx = entry.target.x - entry.display.x
			local dy = entry.target.y - entry.display.y
			if math.abs(dx) < 0.03 and math.abs(dy) < 0.03 then
				entry.display.x, entry.display.y = entry.target.x, entry.target.y
			else
				entry.display.x = entry.display.x + dx * PARTY_EASE
				entry.display.y = entry.display.y + dy * PARTY_EASE
			end
			self:positionPartyFlag(entry)
		end
	end
end

function UIMinimap:startPartyAnimation()
	if self.partyAnimEvent then
		return
	end
	local minimap = self
	local function tick()
		if minimap:isDestroyed() then
			minimap.partyAnimEvent = nil
			return
		end
		minimap:animatePartyFlags()
		if minimap.partyFlags and next(minimap.partyFlags) then
			minimap.partyAnimEvent = scheduleEvent(tick, PARTY_ANIM_MS)
		else
			minimap.partyAnimEvent = nil
		end
	end
	self.partyAnimEvent = scheduleEvent(tick, PARTY_ANIM_MS)
end

function UIMinimap:stopPartyAnimation()
	if self.partyAnimEvent then
		removeEvent(self.partyAnimEvent)
		self.partyAnimEvent = nil
	end
end

function UIMinimap:setPartyFlag(id, pos, icon, tooltip)
	if not self.partyFlags then
		self.partyFlags = {}
	end
	local entry = self.partyFlags[id]
	if not entry or not entry.widget or entry.widget:isDestroyed() then
		local flag = g_ui.createWidget("MinimapFlag")
		self:insertChild(1, flag)
		flag:breakAnchors()
		entry = { widget = flag, display = { x = pos.x, y = pos.y } }
		self.partyFlags[id] = entry
	else
		local d = entry.display
		if (entry.target and pos.z ~= entry.target.z) or math.abs(pos.x - d.x) > 5 or math.abs(pos.y - d.y) > 5 then
			d.x, d.y = pos.x, pos.y
		end
	end
	local flag = entry.widget
	if entry.icon ~= icon then
		flag:setIcon(icon)
		entry.icon = icon
	end
	if entry.tooltip ~= tooltip then
		flag:setTooltip(tooltip)
		entry.tooltip = tooltip
	end
	entry.target = { x = pos.x, y = pos.y, z = pos.z }
	self:positionPartyFlag(entry)
	self:startPartyAnimation()
end

function UIMinimap:removePartyFlag(id)
	if not self.partyFlags then
		return
	end
	local entry = self.partyFlags[id]
	if entry then
		if entry.widget and not entry.widget:isDestroyed() then
			entry.widget:destroy()
		end
		self.partyFlags[id] = nil
	end
	if not next(self.partyFlags) then
		self:stopPartyAnimation()
	end
end

function UIMinimap:clearPartyFlags()
	if self.partyFlags then
		for _, entry in pairs(self.partyFlags) do
			if entry.widget and not entry.widget:isDestroyed() then
				entry.widget:destroy()
			end
		end
	end
	self.partyFlags = {}
	self:stopPartyAnimation()
end

function UIMinimap:reset()
	self:setZoom(0)

	if self.cross then
		self:setCameraPosition(self.cross.pos)
	end
end

function UIMinimap:move(x, y)
	local cameraPos = self:getCameraPosition()
	local scale = self:getScale()

	if scale > 1 then
		scale = 1
	end

	local dx = x / scale
	local dy = y / scale
	local pos = {
		x = cameraPos.x - dx,
		y = cameraPos.y - dy,
		z = cameraPos.z
	}

	self:setCameraPosition(pos)
end

function UIMinimap:onMouseWheel(mousePos, direction)
	local keyboardModifiers = g_keyboard.getModifiers()

	if direction == MouseWheelUp and keyboardModifiers == KeyboardNoModifier then
		self:zoomIn()
	elseif direction == MouseWheelDown and keyboardModifiers == KeyboardNoModifier then
		self:zoomOut()
	elseif direction == MouseWheelDown and keyboardModifiers == KeyboardCtrlModifier then
		self:floorUp(1)
	elseif direction == MouseWheelUp and keyboardModifiers == KeyboardCtrlModifier then
		self:floorDown(1)
	end
end

function UIMinimap:onMousePress(pos, button)
	if not self:isDragging() then
		self.allowNextRelease = true
	end
end

function UIMinimap:onMouseRelease(pos, button)
	if not self.allowNextRelease then
		return true
	end

	self.allowNextRelease = false

	local mapPos = self:getTilePosition(pos)

	if not mapPos then
		return
	end

	if button == MouseLeftButton then
		local player = g_game.getLocalPlayer()

		if player:isWalkLocked() then
			return true
		end

		if self.autowalk then
			player:autoWalk(mapPos)
		end

		return true
	elseif button == MouseRightButton then
		local menu = g_ui.createWidget("PopupMenu")

		menu:setGameMenu(true)
		menu:addOption(tr("Create mark"), function()
			self:createFlagWindow(mapPos)
		end)
		menu:display(pos)

		return true
	end

	return false
end

function UIMinimap:onDragEnter(pos)
	self.dragReference = pos
	self.dragCameraReference = self:getCameraPosition()

	return true
end

function UIMinimap:onDragMove(pos, moved)
	local scale = self:getScale()
	local dx = (self.dragReference.x - pos.x) / scale
	local dy = (self.dragReference.y - pos.y) / scale
	local pos = {
		x = self.dragCameraReference.x + dx,
		y = self.dragCameraReference.y + dy,
		z = self.dragCameraReference.z
	}

	self:setCameraPosition(pos)

	return true
end

function UIMinimap:onDragLeave(widget, pos)
	return true
end

function UIMinimap:onStyleApply(styleName, styleNode)
	for name, value in pairs(styleNode) do
		if name == "autowalk" then
			self.autowalk = value
		end
	end
end

function UIMinimap:createFlagWindow(pos)
	if self.flagWindow then
		return
	end

	if not pos then
		return
	end

	self.flagWindow = g_ui.createWidget("MinimapFlagWindow", rootWidget)

	local positionLabel = self.flagWindow:getChildById("position")
	local description = self.flagWindow:getChildById("description")
	local okButton = self.flagWindow:getChildById("okButton")
	local cancelButton = self.flagWindow:getChildById("cancelButton")

	positionLabel:setText(string.format("%i, %i, %i", pos.x, pos.y, pos.z))

	local flagRadioGroup = UIRadioGroup.create()

	for i = 0, 19 do
		local checkbox = self.flagWindow:getChildById("flag" .. i)

		checkbox.icon = i

		flagRadioGroup:addWidget(checkbox)
	end

	flagRadioGroup:selectWidget(flagRadioGroup:getFirstWidget())

	local function successFunc()
		self:addFlag(pos, flagRadioGroup:getSelectedWidget().icon, description:getText())
		self:destroyFlagWindow()
	end

	local function cancelFunc()
		self:destroyFlagWindow()
	end

	okButton.onClick = successFunc
	cancelButton.onClick = cancelFunc
	self.flagWindow.onEnter = successFunc
	self.flagWindow.onEscape = cancelFunc

	function self.flagWindow.onDestroy()
		flagRadioGroup:destroy()
	end
end

function UIMinimap:destroyFlagWindow()
	if self.flagWindow then
		self.flagWindow:destroy()

		self.flagWindow = nil
	end
end

