local CODE = 119

local window = nil

local state = {
  item         = nil,
  hasItem      = false,
  playerGold   = 0,
  playerStones = {},
  isRunning    = false,
  mode         = "rarity"   -- "rarity", "attributes" ou "reroll"
}

local RarityConfig = {
  [0] = {
    label             = "None -> Rare",
    goldCostPerTry    = 5000,
    stoneAmountPerTry = 1,
    stoneClientId     = 23774,
    chancePerTry      = 10,
    maxTries          = 10,
    resultRarity      = 2
  },
  [2] = {
    label             = "Rare -> Epic",
    goldCostPerTry    = 10000,
    stoneAmountPerTry = 1,
    stoneClientId     = 23774,
    chancePerTry      = 2,
    maxTries          = 50,
    resultRarity      = 3
  },
  [3] = {
    label             = "Epic -> Legendary",
    goldCostPerTry    = 30000,
    stoneAmountPerTry = 1,
    stoneClientId     = 23774,
    chancePerTry      = 1,
    maxTries          = 100,
    resultRarity      = 4
  },
  [4] = {
    label             = "Legendary -> Divine",
    goldCostPerTry    = 60000,
    stoneAmountPerTry = 1,
    stoneClientId     = 23774,
    chancePerTry      = 1,
    maxTries          = 150,
    resultRarity      = 5
  }
}

local AttrUpgradeCost = {
  [2] = RarityConfig[0],  -- Rare:      5k
  [3] = RarityConfig[2],  -- Epic:      10k
  [4] = RarityConfig[3],  -- Legendary: 30k
  [5] = RarityConfig[4],  -- Divine:    60k
}

-- ── Custos do Reroll e Trocar Ordem (só gold, por raridade) ────────────────
local RerollCost = {
  [2] = 50000,
  [3] = 100000,
  [4] = 200000,
  [5] = 500000,
}
local SwapOrderCost = {
  [2] = 10000,
  [3] = 50000,
  [4] = 100000,
  [5] = 200000,
}

-- ── Custo do slot extra (gema) por raridade ────────────────────────────────
local ExtraSlotCost = {
  [2] = 50000,
  [3] = 100000,
  [4] = 200000,
  [5] = 500000,
}
local REMOVE_GEM_COST = 50000
local TRANSFER_COST   = 4300000

-- Crystal Coin: so exibicao informativa no botao de Trocar Ordem (o custo
-- real de ambos é cobrado em gold puro). 1 Crystal Coin = 10k gold.
local CRYSTAL_COIN_ITEM_ID    = 3043
local CRYSTAL_COIN_GOLD_VALUE = 10000
local GOLD_COIN_ITEM_ID       = 3031

-- Mapa de id de atributo → nome legível (baseado em ItemTooltipAttributes_t)
local AttrNames = {
  [1]  = "Attack", -- TOOLTIP_ATTRIBUTE_ATTACK, confirmado pelo "Attr #1" no jogo
  [26] = "Crit Chance",
  [27] = "Crit Damage",
  [28] = "Mana Leech Chance",
  [29] = "Mana Leech Amount",
  [30] = "Life Leech Chance",
  [31] = "Life Leech Amount",
  [32] = "Bonus Coins",
  [33] = "Experience",
  [34] = "Increments",
  [35] = "Extra Defense",
  [36] = "Fire Attack",
  [37] = "Energy Attack",
  [38] = "Ice Attack",
  [39] = "Death Attack",
  [40] = "Earth Attack",
  [41] = "Holy Attack",
}

-- Mapa de CombatType → nome da resistência (valores reais do enums.h)
local ResistanceNames = {
  [1]    = "Physical",    -- 1 << 0
  [2]    = "Energy",      -- 1 << 1
  [4]    = "Earth",       -- 1 << 2
  [8]    = "Fire",        -- 1 << 3
  [16]   = "Undefined",   -- 1 << 4
  [32]   = "Lifedrain",   -- 1 << 5
  [64]   = "Manadrain",   -- 1 << 6
  [128]  = "Healing",     -- 1 << 7
  [256]  = "Drown",       -- 1 << 8
  [512]  = "Ice",         -- 1 << 9
  [1024] = "Holy",        -- 1 << 10
  [2048] = "Death",       -- 1 << 11
}

-- Mapa de skills_t → nome da skill
local SkillNames = {
  [0] = "Fist",
  [1] = "Club",
  [2] = "Sword",
  [3] = "Axe",
  [4] = "Distance",
  [5] = "Shield",
  [6] = "Fishing",
  [7] = "Magic Level",
  [8] = "Level",
}

-- ── Icones dos atributos (mesmo esquema usado no Rarity Market) ────────────
local ICONS_PER_ROW = 8
local ICON_SIZE = 19

local function getIconClip(iconId)
  if not iconId then return "0 0 " .. ICON_SIZE .. " " .. ICON_SIZE end
  local col = (iconId - 1) % ICONS_PER_ROW
  local row = math.floor((iconId - 1) / ICONS_PER_ROW)
  return (col * ICON_SIZE) .. " " .. (row * ICON_SIZE) .. " " .. ICON_SIZE .. " " .. ICON_SIZE
end

local AttrIconById = {
  [1] = 1, -- TOOLTIP_ATTRIBUTE_ATTACK
  [26] = 12, [27] = 12, [28] = 45, [29] = 45, [30] = 13, [31] = 13,
  [32] = 15, [33] = 49, [35] = 6, [36] = 32, [37] = 31, [38] = 33,
  [39] = 35, [40] = 34, [41] = 36,
  -- [13] = ??, -- Magic Level / TOOLTIP_ATTRIBUTE_STATS (sem icone definido ainda)
}

-- Dano Elemental agora e % (nao valor fixo) - usado so pra formatar o texto
-- com "%" no final em vez de "+N / +N".
local ELEMENTAL_ATTACK_IDS = {
  [36] = true, [37] = true, [38] = true, [39] = true, [40] = true, [41] = true,
}

local ResistanceBitToTooltipIndex = {
  [1] = 0, [2] = 1, [4] = 2, [8] = 3, [16] = 4, [32] = 5, [64] = 6,
  [128] = 7, [256] = 8, [512] = 9, [1024] = 10, [2048] = 11,
}
local ResistanceIconByIndex = {
  [0] = 30, [1] = 31, [2] = 34, [3] = 32, [5] = 37, [6] = 40,
  [8] = 61, [9] = 33, [10] = 36, [11] = 35,
}

local SkillIconByIndex = {
  [0] = 60, [1] = 30, [2] = 18, [3] = 19, [4] = 22, [5] = 25, [6] = 23,
}

local function attrName(id, attrType)
  if id == 12 and attrType then
    local resistName = ResistanceNames[attrType] or ("Type " .. tostring(attrType))
    return resistName .. " Resistance"
  end
  if id == 13 then
    -- TOOLTIP_ATTRIBUTE_STATS: unico stat de raridade que usamos e Magic Level
    return "Magic Level"
  end
  if id == 14 and attrType then
    local skillName = SkillNames[attrType] or ("Skill " .. tostring(attrType))
    return skillName .. " Skill"
  end
  return AttrNames[id] or ("Attr #" .. tostring(id))
end

local function getAttrIcon(id, attrType)
  if id == 12 then
    local idx = attrType and ResistanceBitToTooltipIndex[attrType]
    return idx and ResistanceIconByIndex[idx] or nil
  elseif id == 14 then
    return attrType and SkillIconByIndex[attrType] or nil
  end
  return AttrIconById[id]
end

local RarityColors = {
  [0] = "#aaaaaa",
  [2] = "#5599ff",
  [3] = "#cc66ff",
  [4] = "#ffd700",
  [5] = "#00ffff" -- Divine
}

local RaritySlotImages = {
  [2] = "/images/ui/rarity_blue_frame",
  [3] = "/images/ui/rarity_purple_frame",
  [4] = "/images/ui/rarity_gold_frame",
  [5] = "/images/ui/rarity_divine_frame" -- precisa existir esse asset
}

local DEFAULT_SLOT_IMAGE = "/images/ui/item-blessed"

-- =====================================================
-- HELPERS
-- =====================================================
local function rw(id)
  if not window then return nil end
  return window:recursiveGetChildById(id)
end

local function sendPacket(action, data)
  local proto = g_game.getProtocolGame()
  if proto then
    proto:sendExtendedOpcode(CODE, json.encode({ action = action, data = data or {} }))
  end
end

local function destroyWindow()
  if window then window:destroy() window = nil end
  state.isRunning = false
end

local function getTries()
  local edit = rw("triesEdit")
  if not edit then return 1 end
  local v = tonumber(edit:getText()) or 1
  if v < 1 then v = 1 end

  if state.item then
    local rarity = tonumber(state.item.rarity) or 0
    local cfg = RarityConfig[rarity]
    local maxT = cfg and cfg.maxTries or 100
    if v > maxT then v = maxT end
  end

  return v
end

local function setTriesEdit(v)
  local edit = rw("triesEdit")
  if edit then edit:setText(tostring(v)) end
end

local function applyRarityBorder(rarity)
  local slot = rw("mainSlot")
  if not slot then return end
  slot:setImageSource(RaritySlotImages[tonumber(rarity) or 0] or DEFAULT_SLOT_IMAGE)
end

local function clearRarityBorder()
  local slot = rw("mainSlot")
  if slot then slot:setImageSource(DEFAULT_SLOT_IMAGE) end
end

local function calcForTries(cfg, tries)
  local t = math.min(tries, cfg.maxTries)
  return {
    totalGold   = cfg.goldCostPerTry    * t,
    totalStones = cfg.stoneAmountPerTry * t,
    totalChance = math.min(cfg.chancePerTry * t, 100)
  }
end

-- Materiais necessarios no modo Raridade/Atributos: craft gem + gold (igual
-- de sempre).
local function showMaterialItems(cfg, tries)
  local stoneItem = rw("stoneItem")
  local goldItem  = rw("goldItem")
  if cfg and tries then
    local calc = calcForTries(cfg, tries)
    if stoneItem then stoneItem:setItemId(cfg.stoneClientId) stoneItem:setItemCount(calc.totalStones) stoneItem:setVisible(true) end
    if goldItem  then goldItem:setItemId(GOLD_COIN_ITEM_ID) goldItem:setItemCount(calc.totalGold) goldItem:setVisible(true) end
  else
    if stoneItem then stoneItem:setVisible(false) stoneItem:setItemId(0) end
    if goldItem  then goldItem:setVisible(false)  goldItem:setItemId(0) end
  end
end

-- Materiais necessarios no modo Reroll: reaproveita os MESMOS dois slots,
-- mas agora ambos mostram gold coin - esquerda = custo de Trocar Ordem,
-- direita = custo de Rerolar (o card de cada botao nao precisa mostrar
-- gold de novo, ja esta aqui em cima).
local function showRerollMaterials(swapCost, rerollCost, playerGold)
  local stoneItem  = rw("stoneItem")
  local stoneLabel = rw("stoneLabel")
  local goldItem   = rw("goldItem")
  local goldLabel  = rw("goldLabel")

  if swapCost then
    if stoneItem then stoneItem:setItemId(GOLD_COIN_ITEM_ID) stoneItem:setItemCount(math.min(swapCost, 65535)) stoneItem:setVisible(true) end
    if stoneLabel then
      stoneLabel:setText(comma_value(playerGold or 0) .. "/" .. comma_value(swapCost))
      stoneLabel:setColor((playerGold or 0) >= swapCost and "#55ff88" or "#ff5555")
    end
  else
    if stoneItem then stoneItem:setVisible(false) stoneItem:setItemId(0) end
    if stoneLabel then stoneLabel:setText("") end
  end

  if rerollCost then
    if goldItem then goldItem:setItemId(GOLD_COIN_ITEM_ID) goldItem:setItemCount(math.min(rerollCost, 65535)) goldItem:setVisible(true) end
    if goldLabel then
      goldLabel:setText(comma_value(playerGold or 0) .. "/" .. comma_value(rerollCost))
      goldLabel:setColor((playerGold or 0) >= rerollCost and "#55ff88" or "#ff5555")
    end
  else
    if goldItem then goldItem:setVisible(false) goldItem:setItemId(0) end
    if goldLabel then goldLabel:setText("") end
  end
end

-- Crystal Coin pequeno, mostrado nos dois cards da aba Reroll (informativo -
-- o custo real é cobrado em gold puro).
local function updateCrystalDisplay(prefix, goldCost, playerGold)
  local crystalItem  = rw(prefix .. "CrystalItem")
  local crystalLabel = rw(prefix .. "CostLabel")

  if not goldCost then
    if crystalItem  then crystalItem:setVisible(false) end
    if crystalLabel then crystalLabel:setText("") end
    return
  end

  local crystalCount = math.max(1, math.ceil(goldCost / CRYSTAL_COIN_GOLD_VALUE))
  local hasGold = (playerGold or 0) >= goldCost

  if crystalItem then
    crystalItem:setItemId(CRYSTAL_COIN_ITEM_ID)
    crystalItem:setItemCount(crystalCount)
    crystalItem:setVisible(true)
  end
  if crystalLabel then
    crystalLabel:setText(crystalCount .. "x")
    crystalLabel:setColor(hasGold and "#88ccff" or "#ff8888")
  end
end

-- =====================================================
-- SLOT EXTRA / GEMA
-- =====================================================
local function updateGemSlotUI()
  local statusLbl     = rw("gemSlotStatusLabel")
  local gemItemW      = rw("gemSlotItem")
  local buySlotBtn    = rw("buySlotButton")
  local removeGemBtn  = rw("removeGemButton")

  local GEM_LABEL_WIDTH_NARROW = 145
  local GEM_LABEL_WIDTH_WIDE   = 270

  if not state.hasItem or not state.item then
    if statusLbl    then statusLbl:setText("") statusLbl:setWidth(GEM_LABEL_WIDTH_NARROW) end
    if gemItemW     then gemItemW:setItemId(0) end
    if buySlotBtn   then buySlotBtn:setVisible(false) end
    if removeGemBtn then removeGemBtn:setVisible(false) end
    return
  end

  local rarity      = tonumber(state.item.rarity) or 0
  local hasSlot     = state.item.hasExtraSlot
  local gemText     = state.item.gemAttrText
  local gemClientId = state.item.gemClientId

  if rarity == 0 then
    -- item sem raridade nenhuma ainda - o slot extra so faz sentido depois
    -- que o item ja tiver raridade (ExtraSlotCost nao tem entrada pra
    -- raridade 0 de proposito), entao nem mostra o botao aqui. Sem botao
    -- do lado, usa a largura toda.
    if statusLbl then
      statusLbl:setWidth(GEM_LABEL_WIDTH_WIDE)
      statusLbl:setText("Slot extra: item precisa ter raridade primeiro")
      statusLbl:setColor("#888888")
    end
    if gemItemW then gemItemW:setItemId(0) end
    if buySlotBtn then buySlotBtn:setVisible(false) end
    if removeGemBtn then removeGemBtn:setVisible(false) end
  elseif not hasSlot then
    if statusLbl then
      statusLbl:setWidth(GEM_LABEL_WIDTH_NARROW)
      statusLbl:setText("Slot extra: nao comprado")
      statusLbl:setColor("#888888")
    end
    if gemItemW then gemItemW:setItemId(0) end
    if buySlotBtn then
      buySlotBtn:setVisible(true)
      buySlotBtn:setEnabled(not state.isRunning)
    end
    if removeGemBtn then removeGemBtn:setVisible(false) end
  elseif gemText and gemText ~= "" then
    if statusLbl then
      statusLbl:setWidth(GEM_LABEL_WIDTH_NARROW)
      statusLbl:setText(gemText)
      statusLbl:setColor("#55ff88")
    end
    if gemItemW then
      if gemClientId then
        gemItemW:setItemId(gemClientId)
        gemItemW:setItemCount(1)
      else
        gemItemW:setItemId(0)
      end
    end
    if buySlotBtn then buySlotBtn:setVisible(false) end
    if removeGemBtn then
      removeGemBtn:setVisible(true)
      removeGemBtn:setEnabled(not state.isRunning)
    end
  else
    -- comprado, vazio: nenhum botao aparece do lado direito, entao o
    -- texto pode usar a largura toda do painel sem ficar cortado.
    if statusLbl then
      statusLbl:setWidth(GEM_LABEL_WIDTH_WIDE)
      statusLbl:setText("Slot extra: vazio (use uma gema no item desejado para aplicar o atributo)")
      statusLbl:setColor("#ffee55")
    end
    if gemItemW then gemItemW:setItemId(0) end
    if buySlotBtn then buySlotBtn:setVisible(false) end
    if removeGemBtn then removeGemBtn:setVisible(false) end
  end
end

-- ── Confirmação antes de comprar o slot extra ──────────────────────────────
local function hideBuySlotConfirm()
  local popup = rw("buySlotConfirmPopup")
  if popup then popup:setVisible(false) end
end

local function showBuySlotConfirm()
  if not state.item then return end
  local rarity = tonumber(state.item.rarity) or 0
  local cost = ExtraSlotCost[rarity]
  if not cost then
    displayErrorBox("Forge", "Este item precisa ter raridade antes de poder comprar o slot extra.")
    return
  end
  local text = rw("buySlotConfirmText")
  if text then
    text:setText(string.format("Voce quer mesmo comprar um slot extra por %s gold coins?", comma_value(cost)))
  end
  local popup = rw("buySlotConfirmPopup")
  if popup then popup:setVisible(true) popup:raise() end
end

-- =====================================================
-- SELETOR DE MODO
-- =====================================================
local function setMode(newMode)
  state.mode = newMode

  local rarityBtn = rw("modeRarityBtn")
  local attrBtn   = rw("modeAttrBtn")
  local rerollBtn = rw("modeRerollBtn")
  if rarityBtn then rarityBtn:setEnabled(newMode ~= "rarity") end
  if attrBtn   then attrBtn:setEnabled(newMode ~= "attributes") end
  if rerollBtn then rerollBtn:setEnabled(newMode ~= "reroll") end

  local materialsTitleW = rw("materialsTitle")
  local stoneCaptionW   = rw("stoneCaptionLabel")
  local goldCaptionW    = rw("goldCaptionLabel")
  if newMode == "reroll" then
    if materialsTitleW then materialsTitleW:setText("Custo (gold)") end
    if stoneCaptionW    then stoneCaptionW:setText("Trocar") end
    if goldCaptionW      then goldCaptionW:setText("Rerolar") end
  else
    if materialsTitleW then materialsTitleW:setText("Materiais necessarios") end
    if stoneCaptionW    then stoneCaptionW:setText("") end
    if goldCaptionW      then goldCaptionW:setText("") end
  end

  -- chance/tentativas/Forge! só existem nas abas de raridade e atributos
  local isChanceBasedMode = (newMode == "rarity" or newMode == "attributes")
  local chanceLabel = rw("chanceLabel")
  local triesLabel  = rw("triesLabel")
  local triesEdit   = rw("triesEdit")
  local craftBtnW   = rw("craftButton")
  if chanceLabel then chanceLabel:setVisible(isChanceBasedMode) end
  if triesLabel  then triesLabel:setVisible(isChanceBasedMode) end
  if triesEdit   then triesEdit:setVisible(isChanceBasedMode) end
  if craftBtnW   then craftBtnW:setVisible(isChanceBasedMode) end

  -- reroll/trocar ordem só existem na aba Reroll
  local swapCard   = rw("swapCard")
  local rerollCard = rw("rerollCard")
  if swapCard   then swapCard:setVisible(newMode == "reroll") end
  if rerollCard then rerollCard:setVisible(newMode == "reroll") end
end

-- =====================================================
-- ATUALIZA LABELS DE ATRIBUTOS (com icone, igual ao Rarity Market)
-- =====================================================
-- highlightLast: quando true (aba Reroll), destaca em amarelo + tooltip o
-- ultimo atributo (unico que pode ser rerolado agora).
local function updateAttrLabels(highlightLast)
  local attrCount = (state.item and state.item.attrs and #state.item.attrs) or 0

  for i = 0, 4 do
    local lbl    = rw("attr" .. i .. "Label")
    local icon   = rw("attr" .. i .. "Icon")
    local maxLbl = rw("attr" .. i .. "MaxLabel")
    if lbl    then lbl:setText("") lbl:setColor("#aaaaaa") lbl:setTooltip("") end
    if icon   then icon:setVisible(false) end
    if maxLbl then maxLbl:setText("") end
  end

  if attrCount == 0 then
    local lbl = rw("attr0Label")
    if lbl then
      lbl:setText("Este item nao possui atributos de raridade.")
      lbl:setColor("#888888")
    end
    return
  end

  local attrs = state.item.attrs
  for i, a in ipairs(attrs) do
    local idx = i - 1
    if idx > 4 then break end -- mostra até 5 atributos (maximo em qualquer item)
    local lbl    = rw("attr" .. idx .. "Label")
    local icon   = rw("attr" .. idx .. "Icon")
    local maxLbl = rw("attr" .. idx .. "MaxLabel")
    local firstType = (a.types and a.types[1]) or nil

    if icon then
      local iconId = getAttrIcon(a.id, firstType)
      if iconId then
        icon:setImageClip(getIconClip(iconId))
        icon:setVisible(true)
      else
        icon:setVisible(false)
      end
    end

    if lbl then
      local atMax = (a.value >= a.maxValue)
      local suffix = ELEMENTAL_ATTACK_IDS[a.id] and "%%" or ""
      local txt = string.format("%s: +%d" .. suffix .. " / +%d" .. suffix, attrName(a.id, firstType), a.value, a.maxValue)
      local isLast = highlightLast and (idx == attrCount - 1)
      lbl:setColor(isLast and "#ffee55" or "#55ff88")
      lbl:setText(txt)
      if isLast then
        lbl:setTooltip("Somente este atributo (o ultimo da lista) pode ser rerolado agora.")
      else
        lbl:setTooltip("")
      end
      if maxLbl then
        maxLbl:setText(atMax and "(MAX)" or "")
      end
    end
  end
end

-- =====================================================
-- UPDATE UI PRINCIPAL
-- =====================================================
local function resetSlots()
  local w
  w = rw("mainItem")         if w then w:setItemId(0) end
  clearRarityBorder()
  showMaterialItems(nil, nil)
  updateCrystalDisplay("swap", nil, 0)
  updateCrystalDisplay("reroll", nil, 0)
  w = rw("stoneLabel")       if w then w:setText("") end
  w = rw("goldLabel")        if w then w:setText("") end
  w = rw("upgradeInfoLabel") if w then w:setText("Coloque um item no slot para comecar.") w:setColor("#aaaaaa") end
  w = rw("chanceLabel")      if w then w:setText("Chance: -") w:setColor("#aaaaaa") end
  w = rw("resultLabel")      if w then w:setText("") end
  w = rw("craftButton")      if w then w:setEnabled(false) end
  w = rw("rerollButton")     if w then w:setEnabled(false) end
  w = rw("swapOrderButton")  if w then w:setEnabled(false) end
  w = rw("removeItemButton") if w then w:setVisible(false) end
  updateAttrLabels(false)
  updateGemSlotUI()
  setTriesEdit(1)
  state.isRunning = false
end

local function updateUI()
  if not window then return end

  local w = rw("resultLabel")
  if w then w:setText("") end

  if not state.hasItem or not state.item then
    resetSlots()
    return
  end

  local rarity = tonumber(state.item.rarity) or 0
  local cfg    = RarityConfig[rarity]
  local tries  = getTries()

  -- item no slot
  w = rw("mainItem")
  if w then w:setItemId(state.item.clientId or state.item.id) w:setItemCount(1) w:setVisible(true) end
  applyRarityBorder(rarity)

  w = rw("removeItemButton")
  if w then w:setVisible(true) end

  -- atributos ficam visiveis nas 3 abas (assim nao fica vazio na de raridade)
  updateAttrLabels(state.mode == "reroll")
  updateGemSlotUI()

  -- ── MODO RARIDADE ──────────────────────────────
  if state.mode == "rarity" then
    if not cfg then
      w = rw("upgradeInfoLabel") if w then w:setText("Raridade maxima atingida (Divine).") w:setColor("#ff6666") end
      showMaterialItems(nil, nil)
      w = rw("stoneLabel")  if w then w:setText("") end
      w = rw("goldLabel")   if w then w:setText("") end
      w = rw("chanceLabel") if w then w:setText("Chance: -") end
      w = rw("craftButton") if w then w:setEnabled(false) end
      return
    end

    local calc = calcForTries(cfg, tries)

    w = rw("upgradeInfoLabel")
    if w then w:setText(cfg.label) w:setColor(RarityColors[rarity] or "#ffffff") end

    showMaterialItems(cfg, tries)

    local playerStones = tonumber((state.playerStones or {})[tostring(rarity)]) or 0
    local playerGold   = state.playerGold or 0
    local hasStones    = playerStones >= calc.totalStones
    local hasGold      = playerGold   >= calc.totalGold

    w = rw("stoneLabel")
    if w then w:setText(string.format("%d/%d", playerStones, calc.totalStones)) w:setColor(hasStones and "#55ff88" or "#ff5555") end

    w = rw("goldLabel")
    if w then w:setText(string.format("%d/%d", playerGold, calc.totalGold)) w:setColor(hasGold and "#55ff88" or "#ff5555") end

    w = rw("chanceLabel")
    if w then w:setText(string.format("Chance: %d%% (%dx)", calc.totalChance, tries)) w:setColor("#ff8855") end

    w = rw("craftButton")
    if w then w:setEnabled(hasStones and hasGold and not state.isRunning) end

  -- ── MODO ATRIBUTOS (upgrade por chance, sem reroll/trocar ordem aqui) ───
  elseif state.mode == "attributes" then
    local attrs = state.item.attrs or {}

    if #attrs == 0 then
      w = rw("upgradeInfoLabel") if w then w:setText("Item sem atributos de raridade.") w:setColor("#ff6666") end
      showMaterialItems(nil, nil)
      w = rw("stoneLabel")  if w then w:setText("") end
      w = rw("goldLabel")   if w then w:setText("") end
      w = rw("chanceLabel") if w then w:setText("Chance: -") end
      w = rw("craftButton") if w then w:setEnabled(false) end
      return
    end

    local anyCanUp = false
    for _, a in ipairs(attrs) do
      if a.value < a.maxValue then anyCanUp = true break end
    end

    local costCfg = AttrUpgradeCost[rarity] or RarityConfig[4] or RarityConfig[0]
    local calc = calcForTries(costCfg, tries)

    w = rw("upgradeInfoLabel")
    if w then
      if anyCanUp then
        w:setText("Upar Atributos: +1 em todos")
        w:setColor(RarityColors[rarity] or "#ffffff")
      else
        w:setText("Todos atributos no maximo!")
        w:setColor("#ff6666")
      end
    end

    showMaterialItems(costCfg, tries)

    local playerStones = tonumber((state.playerStones or {})[tostring(rarity)]) or 0
    if playerStones == 0 and not cfg then
      for _, c in pairs(RarityConfig) do
        playerStones = tonumber((state.playerStones or {})[tostring(0)]) or 0
        break
      end
    end
    local playerGold = state.playerGold or 0
    local hasStones  = playerStones >= calc.totalStones
    local hasGold    = playerGold   >= calc.totalGold

    w = rw("stoneLabel")
    if w then w:setText(string.format("%d/%d", playerStones, calc.totalStones)) w:setColor(hasStones and "#55ff88" or "#ff5555") end

    w = rw("goldLabel")
    if w then w:setText(string.format("%d/%d", playerGold, calc.totalGold)) w:setColor(hasGold and "#55ff88" or "#ff5555") end

    w = rw("chanceLabel")
    if w then w:setText(string.format("Chance: %d%% (%dx)", calc.totalChance, tries)) w:setColor("#ff8855") end

    w = rw("craftButton")
    if w then w:setEnabled(anyCanUp and hasStones and hasGold and not state.isRunning) end

  -- ── MODO REROLL (sem chance, sem tentativas, sem Forge!) ────────────────
  else
    local attrs = state.item.attrs or {}
    local playerGold = state.playerGold or 0

    if #attrs == 0 then
      w = rw("upgradeInfoLabel") if w then w:setText("Item sem atributos de raridade.") w:setColor("#ff6666") end
      showRerollMaterials(nil, nil, playerGold)
      updateCrystalDisplay("swap", nil, playerGold)
      updateCrystalDisplay("reroll", nil, playerGold)
      w = rw("rerollButton")    if w then w:setEnabled(false) end
      w = rw("swapOrderButton") if w then w:setEnabled(false) end
      return
    end

    w = rw("upgradeInfoLabel")
    if w then w:setText("Rerolar Atributos") w:setColor(RarityColors[rarity] or "#ffffff") end

    local rerollCost = RerollCost[rarity]
    local swapCost    = SwapOrderCost[rarity]

    -- Materiais necessarios (topo): esquerda = Trocar Ordem, direita = Rerolar
    showRerollMaterials(swapCost, rerollCost, playerGold)
    -- Crystal Coin: mostrado nos dois cards, so como referencia visual
    updateCrystalDisplay("swap", swapCost, playerGold)
    updateCrystalDisplay("reroll", rerollCost, playerGold)

    w = rw("swapOrderButton")
    if w then w:setEnabled(#attrs >= 2 and swapCost ~= nil and playerGold >= (swapCost or math.huge) and not state.isRunning) end

    w = rw("rerollButton")
    if w then w:setEnabled(rerollCost ~= nil and playerGold >= (rerollCost or math.huge) and not state.isRunning) end
  end
end

-- =====================================================
-- ANIMAÇÃO DE FORJAR (martelo + resultado)
-- =====================================================
-- Duracoes de cada APNG em ms - ja ajustadas.
local CRAFTING_ANIM_DURATION_MS = 3000
local SUCCESS_ANIM_DURATION_MS  = 1200
local FAILED_ANIM_DURATION_MS   = 1200

-- Intervalo da "tremidinha" do item enquanto o martelo bate nele
local SHAKE_INTERVAL_MS = 90
local SHAKE_RANGE_PX    = 3

local craftAnim = {
  timerDone     = false,
  pendingResult = nil,   -- data do simpleForgeResult (rarity/attributes) aguardando a animacao
  shakeEvent    = nil,
  waitEvent     = nil,
  resultEvent   = nil,
}

local function stopShake()
  if craftAnim.shakeEvent then
    removeEvent(craftAnim.shakeEvent)
    craftAnim.shakeEvent = nil
  end
  local itemImg = rw("craftAnimItem")
  if itemImg then itemImg:setMarginLeft(0) itemImg:setMarginTop(0) end
end

local function stepShake()
  local itemImg = rw("craftAnimItem")
  if itemImg then
    itemImg:setMarginLeft(math.random(-SHAKE_RANGE_PX, SHAKE_RANGE_PX))
    itemImg:setMarginTop(math.random(-SHAKE_RANGE_PX, SHAKE_RANGE_PX))
  end
  craftAnim.shakeEvent = scheduleEvent(stepShake, SHAKE_INTERVAL_MS)
end

local function hideCraftOverlay()
  local overlay = rw("craftOverlay")
  if overlay then overlay:setVisible(false) end
  stopShake()
end

-- onForgeResultFinalize: a MESMA logica que antes rodava direto no
-- onForgeResult (mover item, atualizar UI, mensagens) - agora so roda
-- depois que a animacao inteira termina.
local function onForgeResultFinalize(data)
  if not window then return end

  local success   = data.success
  local triesUsed = data.triesUsed
  local mode      = data.mode or "rarity"
  local resultLbl = rw("resultLabel")

  if success then
    state.hasItem = false
    state.item    = nil
    local w
    w = rw("mainItem")         if w then w:setItemId(0) end
    clearRarityBorder()
    showMaterialItems(nil, nil)
    updateCrystalDisplay("swap", nil, 0)
    updateCrystalDisplay("reroll", nil, 0)
    w = rw("stoneLabel")       if w then w:setText("") end
    w = rw("goldLabel")        if w then w:setText("") end
    w = rw("removeItemButton") if w then w:setVisible(false) end
    w = rw("craftButton")      if w then w:setEnabled(false) end
    w = rw("rerollButton")     if w then w:setEnabled(false) end
    w = rw("swapOrderButton")  if w then w:setEnabled(false) end
    updateAttrLabels(false)
    updateGemSlotUI()

    local msg
    if mode == "attributes" then
      msg = string.format("SUCESSO! Atributos melhorados em %dx!", triesUsed or 1)
    else
      msg = string.format("SUCESSO em %dx tentativas!", triesUsed or 1)
    end
    if resultLbl then resultLbl:setText(msg) resultLbl:setColor("#55ff88") end
  else
    if resultLbl then
      resultLbl:setText(string.format("FALHOU em %dx tentativas. Tente novamente!", triesUsed or 1))
      resultLbl:setColor("#ff5555")
    end
    updateUI()
  end
end

local function finalizeCraftAnim()
  local data = craftAnim.pendingResult
  craftAnim.pendingResult = nil
  craftAnim.timerDone     = false
  state.isRunning = false
  hideCraftOverlay()
  if data then onForgeResultFinalize(data) end
end

local function showResultImage(success)
  local craftImg   = rw("craftAnimImage")
  local successImg = rw("craftSuccessImage")
  local failedImg  = rw("craftFailedImage")
  if craftImg then craftImg:setVisible(false) end
  stopShake()

  if success then
    if successImg then successImg:setVisible(true) end
    if failedImg  then failedImg:setVisible(false) end
    craftAnim.resultEvent = scheduleEvent(finalizeCraftAnim, SUCCESS_ANIM_DURATION_MS)
  else
    if successImg then successImg:setVisible(false) end
    if failedImg  then failedImg:setVisible(true) end
    craftAnim.resultEvent = scheduleEvent(finalizeCraftAnim, FAILED_ANIM_DURATION_MS)
  end
end

-- so mostra o resultado quando (a) o tempo minimo do martelo ja passou E
-- (b) a resposta do servidor ja chegou - o que demorar mais manda.
local function tryShowCraftResult()
  if craftAnim.timerDone and craftAnim.pendingResult then
    showResultImage(craftAnim.pendingResult.success)
  end
end

local function showCraftOverlay()
  local overlay    = rw("craftOverlay")
  local itemImg    = rw("craftAnimItem")
  local craftImg   = rw("craftAnimImage")
  local successImg = rw("craftSuccessImage")
  local failedImg  = rw("craftFailedImage")

  if overlay then overlay:setVisible(true) overlay:raise() end
  if itemImg and state.item then
    itemImg:setItemId(state.item.clientId or state.item.id)
    itemImg:setItemCount(1)
    itemImg:setMarginLeft(0)
    itemImg:setMarginTop(0)
  end
  if craftImg   then craftImg:setVisible(true) end
  if successImg then successImg:setVisible(false) end
  if failedImg  then failedImg:setVisible(false) end

  craftAnim.timerDone = false
  stopShake()
  stepShake()

  if craftAnim.waitEvent then removeEvent(craftAnim.waitEvent) end
  craftAnim.waitEvent = scheduleEvent(function()
    craftAnim.timerDone = true
    tryShowCraftResult()
  end, CRAFTING_ANIM_DURATION_MS)
end

-- =====================================================
-- FORGE
-- =====================================================
local function startForge()
  if not state.hasItem or state.isRunning then return end
  local tries = getTries()
  state.isRunning = true
  local craftBtn = rw("craftButton")
  if craftBtn then craftBtn:setEnabled(false) end
  showCraftOverlay()
  sendPacket("simpleForgeApply", { tries = tries, mode = state.mode })
end

local function startReroll()
  if not state.hasItem or state.isRunning then return end
  state.isRunning = true
  local rerollBtn = rw("rerollButton")
  if rerollBtn then rerollBtn:setEnabled(false) end
  sendPacket("simpleForgeReroll", {})
end

local function startSwapOrder()
  if not state.hasItem or state.isRunning then return end
  state.isRunning = true
  local swapBtn = rw("swapOrderButton")
  if swapBtn then swapBtn:setEnabled(false) end
  sendPacket("simpleForgeSwapOrder", {})
end

local function startBuySlot()
  if not state.hasItem or state.isRunning then return end
  state.isRunning = true
  local btn = rw("buySlotButton")
  if btn then btn:setEnabled(false) end
  sendPacket("simpleForgeBuySlot", {})
end

local function startRemoveGem()
  if not state.hasItem or state.isRunning then return end
  state.isRunning = true
  local btn = rw("removeGemButton")
  if btn then btn:setEnabled(false) end
  sendPacket("simpleForgeRemoveGem", {})
end

local function onForgeResult(data)
  if not window then return end

  local mode      = data.mode or "rarity"
  local resultLbl = rw("resultLabel")

  if mode == "reroll" then
    state.isRunning = false
    if resultLbl then resultLbl:setText("Atributo rerolado!") resultLbl:setColor("#55ff88") end
    updateUI()
    return
  end

  if mode == "swap" then
    state.isRunning = false
    if resultLbl then resultLbl:setText("Ordem embaralhada!") resultLbl:setColor("#55ff88") end
    updateUI()
    return
  end

  if mode == "buyslot" then
    state.isRunning = false
    if resultLbl then resultLbl:setText("Slot extra comprado!") resultLbl:setColor("#55ff88") end
    updateUI()
    return
  end

  if mode == "removegem" then
    state.isRunning = false
    if resultLbl then resultLbl:setText("Gema removida! Voce recebeu a pedra de volta.") resultLbl:setColor("#55ff88") end
    updateUI()
    return
  end

  -- rarity/attributes: NAO reseta isRunning aqui - guarda o resultado e
  -- deixa a animacao (showCraftOverlay/tryShowCraftResult) decidir quando
  -- mostrar, garantindo que o martelo sempre toca o tempo minimo.
  craftAnim.pendingResult = data
  tryShowCraftResult()
end

-- ═══════════════════════════════════════════════════════════════════════
-- TRANSFERIR RARIDADE (janela separada)
-- ═══════════════════════════════════════════════════════════════════════
local transferWindow = nil
local transferState = {
  leftItem  = nil,
  rightItem = nil,
  isRunning = false,
}

local function trw(id)
  if not transferWindow then return nil end
  return transferWindow:recursiveGetChildById(id)
end

local function destroyTransferWindow()
  if transferWindow then transferWindow:destroy() transferWindow = nil end
  transferState.isRunning = false
end

local function updateTransferUI()
  if not transferWindow then return end

  local leftSlot        = trw("transferLeftSlot")
  local leftSlotItem     = trw("transferLeftItem")
  local rightSlotItem   = trw("transferRightItem")
  local leftLabel        = trw("transferLeftLabel")
  local rightLabel       = trw("transferRightLabel")
  local confirmBtn       = trw("transferConfirmButton")
  local removeLeftBtn    = trw("transferRemoveLeftButton")
  local removeRightBtn   = trw("transferRemoveRightButton")

  if transferState.leftItem then
    if leftSlotItem then leftSlotItem:setItemId(transferState.leftItem.clientId) leftSlotItem:setItemCount(1) end
    if leftLabel then leftLabel:setText(transferState.leftItem.name or "") end
    if removeLeftBtn then removeLeftBtn:setVisible(true) end
    -- item Legendary confirmado no slot esquerdo -> borda dourada, igual
    -- ao slot principal da forja quando o item e Legendary
    if leftSlot then leftSlot:setImageSource(RaritySlotImages[4] or DEFAULT_SLOT_IMAGE) end
  else
    if leftSlotItem then leftSlotItem:setItemId(0) end
    if leftLabel then leftLabel:setText("") end
    if removeLeftBtn then removeLeftBtn:setVisible(false) end
    if leftSlot then leftSlot:setImageSource(DEFAULT_SLOT_IMAGE) end
  end

  if transferState.rightItem then
    if rightSlotItem then rightSlotItem:setItemId(transferState.rightItem.clientId) rightSlotItem:setItemCount(1) end
    if rightLabel then rightLabel:setText(transferState.rightItem.name or "") end
    if removeRightBtn then removeRightBtn:setVisible(true) end
  else
    if rightSlotItem then rightSlotItem:setItemId(0) end
    if rightLabel then rightLabel:setText("") end
    if removeRightBtn then removeRightBtn:setVisible(false) end
  end

  if confirmBtn then
    confirmBtn:setEnabled(transferState.leftItem ~= nil and transferState.rightItem ~= nil and not transferState.isRunning)
  end
end

local function showTransferConfirm()
  local popup = trw("transferConfirmPopup")
  if popup then popup:setVisible(true) popup:raise() end
end

local function hideTransferConfirm()
  local popup = trw("transferConfirmPopup")
  if popup then popup:setVisible(false) end
end

function openTransferWindow()
  if transferWindow then transferWindow:destroy() transferWindow = nil end
  transferWindow = g_ui.displayUI("game_craft_transfer")
  if not transferWindow then return end

  transferState.leftItem  = nil
  transferState.rightItem = nil
  transferState.isRunning = false

  local leftSlot = trw("transferLeftSlot")
  if leftSlot then
    leftSlot.onDrop = function(self, widget, mousePos)
      if transferState.leftItem then
        displayErrorBox("Transferir Raridade", "Ja existe um item nesse slot.")
        return false
      end
      local dragThing = widget.currentDragThing
      if not dragThing then return false end
      local pos = dragThing:getPosition()
      if not pos then return false end
      sendPacket("simpleTransferInsertLeft", { itemPosition = { x = pos.x, y = pos.y, z = pos.z } })
      return true
    end
  end

  local rightSlot = trw("transferRightSlot")
  if rightSlot then
    rightSlot.onDrop = function(self, widget, mousePos)
      if not transferState.leftItem then
        displayErrorBox("Transferir Raridade", "Coloque primeiro o item Legendary no slot esquerdo.")
        return false
      end
      if transferState.rightItem then
        displayErrorBox("Transferir Raridade", "Ja existe um item nesse slot.")
        return false
      end
      local dragThing = widget.currentDragThing
      if not dragThing then return false end
      local pos = dragThing:getPosition()
      if not pos then return false end
      sendPacket("simpleTransferInsertRight", { itemPosition = { x = pos.x, y = pos.y, z = pos.z } })
      return true
    end
  end

  local removeLeftBtn = trw("transferRemoveLeftButton")
  if removeLeftBtn then
    removeLeftBtn:setVisible(false)
    removeLeftBtn.onClick = function()
      sendPacket("simpleTransferRemoveLeft", {})
    end
  end

  local removeRightBtn = trw("transferRemoveRightButton")
  if removeRightBtn then
    removeRightBtn:setVisible(false)
    removeRightBtn.onClick = function()
      sendPacket("simpleTransferRemoveRight", {})
    end
  end

  local confirmBtn = trw("transferConfirmButton")
  if confirmBtn then
    confirmBtn:setEnabled(false)
    confirmBtn.onClick = function()
      showTransferConfirm()
    end
  end

  local yesBtn = trw("transferConfirmYesButton")
  if yesBtn then
    yesBtn.onClick = function()
      hideTransferConfirm()
      transferState.isRunning = true
      updateTransferUI()
      sendPacket("simpleTransferConfirm", {})
    end
  end

  local noBtn = trw("transferConfirmNoButton")
  if noBtn then
    noBtn.onClick = function()
      hideTransferConfirm()
    end
  end

  local closeBtn = trw("transferCloseButton")
  if closeBtn then
    closeBtn.onClick = function()
      sendPacket("simpleTransferClose", {})
      destroyTransferWindow()
    end
  end

  hideTransferConfirm()
  sendPacket("simpleTransferOpen", {})

  transferWindow:show()
  transferWindow:raise()
  transferWindow:focus()
end

-- =====================================================
-- OPEN WINDOW
-- =====================================================
local function openWindow()
  destroyWindow()
  window = g_ui.displayUI("game_craft")
  if not window then return end

  state.hasItem   = false
  state.item      = nil
  state.isRunning = false
  state.mode      = "rarity"

  local rarityBtn = rw("modeRarityBtn")
  if rarityBtn then
    rarityBtn:setEnabled(false)
    rarityBtn.onClick = function()
      setMode("rarity")
      updateUI()
    end
  end

  local attrBtn = rw("modeAttrBtn")
  if attrBtn then
    attrBtn:setEnabled(true)
    attrBtn.onClick = function()
      setMode("attributes")
      updateUI()
    end
  end

  local rerollTabBtn = rw("modeRerollBtn")
  if rerollTabBtn then
    rerollTabBtn:setEnabled(true)
    rerollTabBtn.onClick = function()
      setMode("reroll")
      updateUI()
    end
  end

  local mainSlot = rw("mainSlot")
  if mainSlot then
    mainSlot.onDrop = function(self, widget, mousePos)
      if state.hasItem then
        displayErrorBox("Forge", "Remova o item atual antes de inserir outro.")
        return false
      end
      local dragThing = widget.currentDragThing
      if not dragThing then return false end
      local pos = dragThing:getPosition()
      if not pos then
        displayErrorBox("Forge", "Nao foi possivel identificar o item.")
        return false
      end
      sendPacket("simpleForgeInsertItem", { itemPosition = { x = pos.x, y = pos.y, z = pos.z } })
      return true
    end
  end

  local removeBtn = rw("removeItemButton")
  if removeBtn then
    removeBtn:setVisible(false)
    removeBtn.onClick = function()
      if not state.hasItem or state.isRunning then return end
      sendPacket("simpleForgeRemoveItem", {})
    end
  end

  local triesEdit = rw("triesEdit")
  if triesEdit then
    triesEdit:setText("1")
    triesEdit.onTextChange = function(self, newText)
      local clean = newText:gsub("[^0-9]", "")
      if clean ~= newText then
        self:setText(clean)
        return
      end
      updateUI()
    end
  end

  local craftBtn = rw("craftButton")
  if craftBtn then
    craftBtn:setEnabled(false)
    craftBtn.onClick = function() startForge() end
  end

  local rerollBtn = rw("rerollButton")
  if rerollBtn then
    rerollBtn:setEnabled(false)
    rerollBtn.onClick = function() startReroll() end
  end

  local rerollHelp = rw("rerollHelpLabel")
  if rerollHelp then
    rerollHelp:setTooltip("Rerola o ultimo atributo do item. Critical, Mana Leech, Life Leech nunca podem ser rerolados.")
  end

  local swapBtn = rw("swapOrderButton")
  if swapBtn then
    swapBtn:setEnabled(false)
    swapBtn.onClick = function() startSwapOrder() end
  end

  local swapHelp = rw("swapHelpLabel")
  if swapHelp then
    swapHelp:setTooltip("Embaralha a posicao de TODOS os atributos do item aleatoriamente. Use ate o atributo que voce quer ficar na ultima posicao.")
  end

  -- Comprar Slot agora abre uma confirmacao Yes/No antes de gastar o gold
  local buySlotBtn = rw("buySlotButton")
  if buySlotBtn then
    buySlotBtn:setVisible(false)
    buySlotBtn:setEnabled(false)
    buySlotBtn.onClick = function()
      showBuySlotConfirm()
    end
  end

  local buySlotYesBtn = rw("buySlotConfirmYesButton")
  if buySlotYesBtn then
    buySlotYesBtn.onClick = function()
      hideBuySlotConfirm()
      startBuySlot()
    end
  end

  local buySlotNoBtn = rw("buySlotConfirmNoButton")
  if buySlotNoBtn then
    buySlotNoBtn.onClick = function()
      hideBuySlotConfirm()
    end
  end

  local removeGemBtn = rw("removeGemButton")
  if removeGemBtn then
    removeGemBtn:setVisible(false)
    removeGemBtn:setEnabled(false)
    removeGemBtn.onClick = function() startRemoveGem() end
  end

  local openTransferBtn = rw("openTransferButton")
  if openTransferBtn then
    openTransferBtn.onClick = function()
      openTransferWindow()
    end
  end

  local closeBtn = rw("closeButton")
  if closeBtn then
    closeBtn.onClick = function()
      state.isRunning = false
      sendPacket("simpleForgeClose", {})
      destroyWindow()
    end
  end

  hideBuySlotConfirm()
  hideCraftOverlay()
  setMode("rarity")
  resetSlots()
  window:show()
  window:raise()
  window:focus()
end

-- =====================================================
-- OPCODE
-- =====================================================
local function onExtendedOpcode(protocol, code, buffer)
  if code ~= CODE then return end
  local ok, packet = pcall(function() return json.decode(buffer) end)
  if not ok or not packet then return end

  local action = packet.action
  local data   = packet.data or {}

  if action == "simpleForgeError" then
    state.isRunning = false
    transferState.isRunning = false
    hideCraftOverlay()
    craftAnim.pendingResult = nil
    if state.hasItem then
      local craftBtn = rw("craftButton")
      if craftBtn then craftBtn:setEnabled(true) end
    end
    displayErrorBox("Forge", data.message or "Erro desconhecido.")
    updateUI()
    updateTransferUI()
    return
  end

  if action == "simpleForgeOpen" then
    state.hasItem   = false
    state.item      = nil
    state.isRunning = false
    openWindow()
    sendPacket("simpleForgeOpen", {})
    return
  end

  if action == "simpleForgeState" then
    if not window then return end
    state.playerGold   = tonumber(data.playerGold) or 0
    state.playerStones = data.playerStones or {}
    if data.item then
      state.hasItem = true
      state.item    = data.item
    else
      state.hasItem = false
      state.item    = nil
    end
    if not state.isRunning then updateUI() end
    return
  end

  if action == "simpleForgeResult" then
    if not window then return end
    if data.playerGold   ~= nil then state.playerGold   = tonumber(data.playerGold) end
    if data.playerStones ~= nil then state.playerStones = data.playerStones end
    onForgeResult(data)
    return
  end

  if action == "simpleForgeClose" then
    destroyWindow()
    state.hasItem   = false
    state.item      = nil
    state.isRunning = false
    return
  end

  if action == "simpleTransferState" then
    if not transferWindow then return end
    transferState.leftItem  = data.leftItem
    transferState.rightItem = data.rightItem
    transferState.isRunning = false
    updateTransferUI()
    return
  end

  if action == "simpleTransferResult" then
    transferState.isRunning = false
    if data.success then
      displayInfoBox("Transferir Raridade", "Raridade transferida com sucesso!\nOs dois itens foram devolvidos.")
    end
    updateTransferUI()
    return
  end

  if action == "simpleTransferClose" then
    destroyTransferWindow()
    return
  end
end

-- =====================================================
-- INIT / TERMINATE
-- =====================================================
local function onGameEnd()
  destroyWindow()
  destroyTransferWindow()
  state.hasItem   = false
  state.item      = nil
  state.isRunning = false
end

function init()
  ProtocolGame.registerExtendedOpcode(CODE, onExtendedOpcode)
  connect(g_game, { onGameEnd = onGameEnd })
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(CODE, onExtendedOpcode)
  disconnect(g_game, { onGameEnd = onGameEnd })
  destroyWindow()
  destroyTransferWindow()
end