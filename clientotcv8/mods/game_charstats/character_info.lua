-- =========================================================
-- character_info.lua
--
-- Segue o mesmo padrao do achievements.lua/bestiary.lua/game_craft.lua
-- ja usados no projeto: CODE proprio, sendPacket/onExtendedOpcode,
-- registerExtendedOpcode direto no init(). Sistema isolado, nao
-- depende de nenhum outro modulo.
--
-- ADAPTAR: CODE = 138 - so muda aqui se esse numero ja estiver em uso
-- por outro dos seus sistemas. Tem que ser o MESMO numero usado em
-- character_info_opcode.lua no servidor.
-- =========================================================

local CODE = 220

local window = nil
local currentSnapshot = nil
local selectedLookType = nil -- outfit sendo PREVISUALIZADA no seletor (ainda nao salva)

-- So mostra CHANCE (amount e sempre 100%, nao vale a pena mostrar).
local SPECIAL_SKILL_LABELS = {
  criticalChance = "Critical Hit Chance",
  lifeLeechChance = "Life Leech Chance",
  manaLeechChance = "Mana Leech Chance",
}
local SPECIAL_SKILL_ORDER = { "criticalChance", "lifeLeechChance", "manaLeechChance" }

local ELEMENT_LABELS = {
  physical = "Fisico",
  energy = "Energia",
  earth = "Terra",
  fire = "Fogo",
  ice = "Gelo",
  holy = "Sagrado",
  death = "Morte",
  drown = "Afogamento",
  lifedrain = "Dreno de Vida",
  manadrain = "Dreno de Mana",
}

local SKILL_LABELS = {
  sword = "Sword Fighting",
  club = "Club Fighting",
  axe = "Axe Fighting",
  distance = "Distance Fighting",
  shielding = "Shielding",
  fishing = "Fishing",
  fist = "Fist Fighting",
}

-- Ordens fixas de exibicao - garante que TUDO aparece, sempre na mesma
-- ordem, mesmo quando o valor for 0.
local DAMAGE_ELEMENT_ORDER = { "physical", "fire", "ice", "death" }
local RESIST_ELEMENT_ORDER = { "physical", "energy", "earth", "fire", "ice", "holy", "death", "drown", "lifedrain", "manadrain" }
local SKILL_ORDER = { "sword", "club", "axe", "distance", "shielding", "fishing", "fist" }

-- =====================================================
-- ICONES - mesma folha e mesma formula de clip do AttrIconRow /
-- getIconClip ja usados no pix_market.lua (ICONS_PER_ROW=8,
-- ICON_SIZE=19). Numeros de icone copiados do AttrIconById /
-- ResistanceIconByIndex / SkillIconByIndex de la, so que ja
-- organizados pelas CHAVES que esse arquivo usa (fire/ice/sword/etc)
-- em vez do id numerico do TOOLTIP_ATTRIBUTE.
-- =====================================================
local ICONS_PER_ROW = 8
local ICON_SIZE = 19

local function getIconClip(iconId)
  if not iconId then return "0 0 " .. ICON_SIZE .. " " .. ICON_SIZE end
  local col = (iconId - 1) % ICONS_PER_ROW
  local row = math.floor((iconId - 1) / ICONS_PER_ROW)
  return (col * ICON_SIZE) .. " " .. (row * ICON_SIZE) .. " " .. ICON_SIZE .. " " .. ICON_SIZE
end

-- Elemento -> icone de ATAQUE (usado no dano da arma e no dano extra).
local ELEMENT_ATTACK_ICON = {
  physical = 1,  -- mesmo icone generico de "Attack"
  fire = 32,
  energy = 31,
  ice = 33,
  death = 35,
  earth = 34,
  holy = 36,
}

-- Elemento -> icone de RESISTENCIA (card de Defesas).
local RESIST_ICON = {
  physical = 30,
  energy = 31,
  earth = 34,
  fire = 32,
  lifedrain = 37,
  manadrain = 40,
  drown = 61,
  ice = 33,
  holy = 36,
  death = 35,
}

local SKILL_ICON = {
  fist = 60,
  club = 30,
  sword = 18,
  axe = 19,
  distance = 22,
  shielding = 25,
  fishing = 23,
}

local SPECIAL_SKILL_ICON = {
  criticalChance = 12,
  lifeLeechChance = 13,
  manaLeechChance = 45,
}

-- Bonus de dano base de magia (outfits Deus/Ascendente) - em vez de
-- imagem propria da magia (ficou desproporcional), repete os icones
-- elementais que ja existem na folha "icons". ADAPTAR: se uma outfit
-- nova usar uma magia que nao esta aqui, so acrescentar a linha (a
-- magia sem entrada aqui aparece sem icone, so o texto).
local SPELL_ICON_OVERRIDE = {
  ["exori con"] = ELEMENT_ATTACK_ICON.physical, -- Ethereal Spear (Holy Hunter / Paladin)
  ["frigo hur"] = ELEMENT_ATTACK_ICON.ice,       -- dano de gelo (Nature's Chosen / Druid)
  ["exori"]     = ELEMENT_ATTACK_ICON.physical,  -- Berserk (God's Champion / Knight)
  ["exori pug"] = ELEMENT_ATTACK_ICON.physical,  -- golpe corpo-a-corpo (Divine Ascendant / Monk)
  ["mort hur"]  = ELEMENT_ATTACK_ICON.death,     -- Arcane God / Sorcerer
}

local MAGIC_LEVEL_ICON = 17
local MAX_HEALTH_ICON = 39
local MAX_MANA_ICON = 40

-- Mapa reverso combat -> chave interna (fire/ice/etc), pra achar o
-- icone certo na linha de "dano da arma" (que vem com o CombatType_t
-- cru, nao com a chave em string).
local COMBAT_ELEMENT_KEY_BY_VALUE = {}
local function registerCombatKey(const, key)
  if const ~= nil then
    COMBAT_ELEMENT_KEY_BY_VALUE[const] = key
  end
end
registerCombatKey(rawget(_G, "COMBAT_PHYSICALDAMAGE"), "physical")
registerCombatKey(rawget(_G, "COMBAT_ENERGYDAMAGE"), "energy")
registerCombatKey(rawget(_G, "COMBAT_EARTHDAMAGE"), "earth")
registerCombatKey(rawget(_G, "COMBAT_FIREDAMAGE"), "fire")
registerCombatKey(rawget(_G, "COMBAT_ICEDAMAGE"), "ice")
registerCombatKey(rawget(_G, "COMBAT_HOLYDAMAGE"), "holy")
registerCombatKey(rawget(_G, "COMBAT_DEATHDAMAGE"), "death")

-- Mapa reverso pra mostrar o nome do elemento da arma (weaponElement.combat
-- vem como o valor cru de CombatType_t). ADAPTAR se algum desses globals
-- nao existir nesse client - nesse caso so cai no "Elemental" generico.
local COMBAT_NAME_BY_VALUE = {}
local function registerCombatName(const, label)
  if const ~= nil then
    COMBAT_NAME_BY_VALUE[const] = label
  end
end
registerCombatName(rawget(_G, "COMBAT_PHYSICALDAMAGE"), "Fisico")
registerCombatName(rawget(_G, "COMBAT_ENERGYDAMAGE"), "Energia")
registerCombatName(rawget(_G, "COMBAT_EARTHDAMAGE"), "Terra")
registerCombatName(rawget(_G, "COMBAT_FIREDAMAGE"), "Fogo")
registerCombatName(rawget(_G, "COMBAT_ICEDAMAGE"), "Gelo")
registerCombatName(rawget(_G, "COMBAT_HOLYDAMAGE"), "Sagrado")
registerCombatName(rawget(_G, "COMBAT_DEATHDAMAGE"), "Morte")

local function crw(id)
  if not window then return nil end
  return window:recursiveGetChildById(id)
end

local function sendPacket(action, data)
  local proto = g_game.getProtocolGame()
  if proto then
    proto:sendExtendedOpcode(CODE, json.encode({ action = action, data = data or {} }))
  end
end

-- ADAPTAR: mesmo padrao do applyOutfit do pix_market.lua.
local function applyOutfit(creatureWidget, outfitData)
  if not creatureWidget then return end
  if not outfitData or not outfitData.looktype or outfitData.looktype == 0 then
    creatureWidget:setOutfit({ type = 0 })
    return
  end
  creatureWidget:setOutfit({
    type = outfitData.looktype,
    head = outfitData.lookhead,
    body = outfitData.lookbody,
    legs = outfitData.looklegs,
    feet = outfitData.lookfeet,
    addons = outfitData.lookaddons,
  })
end

local function addStatRow(parent, text, iconId)
  local row = g_ui.createWidget("CharInfoStatRow", parent)
  row:setText(text)
  local icon = row:getChildById("icon")
  if icon then
    if iconId then
      icon:setImageSource("icons")
      icon:setImageClip(getIconClip(iconId))
      icon:setVisible(true)
    else
      icon:setVisible(false)
    end
  end
  return row
end

-- Nome de exibicao da magia (ex: "exori con" -> "Ethereal Spear"),
-- buscado na lib de spells so pro TEXTO - o icone NAO vem mais de la
-- (ficou com proporcao ruim), agora reaproveita os icones que ja
-- existem na folha "icons" (ver SPELL_ICON_OVERRIDE mais abaixo).
local function getSpellDisplayName(words)
  if not (rawget(_G, "Spells") and Spells.getSpellByWords) then
    return words
  end

  local ok, spell, profile, spellName = pcall(Spells.getSpellByWords, words)
  if ok and spellName then
    return spellName
  end

  return words
end

local function formatSigned(value, suffix)
  suffix = suffix or ""
  if value > 0 then
    return "+" .. value .. suffix
  end
  return tostring(value) .. suffix
end

-- =====================================================
-- RENDER: card de Ataque (extra)
-- =====================================================
local function renderOffensive(offensive)
  local scroll = crw("offensiveScroll")
  if not scroll then return end
  scroll:destroyChildren()

  offensive = offensive or {}

  if offensive.weaponElement and offensive.weaponElement.amount then
    local key = COMBAT_ELEMENT_KEY_BY_VALUE[offensive.weaponElement.combat]
    local name = COMBAT_NAME_BY_VALUE[offensive.weaponElement.combat] or "Elemental"
    addStatRow(scroll, "Dano da arma (" .. name .. "): " .. offensive.weaponElement.amount, key and ELEMENT_ATTACK_ICON[key])
  end

  local dmg = offensive.elementalDamageBonus or {}
  for _, key in ipairs(DAMAGE_ELEMENT_ORDER) do
    local label = ELEMENT_LABELS[key] or key
    addStatRow(scroll, "Dano Extra " .. label .. ": " .. formatSigned(dmg[key] or 0, "%"), ELEMENT_ATTACK_ICON[key])
  end

  local special = offensive.specialSkills or {}
  for _, key in ipairs(SPECIAL_SKILL_ORDER) do
    local label = SPECIAL_SKILL_LABELS[key] or key
    addStatRow(scroll, label .. ": " .. formatSigned(special[key] or 0, "%"), SPECIAL_SKILL_ICON[key])
  end

  -- Dano base de magia especifica (outfits Deus/Ascendente) - so
  -- aparece quando a outfit ativa tiver esse bonus configurado.
  if offensive.spellBonuses then
    for words, value in pairs(offensive.spellBonuses) do
      local displayName = getSpellDisplayName(words)
      addStatRow(scroll, "Dano Base (" .. displayName .. "): " .. formatSigned(value), SPELL_ICON_OVERRIDE[words])
    end
  end
end

-- =====================================================
-- RENDER: card de Defesas (extra)
-- =====================================================
local function renderDefensive(defensive)
  local scroll = crw("defensiveScroll")
  if not scroll then return end
  scroll:destroyChildren()

  defensive = defensive or {}

  for _, key in ipairs(RESIST_ELEMENT_ORDER) do
    local label = ELEMENT_LABELS[key] or key
    addStatRow(scroll, label .. ": " .. formatSigned(defensive[key] or 0, "%"), RESIST_ICON[key])
  end

  addStatRow(scroll, "Regen. de Vida: " .. formatSigned(defensive.healthRegen or 0), MAX_HEALTH_ICON)
  addStatRow(scroll, "Regen. de Mana: " .. formatSigned(defensive.manaRegen or 0), MAX_MANA_ICON)
end

-- =====================================================
-- RENDER: card de Skills (extra)
-- =====================================================
local function renderSkills(skills)
  local scroll = crw("skillsScroll")
  if not scroll then return end
  scroll:destroyChildren()

  skills = skills or {}

  addStatRow(scroll, "Magic Level: " .. formatSigned(skills.magicLevel or 0), MAGIC_LEVEL_ICON)
  addStatRow(scroll, "Vida Maxima: " .. formatSigned(skills.maxHealth or 0), MAX_HEALTH_ICON)
  addStatRow(scroll, "Mana Maxima: " .. formatSigned(skills.maxMana or 0), MAX_MANA_ICON)

  local sk = skills.skills or {}
  for _, key in ipairs(SKILL_ORDER) do
    local label = SKILL_LABELS[key] or key
    addStatRow(scroll, label .. ": " .. formatSigned(sk[key] or 0), SKILL_ICON[key])
  end
end

-- =====================================================
-- RENDER: atributos da outfit PREVISUALIZADA no seletor (ainda nao
-- necessariamente salva)
-- =====================================================
local function renderBonusPreview(bonus)
  local scroll = crw("attributesScroll")
  if not scroll then return end
  scroll:destroyChildren()

  if not bonus then
    addStatRow(scroll, "Selecione uma outfit acima.")
    return
  end

  local function row(text, iconId) addStatRow(scroll, text, iconId) end

  if bonus.criticalChance then row("Critical Hit Chance: " .. formatSigned(bonus.criticalChance, "%"), SPECIAL_SKILL_ICON.criticalChance) end
  if bonus.allSkills then row("Todas as Skills: " .. formatSigned(bonus.allSkills)) end
  if bonus.sword then row("Sword Fighting: " .. formatSigned(bonus.sword), SKILL_ICON.sword) end
  if bonus.club then row("Club Fighting: " .. formatSigned(bonus.club), SKILL_ICON.club) end
  if bonus.axe then row("Axe Fighting: " .. formatSigned(bonus.axe), SKILL_ICON.axe) end
  if bonus.distance then row("Distance Fighting: " .. formatSigned(bonus.distance), SKILL_ICON.distance) end
  if bonus.shielding then row("Shielding: " .. formatSigned(bonus.shielding), SKILL_ICON.shielding) end
  if bonus.fishing then row("Fishing: " .. formatSigned(bonus.fishing), SKILL_ICON.fishing) end
  if bonus.fist then row("Fist Fighting: " .. formatSigned(bonus.fist), SKILL_ICON.fist) end
  if bonus.magicLevel then
    local suffix = bonus.magicLevelMageOnly and " (so mago)" or ""
    row("Magic Level: " .. formatSigned(bonus.magicLevel) .. suffix, MAGIC_LEVEL_ICON)
  end
  if bonus.healthRegen then row("Regen. de Vida: " .. formatSigned(bonus.healthRegen), MAX_HEALTH_ICON) end
  if bonus.manaRegen then row("Regen. de Mana: " .. formatSigned(bonus.manaRegen), MAX_MANA_ICON) end
  if bonus.speed then row("Velocidade: " .. formatSigned(bonus.speed)) end
  if bonus.damagePhysical then row("Dano Fisico: " .. formatSigned(bonus.damagePhysical, "%"), ELEMENT_ATTACK_ICON.physical) end
  if bonus.damageFire then row("Dano de Fogo: " .. formatSigned(bonus.damageFire, "%"), ELEMENT_ATTACK_ICON.fire) end
  if bonus.damageIce then row("Dano de Gelo: " .. formatSigned(bonus.damageIce, "%"), ELEMENT_ATTACK_ICON.ice) end
  if bonus.damageDeath then row("Dano de Morte: " .. formatSigned(bonus.damageDeath, "%"), ELEMENT_ATTACK_ICON.death) end
  if bonus.protectPhysical then row("Resist. Fisica: " .. formatSigned(bonus.protectPhysical, "%"), RESIST_ICON.physical) end
  if bonus.protectIce then row("Resist. Gelo: " .. formatSigned(bonus.protectIce, "%"), RESIST_ICON.ice) end
  if bonus.protectFire then row("Resist. Fogo: " .. formatSigned(bonus.protectFire, "%"), RESIST_ICON.fire) end
  if bonus.protectEarth then row("Resist. Terra: " .. formatSigned(bonus.protectEarth, "%"), RESIST_ICON.earth) end
  if bonus.protectDeath then row("Resist. Morte: " .. formatSigned(bonus.protectDeath, "%"), RESIST_ICON.death) end
  if bonus.lifeLeech then row("Life Leech Chance: " .. formatSigned(bonus.lifeLeech, "%"), SPECIAL_SKILL_ICON.lifeLeechChance) end
  if bonus.manaLeech then row("Mana Leech Chance: " .. formatSigned(bonus.manaLeech, "%"), SPECIAL_SKILL_ICON.manaLeechChance) end
  if bonus.spellBaseDamageBonus then
    for spell, value in pairs(bonus.spellBaseDamageBonus) do
      local displayName = getSpellDisplayName(spell)
      row("Dano base (" .. displayName .. "): " .. formatSigned(value), SPELL_ICON_OVERRIDE[spell])
    end
  end
end

-- =====================================================
-- RENDER: seletor de outfits desbloqueadas
-- =====================================================
local function findOutfitEntry(lookType)
  if not currentSnapshot or not currentSnapshot.outfitSelector then return nil end
  for _, entry in ipairs(currentSnapshot.outfitSelector.outfits) do
    if entry.lookType == lookType then
      return entry
    end
  end
  return nil
end

local function selectOutfitForPreview(lookType)
  selectedLookType = lookType
  local entry = findOutfitEntry(lookType)

  local previewCreature = crw("previewOutfit")
  local previewLabel = crw("previewNameLabel")
  local saveButton = crw("saveButton")

  if entry then
    if previewCreature then
      previewCreature:setOutfit({ type = entry.lookType, addons = 3 })
    end
    if previewLabel then
      previewLabel:setText(entry.name or ("Outfit " .. entry.lookType))
      previewLabel:setColor(entry.owned and "#55ccff" or "#888888")
    end
    renderBonusPreview(entry.bonus)
  else
    if previewCreature then previewCreature:setOutfit({ type = 0 }) end
    if previewLabel then
      previewLabel:setText("Nenhuma outfit ativa")
      previewLabel:setColor("#55ccff")
    end
    renderBonusPreview(nil)
  end

  if saveButton then
    local active = currentSnapshot and currentSnapshot.outfitSelector and currentSnapshot.outfitSelector.activeLookType or 0
    local canSave = entry ~= nil and entry.owned and lookType ~= active
    saveButton:setEnabled(canSave)
  end
end

local function renderOutfitSelector(outfitSelector)
  local scroll = crw("selectorScroll")
  if not scroll then return end
  scroll:destroyChildren()

  if not outfitSelector or not outfitSelector.outfits or #outfitSelector.outfits == 0 then
    addStatRow(scroll, "Nenhuma outfit com bonus configurada.")
    selectOutfitForPreview(0)
    return
  end

  for _, entry in ipairs(outfitSelector.outfits) do
    local btn = g_ui.createWidget("OutfitSelectRow", scroll)
    local marker = (entry.lookType == outfitSelector.activeLookType) and " (ativa)" or ""
    btn:setText((entry.name or ("Outfit " .. entry.lookType)) .. marker)
    -- Outfit que o player nao tem: mostra apagada, mas ainda da pra
    -- clicar e ver os atributos - so nao vai poder salvar (ver
    -- selectOutfitForPreview / servidor tambem barra por seguranca).
    btn:setColor(entry.owned and "#ffffff" or "#666666")
    btn.onClick = function()
      selectOutfitForPreview(entry.lookType)
    end
  end

  -- Mostra a ativa por padrao ao abrir a janela.
  selectOutfitForPreview(outfitSelector.activeLookType or 0)
end

-- =====================================================
-- RENDER: snapshot completo
-- =====================================================
local function renderSnapshot(snapshot)
  currentSnapshot = snapshot
  if not snapshot then return end

  local nameLabel = crw("nameLabel")
  if nameLabel then nameLabel:setText(snapshot.name or "") end

  applyOutfit(crw("outfit"), snapshot.currentOutfit)

  renderOffensive(snapshot.offensive)
  renderDefensive(snapshot.defensive)
  renderSkills(snapshot.skills)
  renderOutfitSelector(snapshot.outfitSelector)
end

-- =====================================================
-- Janela
-- =====================================================
local AUTO_REFRESH_INTERVAL = 30000 -- 30s
local refreshTimer = nil

local function requestRefresh()
  sendPacket("charInfoGet", {})

  local lastUpdateLabel = crw("lastUpdateLabel")
  if lastUpdateLabel then
    lastUpdateLabel:setText("Atualizado " .. os.date("%H:%M:%S"))
  end
end

local function stopAutoRefresh()
  if refreshTimer then
    removeEvent(refreshTimer)
    refreshTimer = nil
  end
end

local function startAutoRefresh()
  stopAutoRefresh()

  local function tick()
    if not window then
      refreshTimer = nil
      return
    end
    requestRefresh()
    refreshTimer = scheduleEvent(tick, AUTO_REFRESH_INTERVAL)
  end

  refreshTimer = scheduleEvent(tick, AUTO_REFRESH_INTERVAL)
end

local function destroyWindow()
  stopAutoRefresh()
  if window then
    window:destroy()
    window = nil
  end
  currentSnapshot = nil
  selectedLookType = nil
end

function toggle()
  if window then
    destroyWindow()
    return
  end

  window = g_ui.displayUI('character_info')
  if not window then return end

  local closeBtn = crw("closeButton")
  if closeBtn then closeBtn.onClick = function() destroyWindow() end end

  local refreshButton = crw("refreshButton")
  if refreshButton then
    refreshButton.onClick = function()
      requestRefresh()
    end
  end

  local saveButton = crw("saveButton")
  if saveButton then
    saveButton.onClick = function()
      if not selectedLookType then return end
      saveButton:setEnabled(false)
      sendPacket("charInfoSaveOutfitBonus", { lookType = selectedLookType })
    end
  end

  window:show()
  window:raise()
  window:focus()

  requestRefresh()
  startAutoRefresh()
end

-- =====================================================
-- OPCODE
-- =====================================================
local function onExtendedOpcode(protocol, code, buffer)
  if code ~= CODE then return end
  local ok, packet = pcall(function() return json.decode(buffer) end)
  if not ok or not packet then return end

  local action = packet.action
  local data = packet.data or {}

  if action == "charInfoData" then
    renderSnapshot(data)

  elseif action == "charInfoSaveResult" then
    if not data.success then
      local saveButton = crw("saveButton")
      if saveButton then saveButton:setEnabled(true) end
      displayErrorBox("Character Info", data.message or "Nao foi possivel salvar.")
    end
    -- em caso de sucesso, o servidor ja manda um charInfoData novo em
    -- seguida, que atualiza tudo (incluindo o botao Salvar).
  end
end

-- =====================================================
-- Ciclo de vida do modulo
-- =====================================================
local function onGameEnd()
  destroyWindow()
end

function init()
  ProtocolGame.registerExtendedOpcode(CODE, onExtendedOpcode)
  connect(g_game, { onGameEnd = onGameEnd })
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(CODE, onExtendedOpcode)
  disconnect(g_game, { onGameEnd = onGameEnd })
  destroyWindow()
end

-- Pra chamar de um botao la na sua interface: modules.game_charstats.toggle()
modules.game_charstats = {
  toggle = toggle
}