BlockedArenaAreas = {
    {
        name = "Ranked Arena 1",
        fromPos = Position(31661, 32286, 6),
        toPos = Position(31831, 32420, 6)
    },
    {
        name = "Ranked Arena 2",
        fromPos = Position(31870, 32318, 5),
        toPos = Position(31997, 32405, 5)
    }
}

local function isPositionInsideArea(position, area)
    return position.x >= area.fromPos.x and position.x <= area.toPos.x
        and position.y >= area.fromPos.y and position.y <= area.toPos.y
        and position.z >= area.fromPos.z and position.z <= area.toPos.z
end

function getBlockedArenaArea(position)
    for _, area in ipairs(BlockedArenaAreas) do
        if isPositionInsideArea(position, area) then
            return area
        end
    end
    return nil
end