filename = nil
loaded = false

function setFileName(name)
  filename = name
end

function isLoaded()
  return loaded
end

function load()
  local version = g_game.getClientVersion()
  local things = g_settings.getNode('things')

  local datPath, sprPath, creaturesOtmlPath, itemsOtmlPath, effectsOtmlPath

  if things and things["data"] ~= nil and things["sprites"] ~= nil and things["tibia"] ~= nil then
    datPath = resolvepath('/things/' .. things["data"])
    sprPath = resolvepath('/things/' .. things["sprites"])
    creaturesOtmlPath = resolvepath('/things/' .. things["tibia"] .. "/creatures.otml")
    itemsOtmlPath = resolvepath('/things/' .. things["tibia"] .. "/items.otml")
    effectsOtmlPath = resolvepath('/things/' .. things["tibia"] .. "/effects.otml")
  else
    if filename then
      datPath = resolvepath('/things/' .. filename)
      sprPath = resolvepath('/things/' .. filename)
      creaturesOtmlPath = resolvepath('/things/' .. filename .. "/creatures.otml")
      itemsOtmlPath = resolvepath('/things/' .. filename .. "/items.otml")
      effectsOtmlPath = resolvepath('/things/' .. filename .. "/effects.otml")
    else
      datPath = resolvepath('/things/' .. version .. '/Tibia')
      sprPath = resolvepath('/things/' .. version .. '/Tibia')
      creaturesOtmlPath = resolvepath('/things/' .. version .. '/creatures.otml')
      itemsOtmlPath = resolvepath('/things/' .. version .. '/items.otml')
      effectsOtmlPath = resolvepath('/things/' .. version .. '/effects.otml')
    end
  end

  local errorMessage = ''

  -- Load DAT file
  if not g_things.loadDat(datPath) then
    if not g_game.getFeature(GameSpritesU32) then
      g_game.enableFeature(GameSpritesU32)
      if not g_things.loadDat(datPath) then
        errorMessage = errorMessage .. tr("Unable to load dat file, please place a valid dat in '%s'", datPath) .. '\n'
      end
    else
      errorMessage = errorMessage .. tr("Unable to load dat file, please place a valid dat in '%s'", datPath) .. '\n'
    end
  else
  end

  -- Load SPR file
  if not g_sprites.loadSpr(sprPath) then
    errorMessage = errorMessage .. tr("Unable to load spr file, please place a valid spr in '%s'", sprPath)
  else
  end

  -- Load OTML files
  if not g_things.loadOtml(creaturesOtmlPath) then
    errorMessage = errorMessage .. tr("Unable to load creatures otml file, please place a valid otml in '%s'", creaturesOtmlPath)
  else
  end

  if not g_things.loadOtml(itemsOtmlPath) then
    errorMessage = errorMessage .. tr("Unable to load items otml file, please place a valid otml in '%s'", itemsOtmlPath)
  else
  end

  if not g_things.loadOtml(effectsOtmlPath) then
    errorMessage = errorMessage .. tr("Unable to load effects otml file, please place a valid otml in '%s'", effectsOtmlPath)
  else
  end

  -- Set loaded status
  loaded = (errorMessage:len() == 0)

  if not loaded then
    local messageBox = displayErrorBox(tr('Error'), errorMessage)
    addEvent(function() messageBox:raise() messageBox:focus() end)
  else
  end
end
