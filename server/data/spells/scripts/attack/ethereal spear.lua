local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_HITAREA)
combat:setParameter(COMBAT_PARAM_DISTANCEEFFECT, 28)
combat:setParameter(COMBAT_PARAM_BLOCKARMOR, 1)

function onGetFormulaValues(player, attack, factor)
	local skillTotal = 4 * player:getEffectiveSkillLevel(SKILL_DISTANCE)
	local levelTotal = player:getLevel() / 3
	local min = -(((skillTotal + attack / 3500) * 0.35) + levelTotal)
	local max = -(((skillTotal + attack / 3125) * 0.5) + levelTotal + 5)

	-- Outfit "The Holy Hunter" (Paladin): +2% no dano do Exori Con.
	-- getOutfitSpellDamageBonus vem do outfitBonus.lua (funcao global) e retorna
	-- um PERCENTUAL (2 = +2%). min/max ja vem negativo aqui, entao multiplicar
	-- por (1 + percentual) so aumenta a magnitude do dano (fica mais negativo).
	if player and getOutfitSpellDamageBonus then
		local outfitPercent = getOutfitSpellDamageBonus(player, "exori con")
		if outfitPercent > 0 then
			local multiplier = 1 + (outfitPercent / 100)
			min = min * multiplier
			max = max * multiplier
		end
	end

	-- Escala por level:
	-- - Abaixo do level 100: -30% de dano (early game equilibrado).
	-- - A partir do level 100 (inclusive): dano cheio (formula atual) +1% a
	--   cada 10 levels acima de 100. Ex.: level 100-109 = dano cheio (0%),
	--   level 110 = +1%, level 200 = +10%.
	-- min/max sao negativos, entao multiplicar por (1 + %) aumenta a magnitude
	-- do dano quando % > 0, e reduz quando % < 0 (o nerf).
	local level = player:getLevel()
	local levelMultiplier

	if level < 100 then
		levelMultiplier = 0.70 -- nerf de 30%
	else
		local bonusSteps = math.floor((level - 100) / 10)
		levelMultiplier = 1 + (bonusSteps * 0.01)
	end

	min = min * levelMultiplier
	max = max * levelMultiplier

	return min, max
end

combat:setCallback(CALLBACK_PARAM_SKILLVALUE, "onGetFormulaValues")

local function hasDistanceWeaponEquipped(player)
	local slots = {CONST_SLOT_LEFT, CONST_SLOT_RIGHT}

	for _, slot in ipairs(slots) do
		local item = player:getSlotItem(slot)
		if item then
			local weaponType = ItemType(item:getId()):getWeaponType()

			if weaponType == WEAPON_DISTANCE then
				return true
			end
		end
	end

	return false
end

function onCastSpell(creature, var)
	local player = Player(creature)
	if not player then
		return false
	end

	if not hasDistanceWeaponEquipped(player) then
		player:sendCancelMessage("You need a distance weapon equipped to use this spell.")
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
		return false
	end

	return combat:execute(creature, var)
end