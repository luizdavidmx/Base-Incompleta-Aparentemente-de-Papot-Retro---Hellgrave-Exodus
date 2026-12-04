local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_HOLYDAMAGE)
combat:setParameter(COMBAT_PARAM_EFFECT, 50)
combat:setArea(createCombatArea(AREA_CIRCLE3X3))

-- Gema "Exevo Mas San Base Damage" (28942): categoria boots/legs. Aqui a
-- formula nao tem um "base" separado da escala (e tudo somado direto),
-- entao o bonus entra somado nos mesmos +25/+45 fixos da formula.
local function getGemBonus(player)
    local bonus = 0
    local boots = player:getSlotItem(CONST_SLOT_FEET)
    if boots and boots:getCustomAttribute("gemEffectKey") == "exevo_mas_san" then
        bonus = bonus + (tonumber(boots:getCustomAttribute("gemAttrValue")) or 0)
    end
    local legs = player:getSlotItem(CONST_SLOT_LEGS)
    if legs and legs:getCustomAttribute("gemEffectKey") == "exevo_mas_san" then
        bonus = bonus + (tonumber(legs:getCustomAttribute("gemAttrValue")) or 0)
    end
    return bonus
end

function onGetFormulaValues(player, level, magicLevel)
    local bonus = getGemBonus(player)

    local min = -((level / 5) + (magicLevel * 5) + 25 + bonus)
    local max = -((level / 5) + (magicLevel * 6.2) + 45 + bonus)

    -- Outfit "The Holy Hunter" (Paladin): +2% no dano do Exevo Mas San.
    -- getOutfitSpellDamageBonus vem do outfitBonus.lua (funcao global) e retorna
    -- um PERCENTUAL (2 = +2%). min/max ja vem negativo aqui, entao multiplicar
    -- por (1 + percentual) so aumenta a magnitude do dano.
    if player and getOutfitSpellDamageBonus then
        local outfitPercent = getOutfitSpellDamageBonus(player, "exevo mas san")
        if outfitPercent > 0 then
            local multiplier = 1 + (outfitPercent / 100)
            min = min * multiplier
            max = max * multiplier
        end
    end

    return min, max
end

combat:setCallback(CALLBACK_PARAM_LEVELMAGICVALUE, "onGetFormulaValues")

function onCastSpell(creature, variant)
    return combat:execute(creature, variant)
end