local BOOST_OPCODE = 101

local storages = {
    [1] = 480661, -- XP
    [2] = 480662, -- Skill
    [3] = 480663, -- Loot
    [4] = 480664, -- PK
    [5] = 480665  -- Cassino NOT IMOPLEMENTED YET
}

function onLogin(player)
    local now = os.time()

    for tipo, storage in pairs(storages) do
        local finish = getGlobalStorageValue(storage)

        if finish < now then
            finish = -1
        end

        -- So envia boost ativo
        if finish > now then
            local tempoRestante = finish - now

            -- OPCODE: tipo|1|tempo
            local data = string.format("%d|1|%d", tipo, tempoRestante)
            player:sendExtendedOpcode(BOOST_OPCODE, data)
        end
    end

    return true
end
