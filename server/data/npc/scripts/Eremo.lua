local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)            npcHandler:onCreatureAppear(cid)            end
function onCreatureDisappear(cid)        npcHandler:onCreatureDisappear(cid)            end
function onCreatureSay(cid, type, msg)
    npcHandler:onCreatureSay(cid, type, msg)

    local player = Player(cid)
    if not player then
        return
    end

    local BLESSCOST = 10000

    local blessKeyword = keywordHandler:addKeyword({'solitude'}, StdModule.say, {npcHandler = npcHandler, text = 'Would you like to receive that protection for a sacrifice of '..BLESSCOST..' gold, child?'})
    blessKeyword:addChildKeyword({'yes'}, StdModule.bless, {npcHandler = npcHandler, text = 'So receive the wisdom of solitude, pilgrim.', cost = BLESSCOST, bless = 5})
    blessKeyword:addChildKeyword({''}, StdModule.say, {npcHandler = npcHandler, text = 'Fine. You are free to decline my offer.', reset = true})
    keywordHandler:addAliasKeyword({'wisdom'})

    local travelKeyword = keywordHandler:addKeyword({'cormaya'}, StdModule.say, {npcHandler = npcHandler, text = 'Should I teleport you back to Pemaret?'})
    travelKeyword:addChildKeyword({'yes'}, 
        function(cid, npcHandler)
            local player = Player(cid)
            if not player then return end
            player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
            player:teleportTo(Position(33287, 31956, 7))
            player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
            selfSay('Safe travels, adventurer.', cid) -- Correção aqui
        end, 
        {npcHandler = npcHandler}
    )
    travelKeyword:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, text = 'Maybe later.', reset = true})
end

local function Cptl(f, r)
	return f:upper()..r:lower()
end

local exhausts = 159321

function creatureSayCallback(cid, type, msg)       
	local player, cmsg = Player(cid), msg:gsub("(%a)([%w_']*)", Cptl)
	if not npcHandler:isFocused(cid) then
	   if os.time() < getPlayerStorageValue(cid, exhausts) then
		   npcHandler:say('Sorry, but you need to wait two seconds before travel again.', cid)
		   player:getPosition():sendMagicEffect(CONST_ME_POFF)
   elseif msg == "bring me to cormaya" then
			npcHandler:addFocus(cid)
		   local randomPositionscormaya = {
		   Position(33287, 31956, 7)}                     
		   local playerpos = player:getPosition()
		   local randomPositionscormaya = randomPositionscormaya[math.random(#randomPositionscormaya)]
			   if (doPlayerRemoveMoney(cid, 0) == TRUE) then         
				   player:teleportTo(randomPositionscormaya, false)                 
				   randomPositionscormaya:sendMagicEffect(CONST_ME_TELEPORT)
				   doSendMagicEffect(randomPositionscormaya,11)                         
			   else
				   npcHandler:say('Not enough gold.', cid)
				   npcHandler:releaseFocus(cid)
			   end
   elseif msg == "kick" then
			npcHandler:addFocus(cid)
		   local randomPositionskick = {
		   Position(33174, 31773, 6),
		   Position(33175, 31771, 6),
		   Position(33177, 31772, 6)}
		   local playerpos = player:getPosition()
		   local randomPositionkick = randomPositionskick[math.random(#randomPositionskick)]
			   if (doPlayerRemoveMoney(cid, 100) == TRUE) then         
				   player:teleportTo(randomPositionkick, false)                         
				   randomPositionkick:sendMagicEffect(CONST_ME_TELEPORT)
				   doSendMagicEffect(randomPositionkick,11)                       
			   else
				   npcHandler:say('Not enough gold.', cid)
				   npcHandler:releaseFocus(cid)
			   end
	   end 
	   setPlayerStorageValue(cid, exhausts, 2 + os.time())
   end
   return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

function onThink()                npcHandler:onThink()                    end

keywordHandler:addSpellKeyword({'wild', 'growth'}, {npcHandler = npcHandler, spellName = 'Wild Growth', price = 2000, magiclevel = 13 , vocation = 6})
keywordHandler:addSpellKeyword({'Challenge'}, {npcHandler = npcHandler, spellName = 'Challenge', price = 2000, magiclevel = 4 , vocation = 8})
keywordHandler:addSpellKeyword({'Enchant', 'Staff'}, {npcHandler = npcHandler, spellName = 'Enchant Staff', price = 2000, magiclevel = 22 , vocation = 5})
keywordHandler:addSpellKeyword({'Power', 'Bolt'}, {npcHandler = npcHandler, spellName = 'Conjure Power Bolt', price = 2000, magiclevel = 14 , vocation = 7})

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

npcHandler:setMessage(MESSAGE_GREET, 'Welcome to my little garden, adventurer |PLAYERNAME|, are you looking for the {solitude} bless, to {trade} an amulet of loss, or to learn new {spells}?')
npcHandler:setMessage(MESSAGE_FAREWELL, 'It was a pleasure to help you, |PLAYERNAME|.')
npcHandler:setMessage(MESSAGE_WALKAWAY, 'It was a pleasure to help you, |PLAYERNAME|.')

npcHandler:addModule(FocusModule:new())
