Party = Party or {}
Party.Members = Party.Members or {}
Party.RemotePositions = Party.RemotePositions or {}
Party.OPCODE = 114

local updateEvent = nil
local TIMEOUT_MS = 600000

Party.colorMode = Party.colorMode or 2

local vocationMap = { [0]=0,[1]=1,[2]=2,[3]=3,[4]=4,[5]=5,[11]=1,[12]=2,[13]=3,[14]=4,[15]=5 }

local function getIconByVocation(v)
  local voc = vocationMap[tonumber(v) or 0] or 0
  local icons = {
    [1] = "/images/game/minimap/knight",
    [2] = "/images/game/minimap/paladin",
    [3] = "/images/game/minimap/sorcerer",
    [4] = "/images/game/minimap/druid",
    [5] = "/images/game/minimap/monk"
  }
  return icons[voc] or "/images/game/minimap/partymember"
end

local function getMemberIcon(vocation, isLeader)
  if isLeader then
    return "/images/game/minimap/partyleader"
  end
  if Party.colorMode == 1 then
    return "/images/game/minimap/partymember"
  end
  return getIconByVocation(vocation or 0)
end

local vocationNames = { [1] = "Knight", [2] = "Paladin", [3] = "Sorcerer", [4] = "Druid", [5] = "Monk" }

local function buildMemberTooltip(name, vocation, level)
  local text = name or "?"
  local voc = vocationMap[tonumber(vocation) or 0] or 0
  if vocationNames[voc] then
    text = text .. "\n" .. vocationNames[voc]
  end
  local lvl = tonumber(level)
  if lvl and lvl > 0 then
    text = text .. "\nLevel " .. lvl
  end
  return text
end

local function removePartyFlag(nid)
  if minimapWidget and not minimapWidget:isDestroyed() and minimapWidget.removePartyFlag then
    minimapWidget:removePartyFlag(nid)
  end
  if Party._lastPos then Party._lastPos[nid] = nil end
end

function Party.clearAllFlags()
  if minimapWidget and not minimapWidget:isDestroyed() and minimapWidget.clearPartyFlags then
    minimapWidget:clearPartyFlags()
  end
  Party._lastPos = {}
end

local function detectPartyMembers()
  Party.Members = Party.Members or {}
  local player = g_game.getLocalPlayer()
  if not player then return end
  local pos = player:getPosition()
  if not pos then return end
  local spectators = {}
  if g_map.getSpectatorsInRange then
    spectators = g_map.getSpectatorsInRange(pos, false, 15, 15)
  elseif g_map.getSpectators then
    spectators = g_map.getSpectators(pos, false)
  end
  for _, cr in ipairs(spectators) do
    if cr:isPlayer() and cr:isPartyMember() and cr:getShield() > ShieldNone then
      local id = cr:getId()
      if not Party.Members[id] then
        Party.Members[id] = { name = cr:getName() }
      end
      Party.Members[id].visible = true
    end
  end
end

function onPlayerPosition(position, playerId, playerName, vocation, isLeader, level)
  if not position or not playerId then return end

  Party.RemotePositions[playerId] = {
    x = position.x,
    y = position.y,
    z = position.z,
    name = playerName,
    vocation = vocation or 0,
    isLeader = isLeader or false,
    level = level or 0,
    lastUpdate = g_clock.millis()
  }

  if not Party.Members[playerId] then
    Party.Members[playerId] = {
      name = playerName,
      visible = false
    }
  end

  if updateEvent then
    removeEvent(updateEvent)
    updateEvent = nil
  end
  scheduleEvent(Party.updatePositions, 100)
end

function onPartyMemberRemove(playerId)
  if not playerId then return end
  Party.removeMember(playerId)
end

function Party.removeMember(playerId)
  if not playerId then return end
  local nid = tonumber(playerId) or playerId
  removePartyFlag(nid)
  Party.RemotePositions[nid] = nil
  Party.Members[nid] = nil
end

function Party.updatePositions()
  if not minimapWidget or minimapWidget:isDestroyed() then
    if updateEvent then removeEvent(updateEvent) end
    updateEvent = scheduleEvent(Party.updatePositions, 500)
    return
  end

  if updateEvent then removeEvent(updateEvent) updateEvent = nil end

  if Party._minimapRef ~= minimapWidget then
    Party._minimapRef = minimapWidget
    Party._lastPos = {}
  end

  if refreshPartyModeButton then refreshPartyModeButton() end

  if Party.colorMode == 0 then
    Party.clearAllFlags()
    updateEvent = scheduleEvent(Party.updatePositions, 500)
    return
  end

  for _, data in pairs(Party.Members) do
    data.visible = false
  end

  detectPartyMembers()

  local localPlayer = g_game.getLocalPlayer()
  local localId = localPlayer and localPlayer:getId() or 0

  Party._lastPos = Party._lastPos or {}
  local now = g_clock.millis()
  for playerId, remoteData in pairs(Party.RemotePositions or {}) do
    if playerId ~= localId then
      if (now - remoteData.lastUpdate) >= TIMEOUT_MS then
        removePartyFlag(playerId)
        Party.RemotePositions[playerId] = nil
        Party.Members[playerId] = nil
      else
        local pos = {x = remoteData.x, y = remoteData.y, z = remoteData.z}
        local last = Party._lastPos[playerId]
        local changed = (not last) or (last.x ~= pos.x or last.y ~= pos.y or last.z ~= pos.z)

        if changed then
          local iconPath = getMemberIcon(remoteData.vocation, remoteData.isLeader)
          minimapWidget:setPartyFlag(playerId, pos, iconPath, buildMemberTooltip(remoteData.name, remoteData.vocation, remoteData.level))
          Party._lastPos[playerId] = { x = pos.x, y = pos.y, z = pos.z, lastUpdate = now }
        end
      end
    end
  end

  for nid, _ in pairs(Party._lastPos) do
    if nid ~= localId then
      local thing = g_map.getCreatureById(nid)
      if thing and thing.getShield and thing:getShield() <= ShieldNone then
        Party.removeMember(nid)
      end
    end
  end

  for id, data in pairs(Party.Members or {}) do
    local nid = tonumber(id) or id
    if nid ~= localId and data.visible then
      local thing = g_map.getCreatureById(nid)
      if thing and thing.getShield and thing:getShield() > ShieldNone then
        local pos = thing:getPosition()
        if pos then
          local last = Party._lastPos[nid]
          local changed = (not last) or (last.x ~= pos.x or last.y ~= pos.y or last.z ~= pos.z)
          if changed then
            local voc = 0
            if thing.getVocation then
              voc = thing:getVocation() or 0
            end
            local iconPath = getMemberIcon(voc, thing:isPartyLeader())
            local level = Party.RemotePositions[nid] and Party.RemotePositions[nid].level or 0
            minimapWidget:setPartyFlag(nid, pos, iconPath, buildMemberTooltip(thing:getName(), voc, level))
            Party._lastPos[nid] = { x = pos.x, y = pos.y, z = pos.z, lastUpdate = now }
            Party.RemotePositions[nid] = {
              x = pos.x,
              y = pos.y,
              z = pos.z,
              name = thing:getName(),
              vocation = voc,
              isLeader = thing:isPartyLeader(),
              level = level,
              lastUpdate = now
            }
          end
        end
      end
    end
  end

  updateEvent = scheduleEvent(Party.updatePositions, 500)
end

function Party.getColorMode()
  return Party.colorMode or 2
end

function Party.setColorMode(mode)
  Party.colorMode = mode
  g_settings.set('partyMinimapColorMode', mode)
  Party.clearAllFlags()
  if mode ~= 0 then
    if updateEvent then removeEvent(updateEvent) updateEvent = nil end
    updateEvent = scheduleEvent(Party.updatePositions, 50)
  end
end

function Party.cycleColorMode()
  Party.setColorMode((Party.getColorMode() + 1) % 3)
  return Party.colorMode
end

local function onPartyOpcode(protocol, opcode, buffer)
  if not buffer or buffer == "" then return end
  local ok, data = pcall(function() return json.decode(buffer) end)
  if not ok or type(data) ~= "table" then return end

  local action = data.action
  if action == "sync" and type(data.members) == "table" then
    local seen = {}
    local function applyMember(m)
      if m and m.id then
        seen[m.id] = true
        local leader = m.leader == true or m.leader == 1
        onPlayerPosition({ x = m.x, y = m.y, z = m.z }, m.id, m.name, m.voc, leader, m.level)
      end
    end
    if data.members[1] then
      for _, m in ipairs(data.members) do
        applyMember(m)
      end
    else
      for _, m in pairs(data.members) do
        applyMember(m)
      end
    end
    local localId = g_game.getLocalPlayer() and g_game.getLocalPlayer():getId()
    for id, _ in pairs(Party.RemotePositions or {}) do
      if id ~= localId and not seen[id] then
        Party.removeMember(id)
      end
    end
  elseif action == "pos" and data.id then
    local leader = data.leader == true or data.leader == 1
    onPlayerPosition({ x = data.x, y = data.y, z = data.z }, data.id, data.name, data.voc, leader, data.level)
  elseif action == "remove" and data.id then
    onPartyMemberRemove(data.id)
  elseif action == "clear" then
    Party.clearAllFlags()
    Party.Members = {}
    Party.RemotePositions = {}
  end
end

function Party.init()
  Party.Members = {}
  Party.RemotePositions = {}
  Party.colorMode = tonumber(g_settings.get('partyMinimapColorMode')) or 2
  if ProtocolGame and ProtocolGame.registerExtendedOpcode then
    pcall(function() ProtocolGame.unregisterExtendedOpcode(Party.OPCODE) end)
    ProtocolGame.registerExtendedOpcode(Party.OPCODE, onPartyOpcode)
  end
  if not updateEvent then
    updateEvent = scheduleEvent(Party.updatePositions, 500)
  end
end

function Party.terminate()
  if updateEvent then removeEvent(updateEvent); updateEvent = nil end
  if ProtocolGame and ProtocolGame.unregisterExtendedOpcode then
    pcall(function() ProtocolGame.unregisterExtendedOpcode(Party.OPCODE) end)
  end
  Party.clearAllFlags()
  Party.Members = {}
  Party.RemotePositions = {}
end
