local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_HITAREA)
combat:setParameter(COMBAT_PARAM_BLOCKARMOR, true)
combat:setParameter(COMBAT_PARAM_USECHARGES, true)

function onGetFormulaValues(player, skill, attack, factor)
	local min = (player:getLevel() / 5) + (skill * attack * 0.01) + 1
	local max = (player:getLevel() / 5) + (skill * attack * 0.03) + 6

	-- Outfit "God's Champion" (Knight): +2% no dano do Exori Hur.
	-- getOutfitSpellDamageBonus vem do outfitBonus.lua (funcao global) e retorna
	-- um PERCENTUAL (2 = +2%).
	if player and getOutfitSpellDamageBonus then
		local outfitPercent = getOutfitSpellDamageBonus(player, "exori hur")
		if outfitPercent > 0 then
			local multiplier = 1 + (outfitPercent / 100)
			min = min * multiplier
			max = max * multiplier
		end
	end

	-- Escala por level:
	-- - Abaixo do level 50: +20% de dano em cima da formula atual.
	-- - A partir do level 50 (inclusive): mantem o +20% base e escala mais
	--   +1% a cada 15 levels acima de 50, em cima desse valor ja buffado.
	--   Ex.: level 50-64 = +20% (0 passos extra), level 65 = +21%,
	--   level 200 (150 levels acima de 50 = 10 passos) = +32% no total
	--   (1.20 de base * 1.10 da escala).
	local level = player:getLevel()
	local levelMultiplier

	if level < 50 then
		levelMultiplier = 1.20 -- buff de 20%
	else
		local bonusSteps = math.floor((level - 50) / 15)
		levelMultiplier = 1.20 * (1 + (bonusSteps * 0.01))
	end

	min = min * levelMultiplier
	max = max * levelMultiplier

	return -min, -max
end

combat:setCallback(CALLBACK_PARAM_SKILLVALUE, "onGetFormulaValues")

local function getWeaponDistanceEffect(player)
	local slots = {CONST_SLOT_LEFT, CONST_SLOT_RIGHT}

	for _, slot in ipairs(slots) do
		local item = player:getSlotItem(slot)
		if item then
			local weaponType = ItemType(item:getId()):getWeaponType()

			if weaponType == WEAPON_AXE then
				return 26
			elseif weaponType == WEAPON_CLUB then
				return 27
			elseif weaponType == WEAPON_SWORD then
				return 25
			end
		end
	end

	return nil
end

function onCastSpell(creature, variant)
	local player = Player(creature)
	if not player then
		return false
	end

	local distanceEffect = getWeaponDistanceEffect(player)
	if not distanceEffect then
		player:sendCancelMessage("You need a weapon equipped to use this spell.")
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
		return false
	end

	combat:setParameter(COMBAT_PARAM_DISTANCEEFFECT, distanceEffect)
	return combat:execute(creature, variant)
end