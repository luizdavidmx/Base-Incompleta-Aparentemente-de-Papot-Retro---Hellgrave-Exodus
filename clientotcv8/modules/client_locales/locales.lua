dofile 'neededtranslations'

local defaultLocaleName = 'en'
local installedLocales
local currentLocale
local missingTranslations = {}
local localesWindow = nil

function restartClient()
  if g_app and g_app.restart then
    g_app.restart()
    return
  end

  if g_app and g_app.exit then
    g_app.exit()
    return
  end
end

function isPlayerInProtectionZone()
  if modules.game_inventory and modules.game_inventory.checkPz then
    local ok, result = pcall(function()
      return modules.game_inventory.checkPz()
    end)

    if ok then
      return result == true
    end
  end

  return false
end

function canChangeLocale()
  if not g_game.isOnline() then
    return true
  end

  if isPlayerInProtectionZone() then
    return true
  end

  if localesWindow then
    localesWindow:destroy()
    localesWindow = nil
  end

  displayInfoBox(
    tr('Protection Zone Required'),
    tr('You can only change language while inside a protection zone.')
  )

  return false
end

function createWindow()
  if localesWindow then
    localesWindow:destroy()
    localesWindow = nil
  end

  localesWindow = g_ui.displayUI('locales')
  if not localesWindow then
    return
  end

  local localesPanel = localesWindow:getChildById('localesPanel')
  if not localesPanel then
    return
  end

  local layout = localesPanel:getLayout()
  local spacing = layout:getCellSpacing()
  local size = layout:getCellSize()

  local count = 0

  for name, locale in pairs(installedLocales or {}) do
    local widget = g_ui.createWidget('LocalesButton', localesPanel)
    widget:setImageSource('/images/flags/' .. name)
    widget:setText(locale.languageName or name)
    widget.onClick = function()
      selectFirstLocale(name)
    end

    count = count + 1
  end

  count = math.max(1, math.min(count, 3))
  localesPanel:setWidth(size.width * count + spacing * (count - 1))

  addEvent(function()
    addEvent(function()
      if localesWindow then
        localesWindow:raise()
        localesWindow:focus()
      end
    end)
  end)
end

function selectFirstLocale(name)
  if not canChangeLocale() then
    return
  end

  if localesWindow then
    localesWindow:destroy()
    localesWindow = nil
  end

  if not setLocale(name) then
    return
  end

  g_settings.save()

  displayInfoBox(
    tr('Information'),
    tr('Restarting client to apply changes...')
  )

  scheduleEvent(function()
    if g_game.isOnline() then
      modules.game_interface.tryLogout(false)
    end

    scheduleEvent(function()
      restartClient()
    end, 500)
  end, 500)
end

function init()
  installedLocales = {}
  missingTranslations = {}

  installLocales('/locales')

  local userLocaleName = g_settings.get('locale', 'false')

  if userLocaleName ~= 'false' and setLocale(userLocaleName) then
    pdebug('Using configured locale: ' .. userLocaleName)
  else
    setLocale(defaultLocaleName)
    -- connect(g_app, { onRun = createWindow })
  end
end

function terminate()
  if localesWindow then
    localesWindow:destroy()
    localesWindow = nil
  end

  installedLocales = nil
  currentLocale = nil
  missingTranslations = {}

  -- disconnect(g_app, { onRun = createWindow })
end

function generateNewTranslationTable(localename)
  if not installedLocales then
    return
  end

  local locale = installedLocales[localename]
  if not locale then
    return
  end

  for _i, k in pairs(neededTranslations or {}) do
    local trans = locale.translation[k]

    k = k:gsub('\n', '\\n')
    k = k:gsub('\t', '\\t')
    k = k:gsub('\"', '\\\"')

    if trans then
      trans = trans:gsub('\n', '\\n')
      trans = trans:gsub('\t', '\\t')
      trans = trans:gsub('\"', '\\\"')
    end

    if not trans then
      print('    ["' .. k .. '"] = false,')
    else
      print('    ["' .. k .. '"] = "' .. trans .. '",')
    end
  end
end

function installLocale(locale)
  if not locale or not locale.name then
    error('Unable to install locale.')
  end

  if _G.allowedLocales and not _G.allowedLocales[locale.name] then
    return
  end

  locale.translation = locale.translation or {}

  if locale.name ~= defaultLocaleName then
    local updatesNamesMissing = {}

    for _, k in pairs(neededTranslations or {}) do
      if locale.translation[k] == nil then
        updatesNamesMissing[#updatesNamesMissing + 1] = k
      end
    end

    if #updatesNamesMissing > 0 then
      pdebug('Locale \'' .. locale.name .. '\' is missing ' .. #updatesNamesMissing .. ' translations.')

      for _, name in pairs(updatesNamesMissing) do
        pdebug('["' .. name .. '"] = "",')
      end
    end
  end

  local installedLocale = installedLocales[locale.name]

  if installedLocale then
    installedLocale.translation = installedLocale.translation or {}

    for word, translation in pairs(locale.translation or {}) do
      installedLocale.translation[word] = translation
    end
  else
    installedLocales[locale.name] = locale
  end
end

function installLocales(directory)
  dofiles(directory)
end

function setLocale(name)
  if not installedLocales then
    return false
  end

  local locale = installedLocales[name]

  if locale == currentLocale then
    return true
  end

  if not locale then
    pwarning('Locale ' .. tostring(name) .. ' does not exist.')
    return false
  end

  currentLocale = locale
  g_settings.set('locale', name)

  if onLocaleChanged then
    onLocaleChanged(name)
  end

  return true
end

function getInstalledLocales()
  return installedLocales
end

function getCurrentLocale()
  return currentLocale
end

function _G.tr(text, ...)
  if currentLocale then
    if tonumber(text) and currentLocale.formatNumbers then
      local number = tostring(text):split('.')
      local out = ''
      local reverseNumber = number[1]:reverse()

      for i = 1, #reverseNumber do
        out = out .. reverseNumber:sub(i, i)

        if i % 3 == 0 and i ~= #reverseNumber then
          out = out .. currentLocale.thousandsSeperator
        end
      end

      if number[2] then
        out = number[2]:reverse() .. currentLocale.decimalSeperator .. out
      end

      return out:reverse()

    elseif tostring(text) then
      local translation = currentLocale.translation[text]

      if not translation then
        if translation == nil then
          if currentLocale.name ~= defaultLocaleName then
            if not missingTranslations[text] then
              pdebug('Unable to translate: "' .. tostring(text) .. '"')
              missingTranslations[text] = true
            end
          end
        end

        translation = text
      end

      local success, result = pcall(string.format, translation, ...)

      if success then
        return result
      end

      return translation
    end
  end

  return text
end