local config = {
  checkBlanks = false,
  blankId = 2260,
  checkSoul = false,
  loopInterval = 20,
  eatInterval = 30,
  defaultSayChannel = 1,
  useHotkey = true,
  ringIds = {3052, 3098}, -- Life Ring, Ring of Healing
}

local customSoul = {
  ['adori gran'] = 3,
  ['adori gran flam'] = 4,
}

local lastSoul = 0

tWindow = nil
tButton = nil
tSettingsFile = nil
tSettings = {}
tLoop = nil
wandLoop = nil
wandRetryEvents = {}
wandTraining = false
wandTextModes = {}

local function onExerciseTrainMessage(mode, message)
  if type(message) ~= 'string' or message == '' then
    return
  end

  local msg = message:lower()
  if msg:find('you started training', 1, true) or msg:find('you are already training', 1, true) then
    wandTraining = true
    return
  end

  if msg:find('your training has stopped', 1, true)
      or msg:find('you are too far', 1, true)
      or msg:find('your training weapon vanished', 1, true)
      or msg:find('get closer to the dummy', 1, true)
      or msg:find('use this on a training dummy', 1, true)
      or msg:find('already being used by 2 players', 1, true) then
    wandTraining = false
  end
end

local function bindExerciseTrainMessages()
  unbindExerciseTrainMessages()

  local modes = {
    MessageModes.Failure,
    MessageModes.Game,
    MessageModes.Status,
    MessageModes.Look,
    MessageModes.Warning,
    MessageModes.HotkeyUse
  }

  for _, mode in ipairs(modes) do
    if registerMessageMode(mode, onExerciseTrainMessage) then
      table.insert(wandTextModes, mode)
    end
  end
end

function unbindExerciseTrainMessages()
  for _, mode in ipairs(wandTextModes) do
    unregisterMessageMode(mode, onExerciseTrainMessage)
  end
  wandTextModes = {}
end

function init()
  connect(g_game, {
    onGameStart = online,
    onGameEnd = offline
  })

  bindExerciseTrainMessages()

  tWindow = g_ui.loadUI('trainer', g_ui.getRootWidget())

  tButton = modules.client_topmenu.addRightGameToggleButton('trainer', tr('Trainer'), '/images/topbuttons/inventory', toggleWindow, false, 15)
  tButton:setOn(tWindow:isVisible())

  g_keyboard.bindKeyDown('Ctrl+T', toggleWindow)

  if g_game.isOnline() then
    online()
  end
end

function terminate()
  disconnect(g_game, {
    onGameStart = online,
    onGameEnd = offline
  })

  g_keyboard.unbindKeyDown('Ctrl+T')

  unbindExerciseTrainMessages()
  offline()
  destroy()
end

function online()
  load()
  retryWandAfterLogin()
end

function offline()
  wandTraining = false
  save()
  stopLoop()
  destroyInput()
end

function load()
  tSettingsFile = modules.client_profiles.getSettingsFilePath("trainer.json")

  if g_resources.fileExists(tSettingsFile) then
    local status, result = pcall(function()
      return json.decode(g_resources.readFileContents(tSettingsFile))
    end)

    if not status then
      return g_logger.error("Error while reading trainer settings file. Details: " .. result)
    end

    tSettings = result or {}
  else
    tSettings = {}
  end

  setOptions()
  setOn(tSettings.enabled, true)

  hide()
end

function save()
  if not tSettingsFile then
    return
  end

  local status, result = pcall(function()
    return json.encode(tSettings, 2)
  end)

  if not status then
    return g_logger.error("Error while saving trainer settings. Data won't be saved. Details: " .. result)
  end

  if result:len() > 100 * 1024 * 1024 then
    return g_logger.error("Something went wrong, file is above 100MB, won't be saved")
  end

  g_resources.writeFileContents(tSettingsFile, result)
end

function show()
  tWindow:show()
  tButton:setOn(true)
  bindFoodDrop()
end

function hide()
  tWindow:hide()
  tButton:setOn(false)
end

function toggleWindow()
  if tWindow:isVisible() then
    hide()
  else
    show()
  end
end

function destroy()
  if tButton then
    tButton:destroy()
    tButton = nil
  end

  destroyInput()
end

function destroyInput()
  local rw = g_ui.getRootWidget()
  if rw then
    local widget = rw['TrainerAddSpell']
    if widget then
      widget:destroy()
    end

    local picker = rw['trainerSpellPicker']
    if picker then
      picker:destroy()
    end
  end
end

function setOn(enabled, login)
  tSettings.enabled = enabled and true or false

  local bt = tWindow:recursiveGetChildById("enableButton")
  if bt then
    bt:setOn(tSettings.enabled)
  end

  stopLoop()

  if tSettings.enabled then
    if not login then
      mainLoop()
    end
    startLoop()
  end

  save()
end

function toggle()
  setOn(not tSettings.enabled)
end

local dummyIds = {25097, 25099, 25094, 25101, 27750, 27757, 28184}
local wandIds = {25079, 25085, 25091, 25090, 25086, 25103, 25102, 25104, 25078, 25089, 25083, 25092, 25081, 25093, 25087, 25084, 25077, 25088, 25082, 25076, 25080, 25803}

local function isExerciseDummy(thing)
  if not thing or not thing.getId then
    return false
  end

  if table.find(dummyIds, thing:getId()) then
    return true
  end

  local name = thing.getName and thing:getName()
  if type(name) == 'string' and name ~= '' then
    name = name:lower()
    if name:find('exercise dummy', 1, true) or name:find('training dummy', 1, true) then
      return true
    end
  end

  return false
end

function findNearbyDummy()
  local p = g_game.getLocalPlayer()
  if not p then
    return nil
  end

  local pos = p:getPosition()
  if not pos or not pos.x or not pos.y or not pos.z then
    return nil
  end

  for dx = -1, 1 do
    for dy = -1, 1 do
      local tile = g_map.getTile({x = pos.x + dx, y = pos.y + dy, z = pos.z})
      if tile then
        local items = tile.getItems and tile:getItems()
        if items then
          for _, item in ipairs(items) do
            if isExerciseDummy(item) then
              return item
            end
          end
        end

        local top = tile:getTopUseThing()
        if isExerciseDummy(top) then
          return top
        end
      end
    end
  end

  return nil
end

function findWand()
  local player = g_game.getLocalPlayer()
  if not player then
    return nil
  end

  for _, id in ipairs(wandIds) do
    local item = player:getItem(id)
    if item then
      return item
    end
  end

  for _, cont in pairs(g_game.getContainers()) do
    for _, item in ipairs(cont:getItems()) do
      if table.find(wandIds, item:getId()) then
        return item
      end
    end
  end

  return nil
end

function autoWand()
  local dummy = findNearbyDummy()
  if not dummy then
    wandTraining = false
    return
  end

  if wandTraining then
    return
  end

  local wand = findWand()
  if not wand then
    return
  end

  wandTraining = true
  g_game.useWith(wand, dummy)
end

local checks = {'checkMT', 'checkRM', 'checkIdle', 'checkFood', 'checkUseWand', 'checkLifeRing', 'checkAutoReconnect'}
local percents = {'manaMT', 'manaRM'}
local spells = {'spellMT', 'spellRM'}

local function roundPercent(value)
  value = tonumber(value) or 0
  value = math.floor((value / 10) + 0.5) * 10
  if value < 10 then value = 10 end
  if value > 100 then value = 100 end
  return value
end

local function getSpellIconSource(spellData)
  if type(spellData) ~= 'table' or not spellData.icon then
    return nil, nil
  end

  local spellSettings = (modules.gamelib and modules.gamelib.SpelllistSettings) or SpelllistSettings
  local settings = spellSettings and spellSettings['Default']
  if not settings or not settings.iconFile then
    return nil, nil
  end

  if SpellIcons and SpellIcons[spellData.icon] and Spells and Spells.getImageClip then
    return settings.iconFile, Spells.getImageClip(SpellIcons[spellData.icon][1], 'Default')
  end

  return nil, nil
end

local function resolveSpellIconByWords(words)
  if not words or words == '' then
    return nil, nil
  end

  words = words:lower()

  local profiles = modules.gamelib and modules.gamelib.SpellInfo
  if not profiles then
    return nil, nil
  end

  for _, spellList in pairs(profiles) do
    for _, spellData in pairs(spellList) do
      if spellData.words and spellData.words:lower() == words then
        return getSpellIconSource(spellData)
      end
    end
  end

  return nil, nil
end

local function updateSpellDisplay(id)
  local label = tWindow:recursiveGetChildById(id .. 'Label')
  if label then
    label:setText(tSettings[id])
  end

  local slot = tWindow:recursiveGetChildById(id)
  if slot then
    slot:setTooltip(tSettings[id])

    if slot.icon then
      local source, clip = resolveSpellIconByWords(tSettings[id])
      if source then
        slot.icon:setImageSource(source)
        slot.icon:setImageClip(clip)
      else
        slot.icon:setImageSource('')
      end
    end
  end
end

function setOptions()
  tSettings.spellMT = tSettings.spellMT or 'utevo lux'
  tSettings.manaMT = roundPercent(tSettings.manaMT or 90)
  tSettings.spellRM = tSettings.spellRM or 'adori gran'
  tSettings.manaRM = roundPercent(tSettings.manaRM or 80)

  normalizeFoodList()

  for _, entry in pairs(checks) do
    local box = tWindow:recursiveGetChildById(entry)
    if box then
      box:setChecked(tSettings[entry] and true or false)
    end
  end

  for _, entry in pairs(percents) do
    local widget = tWindow:recursiveGetChildById(entry)
    if widget then
      widget:setCurrentOption(tSettings[entry] .. '%')
    end
  end

  for _, entry in pairs(spells) do
    updateSpellDisplay(entry)
  end

  refreshFoodList()
  bindFoodDrop()
end

function setOption(id, value)
  if string.find(id, "mana") then
    tSettings[id] = roundPercent(value)
  else
    tSettings[id] = value
  end

  save()

  if tSettings.enabled and g_game.isOnline() then
    mainLoop()
    if id == 'checkUseWand' then
      startWandLoop()
    end
  end
end

function isAutoReconnectEnabled()
  return tSettings.checkAutoReconnect and true or false
end

function openSpellPicker(id)
  destroyInput()

  local wantType = (id == 'spellRM') and 'Conjure' or 'Instant'

  local picker = g_ui.createWidget('TrainerSpellPicker', g_ui.getRootWidget())
  picker:show()
  picker:raise()
  picker:focus()
  picker:setText(id == 'spellRM' and tr('Choose a Rune Spell') or tr('Choose a Spell'))

  local profiles = modules.gamelib and modules.gamelib.SpellInfo
  local spellList = profiles and profiles['Default']
  local entries = {}

  if spellList then
    for spellName, spellData in pairs(spellList) do
      if spellData.type == wantType and spellData.words then
        table.insert(entries, {name = spellName, data = spellData})
      end
    end
  end

  table.sort(entries, function(a, b) return a.name < b.name end)

  for _, entry in ipairs(entries) do
    local row = g_ui.createWidget('TrainerSpellPickerRow', picker.spellList)
    row:setWidth(picker.spellList:getWidth())
    row.name:setText(entry.name .. ' (' .. entry.data.words .. ')')

    local source, clip = getSpellIconSource(entry.data)
    if source then
      row.icon:setImageSource(source)
      row.icon:setImageClip(clip)
    end

    local words = entry.data.words
    row.onClick = function()
      tSettings[id] = words
      updateSpellDisplay(id)
      save()
      picker:destroy()
    end
  end

  picker.manualButton.onClick = function()
    inputSpell(id)
  end
end

function inputSpell(id)
  destroyInput()

  tInput = g_ui.createWidget('TrainerAddSpell', g_ui.getRootWidget())
  tInput:show()
  tInput:raise()
  tInput:focus()
  tInput:setText(id == 'spellRM' and "Edit Spell for Rune Making" or "Edit Spell for Mana Training")

  tInput.text:setText(tSettings[id])
  tInput.text:setCursorPos(tSettings[id]:len())

  tInput.text.onTextChange = function(self, text)
    tInput.buttonOk:setEnabled(text:len() > 1)
  end

  local okFunc = function()
    tSettings[id] = tInput.text:getText()
    updateSpellDisplay(id)
    save()
    tInput:destroy()
  end

  local cancelFunc = function()
    tInput:destroy()
  end

  tInput.buttonOk.onClick = okFunc
  tInput.onEnter = okFunc
  tInput.buttonClose.onClick = cancelFunc
  tInput.onEscape = cancelFunc
end

function normalizeFoodList()
  if type(tSettings.foodIds) ~= 'table' then
    tSettings.foodIds = {}
  end

  local clean = {}
  local exists = {}

  for _, id in ipairs(tSettings.foodIds) do
    id = tonumber(id)
    if id and id > 0 and not exists[id] then
      table.insert(clean, id)
      exists[id] = true
    end
  end

  tSettings.foodIds = clean
end

function hasFoodId(id)
  normalizeFoodList()

  id = tonumber(id)
  if not id then
    return false
  end

  for _, foodId in ipairs(tSettings.foodIds) do
    if tonumber(foodId) == id then
      return true
    end
  end

  return false
end

function addFoodId(id)
  id = tonumber(id)
  if not id or id <= 0 then
    return
  end

  normalizeFoodList()

  if hasFoodId(id) then
    return
  end

  table.insert(tSettings.foodIds, id)

  refreshFoodList()
  bindFoodDrop()
  save()
end

function removeFoodId(id)
  id = tonumber(id)
  if not id then
    return
  end

  normalizeFoodList()

  for index, foodId in ipairs(tSettings.foodIds) do
    if tonumber(foodId) == id then
      table.remove(tSettings.foodIds, index)
      break
    end
  end

  refreshFoodList()
  bindFoodDrop()
  save()
end

function clearFoodList()
  tSettings.foodIds = {}
  refreshFoodList()
  bindFoodDrop()
  save()
end

function getDraggedFoodId(widget)
  if not widget then
    return nil
  end

  local item = widget.currentDragThing
  if not item or not item:isItem() then
    return nil
  end

  local id = item:getId()
  if id and id > 0 then
    return id
  end

  return nil
end

function bindFoodDrop()
  if not tWindow then
    return
  end

  local dropBox = tWindow:recursiveGetChildById('foodDropBox')
  local dropItem = tWindow:recursiveGetChildById('foodDropItem')

  local function dropCallback(self, widget, mousePos)
    local itemId = getDraggedFoodId(widget)

    if not itemId then
      displayErrorBox('Trainer', 'Drop a valid item here.')
      return false
    end

    addFoodId(itemId)
    return true
  end

  if dropBox then
    dropBox.onDrop = dropCallback
  end

  if dropItem then
    dropItem.onDrop = dropCallback
  end
end

function refreshFoodList()
  if not tWindow then
    return
  end

  normalizeFoodList()

  local list = tWindow:recursiveGetChildById('foodList')
  if not list then
    return
  end

  list:destroyChildren()

  for _, id in ipairs(tSettings.foodIds) do
    local row = g_ui.createWidget('TrainerFoodRow', list)
    if row then
      row:setWidth(list:getWidth())

      local itemWidget = row:recursiveGetChildById('foodItem')
      if itemWidget then
        itemWidget:setItemId(id)
        itemWidget:setItemCount(1)
      end

      local nameWidget = row:recursiveGetChildById('foodName')
      if nameWidget then
        nameWidget:setText('Food ID: ' .. id)
      end

      local removeButton = row:recursiveGetChildById('removeFood')
      if removeButton then
        removeButton.onClick = function()
          removeFoodId(id)
        end
      end
    end
  end

  local emptyLabel = tWindow:recursiveGetChildById('foodEmptyLabel')
  if emptyLabel then
    emptyLabel:setVisible(#tSettings.foodIds == 0)
  end
end

local RING_SLOT = 9 -- InventorySlotRing

function findRingInBackpack()
  for _, cont in pairs(g_game.getContainers()) do
    for _, item in ipairs(cont:getItems()) do
      if table.find(config.ringIds, item:getId()) then
        return item
      end
    end
  end

  return nil
end

function autoEquipLifeRing()
  local player = g_game.getLocalPlayer()
  if not player then
    return
  end

  -- so equipa se o slot estiver vazio
  local currentRing = player:getInventoryItem(RING_SLOT)
  if currentRing then
    return
  end

  local ring = findRingInBackpack()
  if not ring then
    return
  end

  g_game.move(ring, {x = 65535, y = RING_SLOT, z = 0}, 1)
end

local WAND_LOOP_INTERVAL = 4000

local function clearWandRetries()
  for _, eventId in ipairs(wandRetryEvents) do
    removeEvent(eventId)
  end
  wandRetryEvents = {}
end

function stopWandLoop()
  clearWandRetries()

  if wandLoop then
    removeEvent(wandLoop)
    wandLoop = nil
  end
end

function startWandLoop()
  stopWandLoop()

  if not tSettings.enabled or not tSettings.checkUseWand or not g_game.isOnline() then
    return
  end

  autoWand()
  wandLoop = cycleEvent(autoWand, WAND_LOOP_INTERVAL)
end

function retryWandAfterLogin()
  if not tSettings.enabled or not tSettings.checkUseWand then
    return
  end

  clearWandRetries()

  local delays = {500, 1500, 3000, 6000, 10000}
  for _, delay in ipairs(delays) do
    table.insert(wandRetryEvents, scheduleEvent(function()
      if tSettings.enabled and tSettings.checkUseWand and g_game.isOnline() then
        autoWand()
      end
    end, delay))
  end
end

function startLoop()
  if tLoop or not g_game.isOnline() then
    stopLoop()
  end

  tLoop = cycleEvent(mainLoop, config.loopInterval * 1000)
  startWandLoop()
end

function stopLoop()
  stopWandLoop()

  if tLoop then
    removeEvent(tLoop)
    tLoop = nil
  end
end

function say(text)
  g_game.talkChannel(config.defaultSayChannel, 0, text)
end

function getSpellSoul(spell, pSoul)
  local custom = customSoul[spell:lower()]
  if custom then
    return custom
  end

  local sp = Spells.getSpellByWords(spell:lower())
  if sp and sp.soul then
    return sp.soul
  end

  if lastSoul > 0 then
    return lastSoul - pSoul
  end

  return 4
end

local lastEat = 0

function tryEatFood(player)
  normalizeFoodList()

  if #tSettings.foodIds == 0 then
    return false
  end

  if config.useHotkey then
    for _, id in ipairs(tSettings.foodIds) do
      if player:getItemsCount(id) > 0 then
        g_game.useInventoryItem(id)
        return true
      end
    end

    return false
  end

  for _, cont in pairs(g_game.getContainers()) do
    for _, item in ipairs(cont:getItems()) do
      if hasFoodId(item:getId()) then
        g_game.use(item)
        return true
      end
    end
  end

  return false
end

function mainLoop()
  if not g_game.isOnline() or not tSettings.enabled then
    stopLoop()
    return
  end

  local player = g_game.getLocalPlayer()
  if not player then
    return
  end

  local set = tSettings

  if set.checkIdle then
    g_game.turn(math.random(0, 3))
  end

  if set.checkLifeRing then
    autoEquipLifeRing()
  end

  if set.checkFood and (lastEat + config.eatInterval < g_clock.seconds()) then
    lastEat = g_clock.seconds()
    tryEatFood(player)
  end

  local pMana = (player:getMana() / player:getMaxMana()) * 100

  if set.checkRM then
    if pMana >= tonumber(set.manaRM) then
      if not config.checkBlanks or player:getItemsCount(config.blankId) > 0 then
        local pSoul = player:getSoul()
        if not config.checkSoul or pSoul >= getSpellSoul(set.spellRM, pSoul) then
          lastSoul = pSoul
          return say(set.spellRM)
        end
      end
    end
  end

  if set.checkMT then
    if pMana >= tonumber(set.manaMT) then
      return say(set.spellMT)
    end
  end
end