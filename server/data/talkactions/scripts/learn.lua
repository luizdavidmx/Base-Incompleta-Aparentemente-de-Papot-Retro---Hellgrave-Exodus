function onSay(player, words, param)
    -- Verifica se o jogador forneceu par√¢metros corretamente
    if not param or param == "" then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Use: !addspell playerName, spellName")
        return false
    end

    -- Divide os par√¢metros para separar o nome do jogador e o nome da spell
    local params = param:split(",")
    if #params < 2 then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Formato incorreto. Use: !addspell playerName, spellName")
        return false
    end

    -- Remove espa√ßos extras
    local targetPlayerName = params[1]:trim()
    local spellName = params[2]:trim()

    -- Busca o jogador alvo
    local targetPlayer = Player(targetPlayerName)
    if not targetPlayer then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Jogador '" .. targetPlayerName .. "' n„o encontrado.")
        return false
    end

    -- Tenta ensinar a spell ao jogador
    if targetPlayer:learnSpell(spellName) then
        targetPlayer:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "VocÍ aprendeu a spell: " .. spellName)
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "VocÍ ensinou '" .. spellName .. "' para " .. targetPlayerName)
        print("GM " .. player:getName() .. " adicionou a spell '" .. spellName .. "' para " .. targetPlayerName)
    else
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Erro ao adicionar a spell '" .. spellName .. "'. Verifique se ela existe.")
    end

    return true
end
