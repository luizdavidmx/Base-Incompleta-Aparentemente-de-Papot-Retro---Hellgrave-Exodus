local function trim(str)
	return str:match("^%s*(.-)%s*$")
end

local function splitParam(param)
	if not param or param == "" then
		return nil, nil
	end

	local name, level = param:match("^(.-),%s*(%d+)%s*$")
	if not name or not level then
		return nil, nil
	end

	return trim(name), tonumber(level)
end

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

	-- Caso premiumReward seja assim:
	-- premiumReward = { itemId = 2160, amount = 1 }
	if rewards.itemId or rewards.outfitId or rewards.mountId or rewards.premium then
		return { rewards }
	end

	-- Caso premiumReward seja assim:
	-- premiumReward = {
	--     { itemId = 2160, amount = 1 },
	--     { premium = 7 }
	-- }
	return rewards
end

local function givePremiumReward(target, reward)
	local amount = reward.amount or 1

	if reward.itemId and reward.itemId > 0 then
		target:addItem(reward.itemId, amount)
		return true
	end

	if reward.outfitId and reward.outfitId > 0 then
		target:addOutfit(reward.outfitId, amount)
		return true
	end

	if reward.mountId and reward.mountId > 0 then
		target:addMount(reward.mountId)
		return true
	end

	if reward.premium and reward.premium > 0 then
		if target.addPremiumDays then
			target:addPremiumDays(reward.premium)
			return true
		else
			return false
		end
	end

	return false
end

function onSay(player, words, param)
	-- Debug inicial pra saber se o comando está chamando o script
	-- Depois que funcionar, pode remover essa linha
	player:sendTextMessage(MESSAGE_STATUS_CONSOLE_BLUE, "Comando /addbattlepass executado. Param: " .. tostring(param))

	if not player:getGroup():getAccess() then
		player:sendCancelMessage("Voce nao tem permissao para usar esse comando.")
		return true
	end

	local targetName, level = splitParam(param)
	if not targetName or not level then
		player:sendCancelMessage("Use: /addbattlepass Player Name, level")
		return true
	end

	local target = Player(targetName)
	if not target then
		player:sendCancelMessage("Player precisa estar online.")
		return true
	end

	local rewardsTable = loadBattlepassRewards()
	if not rewardsTable then
		player:sendCancelMessage("Tabela battlepassrewards nao carregou.")
		return true
	end

	local levelData = rewardsTable[level]
	if not levelData then
		player:sendCancelMessage("BattlePass level " .. level .. " nao encontrado.")
		return true
	end

	local premiumRewards = normalizeRewards(levelData.premiumReward)
	if #premiumRewards == 0 then
		player:sendCancelMessage("Esse level nao tem premium reward.")
		return true
	end

	local delivered = 0

	for _, reward in ipairs(premiumRewards) do
		if givePremiumReward(target, reward) then
			delivered = delivered + 1
		end
	end

	if delivered == 0 then
		player:sendCancelMessage("Nenhuma premium reward foi entregue.")
		return true
	end

	target:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Voce recebeu a premium reward do BattlePass level " .. level .. ".")
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Premium reward do BattlePass level " .. level .. " entregue para " .. target:getName() .. ".")

	return true
end