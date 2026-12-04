local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_EXPLOSIONHIT)
combat:setArea(createCombatArea(AREA_BEAM5, AREADIAGONAL_BEAM5))

function onGetFormulaValues(player, level, maglevel)
    local base = 46
    local variation = 40 -- Agora o dano varia entre 40 e 80 corretamente
    local formula = (3 * maglevel) + (2 * level)

    -- Ajustando o dano mínimo
    local min = (formula * (base - variation)) / 100
    local max = (formula * (base + variation)) / 100

    -- Garantindo que o dano mínimo não fique muito alto
    if min < 120 then min = 120 end  

    return -math.floor(min), -math.floor(max)
end

combat:setCallback(CALLBACK_PARAM_LEVELMAGICVALUE, "onGetFormulaValues")

function onCastSpell(creature, variant)
	return combat:execute(creature, variant)
end