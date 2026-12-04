 local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()		npcHandler:onThink()		end

local voices = { {text = 'Passages to Kazordoon! Gotta try the beer there.'} }
npcHandler:addModule(VoiceModule:new(voices))

-- Travel
local function addTravelKeyword(keyword, text, cost, discount, destination)
	local travelKeyword = keywordHandler:addKeyword({keyword}, StdModule.say, {npcHandler = npcHandler, text = text[1], cost = cost, discount = discount})
		travelKeyword:addChildKeyword({'yes'}, StdModule.travel, {npcHandler = npcHandler, premium = false, text = text[2], cost = cost, discount = discount, destination = destination})
		travelKeyword:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, text = text[3], reset = true})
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
		elseif msg == "bring me to kazordoon" then        --darashia
			npcHandler:addFocus(cid)
		   local randomPositionsdarashia = {
		   Position(32659, 31957, 15)}
		   local playerpos = player:getPosition()
		   local randomPositionsdarashia = randomPositionsdarashia[math.random(#randomPositionsdarashia)]
			   if (doPlayerRemoveMoney(cid, 270) == TRUE) then         
				   player:teleportTo(randomPositionsdarashia, false)                         
				   randomPositionsdarashia:sendMagicEffect(CONST_ME_TELEPORT)
				   doSendMagicEffect(randomPositionsdarashia,11)                           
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


addTravelKeyword('kazordoon', {'Do you want to go to Kazordoon to try the beer there? 160 Gold coins?', 'Set the sails!', 'Then not.'}, 160, 'postman', Position(32660, 31957, 15))

keywordHandler:addKeyword({'passage'}, StdModule.say, {npcHandler = npcHandler, text = 'Do you want me take you to {Kazordoon}?'})

npcHandler:setMessage(MESSAGE_GREET, 'Welcome, |PLAYERNAME|! May Earth protect you, even whilst sailing!')
npcHandler:setMessage(MESSAGE_FAREWELL, 'Until next time.')
npcHandler:setMessage(MESSAGE_WALKAWAY, 'Until next time.')

npcHandler:addModule(FocusModule:new())
