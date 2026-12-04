-- ==========================================
-- DICE BET SYSTEM (FIXED POSITION + MODALS)
-- ONE PLAYER AT A TIME
-- TFS 1.4+
-- ==========================================

local CONFIG = {
    actionId = 18569,

    diceBaseId = 28370,
    dicePosition = Position(31992, 31853, 6),

    bets = {
        { label = "1k",   value = 1000 },
        { label = "10k",  value = 10000 },
        { label = "100k", value = 100000 },
    },

    payout = {
        [1] = 1.2, -- High / Low
        [2] = 1.2, -- Even / Odd
        [3] = 3.0, -- Exact Number
    },

    storage = {
        betValue = 98001,
        betType  = 98002,
        betPick  = 98003,
    },

    modal = {
        bet  = 8001,
        type = 8002,
        pick = 8003,
    }
}

-- ==========================================
-- GLOBAL LOCK (1 PLAYER AT A TIME)
-- ==========================================
local DICE_LOCK = nil

local function isLocked(player)
    return DICE_LOCK and DICE_LOCK ~= player:getId()
end

local function lock(player)
    DICE_LOCK = player:getId()
end

local function unlock(player)
    if DICE_LOCK == player:getId() then
        DICE_LOCK = nil
    end
end

-- ==========================================
-- GET DICE
-- ==========================================
local function getDice()
    local tile = Tile(CONFIG.dicePosition)
    if not tile then return nil end

    for i = 0, tile:getThingCount() - 1 do
        local thing = tile:getThing(i)
        if thing and thing:isItem() then
            local id = thing:getId()
            if id >= CONFIG.diceBaseId + 1 and id <= CONFIG.diceBaseId + 6 then
                return thing
            end
        end
    end
    return nil
end

-- ==========================================
-- ROLL DICE
-- ==========================================
local function rollDice(item, player)
    item:transform(CONFIG.diceBaseId + math.random(6))

    local pos = item:getPosition()
    pos:sendMagicEffect(CONST_ME_CRAPS)

    local result = item:getId() - CONFIG.diceBaseId

    local spectators = Game.getSpectators(pos, false, true, 3, 3)
    for i = 1, #spectators do
        player:say(
            player:getName() .. " rolled a " .. result .. ".",
            TALKTYPE_MONSTER_SAY,
            false,
            spectators[i],
            pos
        )
    end

    return result
end

-- ==========================================
-- MODALS
-- ==========================================
local function openBetModal(player)
    local modal = ModalWindow(CONFIG.modal.bet, "Dice Bet", "Choose your bet:")
    for i, b in ipairs(CONFIG.bets) do
        modal:addChoice(i, b.label)
    end
    modal:addButton(1, "Select")
    modal:addButton(2, "Cancel")
    modal:sendToPlayer(player)
end

local function openTypeModal(player)
    local modal = ModalWindow(CONFIG.modal.type, "Dice Bet", "Choose bet type:")
    modal:addChoice(1, "High / Low")
    modal:addChoice(2, "Even / Odd")
    modal:addChoice(3, "Exact Number")
    modal:addButton(1, "Select")
    modal:addButton(2, "Cancel")
    modal:sendToPlayer(player)
end

local function openPickModal(player, betType)
    local modal = ModalWindow(CONFIG.modal.pick, "Dice Bet", "Choose:")
    if betType == 1 then
        modal:addChoice(1, "High (4,5,6)")
        modal:addChoice(2, "Low (1,2,3)")
    elseif betType == 2 then
        modal:addChoice(1, "Even")
        modal:addChoice(2, "Odd")
    else
        for i = 1, 6 do
            modal:addChoice(i, tostring(i))
        end
    end
    modal:addButton(1, "Roll Dice")
    modal:addButton(2, "Cancel")
    modal:sendToPlayer(player)
end

-- ==========================================
-- PROCESS BET
-- ==========================================
local function processBet(player)
    local bet  = player:getStorageValue(CONFIG.storage.betValue)
    local type = player:getStorageValue(CONFIG.storage.betType)
    local pick = player:getStorageValue(CONFIG.storage.betPick)

    if player:getMoney() < bet then
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "You don't have enough gold.")
        unlock(player)
        return
    end

    local dice = getDice()
    if not dice then
        unlock(player)
        return
    end

    player:removeMoney(bet)

    local result = rollDice(dice, player)
    local win = false

    if type == 1 then
        win = (pick == 1 and result >= 4) or (pick == 2 and result <= 3)
    elseif type == 2 then
        win = (pick == 1 and result % 2 == 0) or (pick == 2 and result % 2 == 1)
    elseif type == 3 then
        win = pick == result
    end

    if win then
        local payout = CONFIG.payout[type]
        local reward = math.floor(bet * payout)
        local percent = math.floor(payout * 100)

        player:addMoney(reward)

        player:sendTextMessage(
            MESSAGE_EVENT_ADVANCE,
            string.format(
                "You won %d gold coins! (Bet: %d | Payout: %d%%)",
                reward, bet, percent
            )
        )
    else
        player:sendTextMessage(
            MESSAGE_EVENT_ADVANCE,
            string.format(
                "You lost %d gold coins.",
                bet
            )
        )
    end


    unlock(player)
end

-- ==========================================
-- ACTION
-- ==========================================
local diceAction = Action()

function diceAction.onUse(player, item)
    if isLocked(player) then
        player:sendTextMessage(MESSAGE_STATUS_SMALL, "Someone is already using the dice.")
        return true
    end

    lock(player)
    openBetModal(player)
    return true
end

diceAction:aid(CONFIG.actionId)
diceAction:register()

-- ==========================================
-- MODAL HANDLER
-- ==========================================
local diceModal = CreatureEvent("DiceBetModal")

function diceModal.onModalWindow(player, modalId, buttonId, choiceId)
    if isLocked(player) and DICE_LOCK ~= player:getId() then
        return true
    end

    if buttonId == 2 then
        unlock(player)
        return true
    end

    if modalId == CONFIG.modal.bet then
        local bet = CONFIG.bets[choiceId]
        if not bet then unlock(player) return true end
        player:setStorageValue(CONFIG.storage.betValue, bet.value)
        openTypeModal(player)

    elseif modalId == CONFIG.modal.type then
        player:setStorageValue(CONFIG.storage.betType, choiceId)
        openPickModal(player, choiceId)

    elseif modalId == CONFIG.modal.pick then
        player:setStorageValue(CONFIG.storage.betPick, choiceId)
        processBet(player)
    end

    return true
end

diceModal:register()