local STORAGE_RESET = 9836579
local STORAGE_LAST_RESET_TIME = STORAGE_RESET + 1
local STORAGE_BONUS_LEECH = 9836581
local LEVEL_REQUIRED = 100

function onSay(player, words, param)
    -- Evita execução duplicada no mesmo segundo
    local lastReset = player:getStorageValue(STORAGE_LAST_RESET_TIME)
    if os.time() == lastReset then
        player:sendCancelMessage("You have already reset just now.")
        return false
    end
    player:setStorageValue(STORAGE_LAST_RESET_TIME, os.time())

    -- Verifica requisito de nível
    if player:getLevel() < LEVEL_REQUIRED then
        player:sendCancelMessage("You need at least level " .. LEVEL_REQUIRED .. " to reset.")
        return false
    end

    -- Pega o número de resets
    local resets = player:getStorageValue(STORAGE_RESET)
    if resets < 0 then resets = 0 end
    resets = resets + 1

    -- Salva resets
    player:setStorageValue(STORAGE_RESET, resets)
    db.query("UPDATE `players` SET `resets` = " .. resets .. " WHERE `id` = " .. player:getGuid())

    -- Reseta level para 8
    local expToLevel8 = Game.getExperienceForLevel(8)
    player:removeExperience(player:getExperience() - expToLevel8)

    -- Cálculo de bônus: +1 base + resets
    local critBonus = 1 + resets
    local leechBonus = 1 + resets
    local hpManaBonusPercent = 10
    local bonusMultiplier = 1 + (hpManaBonusPercent / 100)

    -- === CRIT: Remove bônus antigo do reset sem tocar em itens ===
    local currentCritChance = player:getSpecialSkill(SPECIALSKILL_CRITICALHITCHANCE)
    local currentCritAmount = player:getSpecialSkill(SPECIALSKILL_CRITICALHITAMOUNT)
    player:addSpecialSkill(SPECIALSKILL_CRITICALHITCHANCE, -currentCritChance)
    player:addSpecialSkill(SPECIALSKILL_CRITICALHITAMOUNT, -currentCritAmount)
    player:addSpecialSkill(SPECIALSKILL_CRITICALHITCHANCE, critBonus)
    player:addSpecialSkill(SPECIALSKILL_CRITICALHITAMOUNT, critBonus)

    -- === LIFE / MANA LEECH: remove bônus antigo usando storage e aplica novo ===
    local oldLeechBonus = player:getStorageValue(STORAGE_BONUS_LEECH)
    if oldLeechBonus > 0 then
        player:addSpecialSkill(SPECIALSKILL_LIFELEECHCHANCE, -oldLeechBonus)
        player:addSpecialSkill(SPECIALSKILL_LIFELEECHAMOUNT, -oldLeechBonus)
        player:addSpecialSkill(SPECIALSKILL_MANALEECHCHANCE, -oldLeechBonus)
        player:addSpecialSkill(SPECIALSKILL_MANALEECHAMOUNT, -oldLeechBonus)
    end
    player:addSpecialSkill(SPECIALSKILL_LIFELEECHCHANCE, leechBonus)
    player:addSpecialSkill(SPECIALSKILL_LIFELEECHAMOUNT, leechBonus)
    player:addSpecialSkill(SPECIALSKILL_MANALEECHCHANCE, leechBonus)
    player:addSpecialSkill(SPECIALSKILL_MANALEECHAMOUNT, leechBonus)
    player:setStorageValue(STORAGE_BONUS_LEECH, leechBonus)

    -- Atualiza HP e Mana
    player:setMaxHealth(math.floor(player:getBaseMaxHealth() * bonusMultiplier))
    player:setMaxMana(math.floor(player:getBaseMaxMana() * bonusMultiplier))
    player:addHealth(player:getMaxHealth() - player:getHealth())
    player:addMana(player:getMaxMana() - player:getMana())

    -- Mensagem de feedback
    player:sendTextMessage(MESSAGE_EVENT_ADVANCE,
        string.format(
            "Congratulations! You have reset to level 8.\n" ..
            "Total resets: %d\n" ..
            "+10% Max HP/Mana\n" ..
            "+1%% Critical (base) + resets bonus\n" ..
            "+1%% Life Steal & Mana Drain (base) + resets bonus",
            resets
        )
    )

    return false
end
