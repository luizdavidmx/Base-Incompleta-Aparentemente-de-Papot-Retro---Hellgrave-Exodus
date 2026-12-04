-- ATENÇÃO: verifique se essa storage não está em uso em nenhum outro sistema seu antes de subir pra produção.
local STORAGE_BATTLEPASS_COMPENSATION_CLAIMED = 9838218

local function loadBattlepassRewards()
	if not battlepassrewards then
		dofile("data/LUA/battlepass.lua")
	end

	return battlepassrewards
end

local function normalizeRewards(rewards)
	if not rewards then
		return {}
	end

	-- Caso seja um único reward: { itemId = 2160, amount = 1 }
	if rewards.itemId or rewards.outfitId or rewards.mountId or rewards.premium then
		return { rewards }
	end

	-- Caso seja uma lista de rewards: { {itemId=..}, {premium=..} }
	return rewards
end

local function giveReward(player, reward)
	local amount = reward.amount or 1

	if reward.itemId and reward.itemId > 0 then
		-- Entrega via inbox/correio, igual o sistema faz quando o player sobe de level naturalmente.
		-- Evita perder item por inventário cheio.
		local inbox = player:getInbox()
		if inbox then
			inbox:addItem(reward.itemId, amount)
		else
			player:addItem(reward.itemId, amount)
		end
		return true
	end

	if reward.outfitId and reward.outfitId > 0 then
		player:addOutfit(reward.outfitId, amount)
		return true
	end

	if reward.mountId and reward.mountId > 0 then
		player:addMount(reward.mountId)
		return true
	end

	if reward.premium and reward.premium > 0 then
		player:setPremiumEndsAt(player:getPremiumEndsAt() + (reward.premium * 24 * 60 * 60))
		return true
	end

	return false
end

function onSay(player, words, param)
	if player:getStorageValue(STORAGE_BATTLEPASS_COMPENSATION_CLAIMED) == 1 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE,"Voce ja resgatou a compensacao do BattlePass. Este comando so pode ser usado uma vez.")
		return true
	end

	if not player:hasBattlepassPremium() then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE,"Este comando e exclusivo para jogadores que adquiriram o BattlePass Premium.")
		return true
	end

	local rewardsTable = loadBattlepassRewards()
	if not rewardsTable then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE,"Erro: tabela de rewards do BattlePass nao carregou. Contate um administrador.")
		return true
	end

	local delivered = 0

	for level = 1, 50 do
		local levelData = rewardsTable[level]
		if levelData then
			local freeRewards = normalizeRewards(levelData.freeReward)
			local premiumRewards = normalizeRewards(levelData.premiumReward)

			for _, reward in ipairs(freeRewards) do
				if giveReward(player, reward) then
					delivered = delivered + 1
				end
			end

			for _, reward in ipairs(premiumRewards) do
				if giveReward(player, reward) then
					delivered = delivered + 1
				end
			end
		end
	end

	-- Marca como usado ANTES de qualquer possibilidade de erro no meio do loop já ter sido evitada acima (loop não pode falhar de forma que trave o storage set).
	player:setStorageValue(STORAGE_BATTLEPASS_COMPENSATION_CLAIMED, 1)

	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Compensacao do BattlePass resgatada com sucesso! " .. delivered .. " recompensas entregues (itens foram para seu correio/inbox).")

	return true
end