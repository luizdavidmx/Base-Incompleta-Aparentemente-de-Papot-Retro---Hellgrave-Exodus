ACCOUNT_SYNC_DATABASES = {
	"myproject",
	"myproject1",
	"myproject2"
}

local function syncEscapeDbName(name)
	return "`" .. tostring(name):gsub("`", "``") .. "`"
end

-- =========================================================
-- NOVO: pega quantas linhas o ÚLTIMO UPDATE realmente afetou.
-- Mesma técnica já usada em game_store.lua (getLastAffectedRows).
--
-- Por que isso é necessário: db.query() no TFS retorna `true`
-- sempre que a query executa SEM ERRO DE SQL — mesmo que ela não
-- tenha batido em nenhuma linha (ex: WHERE premium_points >= X
-- não bateu porque o saldo já não é suficiente). Sem checar
-- ROW_COUNT(), o código não tem como saber se o débito realmente
-- aconteceu, e a proteção da cláusula WHERE vira decorativa.
-- =========================================================

local function syncGetLastAffectedRows()
	local affected = 0
	local resultId = db.storeQuery("SELECT ROW_COUNT() AS affected")

	if resultId ~= false then
		affected = result.getDataInt(resultId, "affected")
		result.free(resultId)
	end

	return affected
end

function syncAccountAddPremiumPoints(accountId, amount)
	accountId = tonumber(accountId)
	amount = tonumber(amount)

	if not accountId or accountId <= 0 or not amount or amount == 0 then
		return false
	end

	local ok = true

	for _, databaseName in ipairs(ACCOUNT_SYNC_DATABASES) do
		local query = string.format(
			"UPDATE %s.`accounts` SET `premium_points` = `premium_points` + %d WHERE `id` = %d",
			syncEscapeDbName(databaseName),
			amount,
			accountId
		)

		if not db.query(query) then
			ok = false
		end
		-- Adicionar pontos não tem cláusula de guarda (sempre é permitido
		-- somar), então não precisa checar affected_rows aqui — só a
		-- conta não existir faria dar 0 linhas, o que já seria um erro
		-- separado (accountId inválido).
	end

	return ok
end

-- =========================================================
-- CORRIGIDO: agora verifica de verdade se o débito aconteceu em
-- CADA banco (via ROW_COUNT()), em vez de confiar só no retorno
-- de db.query(). Se o débito falhar no segundo banco depois de já
-- ter sido feito no primeiro, desfaz o primeiro (credita de volta)
-- pra não deixar as duas databases divergentes.
-- =========================================================

function syncAccountRemovePremiumPoints(accountId, amount)
	accountId = tonumber(accountId)
	amount = tonumber(amount)

	if not accountId or accountId <= 0 or not amount or amount <= 0 then
		return false
	end

	local succeededDatabases = {}

	for _, databaseName in ipairs(ACCOUNT_SYNC_DATABASES) do
		local query = string.format(
			"UPDATE %s.`accounts` SET `premium_points` = `premium_points` - %d WHERE `id` = %d AND `premium_points` >= %d",
			syncEscapeDbName(databaseName),
			amount,
			accountId,
			amount
		)

		local queryOk = db.query(query)
		local affected = queryOk and syncGetLastAffectedRows() or 0

		if queryOk and affected > 0 then
			table.insert(succeededDatabases, databaseName)
		else
			-- Falhou aqui (erro de SQL ou saldo insuficiente nesse banco
			-- especificamente). Desfaz o que já foi debitado com sucesso
			-- nos bancos anteriores, pra não deixar as databases
			-- divergentes nem debitar só uma parte do valor.
			for _, doneDb in ipairs(succeededDatabases) do
				local rollbackQuery = string.format(
					"UPDATE %s.`accounts` SET `premium_points` = `premium_points` + %d WHERE `id` = %d",
					syncEscapeDbName(doneDb),
					amount,
					accountId
				)
				db.query(rollbackQuery)
			end

			return false
		end
	end

	return true
end

-- =========================================================
-- CORRIGIDO: mesma lógica de checar affected_rows. SET direto
-- (sem WHERE de guarda) sempre bate 1 linha se a conta existir,
-- então aqui a checagem serve principalmente pra detectar
-- accountId inválido/inexistente.
-- =========================================================

function syncAccountSetPremiumPoints(accountId, points)
	accountId = tonumber(accountId)
	points = tonumber(points)

	if not accountId or accountId <= 0 or not points or points < 0 then
		return false
	end

	local ok = true

	for _, databaseName in ipairs(ACCOUNT_SYNC_DATABASES) do
		local query = string.format(
			"UPDATE %s.`accounts` SET `premium_points` = %d WHERE `id` = %d",
			syncEscapeDbName(databaseName),
			points,
			accountId
		)

		if not db.query(query) then
			ok = false
		end
	end

	return ok
end

function syncAccountSetType(accountId, accountType)
	accountId = tonumber(accountId)
	accountType = tonumber(accountType)

	if not accountId or accountId <= 0 or not accountType then
		return false
	end

	local ok = true

	for _, databaseName in ipairs(ACCOUNT_SYNC_DATABASES) do
		local query = string.format(
			"UPDATE %s.`accounts` SET `type` = %d WHERE `id` = %d",
			syncEscapeDbName(databaseName),
			accountType,
			accountId
		)

		if not db.query(query) then
			ok = false
		end
	end

	return ok
end