-- COLOQUE EM: data/actions/scripts/forge_gems.lua
-- E REGISTRE EM data/actions/actions.xml, UMA LINHA PRA CADA UMA DAS 10 PEDRAS:
--   <action itemid="28937" script="forge_gems.lua"/>
--   <action itemid="28938" script="forge_gems.lua"/>
--   <action itemid="28939" script="forge_gems.lua"/>
--   <action itemid="28940" script="forge_gems.lua"/>
--   <action itemid="28941" script="forge_gems.lua"/>
--   <action itemid="28942" script="forge_gems.lua"/>
--   <action itemid="28943" script="forge_gems.lua"/>
--   <action itemid="28944" script="forge_gems.lua"/>
--   <action itemid="28945" script="forge_gems.lua"/>
--   <action itemid="28946" script="forge_gems.lua"/>
--
-- Uso: use a pedra e mire (target) no item que quer aplicar o atributo. So
-- funciona em itens que ja possuem o "slot extra" comprado na forja (botao
-- "Comprar Slot") e que ainda nao tem nenhuma gema aplicada.
--
-- Cada uma das 10 pedras tem um efeito FIXO (nao sorteia entre varios) - o
-- id da pedra usada já diz exatamente qual atributo ela da. Só existe uma
-- checagem de "essa pedra serve nesse tipo de item?" (categorias abaixo).
--
-- FIX (bug do Robin/druid): a pedra so pode ser usada se estiver dentro do
-- inventario do player (equipada ou numa bag/qualquer container que o
-- player esteja carregando). Se a pedra estiver no chao, o script bloqueia
-- o uso e avisa pra pegar ela primeiro - assim nunca mais acontece de o
-- efeito ser aplicado e a pedra continuar no chao (o antigo
-- player:removeItem so procura a pedra DENTRO do inventario do player, por
-- isso quando ela estava no chao o efeito era aplicado mas a remocao
-- silenciosamente falhava). Alem do bloqueio, a remocao agora usa
-- item:remove(1) direto na instancia usada, que e mais preciso que
-- player:removeItem(id, count).
--
-- IMPORTANTE: este script so GUARDA o efeito no item (nome, valor, chave
-- interna) e mostra na forja. A parte de FAZER o Life Regen regenerar mais
-- rapido ou o Exori bater mais forte precisa ser conectada no sistema de
-- regen e nos scripts de cada spell - isso ainda nao esta feito, porque
-- precisamos ver esses arquivos primeiro. O "gemEffectKey" guardado no item
-- e exatamente pra facilitar essa conexao depois (ex: no script do Exori,
-- checar `player:getWeapon():getCustomAttribute("gemEffectKey") == "exori_base"`
-- e somar o "gemAttrValue" no dano).

local USE_COST = 100000

-- Ids em ordem, exatamente como confirmado: 28937..28946
local GEM_CATALOG = {
	[28937] = { key = "life_regen",      value = 1, text = "+1 Life Regen a cada 10 segundos", categories = { attack = true, armor = true } },
	[28938] = { key = "mana_regen",      value = 1, text = "+1 Mana Regen a cada 10 segundos", categories = { attack = true, helmet = true } },
	[28939] = { key = "exori_base",      value = 2, text = "+2 Exori Base Damage",             categories = { boots = true, legs = true } },
	[28940] = { key = "exevo_mort_hur",  value = 2, text = "+2 Exevo Mort Hur Base Damage",     categories = { boots = true, legs = true } },
	[28941] = { key = "exevo_terra_hur", value = 2, text = "+2 Exevo Terra Hur Base Damage",    categories = { boots = true, legs = true } },
	[28942] = { key = "exevo_mas_san",   value = 2, text = "+2 Exevo Mas San Base Damage",      categories = { boots = true, legs = true } },
	[28943] = { key = "exori_pug",       value = 2, text = "+2 Exori Pug Base Damage",          categories = { boots = true, legs = true } },
	[28944] = { key = "exura_gran",      value = 2, text = "+2 Exura Gran Cura Base",           categories = { attack = true, shield = true } },
	[28945] = { key = "exura_sio",       value = 2, text = "+2 Exura Sio Cura Base",            categories = { attack = true, shield = true } },
	[28946] = { key = "exura",           value = 2, text = "+2 Exura Cura Base",                categories = { attack = true, shield = true } },
}

local function getGemCategory(itemId)
	local it = ItemType(itemId)
	local weaponType = it:getWeaponType()
	if weaponType == WEAPON_SHIELD then
		return "shield"
	end
	if weaponType ~= WEAPON_NONE and weaponType ~= WEAPON_AMMO then
		return "attack"
	end
	local slotPos = it:getSlotPosition()
	if bit.band(slotPos, SLOTP_ARMOR) ~= 0 then return "armor" end
	if bit.band(slotPos, SLOTP_HEAD) ~= 0 then return "helmet" end
	if bit.band(slotPos, SLOTP_LEGS) ~= 0 then return "legs" end
	if bit.band(slotPos, SLOTP_FEET) ~= 0 then return "boots" end
	return nil
end

function onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local gem = GEM_CATALOG[item:getId()]
	if not gem then
		-- id nao cadastrado (nao deveria acontecer se o actions.xml so
		-- registrou os 10 ids certos, mas fica a checagem por seguranca)
		return true
	end

	-- FIX: bloqueia usar a pedra direto do chao. So permite se a pedra
	-- estiver dentro do inventario do player (equipada, na mochila, numa
	-- bag dentro da mochila, etc). getTopParent() sobe a cadeia de
	-- containers ate o "dono" final - se a pedra esta no chao o topo e a
	-- Tile, se esta com o player o topo e o proprio player.
	if item:getTopParent() ~= player then
		player:sendTextMessage(MESSAGE_INFO_DESCR, "Pegue a pedra e coloque no seu inventario antes de usar.")
		return true
	end

	if not target or not target:isItem() then
		player:sendTextMessage(MESSAGE_INFO_DESCR, "Use a pedra em cima do item que voce quer aplicar o atributo.")
		return true
	end

	local targetItem = target

	local rarity = targetItem:getRarity()
	if not rarity or rarity == 0 then
		player:sendTextMessage(MESSAGE_INFO_DESCR, "Esse item nao possui raridade.")
		return true
	end

	if not targetItem:getCustomAttribute("hasExtraSlot") then
		player:sendTextMessage(MESSAGE_INFO_DESCR, "Esse item ainda nao tem o slot extra comprado na forja.")
		return true
	end

	if targetItem:getCustomAttribute("gemAttrText") then
		player:sendTextMessage(MESSAGE_INFO_DESCR, "Esse item ja possui uma gema aplicada. Remova ela na forja antes de aplicar outra.")
		return true
	end

	local category = getGemCategory(targetItem:getId())
	if not category or not gem.categories[category] then
		player:sendTextMessage(MESSAGE_INFO_DESCR, "Essa pedra nao pode ser usada nesse tipo de item.")
		return true
	end

	if player:getMoney() < USE_COST then
		player:sendTextMessage(MESSAGE_INFO_DESCR, string.format("Voce precisa de %d gold pra usar essa pedra.", USE_COST))
		return true
	end

	if not player:removeMoney(USE_COST) then
		player:sendTextMessage(MESSAGE_INFO_DESCR, "Erro ao remover gold.")
		return true
	end

	targetItem:setCustomAttribute("gemAttrText", gem.text)
	targetItem:setCustomAttribute("gemAttrValue", gem.value)
	targetItem:setCustomAttribute("gemEffectKey", gem.key)
	targetItem:setCustomAttribute("gemSourceItemId", item:getId())

	-- Mostra o texto da gema no /look do item, junto com os outros
	-- atributos de raridade. Usa ITEM_ATTRIBUTE_DESCRIPTION, o campo padrao
	-- do TFS pra texto extra no look de QUALQUER item (nao so readables).
	-- Se no seu fork esse campo nao aparecer no look automaticamente, me
	-- avisa que ajustamos - essa e a parte que eu nao tinha 100% de certeza.
	local ok = pcall(function() targetItem:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, gem.text) end)

	-- FIX: remove a instancia exata da pedra usada, em vez de procurar por
	-- id dentro do player (que so achava a pedra se ela ja estivesse no
	-- inventario - se estivesse no chao, "removia" 0 itens e o efeito ficava
	-- aplicado sem a pedra ser consumida).
	item:remove(1)
	player:sendTextMessage(MESSAGE_INFO_DESCR, "Sucesso! Seu item ganhou: " .. gem.text)

	return true
end