local t = 60 * 1000 -- Duração do efeito em milissegundos (1 minuto)
local v = 50 -- Porcentagem de dano a resistir

local combat = Combat()
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_MAGIC_GREEN)
combat:setParameter(COMBAT_PARAM_AGGRESSIVE, 0)

-- Configuração da condição de resistência
local resist = Condition(CONDITION_ATTRIBUTES)
resist:setParameter(CONDITION_PARAM_BUFF_SPELL, 1)
resist:setParameter(CONDITION_PARAM_SUBID, 105) -- SubID único para evitar conflitos
resist:setParameter(CONDITION_PARAM_TICKS, t) -- Duração da condição em milissegundos

function onCastSpell(creature, var)
    if not creature:isPlayer() then
        creature:sendCancelMessage("This spell can only be cast by players.")
        return false
    end

    -- Define o valor de resistência no armazenamento do jogador
    creature:setStorageValue(5, v)

    -- Aplica a condição de resistência no jogador
    creature:addCondition(resist)

    -- Executa o efeito visual e confirma o lançamento
    return combat:execute(creature, var)
end
