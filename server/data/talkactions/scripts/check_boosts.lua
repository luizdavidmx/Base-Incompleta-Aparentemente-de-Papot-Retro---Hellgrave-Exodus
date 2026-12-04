local storages = {
    [1] = {storage = 480661, nome = "XP"},
    [2] = {storage = 480662, nome = "Skill"},
    [3] = {storage = 480663, nome = "Loot"},
    [4] = {storage = 480664, nome = "PK"},
    [5] = {storage = 480665, nome = "Cassino"},
}

function onSay(player, words, param)
    local now = os.time()
    player:sendTextMessage(MESSAGE_INFO_DESCR, "==== BOOSTS ATIVOS ====")

    for tipo, info in pairs(storages) do
        local finish = getGlobalStorageValue(info.storage)

        if finish > now then
            local remaining = finish - now
            player:sendTextMessage(
                MESSAGE_INFO_DESCR,
                info.nome .. ": " .. os.date("!%H:%M:%S", remaining)
            )
        else
            player:sendTextMessage(
                MESSAGE_INFO_DESCR,
                info.nome .. ": inativo"
            )
        end
    end

    return false
end
