local magicLevelConf = {
    level = {
        [1] = {successPercent = 80, downgradeLevel = 0},
        [2] = {successPercent = 70, downgradeLevel = 1},
        [3] = {successPercent = 60, downgradeLevel = 2},
        [4] = {successPercent = 50, downgradeLevel = 3},
        [5] = {successPercent = 30, downgradeLevel = 4},
        -- Adicione mais níveis conforme necessário
    },
    upgrade = {
        magicLevel = 1 -- Valor adicional de magic level por nível para armas ranged
    }
}

function getWeaponLevel(item)
    local itemName = item:getAttribute(ITEM_ATTRIBUTE_NAME)
    local level = itemName:match("%+%d+$")
    return tonumber(level) or 0
end

function upMagicLevel(baseMagicLevel, level, increment)
    return baseMagicLevel + (level * increment)
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    local it = ItemType(target:getId())

    -- Verifica se o item é uma arma de longo alcance (ranged), como arco ou besta
    if it:getShootRange() > 1 and not it:isStackable() then
        local level = getWeaponLevel(target)

        if level < #magicLevelConf.level then
            local success = magicLevelConf.level[level + 1].successPercent >= math.random(1, 100)
            local nLevel = success and (level + 1) or magicLevelConf.level[level].downgradeLevel

            if nLevel > level then
                toPosition:sendMagicEffect(CONST_ME_MAGIC_BLUE)
                player:sendTextMessage(MESSAGE_INFO_DESCR, "Magic level upgraded to level " .. nLevel .. " successfully!")
            else
                toPosition:sendMagicEffect(CONST_ME_BLOCKHIT)
                player:sendTextMessage(MESSAGE_INFO_DESCR, "Upgrade failed. Your weapon is now at magic level " .. nLevel .. ".")
            end

            -- Atualiza o nome da arma com o novo nível
            target:setAttribute(ITEM_ATTRIBUTE_NAME, it:getName() .. ((nLevel > 0) and " +" .. nLevel or ""))

            -- Atualiza o atributo de nível mágico da arma (simulação)
            target:setAttribute(ITEM_ATTRIBUTE_MAGICLEVEL, upMagicLevel(it:getAttribute(ITEM_ATTRIBUTE_MAGICLEVEL) or 0, nLevel, magicLevelConf.upgrade.magicLevel))

            item:remove(1)
        else
            player:sendTextMessage(MESSAGE_INFO_DESCR, "Your ranged weapon is already at maximum magic level.")
        end
    else
        player:sendTextMessage(MESSAGE_INFO_DESCR, "This item is not a ranged weapon or cannot be upgraded.")
    end

    return true
end
