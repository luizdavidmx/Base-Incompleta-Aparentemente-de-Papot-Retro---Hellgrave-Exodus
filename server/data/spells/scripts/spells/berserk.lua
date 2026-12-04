local combat = createCombatObject()
setCombatParam(combat, COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
setCombatParam(combat, COMBAT_PARAM_EFFECT, CONST_ME_HITAREA)

-- Gema "Exori Base Damage" (28939): categoria e boots/legs (nao arma) -
-- soma direto nos valores BASE, antes da escala por magic power.
local function getGemBonus(player)
    local bonus = 0
    local boots = player:getSlotItem(CONST_SLOT_FEET)
    if boots and boots:getCustomAttribute("gemEffectKey") == "exori_base" then
        bonus = bonus + (tonumber(boots:getCustomAttribute("gemAttrValue")) or 0)
    end
    local legs = player:getSlotItem(CONST_SLOT_LEGS)
    if legs and legs:getCustomAttribute("gemEffectKey") == "exori_base" then
        bonus = bonus + (tonumber(legs:getCustomAttribute("gemAttrValue")) or 0)
    end
    return bonus
end

-- Função para calcular os valores de dano
function onGetFormulaValues(cid, level, maglevel)
    local baseMin, baseMax = 100, 183 -- Base de dano do Exori

    local player = Player(cid)
    if player then
        local bonus = getGemBonus(player)
        baseMin = baseMin + bonus
        baseMax = baseMax + bonus
    end

    -- Magic Power = (3 * Magic Level) + (2 * Level)
    local magicPower = (3 * maglevel) + (2 * level)

    -- Aplicação da fórmula de dano
    local min = (magicPower * baseMin) / 100
    local max = (magicPower * baseMax) / 100

    -- Outfit "God's Champion" (Knight): +2% no dano do Exori.
    -- getOutfitSpellDamageBonus vem do outfitBonus.lua (funcao global) e retorna
    -- um PERCENTUAL (2 = +2%), diferente da gema acima que soma valor fixo na base.
    if player and getOutfitSpellDamageBonus then
        local outfitPercent = getOutfitSpellDamageBonus(player, "exori")
        if outfitPercent > 0 then
            local multiplier = 1 + (outfitPercent / 100)
            min = min * multiplier
            max = max * multiplier
        end
    end

    return -math.floor(min), -math.floor(max)
end

setCombatCallback(combat, CALLBACK_PARAM_LEVELMAGICVALUE, "onGetFormulaValues")

local arr = {
    {1, 1, 1},
    {1, 3, 1},
    {1, 1, 1}
}

local area = createCombatArea(arr)
setCombatArea(combat, area)

function onCastSpell(cid, var)
    return doCombat(cid, combat, var)
end