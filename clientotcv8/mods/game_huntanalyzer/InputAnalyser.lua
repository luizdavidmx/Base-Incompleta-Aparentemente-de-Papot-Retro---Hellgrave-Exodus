InputAnalyser = {
	total = 0,
	maxDPS = 0,
	curDPS = 0,
	monsterName = '',
	inputValues = {},
	damageTicks = {},
	damageEffect = {},
	window = nil,
}

local imageDir = '/images/game/analyzer/resist/%s'

local effectsFiles = {
	[0] = 'physical',
	[1] = 'fire',
	[2] = 'earth',
	[3] = 'energy',
	[4] = 'ice',
	[5] = 'holy',
	[6] = 'death',
	[7] = 'physical',
	[8] = 'physical',
	[9] = 'physical',
	[10] = 'physical',
	[11] = 'physical',
}

local combatNames = {
	[0] = 'Physical',
	[1] = 'Fire',
	[2] = 'Earth',
	[3] = 'Energy',
	[4] = 'Ice',
	[5] = 'Holy',
	[6] = 'Death',
	[7] = 'Healing',
	[8] = 'Drown',
	[9] = 'Life Drain',
	[10] = 'Mana Drain',
}

local function getCombatName(effect)
	return combatNames[effect] or 'Unknown'
end

local function formatMoney(amount)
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

local function shortText(text, maxLen)
	if not text then
		return ''
	end
	if #text <= maxLen then
		return text
	end
	return text:sub(1, maxLen - 1) .. '.'
end

local function capitalize(text)
	if not text or text == '' then
		return ''
	end
	return text:sub(1, 1):upper() .. text:sub(2)
end

local function valueInSeconds(t)
	local d = 0
	local time = 0
	local now = g_clock.millis()
	if #t > 0 then
		local itemsToBeRemoved = 0
		for i, v in ipairs(t) do
			if now - v.tick <= 3000 then
				if time == 0 then
					time = v.tick
				end
				d = d + v.amount
			else
				itemsToBeRemoved = itemsToBeRemoved + 1
			end
		end
		for i = 1, itemsToBeRemoved do
			table.remove(t, 1)
		end
	end
	if time == 0 then
		return 0
	end
	return math.ceil(d / ((now - time) / 1000))
end

function InputAnalyser:create(window)
	self.window = window
	self:reset()
end

function InputAnalyser:reset()
	self.total = 0
	self.maxDPS = 0
	self.curDPS = 0
	self.monsterName = ''
	self.inputValues = {}
	self.damageEffect = {}
	self.damageTicks = {}
	if not self.window then
		return
	end
	local contentsPanel = self.window.contentsPanel
	if contentsPanel.graphPanel then
		contentsPanel.graphPanel:clear()
		contentsPanel.graphPanel:addValue(0)
	end
	self:toggleDamageSource(false)
	contentsPanel.dmgTypes:destroyChildren()
	g_ui.createWidget('NoDataLabel', contentsPanel.dmgTypes)
	contentsPanel.dmgTypes:setHeight(20)
	contentsPanel.dmgSrc:destroyChildren()
	g_ui.createWidget('NoDataLabel', contentsPanel.dmgSrc)
	contentsPanel.dmgSrc:setHeight(20)
	self:updateWindow(true)
end

function InputAnalyser:updateWindow(ignoreVisible)
	if not self.window then
		return
	end
	if not self.window:isVisible() and not ignoreVisible then
		return
	end
	local contentsPanel = self.window.contentsPanel
	contentsPanel.rcvDmg:setText(formatMoney(self.total))
	contentsPanel.maxDps:setText(formatMoney(self.maxDPS))

	local count = 1
	local widgets = {}
	for effect, damage in pairs(self.damageEffect) do
		local widget = contentsPanel.dmgTypes:recursiveGetChildById(tostring(effect))
		if not widget then
			widget = g_ui.createWidget('DamagePanel', contentsPanel.dmgTypes)
		end
		local percent = 0
		if self.total > 0 then
			percent = (damage * 100) / self.total
		end
		widget:setId(tostring(effect))
		widget.icon:setImageSource(string.format(imageDir, effectsFiles[effect] or 'physical'))
		widget.icon:setTooltip(getCombatName(effect))
		widget.desc:setText(formatMoney(damage) .. ' (' .. string.format('%.1f', percent) .. '%)')
		count = count + 1
		table.insert(widgets, {widget = widget, percent = percent})
	end
	table.sort(widgets, function(a, b) return a.percent > b.percent end)
	for index, item in ipairs(widgets) do
		contentsPanel.dmgTypes:moveChildToIndex(item.widget, index)
	end
	contentsPanel.dmgTypes:setHeight(20 * math.max(1, #widgets))
	local noData = contentsPanel.dmgTypes:getChildById('nodata')
	if noData and #widgets > 0 then
		noData:destroy()
	end

	count = 1
	widgets = {}
	for monsterName, damageInfo in pairs(self.inputValues) do
		local damageMonster = 0
		for _, damage in pairs(damageInfo) do
			damageMonster = damageMonster + damage
		end
		local widget = contentsPanel.dmgSrc:recursiveGetChildById(monsterName)
		if not widget then
			widget = g_ui.createWidget('DamageSourcePanel', contentsPanel.dmgSrc)
		end
		count = count + 1
		widget:setId(monsterName)
		widget.name:setText(shortText(capitalize(monsterName), 16))
		widget:setTooltip(capitalize(monsterName))
		local percent = 0
		if self.total > 0 then
			percent = (damageMonster * 100) / self.total
		end
		widget.desc:setText(string.format('%.1f', percent) .. '%')
		widget.onClick = function()
			if self.monsterName == monsterName then
				self.monsterName = ''
				self:toggleDamageSource(false)
			else
				self.monsterName = monsterName
				self:toggleDamageSource(true)
			end
		end
		table.insert(widgets, {widget = widget, percent = percent})
	end
	table.sort(widgets, function(a, b) return a.percent > b.percent end)
	for index, item in ipairs(widgets) do
		contentsPanel.dmgSrc:moveChildToIndex(item.widget, index)
	end
	contentsPanel.dmgSrc:setHeight(20 * math.max(1, #widgets))
	local srcNoData = contentsPanel.dmgSrc:getChildById('nodata')
	if srcNoData and #widgets > 0 then
		srcNoData:destroy()
	end
end

function InputAnalyser:checkDPS()
	if not self.window then
		return
	end
	local curDPS = valueInSeconds(self.damageTicks)
	if not curDPS then
		curDPS = 0
	end
	self.curDPS = curDPS
	if self.maxDPS < curDPS then
		self.maxDPS = curDPS
	end
	self.window.contentsPanel.maxDps:setText(formatMoney(self.maxDPS))
	self.window.contentsPanel.graphPanel:addValue(self.curDPS)
end

function InputAnalyser:addInputDamage(amount, effect, target)
	target = target or 'Unknown'
	if not self.inputValues[target] then
		self.inputValues[target] = {}
	end
	if not self.inputValues[target][effect] then
		self.inputValues[target][effect] = 0
	end
	self.inputValues[target][effect] = self.inputValues[target][effect] + amount
	self.total = self.total + amount
	self.damageTicks[#self.damageTicks + 1] = {amount = amount, tick = g_clock.millis()}
	if not self.damageEffect[effect] then
		self.damageEffect[effect] = 0
	end
	self.damageEffect[effect] = self.damageEffect[effect] + amount
end

function InputAnalyser:toggleDamageSource(bool)
	if not self.window then
		return
	end
	local contentsPanel = self.window.contentsPanel
	contentsPanel.separatorDmgSrc:setVisible(bool)
	contentsPanel.damageSourceName:setVisible(bool)
	contentsPanel.dmgSourceTypes:setVisible(bool)
	contentsPanel.damageSourceName:setText(capitalize(self.monsterName))
	contentsPanel.dmgSourceTypes:destroyChildren()
	if self.inputValues[self.monsterName] then
		local count = 1
		for effect, damage in pairs(self.inputValues[self.monsterName]) do
			local widget = g_ui.createWidget('DamagePanel', contentsPanel.dmgSourceTypes)
			count = count + 1
			widget.icon:setImageSource(string.format(imageDir, effectsFiles[effect] or 'physical'))
			widget.icon:setTooltip(getCombatName(effect))
			local percent = 0
			if self.total > 0 then
				percent = (damage * 100) / self.total
			end
			widget.desc:setText(formatMoney(damage) .. ' (' .. string.format('%.1f', percent) .. '%)')
		end
		contentsPanel.dmgSourceTypes:setHeight(20 * math.max(1, count - 1))
	end
end
