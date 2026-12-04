-- COLOQUE EM: data/talkactions/scripts/fixrarityitem.lua
-- E REGISTRE EM data/talkactions/talkactions.xml:
--   <talkaction words="/fixrarityitem" script="fixrarityitem.lua"/>
--
-- Uso: digite /fixrarityitem no chat. O comando passa por TODOS os itens de
-- raridade que o jogador tem equipado (mao direita, esquerda, e os outros
-- slots) numa unica execucao, e informa item por item o que aconteceu.
--
-- O QUE FAZ EM CADA ITEM: reaproveita a mesma logica de merge do
-- item:applyRarity() usada quando um item sobe de raridade na forja - so
-- que aqui chamamos com a MESMA raridade que o item ja tem. Isso faz com
-- que atributos que o item ja tinha continuem existindo (mesmo elemento,
-- resistencia, skill - nada troca sozinho), e atributos NOVOS que a
-- raridade dele da hoje e o item ainda nao tinha (Attack, Elemental Damage,
-- Magic Level em wand Divine etc) sejam adicionados com um roll fresco.
--
-- COBRANÇA: só cobra gold quando o item REALMENTE ganha atributo(s) novo(s).
-- Se o item ja tinha tudo (so os valores foram reajustados pro padrao atual
-- da raridade), NAO cobra nada. O valor depende da raridade ATUAL do item:
--   Rare = 50.000 gold | Epic = 100.000 gold | Legendary = 200.000 gold
-- (Divine nao entra na tabela porque Divine e raridade nova desse patch -
-- nao existe item Divine "antigo" pra precisar desse comando.)
--
-- Como não dá pra saber com certeza ANTES de tentar se o item vai ganhar
-- atributo novo ou não, o jogador precisa ter o valor da tabela acima
-- DISPONIVEL pra tentar em cada item - se não tiver, aquele item é pulado
-- (nada é alterado nele) e o jogador é avisado de quanto falta. Se tiver o
-- gold mas o item não precisar de nada novo, ele NÃO é cobrado mesmo assim.

local FIX_COST_BY_RARITY = {
  [2] = 50000,   -- Rare
  [3] = 100000,  -- Epic
  [4] = 200000,  -- Legendary
  -- Divine (5) de proposito nao tem custo aqui - nunca deveria existir item
  -- Divine "antigo" precisando desse comando.
}

local RARITY_NAMES = {
  [2] = "Rare", [3] = "Epic", [4] = "Legendary", [5] = "Divine",
}

local function findAllRarityItems(player)
  local items = {}

  local rightHand = player:getSlotItem(CONST_SLOT_RIGHT)
  if rightHand and rightHand:getRarity() and rightHand:getRarity() > 0 then
    items[#items + 1] = rightHand
  end

  local leftHand = player:getSlotItem(CONST_SLOT_LEFT)
  if leftHand and leftHand:getRarity() and leftHand:getRarity() > 0 then
    items[#items + 1] = leftHand
  end

  local otherSlots = {
    CONST_SLOT_HEAD, CONST_SLOT_ARMOR, CONST_SLOT_LEGS, CONST_SLOT_FEET,
    CONST_SLOT_NECKLACE, CONST_SLOT_RING,
  }
  for _, slot in ipairs(otherSlots) do
    local item = player:getSlotItem(slot)
    if item and item:getRarity() and item:getRarity() > 0 then
      items[#items + 1] = item
    end
  end

  return items
end

function onSay(player, words, param)
  local items = findAllRarityItems(player)
  if #items == 0 then
    player:sendTextMessage(MESSAGE_INFO_DESCR, "Voce nao tem nenhum item de raridade equipado.")
    return false
  end

  local report = {}

  for _, item in ipairs(items) do
    local rarity = item:getRarity()
    local itemName = item:getName()
    local cost = FIX_COST_BY_RARITY[rarity]

    if cost and player:getMoney() < cost then
      -- nao tem o gold necessario pra sequer TENTAR esse item - pula sem
      -- mexer nele
      report[#report + 1] = string.format(
        "%s (%s): PULADO - precisa de %d gold disponivel pra tentar atualizar (voce tem %d).",
        itemName, RARITY_NAMES[rarity] or "?", cost, player:getMoney())
    else
      local countBefore = item:getRarityAttributeCount()
      local applied = item:applyRarity(rarity)

      if not applied then
        report[#report + 1] = string.format("%s (%s): erro ao atualizar (categoria sem config pra essa raridade).", itemName, RARITY_NAMES[rarity] or "?")
      else
        local countAfter = item:getRarityAttributeCount()
        for i = 0, countAfter - 1 do
          local attr = item:getRarityAttribute(i)
          if attr then
            item:setCustomAttribute("forge_attr_base_" .. i, attr.value)
          end
        end

        local newSlots = countAfter - countBefore
        if newSlots > 0 then
          if cost then
            -- removeMoney(valor, flags, useBank) - o useBank=true é
            -- importante aqui: getMoney() soma cash+banco, mas removeMoney
            -- sem esse parametro só tira do cash na mão por padrão. Sem
            -- isso, o check de saldo passava mas a cobrança falhava
            -- silenciosamente quando o gold do jogador estava no banco.
            local charged = player:removeMoney(cost, 0, true)
            if charged then
              report[#report + 1] = string.format(
                "%s (%s): ATUALIZADO! Ganhou %d atributo(s) novo(s). Cobrado %d gold.",
                itemName, RARITY_NAMES[rarity] or "?", newSlots, cost)
            else
              report[#report + 1] = string.format(
                "%s (%s): ATUALIZADO (ganhou %d atributo(s) novo(s)), mas a cobranca de %d gold FALHOU - confira o saldo/banco do jogador.",
                itemName, RARITY_NAMES[rarity] or "?", newSlots, cost)
            end
          else
            report[#report + 1] = string.format(
              "%s (%s): ATUALIZADO! Ganhou %d atributo(s) novo(s). Sem cobranca (raridade sem custo definido).",
              itemName, RARITY_NAMES[rarity] or "?", newSlots)
          end
        else
          report[#report + 1] = string.format(
            "%s (%s): ja tinha todos os atributos atuais - so os valores foram reajustados. Sem cobranca.",
            itemName, RARITY_NAMES[rarity] or "?")
        end
      end
    end
  end

  player:sendTextMessage(MESSAGE_INFO_DESCR, "Resultado:\n" .. table.concat(report, "\n"))
  return false
end