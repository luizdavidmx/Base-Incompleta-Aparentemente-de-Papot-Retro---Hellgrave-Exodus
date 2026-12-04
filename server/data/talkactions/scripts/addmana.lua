function onSay(player, words, param)
    if not player:getGroup():getAccess() then
		return true
	end

	if player:getAccountType() < ACCOUNT_TYPE_GOD then
		return false
	end

    logCommand(player, words, param)
    
    local split = param:split(",") -- Divide a entrada por ","
    if #split < 2 then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Uso correto: /addmana nome, quantidade")
        return false
    end

    local targetName = split[1]:trim() -- Nome do jogador
    local manaAmount = tonumber(split[2]:trim()) -- Quantidade de mana

    if not manaAmount or manaAmount <= 0 then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "A quantidade de mana deve ser um número positivo.")
        return false
    end

    local target = Player(targetName)
    if not target then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Jogador '" .. targetName .. "' não encontrado.")
        return false
    end

    target:addMana(manaAmount) -- Adiciona mana ao jogador
    
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Você adicionou " .. manaAmount .. " de mana ao jogador " .. targetName .. ".")
    return false
end
