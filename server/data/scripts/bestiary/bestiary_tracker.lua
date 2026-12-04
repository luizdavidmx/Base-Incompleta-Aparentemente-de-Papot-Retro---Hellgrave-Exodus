--[[
  Bestiary Tracker
  ----------------
  Extensão do Bestiary System (bestiary_system.lua) que permite o player
  escolher MANUALMENTE até Config.MaxTrackedMonsters bichos do bestiary
  pra acompanhar num miniwindow separado no client - diferente das Tasks,
  aqui ninguém aparece sozinho no tracker, o player que escolhe (pelo
  botão "Add to Tracker" no card da criatura, dentro da janela do
  Bestiary).

  Depende do bestiary_system.lua estar carregado (usa os globais expostos
  por ele: BestiaryCache, RebuildBestiaryCache, e os métodos
  Player:getBestiaryKills / Player:isBestiaryCompleted). A ordem de
  carregamento dos dois arquivos não importa, porque essas referências só
  são usadas dentro de funções que rodam em runtime (login/kill/opcode),
  nunca durante o carregamento do arquivo em si.

  Usa um OPCODE PRÓPRIO (111), separado do opcode do Bestiary (115) e das
  Tasks (110). Isso é necessário porque, no client, cada callback de
  extendedopcode (ProtocolGame.registerExtendedOpcode) só guarda 1 handler
  por opcode - se o tracker usasse o mesmo 115 do bestiary_system, um dos
  dois módulos do client ia sobrescrever o callback do outro.
]]

local Config = {
  TrackerOpCode = 111,

  -- +slot (1..MaxTrackedMonsters), reserva 10 slots (88681-88690).
  -- Faixa livre dentro do range usado pelo bestiary_system.lua (88000-88999):
  -- sobra 88665-88699 entre o StorageExtraCharmSlot (88671) e o
  -- StorageBestiaryKillsRemainderBase (88700-88999). Não conflita com nada.
  StorageTrackerSlotBase = 88680,

  MaxTrackedMonsters = 10
}

-- ================= HELPERS DE SLOT =================

function Player:getTrackerSlotMonster(slot)
  return math.max(0, self:getStorageValue(Config.StorageTrackerSlotBase + slot))
end

function Player:getTrackedMonsterIds()
  local list = {}

  for slot = 1, Config.MaxTrackedMonsters do
    local index = self:getTrackerSlotMonster(slot)

    if index > 0 then
      table.insert(list, index)
    end
  end

  return list
end

-- Retorna (true, slot) se o player já estiver trackeando esse índice, senão (false)
function Player:isTrackingMonster(index)
  for slot = 1, Config.MaxTrackedMonsters do
    if self:getTrackerSlotMonster(slot) == index then
      return true, slot
    end
  end

  return false
end

function Player:getFreeTrackerSlot()
  for slot = 1, Config.MaxTrackedMonsters do
    if self:getTrackerSlotMonster(slot) == 0 then
      return slot
    end
  end

  return nil
end

-- ================= ADICIONAR / REMOVER =================

function Player:addMonsterToTracker(index)
  local monster = BestiaryCache.Monsters[index]

  if not monster then
    return false, "Invalid creature."
  end

  if self:isTrackingMonster(index) then
    return false, "You are already tracking this creature."
  end

  local slot = self:getFreeTrackerSlot()

  if not slot then
    return false, "You can only track up to " .. Config.MaxTrackedMonsters .. " creatures. Remove one from your tracker first."
  end

  self:setStorageValue(Config.StorageTrackerSlotBase + slot, index)
  self:sendTrackerList()

  return true
end

function Player:removeMonsterFromTracker(index)
  local tracking, slot = self:isTrackingMonster(index)

  if not tracking then
    return false, "You are not tracking this creature."
  end

  self:setStorageValue(Config.StorageTrackerSlotBase + slot, 0)
  self:sendTrackerList()

  return true
end

-- ================= ENVIO DE DADOS =================

-- Manda a lista inteira (login + toda vez que add/remove muda o conjunto
-- trackeado). A lista é pequena (no máximo 10 itens), então reenviar tudo
-- é mais simples e barato do que fazer diff/patch incremental.
function Player:sendTrackerList()
  local list = {}

  for _, index in ipairs(self:getTrackedMonsterIds()) do
    local monster = BestiaryCache.Monsters[index]

    if monster then
      table.insert(list, {
        id = index,
        name = monster.Name,
        outfit = monster.Outfit,
        kills = self:getBestiaryKills(index),
        required = monster.RequiredKills,
        completed = self:isBestiaryCompleted(index)
      })
    end
  end

  self:sendExtendedOpcode(Config.TrackerOpCode, json.encode({
    action = "list",
    data = list
  }))
end

-- Update pontual de 1 bicho só (chamado a cada kill que bate em algo
-- trackeado - ver o hook em Player:bestiaryProcessKill, no bestiary_system.lua).
-- Manda o registro completo (não só kills/required/completed) porque o
-- client substitui a entrada inteira ao receber um "update" - se mandasse
-- só os campos que mudaram, o client ficava sem outfit/name e a sprite
-- do bicho sumia do tracker depois da primeira kill.
function Player:sendTrackerUpdate(index)
  if not self:isTrackingMonster(index) then
    return
  end

  local monster = BestiaryCache.Monsters[index]

  if not monster then
    return
  end

  self:sendExtendedOpcode(Config.TrackerOpCode, json.encode({
    action = "update",
    data = {
      id = index,
      name = monster.Name,
      outfit = monster.Outfit,
      kills = self:getBestiaryKills(index),
      required = monster.RequiredKills,
      completed = self:isBestiaryCompleted(index)
    }
  }))
end

-- ================= LOGIN / OPCODE =================

local LoginEvent = CreatureEvent("BestiaryTrackerLogin")

function LoginEvent.onLogin(player)
  -- Mesma rede de segurança do bestiary_system.lua: garante que o Cache
  -- está populado mesmo se esse arquivo carregar antes de um /reload
  -- scripts rodar sem disparar o evento "startup" de novo.
  if next(BestiaryCache.Monsters) == nil and RebuildBestiaryCache then
    RebuildBestiaryCache()
  end

  player:registerEvent("BestiaryTrackerExtended")
  player:sendTrackerList()

  return true
end

LoginEvent:type("login")
LoginEvent:register()

local ExtendedEvent = CreatureEvent("BestiaryTrackerExtended")

function ExtendedEvent.onExtendedOpcode(player, opcode, buffer)
  if opcode ~= Config.TrackerOpCode then
    return true
  end

  local status, json_data = pcall(function()
    return json.decode(buffer)
  end)

  if not status then
    return false
  end

  local action = json_data.action
  local data = json_data.data or {}

  if action == "add" then
    local ok, message = player:addMonsterToTracker(tonumber(data.id))

    if not ok and message then
      player:popupFYI(message)
    end
  elseif action == "remove" then
    player:removeMonsterFromTracker(tonumber(data.id))
  elseif action == "refresh" then
    player:sendTrackerList()
  end

  return true
end

ExtendedEvent:type("extendedopcode")
ExtendedEvent:register()