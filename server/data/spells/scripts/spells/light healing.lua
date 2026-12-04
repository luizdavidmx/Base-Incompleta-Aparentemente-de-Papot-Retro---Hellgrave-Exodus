local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_HEALING)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_MAGIC_BLUE)
combat:setParameter(COMBAT_PARAM_DISPEL, CONDITION_PARALYZE)
combat:setParameter(COMBAT_PARAM_AGGRESSIVE, false)

-- Gema "Exura Cura Base" (28946): categoria arma/shield (maos). Essa
-- formula e por faixa de level (nao tem uma constante "base" unica pra
-- somar dentro dela), entao o bonus e somado flat no min/max ja calculado,
-- no final.
local function getGemBonus(player)
    local bonus = 0
    local left = player:getSlotItem(CONST_SLOT_LEFT)
    if left and left:getCustomAttribute("gemEffectKey") == "exura" then
        bonus = bonus + (tonumber(left:getCustomAttribute("gemAttrValue")) or 0)
    end
    local right = player:getSlotItem(CONST_SLOT_RIGHT)
    if right and right:getCustomAttribute("gemEffectKey") == "exura" then
        bonus = bonus + (tonumber(right:getCustomAttribute("gemAttrValue")) or 0)
    end
    return bonus
end

function onGetFormulaValues(player, level, maglevel)
    local min, max

    if level <= 40 then
        min, max = 10, 25
    elseif level <= 50 then
        min, max = 13, 32
    elseif level <= 100 then
        min, max = 20, 60
    else
        -- Fórmula ajustada para level 100+ com base nos valores dados
        min = 20 + ((level - 100) * 0.5) -- Crescimento controlado
        max = 60 + ((level - 100) * 1.5) -- Crescimento controlado
    end

    -- Aplicando o efeito do Magic Level
    min = min + (maglevel * 0.27)
    max = max + (maglevel * 0.87)

    local bonus = getGemBonus(player)
    min = min + bonus
    max = max + bonus

    return math.floor(min), math.floor(max)
end

combat:setCallback(CALLBACK_PARAM_LEVELMAGICVALUE, "onGetFormulaValues")

function onCastSpell(creature, variant)
    return combat:execute(creature, variant)
end