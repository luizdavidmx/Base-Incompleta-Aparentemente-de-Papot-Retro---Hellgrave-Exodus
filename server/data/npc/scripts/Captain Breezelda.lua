local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)

NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)            npcHandler:onCreatureAppear(cid)            end
function onCreatureDisappear(cid)         npcHandler:onCreatureDisappear(cid)         end
function onCreatureSay(cid, type, msg)    npcHandler:onCreatureSay(cid, type, msg)    end
function onThink()                        npcHandler:onThink()                       end

local voices = {
    {text = 'Passages to Thais, Carlin and Venore.'}
}
npcHandler:addModule(VoiceModule:new(voices))

local exhausts = 159321

local function titleCase(str)
    return str:gsub("(%a)([%w_']*)", function(first, rest)
        return first:upper() .. rest:lower()
    end)
end

local travels = {
    ["thais"] = {
        cost = 180,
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

    ["carlin"] = {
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

    ["venore"] = {
        cost = 150,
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
    }
}

local function doRandomTravel(cid, travel, premiumRequired)
    local player = Player(cid)
    if not player then
        return true
    end

    if premiumRequired and not player:isPremium() then
        npcHandler:say('Only premium accounts can use this service.', cid)
        return true
    end

    if not player:removeTotalMoney(travel.cost) then
        npcHandler:say('Not enough gold.', cid)
        return true
    end

    local destination = travel.positions[math.random(#travel.positions)]

    player:teleportTo(destination, true)
    destination:sendMagicEffect(CONST_ME_TELEPORT)

    return true
end

-- Travel normal: hi -> cidade -> yes
local function addTravelKeyword(keyword)
    local travel = travels[keyword]
    if not travel then
        return
    end

    local travelKeyword = keywordHandler:addKeyword({keyword}, StdModule.say, {
        npcHandler = npcHandler,
        text = 'Do you seek a passage to ' .. titleCase(keyword) .. ' for ' .. travel.cost .. ' gold?',
        cost = travel.cost
    })

    travelKeyword:addChildKeyword({'yes'}, StdModule.say, {
        npcHandler = npcHandler,
        text = 'Set sails!',
        reset = true
    }, function(cid)
        return doRandomTravel(cid, travel, false)
    end)

    travelKeyword:addChildKeyword({'no'}, StdModule.say, {
        npcHandler = npcHandler,
        text = 'We would like to serve you some time.',
        reset = true
    })
end

-- START BRING ME TO --

local bringMeToTravels = {
    ["bring me to thais"] = travels["thais"],
    ["bring me to carlin"] = travels["carlin"],
    ["bring me to venore"] = travels["venore"]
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

    -- Bring me to só funciona se o NPC ainda não estiver focado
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

-- END BRING ME TO --

addTravelKeyword('thais')
addTravelKeyword('carlin')
addTravelKeyword('venore')

-- Basic
keywordHandler:addKeyword({'sail'}, StdModule.say, {
    npcHandler = npcHandler,
    text = 'Where do you want to go? To {Carlin}, {Venore} or {Thais}?'
})

keywordHandler:addKeyword({'passage'}, StdModule.say, {
    npcHandler = npcHandler,
    text = 'Where do you want to go? To {Carlin}, {Venore} or {Thais}?'
})

keywordHandler:addKeyword({'job'}, StdModule.say, {
    npcHandler = npcHandler,
    text = 'I am the captain of this ship.'
})

keywordHandler:addKeyword({'captain'}, StdModule.say, {
    npcHandler = npcHandler,
    text = 'I am the captain of this ship.'
})

keywordHandler:addKeyword({'svargrond'}, StdModule.say, {
    npcHandler = npcHandler,
    text = 'This is Svargrond. Where do you want to go?'
})

keywordHandler:addKeyword({'name'}, StdModule.say, {
    npcHandler = npcHandler,
    text = 'My name is Captain Fearless from the Royal Tibia Line.'
})

-- Kick do barco
local kickKeyword = keywordHandler:addKeyword({'usdahudsahgkokck'}, StdModule.say, {
    npcHandler = npcHandler,
    text = 'Do you want me to kick you off the ship for 100 gold?'
})

kickKeyword:addChildKeyword({'yes'}, StdModule.say, {
    npcHandler = npcHandler,
    text = 'Goodbye!',
    reset = true
}, function(cid)
    local player = Player(cid)
    if not player then
        return true
    end

    if not player:removeTotalMoney(100) then
        npcHandler:say('Not enough gold.', cid)
        return true
    end

    local kickPositions = {
        Position(32956, 32031, 6),
        Position(32952, 32032, 6),
        Position(32955, 32029, 6)
    }

    local destination = kickPositions[math.random(#kickPositions)]

    player:teleportTo(destination, true)
    destination:sendMagicEffect(CONST_ME_TELEPORT)

    return true
end)

kickKeyword:addChildKeyword({'no'}, StdModule.say, {
    npcHandler = npcHandler,
    text = 'We would like to serve you some time.',
    reset = true
})

npcHandler:setMessage(MESSAGE_GREET, 'Welcome on board, |PLAYERNAME|. Where can I {sail} you today?')
npcHandler:setMessage(MESSAGE_FAREWELL, 'Good bye. Recommend us if you were satisfied with our service.')
npcHandler:setMessage(MESSAGE_WALKAWAY, 'Good bye then.')

npcHandler:addModule(FocusModule:new())