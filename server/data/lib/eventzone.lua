EVENT_ZONES = {
    { fromPos = {x = 31802, y = 31853, z = 4}, toPos = {x = 31885, y = 31894, z = 4} }
}

STORAGE_IN_EVENT          = 9365210
STORAGE_ORIGINAL_LEVEL    = 9365211
STORAGE_ORIGINAL_MAGLV    = 9365212
STORAGE_ORIGINAL_MAGPCT   = 9365213
STORAGE_ORIGINAL_MANASP   = 9365214

-- skills: cada skill ocupa 3 storages (level, tries, percent)
-- base 9365220 até 9365220 + (SKILL_LAST * 3)
STORAGE_SKILL_LEVEL_BASE   = 9365220
STORAGE_SKILL_TRIES_BASE   = 9365260
STORAGE_SKILL_PERCENT_BASE = 9365300

function applyInfiniteOnly(player)
    if player:getStorageValue(STORAGE_IN_EVENT) == 1 then
        return
    end

    player:setInEventZone(true)
    player:setStorageValue(STORAGE_IN_EVENT, 1)
end

function removeInfiniteOnly(player)
    if player:getStorageValue(STORAGE_IN_EVENT) ~= 1 then
        return
    end

    player:setInEventZone(false)
    player:setStorageValue(STORAGE_IN_EVENT, -1)
end

-- FIX: player:getMagicLevel() retorna o magic level EFETIVO (base + bonus de item equipado).
-- Se a gente salva esse valor e depois grava ele de volta como base (setMagicLevelRaw),
-- o bonus do item (que continua ativo) é somado de novo por cima, e o valor cresce
-- a cada ciclo de entrada/saida do evento (era isso que causava o "skill infinito").
-- Essa funcao tenta pegar o magic level BASE (sem bonus de item) pelo nome que a
-- maioria das bases TFS/OTX usa; se sua base usar outro nome, ela avisa no console
-- em vez de quebrar o script.
local function getPlayerBaseMagicLevel(player)
    if player.getBaseMagicLevel then
        return player:getBaseMagicLevel()
    elseif player.getMagicLevelRaw then
        return player:getMagicLevelRaw()
    end

    print("[EVENT_STATS] AVISO: nao encontrei getBaseMagicLevel/getMagicLevelRaw nesta base. " ..
          "Usando getMagicLevel() (com bonus de item) como fallback - o bug do skill infinito " ..
          "pode voltar a acontecer. Verifique o nome correto da funcao base no seu source.")
    return player:getMagicLevel()
end

function applyEventStats(player)
    if player:getStorageValue(STORAGE_IN_EVENT) == 1 then
        return
    end

    -- snapshot completo e exato
    player:setStorageValue(STORAGE_ORIGINAL_LEVEL, player:getLevel())
    player:setStorageValue(STORAGE_ORIGINAL_MAGLV, getPlayerBaseMagicLevel(player))
    player:setStorageValue(STORAGE_ORIGINAL_MAGPCT, player:getMagicLevelPercent())
    player:setStorageValue(STORAGE_ORIGINAL_MANASP, player:getManaSpent())

    for skill = SKILL_FIST, SKILL_FISHING do
        player:setStorageValue(STORAGE_SKILL_LEVEL_BASE + skill, player:getSkillLevel(skill))
        player:setStorageValue(STORAGE_SKILL_TRIES_BASE + skill, player:getSkillTries(skill))
        player:setStorageValue(STORAGE_SKILL_PERCENT_BASE + skill, player:getSkillPercent(skill))
    end

    -- aplica level fixo (delta reversível, addLevel já funciona corretamente)
    player:addLevel(60 - player:getLevel(), false)

    -- zera tries/percent pra não ficar lixo visual enquanto usa skill fixo
    local function setFixedSkill(skill, level)
        player:setSkillLevel(skill, level)
        player:setSkillTries(skill, 0)
        player:setSkillPercent(skill, 0)
    end

    local vocation = player:getVocation():getId()

    if vocation == 4 or vocation == 8 then -- Knight / Elite Knight
        setFixedSkill(SKILL_SWORD, 80)
        setFixedSkill(SKILL_AXE, 80)
        setFixedSkill(SKILL_CLUB, 80)
        setFixedSkill(SKILL_SHIELD, 80)
        player:setMagicLevelRaw(6)
        player:setMagicLevelPercentRaw(0)
        player:setManaSpentRaw(0)

    elseif vocation == 3 or vocation == 7 then -- Paladin / Royal Paladin
        setFixedSkill(SKILL_DISTANCE, 90)
        setFixedSkill(SKILL_SHIELD, 70)
        player:setMagicLevelRaw(15)
        player:setMagicLevelPercentRaw(0)
        player:setManaSpentRaw(0)

    elseif vocation == 9 or vocation == 10 then -- Monk / Exalted Monk
        setFixedSkill(SKILL_FIST, 80)
        setFixedSkill(SKILL_SHIELD, 80)
        player:setMagicLevelRaw(10)
        player:setMagicLevelPercentRaw(0)
        player:setManaSpentRaw(0)

    elseif vocation == 1 or vocation == 2 or vocation == 5 or vocation == 6 then -- Sorcerer / Druid / Master Sorcerer / Elder Druid
        setFixedSkill(SKILL_SHIELD, 20)
        player:setMagicLevelRaw(65)
        player:setMagicLevelPercentRaw(0)
        player:setManaSpentRaw(0)
    end

    player:addHealth(player:getMaxHealth())
    player:addMana(player:getMaxMana())

    player:sendSkills()
    player:sendStats()

    player:setInEventZone(true)
    player:setStorageValue(STORAGE_IN_EVENT, 1)
end

function restoreOriginalStats(player)
    if player:getStorageValue(STORAGE_IN_EVENT) ~= 1 then
        return
    end

    -- restaura level (delta reversível, mesma lógica de antes)
    local originalLevel = player:getStorageValue(STORAGE_ORIGINAL_LEVEL)
    if originalLevel > 0 then
        player:addLevel(originalLevel - player:getLevel(), false)
    end

    -- restaura magic level BASE (sem bonus de item, ver getPlayerBaseMagicLevel acima)
    local originalMag = player:getStorageValue(STORAGE_ORIGINAL_MAGLV)
    if originalMag >= 0 then
        player:setMagicLevelRaw(originalMag)
    end

    local originalMagPct = player:getStorageValue(STORAGE_ORIGINAL_MAGPCT)
    if originalMagPct >= 0 then
        player:setMagicLevelPercentRaw(originalMagPct)
    end

    local originalManaSpent = player:getStorageValue(STORAGE_ORIGINAL_MANASP)
    if originalManaSpent >= 0 then
        player:setManaSpentRaw(originalManaSpent)
    end

    -- restaura cada skill exato: level, tries, percent
    for skill = SKILL_FIST, SKILL_FISHING do
        local originalLevel_ = player:getStorageValue(STORAGE_SKILL_LEVEL_BASE + skill)
        local originalTries = player:getStorageValue(STORAGE_SKILL_TRIES_BASE + skill)
        local originalPercent = player:getStorageValue(STORAGE_SKILL_PERCENT_BASE + skill)

        if originalLevel_ >= 0 then
            player:setSkillLevel(skill, originalLevel_)
        end
        if originalTries >= 0 then
            player:setSkillTries(skill, originalTries)
        end
        if originalPercent >= 0 then
            player:setSkillPercent(skill, originalPercent)
        end
    end

    player:addHealth(player:getMaxHealth())
    player:addMana(player:getMaxMana())

    player:sendSkills()
    player:sendStats()

    player:setInEventZone(false)
    player:setStorageValue(STORAGE_IN_EVENT, -1)
end

function isPlayerInEventZone(player)
    return player:getStorageValue(STORAGE_IN_EVENT) == 1
end