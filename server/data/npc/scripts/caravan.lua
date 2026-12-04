local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, type, msg) npcHandler:onCreatureSay(cid, type, msg) end
function onThink() npcHandler:onThink() end
function onPlayerCloseChannel(cid) npcHandler:onPlayerCloseChannel(cid) end

npcHandler:addModule(FocusModule:new())

-- Storages
local StorageBandit = 50000
local StorageMerchant = 50001
local StorageCooldown = 50002 -- 12-hour cooldown

-- Helper function to check cooldown
local function hasCooldown(player)
    local cd = player:getStorageValue(StorageCooldown)
    if cd > os.time() then
        local hours = math.ceil((cd - os.time()) / 3600)
        return true, hours
    end
    return false, 0
end

function creatureSayCallback(cid, type, msg)
    if not npcHandler:isFocused(cid) then
        return false
    end

    local player = Player(cid)
    local msg = msg:lower()

    -- Start of dialogue
    if npcHandler.topic[cid] == 0 and msgcontains(msg, "mission") then
        npcHandler:say("Do you want to be a {bandit} or a {merchant} this round?", cid)
        npcHandler.topic[cid] = 1

    elseif npcHandler.topic[cid] == 1 then
        ----------------------------------------------------------------------
        -- 🏴 BANDIT
        if msgcontains(msg, "bandit") then
            if player:getStorageValue(StorageMerchant) == 1 then
                npcHandler:say("You are already a merchant. Finish your current mission first.", cid)
                npcHandler.topic[cid] = 0
                return true
            end

            local cd, hours = hasCooldown(player)
            if cd then
                npcHandler:say("You must wait another " .. hours .. " hour(s) before starting a new mission.", cid)
                npcHandler.topic[cid] = 0
                return true
            end

            if player:getStorageValue(StorageBandit) == 1 then
                npcHandler:say("You are already on a bandit mission!", cid)
            else
                player:setStorageValue(StorageBandit, 1)
                player:setStorageValue(StorageMerchant, 0)
                npcHandler:say("You are now a bandit. Hunt down the merchants and destroy their camels!", cid)
            end
            npcHandler.topic[cid] = 0

        ----------------------------------------------------------------------
        -- 🐪 MERCHANT
        elseif msgcontains(msg, "merchant") then
            if player:getStorageValue(StorageBandit) == 1 then
                npcHandler:say("You are already a bandit. Finish your current mission first.", cid)
                npcHandler.topic[cid] = 0
                return true
            end

            local cd, hours = hasCooldown(player)
            if cd then
                npcHandler:say("You must wait another " .. hours .. " hour(s) before starting a new mission.", cid)
                npcHandler.topic[cid] = 0
                return true
            end

            if player:getStorageValue(StorageMerchant) == 1 then
                npcHandler:say("You are already on a merchant mission!", cid)
            else
                player:setStorageValue(StorageMerchant, 1)
                player:setStorageValue(StorageBandit, 0)

                local playerPosition = player:getPosition()
                local summonPosition = Position(playerPosition.x + 1, playerPosition.y, playerPosition.z)
                local camel = Game.createMonster("Heavy Camel", summonPosition)

                if camel then
                    npcHandler:say("Your camel is ready. Escort it safely to the destination!", cid)
                    camel:setMaster(player)
                else
                    npcHandler:say("Something went wrong while summoning your camel!", cid)
                end

                npcHandler:say("You are now a merchant. Take your camel safely to its destination and protect it from bandits!", cid)
            end
            npcHandler.topic[cid] = 0

        else
            npcHandler:say("Choose either {bandit} or {merchant}.", cid)
        end

    --------------------------------------------------------------------------
    elseif msgcontains(msg, "status") then
        -- Show current mission status
        if player:getStorageValue(StorageBandit) == 1 then
            npcHandler:say("You are currently a Bandit. Hunt the caravans and destroy the camels!", cid)
        elseif player:getStorageValue(StorageMerchant) == 1 then
            npcHandler:say("You are currently a Merchant. Escort your camel safely to the destination!", cid)
        else
            local cd, hours = hasCooldown(player)
            if cd then
                npcHandler:say("You are not on a mission, but must wait " .. hours .. " more hour(s) before starting a new one.", cid)
            else
                npcHandler:say("You are not on any mission right now.", cid)
            end
        end
        npcHandler.topic[cid] = 0

    --------------------------------------------------------------------------
    elseif msgcontains(msg, "abandon") then
        -- Cancel current mission and apply cooldown
        if player:getStorageValue(StorageBandit) == 1 or player:getStorageValue(StorageMerchant) == 1 then
            player:setStorageValue(StorageBandit, 0)
            player:setStorageValue(StorageMerchant, 0)
            player:setStorageValue(StorageCooldown, os.time() + 12 * 60 * 60) -- 12 hours
            npcHandler:say("You have abandoned your mission. Wait 12 hours before starting another.", cid)
        else
            npcHandler:say("You have no active mission to abandon.", cid)
        end
        npcHandler.topic[cid] = 0
    --------------------------------------------------------------------------
    else
        npcHandler:say("Say {mission} to start, {status} to check your situation, or {abandon} to cancel your mission.", cid)
        npcHandler.topic[cid] = 0
    end
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
