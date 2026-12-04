local OPCODE = 87

modules.game_myproject_hall = modules.game_myproject_hall or {}

local confirmWindow = nil

local function closeConfirmWindow()
  if confirmWindow then
    confirmWindow:destroy()
    confirmWindow = nil
  end
end

function init()
  ProtocolGame.registerExtendedOpcode(OPCODE, onExtendedOpcode)
end

function terminate()
  ProtocolGame.unregisterExtendedOpcode(OPCODE, onExtendedOpcode)
  closeConfirmWindow()
end

function onExtendedOpcode(protocol, opcode, buffer)
  if opcode ~= OPCODE then
    return
  end
end

function modules.game_myproject_hall.confirmTeleport()
  if not g_game.isOnline() then
    return
  end

  closeConfirmWindow()

  confirmWindow = displayGeneralBox(
    "Confirmation",
    "Do you really want to go to My Project Hall?",
    {
      {
        text = "Yes",
        callback = function()
          closeConfirmWindow()

          local proto = g_game.getProtocolGame()
          if proto then
            proto:sendExtendedOpcode(OPCODE, json.encode({
              action = "confirmTeleportMyProjectHall"
            }))
          end
        end
      },
      {
        text = "No",
        callback = function()
          closeConfirmWindow()
        end
      }
    }
  )
end