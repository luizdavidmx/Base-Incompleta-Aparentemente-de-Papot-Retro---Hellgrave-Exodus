-- ============================================================================
-- Abre a janela do Item Loot Pouch quando o player usa o item 2463.
-- Mesmo padrao usado pelo simple_forge: manda o opcode "itemLootOpen" vazio,
-- o client abre a janela local e re-pede o estado completo pro servidor.
-- ============================================================================

local OPCODE = 121 -- precisa ser IGUAL ao OPCODE definido em itemlootpouch.lua

local openPouchAction = Action()

function openPouchAction.onUse(player, item, fromPosition, target, toPosition, isHotkey)
  local ok, encoded = pcall(json.encode, { action = "itemLootOpen", data = {} })
  if ok then
    player:sendExtendedOpcode(OPCODE, encoded)
  end
  return true
end

openPouchAction:id(28922)
openPouchAction:register()