local message = {
    "Reports on our website: https://myproject.com.br",
    }

local i = 0
function onThink(interval, lastExecution)
local message = message[(i % #message) + 1]
    addEvent(Game.broadcastMessage, 150, 'Info: ' .. message .. '', MESSAGE_EVENT_ADVANCE)
    i = i + 1
    return true
end