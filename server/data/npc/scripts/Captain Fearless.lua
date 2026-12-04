local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)

NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()		npcHandler:onThink()		end

local voices = { {text = 'Passages to Thais, Carlin, Ab\'Dendriel, Port Hope, Edron, Darashia, Ankrahmun and Yalahar.'} }
npcHandler:addModule(VoiceModule:new(voices))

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

local exhausts = 159321

local bringMeToTravels = {
    ["bring me to thais"] = {
        cost = 170,
        positions = {
            Position(32314, 32212, 7),
            Position(32311, 32211, 7),
            Position(32312, 32210, 7),
            Position(32314, 32209, 7),
            Position(32316, 32211, 7),
            Position(32316, 32213, 7),
            Position(32315, 32213, 7),
            Position(32314, 32213, 7),
            Position(32313, 32215, 7),
            Position(32311, 32212, 7)
        }
    },

    ["bring me to carlin"] = {
        cost = 110,
        positions = {
            Position(32389, 31821, 7),
            Position(32388, 31823, 7),
            Position(32386, 31821, 7),
            Position(32386, 31819, 7),
            Position(32388, 31819, 7),
            Position(32390, 31819, 7),
            Position(32392, 31822, 7),
            Position(32392, 31820, 7),
            Position(32389, 31819, 7),
            Position(32390, 31823, 7)
        }
    },

    ["bring me to svargrond"] = {
        cost = 200,
        positions = {
            Position(32340, 31112, 6),
            Position(32339, 31110, 6),
            Position(32343, 31110, 6),
            Position(32341, 31108, 6),
            Position(32343, 31107, 6),
            Position(32336, 31109, 6),
            Position(32342, 31110, 6),
            Position(32341, 31109, 6),
            Position(32341, 31114, 6)
        }
    },

    ["bring me to ab'dendriel"] = {
        cost = 130,
        positions = {
            Position(32733, 31668, 7),
            Position(32733, 31669, 7),
            Position(32735, 31670, 7),
            Position(32731, 31670, 7),
            Position(32731, 31667, 7),
            Position(32733, 31665, 7),
            Position(32735, 31666, 7),
            Position(32732, 31665, 7),
            Position(32735, 31668, 7),
            Position(32731, 31668, 7)
        }
    },

    ["bring me to port hope"] = {
        cost = 160,
        positions = {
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
    },

    ["bring me to edron"] = {
        cost = 160,
        positions = {
            Position(33178, 31766, 7),
            Position(33179, 31769, 7),
            Position(33177, 31767, 7),
            Position(33180, 31767, 7),
            Position(33181, 31768, 7),
            Position(33181, 31765, 7),
            Position(33176, 31765, 7),
            Position(33178, 31764, 7),
            Position(33183, 31766, 7),
            Position(33182, 31767, 7),
            Position(33178, 31769, 7)
        }
    },

    ["bring me to ankrahmun"] = {
        cost = 150,
        positions = {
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
    },

    ["bring me to darashia"] = {
        cost = 60,
        positions = {
            Position(33291, 32480, 7),
            Position(33291, 32478, 7),
            Position(33292, 32480, 7),
            Position(33291, 32482, 7),
            Position(33294, 32481, 7),
            Position(33289, 32482, 7),
            Position(33288, 32479, 7),
            Position(33290, 32478, 7),
            Position(33292, 32477, 7),
            Position(33290, 32477, 7)
        }
    }

    -- "bring me to yalahar" NÃO entra aqui: o preço é dinâmico (400/185
    -- conforme Storage.TheWayToYalahar.QuestLine), então é tratado à parte
    -- dentro do creatureSayCallback logo abaixo, e não pela tabela genérica.
}

function creatureSayCallback(cid, type, msg)
    local player = Player(cid)
    if not player then
        return true
    end

    local message = msg:lower()

    -- Yalahar via "sail"/"passage" (pergunta e confirmação, preço dinâmico 400/185)
    if npcHandler.topic[cid] == 'yalahar' then
        if message == 'yes' then
            local missionDone = player:getStorageValue(Storage.TheWayToYalahar.QuestLine) >= 3
            local price = missionDone and 185 or 400
            if player:removeTotalMoney(price) then
                local yalaharPosition = Position(32817, 31278, 5)
                player:teleportTo(yalaharPosition)
                yalaharPosition:sendMagicEffect(CONST_ME_TELEPORT)
                player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
                npcHandler:say('Set sails!', cid)
            else
                npcHandler:say("You don't have enough gold. The passage costs " .. price .. " gold.", cid)
            end
        else
            npcHandler:say('We would like to serve you some time.', cid)
        end
        npcHandler.topic[cid] = 0
        return true
    elseif message == 'yalahar' then
        if player:getStorageValue(Storage.TheWayToYalahar.QuestLine) < 1 then
            npcHandler:say("I'm sorry but I don't sail there.", cid)
            return true
        end
        local missionDone = player:getStorageValue(Storage.TheWayToYalahar.QuestLine) >= 3
        local price = missionDone and 185 or 400
        npcHandler:say('Do you seek a passage to Yalahar for ' .. price .. ' gold?', cid)
        npcHandler.topic[cid] = 'yalahar'
        return true
    end

    -- Bring me to <city>
    local travel = bringMeToTravels[message]

    if not travel and message ~= 'bring me to yalahar' then
        return true
    end

    if npcHandler:isFocused(cid) then
        return true
    end

    if os.time() < getPlayerStorageValue(cid, exhausts) then
        npcHandler:say('Sorry, but you need to wait two seconds before travel again.', cid)
        player:getPosition():sendMagicEffect(CONST_ME_POFF)
        return true
    end

    npcHandler:addFocus(cid)

    if not player:isPremium() then
        npcHandler:say('Only premium accounts can use this service.', cid)
        npcHandler:releaseFocus(cid)
        return true
    end

    -- "bring me to yalahar": mesma trava de acesso e preço dinâmico do "sail"
    if message == 'bring me to yalahar' then
        if player:getStorageValue(Storage.TheWayToYalahar.QuestLine) < 1 then
            npcHandler:say("I'm sorry but I don't sail there.", cid)
            npcHandler:releaseFocus(cid)
            return true
        end

        local missionDone = player:getStorageValue(Storage.TheWayToYalahar.QuestLine) >= 3
        local price = missionDone and 185 or 400

        if not player:removeTotalMoney(price) then
            npcHandler:say('Not enough gold.', cid)
            npcHandler:releaseFocus(cid)
            return true
        end

        local yalaharPosition = Position(32817, 31278, 5)
        player:teleportTo(yalaharPosition, true)
        yalaharPosition:sendMagicEffect(CONST_ME_TELEPORT)

        setPlayerStorageValue(cid, exhausts, os.time() + 2)
        npcHandler:releaseFocus(cid)
        return true
    end

    if not player:removeTotalMoney(travel.cost) then
        npcHandler:say('Not enough gold.', cid)
        npcHandler:releaseFocus(cid)
        return true
    end

    local destination = travel.positions[math.random(#travel.positions)]

    player:teleportTo(destination, true)
    destination:sendMagicEffect(CONST_ME_TELEPORT)

    setPlayerStorageValue(cid, exhausts, os.time() + 2)
    npcHandler:releaseFocus(cid)
    return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

-- END BRING ME TO--

addTravelKeyword("thais", 170, nil, function(player)
    local randomPositionsThais = {
        Position(32314, 32212, 7),
		   Position(32311, 32211, 7),
		   Position(32312, 32210, 7),
		   Position(32314, 32209, 7),
		   Position(32316, 32211, 7),
		   Position(32316, 32213, 7),
		   Position(32315, 32213, 7),
		   Position(32314, 32213, 7),
		   Position(32313, 32215, 7),
		   Position(32311, 32212, 7)
    }

    local destination = randomPositionsThais[math.random(#randomPositionsThais)]

    if player:removeTotalMoney(170) then
        player:teleportTo(destination)
        destination:sendMagicEffect(CONST_ME_TELEPORT)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
    else
        npcHandler:say("You don't have enough gold.", player)
    end
end)

addTravelKeyword('carlin', 110, nil, function(player)
    local randomPositionsCarlin = {
        Position(32389, 31821, 7),
        Position(32388, 31823, 7),
        Position(32386, 31821, 7),
        Position(32386, 31819, 7),
        Position(32388, 31819, 7),
        Position(32390, 31819, 7),
        Position(32392, 31822, 7),
        Position(32392, 31820, 7),
        Position(32389, 31819, 7),
        Position(32390, 31823, 7)
    }
    local destination = randomPositionsCarlin[math.random(#randomPositionsCarlin)]

    if player:removeTotalMoney(110) then
        player:teleportTo(destination)
        destination:sendMagicEffect(CONST_ME_TELEPORT)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
    else
        npcHandler:say("You don't have enough gold.", player)
    end
end)
addTravelKeyword("ab'dendriel", 130, nil, function(player)
    local randomPositionsAb = {
        Position(32733, 31668, 7),
            Position(32733, 31669, 7),
            Position(32735, 31670, 7),
            Position(32731, 31670, 7),
            Position(32731, 31667, 7),
            Position(32733, 31665, 7),
            Position(32735, 31666, 7),
            Position(32732, 31665, 7),
            Position(32735, 31668, 7),
            Position(32731, 31668, 7)
    }
    
    local destination = randomPositionsAb[math.random(#randomPositionsAb)]

    if player:removeTotalMoney(130) then
        player:teleportTo(destination)
        destination:sendMagicEffect(CONST_ME_TELEPORT)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
    else
        npcHandler:say("You don't have enough gold.", player)
    end
end)
addTravelKeyword("edron", 160, nil, function(player)
    local randomPositionsEdron = {
        Position(33178, 31766, 7),
            Position(33178, 31766, 7),
            Position(33177, 31767, 7),
            Position(33180, 31767, 7),
            Position(33181, 31768, 7),
            Position(33181, 31765, 7),
            Position(33176, 31765, 7),
            Position(33178, 31764, 7),
            Position(33183, 31766, 7),
            Position(33182, 31767, 7),
            Position(33178, 31769, 7)
    }

    local destination = randomPositionsEdron[math.random(#randomPositionsEdron)]

    if player:removeTotalMoney(160) then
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

addTravelKeyword("svargrond", 200, nil, function(player, cid)
	local randomPositionsVenore = {
		Position(32340, 31112, 6),
		Position(32339, 31110, 6),
		Position(32343, 31110, 6),
		Position(32341, 31108, 6),
		Position(32343, 31107, 6),
		Position(32336, 31109, 6),
		Position(32342, 31110, 6),
		Position(32341, 31109, 6),
		Position(32341, 31114, 6)
	}

	local destination = randomPositionsVenore[math.random(#randomPositionsVenore)]

	if player:removeTotalMoney(170) then
		player:teleportTo(destination)
		destination:sendMagicEffect(CONST_ME_TELEPORT)
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	else
		npcHandler:say("You don't have enough gold.", cid)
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

-- Darashia
local dcost = 60
local travelNode = keywordHandler:addKeyword({'darashia'}, StdModule.say, {
    npcHandler = npcHandler,
    text = 'Do you seek a passage to Darashia for ' .. dcost .. '?',
    cost = dcost,
    discount = 'postman'
})

local childTravelNode = travelNode:addChildKeyword({'yes'}, StdModule.say, {
    npcHandler = npcHandler,
    text = 'I warn you! This route is haunted by a ghostship. Do you really want to go there?'
})

childTravelNode:addChildKeyword({'yes'}, function(cid, npc)
    local player = Player(cid)
    local chance = math.random(100) -- 1 a 100

    local ghostShipPosition = Position(33320, 32176, 6)

    local darashiaPositions = {
        Position(33291, 32480, 7),
		   Position(33291, 32478, 7),
		   Position(33292, 32480, 7),
		   Position(33291, 32482, 7),
		   Position(33294, 32481, 7),
		   Position(33289, 32482, 7),
		   Position(33288, 32479, 7),
		   Position(33290, 32478, 7),
		   Position(33292, 32477, 7),
		   Position(33290, 32477, 7)
    }

    if not player:removeTotalMoney(dcost) then
        npcHandler:say("You don't have enough money.", cid)
        return true
    end

    if chance <= 10 then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "You were caught in a storm and ended up on a ghost ship!")
        player:teleportTo(ghostShipPosition)
        ghostShipPosition:sendMagicEffect(CONST_ME_TELEPORT)
    else
        local darashiaPos = darashiaPositions[math.random(#darashiaPositions)]
        player:teleportTo(darashiaPos)
        darashiaPos:sendMagicEffect(CONST_ME_TELEPORT)
    end
end, {
    npcHandler = npcHandler,
    premium = true,
    cost = dcost,
    discount = 'postman'
})

childTravelNode:addChildKeyword({'no'}, StdModule.say, {
    npcHandler = npcHandler,
    reset = true,
    text = 'We would like to serve you some time.'
})

-- Basic
keywordHandler:addKeyword({'sail'}, StdModule.say, {npcHandler = npcHandler, text = 'Where do you want to go? To {Thais}, {Carlin}, {Port Hope}, {Ab\'Dendriel}, {Edron}, {Darashia}, {Ankrahmun} or {Yalahar}?'})
keywordHandler:addKeyword({'passage'}, StdModule.say, {npcHandler = npcHandler, text = 'Where do you want to go? To {Thais}, {Carlin}, {Port Hope}, {Ab\'Dendriel}, {Edron}, {Darashia}, {Ankrahmun} or {Yalahar}?'})
keywordHandler:addKeyword({'job'}, StdModule.say, {npcHandler = npcHandler, text = 'I am the captain of this ship.'})
keywordHandler:addKeyword({'captain'}, StdModule.say, {npcHandler = npcHandler, text = 'I am the captain of this ship.'})
keywordHandler:addKeyword({'venore'}, StdModule.say, {npcHandler = npcHandler, text = 'This is Venore. Where do you want to go?'})
keywordHandler:addKeyword({'name'}, StdModule.say, {npcHandler = npcHandler, text = 'My name is Captain Fearless from the Royal Tibia Line.'})

npcHandler:setMessage(MESSAGE_GREET, 'Welcome on board, |PLAYERNAME|. Where can I {sail} you today?')
npcHandler:setMessage(MESSAGE_FAREWELL, 'Good bye. Recommend us if you were satisfied with our service.')
npcHandler:setMessage(MESSAGE_WALKAWAY, 'Good bye then.')

npcHandler:addModule(FocusModule:new())