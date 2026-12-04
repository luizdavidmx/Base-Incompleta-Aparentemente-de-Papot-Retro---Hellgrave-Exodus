local traps = {
	[1510] = { -- strange slits
		transformTo = 1511,
		damage = 60 -- Dano base
	},
	[1513] = { -- spikes
		damage = 60
	},
	[2579] = { -- trap (comprável)
		transformTo = 2578,
		damage = 30,
		onlyMonsters = true, -- Apenas monstros tomam dano
		reduceArmor = true, -- Ativa a redução de armor
		reusable = true -- Pode ser reutilizado
	},
	[4208] = { -- jungle maw
		transformTo = 4209,
		damage = 30,
		type = COMBAT_EARTHDAMAGE
	},
	[25331] = { -- lava (walkable)
		damage = 500,
		type = COMBAT_FIREDAMAGE
	},
	[32654] = { -- Pequans Trap (exemplo)
		transformTo = 32655,
		damage = 80,
		onlyMonsters = true, -- Apenas monstros tomam dano
		reduceArmor = true -- Ativa a redução de armor
	}
}

function onStepIn(creature, item, position, fromPosition)
	if not creature then
		return true
	end

	local tile = Tile(position)
	if not tile then
		return true
	end

	for _, tileItem in ipairs(tile:getItems() or {}) do
		local trap = traps[tileItem:getId()]
		if trap then
			if tileItem:getId() == 2579 and trap.transformTo then
				tileItem:transform(trap.transformTo)
				position:sendMagicEffect(CONST_ME_POFF)

				if not creature:isMonster() then
					return true
				end
			end

			if trap.onlyMonsters and not creature:isMonster() then
				return true
			end

			local baseDamage = trap.damage
			local minDamage = math.floor(baseDamage * 0.5)
			local maxDamage = math.floor(baseDamage * 1.1)
			local finalDamage = math.random(minDamage, maxDamage)

			if trap.reduceArmor and creature:isMonster() then
				local monsterType = MonsterType(creature:getName())
				if monsterType then
					local monsterArmor = monsterType:armor() or 0
					local armorReduction = math.floor(monsterArmor / 2)
					finalDamage = math.max(0, finalDamage - armorReduction)
				end
			end

			doTargetCombat(0, creature, trap.type or COMBAT_PHYSICALDAMAGE, -finalDamage, -finalDamage, CONST_ME_NONE, true, false, false)

			if trap.transformTo then
				tileItem:transform(trap.transformTo)
				position:sendMagicEffect(CONST_ME_POFF)
			end

			break
		end
	end
	
	return true
end

function onStepOut(creature, item, position, fromPosition)
	local trap = traps[item.itemid]
	if trap and trap.reusable then
		return true
	end
	
	item:transform(item.itemid - 1)
	return true
end

function onRemoveItem(item, tile, position)
	local trap = traps[item.itemid + 1]
	if trap and trap.reusable then
		item:transform(item.itemid - 1)
		item:getPosition():sendMagicEffect(CONST_ME_POFF)
	end
	return true
end
