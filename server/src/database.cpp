// Copyright 2022 The Forgotten Server Authors. All rights reserved.
// Use of this source code is governed by the GPL-2.0 License that can be found in the LICENSE file.

#include "otpch.h"

#include "configmanager.h"
#include "database.h"
#include "tools.h"

#include <atomic>
#include <fstream>
#include <iostream>
#include <mysql/errmsg.h>
#include <sstream>

extern ConfigManager g_config;

Database::~Database()
{
	if (handle != nullptr) {
		mysql_close(handle);
	}
}

bool Database::connect()
{
	// connection handle initialization
	handle = mysql_init(nullptr);
	if (!handle) {
		std::cout << std::endl << "Failed to initialize MySQL connection handle." << std::endl;
		return false;
	}

	// automatic reconnect
	//bool reconnect = true;
	//mysql_options(handle, MYSQL_OPT_RECONNECT, &reconnect);

	// connects to database
	if (!mysql_real_connect(handle, g_config.getString(ConfigManager::MYSQL_HOST).c_str(), g_config.getString(ConfigManager::MYSQL_USER).c_str(), g_config.getString(ConfigManager::MYSQL_PASS).c_str(), g_config.getString(ConfigManager::MYSQL_DB).c_str(), g_config.getNumber(ConfigManager::SQL_PORT), g_config.getString(ConfigManager::MYSQL_SOCK).c_str(), 0)) {
		std::cout << std::endl << "MySQL Error Message: " << mysql_error(handle) << std::endl;
		return false;
	}

	DBResult_ptr result = storeQuery("SHOW VARIABLES LIKE 'max_allowed_packet'");
	if (result) {
		maxPacketSize = result->getNumber<uint64_t>("Value");
	}
	return true;
}

bool Database::reconnect()
{
	std::cout << "[MySQL] Attempting to reconnect..." << std::endl;

	if (handle != nullptr) {
		mysql_close(handle);
	}

	handle = mysql_init(nullptr);
	if (!handle) {
		std::cout << "[MySQL ERROR] Failed to initialize MySQL handle for reconnect." << std::endl;
		return false;
	}

	if (!mysql_real_connect(handle, g_config.getString(ConfigManager::MYSQL_HOST).c_str(),
	                        g_config.getString(ConfigManager::MYSQL_USER).c_str(),
	                        g_config.getString(ConfigManager::MYSQL_PASS).c_str(),
	                        g_config.getString(ConfigManager::MYSQL_DB).c_str(),
	                        g_config.getNumber(ConfigManager::SQL_PORT),
	                        g_config.getString(ConfigManager::MYSQL_SOCK).c_str(), 0)) {
		std::cout << "[MySQL ERROR] Reconnection failed: " << mysql_error(handle) << std::endl;
		return false;
	}

	std::cout << "[MySQL] Reconnected successfully." << std::endl;
	return true;
}

bool Database::beginTransaction()
{
	if (!executeQuery("BEGIN")) {
		return false;
	}

	databaseLock.lock();
	return true;
}

bool Database::rollback()
{
	if (mysql_rollback(handle) != 0) {
		std::cout << "[Error - mysql_rollback] Message: " << mysql_error(handle) << std::endl;
		databaseLock.unlock();
		return false;
	}

	databaseLock.unlock();
	return true;
}

bool Database::commit()
{
	if (mysql_commit(handle) != 0) {
		std::cout << "[Error - mysql_commit] Message: " << mysql_error(handle) << std::endl;
		databaseLock.unlock();
		return false;
	}

	databaseLock.unlock();
	return true;
}

bool Database::executeQuery(const std::string& query)
{
	bool success = true;

	databaseLock.lock();

	while (mysql_real_query(handle, query.c_str(), query.length()) != 0) {
		std::cout << "[Error - mysql_real_query] Query: " << query.substr(0, 256) << std::endl
		          << "Message: " << mysql_error(handle) << std::endl;

		auto error = mysql_errno(handle);
		if (error != CR_SERVER_LOST && error != CR_SERVER_GONE_ERROR &&
		    error != CR_CONN_HOST_ERROR && error != 1053 /*ER_SERVER_SHUTDOWN*/ &&
		    error != CR_CONNECTION_ERROR) {
			success = false;
			break;
		}

		std::cout << "[MySQL] Lost connection, trying to reconnect..." << std::endl;
		if (!reconnect()) {
			std::cout << "[MySQL ERROR] Reconnect failed. Aborting query." << std::endl;
			success = false;
			break;
		}

		std::cout << "[MySQL] Reconnected. Retrying query..." << std::endl;
		std::this_thread::sleep_for(std::chrono::seconds(1));
	}

	MYSQL_RES* m_res = mysql_store_result(handle);
	databaseLock.unlock();

	if (m_res) {
		mysql_free_result(m_res);
	}

	return success;
}

DBResult_ptr Database::storeQuery(const std::string& query)
{
	databaseLock.lock();

retry:
	while (mysql_real_query(handle, query.c_str(), query.length()) != 0) {
		std::cout << "[Error - mysql_real_query] Query: " << query << std::endl
		          << "Message: " << mysql_error(handle) << std::endl;

		auto error = mysql_errno(handle);
		if (error != CR_SERVER_LOST && error != CR_SERVER_GONE_ERROR &&
		    error != CR_CONN_HOST_ERROR && error != 1053 /*ER_SERVER_SHUTDOWN*/ &&
		    error != CR_CONNECTION_ERROR) {
			break;
		}

		std::cout << "[MySQL] Lost connection, trying to reconnect..." << std::endl;
		if (!reconnect()) {
			std::cout << "[MySQL ERROR] Reconnect failed. Aborting query." << std::endl;
			databaseLock.unlock();
			return nullptr;
		}

		std::cout << "[MySQL] Reconnected. Retrying query..." << std::endl;
		std::this_thread::sleep_for(std::chrono::seconds(1));
	}

	MYSQL_RES* res = mysql_store_result(handle);
	if (res == nullptr) {
		std::cout << "[Error - mysql_store_result] Query: " << query << std::endl
		          << "Message: " << mysql_error(handle) << std::endl;

		auto error = mysql_errno(handle);
		if (error != CR_SERVER_LOST && error != CR_SERVER_GONE_ERROR &&
		    error != CR_CONN_HOST_ERROR && error != 1053 /*ER_SERVER_SHUTDOWN*/ &&
		    error != CR_CONNECTION_ERROR) {
			databaseLock.unlock();
			return nullptr;
		}

		std::cout << "[MySQL] Lost connection during result store, trying to reconnect..." << std::endl;
		if (!reconnect()) {
			std::cout << "[MySQL ERROR] Reconnect failed. Aborting storeQuery." << std::endl;
			databaseLock.unlock();
			return nullptr;
		}

		std::cout << "[MySQL] Reconnected. Retrying full query..." << std::endl;
		goto retry;
	}

	databaseLock.unlock();

	DBResult_ptr result = std::make_shared<DBResult>(res);
	if (!result->hasNext()) {
		return nullptr;
	}
	return result;
}

std::string Database::escapeString(const std::string& s) const
{
	return escapeBlob(s.c_str(), s.length());
}

std::string Database::escapeBlob(const char* s, uint32_t length) const
{
	// the worst case is 2n + 1
	size_t maxLength = (length * 2) + 1;

	std::string escaped;
	escaped.reserve(maxLength + 2);
	escaped.push_back('\'');

	if (length != 0) {
		char* output = new char[maxLength];
		mysql_real_escape_string(handle, output, s, length);
		escaped.append(output);
		delete[] output;
	}

	escaped.push_back('\'');
	return escaped;
}

DBResult::DBResult(MYSQL_RES* res)
{
	handle = res;

	size_t i = 0;

	MYSQL_FIELD* field = mysql_fetch_field(handle);
	while (field) {
		listNames[field->name] = i++;
		field = mysql_fetch_field(handle);
	}

	row = mysql_fetch_row(handle);
}

DBResult::~DBResult()
{
	mysql_free_result(handle);
}

std::string DBResult::getString(const std::string& s) const
{
	auto it = listNames.find(s);
	if (it == listNames.end()) {
		std::cout << "[Error - DBResult::getString] Column '" << s << "' does not exist in result set." << std::endl;
		return std::string();
	}

	if (row[it->second] == nullptr) {
		return std::string();
	}

	return std::string(row[it->second]);
}

const char* DBResult::getStream(const std::string& s, unsigned long& size) const
{
	auto it = listNames.find(s);
	if (it == listNames.end()) {
		std::cout << "[Error - DBResult::getStream] Column '" << s << "' doesn't exist in the result set" << std::endl;
		size = 0;
		return nullptr;
	}

	if (row[it->second] == nullptr) {
		size = 0;
		return nullptr;
	}

	size = mysql_fetch_lengths(handle)[it->second];
	return row[it->second];
}

bool DBResult::hasNext() const
{
	return row != nullptr;
}

bool DBResult::next()
{
	row = mysql_fetch_row(handle);
	return row != nullptr;
}

DBInsert::DBInsert(std::string query) : query(std::move(query))
{
	this->length = this->query.length();
}

bool DBInsert::addRow(const std::string& row)
{
	// adds new row to buffer
	const size_t rowLength = row.length();
	length += rowLength;
	if (length > Database::getInstance().getMaxPacketSize() && !execute()) {
		return false;
	}

	if (values.empty()) {
		values.reserve(rowLength + 2);
		values.push_back('(');
		values.append(row);
		values.push_back(')');
	} else {
		values.reserve(values.length() + rowLength + 3);
		values.push_back(',');
		values.push_back('(');
		values.append(row);
		values.push_back(')');
	}
	return true;
}

bool DBInsert::addRow(std::ostringstream& row)
{
	bool ret = addRow(row.str());
	row.str(std::string());
	return ret;
}

bool DBInsert::execute()
{
	if (values.empty()) {
		return true;
	}

	if (dump) {
		*dump << query << values << ";\n";
	}

	if (skipExecute) {
		values.clear();
		length = query.length();
		return true;
	}

	// executes buffer
	bool res = Database::getInstance().executeQuery(query + values);
	values.clear();
	length = query.length();
	return res;
}

void Database::backupAllTables()
{
	static std::atomic_flag running = ATOMIC_FLAG_INIT;
	if (running.test_and_set()) {
		return;
	}

	const std::string& dbName = g_config.getString(ConfigManager::MYSQL_DB);
	std::string tableName = "`" + dbName + "`.`accounts`";

	std::string timestamp = std::to_string(time(nullptr));
	std::string filePath = g_config.getString(ConfigManager::FILE_SAVE_FOLDER) + "/" + dbName + "_backup_" + timestamp + ".sql";

	MYSQL* backupHandle = mysql_init(nullptr);
	if (!backupHandle) {
		std::cerr << "[Backup] Erro ao inicializar a conexao de backup." << std::endl;
		running.clear();
		return;
	}

	if (!mysql_real_connect(
			backupHandle,
			g_config.getString(ConfigManager::MYSQL_HOST).c_str(),
			g_config.getString(ConfigManager::MYSQL_USER).c_str(),
			g_config.getString(ConfigManager::MYSQL_PASS).c_str(),
			dbName.c_str(),
			g_config.getNumber(ConfigManager::SQL_PORT),
			g_config.getString(ConfigManager::MYSQL_SOCK).c_str(),
			0))
	{
		std::cerr << "[Backup] Erro na conexao de backup: " << mysql_error(backupHandle) << std::endl;
		mysql_close(backupHandle);
		running.clear();
		return;
	}

	std::stringstream backupStream;
	backupStream << "-- Backup seguro (UPDATE com transacao) - " << timestamp << "\n\n";
	backupStream << "START TRANSACTION;\n";

	const std::string selectQuery = "SELECT `id`, `premium_points` FROM " + tableName;
	if (mysql_query(backupHandle, selectQuery.c_str()) != 0) {
		std::cerr << "[Backup] Erro ao consultar a tabela " << tableName << ": " << mysql_error(backupHandle) << std::endl;
		mysql_close(backupHandle);
		running.clear();
		return;
	}

	MYSQL_RES* dataRes = mysql_store_result(backupHandle);
	if (!dataRes) {
		std::cerr << "[Backup] Erro ao obter dados da tabela " << tableName << ": " << mysql_error(backupHandle) << std::endl;
		mysql_close(backupHandle);
		running.clear();
		return;
	}

	MYSQL_ROW row;
	int rowCount = 0;
	while ((row = mysql_fetch_row(dataRes)) != nullptr) {
		const char* id = row[0] ? row[0] : "0";
		const char* premium_points = row[1] ? row[1] : "0";

		backupStream << "UPDATE " << tableName << " SET "
			<< "`premium_points` = " << premium_points << " "
			<< "WHERE `id` = " << id << ";\n";

		rowCount++;
		if (rowCount % 500 == 0) {
			std::this_thread::yield();
		}
	}

	mysql_free_result(dataRes);

	backupStream << "COMMIT;\n\n";
	std::cout << "[Backup] Gerados " << rowCount << " comandos UPDATE de accounts." << std::endl;

	std::string backupData = backupStream.str();
	if (!ensureParentDirectory(filePath)) {
		mysql_close(backupHandle);
		running.clear();
		return;
	}

	std::ofstream outFile(filePath, std::ios::out);
	if (!outFile.is_open()) {
		std::cerr << "[Backup] Erro ao abrir o arquivo de backup: " << filePath << std::endl;
		mysql_close(backupHandle);
		running.clear();
		return;
	}

	outFile.write(backupData.data(), static_cast<std::streamsize>(backupData.size()));
	outFile.close();

	std::cout << "[Backup] Script de UPDATE salvo em: " << filePath << std::endl;

	zipBackupAsync(filePath);
	mysql_close(backupHandle);
	running.clear();
}
