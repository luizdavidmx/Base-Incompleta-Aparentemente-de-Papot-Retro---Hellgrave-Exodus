#include "otpch.h"

#include "itemattributes.h"
#include "item.h"

static int32_t getCategoryFromName(const std::string& name)
{
	if (name == "attack") {
		return ITEM_RARITY_CATEGORY_ATTACK;
	}
	if (name == "armor") {
		return ITEM_RARITY_CATEGORY_ARMOR;
	}
	if (name == "legs") {
		return ITEM_RARITY_CATEGORY_LEGS;
	}
	if (name == "helmet") {
		return ITEM_RARITY_CATEGORY_HELMET;
	}
	if (name == "shield") {
		return ITEM_RARITY_CATEGORY_SHIELD;
	}
	if (name == "boots") {
		return ITEM_RARITY_CATEGORY_BOOTS;
	}
	if (name == "wand") {
		return ITEM_RARITY_CATEGORY_WAND;
	}
	if (name == "distance") {
		return ITEM_RARITY_CATEGORY_DISTANCE;
	}
	return ITEM_RARITY_CATEGORY_NONE;
}

bool ItemRarityAttributes::loadChances(lua_State* L)
{
	auto getChances = [&](const char* name, bool fromMonster) {
		lua_getfield(L, -1, name);
		if (!lua_istable(L, -1)) {
			std::cout << "[Warning - ItemRarityAttributes::loadChances] Missing " << name << " node." << std::endl;
			return false;
		}

		lua_pushnil(L);
		while (lua_next(L, -2)) {
			if (!lua_istable(L, -1)) {
				lua_pop(L, 1);
				continue;
			}

			lua_getfield(L, -1, "id");
			if (!lua_isnumber(L, -1)) {
				std::cout << "[Warning - ItemRarityAttributes::loadChances] Missing id." << std::endl;
				return false;
			}

			ItemRarity_t rarityId = static_cast<ItemRarity_t>(lua_tointeger(L, -1));
			lua_pop(L, 1);

			lua_getfield(L, -1, "chance");
			if (!lua_isnumber(L, -1)) {
				std::cout << "[Warning - ItemRarityAttributes::loadChances] Missing chance." << std::endl;
				return false;
			}

			int32_t chance = static_cast<int32_t>(lua_tointeger(L, -1));
			lua_pop(L, 1);

			m_chances[fromMonster][rarityId] = chance;
			lua_pop(L, 1);
		}

		lua_pop(L, 1);
		return true;
	};

	lua_getglobal(L, "RARITY_CHANCE");
	if (!lua_istable(L, -1)) {
		std::cout << "[Warning - ItemRarityAttributes::loadChances] Missing RARITY_CHANCE table." << std::endl;
		lua_pop(L, 1);
		return false;
	}

	lua_getfield(L, -1, "ondrop");
	if (!lua_isnumber(L, -1)) {
		std::cout << "[Warning - ItemRarityAttributes::loadChances] Missing ondrop." << std::endl;
		lua_pop(L, 2);
		return false;
	}

	m_onDropChance = lua_tonumber(L, -1);
	lua_pop(L, 1);

	if (!getChances("fromMonster", true) || !getChances("fromQuest", false)) {
		lua_pop(L, 1);
		return false;
	}

	lua_pop(L, 1);
	return true;
}

bool ItemRarityAttributes::loadAttributes(lua_State* L)
{
	lua_getglobal(L, "RARITY_ATTRIBUTES");
	if (!lua_istable(L, -1)) {
		std::cout << "[Warning - ItemRarityAttributes::loadAttributes] Missing RARITY_ATTRIBUTES table." << std::endl;
		lua_pop(L, 1);
		return false;
	}

	lua_pushnil(L);
	while (lua_next(L, -2)) {
		if (!lua_isstring(L, -2) || !lua_istable(L, -1)) {
			lua_pop(L, 1);
			continue;
		}

		const std::string categoryName = lua_tostring(L, -2);
		const int32_t categoryId = getCategoryFromName(categoryName);
		if (categoryId == ITEM_RARITY_CATEGORY_NONE) {
			std::cout << "[Warning - ItemRarityAttributes::loadAttributes] Unknown category: " << categoryName << std::endl;
			lua_pop(L, 1);
			continue;
		}

		lua_pushnil(L);
		while (lua_next(L, -2)) {
			if (!lua_isnumber(L, -2) || !lua_istable(L, -1)) {
				lua_pop(L, 1);
				continue;
			}

			const ItemRarity_t rarityId = static_cast<ItemRarity_t>(lua_tointeger(L, -2));
			std::vector<FixedRarityAttributeInfo> loadedAttributes;

			lua_pushnil(L);
			while (lua_next(L, -2)) {
				if (!lua_istable(L, -1)) {
					lua_pop(L, 1);
					continue;
				}

				FixedRarityAttributeInfo info;

				lua_getfield(L, -1, "id");
				if (!lua_isnumber(L, -1)) {
					std::cout << "[Warning - ItemRarityAttributes::loadAttributes] Missing attribute id." << std::endl;
					return false;
				}
				info.id = static_cast<ItemTooltipAttributes_t>(lua_tointeger(L, -1));
				lua_pop(L, 1);

				lua_getfield(L, -1, "value");
				if (!lua_isnumber(L, -1)) {
					std::cout << "[Warning - ItemRarityAttributes::loadAttributes] Missing attribute value." << std::endl;
					return false;
				}
				info.value = static_cast<int32_t>(lua_tointeger(L, -1));
				lua_pop(L, 1);

				lua_getfield(L, -1, "type");
				if (lua_isnumber(L, -1)) {
					info.types.push_back(static_cast<int32_t>(lua_tointeger(L, -1)));
				} else if (lua_istable(L, -1)) {
					lua_pushnil(L);
					while (lua_next(L, -2)) {
						if (lua_isnumber(L, -1)) {
							info.types.push_back(static_cast<int32_t>(lua_tointeger(L, -1)));
						}
						lua_pop(L, 1);
					}
				}
				lua_pop(L, 1);

				lua_getfield(L, -1, "randomPick");
				if (lua_isboolean(L, -1)) {
					info.randomPick = lua_toboolean(L, -1) != 0;
				}
				lua_pop(L, 1);

				loadedAttributes.push_back(info);
				lua_pop(L, 1);
			}

			m_attributes[categoryId][rarityId] = loadedAttributes;
			lua_pop(L, 1);
		}

		lua_pop(L, 1);
	}

	lua_pop(L, 1);
	return true;
}

bool ItemRarityAttributes::load()
{
	lua_State* L = luaL_newstate();
	if (!L) {
		throw std::runtime_error("Failed to allocate memory in ItemRarityAttributes");
	}

	m_attributes.clear();
	m_chances.clear();
	m_onDropChance = 0.0;

	luaL_openlibs(L);
	LuaScriptInterface::registerEnums(L);

	if (luaL_dofile(L, "data/LUA/rarityAttributes.lua")) {
		std::cout << "[Error - rarityAttributes] " << lua_tostring(L, -1) << std::endl;
		lua_close(L);
		return false;
	}

	if (!loadChances(L) || !loadAttributes(L)) {
		lua_close(L);
		return false;
	}

	lua_close(L);
	return true;
}

double ItemRarityAttributes::getRarityChance() const
{
	return m_onDropChance;
}

ItemRarity_t ItemRarityAttributes::getRandomRarityId(bool fromMonster) const
{
	auto itChances = m_chances.find(fromMonster);
	if (itChances == m_chances.end()) {
		return ITEM_RARITY_NONE;
	}

	int32_t totalChance = 0;
	for (const auto& itChance : itChances->second) {
		totalChance += itChance.second;
	}

	if (totalChance <= 0) {
		return ITEM_RARITY_NONE;
	}

	int32_t randomValue = uniform_random(1, totalChance);

	int32_t cumulativeChance = 0;
	for (const auto& itChance : itChances->second) {
		cumulativeChance += itChance.second;
		if (randomValue <= cumulativeChance) {
			return itChance.first;
		}
	}

	return ITEM_RARITY_COMMON;
}

bool ItemRarityAttributes::canHaveRarity(int32_t itemId) const
{
	return getCategoryByItemId(static_cast<uint16_t>(itemId)) != ITEM_RARITY_CATEGORY_NONE;
}

int32_t ItemRarityAttributes::getCategoryByItemId(uint16_t itemId) const
{
	const ItemType& it = Item::items[itemId];

	if (it.weaponType == WEAPON_SHIELD) {
		return ITEM_RARITY_CATEGORY_SHIELD;
	}

	// wand/rod e armas de distancia tem pools proprios (Magic Level so
	// pode vir em wand/rod, Distance skill so em arma de distancia - se
	// caissem no mesmo balaio de ITEM_RARITY_CATEGORY_ATTACK generico,
	// qualquer espada/machado tambem poderia rolar esses atributos)
	if (it.weaponType == WEAPON_WAND) {
		return ITEM_RARITY_CATEGORY_WAND;
	}

	if (it.weaponType == WEAPON_DISTANCE) {
		return ITEM_RARITY_CATEGORY_DISTANCE;
	}

	if (it.weaponType != WEAPON_NONE && it.weaponType != WEAPON_AMMO) {
		return ITEM_RARITY_CATEGORY_ATTACK;
	}

	if (it.slotPosition & SLOTP_HEAD) {
		return ITEM_RARITY_CATEGORY_HELMET;
	}

	if (it.slotPosition & SLOTP_ARMOR) {
		return ITEM_RARITY_CATEGORY_ARMOR;
	}

	if (it.slotPosition & SLOTP_LEGS) {
		return ITEM_RARITY_CATEGORY_LEGS;
	}

	if (it.slotPosition & SLOTP_FEET) {
		return ITEM_RARITY_CATEGORY_BOOTS;
	}

	return ITEM_RARITY_CATEGORY_NONE;
}

IntegerVector ItemRarityAttributes::buildAttributeTypes(const FixedRarityAttributeInfo& attributeInfo) const
{
	IntegerVector result;

	if (attributeInfo.types.empty()) {
		return result;
	}

	const size_t randomIndex = uniform_random(static_cast<size_t>(0), attributeInfo.types.size() - 1);
	const int32_t selectedType = attributeInfo.types[randomIndex];

	if (attributeInfo.id == TOOLTIP_ATTRIBUTE_RESISTANCES || attributeInfo.id == TOOLTIP_ATTRIBUTE_INCREMENTS) {
		result.push_back(static_cast<CombatType_t>(selectedType));
		return result;
	}

	result.push_back(selectedType);
	return result;
}

bool ItemRarityAttributes::setRandomAttributes(ItemRarity_t rarityId,
	std::vector<std::pair<ItemTooltipAttributes_t, std::pair<int32_t, IntegerVector>>>* itemAttributes,
	int32_t itemId)
{
	return setAttributes(rarityId, itemAttributes, itemId, true);
}

bool ItemRarityAttributes::setForcedAttributes(ItemRarity_t rarityId,
	std::vector<std::pair<ItemTooltipAttributes_t, std::pair<int32_t, IntegerVector>>>* itemAttributes,
	int32_t itemId)
{
	return setAttributes(rarityId, itemAttributes, itemId, false);
}

bool ItemRarityAttributes::setAttributes(ItemRarity_t rarityId,
	std::vector<std::pair<ItemTooltipAttributes_t, std::pair<int32_t, IntegerVector>>>* itemAttributes,
	int32_t itemId,
	bool useOnDropChance)
{
	itemAttributes->clear();

	const int32_t categoryId = getCategoryByItemId(static_cast<uint16_t>(itemId));
	if (categoryId == ITEM_RARITY_CATEGORY_NONE) {
		return false;
	}

	if (useOnDropChance) {
		const double randomRoll = uniform_random(0.0, 100.0);
		if (randomRoll > m_onDropChance) {
			return false;
		}
	}

	if (rarityId == ITEM_RARITY_NONE) {
		return false;
	}

	auto itCategory = m_attributes.find(categoryId);
	if (itCategory == m_attributes.end()) {
		std::cout << "[Warning - ItemRarityAttributes::setAttributes] Missing category config for itemId: " << itemId << std::endl;
		return false;
	}

	auto itRarity = itCategory->second.find(rarityId);
	if (itRarity == itCategory->second.end()) {
		if (rarityId == ITEM_RARITY_COMMON) {
			return true;
		}

		std::cout << "[Warning - ItemRarityAttributes::setAttributes] Missing rarity config for category: "
		          << categoryId << " rarityId: " << static_cast<uint16_t>(rarityId) << std::endl;
		return false;
	}

	if (rarityId == ITEM_RARITY_COMMON) {
		return true;
	}

	// Entradas normais (randomPick=false) sao aplicadas todas, igual sempre.
	// Entradas do grupo de sorteio exclusivo (randomPick=true) vao pra um pool
	// separado - dali, so UMA e sorteada e aplicada (nunca todas juntas).
	std::vector<const FixedRarityAttributeInfo*> randomPickPool;

	for (const auto& attributeInfo : itRarity->second) {
		if (attributeInfo.randomPick) {
			randomPickPool.push_back(&attributeInfo);
			continue;
		}
		itemAttributes->emplace_back(attributeInfo.id, std::make_pair(attributeInfo.value, buildAttributeTypes(attributeInfo)));
	}

	if (!randomPickPool.empty()) {
		const size_t randomIndex = uniform_random(static_cast<size_t>(0), randomPickPool.size() - 1);
		const FixedRarityAttributeInfo& chosen = *randomPickPool[randomIndex];
		itemAttributes->emplace_back(chosen.id, std::make_pair(chosen.value, buildAttributeTypes(chosen)));
	}

	return true;
}

bool ItemRarityAttributes::getRandomAttributeForSlot(ItemRarity_t rarityId, int32_t itemId,
	ItemTooltipAttributes_t& outId, int32_t& outValue, IntegerVector& outTypes,
	const std::vector<std::pair<ItemTooltipAttributes_t, int32_t>>& excludeAttributes) const
{
	const int32_t categoryId = getCategoryByItemId(static_cast<uint16_t>(itemId));
	if (categoryId == ITEM_RARITY_CATEGORY_NONE) {
		return false;
	}

	auto itCategory = m_attributes.find(categoryId);
	if (itCategory == m_attributes.end()) {
		return false;
	}

	auto itRarity = itCategory->second.find(rarityId);
	if (itRarity == itCategory->second.end() || itRarity->second.empty()) {
		return false;
	}

	// Expande cada entrada da config num candidato concreto por sub-tipo
	// possivel (ex: "Skill {axe,sword,club}" vira 3 candidatos separados),
	// pra poder excluir so a combinacao (id, type) especifica que o item ja
	// tem, sem descartar a entrada inteira quando ela ainda tem outras
	// variantes validas.
	struct Candidate
	{
		const FixedRarityAttributeInfo* info;
		int32_t type; // 0 = sem sub-variante
	};

	std::vector<Candidate> candidates;
	for (const auto& info : itRarity->second) {
		if (info.types.empty()) {
			candidates.push_back({&info, 0});
		} else {
			for (int32_t type : info.types) {
				candidates.push_back({&info, type});
			}
		}
	}

	candidates.erase(std::remove_if(candidates.begin(), candidates.end(), [&excludeAttributes](const Candidate& candidate) {
		for (const auto& excluded : excludeAttributes) {
			if (excluded.first == candidate.info->id && excluded.second == candidate.type) {
				return true;
			}
		}
		return false;
	}), candidates.end());

	if (candidates.empty()) {
		return false;
	}

	const size_t randomIndex = uniform_random(static_cast<size_t>(0), candidates.size() - 1);
	const Candidate& chosen = candidates[randomIndex];

	outId = chosen.info->id;
	outValue = chosen.info->value;
	outTypes.clear();
	if (!chosen.info->types.empty()) {
		outTypes.push_back(chosen.type);
	}
	return true;
}