local OPCODE = 87
local TELEPORT_POSITION = Position(32015, 31876, 6)
local COOLDOWN_STORAGE = 985421
local COOLDOWN_SECONDS = 60
local BLOCKED_TOWN_ID = 11

local function getRemainingCooldown(player)
    local expiresAt = player:getStorageValue(COOLDOWN_STORAGE)
    if not expiresAt or expiresAt < 1 then
        return 0
    end

    local remaining = expiresAt - os.time()
    if remaining < 0 then
        remaining = 0
    end
    return remaining
end

local function isPlayerInProtectionZone(player)
    local tile = Tile(player:getPosition())
    return tile and tile:hasFlag(TILESTATE_PROTECTIONZONE) or false
end

local function isPlayerFromBlockedTown(player)
    local town = player:getTown()
    if not town then
        return false
    end
    return town:getId() == BLOCKED_TOWN_ID
end

local MyProjectHallOpcode = CreatureEvent("MyProjectHallOpcode")

function MyProjectHallOpcode.onExtendedOpcode(player, opcode, buffer)
    if opcode ~= OPCODE then
        return
    end

    local ok, data = pcall(json.decode, buffer)
    if not ok or not data then
        return
    end

    if data.action ~= "confirmTeleportMyProjectHall" then
        return
    end

    if isPlayerFromBlockedTown(player) then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "Players from your town cannot use this teleport.")
        return
    end

    if not isPlayerInProtectionZone(player) then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "You can only use this teleport inside a Protection Zone.")
        return
    end

    local remaining = getRemainingCooldown(player)
    if remaining > 0 then
        player:sendTextMessage(MESSAGE_INFO_DESCR, "Please wait " .. remaining .. " seconds before using it again.")
        return
    end

    local fromPosition = player:getPosition()

    player:teleportTo(TELEPORT_POSITION)
    fromPosition:sendMagicEffect(CONST_ME_TELEPORT)
    TELEPORT_POSITION:sendMagicEffect(CONST_ME_TELEPORT)

    player:setStorageValue(COOLDOWN_STORAGE, os.time() + COOLDOWN_SECONDS)
    player:sendTextMessage(MESSAGE_INFO_DESCR, "You have been teleported to My Project Hall.")
end

MyProjectHallOpcode:register()

local MyProjectHallLogin = CreatureEvent("MyProjectHallLogin")

function MyProjectHallLogin.onLogin(player)
    player:registerEvent("MyProjectHallOpcode")
    return true
end

MyProjectHallLogin:register()