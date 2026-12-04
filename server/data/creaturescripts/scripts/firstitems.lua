local config = {
    [0] = { -- None
        items = {
            {2382, 1}, -- club
			{2650, 1}, -- jacket
        },
        container = {
			{2674, 5}, -- red apple
            {2050, 1}, -- torch
        }
    },
}
function onLogin(player)
    if player:getLastLoginSaved() == 0 then
        local vocationId = player:getVocation():getId()

        if config[vocationId] then
            local vocationConfig = config[vocationId]

            -- Give items
            for _, item in ipairs(vocationConfig.items) do
                player:addItem(item[1], item[2])
            end

            -- Create a container and add items to it
            local container = player:addItem(1987, 1)
            for _, containerItem in ipairs(vocationConfig.container) do
                container:addItem(containerItem[1], containerItem[2])
            end
        end
    end
    return true
end





