// Copyright 2022 The Forgotten Server Authors. All rights reserved.
// Use of this source code is governed by the GPL-2.0 License that can be found in the LICENSE file.

#ifndef FS_PLAYER_H_4083D3D3A05B4EDE891B31BB720CD06F
#define FS_PLAYER_H_4083D3D3A05B4EDE891B31BB720CD06F

#include <vector>
#include "creature.h"
#include "container.h"
#include "cylinder.h"
#include "outfit.h"
#include "enums.h"
#include "vocation.h"
#include "protocolgame.h"
#include "party.h"
#include "inbox.h"
#include "depotchest.h"
#include "depotlocker.h"
#include "guild.h"
#include "groups.h"
#include "town.h"
#include "mounts.h"
#include "storeinbox.h"
#include "battlepass.h"
#include "auras.h"
#include "wings.h"
#include "shaders.h"

#include <bitset>
#include <unordered_map>

class House;
class NetworkMessage;
class Weapon;
class ProtocolGame;
class Npc;
class Party;
class SchedulerTask;
class Bed;
class Guild;
class Dungeon;

enum skillsid_t {
	SKILLVALUE_LEVEL = 0,
	SKILLVALUE_TRIES = 1,
	SKILLVALUE_PERCENT = 2,
};

enum fightMode_t : uint8_t {
	FIGHTMODE_ATTACK = 1,
	FIGHTMODE_BALANCED = 2,
	FIGHTMODE_DEFENSE = 3,
};

enum pvpMode_t : uint8_t {
	PVP_MODE_DOVE = 0,
	PVP_MODE_WHITE_HAND = 1,
	PVP_MODE_YELLOW_HAND = 2,
	PVP_MODE_RED_FIST = 3,
};

enum tradestate_t : uint8_t {
	TRADE_NONE,
	TRADE_INITIATED,
	TRADE_ACCEPT,
	TRADE_ACKNOWLEDGE,
	TRADE_TRANSFER,
};

struct Kill {
	uint32_t targetguid;
	time_t time;
	bool unavenged;
	std::string target_name;
	uint16_t target_level;
	double percent;

	Kill(uint32_t _targetguid, time_t _time, bool _unavenged, std::string _target_name, uint16_t _target_level, double _percent = 100.0) :
		targetguid(_targetguid), time(_time), unavenged(_unavenged), target_name(std::move(_target_name)), target_level(_target_level), percent(_percent) {}
};

struct VIPEntry {
	VIPEntry(uint32_t guid, std::string name, std::string description, uint32_t icon, bool notify) :
		guid(guid), name(std::move(name)), description(std::move(description)), icon(icon), notify(notify) {}

	uint32_t guid;
	std::string name;
	std::string description;
	uint32_t icon;
	bool notify;
};

struct OpenContainer {
	Container* container;
	uint16_t index;
};

struct OutfitEntry {
	constexpr OutfitEntry(uint16_t lookType, uint8_t addons) : lookType(lookType), addons(addons) {}

	uint16_t lookType;
	uint8_t addons;
};

static constexpr int16_t MINIMUM_SKILL_LEVEL = 10;

struct Skill {
	uint64_t tries = 0;
	uint16_t level = MINIMUM_SKILL_LEVEL;
	uint8_t percent = 0;
};

struct GuildInbox {
	uint32_t id;
	time_t date;
	uint8_t type;
	std::string text;
	bool finished;
	uint32_t targetId;
	uint32_t guildId;

	GuildInbox(uint32_t id, time_t date, uint8_t type, std::string& text, bool finished = false, uint32_t targetId = 0, uint32_t guildId = 0) :
		id(id), date(date), type(type), text(std::move(text)), finished(finished), targetId(targetId), guildId(guildId) {}
};

using MuteCountMap = std::map<uint32_t, uint32_t>;

// in order of added values, not by keys
class GuildInboxMap {
public:
	void insert(uint32_t key, const GuildInbox& value) {
		auto entry = data_map.try_emplace(key, value);
		if (entry.second) {
			insertion_order.push_back(key);
		}
	}

	bool contains(uint32_t key) const {
		return data_map.find(key) != data_map.end();
	}

	GuildInbox& get(uint32_t key) {
		return data_map.at(key);
	}

	const std::vector<uint32_t>& keys() const {
		return insertion_order;
	}

	const std::map<uint32_t, GuildInbox>& data() const {
		return data_map;
	}

	std::size_t size() const {
		return insertion_order.size();
	}

	typename std::vector<uint32_t>::const_iterator begin() const {
		return insertion_order.cbegin();
	}

	typename std::vector<uint32_t>::const_iterator end() const {
		return insertion_order.cend();
	}

private:
	std::map<uint32_t, GuildInbox> data_map;
	std::vector<uint32_t> insertion_order;
};

static constexpr int32_t PLAYER_MAX_SPEED = 12000;
static constexpr int32_t PLAYER_MIN_SPEED = 10;


struct Streaming
{
	public:
		CastState_t castState() const {
			return state;
		}

		void setState(CastState_t status) {
			state = status;
		}

		std::vector<uint32_t> getBanList() const {
			return banlist;
		}

		void banSpectator(uint32_t ip) {
			banlist.push_back(ip);
		}

		std::vector<uint32_t> getIpList() const {
			return iplist;
		}

		void updateIpList(uint32_t ip) {
			iplist.push_back(ip);
		}

		const std::string& getCastPassword() const {
			return password;
		}

		void setPassword(std::string newPassword) {
			password = std::move(newPassword);
		}

		Streaming() {
			state = CAST_STATE_OFF;
			password.clear();
			banlist.clear();
			iplist.clear();
			iplist.reserve(10);
		}

	private:
		CastState_t state;
		std::string password;
		std::vector<uint32_t> banlist;
		std::vector<uint32_t> iplist;
};

class Player final : public Creature, public Cylinder
{
	public:
	uint32_t getItemTypeCount(uint16_t itemId, int32_t subType = -1) const override;
	std::string getGuildName() const;
		explicit Player(ProtocolGame_ptr p);
		~Player();


		// non-copyable
		Player(const Player&) = delete;
		Player& operator=(const Player&) = delete;
		bool isPlayerWalking = false;

		Player* getPlayer() override {
			return this;
		}
		const Player* getPlayer() const override {
			return this;
		}

		void setID() override {
			if (id == 0) {
				id = playerAutoID++;
			}
		}

		bool isInEventZone() const {
			return inEventZone;
		}
		void setInEventZone(bool value) {
			inEventZone = value;
		}

		static MuteCountMap muteCountMap;

		const std::string& getName() const override {
			return name;
		}
		void setName(const std::string& name) {
			this->name = name;
		}
		const std::string& getNameDescription() const override {
			return name;
		}
		std::string getDescription(int32_t lookDistance) const override;

		CreatureType_t getType() const override {
			return CREATURETYPE_PLAYER;
		}

		
	  bool toggleWing(bool equip);  // Função para equipar/desequipar wing
      // bool toggleAura(uint8_t auraId, bool equip);  // Função para equipar/desequipar aura
		uint8_t getCurrentMount() const;
		void setCurrentMount(uint8_t mountId);
		void applySpeed();  // Declaração da função applySpeed
		bool isMounted() const
		{
			return defaultOutfit.lookMount != 0;
		}
		bool hasMount() const
		{
			return defaultOutfit.lookMount != 0;
		}
		bool hasAura() const
		{
			return defaultOutfit.lookAura != 0;
		}
		bool hasWings() const
		{
			return defaultOutfit.lookWings != 0;
		}
		bool hasShader() const
		{
			return defaultOutfit.lookShader != 0;
		}
		bool toggleMount(bool mount);
		bool tameMount(uint8_t mountId);
		bool untameMount(uint8_t mountId);
		bool hasMount(const Mount* mount) const;
		void dismount();
		bool hasWing(const Wing* wing) const;
		bool addWing(uint8_t wingId);
		bool removeWings(uint8_t wingId);
		bool removeAura(uint8_t auraId);
		uint8_t getCurrentAura() const;
		void setCurrentAura(uint8_t auraId);
		bool hasAura(const Aura* aura) const;
		bool addAura(uint8_t auraId);
		uint8_t getCurrentWing() const;
		void setCurrentWing(uint8_t wingId);
		bool hasShader(const Shader* shader) const;
		bool addShader(uint8_t shaderId);
		void sendFYIBox(const std::string& message) {
			if (client) {
				client->sendFYIBox(message);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendFYIBox(message);
				}
			}
		}

		void addSpectator(ProtocolGame* spectatorClient);
		void removeSpectator(ProtocolGame* spectatorClient, bool logout = true, bool remove = true);
		void eraseSpyer(ProtocolGame* spectatorClient);
		void stopCast();
		void setCastPassword(std::string password);
		CastState_t getCastingState() const;
		void setCasting(CastState_t castState = CAST_STATE_OFF);
		const std::string& getCastingPassword() const {
			return streaming.getCastPassword();
		}
		bool isSpectatorBanned(uint32_t ip) const;
		void banSpectator(uint32_t specId);
		uint32_t getSpectatorIpById(uint32_t specId);
		uint32_t getSpectatorsCount() const;
		void clearLiveCastInfo();
		void registerLiveCast();
		void unregisterLiveCast();
		void updateLiveCastInfo();
		ProtocolGame* getSpectatorByID(uint32_t id);

		void setSpyAdminActive(bool active) {
			spyAdminActive = active;
		}
		bool isSpyAdminActive() const {
			return spyAdminActive;
		}
		void forceLeaveCastWatch();

		mutable std::unordered_map<uint32_t, ProtocolGame*> cSpectators;
		uint32_t nextSpectator = 0;
		Streaming streaming;

		template<typename F>
		void forEachViewer(F fn) const {
			if (client) {
				fn(client.get());
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					fn(it.second);
				}
			}
		}

		void setGUID(uint32_t guid) {
			this->guid = guid;
		}
		uint32_t getGUID() const {
			return guid;
		}
		bool canSeeInvisibility() const override {
			return hasFlag(PlayerFlag_CanSenseInvisibility) || group->access;
		}

		void removeList() override;
		void addList() override;
		void kickPlayer(bool displayEffect);
		void setBannedBot();

		static uint64_t getExpForLevel(const uint64_t lv) {
			return (((lv - 6ULL) * lv + 17ULL) * lv - 12ULL) / 6ULL * 100ULL;
		}

		uint16_t getStaminaMinutes() const {
			return staminaMinutes;
		}

		bool addOfflineTrainingTries(skills_t skill, uint64_t tries);

		void addOfflineTrainingTime(int32_t addTime) {
			offlineTrainingTime = std::min<int32_t>(12 * 3600 * 1000, offlineTrainingTime + addTime);
		}
		void removeOfflineTrainingTime(int32_t removeTime) {
			offlineTrainingTime = std::max<int32_t>(0, offlineTrainingTime - removeTime);
		}
		int32_t getOfflineTrainingTime() const {
			return offlineTrainingTime;
		}

		int32_t getOfflineTrainingSkill() const {
			return offlineTrainingSkill;
		}
		void setOfflineTrainingSkill(int32_t skill) {
			offlineTrainingSkill = skill;
		}

		uint64_t getBankBalance() const {
			return bankBalance;
		}
		void setBankBalance(uint64_t balance) {
			bankBalance = balance;
		}

		Guild* getGuild() const {
			return guild;
		}
		void setGuild(Guild* guild);

		GuildRank_ptr getGuildRank() const {
			return guildRank;
		}
		void setGuildRank(GuildRank_ptr newGuildRank) {
			guildRank = newGuildRank;
		}

		bool isGuildMate(const Player* player) const;

		const std::string& getGuildNick() const {
			return guildNick;
		}
		void setGuildNick(std::string nick) {
			guildNick = nick;
		}

		bool isInWar(const Player* player) const;
		void addInboxMessage(uint32_t id, time_t date, uint8_t type, std::string& text, bool finished = false, uint32_t targetId = 0, uint32_t guildId = 0) {
			guildInbox.insert(id, GuildInbox(id, date, type, text, finished, targetId, guildId));
		}
		void finishInboxMessage(uint32_t id, bool updateDb = false);
		GuildInboxMap& getGuildInbox() {
			return guildInbox;
		}

		void setLastWalkthroughAttempt(int64_t walkthroughAttempt) {
			lastWalkthroughAttempt = walkthroughAttempt;
		}
		void setLastWalkthroughPosition(Position walkthroughPosition) {
			lastWalkthroughPosition = walkthroughPosition;
		}

		void sendExtendedOpcode(uint8_t opcode, const std::string &buffer)
		{
			if (client)
				client->sendExtendedOpcode(opcode, buffer);
		}
		Inbox* getInbox() const {
			return inbox;
		}

		StoreInbox* getStoreInbox() const {
			return storeInbox;
		}

		uint16_t getClientIcons() const;

		Vocation* getVocation() const {
			return vocation;
		}

		OperatingSystem_t getOperatingSystem() const {
			return operatingSystem;
		}
		void setOperatingSystem(OperatingSystem_t clientos) {
			operatingSystem = clientos;
		}

		uint16_t getProtocolVersion() const {
			if (!client) {
				return 0;
			}

			return client->getVersion();
		}

		bool hasSecureMode() const;

		void setParty(Party* party) {
			this->party = party;
		}
		Party* getParty() const {
			return party;
		}
		PartyShields_t getPartyShield(const Player* player) const;
		bool isInviting(const Player* player) const;
		bool isPartner(const Player* player) const;
		void sendPlayerPartyIcons(Player* player);
		bool addPartyInvitation(Party* party);
		void removePartyInvitation(Party* party);
		void clearPartyInvitations();

		GuildEmblems_t getGuildEmblem(const Player* player) const;

		uint64_t getSpentMana() const {
			return manaSpent;
		}

		bool hasFlag(PlayerFlags value) const {
			return (group->flags & value) != 0;
		}

		BedItem* getBedItem() {
			return bedItem;
		}
		void setBedItem(BedItem* b) {
			bedItem = b;
		}

		void addBlessing(uint8_t blessing) {
			blessings.set(blessing);
		}
		void removeBlessing(uint8_t blessing) {
			blessings.reset(blessing);
		}
		bool hasBlessing(uint8_t blessing) const {
			return blessings.test(blessing);
		}

		bool isOffline() const {
			return (getID() == 0);
		}
		void disconnect() {
			if (client) {
				client->disconnect();
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->disconnect();
				}
			}
		}
		uint32_t getIP() const;

		void addContainer(uint8_t cid, Container* container);
		void closeContainer(uint8_t cid);
		void setContainerIndex(uint8_t cid, uint16_t index);

		Container* getContainerByID(uint8_t cid);
		int8_t getContainerID(const Container* container) const;
		uint16_t getContainerIndex(uint8_t cid) const;

		bool canOpenCorpse(uint32_t ownerId) const;

		void addStorageValue(const uint32_t key, const int32_t value, const bool isLogin = false);
		bool getStorageValue(const uint32_t key, int32_t& value) const;
		void genReservedStorageRange();

		void setGroup(Group* newGroup) {
			group = newGroup;
		}
		Group* getGroup() const {
			return group;
		}

		void setInMarket(bool value) {
			inMarket = value;
		}
		bool isInMarket() const {
			return inMarket;
		}

		void setLastDepotId(int16_t newId) {
			lastDepotId = newId;
		}
		int16_t getLastDepotId() const {
			return lastDepotId;
		}

		void resetIdleTime() {
			idleTime = 0;
		}

		int32_t getIdleTime() const {
			return idleTime;
		}

		bool isInGhostMode() const override {
			return ghostMode;
		}
		bool canSeeGhostMode(const Creature* creature) const override;
		void switchGhostMode() {
			ghostMode = !ghostMode;
		}

		uint32_t getAccount() const {
			return accountNumber;
		}
		AccountType_t getAccountType() const {
			return accountType;
		}
		uint32_t getLevel() const {
			return level;
		}
		uint8_t getLevelPercent() const {
			return levelPercent;
		}
		uint32_t getMagicLevel() const {
			return std::max<int32_t>(0, magLevel + varStats[STAT_MAGICPOINTS]);
		}
		uint32_t getBaseMagicLevel() const {
			return magLevel;
		}
		uint8_t getMagicLevelPercent() const {
			return magLevelPercent;
		}
		uint8_t getSoul() const {
			return soul;
		}
		bool isAccessPlayer() const {
			return group->access;
		}
		bool isPremium() const;
		void setPremiumTime(time_t premiumEndsAt);

		uint16_t getHelpers() const;

		bool setVocation(uint16_t vocId);
		uint16_t getVocationId() const {
			return vocation->getId();
		}

		PlayerSex_t getSex() const {
			return sex;
		}
		void setSex(PlayerSex_t);
		uint64_t getExperience() const {
			return experience;
		}

		time_t getLastLoginSaved() const {
			return lastLoginSaved;
		}

		time_t getLastLogout() const {
			return lastLogout;
		}

		const Position& getLoginPosition() const {
			return loginPosition;
		}
		const Position& getTemplePosition() const {
			return town->getTemplePosition();
		}
		Town* getTown() const {
			return town;
		}
		void setTown(Town* town) {
			this->town = town;
		}

		void clearModalWindows();
		bool hasModalWindowOpen(uint32_t modalWindowId) const;
		void onModalWindowHandled(uint32_t modalWindowId);

		bool isPushable() const override;
		bool isExerciseTraining() const {
			if (hasDummy()) {
				return true;
			}
			int32_t training = -1;
			return getStorageValue(37100, training) && training == 1;
		}
		uint32_t isMuted() const;
		void addMessageBuffer();
		void removeMessageBuffer();

		bool removeItemOfType(uint16_t itemId, uint32_t amount, int32_t subType, bool ignoreEquipped = false) const;

		uint32_t getCapacity() const {
			if (hasFlag(PlayerFlag_CannotPickupItem)) {
				return 0;
			} else if (hasFlag(PlayerFlag_HasInfiniteCapacity)) {
				return std::numeric_limits<uint32_t>::max();
			}
			return capacity;
		}

		uint32_t getFreeCapacity() const {
			if (hasFlag(PlayerFlag_CannotPickupItem)) {
				return 0;
			} else if (hasFlag(PlayerFlag_HasInfiniteCapacity)) {
				return std::numeric_limits<uint32_t>::max();
			} else {
				return std::max<int32_t>(0, capacity - inventoryWeight);
			}
		}

		int32_t getMaxHealth() const override {
			uint32_t vitHealth = static_cast<uint32_t>(healthMax * (charStats[CHARSTAT_VITALITY] / 200.f));
			return std::max<int64_t>(1, healthMax + varStats[STAT_MAXHITPOINTS] + vitHealth);
		}
		uint32_t getMana() const {
			return mana;
		}
		uint32_t getMaxMana() const {
			uint32_t sprMana = static_cast<uint32_t>(manaMax * (charStats[CHARSTAT_SPIRIT] / 200.f));
			return std::max<int64_t>(0, manaMax + varStats[STAT_MAXMANAPOINTS] + sprMana);
		}

		Item* getInventoryItem(slots_t slot) const;

		bool isItemAbilityEnabled(slots_t slot) const {
			return inventoryAbilities[slot];
		}
		void setItemAbility(slots_t slot, bool enabled) {
			inventoryAbilities[slot] = enabled;
		}

		void setVarSkill(skills_t skill, int32_t modifier) {
			varSkills[skill] += modifier;
		}

		void setVarSpecialSkill(SpecialSkills_t skill, int32_t modifier) {
			varSpecialSkills[skill] += modifier;
		}

		void setVarStats(stats_t stat, int32_t modifier);
		int32_t getDefaultStats(stats_t stat) const;

		void addConditionSuppressions(uint32_t conditions);
		void removeConditionSuppressions(uint32_t conditions);

		DepotChest* getDepotChest(uint32_t depotId, bool autoCreate);
		DepotLocker* getDepotLocker(uint32_t depotId);

		void onReceiveMail() const;
		bool isNearDepotBox() const;

		bool canSee(const Position& pos) const override;
		bool canSeeCreature(const Creature* creature) const override;

		bool canWalkthrough(const Creature* creature) const;
		bool canWalkthroughEx(const Creature* creature) const;
		void onOpenPvpWalkBump(const Tile& tile);

		RaceType_t getRace() const override {
			return RACE_BLOOD;
		}

		uint64_t getMoney() const;
		uint32_t getAttackSpeed() const;
		bool removeTotalMoney(uint64_t amount);
		uint64_t getTotalMoney() const {
			return getMoney() + getBankBalance();
		}
		Item* getItemByUID(uint32_t uid) const;
		//safe-trade functions
		void setTradeState(tradestate_t state) {
			tradeState = state;
		}
		tradestate_t getTradeState() const {
			return tradeState;
		}
		Item* getTradeItem() {
			return tradeItem;
		}

		//shop functions
		void setShopOwner(Npc* owner, int32_t onBuy, int32_t onSell) {
			shopOwner = owner;
			purchaseCallback = onBuy;
			saleCallback = onSell;
		}

		Npc* getShopOwner(int32_t& onBuy, int32_t& onSell) {
			onBuy = purchaseCallback;
			onSell = saleCallback;
			return shopOwner;
		}

		const Npc* getShopOwner(int32_t& onBuy, int32_t& onSell) const {
			onBuy = purchaseCallback;
			onSell = saleCallback;
			return shopOwner;
		}

		//V.I.P. functions
		void notifyStatusChange(Player* loginPlayer, VipStatus_t status);
		bool removeVIP(uint32_t vipGuid);
		bool addVIP(uint32_t vipGuid, const std::string& vipName, VipStatus_t status);
		bool addVIPInternal(uint32_t vipGuid);
		bool editVIP(uint32_t vipGuid, const std::string& description, uint32_t icon, bool notify);

		//follow functions
		bool setFollowCreature(Creature* creature) override;
		void goToFollowCreature() override;

		//follow events
		void onFollowCreature(const Creature* creature) override;

		//walk events
		void onWalk(Direction& dir) override;
		void onWalkAborted() override;
		void onWalkComplete() override;

		void stopWalk();
		void openShopWindow(Npc* npc, const std::list<ShopInfo>& shop);
		bool closeShopWindow(bool sendCloseShopWindow = true);
		bool updateSaleShopList(const Item* item);
		bool hasShopItemForSale(uint32_t itemId, uint8_t subType) const;

		void setChaseMode(bool mode);
		void setFightMode(fightMode_t mode) {
			fightMode = mode;
		}
		void setSecureMode(bool mode);
		void setPvPMode(pvpMode_t mode);
		pvpMode_t getPvPMode() const {
			return pvpMode;
		}

		//combat functions
		bool setAttackedCreature(Creature* creature) override;
		bool isImmune(CombatType_t type) const override;
		bool isImmune(ConditionType_t type) const override;
		bool hasShield() const;
		bool isAttackable() const override;
		static bool lastHitIsPlayer(Creature* lastHitCreature);

		void changeHealth(int32_t healthChange, bool sendHealthChange = true) override;
		void changeMana(int32_t manaChange);
		void changeSoul(int32_t soulChange);

		bool isPzLocked() const {
			return pzLocked;
		}
		BlockType_t blockHit(Creature* attacker, CombatType_t combatType, int32_t& damage,
		                             bool checkDefense = false, bool checkArmor = false, bool field = false, bool ignoreResistances = false) override;
		void doAttacking(uint32_t interval) override;
		bool hasExtraSwing() override {
			return lastAttack > 0 && ((OTSYS_TIME() - lastAttack) >= getAttackSpeed());
		}

		uint16_t getSpecialSkill(uint8_t skill) const {
			return std::max<int32_t>(0, varSpecialSkills[skill]);
		}
		uint16_t getSkillLevel(uint8_t skill) const {
			return std::max<int32_t>(0, skills[skill].level + varSkills[skill]);
		}
		uint16_t getBaseSkill(uint8_t skill) const {
			return skills[skill].level;
		}
		uint8_t getSkillPercent(uint8_t skill) const {
			return skills[skill].percent;
		}

		bool getAddAttackSkill() const {
			return addAttackSkillPoint;
		}
		BlockType_t getLastAttackBlockType() const {
			return lastAttackBlockType;
		}

		void setSkillLevel(skills_t skill, uint16_t level) {
			skills[skill].level = level;
		}

		void setSkillTries(skills_t skill, uint64_t tries) {
			skills[skill].tries = tries;
		}

		void setSkillPercent(skills_t skill, uint8_t percent) {
			skills[skill].percent = percent;
		}

		void setMagicLevelRaw(uint32_t level) {
			magLevel = level;
		}

		void setMagicLevelPercentRaw(uint8_t percent) {
			magLevelPercent = percent;
		}

		void setManaSpentRaw(uint64_t spent) {
			manaSpent = spent;
		}

		Item* getWeapon(slots_t slot, bool ignoreAmmo) const;
		Item* getWeapon(bool ignoreAmmo = false) const;
		WeaponType_t getWeaponType() const;
		int32_t getWeaponSkill(const Item* item) const;
		void getShieldAndWeapon(const Item*& shield, const Item*& weapon) const;

		void drainHealth(Creature* attacker, int32_t damage) override;
		void drainMana(Creature* attacker, int32_t manaLoss);
		void addManaSpent(uint64_t amount);
		void removeManaSpent(uint64_t amount, bool notify = false);
		void addSkillAdvance(skills_t skill, uint64_t count);
		void removeSkillTries(skills_t skill, uint64_t count, bool notify = false);
		time_t getPremiumEndsAt() const { return premiumEndsAt; }
		int32_t getArmor() const override;
		int32_t getDefense() const override;
		float getAttackFactor() const override;
		float getDefenseFactor() const override;

		void addInFightTicks(bool pzlock = false);

		uint64_t getGainedExperience(Creature* attacker) const override;

		//combat event functions
		void onAddCondition(ConditionType_t type) override;
		void onAddCombatCondition(ConditionType_t type) override;
		void onEndCondition(ConditionType_t type) override;
		void onCombatRemoveCondition(Condition* condition) override;
		void onAttackedCreature(Creature* target, bool addFightTicks = true) override;
		void onAttackedCreature(Creature* target, bool addFightTicks, bool fromPvPField);
		void onAttacked() override;
		void onAttackedCreatureDrainHealth(Creature* target, int32_t points) override;
		void onTargetCreatureGainHealth(Creature* target, int32_t points) override;
		bool onKilledCreature(Creature* target, bool lastHit = true) override;
		void onGainExperience(uint64_t gainExp, Creature* target) override;
		void onGainSharedExperience(uint64_t gainExp, Creature* source);
		void onSharedExperience(uint64_t& gainExp);
		void onAttackedCreatureBlockHit(BlockType_t blockType) override;
		void onBlockHit() override;
		void onChangeZone(ZoneType_t zone) override;
		void onAttackedCreatureChangeZone(ZoneType_t zone) override;
		void onIdleStatus() override;
		void onPlacedCreature() override;
		void executeHelperTools(uint8_t flags, uint16_t itemId);

		LightInfo getCreatureLight() const override;

		Skulls_t getSkull() const override;
		Skulls_t getSkullClient(const Creature* creature) const override;
		int64_t getSkullTicks() const { return skullTicks; }
		void setSkullTicks(int64_t ticks) { skullTicks = ticks; }

		bool hasAttacked(const Player* attacked) const;
		void addAttacked(const Player* attacked);
		void removeAttacked(const Player* attacked);
		void clearAttacked();
		bool isAttackedBy(const Player* attacker) const;
		void addAttackedBy(const Player* attacker);
		void removeAttackedBy(const Player* attacker);
		void clearAttackedBy();
		bool hasKilled(const Player* player) const;
		bool canReceiveUnjustifiedKill(const Player* victim) const;
		void addUnjustifiedDead(const Player* attacked, double percent = 100.0);
		static void distributeOpenPvpFragShares(Player* victim);
		void sendCreatureSkull(const Creature* creature) const {
			if (client) {
				client->sendCreatureSkull(creature);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendCreatureSkull(creature);
				}
			}
		}
		void checkSkullTicks(int64_t ticks);
		void updateSkullTicks();
		SquareColor_t getCreatureSquare(const Creature* creature) const;
		bool hasPvpActivity(const Player* player) const;
		bool attackedMyGroup(const Player* attacker) const;
		bool isWhiteHandDefenseTarget(const Player* target) const;
		bool isJustifiedPvpTarget(const Player* target) const;
		bool isOrangeSkullTarget(const Player* target) const;
		bool canEngageOrangeSkull() const;
		void avengeUnjustifiedKill(Player* murderer);
		void onWhiteHandHealAlly(const Player* ally);
		bool isAggressiveCreature(const Creature* creature) const;
		uint8_t getPvpSituations() const;
		bool isInPvpSituation() const {
			return getPvpSituations() > 0;
		}

		bool canWear(uint32_t lookType, uint8_t addons) const;
		bool hasOutfit(uint32_t lookType, uint8_t addons);
		void addOutfit(uint16_t lookType, uint8_t addons);
		bool removeOutfit(uint16_t lookType);
		bool removeOutfitAddon(uint16_t lookType, uint8_t addons);
		bool getOutfitAddons(const Outfit& outfit, uint8_t& addons) const;

		size_t getMaxVIPEntries() const;
		size_t getMaxDepotItems() const;

		void setDungeon(Dungeon* dungeon) {
			this->dungeon = dungeon;
		}

		Dungeon* getDungeon() {
			return dungeon;
		}

		void setDungeonDifficulty(uint8_t difficulty) {
			this->dungeonDifficulty = difficulty;
		}

		uint8_t getDungeonDifficulty() const {
			return dungeonDifficulty;
		}

		uint64_t getItemLevel() const;

		//tile
		//send methods
		void sendAddTileItem(const Tile* tile, const Position& pos, const Item* item) {
			if (client) {
				int32_t stackpos = tile->getStackposOfItem(this, item);
				if (stackpos != -1) {
					client->sendAddTileItem(pos, stackpos, item);
				}
			}
		}
		void sendUpdateTileItem(const Tile* tile, const Position& pos, const Item* item) {
			if (client) {
				int32_t stackpos = tile->getStackposOfItem(this, item);
				if (stackpos != -1) {
					client->sendUpdateTileItem(pos, stackpos, item);
				}
			}
		}
		void sendRemoveTileThing(const Position& pos, int32_t stackpos) {
			if (stackpos != -1 && client) {
				client->sendRemoveTileThing(pos, stackpos);
			}
		}
		void sendUpdateTileCreature(const Creature* creature) {
			if (client) {
				client->sendUpdateTileCreature(creature->getPosition(), creature->getTile()->getClientIndexOfCreature(this, creature), creature);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendUpdateTileCreature(creature->getPosition(), creature->getTile()->getClientIndexOfCreature(this, creature), creature);
				}
			}
		}
		void sendRemoveTileCreature(const Creature* creature, const Position& pos, int32_t stackpos) {
			if (client) {
				client->sendRemoveTileCreature(creature, pos, stackpos);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendRemoveTileCreature(creature, pos, stackpos);
				}
			}
		}
		void sendUpdateTile(const Tile* tile, const Position& pos) {
			if (client) {
				client->sendUpdateTile(tile, pos);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendUpdateTile(tile, pos);
				}
			}
		}

		void sendChannelMessage(const std::string& author, const std::string& text, SpeakClasses type, uint16_t channel) {
			if (client) {
				client->sendChannelMessage(author, text, type, channel);
			}
		}
		void sendChannelEvent(uint16_t channelId, const std::string& playerName, ChannelEvent_t channelEvent) {
			if (client) {
				client->sendChannelEvent(channelId, playerName, channelEvent);
			}
		}
		void sendCreatureAppear(const Creature* creature, const Position& pos, bool isLogin) {
			if (client) {
				client->sendAddCreature(creature, pos, creature->getTile()->getClientIndexOfCreature(this, creature), isLogin);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendAddCreature(creature, pos, creature->getTile()->getClientIndexOfCreature(this, creature), isLogin);
				}
			}
		}
		void sendCreatureMove(const Creature* creature, const Position& newPos, int32_t newStackPos, const Position& oldPos, int32_t oldStackPos, bool teleport) {
			if (client) {
				client->sendMoveCreature(creature, newPos, newStackPos, oldPos, oldStackPos, teleport);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendMoveCreature(creature, newPos, newStackPos, oldPos, oldStackPos, teleport);
				}
			}
		}
		void sendCreatureTurn(const Creature* creature) {
			if (client && canSeeCreature(creature)) {
				int32_t stackpos = creature->getTile()->getClientIndexOfCreature(this, creature);
				if (stackpos != -1) {
					client->sendCreatureTurn(creature, stackpos);
				}
			}
		}
		void sendCreatureSay(const Creature* creature, SpeakClasses type, const std::string& text, const Position* pos = nullptr) {
			if (client) {
				client->sendCreatureSay(creature, type, text, pos);
			}
		}
		void sendPrivateMessage(const Player* speaker, SpeakClasses type, const std::string& text) {
			if (client) {
				client->sendPrivateMessage(speaker, type, text);
			}
		}
		void sendCreatureSquare(const Creature* creature, SquareColor_t color) {
			if (client) {
				client->sendCreatureSquare(creature, color);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendCreatureSquare(creature, color);
				}
			}
	    }
		void sendCreaturePvpSquare(const Creature* creature) {
			if (client) {
				client->sendCreaturePvpSquare(creature);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendCreaturePvpSquare(creature);
				}
			}
		}
	    void sendCreatureChangePersonalStore(const Creature* creature, const PersonalStore& ps)
	    {
		    if (client) {
			    client->sendCreaturePersonalStore(creature, ps);
		    }
	    }
		void sendCreatureChangeOutfit(const Creature* creature, const Outfit_t& outfit) {
			if (client) {
				client->sendCreatureOutfit(creature, outfit);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendCreatureOutfit(creature, outfit);
				}
			}
		}
		void sendCreatureChangeVisible(const Creature* creature, bool visible) {
			if (!client) {
				return;
			}

			if (creature->getPlayer()) {
				if (visible) {
					client->sendCreatureOutfit(creature, creature->getCurrentOutfit());
				} else {
					static Outfit_t outfit;
					client->sendCreatureOutfit(creature, outfit);
				}
			} else if (canSeeInvisibility()) {
				client->sendCreatureOutfit(creature, creature->getCurrentOutfit());
			} else {
				int32_t stackpos = creature->getTile()->getClientIndexOfCreature(this, creature);
				if (stackpos == -1) {
					return;
				}

				if (visible) {
					client->sendAddCreature(creature, creature->getPosition(), stackpos, false);
				} else {
					client->sendRemoveTileCreature(creature, creature->getPosition(), stackpos);
				}
			}
		}
		void sendCreatureLight(const Creature* creature) {
			if (client) {
				client->sendCreatureLight(creature);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendCreatureLight(creature);
				}
			}
		}
		void sendCreatureWalkthrough(const Creature* creature, bool walkthrough) {
			if (client) {
				client->sendCreatureWalkthrough(creature, walkthrough);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendCreatureWalkthrough(creature, walkthrough);
				}
			}
		}
		void sendCreatureShield(const Creature* creature) {
			if (client) {
				client->sendCreatureShield(creature);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendCreatureShield(creature);
				}
			}
		}
		void sendCreatureType(uint32_t creatureId, uint8_t creatureType) {
			if (client) {
				client->sendCreatureType(creatureId, creatureType);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendCreatureType(creatureId, creatureType);
				}
			}
		}
        void sendAnimatedText(const std::string& message, const Position& pos, TextColor_t color) {
            if (client) {
                client->sendAnimatedText(message, pos, color);
            }
        }
		void sendCreatureHelpers(uint32_t creatureId, uint16_t helpers) {
			if (client) {
				client->sendCreatureHelpers(creatureId, helpers);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendCreatureHelpers(creatureId, helpers);
				}
			}
		}
		void sendSpellCooldown(uint8_t spellId, uint32_t time) {
			if (client) {
				client->sendSpellCooldown(spellId, time);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendSpellCooldown(spellId, time);
				}
			}
		}
		void sendSpellGroupCooldown(SpellGroup_t groupId, uint32_t time) {
			if (client) {
				client->sendSpellGroupCooldown(groupId, time);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendSpellGroupCooldown(groupId, time);
				}
			}
		}
		void sendModalWindow(const ModalWindow& modalWindow);

		//container
		void sendAddContainerItem(const Container* container, const Item* item);
		void sendUpdateContainerItem(const Container* container, uint16_t slot, const Item* newItem);
		void sendRemoveContainerItem(const Container* container, uint16_t slot);
		void sendContainer(uint8_t cid, const Container* container, bool hasParent, uint16_t firstIndex) {
			if (client) {
				client->sendContainer(cid, container, hasParent, firstIndex);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendContainer(cid, container, hasParent, firstIndex);
				}
			}
		}

		//inventory
		void sendInventoryItem(slots_t slot, const Item* item) {
			if (client) {
				client->sendInventoryItem(slot, item);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendInventoryItem(slot, item);
				}
			}
		}
		void sendItems() {
			if (client) {
				client->sendItems();
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendItems();
				}
			}
		}

		void autoOpenContainers();
		void setContainerPanel(uint8_t cid, const std::string& panel);

void sendQuiverUpdate(bool sendAll = false)
	{
		if (!sendAll) {
			// update one slot
			Thing* slotThing = getThing(CONST_SLOT_RIGHT);
			if (slotThing) {
				Item* slotItem = slotThing->getItem();
				if (slotItem && slotItem->getWeaponType() == WEAPON_QUIVER) {
					sendInventoryItem(CONST_SLOT_RIGHT, slotItem);
				}
			}
		} else {
			// update all slots
			std::vector<slots_t> slots = {CONST_SLOT_RIGHT, CONST_SLOT_LEFT, CONST_SLOT_AMMO};
			for (auto const& slot : slots) {
				Thing* slotThing = getThing(slot);
				if (slotThing) {
					Item* slotItem = slotThing->getItem();
					if (slotItem && slotItem->getWeaponType() == WEAPON_QUIVER) {
						sendInventoryItem(slot, slotItem);
					}
				}
			}
		}
	}
		//event methods
		void onUpdateTileItem(const Tile* tile, const Position& pos, const Item* oldItem,
		                              const ItemType& oldType, const Item* newItem, const ItemType& newType) override;
		void onRemoveTileItem(const Tile* tile, const Position& pos, const ItemType& iType,
		                              const Item* item) override;

		void onCreatureAppear(Creature* creature, bool isLogin) override;
		void onRemoveCreature(Creature* creature, bool isLogout) override;
		void onCreatureMove(Creature* creature, const Tile* newTile, const Position& newPos,
		                            const Tile* oldTile, const Position& oldPos, bool teleport) override;

		void onAttackedCreatureDisappear(bool isLogout) override;
		void onFollowCreatureDisappear(bool isLogout) override;

		//container
		void onAddContainerItem(const Item* item);
		void onUpdateContainerItem(const Container* container, const Item* oldItem, const Item* newItem);
		void onRemoveContainerItem(const Container* container, const Item* item);

		void onCloseContainer(const Container* container);
		void onSendContainer(const Container* container);
		void autoCloseContainers(const Container* container);
	    void setAttackSpeedModifier(int32_t modifier);
	    void setArmorModifier(int32_t modifier);
		int32_t getAttack() const;
	    void setAttackModifier(int32_t modifier);
	    void setDefenseModifier(int32_t modifier);


		//inventory
		void onUpdateInventoryItem(Item* oldItem, Item* newItem);
		void onRemoveInventoryItem(Item* item);

		void sendCancelMessage(const std::string& msg) const {
			if (client) {
				client->sendTextMessage(TextMessage(MESSAGE_STATUS_SMALL, msg));
			}
		}
		void sendCancelMessage(ReturnValue message) const;
		void sendCancelTarget() const {
			if (client) {
				client->sendCancelTarget();
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendCancelTarget();
				}
			}
		}
		void sendCancelWalk() const {
			if (client) {
				client->sendCancelWalk();
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendCancelWalk();
				}
			}
		}
		void sendChangeSpeed(const Creature* creature, uint32_t newSpeed) const {
			if (client) {
				client->sendChangeSpeed(creature, newSpeed);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendChangeSpeed(creature, newSpeed);
				}
			}
		}
		void sendCreatureHealth(const Creature* creature) const {
			if (client) {
				client->sendCreatureHealth(creature);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendCreatureHealth(creature);
				}
			}
		}
		void sendDistanceShoot(const Position& from, const Position& to, unsigned char type) const {
			if (client) {
				client->sendDistanceShoot(from, to, type);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendDistanceShoot(from, to, type);
				}
			}
		}
		void sendHouseWindow(House* house, uint32_t listId) const;
		void sendCreatePrivateChannel(uint16_t channelId, const std::string& channelName) {
			if (client) {
				client->sendCreatePrivateChannel(channelId, channelName);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendCreatePrivateChannel(channelId, channelName);
				}
			}
		}
		void sendClosePrivate(uint16_t channelId);
		void sendIcons() const {
			if (client) {
				client->sendIcons(getClientIcons());
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendIcons(getClientIcons());
				}
			}
		}
		void sendMagicEffect(const Position& pos, uint16_t type) const {
			if (client) {
				client->sendMagicEffect(pos, type);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendMagicEffect(pos, type);
				}
			}
		}
		void sendPing();
		void sendPingBack() const {
			if (client) {
				client->sendPingBack();
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendPingBack();
				}
			}
		}
		void sendStats();
		void sendAttackSpeed();
		void sendBasicData() const {
			if (client) {
				client->sendBasicData();
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendBasicData();
				}
			}
		}
		void sendSkills() const {
			if (client) {
				client->sendSkills();
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendSkills();
				}
			}
		}
		void sendTextMessage(MessageClasses mclass, const std::string& message) const {
			if (client) {
				client->sendTextMessage(TextMessage(mclass, message));
			}
		}
		void sendTextMessage(const TextMessage& message) const {
			if (client) {
				client->sendTextMessage(message);
			}
		}
		void updateImpactTracker(uint32_t quantity, bool isHeal, CombatType_t combatType, const std::string& cause) const {
			if (client) {
				client->updateImpactTracker(quantity, isHeal, combatType, cause);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->updateImpactTracker(quantity, isHeal, combatType, cause);
				}
			}
		}
		void sendReLoginWindow(uint8_t unfairFightReduction) const {
			if (client) {
				client->sendReLoginWindow(unfairFightReduction);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendReLoginWindow(unfairFightReduction);
				}
			}
		}
		void sendTextWindow(Item* item, uint16_t maxlen, bool canWrite) const {
			if (client) {
				client->sendTextWindow(windowTextId, item, maxlen, canWrite);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendTextWindow(windowTextId, item, maxlen, canWrite);
				}
			}
		}
		void sendTextWindow(uint32_t itemId, const std::string& text) const {
			if (client) {
				client->sendTextWindow(windowTextId, itemId, text);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendTextWindow(windowTextId, itemId, text);
				}
			}
		}
		void sendToChannel(const Creature* creature, SpeakClasses type, const std::string& text, uint16_t channelId) const {
			if (client) {
				client->sendToChannel(creature, type, text, channelId);
			}
		}
		void sendShop(Npc* npc) const {
			if (client) {
				client->sendShop(npc, shopItemList);
			}
		}
		void sendSaleItemList() const {
			if (client) {
				client->sendSaleItemList(shopItemList);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendSaleItemList(shopItemList);
				}
			}
		}
		void sendCloseShop() const {
			if (client) {
				client->sendCloseShop();
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendCloseShop();
				}
			}
		}

		void sendMarketEnter(uint32_t depotId) const {
			if (client) {
				client->sendMarketEnter(depotId);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendMarketEnter(depotId);
				}
			}
		}
		void sendMarketLeave() {
			inMarket = false;
			if (client) {
				client->sendMarketLeave();
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendMarketLeave();
				}
			}
		}
		void sendMarketBrowseItem(uint16_t itemId, const MarketOfferList& buyOffers, const MarketOfferList& sellOffers) const {
			if (client) {
				client->sendMarketBrowseItem(itemId, buyOffers, sellOffers);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendMarketBrowseItem(itemId, buyOffers, sellOffers);
				}
			}
		}
		void sendMarketBrowseOwnOffers(const MarketOfferList& buyOffers, const MarketOfferList& sellOffers) const {
			if (client) {
				client->sendMarketBrowseOwnOffers(buyOffers, sellOffers);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendMarketBrowseOwnOffers(buyOffers, sellOffers);
				}
			}
		}
		void sendMarketBrowseOwnHistory(const HistoryMarketOfferList& buyOffers, const HistoryMarketOfferList& sellOffers) const {
			if (client) {
				client->sendMarketBrowseOwnHistory(buyOffers, sellOffers);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendMarketBrowseOwnHistory(buyOffers, sellOffers);
				}
			}
		}
		void sendMarketDetail(uint16_t itemId) const {
			if (client) {
				client->sendMarketDetail(itemId);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendMarketDetail(itemId);
				}
			}
		}
		void sendMarketAcceptOffer(const MarketOfferEx& offer) const {
			if (client) {
				client->sendMarketAcceptOffer(offer);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendMarketAcceptOffer(offer);
				}
			}
		}
		void sendMarketCancelOffer(const MarketOfferEx& offer) const {
			if (client) {
				client->sendMarketCancelOffer(offer);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendMarketCancelOffer(offer);
				}
			}
		}

		void sendTradeItemRequest(const std::string& traderName, const Item* item, bool ack) const {
			if (client) {
				client->sendTradeItemRequest(traderName, item, ack);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendTradeItemRequest(traderName, item, ack);
				}
			}
		}
		void sendTradeClose() const {
			if (client) {
				client->sendCloseTrade();
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendCloseTrade();
				}
			}
		}
		void sendWorldLight(LightInfo lightInfo) {
			if (client) {
				client->sendWorldLight(lightInfo);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendWorldLight(lightInfo);
				}
			}
		}
		void sendChannelsDialog() {
			if (client) {
				client->sendChannelsDialog();
			}
		}
		void sendOpenPrivateChannel(const std::string& receiver) {
			if (client) {
				client->sendOpenPrivateChannel(receiver);
			}
		}
		void sendOutfitWindow() {
			if (client) {
				client->sendOutfitWindow();
			}
		}
		void sendCloseContainer(uint8_t cid) {
			if (client) {
				client->sendCloseContainer(cid);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendCloseContainer(cid);
				}
			}
		}

		void sendChannel(uint16_t channelId, const std::string& channelName, const UsersMap* channelUsers, const InvitedMap* invitedUsers) {
			if (client) {
				client->sendChannel(channelId, channelName, channelUsers, invitedUsers);
			}
		}
		void sendTutorial(uint8_t tutorialId) {
			if (client) {
				client->sendTutorial(tutorialId);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendTutorial(tutorialId);
				}
			}
		}
		void sendAddMarker(const Position& pos, uint8_t markType, const std::string& desc) {
			if (client) {
				client->sendAddMarker(pos, markType, desc);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendAddMarker(pos, markType, desc);
				}
			}
		}
		void sendQuestLog() {
			if (client) {
				client->sendQuestLog();
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendQuestLog();
				}
			}
		}
		void sendQuestLine(const Quest* quest) {
			if (client) {
				client->sendQuestLine(quest);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendQuestLine(quest);
				}
			}
		}
		void sendEnterWorld() {
			if (client) {
				client->sendEnterWorld();
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendEnterWorld();
				}
			}
		}
		void sendFightModes() {
			if (client) {
				client->sendFightModes();
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendFightModes();
				}
			}
		}
		void sendPvpSituations() {
			if (client) {
				client->sendPvpSituations();
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendPvpSituations();
				}
			}
		}
		void sendUnjustifiedPoints() {
			if (client) {
				client->sendUnjustifiedPoints();
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendUnjustifiedPoints();
				}
			}
		}
		void sendNetworkMessage(const NetworkMessage& message) {
			if (client) {
				client->writeToOutputBuffer(message);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->writeToOutputBuffer(message);
				}
			}
		}

		void sendTooltipData(const TooltipDataContainer& tooltipData) {
			if (client) {
				client->sendTooltipData(tooltipData);
			}
			for (const auto& it : cSpectators) {
				if (it.second) {
					it.second->sendTooltipData(tooltipData);
				}
			}
		}

		void updateBattlepass(BattlePassQuests_t id, const std::string& value);
		void updateBattlepass(BattlePassQuests_t id, uint16_t value);
		void updateBattlepass(BattlePassQuests_t id);
		void updateBattlepassCounter(BattlePassQuests_t id, std::any value);
		void addBattlepassQuest(BattlePassType_t type, BattlePassQuests_t id, uint32_t amount, time_t cooldown, const std::any& value, bool shuffled);
		void resetBattlepass();
		void sendBattlepassQuests(bool sendLevels);
		void completeBattlepassQuest(uint8_t id, uint16_t questId);
		void closeBattlepassWindow() { openBattlepass = false; }
		void buyPremiumBattlepass();
		bool hasPremiumBattlepass() const { return battlepass->hasPremium(); }

		void receivePing() {
			lastPong = OTSYS_TIME();
		}

		// Reseta os dois relogios de ping juntos - usado no fim do login (novo ou reconexao).
		// So resetar lastPong (como o receivePing acima) nao bastava: lastPing continuava ancorado
		// no momento em que o Player foi construido, la' no comeco do login, entao o PRIMEIRO ping so
		// saia uns 5s depois daquele instante - nao 5s depois do login realmente terminar. Empurrando
		// lastPing pro passado aqui, o proximo tick de sendPing() ja manda o ping na hora, dando o
		// maximo de tempo pro cliente responder antes de qualquer checagem de timeout.
		void resetPingTimers() {
			int64_t now = OTSYS_TIME();
			lastPing = now - 5000;
			lastPong = now;
		}

		void onThink(uint32_t interval) override;

		void postAddNotification(Thing* thing, const Cylinder* oldParent, int32_t index, cylinderlink_t link = LINK_OWNER) override;
		void postRemoveNotification(Thing* thing, const Cylinder* newParent, int32_t index, cylinderlink_t link = LINK_OWNER) override;

		void setNextAction(int64_t time) {
			if (time > nextAction) {
				nextAction = time;
			}
		}
		bool canDoAction() const {
			return nextAction <= OTSYS_TIME();
		}
		uint32_t getNextActionTime() const;

		Item* getWriteItem(uint32_t& windowTextId, uint16_t& maxWriteLen);
		void setWriteItem(Item* item, uint16_t maxWriteLen = 0);

		House* getEditHouse(uint32_t& windowTextId, uint32_t& listId);
		void setEditHouse(House* house, uint32_t listId = 0);

		void learnInstantSpell(const std::string& spellName);
		void forgetInstantSpell(const std::string& spellName);
		bool hasLearnedInstantSpell(const std::string& spellName) const;

		const std::map<uint8_t, OpenContainer>& getOpenContainers() const
		{
			return openContainers;
		}

		void updateRegeneration();
		void removeGuildBuffs();
		void applyGuildBuffs();
		void addGuildContribution(uint64_t contribution);
		uint64_t getGuildContribution() { return guildContribution; }
		int32_t getItemAttributeValue(ItemTooltipAttributes_t id, int32_t type = -1);

	private:
		std::forward_list<Condition*> getMuteConditions() const;

		void checkTradeState(const Item* item);
		bool hasCapacity(const Item* item, uint32_t count) const;

		bool inEventZone = false;

		void gainExperience(uint64_t gainExp, Creature* source);
		void addExperience(Creature* source, uint64_t exp, bool sendText = false);
		void removeExperience(uint64_t exp, bool sendText = false);

		void updateInventoryWeight();

		void setNextWalkActionTask(SchedulerTask* task);
		void setNextWalkTask(SchedulerTask* task);
		void setNextActionTask(SchedulerTask* task, bool resetIdleTime = true);

		void death(Creature* lastHitCreature) override;
		bool dropCorpse(Creature* lastHitCreature, Creature* mostDamageCreature, bool lastHitUnjustified, bool mostDamageUnjustified) override;
		Item* getCorpse(Creature* lastHitCreature, Creature* mostDamageCreature) override;

		//cylinder implementations
		ReturnValue queryAdd(int32_t index, const Thing& thing, uint32_t count,
				uint32_t flags, Creature* actor = nullptr) const override;
		ReturnValue queryMaxCount(int32_t index, const Thing& thing, uint32_t count, uint32_t& maxQueryCount,
				uint32_t flags) const override;
		ReturnValue queryRemove(const Thing& thing, uint32_t count, uint32_t flags, Creature* actor = nullptr) const override;
		Cylinder* queryDestination(int32_t& index, const Thing& thing, Item** destItem,
				uint32_t& flags) override;

		void addThing(Thing*) override {}
		void addThing(int32_t index, Thing* thing) override;

		void updateThing(Thing* thing, uint16_t itemId, uint32_t count) override;
		void replaceThing(uint32_t index, Thing* thing) override;

		void removeThing(Thing* thing, uint32_t count) override;

		int32_t getThingIndex(const Thing* thing) const override;
		size_t getFirstIndex() const override;
		size_t getLastIndex() const override;
		std::map<uint32_t, uint32_t>& getAllItemTypeCount(std::map<uint32_t, uint32_t>& countMap) const override;
		Thing* getThing(size_t index) const override;

		void internalAddThing(Thing* thing) override;
		void internalAddThing(uint32_t index, Thing* thing) override;

		std::unordered_set<uint32_t> attackedSet;
		std::unordered_set<uint32_t> attackedBySet;
		std::vector<Kill> unjustifiedKills;
		std::unordered_set<uint32_t> VIPList;

		std::map<uint8_t, OpenContainer> openContainers;
		std::map<uint32_t, DepotLocker_ptr> depotLockerMap;
		std::map<uint32_t, DepotChest*> depotChests;
		std::map<uint32_t, int32_t> storageMap;

		std::vector<OutfitEntry> outfits;

		GuildInboxMap guildInbox;

		std::list<ShopInfo> shopItemList;

		std::forward_list<Party*> invitePartyList;
		std::forward_list<uint32_t> modalWindows;
		std::forward_list<std::string> learnedInstantSpellList;
		std::forward_list<Condition*> storedConditionList; // TODO: This variable is only temporarily used when logging in, get rid of it somehow

		std::string name;
		std::string guildNick;

		Skill skills[SKILL_LAST + 1];
		LightInfo itemsLight;
		Position loginPosition;
		Position lastWalkthroughPosition;

		time_t lastLoginSaved = 0;
		time_t lastLogout = 0;
		time_t premiumEndsAt = 0;

		uint64_t experience = 0;
		uint64_t manaSpent = 0;
		uint64_t lastAttack = 0;
		uint64_t bankBalance = 0;
		uint64_t lastQuestlogUpdate = 0;
		uint64_t guildContribution = 0;
		int64_t lastFailedFollow = 0;
		int64_t skullTicks = 0;
		int64_t whiteSkullTicks = 0;
		int64_t lastWalkthroughAttempt = 0;
		int64_t lastToggleMount = 0;
		int64_t lastPing;
		int64_t lastPong;
		int64_t nextAction = 0;

		BedItem* bedItem = nullptr;
		Guild* guild = nullptr;
		GuildRank_ptr guildRank = nullptr;
		Group* group = nullptr;
		Inbox* inbox;
		Item* tradeItem = nullptr;
 		Item* inventory[CONST_SLOT_LAST + 1] = {};
		Item* writeItem = nullptr;
		House* editHouse = nullptr;
		Npc* shopOwner = nullptr;
		Party* party = nullptr;
		Player* tradePartner = nullptr;
		ProtocolGame_ptr client;
		SchedulerTask* walkTask = nullptr;
		Town* town = nullptr;
		Vocation* vocation = nullptr;
		StoreInbox* storeInbox = nullptr;
		Dungeon* dungeon = nullptr;

		uint8_t partyStepsCounter = 0;
		uint32_t inventoryWeight = 0;
		uint32_t capacity = 40000;
		uint32_t damageImmunities = 0;
		uint32_t conditionImmunities = 0;
		uint32_t conditionSuppressions = 0;
		uint32_t level = 1;
		uint32_t magLevel = 0;
		uint32_t actionTaskEvent = 0;
		uint32_t nextStepEvent = 0;
		uint32_t walkTaskEvent = 0;
		uint32_t MessageBufferTicks = 0;
		
		// SISTEMA DE REGEN DENTRO DE CASAS

		uint32_t houseManaRegenTicks = 0;
		uint32_t outfitHouseRegenTicks = 0;
		uint32_t houseStatueManaRegenTicks = 0;
		uint32_t houseStatue30sManaRegenTicks = 0;
		uint32_t houseStatue45sManaRegenTicks = 0;
		uint32_t houseBackpackManaRegenTicks = 0;
		uint32_t houseStatue30sNewManaRegenTicks = 0;

		uint32_t lastIP = 0;
		uint32_t accountNumber = 0;
		uint32_t guid = 0;
		uint32_t windowTextId = 0;
		uint32_t editListId = 0;
		uint32_t mana = 0;
		uint32_t manaMax = 0;
		int32_t varSkills[SKILL_LAST + 1] = {};
		int32_t varSpecialSkills[SPECIALSKILL_LAST + 1] = {};
		int32_t varStats[STAT_LAST + 1] = {};
		int32_t purchaseCallback = -1;
		int32_t saleCallback = -1;
		int32_t MessageBufferCount = 0;
		int32_t bloodHitCount = 0;
		int32_t shieldBlockCount = 0;
		int32_t offlineTrainingSkill = -1;
		int32_t offlineTrainingTime = 0;
		int32_t idleTime = 0;

		uint16_t lastStatsTrainingTime = 0;
		uint16_t staminaMinutes = 2520;
		uint16_t maxWriteLen = 0;
		int16_t lastDepotId = -1;
        int32_t attackSpeedModifier = 0; 
        int32_t armorModifier = 0;
        int32_t attackModifier = 0;  // Modificador de ataque
        int32_t defenseModifier = 0; // Modificador de defesa
		uint8_t soul = 0;
		std::bitset<6> blessings;
		uint8_t levelPercent = 0;
		uint8_t magLevelPercent = 0;
		uint8_t dungeonDifficulty = 0;
		
		PlayerSex_t sex = PLAYERSEX_FEMALE;
		OperatingSystem_t operatingSystem = CLIENTOS_NONE;
		BlockType_t lastAttackBlockType = BLOCK_NONE;
		tradestate_t tradeState = TRADE_NONE;
		fightMode_t fightMode = FIGHTMODE_ATTACK;
		pvpMode_t pvpMode = PVP_MODE_DOVE;
		uint8_t pvpSituations = 0;
		AccountType_t accountType = ACCOUNT_TYPE_NORMAL;
		std::unique_ptr<BattlePass> battlepass;

		int16_t charStats[CHARSTAT_LAST + 1] = {};
		bool chaseMode = false;
		bool secureMode = true;
		bool inMarket = false;
		bool wasMounted = false;
		bool ghostMode = false;
		bool pzLocked = false;
		bool isConnecting = false;
		bool spyAdminActive = false;
		bool addAttackSkillPoint = false;
		bool openBattlepass = false;
		bool inventoryAbilities[CONST_SLOT_LAST + 1] = {};

		static uint32_t playerAutoID;

		void updateItemsLight(bool internal = false);
		int32_t getStepSpeed() const override {
			return std::max<int32_t>(PLAYER_MIN_SPEED, std::min<int32_t>(PLAYER_MAX_SPEED, getSpeed()));
		}
		void updateBaseSpeed() {
			if (!hasFlag(PlayerFlag_SetMaxSpeed)) {
				baseSpeed = vocation->getBaseSpeed() + (2 * (level - 1));
			} else {
				baseSpeed = PLAYER_MAX_SPEED;
			}
		}

		bool isPromoted() const;


		static uint8_t getPercentLevel(uint64_t count, uint64_t nextLevelCount);
		double getLostPercent() const;
		uint64_t getLostExperience() const override {
			return skillLoss ? static_cast<uint64_t>(experience * getLostPercent()) : 0;
		}
		uint32_t getDamageImmunities() const override {
			return damageImmunities;
		}
		uint32_t getConditionImmunities() const override {
			return conditionImmunities;
		}
		uint32_t getConditionSuppressions() const override {
			return conditionSuppressions;
		}
		uint16_t getLookCorpse() const override;
		void getPathSearchParams(const Creature* creature, FindPathParams& fpp) const override;

		friend class Game;
		friend class Npc;
		friend class LuaScriptInterface;
		friend class Map;
		friend class Actions;
		friend class IOLoginData;
		friend class ProtocolGame;
};

#endif