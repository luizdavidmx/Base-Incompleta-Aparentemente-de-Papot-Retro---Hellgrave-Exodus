-- =====================================================
-- RARITY HAMMER
-- Quebra itens com raridade e transforma em gemas
-- Martelo quebrável (28917): 5% chance de quebrar
-- Martelo infinito  (28918): sem chance de quebrar
-- =====================================================

local HAMMER_BREAKABLE  = 28917  -- 5% de quebrar ao usar
local HAMMER_INFINITE   = 28918  -- nunca quebra (store)
local HAMMER_BREAK_CHANCE = 18    -- % de chance de perder o martelo

local INGOT_BY_RARITY = {
  [2] = { id = 26430, count = 1 },  -- Rare      → 1 gema
  [3] = { id = 26430, count = 2 },  -- Epic      → 2 gemas
  [4] = { id = 26430, count = 4 },  -- Legendary → 4 gemas
}

local RARITY_NAME = {
  [2] = "Rare",
  [3] = "Epic",
  [4] = "Legendary",
}

local function useHammer(player, item, target)
  -- target precisa ser um item (não criatura, não tile vazio)
  if not target or not target:isItem() then
    player:sendTextMessage(MESSAGE_INFO_DESCR, "Use o martelo em um item com raridade.")
    return false
  end

  -- ITEM PRECISA ESTAR DENTRO DO INVENTARIO DO PLAYER
  -- getTopParent() retorna o container raiz do item.
  -- Se estiver no chão -> Tile. Se estiver na mochila de outro player -> esse player.
  -- Se estiver dentro do inventario (equipado ou em backpack carregada) -> o proprio player.
  if target:getTopParent() ~= player then
    player:sendTextMessage(MESSAGE_INFO_DESCR, "O item precisa estar dentro do seu inventario para poder ser quebrado.")
    return false
  end

  local rarity = target:getRarity()
  local ingotData = INGOT_BY_RARITY[rarity]

  if not ingotData then
    player:sendTextMessage(MESSAGE_INFO_DESCR, "Este item nao possui raridade que possa ser quebrada.")
    return false
  end

  local rarityName = RARITY_NAME[rarity] or "?"
  local hammerBreaks = (item:getId() == HAMMER_BREAKABLE)

  -- remove o item alvo
  local pos = target:getPosition()
  target:remove(1)

  -- cria as gemas
  local ingot = Game.createItem(ingotData.id, ingotData.count)
  if ingot then
    if player:addItemEx(ingot) ~= RETURNVALUE_NOERROR then
      -- tenta botar no chão se o inventário tiver cheio
      ingot:remove()
      local groundIngot = Game.createItem(ingotData.id, ingotData.count)
      if groundIngot then
        groundIngot:move(pos)
      end
    end
  end

  -- verifica se o martelo quebra
  if hammerBreaks and math.random(1, 100) <= HAMMER_BREAK_CHANCE then
    item:remove(1)
    player:sendTextMessage(MESSAGE_INFO_DESCR,
      string.format("Voce destruiu o item %s e obteve %d gema(s)! Mas o martelo se quebrou no processo!", rarityName, ingotData.count))
  else
    player:sendTextMessage(MESSAGE_INFO_DESCR,
      string.format("Voce destruiu o item %s e obteve %d gema(s)!", rarityName, ingotData.count))
  end

  return true
end

-- evento: usar martelo em item
local hammerAction = Action()

function hammerAction.onUse(player, item, fromPosition, target, toPosition, isHotkey)
  return useHammer(player, item, target)
end

hammerAction:id(HAMMER_BREAKABLE)
hammerAction:id(HAMMER_INFINITE)
hammerAction:register()