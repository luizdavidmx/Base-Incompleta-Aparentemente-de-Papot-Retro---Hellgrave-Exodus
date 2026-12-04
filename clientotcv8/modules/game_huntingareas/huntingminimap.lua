-- chunkname: @/modules/game_huntingareas/huntingminimap.lua

UIHuntingMinimap = extends(UIMinimap, "UIHuntingMinimap")

function UIHuntingMinimap.create()
  local minimap = UIHuntingMinimap.internalCreate()

  minimap.autowalk = true
  minimap.mousewheel = true
  minimap.floorchange = true
  minimap.allowNextRelease = false

  return minimap
end

function UIHuntingMinimap:onCreate() end
function UIHuntingMinimap:onSetup() end
function UIHuntingMinimap:onDestroy() end
function UIHuntingMinimap:onVisibilityChange() end

-- Atualiza o cross quando a câmera muda
function UIHuntingMinimap:onCameraPositionChange(cameraPos)
  if self.cross and self.cross.pos then
    self:centerInPosition(self.cross, self.cross.pos)
  end
end

-- Cria e posiciona o cross
function UIHuntingMinimap:setCrossPosition(pos)
  if not pos then return end

  if not self.cross then
    self.cross = g_ui.createWidget("MinimapCross", self)
    self.cross:setIcon("/images/game/minimap/cross")
  end

  self.cross.pos = pos
  self:centerInPosition(self.cross, pos)
end

-- Centraliza no player ou cross
function UIHuntingMinimap:reset()
  self:setZoom(0)
  local player = g_game.getLocalPlayer()
  if player and player:getPosition() then
    self:setCameraPosition(player:getPosition())
    self:setCrossPosition(player:getPosition())
  elseif self.cross and self.cross.pos then
    self:setCameraPosition(self.cross.pos)
  end
end

-- Move a câmera
function UIHuntingMinimap:move(x, y)
  local cameraPos = self:getCameraPosition()
  if not cameraPos then return end

  local scale = math.min(self:getScale(), 1)
  local dx = x / scale
  local dy = y / scale

  self:setCameraPosition({
    x = cameraPos.x - dx,
    y = cameraPos.y - dy,
    z = cameraPos.z
  })
end

-- Zoom com o scroll do mouse
function UIHuntingMinimap:onMouseWheel(mousePos, direction)
  if not self.mousewheel then return end
  if direction == MouseWheelUp then
    self:zoomIn()
  elseif direction == MouseWheelDown then
    self:zoomOut()
  end
end

-- Clique e arraste do mouse
function UIHuntingMinimap:onMousePress(pos, button)
  if button == MouseLeftButton then
    self.allowNextRelease = true
  end
  return true
end

function UIHuntingMinimap:onMouseRelease(pos, button)
  if not self.allowNextRelease then return true end
  self.allowNextRelease = false

  local mapPos = self:getTilePosition(pos)
  if not mapPos then return end

  if button == MouseLeftButton then
    local player = g_game.getLocalPlayer()
    if player and self.autowalk then
      player:autoWalk(mapPos)
    end
    self:setCrossPosition(mapPos)
    return true
  end
  return false
end

-- Arrastar o mapa com o mouse
function UIHuntingMinimap:onDragEnter(pos)
  self.dragReference = pos
  self.dragCameraReference = self:getCameraPosition()
  return true
end

function UIHuntingMinimap:onDragMove(pos, moved)
  if not self.dragReference or not self.dragCameraReference then return true end
  local scale = math.min(self:getScale(), 1)
  local dx = (self.dragReference.x - pos.x) / scale
  local dy = (self.dragReference.y - pos.y) / scale

  self:setCameraPosition({
    x = self.dragCameraReference.x + dx,
    y = self.dragCameraReference.y + dy,
    z = self.dragCameraReference.z
  })
  return true
end

function UIHuntingMinimap:onDragLeave(widget, pos)
  self.dragReference = nil
  self.dragCameraReference = nil
  return true
end

-- Aplicar estilo (autowalk, floorchange, etc)
function UIHuntingMinimap:onStyleApply(styleName, styleNode)
  for name, value in pairs(styleNode) do
    if name == "autowalk" then
      self.autowalk = value
    elseif name == "mousewheel" then
      self.mousewheel = value
    elseif name == "floorchange" then
      self.floorchange = value
    end
  end
end

-- Controle de andares
function UIHuntingMinimap:floorUp()
  if not self.floorchange then return end
  local cameraPos = self:getCameraPosition()
  if not cameraPos then return end
  if cameraPos.z > 0 then
    cameraPos.z = cameraPos.z - 1
    self:setCameraPosition(cameraPos)
    if self.cross and self.cross.pos then
      self.cross.pos.z = cameraPos.z
      self:setCrossPosition(self.cross.pos)
    end
  end
end

function UIHuntingMinimap:floorDown()
  if not self.floorchange then return end
  local cameraPos = self:getCameraPosition()
  if not cameraPos then return end
  if cameraPos.z < 15 then
    cameraPos.z = cameraPos.z + 1
    self:setCameraPosition(cameraPos)
    if self.cross and self.cross.pos then
      self.cross.pos.z = cameraPos.z
      self:setCrossPosition(self.cross.pos)
    end
  end
end

-- Suporte para teclas ↑ e ↓
function UIHuntingMinimap:onKeyDown(keyCode, keyboardModifiers)
  if not self.floorchange then return false end
  if keyCode == KeyUp or keyCode == KeyArrowUp or keyCode == KeyPageUp then
    self:floorUp()
    return true
  elseif keyCode == KeyDown or keyCode == KeyArrowDown or keyCode == KeyPageDown then
    self:floorDown()
    return true
  end
  return false
end
