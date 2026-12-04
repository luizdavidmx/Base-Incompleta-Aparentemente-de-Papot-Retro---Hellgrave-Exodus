function onCastSpell(creature, variant)
        local player = Player(creature)
        if not player then
                return false
        end
        player:addItem(2544, 15) -- adiciona 15 flechas (ID 2544)
        if Organizer then Organizer.onNpcBuy(player, 2544, 15) end -- <<< ORGANIZER
        player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
        return true
end