SpellCosts = SpellCosts or {
	OPCODE = 112,
	FILE = "data/spells/spells.xml"
}

local function getAttr(attrs, key)
	return attrs:match(key .. '%s*=%s*"([^"]*)"')
end

local function parseInstantTag(attrs)
	local words = getAttr(attrs, "words")
	local name = getAttr(attrs, "name")
	if not words or words == "" or not name or name == "" then
		return nil
	end

	if getAttr(attrs, "needlearn") == "1" then
		return nil
	end

	local lowerWords = words:lower()
	if lowerWords:find("jdash", 1, true) or lowerWords:match("^aleta") or lowerWords:match("^alana") then
		return nil
	end

	local mana = tonumber(getAttr(attrs, "mana")) or 0
	local manaPercent = tonumber(getAttr(attrs, "manapercent")) or 0
	local manaText
	if manaPercent > 0 then
		manaText = manaPercent .. "%"
	elseif mana > 0 then
		manaText = tostring(mana)
	else
		manaText = "Var."
	end

	return {
		name = name,
		words = words,
		mana = mana,
		manaPercent = manaPercent,
		manaText = manaText,
		cooldown = tonumber(getAttr(attrs, "cooldown")) or 0,
		groupCooldown = tonumber(getAttr(attrs, "groupcooldown")) or 0
	}
end

function SpellCosts.load()
	local file, err = io.open(SpellCosts.FILE, "r")
	if not file then
		print("[Warning - SpellCosts] could not read " .. SpellCosts.FILE .. ": " .. tostring(err))
		return {}
	end

	local xml = file:read("*a")
	file:close()

	local list = {}
	for attrs in xml:gmatch("<instant%s+([^>]+)>") do
		local spell = parseInstantTag(attrs)
		if spell then
			local ok, engineSpell = pcall(Spell, spell.name)
			if not ok or not engineSpell then
				ok, engineSpell = pcall(Spell, spell.words)
			end
			if ok and engineSpell then
				spell.mana = engineSpell:mana() or spell.mana
				spell.manaPercent = engineSpell:manaPercent() or spell.manaPercent
				if spell.manaPercent > 0 then
					spell.manaText = spell.manaPercent .. "%"
				elseif spell.mana > 0 then
					spell.manaText = tostring(spell.mana)
				else
					spell.manaText = "Var."
				end
				spell.cooldown = engineSpell:cooldown() or spell.cooldown
				local groupCd = engineSpell:groupCooldown()
				if groupCd and groupCd > 0 then
					spell.groupCooldown = groupCd
				end
				local wordsOk, words = pcall(function()
					return engineSpell:words()
				end)
				if wordsOk and words and words ~= "" then
					spell.words = words
				end
			end
			list[#list + 1] = spell
		end
	end

	return list
end

local function splitOpcode(player, buffer)
	local parts = {}
	for i = 1, #buffer, 8191 do
		parts[#parts + 1] = buffer:sub(i, i + 8190)
	end

	if #parts == 1 then
		player:sendExtendedOpcode(SpellCosts.OPCODE, buffer)
		return
	end

	player:sendExtendedOpcode(SpellCosts.OPCODE, "S" .. parts[1])
	for i = 2, #parts - 1 do
		player:sendExtendedOpcode(SpellCosts.OPCODE, "P" .. parts[i])
	end
	player:sendExtendedOpcode(SpellCosts.OPCODE, "E" .. parts[#parts])
end

function SpellCosts.send(player)
	if not player or not player:isUsingOtClient() then
		return
	end

	local payload = json.encode({
		action = "spells",
		data = SpellCosts.load()
	})
	splitOpcode(player, payload)
end

function SpellCosts.onOpcode(player, payload)
	if type(payload) ~= "table" then
		return
	end
	if payload.action == "request" then
		SpellCosts.send(player)
	end
end
