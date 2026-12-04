// Copyright 2022 The Forgotten Server Authors. All rights reserved.
// Use of this source code is governed by the GPL-2.0 License that can be found in the LICENSE file.

#include "otpch.h"

#include "iologindata.h"
#include "configmanager.h"
#include "game.h"

#include <fmt/format.h>

extern ConfigManager g_config;
extern Game g_game;

bool IOLoginData::loadCasts(Casts& casts)
{
	Database& db = Database::getInstance();
	DBResult_ptr result = db.storeQuery("SELECT `player_id`, `cast_name`, `password`, `description`, `spectators`, `world_name`, `world_port`, `world_ip` FROM `live_casts` ORDER BY `spectators` DESC");
	if (!result) {
		return false;
	}

	do {
		casts.id.push_back(result->getNumber<uint32_t>("player_id"));
		casts.name.push_back(result->getString("cast_name"));
		casts.password.push_back(result->getString("password"));
		casts.description.push_back(result->getString("description"));
		casts.spectators.push_back(result->getNumber<uint32_t>("spectators"));
		casts.worldName.push_back(result->getString("world_name"));
		casts.worldPort.push_back(result->getNumber<uint16_t>("world_port"));
		casts.worldIp.push_back(result->getString("world_ip"));
	} while (result->next());
	return true;
}

Account IOLoginData::loadAccount(uint32_t accno)
{
	Account account;

	DBResult_ptr result = Database::getInstance().storeQuery(fmt::format("SELECT `id`, `name`, `password`, `type`, `premium_ends_at` FROM `accounts` WHERE `id` = {:d}", accno));
	if (!result) {
		return account;
	}

	account.id = result->getNumber<uint32_t>("id");
	account.name = result->getString("name");
	account.accountType = static_cast<AccountType_t>(result->getNumber<int32_t>("type"));
	account.premiumEndsAt = result->getNumber<time_t>("premium_ends_at");
	return account;
}

uint32_t IOLoginData::getAccountIdByCharacterName(const std::string& characterName)
{
    Database& db = Database::getInstance();
    std::ostringstream query;
    query << "SELECT `account_id` FROM `players` WHERE `name` = " << db.escapeString(characterName);
    DBResult_ptr result = db.storeQuery(query.str());

    if (result) {
        return result->getNumber<uint32_t>("account_id");
    }
    return 0;
}
std::string decodeSecret(const std::string& secret)
{
	// simple base32 decoding
	std::string key;
	key.reserve(10);

	uint32_t buffer = 0, left = 0;
	for (const auto& ch : secret) {
		buffer <<= 5;
		if (ch >= 'A' && ch <= 'Z') {
			buffer |= (ch & 0x1F) - 1;
		} else if (ch >= '2' && ch <= '7') {
			buffer |= ch - 24;
		} else {
			// if a key is broken, return empty and the comparison
			// will always be false since the token must not be empty
			return {};
		}

		left += 5;
		if (left >= 8) {
			left -= 8;
			key.push_back(static_cast<char>(buffer >> left));
		}
	}

	return key;
}

void IOLoginData::getUnjustifiedDates(uint32_t killerId, std::vector<time_t>& fragDates, time_t now)
{
    Database& db = Database::getInstance();

    uint32_t maxLength = std::max(
        g_config.getNumber(ConfigManager::FRAG_THIRD_LIMIT),
        std::max(
            g_config.getNumber(ConfigManager::FRAG_SECOND_LIMIT),
            g_config.getNumber(ConfigManager::FRAG_LIMIT)
        )
    );

    time_t timeLimit = now - maxLength;

    time_t fragResetTime = 0;
    if (!g_game.isOpenPvp()) {
        DBResult_ptr resetResult = db.storeQuery("SELECT `value` FROM `server_config` WHERE `config` = 'frag_reset_timestamp' LIMIT 1");
        if (resetResult) {
            fragResetTime = std::stol(resetResult->getString("value"));
        }
    }

    std::string query = fmt::format(
        "SELECT `date` FROM `player_killers` "
        "WHERE `player_id` = {:d} "
        "AND `unjustified` = 1 "
        "AND `date` >= {:d} "
        "AND `war` = 0",
        killerId, timeLimit
    );

    DBResult_ptr result = db.storeQuery(query);
    if (!result) {
        return;
    }

    size_t fragCount = 0;
    do {
        time_t fragDate = result->getNumber<time_t>("date");

        // Só conta mortes DEPOIS do reset
        if (fragDate >= fragResetTime) {
            fragDates.push_back(fragDate);
            ++fragCount;
        }
    } while (result->next());
}

bool IOLoginData::loginserverAuthentication(const std::string& name, const std::string& password, Account& account)
{
	Database& db = Database::getInstance();

	DBResult_ptr result = db.storeQuery(fmt::format("SELECT `id`, `name`, `password`, `secret`, `type`, `premium_ends_at` FROM `accounts` WHERE `name` = {:s}", db.escapeString(name)));
	if (!result) {
		return false;
	}

	if (transformToSHA1(password) != result->getString("password")) {
		return false;
	}

	account.id = result->getNumber<uint32_t>("id");
	account.name = result->getString("name");
	account.key = decodeSecret(result->getString("secret"));
	account.accountType = static_cast<AccountType_t>(result->getNumber<int32_t>("type"));
	account.premiumEndsAt = result->getNumber<time_t>("premium_ends_at");

	result = db.storeQuery(fmt::format("SELECT `name`, `level`, `vocation`, `lookbody`, `lookfeet`, `lookhead`, `looklegs`, `looktype`, `lookaddons` FROM `players` WHERE `account_id` = {:d} AND `deletion_time` IS NULL ORDER BY `name` ASC", account.id));
	if (result) {
			do {
				Character character;
				
				character.name = result->getString("name");
				character.level = result->getNumber<uint32_t>("level");
				character.vocation = result->getNumber<uint16_t>("vocation");
				
				character.outfit.lookType = result->getNumber<uint16_t>("looktype");
				character.outfit.lookHead = result->getNumber<uint16_t>("lookhead");
				character.outfit.lookBody = result->getNumber<uint16_t>("lookbody");
				character.outfit.lookLegs = result->getNumber<uint16_t>("looklegs");
				character.outfit.lookFeet = result->getNumber<uint16_t>("lookfeet");
				character.outfit.lookAddons = result->getNumber<uint16_t>("lookaddons");

				account.characters.push_back(character);
		} while (result->next());
	}
	return true;
}

uint32_t IOLoginData::gameworldAuthentication(const std::string& accountName, const std::string& password, std::string& characterName, std::string& token, uint32_t tokenTime)
{
	Database& db = Database::getInstance();

	DBResult_ptr result = db.storeQuery(fmt::format("SELECT `id`, `password`, `secret` FROM `accounts` WHERE `name` = {:s}", db.escapeString(accountName)));
	if (!result) {
		return 0;
	}

	std::string secret = decodeSecret(result->getString("secret"));
	if (!secret.empty()) {
		if (token.empty()) {
			return 0;
		}

		bool tokenValid = token == generateToken(secret, tokenTime) || token == generateToken(secret, tokenTime - 1) || token == generateToken(secret, tokenTime + 1);
		if (!tokenValid) {
			return 0;
		}
	}

	if (transformToSHA1(password) != result->getString("password")) {
		return 0;
	}

	uint32_t accountId = result->getNumber<uint32_t>("id");

	result = db.storeQuery(fmt::format("SELECT `name` FROM `players` WHERE `name` = {:s} AND `account_id` = {:d} AND `deletion_time` IS NULL", db.escapeString(characterName), accountId));
	if (!result) {
		return 0;
	}

	characterName = result->getString("name");
	return accountId;
}

uint32_t IOLoginData::getAccountIdByPlayerName(const std::string& playerName)
{
	Database& db = Database::getInstance();

	DBResult_ptr result = db.storeQuery(fmt::format("SELECT `account_id` FROM `players` WHERE `name` = {:s}", db.escapeString(playerName)));
	if (!result) {
		return 0;
	}
	return result->getNumber<uint32_t>("account_id");
}

uint32_t IOLoginData::getAccountIdByPlayerId(uint32_t playerId)
{
	Database& db = Database::getInstance();

	DBResult_ptr result = db.storeQuery(fmt::format("SELECT `account_id` FROM `players` WHERE `id` = {:d}", playerId));
	if (!result) {
		return 0;
	}
	return result->getNumber<uint32_t>("account_id");
}

AccountType_t IOLoginData::getAccountType(uint32_t accountId)
{
	DBResult_ptr result = Database::getInstance().storeQuery(fmt::format("SELECT `type` FROM `accounts` WHERE `id` = {:d}", accountId));
	if (!result) {
		return ACCOUNT_TYPE_NORMAL;
	}
	return static_cast<AccountType_t>(result->getNumber<uint16_t>("type"));
}

void IOLoginData::setAccountType(uint32_t accountId, AccountType_t accountType)
{
	Database::getInstance().executeQuery(fmt::format("UPDATE `myproject`.`accounts` SET `type` = {:d} WHERE `id` = {:d}", static_cast<uint16_t>(accountType), accountId));
	Database::getInstance().executeQuery(fmt::format("UPDATE `myproject1`.`accounts` SET `type` = {:d} WHERE `id` = {:d}", static_cast<uint16_t>(accountType), accountId));
	Database::getInstance().executeQuery(fmt::format("UPDATE `myproject2`.`accounts` SET `type` = {:d} WHERE `id` = {:d}", static_cast<uint16_t>(accountType), accountId));
}

void IOLoginData::updateOnlineStatus(uint32_t guid, bool login)
{
	if (g_config.getBoolean(ConfigManager::ALLOW_CLONES)) {
		return;
	}

	if (login) {
		Database::getInstance().executeQuery(fmt::format("INSERT INTO `players_online` VALUES ({:d})", guid));
	} else {
		Database::getInstance().executeQuery(fmt::format("DELETE FROM `players_online` WHERE `player_id` = {:d}", guid));
	}
}

bool IOLoginData::preloadPlayer(Player* player, const std::string& name)
{
	Database& db = Database::getInstance();

	DBResult_ptr result = db.storeQuery(fmt::format("SELECT `p`.`id`, `p`.`account_id`, `p`.`group_id`, `a`.`type`, `a`.`premium_ends_at` FROM `players` as `p` JOIN `accounts` as `a` ON `a`.`id` = `p`.`account_id` WHERE `p`.`name` = {:s} AND `p`.`deletion` = 0", db.escapeString(name)));
	if (!result) {
		return false;
	}

	player->setGUID(result->getNumber<uint32_t>("id"));
	Group* group = g_game.groups.getGroup(result->getNumber<uint16_t>("group_id"));
	if (!group) {
		std::cout << "[Error - IOLoginData::preloadPlayer] " << player->name << " has Group ID " << result->getNumber<uint16_t>("group_id") << " which doesn't exist." << std::endl;
		return false;
	}
	player->setGroup(group);
	player->accountNumber = result->getNumber<uint32_t>("account_id");
	player->accountType = static_cast<AccountType_t>(result->getNumber<uint16_t>("type"));
	player->premiumEndsAt = result->getNumber<time_t>("premium_ends_at");
	return true;
}

bool IOLoginData::loadPlayerById(Player* player, uint32_t id)
{
	Database& db = Database::getInstance();
	return loadPlayer(player, db.storeQuery(fmt::format("SELECT `id`, `name`, `account_id`, `group_id`, `sex`, `vocation`, `experience`, `level`, `maglevel`, `health`, `healthmax`, `blessings`, `mana`, `manamax`, `manaspent`, `soul`, `lookbody`, `lookfeet`, `lookhead`, `looklegs`, `looktype`, `lookaddons`, `posx`, `posy`, `posz`, `cap`, `lastlogin`, `lastlogout`, `lastip`, `conditions`, `skulltime`, `skull`, `town_id`, `balance`, `offlinetraining_time`, `offlinetraining_skill`, `stamina`, `skill_fist`, `skill_fist_tries`, `skill_club`, `skill_club_tries`, `skill_sword`, `skill_sword_tries`, `skill_axe`, `skill_axe_tries`, `skill_dist`, `skill_dist_tries`, `skill_shielding`, `skill_shielding_tries`, `skill_fishing`, `skill_fishing_tries`, `direction`, `battlepass`, `stat_str`, `stat_int`, `stat_dex`, `stat_vit`, `stat_spr`, `stat_wis` FROM `players` WHERE `id` = {:d}", id)));
}

bool IOLoginData::loadPlayerByName(Player* player, const std::string& name)
{
	Database& db = Database::getInstance();
	return loadPlayer(player, db.storeQuery(fmt::format("SELECT `id`, `name`, `account_id`, `group_id`, `sex`, `vocation`, `experience`, `level`, `maglevel`, `health`, `healthmax`, `blessings`, `mana`, `manamax`, `manaspent`, `soul`, `lookbody`, `lookfeet`, `lookhead`, `looklegs`, `looktype`, `lookaddons`, `posx`, `posy`, `posz`, `cap`, `lastlogin`, `lastlogout`, `lastip`, `conditions`, `skulltime`, `skull`, `town_id`, `balance`, `offlinetraining_time`, `offlinetraining_skill`, `stamina`, `skill_fist`, `skill_fist_tries`, `skill_club`, `skill_club_tries`, `skill_sword`, `skill_sword_tries`, `skill_axe`, `skill_axe_tries`, `skill_dist`, `skill_dist_tries`, `skill_shielding`, `skill_shielding_tries`, `skill_fishing`, `skill_fishing_tries`, `direction`, `battlepass`, `stat_str`, `stat_int`, `stat_dex`, `stat_vit`, `stat_spr`, `stat_wis` FROM `players` WHERE `name` = {:s}", db.escapeString(name))));
}

bool IOLoginData::loadPlayer(Player* player, DBResult_ptr result)
{
	if (!result) {
		return false;
	}

	Database& db = Database::getInstance();

	uint32_t accno = result->getNumber<uint32_t>("account_id");
	Account acc = loadAccount(accno);

	player->setGUID(result->getNumber<uint32_t>("id"));
	player->name = result->getString("name");
	player->accountNumber = accno;

	player->accountType = acc.accountType;

	player->premiumEndsAt = acc.premiumEndsAt;

	Group* group = g_game.groups.getGroup(result->getNumber<uint16_t>("group_id"));
	if (!group) {
		std::cout << "[Error - IOLoginData::loadPlayer] " << player->name << " has Group ID " << result->getNumber<uint16_t>("group_id") << " which doesn't exist" << std::endl;
		return false;
	}
	player->setGroup(group);

	player->bankBalance = result->getNumber<uint64_t>("balance");

	player->setSex(static_cast<PlayerSex_t>(result->getNumber<uint16_t>("sex")));
	player->level = std::max<uint32_t>(1, result->getNumber<uint32_t>("level"));

	uint64_t experience = result->getNumber<uint64_t>("experience");

	uint64_t currExpCount = Player::getExpForLevel(player->level);
	uint64_t nextExpCount = Player::getExpForLevel(player->level + 1);
	if (experience < currExpCount || experience > nextExpCount) {
		experience = currExpCount;
	}

	player->experience = experience;

	if (currExpCount < nextExpCount) {
		player->levelPercent = Player::getPercentLevel(player->experience - currExpCount, nextExpCount - currExpCount);
	} else {
		player->levelPercent = 0;
	}

	player->soul = result->getNumber<uint16_t>("soul");
	player->capacity = result->getNumber<uint32_t>("cap") * 100;
	player->blessings = result->getNumber<uint16_t>("blessings");

	unsigned long conditionsSize;
	const char* conditions = result->getStream("conditions", conditionsSize);
	PropStream propStream;
	propStream.init(conditions, conditionsSize);

	Condition* condition = Condition::createCondition(propStream);
	while (condition) {
		if (condition->unserialize(propStream)) {
			player->storedConditionList.push_front(condition);
		} else {
			delete condition;
		}
		condition = Condition::createCondition(propStream);
	}

	// unserialize battlepass
	unsigned long battlepassSize;
	const char* battlepass = result->getStream("battlepass", battlepassSize);
	PropStream propStreamBattlepass;
	propStreamBattlepass.init(battlepass, battlepassSize);
	uint32_t battlepassExperience = 0;
	if (propStreamBattlepass.read<uint32_t>(battlepassExperience)) {
		player->battlepass->setExperience(battlepassExperience);
	}

	uint16_t battlepassLevel = 0;
	if (propStreamBattlepass.read<uint16_t>(battlepassLevel)) {
		player->battlepass->setLevel(battlepassLevel);
	}

	bool battlepassPremium = false;
	if (propStreamBattlepass.read<bool>(battlepassPremium)) {
		player->battlepass->setPremium(battlepassPremium);
	}

	uint8_t battlepassCounterTypes = 0;
	if (propStreamBattlepass.read<uint8_t>(battlepassCounterTypes) && battlepassCounterTypes != 0) {
		for (uint8_t i = 0; i < battlepassCounterTypes; ++i) {
			uint8_t battlepassMainId = 0;
			if (!propStreamBattlepass.read<uint8_t>(battlepassMainId)) {
				continue;
			}

			uint8_t battlepassCounterIds = 0;
			if (!propStreamBattlepass.read<uint8_t>(battlepassCounterIds)) {
				continue;
			}

			BattlePassType_t battlepassType = static_cast<BattlePassType_t>(battlepassMainId);
			for (uint8_t j = 0; j < battlepassCounterIds; ++j) {
				uint16_t battlepassId = 0;
				if (!propStreamBattlepass.read<uint16_t>(battlepassId)) {
					continue;
				}

				uint64_t battlepassCooldown = 0;
				uint32_t battlepassAmount = 0;
				uint8_t battlepassValue = 0;
				if (!propStreamBattlepass.read<uint64_t>(battlepassCooldown) || !propStreamBattlepass.read<uint32_t>(battlepassAmount) || !propStreamBattlepass.read<uint8_t>(battlepassValue)) {
					continue;
				}

				bool shuffled = battlepassValue == 1;
				std::any value;
				if (propStreamBattlepass.read<uint8_t>(battlepassValue) && battlepassValue != 0) {
					if (battlepassValue == ItemAttributesStruct::Type::INTEGER) {
						uint16_t battlepassValue16 = 0;
						propStreamBattlepass.read<uint16_t>(battlepassValue16);
						value = battlepassValue16;
					} else if (battlepassValue == ItemAttributesStruct::Type::STRING) {
						std::string stringValue;
						propStreamBattlepass.readString(stringValue);
						value = stringValue;
					}
				}

				player->addBattlepassQuest(battlepassType, static_cast<BattlePassQuests_t>(battlepassId), battlepassAmount, battlepassCooldown, value, shuffled);
			}
		}
	}
	else {
		player->resetBattlepass();
	}

	// LINHAS NOVAS — le o free shuffle salvo no final do stream.
	// Se o personagem foi salvo ANTES desse patch, esse campo nao existe no stream
	// e o read() falha silenciosamente, deixando battlepassLastFreeShuffle = 0.
	// Isso faz hasFreeShuffle() retornar true no primeiro login pos-patch, ou seja,
	// personagens antigos ganham 1 shuffle gratis "de bonus" na primeira vez. Isso é esperado e inofensivo.
	uint64_t battlepassLastFreeShuffle = 0;
	propStreamBattlepass.read<uint64_t>(battlepassLastFreeShuffle);
	player->battlepass->setLastFreeShuffle(static_cast<time_t>(battlepassLastFreeShuffle));

	if (!player->setVocation(result->getNumber<uint16_t>("vocation"))) {
		std::cout << "[Error - IOLoginData::loadPlayer] " << player->name << " has Vocation ID " << result->getNumber<uint16_t>("vocation") << " which doesn't exist" << std::endl;
		return false;
	}

	player->mana = result->getNumber<uint32_t>("mana");
	player->manaMax = result->getNumber<uint32_t>("manamax");
	player->magLevel = result->getNumber<uint32_t>("maglevel");

	uint64_t nextManaCount = player->vocation->getReqMana(player->magLevel + 1);
	uint64_t manaSpent = result->getNumber<uint64_t>("manaspent");
	if (manaSpent > nextManaCount) {
		manaSpent = 0;
	}

	player->manaSpent = manaSpent;
	player->magLevelPercent = Player::getPercentLevel(player->manaSpent, nextManaCount);

	player->health = result->getNumber<int32_t>("health");
	player->healthMax = result->getNumber<int32_t>("healthmax");

	player->defaultOutfit.lookType = result->getNumber<uint16_t>("looktype");
	player->defaultOutfit.lookHead = result->getNumber<uint16_t>("lookhead");
	player->defaultOutfit.lookBody = result->getNumber<uint16_t>("lookbody");
	player->defaultOutfit.lookLegs = result->getNumber<uint16_t>("looklegs");
	player->defaultOutfit.lookFeet = result->getNumber<uint16_t>("lookfeet");
	player->defaultOutfit.lookAddons = result->getNumber<uint16_t>("lookaddons");
	player->currentOutfit = player->defaultOutfit;
	player->direction = static_cast<Direction> (result->getNumber<uint16_t>("direction"));

	if (g_game.getWorldType() != WORLD_TYPE_PVP_ENFORCED) {
		const time_t skullSeconds = result->getNumber<time_t>("skulltime") - std::time(nullptr);
		if (skullSeconds > 0) {
			player->skullTicks = skullSeconds;

			uint16_t skull = result->getNumber<uint16_t>("skull");
			if (skull == SKULL_RED) {
				player->skull = SKULL_RED;
			} else if (skull == SKULL_BLACK) {
				player->skull = SKULL_BLACK;
			}
		}
		player->updateSkullTicks();
	}	

	player->loginPosition.x = result->getNumber<uint16_t>("posx");
	player->loginPosition.y = result->getNumber<uint16_t>("posy");
	player->loginPosition.z = result->getNumber<uint16_t>("posz");

    {
        uint32_t maxLength = std::max(
            g_config.getNumber(ConfigManager::FRAG_THIRD_LIMIT),
            std::max(
                g_config.getNumber(ConfigManager::FRAG_SECOND_LIMIT),
                g_config.getNumber(ConfigManager::FRAG_LIMIT)
            )
        );
        time_t timeLimit = time(nullptr) - maxLength;

        time_t fragResetTime = 0;
        if (!g_game.isOpenPvp()) {
            DBResult_ptr resetResult = db.storeQuery("SELECT `value` FROM `server_config` WHERE `config` = 'frag_reset_timestamp' LIMIT 1");
            if (resetResult) {
                fragResetTime = std::stol(resetResult->getString("value"));
            }
        }

        const auto loadKills = [&](const std::string& unavengedExpr, bool withPercent) {
            if (withPercent) {
                return db.storeQuery(fmt::format(
                    "SELECT k.`kill_id` AS targetguid, k.`date`, {:s} AS unavenged, "
                    "COALESCE(p.`name`, '') AS target_name, COALESCE(p.`level`, 0) AS target_level, "
                    "COALESCE(k.`percent`, 100) AS percent "
                    "FROM `player_killers` k "
                    "LEFT JOIN `players` p ON p.`id` = k.`kill_id` "
                    "WHERE k.`player_id` = {:d} AND k.`unjustified` = 1 AND k.`war` = 0 AND k.`date` >= {:d} "
                    "ORDER BY k.`date` ASC",
                    unavengedExpr, player->getGUID(), timeLimit));
            }
            return db.storeQuery(fmt::format(
                "SELECT k.`kill_id` AS targetguid, k.`date`, {:s} AS unavenged, "
                "COALESCE(p.`name`, '') AS target_name, COALESCE(p.`level`, 0) AS target_level, "
                "100 AS percent "
                "FROM `player_killers` k "
                "LEFT JOIN `players` p ON p.`id` = k.`kill_id` "
                "WHERE k.`player_id` = {:d} AND k.`unjustified` = 1 AND k.`war` = 0 AND k.`date` >= {:d} "
                "ORDER BY k.`date` ASC",
                unavengedExpr, player->getGUID(), timeLimit));
        };

        DBResult_ptr killResult = loadKills("k.`unavenged`", true);
        if (!killResult) {
            killResult = loadKills("k.`unjustified`", true);
        }
        if (!killResult) {
            killResult = loadKills("k.`unjustified`", false);
        }
        if (killResult) {
            do {
                time_t fragDate = killResult->getNumber<time_t>("date");
                if (fragDate < fragResetTime) {
                    continue;
                }

                bool unavenged = killResult->getNumber<uint8_t>("unavenged") != 0;
                player->unjustifiedKills.emplace_back(
                    killResult->getNumber<uint32_t>("targetguid"),
                    fragDate,
                    unavenged,
                    killResult->getString("target_name"),
                    killResult->getNumber<uint16_t>("target_level"),
                    killResult->getNumber<double>("percent"));
            } while (killResult->next());
        }
    }


	player->lastLoginSaved = result->getNumber<time_t>("lastlogin");
	player->lastLogout = result->getNumber<time_t>("lastlogout");

	player->offlineTrainingTime = result->getNumber<int32_t>("offlinetraining_time") * 1000;
	player->offlineTrainingSkill = result->getNumber<int32_t>("offlinetraining_skill");

	Town* town = g_game.map.towns.getTown(result->getNumber<uint32_t>("town_id"));
	if (!town) {
		std::cout << "[Error - IOLoginData::loadPlayer] " << player->name << " has Town ID " << result->getNumber<uint32_t>("town_id") << " which doesn't exist" << std::endl;
		return false;
	}

	player->town = town;

	const Position& loginPos = player->loginPosition;
	if (loginPos.x == 0 && loginPos.y == 0 && loginPos.z == 0) {
		player->loginPosition = player->getTemplePosition();
	}

	player->staminaMinutes = result->getNumber<uint16_t>("stamina");

	static const std::string skillNames[] = {"skill_fist", "skill_club", "skill_sword", "skill_axe", "skill_dist", "skill_shielding", "skill_fishing"};
	static const std::string skillNameTries[] = {"skill_fist_tries", "skill_club_tries", "skill_sword_tries", "skill_axe_tries", "skill_dist_tries", "skill_shielding_tries", "skill_fishing_tries"};
	static constexpr size_t size = sizeof(skillNames) / sizeof(std::string);
	for (uint8_t i = 0; i < size; ++i) {
		uint16_t skillLevel = result->getNumber<uint16_t>(skillNames[i]);
		uint64_t skillTries = result->getNumber<uint64_t>(skillNameTries[i]);
		uint64_t nextSkillTries = player->vocation->getReqSkillTries(i, skillLevel + 1);
		if (skillTries > nextSkillTries) {
			skillTries = 0;
		}

		player->skills[i].level = skillLevel;
		player->skills[i].tries = skillTries;
		player->skills[i].percent = Player::getPercentLevel(skillTries, nextSkillTries);
	}

	static const std::string charStatNames[] = {"stat_str", "stat_int", "stat_dex", "stat_vit", "stat_spr", "stat_wis"};
	for (auto i = 0; i < CHARSTAT_LAST + 1; ++i) {
		player->charStats[i] = result->getNumber<int16_t>(charStatNames[i]);
	}

	if ((result = db.storeQuery(fmt::format("SELECT `guild_id`, `rank_id`, `nick`, `contribution` FROM `guild_members` WHERE `player_id` = {:d}", player->getGUID())))) {
		uint32_t guildId = result->getNumber<uint32_t>("guild_id");
		uint32_t playerRankId = result->getNumber<uint32_t>("rank_id");
		uint64_t contribution = result->getNumber<uint64_t>("contribution");
		player->guildNick = result->getString("nick");

		Guild* guild = g_game.getGuild(guildId);

		if (guild) {
			player->guild = guild;
			player->addGuildContribution(contribution);
			GuildRank_ptr rank = guild->getRankById(playerRankId);
			if (!rank) {
				if ((result = db.storeQuery(fmt::format("SELECT `id`, `name`, `permissions`, `default` FROM `guild_ranks` WHERE `id` = {:d}", playerRankId)))) {
					guild->addRank(result->getNumber<uint32_t>("id"), result->getString("name"), result->getNumber<int32_t>("permissions"), result->getNumber<uint16_t>("default"));
				}

				rank = guild->getRankById(playerRankId);
				if (!rank) {
					player->guild = nullptr;
				}
			}

			player->guildRank = rank;

		}
	}

	if ((result = db.storeQuery(fmt::format("SELECT `player_id`, `name` FROM `player_spells` WHERE `player_id` = {:d}", player->getGUID())))) {
		do {
			player->learnedInstantSpellList.emplace_front(result->getString("name"));
		} while (result->next());
	}

	//load inventory items
	ItemMap itemMap;

	if ((result = db.storeQuery(fmt::format("SELECT `pid`, `sid`, `itemtype`, `count`, `attributes` FROM `player_items` WHERE `player_id` = {:d} ORDER BY `sid` DESC", player->getGUID())))) {
		loadItems(itemMap, result);

		for (ItemMap::const_reverse_iterator it = itemMap.rbegin(), end = itemMap.rend(); it != end; ++it) {
			const std::pair<Item*, int32_t>& pair = it->second;
			Item* item = pair.first;
			int32_t pid = pair.second;
			if (pid >= CONST_SLOT_FIRST && pid <= CONST_SLOT_LAST) {
				player->internalAddThing(pid, item);
			} else {
				ItemMap::const_iterator it2 = itemMap.find(pid);
				if (it2 == itemMap.end()) {
					continue;
				}

				Container* container = it2->second.first->getContainer();
				if (container) {
					container->internalAddThing(item);
				}
			}
		}
	}

	//load depot items
	itemMap.clear();

	if ((result = db.storeQuery(fmt::format("SELECT `pid`, `sid`, `itemtype`, `count`, `attributes` FROM `player_depotitems` WHERE `player_id` = {:d} ORDER BY `sid` DESC", player->getGUID())))) {
		loadItems(itemMap, result);

		for (ItemMap::const_reverse_iterator it = itemMap.rbegin(), end = itemMap.rend(); it != end; ++it) {
			const std::pair<Item*, int32_t>& pair = it->second;
			Item* item = pair.first;

			int32_t pid = pair.second;

			static constexpr int32_t HOME_DEPOT_ID = 80;
			static constexpr int32_t GLOBAL_DEPOT_ID = 81;

			if ((pid >= 0 && pid < 100) || pid == HOME_DEPOT_ID || pid == GLOBAL_DEPOT_ID) {
				DepotChest* depotChest = player->getDepotChest(pid, true);
				if (depotChest) {
					depotChest->internalAddThing(item);
				}
			} else {
				ItemMap::const_iterator it2 = itemMap.find(pid);
				if (it2 == itemMap.end()) {
					continue;
				}

				Container* container = it2->second.first->getContainer();
				if (container) {
					container->internalAddThing(item);
				}
			}
		}
	}

	//load inbox items
	itemMap.clear();

	if ((result = db.storeQuery(fmt::format("SELECT `pid`, `sid`, `itemtype`, `count`, `attributes` FROM `player_inboxitems` WHERE `player_id` = {:d} ORDER BY `sid` DESC", player->getGUID())))) {
		loadItems(itemMap, result);

		for (ItemMap::const_reverse_iterator it = itemMap.rbegin(), end = itemMap.rend(); it != end; ++it) {
			const std::pair<Item*, int32_t>& pair = it->second;
			Item* item = pair.first;
			int32_t pid = pair.second;

			if (pid >= 0 && pid < 100) {
				player->getInbox()->internalAddThing(item);
			} else {
				ItemMap::const_iterator it2 = itemMap.find(pid);

				if (it2 == itemMap.end()) {
					continue;
				}

				Container* container = it2->second.first->getContainer();
				if (container) {
					container->internalAddThing(item);
				}
			}
		}
	}

	//load store inbox items
	itemMap.clear();

	if ((result = db.storeQuery(fmt::format("SELECT `pid`, `sid`, `itemtype`, `count`, `attributes` FROM `player_storeinboxitems` WHERE `player_id` = {:d} ORDER BY `sid` DESC", player->getGUID())))) {
		loadItems(itemMap, result);

		for (ItemMap::const_reverse_iterator it = itemMap.rbegin(), end = itemMap.rend(); it != end; ++it) {
			const std::pair<Item*, int32_t>& pair = it->second;
			Item* item = pair.first;
			int32_t pid = pair.second;

			if (pid >= 0 && pid < 100) {
				player->getStoreInbox()->internalAddThing(item);
			} else {
				ItemMap::const_iterator it2 = itemMap.find(pid);

				if (it2 == itemMap.end()) {
					continue;
				}

				Container* container = it2->second.first->getContainer();
				if (container) {
					container->internalAddThing(item);
				}
			}
		}
	}

	//load storage map
	if ((result = db.storeQuery(fmt::format("SELECT `key`, `value` FROM `player_storage` WHERE `player_id` = {:d}", player->getGUID())))) {
		do {
			player->addStorageValue(result->getNumber<uint32_t>("key"), result->getNumber<int32_t>("value"), true);
		} while (result->next());
	}

	int32_t storedPvpMode = -1;
	if (player->getStorageValue(15108, storedPvpMode) && storedPvpMode >= PVP_MODE_DOVE && storedPvpMode <= PVP_MODE_RED_FIST) {
		player->pvpMode = static_cast<pvpMode_t>(storedPvpMode);
	}

	int32_t storedSecure = -1;
	if (player->getStorageValue(15109, storedSecure) && storedSecure >= 0) {
		player->secureMode = storedSecure != 0;
	}

	//load vip list
	if ((result = db.storeQuery(fmt::format("SELECT `player_id` FROM `account_viplist` WHERE `account_id` = {:d}", player->getAccount())))) {
		do {
			player->addVIPInternal(result->getNumber<uint32_t>("player_id"));
		} while (result->next());
	}

	std::ostringstream inboxQuery;
	 inboxQuery << "SELECT inbox.id, inbox.target_id, inbox.guild_id, inbox.date, inbox.type, inbox.text, inbox.finished ";
	 inboxQuery << "FROM guilds_inbox AS inbox ";
	 inboxQuery << "JOIN guilds_player_inbox AS p_inbox ON inbox.id = p_inbox.inbox_id ";
	 inboxQuery << "WHERE p_inbox.player_id = {:d} ORDER BY inbox.date DESC;";

	if ((result = db.storeQuery(fmt::format(inboxQuery.str(), player->getGUID())))) {
		do {
			std::string text = result->getString("text");
			player->addInboxMessage(result->getNumber<uint32_t>("id"), result->getNumber<time_t>("date"), result->getNumber<uint16_t>("type"), text, result->getNumber<uint16_t>("finished"), result->getNumber<uint32_t>("target_id"), result->getNumber<uint32_t>("guild_id"));
		} while (result->next());
	}

	player->updateBaseSpeed();
	player->updateInventoryWeight();
	player->updateItemsLight(true);
	return true;
}

bool IOLoginData::saveItems(const Player* player, const ItemBlockList& itemList, DBInsert& query_insert, PropWriteStream& propWriteStream, std::map<Container*, int>& openContainers)
{
	using ContainerBlock = std::pair<Container*, int32_t>;
	std::list<ContainerBlock> queue;

	int32_t runningId = 100;

	Database& db = Database::getInstance();
	for (const auto& itemPair : itemList) { // Renomeado de 'it' para 'itemPair' para evitar conflitos
		int32_t pid = itemPair.first;
		Item* item = itemPair.second;
		++runningId;

		if (Container* container = item->getContainer()) {
			auto openIt = openContainers.find(container); // Renomeado de 'it' para 'openIt' para evitar conflitos
			if (openIt == openContainers.end()) {
				container->resetAutoOpen();
			} else {
				container->setAutoOpen(openIt->second);
			}
			queue.emplace_back(container, runningId);
		}

		propWriteStream.clear();
		item->serializeAttr(propWriteStream);

		size_t attributesSize;
		const char* attributes = propWriteStream.getStream(attributesSize);

		if (!query_insert.addRow(fmt::format("{:d}, {:d}, {:d}, {:d}, {:d}, {:s}", player->getGUID(), pid, runningId, item->getID(), item->getSubType(), db.escapeBlob(attributes, attributesSize)))) {
			return false;
		}
	}

	while (!queue.empty()) {
		const ContainerBlock& cb = queue.front();
		Container* container = cb.first;
		int32_t parentId = cb.second;
		queue.pop_front();

		for (Item* item : container->getItemList()) {
			++runningId;

			Container* subContainer = item->getContainer();
			if (subContainer) {
				auto openSubIt = openContainers.find(subContainer); // Renomeado de 'it' para 'openSubIt' para evitar conflitos
				if (openSubIt == openContainers.end()) {
					subContainer->resetAutoOpen();
				} else {
					subContainer->setAutoOpen(openSubIt->second);
				}
				queue.emplace_back(subContainer, runningId);
			}

			propWriteStream.clear();
			item->serializeAttr(propWriteStream);

			size_t attributesSize;
			const char* attributes = propWriteStream.getStream(attributesSize);

			if (!query_insert.addRow(fmt::format("{:d}, {:d}, {:d}, {:d}, {:d}, {:s}", player->getGUID(), parentId, runningId, item->getID(), item->getSubType(), db.escapeBlob(attributes, attributesSize)))) {
				return false;
			}
		}
	}
	return query_insert.execute();
}


bool IOLoginData::savePlayer(Player* player, std::stringstream* saveFile, bool dumpOnly)
{
	if (player->getHealth() <= 0) {
		player->changeHealth(1);
	}

	Database& db = Database::getInstance();
	auto runSql = [&](const std::string& sql) -> bool {
		if (saveFile && !sql.empty()) {
			*saveFile << sql << ";\n";
		}
		if (dumpOnly) {
			return true;
		}
		return db.executeQuery(sql);
	};

	if (!dumpOnly) {
		DBResult_ptr result = db.storeQuery(fmt::format("SELECT `save` FROM `players` WHERE `id` = {:d}", player->getGUID()));
		if (!result) {
			return false;
		}

		if (result->getNumber<uint16_t>("save") == 0) {
			return runSql(fmt::format("UPDATE `players` SET `lastlogin` = {:d}, `lastip` = {:d} WHERE `id` = {:d}", player->lastLoginSaved, player->lastIP, player->getGUID()));
		}
	}

	//serialize conditions
	PropWriteStream propWriteStream;
	for (Condition* condition : player->conditions) {
		if (condition->getType() == CONDITION_INFIGHT) {
			continue;
		}
		if (condition->isPersistent()) {
			condition->serialize(propWriteStream);
			propWriteStream.write<uint8_t>(CONDITIONATTR_END);
		}
	}

	size_t conditionsSize;
	const char* conditions = propWriteStream.getStream(conditionsSize);


	//serialize battlepass
	PropWriteStream propWriteStreamBattlepass;
	propWriteStreamBattlepass.write<uint32_t>(player->battlepass->getExperience());
	propWriteStreamBattlepass.write<uint16_t>(player->battlepass->getLevel());
	propWriteStreamBattlepass.write<bool>(player->battlepass->hasPremium());

	BattlePassPlayerDataMap battlepassData = player->battlepass->getBattlepass();
	propWriteStreamBattlepass.write<uint8_t>(battlepassData.size());

	for (auto& itBattlepassType : battlepassData) {
		propWriteStreamBattlepass.write<uint8_t>(itBattlepassType.first);
		propWriteStreamBattlepass.write<uint8_t>(itBattlepassType.second.size());
		for (auto& itBattlepass : itBattlepassType.second) {
			propWriteStreamBattlepass.write<uint16_t>(itBattlepass.id);
			propWriteStreamBattlepass.write<uint64_t>(itBattlepass.cooldown);
			propWriteStreamBattlepass.write<uint32_t>(itBattlepass.amount);
			propWriteStreamBattlepass.write<uint8_t>(itBattlepass.shuffled ? 1 : 0);
			if (itBattlepass.data->value.has_value())
			{
				const auto& valueType = itBattlepass.data->value.type();
				if (valueType == typeid(uint16_t)) {
					propWriteStreamBattlepass.write<uint8_t>(ItemAttributesStruct::Type::INTEGER);
					propWriteStreamBattlepass.write<uint16_t>(std::any_cast<uint16_t>(itBattlepass.data->value));
				} else if (valueType == typeid(std::string)) {
					propWriteStreamBattlepass.write<uint8_t>(ItemAttributesStruct::Type::STRING);
					propWriteStreamBattlepass.writeString(std::any_cast<std::string>(itBattlepass.data->value));
				}
			}
			else
			{
				propWriteStreamBattlepass.write<uint8_t>(0);
			}
		}
	}

	// LINHA NOVA — tem que ser a ULTIMA coisa escrita no stream, depois de tudo:
	propWriteStreamBattlepass.write<uint64_t>(static_cast<uint64_t>(player->battlepass->getLastFreeShuffle()));

	size_t battlepassSize;
	const char* battlepass = propWriteStreamBattlepass.getStream(battlepassSize);


	//First, an UPDATE query to write the player itself
	std::ostringstream query;
	query << "UPDATE `players` SET ";
	query << "`level` = " << player->level << ',';
	query << "`group_id` = " << player->group->id << ',';
	query << "`vocation` = " << player->getVocationId() << ',';
	query << "`health` = " << player->health << ',';
	query << "`healthmax` = " << player->healthMax << ',';
	query << "`experience` = " << player->experience << ',';
	query << "`lookbody` = " << static_cast<uint32_t>(player->defaultOutfit.lookBody) << ',';
	query << "`lookfeet` = " << static_cast<uint32_t>(player->defaultOutfit.lookFeet) << ',';
	query << "`lookhead` = " << static_cast<uint32_t>(player->defaultOutfit.lookHead) << ',';
	query << "`looklegs` = " << static_cast<uint32_t>(player->defaultOutfit.lookLegs) << ',';
	query << "`looktype` = " << player->defaultOutfit.lookType << ',';
	query << "`lookaddons` = " << static_cast<uint32_t>(player->defaultOutfit.lookAddons) << ',';
	query << "`maglevel` = " << player->magLevel << ',';
	query << "`mana` = " << player->mana << ',';
	query << "`manamax` = " << player->manaMax << ',';
	query << "`manaspent` = " << player->manaSpent << ',';
	query << "`soul` = " << static_cast<uint16_t>(player->soul) << ',';
	query << "`town_id` = " << player->town->getID() << ',';

	const Position& loginPosition = player->getLoginPosition();
	query << "`posx` = " << loginPosition.getX() << ',';
	query << "`posy` = " << loginPosition.getY() << ',';
	query << "`posz` = " << loginPosition.getZ() << ',';

	query << "`cap` = " << (player->capacity / 100) << ',';
	query << "`sex` = " << static_cast<uint16_t>(player->sex) << ',';

	if (player->lastLoginSaved != 0) {
		query << "`lastlogin` = " << player->lastLoginSaved << ',';
	}

	if (player->lastIP != 0) {
		query << "`lastip` = " << player->lastIP << ',';
	}

	query << "`conditions` = " << db.escapeBlob(conditions, conditionsSize) << ',';
	query << "`battlepass` = " << db.escapeBlob(battlepass, battlepassSize) << ',';

	if (g_game.getWorldType() != WORLD_TYPE_PVP_ENFORCED) {
		int64_t skullTime = 0;

		if (player->skullTicks > 0) {
			skullTime = time(nullptr) + player->skullTicks;
		}
		query << "`skulltime` = " << skullTime << ',';

		Skulls_t skull = SKULL_NONE;
		if (player->skull == SKULL_RED) {
			skull = SKULL_RED;
		} else if (player->skull == SKULL_BLACK) {
			skull = SKULL_BLACK;
		}
		query << "`skull` = " << static_cast<int64_t>(skull) << ',';
	}

	query << "`lastlogout` = " << player->getLastLogout() << ',';
	query << "`balance` = " << player->bankBalance << ',';
	query << "`offlinetraining_time` = " << player->getOfflineTrainingTime() / 1000 << ',';
	query << "`offlinetraining_skill` = " << player->getOfflineTrainingSkill() << ',';
	query << "`stamina` = " << player->getStaminaMinutes() << ',';

	query << "`skill_fist` = " << player->skills[SKILL_FIST].level << ',';
	query << "`skill_fist_tries` = " << player->skills[SKILL_FIST].tries << ',';
	query << "`skill_club` = " << player->skills[SKILL_CLUB].level << ',';
	query << "`skill_club_tries` = " << player->skills[SKILL_CLUB].tries << ',';
	query << "`skill_sword` = " << player->skills[SKILL_SWORD].level << ',';
	query << "`skill_sword_tries` = " << player->skills[SKILL_SWORD].tries << ',';
	query << "`skill_axe` = " << player->skills[SKILL_AXE].level << ',';
	query << "`skill_axe_tries` = " << player->skills[SKILL_AXE].tries << ',';
	query << "`skill_dist` = " << player->skills[SKILL_DISTANCE].level << ',';
	query << "`skill_dist_tries` = " << player->skills[SKILL_DISTANCE].tries << ',';
	query << "`skill_shielding` = " << player->skills[SKILL_SHIELD].level << ',';
	query << "`skill_shielding_tries` = " << player->skills[SKILL_SHIELD].tries << ',';
	query << "`skill_fishing` = " << player->skills[SKILL_FISHING].level << ',';
	query << "`skill_fishing_tries` = " << player->skills[SKILL_FISHING].tries << ',';
	query << "`direction` = " << static_cast<int16_t> (player->getDirection()) << ',';
	query << "`stat_str` = " << static_cast<int16_t>(player->charStats[CHARSTAT_STRENGTH]) << ',';
	query << "`stat_int` = " << static_cast<int16_t>(player->charStats[CHARSTAT_INTELLIGENCE]) << ',';
	query << "`stat_dex` = " << static_cast<int16_t>(player->charStats[CHARSTAT_DEXTERITY]) << ',';
	query << "`stat_vit` = " << static_cast<int16_t>(player->charStats[CHARSTAT_VITALITY]) << ',';
	query << "`stat_spr` = " << static_cast<int16_t>(player->charStats[CHARSTAT_SPIRIT]) << ',';
	query << "`stat_wis` = " << static_cast<int16_t>(player->charStats[CHARSTAT_WISDOM]) << ',';

	if (!player->isOffline()) {
		query << "`onlinetime` = `onlinetime` + " << (time(nullptr) - player->lastLoginSaved) << ',';
	}
	query << "`blessings` = " << player->blessings.to_ulong();
	query << " WHERE `id` = " << player->getGUID();

	DBTransaction transaction;
	if (!dumpOnly && !transaction.begin()) {
		return false;
	}

	if (!runSql(query.str())) {
		return false;
	}

	// learned spells
	if (!runSql(fmt::format("DELETE FROM `player_spells` WHERE `player_id` = {:d}", player->getGUID()))) {
		return false;
	}

	DBInsert spellsQuery("INSERT INTO `player_spells` (`player_id`, `name` ) VALUES ");
	spellsQuery.setDump(saveFile, dumpOnly);
	for (const std::string& spellName : player->learnedInstantSpellList) {
		if (!spellsQuery.addRow(fmt::format("{:d}, {:s}", player->getGUID(), db.escapeString(spellName)))) {
			return false;
		}
	}

	if (!spellsQuery.execute()) {
		return false;
	}

	//item saving
	std::map<Container*, int> openContainers;
	for (auto container : player->getOpenContainers()) {
		if (!container.second.container) continue;
		openContainers[container.second.container] = container.first;
	}
	if (!runSql(fmt::format("DELETE FROM `player_items` WHERE `player_id` = {:d}", player->getGUID()))) {
		return false;
	}

	DBInsert itemsQuery("INSERT INTO `player_items` (`player_id`, `pid`, `sid`, `itemtype`, `count`, `attributes`) VALUES ");
	itemsQuery.setDump(saveFile, dumpOnly);

	ItemBlockList itemList;
	for (int32_t slotId = CONST_SLOT_FIRST; slotId <= CONST_SLOT_LAST; ++slotId) {
		Item* item = player->inventory[slotId];
		if (item) {
			itemList.emplace_back(slotId, item);
		}
	}

	if (!saveItems(player, itemList, itemsQuery, propWriteStream, openContainers)) {
		return false;
	}

	if (player->lastDepotId != -1) {
		//save depot items
		if (!runSql(fmt::format("DELETE FROM `player_depotitems` WHERE `player_id` = {:d}", player->getGUID()))) {
			return false;
		}

		DBInsert depotQuery("INSERT INTO `player_depotitems` (`player_id`, `pid`, `sid`, `itemtype`, `count`, `attributes`) VALUES ");
		depotQuery.setDump(saveFile, dumpOnly);
		itemList.clear();

		for (const auto& it : player->depotChests) {
			for (Item* item : it.second->getItemList()) {
				itemList.emplace_back(it.first, item);
			}
		}

			if (!saveItems(player, itemList, depotQuery, propWriteStream, openContainers)) {
			return false;
		}
	}

	//save inbox items
	if (!runSql(fmt::format("DELETE FROM `player_inboxitems` WHERE `player_id` = {:d}", player->getGUID()))) {
		return false;
	}

	DBInsert inboxQuery("INSERT INTO `player_inboxitems` (`player_id`, `pid`, `sid`, `itemtype`, `count`, `attributes`) VALUES ");
	inboxQuery.setDump(saveFile, dumpOnly);
	itemList.clear();

	for (Item* item : player->getInbox()->getItemList()) {
		itemList.emplace_back(0, item);
	}

	if (!saveItems(player, itemList, inboxQuery, propWriteStream, openContainers)) {
		return false;
	}

	//save store inbox items
	if (!runSql(fmt::format("DELETE FROM `player_storeinboxitems` WHERE `player_id` = {:d}", player->getGUID()))) {
		return false;
	}

	DBInsert storeInboxQuery("INSERT INTO `player_storeinboxitems` (`player_id`, `pid`, `sid`, `itemtype`, `count`, `attributes`) VALUES ");
	storeInboxQuery.setDump(saveFile, dumpOnly);
	itemList.clear();

	for (Item* item : player->getStoreInbox()->getItemList()) {
		itemList.emplace_back(0, item);
	}

	if (!saveItems(player, itemList, storeInboxQuery, propWriteStream, openContainers)) {
		return false;
	}

	if (!runSql(fmt::format("DELETE FROM `player_storage` WHERE `player_id` = {:d}", player->getGUID()))) {
		return false;
	}

	DBInsert storageQuery("INSERT INTO `player_storage` (`player_id`, `key`, `value`) VALUES ");
	storageQuery.setDump(saveFile, dumpOnly);
	player->genReservedStorageRange();

	for (const auto& it : player->storageMap) {
		if (!storageQuery.addRow(fmt::format("{:d}, {:d}, {:d}", player->getGUID(), it.first, it.second))) {
			return false;
		}
	}

	if (!storageQuery.execute()) {
		return false;
	}

	if (!runSql(fmt::format("UPDATE `guild_members` SET `contribution` = {:d} WHERE `player_id` = {:d}", player->getGuildContribution(), player->getGUID()))) {
		return false;
	}

	if (dumpOnly) {
		return true;
	}

	//End the transaction
	return transaction.commit();
}

std::string IOLoginData::getNameByGuid(uint32_t guid)
{
	DBResult_ptr result = Database::getInstance().storeQuery(fmt::format("SELECT `name` FROM `players` WHERE `id` = {:d}", guid));
	if (!result) {
		return std::string();
	}
	return result->getString("name");
}

uint32_t IOLoginData::getGuidByName(const std::string& name)
{
	Database& db = Database::getInstance();

	DBResult_ptr result = db.storeQuery(fmt::format("SELECT `id` FROM `players` WHERE `name` = {:s}", db.escapeString(name)));
	if (!result) {
		return 0;
	}
	return result->getNumber<uint32_t>("id");
}

bool IOLoginData::getGuidByNameEx(uint32_t& guid, bool& specialVip, std::string& name)
{
	Database& db = Database::getInstance();

	DBResult_ptr result = db.storeQuery(fmt::format("SELECT `name`, `id`, `group_id`, `account_id` FROM `players` WHERE `name` = {:s}", db.escapeString(name)));
	if (!result) {
		return false;
	}

	name = result->getString("name");
	guid = result->getNumber<uint32_t>("id");
	Group* group = g_game.groups.getGroup(result->getNumber<uint16_t>("group_id"));

	uint64_t flags;
	if (group) {
		flags = group->flags;
	} else {
		flags = 0;
	}

	specialVip = (flags & PlayerFlag_SpecialVIP) != 0;
	return true;
}

bool IOLoginData::formatPlayerName(std::string& name)
{
	Database& db = Database::getInstance();

	DBResult_ptr result = db.storeQuery(fmt::format("SELECT `name` FROM `players` WHERE `name` = {:s}", db.escapeString(name)));
	if (!result) {
		return false;
	}

	name = result->getString("name");
	return true;
}

void IOLoginData::loadItems(ItemMap& itemMap, DBResult_ptr result)
{
	do {
		uint32_t sid = result->getNumber<uint32_t>("sid");
		uint32_t pid = result->getNumber<uint32_t>("pid");
		uint16_t type = result->getNumber<uint16_t>("itemtype");
		uint16_t count = result->getNumber<uint16_t>("count");

		unsigned long attrSize;
		const char* attr = result->getStream("attributes", attrSize);

		PropStream propStream;
		propStream.init(attr, attrSize);

		Item* item = Item::CreateItem(type, count);
		if (item) {
			if (!item->unserializeAttr(propStream)) {
				std::cout << "WARNING: Serialize error in IOLoginData::loadItems" << std::endl;
			}

			std::pair<Item*, uint32_t> pair(item, pid);
			itemMap[sid] = pair;
		}
	} while (result->next());
}

void IOLoginData::increaseBankBalance(uint32_t guid, uint64_t bankBalance)
{
	Database::getInstance().executeQuery(fmt::format("UPDATE `players` SET `balance` = `balance` + {:d} WHERE `id` = {:d}", bankBalance, guid));
}

bool IOLoginData::hasBiddedOnHouse(uint32_t guid)
{
	Database& db = Database::getInstance();
	return db.storeQuery(fmt::format("SELECT `id` FROM `houses` WHERE `highest_bidder` = {:d} LIMIT 1", guid)).get() != nullptr;
}

std::forward_list<VIPEntry> IOLoginData::getVIPEntries(uint32_t accountId)
{
	std::forward_list<VIPEntry> entries;

	DBResult_ptr result = Database::getInstance().storeQuery(fmt::format("SELECT `player_id`, (SELECT `name` FROM `players` WHERE `id` = `player_id`) AS `name`, `description`, `icon`, `notify` FROM `account_viplist` WHERE `account_id` = {:d}", accountId));
	if (result) {
		do {
			entries.emplace_front(
				result->getNumber<uint32_t>("player_id"),
				result->getString("name"),
				result->getString("description"),
				result->getNumber<uint32_t>("icon"),
				result->getNumber<uint16_t>("notify") != 0
			);
		} while (result->next());
	}
	return entries;
}

void IOLoginData::addVIPEntry(uint32_t accountId, uint32_t guid, const std::string& description, uint32_t icon, bool notify)
{
	Database& db = Database::getInstance();
	db.executeQuery(fmt::format("INSERT INTO `account_viplist` (`account_id`, `player_id`, `description`, `icon`, `notify`) VALUES ({:d}, {:d}, {:s}, {:d}, {:d})", accountId, guid, db.escapeString(description), icon, notify));
}

void IOLoginData::editVIPEntry(uint32_t accountId, uint32_t guid, const std::string& description, uint32_t icon, bool notify)
{
	Database& db = Database::getInstance();
	db.executeQuery(fmt::format("UPDATE `account_viplist` SET `description` = {:s}, `icon` = {:d}, `notify` = {:d} WHERE `account_id` = {:d} AND `player_id` = {:d}", db.escapeString(description), icon, notify, accountId, guid));
}

void IOLoginData::removeVIPEntry(uint32_t accountId, uint32_t guid)
{
	Database::getInstance().executeQuery(fmt::format("DELETE FROM `account_viplist` WHERE `account_id` = {:d} AND `player_id` = {:d}", accountId, guid));
}

void IOLoginData::updatePremiumTime(uint32_t accountId, time_t endTime)
{
	Database::getInstance().executeQuery(fmt::format("UPDATE `myproject`.`accounts` SET `premium_ends_at` = {:d} WHERE `id` = {:d}", endTime, accountId));
	Database::getInstance().executeQuery(fmt::format("UPDATE `myproject1`.`accounts` SET `premium_ends_at` = {:d} WHERE `id` = {:d}", endTime, accountId));
	Database::getInstance().executeQuery(fmt::format("UPDATE `myproject2`.`accounts` SET `premium_ends_at` = {:d} WHERE `id` = {:d}", endTime, accountId));
}

bool IOLoginData::playerMail(std::string name, uint32_t townId, Item* item)
{
	Player* player = nullptr;
	if (g_game.getPlayerByNameWildcard(name, player) != RETURNVALUE_NOERROR) {
		return false;
	}

	if (townId == 0) {
		townId = player->getTown()->getID();
	}

	DepotChest* depot = player->getDepotChest(townId, true);
	if (depot) {
		Container* container = depot->getContainer();
		if (container) {
			ReturnValue ret = g_game.internalMoveItem(item->getParent(), container, INDEX_WHEREEVER, item, item->getItemCount(), nullptr);
			if (ret != RETURNVALUE_NOERROR) {
				if (item->getID() == ITEM_PARCEL) {
					g_game.transformItem(item, item->getID() + 1);
				}
			}
		}
	}

	return true;
}