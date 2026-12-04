local update = GlobalEvent("podium_update")

function update.onTime(interval)
    PODIUM.update()
    return true
end

update:time("10:00:00")
update:register()