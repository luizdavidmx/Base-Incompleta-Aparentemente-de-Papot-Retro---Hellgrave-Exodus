local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_HEALING)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_MAGIC_BLUE)
combat:setParameter(COMBAT_PARAM_DISPEL, CONDITION_PARALYZE)
combat:setParameter(COMBAT_PARAM_AGGRESSIVE, false)

-- Gema "Exura Gran Cura Base" (28944): categoria arma/shield (maos).
local function getGemBonus(player)
    local bonus = 0
    local left = player:getSlotItem(CONST_SLOT_LEFT)
    if left and left:getCustomAttribute("gemEffectKey") == "exura_gran" then
        bonus = bonus + (tonumber(left:getCustomAttribute("gemAttrValue")) or 0)
    end
    local right = player:getSlotItem(CONST_SLOT_RIGHT)
    if right and right:getCustomAttribute("gemEffectKey") == "exura_gran" then
        bonus = bonus + (tonumber(right:getCustomAttribute("gemAttrValue")) or 0)
    end
    return bonus
end

function onGetFormulaValues(player, level, maglevel)
    local base = 40 + getGemBonus(player)
    local variation = 20

    local magicPower = (3 * maglevel) + (2 * level)

    local min = (magicPower * (base - variation)) / 100
    local max = (magicPower * (base + variation)) / 100

    -- Ajuste para manter entre 115 e 200
    min = math.max(min, 110)
    max = math.min(max, 280)

    return math.floor(min), math.floor(max)
end

combat:setCallback(CALLBACK_PARAM_LEVELMAGICVALUE, "onGetFormulaValues")

function onCastSpell(creature, variant)
    return combat:execute(creature, variant)
end