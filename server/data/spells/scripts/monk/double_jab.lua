-- Gema "Exori Pug Base Damage" (28943): categoria boots/legs. Como o dano
-- aqui vem de MonkSpell_getDamage() (sistema proprio do Monk que eu nao
-- tenho visibilidade do calculo interno), o bonus e somado DEPOIS, direto
-- em cima do min/max ja calculados - nao mexe em nada dentro do
-- MonkSpell_getDamage, so soma o flat da gema no resultado final.
local function getGemBonus(player)
    local bonus = 0
    local boots = player:getSlotItem(CONST_SLOT_FEET)
    if boots and boots:getCustomAttribute("gemEffectKey") == "exori_pug" then
        bonus = bonus + (tonumber(boots:getCustomAttribute("gemAttrValue")) or 0)
    end
    local legs = player:getSlotItem(CONST_SLOT_LEGS)
    if legs and legs:getCustomAttribute("gemEffectKey") == "exori_pug" then
        bonus = bonus + (tonumber(legs:getCustomAttribute("gemAttrValue")) or 0)
    end
    return bonus
end

function onCastSpell(creature, variant)
    local player = MonkSpell_isValidPlayer(creature)
    if not player then
        return false
    end

    local target = MonkSpell_getTarget(player, variant)
    if not target then
        player:sendCancelMessage("Voce precisa de um alvo.")
        return false
    end

    local min, max = MonkSpell_getDamage(player, 42, 16, false)

    local bonus = getGemBonus(player)
    if bonus > 0 then
        min = min + bonus
        max = max + bonus
    end

    -- Outfit "Divine Ascendant" (Monk): +2% no dano do Exori Pug.
    -- getOutfitSpellDamageBonus vem do outfitBonus.lua (funcao global) e retorna
    -- um PERCENTUAL (2 = +2%). Aplicado por ultimo, em cima do valor ja com
    -- a gema somada - mesmo padrao usado no exori.lua do Knight.
    if getOutfitSpellDamageBonus then
        local outfitPercent = getOutfitSpellDamageBonus(player, "exori pug")
        if outfitPercent > 0 then
            local multiplier = 1 + (outfitPercent / 100)
            min = min * multiplier
            max = max * multiplier
        end
    end

    MonkSpell_damageTarget(player, target, COMBAT_PHYSICALDAMAGE, min, max, 274)
    target:getPosition():sendMagicEffect(274)
    MonkSystem.onBuilderCast(player, 1)

    return true
end