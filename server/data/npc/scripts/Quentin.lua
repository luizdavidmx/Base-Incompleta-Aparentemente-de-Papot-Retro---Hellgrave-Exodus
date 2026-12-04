local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)              npcHandler:onCreatureAppear(cid)            end
function onCreatureDisappear(cid)           npcHandler:onCreatureDisappear(cid)         end
function onCreatureSay(cid, type, msg)      npcHandler:onCreatureSay(cid, type, msg)    end
function onThink()                          npcHandler:onThink()                        end
function onPlayerEndTrade(cid)              npcHandler:onPlayerEndTrade(cid)            end
function onPlayerCloseChannel(cid)          npcHandler:onPlayerCloseChannel(cid)        end

-- Twist of Fate
-- Implementado direto aqui (nao usa StdModule.say/StdModule.bless pra essa
-- keyword) porque parameters.text era uma TABELA de falas em sequencia, e
-- npcHandler:parseMessage (usado dentro de StdModule.say) so aceita string
-- - passar a tabela pra ele estourava erro de Lua e o NPC ficava mudo.
-- npcHandler:say() sozinho ja sabe exibir uma tabela em sequencia
-- (doNPCTalkALot), entao so precisamos montar a tabela com o preco ja
-- calculado e chamar say() direto, sem passar pelo parseMessage.
local function getPVPBlessCost(level)
	return math.min(2000 + math.max(0, level - 30) * 200, 50000)
end

local function twistOfFateOffer(cid, message, keywords, parameters, node)
	local npcHandler = parameters.npcHandler
	if not npcHandler:isFocused(cid) then
		return false
	end

	local player = Player(cid)
	local cost = getPVPBlessCost(player:getLevel())

	npcHandler:say({
		'This is a special blessing I can bestow upon you once you have obtained at least one of the other blessings and which functions a bit differently. ...',
		'It only works when you\'re killed by other adventurers, which means that at least half of the damage leading to your death was caused by others, not by monsters or the environment. ...',
		'The {twist of fate} will not reduce the death penalty like the other blessings, but instead prevent you from losing your other blessings as well as the amulet of loss, should you wear one. It costs the same as the other blessings. ...',
		'Would you like to receive that protection for a sacrifice of ' .. cost .. ' gold, child?'
	}, cid)

	return true
end

local function twistOfFateConfirm(cid, message, keywords, parameters, node)
	local npcHandler = parameters.npcHandler
	if not npcHandler:isFocused(cid) then
		return false
	end

	local player = Player(cid)
	local cost = getPVPBlessCost(player:getLevel())

	if player:hasBlessing(6) then
		npcHandler:say('Gods have already blessed you with this blessing!', cid)
	elseif not player:removeTotalMoney(cost) then
		npcHandler:say("You don't have enough money for blessing.", cid)
	else
		player:addBlessing(6)
		npcHandler:say('So receive the protection of the twist of fate, pilgrim.', cid)
	end

	npcHandler:resetNpc(cid)
	return true
end

local blessKeyword = keywordHandler:addKeyword({'twist of fate'}, twistOfFateOffer, {npcHandler = npcHandler})
	blessKeyword:addChildKeyword({'yes'}, twistOfFateConfirm, {npcHandler = npcHandler})
	blessKeyword:addChildKeyword({''}, StdModule.say, {npcHandler = npcHandler, text = 'Fine. You are free to decline my offer.', reset = true})

function creatureSayCallback(cid, type, msg)
    if not npcHandler:isFocused(cid) then
        return false
    end

    local p = Player(cid)
    local heal = false
    local hp = p:getHealth()

    if msgcontains(msg, "heal") then
        if getCreatureCondition(cid, CONDITION_FIRE) then
            selfSay("You are burning. I will help you.", cid)
            doRemoveCondition(cid, CONDITION_FIRE)
            heal = true

        elseif getCreatureCondition(cid, CONDITION_POISON) then
            selfSay("You are poisoned. I will cure you.", cid)
            doRemoveCondition(cid, CONDITION_POISON)
            heal = true

        elseif getCreatureCondition(cid, CONDITION_ENERGY) then
            selfSay("You are electrificed. I will help you.", cid)
            doRemoveCondition(cid, CONDITION_ENERGY)
            heal = true

        elseif getCreatureCondition(cid, CONDITION_PARALYZE) then
            selfSay("You are paralyzed. I will cure you.", cid)
            doRemoveCondition(cid, CONDITION_PARALYZE)
            heal = true

        elseif getCreatureCondition(cid, CONDITION_DROWN) then
            selfSay("You are drowing. I will help you.", cid)
            doRemoveCondition(cid, CONDITION_DROWN)
            heal = true

        elseif getCreatureCondition(cid, CONDITION_FREEZING) then
            selfSay("You are cold! I will help you.", cid)
            doRemoveCondition(cid, CONDITION_FREEZING)
            heal = true

        elseif getCreatureCondition(cid, CONDITION_BLEEDING) then
            selfSay("You are bleeding! I will help you.", cid)
            doRemoveCondition(cid, CONDITION_BLEEDING)
            heal = true

        elseif getCreatureCondition(cid, CONDITION_DAZZLED) then
            selfSay("You are dazzled! Do not mess with holy creatures anymore!", cid)
            doRemoveCondition(cid, CONDITION_DAZZLED)
            heal = true

        elseif getCreatureCondition(cid, CONDITION_CURSED) then
            selfSay("You are cursed! I will remove it.", cid)
            doRemoveCondition(cid, CONDITION_CURSED)
            heal = true

        elseif hp < 65 then
            selfSay("You are looking really bad. Let me heal your wounds.", cid)
            local healAmount = math.random(25, 45)
            p:addHealth(healAmount)
            heal = true
        end

        if heal then
            p:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
        else
            local msgheal = {
                "You aren't looking really bad, " .. getCreatureName(cid) .. ". I only help in cases of real emergencies. Raise your health simply by eating {food}.",
                "Seriously? It's just a scratch",
                "Don't be a child. You don't need any help with your health.",
                "I'm not an expert. If you need help find a medic.",
                "Don't even waste my time, I have bigger problems than your scratched armor."
            }

            selfSay(msgheal[math.random(1, #msgheal)], cid)
        end

        return true
    end

    return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())