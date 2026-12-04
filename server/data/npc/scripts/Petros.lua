local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end
 
-- Travel seguro
local function addTravelKeyword(keyword, cost, destination, action, condition)
    if condition then
        keywordHandler:addKeyword({keyword}, StdModule.say, {
            npcHandler = npcHandler,
            text = "I'm sorry but I don't sail there."
        }, condition)
    end

    local travelKeyword = keywordHandler:addKeyword({keyword}, StdModule.say, {
        npcHandler = npcHandler,
        text = 'Do you seek a passage to ' .. keyword:titleCase() .. ' for ' .. cost .. ' gold?',
        cost = cost
    })

    -- Aqui é onde mudamos: StdModule.say + execução da action segura
    travelKeyword:addChildKeyword({'yes'}, StdModule.say, {
        npcHandler = npcHandler,
        text = 'Set sails!',
        reset = true
    }, function(cid)
        local player = Player(cid)
        if action then
            action(player)
        elseif destination then
            -- fallback: teleport fixo se não tiver função custom
            if player:removeTotalMoney(cost) then
                player:teleportTo(destination)
                destination:sendMagicEffect(CONST_ME_TELEPORT)
            else
                npcHandler:say("You don't have enough gold.", cid)
            end
        end
    end)

    travelKeyword:addChildKeyword({'no'}, StdModule.say, {
        npcHandler = npcHandler,
        text = 'We would like to serve you some time.',
        reset = true
    })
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
		elseif msg == "bring me to ankrahmun" then        --ankrahmun
			npcHandler:addFocus(cid)
		   local randomPositionsankrahmun = {
			Position(33091, 32884, 7),
			Position(33090, 32887, 7),
			Position(33093, 32882, 7),
			Position(33091, 32881, 7),
			Position(33090, 32882, 7),
			Position(33089, 32883, 7),
			Position(33089, 32884, 7),
			Position(33090, 32884, 7),
			Position(33089, 32885, 7),
			Position(33091, 32885, 7)}                     
		   local playerpos = player:getPosition()
		   local randomPositionsankrahmun = randomPositionsankrahmun[math.random(#randomPositionsankrahmun)]
			   if (doPlayerRemoveMoney(cid, 450) == TRUE) then         
				   player:teleportTo(randomPositionsankrahmun, true)                 
				   randomPositionsankrahmun:sendMagicEffect(CONST_ME_TELEPORT)
				   doSendMagicEffect(randomPositionsankrahmun,11)                         
			   else
				   selfSay('Not enough gold.')
				   npcHandler:releaseFocus(cid)
			   end
	elseif msg == "bring me to port hope" then        --POrt
			npcHandler:addFocus(cid)
			local randomPositionsport = {
				Position(32532, 32783, 7),
				Position(32529, 32781, 7),
				Position(32532, 32784, 7),
				Position(32533, 32785, 7),
				Position(32530, 32785, 7),
				Position(32534, 32782, 7),
				Position(32536, 32785, 7),
				Position(32537, 32783, 7),
				Position(32527, 32781, 7),
				Position(32526, 32784, 7)}
			local playerpos = player:getPosition()
			local randomPositionsport = randomPositionsport[math.random(#randomPositionsport)]
				if (doPlayerRemoveMoney(cid, 480) == TRUE) then         
					player:teleportTo(randomPositionsport, true)                         
					randomPositionsport:sendMagicEffect(CONST_ME_TELEPORT)
					doSendMagicEffect(randomPositionsport,11)                           
				else
					selfSay('Not enough gold.')
					npcHandler:releaseFocus(cid)
				end
		elseif msg == "bring me to venore" then        --Venore
			npcHandler:addFocus(cid)
		   local randomPositionsvenore = {
			Position(32957, 32023, 7),
            Position(32961, 32022, 7),
            Position(32958, 32020, 7),
            Position(32955, 32022, 7),
            Position(32957, 32025, 7),
            Position(32960, 32024, 7),
            Position(32958, 32022, 7),
            Position(32956, 32022, 7),
            Position(32955, 32025, 7)}                    
		   local playerpos = player:getPosition()
		   local randomPositionvenore = randomPositionsvenore[math.random(#randomPositionsvenore)]
			   if (doPlayerRemoveMoney(cid, 180) == TRUE) then         
				   player:teleportTo(randomPositionvenore, true)                 
				   randomPositionvenore:sendMagicEffect(CONST_ME_TELEPORT)
				   doSendMagicEffect(randomPositionvenore,11)                         
			   else
				   selfSay('Not enough gold.')
				   npcHandler:releaseFocus(cid)
			   end
		elseif msg == "bring me to yalahar" then        --Yalahar
			npcHandler:addFocus(cid)
		   local randomPositionsyalahar = {
			Position(32817, 31278, 5)}
		   local playerpos = player:getPosition()
		   local randomPositionyalahar = randomPositionsyalahar[math.random(#randomPositionsyalahar)]
			   if (doPlayerRemoveMoney(cid, 210) == TRUE) then         
				   player:teleportTo(randomPositionyalahar, true)                 
				   randomPositionyalahar:sendMagicEffect(CONST_ME_TELEPORT)
				   doSendMagicEffect(randomPositionyalahar,11)                         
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

addTravelKeyword("venore", 170, nil, function(player)
    local randomPositionsVenore = {
        Position(32957, 32023, 7),
            Position(32961, 32022, 7),
            Position(32958, 32020, 7),
            Position(32955, 32022, 7),
            Position(32957, 32025, 7),
            Position(32960, 32024, 7),
            Position(32958, 32022, 7),
            Position(32956, 32022, 7),
            Position(32955, 32025, 7)
    }

    local destination = randomPositionsVenore[math.random(#randomPositionsVenore)]

    if player:removeTotalMoney(170) then
        player:teleportTo(destination)
        destination:sendMagicEffect(CONST_ME_TELEPORT)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
    else
        npcHandler:say("You don't have enough gold.", player)
    end
end)

addTravelKeyword("ankrahmun", 150, nil, function(player)
    local randomPositionsAnkrahmun = {
        Position(33091, 32884, 7),
		   Position(33090, 32887, 7),
		   Position(33093, 32882, 7),
		   Position(33091, 32881, 7),
		   Position(33090, 32882, 7),
		   Position(33089, 32883, 7),
		   Position(33089, 32884, 7),
		   Position(33090, 32884, 7),
		   Position(33089, 32885, 7),
		   Position(33091, 32885, 7)
    }

    local destination = randomPositionsAnkrahmun[math.random(#randomPositionsAnkrahmun)]

    if player:removeTotalMoney(150) then
        player:teleportTo(destination)
        destination:sendMagicEffect(CONST_ME_TELEPORT)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
    else
        npcHandler:say("You don't have enough gold.", player)
    end
end)

addTravelKeyword("port hope", 160, nil, function(player)
    local randomPositionsPortHope = {
        Position(32532, 32783, 7),
            Position(32529, 32781, 7),
            Position(32532, 32784, 7),
            Position(32533, 32785, 7),
            Position(32530, 32785, 7),
            Position(32534, 32782, 7),
            Position(32536, 32785, 7),
            Position(32537, 32783, 7),
            Position(32527, 32781, 7),
            Position(32526, 32784, 7)
    }

    local destination = randomPositionsPortHope[math.random(#randomPositionsPortHope)]

    if player:removeTotalMoney(160) then
        player:teleportTo(destination)
        destination:sendMagicEffect(CONST_ME_TELEPORT)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
    else
        npcHandler:say("You don't have enough gold.", player)
    end
end)

-- Yalahar (postman discount applied automatically by the engine)
local yalaharCost = 210
local yalaharKeyword = keywordHandler:addKeyword({'yalahar'}, StdModule.say, {npcHandler = npcHandler, text = 'Do you seek a passage to Yalahar for ' .. yalaharCost .. ' gold?', cost = yalaharCost, discount = 'postman'})
yalaharKeyword:addChildKeyword({'yes'}, StdModule.travel, {npcHandler = npcHandler, premium = true, cost = yalaharCost, discount = 'postman', destination = Position(32817, 31278, 5)})
yalaharKeyword:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, text = 'We would like to serve you some time.', reset = true})

-- Basic
keywordHandler:addKeyword({'sail'}, StdModule.say, {npcHandler = npcHandler, text = "Where do you want to go - {Venore}, {Ankrahmun} or {Yalahar}?"})
keywordHandler:addKeyword({'job'}, StdModule.say, {npcHandler = npcHandler, text = 'I am the captain of this ship.'})
keywordHandler:addKeyword({'passage'}, StdModule.say, {npcHandler = npcHandler, text = "Where do you want to go - {Venore}, {Ankrahmun} or {Yalahar}?"})
keywordHandler:addKeyword({'darashia'}, StdModule.say, {npcHandler = npcHandler, text = "That's where we are."})
keywordHandler:addKeyword({'name'}, StdModule.say, {npcHandler = npcHandler, text = 'It\'s Petros.'})

npcHandler:setMessage(MESSAGE_GREET, "Welcome on board, |PLAYERNAME|. Where can I {sail} you today?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Bye.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Bye")

npcHandler:addModule(FocusModule:new())
