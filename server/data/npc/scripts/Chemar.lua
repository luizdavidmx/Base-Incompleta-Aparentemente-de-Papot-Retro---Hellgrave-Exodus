 local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()		npcHandler:onThink()		end

local voices = {
	{ text = 'Ask me if you need letters or parcels. I\'ll deliver them via airmail, of course!' },
	{ text = 'Feel the wind in your hair during one of my carpet rides!' }
}

npcHandler:addModule(VoiceModule:new(voices))

-- Travel
local function addTravelKeyword(keyword, cost, destination)
	--if keyword == 'farmine' then
		--keywordHandler:addKeyword({keyword}, StdModule.say, {npcHandler = npcHandler, text = 'Never heard about a place like this.'}, function(player) return player:getStorageValue(Storage.TheNewFrontier.Mission10) ~= 1 end)
	--end

	local travelKeyword = keywordHandler:addKeyword({keyword}, StdModule.say, {npcHandler = npcHandler, text = 'Do you seek a ride to ' .. keyword:titleCase() .. ' for ' .. cost .. ' ?', cost = cost, discount = 'postman'})
		travelKeyword:addChildKeyword({'yes'}, StdModule.travel, {npcHandler = npcHandler, premium = false, text = 'Hold on!', cost = cost, discount = 'postman', destination = destination})
		travelKeyword:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, text = 'You shouldn\'t miss the experience.', reset = true})
end

-- START BRING ME TO --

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
		elseif msg == "bring me to edron" then        --darashia
			npcHandler:addFocus(cid)
		   local randomPositionsdarashia = {
		   Position(33193, 31784, 3)}
		   local playerpos = player:getPosition()
		   local randomPositionsdarashia = randomPositionsdarashia[math.random(#randomPositionsdarashia)]
			   if (doPlayerRemoveMoney(cid, 180) == TRUE) then         
				   player:teleportTo(randomPositionsdarashia, false)                         
				   randomPositionsdarashia:sendMagicEffect(CONST_ME_TELEPORT)
				   doSendMagicEffect(randomPositionsdarashia,11)                           
			   else
				   selfSay('Not enough gold.')
				   npcHandler:releaseFocus(cid)
			   end
	   elseif msg == "bring me to femor hills" then        --Carlin
			npcHandler:addFocus(cid)
		   local randomPositionscarlin = {
		   Position(32536, 31837, 4)}
		   local playerpos = player:getPosition()
		   local randomPositioncarlin = randomPositionscarlin[math.random(#randomPositionscarlin)]
			   if (doPlayerRemoveMoney(cid, 180) == TRUE) then         
				   player:teleportTo(randomPositioncarlin, false)                         
				   randomPositioncarlin:sendMagicEffect(CONST_ME_TELEPORT)
				   doSendMagicEffect(randomPositioncarlin,11)                           
			   else
				   selfSay('Not enough gold.')
				   npcHandler:releaseFocus(cid)
			   end
			   local playerpos = player:getPosition()
			   local randomPositionkick = randomPositionskick[math.random(#randomPositionskick)]
			   
			   if player:removeTotalMoney(100) then  -- Remove 100 gold corretamente
				   player:teleportTo(randomPositionkick, false)                         
				   randomPositionkick:sendMagicEffect(CONST_ME_TELEPORT) -- Aplica o efeito corretamente
				   npcHandler:say("Goodbye!", player)
			   else
				   npcHandler:say("Not enough gold.", player)
				   npcHandler:releaseFocus(cid)
			   end            
	   end --final
	   setPlayerStorageValue(cid, exhausts, 2 + os.time())
   end
   return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- END BRING ME TO--

addTravelKeyword('edron', 40, Position(33193, 31784, 3))
addTravelKeyword('femor hills', 60, Position(32536, 31837, 4))
addTravelKeyword('svargrond', 60, Position(32253, 31098, 4))

npcHandler:setMessage(MESSAGE_GREET, 'Daraman\'s blessings, traveller |PLAYERNAME|.')
npcHandler:setMessage(MESSAGE_FAREWELL, 'It was a pleasure to help you, |PLAYERNAME|.')
npcHandler:setMessage(MESSAGE_WALKAWAY, 'It was a pleasure to help you, |PLAYERNAME|.')

npcHandler:addModule(FocusModule:new())
