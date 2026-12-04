local OPCODE = 119

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)         npcHandler:onCreatureAppear(cid) end
function onCreatureDisappear(cid)      npcHandler:onCreatureDisappear(cid) end
function onCreatureSay(cid, type, msg) npcHandler:onCreatureSay(cid, type, msg) end
function onThink()                     npcHandler:onThink() end

local function sendData(player, action, data)
  local ok, encoded = pcall(json.encode, { action = action, data = data or {} })
  if not ok then return end
  player:sendExtendedOpcode(OPCODE, encoded)
end

function greetCallback(cid)
  npcHandler:say("Oooooooooooooooooooooi, eu sou o Ricardo! Diga Craft para iniciar?", cid)
  return true
end

function creatureSayCallback(cid, type, msg)
  if not npcHandler:isFocused(cid) then return false end

  local player = Player(cid)
  if not player then return false end

  local m = msg:lower()

  if msgcontains(m, "craft") then
    sendData(player, "simpleForgeOpen", {})
    npcHandler:say("Aqui esta a forja. Coloque seu item na janela!", cid)
    return true
  end

  if msgcontains(m, "bye") then
    npcHandler:say("Ate logo!", cid)
    npcHandler:releaseFocus(cid)
    return true
  end

  return false
end

npcHandler:setCallback(CALLBACK_GREET, greetCallback)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())