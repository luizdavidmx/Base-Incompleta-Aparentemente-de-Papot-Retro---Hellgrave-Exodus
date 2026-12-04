local function scanContainer(cid, position, virtualContainer)
    local player = Player(cid)
    if not player then
        return
    end
    
    local targetPlayer = Player(cid)
    local party = targetPlayer:getParty()
    local leader = nil
    
    if party then
        leader = party:getLeader()
    end
    
    local corpse = virtualContainer or Tile(position):getTopDownItem()
    if not corpse or not corpse:isContainer() then
        return
    end
    
    if (virtualContainer or (corpse:getType():isCorpse() and corpse:getAttribute(ITEM_ATTRIBUTE_CORPSEOWNER) == cid)) then
        for a = corpse:getSize() - 1, 0, -1 do
            local containerItem = corpse:getItem(a)
            if containerItem then
                if not containerItem:isContainer() then
                    local looter = player -- Assume que o jogador atual é o looter por padrão
                    
                    if leader and leader:getId() ~= player:getId() then
                        -- Se houver líder na party e não for o próprio jogador
                        looter = leader
                    end
                    
                    for b = AUTOLOOT_STORAGE_START, AUTOLOOT_STORAGE_END do
                        if looter:getStorageValue(b) == containerItem:getId() then
                            -- Verificar capacidade antes de mover o item
                            local itemWeight = containerItem:getWeight()
                            if looter:getFreeCapacity() >= itemWeight then
                                containerItem:moveTo(looter)
                            else
                                looter:sendTextMessage(MESSAGE_STATUS_WARNING, "You do not have enough capacity.")
                            end
                        end
                    end
                else
                    scanContainer(player:getId(), 0, containerItem)
                end
            end
        end
    end
end

function onKill(player, target)
    if not target:isMonster() then
        return true
    end
    
    addEvent(scanContainer, 100, player:getId(), target:getPosition())
    return true
end
