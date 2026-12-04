function onCastSpell(creature, variant)
        local player = Player(creature)
        if not player then
                return false
        end
        player:addItem(2546, 8) -- adiciona 8 flechas explosivas (ID 2546)
        if Organizer then Organizer.onNpcBuy(player, 2546, 8) end -- <<< ORGANIZER
        player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
        return true
end