local UPGRADE_COST = 10000 -- Custo do upgrade (10k gold)
local COOLDOWN_TIME = 10 -- Tempo de cooldown em segundos
local upgradeCooldowns = {} -- Tabela para armazenar cooldowns dos jogadores

local upgradeConf = {
    level = {
        [1] = {successPercent = 10, downgradeLevel = 1},
        [2] = {successPercent = 7, downgradeLevel = 2},
        [3] = {successPercent = 5, downgradeLevel = 3},
    },
    upgrade = {
        attack = 1,  -- Aumento de ataque por nível
        defense = 1, -- Aumento de defesa por nível
        armor = 1    -- Aumento de armadura por nível
    }
}

function getUpgradeLevel(item)
    if not item then return 0 end
    local itemName = item:getAttribute(ITEM_ATTRIBUTE_NAME)
    if not itemName or type(itemName) ~= "string" then return 0 end
    local level = itemName:match("Tier (%d+)$") -- Modificado para reconhecer "Tier X"
    return tonumber(level) or 0
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local playerId = player:getId()
    local currentTime = os.time()

    -- Verifica se o jogador está em cooldown
    if upgradeCooldowns[playerId] and upgradeCooldowns[playerId] > currentTime then
        local remainingTime = upgradeCooldowns[playerId] - currentTime
        player:sendTextMessage(MESSAGE_INFO_DESCR, "You must wait " .. remainingTime .. " seconds before upgrading again.")
        return true
    end

    -- Define o novo cooldown para o jogador
    upgradeCooldowns[playerId] = currentTime + COOLDOWN_TIME

    -- Verifica se o alvo é um item válido
    if not target or not target:isItem() then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "This item cannot be upgraded.")
        return true
    end

    local it = ItemType(target:getId())
    if not it then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "Invalid item.")
        return true
    end

    -- Verifica se o item tem atributos que podem ser melhorados (ataque, defesa ou armadura)
    if it:getAttack() <= 0 and it:getDefense() <= 0 and it:getArmor() <= 0 then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "This item cannot be upgraded.")
        return true
    end

    -- Verifica se o item está na lista de bloqueados
    local blockedItems = { [2645] = true, [2643] = true, [2642] = true }
    if blockedItems[target:getId()] then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "This item cannot be upgraded.")
        return true
    end

    local level = getUpgradeLevel(target)

    -- Verifica se há um próximo nível disponível
    if not upgradeConf.level[level + 1] then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "Your item is already at the maximum level.")
        return true
    end

    -- Verifica se o jogador tem dinheiro suficiente
    if player:getMoney() < UPGRADE_COST then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "You need 10,000 gold coins to upgrade.")
        return true
    end

    -- Remove 10.000 gold coins do jogador
    player:removeMoney(UPGRADE_COST)

    -- Verifica a chance de sucesso do upgrade
    local success = upgradeConf.level[level + 1].successPercent >= math.random(1, 100)

    -- Define o novo nível (se falhar, pega o downgrade)
    local nLevel = success and (level + 1) or (upgradeConf.level[level] and upgradeConf.level[level].downgradeLevel or 0)

    -- Mensagens e efeitos
    if nLevel > level then
        player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
        player:sendTextMessage(MESSAGE_INFO_DESCR, "Upgrade successful! Your item is now on Tier " .. nLevel .. ".")
        player:getPosition():sendMagicEffect(CONST_ME_UPGRADE)
    else
        player:getPosition():sendMagicEffect(CONST_ME_BLOCKHIT)
        player:sendTextMessage(MESSAGE_INFO_DESCR, "Upgrade failed. Your item is still at Tier " .. nLevel .. ".")
        player:getPosition():sendMagicEffect(CONST_ME_FAILED)
    end

    -- Atualiza o nome do item com "Tier" ao invés de "+"
    target:setAttribute(ITEM_ATTRIBUTE_NAME, it:getName() .. ((nLevel > 0) and " Tier " .. nLevel or ""))

    -- Aplica aumento baseado no tipo do item
    if it:getAttack() > 0 then
        -- Armas: +1 Attack e +1 Defense
        target:setAttribute(ITEM_ATTRIBUTE_ATTACK, it:getAttack() + (nLevel * upgradeConf.upgrade.attack))
        target:setAttribute(ITEM_ATTRIBUTE_DEFENSE, it:getDefense() + (nLevel * upgradeConf.upgrade.defense))
    elseif it:getDefense() > 0 then
        -- Escudos: +1 Defense
        target:setAttribute(ITEM_ATTRIBUTE_DEFENSE, it:getDefense() + (nLevel * upgradeConf.upgrade.defense))
    elseif it:getArmor() > 0 then
        -- Armaduras, capacetes, botas, calças: +1 Armor
        target:setAttribute(ITEM_ATTRIBUTE_ARMOR, it:getArmor() + (nLevel * upgradeConf.upgrade.armor))
    end

    item:remove(1) -- Remover o item de upgrade
    return true
end
