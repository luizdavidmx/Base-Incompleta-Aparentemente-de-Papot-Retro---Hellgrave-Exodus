local config = {
	['Monday'] = Position(33070, 32882, 6), -- Ankrahmun
	['Tuesday'] = Position(33235, 32484, 7), -- Darashia
	['Wednesday'] = Position(33168, 31810, 6), -- Edron
	['Thursday'] = Position(32330, 31781, 6), -- Carlin
	['Friday'] = Position(32359, 32235, 6), -- Thais
	['Saturday'] = Position(32698, 31675, 2), -- Ab'Dendriel
	['Sunday'] = Position(32923, 32078, 5) -- Venore
}

-- Should Rashid spawn as in real tibia?
local spawnByDay = true

function onStartup()
	if spawnByDay then
		local npc = Game.createNpc('Rashid', config[os.date('%A')], false, true)
		if npc then
			npc:setMasterPos(config[os.date('%A')])
		end
	else
		local npc
		for k, position in pairs(config) do
			npc = Game.createNpc('Rashid', position, false, true)
			if npc then
				npc:setMasterPos(position)
			end
		end
	end

	return true
end
