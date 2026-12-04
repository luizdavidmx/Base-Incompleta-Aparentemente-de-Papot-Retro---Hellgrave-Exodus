local uniqueMonsters = {} -- Tabela para armazenar os monstros únicos ativos por jogador

function onCastSpell(creature, variant)
    local player = Player(creature)
    if not player then
        return false
    end

    -- Verificar se o jogador possui o item de ID 17171 no inventário
    local item = player:getItemById(17171)
    if not item then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, 'You need Training Monk Scroll on your Hand to use this spell.')
        return false
    end

    -- Ativar o item 17171
    item:decay()

    -- Verificar se o jogador já possui um monstro único ativo
    if uniqueMonsters[player:getId()] and Monster(uniqueMonsters[player:getId()]) then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, 'You can only create another when your training is Dead.')
        return false
    end

    local position = Variant.getPosition(variant)

    -- Verificar se há tiles bloqueados ao redor da posição e protection zone
    if player:getTile():hasFlag(TILESTATE_PROTECTIONZONE) then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You cannot summon in PZ.")
        position:sendMagicEffect(CONST_ME_POFF)
        return true
    end

    local hasObstacles = false
    for x = -1, 1 do
        for y = -1, 1 do
            local tile = Tile(position.x + x, position.y + y, position.z)
            if not tile or tile:hasFlag(TILESTATE_BLOCKSOLID) then
                hasObstacles = true
                break
            end
        end
        if hasObstacles then
            break
        end
    end

    if hasObstacles then
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, 'You cannot summon here.')
        return false
    end

    local monster = Game.createMonster("training monk", position)
    if monster then
        uniqueMonsters[player:getId()] = monster:getId() -- Armazenar o ID único do monstro criado para o jogador
        monster:setMaster(creature)
        position:sendMagicEffect(CONST_ME_MAGIC_BLUE)
        return true
    end
end