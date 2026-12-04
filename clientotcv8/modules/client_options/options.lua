local defaultOptions = {
	smartWalk = false,
	showPing = true,
	showFps = true,
	vsync = false,
	dontStretchShrink = false,
	showLeftHorizontalPanel = false,
	wsadWalking = false,
	walkFirstStepDelay = 200,
	walkTurnDelay = 150,
	walkTeleportDelay = 200,
	walkCtrlTurnDelay = 150,

	topBar = true,

	actionbar1 = true,
	actionbar2 = false,
	actionbar3 = false,
	actionbar4 = false,
	actionbar5 = false,
	actionbar6 = false,
	actionbar7 = false,
	actionbar8 = false,
	actionbar9 = false,

	actionbarLock = false,

	profile = 1,
	antialiasing = true,
	HDMode = false,
	hdMode = 1,
	showRightHorizontalPanel = true,
	walksync = false,
	countReachPlayer = false,
	hotkeyDelay = 30,
	turnDelay = 30,
	fullscreen = false,
	floorFading = 500,
	topHealtManaBar = true,
	displayCreatureBars = true,
	showHealthManaCircle = false,
	displayMana = true,
	displayHealth = true,
	displayNames = true,
	optimizationLevel = 1,
	backgroundFrameRate = 200,
	containerPanel = 5,
	leftPanels = 0,
	rightPanels = 1,
    setAlphaEffectScroll = 100 ,
    setAlphaMissileScroll = 100 ,
    zoom = 1,
	openPrivateChatWhenReceivePrivateMessage = false,
	showPrivateMessagesOnScreen = true,
	showPrivateMessagesInConsole = true,
	showTimestampsInConsole = true,
	showInfoMessagesInConsole = true,
	showEventMessagesInConsole = true,
	showStatusMessagesInConsole = true,
	autoChaseOverride = true,
	smartMoveItems = false,
	layout = DEFAULT_LAYOUT,
	cacheMap = g_app.isMobile(),
	classicControl = not g_app.isMobile(),
}
local optionsWindow, optionsButton, optionsTabBar
local options = {}
local extraOptions = {}
local generalPanel, interfacePanel, consolePanel, graphicsPanel, extrasPanel


function init()
	for k,v in pairs(defaultOptions) do
	  g_settings.setDefault(k, v)
	  options[k] = v
	end
	if g_sprites and g_sprites.setModeOverride then
	  local hdMode = g_settings.getBoolean('HDMode') and 2 or 1
	  g_sprites.setModeOverride(hdMode)
	  if g_app.setHDMode then
	    g_app.setHDMode(hdMode == 2)
	  end
	elseif g_app.setHDMode then
	  g_app.setHDMode(g_settings.getBoolean('HDMode'))
	end
	for _, v in ipairs(g_extras.getAll()) do
		extraOptions[v] = g_extras.get(v)
	  g_settings.setDefault("extras_" .. v, extraOptions[v])
	end
  
	optionsWindow = g_ui.displayUI('options')
	optionsWindow:hide()
  
	optionsTabBar = optionsWindow:getChildById('optionsTabBar')
	optionsTabBar:setContentWidget(optionsWindow:getChildById('optionsTabContent'))
  
	g_keyboard.bindKeyDown('Ctrl+Shift+F', function() toggleOption('fullscreen') end)
	g_keyboard.bindKeyDown('Ctrl+N', toggleDisplays)
  
	generalPanel = g_ui.loadUI('game')
	optionsTabBar:addTab(tr('Game'), generalPanel, '')
	
	interfacePanel = g_ui.loadUI('interface')
	optionsTabBar:addTab(tr('Interface'), interfacePanel, '')  
  
	consolePanel = g_ui.loadUI('console')
	optionsTabBar:addTab(tr('Console'), consolePanel, '')
  
	graphicsPanel = g_ui.loadUI('graphics')
	optionsTabBar:addTab(tr('Graphics'), graphicsPanel, '')
	
	extrasPanel = g_ui.createWidget('OptionPanel')
	for _, v in ipairs(g_extras.getAll()) do
	  local extrasButton = g_ui.createWidget('OptionCheckBox')
	  extrasButton:setId(v)
	  extrasButton:setText(g_extras.getDescription(v))
	  extrasPanel:addChild(extrasButton)
	end
  
	optionsButton = modules.client_topmenu.addLeftButton('optionsButton', tr('Options'), '/images/topbuttons/options', toggle)
	
	addEvent(function() setup() end)
	
	connect(g_game, { onGameStart = online,
					   onGameEnd = offline })                    
  end

function terminate()
	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline
	})
	g_keyboard.unbindKeyDown("Ctrl+Shift+F")
	g_keyboard.unbindKeyDown("Ctrl+N")
	optionsWindow:destroy()
	optionsButton:destroy()
end

function setup()
	for k,v in pairs(defaultOptions) do
	  if type(v) == 'boolean' then
		setOption(k, g_settings.getBoolean(k), true)
	  elseif type(v) == 'number' then
		setOption(k, g_settings.getNumber(k), true)
	  elseif type(v) == 'string' then
		setOption(k, g_settings.getString(k), true)
	  end
	end
	 
	
	if g_game.isOnline() then
	  online()
	end  
  end

function toggle()
	if optionsWindow:isVisible() then
		hide()
	else
		show()
	end
end

function show()
	optionsWindow:show()
	optionsWindow:raise()
	optionsWindow:focus()
end

function hide()
	optionsWindow:hide()
end

function toggleDisplays()
	if options.displayNames and options.displayHealth and options.displayMana then
		setOption("displayNames", false)
	elseif options.displayHealth then
		setOption("displayHealth", false)
		setOption("displayMana", false)
	elseif not options.displayNames and not options.displayHealth then
		setOption("displayNames", true)
	else
		setOption("displayHealth", true)
		setOption("displayMana", true)
	end
end

function toggleOption(key)
	setOption(key, not getOption(key))
end

function setOption(key, value, force)
	if extraOptions[key] ~= nil then
		g_extras.set(key, value)
		g_settings.set("extras_" .. key, value)

		if key == "debugProxy" and modules.game_proxy then
			if value then
				modules.game_proxy.show()
			else
				modules.game_proxy.hide()
			end
		end

		return
	end

	if modules.game_interface == nil then
		return
	end

	if not force and options[key] == value then
		return
	end

	local gameMapPanel = modules.game_interface.getMapPanel()

	if key == "vsync" then
		g_window.setVerticalSync(value)

		local gameMapPanel = modules.game_interface.getMapPanel()

		gameMapPanel:setKeepAspectRatio(gameMapPanel:isKeepAspectRatioEnabled())
	elseif key == "showFps" then
		modules.client_topmenu.setFpsVisible(value)

		if modules.game_stats and modules.game_stats.ui.fps then
			modules.game_stats.ui.fps:setVisible(value)
		end
	elseif key == "showPing" then
		modules.client_topmenu.setPingVisible(value)

		if modules.game_stats and modules.game_stats.ui.ping then
			modules.game_stats.ui.ping:setVisible(value)
		end
	elseif key == "fullscreen" then
		g_window.setFullscreen(value)
	elseif key == 'floorFading' then
		gameMapPanel:setFloorFading(value)
		interfacePanel:getChildById('floorFadingLabel'):setText(tr('Floor fading: %s ms', value))
	elseif key == "showHealthManaCircle" then
		modules.game_healthinfo.healthCircle:setVisible(value)
		modules.game_healthinfo.healthCircleFront:setVisible(value)
		modules.game_healthinfo.manaCircle:setVisible(value)
		modules.game_healthinfo.manaCircleFront:setVisible(value)
	elseif key == 'setAlphaEffectScroll' then
		g_app.setAlphaEffect(value / 100)
		graphicsPanel:getChildById('setAlphaEffectLabel'):setText(tr('Opacity effect: %s%%', value))
	
	elseif key == 'setAlphaMissileScroll' then
		g_app.setAlphaMissile(value / 100)
		graphicsPanel:getChildById('setAlphaMissileLabel'):setText(tr('Opacity Missile: %s%%', value))
	elseif key == "zoom" then
		if value == 1 then
			g_app.scaleDown()
		elseif value == 2 then
			g_app.scaleUp()
		end
	elseif key == "backgroundFrameRate" then
		local text, v = value, value

		if value <= 0 or value >= 201 then
			text = "max"
			v = 0
		end

		graphicsPanel:getChildById("backgroundFrameRateLabel"):setText(tr("Game framerate limit: %s", text))
		g_app.setMaxFps(v)
	elseif key == 'HDMode' then
		local idx = value and 2 or 1
		g_settings.set('hdMode', idx)
		options['hdMode'] = idx
		if g_sprites and g_sprites.setModeOverride then
			g_sprites.setModeOverride(idx)
		end
		if g_app.setHDMode then
			g_app.setHDMode(idx == 2)
		end
		if not force and g_sprites and g_sprites.isLoaded and g_sprites.isLoaded() and g_sprites.hotSwap then
			scheduleEvent(function()
				local ok = g_sprites.hotSwap(idx)
				if not ok then
					displayErrorBox(tr("Mode swap failed"), tr("Could not switch sprite mode. Check the log for details."))
				end
			end, 50)
		end
	elseif key == 'hdMode' then
		local idx = tonumber(value) or 1
		g_settings.set('HDMode', idx == 2)
		options['HDMode'] = (idx == 2)
		if g_sprites and g_sprites.setModeOverride then
			g_sprites.setModeOverride(idx)
		end
		if g_app.setHDMode then
			g_app.setHDMode(idx == 2)
		end
		if not force and g_sprites and g_sprites.isLoaded and g_sprites.isLoaded() and g_sprites.hotSwap then
			scheduleEvent(function()
				local ok = g_sprites.hotSwap(idx)
				if not ok then
					displayErrorBox(tr("Mode swap failed"), tr("Could not switch sprite mode. Check the log for details."))
				end
			end, 50)
		end
	elseif key == "optimizationLevel" then
		g_adaptiveRenderer.setLevel(value - 2)
	elseif key == "displayNames" then
		gameMapPanel:setDrawNames(value)
	elseif key == "displayHealth" then
		gameMapPanel:setDrawPlayerBars(value)
	elseif key == "displayMana" then
		gameMapPanel:setDrawManaBar(value)
	elseif key == "displayCreatureBars" then
		gameMapPanel:setDrawHealthBars(value)
	elseif key == "dontStretchShrink" then
		addEvent(function()
			modules.game_interface.updateStretchShrink()
		end)
	elseif key == "wsadWalking" then
		if modules.game_console and modules.game_console.consoleToggleChat:isChecked() ~= value then
			modules.game_console.consoleToggleChat:setChecked(value)
		end
	elseif key == "hotkeyDelay" then
		generalPanel:getChildById("hotkeyDelayLabel"):setText(tr("Hotkey delay: %s ms", value))
	elseif key == "walkFirstStepDelay" then
		generalPanel:getChildById("walkFirstStepDelayLabel"):setText(tr("Walk delay after first step: %s ms", value))
	elseif key == "walkTurnDelay" then
		generalPanel:getChildById("walkTurnDelayLabel"):setText(tr("Walk delay after turn: %s ms", value))
	elseif key == "walkTeleportDelay" then
		generalPanel:getChildById("walkTeleportDelayLabel"):setText(tr("Walk delay after teleport: %s ms", value))
	elseif key == "walkCtrlTurnDelay" then
		generalPanel:getChildById("walkCtrlTurnDelayLabel"):setText(tr("Walk delay after ctrl turn: %s ms", value))
	elseif key == "antialiasing" then
		g_app.setSmooth(value)
	elseif key == "showLeftHorizontalPanel" then
		modules.game_interface.showLeftHorizontalPanel(value)
	elseif key == "showRightHorizontalPanel" then
		modules.game_interface.showRightHorizontalPanel(value)
	end

	g_settings.set(key, value)
	options[key] = value

	for _, panel in pairs(optionsTabBar:getTabsPanel()) do
		local widget = panel:recursiveGetChildById(key)

		if widget then
			if widget:getStyle().__class == "UICheckBox" then
				widget:setChecked(value)

				break
			end

			if widget:getStyle().__class == "UIScrollBar" then
				widget:setValue(value)

				break
			end

			if widget:getStyle().__class == "UIComboBox" then
				if type(value) == "string" then
					widget:setCurrentOption(value, true)

					break
				end

				if value == nil or value < 1 then
					value = 1
				end

				if widget.currentIndex ~= value then
					widget:setCurrentIndex(value, true)
				end
			end

			break
		end
	end

	if key == "rightPanels" or key == "leftPanels" then
		modules.game_interface.refreshViewMode()
	end

	if key:find("actionbar") then
		modules.game_actionbar.show()
	end

	if key == 'topBar' then
		modules.game_topbar.show()
	end
end

function getOption(key)
	return options[key]
end

function addTab(name, panel, icon)
	optionsTabBar:addTab(name, panel, icon)
end

function addButton(name, func, icon)
	optionsTabBar:addButton(name, func, icon)
end

function online()
	g_app.setSmooth(g_settings.getBoolean("antialiasing"))
end

local function isInArray(array, value)
	for i, v in ipairs(array) do
		if v == value then
			return true
		end
	end

	return false
end

function setLightOptionsVisibility(value)
	interfacePanel:getChildById('floorFading'):setEnabled(value)
	interfacePanel:getChildById('floorFadingLabel'):setEnabled(value)
	interfacePanel:getChildById('floorFadingLabel2'):setEnabled(value)  
  end