local startup = GlobalEvent("war_castle_podium_startup")

function startup.onStartup()
    WAR_CASTLE_PODIUM.updateFromSaved()
    return true
end

startup:register()