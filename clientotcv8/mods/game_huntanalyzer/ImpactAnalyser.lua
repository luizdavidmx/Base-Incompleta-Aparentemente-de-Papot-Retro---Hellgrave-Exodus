ImpactAnalyser = {
	damageTotal = 0,
	maxDPS = 0,
	allTimeHightDps = 0,
	targetDPS = 1,
	damageTicks = {},
	damageEffect = {},
	healingTotal = 0,
	maxHPS = 0,
	allTimeHightHps = 0,
	targetHPS = 1,
	healingTicks = {},
	window = nil,
}

local imageDir = '/images/game/analyzer/resist/%s'
local targetMaxMargin = 142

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

local function valueInSeconds(t)
	local d = 0
	local time = 0
	local now = g_clock.millis()
	local n = #t
	if n > 0 then
		local firstValid = n + 1
		for i = 1, n do
			if now - t[i].tick <= 10000 then
				firstValid = i
				break
			end
		end
		if firstValid > 1 then
			local newIdx = 1
			for i = firstValid, n do
				t[newIdx] = t[i]
				newIdx = newIdx + 1
			end
			for i = newIdx, n do
				t[i] = nil
			end
		end
		for i = 1, #t do
			local v = t[i]
			if time == 0 then
				time = v.tick
			end
			d = d + v.amount
		end
	end
	if time == 0 then
		return 0
	end
	return math.ceil(d / ((now - time) / 1000))
end

function ImpactAnalyser:create(window)
	self.window = window
	self:reset(true)
end

function ImpactAnalyser:reset(resetAllTime)
	self.damageTotal = 0
	self.maxDPS = 0
	self.damageTicks = {}
	self.damageEffect = {}
	self.healingTotal = 0
	self.maxHPS = 0
	self.healingTicks = {}
	if resetAllTime then
		self.allTimeHightDps = 0
		self.allTimeHightHps = 0
	end
	if not self.window then
		return
	end
	self.window.contentsPanel.graphDpsPanel:clear()
	self.window.contentsPanel.graphDpsPanel:addValue(0)
	self.window.contentsPanel.graphHealPanel:clear()
	self.window.contentsPanel.graphHealPanel:addValue(0)
	self:updateWindow(true)
end

function ImpactAnalyser:updateWindow(ignoreVisible)
	if not self.window then
		return
	end
	if not self.window:isVisible() and not ignoreVisible then
		return
	end
	local contentsPanel = self.window.contentsPanel
	contentsPanel.dmg:setText(formatMoney(self.damageTotal))
	contentsPanel.allTimeHigh:setText(formatMoney(self.allTimeHightDps))
	local curDPS = valueInSeconds(self.damageTicks)
	if not curDPS then
		curDPS = 0
	end
	if self.maxDPS < curDPS then
		self.maxDPS = curDPS
	end
	contentsPanel.maxDps:setText(formatMoney(self.maxDPS))
	contentsPanel.dps:setText(formatMoney(curDPS))
	contentsPanel.targetDps:setText(formatMoney(self.targetDPS))
	contentsPanel.graphDpsPanel:addValue(curDPS)
	local target = math.max(1, self.targetDPS)
	local percent = (curDPS * 71) / target
	contentsPanel.dpsBG.dpsArrow:setMarginLeft(math.min(targetMaxMargin, math.ceil(percent)))
	contentsPanel.dpsBG:setTooltip(string.format('Current: %d\nTarget: %d', curDPS, self.targetDPS))

	self:updateDamageTypes(contentsPanel)

	contentsPanel.hpsTotal:setText(formatMoney(self.healingTotal))
	contentsPanel.allTimeHighHealing:setText(formatMoney(self.allTimeHightHps))
	local curHPS = valueInSeconds(self.healingTicks)
	if not curHPS then
		curHPS = 0
	end
	if self.maxHPS < curHPS then
		self.maxHPS = curHPS
	end
	contentsPanel.maxHps:setText(formatMoney(self.maxHPS))
	contentsPanel.hps:setText(formatMoney(curHPS))
	contentsPanel.targetHps:setText(formatMoney(self.targetHPS))
	contentsPanel.graphHealPanel:addValue(curHPS)
	local hTarget = math.max(1, self.targetHPS)
	local hPercent = (curHPS * 71) / hTarget
	contentsPanel.hpsBG.hpsArrow:setMarginLeft(math.min(targetMaxMargin, math.ceil(hPercent)))
	contentsPanel.hpsBG:setTooltip(string.format('Current: %d\nTarget: %d', curHPS, self.targetHPS))
end

function ImpactAnalyser:updateDamageTypes(contentsPanel)
	local panel = contentsPanel.dmgTypes
	panel:destroyChildren()
	if table.empty(self.damageEffect) then
		g_ui.createWidget('NoDataLabel', panel)
		return
	end
	local sorted = {}
	for effect, damage in pairs(self.damageEffect) do
		sorted[#sorted + 1] = {effect = effect, damage = damage}
	end
	table.sort(sorted, function(a, b) return a.damage > b.damage end)
	for _, info in ipairs(sorted) do
		local widget = g_ui.createWidget('DamagePanel', panel)
		widget.icon:setImageSource(string.format(imageDir, effectsFiles[info.effect] or 'physical'))
		widget.icon:setTooltip(getCombatName(info.effect))
		local percent = 0
		if self.damageTotal > 0 then
			percent = (info.damage * 100) / self.damageTotal
		end
		widget.desc:setText(formatMoney(info.damage) .. ' (' .. string.format('%.1f', percent) .. '%)')
	end
end

function ImpactAnalyser:addDealDamage(amount, effect)
	if amount > self.allTimeHightDps then
		self.allTimeHightDps = amount
	end
	self.damageTotal = self.damageTotal + amount
	self.damageTicks[#self.damageTicks + 1] = {amount = amount, tick = g_clock.millis()}
	if not self.damageEffect[effect] then
		self.damageEffect[effect] = 0
	end
	self.damageEffect[effect] = self.damageEffect[effect] + amount
end

function ImpactAnalyser:addHealing(amount)
	if amount > self.allTimeHightHps then
		self.allTimeHightHps = amount
	end
	self.healingTotal = self.healingTotal + amount
	self.healingTicks[#self.healingTicks + 1] = {amount = amount, tick = g_clock.millis()}
end
