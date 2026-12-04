function onStepOut(creature, item, position, fromPosition)
	local tile = Tile(position)
	if not tile then
		return true
	end

	-- se ainda tiver criatura em cima, não fecha
	if tile:getCreatureCount() > 0 then
		return true
	end

	-- posição pro item ser empurrado
	local pushPos = {x = position.x + 1, y = position.y, z = position.z}
	local query = Tile(pushPos):queryAdd(creature)
	if query ~= RETURNVALUE_NOERROR or query == RETURNVALUE_NOTENOUGHROOM then
		pushPos.x = pushPos.x - 1
		pushPos.y = pushPos.y + 1
		query = Tile(pushPos):queryAdd(creature)
	end

	-- move o jogador se necessário
	if query == RETURNVALUE_NOERROR or query ~= RETURNVALUE_NOTENOUGHROOM then
		doRelocate(position, pushPos)
	end

	-- percorre tudo na tile (itens que estavam embaixo da porta)
	local tileCount = tile:getThingCount()
	for i = 1, tileCount do
		local thing = tile:getThing(i)
		if thing and thing:isItem() and thing:getUniqueId() ~= item.uid then
			local itype = thing:getType()
			if itype:isMagicField() then
				-- 🔥 se for um field, apaga (não empurra)
				thing:remove()
			elseif itype:isMovable() then
				-- 📦 se for item comum, empurra pro lado
				doRelocate(thing:getPosition(), pushPos)
			end
		end
	end

	-- fecha a porta
	item:transform(item.itemid - 1)
	return true
end
