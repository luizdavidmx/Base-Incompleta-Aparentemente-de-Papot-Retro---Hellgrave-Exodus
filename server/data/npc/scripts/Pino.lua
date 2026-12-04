  local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()		npcHandler:onThink()		end

local voices = { {text = 'Feel the wind in your hair during one of my carpet rides!'} }
npcHandler:addModule(VoiceModule:new(voices))

-- Travel
local function addTravelKeyword(keyword, text, cost, destination)
	--if keyword == 'farmine' then
		--keywordHandler:addKeyword({keyword}, StdModule.say, {npcHandler = npcHandler, text = 'Never heard about a place like this.'}, function(player) return player:getStorageValue(Storage.TheNewFrontier.Mission10) ~= 1 end)
	--end

	local travelKeyword = keywordHandler:addKeyword({keyword}, StdModule.say, {npcHandler = npcHandler, text = 'Do you seek a ride to ' .. text .. ' for ' .. cost ..'?', cost = cost, discount = 'postman'})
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
		elseif msg == "bring me to darashia" then        --darashia
			npcHandler:addFocus(cid)
		   local randomPositionsdarashia = {
		   Position(33270, 32440, 6)}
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
	   end --final
	   setPlayerStorageValue(cid, exhausts, 2 + os.time())
   end
   return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- END BRING ME TO--

addTravelKeyword('darashia', 'Darashia on Darama', 40, Position(33270, 32441, 6))
addTravelKeyword('femor hills', 'the Femor Hills', 60, Position(32536, 31837, 4))
addTravelKeyword('svargrond', 'Svargrond', 60, Position(32253, 31098, 4))
--addTravelKeyword('fibula', 'Fibula', 90, Position(32188, 32473, 7))
--addTravelKeyword('mintwallin', 'Mintwallin', 110, Position(32384, 32156, 15))

npcHandler:setMessage(MESSAGE_GREET, "Greetings, traveller |PLAYERNAME|. Where do you want me to {fly} you?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye!")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good bye!")

npcHandler:addModule(FocusModule:new())
