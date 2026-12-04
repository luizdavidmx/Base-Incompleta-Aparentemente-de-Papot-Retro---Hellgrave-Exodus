sideButtonsWindow = nil
skillsButtonTab = nil
battleButtonTab = nil
vipButtonTab = nil
storeButtonTab = nil
resizeButtonTab = nil
taskButtonTab = nil
guildButtonTab = nil
trainerButtonTab = nil
huntButtonTab = nil
passeButtonTab = nil
buyButtonTab = nil
optionsButtonTab = nil
exitButtonTab = nil

function init()
	sideButtonsWindow = g_ui.loadUI("sidebuttons", modules.game_interface.getMainRightPanel())
	sideButtonsWindow.forceHideScrollBar = true
	sideButtonsWindow.ignoreExpandingHeight = true

	sideButtonsWindow:disableResize()
	sideButtonsWindow:setHeight(205)
	sideButtonsWindow:setContentMinimumHeight(205)
	sideButtonsWindow:setContentMaximumHeight(205)
	sideButtonsWindow:getChildById("miniwindowScrollBar"):hide()

	skillsButtonTab = sideButtonsWindow:recursiveGetChildById("skillsButtonTab")
	battleButtonTab = sideButtonsWindow:recursiveGetChildById("battleButtonTab")
	vipButtonTab = sideButtonsWindow:recursiveGetChildById("vipButtonTab")
	storeButtonTab = sideButtonsWindow:recursiveGetChildById("storeButtonTab")
	resizeButtonTab = sideButtonsWindow:recursiveGetChildById("resizeButtonTab")

	taskButtonTab = sideButtonsWindow:recursiveGetChildById("taskButtonTab")
	guildButtonTab = sideButtonsWindow:recursiveGetChildById("guildButtonTab")

	trainerButtonTab = sideButtonsWindow:recursiveGetChildById("trainerButtonTab")
	huntButtonTab = sideButtonsWindow:recursiveGetChildById("huntButtonTab")

	passeButtonTab = sideButtonsWindow:recursiveGetChildById("passeButtonTab")
	buyButtonTab = sideButtonsWindow:recursiveGetChildById("buyButtonTab")
	optionsButtonTab = sideButtonsWindow:recursiveGetChildById("optionsButtonTab")
	exitButtonTab = sideButtonsWindow:recursiveGetChildById("exitButtonTab")

	local raritymarketButtonTab = sideButtonsWindow:recursiveGetChildById("raritymarketButtonTab")
	if raritymarketButtonTab then
		if raritymarketButtonTab.highlight then
			raritymarketButtonTab.highlight:setVisible(true)
		end
		if raritymarketButtonTab.brightButton then
			raritymarketButtonTab.brightButton:setVisible(true)
		end
	end

	sideButtonsWindow:setup()
	connect(g_game, { onGameStart = onSideButtonsGameStart })
end

function onSideButtonsGameStart()
	if sideButtonsWindow and sideButtonsWindow.applySavedLayout then
		sideButtonsWindow:applySavedLayout()
	end
end

function toggleResize()
	local minimizedHeight = 30
	local maximizedHeight = 205

	if sideButtonsWindow:getHeight() <= minimizedHeight + 2 then
		sideButtonsWindow:setHeight(maximizedHeight)
		sideButtonsWindow:setContentMinimumHeight(maximizedHeight)
		sideButtonsWindow:setContentMaximumHeight(maximizedHeight)

		passeButtonTab:show()
		buyButtonTab:show()
		optionsButtonTab:show()
		exitButtonTab:show()
		skillsButtonTab:show()
		battleButtonTab:show()
		vipButtonTab:show()
		taskButtonTab:show()
		guildButtonTab:show()
		trainerButtonTab:show()
		huntButtonTab:show()

		resizeButtonTab:setImageSource('/images/topbuttons/button_shrink')
		resizeButtonTab:setImageClip({0, 0, 44, 20})
	else
		sideButtonsWindow:setHeight(minimizedHeight)
		sideButtonsWindow:setContentMinimumHeight(minimizedHeight)
		sideButtonsWindow:setContentMaximumHeight(minimizedHeight)

		passeButtonTab:hide()
		buyButtonTab:hide()
		optionsButtonTab:hide()
		exitButtonTab:hide()
		skillsButtonTab:hide()
		battleButtonTab:hide()
		vipButtonTab:hide()
		taskButtonTab:hide()
		guildButtonTab:hide()
		trainerButtonTab:hide()
		huntButtonTab:hide()

		resizeButtonTab:setImageSource('/images/topbuttons/button_enlarge')
		resizeButtonTab:setImageClip({0, 0, 44, 20})
	end
end

function terminate()
	disconnect(g_game, { onGameStart = onSideButtonsGameStart })
	taskButtonTab:destroy()
	guildButtonTab:destroy()
	storeButtonTab:destroy()
	resizeButtonTab:destroy()
	optionsButtonTab:destroy()
	exitButtonTab:destroy()
	skillsButtonTab:destroy()
	battleButtonTab:destroy()
	vipButtonTab:destroy()
	trainerButtonTab:destroy() -- trainer
	huntButtonTab:destroy() -- hunt
	sideButtonsWindow:destroy()
end

function wiki()
  g_platform.openUrl('https://myproject.com.br/wiki')
end