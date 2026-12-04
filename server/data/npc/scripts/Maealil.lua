local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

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

-- Adventurer Stone
keywordHandler:addKeyword({'adventurer stone'}, StdModule.say, {npcHandler = npcHandler, text = 'Keep your adventurer\'s stone well.'}, function(player) return player:getItemById(18559, true) end)

local stoneKeyword = keywordHandler:addKeyword({'adventurer stone'}, StdModule.say, {npcHandler = npcHandler, text = 'Ah, you want to replace your adventurer\'s stone for free?'}, function(player) return player:getStorageValue(Storage.AdventurersGuild.FreeStone.Maealil) ~= 1 end)
	stoneKeyword:addChildKeyword({'yes'}, StdModule.say, {npcHandler = npcHandler, text = 'Here you are. Take care.', reset = true}, nil, function(player) player:addItem(18559, 1) player:setStorageValue(Storage.AdventurersGuild.FreeStone.Maealil, 1) end)
	stoneKeyword:addChildKeyword({''}, StdModule.say, {npcHandler = npcHandler, text = 'No problem.', reset = true})

local stoneKeyword = keywordHandler:addKeyword({'adventurer stone'}, StdModule.say, {npcHandler = npcHandler, text = 'Ah, you want to replace your adventurer\'s stone for 30 gold?'})
	stoneKeyword:addChildKeyword({'yes'}, StdModule.say, {npcHandler = npcHandler, text = 'Here you are. Take care.', reset = true},
		function(player) return player:getMoney() >= 30 end,
		function(player) player:removeTotalMoney(30) player:addItem(18559, 1) end
	)
	stoneKeyword:addChildKeyword({'yes'}, StdModule.say, {npcHandler = npcHandler, text = 'Sorry, you don\'t have enough money.', reset = true})
	stoneKeyword:addChildKeyword({''}, StdModule.say, {npcHandler = npcHandler, text = 'No problem.', reset = true})

-- Wooden Stake
keywordHandler:addKeyword({'stake'}, StdModule.say, {npcHandler = npcHandler, text = 'I think you have forgotten to bring your stake.'}, function(player) return player:getStorageValue(Storage.FriendsandTraders.TheBlessedStake) == 3 and player:getItemCount(5941) == 0 end)

local stakeKeyword = keywordHandler:addKeyword({'stake'}, StdModule.say, {npcHandler = npcHandler, text = 'Yes, I was informed what to do. Are you prepared to receive my line of the prayer?'}, function(player) return player:getStorageValue(Storage.FriendsandTraders.TheBlessedStake) == 3 end)
	stakeKeyword:addChildKeyword({'yes'}, StdModule.say, {npcHandler = npcHandler, text = 'So receive my prayer: \'Peace may fill your soul - evil shall be cleansed\'. Now, bring your stake to Yberius in the Venore temple for the next line of the prayer. I will inform him what to do.', reset = true}, nil,
		function(player) player:setStorageValue(Storage.FriendsandTraders.TheBlessedStake, 4) player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE) end
	)
	stakeKeyword:addChildKeyword({''}, StdModule.say, {npcHandler = npcHandler, text = 'I will wait for you.', reset = true})

keywordHandler:addKeyword({'stake'}, StdModule.say, {npcHandler = npcHandler, text = 'You should visit Yberius in the Venore temple now.'}, function(player) return player:getStorageValue(Storage.FriendsandTraders.TheBlessedStake) == 4 end)
keywordHandler:addKeyword({'stake'}, StdModule.say, {npcHandler = npcHandler, text = 'You already received my line of the prayer.'}, function(player) return player:getStorageValue(Storage.FriendsandTraders.TheBlessedStake) > 4 end)
keywordHandler:addKeyword({'stake'}, StdModule.say, {npcHandler = npcHandler, text = 'A blessed stake? That is a strange request. Maybe Quentin knows more, he is one of the oldest monks after all.'})

-- Healing
local function addHealKeyword(text, condition, effect)
	keywordHandler:addKeyword({'heal'}, StdModule.say, {npcHandler = npcHandler, text = text},
		function(player) return player:getCondition(condition) ~= nil end,
		function(player)
			player:removeCondition(condition)
			player:getPosition():sendMagicEffect(effect)
		end
	)
end

addHealKeyword('You are burning. Let me quench those flames.', CONDITION_FIRE, CONST_ME_MAGIC_GREEN)
addHealKeyword('You are poisoned. Let me soothe your pain.', CONDITION_POISON, CONST_ME_MAGIC_RED)
addHealKeyword('You are electrified, my child. Let me help you to stop trembling.', CONDITION_ENERGY, CONST_ME_MAGIC_GREEN)

keywordHandler:addKeyword({'heal'}, StdModule.say, {npcHandler = npcHandler, text = 'You are hurt, my child. I will heal your wounds.'},
	function(player) return player:getHealth() < 40 end,
	function(player)
		local health = player:getHealth()
		local healAmount = math.random(25, 45)
		if health < 40 then player:addHealth(healAmount) end
		player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
	end
)

-- Basic
keywordHandler:addKeyword({'pilgrimage'}, StdModule.say, {npcHandler = npcHandler, text = 'Whenever you receive a lethal wound, your vital force is damaged and there is a chance that you lose some of your equipment. With every single of the five {blessings} you have, this damage and chance of loss will be reduced.'})
keywordHandler:addKeyword({'blessings'}, StdModule.say, {npcHandler = npcHandler, text = 'There are five blessings available in five sacred places: the {spiritual} shielding, the spark of the {phoenix}, the {embrace} of Tibia, the fire of the {suns} and the wisdom of {solitude}. Additionally, you can receive the {twist of fate} here.'})
keywordHandler:addKeyword({'spiritual'}, StdModule.say, {npcHandler = npcHandler, text = 'I see you received the spiritual shielding in the whiteflower temple south of Thais.'}, function(player) return player:hasBlessing(1) end)
keywordHandler:addAliasKeyword({'shield'})
keywordHandler:addKeyword({'embrace'}, StdModule.say, {npcHandler = npcHandler, text = 'I can sense that the druids north of Carlin have provided you with the Embrace of Tibia.'}, function(player) return player:hasBlessing(2) end)
keywordHandler:addKeyword({'suns'}, StdModule.say, {npcHandler = npcHandler, text = 'I can see you received the blessing of the two suns in the suntower near Ab\'Dendriel.'}, function(player) return player:hasBlessing(3) end)
keywordHandler:addAliasKeyword({'fire'})
keywordHandler:addKeyword({'phoenix'}, StdModule.say, {npcHandler = npcHandler, text = 'I can sense that the spark of the phoenix already was given to you by the dwarven priests of earth and fire in Kazordoon.'}, function(player) return player:hasBlessing(4) end)
keywordHandler:addAliasKeyword({'spark'})
keywordHandler:addKeyword({'solitude'}, StdModule.say, {npcHandler = npcHandler, text = 'I can sense you already talked to the hermit Eremo on the isle of Cormaya and received this blessing.'}, function(player) return player:hasBlessing(5) end)
keywordHandler:addAliasKeyword({'wisdom'})
keywordHandler:addKeyword({'spiritual'}, StdModule.say, {npcHandler = npcHandler, text = 'You can ask for the blessing of spiritual shielding in the whiteflower temple south of Thais.'})
keywordHandler:addAliasKeyword({'shield'})
keywordHandler:addKeyword({'embrace'}, StdModule.say, {npcHandler = npcHandler, text = 'The druids north of Carlin will provide you with the embrace of Tibia.'})
keywordHandler:addKeyword({'suns'}, StdModule.say, {npcHandler = npcHandler, text = 'You can ask for the blessing of the two suns in the suntower near Ab\'Dendriel.'})
keywordHandler:addAliasKeyword({'fire'})
keywordHandler:addKeyword({'phoenix'}, StdModule.say, {npcHandler = npcHandler, text = 'The spark of the phoenix is given by the dwarven priests of earth and fire in Kazordoon.'})
keywordHandler:addAliasKeyword({'spark'})
keywordHandler:addKeyword({'solitude'}, StdModule.say, {npcHandler = npcHandler, text = 'Talk to the hermit Eremo on the isle of Cormaya about this blessing.'})
keywordHandler:addAliasKeyword({'wisdom'})

--Runes
keywordHandler:addSpellKeyword({'ultimate', 'healing', 'rune'}, {npcHandler = npcHandler, spellName = 'Ultimate Healing Rune', price = 1500, magiclevel = 11, vocation = {2,6}})
keywordHandler:addSpellKeyword({'intense', 'healing', 'rune'}, {npcHandler = npcHandler, spellName = 'Intense Healing Rune', price = 600, magiclevel = 1, vocation = {2,6}})
keywordHandler:addSpellKeyword({'antidote', 'rune'}, {npcHandler = npcHandler, spellName = 'Antidote Rune', price = 600, magiclevel = 5, vocation = {2,6}})

--Spells
keywordHandler:addSpellKeyword({'light', 'healing'}, {npcHandler = npcHandler, spellName = 'Light Healing', price = 150, magiclevel = 1, vocation = {2,3,6,7}})
keywordHandler:addSpellKeyword({'antidote'}, {npcHandler = npcHandler, spellName = 'Antidote', price = 150, magiclevel = 1, vocation = {2,3,6,7}})
keywordHandler:addSpellKeyword({'intense', 'healing'}, {npcHandler = npcHandler, spellName = 'Intense Healing', price = 350, magiclevel = 3, vocation = {2,3,6,7}})
keywordHandler:addSpellKeyword({'ultimate', 'healing'}, {npcHandler = npcHandler, spellName = 'Ultimate Healing', price = 1000, magiclevel = 8, vocation = {2,3,6,7}})

keywordHandler:addKeyword({'heal'}, StdModule.say, {npcHandler = npcHandler, text = 'You aren\'t looking that bad. Sorry, I can\'t help you. But if you are looking for additional protection you should go on the {pilgrimage} of ashes or get the protection of the {twist of fate} here.'})

-- Sistema de listagem de spells disponíveis
keywordHandler:addKeyword({"spells"}, function(cid, words, message)
    local player = Player(cid)
    if not player then
        return false
    end
    local playerVocation = player:getVocation():getId()

    if not keywordHandler.spellKeywords or type(keywordHandler.spellKeywords) ~= "table" then
        npcHandler:say("I have no spells to offer at the moment.", cid)
        return true
    end

    local foundSpells = {}
    local spellSet = {}

    for _, spellData in pairs(keywordHandler.spellKeywords) do
        local isVocationMatch = false

        if type(spellData.vocation) == "table" then
            if isInArray(spellData.vocation, playerVocation) then
                isVocationMatch = true
            end
        else
            if spellData.vocation == playerVocation then
                isVocationMatch = true
            end
        end

        if isVocationMatch and not spellSet[spellData.spellName] and not player:hasLearnedSpell(spellData.spellName) then
            table.insert(foundSpells, "{" .. spellData.spellName .. "}")
            spellSet[spellData.spellName] = true
        end
    end

    if #foundSpells == 0 then
        npcHandler:say("You have already learned all the spells I can teach you.", cid)
    else
        local spellList = "Here are the spells available for your vocation: " .. table.concat(foundSpells, ", ")
        npcHandler:say(spellList, cid)
    end

    return true
end)

npcHandler:setMessage(MESSAGE_GREET, 'Welcome, young |PLAYERNAME|! If you are heavily wounded or poisoned, I can {heal} you for free.')
npcHandler:setMessage(MESSAGE_WALKAWAY, 'Remember: If you are heavily wounded or poisoned, I can heal you for free.')
npcHandler:setMessage(MESSAGE_FAREWELL, 'May the gods bless you, |PLAYERNAME|!')

local focusModule = FocusModule:new()
focusModule:addGreetMessage({'hi', 'hello', 'ashari'})
focusModule:addFarewellMessage({'bye', 'farewell', 'asgha thrazi'})
npcHandler:addModule(focusModule)
