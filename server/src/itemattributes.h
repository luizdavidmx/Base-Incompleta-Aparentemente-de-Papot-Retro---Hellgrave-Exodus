#pragma once

#include "luascript.h"
#include "tools.h"
#include <string>
#include <map>
#include <vector>
#include <utility>

enum ItemRarityCategory_t {
	ITEM_RARITY_CATEGORY_NONE = 0,
	ITEM_RARITY_CATEGORY_ATTACK,   // armas corpo-a-corpo genericas (sword/axe/club)
	ITEM_RARITY_CATEGORY_ARMOR,
	ITEM_RARITY_CATEGORY_LEGS,
	ITEM_RARITY_CATEGORY_HELMET,
	ITEM_RARITY_CATEGORY_SHIELD,
	ITEM_RARITY_CATEGORY_BOOTS,
	ITEM_RARITY_CATEGORY_WAND,     // wands e rods (WEAPON_WAND)
	ITEM_RARITY_CATEGORY_DISTANCE  // armas de distancia (WEAPON_DISTANCE)
};

struct FixedRarityAttributeInfo
{
	ItemTooltipAttributes_t id = TOOLTIP_ATTRIBUTE_NONE;
	int32_t value = 0;
	IntegerVector types;
	// Se true, essa entrada faz parte de um "grupo de sorteio exclusivo":
	// entre TODAS as entradas com randomPick=true numa mesma categoria/raridade,
	// so UMA e escolhida aleatoriamente e aplicada (as demais nunca aparecem
	// juntas no mesmo item). Usado pros danos elementais no Divine - o item
	// so pode ter Fire OU Ice OU Energy etc, nunca dois ao mesmo tempo.
	bool randomPick = false;
};

typedef std::map<ItemRarity_t, std::vector<FixedRarityAttributeInfo>> RarityAttributesByRarityMap;
typedef std::map<int32_t, RarityAttributesByRarityMap> RarityCategoryAttributesMap;
typedef std::map<bool, std::map<ItemRarity_t, int32_t>> ItemRarityChances;

class ItemRarityAttributes
{
	public:
		static ItemRarityAttributes* getInstance()
		{
			static ItemRarityAttributes instance;
			return &instance;
		}

		bool load();
		ItemRarity_t getRandomRarityId(bool fromMonster) const;
		bool setRandomAttributes(ItemRarity_t rarityId,
			std::vector<std::pair<ItemTooltipAttributes_t, std::pair<int32_t, IntegerVector>>>* attributes,
			int32_t itemId);
		bool setForcedAttributes(ItemRarity_t rarityId,
			std::vector<std::pair<ItemTooltipAttributes_t, std::pair<int32_t, IntegerVector>>>* attributes,
			int32_t itemId);
		bool canHaveRarity(int32_t itemId) const;
		double getRarityChance() const;

		// Sorteia UM atributo aleatorio do pool configurado em rarityAttributes.lua
		// para a categoria/raridade do item informado, EXCLUINDO qualquer
		// combinacao (id, type) que ja esteja em excludeAttributes (os outros
		// atributos que o item ja possui) - assim o reroll nunca duplica um
		// atributo que o item ja tem em outro slot, e nunca produz 2 elementos
		// ao mesmo tempo (ex: Fire + Ice juntos). Nao mexe no item, so devolve
		// os dados prontos (id/value/types) para quem chamou aplicar onde quiser.
		bool getRandomAttributeForSlot(ItemRarity_t rarityId, int32_t itemId,
			ItemTooltipAttributes_t& outId, int32_t& outValue, IntegerVector& outTypes,
			const std::vector<std::pair<ItemTooltipAttributes_t, int32_t>>& excludeAttributes) const;

	private:
		bool loadChances(lua_State* L);
		bool loadAttributes(lua_State* L);

		bool setAttributes(ItemRarity_t rarityId,
			std::vector<std::pair<ItemTooltipAttributes_t, std::pair<int32_t, IntegerVector>>>* itemAttributes,
			int32_t itemId,
			bool useOnDropChance);

		int32_t getCategoryByItemId(uint16_t itemId) const;
		IntegerVector buildAttributeTypes(const FixedRarityAttributeInfo& attributeInfo) const;

		RarityCategoryAttributesMap m_attributes;
		ItemRarityChances m_chances;
		double m_onDropChance = 0.0;
};