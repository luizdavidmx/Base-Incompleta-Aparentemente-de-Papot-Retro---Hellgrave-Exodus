local OPCODE = 8
local baseStorage = 90000

-------------------------------------------------------------------
-- TABELA NOVA NECESSÁRIA (rode isso uma vez no banco myproject,
-- não precisa rodar no myproject1 — essa tabela NÃO é espelhada
-- de propósito, pra ser a fonte única de verdade dos dois mundos):
--
-- CREATE TABLE myproject.donation_goals_redeemed (
--     id INT AUTO_INCREMENT PRIMARY KEY,
--     account_id INT NOT NULL,
--     goal_id INT NOT NULL,
--     redeemed_at INT NOT NULL,
--     UNIQUE KEY unique_redeem (account_id, goal_id)
-- );
--
-- A UNIQUE KEY (account_id, goal_id) é o que garante que a mesma
-- conta não consiga resgatar o mesmo nível duas vezes, mesmo se
-- os dois mundos (my project e myproject1) tentarem ao mesmo tempo — o
-- próprio MySQL recusa o segundo INSERT.
--
-- IMPORTANTE: goal_id para OUTFITS usa o namespace (level + 100000)
-- para nunca colidir com os goal_id de itens (1-50). Isso permite
-- que quem já resgatou o nível de itens antes das outfits existirem
-- consiga resgatar SÓ a outfit nova, sem duplicar os itens já
-- recebidos — não precisa rodar nenhuma query de reset no banco.
-------------------------------------------------------------------

-------------------------------------------------------------------
-- CONFIGURAÇÃO OPCIONAL DOS NÍVEIS
-- Apenas coloque valores aqui se quiser PERSONALIZAR.
-- Se NÃO colocar nada, ele usa o DEFAULT automaticamente.
-------------------------------------------------------------------

local customLevels = {
    [1]  = { required = 10,   rewards = { { clientId = 25669, serverId = 28325, amount = 1    } } },
    [2]  = { required = 20,   rewards = { { clientId = 25504, serverId = 28160, amount = 1    } } },
    [3]  = { required = 30,   rewards = { { clientId = 25504, serverId = 28160, amount = 1    } } },
    [4]  = { required = 40,   rewards = { { clientId = 25504, serverId = 28160, amount = 1    } } },
    [5]  = { required = 50,   rewards = { { clientId = 25504, serverId = 28160, amount = 1   } } },

    [6]  = { required = 60,   rewards = { { clientId = 25669, serverId = 28325, amount = 1    } } },
    [7]  = { required = 70,   rewards = { { clientId = 25504, serverId = 28160, amount = 1    } } },
    [8]  = { required = 80,   rewards = { { clientId = 25504, serverId = 28160, amount = 1   } } },
    [9]  = { required = 90,   rewards = { { clientId = 25504, serverId = 28160, amount = 1   } } },

    [10] = { required = 100,  rewards = { { clientId = 25669, serverId = 28325, amount = 2    } } },
    [11] = { required = 200,  rewards = { { clientId = 25504, serverId = 28160, amount = 10   } } },
    [12] = { required = 300,  rewards = { { clientId = 25504, serverId = 28160, amount = 10   } } },
    [13] = { required = 400,  rewards = { { clientId = 25504, serverId = 28160, amount = 10   } } },
    [14] = { required = 500,  rewards = { { clientId = 25504, serverId = 28160, amount = 10  } } },

    [15] = { required = 600,  rewards = { { clientId = 25669, serverId = 28325, amount = 3    } } },
    [16] = { required = 700,  rewards = { { clientId = 25504, serverId = 28160, amount = 10   } } },
    [17] = { required = 800,  rewards = { { clientId = 25504, serverId = 28160, amount = 10  } } },
    [18] = { required = 900,  rewards = { { clientId = 25504, serverId = 28160, amount = 10  } } },
    [19] = { required = 1000, rewards = {}, outfits = { { type = 633, addons = 3, head = 114, body = 114, legs = 114, feet = 114 } } },

    [20] = { required = 1100, rewards = { { clientId = 25669, serverId = 28325, amount = 4    } } },
    [21] = { required = 1200, rewards = { { clientId = 25504, serverId = 28160, amount = 11  } } },
    [22] = { required = 1300, rewards = { { clientId = 25504, serverId = 28160, amount = 11  } } },
    [23] = { required = 1400, rewards = { { clientId = 25504, serverId = 28160, amount = 11  } } },
    [24] = { required = 1500, rewards = { { clientId = 25504, serverId = 28160, amount = 15  } } },

    [25] = { required = 1600, rewards = { { clientId = 25669, serverId = 28325, amount = 5    } } },
    [26] = { required = 1700, rewards = { { clientId = 25504, serverId = 28160, amount = 11  } } },
    [27] = { required = 1800, rewards = { { clientId = 25504, serverId = 28160, amount = 11  } } },
    [28] = { required = 1900, rewards = { { clientId = 25504, serverId = 28160, amount = 11  } } },
    [29] = { required = 2000, rewards = { { clientId = 25504, serverId = 28160, amount = 20  } } },

    [30] = { required = 2100, rewards = { { clientId = 25669, serverId = 28325, amount = 6    } } },
    [31] = { required = 2200, rewards = { { clientId = 25504, serverId = 28160, amount = 12  } } },
    [32] = { required = 2300, rewards = { { clientId = 25504, serverId = 28160, amount = 12  } } },
    [33] = { required = 2400, rewards = { { clientId = 25504, serverId = 28160, amount = 12  } } },
    [34] = { required = 2500, rewards = { { clientId = 25504, serverId = 28160, amount = 12  } } },

    [35] = { required = 2600, rewards = { { clientId = 25669, serverId = 28325, amount = 7    } } },
    [36] = { required = 2700, rewards = { { clientId = 25504, serverId = 28160, amount = 12  } } },
    [37] = { required = 2800, rewards = { { clientId = 25504, serverId = 28160, amount = 12  } } },
    [38] = { required = 2900, rewards = { { clientId = 25504, serverId = 28160, amount = 12  } } },
    [39] = { required = 3000, rewards = { { clientId = 25504, serverId = 28160, amount = 30  } } },

    [40] = { required = 3100, rewards = { { clientId = 25669, serverId = 28325, amount = 8    } } },
    [41] = { required = 3200, rewards = { { clientId = 25504, serverId = 28160, amount = 13  } } },
    [42] = { required = 3300, rewards = { { clientId = 25504, serverId = 28160, amount = 13  } } },
    [43] = { required = 3400, rewards = { { clientId = 25504, serverId = 28160, amount = 13  } } },
    [44] = { required = 3500, rewards = { { clientId = 25504, serverId = 28160, amount = 13  } } },

    [45] = { required = 3600, rewards = { { clientId = 25669, serverId = 28325, amount = 9    } } },
    [46] = { required = 3700, rewards = { { clientId = 25504, serverId = 28160, amount = 15  } } },
    [47] = { required = 3800, rewards = { { clientId = 25504, serverId = 28160, amount = 15  } } },
    [48] = { required = 3900, rewards = { { clientId = 25504, serverId = 28160, amount = 15  } } },
    [49] = { required = 4000, rewards = { { clientId = 25504, serverId = 28160, amount = 40 } } },

    [50] = { required = 5000, rewards = {}, outfits = { { type = 634, addons = 3, head = 114, body = 114, legs = 114, feet = 114 } } },

 -- EXEMPLOS:
    -- [2] = { required = 200, rewards = { { clientId = 2160, serverId = 2160, amount = 5 } } },
    -- [2] = { required = 200, rewards = { { clientId = 2160, serverId = 2160, amount = 5 } } },
}

-------------------------------------------------------------------
-- DEFAULTS (USADOS SE VOCÊ NÃO CONFIGURAR O NÍVEL)
-------------------------------------------------------------------

local DEFAULT_CLIENT_ID = 25504
local DEFAULT_SERVER_ID = 28160

-------------------------------------------------------------------
-- GERAÇÃO FINAL DOS 50 NÍVEIS
-------------------------------------------------------------------

local personalLevels = {}

for i = 1, 50 do
    local cfg = customLevels[i]  -- conf personalizada (se existir)

    if cfg then
        -- SE VOCÊ CONFIGUROU, USA SUA CONFIG
        cfg.storage = baseStorage + i
        personalLevels[i] = cfg
    else
        -- SENÃO → USA DEFAULT
        local req = i * 100

        local rewardAmount
        if req % 500 == 0 then
            rewardAmount = 100
        else
            rewardAmount = 10
        end

        personalLevels[i] = {
            required = req,
            rewards = {
                { clientId = DEFAULT_CLIENT_ID, serverId = DEFAULT_SERVER_ID, amount = rewardAmount }
            },
            storage = baseStorage + i
        }
    end
end

-------------------------------------------------------------------
-- FUNÇÕES DE CONTA
-- getAccountId: pega o id da conta do player. Esse id é IGUAL nos
-- dois bancos (my project e myproject1), porque myprojectMirrorAccountToOtherDb
-- garante isso no momento da criação da conta — por isso é seguro
-- usar esse id como chave nas tabelas de controle.
--
-- getAccountName: usado só pra bater com a coluna account_name da
-- tabela donations (que guarda o nome/login, não o id).
--
-- Confirmado via grep no código do servidor: essa engine usa
-- player:getAccountId(), não player:getAccount().
-------------------------------------------------------------------

local function getAccountId(player)
    if not player then return nil end
    local accountId = player:getAccountId()
    accountId = tonumber(accountId)
    if not accountId or accountId <= 0 then return nil end
    return accountId
end

local function getAccountName(accountId)
    if not accountId then return nil end
    local q = "SELECT name FROM myproject.accounts WHERE id = " .. accountId .. " LIMIT 1;"
    local resId = db.storeQuery(q)
    if not resId then return nil end
    local name = result.getDataString(resId, "name")
    result.free(resId)
    return name
end

-------------------------------------------------------------------
-- FUNÇÕES DE DOAÇÃO E RESGATE
-------------------------------------------------------------------

-- CORRIGIDO: antes filtrava por player_name, o que quebrava contas
-- com personagens de nomes diferentes em cada mundo. Agora filtra
-- por account_name, que é a mesma conta não importa o personagem.
local function getPlayerTotalDonation(player)
    if not player then return 0 end

    local accountId = getAccountId(player)
    if not accountId then return 0 end

    local accountName = getAccountName(accountId)
    if not accountName then return 0 end

    local escAccount = accountName:gsub("'", "\\'")
    local q = "SELECT COALESCE(SUM(amount), 0) AS total FROM myproject.donations WHERE amount > 0 AND status = 'approved' AND account_name = '" .. escAccount .. "';"
    local resId = db.storeQuery(q)
    if not resId then return 0 end
    local total = tonumber(result.getDataString(resId, "total")) or 0
    result.free(resId)
    return total
end

-- NOVO: substitui o storage local do personagem. Consulta a tabela
-- compartilhada em myproject — vale pros dois mundos.
local function hasClaimedGoal(accountId, level)
    if not accountId then return false end

    local q = "SELECT id FROM myproject.donation_goals_redeemed WHERE account_id = "
        .. accountId .. " AND goal_id = " .. tonumber(level) .. " LIMIT 1;"

    local resId = db.storeQuery(q)
    if not resId then return false end
    result.free(resId)
    return true
end

-- NOVO: tenta gravar o resgate. Se a conta já resgatou esse nível
-- (em QUALQUER mundo), a UNIQUE KEY da tabela recusa o INSERT e
-- essa função retorna false — nesse caso, NÃO libere a recompensa.
local function tryClaimGoal(accountId, level)
    if not accountId then return false end

    local q = "INSERT INTO myproject.donation_goals_redeemed (account_id, goal_id, redeemed_at) VALUES ("
        .. accountId .. ", " .. tonumber(level) .. ", " .. os.time() .. ");"

    local ok = db.query(q)
    return ok and true or false
end

local function giveItemToPlayer(player, itemId, count)
    local ok, ret = pcall(function() return player:addItem(itemId, count) end)
    if ok and ret then return true end
    return false
end

-- NOVO: entrega outfit + addons ao player, mesma lógica usada no
-- gamestore (defaultOutfitCallback). Se ele já tiver a outfit com
-- os addons, não faz nada (evita erro/duplicidade).
local function giveOutfitReward(player, outfits)
    if not player or not outfits then return end

    for _, outfit in ipairs(outfits) do
        local addons = outfit.addons or 3

        pcall(function()
            if player:hasOutfit(outfit.type, addons) then
                return
            end

            if addons > 0 then
                player:addOutfitAddon(outfit.type, addons)
            else
                player:addOutfit(outfit.type)
            end
        end)
    end
end


local function sendDonateInfo(player)
    local totalDonate = getPlayerTotalDonation(player)
    local accountId = getAccountId(player)
    local levels = {}

    for i, lvl in ipairs(personalLevels) do
        -- CORRIGIDO: antes usava player:getStorageValue (local ao
        -- personagem). Agora consulta a tabela compartilhada pela conta.
        -- Também considera o resgate da outfit (goal_id separado) quando
        -- o nível tiver outfit configurada, para o nível só aparecer
        -- como "coletado" quando ITEM e OUTFIT já tiverem sido resgatados.
        local claimedItems = hasClaimedGoal(accountId, i)
        local hasOutfits = lvl.outfits ~= nil
        local claimedOutfit = hasOutfits and hasClaimedGoal(accountId, i + 100000) or true
        local collected = claimedItems and claimedOutfit

        local percent = (totalDonate / lvl.required) * 100
        if percent > 100 then percent = 100 end

        local clientRewards = {}
        for _, r in ipairs(lvl.rewards) do
            table.insert(clientRewards, {
                id = r.clientId,
                amount = r.amount
            })
        end

        local levelData = {
            required = lvl.required,
            percent = percent,
            claimable = totalDonate >= lvl.required,
            claimed = collected,
            reward = clientRewards
        }

        -- NOVO: manda o preview da outfit pro cliente, no mesmo formato
        -- que o gamestore usa em data.outfit (buildGameStoreOfferData),
        -- senão o client não tem como saber o lookType/addons pra desenhar.
        if hasOutfits then
            local o = lvl.outfits[1]
            levelData.outfit = {
                mount = 0,
                type = o.type,
                addons = o.addons or 3,
                head = o.head or 114,
                body = o.body or 114,
                legs = o.legs or 114,
                feet = o.feet or 114
            }
        end

        table.insert(levels, levelData)
    end

    -- CORRIGIDO: mandar os 50 níveis inteiros numa mensagem só estoura o
    -- limite de tamanho de uma mensagem de extended opcode, e o JSON
    -- chega CORTADO no client — o decoder então só consegue montar os
    -- primeiros níveis que couberam inteiros e descarta o resto (era
    -- por isso que só apareciam ~10 marcos). Igual o gameStoreFetch já
    -- faz com os offers da store, mandamos em pedaços separados.
    local chunkSize = 10
    local totalLevels = #levels

    player:sendExtendedOpcode(OPCODE, json.encode({
        action = "DonationGoalsStart",
        data = {
            total = totalDonate,
            count = totalLevels
        }
    }))

    for i = 1, totalLevels, chunkSize do
        local chunk = {}
        for j = i, math.min(i + chunkSize - 1, totalLevels) do
            table.insert(chunk, levels[j])
        end

        player:sendExtendedOpcode(OPCODE, json.encode({
            action = "DonationGoalsChunk",
            data = {
                startIndex = i,
                levels = chunk
            }
        }))
    end

    player:sendExtendedOpcode(OPCODE, json.encode({
        action = "DonationGoalsEnd",
        data = {}
    }))
end


-- NOVO: goal_id da outfit usa namespace (level + 100000), nunca
-- colide com o goal_id de itens (1-50). Isso permite que quem já
-- resgatou os itens do nível antes das outfits existirem consiga
-- resgatar SÓ a outfit nova, sem duplicar os itens — não precisa
-- de nenhuma query de reset manual no banco.
local function collectReward(player, level)
    local lvl = personalLevels[level]
    if not lvl then return end

    local accountId = getAccountId(player)
    if not accountId then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "Erro ao identificar sua conta. Contate um administrador.")
        return
    end

    local total = getPlayerTotalDonation(player)
    if total < lvl.required then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "Você precisa doar R$" .. lvl.required .. " para pegar esta recompensa.")
        return
    end

    local hasOutfits = lvl.outfits ~= nil
    local outfitGoalId = level + 100000

    local alreadyClaimedItems = hasClaimedGoal(accountId, level)
    local alreadyClaimedOutfit = hasOutfits and hasClaimedGoal(accountId, outfitGoalId) or true

    if alreadyClaimedItems and alreadyClaimedOutfit then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "Você já coletou este nível!")
        return
    end

    local gaveSomething = false

    -- Parte de ITENS: só roda se ainda não foi resgatada
    if not alreadyClaimedItems then
        -- CORRIGIDO: tenta gravar o resgate ANTES de dar o item. Se outra
        -- request (ex: mesma conta, outro personagem, outro mundo) já
        -- resgatou esse nível no meio do caminho, a UNIQUE KEY recusa o
        -- INSERT aqui e a gente aborta sem entregar o item de novo — o
        -- mesmo princípio de lock atômico usado no sistema de pagamentos.
        if not tryClaimGoal(accountId, level) then
            player:sendTextMessage(MESSAGE_INFO_DESCR, "Você já coletou este nível!")
        else
            local itemsOk = true
            for _, reward in ipairs(lvl.rewards) do
                local ok = giveItemToPlayer(player, reward.serverId, reward.amount)
                if not ok then
                    itemsOk = false
                    player:sendTextMessage(MESSAGE_INFO_DESCR,
                        "Seu inventário está cheio. Libere espaço e tente novamente.")
                    -- Nota: o resgate já foi gravado na tabela pra evitar duplicar
                    -- caso o player tente de novo rapidamente enquanto o
                    -- inventário ainda está cheio. Se quiser permitir tentar de
                    -- novo depois de liberar espaço, seria necessário reverter
                    -- o INSERT aqui (DELETE FROM myproject.donation_goals_redeemed
                    -- WHERE account_id = ? AND goal_id = ?) antes do return.
                end
            end
            if itemsOk then
                gaveSomething = true
            end
        end
    end

    -- Parte de OUTFIT: só roda se o nível tiver outfit e ainda não foi resgatada
    if hasOutfits and not alreadyClaimedOutfit then
        if tryClaimGoal(accountId, outfitGoalId) then
            giveOutfitReward(player, lvl.outfits)
            gaveSomething = true
        end
    end

    if gaveSomething then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "Recompensa coletada com sucesso!")
    end
end

-------------------------------------------------------------------
-- OPCODE HANDLER
-------------------------------------------------------------------

local Event = CreatureEvent("DonationGoals")

function Event.onExtendedOpcode(player, opcode, buffer)
    if opcode ~= OPCODE then return end

    local ok, data = pcall(json.decode, buffer)
    if not ok then return end

    if data.action == "requestInfo" then
        sendDonateInfo(player)
    elseif data.action == "collectReward" then
        collectReward(player, tonumber(data.data.level))
        sendDonateInfo(player)
    end
end

Event:register()
