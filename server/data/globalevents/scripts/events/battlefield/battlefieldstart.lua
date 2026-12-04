function onStartup()
	Game.setStorageValue(BATTLEFIELD.storageEventStatus, 0)
	Game.setStorageValue(BATTLEFIELD.storageLastOpen, -1)

	BATTLEFIELD["red"].players = {}
	BATTLEFIELD["blue"].players = {}

	BATTLEFIELD:checkWalls()
	return true
end