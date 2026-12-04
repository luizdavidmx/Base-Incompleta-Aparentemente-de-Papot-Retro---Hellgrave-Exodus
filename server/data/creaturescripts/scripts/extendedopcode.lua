local OPCODE_LANGUAGE = 1

function onExtendedOpcode(player, opcode, buffer)
    -- ancestral system: pega pontos do player e envia pro client
    local points = 0
    local resultId = db.storeQuery("SELECT `ancestral_points` FROM `players` WHERE `id` = " .. player:getGuid())
    if resultId ~= false then
        points = result.getDataInt(resultId, "ancestral_points")
        result.free(resultId)
    end
    player:sendExtendedOpcode(89, points)

    if opcode == OPCODE_LANGUAGE then
        -- otclient language
        if buffer == 'en' or buffer == 'pt' then
            -- exemplo de setar linguagem (multi idioma)
            -- player:setStorageValue(SOME_STORAGE_ID, SOME_VALUE)
        end

    elseif opcode == Opcodes.ToggleTask then
        local receive = json.decode(buffer)
        if receive.action == 'toggleTask' then
            player:sendTasksData()
            return true
        end

    elseif opcode == Opcodes.TaskSystemAction then
        TaskSystem.onAction(player, json.decode(buffer))

    elseif opcode == Opcodes.SpellCosts then
        local ok, payload = pcall(function()
            return json.decode(buffer)
        end)
        if ok then
            SpellCosts.onOpcode(player, payload)
        end

    elseif opcode == Opcodes.Announcement then
        -- client-only opcode; ignore inbound

    elseif opcode == Opcodes.PartyMinimap then
        -- client receives party positions; ignore inbound

    elseif opcode == Opcodes.ContainerPanel then
        for entry in buffer:gmatch("[^;]+") do
            local cid, panel = entry:match("^(%d+)|(.+)$")
            if cid and panel and #panel > 0 then
                player:setContainerPanel(tonumber(cid), panel)
            end
        end

    elseif opcode == Opcodes.DonationGoal then
        if buffer == "doCollectPersonalReward1" then
            doCollectGoalReward(player, 1)
        elseif buffer == "doCollectPersonalReward2" then
            doCollectGoalReward(player, 2)
        elseif buffer == "doCollectPersonalReward3" then
            doCollectGoalReward(player, 3)
        elseif buffer == "doCollectGlobalReward" then
            doCollectGlobalReward(player)
        end
    end
end
