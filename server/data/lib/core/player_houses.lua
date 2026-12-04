function Player:getOwnedHouses()
    local houses = Game.getHouses()
    local ownedHouses = {}
    local guid = self:getGuid()

    for i = 1, #houses do
        local house = houses[i]
        if house and house:getOwnerGuid() == guid then
            ownedHouses[#ownedHouses + 1] = house
        end
    end

    return ownedHouses
end

function Player:getOwnedHouseCount()
    local houses = Game.getHouses()
    local guid = self:getGuid()
    local count = 0

    for i = 1, #houses do
        local house = houses[i]
        if house and house:getOwnerGuid() == guid then
            count = count + 1
        end
    end

    return count
end

function Player:ownsHouseEx(house)
    if not house then
        return false
    end

    return house:getOwnerGuid() == self:getGuid()
end