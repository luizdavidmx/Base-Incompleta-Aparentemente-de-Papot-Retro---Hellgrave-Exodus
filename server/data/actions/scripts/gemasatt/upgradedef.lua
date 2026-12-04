local defenseConf = {
    level = {
        [1] = {successPercent = 50, downgradeLevel = 0},
        [2] = {successPercent = 45, downgradeLevel = 1},
        [3] = {successPercent = 40, downgradeLevel = 2},
		[4] = {successPercent = 35, downgradeLevel = 3},
		[5] = {successPercent = 30, downgradeLevel = 4},
        [6] = {successPercent = 25, downgradeLevel = 5},
        [7] = {successPercent = 20, downgradeLevel = 6},
        [8] = {successPercent = 15, downgradeLevel = 7},
		[9] = {successPercent = 10, downgradeLevel = 8},
		[10] = {successPercent = 5, downgradeLevel = 9},
        -- Adicione mais níveis conforme necessário
    },
    upgrade = {
        defense = 1 -- Valor adicional de defesa por nível
    }
}

function getDefenseLevel(item)
    local itemName = item:getAttribute(ITEM_ATTRIBUTE_NAME)
    local level = itemName:match("%+%d+$")
    return tonumber(level) or 0
end

function upDefenseValue(baseDefense, level, increment)
    return baseDefense + (level * increment)
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local it = ItemType(target:getId())

    -- Verifica se o item é um escudo
    if it:getDefense() > 0 and not it:isStackable() then
        local level = getDefenseLevel(target)

        if level < #defenseConf.level then
            local success = defenseConf.level[level + 1].successPercent >= math.random(1, 100)
            local nLevel = success and (level + 1) or defenseConf.level[level].downgradeLevel

            if nLevel > level then
                player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
                player:sendTextMessage(MESSAGE_INFO_DESCR, "Defense upgraded to level " .. nLevel .. " successfully!")
                player:getPosition():sendMagicEffect(CONST_ME_UPGRADE)
            else
                player:getPosition():sendMagicEffect(CONST_ME_BLOCKHIT)
                player:sendTextMessage(MESSAGE_INFO_DESCR, "Upgrade failed. Your shield is now at level " .. nLevel .. ".")
                player:getPosition():sendMagicEffect(CONST_ME_FAILED)
            end

            target:setAttribute(ITEM_ATTRIBUTE_NAME, it:getName() .. ((nLevel > 0) and " +" .. nLevel or ""))
            target:setAttribute(ITEM_ATTRIBUTE_DEFENSE, upDefenseValue(it:getDefense(), nLevel, defenseConf.upgrade.defense))
            item:remove(1)
        else
            player:sendTextMessage(MESSAGE_INFO_DESCR, "Your shield is already at maximum level.")
        end
    else
        player:sendTextMessage(MESSAGE_INFO_DESCR, "This item cannot be upgraded.")
    end

    return true
end
