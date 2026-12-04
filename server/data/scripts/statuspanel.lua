local OPCODE = 56
local MODULE_NAME = "status_panel"

local updateInterval = 10

local function getSpoofBonus(realPlayers)
    return math.floor(realPlayers / 5) * 2
end

local function sendStatusInfo(player)
    if not player then
        return
    end

    local realPlayers = Game.getPlayerCount()
    local playersOnline = realPlayers + getSpoofBonus(realPlayers)

    player:sendExtendedOpcode(OPCODE, json.encode({
        action = "StatusPanelInformation",
        data = {
            playersOnline = playersOnline
        }
    }))
end

local Event = CreatureEvent(MODULE_NAME)

function Event.onExtendedOpcode(player, opcode, buffer)
  if opcode ~= OPCODE then
    return
  end

  local ok, data = pcall(json.decode, buffer)
  if not ok or not data or not data.action then
    return
  end

  if data.action == "requestStatusPanel" then
    sendStatusInfo(player)
  end
end

Event:register()

local LoginEvent = CreatureEvent(MODULE_NAME .. "_login")

function LoginEvent.onLogin(player)
  player:registerEvent(MODULE_NAME)

  addEvent(function(playerId)
    local p = Player(playerId)
    if p then
      sendStatusInfo(p)
    end
  end, 1000, player:getId())

  return true
end

LoginEvent:register()

local GlobalEvent = GlobalEvent(MODULE_NAME .. "_update")

function GlobalEvent.onThink(interval)
  for _, player in ipairs(Game.getPlayers()) do
    sendStatusInfo(player)
  end
  return true
end

GlobalEvent:interval(updateInterval * 1000)
GlobalEvent:register()