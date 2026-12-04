function onCastSpell(creature, variant)
        local player = Player(creature)
        if not player then
                return false
        end
        player:addItem(2543, 10) -- adiciona 10 bolts (ID 2543)
        if Organizer then Organizer.onNpcBuy(player, 2543, 10) end -- <<< ORGANIZER
        player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
        return true
end