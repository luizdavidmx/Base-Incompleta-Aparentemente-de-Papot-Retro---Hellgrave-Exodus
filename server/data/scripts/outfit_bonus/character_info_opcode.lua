-- =========================================================
-- character_info_opcode.lua
--
-- Alimenta a janela de Character Info (client: game_character_info).
-- Segue o MESMO padrao do char_bazar_opcode.lua / pix_market_opcode.lua
-- ja usados no projeto: CreatureEvent com onExtendedOpcode, json.encode/
-- decode, roteamento por packet.action.
--
-- ADAPTAR:
-- 1) CHAR_INFO_OPCODE = 138 - confirma que esse numero esta livre no seu
--    client (Pix Market e Char Bazar ja usam 137 juntos).
-- 2) COMBAT_ABSORB_INDEX abaixo assume a ordem PADRAO do
--    combatTypeToIndex() do TFS (a mesma ordem em que o item.cpp de
--    voces chama getTooltipCombats para cada elemento). Se algum dia
--    alguem alterou essa funcao no tools.cpp, esses indices ficam
--    errados SEM dar erro nenhum (so mostra resistencia errada) -
--    vale a pena conferir uma vez com um teste manual (bota um item com
--    resistencia de fogo no personagem e ve se o numero bate).
-- =========================================================

local CHAR_INFO_OPCODE = 220 -- confirmado livre com o teste isolado
local MODULE_NAME = "CharacterInfoOpcode"

-- combatTypeToIndex do TFS, 0-indexed - CONFIRMADO direto no player.cpp
-- de voces (o calculo de dano de verdade faz
-- "item->getAttributeValue(TOOLTIP_ATTRIBUTE_RESISTANCES, combatTypeToIndex(combatType))",
-- ou seja, o "type" certo pra essa consulta e o INDICE, nao o valor cru
-- do CombatType_t). Indice 4 e 7 nao existem (undefined/healing, nunca
-- aparecem em tooltip). Usado em dois lugares: como indice de
-- getItemAttributeValue (0-indexed, direto) e +1 pra ler o array Lua
-- de abilities.absorbPercent (que e 1-indexed).
local COMBAT_TO_INDEX = {
    [COMBAT_PHYSICALDAMAGE] = 0,
    [COMBAT_ENERGYDAMAGE]   = 1,
    [COMBAT_EARTHDAMAGE]    = 2,
    [COMBAT_FIREDAMAGE]     = 3,
    [COMBAT_LIFEDRAIN]      = 5,
    [COMBAT_MANADRAIN]      = 6,
    [COMBAT_DROWNDAMAGE]    = 8,
    [COMBAT_ICEDAMAGE]      = 9,
    [COMBAT_HOLYDAMAGE]     = 10,
    [COMBAT_DEATHDAMAGE]    = 11,
}

-- Elementos mostrados no card de Defesas.
local RESIST_ELEMENTS = {
    { key = "physical",  name = "Fisico",        combat = COMBAT_PHYSICALDAMAGE },
    { key = "energy",    name = "Energia",       combat = COMBAT_ENERGYDAMAGE },
    { key = "earth",     name = "Terra",         combat = COMBAT_EARTHDAMAGE },
    { key = "fire",      name = "Fogo",          combat = COMBAT_FIREDAMAGE },
    { key = "ice",       name = "Gelo",          combat = COMBAT_ICEDAMAGE },
    { key = "holy",      name = "Sagrado",       combat = COMBAT_HOLYDAMAGE },
    { key = "death",     name = "Morte",         combat = COMBAT_DEATHDAMAGE },
    { key = "drown",     name = "Afogamento",    combat = COMBAT_DROWNDAMAGE },
    { key = "lifedrain", name = "Dreno de Vida", combat = COMBAT_LIFEDRAIN },
    { key = "manadrain", name = "Dreno de Mana", combat = COMBAT_MANADRAIN },
}

-- Elementos de dano extra cobertos pelo outfitBonus.lua (DAMAGE_BONUSES
-- so alimenta Physical/Fire/Ice/Death - ver comentario no proprio arquivo).
local DAMAGE_ELEMENTS = {
    { key = "physical", name = "Fisico", combat = COMBAT_PHYSICALDAMAGE },
    { key = "fire",     name = "Fogo",   combat = COMBAT_FIREDAMAGE },
    { key = "ice",      name = "Gelo",   combat = COMBAT_ICEDAMAGE },
    { key = "death",    name = "Morte",  combat = COMBAT_DEATHDAMAGE },
}

-- Elemento -> id de TOOLTIP_ATTRIBUTE_X_ATTACK direto (confirmado via
-- dump real de item: a raridade grava esse id final, sem calculo
-- nenhum - NAO da pra derivar por aritmetica a partir de
-- COMBAT_FIREDAMAGE etc, porque CombatType_t aqui e bitmask
-- (1,2,4,8,...2048), nao sequencial. Fisico nao tem id de ATTACK
-- elemental proprio no catalogo, entao fica de fora (so pega a parte
-- do outfit em DAMAGE_ELEMENTS).
local DAMAGE_ELEMENT_TOOLTIP_ID = {
    fire = TOOLTIP_ATTRIBUTE_FIRE_ATTACK,
    ice = TOOLTIP_ATTRIBUTE_ICE_ATTACK,
    death = TOOLTIP_ATTRIBUTE_DEATH_ATTACK,
}

local SKILL_LIST = {
    { key = "sword",     name = "Sword Fighting",    skill = SKILL_SWORD },
    { key = "club",      name = "Club Fighting",     skill = SKILL_CLUB },
    { key = "axe",       name = "Axe Fighting",      skill = SKILL_AXE },
    { key = "distance",  name = "Distance Fighting", skill = SKILL_DISTANCE },
    { key = "shielding", name = "Shielding",         skill = SKILL_SHIELD },
    { key = "fishing",   name = "Fishing",           skill = SKILL_FISHING },
    { key = "fist",      name = "Fist Fighting",     skill = SKILL_FIST },
}

-- So CHANCE (amount e sempre 100%, nao vale mostrar).
local SPECIAL_SKILLS = {
    { key = "criticalChance",  name = "Critical Hit Chance", skill = SPECIALSKILL_CRITICALHITCHANCE },
    { key = "lifeLeechChance", name = "Life Leech Chance",   skill = SPECIALSKILL_LIFELEECHCHANCE },
    { key = "manaLeechChance", name = "Mana Leech Chance",   skill = SPECIALSKILL_MANALEECHCHANCE },
}

-- =========================================================
-- Helpers de leitura
-- =========================================================

-- Resistencia NATIVA do items.xml (nao raridade, nao outfit), somada
-- entre todos os slots equipados.
local function getNativeAbsorb(player, combat)
    local index = COMBAT_TO_INDEX[combat]
    if not index then
        return 0
    end

    local total = 0
    for slot = CONST_SLOT_HEAD, CONST_SLOT_AMMO do
        local item = player:getSlotItem(slot)
        if item then
            local ok, abilities = pcall(function()
                return ItemType(item:getId()):getAbilities()
            end)
            if ok and abilities and abilities.absorbPercent then
                -- +1: o indice do combatTypeToIndex e 0-based, o array
                -- Lua vindo de getAbilities() e 1-based.
                total = total + (abilities.absorbPercent[index + 1] or 0)
            end
        end
    end

    return total
end

-- =========================================================
-- Monta os 3 blocos de dados (offensive / defensive / skills), sempre
-- SO com o que for EXTRA (item nativo + raridade + outfit + buff),
-- nunca a base do personagem.
-- =========================================================

local function buildOffensive(player)
    local data = { specialSkills = {}, elementalDamageBonus = {} }

    -- Sempre mostra, mesmo 0 - o player quer ver que existe, so ta zerado.
    for _, s in ipairs(SPECIAL_SKILLS) do
        data.specialSkills[s.key] = player:getSpecialSkill(s.skill) or 0
    end

    -- Dano elemental NATIVO da weapon equipada (definido direto no
    -- items.xml da arma - so informativo, nao e "extra", por isso
    -- continua condicional: so aparece se a arma tiver elemento).
    local weapon = player:getSlotItem(CONST_SLOT_RIGHT) or player:getSlotItem(CONST_SLOT_LEFT)
    if weapon then
        local itemType = ItemType(weapon:getId())
        local element = itemType:getElementType()
        local amount = itemType:getElementDamage()
        if element and element ~= COMBAT_NONE and amount and amount > 0 then
            data.weaponElement = { combat = element, amount = amount }
        end
    end

    -- Bonus EXTRA de dano elemental: raridade rolada na arma + outfit
    -- ativo. Sempre mostra os 4 elementos, mesmo 0.
    for _, el in ipairs(DAMAGE_ELEMENTS) do
        local outfitPart = player:getElementDamageBonus(el.combat) or 0

        local rarityPart = 0
        local tooltipId = DAMAGE_ELEMENT_TOOLTIP_ID[el.key]
        if tooltipId then
            rarityPart = player:getItemAttributeValue(tooltipId, -1) or 0
        end

        data.elementalDamageBonus[el.key] = outfitPart + rarityPart
    end

    -- Bonus de dano BASE por magia especifica (das outfits Deus/Ascendente
    -- - ver spellBaseDamageBonus no outfitBonus.lua). So existe se a
    -- outfit ativa tiver esse campo configurado.
    local activeLookType = OutfitBonusSystem.getActiveLookType(player)
    local activeBonus = activeLookType > 0 and OutfitBonusSystem.config[activeLookType]
    if activeBonus and activeBonus.spellBaseDamageBonus then
        data.spellBonuses = activeBonus.spellBaseDamageBonus
    end

    return data
end

local function buildDefensive(player)
    local data = {}

    -- Sempre mostra todos os elementos, mesmo 0.
    for _, el in ipairs(RESIST_ELEMENTS) do
        local nativePart = getNativeAbsorb(player, el.combat)
        -- FIX (de novo, e dessa vez confirmado com dado real do item):
        -- o "type" certo aqui e o valor CRU do CombatType_t (ex: 1024
        -- pra Holy), nao um indice 0-11. Vi isso direto no
        -- item:getRarityAttribute() de um item com resistencia sagrada
        -- de raridade - o campo "types" guardava {1024}, nao {10}.
        local rarityPart = player:getItemAttributeValue(TOOLTIP_ATTRIBUTE_RESISTANCES, el.combat) or 0
        local outfitPart = player:getElementProtectionBonus(el.combat) or 0

        data[el.key] = nativePart + rarityPart + outfitPart
    end

    -- Regen extra de vida/mana - hoje so vem da outfit ativa (o sistema
    -- de outfit bonus e a unica fonte de regen bonus que existe). Sempre
    -- mostra, mesmo 0.
    local activeLookType = OutfitBonusSystem.getActiveLookType(player)
    local activeBonus = activeLookType > 0 and OutfitBonusSystem.config[activeLookType]
    data.healthRegen = (activeBonus and activeBonus.healthRegen) or 0
    data.manaRegen = (activeBonus and activeBonus.manaRegen) or 0

    return data
end

local function buildSkills(player)
    local data = { skills = {} }

    -- Sempre mostra tudo, mesmo 0.
    for _, s in ipairs(SKILL_LIST) do
        local base = player:getSkillLevel(s.skill)
        local effective = player:getEffectiveSkillLevel(s.skill)
        data.skills[s.key] = effective - base
    end

    data.magicLevel = player:getMagicLevel() - player:getBaseMagicLevel()
    data.maxHealth = player:getMaxHealth() - player:getBaseMaxHealth()
    data.maxMana = player:getMaxMana() - player:getBaseMaxMana()

    return data
end

local function serializeOutfit(outfit)
    if not outfit then
        return nil
    end
    return {
        looktype = outfit.lookType,
        lookhead = outfit.lookHead,
        lookbody = outfit.lookBody,
        looklegs = outfit.lookLegs,
        lookfeet = outfit.lookFeet,
        lookaddons = outfit.lookAddons,
    }
end

-- Serializa a tabela de bonus (outfitBonus.lua) pro formato que o
-- client precisa pra montar o card "atributos dessa outfit" sem round
-- trip a cada clique no seletor.
local function serializeBonus(bonus)
    if not bonus then
        return nil
    end

    return {
        name = bonus.name,
        criticalChance = bonus.criticalChance,
        allSkills = bonus.allSkills,
        sword = bonus.sword,
        club = bonus.club,
        axe = bonus.axe,
        distance = bonus.distance,
        shielding = bonus.shielding,
        fishing = bonus.fishing,
        fist = bonus.fist,
        magicLevel = bonus.magicLevel,
        magicLevelMageOnly = bonus.magicLevelMageOnly,
        healthRegen = bonus.healthRegen,
        manaRegen = bonus.manaRegen,
        speed = bonus.speed,
        damagePhysical = bonus.damagePhysical,
        damageFire = bonus.damageFire,
        damageIce = bonus.damageIce,
        damageDeath = bonus.damageDeath,
        protectPhysical = bonus.protectPhysical,
        protectIce = bonus.protectIce,
        protectFire = bonus.protectFire,
        protectEarth = bonus.protectEarth,
        protectDeath = bonus.protectDeath,
        lifeLeech = bonus.lifeLeech,
        manaLeech = bonus.manaLeech,
        spellBaseDamageBonus = bonus.spellBaseDamageBonus,
    }
end

local function buildOutfitSelector(player)
    local all = OutfitBonusSystem.getAllBonusOutfits(player)
    local list = {}

    for _, entry in ipairs(all) do
        list[#list + 1] = {
            lookType = entry.lookType,
            name = entry.name,
            owned = entry.owned,
            bonus = serializeBonus(entry.bonus),
        }
    end

    -- Ordena por nome - fica mais facil de navegar com todas as outfits
    -- do jogo listadas (nao so as que o player tem).
    table.sort(list, function(a, b) return (a.name or "") < (b.name or "") end)

    return {
        activeLookType = OutfitBonusSystem.getActiveLookType(player),
        outfits = list,
    }
end

local function buildSnapshot(player)
    return {
        name = player:getName(),
        currentOutfit = serializeOutfit(player:getOutfit()),
        offensive = buildOffensive(player),
        defensive = buildDefensive(player),
        skills = buildSkills(player),
        outfitSelector = buildOutfitSelector(player),
    }
end

-- =========================================================
-- Opcode
-- =========================================================

local function sendPacket(player, action, data)
    player:sendExtendedOpcode(CHAR_INFO_OPCODE, json.encode({ action = action, data = data or {} }))
end

local extendedOpcodeEvent = CreatureEvent(MODULE_NAME)
function extendedOpcodeEvent.onExtendedOpcode(player, opcode, buffer)
    if opcode ~= CHAR_INFO_OPCODE then
        return
    end

    local ok, packet = pcall(json.decode, buffer)
    if not ok or not packet or not packet.action then
        return
    end

    local action = packet.action
    local data = packet.data or {}

    if action == "charInfoGet" then
        sendPacket(player, "charInfoData", buildSnapshot(player))

    elseif action == "charInfoSaveOutfitBonus" then
        local success, err = OutfitBonusSystem.setActive(player, tonumber(data.lookType) or 0)
        if success then
            -- Manda o snapshot inteiro de novo - assim os cards de
            -- ataque/defesa/skills ja atualizam sozinhos com o novo bonus.
            sendPacket(player, "charInfoSaveResult", { success = true })
            sendPacket(player, "charInfoData", buildSnapshot(player))
        else
            sendPacket(player, "charInfoSaveResult", { success = false, message = err })
        end
    end
end
extendedOpcodeEvent:register()

local loginEvent = CreatureEvent(MODULE_NAME .. "_login")
function loginEvent.onLogin(player)
    player:registerEvent(MODULE_NAME)
    return true
end
loginEvent:register()