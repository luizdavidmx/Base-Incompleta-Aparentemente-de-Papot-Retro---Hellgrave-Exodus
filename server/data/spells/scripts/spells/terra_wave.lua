local combat = Combat()
combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_EARTHDAMAGE)
combat:setParameter(COMBAT_PARAM_EFFECT, CONST_ME_SMALLPLANTS)
combat:setArea(createCombatArea(AREA_SQUAREWAVE5))

-- Gema "Exevo Terra Hur Base Damage" (28941): categoria boots/legs.
local function getGemBonus(player)
    local bonus = 0
    local boots = player:getSlotItem(CONST_SLOT_FEET)
    if boots and boots:getCustomAttribute("gemEffectKey") == "exevo_terra_hur" then
        bonus = bonus + (tonumber(boots:getCustomAttribute("gemAttrValue")) or 0)
    end
    local legs = player:getSlotItem(CONST_SLOT_LEGS)
    if legs and legs:getCustomAttribute("gemEffectKey") == "exevo_terra_hur" then
        bonus = bonus + (tonumber(legs:getCustomAttribute("gemAttrValue")) or 0)
    end
    return bonus
end

function onGetFormulaValues(player, level, maglevel)
    local baseMin, baseMax = 70, 140

    local bonus = getGemBonus(player)
    baseMin = baseMin + bonus
    baseMax = baseMax + bonus

    local magicPower = (3 * maglevel) + (2 * level)

    local min, max
    if magicPower < 100 then
        min, max = baseMin, baseMax
    else
        min = (baseMin * magicPower) / 100
        max = (baseMax * magicPower) / 100
    end

    -- Outfit "Nature's Chosen" (Druid): +2% no dano do Terra Hur.
    -- getOutfitSpellDamageBonus vem do outfitBonus.lua (funcao global) e retorna
    -- um PERCENTUAL (2 = +2%). Aplicado nos dois ramos (magicPower < 100 e o
    -- normal), pra nao perder o bonus em level baixo.
    if player and getOutfitSpellDamageBonus then
        local outfitPercent = getOutfitSpellDamageBonus(player, "terra hur")
        if outfitPercent > 0 then
            local multiplier = 1 + (outfitPercent / 100)
            min = min * multiplier
            max = max * multiplier
        end
    end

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