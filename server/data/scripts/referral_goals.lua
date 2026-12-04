-------------------------------------------------------------------
-- REFERRAL GOALS
-- SISTEMA 100% IDÊNTICO AO DONATION GOALS
-- APENAS COM:
--  - OPCODE 16
--  - TEXTO "Referral earns"
--  - GET referral_total_donated
--  - ACTION: "ReferralGoalsInformation"
--  - CLAIM POR CONTA, NÃO POR PERSONAGEM
-------------------------------------------------------------------

local OPCODE = 16
local baseStorage = 91000

-------------------------------------------------------------------
-- CONFIGURAÇÃO OPCIONAL DOS NÍVEIS
-------------------------------------------------------------------

local customLevels = {
    -- VAZIO PREENCHIDO VIA A VARIAVEL ABAIXO PERSONALLEVELS
}

-------------------------------------------------------------------
-- DEFAULT
-------------------------------------------------------------------

local DEFAULT_CLIENT_ID = 25504
local DEFAULT_SERVER_ID = 28160

-------------------------------------------------------------------
-- GERAÇÃO FINAL DOS 50 NÍVEIS
-------------------------------------------------------------------

local personalLevels = {}

for i = 1, 50 do
    local cfg = customLevels[i]

    if cfg then
        cfg.storage = baseStorage + i
        personalLevels[i] = cfg
    else
        local req = i * 10
        local coins = 10

        personalLevels[i] = {
            required = req,
            rewards = {
                {
                    clientId = DEFAULT_CLIENT_ID,
                    serverId = DEFAULT_SERVER_ID,
                    amount = coins
                }
            },
            storage = baseStorage + i
        }
    end
end

-------------------------------------------------------------------
-- CONSULTA AO DB — REFERRAL TOTAL EARNED
-------------------------------------------------------------------

local function getPlayerReferralEarns(player)
    if not player then
        return 0
    end

    local acc = player:getAccountId()

    local q = string.format(
        "SELECT referral_total_donated FROM accounts WHERE id = %d LIMIT 1;",
        acc
    )

    local r = db.storeQuery(q)
    if not r then
        return 0
    end

    local val = tonumber(result.getNumber(r, "referral_total_donated")) or 0
    result.free(r)

    return val
end

-------------------------------------------------------------------
-- CONSULTA DE QUANTOS CONVIDADOS O PLAYER TEM
-------------------------------------------------------------------

local function getReferralCount(player)
    if not player then
        return 0
    end

    local acc = player:getAccountId()

    local q = string.format(
        "SELECT referrals FROM accounts WHERE id = %d LIMIT 1;",
        acc
    )

    local r = db.storeQuery(q)
    if not r then
        return 0
    end

    local val = tonumber(result.getNumber(r, "referrals")) or 0
    result.free(r)

    return val
end

-------------------------------------------------------------------
-- CLAIM POR CONTA
-------------------------------------------------------------------

local function hasAccountClaimedReferralLevel(player, level)
    if not player then
        return false
    end

    level = tonumber(level)

    if not level then
        return false
    end

    local acc = player:getAccountId()

    local q = string.format(
        "SELECT 1 FROM account_referral_goals_claims WHERE account_id = %d AND level = %d LIMIT 1;",
        acc,
        level
    )

    local r = db.storeQuery(q)

    if not r then
        return false
    end

    result.free(r)

    return true
end

local function setAccountClaimedReferralLevel(player, level)
    if not player then
        return false
    end

    level = tonumber(level)

    if not level then
        return false
    end

    local acc = player:getAccountId()

    local q = string.format(
        "INSERT IGNORE INTO account_referral_goals_claims (account_id, level) VALUES (%d, %d);",
        acc,
        level
    )

    return db.query(q)
end

-------------------------------------------------------------------
-- GIVE ITEM
-------------------------------------------------------------------

local function giveItemToPlayer(player, itemId, count)
    local ok, ret = pcall(function()
        return player:addItem(itemId, count)
    end)

    if ok and ret then
        return true
    end

    return false
end

-------------------------------------------------------------------
-- MONTAR DATA E ENVIAR PRO CLIENT
-------------------------------------------------------------------

local function sendReferralInfo(player)
    if not player then
        return
    end

    local total = getPlayerReferralEarns(player)
    local referrals = getReferralCount(player)
    local levels = {}

    for i, lvl in ipairs(personalLevels) do
        local collected = hasAccountClaimedReferralLevel(player, i)

        local percent = 0

        if lvl.required and lvl.required > 0 then
            percent = (total / lvl.required) * 100
        end

        if percent > 100 then
            percent = 100
        end

        local clientRewards = {}

        for _, r in ipairs(lvl.rewards) do
            table.insert(clientRewards, {
                id = r.clientId,
                amount = r.amount
            })
        end

        table.insert(levels, {
            required = lvl.required,
            percent = percent,
            claimable = total >= lvl.required,
            claimed = collected,
            reward = clientRewards
        })
    end

    player:sendExtendedOpcode(OPCODE, json.encode({
        action = "ReferralGoalsInformation",
        data = {
            levels = levels,
            total = total,
            referrals = referrals
        }
    }))
end

-------------------------------------------------------------------
-- COLETAR REWARD
-------------------------------------------------------------------

local function collectReward(player, level)
    if not player then
        return
    end

    level = tonumber(level)

    if not level then
        return
    end

    local lvl = personalLevels[level]

    if not lvl then
        return
    end

    if hasAccountClaimedReferralLevel(player, level) then
        player:sendTextMessage(
            MESSAGE_INFO_DESCR,
            "Você já coletou este nível nesta conta!"
        )
        return
    end

    local total = getPlayerReferralEarns(player)

    if total < lvl.required then
        player:sendTextMessage(
            MESSAGE_INFO_DESCR,
            "Você precisa atingir " .. lvl.required .. " referral earns para pegar esta recompensa."
        )
        return
    end

    for _, reward in ipairs(lvl.rewards) do
        local ok = giveItemToPlayer(player, reward.serverId, reward.amount)

        if not ok then
            player:sendTextMessage(
                MESSAGE_INFO_DESCR,
                "Seu inventário está cheio. Libere espaço e tente novamente."
            )
            return
        end
    end

    local saved = setAccountClaimedReferralLevel(player, level)

    if not saved then
        player:sendTextMessage(
            MESSAGE_INFO_DESCR,
            "Erro ao salvar recompensa coletada. Tente novamente."
        )
        return
    end

    player:sendTextMessage(
        MESSAGE_INFO_DESCR,
        "Recompensa coletada com sucesso!"
    )
end

-------------------------------------------------------------------
-- OPCODE HANDLER
-------------------------------------------------------------------

local Event = CreatureEvent("ReferralGoals")

function Event.onExtendedOpcode(player, opcode, buffer)
    if opcode ~= OPCODE then
        return
    end

    local ok, data = pcall(json.decode, buffer)

    if not ok or not data then
        return
    end

    if data.action == "requestInfo" then
        sendReferralInfo(player)

    elseif data.action == "collectReward" then
        if data.data and data.data.level then
            collectReward(player, data.data.level)
            sendReferralInfo(player)
        end
    end
end

Event:register()