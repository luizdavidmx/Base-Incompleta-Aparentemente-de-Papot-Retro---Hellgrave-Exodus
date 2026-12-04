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

    ["bring me to venore"] = {
        cost = 170,
        positions = {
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
    },

    ["bring me to yalahar"] = {
        cost = 160,
        positions = {
            Position(32817, 31278, 5)
        }
    }
}

function creatureSayCallback(cid, type, msg)
    local player = Player(cid)
    if not player then
        return true
    end

    local message = msg:lower()
    local travel = bringMeToTravels[message]

    if not travel then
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
addTravelKeyword("edron", 160, nil, function(player)
    local randomPositionsEdron = {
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

    local destination = randomPositionsEdron[math.random(#randomPositionsEdron)]

    if player:removeTotalMoney(160) then
        player:teleportTo(destination)
        destination:sendMagicEffect(CONST_ME_TELEPORT)
        player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
    else
        npcHandler:say("You don't have enough gold.", player)
    end
end)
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

-- Yalahar (postman discount applied automatically by the engine)
local yalaharCost = 160
local yalaharKeyword = keywordHandler:addKeyword({'yalahar'}, StdModule.say, {npcHandler = npcHandler, text = 'Do you seek a passage to Yalahar for ' .. yalaharCost .. ' gold?', cost = yalaharCost, discount = 'postman'})
yalaharKeyword:addChildKeyword({'yes'}, StdModule.travel, {npcHandler = npcHandler, premium = true, cost = yalaharCost, discount = 'postman', destination = Position(32817, 31278, 5)})
yalaharKeyword:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, text = 'We would like to serve you some time.', reset = true})

-- Basic
keywordHandler:addKeyword({'name'}, StdModule.say, {npcHandler = npcHandler, text = "My name is Captain Seagull from the Royal Tibia Line."})
keywordHandler:addKeyword({'job'}, StdModule.say, {npcHandler = npcHandler, text = "I am the captain of this sailing-ship."})
keywordHandler:addKeyword({'captain'}, StdModule.say, {npcHandler = npcHandler, text = "I am the captain of this sailing-ship."})
keywordHandler:addKeyword({'ship'}, StdModule.say, {npcHandler = npcHandler, text = "The Royal Tibia Line connects all seaside towns of Tibia."})
keywordHandler:addKeyword({'line'}, StdModule.say, {npcHandler = npcHandler, text = "The Royal Tibia Line connects all seaside towns of Tibia."})
keywordHandler:addKeyword({'company'}, StdModule.say, {npcHandler = npcHandler, text = "The Royal Tibia Line connects all seaside towns of Tibia."})
keywordHandler:addKeyword({'route'}, StdModule.say, {npcHandler = npcHandler, text = "The Royal Tibia Line connects all seaside towns of Tibia."})
keywordHandler:addKeyword({'tibia'}, StdModule.say, {npcHandler = npcHandler, text = "The Royal Tibia Line connects all seaside towns of Tibia."})
keywordHandler:addKeyword({'good'}, StdModule.say, {npcHandler = npcHandler, text = "We can transport everything you want."})
keywordHandler:addKeyword({'passanger'}, StdModule.say, {npcHandler = npcHandler, text = "We would like to welcome you on board."})
keywordHandler:addKeyword({'trip'}, StdModule.say, {npcHandler = npcHandler, text = "Where do you want to go? To {Thais}, {Carlin}, {Venore}, {Cormaya}, {Edron} or {Yalahar}?"})
keywordHandler:addKeyword({'passage'}, StdModule.say, {npcHandler = npcHandler, text = "WWhere do you want to go? To {Thais}, {Carlin}, {Venore}, {Cormaya}, {Edron} or {Yalahar}?"})
keywordHandler:addKeyword({'town'}, StdModule.say, {npcHandler = npcHandler, text = "Where do you want to go? To {Thais}, {Carlin}, {Venore}, {Cormaya}, {Edron} or {Yalahar}?"})
keywordHandler:addKeyword({'destination'}, StdModule.say, {npcHandler = npcHandler, text = "Where do you want to go? To {Thais}, {Carlin}, {Venore}, {Cormaya}, {Edron} or {Yalahar}?"})
keywordHandler:addKeyword({'sail'}, StdModule.say, {npcHandler = npcHandler, text = "Where do you want to go? To {Thais}, {Carlin}, {Venore}, {Cormaya}, {Edron} or {Yalahar}?"})
keywordHandler:addKeyword({'go'}, StdModule.say, {npcHandler = npcHandler, text = "Where do you want to go? To {Thais}, {Carlin}, {Venore}, {Cormaya}, {Edron} or {Yalahar}?"})
keywordHandler:addKeyword({'ice'}, StdModule.say, {npcHandler = npcHandler, text = "I'm sorry, but we don't serve the routes to the Ice Islands."})
keywordHandler:addKeyword({'senja'}, StdModule.say, {npcHandler = npcHandler, text = "I'm sorry, but we don't serve the routes to the Ice Islands."})
keywordHandler:addKeyword({'folda'}, StdModule.say, {npcHandler = npcHandler, text = "I'm sorry, but we don't serve the routes to the Ice Islands."})
keywordHandler:addKeyword({'vega'}, StdModule.say, {npcHandler = npcHandler, text = "I'm sorry, but we don't serve the routes to the Ice Islands."})
keywordHandler:addKeyword({'ankrahmun'}, StdModule.say, {npcHandler = npcHandler, text = "I'm sorry, but we don't serve this route."})
keywordHandler:addKeyword({'tiquanda'}, StdModule.say, {npcHandler = npcHandler, text = "I'm sorry, but we don't serve this route."})
keywordHandler:addKeyword({'port hope'}, StdModule.say, {npcHandler = npcHandler, text = "I'm sorry, but we don't serve this route."})
keywordHandler:addKeyword({'darashia'}, StdModule.say, {npcHandler = npcHandler, text = "I'm not sailing there. This route is afflicted by a ghost ship! However I've heard that Captain Fearless from Venore sails there."})
keywordHandler:addKeyword({'darama'}, StdModule.say, {npcHandler = npcHandler, text = "I'm not sailing there. This route is afflicted by a ghost ship! However I've heard that Captain Fearless from Venore sails there."})
keywordHandler:addKeyword({'ghost'}, StdModule.say, {npcHandler = npcHandler, text = "Many people who sailed to Darashia never returned because they were attacked by a ghostship! I'll never sail there!"})
keywordHandler:addKeyword({'ab\'dendriel'}, StdModule.say, {npcHandler = npcHandler, text = "This is Ab\'Dendriel. Where do you want to go?"})

npcHandler:setMessage(MESSAGE_GREET, "Welcome on board, |PLAYERNAME|. Where can I {sail} you today?")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye. Recommend us if you were satisfied with our service.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good bye.")
npcHandler:addModule(FocusModule:new())
