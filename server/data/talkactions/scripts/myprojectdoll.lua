-- =========================================================
-- !myprojectdoll evolve — Evolui o item 28280 ou 28281 para o item
-- 28924, cobrando 400 premium points do jogador.
--
-- !myprojectdoll sell — Para quem ja evoluiu e ficou com o item
-- 28280/28281 "sobrando" no inventario (porque comprou os dois
-- ou porque ja tem o 28924, que e melhor). Remove o item antigo
-- e entrega 10x o item 28160 em troca. So funciona se o jogador
-- TAMBEM tiver o 28924 no inventario — se nao tiver o 28924, o
-- sistema entende que ele ainda usa o item antigo e bloqueia,
-- pra ninguem vender por engano o item que ainda esta usando.
--
-- Os premium points precisam ficar espelhados entre as duas
-- databases (myproject / myproject1), entao o debito do "evolve" e feito
-- com a lib de sync (account_sync.lua), que ja cuida de checar
-- ROW_COUNT() em cada banco e desfazer o debito parcial se um
-- dos dois falhar.
-- =========================================================

local EVOLVE_SOURCE_ITEMS = {28280, 28281}
local EVOLVE_TARGET_ITEM = 28924
local EVOLVE_COST_POINTS = 400

local SELL_REQUIRED_ITEM = 28924
local SELL_REWARD_ITEM = 28160
local SELL_REWARD_COUNT = 10

-- ── Helper: acha qual dos itens de origem (28280 ou 28281) o
-- jogador tem, com busca profunda (inclusive dentro de backpacks).
local function findSourceItem(player)
	for _, itemId in ipairs(EVOLVE_SOURCE_ITEMS) do
		local foundItem = player:getItemById(itemId, true)
		if foundItem then
			return foundItem
		end
	end

	return nil
end

-- =========================================================
-- EVOLVE
-- =========================================================
local function handleEvolve(player)
	local accountId = player:getAccountId()

	-- 1) Localiza o item de origem no inventario (28280 ou 28281).
	local sourceItem = findSourceItem(player)
	if not sourceItem then
		player:sendCancelMessage("Voce nao possui o item necessario para evoluir.")
		return false
	end

	local sourceItemId = sourceItem:getId()

	-- 2) Le o saldo atual de premium points direto na database local.
	--    So a leitura; o debito de verdade (nos dois bancos) acontece
	--    depois, via lib de sync, pra garantir que as databases nao
	--    fiquem divergentes.
	local resultId = db.storeQuery("SELECT `premium_points` FROM `accounts` WHERE `id` = " .. accountId)
	if not resultId then
		player:sendCancelMessage("Erro ao verificar seus premium points.")
		return false
	end

	local currentPoints = result.getNumber(resultId, "premium_points")
	result.free(resultId)

	if currentPoints < EVOLVE_COST_POINTS then
		player:sendCancelMessage("Voce precisa de " .. EVOLVE_COST_POINTS .. " premium points para evoluir esse item. Voce possui apenas " .. currentPoints .. ".")
		return false
	end

	-- 3) Remove o item de origem do jogador.
	if not player:removeItem(sourceItemId, 1) then
		player:sendCancelMessage("Erro ao remover o item para evolucao.")
		return false
	end

	-- 4) Desconta os premium points nas DUAS databases via lib de sync.
	--    Se falhar (ex: saldo mudou entre a leitura e o debito, ou erro
	--    no segundo banco), devolve o item de origem pro jogador nao
	--    perder nada.
	if not syncAccountRemovePremiumPoints(accountId, EVOLVE_COST_POINTS) then
		local refundItem = Game.createItem(sourceItemId, 1)
		if refundItem then
			player:addItemEx(refundItem, true)
		end

		player:sendCancelMessage("Voce nao possui premium points suficientes para evoluir esse item.")
		return false
	end

	-- 5) Cria o item evoluido e entrega pro jogador.
	local evolvedItem = Game.createItem(EVOLVE_TARGET_ITEM, 1)
	if not evolvedItem then
		-- Nao deveria acontecer, mas por seguranca desfaz o debito e
		-- devolve o item original.
		syncAccountAddPremiumPoints(accountId, EVOLVE_COST_POINTS)

		local refundItem = Game.createItem(sourceItemId, 1)
		if refundItem then
			player:addItemEx(refundItem, true)
		end

		player:sendCancelMessage("Erro ao criar o item evoluido. Nada foi cobrado.")
		return false
	end

	local addResult = player:addItemEx(evolvedItem, true)
	if addResult ~= RETURNVALUE_NOERROR then
		evolvedItem:remove()
		syncAccountAddPremiumPoints(accountId, EVOLVE_COST_POINTS)

		local refundItem = Game.createItem(sourceItemId, 1)
		if refundItem then
			player:addItemEx(refundItem, true)
		end

		player:sendCancelMessage("Voce nao tem espaco de inventario para receber o item evoluido. Nada foi cobrado.")
		return false
	end

	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Seu item foi evoluido com sucesso! Foram descontados " .. EVOLVE_COST_POINTS .. " premium points.")

	return false
end

-- =========================================================
-- SELL
-- =========================================================
local function handleSell(player)
	-- 1) Exige que o jogador ja tenha o item evoluido (28924).
	--    Isso garante que ele so pode vender o item antigo se ja
	--    tiver o novo — ou seja, o antigo esta mesmo "sobrando".
	--    Se nao tiver o 28924, bloqueia: provavelmente ele ainda
	--    usa o item antigo e nao deveria vende-lo por engano.
	local hasEvolvedItem = player:getItemById(SELL_REQUIRED_ITEM, true)
	if not hasEvolvedItem then
		player:sendCancelMessage("Voce so pode vender esse item se ja tiver o evil my project doll.")
		return false
	end

	-- 2) Localiza o item antigo (28280 ou 28281) que esta sobrando.
	local sourceItem = findSourceItem(player)
	if not sourceItem then
		player:sendCancelMessage("Voce nao possui nenhum item antigo para vender.")
		return false
	end

	local sourceItemId = sourceItem:getId()

	-- 3) Remove o item antigo do jogador.
	if not player:removeItem(sourceItemId, 1) then
		player:sendCancelMessage("Erro ao remover o item para a venda.")
		return false
	end

	-- 4) Entrega a recompensa (10x item 28160). Se nao houver espaco,
	--    desfaz a remocao devolvendo o item antigo, pra ninguem perder
	--    o item sem receber nada em troca.
	local rewardItem = Game.createItem(SELL_REWARD_ITEM, SELL_REWARD_COUNT)
	if not rewardItem then
		local refundItem = Game.createItem(sourceItemId, 1)
		if refundItem then
			player:addItemEx(refundItem, true)
		end

		player:sendCancelMessage("Erro ao criar a recompensa da venda. Nada foi removido.")
		return false
	end

	local addResult = player:addItemEx(rewardItem, true)
	if addResult ~= RETURNVALUE_NOERROR then
		rewardItem:remove()

		local refundItem = Game.createItem(sourceItemId, 1)
		if refundItem then
			player:addItemEx(refundItem, true)
		end

		player:sendCancelMessage("Voce nao tem espaco de inventario para receber a recompensa da venda.")
		return false
	end

	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Voce vendeu o item antigo e recebeu " .. SELL_REWARD_COUNT .. "x da recompensa!")

	return false
end

-- =========================================================
-- Roteador de subcomandos
-- =========================================================
function onSay(player, words, param)
	param = param and param:trim():lower() or ""

	if param == "evolve" then
		return handleEvolve(player)
	elseif param == "sell" then
		return handleSell(player)
	end

	player:sendCancelMessage("Use: !myprojectdoll evolve ou !myprojectdoll sell.")
	return false
end