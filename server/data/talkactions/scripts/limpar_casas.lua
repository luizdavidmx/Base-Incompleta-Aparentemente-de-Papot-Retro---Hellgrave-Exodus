-- Talkaction: !limparcasas
-- Remove itens específicos (por ID) de todas as casas do servidor, sejam pegáveis ou não.
-- Preencha ITEM_IDS com os IDs que sobraram.
-- DRY_RUN = true -> só conta e mostra no console, não apaga nada.

local DRY_RUN = false

local ITEM_IDS = {
    1666,
    

}

function onSay(player, words, param)
	if not player:getGroup():getAccess() then
		return true
	end

	if #ITEM_IDS == 0 then
		player:sendTextMessage(MESSAGE_STATUS_CONSOLE_RED, "Preencha ITEM_IDS no script antes de usar.")
		return true
	end

	local idSet = {}
	for _, id in ipairs(ITEM_IDS) do
		idSet[id] = true
	end

	local removed, wouldRemove, housesChecked = 0, 0, 0
	local houses = Game.getHouses()

	for _, house in ipairs(houses) do
		housesChecked = housesChecked + 1
		local items = house:getItems()
		for _, item in ipairs(items) do
			if item and idSet[item:getId()] then
				local count = item:getCount() or 1
				if DRY_RUN then
					wouldRemove = wouldRemove + count
				else
					if item:remove() then
						removed = removed + count
					end
				end
			end
		end
	end

	if DRY_RUN then
		player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE,
			string.format("[SIMULACAO] %d itens (dos IDs listados) seriam removidos em %d casas. Mude DRY_RUN para false e de reload pra executar de verdade.", wouldRemove, housesChecked))
	else
		player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE,
			string.format("Limpeza concluida: %d itens removidos, %d casas verificadas.", removed, housesChecked))
	end

	return true
end