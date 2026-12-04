function onThink(interval)
	local day = os.date("%A")
	local hour = os.date("%H:%M")
	local stamp = os.date("%Y-%m-%d %H:%M")

	local todaySchedule = BATTLEFIELD.days[day]
	if not todaySchedule then
		return true
	end

	for _, scheduledHour in ipairs(todaySchedule) do
		if scheduledHour == hour then
			if Game.getStorageValue(BATTLEFIELD.storageLastOpen) == stamp then
				return true
			end

			local tile = Tile(BATTLEFIELD.openPortalPosition)
			local teleport = tile and tile:getItemById(1387)

			if not teleport then
				BATTLEFIELD:openTeleport()
				Game.setStorageValue(BATTLEFIELD.storageLastOpen, stamp)
			end
			break
		end
	end

	return true
end