function onCastSpell(creature, variant)
        local player = Player(creature)
        if not player then
                return false
        end
        player:addItem(2547, 10) -- adiciona 10 power bolts (ID 2547)
        if Organizer then Organizer.onNpcBuy(player, 2547, 10) end -- <<< ORGANIZER
        player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
        return true
end