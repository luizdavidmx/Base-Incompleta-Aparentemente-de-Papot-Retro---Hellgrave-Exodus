function onDeath(creature, corpse)
    if not creature:isMonster() then
        return true
    end

    local monsterType = creature:getType()
    if not monsterType then
        return true
    end

    -- Criar corpo no chão se a criatura tiver um corpseId
    local corpseId = monsterType:getCorpseId()
    if corpseId and corpseId > 0 then
        local position = creature:getPosition()
        Game.createItem(corpseId, 1, position)
    end

    return true
end
