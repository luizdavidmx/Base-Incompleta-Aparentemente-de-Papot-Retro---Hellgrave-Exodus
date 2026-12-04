local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_HEALING) -- Cura, não dano
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_MAGIC_BLUE) -- Efeito de cura azul
combat:setParameter(COMBAT_PARAM_DISPEL, CONDITION_PARALYZE) -- Remove paralisia
combat:setParameter(COMBAT_PARAM_AGGRESSIVE, false) -- Não é ofensiva

function onGetFormulaValues(player, level, maglevel)
    local base = 40 -- Base correta para IH Rune
    local variation = 60 -- Ajustado para manter o range 40-100 corretamente

    local magicPower = (3 * maglevel) + (2 * level)

    local min = (magicPower * (base - variation)) / 100
    local max = (magicPower * (base + variation)) / 100

    -- Garantindo que a cura não fique muito baixa ou muito alta
    min = math.max(min, 115) -- Cura mínima de 115
    max = math.min(max, 428) -- Cura máxima de 428 (calculado antes)

    return math.floor(min), math.floor(max)
end

combat:setCallback(CALLBACK_PARAM_LEVELMAGICVALUE, "onGetFormulaValues")

function onCastSpell(creature, variant)
    return combat:execute(creature, variant)
end
