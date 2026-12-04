local conversions = {
    [26426] = { newId = 26430, ratio = 2 }, -- epic
    [26427] = { newId = 26430, ratio = 4 }, -- legendary
}

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
    if not player then
        return true
    end

    local conversion = conversions[item:getId()]
    if not conversion then
        return false
    end

    local totalCount = item:getCount() * conversion.ratio
    local newId = conversion.newId

    -- transforma a pilha original (até o limite de stack, 100)
    local firstBatch = math.min(totalCount, 100)
    item:transform(newId, firstBatch)
    totalCount = totalCount - firstBatch

    -- se sobrar (passou de 100), cria o restante como novo(s) item(ns)
    while totalCount > 0 do
        local batch = math.min(totalCount, 100)
        player:addItem(newId, batch)
        totalCount = totalCount - batch
    end

    player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)

    return true
end