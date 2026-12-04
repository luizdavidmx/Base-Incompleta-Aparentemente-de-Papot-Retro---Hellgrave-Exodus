local settings = {}
local dirtyCharacters = {}
ChangedProfile = false

local currentPresetName = nil

local function sanitize(name)
  return (tostring(name):gsub("[^%w ]", "_"))
end

local function presetDir(name)
  return "/settings/preset_" .. sanitize(name)
end

local function ensureSettingsRoot()
  if not g_resources.directoryExists("/settings/") then
    g_resources.makeDir("/settings/")
  end
end

local function ensurePresetDir(name)
  ensureSettingsRoot()
  local path = presetDir(name)
  if not g_resources.directoryExists(path) then
    g_resources.makeDir(path)
  end
  return path
end

function init()
  connect(g_game, {
    onGameStart = online,
    onGameEnd = offline
  })

  g_keyboard.bindKeyDown('Ctrl+J', switchToNextPreset)
  ensurePresetDir("default")
end

function terminate()
  disconnect(g_game, {
    onGameStart = online,
    onGameEnd = offline
  })

  g_keyboard.unbindKeyDown('Ctrl+J')
end

-- loads settings on character login
function online()
  ChangedProfile = false

  load()

  local characterName = g_game.getCharacterName()
  local preset = (characterName and settings[characterName]) or characterName or "default"

  setCurrentPreset(preset)
end

function setCurrentPreset(name)
  currentPresetName = name
  return ensurePresetDir(name)
end

function getCurrentPreset()
  if currentPresetName and currentPresetName ~= "" then
    return currentPresetName
  end

  local characterName = g_game.getCharacterName()
  if characterName and characterName ~= "" then
    return characterName
  end

  return "default"
end

function listKnownPresets()
  local names = {}

  if not g_resources.directoryExists("/settings/") then
    return names
  end

  local entries = g_resources.listDirectoryFiles("/settings/")
  for _, entry in ipairs(entries) do
    local name = entry:match("^preset_(.+)$")
    if name and g_resources.directoryExists("/settings/" .. entry) then
      table.insert(names, name)
    end
  end

  return names
end

function switchToPreset(name)
  if not g_game.isOnline() or not name or #name == 0 then
    return
  end

  if name == getCurrentPreset() then
    return
  end

  setCurrentPreset(name)
  onProfileChange(false)

  if modules.game_textmessage then
    modules.game_textmessage.displayGameMessage(tr('Preset: %s', name))
  end
end

function switchToNextPreset()
  if not g_game.isOnline() then
    return
  end

  local names = listKnownPresets()
  if #names == 0 then
    table.insert(names, getCurrentPreset())
  end

  table.sort(names)

  local current = getCurrentPreset()
  local currentIndex = 1
  for i, name in ipairs(names) do
    if name == current then
      currentIndex = i
      break
    end
  end

  local nextName = names[(currentIndex % #names) + 1]

  switchToPreset(nextName)
end

function getSettingsFilePath(fileNameWithFormat)
  return ensurePresetDir(getCurrentPreset()) .. "/" .. fileNameWithFormat
end

function offline()
  onProfileChange(true)
end

function onProfileChange(isOffline)
  if not isOffline then
    if not g_game.isOnline() then return end
    -- had to apply some delay
    scheduleEvent(collectiveReload, 100)
  end

  local characterName = g_game.getCharacterName()

  if characterName then
    settings[characterName] = getCurrentPreset()
    dirtyCharacters[characterName] = true
    save()
  end
end

-- collection of refresh functions from different modules
function collectiveReload()
  if modules.game_topbar then
    modules.game_topbar.refresh(true)
  end
  if modules.game_bot then
    modules.game_bot.refresh()
  end
  if modules.game_actionbar then
    modules.game_actionbar.refresh()
  end
  if modules.game_trainer then
    modules.game_trainer.load()
  end
  if modules.game_hotkeys then
    modules.game_hotkeys.reload()
  end
end

-- json handlers
function load()
  local file = "/settings/character_presets.json"
  if g_resources.fileExists(file) then
    local status, result = pcall(function()
        return json.decode(g_resources.readFileContents(file))
    end)
    if not status then
        return onError(
                   "Error while reading presets file. To fix this problem you can delete character_presets.json. Details: " ..
                       result)
    end
    settings = result
  end
end

function save()
  local file = "/settings/character_presets.json"

  local onDisk = {}
  if g_resources.fileExists(file) then
    local readStatus, readResult = pcall(function()
      return json.decode(g_resources.readFileContents(file))
    end)
    if readStatus and type(readResult) == "table" then
      onDisk = readResult
    end
  end

  for characterName in pairs(dirtyCharacters) do
    onDisk[characterName] = settings[characterName]
  end

  settings = onDisk

  local status, result = pcall(function() return json.encode(settings, 2) end)
  if not status then
      return onError(
                 "Error while saving preset settings. Data won't be saved. Details: " ..
                     result)
  end
  if result:len() > 100 * 1024 * 1024 then
      return onError(
                 "Something went wrong, file is above 100MB, won't be saved")
  end
  g_resources.writeFileContents(file, result)
end
