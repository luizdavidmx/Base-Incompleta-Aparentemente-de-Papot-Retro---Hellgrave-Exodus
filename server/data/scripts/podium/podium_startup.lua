local startup = GlobalEvent("podium_startup")

function startup.onStartup()
    PODIUM.update()
    return true
end

startup:register()