local COOLDOWN_STORAGE = 975383
local COOLDOWN_TIME = 60 * 60

local skillNames = {
    axe = SKILL_AXE,
    club = SKILL_CLUB,
    sword = SKILL_SWORD
}

local function isInProtectionZone(player)
    return player:getTile():hasFlag(TILESTATE_PROTECTIONZONE)
end

function onSay(player, words, param)
    if not param or param == "" then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Uso correto: !swap <skill1>, <skill2>")
        return false
    end

    local s1, s2 = param:lower():gsub(" ", ""):match("([^,]+),([^,]+)")
    if not s1 or not s2 then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Uso correto: !swap <skill1>, <skill2>")
        return false
    end

    if s1 == s2 then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Você deve escolher duas skills diferentes.")
        return false
    end

    local skill1 = skillNames[s1]
    local skill2 = skillNames[s2]
    if not skill1 or not skill2 then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Skills válidas: axe, club, sword.")
        return false
    end

    if not isInProtectionZone(player) then
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Você precisa estar em Protection Zone para usar este comando.")
        return false
    end

    local lastUse = player:getStorageValue(COOLDOWN_STORAGE)
    local now = os.time()
    if lastUse ~= -1 and now - lastUse < COOLDOWN_TIME then
        local timeLeft = COOLDOWN_TIME - (now - lastUse)
        local minutes = math.floor(timeLeft / 60)
        local seconds = timeLeft % 60
        player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE,
            string.format("Aguarde %d minutos e %d segundos para usar este comando novamente.", minutes, seconds))
        return false
    end

    -- Lê níveis e tries atuais
    local level1 = player:getSkillLevel(skill1)
    local level2 = player:getSkillLevel(skill2)
    local tries1 = player:getSkillTries(skill1)
    local tries2 = player:getSkillTries(skill2)

    -- Troca níveis
    player:addSkill(skill1, level2 - level1)
    player:addSkill(skill2, level1 - level2)

    -- Troca tries usando add/remove
    local diffTries1 = tries2 - tries1
    local diffTries2 = tries1 - tries2

    if diffTries1 > 0 then
        player:addSkillTries(skill1, diffTries1)
    elseif diffTries1 < 0 then
        player:removeSkillTries(skill1, -diffTries1)
    end

    if diffTries2 > 0 then
        player:addSkillTries(skill2, diffTries2)
    elseif diffTries2 < 0 then
        player:removeSkillTries(skill2, -diffTries2)
    end

    player:setStorageValue(COOLDOWN_STORAGE, now)
    player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE,
        string.format("Skills '%s' e '%s' trocadas com sucesso!", s1, s2))

    return false
end
