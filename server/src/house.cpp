// Copyright 2022 The Forgotten Server Authors. All rights reserved.
// Use of this source code is governed by the GPL-2.0 License that can be found in the LICENSE file.

#include "otpch.h"

#include "pugicast.h"

#include "house.h"
#include "iologindata.h"
#include "game.h"
#include "configmanager.h"
#include "bed.h"

#include <unordered_map>
#include <vector>

#include <fmt/format.h>

extern ConfigManager g_config;
extern Game g_game;

namespace {

const std::unordered_map<uint16_t, uint16_t> constructionBoxToItem = {
	{3901, 1666}, {3902, 1670}, {3903, 1652}, {3904, 1674}, {3905, 1658},
	{3906, 3813}, {3907, 3817}, {3908, 1619}, {3909, 12799}, {3910, 2105},
	{3911, 1614}, {3912, 3806}, {3913, 3807}, {3914, 3809}, {3915, 1716},
	{3916, 1724}, {3917, 1732}, {3918, 1775}, {3919, 1774}, {3920, 1750},
	{3921, 3832}, {3922, 2095}, {3923, 2098}, {3924, 2064}, {3925, 2582},
	{3926, 2117}, {3927, 1728}, {3928, 1442}, {3929, 1446}, {3930, 1447},
	{3931, 2034}, {3932, 2604}, {3933, 2080}, {3934, 2084}, {3935, 3821},
	{3936, 3811}, {3937, 2101}, {3938, 3812}, {5086, 5046}, {5087, 5055},
	{5088, 5056}, {6114, 6111}, {6115, 6109}, {6372, 6356}, {6373, 6371},
	{8692, 8688}, {9974, 9975}, {11126, 11127}, {11133, 11129}, {11124, 11125},
	{11205, 11203}, {14328, 1616}, {14329, 1615}, {16075, 16020}, {16099, 16098},
	{20254, 20295}, {20255, 20297}, {20257, 20299}, {28184, 27750}, {28185, 27751},
	{28186, 27753}, {28187, 27755},

	{28521, 28567}, {28522, 28568}, {28523, 28571}, {28524, 28572}, {28525, 28573},
	{28526, 28574}, {28527, 28575}, {28528, 28576}, {28529, 28577}, {28530, 28578},
	{28531, 28581}, {28532, 28582}, {28533, 28583}, {28534, 28584}, {28535, 28605},
	{28536, 28607}, {28537, 28609}, {28538, 28610}, {28539, 28612}, {28540, 28613},
	{28541, 28614}, {28542, 28601}, {28543, 28603}, {28544, 28561}, {28545, 28565},
	{28546, 28566}, {28550, 28927},

	{28836, 28702}, {28837, 28763}, {28838, 28764}, {28839, 28765}, {28840, 28767},
	{28841, 28771}, {28842, 28775},

	{28845, 28733}, {28846, 28734}, {28847, 28760}, {28848, 28761}, {28849, 28762},
	{28850, 28777}, {28851, 28778}, {28852, 28779}, {28853, 28780}, {28854, 28781},
	{28855, 28824}, {28856, 28825}, {28857, 28826}, {28858, 28827}, {28859, 28828},
	{28860, 28829},

	{28861, 28682}, {28862, 28683}, {28863, 28684}, {28864, 28690}, {28865, 28691},
	{28866, 28692}, {28867, 28693}, {28868, 28697}, {28869, 28698}, {28870, 28699},
	{28871, 28700}, {28872, 28701}, {28873, 28703}, {28874, 28751}, {28875, 28752},
	{28876, 28753}, {28877, 28754},

	{28878, 28793}, {28879, 28794}, {28880, 28795}, {28881, 28796}, {28882, 28797},
	{28883, 28798}, {28884, 28799}, {28885, 28800}, {28886, 28806}
};

std::unordered_map<uint16_t, uint16_t> buildOpenedToBoxMap()
{
	std::unordered_map<uint16_t, uint16_t> reverse;
	reverse.reserve(constructionBoxToItem.size());
	for (const auto& [boxId, openedId] : constructionBoxToItem) {
		reverse[openedId] = boxId;
	}
	return reverse;
}

const std::unordered_map<uint16_t, uint16_t> openedConstructionToBox = buildOpenedToBoxMap();

// converte recursivamente: primeiro o conteúdo (se for container), depois o item em si
uint32_t convertConstructionItemRecursive(Item* item)
{
	if (!item) {
		return 0;
	}

	uint32_t converted = 0;

	Container* container = item->getContainer();
	if (container) {
		// snapshot da lista, pois transformItem() pode invalidar iteradores da ItemDeque original
		std::vector<Item*> contents(container->getItemList().begin(), container->getItemList().end());
		for (Item* innerItem : contents) {
			converted += convertConstructionItemRecursive(innerItem);
		}
	}

	auto it = openedConstructionToBox.find(item->getID());
	if (it != openedConstructionToBox.end()) {
		if (g_game.transformItem(item, it->second) != nullptr) {
			converted++;
		}
	}

	return converted;
}

} // namespace

uint32_t House::convertConstructionItems()
{
	uint32_t converted = 0;

	for (HouseTile* tile : houseTiles) {
		if (!tile) {
			continue;
		}

		TileItemVector* items = tile->getItemList();
		if (!items) {
			continue;
		}

		// snapshot também aqui: transformItem() no nível do tile pode mexer no TileItemVector
		std::vector<Item*> tileItems(items->begin(), items->end());
		for (Item* item : tileItems) {
			converted += convertConstructionItemRecursive(item);
		}
	}

	return converted;
}

House::House(uint32_t houseId) : id(houseId) {}

void House::addTile(HouseTile* tile)
{
	tile->setFlag(TILESTATE_PROTECTIONZONE);
	houseTiles.push_back(tile);
}

// Adicionada a função para acessar o número de tiles
size_t House::getHouseTileCount() const {
    return houseTiles.size();
}

// Verifica se existe um item especifico largado no chao de algum tile da casa
bool House::hasItemOnFloor(uint16_t itemId) const
{
	for (HouseTile* tile : houseTiles) {
		if (tile && tile->getItemTypeCount(itemId) > 0) {
			return true;
		}
	}
	return false;
}

void House::setOwner(uint32_t guid, bool updateDatabase/* = true*/, Player* player/* = nullptr*/)
{
    std::string guildName = "";

    if (guildHall && player) {
        Guild* guild = player->getGuild();
        if (guild) {
            guildName = guild->getName();
        }
    }

    if (updateDatabase && owner != guid) {
        Database& db = Database::getInstance();
        db.executeQuery(fmt::format("UPDATE `houses` SET `owner` = {:d}, `guildName` = '{:s}', `bid` = 0, `bid_end` = 0, `last_bid` = 0, `highest_bidder` = 0 WHERE `id` = {:d}", 
                        guid, db.escapeString(guildName), id));
    }

    if (isLoaded && owner == guid) {
        return;
    }

    isLoaded = true;

    if (owner != 0) {
        if (player) {
            transferToDepot(player);
        } else {
            transferToDepot();
        }

        for (HouseTile* tile : houseTiles) {
            if (const CreatureVector* creatures = tile->getCreatures()) {
                for (int32_t i = creatures->size(); --i >= 0;) {
                    kickPlayer(nullptr, (*creatures)[i]->getPlayer());
                }
            }
        }

        for (BedItem* bed : bedsList) {
            if (bed->getSleeper() != 0) {
                bed->wakeUp(nullptr);
            }
        }

        owner = 0;
        ownerAccountId = 0;
        setAccessList(SUBOWNER_LIST, "");
        setAccessList(GUEST_LIST, "");

        for (Door* door : doorSet) {
            door->setAccessList("");
        }
    } else {
        std::string strRentPeriod = asLowerCaseString(g_config.getString(ConfigManager::HOUSE_RENT_PERIOD));
        time_t currentTime = time(nullptr);
        if (strRentPeriod == "yearly") {
            currentTime += 24 * 60 * 60 * 365;
        } else if (strRentPeriod == "monthly") {
            currentTime += 24 * 60 * 60 * 30;
        } else if (strRentPeriod == "weekly") {
            currentTime += 24 * 60 * 60 * 7;
        } else if (strRentPeriod == "daily") {
            currentTime += 24 * 60 * 60;
        } else {
            currentTime = 0;
        }

        paidUntil = currentTime;
    }

    rentWarnings = 0;

    if (guid != 0) {
        std::string name = IOLoginData::getNameByGuid(guid);
        if (!name.empty()) {
            owner = guid;
            ownerName = name;
            ownerAccountId = IOLoginData::getAccountIdByPlayerName(name);

            if (guildHall && player) {
                Guild* guild = player->getGuild();
                if (guild) {
                    guildName = guild->getName(); 
                    std::string guestList;
                    const auto& members = guild->getMembers();
                    for (const auto& member : members) {
                        if (!guestList.empty()) {
                            guestList += ",";
                        }
                        guestList += member.name;
                    }
                    setAccessList(GUEST_LIST, guestList);
                }
            }
        }
    }

    this->guildName = guildName;
    updateDoorDescription();
}

void House::updateDoorDescription() const
{
    const int32_t housePricePerTile = g_config.getNumber(ConfigManager::HOUSE_PRICE);
    const int32_t houseRent = getHouseTileCount() * g_config.getNumber(ConfigManager::HOUSE_RENT);
    std::string ownerDisplayName = "Nobody";

    if (owner != 0) {
        ownerDisplayName = ownerName;
    }

    for (const auto& it : doorSet) {
        std::string description = fmt::format("It belongs to house '{:s}'. {:s} owns this house.", houseName, ownerDisplayName);

        if (g_config.getBoolean(ConfigManager::HOUSE_DOOR_SHOW_PRICE) && (housePricePerTile != -1) && (owner == 0)) {
            int32_t totalPrice = getHouseTileCount() * housePricePerTile;
            int32_t houseCoins = totalPrice / 1000; // Define aqui o valor da conversão (1k por 1 coin)

            description += fmt::format(" It costs {:d} gold coins or {:d} house coins.", totalPrice, houseCoins);
        }

        if (houseRent > 0) {
            description += fmt::format(" The rent is {:d} gold coins.", houseRent);
        } else {
            description += " The rent is 0 gold coins.";
        }

        it->setSpecialDescription(description);
    }
}

AccessHouseLevel_t House::getHouseAccessLevel(const Player* player) const
{
	if (!player) {
		return HOUSE_OWNER;
	}

	if (g_config.getBoolean(ConfigManager::HOUSE_OWNED_BY_ACCOUNT)) {
		if (ownerAccountId == player->getAccount()) {
			return HOUSE_OWNER;
		}
	}

	if (player->hasFlag(PlayerFlag_CanEditHouses)) {
		return HOUSE_OWNER;
	}

	if (player->getGUID() == owner) {
		return HOUSE_OWNER;
	}

	if (subOwnerList.isInList(player)) {
		return HOUSE_SUBOWNER;
	}

	if (guestList.isInList(player)) {
		return HOUSE_GUEST;
	}

	return HOUSE_NOT_INVITED;
}

bool House::kickPlayer(Player* player, Player* target)
{
	if (!target) {
		return false;
	}

	HouseTile* houseTile = dynamic_cast<HouseTile*>(target->getTile());
	if (!houseTile || houseTile->getHouse() != this) {
		return false;
	}

	if (getHouseAccessLevel(player) < getHouseAccessLevel(target) || target->hasFlag(PlayerFlag_CanEditHouses)) {
		return false;
	}

	Position oldPosition = target->getPosition();
	if (g_game.internalTeleport(target, getEntryPosition()) == RETURNVALUE_NOERROR) {
		g_game.addMagicEffect(oldPosition, CONST_ME_POFF);
		g_game.addMagicEffect(getEntryPosition(), CONST_ME_TELEPORT);
	}
	return true;
}

void House::setAccessList(uint32_t listId, const std::string& textlist)
{
	if (listId == GUEST_LIST) {
		guestList.parseList(textlist);
	} else if (listId == SUBOWNER_LIST) {
		subOwnerList.parseList(textlist);
	} else {
		Door* door = getDoorByNumber(listId);
		if (door) {
			door->setAccessList(textlist);
		}
		return;
	}

	//kick uninvited players
	for (HouseTile* tile : houseTiles) {
		if (CreatureVector* creatures = tile->getCreatures()) {
			for (int32_t i = creatures->size(); --i >= 0;) {
				Player* player = (*creatures)[i]->getPlayer();
				if (player && !isInvited(player)) {
					kickPlayer(nullptr, player);
				}
			}
		}
	}
}

bool House::transferToDepot() const
{
	if (townId == 0 || owner == 0) {
		return false;
	}

	Player* player = g_game.getPlayerByGUID(owner);
	if (player) {
		transferToDepot(player);
	} else {
		Player tmpPlayer(nullptr);
		if (!IOLoginData::loadPlayerById(&tmpPlayer, owner)) {
			return false;
		}

		transferToDepot(&tmpPlayer);
		IOLoginData::savePlayer(&tmpPlayer);
	}
	return true;
}

bool House::transferToDepot(Player* player) const
{
	if (townId == 0 || owner == 0) {
		return false;
	}

	ItemList moveItemList;
	for (HouseTile* tile : houseTiles) {
		if (const TileItemVector* items = tile->getItemList()) {
			for (Item* item : *items) {
				if (item->isPickupable()) {
					moveItemList.push_back(item);
				} else {
					Container* container = item->getContainer();
					if (container) {
						for (Item* containerItem : container->getItemList()) {
							moveItemList.push_back(containerItem);
						}
					}
				}
			}
		}
	}

	for (Item* item : moveItemList) {
		g_game.internalMoveItem(item->getParent(), player->getInbox(), INDEX_WHEREEVER, item, item->getItemCount(), nullptr, FLAG_NOLIMIT);
	}
	return true;
}

bool House::getAccessList(uint32_t listId, std::string& list) const
{
	if (listId == GUEST_LIST) {
		guestList.getList(list);
		return true;
	} else if (listId == SUBOWNER_LIST) {
		subOwnerList.getList(list);
		return true;
	}

	Door* door = getDoorByNumber(listId);
	if (!door) {
		return false;
	}

	return door->getAccessList(list);
}

bool House::isInvited(const Player* player) const
{
	return getHouseAccessLevel(player) != HOUSE_NOT_INVITED;
}

void House::addDoor(Door* door)
{
	door->incrementReferenceCounter();
	doorSet.insert(door);
	door->setHouse(this);
	updateDoorDescription();
}

void House::removeDoor(Door* door)
{
	auto it = doorSet.find(door);
	if (it != doorSet.end()) {
		door->decrementReferenceCounter();
		doorSet.erase(it);
	}
}

void House::addBed(BedItem* bed)
{
	bedsList.push_back(bed);
	bed->setHouse(this);
}

Door* House::getDoorByNumber(uint32_t doorId) const
{
	for (Door* door : doorSet) {
		if (door->getDoorId() == doorId) {
			return door;
		}
	}
	return nullptr;
}

Door* House::getDoorByPosition(const Position& pos)
{
	for (Door* door : doorSet) {
		if (door->getPosition() == pos) {
			return door;
		}
	}
	return nullptr;
}

bool House::canEditAccessList(uint32_t listId, const Player* player)
{
	switch (getHouseAccessLevel(player)) {
		case HOUSE_OWNER:
			return true;

		case HOUSE_SUBOWNER:
			return listId == GUEST_LIST;

		default:
			return false;
	}
}

HouseTransferItem* House::getTransferItem()
{
	if (transferItem != nullptr) {
		return nullptr;
	}

	transfer_container.setParent(nullptr);
	transferItem = HouseTransferItem::createHouseTransferItem(this);
	transfer_container.addThing(transferItem);
	return transferItem;
}

void House::resetTransferItem()
{
	if (transferItem) {
		Item* tmpItem = transferItem;
		transferItem = nullptr;
		transfer_container.setParent(nullptr);

		transfer_container.removeThing(tmpItem, tmpItem->getItemCount());
		g_game.ReleaseItem(tmpItem);
	}
}

HouseTransferItem* HouseTransferItem::createHouseTransferItem(House* house)
{
	HouseTransferItem* transferItem = new HouseTransferItem(house);
	transferItem->incrementReferenceCounter();
	transferItem->setID(ITEM_DOCUMENT_RO);
	transferItem->setSubType(1);
	transferItem->setSpecialDescription(fmt::format("It is a house transfer document for '{:s}'.", house->getName()));
	return transferItem;
}

void HouseTransferItem::onTradeEvent(TradeEvents_t event, Player* owner)
{
	if (event == ON_TRADE_TRANSFER) {
		if (house) {
			house->executeTransfer(this, owner);
		}

		g_game.internalRemoveItem(this, 1);
	} else if (event == ON_TRADE_CANCEL) {
		if (house) {
			house->resetTransferItem();
		}
	}
}

bool House::executeTransfer(HouseTransferItem* item, Player* newOwner)
{
	if (transferItem != item) {
		return false;
	}

	setOwner(newOwner->getGUID());
	transferItem = nullptr;
	return true;
}

void AccessList::parseList(const std::string& list)
{
	playerList.clear();
	guildRankList.clear();
	allowEveryone = false;
	this->list = list;
	if (list.empty()) {
		return;
	}

	std::istringstream listStream(list);
	std::string line;

	uint16_t lineNo = 1;
	while (getline(listStream, line)) {
		if (++lineNo > 100) {
			break;
		}

		trimString(line);
		trim_left(line, '\t');
		trim_right(line, '\t');
		trimString(line);

		if (line.empty() || line.front() == '#' || line.length() > 100) {
			continue;
		}

		toLowerCaseString(line);

		std::string::size_type at_pos = line.find("@");
		if (at_pos != std::string::npos) {
			if (at_pos == 0) {
				addGuild(line.substr(1));
			} else {
				addGuildRank(line.substr(0, at_pos - 1), line.substr(at_pos + 1));
			}
		} else if (line == "*") {
			allowEveryone = true;
		} else {
			addPlayer(line);
		}
	}
}

void AccessList::addPlayer(const std::string& name)
{
	Player* player = g_game.getPlayerByName(name);
	if (player) {
		playerList.insert(player->getGUID());
	} else {
		uint32_t guid = IOLoginData::getGuidByName(name);
		if (guid != 0) {
			playerList.insert(guid);
		}
	}
}

namespace {

const Guild* getGuildByName(const std::string& name)
{
	uint32_t guildId = IOGuild::getGuildIdByName(name);
	if (guildId == 0) {
		return nullptr;
	}
	
	return g_game.getGuild(guildId);
}

}

void AccessList::addGuild(const std::string& name)
{
	const Guild* guild = getGuildByName(name);
	if (guild) {
		for (auto rank : guild->getRanks()) {
			guildRankList.insert(rank->id);
		}
	}
}

void AccessList::addGuildRank(const std::string& name, const std::string& rankName)
{
	const Guild* guild = getGuildByName(name);
	if (guild) {
		GuildRank_ptr rank = guild->getRankByName(rankName);
		if (rank) {
			guildRankList.insert(rank->id);
		}
	}
}

bool AccessList::isInList(const Player* player) const
{
	if (allowEveryone) {
		return true;
	}

	auto playerIt = playerList.find(player->getGUID());
	if (playerIt != playerList.end()) {
		return true;
	}

	GuildRank_ptr rank = player->getGuildRank();
	return rank && guildRankList.find(rank->id) != guildRankList.end();
}

void AccessList::getList(std::string& list) const
{
	list = this->list;
}

Door::Door(uint16_t type) :	Item(type) {}

Attr_ReadValue Door::readAttr(AttrTypes_t attr, PropStream& propStream)
{
	if (attr == ATTR_HOUSEDOORID) {
		uint8_t doorId;
		if (!propStream.read<uint8_t>(doorId)) {
			return ATTR_READ_ERROR;
		}

		setDoorId(doorId);
		return ATTR_READ_CONTINUE;
	}
	return Item::readAttr(attr, propStream);
}

void Door::setHouse(House* house)
{
	if (this->house != nullptr) {
		return;
	}

	this->house = house;

	if (!accessList) {
		accessList.reset(new AccessList());
	}
}

bool Door::canUse(const Player* player)
{
	if (!house) {
		return true;
	}

	if (house->getHouseAccessLevel(player) >= HOUSE_SUBOWNER) {
		return true;
	}

	return accessList->isInList(player);
}

void Door::setAccessList(const std::string& textlist)
{
	if (!accessList) {
		accessList.reset(new AccessList());
	}

	accessList->parseList(textlist);
}

bool Door::getAccessList(std::string& list) const
{
	if (!house) {
		return false;
	}

	accessList->getList(list);
	return true;
}

void Door::onRemoved()
{
	Item::onRemoved();

	if (house) {
		house->removeDoor(this);
	}
}

House* Houses::getHouseByPlayerId(uint32_t playerId)
{
	for (const auto& it : houseMap) {
		if (it.second->getOwner() == playerId) {
			return it.second;
		}
	}
	return nullptr;
}

bool Houses::loadHousesXML(const std::string& filename)
{
	pugi::xml_document doc;
	pugi::xml_parse_result result = doc.load_file(filename.c_str());
	if (!result) {
		printXMLError("Error - Houses::loadHousesXML", filename, result);
		return false;
	}

	for (auto houseNode : doc.child("houses").children()) {
		pugi::xml_attribute houseIdAttribute = houseNode.attribute("houseid");
		if (!houseIdAttribute) {
			return false;
		}

		int32_t houseId = pugi::cast<int32_t>(houseIdAttribute.value());

		House* house = getHouse(houseId);
		if (!house) {
			std::cout << "Error: [Houses::loadHousesXML] Unknown house, id = " << houseId << std::endl;
			return false;
		}

		house->setName(houseNode.attribute("name").as_string());
		house->setGuildHall(houseNode.attribute("guildhall").as_bool());

		Position entryPos(
			pugi::cast<uint16_t>(houseNode.attribute("entryx").value()),
			pugi::cast<uint16_t>(houseNode.attribute("entryy").value()),
			pugi::cast<uint16_t>(houseNode.attribute("entryz").value())
		);
		if (entryPos.x == 0 && entryPos.y == 0 && entryPos.z == 0) {
			std::cout << "[Warning - Houses::loadHousesXML] House entry not set"
					    << " - Name: " << house->getName()
					    << " - House id: " << houseId << std::endl;
		}
		house->setEntryPos(entryPos);

		house->setRent(pugi::cast<uint32_t>(houseNode.attribute("rent").value()));
		house->setTownId(pugi::cast<uint32_t>(houseNode.attribute("townid").value()));

		house->setOwner(0, false);
	}
	return true;
}

void Houses::payHouses(RentPeriod_t rentPeriod) const
{
    if (rentPeriod == RENTPERIOD_NEVER) {
        return;
    }

    time_t currentTime = time(nullptr);
    for (const auto& it : houseMap) {
        House* house = it.second;
        if (house->getOwner() == 0) {
            continue;
        }

        const uint32_t rent = g_config.getNumber(ConfigManager::HOUSE_RENT) * house->getHouseTileCount(); // Use getHouseTileCount
        if (rent == 0) {
            continue;
        }

        time_t paidUntil = house->getPaidUntil();
        
        if (difftime(paidUntil, currentTime) <= 3 * 24 * 60 * 60 && house->getPayRentWarnings() == 0) {
            Player player(nullptr);
            if (IOLoginData::loadPlayerById(&player, house->getOwner())) {
                Item* letter = Item::CreateItem(ITEM_LETTER_STAMPED);
                
                std::string period;
                switch (rentPeriod) {
                    case RENTPERIOD_DAILY:
                        period = "daily";
                        break;
                    case RENTPERIOD_WEEKLY:
                        period = "weekly";
                        break;
                    case RENTPERIOD_MONTHLY:
                        period = "monthly";
                        break;
                    case RENTPERIOD_YEARLY:
                        period = "annual";
                        break;
                    default:
                        period = "periodic";
                        break;
                }

                letter->setText(fmt::format("Reminder! \nThe {:s} rent of {:d} gold for your house \"{:s}\" is due in 3 days. Please ensure you have sufficient funds to avoid losing the house.",
                                            period, rent, house->getName()));

                g_game.internalAddItem(player.getInbox(), letter, INDEX_WHEREEVER, FLAG_NOLIMIT);
                
                house->setPayRentWarnings(1);
                
                IOLoginData::savePlayer(&player);
            }
            continue;
        }

        if (paidUntil > currentTime) {
            continue;
        }

        Player player(nullptr);
        if (!IOLoginData::loadPlayerById(&player, house->getOwner())) {
			house->convertConstructionItems();
            house->setOwner(0);
            continue;
        }

        if (player.getBankBalance() >= rent) {
            player.setBankBalance(player.getBankBalance() - rent);

            time_t newPaidUntil = currentTime;
            switch (rentPeriod) {
                case RENTPERIOD_DAILY:
                    newPaidUntil += 24 * 60 * 60;
                    break;
                case RENTPERIOD_WEEKLY:
                    newPaidUntil += 24 * 60 * 60 * 7;
                    break;
                case RENTPERIOD_MONTHLY:
                    newPaidUntil += 24 * 60 * 60 * 30;
                    break;
                case RENTPERIOD_YEARLY:
                    newPaidUntil += 24 * 60 * 60 * 365;
                    break;
                default:
                    break;
            }
            house->setPaidUntil(newPaidUntil);
        } else {
            if (house->getPayRentWarnings() < 7) {
                int32_t daysLeft = 7 - house->getPayRentWarnings();
                Item* letter = Item::CreateItem(ITEM_LETTER_STAMPED);

                std::string period;
                switch (rentPeriod) {
                    case RENTPERIOD_DAILY:
                        period = "daily";
                        break;
                    case RENTPERIOD_WEEKLY:
                        period = "weekly";
                        break;
                    case RENTPERIOD_MONTHLY:
                        period = "monthly";
                        break;
                    case RENTPERIOD_YEARLY:
                        period = "annual";
                        break;
                    default:
                        break;
                }

                letter->setText(fmt::format("Warning! \nThe {:s} rent of {:d} gold for your house \"{:s}\" is payable. Have it within {:d} days or you will lose this house.",
                                            period, rent, house->getName(), daysLeft));

                g_game.internalAddItem(player.getInbox(), letter, INDEX_WHEREEVER, FLAG_NOLIMIT);
                house->setPayRentWarnings(house->getPayRentWarnings() + 1);
            } else {
				house->convertConstructionItems();
                house->setOwner(0, true, &player);
            }
        }
        IOLoginData::savePlayer(&player);
    }
}