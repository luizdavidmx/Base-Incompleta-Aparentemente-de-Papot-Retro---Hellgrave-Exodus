function onCastSpell(creature, variant)
	local itemToCreate = 2433
	local effect = CONST_ME_MAGIC_GREEN

	if creature:getItemCount(2401) > 0 then
		return Organizer.conjureItem(creature, 2401, itemToCreate, 1, effect)
	end

	if creature:getItemCount(6107) > 0 then
		return Organizer.conjureItem(creature, 6107, itemToCreate, 1, effect)
	end

	creature:sendCancelMessage("You need the required item to conjure this.")
	creature:getPosition():sendMagicEffect(CONST_ME_POFF)
	return false
end