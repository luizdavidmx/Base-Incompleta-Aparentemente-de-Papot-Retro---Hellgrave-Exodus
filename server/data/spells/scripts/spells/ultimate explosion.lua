local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
combat:setParameter(COMBAT_PARAM_BLOCKARMOR, 1)
combat:setParameter(COMBAT_PARAM_BLOCKSHIELD, 1)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_EXPLOSIONAREA)
combat:setArea(createCombatArea(AREA_CIRCLE5X5))

function countNearbyPlayers(creature)
	local spectators = Game.getSpectators(creature:getPosition(), false, true, 5, 5, 5, 5) -- área de visão: 5x5
	local count = 0
	for _, spectator in ipairs(spectators) do
		if spectator:isPlayer() then
			count = count + 1
		end
	end
	return count
end

function onGetFormulaValues(player, level, maglevel)
	local playersAround = countNearbyPlayers(player)
	
	local base = playersAround >= 5 and 200 or 253
	local variation = 40

	local formula = 3 * maglevel + (2 * level)

	local min = -((formula * (base - variation)) / 100)
	local max = -((formula * (base + variation)) / 100)

	-- Outfit "The Arcane God" (Sorcerer): +2% no dano do Exevo Gran Mas Vis.
	-- getOutfitSpellDamageBonus vem do outfitBonus.lua (funcao global) e retorna
	-- um PERCENTUAL (2 = +2%). min/max ja vem negativo aqui, entao multiplicar
	-- por (1 + percentual) so aumenta a magnitude do dano.
	if player and getOutfitSpellDamageBonus then
		local outfitPercent = getOutfitSpellDamageBonus(player, "exevo gran mas vis")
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