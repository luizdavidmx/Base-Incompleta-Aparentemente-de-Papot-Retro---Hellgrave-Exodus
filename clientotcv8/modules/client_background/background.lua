local background
local infoWindow

local infoTexts = {
  [1] = "My Project",
  [2] = "Version 7.4",
  [3] = "Developed ",
  [4] = "by",
  [5] = "My Project.",
  [6] = "Official website",
  [7] = "My Project",
}

function init()
  local status, result = pcall(function()
    background = g_ui.displayUI('background')
    if not background then return end
    background:lower()

    infoWindow = background:getChildById('infoBox')
    if infoWindow then
      infoWindow:hide()
    end

    connect(g_game, { onGameStart = hide, onGameEnd = show })
  end)

  if not status then
    perror("Erro ao inicializar client_background: " .. result)
  end
end

function terminate()
  disconnect(g_game, { onGameStart = hide, onGameEnd = show })
  if infoWindow then infoWindow:destroy() end
  if background then background:destroy() end
  background = nil
end

function hide()
  background:hide()
  modules.client_topmenu.getTopMenu():setHeight(50)
end

function show()
  background:show()
  modules.client_topmenu.getTopMenu():setHeight(0)
end

function infoShow()
  if infoWindow and not infoWindow:isVisible() then
    setClientInfo()
    infoWindow:show()
  end
end

function infoHide()
  if infoWindow and infoWindow:isVisible() then
    infoWindow:hide()
  end
end

function setClientInfo()
  if not infoWindow then return end
  for i, text in pairs(infoTexts) do
    local labelWidget = infoWindow:getChildById('infoLabel' .. i)
    if labelWidget then
      labelWidget:setText(text)
    end
  end
end

function getBackground()
  return background
end

function openWebsite()
  g_platform.openUrl("https://myproject.com.br")
end

function createAcc()
  g_platform.openUrl('https://myproject.com.br/account/create?ref=MYPROJECT')
end