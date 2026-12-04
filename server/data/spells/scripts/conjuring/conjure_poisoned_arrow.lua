function onCastSpell(creature, variant)
        local player = Player(creature)
        if not player then
                return false
        end
        player:addItem(2545, 7) -- adiciona 7 flechas envenenadas (ID 2545)
        if Organizer then Organizer.onNpcBuy(player, 2545, 7) end -- <<< ORGANIZER
        player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
        return true
end