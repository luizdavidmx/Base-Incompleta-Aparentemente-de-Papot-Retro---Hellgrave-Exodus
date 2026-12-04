local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_ICEDAMAGE)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_ICEAREA)
combat:setArea(createCombatArea(AREA_SQUAREWAVE5))

function onGetFormulaValues(player, level, maglevel)
    local baseMin, baseMax = 70, 140

    -- Outfit "Nature's Chosen" (Druid): +2 de dano BASE no Frigo Hur.
    -- getOutfitSpellBaseDamageBonus vem do outfitBonus.lua (funcao global) e
    -- retorna um valor FIXO, somado direto na base antes da escala por magic
    -- power (nao e percentual). Essa magia nao tem gema propria ainda, entao
    -- o unico bonus de base aqui e o do outfit.
    if player and getOutfitSpellBaseDamageBonus then
        local outfitBonus = getOutfitSpellBaseDamageBonus(player, "frigo hur")
        baseMin = baseMin + outfitBonus
        baseMax = baseMax + outfitBonus
    end

    local magicPower = (3 * maglevel) + (2 * level)

    if magicPower < 100 then
        return -baseMin, -baseMax
    end

    local min = (baseMin * magicPower) / 100
    local max = (baseMax * magicPower) / 100

    return -math.floor(min), -math.floor(max)
end

combat:setCallback(CALLBACK_PARAM_LEVELMAGICVALUE, "onGetFormulaValues")

function isPathBlocked(player)
	local direction = player:getDirection()
	local pos = player:getPosition()
	local nextPos = Position(pos)

	if direction == NORTH then
		nextPos.y = nextPos.y - 1
	elseif direction == SOUTH then
		nextPos.y = nextPos.y + 1
	elseif direction == EAST then
		nextPos.x = nextPos.x + 1
	elseif direction == WEST then
		nextPos.x = nextPos.x - 1
	end

	local tile = Tile(nextPos)
	if tile then
		if not tile:isWalkable() then
			return true
		end

		local items = tile:getItems()
		if items then
			for i = 1, #items do
				local item = items[i]
				if item and (item:getId() == 1497 or item:getId() == 1499) then
					return true
				end
			end
		end
	end
	
	return false
end

function onCastSpell(creature, variant)
	local player = Player(creature)
	if not player then
		return false
	end

	if isPathBlocked(player) then
		player:sendCancelMessage("You cannot cast this spell here.")
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
		return false
	end

	return combat:execute(creature, variant)
end