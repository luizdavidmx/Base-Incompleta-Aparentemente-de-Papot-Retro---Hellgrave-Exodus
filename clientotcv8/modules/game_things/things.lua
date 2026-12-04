filename =  nil
loaded = false

function setFileName(name)
  filename = name
end

function isLoaded()
  return loaded
end

function load()
  local hdMode = g_settings.getBoolean('HDMode') and 2 or 1
  if g_sprites and g_sprites.setModeOverride then
    g_sprites.setModeOverride(hdMode)
  end
  if g_app.setHDMode then
    g_app.setHDMode(hdMode == 2)
  end

  if loaded and g_sprites and g_sprites.isLoaded and g_sprites.isLoaded() then
    if g_sprites.hotSwap then
      pcall(function() g_sprites.hotSwap(hdMode) end)
    end
    return
  end

  if g_hdmap and g_hdmap.pauseBaking then
    pcall(function() g_hdmap.pauseBaking() end)
  end

  local version = g_game.getClientVersion()
  local things = g_settings.getNode('things')
  
  local datPath, sprPath, otmlPath
  if things and things["data"] ~= nil and things["sprites"] ~= nil and things["tibia"] ~= nil then
    datPath = resolvepath('/things/' .. things["data"])
    sprPath = resolvepath('/things/' .. things["sprites"])
    otmlPath = resolvepath('/things/' .. things["tibia"])
  else
    if filename then
      datPath = resolvepath('/things/' .. filename)
      sprPath = resolvepath('/things/' .. filename)
      otmlPath = resolvepath('/things/' .. filename)
    else
      datPath = resolvepath('/things/' .. version .. '/Tibia')
      sprPath = resolvepath('/things/' .. version .. '/Tibia')
      otmlPath = resolvepath('/things/' .. version .. '/Tibia')
    end
  end

  local errorMessage = ''
  if not g_things.loadDat(datPath) then
    if not g_game.getFeature(GameSpritesU32) then
      g_game.enableFeature(GameSpritesU32)
      if not g_things.loadDat(datPath) then
        errorMessage = errorMessage .. tr("Unable to load dat file, please place a valid dat in '%s'", datPath) .. '\n'
      end
    else
      errorMessage = errorMessage .. tr("Unable to load dat file, please place a valid dat in '%s'", datPath) .. '\n'
    end
  end
  if not g_sprites.loadSpr(sprPath) then
    errorMessage = errorMessage .. tr("Unable to load spr file, please place a valid spr in '%s'", sprPath)
  end
  if not g_things.loadOtml(otmlPath) then
    errorMessage = errorMessage .. tr("Unable to load otml file, please place a valid otml in '%s'", otmlPath)
end

  loaded = (errorMessage:len() == 0)

  if errorMessage:len() > 0 then
    local messageBox = displayErrorBox(tr('Error'), errorMessage)
    addEvent(function() messageBox:raise() messageBox:focus() end)


  end
end
