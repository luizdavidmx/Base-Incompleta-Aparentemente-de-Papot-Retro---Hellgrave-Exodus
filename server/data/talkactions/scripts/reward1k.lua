-------------------------------------------------------------------
-- !reward1k / !reward5k
--
-- Workaround pro bug do sistema de Donation Goals: quem já bateu
-- 1000 ou 5000 em doações e tentou resgatar pelo painel ficou com
-- o marco marcado como "coletado" no banco (myproject.donation_goals_redeemed,
-- goal_id 100019 / 100050), mas sem a outfit de verdade, porque a
-- função antiga nunca chamava addOutfit() antes de addOutfitAddon().
--
-- Esses comandos NÃO dependem da tabela de resgate (por isso servem
-- de recuperação mesmo pra quem já está com o marco "consumido").
-- A única checagem é: total doado >= valor exigido, e o player ainda
-- não tem a outfit (via hasOutfit), pra não duplicar addon.
--
-- Ainda assim, gravam o resgate em myproject.donation_goals_redeemed via
-- INSERT IGNORE, só pra manter o painel de doações consistente
-- (mostrando a outfit como "coletada"). Se já estiver marcado, o
-- IGNORE não faz nada — não bloqueia a entrega da outfit.
-------------------------------------------------------------------

local rewardConfig = {
    [1000] = { type = 633, addons = 3, goalId = 19 + 100000 },
    [5000] = { type = 634, addons = 3, goalId = 50 + 100000 },
}

local function getAccountId(player)
    if not player then return nil end
    local accountId = tonumber(player:getAccountId())
    if not accountId or accountId <= 0 then return nil end
    return accountId
end

local function getAccountName(accountId)
    if not accountId then return nil end
    local resId = db.storeQuery("SELECT name FROM myproject.accounts WHERE id = " .. accountId .. " LIMIT 1;")
    if not resId then return nil end
    local name = result.getDataString(resId, "name")
    result.free(resId)
    return name
end

local function getPlayerTotalDonation(player)
    local accountId = getAccountId(player)
    if not accountId then return 0 end

    local accountName = getAccountName(accountId)
    if not accountName then return 0 end

    local escAccount = accountName:gsub("'", "\\'")
    local resId = db.storeQuery("SELECT COALESCE(SUM(amount), 0) AS total FROM myproject.donations WHERE amount > 0 AND status = 'approved' AND account_name = '" .. escAccount .. "';")
    if not resId then return 0 end
    local total = tonumber(result.getDataString(resId, "total")) or 0
    result.free(resId)
    return total
end

-- Só registra pro painel mostrar "coletado". Não usa isso pra decidir
-- se pode dar a outfit — quem decide é hasOutfit() abaixo.
local function markRedeemed(accountId, goalId)
    if not accountId then return end
    db.query("INSERT IGNORE INTO myproject.donation_goals_redeemed (account_id, goal_id, redeemed_at) VALUES ("
        .. accountId .. ", " .. goalId .. ", " .. os.time() .. ");")
end

-- Mesmo padrão comprovado do comando /addoutfit: addOutfit() primeiro,
-- addOutfitAddon() pra cada addon individualmente depois.
local function giveOutfit(player, lookType, addons)
    if player:hasOutfit(lookType, addons) then
        return false
    end

    player:addOutfit(lookType)
    for i = 1, addons do
        player:addOutfitAddon(lookType, i)
    end
    return true
end

local function handleReward(player, requiredAmount)
    local cfg = rewardConfig[requiredAmount]
    if not cfg then return true end

    if player:hasOutfit(cfg.type, cfg.addons) then
        player:sendCancelMessage("Voce ja possui esta outfit.")
        return false
    end

    local total = getPlayerTotalDonation(player)
    if total < requiredAmount then
        player:sendCancelMessage("Voce precisa de R$" .. requiredAmount .. " em doacoes para resgatar esta outfit. Voce tem R$" .. total .. ".")
        return false
    end

    local accountId = getAccountId(player)
    if not accountId then
        player:sendCancelMessage("Erro ao identificar sua conta. Contate um administrador.")
        return false
    end

    local given = giveOutfit(player, cfg.type, cfg.addons)
    if given then
        markRedeemed(accountId, cfg.goalId)
        player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Outfit resgatada com sucesso! Confira na sua lista de outfits.")
    else
        player:sendCancelMessage("Voce ja possui esta outfit.")
    end

    return false
end

function onSay(player, words, param)
    if words == "!reward1k" then
        return handleReward(player, 1000)
    elseif words == "!reward5k" then
        return handleReward(player, 5000)
    end

    return true
end