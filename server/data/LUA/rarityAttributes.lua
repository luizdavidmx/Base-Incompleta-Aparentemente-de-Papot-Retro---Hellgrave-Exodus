RARITY_CHANCE = {
	ondrop = 1,

	-- Divine nao entra aqui de proposito: ninguem "dropa" Divine, so se chega
	-- nela evoluindo um item Legendary na forja (Legendary -> Divine).
	fromMonster = {
		{ id = ITEM_RARITY_RARE, chance = 90 },
		{ id = ITEM_RARITY_EPIC, chance = 9 },
		{ id = ITEM_RARITY_LEGENDARY, chance = 1 }
	},

	fromQuest = {
		{ id = ITEM_RARITY_RARE, chance = 25 },
		{ id = ITEM_RARITY_EPIC, chance = 15 },
		{ id = ITEM_RARITY_LEGENDARY, chance = 5 }
	}
}

-- Lista de elementos usada nos resists (fisico incluido) - repetida em varias
-- categorias, deixei junto pra facilitar reuso/edicao
local ALL_RESISTANCES = {
	COMBAT_PHYSICALDAMAGE,
	COMBAT_ENERGYDAMAGE,
	COMBAT_EARTHDAMAGE,
	COMBAT_FIREDAMAGE,
	COMBAT_ICEDAMAGE,
	COMBAT_HOLYDAMAGE,
	COMBAT_DEATHDAMAGE
}

-- Dano Elemental: % de dano EXTRA somado em cima de cada hit (nao e valor
-- fixo, e proporcional ao dano do golpe - um hit de 100 com 12% vira 112).
-- Existe em TODAS as raridades pra attack/distance (nunca em wand - wand ja
-- da dano elemental por natureza). So UM elemento por vez (randomPick),
-- nunca dois juntos (nunca Fire + Ice na mesma arma). No reroll, o jogador
-- pode trocar pra outro elemento, mas continua sendo so 1 por vez.
local ELEMENTAL_ATTACKS = {
	TOOLTIP_ATTRIBUTE_FIRE_ATTACK,
	TOOLTIP_ATTRIBUTE_ENERGY_ATTACK,
	TOOLTIP_ATTRIBUTE_ICE_ATTACK,
	TOOLTIP_ATTRIBUTE_DEATH_ATTACK,
	TOOLTIP_ATTRIBUTE_EARTH_ATTACK,
	TOOLTIP_ATTRIBUTE_HOLY_ATTACK,
}

-- Junta os atributos fixos (sempre aplicados) com o grupo de 6 elementos
-- (randomPick=true, so 1 sorteado). elementValue = % daquela raridade
-- (Rare=3, Epic=6, Legendary=9, Divine=12 - so pode subir ate +3 quando o
-- item esta em Divine, isso e tratado no script da forja, nao aqui).
local function withElementalAttack(fixedEntries, elementValue)
	local result = {}
	for _, entry in ipairs(fixedEntries) do
		result[#result + 1] = entry
	end
	for _, elementId in ipairs(ELEMENTAL_ATTACKS) do
		result[#result + 1] = { id = elementId, value = elementValue, randomPick = true }
	end
	return result
end

RARITY_ATTRIBUTES = {

	-- ── ARMAS CORPO-A-CORPO (sword/axe/club/etc, tudo que nao é wand/distance/shield) ──
	-- Pega Attack (+1 fixo, so Legendary+) E dano elemental (todas raridades).
	attack = {

		[ITEM_RARITY_RARE] = withElementalAttack({
			{ id = TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE, value = 1 },
		}, 3),

		[ITEM_RARITY_EPIC] = withElementalAttack({
			{ id = TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE, value = 2 },
			{ id = TOOLTIP_ATTRIBUTE_MANA_LEECH_CHANCE, value = 2 },
		}, 6),

		[ITEM_RARITY_LEGENDARY] = withElementalAttack({
			{ id = TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE, value = 2 },
			{ id = TOOLTIP_ATTRIBUTE_MANA_LEECH_CHANCE, value = 2 },
			{ id = TOOLTIP_ATTRIBUTE_CRITICALHIT_CHANCE, value = 2 },
			{ id = TOOLTIP_ATTRIBUTE_ATTACK, value = 1 }, -- +1 de ataque, so Legendary+, sempre fixo
		}, 9),

		[ITEM_RARITY_DIVINE] = withElementalAttack({
			{ id = TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE, value = 3 },
			{ id = TOOLTIP_ATTRIBUTE_MANA_LEECH_CHANCE, value = 3 },
			{ id = TOOLTIP_ATTRIBUTE_CRITICALHIT_CHANCE, value = 3 },
			{ id = TOOLTIP_ATTRIBUTE_ATTACK, value = 1 },
		}, 12), -- 4 fixos + 1 elemento sorteado = 5 no total (maximo por item)
	},

	-- ── WANDS E RODS ──────────────────────────────────────────────────────
	-- NAO pega dano elemental (wand ja e elemental por natureza) e NAO pega
	-- Attack. So a wand pode rolar Magic Level, e so a partir do Divine,
	-- sempre fixo em +1 (nunca upa, igual o Attack das outras categorias).
	wand = {

		[ITEM_RARITY_RARE] = {
			{ id = TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE, value = 1 },
		},

		[ITEM_RARITY_EPIC] = {
			{ id = TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE, value = 2 },
			{ id = TOOLTIP_ATTRIBUTE_MANA_LEECH_CHANCE, value = 2 },
		},

		[ITEM_RARITY_LEGENDARY] = {
			{ id = TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE, value = 2 },
			{ id = TOOLTIP_ATTRIBUTE_MANA_LEECH_CHANCE, value = 2 },
			{ id = TOOLTIP_ATTRIBUTE_CRITICALHIT_CHANCE, value = 2 },
		},

		[ITEM_RARITY_DIVINE] = {
			{ id = TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE, value = 3 },
			{ id = TOOLTIP_ATTRIBUTE_MANA_LEECH_CHANCE, value = 3 },
			{ id = TOOLTIP_ATTRIBUTE_CRITICALHIT_CHANCE, value = 3 },
			{ id = TOOLTIP_ATTRIBUTE_STATS, value = 1, type = STAT_MAGICPOINTS }, -- Magic Level, so no Divine, sempre +1
		},
	},

	-- ── ARMAS DE DISTANCIA (arco/besta/etc) ────────────────────────────────
	-- Pega dano elemental (todas raridades) e skill de Distance (Legendary+),
	-- mas NUNCA Attack.
	distance = {

		[ITEM_RARITY_RARE] = withElementalAttack({
			{ id = TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE, value = 1 },
		}, 3),

		[ITEM_RARITY_EPIC] = withElementalAttack({
			{ id = TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE, value = 2 },
			{ id = TOOLTIP_ATTRIBUTE_MANA_LEECH_CHANCE, value = 2 },
		}, 6),

		[ITEM_RARITY_LEGENDARY] = withElementalAttack({
			{ id = TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE, value = 2 },
			{ id = TOOLTIP_ATTRIBUTE_MANA_LEECH_CHANCE, value = 2 },
			{ id = TOOLTIP_ATTRIBUTE_CRITICALHIT_CHANCE, value = 2 },
			{ id = TOOLTIP_ATTRIBUTE_SKILL, value = 1, type = SKILL_DISTANCE },
		}, 9),

		[ITEM_RARITY_DIVINE] = withElementalAttack({
			{ id = TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE, value = 3 },
			{ id = TOOLTIP_ATTRIBUTE_MANA_LEECH_CHANCE, value = 3 },
			{ id = TOOLTIP_ATTRIBUTE_CRITICALHIT_CHANCE, value = 3 },
			{ id = TOOLTIP_ATTRIBUTE_SKILL, value = 1, type = SKILL_DISTANCE },
		}, 12),
	},

	armor = {
		[ITEM_RARITY_COMMON] = {},

		[ITEM_RARITY_RARE] = {
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 1, type = ALL_RESISTANCES }
		},

		[ITEM_RARITY_EPIC] = {
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 2, type = ALL_RESISTANCES }
		},

		[ITEM_RARITY_LEGENDARY] = {
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 3, type = ALL_RESISTANCES },
			{ id = TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE, value = 2 },
		},

		[ITEM_RARITY_DIVINE] = { -- AJUSTE ESTES VALORES A GOSTO
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 4, type = ALL_RESISTANCES },
			{ id = TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE, value = 3 },
		},
	},

	legs = {
		[ITEM_RARITY_COMMON] = {},

		[ITEM_RARITY_RARE] = {
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 1, type = ALL_RESISTANCES }
		},

		[ITEM_RARITY_EPIC] = {
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 2, type = ALL_RESISTANCES }
		},

		[ITEM_RARITY_LEGENDARY] = {
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 3, type = ALL_RESISTANCES },
			{ id = TOOLTIP_ATTRIBUTE_MANA_LEECH_CHANCE, value = 2 },
		},

		[ITEM_RARITY_DIVINE] = { -- AJUSTE ESTES VALORES A GOSTO
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 4, type = ALL_RESISTANCES },
			{ id = TOOLTIP_ATTRIBUTE_MANA_LEECH_CHANCE, value = 3 },
		},
	},

	helmet = {
		[ITEM_RARITY_COMMON] = {},

		[ITEM_RARITY_RARE] = {
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 1, type = ALL_RESISTANCES }
		},

		[ITEM_RARITY_EPIC] = {
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 2, type = ALL_RESISTANCES }
		},

		[ITEM_RARITY_LEGENDARY] = {
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 3, type = ALL_RESISTANCES },
			{
				id = TOOLTIP_ATTRIBUTE_SKILL,
				value = 1,
				type = {
					SKILL_AXE,
					SKILL_SWORD,
					SKILL_CLUB,
					SKILL_DISTANCE,
					SKILL_SHIELD
				}
			}
		},

		[ITEM_RARITY_DIVINE] = { -- AJUSTE ESTES VALORES A GOSTO
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 4, type = ALL_RESISTANCES },
			{
				id = TOOLTIP_ATTRIBUTE_SKILL,
				value = 2,
				type = {
					SKILL_AXE,
					SKILL_SWORD,
					SKILL_CLUB,
					SKILL_DISTANCE,
					SKILL_SHIELD
				}
			}
		},
	},

	shield = {
		[ITEM_RARITY_COMMON] = {},

		[ITEM_RARITY_RARE] = {
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 1, type = ALL_RESISTANCES }
		},

		[ITEM_RARITY_EPIC] = {
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 2, type = ALL_RESISTANCES }
		},

		[ITEM_RARITY_LEGENDARY] = {
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 3, type = ALL_RESISTANCES },
			{
				id = TOOLTIP_ATTRIBUTE_SKILL,
				value = 1,
				type = {
					SKILL_AXE,
					SKILL_SWORD,
					SKILL_CLUB,
					SKILL_DISTANCE,
					SKILL_SHIELD
				}
			}
		},

		[ITEM_RARITY_DIVINE] = { -- AJUSTE ESTES VALORES A GOSTO
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 4, type = ALL_RESISTANCES },
			{
				id = TOOLTIP_ATTRIBUTE_SKILL,
				value = 2,
				type = {
					SKILL_AXE,
					SKILL_SWORD,
					SKILL_CLUB,
					SKILL_DISTANCE,
					SKILL_SHIELD
				}
			}
		},
	},

	boots = {
		[ITEM_RARITY_COMMON] = {},

		[ITEM_RARITY_RARE] = {
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 1, type = ALL_RESISTANCES }
		},

		[ITEM_RARITY_EPIC] = {
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 1, type = ALL_RESISTANCES },
			{ id = TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE, value = 1 },
		},

		[ITEM_RARITY_LEGENDARY] = {
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 1, type = ALL_RESISTANCES },
			{ id = TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE, value = 1 },
			{ id = TOOLTIP_ATTRIBUTE_MANA_LEECH_CHANCE, value = 1 },
		},

		[ITEM_RARITY_DIVINE] = { -- AJUSTE ESTES VALORES A GOSTO
			{ id = TOOLTIP_ATTRIBUTE_RESISTANCES, value = 2, type = ALL_RESISTANCES },
			{ id = TOOLTIP_ATTRIBUTE_LIFE_LEECH_CHANCE, value = 2 },
			{ id = TOOLTIP_ATTRIBUTE_MANA_LEECH_CHANCE, value = 2 },
		},
	},
}