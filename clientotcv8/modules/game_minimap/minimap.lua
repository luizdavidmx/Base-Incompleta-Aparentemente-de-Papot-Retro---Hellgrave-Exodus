minimapWidget = nil
minimapButton = nil
minimapWindow = nil
fullmapView = false
loaded = false
mapLoadAttempted = false
oldZoom = nil
oldPos = nil

local partyModeButtons = {
	[0] = { image = "/images/game/minimap/party-hidden", tooltip = "Party members hidden" },
	[1] = { image = "/images/game/minimap/party-normal-color", tooltip = "Default party colors" },
	[2] = { image = "/images/game/minimap/party-vocation-color", tooltip = "Vocation colors" },
}

local function isLocalInParty()
	local p = g_game.getLocalPlayer()
	if not p then
		return false
	end
	local s = p:getShield() or ShieldNone
	return s >= ShieldBlue
end

function refreshPartyModeButton(button)
	if not button then
		if not minimapWindow then
			return
		end
		button = minimapWindow:recursiveGetChildById("partyMode")
	end
	if not button then
		return
	end

	local inParty = isLocalInParty()
	if button.lastPartyVisible ~= inParty then
		button:setVisible(inParty)
		button.lastPartyVisible = inParty
	end
	if not inParty then
		return
	end

	local mode = (Party and Party.getColorMode) and Party.getColorMode() or 2
	if button.lastPartyMode ~= mode then
		local cfg = partyModeButtons[mode] or partyModeButtons[2]
		button:setImageSource(cfg.image)
		button:setImageClip("0 0 20 20")
		button:setTooltip(cfg.tooltip)
		button.lastPartyMode = mode
	end
end

function togglePartyMode(button)
	if not (Party and Party.cycleColorMode) then
		return
	end
	Party.cycleColorMode()
	if button then
		button.lastPartyMode = nil
	end
	refreshPartyModeButton(button)
end

function getMinimap()
	return minimapWindow
end

function init()
	minimapWindow = g_ui.loadUI("minimap", modules.game_interface.getMainRightPanel())
	minimapWindow.forceHideScrollBar = true

	minimapWindow:getChildById("miniwindowScrollBar"):hide()
	minimapWindow:setContentMinimumHeight(64)
	minimapWindow:setContentMaximumHeight(512)

	local minimapHeight = g_settings.getNumber("minimapHeight")

	if minimapHeight > 0 then
		minimapWindow:setHeight(minimapHeight)
	end

	if not minimapWindow.forceOpen then
		minimapButton = modules.client_topmenu.addRightGameToggleButton("minimapButton", tr("Minimap") .. " (Ctrl+M)", "/images/topbuttons/minimap", toggle)

		minimapButton:setOn(true)
	end

	minimapWidget = minimapWindow:recursiveGetChildById("minimap")

	local gameRootPanel = modules.game_interface.getRootPanel()

	g_keyboard.bindKeyPress("Alt+Left", function()
		minimapWidget:move(1, 0)
	end, gameRootPanel)
	g_keyboard.bindKeyPress("Alt+Right", function()
		minimapWidget:move(-1, 0)
	end, gameRootPanel)
	g_keyboard.bindKeyPress("Alt+Up", function()
		minimapWidget:move(0, 1)
	end, gameRootPanel)
	g_keyboard.bindKeyPress("Alt+Down", function()
		minimapWidget:move(0, -1)
	end, gameRootPanel)
	g_keyboard.bindKeyDown("Ctrl+M", toggle)
	g_keyboard.bindKeyDown("Ctrl+Shift+M", toggleFullMap)
	minimapWindow:setup()
	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline
	})
	connect(LocalPlayer, {
		onPositionChange = updateCameraPosition
	})
	connect(minimapWindow, {
		onGeometryChange = onGeometryChange
	})

	if Party and Party.init then
		Party.init()
	end

	if g_game.isOnline() then
		online()
	else
		applyMinimapHD()
	end
end

function terminate()
  if g_game.isOnline() then
    saveMap()
  end

  if Party and Party.terminate then
    Party.terminate()
  end

  disconnect(g_game, {
    onGameStart = online,
    onGameEnd = offline,
  })

  disconnect(LocalPlayer, {
    onPositionChange = updateCameraPosition
  })

  local gameRootPanel = modules.game_interface.getRootPanel()
  g_keyboard.unbindKeyPress('Alt+Left', gameRootPanel)
  g_keyboard.unbindKeyPress('Alt+Right', gameRootPanel)
  g_keyboard.unbindKeyPress('Alt+Up', gameRootPanel)
  g_keyboard.unbindKeyPress('Alt+Down', gameRootPanel)
  g_keyboard.unbindKeyDown('Ctrl+M')
  g_keyboard.unbindKeyDown('Ctrl+Shift+M')

  minimapWindow:destroy()
  if minimapButton then
    minimapButton:destroy()
  end
end

function toggle()
  if not minimapButton then return end
  if minimapButton:isOn() then
    minimapWindow:close()
    minimapButton:setOn(false)
  else
    minimapWindow:open()
    minimapButton:setOn(true)
  end
end

function onMiniWindowClose()
  if minimapButton then
    minimapButton:setOn(false)
  end
end

function online()
  loadMap()
  applyMinimapHD()
  updateCameraPosition()
  refreshPartyModeButton()
end

function applyMinimapHD()
  if not minimapWidget or not minimapWidget.setUseHD then
    return
  end

  local settings = g_settings.getNode("Minimap") or {}
  local useHD = settings.hd and true or false
  if useHD then
    ensureHDLoaded()
  end
  minimapWidget:setUseHD(useHD)

  local button = minimapWidget:getChildById("hdToggleWidget")
  if button then
    button:setOn(useHD)
  end
end

function ensureHDLoaded()
  if not g_hdmap then
    return false
  end
  g_hdmap.setEnabled(true)
  if g_hdmap.isLoaded and g_hdmap.isLoaded() and g_hdmap.getChunkCount and g_hdmap.getChunkCount() > 0 then
    return true
  end
  local version = g_game.getClientVersion()
  local candidates = {
    '/minimap' .. version .. '.otm',
    '/minimap1098.otm',
    '/fullmap.otm',
  }
  for _, otmFile in ipairs(candidates) do
    if g_resources.fileExists(otmFile) then
      local ok = pcall(function() g_hdmap.load(otmFile) end)
      if ok and g_hdmap.isLoaded and g_hdmap.isLoaded() then
        return true
      end
    end
  end
  return true
end

function toggleHD(button)
  if not minimapWidget then
    return
  end
  if not minimapWidget.setUseHD then
    displayInfoBox("Information", "Rebuild the client to enable HD minimap.")
    return
  end

  local newState = not minimapWidget:isUseHD()
  if newState and not ensureHDLoaded() then
    return
  end
  minimapWidget:setUseHD(newState)
  if g_hdmap then
    g_hdmap.setEnabled(newState)
  end

  if not button then
    button = minimapWidget:getChildById("hdToggleWidget")
  end
  if button then
    button:setOn(newState)
  end

  if minimapWidget and minimapWidget.save then
    minimapWidget:save()
  else
    local settings = g_settings.getNode("Minimap") or {}
    settings.hd = newState
    g_settings.setNode("Minimap", settings)
    pcall(function() g_settings.save() end)
  end
end

function offline()
  if Party and Party.clearAllFlags then
    Party.clearAllFlags()
  end
  saveMap()
  loaded = false
  mapLoadAttempted = false
  if g_hdmap and g_hdmap.onGameEnd then
    g_hdmap.onGameEnd()
  elseif g_hdmap and g_hdmap.setEnabled then
    g_hdmap.setEnabled(false)
  end
end

local function tryLoadOtmm(path)
  if not path or not g_resources.fileExists(path) then
    return false
  end

  if g_minimap.loadOtmm(path) then
    return true
  end

  -- A 0-byte/corrupt copy in the PHYSFS write dir (AppData) can shadow
  -- the real minimap shipped with the client. Drop only tiny files.
  local ok, contents = pcall(function()
    return g_resources.readFileContentsSafe(path)
  end)
  if not ok or type(contents) ~= "string" or #contents >= 64 then
    return false
  end

  pcall(function()
    g_resources.deleteFile(path)
  end)
  if g_resources.fileExists(path) then
    return g_minimap.loadOtmm(path)
  end
  return false
end

function loadMap()
  if loaded or mapLoadAttempted then
    return
  end
  mapLoadAttempted = true

  local clientVersion = g_game.getClientVersion()

  g_minimap.clean()
  loaded = false

  local candidates = {
    '/data/minimap.otmm',
    '/minimap' .. clientVersion .. '.otmm',
    '/minimap.otmm',
  }

  for _, path in ipairs(candidates) do
    if tryLoadOtmm(path) then
      loaded = true
      break
    end
  end

  if not loaded then
    g_logger.error("Minimap couldn't be loaded, file missing?")
  end
  if minimapWidget and minimapWidget.load then
    minimapWidget:load()
  end
end

function saveMap()
  local clientVersion = g_game.getClientVersion()
  local minimapFile = '/minimap' .. clientVersion .. '.otmm'
  pcall(function()
    g_minimap.saveOtmm(minimapFile)
  end)
  if minimapWidget and minimapWidget.save then
    pcall(function()
      minimapWidget:save()
    end)
  end
  if minimapWindow then
    g_settings.set("minimapHeight", minimapWindow:getHeight())
  end
end

function updateCameraPosition()
  local player = g_game.getLocalPlayer()
  if not player then return end
  local pos = player:getPosition()
  if not pos then return end
  if not minimapWidget:isDragging() then
    if not fullmapView then
      minimapWidget:setCameraPosition(player:getPosition())
    end
    minimapWidget:setCrossPosition(player:getPosition())
  end
end

function toggleFullMap()
  if not fullmapView then
    fullmapView = true
    minimapWidget:setParent(modules.game_interface.getRootPanel())
    minimapWidget:fill('parent')
    minimapWidget:setAlternativeWidgetsVisible(true)
  else
    fullmapView = false
    minimapWidget:setParent(minimapWindow:getChildById('contentsPanel'))
    minimapWidget:fill('parent')
    minimapWidget:setAlternativeWidgetsVisible(false)
  end

  local zoom = oldZoom or 0
  local pos = oldPos or minimapWidget:getCameraPosition()
  oldZoom = minimapWidget:getZoom()
  oldPos = minimapWidget:getCameraPosition()
  minimapWidget:setZoom(zoom)
  minimapWidget:setCameraPosition(pos)
end

function onGeometryChange(self, oldRect, newRect)
	modules.game_interface.onGeometryChange(self, oldRect, newRect)
end

function reloadResizer()
	if minimapWindow.ignoreResizerRecursive then
		return
	end

	local resizeBorder = minimapWindow:getChildById("bottomResizeBorder")

	if not resizeBorder then
		return
	end

	minimapWindow.ignoreResizerRecursive = true

	resizeBorder:reloadHeight()

	minimapWindow.ignoreResizerRecursive = false
end