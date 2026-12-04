db.query([[
	CREATE TABLE IF NOT EXISTS `exphist_control` (
		`id` INT NOT NULL PRIMARY KEY,
		`last_day` INT NOT NULL DEFAULT 0
	)
]])

local controlCheck = db.storeQuery("SELECT `id` FROM `exphist_control` WHERE `id` = 1")
if controlCheck == false then
	db.query("INSERT INTO `exphist_control` (`id`, `last_day`) VALUES (1, 0)")
else
	result.free(controlCheck)
end

function onThink(interval, lastExecution)
	local currentDay = tonumber(os.date("%d"))

	local resultId = db.storeQuery("SELECT `last_day` FROM `exphist_control` WHERE `id` = 1")
	local lastDay = 0
	if resultId ~= false then
		lastDay = result.getDataInt(resultId, "last_day")
		result.free(resultId)
	end

	if currentDay ~= lastDay then
		local success = db.query([[
			UPDATE `players` SET
				`exphist7` = `exphist6`,
				`exphist6` = `exphist5`,
				`exphist5` = `exphist4`,
				`exphist4` = `exphist3`,
				`exphist3` = `exphist2`,
				`exphist2` = `exphist1`,
				`exphist1` = CAST(`experience` AS SIGNED) - CAST(`exphist_lastexp` AS SIGNED),
				`exphist_lastexp` = `experience`
		]])

		if success then
			db.query("UPDATE `exphist_control` SET `last_day` = " .. currentDay .. " WHERE `id` = 1")
		else
			print("[ExpHistory] ERRO ao atualizar players, last_day NAO avancado.")
		end
	end

	return true
end