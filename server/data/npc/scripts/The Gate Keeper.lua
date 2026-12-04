-- dofile('data/lib/monk_system.lua')

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

local vocation = {}
local town = {}
local rewardItem = {}

-- Monk outfits
local MONK_OUTFITS = {626, 627}
local MONK_OUTFIT_STORAGE = 900626

local config = {
    towns = {
        ["hsdgfshddsfhabden"] = 1,
        ["dsahgdhggakazshhs"] = 2,
        ["thais"] = 3,
        ["venore"] = 4,
        ["carlin"] = 5,
        ["mnsamasportdas"] = 6,
        ["darasyuegfshffdshia"] = 7,
        ["sjdankrhfhdhfhsd"] = 8,
        ["edron"] = 9,
    },

    vocations = {
        ["sorcerer"] = {
            text = "A SORCERER! ARE YOU SURE? THIS DECISION IS IRREVERSIBLE!",
            vocationId = 1,
            itemId = 2190
        },

        ["druid"] = {
            text = "A DRUID! ARE YOU SURE? THIS DECISION IS IRREVERSIBLE!",
            vocationId = 2,
            itemId = 2182
        },

        ["paladin"] = {
            text = "A PALADIN! ARE YOU SURE? THIS DECISION IS IRREVERSIBLE!",
            vocationId = 3,
            itemId = 2389
        },

        ["knight"] = {
            text = "A KNIGHT! ARE YOU SURE? THIS DECISION IS IRREVERSIBLE!",
            vocationId = 4,
            itemId = 2412
        },

        ["monk"] = {
            text = "A MONK! ARE YOU SURE? THIS DECISION IS IRREVERSIBLE!",
            vocationId = 9,
            itemId = 28452
        }
    }
}

function onCreatureAppear(cid)
    npcHandler:onCreatureAppear(cid)
end

function onCreatureDisappear(cid)
    npcHandler:onCreatureDisappear(cid)
end

function onCreatureSay(cid, type, msg)
    npcHandler:onCreatureSay(cid, type, msg)
end

function onThink()
    npcHandler:onThink()
end

-- Dá as duas outfits do Monk (626 e 627)
local function giveMonkOutfits(player)
    if not player then
        return false
    end

    local vocationId = player:getVocation():getId()

    -- Monk = 9, Exalted Monk = 10
    if vocationId ~= 9 and vocationId ~= 10 then
        return false
    end

    -- Já recebeu anteriormente
    if player:getStorageValue(MONK_OUTFIT_STORAGE) == 1 then
        return true
    end

    -- Adiciona ambas as outfits
    for _, lookType in ipairs(MONK_OUTFITS) do
        player:addOutfit(lookType)
    end

    player:setStorageValue(MONK_OUTFIT_STORAGE, 1)

    player:sendTextMessage(
        MESSAGE_EVENT_ADVANCE,
        "You have received the Monk and Exalted Monk outfits."
    )

    return true
end

local function syncMonkAfterVocationChange(player)
    if not player or not MonkSystem then
        return false
    end

    if not MonkSystem.isMonk(player) then
        return false
    end

    MonkSystem.setHarmony(player, 0)

    addEvent(function(playerId)
        local eventPlayer = Player(playerId)

        if eventPlayer and MonkSystem then
            MonkSystem.sync(eventPlayer)
        end
    end, 300, player:getId())

    return true
end

local function greetCallback(cid)
    local player = Player(cid)

    if not player then
        return false
    end

    local level = player:getLevel()

    if level < 8 then
        npcHandler:say("CHILD! COME BACK WHEN YOU HAVE GROWN UP!", cid)
        npcHandler:resetNpc(cid)
        return false

    elseif level > 20 then
        npcHandler:say(
            player:getName() ..
            ", I CAN'T LET YOU LEAVE - YOU ARE TOO STRONG ALREADY! YOU CAN ONLY LEAVE WITH LEVEL 20 OR LOWER.",
            cid
        )
        npcHandler:resetNpc(cid)
        return false

    elseif player:getVocation():getId() > 0 then
        npcHandler:say("YOU ALREADY HAVE A VOCATION!", cid)
        npcHandler:resetNpc(cid)
        return false
    else
        npcHandler:setMessage(
            MESSAGE_GREET,
            player:getName() .. ", ARE YOU PREPARED TO FACE YOUR DESTINY?"
        )
    end

    return true
end

local function creatureSayCallback(cid, type, msg)
    if not npcHandler:isFocused(cid) then
        return false
    end

    local player = Player(cid)

    if not player then
        return false
    end

    local msgLower = msg:lower()

    if npcHandler.topic[cid] == 0 then

        if msgcontains(msgLower, "yes") then

            if player:isPremium() then
                npcHandler:say(
                    "IN WHICH TOWN DO YOU WANT TO LIVE: CARLIN, THAIS, VENORE or EDRON?",
                    cid
                )
            else
                npcHandler:say(
                    "IN WHICH TOWN DO YOU WANT TO LIVE: CARLIN, THAIS or VENORE?",
                    cid
                )
            end

            npcHandler.topic[cid] = 1
        end

    elseif npcHandler.topic[cid] == 1 then

        if msgLower == "edron" and not player:isPremium() then
            npcHandler:say(
                "SORRY, BUT EDRON IS ONLY AVAILABLE FOR PREMIUM ACCOUNT PLAYERS.",
                cid
            )
            return true
        end

        local cityTable = config.towns[msgLower]

        if cityTable then
            town[cid] = cityTable

            npcHandler:say(
                "IN " .. string.upper(msg) ..
                "! AND WHAT PROFESSION HAVE YOU CHOSEN: KNIGHT, PALADIN, SORCERER, DRUID, OR MONK?",
                cid
            )

            npcHandler.topic[cid] = 2
        else
            if player:isPremium() then
                npcHandler:say(
                    "PLEASE CHOOSE: CARLIN, THAIS, VENORE or EDRON.",
                    cid
                )
            else
                npcHandler:say(
                    "PLEASE CHOOSE: CARLIN, THAIS or VENORE.",
                    cid
                )
            end
        end

    elseif npcHandler.topic[cid] == 2 then

        local vocationTable = config.vocations[msgLower]

        if vocationTable then
            npcHandler:say(vocationTable.text, cid)

            vocation[cid] = vocationTable.vocationId
            rewardItem[cid] = vocationTable.itemId

            npcHandler.topic[cid] = 3
        else
            npcHandler:say(
                "PLEASE CHOOSE: KNIGHT, PALADIN, SORCERER, DRUID, OR MONK.",
                cid
            )
        end

    elseif npcHandler.topic[cid] == 3 then

        if msgcontains(msgLower, "yes") then

            local selectedTown = town[cid]
            local selectedVocation = vocation[cid]
            local selectedReward = rewardItem[cid]

            npcHandler:say("SO BE IT!", cid)

            -- Define vocação e cidade
            player:setVocation(Vocation(selectedVocation))
            player:setTown(Town(selectedTown))

            -- Item inicial
            if selectedReward and selectedReward > 0 then
                player:addItem(selectedReward, 1)
            end

            -- Se escolheu Monk
            if selectedVocation == 9 then
                syncMonkAfterVocationChange(player)
                giveMonkOutfits(player)
            end

            -- Teleporte
            player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)

            player:teleportTo(
                Town(selectedTown):getTemplePosition()
            )

            player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)

            -- Sync extra do Monk
            if selectedVocation == 9 and MonkSystem then
                addEvent(function(playerId)
                    local eventPlayer = Player(playerId)

                    if eventPlayer then
                        MonkSystem.sync(eventPlayer)
                    end
                end, 800, player:getId())
            end

            -- Limpa dados
            npcHandler.topic[cid] = 0
            town[cid] = nil
            vocation[cid] = nil
            rewardItem[cid] = nil

            npcHandler:releaseFocus(cid)

        else
            npcHandler:say(
                "THEN WHAT? KNIGHT, PALADIN, SORCERER, DRUID, OR MONK?",
                cid
            )

            npcHandler.topic[cid] = 2
        end
    end

    return true
end

local function onAddFocus(cid)
    town[cid] = 0
    vocation[cid] = 0
    rewardItem[cid] = 0
end

local function onReleaseFocus(cid)
    town[cid] = nil
    vocation[cid] = nil
    rewardItem[cid] = nil
end

npcHandler:setCallback(CALLBACK_ONADDFOCUS, onAddFocus)
npcHandler:setCallback(CALLBACK_ONRELEASEFOCUS, onReleaseFocus)
npcHandler:setCallback(CALLBACK_GREET, greetCallback)

npcHandler:setMessage(
    MESSAGE_FAREWELL,
    "COME BACK WHEN YOU ARE PREPARED TO FACE YOUR DESTINY!"
)

npcHandler:setMessage(
    MESSAGE_WALKAWAY,
    "COME BACK WHEN YOU ARE PREPARED TO FACE YOUR DESTINY!"
)

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())