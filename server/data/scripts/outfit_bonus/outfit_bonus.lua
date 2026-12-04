-- =========================================================
-- outfitBonus.lua (REFATORADO)
--
-- MUDANCA PRINCIPAL: o bonus deixa de ser ativado por EQUIPAR a outfit.
-- Agora existe uma storage separada guardando qual outfit "deus/legacy"
-- esta ATIVA PRA BONUS - independente da aparencia que o player esta
-- usando de fato. Quem muda essa storage e a nova janela de Character
-- Info (via OutfitBonusSystem.setActive), chamada pelo
-- character_info_opcode.lua.
--
-- ADAPTAR: confirma que a storage abaixo esta livre no seu servidor
-- (nao bate com nenhuma outra ja usada).
-- =========================================================

local OUTFIT_BONUS_SUBID = 91001
local OUTFIT_REGEN_SUBID = 91002
local OUTFIT_SPEED_SUBID = 91003

local OUTFIT_BONUS_ACTIVE_LOOKTYPE_STORAGE = 8547020 -- ADAPTAR: confirmar que esta livre
local OUTFIT_BONUS_LAST_CHANGE_STORAGE = 8547021 -- ADAPTAR: confirmar que esta livre
local OUTFIT_BONUS_CHANGE_COOLDOWN = 10 * 60 -- 10 minutos, em segundos

local DAMAGE_STORAGE_PHYSICAL = 8546980
local DAMAGE_STORAGE_FIRE = 8546965
local DAMAGE_STORAGE_ICE = 8546966
local DAMAGE_STORAGE_DEATH = 8546967

local PROTECTION_STORAGE_PHYSICAL = 8546970
local PROTECTION_STORAGE_ICE = 8546971
local PROTECTION_STORAGE_FIRE = 8546972
local PROTECTION_STORAGE_EARTH = 8546973
local PROTECTION_STORAGE_DEATH = 8546974
local CRIT_CHANCE_STORAGE = 8546975
local CRIT_AMOUNT_STORAGE = 8546976
local LEECH_STORAGE_LIFE = 8546981
local LEECH_STORAGE_MANA = 8546982

local DAMAGE_BONUSES = {
    {
        key = "damagePhysical",
        combat = COMBAT_PHYSICALDAMAGE,
        storage = DAMAGE_STORAGE_PHYSICAL
    },
    {
        key = "damageFire",
        combat = COMBAT_FIREDAMAGE,
        storage = DAMAGE_STORAGE_FIRE
    },
    {
        key = "damageIce",
        combat = COMBAT_ICEDAMAGE,
        storage = DAMAGE_STORAGE_ICE
    },
    {
        key = "damageDeath",
        combat = COMBAT_DEATHDAMAGE,
        storage = DAMAGE_STORAGE_DEATH
    }
}

local PROTECTION_BONUSES = {
    {
        key = "protectPhysical",
        combat = COMBAT_PHYSICALDAMAGE,
        storage = PROTECTION_STORAGE_PHYSICAL
    },
    {
        key = "protectIce",
        combat = COMBAT_ICEDAMAGE,
        storage = PROTECTION_STORAGE_ICE
    },
    {
        key = "protectFire",
        combat = COMBAT_FIREDAMAGE,
        storage = PROTECTION_STORAGE_FIRE
    },
    {
        key = "protectEarth",
        combat = COMBAT_EARTHDAMAGE,
        storage = PROTECTION_STORAGE_EARTH
    },
    {
        key = "protectDeath",
        combat = COMBAT_DEATHDAMAGE,
        storage = PROTECTION_STORAGE_DEATH
    }
}

local SPECIAL_SKILL_BONUSES = {
    {
        key = "criticalChance",
        skill = SPECIALSKILL_CRITICALHITCHANCE,
        storage = CRIT_CHANCE_STORAGE
    },
    {
        key = "criticalAmount",
        skill = SPECIALSKILL_CRITICALHITAMOUNT,
        storage = CRIT_AMOUNT_STORAGE
    },
    {
        key = "lifeLeech",
        skill = SPECIALSKILL_LIFELEECHCHANCE,
        storage = LEECH_STORAGE_LIFE
    },
    {
        key = "manaLeech",
        skill = SPECIALSKILL_MANALEECHCHANCE,
        storage = LEECH_STORAGE_MANA
    }
}

local VOCATION_MAGE_IDS = {
    [1] = true, -- Sorcerer
    [2] = true, -- Druid
    [5] = true, -- Master Sorcerer
    [6] = true  -- Elder Druid
}

-- =========================================================
-- Tabela de bonus por outfit. INALTERADA em relacao ao arquivo original -
-- e a fonte de verdade tanto pra aplicar o bonus quanto pro seletor da
-- janela nova (via OutfitBonusSystem.config, exposto no fim do arquivo).
-- =========================================================
local outfitBonuses = {
    [594] = {name = "Acolyte", protectIce = 2},
    [593] = {name = "Acolyte", protectIce = 2},

    [595] = {name = "Dog", protectPhysical = 1},
    [596] = {name = "Dog", protectPhysical = 1},

    [597] = {name = "Sacred Mage", magicLevel = 1},
    [598] = {name = "Sacred Mage", magicLevel = 1},

    [600] = {name = "Soldier", protectPhysical = 2},
    [601] = {name = "Soldier", protectPhysical = 2},

    [603] = {name = "Ancient Mage", magicLevel = 2},
    [604] = {name = "Ancient Mage", magicLevel = 2},

    [606] = {name = "Shadow", protectDeath = 1},
    [607] = {name = "Shadow", protectDeath = 1},

    [609] = {name = "Archer", distance = 1},
    [610] = {name = "Archer", distance = 1},

    [615] = {name = "Demon King", allSkills = 1},

    [616] = {name = "Golden King", allSkills = 2},

    [617] = {name = "Royal Paladin", distance = 2},

    [629] = {name = "Blood Queen", criticalChance = 2},
    [630] = {name = "Blood King", criticalChance = 2},

    [534] = {name = "Shelby", speed = 5},
    [533] = {name = "Shelby", speed = 5},

    [538] = {name = "Alquimista", magicLevel = 1},

    [543] = {name = "Cavaleira do Sol", sword = 2},
    [546] = {name = "Cavaleiro do Sol", sword = 2},

    [555] = {name = "Sentinela", protectPhysical = 2},
    [556] = {name = "Sentinela", protectPhysical = 2},

    [563] = {name = "Arcanista", damageDeath = 2},

    [568] = {name = "Aurora Ignea", damageFire = 2},

    [571] = {name = "Aurora Sagrada", protectPhysical = 3},
    [572] = {name = "Aurora Sagrada", protectPhysical = 3},

    [573] = {name = "Arcanjo Caido", damageIce = 3},

    [551] = {name = "Portador do Tronco", axe = 2},

    [552] = {name = "Guardiao das Mares", fishing = 4},

    [184] = {name = "Assassin", distance = 1},
    [183] = {name = "Assassin", distance = 1},

    [487] = {name = "Demon", allSkills = 1},

    [470] = {name = "Crazy Mage", magicLevel = 1},

    [485] = {name = "Crown", allSkills = 2},
    [486] = {name = "Crown", allSkills = 2},

    [147] = {name = "Barbarian", axe = 1},
    [143] = {name = "Barbarian", axe = 1},

    [279] = {name = "Sisterhood", damageDeath = 3},
    [278] = {name = "Brotherhood", damageDeath = 3},

    [288] = {name = "Demon Hunter", shielding = 2},
    [289] = {name = "Demon Hunter", shielding = 2},

    [273] = {name = "Jester", allSkills = 1},
    [270] = {name = "Jester", allSkills = 1},

    [167] = {name = "New Warrior", allSkills = 1},
    [166] = {name = "New Warrior", allSkills = 1},

    [179] = {name = "New Wizard", damageFire = 2},
    [178] = {name = "New Wizard", damageFire = 2},

    [269] = {name = "Nightmare", protectPhysical = 3},
    [268] = {name = "Nightmare", protectPhysical = 3},

    [186] = {name = "Norsewoman", protectIce = 2},
    [185] = {name = "Norseman", protectIce = 2},

    [172] = {name = "Old Mage", magicLevel = 1},
    [180] = {name = "Old Man", magicLevel = 1},

    [150] = {name = "Oriental", protectFire = 2},
    [146] = {name = "Oriental", protectFire = 2},

    [155] = {name = "Pirate", protectEarth = 2},
    [151] = {name = "Pirate", protectEarth = 2},

    [190] = {name = "Shaman", protectDeath = 2},
    [189] = {name = "Shaman", protectDeath = 2},

    [474] = {name = "King Dwarf", protectPhysical = 3},

    [475] = {name = "Paladin", distance = 2},

    [666] = {name = "Bladeborn", sword = 2, damagePhysical = 1},
    [667] = {name = "Bladeborn", sword = 2, damagePhysical = 1},

    [669] = {
        name = "Great Knight",
        axe = 3,
        healthRegen = 1,
        healthRegenTicks = 15000
    },

    [670] = {name = "Archer", distance = 2, damagePhysical = 1},

    [671] = {name = "Celestial One", manaRegen = 2, healthRegen = 1},

    [672] = {name = "Panic", damageDeath = 2},

    [674] = {name = "Doomcaster", damageFire = 2, damageIce = 2, damageDeath = 2, magicLevel = 2, magicLevelMageOnly = true, manaLeech = 1},

    [675] = {name = "Guts", protectPhysical = 3, healthRegen = 1, sword = 2, club = 2, axe = 2, fist = 2, lifeLeech = 1},

    -- Battlepass premium skins
    [681] = {name = "Hobit", speed = 10, healthRegen = 1, healthRegenTicks = 10000},

    [680] = {name = "Galadriel", magicLevel = 1, magicLevelMageOnly = true, manaRegen = 1, manaRegenTicks = 15000, sword = 3, club = 3, axe = 3, distance = 3, shielding = 3, fishing = 3, fist = 3},

    [683] = {name = "Saruman", damageFire = 2, damageIce = 2, damageDeath = 2, damagePhysical = 1},

    [682] = {name = "Legolas", distance = 3, damagePhysical = 1},

    [687] = {
        name = "The Holy Hunter", -- Paladin (RP)
        criticalChance = 3,
        manaRegen = 2,
        manaRegenTicks = 10000,
        distance = 2,
        spellBaseDamageBonus = {
            ["exori con"] = 2
        }
    },

    [688] = {
        name = "Nature's Chosen", -- Druid (ED)
        criticalChance = 3,
        manaRegen = 3,
        manaRegenTicks = 10000,
        magicLevel = 2,
        magicLevelMageOnly = true,
        spellBaseDamageBonus = {
            ["frigo hur"] = 2
        }
    },

    [689] = {
        name = "God's Champion", -- Knight (EK)
        criticalChance = 3,
        manaRegen = 2,
        manaRegenTicks = 10000,
        sword = 2,
        club = 2,
        axe = 2,
        spellBaseDamageBonus = {
            ["exori"] = 2
        }
    },

    [690] = {
        name = "Divine Ascendant", -- Monk
        criticalChance = 3,
        manaRegen = 2,
        manaRegenTicks = 10000,
        fist = 2,
        spellBaseDamageBonus = {
            ["exori pug"] = 2
        }
    },

    [691] = {
        name = "The Arcane God", -- Sorcerer (MS)
        criticalChance = 3,
        manaRegen = 3,
        manaRegenTicks = 10000,
        magicLevel = 2,
        magicLevelMageOnly = true,
        spellBaseDamageBonus = {
            ["mort hur"] = 2
        }
    },

    [697] = {name = "Mana Seraph", manaRegen = 2, manaRegenTicks = 15000, criticalChance = 1},
}

-- NOTA sobre fullMageBonus: no sistema antigo, esse bonus so ativava se
-- o player estivesse USANDO a outfit 469/176 COM os 3 addons. No sistema
-- novo (bonus por selecao, nao por equipar), "addons da outfit vestida"
-- deixa de fazer sentido como gatilho. Por enquanto DEIXEI DE FORA do
-- seletor da janela (OutfitBonusSystem.config so expoe outfitBonuses) -
-- se vocês quiserem manter esse bonus, decide como ele entra: (a) sem
-- exigir addon (vira uma entrada normal em outfitBonuses), ou (b) exige
-- que o player tenha os 3 addons DESBLOQUEADOS pra aparecer no seletor
-- (dá pra checar com player:hasOutfit(lookType, 3)).
local fullMageBonus = {
    [469] = {name = "Mage Full", allSkills = 4},
    [176] = {name = "Mage Full", allSkills = 4}
}

local function isValidPlayer(player)
    if not player then
        return false
    end

    if not player.isPlayer then
        return false
    end

    return player:isPlayer()
end

local VOCATION_MAGE_NAME_KEYWORDS = {
    "sorcerer", "druid", "master sorcerer", "elder druid"
}

local function isMageVocation(player)
    local vocation = player:getVocation()
    if not vocation then
        return false
    end

    local id = vocation:getId()
    if VOCATION_MAGE_IDS[id] then
        return true
    end

    if vocation.getBaseId then
        local baseId = vocation:getBaseId()
        if VOCATION_MAGE_IDS[baseId] then
            return true
        end
    end

    local name = vocation:getName()
    if name then
        name = name:lower()
        for _, keyword in ipairs(VOCATION_MAGE_NAME_KEYWORDS) do
            if name:find(keyword, 1, true) then
                return true
            end
        end
    end

    return false
end

local function removeConditionBonus(player)
    if not isValidPlayer(player) then
        return
    end

    player:removeCondition(CONDITION_ATTRIBUTES, CONDITIONID_DEFAULT, OUTFIT_BONUS_SUBID)
end

local function removeDamageBonus(player)
    if not isValidPlayer(player) then
        return
    end

    for _, data in ipairs(DAMAGE_BONUSES) do
        local value = player:getStorageValue(data.storage)

        if value > 0 then
            if player.getElementDamageBonus and player.addElementDamageBonus and player.setElementDamageBonus then
                local current = player:getElementDamageBonus(data.combat)

                if current >= value then
                    player:addElementDamageBonus(data.combat, -value)
                else
                    player:setElementDamageBonus(data.combat, 0)
                end
            end

            player:setStorageValue(data.storage, -1)
        end
    end
end

local function removeProtectionBonus(player)
    if not isValidPlayer(player) then
        return
    end

    for _, data in ipairs(PROTECTION_BONUSES) do
        local value = player:getStorageValue(data.storage)

        if value > 0 then
            if player.getElementProtectionBonus and player.addElementProtectionBonus and player.setElementProtectionBonus then
                local current = player:getElementProtectionBonus(data.combat)

                if current >= value then
                    player:addElementProtectionBonus(data.combat, -value)
                else
                    player:setElementProtectionBonus(data.combat, 0)
                end
            end

            player:setStorageValue(data.storage, -1)
        end
    end
end

local function removeSpecialSkillBonus(player)
    if not isValidPlayer(player) then
        return
    end

    for _, data in ipairs(SPECIAL_SKILL_BONUSES) do
        local value = player:getStorageValue(data.storage)

        if value > 0 then
            player:addSpecialSkill(data.skill, -value)
            player:setStorageValue(data.storage, -1)
        end
    end
end

local function applySpecialSkillBonus(player, bonus)
    if not isValidPlayer(player) then
        return
    end

    if not bonus then
        return
    end

    for _, data in ipairs(SPECIAL_SKILL_BONUSES) do
        local value = bonus[data.key]

        if value and value > 0 then
            player:addSpecialSkill(data.skill, value)
            player:setStorageValue(data.storage, value)
        end
    end
end

local function removeRegenBonus(player)
    if not isValidPlayer(player) then
        return
    end

    player:removeCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT, OUTFIT_REGEN_SUBID)
end

local function applyRegenBonus(player, bonus)
    if not isValidPlayer(player) then
        return
    end

    if not bonus then
        return
    end

    local healthGain = bonus.healthRegen or 0
    local manaGain = bonus.manaRegen or 0

    if healthGain <= 0 and manaGain <= 0 then
        return
    end

    local condition = Condition(CONDITION_REGENERATION)
    condition:setParameter(CONDITION_PARAM_TICKS, -1)
    condition:setParameter(CONDITION_PARAM_SUBID, OUTFIT_REGEN_SUBID)
    condition:setParameter(CONDITION_PARAM_HEALTHTICKS, bonus.healthRegenTicks or 5000)
    condition:setParameter(CONDITION_PARAM_HEALTHGAIN, healthGain)
    condition:setParameter(CONDITION_PARAM_MANATICKS, bonus.manaRegenTicks or 5000)
    condition:setParameter(CONDITION_PARAM_MANAGAIN, manaGain)

    player:addCondition(condition)
end

local function removeSpeedBonus(player)
    if not isValidPlayer(player) then
        return
    end

    player:removeCondition(CONDITION_HASTE, CONDITIONID_DEFAULT, OUTFIT_SPEED_SUBID)
end

local function applySpeedBonus(player, bonus)
    if not isValidPlayer(player) then
        return
    end

    if not bonus or not bonus.speed or bonus.speed <= 0 then
        return
    end

    local condition = Condition(CONDITION_HASTE)
    condition:setParameter(CONDITION_PARAM_TICKS, -1)
    condition:setParameter(CONDITION_PARAM_SUBID, OUTFIT_SPEED_SUBID)
    condition:setParameter(CONDITION_PARAM_SPEED, bonus.speed)

    player:addCondition(condition)
end

local function applyConditionBonus(player, bonus)
    if not isValidPlayer(player) then
        return
    end

    if not bonus then
        return
    end

    local condition = Condition(CONDITION_ATTRIBUTES)
    condition:setParameter(CONDITION_PARAM_TICKS, -1)
    condition:setParameter(CONDITION_PARAM_SUBID, OUTFIT_BONUS_SUBID)

    local hasConditionBonus = false

    local magicLevelValue = 0

    if bonus.magicLevel then
        local allowed = true

        if bonus.magicLevelMageOnly then
            allowed = isMageVocation(player)
        end

        if allowed then
            magicLevelValue = bonus.magicLevel
        end
    end

    condition:setParameter(CONDITION_PARAM_STAT_MAGICPOINTS, magicLevelValue)
    hasConditionBonus = true

    if bonus.sword then
        condition:setParameter(CONDITION_PARAM_SKILL_SWORD, bonus.sword)
        hasConditionBonus = true
    end

    if bonus.club then
        condition:setParameter(CONDITION_PARAM_SKILL_CLUB, bonus.club)
        hasConditionBonus = true
    end

    if bonus.axe then
        condition:setParameter(CONDITION_PARAM_SKILL_AXE, bonus.axe)
        hasConditionBonus = true
    end

    if bonus.distance then
        condition:setParameter(CONDITION_PARAM_SKILL_DISTANCE, bonus.distance)
        hasConditionBonus = true
    end

    if bonus.shielding then
        condition:setParameter(CONDITION_PARAM_SKILL_SHIELD, bonus.shielding)
        hasConditionBonus = true
    end

    if bonus.fishing then
        condition:setParameter(CONDITION_PARAM_SKILL_FISHING, bonus.fishing)
        hasConditionBonus = true
    end

    if bonus.fist then
        condition:setParameter(CONDITION_PARAM_SKILL_FIST, bonus.fist)
        hasConditionBonus = true
    end

    if bonus.allSkills then
        condition:setParameter(CONDITION_PARAM_STAT_MAGICPOINTS, bonus.allSkills)

        condition:setParameter(CONDITION_PARAM_SKILL_FIST, bonus.allSkills)
        condition:setParameter(CONDITION_PARAM_SKILL_CLUB, bonus.allSkills)
        condition:setParameter(CONDITION_PARAM_SKILL_SWORD, bonus.allSkills)
        condition:setParameter(CONDITION_PARAM_SKILL_AXE, bonus.allSkills)
        condition:setParameter(CONDITION_PARAM_SKILL_DISTANCE, bonus.allSkills)
        condition:setParameter(CONDITION_PARAM_SKILL_SHIELD, bonus.allSkills)
        condition:setParameter(CONDITION_PARAM_SKILL_FISHING, bonus.allSkills)

        hasConditionBonus = true
    end

    if hasConditionBonus then
        player:addCondition(condition)
    end
end

local function applyDamageBonus(player, bonus)
    if not isValidPlayer(player) then
        return
    end

    if not bonus then
        return
    end

    if not player.addElementDamageBonus then
        return
    end

    for _, data in ipairs(DAMAGE_BONUSES) do
        local value = bonus[data.key]

        if value and value > 0 then
            player:addElementDamageBonus(data.combat, value)
            player:setStorageValue(data.storage, value)
        end
    end
end

local function applyProtectionBonus(player, bonus)
    if not isValidPlayer(player) then
        return
    end

    if not bonus then
        return
    end

    if not player.addElementProtectionBonus then
        return
    end

    for _, data in ipairs(PROTECTION_BONUSES) do
        local value = bonus[data.key]

        if value and value > 0 then
            player:addElementProtectionBonus(data.combat, value)
            player:setStorageValue(data.storage, value)
        end
    end
end

local function getOutfitBonus(outfit)
    if not outfit then
        return nil
    end

    local lookType = outfit.lookType or outfit.looktype
    local addons = outfit.addons or outfit.lookAddons or outfit.lookaddons or 0

    if not lookType then
        return nil
    end

    local mageBonus = fullMageBonus[lookType]
    if mageBonus and addons == 3 then
        return mageBonus
    end

    local bonus = outfitBonuses[lookType]
    if bonus then
        return bonus
    end

    return nil
end

-- =========================================================
-- Le qual looktype esta ATIVO PRA BONUS nesse player (storage), nao a
-- outfit que ele esta vestindo. Retorna nil se nenhum estiver ativo.
-- addons = 3 fixo pra sempre poder usar o fullMageBonus caso vocês
-- decidam reativa-lo no seletor (ver nota acima de fullMageBonus).
-- =========================================================
local function getActiveBonusLook(player)
    if not isValidPlayer(player) then
        return nil
    end

    local lookType = player:getStorageValue(OUTFIT_BONUS_ACTIVE_LOOKTYPE_STORAGE)
    if not lookType or lookType <= 0 then
        return nil
    end

    return { lookType = lookType, addons = 3 }
end

function getOutfitSpellBaseDamageBonus(player, spellWords)
    if not isValidPlayer(player) then
        return 0
    end

    if not spellWords then
        return 0
    end

    -- MUDANCA: antes lia player:getOutfit() (outfit vestida). Agora le a
    -- outfit ATIVA PRA BONUS, que pode ser diferente da vestida.
    local bonus = getOutfitBonus(getActiveBonusLook(player))

    if not bonus or not bonus.spellBaseDamageBonus then
        return 0
    end

    return bonus.spellBaseDamageBonus[spellWords] or 0
end

-- activeLook: tabela {lookType=, addons=} representando a outfit ATIVA
-- PRA BONUS (nao mais a outfit vestida). Pode ser nil (sem bonus ativo).
--
-- SEMPRE remove antes de aplicar, sem excecao (nem no login). As
-- funcoes de remocao ja sao seguras (so mexem se tiver algo rastreado
-- nas storages), entao isso nao custa nada numa sessao limpa - e fecha
-- a brecha de ficar com bonus antigo + novo empilhados (ex: bonus que
-- ficou grudado de antes de uma migracao/reload, ou de qualquer sessao
-- anterior que nao tenha passado por um setActive).
function updateOutfitBonus(player, activeLook)
    if not isValidPlayer(player) then
        return true
    end

    removeConditionBonus(player)
    removeDamageBonus(player)
    removeProtectionBonus(player)
    removeSpecialSkillBonus(player)
    removeRegenBonus(player)
    removeSpeedBonus(player)

    local bonus = getOutfitBonus(activeLook)

    applyConditionBonus(player, bonus or {})

    if not bonus then
        return true
    end

    applyDamageBonus(player, bonus)
    applyProtectionBonus(player, bonus)
    applySpecialSkillBonus(player, bonus)
    applyRegenBonus(player, bonus)
    applySpeedBonus(player, bonus)

    return true
end

local login = CreatureEvent("OutfitBonusLogin")

function login.onLogin(player)
    if not isValidPlayer(player) then
        return true
    end

    -- MUDANCA: login reaplica o bonus SALVO (storage), nao a outfit que
    -- o personagem esta vestindo no momento. E SEMPRE remove antes (ver
    -- comentario acima) - garante que nenhum bonus de sessao anterior
    -- fica grudado.
    updateOutfitBonus(player, getActiveBonusLook(player))
    return true
end

login:register()

-- REMOVIDO: o EventCallback onChangeOutfit que existia aqui foi retirado
-- de proposito. Trocar a APARENCIA da outfit nao deve mais mexer no
-- bonus - o bonus so muda via OutfitBonusSystem.setActive (chamado pela
-- janela de Character Info).

-- =========================================================
-- API PUBLICA - usada pelo character_info_opcode.lua pra listar as
-- outfits desbloqueadas, saber qual esta ativa, mostrar o preview de
-- atributos, e efetivamente trocar o bonus ativo quando o player clica
-- em Salvar na janela.
-- =========================================================
OutfitBonusSystem = OutfitBonusSystem or {}

-- Tabelas expostas so leitura - NAO mutar de fora deste arquivo.
OutfitBonusSystem.config = outfitBonuses
OutfitBonusSystem.fullMageConfig = fullMageBonus

-- Retorna o looktype ativo pra bonus (0 = nenhum).
function OutfitBonusSystem.getActiveLookType(player)
    if not isValidPlayer(player) then
        return 0
    end

    local lookType = player:getStorageValue(OUTFIT_BONUS_ACTIVE_LOOKTYPE_STORAGE)
    if not lookType or lookType <= 0 then
        return 0
    end

    return lookType
end

-- Retorna TODAS as outfits que tem bonus configurado (existam ou nao
-- no player), cada uma com owned=true/false. A janela usa isso pra
-- mostrar a lista inteira, so apagando visualmente as que o player
-- ainda nao tem (mas ainda deixa clicar pra ver os atributos).
function OutfitBonusSystem.getAllBonusOutfits(player)
    local result = {}

    if not isValidPlayer(player) then
        return result
    end

    for lookType, bonus in pairs(outfitBonuses) do
        result[#result + 1] = {
            lookType = lookType,
            name = bonus.name,
            bonus = bonus,
            owned = player:hasOutfit(lookType),
        }
    end

    return result
end

-- Troca a outfit ativa pra bonus. lookType = 0 (ou nil) limpa o bonus.
-- Retorna true em sucesso, ou false + mensagem de erro.
--
-- Regras (pedidas): so pode trocar dentro de protection zone, e so uma
-- vez a cada 10 minutos. Essas regras NAO se aplicam no login (o login
-- reaplica o bonus salvo direto via updateOutfitBonus, sem passar por
-- aqui) - so valem pra troca feita pelo player na janela.
function OutfitBonusSystem.setActive(player, lookType)
    if not isValidPlayer(player) then
        return false, "Player invalido."
    end

    lookType = tonumber(lookType) or 0

    local tile = player:getTile()
    if not tile or not tile:hasFlag(TILESTATE_PROTECTIONZONE) then
        return false, "Voce so pode trocar o bonus de outfit dentro de uma protection zone."
    end

    local lastChange = player:getStorageValue(OUTFIT_BONUS_LAST_CHANGE_STORAGE)
    if lastChange and lastChange > 0 then
        local remaining = (lastChange + OUTFIT_BONUS_CHANGE_COOLDOWN) - os.time()
        if remaining > 0 then
            local minutes = math.ceil(remaining / 60)
            return false, "Aguarde mais " .. minutes .. " minuto(s) pra trocar de novo."
        end
    end

    if lookType == 0 then
        player:setStorageValue(OUTFIT_BONUS_ACTIVE_LOOKTYPE_STORAGE, -1)
        player:setStorageValue(OUTFIT_BONUS_LAST_CHANGE_STORAGE, os.time())
        updateOutfitBonus(player, nil)
        return true
    end

    if not outfitBonuses[lookType] then
        return false, "Essa outfit nao tem bonus configurado."
    end

    if not player:hasOutfit(lookType) then
        return false, "Voce ainda nao desbloqueou essa outfit."
    end

    player:setStorageValue(OUTFIT_BONUS_ACTIVE_LOOKTYPE_STORAGE, lookType)
    player:setStorageValue(OUTFIT_BONUS_LAST_CHANGE_STORAGE, os.time())
    updateOutfitBonus(player, { lookType = lookType, addons = 3 })
    return true
end