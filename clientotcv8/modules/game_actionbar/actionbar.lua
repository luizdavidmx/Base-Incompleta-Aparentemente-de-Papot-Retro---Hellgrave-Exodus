local actionBars = {}
local settings = {}
local settingsFile = ""
local cachedSettings = nil
local window = nil
local mouseGrabberWidget = nil

local SPELL_COSTS_OPCODE = 112
local serverSpellCosts = {
  byWords = {},
  byName = {}
}

local boundActionbarCallbacks = {}
local actionbarHotkeyDelay = 150
local actionbarHotkeyDelayTo = {}

local unbindActionbarHotkey
local bindActionbarHotkey

local TYPE = {
  BLANK = 0,
  TEXT = 1,
  SPELL = 2,
  ITEM = 3
}

local ACTION = {
  BLANK = 0,
  EQUIP = 1,
  USE = 2,
  USE_SELF = 3,
  USE_TARGET = 4,
  USE_CROSS = 5
}

local function isTypingInConsole()
  return modules.game_console
    and modules.game_console.isChatEnabled
    and modules.game_console.isChatEnabled()
end

-- FIX: hotkey:len() == 1 only catches single-character key names (letters/numbers).
-- Named keys like "Space" or "Tab" have string length > 1, so they slipped past the
-- "chat is open" check in setupAction()'s callback wrapper, letting bound spells/items
-- keep firing off the Space key while the player was typing in the console.
local typingKeyNames = {
  Space = true,
  Tab = true
}

local function isTypingKeyCombo(keyCombo)
  return keyCombo:len() == 1 or typingKeyNames[keyCombo] == true
end

local function copyGroupIds(group)
  local ids = {}
  if type(group) ~= "table" then
    return ids
  end

  if group[1] ~= nil then
    for _, id in ipairs(group) do
      ids[#ids + 1] = id
    end
    return ids
  end

  for groupId, _ in pairs(group) do
    ids[#ids + 1] = groupId
  end
  return ids
end

local function getServerSpellCost(spellData, spellName)
  if not spellData and not spellName then
    return nil
  end

  local words = spellData and spellData.words
  if type(words) == "string" and words:len() > 0 then
    local entry = serverSpellCosts.byWords[words:lower():trim()]
    if entry then
      return entry
    end
  end

  local name = spellName or (spellData and (spellData.name or spellData.spellName))
  if type(name) == "string" and name:len() > 0 then
    return serverSpellCosts.byName[name:lower():trim()]
  end

  return nil
end

local function formatSpellMana(entry, fallback)
  if type(entry) == "table" then
    if type(entry.manaText) == "string" and entry.manaText ~= "" then
      return entry.manaText
    end

    local percent = tonumber(entry.manaPercent) or 0
    if percent > 0 then
      return percent .. "%"
    end

    local mana = tonumber(entry.mana)
    if mana and mana > 0 then
      return mana
    end
  end

  if type(fallback) == "string" and fallback:find("%%") then
    return fallback
  end

  return fallback
end

local function formatSpellCooldownSeconds(entry, fallback)
  if entry and entry.cooldown then
    return (tonumber(entry.cooldown) or 0) / 1000
  end
  return fallback
end

local function formatCooldownLabel(seconds)
  seconds = tonumber(seconds) or 0
  if seconds == math.floor(seconds) then
    return tostring(math.floor(seconds))
  end
  local text = string.format("%.1f", seconds)
  return text:gsub("%.0$", "")
end

local function applyServerSpellCosts(spellData, spellName)
  if type(spellData) ~= "table" then
    return spellData
  end

  local entry = getServerSpellCost(spellData, spellName)
  if not entry then
    if spellData.exhaustion and not spellData.cd then
      spellData.cd = (tonumber(spellData.exhaustion) or 0) / 1000
    end
    if (spellData.mana == "Var." or spellData.mana == "Var") and tonumber(spellData.manaPercent) and tonumber(spellData.manaPercent) > 0 then
      spellData.mana = tonumber(spellData.manaPercent) .. "%"
    end
    return spellData
  end

  spellData.manaPercent = tonumber(entry.manaPercent) or spellData.manaPercent or 0
  spellData.mana = formatSpellMana(entry, spellData.mana)
  spellData.cd = formatSpellCooldownSeconds(entry, spellData.cd or ((tonumber(spellData.exhaustion) or 0) / 1000))
  spellData.exhaustion = tonumber(entry.cooldown) or spellData.exhaustion
  return spellData
end

local function getSpellManaLabel(spellData, spellName)
  if type(spellData) ~= "table" then
    return ""
  end

  applyServerSpellCosts(spellData, spellName or spellData.name)

  local percent = tonumber(spellData.manaPercent) or 0
  if percent > 0 then
    return percent .. "%"
  end

  local mana = spellData.mana
  if type(mana) == "string" and mana:find("%%") then
    return mana
  end

  if mana == "Var." or mana == "Var" then
    local info
    if Spells then
      if spellData.words and Spells.getSpellByWords then
        info = Spells.getSpellByWords(spellData.words)
      end
      if not info and spellData.name and Spells.getSpellByName then
        info = Spells.getSpellByName(spellData.name)
      end
    end
    if info then
      local infoPercent = tonumber(info.manaPercent) or 0
      if infoPercent > 0 then
        return infoPercent .. "%"
      end
      if type(info.mana) == "string" and info.mana:find("%%") then
        return info.mana
      end
    end
  end

  if mana == nil then
    return ""
  end
  return tostring(mana)
end

local function overlaySpellInfoFromServer()
  local info = modules.gamelib and modules.gamelib.SpellInfo or SpellInfo
  if type(info) ~= "table" then
    return
  end

  for _, spells in pairs(info) do
    if type(spells) == "table" then
      for spellName, spellData in pairs(spells) do
        if type(spellData) == "table" then
          applyServerSpellCosts(spellData, spellName)
          local entry = getServerSpellCost(spellData, spellName)
          if entry and type(spellData.group) == "table" and spellData.group[1] == nil then
            local groupCd = tonumber(entry.groupCooldown) or 0
            if groupCd > 0 then
              for groupId, _ in pairs(spellData.group) do
                spellData.group[groupId] = groupCd
              end
            end
          end
        end
      end
    end
  end
end

local function refreshActionbarSpellCosts()
  overlaySpellInfoFromServer()

  for _, actionbar in ipairs(actionBars) do
    if actionbar and actionbar.tabBar then
      for _, child in ipairs(actionbar.tabBar:getChildren()) do
        if child.type == TYPE.SPELL and child.spellData then
          applyServerSpellCosts(child.spellData, child.spellData.name)
        end
      end
    end
  end
end

local function onSpellCostsOpcode(protocol, opcode, json_data)
  if type(json_data) ~= "table" or json_data.action ~= "spells" then
    return
  end

  serverSpellCosts.byWords = {}
  serverSpellCosts.byName = {}

  local function indexSpell(spell)
    if type(spell) ~= "table" then
      return
    end
    if type(spell.words) == "string" then
      serverSpellCosts.byWords[spell.words:lower():trim()] = spell
    end
    if type(spell.name) == "string" then
      serverSpellCosts.byName[spell.name:lower():trim()] = spell
    end
  end

  local data = json_data.data or {}
  local indexed = 0
  for _, spell in ipairs(data) do
    indexSpell(spell)
    indexed = indexed + 1
  end
  if indexed == 0 then
    for _, spell in pairs(data) do
      indexSpell(spell)
    end
  end

  refreshActionbarSpellCosts()
end

local function requestServerSpellCosts()
  local protocolGame = g_game.getProtocolGame()
  if not protocolGame then
    return
  end
  protocolGame:sendExtendedOpcode(SPELL_COSTS_OPCODE, json.encode({
    action = "request"
  }))
end

-- servers may have different id's, change if not working properly (only for protocols 910+)
local function getPlayerVocationFamily(id)
  id = tonumber(id)

  if id == 1 then
    return 4 -- Knight
  elseif id == 2 then
    return 3 -- Paladin
  elseif id == 3 then
    return 1 -- Sorcerer
  elseif id == 4 then
    return 2 -- Druid
  elseif id == 5 then
    return 9 -- Monk / Exalted Monk
  end

  return id
end

local function getSpellVocationFamily(id)
  id = tonumber(id)

  if id == 1 or id == 5 then
    return 1 -- Sorcerer
  elseif id == 2 or id == 6 then
    return 2 -- Druid
  elseif id == 3 or id == 7 then
    return 3 -- Paladin
  elseif id == 4 or id == 8 then
    return 4 -- Knight
  elseif id == 9 or id == 10 then
    return 9 -- Monk
  end

  return id
end

local function getSpellIconData(spellName, spellData, profile)
  if spellData.image and spellData.image ~= '' then
    return spellData.image, spellData.clip or '0 0 32 32'
  end

  if spellData.iconFile and spellData.iconFile ~= '' then
    return spellData.iconFile, spellData.clip or '0 0 32 32'
  end

  if type(spellData.icon) == 'string' and spellData.icon:sub(1, 1) == '/' then
    return spellData.icon, spellData.clip or '0 0 32 32'
  end

  local spellSettings = modules.gamelib.SpelllistSettings or SpelllistSettings
  local settings = spellSettings and (spellSettings[profile] or spellSettings['Default']) or nil

  if not settings then
    return '', '0 0 32 32'
  end

  if profile ~= 'Default' then
    return settings.iconFile or '', spellData.clip or '0 0 32 32'
  end

  if tonumber(spellData.icon) then
    return settings.iconFile or '', Spells.getImageClip(tonumber(spellData.icon), profile)
  end

  if SpellIcons and SpellIcons[spellData.icon] then
    return settings.iconFile or '', Spells.getImageClip(SpellIcons[spellData.icon][1], profile)
  end

  return settings.iconFile or '', '0 0 32 32'
end

local function getAllActionbarSpells()
  local list = {}

  for profile, spells in pairs(modules.gamelib.SpellInfo) do
    for spellName, spellData in pairs(spells) do
      table.insert(list, {
        profile = profile,
        name = spellName,
        data = spellData
      })
    end
  end

  return list
end

local function isSpell(text)
  text = text:lower():trim()

  for profile, spells in pairs(SpellInfo) do
    for spellName, spellData in pairs(spells) do
      local words = spellData.words
      local param = spellData.parameter
      local data = spellData
      data.spellName = spellName
      data.profile = profile

      if not param then
        if words == text then
          return {data = data}
        end
      else
        if text:find(words) then
          text = text:gsub(words, ""):trim()
          text = text:gsub('"', "")
          text = text:gsub("'", "")
          return {data = data, param = text}
        end
      end
    end
  end

  return false
end

local resetActionButtonDrag

function init()
  connect(g_game, {
    onGameStart = online,
    onGameEnd = offline,
    onSpellGroupCooldown = onSpellGroupCooldown,
    onSpellCooldown = onSpellCooldown
  })

  pcall(function()
    ProtocolGame.unregisterExtendedJSONOpcode(SPELL_COSTS_OPCODE)
  end)
  ProtocolGame.registerExtendedJSONOpcode(SPELL_COSTS_OPCODE, onSpellCostsOpcode)

  mouseGrabberWidget = g_ui.createWidget('UIWidget')
  mouseGrabberWidget:setVisible(false)
  mouseGrabberWidget:setFocusable(false)
  mouseGrabberWidget.onMouseRelease = onDropActionButton

  mouseGrabberWidget.onEscape = function()
    resetActionButtonDrag()
  end

  if g_game.isOnline() then
    online()
  end
end

function terminate()
  offline()

  disconnect(g_game, {
    onGameStart = online,
    onGameEnd = offline,
    onSpellGroupCooldown = onSpellGroupCooldown,
    onSpellCooldown = onSpellCooldown
  })

  pcall(function()
    ProtocolGame.unregisterExtendedJSONOpcode(SPELL_COSTS_OPCODE)
  end)

  if mouseGrabberWidget then
    mouseGrabberWidget:destroy()
    mouseGrabberWidget = nil
  end
end

function createActionBars()
  local bottomPanel = modules.game_interface.getBottomActionPanel()
  local leftPanel = modules.game_interface.getLeftActionPanel()
  local rightPanel = modules.game_interface.getRightActionPanel()

  for i = 1, 9 do
    local parent

    if i <= 3 then
      parent = bottomPanel
    elseif i <= 6 then
      parent = leftPanel
    else
      parent = rightPanel
    end

    local oldBar = parent:getChildById("actionbar." .. i)
    if oldBar then
      oldBar:destroy()
    end
  end

  actionBars = {}

  for i = 1, 9 do
    local parent
    local index
    local layout

    if i <= 3 then
      parent = bottomPanel
      index = i
      layout = 'actionbar'
    elseif i <= 6 then
      parent = leftPanel
      index = i - 3
      layout = 'sideactionbar'
    else
      parent = rightPanel
      index = i - 6
      layout = 'sideactionbar'
    end

    actionBars[i] = g_ui.loadUI(layout, parent)
    actionBars[i]:setId("actionbar." .. i)
    actionBars[i].n = i
    parent:moveChildToIndex(actionBars[i], index)
  end
end

function offline()
  if not actionBarsOnline then
    return
  end

  actionBarsOnline = false

  if settingsFile and settingsFile:len() > 0 then
    save()
  end

  destroyAssignWindows()

  if type(resetActionButtonDrag) == 'function' then
    resetActionButtonDrag()
  end

  for _, actionbar in ipairs(actionBars) do
    if actionbar and actionbar.tabBar then
      for _, actionButton in ipairs(actionbar.tabBar:getChildren()) do
        local callback = actionButton.callback
        local hotkey = actionButton.hotkey and actionButton.hotkey:len() > 0 and actionButton.hotkey or false

        if callback and hotkey then
          local gameRootPanel = modules.game_interface.getRootPanel()
          g_keyboard.unbindKeyPress(hotkey, callback, gameRootPanel)
        end
      end
    end
  end

  local panels = {
    modules.game_interface.getBottomActionPanel(),
    modules.game_interface.getLeftActionPanel(),
    modules.game_interface.getRightActionPanel()
  }

  for _, parent in ipairs(panels) do
    if parent then
      for _, child in ipairs(parent:getChildren()) do
        local id = child:getId()
        if id and id:find("^actionbar%.") then
          child:destroy()
        end
      end
    end
  end

  actionBars = {}
end

function online()
  if actionBarsOnline then
    return
  end

  actionBarsOnline = true

  settingsFile = modules.client_profiles.getSettingsFilePath("actionbar_v2.json")

  load()
  createActionBars()
  show()
  destroyAssignWindows()
  requestServerSpellCosts()
end

function show()
  for i=1,#actionBars do
    local actionbar = actionBars[i]
    local enabled = g_settings.getBoolean("actionbar"..i, false)

    actionbar:setOn(enabled)
    setupActionBar(i)
  end
end

function refresh()
  -- first save
  save()

  -- recheck file
  settingsFile = modules.client_profiles.getSettingsFilePath("actionbar_v2.json")

  -- load settings
  load()

  -- setup actionbars
  show()

  destroyAssignWindows()
end

function translateHotkeyDesc(text)
  -- formatting similar to cip Tibia 12
  if not text then 
    return ""
  end

  local values = {
    {"Shift", "S"},
    {"Ctrl", "C"},
    {"+", ""},
    {"PageUp", "PgUp"},
    {"PageDown", "PgDown"},
    {"Enter", "Return"},
    {"Insert", "Ins"},
    {"Delete", "Del"},
    {"Escape", "Esc"}
  }

  for i, v in pairs(values) do
    text = text:gsub(v[1], v[2])
  end

  if text:len() > 6 then
    text = text:sub(text:len()-3,text:len())
    text = "..."..text
  end

  return text
end

function destroyAssignWindows()
  local windows = {
    'assignItemWindow',
    'assignSpellWindow',
    'assignTextWindow',
    'assignHotkeyWindow'
  }

  local rootWidget = g_ui.getRootWidget()
  for i, id in ipairs(windows) do
    local widget = rootWidget[id]

    if widget then
      widget:destroy()
    end
  end
end

function changeLockState(widget)
  local actionbar = widget:getParent():getParent()

  widget:setOn(not widget:isOn())
  widget.image:setOn(widget:isOn())
  actionbar.locked = not widget:isOn()

  settings[actionbar:getId()] = not widget:isOn() or nil
end

function moveActionButtons(widget)
  local dir = widget:getId()
  local actionBar = widget:getParent():getParent()
  local scroll = actionBar.actionScroll
  local buttons = {actionBar.prevPanel.prev, actionBar.prevPanel.first, actionBar.nextPanel.next, actionBar.nextPanel.last}

  if dir == "next" then
    scroll:increment(37)
  elseif dir == "last" then
    scroll:setValue(scroll:getMaximum())
  elseif dir == "prev" then
    scroll:decrement(37)
  else
    scroll:setValue(scroll:getMinimum())
  end

  local prevEnabled = scroll:getValue() > 0
  local nextEnabled = scroll:getValue() < scroll:getMaximum()
  
  buttons[1]:setOn(prevEnabled)
  buttons[2]:setOn(prevEnabled)
  buttons[3]:setOn(nextEnabled)
  buttons[4]:setOn(nextEnabled)
  buttons[1].image:setOn(prevEnabled)
  buttons[2].image:setOn(prevEnabled)
  buttons[3].image:setOn(nextEnabled)
  buttons[4].image:setOn(nextEnabled)
end

resetActionButtonDrag = function()
  if cachedSettings and cachedSettings.widget and cachedSettings.widget.item then
    cachedSettings.widget.item:setBorderColor('#00000000')
  end

  cachedSettings = nil

  pcall(function()
    g_mouse.popCursor('target')
  end)

  if mouseGrabberWidget then
    pcall(function()
      mouseGrabberWidget:ungrabMouse()
    end)
  end
end

function onDropActionButton(self, mousePosition, mouseButton)
  if not g_ui.isMouseGrabbed() then
    resetActionButtonDrag()
    return
  end

  if not cachedSettings or not cachedSettings.widget then
    resetActionButtonDrag()
    return
  end

  local rootPanel = modules.game_interface.getRootPanel()
  local clickedWidget = rootPanel:recursiveGetChildByPos(mousePosition, false)

  if clickedWidget and clickedWidget:getParent() then
    local parent = clickedWidget:getParent()

    if parent:getStyleName() and parent:getStyleName():find('ActionButton') then
      clickedWidget = parent

      if clickedWidget ~= cachedSettings.widget then
        local clickedHotkey = clickedWidget.hotkey
        local cachedHotkey = cachedSettings.widget.hotkey

        settings[cachedSettings.id] = settings[clickedWidget:getId()]
        settings[clickedWidget:getId()] = cachedSettings.data

        local clickedTill = clickedWidget.cooldownTill or 0
        local clickedStart = clickedWidget.cooldownStart or 0
        local cachedTill = cachedSettings.widget.cooldownTill or 0
        local cachedStart = cachedSettings.widget.cooldownStart or 0

        cachedSettings.widget.cooldownTill = clickedTill
        cachedSettings.widget.cooldownStart = clickedStart
        clickedWidget.cooldownTill = cachedTill
        clickedWidget.cooldownStart = cachedStart

        settings[cachedSettings.id] = settings[cachedSettings.id] or {}
        settings[cachedSettings.id].hotkey = cachedHotkey

        settings[clickedWidget:getId()] = settings[clickedWidget:getId()] or {}
        settings[clickedWidget:getId()].hotkey = clickedHotkey

        updateCooldown(clickedWidget)
        updateCooldown(cachedSettings.widget)

        setupButton(cachedSettings.widget)
        setupButton(clickedWidget)
      end
    end
  end

  resetActionButtonDrag()
end

function setupActionBar(n)
  local actionbar = actionBars[n]
  local visible = actionbar:isVisible()
  locked = settings[actionbar:getId()]
  actionbar.tabBar.onMouseWheel = nil -- disable scroll wheel

  actionbar.locked = locked
  actionbar.nextPanel.lock:setOn(not locked)
  actionbar.nextPanel.lock.image:setOn(not locked)

  if not visible then
    return actionbar.tabBar:destroyChildren() -- will hopefully lower stress
  else
    actionbar.tabBar:destroyChildren()
    for i=1,50 do
      local layout = n < 4 and 'ActionButton' or 'SideActionButton'
      local widget = g_ui.createWidget(layout, actionbar.tabBar)
      widget:setId(actionbar.n.."."..i)

      setupButton(widget)
    end
  end
end

unbindActionbarHotkey = function(slotId)
  local data = boundActionbarCallbacks[slotId]
  if not data then
    return
  end

  local gameRootPanel = modules.game_interface.getRootPanel()

  if data.hotkey and data.callback then
    g_keyboard.unbindKeyPress(data.hotkey, data.callback, gameRootPanel)
  end

  boundActionbarCallbacks[slotId] = nil
end

bindActionbarHotkey = function(widget)
  local slotId = widget:getId()

  unbindActionbarHotkey(slotId)

  if not widget.hotkey or widget.hotkey:len() == 0 or not widget.callback then
    return
  end

  local gameRootPanel = modules.game_interface.getRootPanel()

  boundActionbarCallbacks[slotId] = {
    hotkey = widget.hotkey,
    callback = widget.callback
  }

  g_keyboard.bindKeyPress(widget.hotkey, widget.callback, gameRootPanel)
end

function setupButton(widget)
  local id = widget:getId()

  unbindActionbarHotkey(id)

  local config = settings[id]
  local actionbar = widget:getParent():getParent()

  -- disable count
  widget.item:setShowCount(false)

  -- remove callback to avoid recurrency
  widget.item.onItemChange = nil

  -- clear settings
  widget.type = TYPE.BLANK
  widget.text:setText("")
  widget.parameterText:setText("")
  if widget.item:getItemId() ~= 0 then
    widget.item:setItemId(0)
  end
  widget.item:setOn(false)
  widget.autoSay = nil
  widget.action = ACTION.BLANK
  widget.spellData = nil
  widget.item:setItemVisible(true)
  widget.text:setImageSource('')
  widget.hotkey = config and config.hotkey or ""
  widget.callback = nil

  -- add new settings
  if config and config.type then
    widget.item:setOn(true)
    widget.type = config.type
    widget.text:setText(config.sayText or "")
    if widget.item:getItemId() ~= (config.itemId and config.itemId > 100 and config.itemId or 0) then
      widget.item:setItem(Item.create(config.itemId, 50))
    end
    widget.sayText = config.sayText
    widget.autoSay = config.autoSay
    widget.action = config.action
    widget.spellData = config.spellData
    if widget.spellData then
      applyServerSpellCosts(widget.spellData, widget.spellData.name)
    end
    if config.type ~= 0 and config.type ~= 3 then
      widget.item:setItemVisible(false)
    end
  end

  -- callback
  setupAction(widget)

  --hotkey
  widget.hotkeyLabel:setText(translateHotkeyDesc(widget.hotkey))
  
  if widget.spellData then
    widget.text:setImageSource(widget.spellData.source)
    widget.text:setImageClip(widget.spellData.clip or '0 0 32 32')

    --param
    local param = widget.spellData.param
    if param and param:len() > 6 then
      param = param:sub(1,5) .. "..."
    end
    widget.parameterText:setText(param or "")
  else
    widget.text:setImageSource('')
  end

  widget.item.onDragEnter = function(self)
    if actionbar.locked then
      return
    end

    resetActionButtonDrag()

    if not mouseGrabberWidget then
      return
    end

    mouseGrabberWidget:grabMouse()
    g_mouse.pushCursor('target')

    self:setBorderColor('#FFFFFF')
    cachedSettings = {
      id = widget:getId(),
      data = settings[widget:getId()],
      widget = widget
    }
  end

  -- popupmenu & execute action
  widget.onMouseRelease = function(widget, mousePos, mouseButton)
    if mouseButton == MouseRightButton then 

      local menu = g_ui.createWidget('PopupMenu')
      menu:setGameMenu(true)
      menu:addOption(widget.spellId and tr('Edit Spell') or tr('Assign Spell'), function() assignSpell(widget) end)
      menu:addOption(widget.item:getItemId() > 100 and tr('Edit Object') or tr('Assign Object'), function() assignItem(widget) end)
      menu:addOption(widget.text:getText():len() > 0 and tr('Edit Text') or tr('Assign Text'), function() assignText(widget) end)
      menu:addOption(widget.hotkey and tr('Edit Hotkey') or tr('Assign Hotkey'), function() assignHotkey(widget) end)

      if widget.type > 0 then
        menu:addSeparator()
        menu:addOption(tr('Clear Action'), function() resetSlot(widget) end)
      end
      menu:display(mousePos)
    elseif mouseButton == MouseLeftButton and widget.callback then 
      widget.callback()
    end
  end

  widget.item.onItemChange = function(widget)
    widget:setOn(true)
    assignItem(widget:getParent())
  end

  -- tooltip
  local itemAction
  if widget.type == TYPE.ITEM then
    if widget.action == ACTION.EQUIP then
      itemAction = "Equip/Unequip this object"
    elseif widget.action == ACTION.USE then
      itemAction = "Use this object"
    elseif widget.action == ACTION.USE_SELF then
      itemAction = "Use this object on Yourself"
    elseif widget.action == ACTION.USE_TARGET then
      itemAction = "Use this object on Attack Target"
    elseif widget.action == ACTION.USE_CROSS then
      itemAction = "Use this object with Crosshair"
    end
  end

  local actionDesc
  local spellData = widget.spellData
  if widget.type == TYPE.BLANK then
    actionDesc = "None"
  elseif widget.type == TYPE.TEXT then
    actionDesc = 'Say: "'..widget.text:getText()..'"\n'
    actionDesc = actionDesc.. "Auto sent:  " .. (widget.autoSay and "Yes" or "No")
  elseif widget.type == TYPE.SPELL then
    local paramText 
    if spellData.param and spellData.param:len() > 0 then
      paramText = ' "'.. spellData.param ..'"' 
    else 
      paramText = ""
    end
    applyServerSpellCosts(spellData, spellData.name)
    actionDesc = "Cast " .. spellData.name .."\n"
    actionDesc = actionDesc.. "Formula:  ".. spellData.words .. paramText.."\n"
    actionDesc = actionDesc.. "Cooldown:  "..formatCooldownLabel(spellData.cd).."s\n"
    actionDesc = actionDesc.. "Mana:  "..getSpellManaLabel(spellData, spellData.name)
  elseif widget.type == TYPE.ITEM then
    actionDesc = itemAction
  end

  local hotkeyDesc = widget.hotkey and widget.hotkey:len() > 0 and widget.hotkey or "None"
  local tooltip = "Action Button "..id
  tooltip = tooltip.."\n\n\tAction:  ".. actionDesc
  tooltip = tooltip.."\nHotkeys:  ".. hotkeyDesc

  widget.item:setTooltip(tooltip)
end

function resetSlot(widget)
  local hotkey = settings[widget:getId()] and settings[widget:getId()].hotkey or nil
  if hotkey and hotkey:len() > 0 and widget.callback then
    local gameRootPanel = modules.game_interface.getRootPanel()
    g_keyboard.unbindKeyPress(widget.hotkey, widget.callback, gameRootPanel)
  end
  
  if hotkey then
    settings[widget:getId()] = {hotkey=hotkey}
  else
    settings[widget:getId()] = nil
  end

  setupButton(widget)
end

function assignItem(widget)
  destroyAssignWindows()
  local radio = UIRadioGroup.create()
  local item = widget.item:getItem()
  local id = widget.item:getItemId()

  -- check if item wasn't cleared
  if id == 0 and widget.item:isOn() then
    return resetSlot(widget) 
  end

  -- create window
  window = g_ui.loadUI('object', g_ui.getRootWidget())
  window:show()
  window:raise()
  window:focus()

  -- basics
  window:setText("Assign Object to Action Button "..widget:getId())
  window:setId("assignItemWindow")

  -- select item
  window.select.onClick = function()
    modules.game_itemselector.show(widget.item)
  end

  -- checks
  window.item:setShowCount(false)
  window.item.onItemChange = function(widget)
    local item = window.item:getItem()

    if item then
      for i, child in ipairs(window.checks:getChildren()) do
        -- add to radio grouo
        radio:addWidget(child)

        -- enabled
        if item:getId() < 100 then
          child:setEnabled(false)
        elseif i < 4 then
          local check = item:isMultiUse()
          child:setEnabled(check)
          if check then
            radio:selectWidget(child)
          end
        elseif g_game.getClientVersion() >= 910 then
          if i == 4 then
  --           local check = item:getClothSlot() > 0
            local check = true -- unfortunately two handed weapons returns cloth 0, so we have to disable this check
            child:setEnabled(check)
            if check then
              radio:selectWidget(child)
            end
          else
            child:setEnabled(true)
            radio:selectWidget(child)
          end
        else
          child:setVisible(false)
        end
      end
    end

    -- validation
    window.buttonOk:setEnabled(item and item:getId() > 100)
    window.buttonApply:setEnabled(item and item:getId() > 100)
  end

  window.item:setItemId(id)

  -- select current action, if exists
  local actionType = widget.action or 0
  if actionType > ACTION.BLANK then
    local id
    if actionType == ACTION.USE_SELF then
      id = "useSelf"
    elseif actionType == ACTION.USE_TARGET then
      id = "useTarget"
    elseif actionType == ACTION.USE_CROSS then
      id = "useCross"
    elseif actionType == ACTION.EQUIP then
      id = "equip"
    elseif actionType == ACTION.USE then
      id = "use"
    end

    for i, child in ipairs(radio.widgets) do
      local childId = child:getId()
      if childId == id then
        radio:selectWidget(child)
        break
      end
    end
  end

  -- functions
  local okFunc = function(destroy)
    local hotkey = settings[widget:getId()] and settings[widget:getId()].hotkey
    if hotkey and hotkey:len() > 0 and widget.callback then
      local gameRootPanel = modules.game_interface.getRootPanel()
      g_keyboard.unbindKeyPress(widget.hotkey, widget.callback, gameRootPanel)
    end

    settings[widget:getId()] = {hotkey=hotkey}
    settings[widget:getId()].itemId = window.item:getItemId()
    settings[widget:getId()].type = TYPE.ITEM

    local selected = radio:getSelectedWidget():getId()
    if selected == "useSelf" then
      settings[widget:getId()].action = ACTION.USE_SELF
    elseif selected == "useTarget" then
      settings[widget:getId()].action = ACTION.USE_TARGET
    elseif selected == "useCross" then
      settings[widget:getId()].action = ACTION.USE_CROSS
    elseif selected == "equip" then
      settings[widget:getId()].action = ACTION.EQUIP
    else
      settings[widget:getId()].action = ACTION.USE
    end

    if destroy then
      window:destroy()
      radio:destroy()
    end
    setupButton(widget)
  end

  local cancelFunc = function()
    setupButton(widget)
    window:destroy()
    radio:destroy()
  end

  -- callbacks
  window.buttonOk.onClick = function() okFunc(true) end
  window.onEnter = function() okFunc(true) end
  window.buttonApply.onClick = function() okFunc(false) end
  window.buttonClose.onClick = cancelFunc
  window.onEscape = cancelFunc

  local actionbar = widget:getParent():getParent()
  if actionbar.locked then
    cancelFunc()
  end
end

function assignText(widget)
  destroyAssignWindows()

  -- create window
  window = g_ui.loadUI('text', g_ui.getRootWidget())
  window:show()
  window:raise()
  window:focus()

  window.text.onTextChange = function(self, text)
    window.buttonOk:setEnabled(text:len() > 0)
    window.buttonApply:setEnabled(text:len() > 0)
  end

  -- copy settings from current widget
  window.text:setText(widget.text:getText())
  if widget.type > 0 then
    window.checkPanel.tick:setChecked(widget.autoSay)
  end

  -- functions
  local okFunc = function(destroy) 
    local autoSay = window.checkPanel.tick:isChecked()
    local text = window.text:getText()

    local hotkey = settings[widget:getId()] and settings[widget:getId()].hotkey
    if hotkey and hotkey:len() > 0 and widget.callback then
      local gameRootPanel = modules.game_interface.getRootPanel()
      g_keyboard.unbindKeyPress(hotkey, widget.callback, gameRootPanel)
    end

    settings[widget:getId()] = {hotkey=hotkey}

    local spell = isSpell(text)
    if spell then -- entered text is spell
      local paramText = spell.param
      local spellData = spell.data
      applyServerSpellCosts(spellData, spellData.spellName)
      local source, clip = getSpellIconData(spellData.spellName, spellData, spellData.profile or 'Default')

      settings[widget:getId()].type = TYPE.SPELL
      settings[widget:getId()].spellData = {
        words = spellData.words,
        cd = spellData.cd or ((tonumber(spellData.exhaustion) or 0) / 1000),
        mana = spellData.mana,
        source = source,
        clip = clip or '0 0 32 32',
        name = spellData.spellName,
        param = paramText,
        group = copyGroupIds(spellData.group),
        id = spellData.id
      }
    else -- is just text
      settings[widget:getId()].sayText = text
      settings[widget:getId()].type = TYPE.TEXT
      settings[widget:getId()].autoSay = autoSay
    end
  
    if destroy then
      window:destroy()
    end
    setupButton(widget)
  end
  local cancelFunc = function()
    window:destroy()
    setupButton(widget)
  end

  -- buttons
  window.buttonOk.onClick = function() okFunc(true) end
  window.buttonApply.onClick = function() okFunc(false) end
  window.buttonClose.onClick = cancelFunc
  window.onEscape = cancelFunc
  window.onEnter = function() okFunc(true) end

  local actionbar = widget:getParent():getParent()
  if actionbar.locked then
    cancelFunc()
  end
end

function assignSpell(widget)
  destroyAssignWindows()
  local radio = UIRadioGroup.create()

  window = g_ui.loadUI('spell', g_ui.getRootWidget())
  window:show()
  window:raise()
  window:focus()

  window:setText("Assign Spell to Action Button " .. widget:getId())

  if g_game.getClientVersion() < 910 then
    window.checkPanel:setVisible(false)
  end

  local function hasVocation(vocations, playerVoc)
    if not playerVoc then
      return false
    end

    if not vocations then
      return true
    end

    local playerFamily = getPlayerVocationFamily(playerVoc)

    local function check(voc)
      voc = tonumber(voc)
      if not voc then
        return false
      end

      return getSpellVocationFamily(voc) == playerFamily
    end

    if type(vocations) == 'table' then
      for _, voc in pairs(vocations) do
        if check(voc) then
          return true
        end
      end
    elseif type(vocations) == 'string' then
      for voc in vocations:gmatch('%d+') do
        if check(voc) then
          return true
        end
      end
    else
      return check(vocations)
    end

    return false
  end

  local spells = getAllActionbarSpells()

  for _, entry in ipairs(spells) do
    local profile = entry.profile
    local spellName = entry.name
    local spellData = entry.data

    local preview = g_ui.createWidget('SpellPreview', window.spellList)
    radio:addWidget(preview)

    applyServerSpellCosts(spellData, spellName)
    local source, clip = getSpellIconData(spellName, spellData, profile)

    preview:setId(spellData.id)
    preview:setText(spellName .. "\n" .. spellData.words)

    preview.voc = spellData.vocations or spellData.vocation or spellData.voc
    preview.param = spellData.parameter
    preview.source = source
    preview.clip = clip

    preview.image:setImageSource(source)
    preview.image:setImageClip(clip or '0 0 32 32')

    preview.spellData = {
      words = spellData.words,
      cd = spellData.cd or ((tonumber(spellData.exhaustion) or 0) / 1000),
      mana = spellData.mana,
      source = source,
      clip = clip or '0 0 32 32',
      name = spellName,
      param = spellData.parameter,
      group = copyGroupIds(spellData.group),
      id = spellData.id
    }
  end

  local widgets = window.spellList:getChildren()
  table.sort(widgets, function(a, b)
    return a.spellData.name < b.spellData.name
  end)

  for i, child in ipairs(widgets) do
    window.spellList:moveChildToIndex(child, i)
  end

  local function filterByVocation()
    window.spellList.onChildFocusChange = nil

    local filter = window.checkPanel.tick:isChecked()
    local children = window.spellList:getChildren()
    local player = g_game.getLocalPlayer()
    local playerVoc = player and player:getVocation() or nil

    local firstVisible = nil

    for _, child in ipairs(children) do
      local visible = true

      if filter then
        visible = hasVocation(child.voc, playerVoc)
      end

      child:setVisible(visible)

      if visible and not firstVisible then
        firstVisible = child
      end
    end

    if firstVisible then
      radio:selectWidget(firstVisible)
      window.spellList:ensureChildVisible(firstVisible)
    else
      radio:selectWidget(nil)
    end

    local currentSpell = widget.spellData and widget.spellData.id or 0
    if currentSpell > 0 then
      for _, child in ipairs(radio.widgets) do
        if child.spellData.id == currentSpell and child:isVisible() then
          window.spellList:ensureChildVisible(child)
          radio:selectWidget(child)
          break
        end
      end
    end
  end

  radio.onSelectionChange = function(widget, selected)
    if selected then
      local name = selected:getText()
      local source = selected.source
      local clip = selected.clip
      local param = selected.param

      window.preview:setText(name)
      window.preview.image:setImageSource(source)
      window.preview.image:setImageClip(clip or '0 0 32 32')

      window.paramLabel:setOn(param)
      window.paramText:setEnabled(param)

      if not param then
        window.paramText:setText('')
      end

      window.spellList:ensureChildVisible(selected)
    end
  end

  window.checkPanel.tick.onCheckChange = function()
    filterByVocation()
  end

  filterByVocation()

  local okFunc = function(destroy)
    local selected = radio:getSelectedWidget()
    local paramWidgetText = window.paramText:getText()

    if not selected then
      return
    end

    selected.spellData.param = paramWidgetText
    applyServerSpellCosts(selected.spellData, selected.spellData.name)

    local hotkey = settings[widget:getId()] and settings[widget:getId()].hotkey
    if hotkey and hotkey:len() > 0 and widget.callback then
      local gameRootPanel = modules.game_interface.getRootPanel()
      g_keyboard.unbindKeyPress(widget.hotkey, widget.callback, gameRootPanel)
    end

    settings[widget:getId()] = {hotkey = hotkey}
    settings[widget:getId()].spellData = selected.spellData
    settings[widget:getId()].type = TYPE.SPELL

    if destroy then
      window:destroy()
    end

    setupButton(widget)
  end

  local cancelFunc = function()
    window:destroy()
    setupButton(widget)
  end

  window.buttonOk.onClick = function()
    okFunc(true)
  end

  window.buttonApply.onClick = function()
    okFunc(false)
  end

  window.buttonClose.onClick = cancelFunc
  window.onEscape = cancelFunc
  window.onEnter = function()
    okFunc(true)
  end

  local actionbar = widget:getParent():getParent()
  if actionbar.locked then
    cancelFunc()
  end
end

function assignHotkey(widget)
  destroyAssignWindows()

  -- create window
  window = g_ui.loadUI('hotkey', g_ui.getRootWidget())
  window:show()
  window:raise()
  window:focus()

  local barN = widget:getParent():getParent().n
  local barDesc
  if barN < 4 then
    barDesc = "Bottom"
  elseif barN < 7 then
    barDesc = "Left"
  else
    barDesc = "Right"
  end

  -- things
  barDesc = barDesc.." Action Bar: Action Button "..widget:getId()
  window:setText('Edit Hotkey for "'..barDesc)
  window.desc:setText(window.desc:getText()..barDesc..'"')
  window.display:setText(widget.hotkey or "")
  
  -- hotkey
  window:grabKeyboard()
  window.onKeyDown = function(window, keyCode, keyboardModifiers)
    local keyCombo = determineKeyComboDesc(keyCode, keyboardModifiers)
    window.display:setText(keyCombo)
    return true
  end

  local okFunc = function() 
    local hotkey = window.display:getText()

    if settings[widget:getId()].hotkey and settings[widget:getId()].hotkey:len() > 0 and widget.callback then
      local gameRootPanel = modules.game_interface.getRootPanel()
      g_keyboard.unbindKeyPress(widget.hotkey, widget.callback, gameRootPanel)
    end
    settings[widget:getId()] = settings[widget:getId()] or {}
    settings[widget:getId()].hotkey = hotkey
  
    window:destroy()
    setupButton(widget)
  end
  local clearFunc = function() 
    window.display:setText('')
    local hotkey = window.display:getText()

    if settings[widget:getId()].hotkey and settings[widget:getId()].hotkey:len() > 0 and widget.callback then
      local gameRootPanel = modules.game_interface.getRootPanel()
      g_keyboard.unbindKeyPress(widget.hotkey, widget.callback, gameRootPanel)
    end
    settings[widget:getId()] = settings[widget:getId()] or {}
    settings[widget:getId()].hotkey = hotkey
  
    window:destroy()
    setupButton(widget)
  end
  local closeFunc = function() 
    window:destroy()
    setupButton(widget)
  end

  window.buttonOk.onClick = okFunc
  window.buttonClear.onClick = clearFunc
  window.buttonClose.onClick = closeFunc

  local actionbar = widget:getParent():getParent()
  
  if actionbar.locked then
    closeFunc()
  end
end

local function canUseOffensiveActionbarOn(creature)
  if not creature then
    return false
  end

  if not creature.isMonster then
    return false
  end

  return creature:isMonster()
end

function setupAction(widget)
  if widget.type == TYPE.BLANK then 
    return
  end
  if widget.type == TYPE.TEXT then
    widget.callback = function()
      if modules.game_interface.isChatVisible() then
        if widget.autoSay then
          modules.game_console.sendMessage(widget.sayText)
        else
          modules.game_console.setTextEditText(widget.sayText)
        end
      elseif widget.autoSay then
        g_game.talk(widget.sayText)
      end
    end
  elseif widget.type == TYPE.SPELL then
    widget.callback = function()
      if g_app.isMobile() then -- turn to direction of targer
        local target = g_game.getAttackingCreature()
        if target then
          local pos = g_game.getLocalPlayer():getPosition()
          local tpos = target:getPosition()
          if pos and tpos then
            local offx = tpos.x - pos.x
            local offy = tpos.y - pos.y
            if offy < 0 and offx <= 0 and math.abs(offx) < math.abs(offy) then
              g_game.turn(Directions.North)
            elseif offy > 0 and offx >= 0 and math.abs(offx) < math.abs(offy) then
              g_game.turn(Directions.South)
            elseif offx < 0 and offy <= 0 and math.abs(offx) > math.abs(offy) then
              g_game.turn(Directions.West)
            elseif offx > 0 and offy >= 0 and math.abs(offx) > math.abs(offy) then
              g_game.turn(Directions.East)
            end
          end
        end
      end
      local paramText 
      if widget.spellData.param and widget.spellData.param:len() > 0 then
        paramText = ' "'.. widget.spellData.param ..'"' 
      else 
        paramText = ""
      end
      g_game.talk(widget.spellData.words..paramText)
    end
  elseif widget.type == TYPE.ITEM then
    widget.callback = function()
      if widget.action == ACTION.BLANK then
        return
      elseif widget.action == ACTION.EQUIP then
        if g_game.getClientVersion() >= 910 then
          local item = Item.create(widget.item:getItemId())
          return g_game.equipItem(item)
        end
      elseif widget.action == ACTION.USE then
        if g_game.getClientVersion() < 780 then
          local item = g_game.findPlayerItem(widget.item:getItemId(), widget.item:getItemSubType() or -1)
          if item then
            g_game.use(item)
          end
        else
          g_game.useInventoryItem(widget.item:getItemId())
        end
      elseif widget.action == ACTION.USE_SELF then
        if g_game.getClientVersion() < 780 then
          local item = g_game.findPlayerItem(widget.item:getItemId(), widget.item:getItemSubType() or -1)
          if item then
            g_game.useWith(item, g_game.getLocalPlayer())
          end
        else
          g_game.useInventoryItemWith(widget.item:getItemId(), g_game.getLocalPlayer(), widget.item:getItemSubType() or -1)
        end
      elseif widget.action == ACTION.USE_TARGET then
        local attackingCreature = g_game.getAttackingCreature()

        if attackingCreature and not canUseOffensiveActionbarOn(attackingCreature) then
          return
        end

        if not attackingCreature then
          local item = Item.create(widget.item:getItemId())

          if g_game.getClientVersion() < 780 then
            local tmpItem = g_game.findPlayerItem(widget.item:getItemId(), widget.item:getItemSubType() or -1)

            if not tmpItem then
              return
            end

            item = tmpItem
          end

          modules.game_interface.startUseWith(item, widget.item:getItemSubType() or -1)
          return
        end

        if not attackingCreature:getTile() then
          return
        end

        if not canUseOffensiveActionbarOn(attackingCreature) then
          return
        end

        if g_game.getClientVersion() < 780 then
          local item = g_game.findPlayerItem(widget.item:getItemId(), widget.item:getItemSubType() or -1)

          if item then
            g_game.useWith(item, attackingCreature, widget.item:getItemSubType() or -1)
          end
        else
          g_game.useInventoryItemWith(widget.item:getItemId(), attackingCreature, widget.item:getItemSubType() or -1)
        end
      elseif widget.action == ACTION.USE_CROSS then
        local item = Item.create(widget.item:getItemId())
        if g_game.getClientVersion() < 780 then
          local tmpItem = g_game.findPlayerItem(widget.item:getItemId(), widget.item:getItemSubType() or -1)
          if not tmpItem then return true end
          item = tmpItem
        end
        modules.game_interface.startUseWith(item, widget.item:getItemSubType() or - 1)
      end
    end
  end

  if widget.callback then
    local originalCallback = widget.callback
    local slotId = widget:getId()

    widget.callback = function(...)
      if isTypingInConsole() then
        local hotkey = widget.hotkey or ""

        -- FIX: previously only "hotkey:len() == 1" was blocked, which missed named
        -- keys such as "Space" (length 5), letting bound spells/items keep firing
        -- off the Space key while the player was typing in the console.
        if isTypingKeyCombo(hotkey) then
          return true
        end
      end

      local now = g_clock.millis()

      if actionbarHotkeyDelayTo[slotId] and now < actionbarHotkeyDelayTo[slotId] then
        return true
      end

      actionbarHotkeyDelayTo[slotId] = now + actionbarHotkeyDelay

      return originalCallback(...)
    end
  end

  bindActionbarHotkey(widget)
end

function onSpellCooldown(iconId, duration)
  for index, actionbar in ipairs(actionBars) do
    for i, child in ipairs(actionbar.tabBar:getChildren()) do
      if child.type == 2 and child.spellData.id == iconId then
        startCooldown(child, duration)
      end
    end
  end
end

function onSpellGroupCooldown(groupId, duration)
  for index, actionbar in ipairs(actionBars) do
    for i, child in ipairs(actionbar.tabBar:getChildren()) do
      if child.type == 2 and child.spellData.group then
        for i, group in ipairs(child.spellData.group) do
          if groupId == group then
            startCooldown(child, duration)
          end
        end
      end
    end
  end
end

function startCooldown(action, duration)
  if type(action.cooldownTill) == 'number' and action.cooldownTill > g_clock.millis() + duration then
    return -- already has cooldown with greater duration
  end
  action.cooldownStart = g_clock.millis()
  action.cooldownTill = g_clock.millis() + duration
  updateCooldown(action)
end

function updateCooldown(action)
  if not action or not action.cooldownTill then return end
  local timeleft = action.cooldownTill - g_clock.millis()
  if timeleft <= 50 then
    action.cooldown:setPercent(100)
    action.cooldownEvent = nil
    action.cooldown:setText("")
    return
  end
  local duration = action.cooldownTill - action.cooldownStart
  local formattedText
  if timeleft > 60000 then
    formattedText = math.floor(timeleft / 60000) .. "m"
  else
    formattedText = timeleft/1000
    formattedText = math.floor(formattedText * 10) / 10
    formattedText = math.floor(formattedText) .. "." .. math.floor(formattedText * 10) % 10
  end

  local retry
  if timeleft > 60000 then
    retry = math.min(math.floor(timeleft * 0.1), 60 * 1000) -- max 1min
    retry = math.max(retry, 100) -- min 100
  elseif timeleft > 1000 then
    retry = 100
  else
    retry = 30
  end
  action.cooldown:setText(formattedText) 
  action.cooldown:setPercent(100 - math.floor(100 * timeleft / duration))
  action.cooldownEvent = scheduleEvent(function() updateCooldown(action) end, retry)
end

function save()
  
  if not settingsFile or settingsFile:len() == 0 then
    return
  end

  local status, result = pcall(function() return json.encode(settings, 2) end)
  if not status then
      return g_logger.error(
                 "Error while saving top bar settings. Data won't be saved. Details: " ..
                     result)
  end

  if result:len() > 100 * 1024 * 1024 then
      return g_logger.error(
                 "Something went wrong, file is above 100MB, won't be saved")
  end

  g_resources.writeFileContents(settingsFile, result)
end

function load()
  if g_resources.fileExists(settingsFile) then
      local status, result = pcall(function()
          return json.decode(g_resources.readFileContents(settingsFile))
      end)
      if not status then
          return g_logger.error(
                     "Error while reading top bar settings file. To fix this problem you can delete storage.json. Details: " ..
                         result)
      end
      settings = result
  else
      settings = {}
  end
end