local REDSKULL_STORAGE = 10010
local REDSKULL_TIMER_STORAGE = 10011
local REDSKULL_TIME = 1 * 24 * 60 * 60 -- 1 dia (ajuste aqui se quiser 3 dias: 3 * 24 * 60 * 60)

function onThink(interval)
    local now = os.time()

    for _, player in ipairs(Game.getPlayers()) do
        local frags = player:getStorageValue(REDSKULL_STORAGE)
        local skull = player:getSkull()

        -- Guarda contra desync: skull vermelha mas frags já não batem o threshold.
        -- Sem isso, o player ficava preso pra sempre, pq o resto da lógica só roda
        -- dentro do "if frags >= 3".
        if skull == SKULL_RED and frags < 3 then
            player:setSkull(SKULL_NONE)
            player:setStorageValue(REDSKULL_TIMER_STORAGE, -1)
            print("[DEBUG] Red Skull removed (frags dessincronizados) for player: " .. player:getName())

        elseif frags >= 3 then
            local timer = player:getStorageValue(REDSKULL_TIMER_STORAGE)

            if timer <= 0 then
                -- Ainda não tem timer? Marca agora
                player:setStorageValue(REDSKULL_TIMER_STORAGE, now + REDSKULL_TIME)
                print("[DEBUG] Timer Red Skull set for player: " .. player:getName())

            elseif now >= timer then
                -- Tempo passou, tenta remover
                if skull == SKULL_RED then
                    if not player:hasCondition(CONDITION_INFIGHT) then
                        player:setSkull(SKULL_NONE)
                        player:setStorageValue(REDSKULL_STORAGE, 0)
                        player:setStorageValue(REDSKULL_TIMER_STORAGE, -1)
                        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Your red skull has been removed, check !frags if you still have frags on to not get red again.")
                        print("[DEBUG] Red Skull removed for player: " .. player:getName())
                    else
                        -- Ainda em combate: avisa o player (antes era só um print invisível pra ele)
                        player:sendTextMessage(MESSAGE_STATUS_SMALL, "Your red skull time is up, but it won't be removed while you're in combat.")
                        print("[DEBUG] Red Skull removal delayed (infight) for player: " .. player:getName())
                    end
                else
                    -- Por algum motivo a skull já não é mais vermelha, só limpa o storage
                    player:setStorageValue(REDSKULL_STORAGE, 0)
                    player:setStorageValue(REDSKULL_TIMER_STORAGE, -1)
                end
            end
        end
    end

    return true
end