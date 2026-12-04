local MONK_OPCODE = 78

local function requestMonkSync()
  if not g_game.isOnline() then
    return
  end

  local protocol = g_game.getProtocolGame()
  if not protocol then
    return
  end

  protocol:sendExtendedOpcode(MONK_OPCODE, 'REQUEST')
end

local function setLocalPlayerHarmony(harmony, maxHarmony, serene, isMonk)
  local player = g_game.getLocalPlayer()
  if not player then
    return
  end

  if player.setHarmonyInfo then
    player:setHarmonyInfo(harmony, maxHarmony, serene, isMonk)
  end
end

local function parseMonkOpcode(protocol, opcode, buffer)
  if opcode ~= MONK_OPCODE then
    return
  end

  if buffer == 'HIDE' then
    setLocalPlayerHarmony(0, 5, false, false)
    return
  end

  if not buffer or buffer == '' then
    return
  end

  local parts = buffer:split('|')
  local action = parts[1]

  if action ~= 'SYNC' then
    return
  end

  local harmony = tonumber(parts[2]) or 0
  local maxHarmony = tonumber(parts[3]) or 5
  local serene = tonumber(parts[4]) == 1
  local isMonk = tonumber(parts[5]) == 1

  setLocalPlayerHarmony(harmony, maxHarmony, serene, isMonk)
end

local function onGameStart()
  setLocalPlayerHarmony(0, 5, false, false)

  scheduleEvent(function()
    requestMonkSync()
  end, 500)
end

local function onGameEnd()
  setLocalPlayerHarmony(0, 5, false, false)
end

function init()
  connect(g_game, {
    onGameStart = onGameStart,
    onGameEnd = onGameEnd
  })

  ProtocolGame.registerExtendedOpcode(MONK_OPCODE, parseMonkOpcode)

  if g_game.isOnline() then
    onGameStart()
  end
end

function terminate()
  disconnect(g_game, {
    onGameStart = onGameStart,
    onGameEnd = onGameEnd
  })

  ProtocolGame.unregisterExtendedOpcode(MONK_OPCODE)

  setLocalPlayerHarmony(0, 5, false, false)
end