UIMiniWindowContainer = extends(UIWidget, "UIMiniWindowContainer")

function UIMiniWindowContainer.create()
    local container = UIMiniWindowContainer.internalCreate()
    container.scheduledWidgets = {}
    container:setFocusable(false)
    container:setPhantom(true)
    container.reorderMarginEventRunning = false
    container.geometryEventScheduled = false
    return container
end

function UIMiniWindowContainer:getLastVisibleChild()
    local children = self:getChildren()
    for i = #children, 1, -1 do
        if children[i]:isVisible() and not children[i].isBlankMainPanel then
            return children[i]
        end
    end
    return nil
end

function UIMiniWindowContainer:isChildReOrderToggle()
    return true
end

function UIMiniWindowContainer:updateChildrenIndexStates()
end

function UIMiniWindowContainer:reloadChildReorderMargin(lastVisibleChild)
    if not self:isChildReOrderToggle() or not self:isExplicitlyVisible() or self:isMainPanel() then
        return
    end
    if self.reorderMarginEventRunning then
        return
    end
    self.reorderMarginEventRunning = true
    self.reorderMarginEvent = addEvent(function()
        if lastVisibleChild == nil then
            local children = self:getChildren()
            for i = #children, 1, -1 do
                if children[i]:isVisible() then
                    lastVisibleChild = children[i]
                    break
                end
            end
        end
        if lastVisibleChild ~= nil then
            local offset = lastVisibleChild:getY() + lastVisibleChild:getHeight() + lastVisibleChild:getMarginTop() + lastVisibleChild:getMarginBottom()
            self:setImageOffsetY(offset - self:getY())
            self:setImageHeight(self:getHeight() - offset)
        else
            self:setImageOffsetY(0)
            self:setImageHeight(self:getHeight())
        end
        self.reorderMarginEventRunning = false
    end)
end

function UIMiniWindowContainer:fitAll(noRemoveChild)
    if not self:isVisible() then
        return
    end
    if not noRemoveChild then
        local children = self:getChildren()
        if #children > 0 then
            noRemoveChild = children[#children]
        else
            return
        end
    end
    local sumHeight = 0
    local children = self:getChildren()
    for i=1,#children do
        if children[i]:isVisible() then
            sumHeight = sumHeight + children[i]:getHeight()
        end
    end
    local selfHeight = self:getHeight() - (self:getPaddingTop() + self:getPaddingBottom())
    if sumHeight <= selfHeight then
        return
    end
    local removeChildren = {}
    local limit = 100  -- Limita o n�mero de itera��es para evitar loop infinito
    local maximumHeight = selfHeight - (sumHeight - noRemoveChild:getHeight())
    if noRemoveChild:isResizeable() and noRemoveChild:getMinimumHeight() <= maximumHeight then
        sumHeight = sumHeight - noRemoveChild:getHeight() + maximumHeight
        addEvent(function() noRemoveChild:setHeight(maximumHeight) end)
    end
    for i=#children,1,-1 do
        if sumHeight <= selfHeight or limit <= 0 then break end
        limit = limit - 1
        local child = children[i]
        if child ~= noRemoveChild and not child.save then
            local childHeight = child:getHeight()
            sumHeight = sumHeight - childHeight
            table.insert(removeChildren, child)
        end
    end
    limit = 100
    for i=#children,1,-1 do
        if sumHeight <= selfHeight or limit <= 0 then break end
        limit = limit - 1
        local child = children[i]
        if child ~= noRemoveChild and child:isVisible() and not child.forceOpen then
            local childHeight = child:getHeight()
            sumHeight = sumHeight - childHeight
            table.insert(removeChildren, child)
        end
    end
    limit = 100
    for i=#children,1,-1 do
        if sumHeight <= selfHeight or limit <= 0 then break end
        limit = limit - 1
        local child = children[i]
        if child ~= noRemoveChild and child:isVisible() then
            local childHeight = child:getHeight() - 50
            sumHeight = sumHeight - childHeight
            table.insert(removeChildren, child)
        end
    end
    for i=1,#removeChildren do
        if removeChildren[i].forceOpen then
            removeChildren[i]:minimize(true)
        else
            removeChildren[i]:close()
        end
    end
end

function UIMiniWindowContainer:onDrop(widget, mousePos)
    if widget:getClassName() == "UIMiniWindow" and (widget:isFromMainPanel() and not self:isMainPanel() or not widget:isFromMainPanel() and self:isMainPanel()) then
        return
    end
    if widget.movedWidget ~= nil and widget.movedWidget.isBlankMainPanel then
        return
    end
    if widget.UIMiniWindowContainer then
        local oldParent = widget:getParent()
        if oldParent == self then
            return true
        end
        if oldParent then
            oldParent:removeChild(widget)
        end
        if widget.movedWidget then
            local index = self:getChildIndex(widget.movedWidget)
            self:insertChild(index + widget.movedIndex, widget)
        else
            self:addChild(widget)
        end
        self:fitAll(widget)
        return true
    end
end

function UIMiniWindowContainer:moveTo(newPanel)
    if not newPanel or newPanel == self then
        return
    end
    local childrenCopy = table.copy(self:getChildren())
    for _, child in ipairs(childrenCopy) do
        newPanel:addChild(child)
    end
    newPanel:fitAll()
    newPanel:updateChildrenIndexStates()
end

function UIMiniWindowContainer:swapInsert(widget, index)
    local oldParent = widget:getParent()
    local oldIndex = self:getChildIndex(widget)
    if oldParent == self and oldIndex ~= index then
        local oldWidget = self:getChildByIndex(index)
        if oldWidget then
            self:removeChild(oldWidget)
            self:insertChild(oldIndex, oldWidget)
        end
        self:removeChild(widget)
        self:insertChild(index, widget)
    end
end

function UIMiniWindowContainer:isMainPanel()
    return self.mainRightSizePanel
end

function UIMiniWindowContainer:loadScheduledInserts()
    local settings = GetMiniWindowsData()
    if settings and next(settings) ~= nil then
        for _, child in ipairs(self:getChildren()) do
            child.miniLoaded = true
        end
        return
    end
    local lastOrderWindows = {}
    local childrenCopy = table.copy(self:getChildren())
    for _, widget in ipairs(childrenCopy) do
        if widget.save and settings and settings[widget:getId()] then
            local idx = tonumber(settings[widget:getId()].parentIndex)
            if idx and not widget.markedScheduled then
                self:scheduleInsert(widget, idx)
            end
        end
    end
    for _, widget in ipairs(childrenCopy) do
        self:removeChild(widget)
        if widget.markedScheduled == nil then
            table.insert(lastOrderWindows, widget)
        else
            local stillScheduled = false
            for _, scheduled in pairs(self.scheduledWidgets) do
                if scheduled == widget then
                    stillScheduled = true
                    break
                end
            end
            if not stillScheduled then
                widget.markedScheduled = nil
                table.insert(lastOrderWindows, widget)
            end
        end
    end
    local index = 1
    local scheduledKeys = {}
    for k in pairs(self.scheduledWidgets) do
        table.insert(scheduledKeys, k)
    end
    table.sort(scheduledKeys, function(a, b)
        return tonumber(a) < tonumber(b)
    end)
    for _, key in ipairs(scheduledKeys) do
        local widget = self.scheduledWidgets[key]
        if widget and not widget:isDestroyed() then
            self:addChild(widget)
            widget.miniIndex = index
            widget.miniLoaded = true
            index = index + 1
            local selfSettings = settings[widget:getId()]
            if selfSettings then
                if widget.forceOpen or not selfSettings.closed then
                    widget:open(true)
                    if widget.openSideButtonCallback ~= nil then
                        widget.openSideButtonCallback()
                    end
                elseif not widget.containerWindow then
                    widget:close(true)
                end
                if selfSettings.minimized and not widget.forceOpen then
                    widget:minimize(true)
                elseif selfSettings.height and widget:isResizeable() then
                    widget:setHeight(selfSettings.height)
                elseif selfSettings.height and not widget:isResizeable() then
                    widget:eraseSettings({height = true})
                end
                if selfSettings.locked then
                    widget:lock(true)
                end
            elseif widget.forceOpen or widget.autoOpen then
                widget:open(true)
            end
            widget:fitOnParent()
            if widget:getClassName() == "UIMiniWindow" and widget:isFromMainPanel() then
                widget.initialMainPanelPosition = widget:getPosition().x - self:getPosition().x
            end
        end
    end
    table.sort(lastOrderWindows, function(a, b)
        local ia = (a.getSettings and tonumber(a:getSettings("parentIndex"))) or 999999
        local ib = (b.getSettings and tonumber(b:getSettings("parentIndex"))) or 999999
        return ia < ib
    end)
    for _, widget in ipairs(lastOrderWindows) do
        widget.miniIndex = index
        widget.miniLoaded = true
        index = index + 1
        if widget:getParent() == nil then
            local wantIndex = widget.getSettings and tonumber(widget:getSettings("parentIndex"))
            if wantIndex and wantIndex > 0 then
                self:insertChild(math.min(wantIndex, self:getChildCount() + 1), widget)
            else
                self:addChild(widget)
            end
        end
        local closed = widget.getSettings and widget:getSettings("closed")
        if widget.forceOpen or closed == false or widget.autoOpen then
            widget:open(true)
        elseif closed == true then
            widget:close(true)
        end
        widget:fitOnParent()
        if widget:getClassName() == "UIMiniWindow" and widget:isFromMainPanel() then
            widget.initialMainPanelPosition = widget:getPosition().x - self:getPosition().x
        end
    end
    self:order()
    self:reloadChildReorderMargin()
end

function UIMiniWindowContainer:scheduleInsert(widget, index)
    index = tonumber(index) or 0
    while self.scheduledWidgets[index] and self.scheduledWidgets[index] ~= widget do
        index = index + 1
    end
    self.scheduledWidgets[index] = widget
    widget.markedScheduled = true
end

function UIMiniWindowContainer:order()
    local children = self:getChildren()
    for i=1,#children do
        if not children[i].miniLoaded then return end
    end
    table.sort(children, function(a, b)
        local indexA = tonumber(a.miniIndex) or (a.autoOpen and 1 or 999)
        local indexB = tonumber(b.miniIndex) or (b.autoOpen and 1 or 999)
        return indexA < indexB
    end)
    self:reorderChildren(children)
    local ignoreIndex = 0
    for i=1,#children do
        if children[i].save then
            children[i].miniIndex = i - ignoreIndex
        else
            ignoreIndex = ignoreIndex + 1
        end
    end
end

function UIMiniWindowContainer:saveChildren()
    if IsMiniWindowLayoutLocked and IsMiniWindowLayoutLocked() then
        return
    end
    if not self:isVisible() or not self:isExplicitlyVisible() or not modules.game_interface.isSchedulerLoaded() then
        return
    end
    local lastVisibleChild
    local lastIndexes = {}
    local index = 1
    self.scheduledWidgets = {}
    local childrenCopy = table.copy(self:getChildren())
    for _, widget in ipairs(childrenCopy) do
        if not widget:isDestroyed() then
            if widget:isVisible() then
                lastVisibleChild = widget
            end
            widget.markedScheduled = nil
            if widget.save then
                widget:saveParentIndex(self:getId(), index)
                widget.miniIndex = index
                widget.miniLoaded = true
                if widget:isVisible() then
                    if not widget.containerWindow then
                        self:scheduleInsert(widget, index)
                    end
                    index = index + 1
                else
                    table.insert(lastIndexes, widget)
                    index = index + 1
                end
            else
                table.insert(lastIndexes, widget)
            end
        end
    end
    for _, widget in ipairs(lastIndexes) do
        widget.miniIndex = index
        widget.miniLoaded = true
        index = index + 1
    end
    if self:isChildReOrderToggle() then
        if self.rawImageHeight == nil then
            self.rawImageHeight = self:getImageHeight()
        end
        if lastVisibleChild ~= nil then
            self:setImageOffsetY(lastVisibleChild:getY() + lastVisibleChild:getHeight() - self:getY())
            self:setImageHeight(self:getImageHeight() - (lastVisibleChild:getY() + lastVisibleChild:getHeight() - self:getY()))
        else
            self:setImageOffsetY(0)
            if self.rawImageHeight ~= nil then
                self:setImageHeight(self.rawImageHeight)
            end
        end
    else
        self:order()
    end
end

function UIMiniWindowContainer:onChildVisibilityChange(child)
    if child:isVisible() or not self:isChildReOrderToggle() or self.mainRightSizePanel or child.horizontalMinimap then
        return
    end
    self:removeChild(child)
    local found, available = modules.game_interface.findContentPanelAvailable(child, child:getMinimumHeight())
    child:setHeight(math.max(child:getMinimumHeight(), math.min(available, child:getHeight())))
    if found == nil then
        local last = self:getLastVisibleChild()
        if last and not last.isBlankMainPanel then
            last:close()
            self:addChild(child)
        end
        return
    end
    if found:getId() == self:getId() then
        self:addChild(child)
        return
    end
    found:addChild(child)
end

function UIMiniWindowContainer:onGeometryChange()
    if not self.geometryEventScheduled then
        self.geometryEventScheduled = true
        addEvent(function()
            self:fitAll()
            self.geometryEventScheduled = false
        end)
    end
end

function UIMiniWindowContainer:fits(child, minContentHeight, maxContentHeight)
    local totalHeight = 0
    local children = self:getChildren()
    for i = 1, #children do
        if children[i]:isVisible() and children[i]:getId() ~= child:getId() then
            totalHeight = totalHeight + children[i]:getHeight()
        end
    end
    local available = self:getHeight() - totalHeight
    if maxContentHeight > 0 and maxContentHeight <= available then
        return maxContentHeight
    elseif minContentHeight <= available then
        return available
    else
        return -1
    end
end
