Icons = {}
Icons[PlayerStates.Poison] = { tooltip = tr('You are poisoned'), path = '/images/game/states/poisoned', id = 'condition_poisoned' }
Icons[PlayerStates.Burn] = { tooltip = tr('You are burning'), path = '/images/game/states/burning', id = 'condition_burning' }
Icons[PlayerStates.Energy] = { tooltip = tr('You are electrified'), path = '/images/game/states/electrified', id = 'condition_electrified' }
Icons[PlayerStates.Drunk] = { tooltip = tr('You are drunk'), path = '/images/game/states/drunk', id = 'condition_drunk' }
Icons[PlayerStates.ManaShield] = { tooltip = tr('You are protected by a magic shield'), path = '/images/game/states/magic_shield', id = 'condition_magic_shield' }
Icons[PlayerStates.Paralyze] = { tooltip = tr('You are paralysed'), path = '/images/game/states/slowed', id = 'condition_slowed' }
Icons[PlayerStates.Haste] = { tooltip = tr('You are hasted'), path = '/images/game/states/haste', id = 'condition_haste' }
Icons[PlayerStates.Swords] = { tooltip = tr('You may not logout during a fight'), path = '/images/game/states/logout_block', id = 'condition_logout_block' }
Icons[PlayerStates.Drowning] = { tooltip = tr('You are drowning'), path = '/images/game/states/drowning', id = 'condition_drowning' }
Icons[PlayerStates.Freezing] = { tooltip = tr('You are freezing'), path = '/images/game/states/freezing', id = 'condition_freezing' }
Icons[PlayerStates.Dazzled] = { tooltip = tr('You are dazzled'), path = '/images/game/states/dazzled', id = 'condition_dazzled' }
Icons[PlayerStates.Cursed] = { tooltip = tr('You are cursed'), path = '/images/game/states/cursed', id = 'condition_cursed' }
Icons[PlayerStates.PartyBuff] = { tooltip = tr('You are strengthened'), path = '/images/game/states/strengthened', id = 'condition_strengthened' }
Icons[PlayerStates.PzBlock] = { tooltip = tr('You may not logout or enter a protection zone'), path = '/images/game/states/protection_zone_block', id = 'condition_protection_zone_block' }
Icons[PlayerStates.Pz] = { tooltip = tr('You are within a protection zone'), path = '/images/game/states/protection_zone', id = 'condition_protection_zone' }
Icons[PlayerStates.Bleeding] = { tooltip = tr('You are bleeding'), path = '/images/game/states/bleeding', id = 'condition_bleeding' }
Icons[PlayerStates.Hungry] = { tooltip = tr('You are hungry'), path = '/images/game/states/hungry', id = 'condition_hungry' }

InventorySlotStyles = {
  [InventorySlotHead] = "HeadSlot",
  [InventorySlotNeck] = "NeckSlot",
  [InventorySlotBack] = "BackSlot",
  [InventorySlotBody] = "BodySlot",
  [InventorySlotRight] = "RightSlot",
  [InventorySlotLeft] = "LeftSlot",
  [InventorySlotLeg] = "LegSlot",
  [InventorySlotFeet] = "FeetSlot",
  [InventorySlotFinger] = "FingerSlot",
  [InventorySlotAmmo] = "AmmoSlot"
}

OPEN_PVP_OPCODE = 108

inventoryWindow = nil
inventoryPanel = nil
inventoryButton = nil
openPvpWorld = false

combatControlsWindow = nil
fightOffensiveBox = nil
fightBalancedBox = nil
fightDefensiveBox = nil
standModeButton = nil
chaseModeButton = nil
safeFightButton = nil
fightModeRadioGroup = nil
buttonPvp = nil
expertButton = nil
chaseModeRadioGroup = nil
whiteDoveBox = nil
whiteHandBox = nil
yellowHandBox = nil
redFistBox = nil
pvpModeRadioGroup = nil
pvpModesPanel = nil
soulLabel = nil
capLabel = nil
conditionPanel = nil

varPz = false

function init()
  connect(LocalPlayer, {
    onInventoryChange = onInventoryChange,
    onBlessingsChange = onBlessingsChange
  })
  connect(g_game, { onGameStart = refresh })

  g_keyboard.bindKeyDown("Ctrl+I", toggle)

  inventoryWindow = g_ui.loadUI("inventory", modules.game_interface.getMainRightPanel())
  inventoryWindow.forceHideScrollBar = true
  inventoryWindow.ignoreExpandingHeight = true
  inventoryWindow:getChildById("miniwindowScrollBar"):hide()
  inventoryWindow:disableResize()
  inventoryWindow:setContentMinimumHeight(183)
  inventoryWindow:setContentMaximumHeight(183)
  inventoryWindow:setHeight(183)

  inventoryPanel = inventoryWindow:getChildById("contentsPanel"):getChildById("inventoryPanel")

  if not inventoryWindow.forceOpen then
    inventoryButton = modules.client_topmenu.addRightGameToggleButton("inventoryButton", tr("Inventory") .. " (Ctrl+I)", "/images/topbuttons/inventory", toggle)
    inventoryButton:setOn(true)
  end

  fightOffensiveBox = inventoryWindow:recursiveGetChildById('fightOffensiveBox')
  fightBalancedBox = inventoryWindow:recursiveGetChildById('fightBalancedBox')
  fightDefensiveBox = inventoryWindow:recursiveGetChildById('fightDefensiveBox')

  standModeButton = inventoryWindow:recursiveGetChildById("standModeBox")
  chaseModeButton = inventoryWindow:recursiveGetChildById('chaseModeBox')

  safeFightButton = inventoryWindow:recursiveGetChildById('safeFightBox')
  buttonPvp = inventoryWindow:recursiveGetChildById('buttonPvp')
  expertButton = inventoryWindow:recursiveGetChildById('expertButton')

  whiteDoveBox = inventoryWindow:recursiveGetChildById('whiteDoveBox')
  whiteHandBox = inventoryWindow:recursiveGetChildById('whiteHandBox')
  yellowHandBox = inventoryWindow:recursiveGetChildById('yellowHandBox')
  redFistBox = inventoryWindow:recursiveGetChildById('redFistBox')
  pvpModesPanel = inventoryWindow:recursiveGetChildById('pvpModesPanel')

  fightModeRadioGroup = UIRadioGroup.create()
  fightModeRadioGroup:addWidget(fightOffensiveBox)
  fightModeRadioGroup:addWidget(fightBalancedBox)
  fightModeRadioGroup:addWidget(fightDefensiveBox)

  chaseModeRadioGroup = UIRadioGroup.create()
  chaseModeRadioGroup:addWidget(standModeButton)
  chaseModeRadioGroup:addWidget(chaseModeButton)

  if whiteDoveBox and whiteHandBox and yellowHandBox and redFistBox then
    pvpModeRadioGroup = UIRadioGroup.create()
    pvpModeRadioGroup:addWidget(whiteDoveBox)
    pvpModeRadioGroup:addWidget(whiteHandBox)
    pvpModeRadioGroup:addWidget(yellowHandBox)
    pvpModeRadioGroup:addWidget(redFistBox)
    whiteDoveBox:setTooltip(tr('You may not attack unmarked players'))
    whiteHandBox:setTooltip(tr('You may attack any player'))
    yellowHandBox:setTooltip(tr('You automatically attack skulled players'))
    redFistBox:setTooltip(tr('You automatically attack any player'))
    connect(pvpModeRadioGroup, {
      onSelectionChange = onSetPVPMode
    })
  end

	connect(fightModeRadioGroup, {
		onSelectionChange = onSetFightMode
	})
	connect(chaseModeRadioGroup, {
		onSelectionChange = onSetChaseMode
	})
  if safeFightButton then
    connect(safeFightButton, {
      onCheckChange = onSetSafeFight
    })
  end
  if buttonPvp then
    connect(buttonPvp, {
      onClick = onClickPvpButton
    })
  end
  if expertButton then
    connect(expertButton, {
      onCheckChange = onToggleExpert
    })
    expertButton:setEnabled(false)
    expertButton:setImageSource('/images/game/combatmodes/button-expert-disabled')
  end

  connect(g_game, {
    onGameStart = online,
    onGameEnd = offline,
    onFightModeChange = updateFightChase,
    onChaseModeChange = updateFightChase,
    onPVPModeChange = updatePvpHands,
    onExpertPvpModeChange = onExpertPvpModeChange,
    onWalk = check,
    onAutoWalk = check
  })

  connect(LocalPlayer, { onOutfitChange = onOutfitChange })

  if g_game.isOnline() then
    online()
  end

  soulLabel = inventoryWindow:recursiveGetChildById('soulLabel')
  capLabel = inventoryWindow:recursiveGetChildById('capLabel')
  conditionPanel = inventoryWindow:recursiveGetChildById('conditionPanel')

  connect(LocalPlayer, { 
    onStatesChange = onStatesChange,
    onSoulChange = onSoulChange,
    onFreeCapacityChange = onFreeCapacityChange 
  })

  refresh()
  inventoryWindow:setup()
end

function terminate()
  disconnect(LocalPlayer, {
    onInventoryChange = onInventoryChange,
    onBlessingsChange = onBlessingsChange
  })
  disconnect(g_game, { onGameStart = refresh })

  g_keyboard.unbindKeyDown('Ctrl+I')

  -- controls
  if g_game.isOnline() then
    offline()
  end

  fightModeRadioGroup:destroy()
  chaseModeRadioGroup:destroy()
  if pvpModeRadioGroup then
    pvpModeRadioGroup:destroy()
  end
  disconnect(g_game, {
    onGameStart = online,
    onGameEnd = offline,
    onFightModeChange = updateFightChase,
    onChaseModeChange = updateFightChase,
    onPVPModeChange   = updatePvpHands,
    onExpertPvpModeChange = onExpertPvpModeChange,
    onWalk = check,
    onAutoWalk = check
  })

  disconnect(LocalPlayer, { onOutfitChange = onOutfitChange })
  -- controls end
  -- status
  disconnect(LocalPlayer, { onStatesChange = onStatesChange,
                         onSoulChange = onSoulChange,
                         onFreeCapacityChange = onFreeCapacityChange })
  -- status end

  inventoryWindow:destroy()
  if inventoryButton then
    inventoryButton:destroy()
  end
end

function toggleAdventurerStyle(hasBlessing)
  for slot = InventorySlotFirst, InventorySlotLast do
    local itemWidget = inventoryPanel:getChildById('slot' .. slot)
    if itemWidget then
      itemWidget:setOn(hasBlessing)
    end
  end
end

function refresh()
  local player = g_game.getLocalPlayer()
  for i = InventorySlotFirst, InventorySlotLast do
    if g_game.isOnline() then
      onInventoryChange(player, i, player:getInventoryItem(i))
    else
      onInventoryChange(player, i, nil)
    end
    toggleAdventurerStyle(player and Bit.hasBit(player:getBlessings(), Blessings.Adventurer) or false)
  end
  if player then
    onSoulChange(player, player:getSoul())
    onFreeCapacityChange(player, player:getFreeCapacity())
    onStatesChange(player, player:getStates(), 0)
  end
end

function toggle()
  if not inventoryButton then
    return
  end
  if inventoryButton:isOn() then
    inventoryWindow:close()
    inventoryButton:setOn(false)
  else
    inventoryWindow:open()
    inventoryButton:setOn(true)
  end
end

function onMiniWindowClose()
  if not inventoryButton then
    return
  end
  inventoryButton:setOn(false)
end

-- hooked events
function onInventoryChange(player, slot, item, oldItem)
  if slot > InventorySlotLast then return end

  local itemWidget = inventoryPanel:getChildById('slot' .. slot)
  if item then
    itemWidget:setStyle('InventoryItem')
    itemWidget:setItem(item)
  else
    itemWidget:setStyle(InventorySlotStyles[slot])
    itemWidget:setItem(nil)
  end

  g_game.updateRarityFrames(itemWidget, item and item:getRarityId() or 0)
end


function onBlessingsChange(player, blessings, oldBlessings)
  local hasAdventurerBlessing = Bit.hasBit(blessings, Blessings.Adventurer)
  if hasAdventurerBlessing ~= Bit.hasBit(oldBlessings, Blessings.Adventurer) then
    toggleAdventurerStyle(hasAdventurerBlessing)
  end
end


updatingCombatControls = false

function updateFightChase()
	if updatingCombatControls then
		return
	end
	updatingCombatControls = true

	local fightMode = g_game.getFightMode()
	if fightMode == FightOffensive then
		fightModeRadioGroup:selectWidget(fightOffensiveBox)
	elseif fightMode == FightBalanced then
		fightModeRadioGroup:selectWidget(fightBalancedBox)
	else
		fightModeRadioGroup:selectWidget(fightDefensiveBox)
	end

	local chaseMode = g_game.getChaseMode()
	if chaseMode == DontChase then
		chaseModeRadioGroup:selectWidget(standModeButton)
	else
		chaseModeRadioGroup:selectWidget(chaseModeButton)
	end

	updatingCombatControls = false
end

function updatePvpHands()
	if updatingCombatControls then
		return
	end
	updatingCombatControls = true
	if g_game.getFeature(GamePVPMode) and pvpModeRadioGroup then
		local pvpWidget = getPVPBoxByMode(g_game.getPVPMode())
		if pvpWidget then
			pvpModeRadioGroup:selectWidget(pvpWidget)
		end
	end
	updatingCombatControls = false
end

-- controls
function update()
	updateFightChase()
	updatePvpHands()
end

function check()
	if modules.client_options.getOption("autoChaseOverride") and g_game.isAttacking() and g_game.getChaseMode() == ChaseOpponent then
		g_game.setChaseMode(DontChase)
	end
end


function online()
	if inventoryWindow and inventoryWindow.applySavedLayout then
		inventoryWindow:applySavedLayout()
	end
	if inventoryWindow.minimizeButton:isOn() then
		inventoryWindow:maximize()
	end
	setInventoryHeight(INVENTORY_HEIGHT_CLOSED)
	local player = g_game.getLocalPlayer()
  local lastCombatControls = g_settings.getNode('LastCombatControls')
  local restoredPvpButton = false
  if player then
    local char = g_game.getCharacterName()

    if not table.empty(lastCombatControls) then
      if lastCombatControls[char] then
        g_game.setFightMode(lastCombatControls[char].fightMode)
        g_game.setChaseMode(lastCombatControls[char].chaseMode)
        g_game.setSafeFight(lastCombatControls[char].safeFight)
        if lastCombatControls[char].pvpMode then
          g_game.setPVPMode(lastCombatControls[char].pvpMode)
        end
        if buttonPvp then
          local pvpOn = lastCombatControls[char].pvpButtonOn
          if pvpOn == nil then
            pvpOn = not lastCombatControls[char].safeFight
          end
          buttonPvp:setOn(pvpOn == true)
          g_game.setSafeFight(not (pvpOn == true))
          restoredPvpButton = true
        end
      end
    end
  end

  if buttonPvp and not restoredPvpButton then
    buttonPvp:setOn(not g_game.isSafeFight())
  end

  updateOpenPvpControls()
  update()
  scheduleEvent(function()
    updateOpenPvpControls()
    update()
  end, 250)
  scheduleEvent(function()
    updateOpenPvpControls()
    update()
  end, 800)
end

function offline()
  openPvpWorld = false
  local lastCombatControls = g_settings.getNode('LastCombatControls')
  if not lastCombatControls then
    lastCombatControls = {}
  end

  conditionPanel:destroyChildren()

  local player = g_game.getLocalPlayer()
  if player then
    local char = g_game.getCharacterName()
    lastCombatControls[char] = {
      fightMode = g_game.getFightMode(),
      chaseMode = g_game.getChaseMode(),
      safeFight = g_game.isSafeFight(),
      pvpButtonOn = buttonPvp and buttonPvp:isOn() or false,
      expertPvp = expertButton and expertButton:isChecked() or false
    }

    if g_game.getFeature(GamePVPMode) then
      lastCombatControls[char].pvpMode = g_game.getPVPMode()
    end

    -- save last combat control settings
    g_settings.setNode('LastCombatControls', lastCombatControls)
  end
end

function onSetFightMode(self, selectedFightButton)
  if selectedFightButton == nil then return end
  local buttonId = selectedFightButton:getId()
  local fightMode
  if buttonId == 'fightOffensiveBox' then
    fightMode = FightOffensive
  elseif buttonId == 'fightBalancedBox' then
    fightMode = FightBalanced
  else
    fightMode = FightDefensive
  end
  g_game.setFightMode(fightMode)
end

function onSetChaseMode(self, selectedChaseButton)
	if selectedChaseButton == nil then
		return
	end

	local buttonId = selectedChaseButton:getId()
	local chaseMode

	if buttonId == "standModeBox" then
		chaseMode = DontChase
	else
		chaseMode = ChaseOpponent
	end

	g_game.setChaseMode(chaseMode)
end

function onSetSafeFight(self, checked)
	if updatingCombatControls then
		return
	end
	g_game.setSafeFight(not checked)
end

function onClickPvpButton()
  if not buttonPvp then
    return
  end
  local turningOn = not buttonPvp:isOn()
  buttonPvp:setOn(turningOn)
  g_game.setSafeFight(not turningOn)
end

function isOpenPvpWorld()
  if openPvpWorld then
    return true
  end
  if not g_game.getExpertPvpMode then
    return false
  end
  local enabled = g_game.getExpertPvpMode()
  return enabled == true or enabled == 1
end

function onOpenPvpOpcode(protocol, opcode, buffer)
  local value = tostring(buffer or "")
  openPvpWorld = (value == "1" or value == "true")
  if openPvpWorld and expertButton then
    local char = g_game.getCharacterName()
    local lastCombatControls = g_settings.getNode('LastCombatControls')
    if lastCombatControls and lastCombatControls[char] and lastCombatControls[char].expertPvp then
      expertButton:setChecked(true)
    end
  end
  updateOpenPvpControls()
  update()
end

function onExpertPvpModeChange(enabled)
  if enabled == true or enabled == 1 then
    openPvpWorld = true
  elseif enabled == false or enabled == 0 then
    openPvpWorld = false
  end
  updateOpenPvpControls()
end

INVENTORY_HEIGHT_CLOSED = 175
INVENTORY_HEIGHT_EXPERT = 175

function setInventoryHeight(height)
  if not inventoryWindow then
    return
  end
  inventoryWindow:setContentMinimumHeight(height)
  inventoryWindow:setContentMaximumHeight(height)
  inventoryWindow:setHeight(height)
end

function setExpertPvpVisible(visible)
  if pvpModesPanel then
    pvpModesPanel:setVisible(visible)
  end
  if whiteDoveBox then whiteDoveBox:setVisible(visible) end
  if whiteHandBox then whiteHandBox:setVisible(visible) end
  if yellowHandBox then yellowHandBox:setVisible(visible) end
  if redFistBox then redFistBox:setVisible(visible) end
  setInventoryHeight(visible and INVENTORY_HEIGHT_EXPERT or INVENTORY_HEIGHT_CLOSED)
end

function refreshExpertButtonImage()
  if not expertButton then
    return
  end
  expertButton:setImageClip(torect('0 0 20 20'))
  if not isOpenPvpWorld() then
    expertButton:setImageSource('/images/game/combatmodes/button-expert-disabled')
    return
  end
  if expertButton:isChecked() then
    expertButton:setImageSource('/images/game/combatmodes/button-expert-down')
  else
    expertButton:setImageSource('/images/game/combatmodes/button-expert-up')
  end
end

function updateOpenPvpControls()
  local openPvp = isOpenPvpWorld()
  if expertButton then
    expertButton:setEnabled(openPvp)
    if not openPvp then
      expertButton:setChecked(false)
    end
    refreshExpertButtonImage()
  end
  setExpertPvpVisible(openPvp and expertButton and expertButton:isChecked())
end

function onToggleExpert(self, checked)
  if not isOpenPvpWorld() then
    setExpertPvpVisible(false)
    if expertButton then
      expertButton:setChecked(false)
      refreshExpertButtonImage()
    end
    return
  end
  refreshExpertButtonImage()
  setExpertPvpVisible(checked)
end


function onSetPVPMode(self, selectedPVPButton)
  if selectedPVPButton == nil or updatingCombatControls then
    return
  end

  local buttonId = selectedPVPButton:getId()
  local pvpMode = PVPWhiteDove
  if buttonId == 'whiteDoveBox' then
    pvpMode = PVPWhiteDove
  elseif buttonId == 'whiteHandBox' then
    pvpMode = PVPWhiteHand
  elseif buttonId == 'yellowHandBox' then
    pvpMode = PVPYellowHand
  elseif buttonId == 'redFistBox' then
    pvpMode = PVPRedFist
  end

  g_game.setPVPMode(pvpMode)
  if buttonPvp then
    g_game.setSafeFight(not buttonPvp:isOn())
  end
end

function getPVPBoxByMode(mode)
  local widget = nil
  if mode == PVPWhiteDove then
    widget = whiteDoveBox
  elseif mode == PVPWhiteHand then
    widget = whiteHandBox
  elseif mode == PVPYellowHand then
    widget = yellowHandBox
  elseif mode == PVPRedFist then
    widget = redFistBox
  end
  return widget
end

function onClickMinimizeButton(widget)
	widget:getParent():getParent().minimizeButton:onClick()
end

function toggleIcon(bitChanged)
  local icon = conditionPanel:getChildById(Icons[bitChanged].id)
  if icon then
    icon:destroy()
  else
    icon = loadIcon(bitChanged)
    icon:setParent(conditionPanel)
  end
end

function loadIcon(bitChanged)
  local icon = g_ui.createWidget('ConditionWidget', conditionPanel)
  icon:setId(Icons[bitChanged].id)
  icon:setImageSource(Icons[bitChanged].path)
  icon:setTooltip(Icons[bitChanged].tooltip)
  return icon
end

function onSoulChange(localPlayer, soul)
  if not soul then return end
  -- soulLabel:setText(tr('Soul') .. ':\n' .. soul)
end

function onFreeCapacityChange(player, freeCapacity)
  if not freeCapacity then return end
  if freeCapacity > 99 then
    freeCapacity = math.floor(freeCapacity * 10) / 10
  end
  if freeCapacity > 999 then
    freeCapacity = math.floor(freeCapacity)
  end
  if freeCapacity > 99999 then
    freeCapacity = math.min(9999, math.floor(freeCapacity/1000)) .. "k"
  end
  capLabel:setText(tr('Cap') .. ':\n' .. freeCapacity)
end

function onStatesChange(localPlayer, now, old)
  varPz = bit32.band(now, PlayerStates.Pz) ~= 0

  for state, iconData in pairs(Icons) do
    local icon = conditionPanel:getChildById(iconData.id)
    local hasState = bit32.band(now, state) ~= 0

    if hasState and not icon then
      icon = loadIcon(state)
      icon:setParent(conditionPanel)
    elseif not hasState and icon then
      icon:destroy()
    end
  end
end

function checkPz()
  return varPz
end
