MiscTracker = {
	sessionStart = 0,
	charmEffects = {},
	window = nil,
}

local CHARM_OPCODE = 116

local CharmInfo = {
	[1] = {name = 'Poison', icon = '/images/game/bestiary/charms/poison.png'},
	[2] = {name = 'Freeze', icon = '/images/game/bestiary/charms/freeze.png'},
	[3] = {name = 'Zap', icon = '/images/game/bestiary/charms/zap.png'},
	[4] = {name = 'Wound', icon = '/images/game/bestiary/charms/wound.png'},
	[5] = {name = 'Divine', icon = '/images/game/bestiary/charms/divine.png'},
	[6] = {name = 'Curse', icon = '/images/game/bestiary/charms/curse.png'},
}

local function formatNumber(amount)
	amount = tonumber(amount) or 0
	local formatted = tostring(math.floor(amount))
	while true do
		local k
		formatted, k = string.gsub(formatted, '^(-?%d+)(%d%d%d)', '%1,%2')
		if k == 0 then
			break
		end
	end
	return formatted
end

local function formatSession(seconds)
	seconds = math.max(0, math.floor(seconds))
	local hours = math.floor(seconds / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	if hours > 0 then
		return string.format('%02d:%02dh', hours, minutes)
	end
	return string.format('%02d:%02d', minutes, seconds % 60)
end

function MiscTracker:create(window)
	self.window = window
	self:reset()
end

function MiscTracker:reset()
	self.sessionStart = 0
	self.charmEffects = {}
	self:updateWindow(true)
end

function MiscTracker:ensureSession()
	if self.sessionStart == 0 then
		self.sessionStart = g_clock.seconds()
	end
end

function MiscTracker:getPerHour(value)
	if self.sessionStart == 0 then
		return 0
	end
	local duration = math.max(1, g_clock.seconds() - self.sessionStart)
	return math.floor((value * 3600) / duration)
end

function MiscTracker:onCharmActivated(charmId, value)
	charmId = tonumber(charmId)
	value = tonumber(value) or 0
	if not charmId or not CharmInfo[charmId] or value <= 0 then
		return
	end
	self:ensureSession()
	local data = self.charmEffects[charmId] or {count = 0, value = 0}
	data.count = data.count + 1
	data.value = data.value + value
	self.charmEffects[charmId] = data
	self:updateWindow(true)
end

function MiscTracker:updateWindow(ignoreVisible)
	if not self.window then
		return
	end
	if not self.window:isVisible() and not ignoreVisible then
		return
	end
	local contentsPanel = self.window.contentsPanel
	if self.sessionStart == 0 then
		contentsPanel.session:setText('00:00')
	else
		contentsPanel.session:setText(formatSession(g_clock.seconds() - self.sessionStart))
	end

	local panel = contentsPanel.charmTypes
	panel:destroyChildren()
	if table.empty(self.charmEffects) then
		g_ui.createWidget('NoMiscDataLabel', panel)
		panel:setHeight(22)
		return
	end

	local sorted = {}
	for charmId, data in pairs(self.charmEffects) do
		sorted[#sorted + 1] = {id = charmId, data = data}
	end
	table.sort(sorted, function(a, b) return a.id < b.id end)

	for _, entry in ipairs(sorted) do
		local info = CharmInfo[entry.id]
		local widget = g_ui.createWidget('MiscCharmRow', panel)
		widget.icon:setImageSource(info.icon)
		widget.name:setText(info.name)
		widget.total:setText(formatNumber(entry.data.value))
		widget:setTooltip(string.format(
			'%s damage: %s\nActivated %s times\nDamage/h: %s\nActivations/h: %s',
			info.name,
			formatNumber(entry.data.value),
			formatNumber(entry.data.count),
			formatNumber(self:getPerHour(entry.data.value)),
			formatNumber(self:getPerHour(entry.data.count))
		))
	end
	panel:setHeight(22 * #sorted)
end

function MiscTracker.parseOpcode(protocol, opcode, buffer)
	local charmId, value = buffer:match('^(%d+),(%d+)$')
	if charmId then
		MiscTracker:onCharmActivated(charmId, value)
	end
end

function MiscTracker.bindOpcode()
	ProtocolGame.registerExtendedOpcode(CHARM_OPCODE, MiscTracker.parseOpcode)
end

function MiscTracker.unbindOpcode()
	ProtocolGame.unregisterExtendedOpcode(CHARM_OPCODE, MiscTracker.parseOpcode)
end
