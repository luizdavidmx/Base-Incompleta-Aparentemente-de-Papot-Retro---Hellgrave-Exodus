local EventsList = {
    ["Sunday"] = {
        {name = "SafeZone", time = "09:00"},
        {name = "Zombie Survival", time = "12:00"},
        {name = "Free for All", time = "15:00"},
        {name = "Bombzone", time = "18:00"},
        {name = "Team Deathmatch", time = "19:00"},
    },
    ["Monday"] = {
        {name = "SafeZone", time = "09:00"},
        {name = "Zombie Survival", time = "12:00"},
        {name = "Free for All", time = "15:00"},
        {name = "Bombzone", time = "18:00"},
        {name = "Team Deathmatch", time = "19:00"},
    },
    ["Tuesday"] = {
        {name = "SafeZone", time = "09:00"},
        {name = "Zombie Survival", time = "12:00"},
        {name = "Free for All", time = "15:00"},
        {name = "Bombzone", time = "18:00"},
        {name = "Team Deathmatch", time = "19:00"},
    },
    ["Wednesday"] = {
        {name = "SafeZone", time = "09:00"},
        {name = "Zombie Survival", time = "12:00"},
        {name = "Free for All", time = "15:00"},
        {name = "Bombzone", time = "18:00"},
        {name = "Team Deathmatch", time = "19:00"},
        {name = "Castle War", time = "20:00"},
    },
    ["Thursday"] = {
        {name = "SafeZone", time = "09:00"},
        {name = "Zombie Survival", time = "12:00"},
        {name = "Free for All", time = "15:00"},
        {name = "Bombzone", time = "18:00"},
        {name = "Team Deathmatch", time = "19:00"},
    },
    ["Friday"] = {
        {name = "SafeZone", time = "09:00"},
        {name = "Zombie Survival", time = "12:00"},
        {name = "Free for All", time = "15:00"},
        {name = "Bombzone", time = "18:00"},
        {name = "Team Deathmatch", time = "19:00"},
    },
    ["Saturday"] = {
        {name = "SafeZone", time = "09:00"},
        {name = "Zombie Survival", time = "12:00"},
        {name = "Free for All", time = "15:00"},
        {name = "Bombzone", time = "18:00"},
        {name = "Team Deathmatch", time = "19:00"},
    },
}

local defaultPosition = Position(32041, 31848, 6)
local castlePosition = Position(32035, 31848, 6)

-- POSIÇÕES DO REI E DA RAINHA
local queenPosition = Position(31862, 31865, 4) -- TROCA AQUI
local kingPosition = Position(31822, 31865, 4) -- TROCA AQUI

local messageIndex = 1

local warSpeechSpeaker = 1 -- 1 = rainha, 2 = rei
local queenSpeechIndex = 1
local kingSpeechIndex = 1

local queenSpeeches = {
    "Guerreiros de Carlin, lutem pela liberdade!",
    "Por Carlin, por nossos irmaos e irmas, por um futuro livre!",
    "A tirania de Thais acaba hoje!",
    "Nao se curvem ao rei de Thais!",
    "Mostrem a eles a forca dos guerreiros de Carlin!",
    "Nenhum trono vale mais que a liberdade do nosso povo!",
    "Avancem, guerreiros! Carlin jamais sera escrava de Thais!",
    "Pela honra de Carlin, derrubem os tiranos!",
    "Que o grito da liberdade ecoe pelos muros de Thais!",
    "Hoje lutamos por todos que foram oprimidos pela coroa!"
}

local kingSpeeches = {
    "Guerreiros de Thais, lutem por seu rei!",
    "Defendam a gloria eterna de Thais!",
    "Esmaguem essa rebeliao antes que ela cruze nossos portoes!",
    "Carlin ousa desafiar o trono, mostrem a elas o preco da traicao!",
    "Pela coroa, pela ordem, pela grandeza de Thais!",
    "Nenhum rebelde ficara de pe diante dos guerreiros de Thais!",
    "Protejam o reino! Thais jamais se curvara!",
    "Lutem com honra, meus guerreiros, e seus nomes serao lembrados!",
    "A coroa exige vitoria, nao fraqueza!",
    "Que a forca de Thais caia sobre nossos inimigos!"
}

local function hourToNumber(str)
    local h, m = str:match("(%d+):(%d+)")
    return tonumber(h) * 60 + tonumber(m)
end

local function getTodayEvents()
    return EventsList[os.date("%A")] or {}
end

local function getNextEvent()
    local events = getTodayEvents()
    local now = hourToNumber(os.date("%H:%M"))

    for i = 1, #events do
        if hourToNumber(events[i].time) >= now then
            return events[i]
        end
    end

    return nil
end

local function getEventPosition(event)
    if event and event.name == "Castle War" then
        return castlePosition
    end

    return defaultPosition
end

local function getAllTodayEventsText()
    local events = getTodayEvents()
    local list = {}

    for i = 1, #events do
        table.insert(list, events[i].name .. " " .. events[i].time)
    end

    if #list == 0 then
        return "No events today."
    end

    return "Daily Events:\n" .. table.concat(list, "\n")
end

local function getCycleMessage()
    if messageIndex == 1 then
        local nextEvent = getNextEvent()
        messageIndex = 2

        if nextEvent then
            return "Next Event:\n" .. nextEvent.name .. " at " .. nextEvent.time
        end

        return "No more events today."
    elseif messageIndex == 2 then
        messageIndex = 3
        return getAllTodayEventsText()
    else
        messageIndex = 1
        return "Castle War:\nEvery Wednesday at 20:00"
    end
end

local function sendEventMessage(position, text)
    local spectators = Game.getSpectators(position, false, true, 7, 7, 5, 5)
    if #spectators == 0 then
        return
    end

    for i = 1, #spectators do
        spectators[i]:say(text, TALKTYPE_MONSTER_SAY, false, spectators[i], position)
    end
end

local function sendWarSpeech()
    if warSpeechSpeaker == 1 then
        local text = queenSpeeches[queenSpeechIndex]

        queenPosition:sendMagicEffect(CONST_ME_TUTORIALARROW)
        sendEventMessage(queenPosition, text)

        queenSpeechIndex = queenSpeechIndex + 1
        if queenSpeechIndex > #queenSpeeches then
            queenSpeechIndex = 1
        end

        warSpeechSpeaker = 2
    else
        local text = kingSpeeches[kingSpeechIndex]

        kingPosition:sendMagicEffect(CONST_ME_TUTORIALARROW)
        sendEventMessage(kingPosition, text)

        kingSpeechIndex = kingSpeechIndex + 1
        if kingSpeechIndex > #kingSpeeches then
            kingSpeechIndex = 1
        end

        warSpeechSpeaker = 1
    end
end

function onThink(interval, lastExecution)
    local nextEvent = getNextEvent()
    local position = getEventPosition(nextEvent)

    local tile = Tile(position)
    local item = tile and tile:getItemById(28435)

    if item then
        position:sendMagicEffect(56)
        sendEventMessage(position, "Join the event now!")

        -- Rei/Rainha continuam falando mesmo com evento aberto
        sendWarSpeech()

        return true
    end

    local text = getCycleMessage()

    if text == "Castle War:\nEvery Wednesday at 20:00" then
        castlePosition:sendMagicEffect(CONST_ME_TUTORIALARROW)
        sendEventMessage(castlePosition, text)
    else
        defaultPosition:sendMagicEffect(CONST_ME_TUTORIALARROW)
        sendEventMessage(defaultPosition, text)
    end

    -- Fala alternada do Rei e da Rainha
    sendWarSpeech()

    return true
end