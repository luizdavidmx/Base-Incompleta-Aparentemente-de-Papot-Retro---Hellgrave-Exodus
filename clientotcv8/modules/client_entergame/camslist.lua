CamsList = {}

local camsWindow, camsList, loadBox

function onGameConnectionErrorCams()
	onDestroyCamsLoadBox()

	if G.camsMenuActive then
		CamsList.show()
		EnterGame.hide()
		CharacterList.hide()
	end
end

function onGameEndCams()
	onDestroyCamsLoadBox()

	if G.camsMenuActive then
		G.camsMenuActive = false
		CamsList.show()
		EnterGame.hide()
		CharacterList.hide()
	end
end


function onDestroyCamsLoadBox()
	if loadBox then
		loadBox:destroy()

		loadBox = nil
	end
end

function CamsList.init()
	connect(g_game, {
		onConnectionError = onGameConnectionErrorCams
	})
	connect(g_game, {
		onGameStart = onDestroyCamsLoadBox
	})
	connect(g_game, {
		onGameEnd = onGameEndCams
	})
end

function CamsList.terminate()
	disconnect(g_game, {
		onConnectionError = onGameConnectionErrorCams
	})
	disconnect(g_game, {
		onGameEnd = onGameEndCams
	})
	disconnect(g_game, {
		onGameStart = onDestroyCamsLoadBox
	})

	if camsWindow then
		camsList = nil

		camsWindow:destroy()

		camsWindow = nil
	end

	if loadBox then
		g_game.cancelLogin()
		loadBox:destroy()

		loadBox = nil
	end

	CamsList = nil
end

local function getFileSize(filePath)
	local file = io.open(filePath, "r")

	if not file then
		return 0
	end

	local size = file:seek("end")

	file:close()

	return size
end

function CamsList.create()
	if camsWindow then
		camsWindow:destroy()
	end

	camsWindow = g_ui.displayUI("camslist")
	camsList = camsWindow:getChildById("cams")

	camsList:destroyChildren()

	local accountStatusLabel = camsWindow:getChildById("camStatusLabel")
	local files = g_resources.listDirectoryFiles("/records", false, true)

	table.sort(files)

	for i = #files, 1, -1 do
		local file = files[i]
		local widget = g_ui.createWidget("CamWidget", camsList)
		local subWidget = widget:getChildById("name")

		if subWidget then
			subWidget:setText(file)
		end

		widget.file = file

		connect(widget, {
			onDoubleClick = function()
				CamsList.startCam()

				return true
			end
		})
	end

	accountStatusLabel:setText(("%s%s"):format(tr("Cams count: "), #files))
end

function CamsList.destroy()
	CamsList.hide(true)

	if camsWindow then
		camsList = nil

		camsWindow:destroy()

		camsWindow = nil
	end

	onDestroyCamsLoadBox()
end

function CamsList.show()
	if loadBox or not camsWindow then
		return
	end

	G.camsMenuActive = true

	camsWindow:show()
	camsWindow:raise()
	camsWindow:focus()
end

function CamsList.hide(showLogin)
	showLogin = showLogin or false

	camsWindow:hide()

	if showLogin and EnterGame and not g_game.isOnline() then
		G.camsMenuActive = false

		EnterGame.show()
	end
end

function CamsList.isVisible()
	return camsWindow and camsWindow:isVisible()
end
function CamsList.startCam()
    G.camsMenuActive = true

    local selected = camsList:getFocusedChild()
    if not selected then
        displayErrorBox(tr("Error"), tr("You must select a cam to start!"))
        return
    end

    camsWindow:hide()

    if loadBox then
        loadBox:destroy()
        loadBox = nil
    end

    if CharacterList and CharacterList.getWindow and CharacterList.getWindow() then
        CharacterList.hide()
    end

    loadBox = displayCancelBox(tr("Please wait"), tr("Connecting to game server..."))
    connect(loadBox, {
        onCancel = function()
            loadBox = nil
            g_game.cancelLogin()
            camsWindow:show()
        end
    })

    local camName = selected.file

    if not G.clientVersion or G.clientVersion == 0 then
        G.clientVersion = 1098
    end

    g_game.setClientVersion(G.clientVersion)
    g_game.setProtocolVersion(g_game.getClientProtocolVersion(G.clientVersion))

    local status, err = pcall(function()
        g_game.playRecord(camName)
    end)
    if not status then
        if loadBox then
            loadBox:destroy()
            loadBox = nil
        end
        displayErrorBox(tr("Error"), tr("Failed to play record: %s"):format(err or "Unknown error"))
        camsWindow:show()
    end
end

