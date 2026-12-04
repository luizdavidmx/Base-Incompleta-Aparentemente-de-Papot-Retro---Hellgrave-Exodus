local OPCODE = 133
local MODULE_NAME = "ContainerPanelsOpcode"

local extendedOpcodeEvent = CreatureEvent(MODULE_NAME)
function extendedOpcodeEvent.onExtendedOpcode(player, opcode, buffer)
  if opcode ~= OPCODE then return end

  for entry in buffer:gmatch('[^;]+') do
    local cidStr, panel = entry:match('^(%d+)|(.+)$')
    if cidStr and panel and panel ~= '' then
      local cid = tonumber(cidStr)
      if cid then
        player:setContainerPanel(cid, panel)
      end
    end
  end
end
extendedOpcodeEvent:register()

local loginEvent = CreatureEvent(MODULE_NAME .. "_login")
function loginEvent.onLogin(player)
  player:registerEvent(MODULE_NAME)
  return true
end
loginEvent:register()