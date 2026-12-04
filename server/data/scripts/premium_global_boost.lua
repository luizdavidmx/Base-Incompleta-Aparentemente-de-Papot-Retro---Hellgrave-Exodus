local BOOST_OPCODE = 101

local boosts = {
    [28331] = { tipo = 1, storage = 480661, tempo = 600, nome = "XP" },
    [28332] = { tipo = 2, storage = 480662, tempo = 600, nome = "Skill" },
    [28333] = { tipo = 3, storage = 480663, tempo = 600, nome = "Loot" },
    [28334] = { tipo = 4, storage = 480664, tempo = 600, nome = "PK Monsters" },
    [603265] = { tipo = 5, storage = 480665, tempo = 600, nome = "Cassino" },
}

local action = Action()

function action.onUse(player, item)
    local info = boosts[item:getId()]
    if not info then
        player:sendCancelMessage("Unknown Boost.")
        return true
    end

    local now = os.time()
    local currentFinish = getGlobalStorageValue(info.storage)

    if currentFinish < now then
        currentFinish = now   -- boost expirou → reinicia
    end

    -- CALCULAR TEMPO NOVO (ACUMULAR)
    local newFinish = currentFinish + info.tempo
    setGlobalStorageValue(info.storage, newFinish)

    -- Remove item
    item:remove(1)

    -- Enviar tempo restante REAL para o client
    local timeLeft = newFinish - now
    local opcodeData = string.format("%d|1|%d", info.tipo, timeLeft)

    for _, p in pairs(Game.getPlayers()) do
        p:sendExtendedOpcode(BOOST_OPCODE, opcodeData)
    end

    broadcastMessage(
        player:getName() ..
        " added " .. (info.tempo / 60) .. " minutes to Global " .. info.nome .. " Boost!",
        MESSAGE_STATUS_WARNING
    )

    return true
end

action:id(28331)
action:id(28332)
action:id(28333)
action:id(28334)
action:id(603265)
action:register()
