local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid) npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid) npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, type, msg) npcHandler:onCreatureSay(cid, type, msg) end
function onThink() npcHandler:onThink() end

local function resetTopic(cid)
    npcHandler.topic[cid] = nil
end

local function getCurrencyByMessage(msg)
    msg = msg:lower()

    if msg == "gold" or msg == "gold coins" then
        return HuntedSystem.CURRENCY_GOLD
    elseif msg == "premium points" or msg == "points" then
        return HuntedSystem.CURRENCY_PREMIUM_POINTS
    elseif msg == "my project coins" or msg == "my project coin" or msg == "coins" then
        return HuntedSystem.CURRENCY_POINT_ITEM
    end

    return nil
end

local function getMinimumAmount(currency)
    if currency == HuntedSystem.CURRENCY_GOLD then
        return HuntedSystem.MIN_GOLD
    elseif currency == HuntedSystem.CURRENCY_PREMIUM_POINTS then
        return HuntedSystem.MIN_PREMIUM_POINTS
    elseif currency == HuntedSystem.CURRENCY_POINT_ITEM then
        return HuntedSystem.MIN_MYPROJECT_COINS
    end

    return 0
end

local function creatureSayCallback(cid, msgType, msg)
    if not npcHandler:isFocused(cid) then
        return false
    end

    local player = Player(cid)
    if not player then
        return false
    end

    local topic = npcHandler.topic[cid]
    local lowerMsg = msg:lower()

    if msgcontains(lowerMsg, "hunted") or msgcontains(lowerMsg, "bounty") then
        npcHandler:say("Which player do you want to put a bounty on?", cid)
        npcHandler.topic[cid] = {step = 1}
        return true
    end

    if not topic then
        return false
    end

    if topic.step == 1 then
        local targetData = HuntedSystem.getPlayerDataByName(msg)
        if not targetData then
            npcHandler:say("This player does not exist.", cid)
            resetTopic(cid)
            return true
        end

        if targetData.guid == player:getGuid() then
            npcHandler:say("You cannot place a bounty on yourself.", cid)
            resetTopic(cid)
            return true
        end

        if HuntedSystem.hasActiveByGuid(targetData.guid) then
            npcHandler:say("This player already has an active bounty.", cid)
            resetTopic(cid)
            return true
        end

        topic.targetName = targetData.name
        topic.step = 2
        npcHandler.topic[cid] = topic

        npcHandler:say("Do you want to pay with {gold}, {premium points}, or {my project coins}?", cid)
        return true
    end

    if topic.step == 2 then
        local currency = getCurrencyByMessage(lowerMsg)
        if not currency then
            npcHandler:say("Choose between {gold}, {premium points}, or {my project coins}.", cid)
            return true
        end

        topic.currency = currency
        topic.step = 3
        npcHandler.topic[cid] = topic

        npcHandler:say("How much do you want to pay? Minimum for gold is 10k, for premium points is 50, and for my project coins is 5. The reward for the killer is 80% of the bounty and if the hunted is not dead until server save then the bounty is finished and the value is lost.", cid)
        return true
    end

    if topic.step == 3 then
        local amount = tonumber(msg)
        if not amount or amount <= 0 then
            npcHandler:say("Please enter a valid amount.", cid)
            resetTopic(cid)
            return true
        end

        amount = math.floor(amount)

        local minAmount = getMinimumAmount(topic.currency)
        if amount < minAmount then
            npcHandler:say("The minimum bounty with " .. HuntedSystem.getCurrencyName(topic.currency) .. " is " .. minAmount .. ".", cid)
            return true
        end

        topic.amount = amount
        topic.step = 4
        npcHandler.topic[cid] = topic

        npcHandler:say(
            "Do you confirm placing a bounty on " .. topic.targetName .. " for " .. amount .. " " .. HuntedSystem.getCurrencyName(topic.currency) .. " until the next server save? {yes} or {no}",
            cid
        )
        return true
    end

    if topic.step == 4 then
        if msgcontains(lowerMsg, "yes") then
            local ok, ret = HuntedSystem.create(player, topic.targetName, topic.currency, topic.amount)

            if ret then
                npcHandler:say(ret, cid)
            elseif ok then
                npcHandler:say("Bounty created successfully.", cid)
            else
                npcHandler:say("Could not create bounty.", cid)
            end

            if ok then
                Game.broadcastMessage(
                    topic.targetName .. " now has a bounty on their head worth " .. topic.amount .. " " .. HuntedSystem.getCurrencyName(topic.currency) .. ". Kill him and claim it!",
                    MESSAGE_STATUS_WARNING
                )
            end

            resetTopic(cid)
            return true
        elseif msgcontains(lowerMsg, "no") then
            npcHandler:say("Cancelled.", cid)
            resetTopic(cid)
            return true
        else
            npcHandler:say("Please answer {yes} or {no}.", cid)
            return true
        end
    end

    return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())