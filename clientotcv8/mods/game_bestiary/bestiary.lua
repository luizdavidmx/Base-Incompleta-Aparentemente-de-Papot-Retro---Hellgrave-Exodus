local OPCODE = 115

local bestiaryButton = nil
local bestiaryWindow = nil

local jsonData = ""

local config = {slots = 3}
local monsters = {}      -- [id] = {id, name, difficulty, required, points, outfit}
local progress = {}      -- [id] = {kills, completed}
local charms = {}        -- [id] = {id, name, desc, cost, effect}
local charmState = {
  unlocked = {},
  slots = {},
  slotTargets = {},      -- [slot] = {{id=monsterId, name=monsterName}, ...} até 2 entradas, só pra charms "proc_damage"
  slotExtraTarget = {},  -- [slot] = true/false, permite escolher 2 alvos nesse slot
  cooldown = 0,
  hasExtraSlot = false,
  extraSlotCost = 300,
  extraTargetCoinsCost = 50,
  extraTargetGoldCost = 500000
}
local charmPoints = 0

local cooldownExpiresAt = 0
local cooldownUpdateEvent = nil

-- Ícone de cada charm (client-side, por nome). Troque os paths pelos
-- arquivos reais quando tiver as imagens - só precisa bater o nome do
-- arquivo, não precisa mexer em mais nada.
local CharmIcons = {
  ["Poison"] = "/images/game/bestiary/charms/poison.png",
  ["Freeze"] = "/images/game/bestiary/charms/freeze.png",
  ["Zap"] = "/images/game/bestiary/charms/zap.png",
  ["Wound"] = "/images/game/bestiary/charms/wound.png",
  ["Divine"] = "/images/game/bestiary/charms/divine.png",
  ["Curse"] = "/images/game/bestiary/charms/curse.png",
  ["Critical"] = "/images/game/bestiary/charms/critical.png",
  ["Dodge"] = "/images/game/bestiary/charms/dodge.png",
  ["Life Leech"] = "/images/game/bestiary/charms/life_leech.png",
  ["Mana Leech"] = "/images/game/bestiary/charms/mana_leech.png",
}

local function getCharmIcon(charmName)
  return CharmIcons[charmName] or "/images/game/bestiary/charms/default.png"
end

function formatCooldownTime(seconds)
  seconds = math.max(0, math.floor(seconds))

  local hours = math.floor(seconds / 3600)
  local minutes = math.floor((seconds % 3600) / 60)
  local secs = seconds % 60

  if hours > 0 then
    return string.format("%dh %02dmin", hours, minutes)
  elseif minutes > 0 then
    return string.format("%dmin %02ds", minutes, secs)
  end

  return secs .. "s"
end

function init()
  connect(g_game, {
    onGameStart = create,
    onGameEnd = destroy
  })

  ProtocolGame.registerExtendedOpcode(OPCODE, onExtendedOpcode)

  if g_game.isOnline() then
    create()
  end
end

function terminate()
  disconnect(g_game, {
    onGameStart = create,
    onGameEnd = destroy
  })

  ProtocolGame.unregisterExtendedOpcode(OPCODE, onExtendedOpcode)

  destroy()
end

function create()
  if not bestiaryButton then
    bestiaryButton = modules.client_topmenu.addLeftButton(
      "bestiaryButton",
      tr("Bestiary"),
      "/images/topbuttons/bestiary",
      toggle
    )

    bestiaryButton:setOn(true)
  end

  if not bestiaryWindow then
    bestiaryWindow = g_ui.displayUI("bestiary")
    bestiaryWindow:hide()

    bestiaryWindow.tabs.creaturesTab.onClick = showCreaturesTab
    bestiaryWindow.tabs.charmsTab.onClick = showCharmsTab

    bestiaryWindow.creaturesPanel.searchInput.onKeyPress = onSearch

    bestiaryWindow.charmsPanel.mySlotsHeader.buyExtraSlotButton.onClick = buyCharmSlot
  end

  showCreaturesTab()
end

function destroy()
  if bestiaryButton then
    bestiaryButton:destroy()
    bestiaryButton = nil
  end

  if bestiaryWindow then
    bestiaryWindow:destroy()
    bestiaryWindow = nil
  end

  if charmPickerWindow then
    charmPickerWindow:destroy()
    charmPickerWindow = nil
  end

  if targetPickerWindow then
    targetPickerWindow:destroy()
    targetPickerWindow = nil
  end

  stopCooldownTicker()

  config = {slots = 3}
  monsters = {}
  progress = {}
  charms = {}
  charmState = {
    unlocked = {},
    slots = {},
    slotTargets = {},
    slotExtraTarget = {},
    cooldown = 0,
    hasExtraSlot = false,
    extraSlotCost = 300,
    extraTargetCoinsCost = 50,
    extraTargetGoldCost = 500000
  }
  charmPoints = 0
  jsonData = ""
end

function onExtendedOpcode(protocol, code, buffer)
  if code ~= OPCODE then
    return
  end

  local char = buffer:sub(1, 1)
  local partialData = false
  local endData = false

  if char == "S" then
    jsonData = ""
    partialData = true
    jsonData = jsonData .. buffer:sub(2)
  elseif char == "P" then
    partialData = true
    jsonData = jsonData .. buffer:sub(2)
  elseif char == "E" then
    partialData = true
    endData = true
    jsonData = jsonData .. buffer:sub(2)
  end

  if partialData and not endData then
    return
  end

  local finalBuffer = endData and jsonData or buffer

  local ok, data = pcall(function()
    return json.decode(finalBuffer)
  end)

  if endData then
    jsonData = ""
  end

  if not ok then
    g_logger.error("[Bestiary] JSON error: " .. tostring(data))
    return
  end

  local action = data.action
  local payload = data.data

  if action == "config" then
    onBestiaryConfig(payload)
  elseif action == "monsters" then
    onBestiaryMonsters(payload)
  elseif action == "progress" then
    onBestiaryProgress(payload)
  elseif action == "update" then
    onBestiaryUpdate(payload)
  elseif action == "charms" then
    onBestiaryCharms(payload)
  elseif action == "charmState" then
    onCharmState(payload)
  elseif action == "points" then
    onCharmPoints(payload)
  elseif action == "open" then
    show()
  elseif action == "close" then
    hide()
  end
end

-- ================= CREATURES =================

function onBestiaryConfig(data)
  config = data or config
end

function onBestiaryMonsters(data)
  monsters = {}

  if not bestiaryWindow then
    return
  end

  bestiaryWindow.creaturesPanel.list:destroyChildren()

  for _, monster in ipairs(data) do
    monsters[monster.id] = monster

    -- pcall: um erro criando o card de UM monstro nunca deve impedir os
    -- outros 149 de serem criados (nem, pior, travar o processamento das
    -- mensagens seguintes do servidor - charms/charmState/etc).
    local ok, err = pcall(createMonsterCard, monster)

    if not ok then
      g_logger.error("[Bestiary] Failed to create card for '" .. tostring(monster.name) .. "': " .. tostring(err))
    end
  end
end

-- Acesso seguro ao módulo do Tracker (pode não estar carregado/habilitado)
function getBestiaryTracker()
  return modules.game_bestiarytracker and modules.game_bestiarytracker.BestiaryTracker
end

function createMonsterCard(monster)
  local widget = g_ui.createWidget("BestiaryMonsterCard", bestiaryWindow.creaturesPanel.list)
  widget:setId(tostring(monster.id))

  if monster.outfit then
    local outfit = monster.outfit
    outfit.shader = "default"
    widget.preview:setOutfit(outfit)
    widget.preview:setCenter(true)
  end

  widget.name:setText(monster.name)
  widget.reward:setText("+" .. monster.points .. " Charm Points")

  -- Guard defensivo: se por qualquer motivo o trackButton não existir
  -- nesse client (cache antigo, módulo do tracker não carregado, etc),
  -- NUNCA deixa isso quebrar a criação do card - um erro aqui já travou
  -- o carregamento de TODOS os monstros (e, por tabela, do resto da
  -- janela) antes.
  if widget.trackButton then
    widget.trackButton.onClick = function()
      local tracker = getBestiaryTracker()

      if not tracker then
        return
      end

      tracker.requestTrack(monster.id, not tracker.isTracking(monster.id))
    end
  end

  refreshMonsterCard(monster.id)
  refreshTrackButton(monster.id)
end

-- Atualiza o texto/tooltip do botão de tracker de UM card (+ = adicionar,
-- - = já tá no tracker, clica pra remover).
function refreshTrackButton(id)
  if not bestiaryWindow then
    return
  end

  local widget = bestiaryWindow.creaturesPanel.list[tostring(id)]

  if not widget or not widget.trackButton then
    return
  end

  local tracker = getBestiaryTracker()
  local tracking = tracker and tracker.isTracking(id)

  if tracking then
    widget.trackButton:setText("-")
    widget.trackButton:setTooltip("Remove from Tracker")
  else
    widget.trackButton:setText("+")
    widget.trackButton:setTooltip("Add to Tracker")
  end
end

-- Chamado pelo game_bestiarytracker (BestiaryTracker.notifyBestiaryWindow)
-- toda vez que a lista trackeada muda, pra atualizar o botão +/- de cada
-- card visível na janela do Bestiary.
function onTrackerChanged()
  if not bestiaryWindow then
    return
  end

  for _, child in ipairs(bestiaryWindow.creaturesPanel.list:getChildren()) do
    local id = tonumber(child:getId())

    if id then
      refreshTrackButton(id)
    end
  end
end

function onBestiaryProgress(data)
  for _, entry in ipairs(data) do
    progress[entry.id] = {kills = entry.kills, completed = entry.completed}
    refreshMonsterCard(entry.id)
  end
end

function onBestiaryUpdate(data)
  progress[data.id] = {kills = data.kills, completed = data.completed}
  refreshMonsterCard(data.id)
end

function refreshMonsterCard(id)
  if not bestiaryWindow then
    return
  end

  local widget = bestiaryWindow.creaturesPanel.list[tostring(id)]
  local monster = monsters[id]

  if not widget or not monster then
    return
  end

  local entry = progress[id] or {kills = 0, completed = false}
  local percent = math.min(100, (entry.kills * 100) / monster.required)

  widget.progressText:setText(entry.kills .. "/" .. monster.required)
  widget.progressFill:setWidth((widget.progressBg:getWidth() * percent) / 100)

  if entry.completed then
    widget.progressFill:setBackgroundColor("#00BC00")
    widget.completedTag:show()
  else
    widget.completedTag:hide()

    if percent >= 60 then
      widget.progressFill:setBackgroundColor("#50A150")
    elseif percent >= 20 then
      widget.progressFill:setBackgroundColor("#A1A100")
    else
      widget.progressFill:setBackgroundColor("#BF0A0A")
    end
  end
end

function onSearch()
  scheduleEvent(function()
    if not bestiaryWindow then
      return
    end

    local text = bestiaryWindow.creaturesPanel.searchInput:getText():lower()
    local children = bestiaryWindow.creaturesPanel.list:getChildren()

    for _, child in ipairs(children) do
      local id = tonumber(child:getId())
      local monster = monsters[id]

      if not monster or text:len() == 0 or monster.name:lower():find(text) then
        child:show()
      else
        child:hide()
      end
    end
  end, 50)
end

-- ================= CHARMS =================

function onBestiaryCharms(data)
  charms = {}

  if not bestiaryWindow then
    return
  end

  bestiaryWindow.charmsPanel.shopList:destroyChildren()

  for _, charm in ipairs(data) do
    charms[charm.id] = charm
    createShopCharmCard(charm)
  end
end

function createShopCharmCard(charm)
  local widget = g_ui.createWidget("ShopCharmCard", bestiaryWindow.charmsPanel.shopList)
  widget:setId(tostring(charm.id))

  widget.name:setText(charm.name)
  widget.icon:setImageSource(getCharmIcon(charm.name))
  widget.desc:setText(charm.desc)
  widget.cost:setText(charm.cost .. " pts")

  widget.buyButton.onClick = function()
    buyCharm(charm.id)
  end

  refreshShopCard(charm.id)
end

function refreshShopCard(charmId)
  if not bestiaryWindow then
    return
  end

  local widget = bestiaryWindow.charmsPanel.shopList[tostring(charmId)]

  if not widget then
    return
  end

  local unlocked = charmState.unlocked and charmState.unlocked[charmId]

  if unlocked then
    widget:setOpacity(0.5)
    widget.buyButton:setText("Owned")
    widget.buyButton:setEnabled(false)
  else
    widget:setOpacity(1.0)
    widget.buyButton:setText("Buy")
    widget.buyButton:setEnabled(charmPoints >= (charms[charmId] and charms[charmId].cost or 0))
  end
end

function refreshAllShopCards()
  for charmId, _ in pairs(charms) do
    refreshShopCard(charmId)
  end
end

function buyCharm(charmId)
  local protocolGame = g_game.getProtocolGame()

  if protocolGame then
    protocolGame:sendExtendedOpcode(OPCODE, json.encode({
      action = "buyCharm",
      data = {charmId = charmId}
    }))
  end
end

function onCharmState(data)
  charmState = {
    unlocked = {},
    slots = data.slots or {},
    slotTargets = data.slotTargets or {},
    slotExtraTarget = data.slotExtraTarget or {},
    cooldown = data.cooldown or 0,
    hasExtraSlot = data.hasExtraSlot or false,
    extraSlotCost = data.extraSlotCost or 300,
    extraTargetCoinsCost = data.extraTargetCoinsCost or 50,
    extraTargetGoldCost = data.extraTargetGoldCost or 500000
  }

  for _, charmId in ipairs(data.unlocked or {}) do
    charmState.unlocked[charmId] = true
  end

  cooldownExpiresAt = os.time() + charmState.cooldown

  refreshAllShopCards()
  refreshCharmSlots()
  refreshExtraSlotButton()

  if charmState.cooldown > 0 then
    startCooldownTicker()
  else
    stopCooldownTicker()
  end
end

function onCharmPoints(value)
  charmPoints = value or 0

  if bestiaryWindow then
    bestiaryWindow.pointsLabel:setText("Charm Points: " .. charmPoints)
  end

  refreshAllShopCards()
  refreshExtraSlotButton()
end

function refreshCharmSlots()
  if not bestiaryWindow then
    return
  end

  local remaining = getCharmCooldownRemaining()
  local availableSlots = config.slots or 3

  for slot = 1, 4 do
    local widget = bestiaryWindow.charmsPanel.slots["slot" .. slot]

    if widget then
      if slot > availableSlots then
        widget:hide()
      else
        widget:show()

        local charmId = charmState.slots[slot] or 0
        local charm = charms[charmId]

        if charm then
          widget.icon:setImageSource(getCharmIcon(charm.name))
          widget.icon:show()
          widget.charmName:setText(charm.name)
          widget.actionButton:setText("Remove")
          widget.actionButton.onClick = function()
            unequipCharm(slot)
          end
        else
          widget.icon:setImageSource("")
          widget.icon:hide()
          widget.charmName:setText("Empty slot")
          widget.actionButton:setText("Equip")
          widget.actionButton.onClick = function()
            openCharmPicker(slot)
          end
        end

        widget.actionButton:setEnabled(remaining <= 0)

        if remaining > 0 then
          widget.cooldown:setText("Cooldown: " .. formatCooldownTime(remaining))
          widget.cooldown:show()
        else
          widget.cooldown:hide()
        end

        -- Alvo selecionado desse charm (só existe pra charms "proc_damage")
        local targets = charmState.slotTargets[slot]

        if charm and charm.effect == "proc_damage" and targets and #targets > 0 then
          local names = {}

          for _, target in ipairs(targets) do
            table.insert(names, target.name)
          end

          widget.targets:setText("-> " .. table.concat(names, ", "))
          widget.targets:show()
        else
          widget.targets:setText("")
          widget.targets:hide()
        end

        -- Botão de comprar o 2º alvo desse slot especificamente (permanente
        -- por slot). Só aparece se tiver um charm "proc_damage" equipado e
        -- esse slot ainda não tiver comprado.
        if charm and charm.effect == "proc_damage" and not charmState.slotExtraTarget[slot] then
          widget.unlockTargetButton:show()
          widget.unlockTargetButton.onClick = function()
            openUnlockTargetMenu(slot)
          end
        else
          widget.unlockTargetButton:hide()
        end
      end
    end
  end
end

-- Botão de comprar o 4º slot de charm (300 pts, na loja)
function refreshExtraSlotButton()
  if not bestiaryWindow then
    return
  end

  local button = bestiaryWindow.charmsPanel.mySlotsHeader.buyExtraSlotButton

  if charmState.hasExtraSlot then
    button:setText("Extra Slot: Owned")
    button:setEnabled(false)
  else
    button:setText("+1 Slot (" .. charmState.extraSlotCost .. " pts)")
    button:setEnabled(charmPoints >= charmState.extraSlotCost)
  end
end

function buyCharmSlot()
  local protocolGame = g_game.getProtocolGame()

  if protocolGame then
    protocolGame:sendExtendedOpcode(OPCODE, json.encode({
      action = "buyCharmSlot"
    }))
  end
end

function getCharmCooldownRemaining()
  local remaining = cooldownExpiresAt - os.time()
  return remaining > 0 and remaining or 0
end

function startCooldownTicker()
  if cooldownUpdateEvent then
    return
  end

  cooldownUpdateEvent = cycleEvent(function()
    refreshCharmSlots()

    if getCharmCooldownRemaining() <= 0 then
      stopCooldownTicker()
    end
  end, 1000)
end

function stopCooldownTicker()
  if cooldownUpdateEvent then
    removeEvent(cooldownUpdateEvent)
    cooldownUpdateEvent = nil
  end
end

local charmPickerWindow = nil
local targetPickerWindow = nil

function ensureCharmPickerWindow()
  if charmPickerWindow then
    return charmPickerWindow
  end

  charmPickerWindow = g_ui.createWidget("CharmPickerWindow", rootWidget)
  charmPickerWindow:hide()

  charmPickerWindow.closeButton.onClick = function()
    charmPickerWindow:hide()
  end

  charmPickerWindow.searchInput.onKeyPress = function()
    filterPickerList(charmPickerWindow, nil)
  end

  return charmPickerWindow
end

function ensureTargetPickerWindow()
  if targetPickerWindow then
    return targetPickerWindow
  end

  targetPickerWindow = g_ui.createWidget("TargetPickerWindow", rootWidget)
  targetPickerWindow:hide()

  targetPickerWindow.closeButton.onClick = function()
    targetPickerWindow:hide()
  end

  targetPickerWindow.searchInput.onKeyPress = function()
    filterPickerList(targetPickerWindow, monsters)
  end

  return targetPickerWindow
end

-- Filtro genérico de busca por texto pras duas janelas. monsterLookup nil
-- = filtra pelo texto de dentro do próprio card (charms); passando
-- "monsters" (client cache) filtra pelo nome do monstro casado com o id
-- do card (targets).
function filterPickerList(window, monsterLookup)
  scheduleEvent(function()
    if not window then
      return
    end

    local text = window.searchInput:getText():lower()

    for _, child in ipairs(window.list:getChildren()) do
      local name

      if monsterLookup then
        local id = tonumber(child:getId())
        name = monsterLookup[id] and monsterLookup[id].name
      else
        name = child.name and child.name:getText()
      end

      if not name or text:len() == 0 or name:lower():find(text) then
        child:show()
      else
        child:hide()
      end
    end
  end, 50)
end

function openCharmPicker(slot)
  if getCharmCooldownRemaining() > 0 then
    return
  end

  local window = ensureCharmPickerWindow()
  window.list:destroyChildren()
  window.searchInput:setText("")

  local hasOptions = false

  for charmId, owned in pairs(charmState.unlocked) do
    if owned then
      local alreadyEquipped = false

      for _, equippedId in ipairs(charmState.slots) do
        if equippedId == charmId then
          alreadyEquipped = true
          break
        end
      end

      if not alreadyEquipped and charms[charmId] then
        hasOptions = true

        local widget = g_ui.createWidget("CharmPickerCard", window.list)
        widget.icon:setImageSource(getCharmIcon(charms[charmId].name))
        widget.name:setText(charms[charmId].name)

        widget.onClick = function()
          window:hide()

          -- Charms "proc_damage" (Poison/Freeze/Zap/Wound/Divine/Curse e o
          -- Dodge, que o server também manda como "proc_damage") só funcionam
          -- no(s) monstro(s) selecionado(s) - precisa escolher antes de
          -- equipar. Os outros (Critical/Life Leech/Mana Leech) continuam
          -- globais, equipam direto.
          if charms[charmId].effect == "proc_damage" then
            openTargetPicker(slot, charmId)
          else
            equipCharm(slot, charmId)
          end
        end
      end
    end
  end

  if not hasOptions then
    local label = g_ui.createWidget("Label", window.list)
    label:setText("No available charms.")
  end

  window:show()
  window:raise()
  window:focus()
end

-- Monstros já completados no bestiary (elegíveis pra serem alvo de um charm
-- de proc elemental), ordenados por nome. excludeId opcional tira um da
-- lista (usado no 2º alvo, pra não deixar escolher o mesmo duas vezes).
function getCompletedMonsterList(excludeId)
  local list = {}

  for id, monster in pairs(monsters) do
    local entry = progress[id]

    if entry and entry.completed and id ~= excludeId then
      table.insert(list, {id = id, name = monster.name})
    end
  end

  table.sort(list, function(a, b) return a.name < b.name end)

  return list
end

-- Abre o seletor de alvo. firstTargetId/targetIndex controlam se é o 1º
-- alvo (passo único, ou passo 1 de 2 se o slot tiver o desbloqueio) ou o
-- 2º alvo (passo opcional, com botão de "terminar com só esse").
-- Abre o seletor de alvo (sempre 1 monstro só - o 2º alvo opcional foi
-- removido do client por enquanto).
-- Abre o seletor de alvo. firstTargetId/targetIndex controlam se é o 1º
-- alvo (passo único, ou passo 1 de 2 se o slot tiver o desbloqueio) ou o
-- 2º alvo (passo opcional, com botão de "terminar com só esse").
-- Aviso quando o player tenta equipar um charm que precisa de alvo mas ainda
-- não terminou nenhum bestiary. Janela de verdade (displayInfoBox) em vez de
-- só a mensagem pequena no rodapé, que passava despercebida.
function showNoCompletedCreaturesWarning()
  local title = tr("No Completed Creatures")
  local text = "You don't have any completed Bestiary entries yet.\n\n" ..
               "This charm must be linked to a creature you have already finished in the Bestiary.\n" ..
               "Complete a creature's Bestiary entry first, then try again."

  local ok = pcall(function()
    displayInfoBox(title, text)
  end)

  if not ok then
    ok = pcall(function()
      modules.game_textmessage.displayStatusMessage("You need to complete at least one creature's bestiary entry before equipping this charm.")
    end)
  end

  if not ok then
    g_logger.warning("[Bestiary] Tried to equip a targeted charm with no completed bestiary entries.")
  end
end

function openTargetPicker(slot, charmId, firstTargetId, targetIndex)
  targetIndex = targetIndex or 1

  local completedList = getCompletedMonsterList(firstTargetId)

  if #completedList == 0 then
    -- 2º alvo (opcional) sem mais nenhum bicho disponível: equipa só com o 1º
    -- em vez de travar - antes o charm simplesmente não era equipado.
    if targetIndex == 2 and firstTargetId then
      equipCharm(slot, charmId, {firstTargetId})
      return
    end

    showNoCompletedCreaturesWarning()
    return
  end

  local window = ensureTargetPickerWindow()
  window.list:destroyChildren()
  window.searchInput:setText("")

  if targetIndex == 2 then
    window:setText(tr("Select 2nd Target Creature"))
    window.infoLabel:setText("Optional - pick a 2nd creature for this charm, or finish with just the first one.")
    window.skipButton:show()
    window.skipButton.onClick = function()
      window:hide()
      equipCharm(slot, charmId, {firstTargetId})
    end
  else
    window:setText(tr("Select Target Creature"))
    window.infoLabel:setText("Only creatures already completed in the Bestiary can be selected.")
    window.skipButton:hide()
  end

  for _, entry in ipairs(completedList) do
    local widget = g_ui.createWidget("TargetPickerCard", window.list)
    widget:setId(tostring(entry.id))

    local monster = monsters[entry.id]

    if monster and monster.outfit then
      local outfit = monster.outfit
      outfit.shader = "default"
      widget.preview:setOutfit(outfit)
      widget.preview:setCenter(true)
    end

    widget.name:setText(entry.name)

    widget.onClick = function()
      window:hide()

      if targetIndex == 1 and charmState.slotExtraTarget[slot] then
        openTargetPicker(slot, charmId, entry.id, 2)
      elseif firstTargetId then
        equipCharm(slot, charmId, {firstTargetId, entry.id})
      else
        equipCharm(slot, charmId, {entry.id})
      end
    end
  end

  window:show()
  window:raise()
  window:focus()
end

-- Menu de pagamento pra desbloquear o 2º alvo desse slot (permanente, não
-- depende de qual charm tá equipado nele). Só 2 opções, PopupMenu simples
-- já basta aqui.
function openUnlockTargetMenu(slot)
  local menu = g_ui.createWidget("PopupMenu")
  menu:setGameMenu(true)

  menu:addOption("Pay " .. charmState.extraTargetCoinsCost .. " My Project Coins", function()
    buySlotExtraTarget(slot, true)
  end)

  menu:addOption("Pay " .. charmState.extraTargetGoldCost .. " gold", function()
    buySlotExtraTarget(slot, false)
  end)

  menu:display(g_window.getMousePosition())
end

function buySlotExtraTarget(slot, useCoins)
  local protocolGame = g_game.getProtocolGame()

  if protocolGame then
    protocolGame:sendExtendedOpcode(OPCODE, json.encode({
      action = "buySlotExtraTarget",
      data = {slot = slot, useCoins = useCoins}
    }))
  end
end

-- targets: nil pra charms globais (Critical/Life Leech/Mana Leech).
-- Pra charms "proc_damage", uma lista com 1 ou 2 ids de monstro escolhidos
-- em openTargetPicker/onTargetPicked.
function equipCharm(slot, charmId, targets)
  local protocolGame = g_game.getProtocolGame()

  if protocolGame then
    protocolGame:sendExtendedOpcode(OPCODE, json.encode({
      action = "equipCharm",
      data = {slot = slot, charmId = charmId, targets = targets}
    }))
  end
end

function unequipCharm(slot)
  local protocolGame = g_game.getProtocolGame()

  if protocolGame then
    protocolGame:sendExtendedOpcode(OPCODE, json.encode({
      action = "unequipCharm",
      data = {slot = slot}
    }))
  end
end

-- ================= TABS / WINDOW =================

function showCreaturesTab()
  if not bestiaryWindow then
    return
  end

  bestiaryWindow.creaturesPanel:show()
  bestiaryWindow.charmsPanel:hide()
  bestiaryWindow.tabs.creaturesTab:setOn(true)
  bestiaryWindow.tabs.charmsTab:setOn(false)
end

function showCharmsTab()
  if not bestiaryWindow then
    return
  end

  bestiaryWindow.creaturesPanel:hide()
  bestiaryWindow.charmsPanel:show()
  bestiaryWindow.tabs.creaturesTab:setOn(false)
  bestiaryWindow.tabs.charmsTab:setOn(true)

  -- refreshCharmSlots/etc só rodam quando o SERVER manda dado novo (login,
  -- comprar, equipar) - nunca só por trocar de aba. Se essa 1ª chamada
  -- aconteceu com o painel ainda escondido (bem provável, já que o login
  -- entra direto na aba Creatures), os widgets internos ficam configurados
  -- certos só que dentro de um painel que ainda "não existia" pra
  -- isVisible() - reprocessa aqui de novo, com o painel já visível, pra
  -- garantir que o estado bate com o que tá realmente na tela.
  refreshAllShopCards()
  refreshCharmSlots()
  refreshExtraSlotButton()
end

function toggle()
  if not bestiaryWindow then
    return
  end

  if bestiaryWindow:isVisible() then
    hide()
  else
    show()
  end
end

function show()
  if not bestiaryWindow then
    return
  end

  bestiaryWindow:show()
  bestiaryWindow:raise()
  bestiaryWindow:focus()
end

function hide()
  if not bestiaryWindow then
    return
  end

  bestiaryWindow:hide()
end