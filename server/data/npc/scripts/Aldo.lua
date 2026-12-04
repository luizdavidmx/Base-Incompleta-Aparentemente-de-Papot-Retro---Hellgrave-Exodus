local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

local OLD_BOOTS_ID = 10021
local NEW_BOOTS_ID = 6132
local REPAIR_COST  = 10000

local function giveItemToPlayer(player, item)
	if not item then return false end
	if player:addItemEx(item) == RETURNVALUE_NOERROR then return true end
	local town = player:getTown()
	if town then
		local depot = player:getDepotChest(town:getId(), true)
		if depot and depot:addItemEx(item) == RETURNVALUE_NOERROR then return true end
	end
	item:remove()
	return false
end

local function creatureSayCallback(cid, type, msg)
	if not npcHandler:isFocused(cid) then
		return false
	end
	local player = Player(cid)
	if isInArray({"soft boots", "repair", "soft", "boots"}, msg) then
		npcHandler:say("Do you want to repair your worn soft boots for 10000 gold coins?", cid)
		npcHandler.topic[cid] = 1
	elseif msgcontains(msg, 'yes') and npcHandler.topic[cid] == 1 then
		npcHandler.topic[cid] = 0

		local oldItem = player:getItemById(OLD_BOOTS_ID, true)
		if not oldItem then
			npcHandler:say("Sorry, you don't have the item.", cid)
			return true
		end

		if not player:removeTotalMoney(REPAIR_COST) then
			npcHandler:say("Sorry, you don't have enough gold.", cid)
			return true
		end

		-- Captura raridade/atributos do item VELHO antes de remove-lo -
		-- depois que ele é destruído não tem mais como recuperar isso.
		local rarity = oldItem:getRarity()
		local oldCount = 0
		local savedAttrs = {}
		if rarity and rarity > 0 then
			oldCount = oldItem:getRarityAttributeCount()
			for i = 0, oldCount - 1 do
				local attr = oldItem:getRarityAttribute(i)
				if attr then
					savedAttrs[i] = {
						id    = attr.id,
						value = attr.value,
						types = attr.types or {},
						-- guarda tambem o "base" de cada slot, pra manter o
						-- progresso de Upar Atributos do item velho intacto
						-- no item novo (senao o sistema acha que o valor
						-- atual JA é o base, travando upgrades futuros)
						base  = tonumber(oldItem:getCustomAttribute("forge_attr_base_" .. i)) or attr.value,
					}
				end
			end
		end

		-- Captura tambem o slot extra/gema (Comprar Slot na forja) - sem
		-- isso, um item que tinha o slot comprado (com ou sem gema aplicada)
		-- perdia essa parte silenciosamente na troca, mesmo os atributos
		-- normais de raridade sendo preservados certinho.
		local savedHasExtraSlot    = oldItem:getCustomAttribute("hasExtraSlot")
		local savedGemAttrText     = oldItem:getCustomAttribute("gemAttrText")
		local savedGemAttrValue    = oldItem:getCustomAttribute("gemAttrValue")
		local savedGemEffectKey    = oldItem:getCustomAttribute("gemEffectKey")
		local savedGemSourceItemId = oldItem:getCustomAttribute("gemSourceItemId")

		player:removeItem(OLD_BOOTS_ID, 1)

		-- IMPORTANTE: cria o item com Game.createItem (fora de qualquer
		-- container/inventario ainda) e monta a raridade nele ANTES de
		-- entregar pro player - exatamente como a forja faz. Se desse
		-- player:addItem() primeiro e aplicasse a raridade DEPOIS, o client
		-- ja teria sincronizado o item sem raridade nesse meio tempo, e so
		-- corrigiria a borda quando o jogador mexesse nele.
		local newItem = Game.createItem(NEW_BOOTS_ID, 1)
		if not newItem then
			npcHandler:say("Something went wrong, contact a staff member.", cid)
			return true
		end

		if rarity and rarity > 0 then
			-- aplica a MESMA raridade no item novo so pra ele ganhar o
			-- numero certo de slots de atributo pra aquela categoria/
			-- raridade - o que for sorteado aqui é descartado no loop
			-- abaixo, onde cada slot é sobrescrito com o valor EXATO que
			-- o item velho tinha (nao é um reroll, é uma copia fiel).
			if newItem:applyRarity(rarity) then
				local newCount = newItem:getRarityAttributeCount()
				local slotsToCopy = math.min(oldCount, newCount)
				for i = 0, slotsToCopy - 1 do
					local saved = savedAttrs[i]
					if saved then
						newItem:setRarityAttribute(i, saved.id, saved.value, saved.types)
						newItem:setCustomAttribute("forge_attr_base_" .. i, saved.base)
					end
				end
			end
		end

		-- Restaura o slot extra/gema (mesmos campos usados pela forja em
		-- itemClientData/updateGemSlotUI - ver simple_forge_server_divine.lua).
		if savedHasExtraSlot then
			newItem:setCustomAttribute("hasExtraSlot", 1)
		end
		if savedGemAttrText then
			newItem:setCustomAttribute("gemAttrText", savedGemAttrText)
			newItem:setCustomAttribute("gemAttrValue", savedGemAttrValue)
			newItem:setCustomAttribute("gemEffectKey", savedGemEffectKey)
			newItem:setCustomAttribute("gemSourceItemId", savedGemSourceItemId)
			-- mesma linha extra que aparece no /look (ver forge_gems.lua onUse)
			pcall(function() newItem:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, savedGemAttrText) end)
		end

		giveItemToPlayer(player, newItem)

		npcHandler:say("Here you are.", cid)
	elseif msgcontains(msg, 'no') and npcHandler.topic[cid] == 1 then
		npcHandler.topic[cid] = 0
		npcHandler:say("Ok then.", cid)


	end

	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())