-- @docclass
UIWindow = extends(UIWidget, "UIWindow")

function UIWindow.create()
  local window = UIWindow.internalCreate()
  window:setTextAlign(AlignTopCenter)
  window:setDraggable(true)  
  window:setAutoFocusPolicy(AutoFocusFirst)
  return window
end

function UIWindow:onKeyDown(keyCode, keyboardModifiers)
  if keyboardModifiers == KeyboardNoModifier then
    if keyCode == KeyEnter then
      signalcall(self.onEnter, self)
    elseif keyCode == KeyEscape then
      signalcall(self.onEscape, self)
    end
  end
end

function UIWindow:onFocusChange(focused)
  if focused then self:raise() end
end

function UIWindow:onDragEnter(mousePos)
  if self.static then
    return false
  end
  self:breakAnchors()
  self.movingReference = { x = mousePos.x - self:getX(), y = mousePos.y - self:getY() }
  return true
end

local function uiWindowSkipId(id)
  if not id or id == "" then
    return true
  end
  id = id:lower()
  return id == "countwindow" or id == "logoutwindow" or id == "exitwindow"
    or id:find("message", 1, true) or id:find("confirm", 1, true)
    or id:find("popup", 1, true)
end

function UIWindow:shouldSaveLayout()
  if self:getClassName() == "UIMiniWindow" then
    return false
  end
  if self.static then
    return false
  end
  if self.save == false then
    return false
  end
  local ok, id = pcall(function() return self:getId() end)
  if not ok then
    return false -- widget was destroyed mid-drag; nothing left to save
  end
  if uiWindowSkipId(id) then
    return false
  end
  if self:getClassName() == "UIMessageBox" then
    return false
  end
  return self.save == true
end

function UIWindow:saveLayout()
  if not self:shouldSaveLayout() or not g_game.isOnline() then
    return
  end
  if not GetMiniWindowsData then
    return
  end

  local settings = GetMiniWindowsData()
  settings.__uiWindows = settings.__uiWindows or {}
  local pos = self:getPosition()
  settings.__uiWindows[self:getId()] = {
    x = pos.x,
    y = pos.y,
    width = self:getWidth(),
    height = self:getHeight(),
    visible = self:isVisible()
  }
  SaveMiniWindowsData(settings)
end

function UIWindow:restoreLayout()
  if not self:shouldSaveLayout() or not GetMiniWindowsData then
    return
  end

  local settings = GetMiniWindowsData()
  local cfg = settings.__uiWindows and settings.__uiWindows[self:getId()]
  if type(cfg) ~= "table" then
    return
  end

  if cfg.x and cfg.y then
    self:breakAnchors()
    self:setPosition({ x = cfg.x, y = cfg.y })
    self:bindRectToParent()
  end
  if cfg.width and cfg.width > 0 then
    self:setWidth(cfg.width)
  end
  if cfg.height and cfg.height > 0 then
    self:setHeight(cfg.height)
  end
end

function ApplyAllUIWindowLayouts()
  if not rootWidget then
    return
  end
  local all = rootWidget:recursiveGetChildren()
  for i = 1, #all do
    local widget = all[i]
    if widget and widget.getClassName and widget:getClassName() == "UIWindow" and widget.restoreLayout then
      widget:restoreLayout()
    end
  end
end

function UIWindow:onDragLeave(droppedWidget, mousePos)
  self:saveLayout()
end

function UIWindow:onVisibilityChange(visible)
  if visible and not self._layoutRestored then
    self._layoutRestored = true
    self:restoreLayout()
  elseif self._layoutRestored then
    self:saveLayout()
  end
end

function UIWindow:onDragMove(mousePos, mouseMoved)
  if self.static then
    return
  end
  local pos = { x = mousePos.x - self.movingReference.x, y = mousePos.y - self.movingReference.y }
  self:setPosition(pos)
  self:bindRectToParent()
end
