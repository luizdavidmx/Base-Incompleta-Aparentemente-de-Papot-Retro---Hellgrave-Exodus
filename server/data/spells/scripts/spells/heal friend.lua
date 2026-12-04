local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_HEALING)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_MAGIC_GREEN)
combat:setParameter(COMBAT_PARAM_DISPEL, CONDITION_PARALYZE)
combat:setParameter(COMBAT_PARAM_AGGRESSIVE, false)

-- Gema "Exura Sio Cura Base" (28945): categoria arma/shield (maos).
local function getGemBonus(player)
    local bonus = 0
    local left = player:getSlotItem(CONST_SLOT_LEFT)
    if left and left:getCustomAttribute("gemEffectKey") == "exura_sio" then
        bonus = bonus + (tonumber(left:getCustomAttribute("gemAttrValue")) or 0)
    end
    local right = player:getSlotItem(CONST_SLOT_RIGHT)
    if right and right:getCustomAttribute("gemEffectKey") == "exura_sio" then
        bonus = bonus + (tonumber(right:getCustomAttribute("gemAttrValue")) or 0)
    end
    return bonus
end

function onGetFormulaValues(player, level, maglevel)
    local base = 210 + getGemBonus(player)
    local variation = 75

    local formula = (3 * maglevel) + (2 * level)

    local min = (formula * (base - variation)) / 100
    local max = (formula * (base + variation)) / 100

    min = math.max(min, 400)
    max = math.min(max, 600)

    -- Outfit "Nature's Chosen" (Druid): +2% na cura do Exura Sio.
    -- getOutfitSpellDamageBonus vem do outfitBonus.lua (funcao global) e retorna
    -- um PERCENTUAL (2 = +2%). Aplicado DEPOIS do teto de 400-600 - ou seja,
    -- o outfit deixa a cura passar do teto normal (é o bônus do item).
    -- Se preferir manter a cura sempre travada em 600 mesmo com o outfit,
    -- me avisa que eu movo essa multiplicação pra antes das duas linhas de math.max/math.min.
    if player and getOutfitSpellDamageBonus then
        local outfitPercent = getOutfitSpellDamageBonus(player, "exura sio")
        if outfitPercent > 0 then
            local multiplier = 1 + (outfitPercent / 100)
            min = min * multiplier
            max = max * multiplier
        end
    end

    return math.floor(min), math.floor(max)
end

combat:setCallback(CALLBACK_PARAM_LEVELMAGICVALUE, "onGetFormulaValues")

function onCastSpell(creature, variant)
    creature:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE) -- Efeito adicional
    return combat:execute(creature, variant)
end